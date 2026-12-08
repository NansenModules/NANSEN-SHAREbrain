classdef UploadObjectNamesTest < matlab.unittest.TestCase
%UploadObjectNamesTest - Tests for where uploadSessionData puts a session's files in the bucket
%
%   Tests bucketObjectNames and commonFolderPrefix, which uploadSessionData
%   uses to name the bucket objects and to list the bucket. No test
%   connects to EBRAINS or needs a NANSEN project: the file paths are made
%   up and need not exist.
%
%   Run tests:
%       runtests('UploadObjectNamesTest')

    properties
        Root string
        SessionFolder string
    end

    methods (TestMethodSetup)
        function setFolders(testCase)
            testCase.Root = fullfile(filesep + "data", "processed");
            testCase.SessionFolder = fullfile(testCase.Root, "subject-1", "session-A");
        end
    end

    methods (Test)
        function testPathIsKeptRelativeToDataLocationRoot(testCase)
            files = testCase.sessionFiles(["rec.nwb", fullfile("images", "frame 1.tif")]);

            [localFiles, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder, testCase.Root);

            testCase.verifyEqual(localFiles, files(:))
            testCase.verifyEqual(objectNames, [ ...
                "data/subject-1/session-A/rec.nwb"; ...
                "data/subject-1/session-A/images/frame_1.tif"])
        end

        function testRootWithTrailingSeparator(testCase)
            files = testCase.sessionFiles("rec.nwb");

            [~, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder + filesep, testCase.Root + filesep);

            testCase.verifyEqual(objectNames, "data/subject-1/session-A/rec.nwb")
        end

        function testBucketFolderPatternIsExpanded(testCase)
            files = testCase.sessionFiles(["rec.nwb", fullfile("sub", "x.txt")]);

            [~, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder, testCase.Root, ...
                BucketFolder="/{dataLocation}/{subjectID}/ses-{sessionID}/", ...
                SubjectID="m1", SessionID="20260101", DataLocation="Processed");

            testCase.verifyEqual(objectNames, [ ...
                "data/Processed/m1/ses-20260101/rec.nwb"; ...
                "data/Processed/m1/ses-20260101/sub/x.txt"])
        end

        function testBucketFolderWithBackslashes(testCase)
            files = testCase.sessionFiles("rec.nwb");

            [~, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder, testCase.Root, BucketFolder="figure 1\cells");

            testCase.verifyEqual(objectNames, "data/figure_1/cells/rec.nwb")
        end

        function testExcludeByFileNameMatchesInEverySubfolder(testCase)
            files = testCase.sessionFiles(["a.bin", "keep.nwb", fullfile("deep", "b.bin")]);

            [localFiles, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder, testCase.Root, Exclude="*.bin");

            testCase.verifyEqual(localFiles, files(2))
            testCase.verifyEqual(objectNames, "data/subject-1/session-A/keep.nwb")
        end

        function testExcludeWithFolderMatchesRelativePath(testCase)
            files = testCase.sessionFiles([fullfile("cache", "x.mat"), "x.mat", ...
                fullfile("other", "cache", "y.mat")]);

            localFiles = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder, testCase.Root, Exclude="cache/*");

            testCase.verifyEqual(localFiles, files([2, 3])')
        end

        function testSeveralExcludePatterns(testCase)
            files = testCase.sessionFiles(["a.bin", "b.tmp", "c.nwb"]);

            localFiles = nansen.module.sharebrain.internal.bucketObjectNames( ...
                files, testCase.SessionFolder, testCase.Root, Exclude=["*.bin", "*.tmp"]);

            testCase.verifyEqual(localFiles, files(3))
        end

        function testNoFilesGivesEmptyColumns(testCase)
            [localFiles, objectNames] = nansen.module.sharebrain.internal.bucketObjectNames( ...
                strings(0, 1), testCase.SessionFolder, testCase.Root, Exclude="*.bin");

            testCase.verifyEmpty(localFiles)
            testCase.verifyEmpty(objectNames)
        end

        function testCommonFolderPrefixOfSiblings(testCase)
            prefix = nansen.module.sharebrain.internal.commonFolderPrefix( ...
                ["data/s1/a.nwb", "data/s1/sub/b.nwb"]);

            testCase.verifyEqual(prefix, "data/s1/")
        end

        function testCommonFolderPrefixStopsAtWholeFolder(testCase)
            % "data/session-1" and "data/session-2" share "data/session-",
            % which is not a folder
            prefix = nansen.module.sharebrain.internal.commonFolderPrefix( ...
                ["data/session-1/a.nwb", "data/session-2/a.nwb"]);

            testCase.verifyEqual(prefix, "data/")
        end

        function testCommonFolderPrefixOfOneName(testCase)
            prefix = nansen.module.sharebrain.internal.commonFolderPrefix("data/s1/a.nwb");

            testCase.verifyEqual(prefix, "data/s1/")
        end

        function testCommonFolderPrefixWithoutSharedFolder(testCase)
            prefix = nansen.module.sharebrain.internal.commonFolderPrefix(["a.nwb", "b/c.nwb"]);

            testCase.verifyEqual(prefix, "")
        end
    end

    methods (Access = private)
        function files = sessionFiles(testCase, relativePaths)
            files = fullfile(testCase.SessionFolder, relativePaths);
            files = reshape(string(files), 1, []);
        end
    end
end
