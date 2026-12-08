classdef BucketInfoTest < matlab.unittest.TestCase
%BucketInfoTest - Tests for the bucket info file of a cloned dataset and local file sizes
%
%   Run tests:
%       runtests('BucketInfoTest')

    properties
        Folder string
    end

    methods (TestMethodSetup)
        function createFolder(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.Folder = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
        end
    end

    methods (Test)
        function testWriteThenFindRoundTrips(testCase)
            nansen.module.sharebrain.ebrains.writeBucketInfo(testCase.Folder, "d-bucket", ...
                Prefix="shared/", DatasetVersionId="0b4a1f5e-0000-4000-8000-000000000000");

            bucketInfo = nansen.module.sharebrain.ebrains.findBucketInfo( ...
                fullfile(testCase.Folder, "file.abf"));

            testCase.verifyEqual(string(bucketInfo.bucket), "d-bucket")
            testCase.verifyEqual(string(bucketInfo.prefix), "shared/")
            testCase.verifyEqual(string(bucketInfo.datasetVersionId), "0b4a1f5e-0000-4000-8000-000000000000")
        end

        function testDefaultsAreEmptyText(testCase)
            nansen.module.sharebrain.ebrains.writeBucketInfo(testCase.Folder, "d-bucket");

            bucketInfo = jsondecode(fileread(fullfile(testCase.Folder, ...
                nansen.module.sharebrain.constants.BucketInfoFilename)));

            testCase.verifyEqual(fieldnames(bucketInfo), {'bucket'; 'prefix'; 'datasetVersionId'})
            testCase.verifyEqual(string(bucketInfo.prefix), "")
            testCase.verifyEqual(string(bucketInfo.datasetVersionId), "")
        end

        function testNearestInfoFileWins(testCase)
            % A clone inside another clone: the file's own clone decides
            innerFolder = fullfile(testCase.Folder, "inner");
            mkdir(innerFolder)
            nansen.module.sharebrain.ebrains.writeBucketInfo(testCase.Folder, "outer-bucket");
            nansen.module.sharebrain.ebrains.writeBucketInfo(innerFolder, "inner-bucket");

            [bucketInfo, cloneFolder] = nansen.module.sharebrain.ebrains.findBucketInfo( ...
                fullfile(innerFolder, "a", "file.abf"));

            testCase.verifyEqual(string(bucketInfo.bucket), "inner-bucket")
            testCase.verifyEqual(cloneFolder, innerFolder)
        end

        function testMissingFolderIsRefused(testCase)
            testCase.verifyError( ...
                @() nansen.module.sharebrain.ebrains.writeBucketInfo( ...
                    fullfile(testCase.Folder, "missing"), "d-bucket"), ...
                ?MException)
        end

        function testEmptyBucketNameIsRefused(testCase)
            testCase.verifyError( ...
                @() nansen.module.sharebrain.ebrains.writeBucketInfo(testCase.Folder, ""), ...
                ?MException)
        end

        function testLocalFileSizeInBytes(testCase)
            filePath = fullfile(testCase.Folder, "data.bin");
            fileID = fopen(filePath, "w");
            fwrite(fileID, zeros(1, 123, 'uint8'));
            fclose(fileID);

            testCase.verifyEqual(nansen.module.sharebrain.internal.fileio.getLocalFileSize(filePath), 123)
        end

        function testLocalFileSizeOfMissingFileErrors(testCase)
            testCase.verifyError( ...
                @() nansen.module.sharebrain.internal.fileio.getLocalFileSize( ...
                    fullfile(testCase.Folder, "missing.bin")), ...
                "SHAREBRAIN:FileNotFound")
        end
    end
end
