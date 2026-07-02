function idx = findIndices(all_ij, ij)
    [~, idx] = ismember(ij, all_ij, 'rows');
    idx = idx(idx > 0);
end