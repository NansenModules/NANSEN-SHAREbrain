function varargout = uploadSessionData(sessionObject, varargin)
%uploadSessionData - Upload one session's data files to the bucket
%   uploadSessionData(sessionObject) uploads every file in the session's
%   folder of the selected data location to the Data Proxy bucket of the
%   EBRAINS collab the current project is linked to. Each file keeps its
%   path relative to the root of the data location, below the bucket's
%   data folder, with spaces replaced by underscores.
%
%   Parameters:
%     DataLocations - Data locations to upload, as a cell array of names.
%                     Empty (default) means the one selected in the menu.
%     BucketFolder  - Folder in the bucket's data folder that the session's
%                     files go to, with {subjectID}, {sessionID} and
%                     {dataLocation} replaced by the session's values. A
%                     file keeps its path relative to the session folder
%                     below it. Empty (default) keeps the path relative to
%                     the root of the data location instead.
%     Exclude       - File name patterns to leave out, as a cell array of
%                     wildcards matched against the path relative to the
%                     session folder, e.g. {'*.bin', 'cache/*'}.
%     SkipExisting  - Leave out files whose object already exists in the
%                     bucket with the same size. Default true.
%     OnlyIncluded  - Upload nothing when the session has an
%                     IncludeForSharing value that is false. Default true.
%
%   A project that uploads several data locations to different folders
%   calls this method once per location with its own BucketFolder.
%
%   See also ebrains.bucket.uploadFile,
%   nansen.module.sharebrain.internal.ensureCollabInfo

% % % % % % % % % % % % CONFIGURATION CODE BLOCK % % % % % % % % % % % %

    % Get struct of parameters from local function
    params = getDefaultParameters();

    % Create a cell array with attribute keywords
    ATTRIBUTES = {'serial', 'queueable'};

    % Get all data location names and make a list of alternatives
    dlm = nansen.DataLocationModel;
    ATTRIBUTES = [ATTRIBUTES, {'Alternatives', dlm.DataLocationNames}];

% % % % % % % % % % % % % DEFAULT CODE BLOCK % % % % % % % % % % % % % %
% - - - - - - - - - - Please do not edit this part - - - - - - - - - - -

    % Create a struct with "attributes" using a predefined pattern
    import nansen.session.SessionMethod
    fcnAttributes = SessionMethod.setAttributes(params, ATTRIBUTES{:});

    if ~nargin && nargout > 0
        varargout = {fcnAttributes};   return
    end

    params.Alternative = dlm.DataLocationNames{1}; % Set a default value.

    % Parse name-value pairs from function input and update parameters
    params = utility.parsenvpairs(params, [], varargin);

