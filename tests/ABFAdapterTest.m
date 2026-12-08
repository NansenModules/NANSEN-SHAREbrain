classdef ABFAdapterTest < matlab.unittest.TestCase
%ABFAdapterTest - Tests that the ABF file adapters read a real ABF file
%
%   data/tiny_episodic.abf is an ABF 1.3 file that data/make_test_abf.py
%   writes with pyabf: 3 sweeps of 50 samples at 10 kHz on one channel in
%   mV, where sample i of sweep s is 50 * s + i - 70. The file starts on
%   3 February 2001 at 01:00:00.
%
%   Run tests:
%       runtests('ABFAdapterTest')

    properties (Constant)
        FilePath = fullfile(fileparts(mfilename('fullpath')), 'data', 'tiny_episodic.abf')
    end

    methods (Test)
        function testABFReadsSamplesOfEverySweep(testCase)
            data = nansen.module.sharebrain.fileadapter.ABF(testCase.FilePath).load();

            expected = reshape((0:149) - 70, 50, 1, 3);
            testCase.verifySize(data.Data, [50, 1, 3])
            % Samples are stored as int16, so they are a quantization step off
            testCase.verifyEqual(data.Data, expected, 'AbsTol', 0.01)
            testCase.verifyEqual(data.SamplingRate, 10000, 'RelTol', 1e-6)
            testCase.verifyEqual(data.ChannelUnits, "mV")
            testCase.verifyNumElements(data.ChannelNames, 1)
            testCase.verifyEqual(data.StartTime, datetime(2001, 2, 3, 1, 0, 0))
            testCase.verifyTrue(isscalar(data))
            testCase.verifyTrue(isstruct(data.Header))
        end

        function testABFHeaderReadsLayoutOnly(testCase)
            data = nansen.module.sharebrain.fileadapter.ABFHeader(testCase.FilePath).load();

            testCase.verifyFalse(isfield(data, 'Data'))
            testCase.verifyEqual(data.SamplingRate, 10000, 'RelTol', 1e-6)
            testCase.verifyEqual(data.SweepCount, 3)
            testCase.verifyEqual(data.ChannelUnits, "mV")
            testCase.verifyEqual(data.ClampMode, "current")
            testCase.verifyEqual(data.StartTime, datetime(2001, 2, 3, 1, 0, 0))
        end
    end
end
