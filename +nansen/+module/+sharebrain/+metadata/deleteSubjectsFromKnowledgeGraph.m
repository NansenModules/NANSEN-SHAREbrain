function deleteSubjectsFromKnowledgeGraph(collection)
%deleteSubjectsFromKnowledgeGraph - Delete subjects and their groups
%   deleteSubjectsFromKnowledgeGraph(COLLECTION) deletes every Subject
%   and every SubjectGroup of COLLECTION from the EBRAINS Knowledge
%   Graph, removes them from COLLECTION, and saves COLLECTION.
%
%   Deletion from the Knowledge Graph is permanent and is not undone by
%   reverting the local collection. An instance that was never saved to
%   the Knowledge Graph is only removed from COLLECTION. COLLECTION is
%   saved also when a deletion fails. SubjectGroups are deleted before the
%   Subjects that reference them.
%
%   See also createSubjects, getOpenMINDSCollection

    % Saved also when a deletion fails, so that the collection on disk
    % has no instance that is already gone from the Knowledge Graph
    saveCollection = onCleanup(@() collection.save());

    for type = ["SubjectGroup", "Subject"]
        instances = collection.list(type);
        for i = 1:numel(instances)
            if isInKnowledgeGraph(instances(i))
                kgdelete(instances(i).id)
            end
            collection.remove(instances(i))
        end
    end
end

function tf = isInKnowledgeGraph(instance)
%isInKnowledgeGraph True for an instance that was saved to the Knowledge Graph
%   Saving gives an instance an https id; one that was never saved has a
%   local id, and there is nothing to delete for it.
    tf = startsWith(string(instance.id), "https://");
end