% % % % % % % % % % % % % % CUSTOM CODE BLOCK % % % % % % % % % % % % % %

    if params.OnlyIncluded && isExcludedFromSharing(sessionObject)
        fprintf('Skipping %s, which is not included for sharing.\n', sessionObject.sessionID)
        return
    end

    collabInfo = nansen.module.sharebrain.internal.ensureCollabInfo();
    bucketName = collabInfo.name;
    dataFolder = nansen.module.sharebrain.constants.BucketDataFolder;

    dataLocationNames = string(params.DataLocations);
    if isempty(dataLocationNames)
        dataLocationNames = string(params.Alternative);
    end

    for dataLocationName = reshape(dataLocationNames, 1, [])
        rootFolder = string(sessionObject.getDataLocationRootDir(char(dataLocationName)));
        sessionFolder = string(sessionObject.getSessionFolder(char(dataLocationName)));

        localFiles = string(recursiveDir(char(sessionFolder), ...
            'Type', 'file', 'OutputType', 'FilePath'));
        localFiles = reshape(localFiles, [], 1);
        relativeToSession = relativePath(localFiles, sessionFolder);

        isExcluded = matchesAny(relativeToSession, string(params.Exclude));
        localFiles = localFiles(~isExcluded);
        relativeToSession = relativeToSession(~isExcluded);

        if strlength(string(params.BucketFolder)) == 0
            bucketPaths = relativePath(localFiles, rootFolder);
        else
            bucketFolder = expandFolderPattern(string(params.BucketFolder), ...
                sessionObject, dataLocationName);
            bucketPaths = bucketFolder + "/" + relativeToSession;
        end
        objectNames = dataFolder + "/" + strrep(strrep(bucketPaths, "\", "/"), " ", "_");

        if params.SkipExisting && ~isempty(objectNames)
            isUploaded = isInBucket(bucketName, objectNames, localFiles, ...
                commonPrefix(objectNames));
            localFiles = localFiles(~isUploaded);
            objectNames = objectNames(~isUploaded);
        end

        for i = 1:numel(localFiles)
            ebrains.bucket.uploadFile(bucketName, objectNames(i), localFiles(i), ...
                DisplayMode="Command Window")
        end
        fprintf('Uploaded %d files of %s from %s.\n', numel(localFiles), ...
            sessionObject.sessionID, dataLocationName)
    end

    % Return session object (please do not remove):
    % if nargout; varargout = {sessionObject}; end
end

function params = getDefaultParameters()
%getDefaultParameters Get the default parameters for this session method
    params = struct();
    params.DataLocations = {};
    params.BucketFolder = '';
    params.Exclude = {};
    params.SkipExisting = true;
    params.OnlyIncluded = true;
end

function tf = isExcludedFromSharing(sessionObject)
%isExcludedFromSharing True when the session says it is not to be shared
    tf = false;
    try
        value = sessionObject.IncludeForSharing;
    catch
        return % The project has no such column
    end
    if ~isempty(value) && (islogical(value) || isnumeric(value))
        tf = ~logical(value(1));
    end
end

function paths = relativePath(filePaths, folderPath)
%relativePath Paths below folderPath, without a leading separator
    folderPath = strip(folderPath, "right", filesep);
    paths = extractAfter(filePaths, strlength(folderPath));
    paths = strip(paths, "left", filesep);
    paths = strrep(paths, "\", "/");
end

function tf = matchesAny(paths, patterns)
%matchesAny True for each path matching one of the wildcard patterns
    tf = false(size(paths));
    for pattern = reshape(patterns, 1, [])
        expression = "^" + regexptranslate('wildcard', pattern) + "$";
        tf = tf | ~cellfun(@isempty, regexp(cellstr(paths), expression, 'once'));
        % A pattern without a folder also matches the file name alone
        if ~contains(pattern, "/")
            [~, names, extensions] = fileparts(paths);
            tf = tf | ~cellfun(@isempty, ...
                regexp(cellstr(names + extensions), expression, 'once'));
        end
    end
end

function folder = expandFolderPattern(pattern, sessionObject, dataLocationName)
%expandFolderPattern Replace the session placeholders of a folder pattern
    folder = replace(pattern, ...
        ["{subjectID}", "{sessionID}", "{dataLocation}"], ...
        [string(sessionObject.subjectID), string(sessionObject.sessionID), dataLocationName]);
    folder = strip(strrep(folder, "\", "/"), "/");
end

function prefix = commonPrefix(names)
%commonPrefix Longest folder path all names start with, ending in "/"
    prefix = names(1);
    for name = reshape(names(2:end), 1, [])
        while ~startsWith(name, prefix)
            prefix = extractBefore(prefix, strlength(prefix));
        end
    end
    slashIndex = strfind(prefix, "/");
    if isempty(slashIndex)
        prefix = "";
    else
        prefix = extractBefore(prefix, slashIndex(end) + 1);
    end
end

function tf = isInBucket(bucketName, objectNames, localFiles, prefix)
%isInBucket True for each object that exists with the local file's size
    tf = false(size(objectNames));
    objects = ebrains.bucket.listBucketObjects(bucketName, Prefix=prefix);
    if isempty(objects)
        return
    end
    [isListed, index] = ismember(objectNames, string({objects.name}));
    if ~isfield(objects, 'bytes')
        tf = isListed; % No sizes to compare: the name decides
        return
    end
    for i = reshape(find(isListed), 1, [])
        fileInfo = dir(localFiles(i));
        tf(i) = isscalar(fileInfo) && fileInfo.bytes == objects(index(i)).bytes;
    end
end
