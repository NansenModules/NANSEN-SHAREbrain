classdef UploadSessionDataTest < matlab.unittest.TestCase
%UploadSessionDataTest - Tests for the options of the session method uploadSessionData
%
%   Uses nansen.fixture.ProjectFixture from NANSEN's tests folder for a
%   temporary project, whose data locations the method lists. The session
%   is a stub that is not included for sharing, so the method returns
%   before it connects to EBRAINS.
%
%   Run tests:
%       runtests('UploadSessionDataTest')

    methods (TestClassSetup)
        function createProject(testCase)
            testCase.addNansenTestsToPath()
            testCase.applyFixture(nansen.fixture.ProjectFixture)
        end
    end

    methods (Test)
        function testDefaultOptionsAreAccepted(testCase)
            % The NANSEN app calls a session method with its default
            % options, of which three are empty
            attributes = nansen.module.sharebrain.sessionmethod.data.SHAREBrain.uploadSessionData();
            defaultOptions = attributes.DefaultOptions;
            testCase.assertEmpty(defaultOptions.DataLocations)
            testCase.assertEmpty(defaultOptions.BucketFolder)
            testCase.assertEmpty(defaultOptions.Exclude)

            session = SessionStub();
            session.IncludeForSharing = false;

            output = evalc(['nansen.module.sharebrain.sessionmethod.data.SHAREBrain.', ...
                'uploadSessionData(session, defaultOptions)']);

            testCase.verifySubstring(output, 'not included for sharing')
        end

        function testOptionsAsNameValuePairsAreAccepted(testCase)
            session = SessionStub();
            session.IncludeForSharing = false;

            output = evalc(['nansen.module.sharebrain.sessionmethod.data.SHAREBrain.', ...
                'uploadSessionData(session, ''BucketFolder'', '''', ', ...
                '''Exclude'', {}, ''OnlyIncluded'', true)']);

            testCase.verifySubstring(output, 'not included for sharing')
        end
    end

    methods (Access = private)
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
