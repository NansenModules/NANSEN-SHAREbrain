function [localFiles, objectNames] = bucketObjectNames(localFiles, sessionFolder, rootFolder, options)
%bucketObjectNames - Bucket objects that a session's local files upload to
%   [localFiles, objectNames] = bucketObjectNames(localFiles, sessionFolder, rootFolder)
%   returns the name of the Data Proxy bucket object for each of
%   localFiles, which are files below sessionFolder. Each file keeps its
%   path relative to rootFolder, the root of the data location, below the
%   bucket's data folder (constants.BucketDataFolder). Backslashes become
%   "/" and spaces become "_".
%
%   bucketObjectNames(..., BucketFolder=PATTERN) puts each file below the
%   folder PATTERN instead, keeping its path relative to sessionFolder.
%   {subjectID}, {sessionID} and {dataLocation} in PATTERN are replaced by
%   the values of the SubjectID, SessionID and DataLocation options.
%
%   bucketObjectNames(..., Exclude=PATTERNS) leaves out the files whose path
%   relative to sessionFolder matches one of the wildcard PATTERNS. A
%   pattern without "/" also matches the file name alone, so "*.bin"
%   leaves out such files in every subfolder.
%
%   Both outputs are column vectors of strings, without the excluded files.
%
%   See also nansen.module.sharebrain.internal.commonFolderPrefix

    arguments
        localFiles string
        sessionFolder (1,1) string
        rootFolder (1,1) string
        options.BucketFolder (1,1) string = ""
        options.Exclude string = strings(1, 0)
        options.SubjectID (1,1) string = ""
        options.SessionID (1,1) string = ""
        options.DataLocation (1,1) string = ""
    end

    localFiles = reshape(localFiles, [], 1);
    relativeToSession = relativePath(localFiles, sessionFolder);

    isExcluded = matchesAny(relativeToSession, options.Exclude);
    localFiles = localFiles(~isExcluded);
    relativeToSession = relativeToSession(~isExcluded);

    if strlength(options.BucketFolder) == 0
        bucketPaths = relativePath(localFiles, rootFolder);
    else
        bucketFolder = replace(options.BucketFolder, ...
            ["{subjectID}", "{sessionID}", "{dataLocation}"], ...
            [options.SubjectID, options.SessionID, options.DataLocation]);
        bucketFolder = strip(strrep(bucketFolder, "\", "/"), "/");
        bucketPaths = bucketFolder + "/" + relativeToSession;
    end

    dataFolder = nansen.module.sharebrain.constants.BucketDataFolder;
    objectNames = dataFolder + "/" + strrep(strrep(bucketPaths, "\", "/"), " ", "_");
    objectNames = reshape(objectNames, [], 1);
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
    fileNames = regexprep(paths, ".*/", "");
    for pattern = reshape(patterns, 1, [])
        expression = "^" + regexptranslate('wildcard', pattern) + "$";
        tf = tf | isMatch(paths, expression);
        % A pattern without a folder also matches the file name alone
        if ~contains(pattern, "/")
            tf = tf | isMatch(fileNames, expression);
        end
    end
end

function tf = isMatch(texts, expression)
%isMatch True for each text that the regular expression matches
    tf = reshape(~cellfun(@isempty, regexp(cellstr(texts), expression, 'once')), size(texts));
end
