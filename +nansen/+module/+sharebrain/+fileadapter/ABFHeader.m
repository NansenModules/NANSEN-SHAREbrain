classdef ABFHeader < nansen.dataio.FileAdapter
%ABFHeader - File adapter that reads only the header of an Axon Binary File
%
%   sessionObject.loadData(variableName) reads the header of an ABF file
%   (versions 1 and 2), without its samples, and returns a struct with the
%   fields
%       SamplingRate    - Samples per second of each channel
%       ChannelNames    - 1 x channels string with the names of the channels
%       ChannelUnits    - 1 x channels string with the units of the channels
%       SweepCount      - Number of sweeps the file records
%       SweepStartTimes - SweepCount x 1 start time of each sweep in
%                         seconds from the start of the file, or empty when
%                         the file records none (gap-free and fixed-length
%                         ABF 1 files)
%       StartTime       - Date and time the acquisition started, as the
%                         acquisition computer's clock gave it, without a
%                         time zone; NaT when the header records no date
%       ClampMode       - "current" when the first channel is in volts,
%                         "voltage" when it is in amperes, otherwise ""
%       Header          - The header struct returned by abfload
%
%   Use it for table variables and checks that need the layout of a
%   recording, which is far cheaper than reading the samples with
%   nansen.module.sharebrain.fileadapter.ABF.
%
%   See also nansen.module.sharebrain.fileadapter.ABF

    properties (Constant)
        DataType = 'struct'
    end

    properties (Constant, Hidden, Access = protected)
        SUPPORTED_FILE_TYPES = {'abf'}
    end

    methods (Access = protected)
        function data = readData(obj, varargin)
            [~, ~, header] = abfload(obj.Filename, 'info');
            data = nansen.module.sharebrain.fileadapter.ABFHeader.summarizeHeader(header);
        end
    end

    methods (Static)
        function data = summarizeHeader(header)
        %summarizeHeader The fields this adapter returns, from an abfload header
            channelNames = reshape(strtrim(string(header.recChNames)), 1, []);
            channelUnits = reshape(strtrim(string(header.recChUnits)), 1, []);
            samplingRate = 1e6 / header.si;

            sweepCount = 1;
            if isfield(header, 'lActualEpisodes') && ~isempty(header.lActualEpisodes) ...
                    && header.lActualEpisodes > 0
                sweepCount = double(header.lActualEpisodes);
            end

            sweepStartTimes = zeros(0, 1);
            if isfield(header, 'sweepStartInPts') && numel(header.sweepStartInPts) == sweepCount
                sweepStartTimes = double(header.sweepStartInPts(:)) / samplingRate;
            end

            data = struct( ...
                'SamplingRate', samplingRate, ...
                'ChannelNames', channelNames, ...
                'ChannelUnits', channelUnits, ...
                'SweepCount', sweepCount, ...
                'SweepStartTimes', sweepStartTimes, ...
                'StartTime', startTime(header), ...
                'ClampMode', clampMode(channelUnits), ...
                'Header', header);
        end
    end
end

function value = startTime(header)
%startTime Acquisition start from the header, NaT when it records no date
    value = NaT;

    dateNumber = firstField(header, ["uFileStartDate", "lFileStartDate"]);
    if isempty(dateNumber) || dateNumber <= 0
        return
    end
    dateText = sprintf('%08d', round(dateNumber));
    value = datetime(dateText, 'InputFormat', 'yyyyMMdd');

    secondsOfDay = 0;
    milliseconds = firstField(header, "uFileStartTimeMS");
    seconds = firstField(header, "lFileStartTime");
    if ~isempty(milliseconds)
        secondsOfDay = double(milliseconds) * 1e-3;
    elseif ~isempty(seconds)
        secondsOfDay = double(seconds);
    end
    value = value + duration(0, 0, secondsOfDay);
end

function value = firstField(header, names)
%firstField Value of the first of names the header has and fills
    value = [];
    for name = names
        if isfield(header, name) && ~isempty(header.(name))
            value = double(header.(name));
            return
        end
    end
end

function mode = clampMode(units)
%clampMode Clamp mode from the unit of the recorded (first) channel
    mode = "";
    if isempty(units)
        return
    end
    unit = units(1);
    if any(unit == ["V", "mV", "uV", "µV"])
        mode = "current";
    elseif any(unit == ["A", "nA", "pA", "uA", "µA"])
        mode = "voltage";
    end
end
