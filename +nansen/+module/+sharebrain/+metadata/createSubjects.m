function createSubjects(collection)
%createSubjects - Add the project's subjects to an openMINDS collection
%   createSubjects() adds an openminds.core.Subject to the current
%   project's openMINDS collection for every row of the project's Subject
%   table that the collection has no subject for, and saves the
%   collection. A subject is looked up by its SubjectID, which becomes the
%   lookupLabel.
%
%   createSubjects(COLLECTION) adds the subjects to COLLECTION instead.
%
%   The species of a subject is its Strain when the table gives one, which
%   must be in the collection already, and otherwise its Species. A
%   subject with a SubjectGroup that is in the collection becomes part of
%   that group, whose number of subjects is raised by one.
%
%   Errors:
%     SHAREbrain:Metadata:StrainNotFound - A subject's strain is not in
%                                          the collection.
%
%   See also getOpenMINDSCollection, deleteSubjectsFromKnowledgeGraph

    import nansen.module.sharebrain.internal.toCamelCase

    if ~nargin
        collection = nansen.module.sharebrain.metadata.getOpenMINDSCollection();
    end
        
    project = nansen.getCurrentProject();
    metaTable = project.MetaTableCatalog.getMasterMetaTable('Subject');
    subjectTable = metaTable.entries;

    for i = 1:height(subjectTable)
        
        subjectInfo = table2struct( subjectTable(i, :) );

        subjectId = subjectInfo.SubjectID;

        % Find subject from collection
        subject = collection.list('Subject', 'lookupLabel', subjectId);
        if ~isempty(subject)
            continue
        end

        % The internal identifier is the SubjectID unless the project's
        % table has a column for it
        internalIdentifier = string(subjectInfo.SubjectID);
        if hasValue(subjectInfo, 'InternalIdentifier')
            internalIdentifier = string(subjectInfo.InternalIdentifier);
        end

        omSubject = openminds.core.Subject(...
            'biologicalSex', toCamelCase(subjectInfo.BiologicalSex), ...
            'internalIdentifier', internalIdentifier, ...
            'lookupLabel', string(subjectInfo.SubjectID));

        if hasValue(subjectInfo, 'Strain')
            strain = collection.list("Strain", "name", subjectInfo.Strain);
            if isempty(strain)
                error('SHAREbrain:Metadata:StrainNotFound', ...
                    'The strain "%s" of subject "%s" does not exist in the metadata collection.', ...
                    string(subjectInfo.Strain), string(subjectId))
            end

            omSubject.species = strain;
        elseif hasValue(subjectInfo, 'Species')
            omSubject.species = toCamelCase(subjectInfo.Species);
        end

        if isfield(subjectInfo, 'SubjectGroup') && ~isempty(subjectInfo.SubjectGroup)
            key = subjectInfo.SubjectGroup;
            sg = collection.list("SubjectGroup", "lookupLabel", key);
            if ~isempty(sg)
                omSubject.isPartOf = sg;
                if isempty(sg.numberOfSubjects)
                    sg.numberOfSubjects = 1;
                else
                    sg.numberOfSubjects = sg.numberOfSubjects + 1;
                end
            end
        end
        collection.add(omSubject);
    end

    collection.save()
end

function tf = hasValue(info, name)
%hasValue True when the struct has the field and it is not empty or blank
    tf = isfield(info, name) && ~isempty(info.(name)) ...
        && ~(ischar(info.(name)) && all(isspace(info.(name)))) ...
        && ~(isstring(info.(name)) && all(strlength(strtrim(info.(name))) == 0));
end
