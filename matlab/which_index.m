function index = which_index(all_ij, target_ij)
    index = zeros([length(target_ij),1]);
    for i = 1:numel(target_ij(:,1))
        index(i) = find(all_ij(:,1)==target_ij(i,1) & all_ij(:,2)==target_ij(i,2));
    end
end