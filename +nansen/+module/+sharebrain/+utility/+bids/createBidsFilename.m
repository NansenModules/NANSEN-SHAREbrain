function bidsFilename = createBidsFilename(bidsEntities, bidsSuffix, fileExtension)
%createBidsFilename - BIDS-style filename from entities, a suffix and an extension
%   bidsFilename = createBidsFilename(bidsEntities, bidsSuffix) returns a
%   name such as "sub-01_ses-20260101_run-0001_icephys.nwb". bidsEntities
%   is a struct with one field per entity, as createEmptyBidsEntities
%   returns it. Entities set to missing, or to empty text, are left out.
%
%   bidsFilename = createBidsFilename(bidsEntities, bidsSuffix, EXT) uses
%   the file extension EXT instead of "nwb".
%
%   The entities are written in the order BIDS gives them: sub, ses,
%   cohort, sample, task, acq, run, recording, desc. An entity BIDS does
%   not name is written after the known ones and before desc, in the
%   order it has in the struct.
%
%   A value may hold any character except the separators "_" and "-",
%   which would make the name ambiguous to parse. A numeric value must
%   be a whole number that is not negative, and is written with all its
%   digits.
%
%   Errors:
%     SHAREbrain:BIDS:InvalidEntityValue - A value holds "_" or "-", or is
%                                          a number that is not whole.
%     SHAREbrain:BIDS:InvalidSuffix      - The suffix is empty or holds "_".
%
%   See also createEmptyBidsEntities, sessionFilePath

    arguments
        bidsEntities (1,1) struct
        bidsSuffix (1,1) string
        fileExtension (1,1) string = "nwb"
    end

    if strlength(bidsSuffix) == 0 || contains(bidsSuffix, "_")
        error("SHAREbrain:BIDS:InvalidSuffix", ...
            "The BIDS suffix must be non-empty text without ""_"", but was ""%s"".", bidsSuffix)
    end

    names = string(fieldnames(bidsEntities))';
    names = orderEntities(names);

    parts = strings(1, 0);
    for name = names
        value = toText(bidsEntities.(name));
        if ismissing(value) || strlength(value) == 0
            continue
        end
        if contains(value, ["_", "-"])
            error("SHAREbrain:BIDS:InvalidEntityValue", ...
                "The value of BIDS entity ""%s"" may not hold ""_"" or ""-"", but was ""%s"".", ...
                name, value)
        end
        parts(end+1) = name + "-" + value; %#ok<AGROW>
    end

    fileExtension = erase(fileExtension, textBoundary("start") + ".");
    bidsFilename = strjoin([parts, bidsSuffix], "_") + "." + fileExtension;
end

function names = orderEntities(names)
%orderEntities Known entities in BIDS order, unknown ones before desc
    knownOrder = ["sub", "ses", "cohort", "sample", "task", "acq", "run", "recording"];
    known = knownOrder(ismember(knownOrder, names));
    unknown = names(~ismember(names, [knownOrder, "desc"]));
    names = [known, unknown, names(names == "desc")];
end

function text = toText(value)
%toText A scalar entity value as text, or missing
    if isempty(value)
        text = string(missing);
    elseif isnumeric(value) || islogical(value)
        if ~isscalar(value) || ismissing(value)
            text = string(missing);
        elseif value ~= round(value) || value < 0 || isinf(value)
            error("SHAREbrain:BIDS:InvalidEntityValue", ...
                "A numeric BIDS entity value must be a whole number that is not negative, but was %g.", ...
                value)
        else
            text = string(sprintf('%.0f', value));
        end
    else
        text = string(value);
        if ~isscalar(text)
            error("SHAREbrain:BIDS:InvalidEntityValue", ...
                "A BIDS entity value must be a single value.")
        end
    end
end
