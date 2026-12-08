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
            testCase.assumeEqual(exist('nansen.internal.dependencies.readManifest', 'file'), 2, ...
                'This NANSEN version does not read dependency manifests.')

            dependencies = nansen.internal.dependencies.readManifest(testCase.ManifestPath);

            testCase.verifyEqual(unique([dependencies.ScopeId]), "nansen.module.sharebrain")
            required = dependencies([dependencies.RequirementLevel] == "required");
            testCase.verifyEqual(sort([required.Id]), ["ebrains", "omkg", "openminds"])
        end

        function testIdsDoNotClashWithOtherManifests(testCase)
            testCase.assumeEqual(exist('nansen.internal.dependencies.resolveDependencyIds', 'file'), 2, ...
                'This NANSEN version does not resolve dependency ids.')
            manifest = jsondecode(fileread(testCase.ManifestPath));
            ids = string({manifest.dependencies.id});
            ids = ids(ids ~= "");

            dependencies = nansen.internal.dependencies.resolveDependencyIds(ids);

            testCase.verifyEqual([dependencies.Id], ids)
        end

        function testRequirementsTxtListsManifestSources(testCase)
            manifest = jsondecode(fileread(testCase.ManifestPath));
            entries = manifest.dependencies;
            isToolbox = string({entries.dependencyType}) == "community-toolbox";
            sources = string({entries(isToolbox).source});

            lines = strtrim(splitlines(string(fileread(fullfile(testCase.RootFolder, "requirements.txt")))));
            lines = lines(lines ~= "" & ~startsWith(lines, "#"));

            testCase.verifyEqual(sort(lines(:)), sort(sources(:)))
        end
    end
end
