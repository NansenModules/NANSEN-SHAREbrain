classdef DependencyManifestTest < matlab.unittest.TestCase
%DependencyManifestTest - Tests that the module's dependency manifest is valid and matches requirements.txt
%
%   Run tests:
%       runtests('DependencyManifestTest')

    properties (Constant)
        RootFolder = fileparts(fileparts(mfilename('fullpath')))
    end

    properties
        ManifestPath string
    end

    methods (TestMethodSetup)
        function findManifest(testCase)
            testCase.ManifestPath = fullfile(testCase.RootFolder, ...
                "+nansen", "+module", "+sharebrain", "dependencies.nansen.json");
        end
    end

    methods (Test)
        function testNansenReadsManifest(testCase)
            testCase.assumeNotEmpty(which('nansen.internal.dependencies.readManifest'), ...
                'This NANSEN version does not read dependency manifests.')

            dependencies = nansen.internal.dependencies.readManifest(testCase.ManifestPath);

            testCase.verifyEqual(unique([dependencies.ScopeId]), "nansen.module.sharebrain")
            required = dependencies([dependencies.RequirementLevel] == "required");
            testCase.verifyEqual(sort([required.Id]), ["ebrains", "omkg", "openminds"])
        end

        function testIdsDoNotClashWithOtherManifests(testCase)
            testCase.assumeNotEmpty(which('nansen.internal.dependencies.resolveDependencyIds'), ...
                'This NANSEN version does not resolve dependency ids.')
            entries = testCase.readEntries();
            ids = strings(1, 0);
            for i = 1:numel(entries)
                if isfield(entries{i}, 'id')
                    ids(end+1) = string(entries{i}.id); %#ok<AGROW>
                end
            end

            dependencies = nansen.internal.dependencies.resolveDependencyIds(ids);

            testCase.verifyEqual([dependencies.Id], ids)
        end

        function testRequirementsTxtListsManifestSources(testCase)
            entries = testCase.readEntries();
            sources = strings(1, 0);
            for i = 1:numel(entries)
                if entries{i}.dependencyType == "community-toolbox"
                    sources(end+1) = string(entries{i}.source); %#ok<AGROW>
                end
            end

            lines = strtrim(splitlines(string(fileread(fullfile(testCase.RootFolder, "requirements.txt")))));
            lines = lines(lines ~= "" & ~startsWith(lines, "#"));

            testCase.verifyEqual(sort(lines(:)), sort(sources(:)))
        end
    end

    methods (Access = private)
        function entries = readEntries(testCase)
        % The dependency entries as a cell array: jsondecode gives a cell
        % array when the entries have different fields
            manifest = jsondecode(fileread(testCase.ManifestPath));
            entries = manifest.dependencies;
            if isstruct(entries)
                entries = num2cell(entries);
            end
        end
    end
end
