classdef DatasetCollabLabelsTest < matlab.unittest.TestCase
%DatasetCollabLabelsTest - Tests for the labels of the dataset collab selection list
%
%   Run tests:
%       runtests('DatasetCollabLabelsTest')

    methods (Test)
        function testLabelIsWorkingTitleAndName(testCase)
            collabs = struct('name', 'd-1', 'description', ...
                sprintf('Curation collab\nDataset working title: Sleep and waves\nContact: someone'));

            labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

            testCase.verifyEqual(labels, "Sleep and waves (d-1)")
        end

        function testOneLabelPerCollab(testCase)
            collabs = struct( ...
                'name', {'d-1', 'd-2', 'd-3'}, ...
                'description', {sprintf('Dataset working title: First\n'), ...
                                sprintf('Dataset working title: Second\r\nMore'), ...
                                "Dataset working title: Third"});

            labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

            testCase.verifyEqual(labels, ["First (d-1)"; "Second (d-2)"; "Third (d-3)"])
        end

        function testTitleOnLastLineIsRead(testCase)
            collabs = struct('name', 'd-1', 'description', 'Dataset working title: Last line');

            labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

            testCase.verifyEqual(labels, "Last line (d-1)")
        end

        function testCollabsWithSameTitleGetDifferentLabels(testCase)
            collabs = struct('name', {'d-1', 'd-2'}, ...
                'description', 'Dataset working title: Same title');

            labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

            testCase.verifyNumElements(unique(labels), 2)
        end

        function testCollabWithoutTitleIsLabelledByName(testCase)
            collabs = struct('name', {'d-1', 'd-2'}, 'description', {'No title here', []});

            labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

            testCase.verifyEqual(labels, ["d-1"; "d-2"])
        end

        function testNoCollabsGivesNoLabels(testCase)
            collabs = struct('name', {}, 'description', {});

            labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

            testCase.verifySize(labels, [0, 1])
        end
    end
end
