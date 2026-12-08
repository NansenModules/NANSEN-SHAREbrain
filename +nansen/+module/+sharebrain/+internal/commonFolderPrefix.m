function prefix = commonFolderPrefix(names)
%commonFolderPrefix - Longest folder path that all object names start with
%   PREFIX = commonFolderPrefix(NAMES) returns the longest folder path,
%   ending in "/", that every one of the "/"-separated object NAMES starts
%   with, or "" when they share no folder. A prefix that ends partway
%   through a folder name is cut back to the last whole folder.
%
%   Listing the bucket with this prefix fetches only the objects that the
%   names can match.
%
%   See also nansen.module.sharebrain.internal.bucketObjectNames

    arguments
        names string {mustBeNonempty}
    end

    prefix = names(1);
    for name = reshape(names(2:end), 1, [])
        while ~startsWith(name, prefix)
            prefix = extractBefore(prefix, strlength(prefix));
        end
    end
    slashIndex = strfind(prefix, "/");
    if isempty(slashIndex)
        prefix = "";
    else
        prefix = extractBefore(prefix, slashIndex(end) + 1);
    end
end
