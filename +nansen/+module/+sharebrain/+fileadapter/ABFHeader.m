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
%       Header          - The header struct returned by abfload, with the
%                         start date lFileStartDate added for ABF 1 files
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
            header = nansen.module.sharebrain.fileadapter.ABFHeader.addAbf1StartDate( ...
                header, obj.Filename);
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

    methods (Static, Hidden)
        function header = addAbf1StartDate(header, filePath)
        %addAbf1StartDate Add lFileStartDate, which abfload leaves out for ABF 1 files
        %   abfload reads the start date of ABF 2 files (uFileStartDate)
        %   but not that of ABF 1 files, which is the 32-bit integer at
        %   byte 20 of the file, as yyyymmdd or, in old files, yymmdd.
            if isfield(header, 'uFileStartDate') || isfield(header, 'lFileStartDate')
                return
            end
            fileID = fopen(filePath, 'r', 'ieee-le');
            if fileID == -1
                return
            end
            closeFile = onCleanup(@() fclose(fileID));
            signature = fread(fileID, [1, 4], '*char');
            if ~isequal(signature, 'ABF ') || fseek(fileID, 20, 'bof') ~= 0
                return
            end
            startDate = fread(fileID, 1, 'int32');
            if isscalar(startDate)
                header.lFileStartDate = double(startDate);
            end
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
    dateNumber = round(dateNumber);
    if dateNumber < 1e6
        % Old ABF 1 files give the year with two digits
        century = 20000000;
        if dateNumber >= 800000
            century = 19000000;
        end
        dateNumber = dateNumber + century;
    end
    try
        value = datetime(sprintf('%08d', dateNumber), 'InputFormat', 'yyyyMMdd');
    catch
        return % Not a date
    end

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
