function collabInfo = uiSelectDatasetCollab(project)
%uiSelectDatasetCollab - Select a dataset collab and link it to a project
%   collabInfo = uiSelectDatasetCollab() opens a dialog listing the
%   dataset collabs the user can access, and saves the selected collab's
%   metadata to the current project's configuration folder.
%
%   collabInfo = uiSelectDatasetCollab(PROJECT) saves it for PROJECT.
%
%   See also ensureCollabInfo, getCollabInfoFilepath

    arguments
        project (1,1) nansen.config.project.Project = nansen.getCurrentProject()
    end
    
    collabs = nansen.module.sharebrain.internal.dsc.listDatasetCollabs();

    % Every label is different, so the selected label names one collab
    labels = nansen.module.sharebrain.internal.datasetCollabLabels(collabs);

    selection = uim.dialog.searchSelectDlg(cellstr(labels), 'Select a Dataset');
    
    if isempty(selection)
        error('SHAREbrain:CollabInfo:SelectionCanceled', 'No dataset collab was selected.')
    end

    isSelection = labels == string(selection);
    if nnz(isSelection) ~= 1
        error('SHAREbrain:CollabInfo:AmbiguousSelection', ...
            'The selection "%s" matches %d dataset collabs instead of one.', ...
            strjoin(string(selection), ", "), nnz(isSelection))
    end
    collabInfo = collabs(isSelection);

    filePath = nansen.module.sharebrain.internal.getCollabInfoFilepath(project);
    utility.filewrite(filePath, jsonencode(collabInfo))
end
