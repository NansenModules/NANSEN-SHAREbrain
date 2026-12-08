classdef BidsFilenameTest < matlab.unittest.TestCase
%BidsFilenameTest - Tests for the BIDS naming utilities
%
%   Tests createBidsFilename and sessionFilePath. sessionFilePath gets a
%   small stand-in for a session object, so no NANSEN project is needed.
%
%   Run tests:
%       runtests('BidsFilenameTest')

    methods (Test)
        function testEntitiesAreWrittenInBidsOrder(testCase)
            entities = nansen.module.sharebrain.utility.bids.createEmptyBidsEntities();
            entities.desc = "TTX";
            entities.run = "0003";
            entities.sub = "01";
            entities.ses = "20260101L1";

            name = nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "icephys");

            testCase.verifyEqual(name, "sub-01_ses-20260101L1_run-0003_desc-TTX_icephys.nwb")
        end

        function testMissingAndEmptyEntitiesAreLeftOut(testCase)
            entities = nansen.module.sharebrain.utility.bids.createEmptyBidsEntities();
            entities.sub = "01";
            entities.task = "";

            name = nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "ecephys");

            testCase.verifyEqual(name, "sub-01_ecephys.nwb")
        end

        function testUnknownEntityGoesBeforeDesc(testCase)
            entities = struct('desc', "A", 'sub', "01", 'figure', "S3");

            name = nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "icephys");

            testCase.verifyEqual(name, "sub-01_figure-S3_desc-A_icephys.nwb")
        end

        function testNumericValueIsWrittenAsDigits(testCase)
            entities = struct('sub', 7, 'run', 12);

            name = nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "ophys", ".h5");

            testCase.verifyEqual(name, "sub-7_run-12_ophys.h5")
        end

        function testLargeNumberKeepsAllDigits(testCase)
            entities = struct('sub', 1, 'ses', 20260101);

            name = nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "ophys");

            testCase.verifyEqual(name, "sub-1_ses-20260101_ophys.nwb")
        end

        function testNumberThatIsNotWholeIsRefused(testCase)
            for value = [1.5, -1, Inf]
                testCase.verifyError( ...
                    @() nansen.module.sharebrain.utility.bids.createBidsFilename(struct('run', value), "ophys"), ...
                    "SHAREbrain:BIDS:InvalidEntityValue")
            end
        end

        function testPlusSignIsAllowedInValue(testCase)
            entities = struct('sub', "01", 'cohort', "WT+JV");

            name = nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "ecephys+icephys");

            testCase.verifyEqual(name, "sub-01_cohort-WT+JV_ecephys+icephys.nwb")
        end

        function testSeparatorInValueIsRefused(testCase)
            entities = struct('sub', "subject-01");

            testCase.verifyError( ...
                @() nansen.module.sharebrain.utility.bids.createBidsFilename(entities, "ecephys"), ...
                "SHAREbrain:BIDS:InvalidEntityValue")
        end

        function testEmptySuffixIsRefused(testCase)
            testCase.verifyError( ...
                @() nansen.module.sharebrain.utility.bids.createBidsFilename(struct('sub', "01"), ""), ...
                "SHAREbrain:BIDS:InvalidSuffix")
        end

        function testSessionFilePathUsesSessionFolder(testCase)
            % The stub, like a NANSEN session, errors for a session folder
            % that does not exist unless it is asked to create it
            session = SessionStub();

            filePath = nansen.module.sharebrain.utility.bids.sessionFilePath(session, @namingRule);

            testCase.verifyEqual(filePath, fullfile("/data/processed/s1", "sub-01_ses-1_ecephys.nwb"))
        end

        function testSessionFilePathWithRootAndSubfolder(testCase)
            session = SessionStub();

            filePath = nansen.module.sharebrain.utility.bids.sessionFilePath(session, @namingRule, ...
                Folder="root", SubfolderFcn=@(s) "figure-1");

            testCase.verifyEqual(filePath, fullfile("/data/processed", "figure-1", "sub-01_ses-1_ecephys.nwb"))
        end
    end
end

function [entities, suffix] = namingRule(~)
    entities = nansen.module.sharebrain.utility.bids.createEmptyBidsEntities();
    entities.sub = "01";
    entities.ses = "1";
    suffix = "ecephys";
end
