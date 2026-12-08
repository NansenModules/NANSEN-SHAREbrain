function filePath = sessionFilePath(sessionObject, namingFcn, options)
%sessionFilePath - Path of a session's output file, named by the BIDS convention
%   filePath = sessionFilePath(sessionObject, namingFcn) returns the path
%   of the file in the session's folder of the Processed data location.
%   namingFcn is the project's own rule for the name: a function of the
%   session object that returns the BIDS entities and the suffix,
%
%       [bidsEntities, bidsSuffix] = namingFcn(sessionObject)
%
%   where bidsEntities starts from createEmptyBidsEntities. The name is
%   then made by createBidsFilename.
%
%   sessionFilePath(..., Extension=EXT) uses EXT instead of "nwb".
%
%   sessionFilePath(..., DataLocation=NAME) puts the file under the data
%   location NAME instead of Processed.
%
%   sessionFilePath(..., Folder="root") puts the file below the root of the
%   data location rather than in the session's own folder.
%
%   sessionFilePath(..., SubfolderFcn=FCN) puts the file in the subfolder
%   FCN(sessionObject) of that folder, for a project that groups its files,
%   for example by figure.
%
%   The file need not exist. The session's folder is created when it
%   does not exist and the data location can be written to; a subfolder
%   from SubfolderFcn is not created.
%
%   Example: Use it as the output path of NWB conversions
%       pathFcn = @(s) nansen.module.sharebrain.utility.bids.sessionFilePath( ...
%           s, @myproject.naming.bidsEntities);
%       writeNwbFile(sessionObject, 'OutputPathFcn', pathFcn)
%
%   See also createBidsFilename, createEmptyBidsEntities

    arguments
        sessionObject
        namingFcn (1,1) function_handle
        options.Extension (1,1) string = "nwb"
        options.DataLocation (1,1) string = "Processed"
        options.Folder (1,1) string {mustBeMember(options.Folder, ["session", "root"])} = "session"
        options.SubfolderFcn function_handle = function_handle.empty
    end

    [bidsEntities, bidsSuffix] = namingFcn(sessionObject);
    fileName = nansen.module.sharebrain.utility.bids.createBidsFilename( ...
        bidsEntities, bidsSuffix, options.Extension);

    if options.Folder == "root"
        folderPath = string(sessionObject.getDataLocationRootDir(char(options.DataLocation)));
    else
        % 'create' because getSessionFolder errors for a session folder
        % that does not exist, which is the case before the first file
        % of a session is written
        folderPath = string(sessionObject.getSessionFolder(char(options.DataLocation), 'create'));
    end

    if ~isempty(options.SubfolderFcn)
        folderPath = fullfile(folderPath, string(options.SubfolderFcn(sessionObject)));
    end

    filePath = fullfile(folderPath, fileName);
end
