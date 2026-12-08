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

    % Parse name-value pairs from function input and update parameters.
    % The 1 accepts every value: the default validation refuses empty
    % values, which DataLocations, BucketFolder and Exclude are by default
    params = utility.parsenvpairs(params, 1, varargin);

% % % % % % % % % % % % % % CUSTOM CODE BLOCK % % % % % % % % % % % % % %

    if params.OnlyIncluded && isExcludedFromSharing(sessionObject)
        fprintf('Skipping %s, which is not included for sharing.\n', sessionObject.sessionID)
        return
    end

    collabInfo = nansen.module.sharebrain.internal.ensureCollabInfo();
    bucketName = collabInfo.name;

    dataLocationNames = string(params.DataLocations);
    if isempty(dataLocationNames)
        dataLocationNames = string(params.Alternative);
    end

    for dataLocationName = reshape(dataLocationNames, 1, [])
        rootFolder = string(sessionObject.getDataLocationRootDir(char(dataLocationName)));
        sessionFolder = string(sessionObject.getSessionFolder(char(dataLocationName)));

        localFiles = string(recursiveDir(char(sessionFolder), ...
            'Type', 'file', 'OutputType', 'FilePath'));
        [localFiles, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
            localFiles, sessionFolder, rootFolder, ...
            BucketFolder=string(params.BucketFolder), ...
            Exclude=string(params.Exclude), ...
            SubjectID=string(sessionObject.subjectID), ...
            SessionID=string(sessionObject.sessionID), ...
            DataLocation=dataLocationName);

        if params.SkipExisting && ~isempty(objectNames)
            isUploaded = isInBucket(bucketName, objectNames, localFiles, ...
                nansen.module.sharebrain.internal.commonFolderPrefix(objectNames));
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
