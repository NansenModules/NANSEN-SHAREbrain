function labels = datasetCollabLabels(collabInfo)
%datasetCollabLabels - One label per dataset collab, for a selection list
%   labels = datasetCollabLabels(collabInfo) returns a column of strings
%   with one label for each element of the struct array collabInfo, which
%   has the fields name and description. The label is the dataset's
%   working title, read from the line "Dataset working title: ..." of the
%   description, followed by the name of the collab in parentheses. A
%   collab without such a line is labelled with its name alone.
%
%   The name makes every label different, so a label selects one collab
%   also when two collabs have the same working title.
%
%   See also uiSelectDatasetCollab

    arguments
        collabInfo struct
    end

    labels = strings(numel(collabInfo), 1);
    for i = 1:numel(collabInfo)
        name = string(collabInfo(i).name);
        title = workingTitle(collabInfo(i).description);
        if strlength(title) == 0
            labels(i) = name;
        else
            labels(i) = title + " (" + name + ")";
        end
    end
end

function title = workingTitle(description)
%workingTitle The dataset working title in a collab description, or ""
    title = "";
    if isempty(description)
        return
    end
    description = char(strjoin(string(description), newline));
    match = regexp(description, '(?<=Dataset working title:)[^\r\n]*', 'match', 'once');
    title = strtrim(string(match));
end
