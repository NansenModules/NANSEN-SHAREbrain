classdef SessionStub
%SessionStub - Stand-in for a NANSEN session object in tests
%   Answers the two folder queries sessionFilePath makes, for the data
%   location Processed only.

    methods
        function folderPath = getDataLocationRootDir(~, dataLocationName)
            assert(strcmp(dataLocationName, 'Processed'))
            folderPath = "/data/processed";
        end

        function folderPath = getSessionFolder(~, dataLocationName)
            assert(strcmp(dataLocationName, 'Processed'))
            folderPath = "/data/processed/s1";
        end
    end
end
