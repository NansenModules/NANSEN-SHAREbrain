classdef SessionStub
%SessionStub - Stand-in for a NANSEN session object in tests
%   Answers the two folder queries sessionFilePath makes, for the data
%   location Processed only, and has the properties uploadSessionData
%   reads before it uploads anything.
%
%   Like a NANSEN session whose folder does not exist yet,
%   getSessionFolder errors unless it is asked to create the folder.

    properties
        sessionID = 's1'
        subjectID = 'm1'
        IncludeForSharing = true
    end

    methods
        function folderPath = getDataLocationRootDir(~, dataLocationName)
            assert(strcmp(dataLocationName, 'Processed'))
            folderPath = "/data/processed";
        end

        function folderPath = getSessionFolder(~, dataLocationName, mode)
            assert(strcmp(dataLocationName, 'Processed'))
            if nargin < 3 || ~strcmp(mode, 'create')
                error('NANSEN:Session:FolderNotFound', 'The session folder does not exist.')
            end
            folderPath = "/data/processed/s1";
        end
    end
end
