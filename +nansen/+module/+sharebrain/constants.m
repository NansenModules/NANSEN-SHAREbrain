classdef constants
    properties (Constant)
        DataSharingCollabPrefix = "d-"
        CollabInfoFilename = "ebrains_collab_info.json"

        % Names the bucket of a dataset cloned from EBRAINS, in the root
        % folder of the clone
        BucketInfoFilename = ".ebrains-bucket.json"

        % URL Constants
        NeurosiftBaseUrl = "https://neurosift.app/?p=/nwb"
        DataProxyBaseUrl = "https://data-proxy.ebrains.eu/api/v1/"

        % Folder of the bucket that holds the uploaded data files
        BucketDataFolder = "data"
    end
end
