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
    
    collab_info = nansen.module.sharebrain.internal.dsc.listDatasetCollabs();

    % Parse description:
    expression = '(?<=Dataset working title: ).+?(?=\n)';
    datasetTitles = regexp([collab_info.description], expression, 'match', 'once')';

    selection = uim.dialog.searchSelectDlg(cellstr(datasetTitles), 'Select a Dataset');
    
    if isempty(selection)
        error('SHAREbrain:CollabInfo:SelectionCanceled', 'No dataset collab was selected.')
    end

    isSelection = strcmp(datasetTitles, selection);
    collabInfo = collab_info(isSelection);

    filePath = nansen.module.sharebrain.internal.getCollabInfoFilepath(project);
    utility.filewrite(filePath, jsonencode(collabInfo))
end
