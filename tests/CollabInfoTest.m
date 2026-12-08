classdef CollabInfoTest < matlab.unittest.TestCase
%CollabInfoTest - Tests for reading the EBRAINS collab that a project is linked to
%
%   Uses nansen.fixture.ProjectFixture from NANSEN's tests folder for a
%   temporary project, and writes the collab info file into its
%   configuration folder, as linkCollabToProject leaves it. No test
%   connects to EBRAINS or opens a dialog.
%
%   Run tests:
%       runtests('CollabInfoTest')

    properties (Constant)
        CollabName = "d-0b4a1f5e-0000-4000-8000-00000000abcd"
    end

    properties
        Project
        InfoFilePath string
    end

    methods (TestClassSetup)
        function createProject(testCase)
            testCase.addNansenTestsToPath()
            testCase.applyFixture(nansen.fixture.ProjectFixture)
            testCase.Project = nansen.getCurrentProject();
        end
    end

    methods (TestMethodSetup)
        function removeInfoFile(testCase)
            testCase.InfoFilePath = ...
                nansen.module.sharebrain.internal.getCollabInfoFilepath(testCase.Project);
            testCase.addTeardown(@() deleteIfFile(testCase.InfoFilePath))
            deleteIfFile(testCase.InfoFilePath)
        end
    end

    methods (Test)
        function testInfoFileIsInConfigurationFolder(testCase)
            filePath = nansen.module.sharebrain.internal.getCollabInfoFilepath(testCase.Project);

            testCase.verifyEqual(string(filePath), string(fullfile( ...
                testCase.Project.getConfigurationFolder(), ...
                nansen.module.sharebrain.constants.CollabInfoFilename)))
        end

        function testInfoFileOfCurrentProjectByDefault(testCase)
            testCase.verifyEqual(nansen.module.sharebrain.internal.getCollabInfoFilepath(), ...
                testCase.InfoFilePath)
        end

        function testEnsureCollabInfoReadsLinkedCollab(testCase)
            testCase.writeInfo(struct('name', testCase.CollabName, 'title', testCase.CollabName, ...
                'description', 'A dataset'))

            collabInfo = testCase.verifyWarningFree( ...
                @() nansen.module.sharebrain.internal.ensureCollabInfo(testCase.Project));

            testCase.verifyEqual(string(collabInfo.name), testCase.CollabName)
            testCase.verifyEqual(string(collabInfo.description), "A dataset")
        end

        function testNameAndTitleThatDifferWarn(testCase)
            testCase.writeInfo(struct('name', testCase.CollabName, 'title', "My dataset"))

            testCase.verifyWarning( ...
                @() nansen.module.sharebrain.internal.ensureCollabInfo(testCase.Project), ...
                "SHAREbrain:CollabInfo:NameTitleMismatch")
        end

        function testInfoWithNameOnlyIsAccepted(testCase)
            % Files written before the collab info was stored verbatim
            testCase.writeInfo(struct('name', testCase.CollabName))

            collabInfo = testCase.verifyWarningFree( ...
                @() nansen.module.sharebrain.internal.ensureCollabInfo(testCase.Project));

            testCase.verifyEqual(string(collabInfo.name), testCase.CollabName)
        end

        function testCollabNameOfProject(testCase)
            testCase.writeInfo(struct('name', testCase.CollabName))

            testCase.verifyEqual( ...
                string(nansen.module.sharebrain.internal.getCollabNameFromProject(testCase.Project)), ...
                testCase.CollabName)
        end

        function testDatasetVersionUuidDropsPrefix(testCase)
            testCase.writeInfo(struct('name', testCase.CollabName))

            uuid = nansen.module.sharebrain.internal.getDatasetVersionUuid(testCase.Project);

            testCase.verifyEqual(string(uuid), "0b4a1f5e-0000-4000-8000-00000000abcd")
        end

        function testDatasetVersionUuidOfCurrentProject(testCase)
            testCase.writeInfo(struct('name', testCase.CollabName))

            uuid = nansen.module.sharebrain.internal.getDatasetVersionUuid();

            testCase.verifyEqual(string(uuid), "0b4a1f5e-0000-4000-8000-00000000abcd")
        end
    end

    methods (Access = private)
        function writeInfo(testCase, collabInfo)
            writelines(jsonencode(collabInfo), testCase.InfoFilePath)
        end

        function addNansenTestsToPath(testCase)
        % ProjectFixture is in NANSEN's tests folder, next to its code folder
            if exist('nansen.fixture.ProjectFixture', 'class') == 8
                return
            end
            nansenFolder = string(nansen.toolboxdir());
            candidates = [fullfile(nansenFolder, "tests"), fullfile(fileparts(nansenFolder), "tests")];
            testsFolder = candidates(isfolder(fullfile(candidates, "+nansen", "+fixture")));
            testCase.assumeNotEmpty(testsFolder, "NANSEN's tests folder was not found.")
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(testsFolder(1)))
        end
    end
end

function deleteIfFile(filePath)
    if isfile(filePath)
        delete(filePath)
    end
end
