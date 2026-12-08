classdef ABFHeaderTest < matlab.unittest.TestCase
%ABFHeaderTest - Tests for the header summary of the ABF file adapters
%
%   MATLAB cannot write ABF files, so these tests give
%   ABFHeader.summarizeHeader the header structs that abfload returns for
%   ABF 1 and ABF 2 files, made up with only the fields it reads.
%   ABFAdapterTest reads a real ABF 1 file.
%
%   Run tests:
%       runtests('ABFHeaderTest')

    methods (Test)
        function testAbf2EpisodicHeader(testCase)
            header = abf2Header();

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyEqual(data.SamplingRate, 20000)
            testCase.verifyEqual(data.ChannelNames, ["IN 0", "IN 1"])
            testCase.verifyEqual(data.ChannelUnits, ["mV", "pA"])
            testCase.verifyEqual(data.SweepCount, 3)
            testCase.verifyEqual(data.SweepStartTimes, [0; 1; 2.5])
            testCase.verifyLessThan(abs(data.StartTime - datetime(2015, 9, 17, 13, 45, 30.25)), milliseconds(1))
            testCase.verifyEqual(data.ClampMode, "current")
            testCase.verifyEqual(data.Header, header)
        end

        function testAbf1Header(testCase)
            % abfload gives the start time of an ABF 1 file in seconds and
            % no start date; the adapters add lFileStartDate from the file
            header = struct( ...
                'si', 100, ...
                'recChNames', {{'Vm'; 'Im'}}, ...
                'recChUnits', {{'pA'; 'mV'}}, ...
                'lActualEpisodes', 0, ...
                'lFileStartDate', 20010203, ...
                'lFileStartTime', 3600);

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyEqual(data.SamplingRate, 10000)
            testCase.verifyEqual(data.ChannelNames, ["Vm", "Im"])
            testCase.verifyEqual(data.ChannelUnits, ["pA", "mV"])
            testCase.verifyEqual(data.ClampMode, "voltage")
            testCase.verifyLessThan(abs(data.StartTime - datetime(2001, 2, 3, 1, 0, 0)), milliseconds(1))
        end

        function testPaddedCharNamesAreTrimmed(testCase)
            header = abf2Header();
            header.recChNames = ['Vm  '; 'Im  '];
            header.recChUnits = ['pA'; 'mV'];

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyEqual(data.ChannelNames, ["Vm", "Im"])
            testCase.verifyEqual(data.ChannelUnits, ["pA", "mV"])
        end

        function testAbf1DateWithTwoDigitYear(testCase)
            header = struct('si', 100, 'recChNames', {{'Vm'}}, 'recChUnits', {{'mV'}});
            dates = [990203, 10203];
            expected = [datetime(1999, 2, 3), datetime(2001, 2, 3)];
            for i = 1:numel(dates)
                header.lFileStartDate = dates(i);

                data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

                testCase.verifyEqual(data.StartTime, expected(i))
            end
        end

        function testNumberThatIsNoDateGivesNaT(testCase)
            header = abf2Header();
            header.uFileStartDate = 20159999;

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyTrue(isnat(data.StartTime))
        end

        function testGapFreeRecordingHasOneSweepAndNoStartTimes(testCase)
            header = rmfield(abf2Header(), 'sweepStartInPts');
            header.lActualEpisodes = 0;

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyEqual(data.SweepCount, 1)
            testCase.verifySize(data.SweepStartTimes, [0, 1])
        end

        function testSweepStartsThatDoNotMatchSweepCountAreLeftOut(testCase)
            header = abf2Header();
            header.sweepStartInPts = [0; 20000];

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyEqual(data.SweepCount, 3)
            testCase.verifyEmpty(data.SweepStartTimes)
        end

        function testHeaderWithoutDateGivesNaT(testCase)
            header = rmfield(abf2Header(), {'uFileStartDate', 'uFileStartTimeMS'});

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyTrue(isnat(data.StartTime))
        end

        function testZeroDateGivesNaT(testCase)
            header = abf2Header();
            header.uFileStartDate = 0;

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyTrue(isnat(data.StartTime))
        end

        function testDateWithoutTimeStartsAtMidnight(testCase)
            header = rmfield(abf2Header(), 'uFileStartTimeMS');

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyLessThan(abs(data.StartTime - datetime(2015, 9, 17)), milliseconds(1))
        end

        function testClampModeFromFirstChannelUnit(testCase)
            units = {{'V'}, {'uV'}, {'nA'}, {'A'}, {'degC'}};
            expected = ["current", "current", "voltage", "voltage", ""];
            for i = 1:numel(units)
                header = abf2Header();
                header.recChNames = {'IN 0'};
                header.recChUnits = units{i};

                data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

                testCase.verifyEqual(data.ClampMode, expected(i), ...
                    "Unit " + string(units{i}))
            end
        end

        function testNoChannelsGivesNoClampMode(testCase)
            header = abf2Header();
            header.recChNames = {};
            header.recChUnits = {};

            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);

            testCase.verifyEqual(data.ClampMode, "")
        end
    end
end

function header = abf2Header()
%abf2Header Header of an episodic ABF 2 file with 3 sweeps at 20 kHz
    header = struct( ...
        'si', 50, ...
        'recChNames', {{'IN 0', 'IN 1'}}, ...
        'recChUnits', {{'mV', 'pA'}}, ...
        'lActualEpisodes', 3, ...
        'sweepStartInPts', [0; 20000; 50000], ...
        'uFileStartDate', 20150917, ...
        'uFileStartTimeMS', (13*3600 + 45*60 + 30.25) * 1000);
end
