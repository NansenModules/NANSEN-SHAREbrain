function uploadCollectionToKnowledgeGraph(collection, options)
%uploadCollectionToKnowledgeGraph - Save a collection to the KG
%   uploadCollectionToKnowledgeGraph() saves every locally created
%   instance of the current project's openMINDS collection to the
%   Knowledge Graph space of the linked collab, then saves the
%   collection to disk. The collection is saved to disk also when a save
%   to the Knowledge Graph fails, so that it keeps the instances saved
%   before the failure. Instances that only reference an openMINDS
%   vocabulary term are skipped.
%
%   uploadCollectionToKnowledgeGraph(COLLECTION) uploads COLLECTION
%   instead of the current project's collection.
%
%   uploadCollectionToKnowledgeGraph(..., UpdateIfExists=TF) controls
%   whether instances already in the Knowledge Graph are written again.
%   The default is true.
%
%   uploadCollectionToKnowledgeGraph(..., KGSpace=SPACE) writes to SPACE
%   rather than the space of the linked collab.
%
%   Errors:
%     SHAREbrain:KnowledgeGraph:SaveFailed - An instance could not be
%                                            saved; the cause is attached.
%
%   See also nansen.module.sharebrain.metadata.createSubjects,
%   nansen.module.sharebrain.metadata.getOpenMINDSCollection

    arguments
        collection = []
        options.UpdateIfExists (1,1) logical = true
        options.KGSpace (1,1) string = nansen.module.sharebrain.metadata.getKGCollabSpace()
    end
    if isempty(collection)
        collection = nansen.module.sharebrain.metadata.getOpenMINDSCollection();
    end
    
    instances = collection.getAll();
    if isempty(instances)
        return
    end
    ids = string(cellfun(@(c) c.id, instances, 'UniformOutput', false));

    % Instances of the openMINDS vocabulary are not written
    toRemove = startsWith(ids, "https://openminds.ebrains.eu") | startsWith(ids, "https://openminds.om-i.org");
    instances(toRemove) = [];
    ids(toRemove) = [];

    % Todo: more robust. Sort places all local instances first, ensuring
    % local instances are saved first. Not robust, will not work for nested
    % instances.
    [~, sortIdx] = sort(ids);
    instances = instances(sortIdx);

    % Saving gives a new instance its Knowledge Graph id. The collection
    % is saved to disk also when a save fails, so that it keeps the ids of
    % the instances that were saved before the failure and a rerun does
    % not create them again.
    saveCollection = onCleanup(@() collection.save());

    for i = 1:numel(instances)
        isInKnowledgeGraph = startsWith(instances{i}.id, 'https://');
        if isInKnowledgeGraph && ~options.UpdateIfExists
            continue
        end
        try
            if isInKnowledgeGraph
                kgsave(instances{i}, "space", options.KGSpace)
            else
                kgsave(instances{i}, "space", options.KGSpace, "SaveMode", "Skip")
            end
        catch cause
            ME = MException('SHAREbrain:KnowledgeGraph:SaveFailed', ...
                'Saving the instance "%s" to the Knowledge Graph space "%s" failed.', ...
                instances{i}.id, options.KGSpace);
            throw(ME.addCause(cause))
        end
    end
end
