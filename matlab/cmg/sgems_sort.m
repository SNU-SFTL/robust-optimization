function S = sgems_sort(S,str)
    p_names = S.property;
    p_ids = zeros(size(p_names));
    for ii = 1:length(p_names)
        if iscell(str)
            for ij = 1:length(str)
                p_names{ii} = strrep(p_names{ii},str{ij},'');
            end
        else
            p_names{ii} = strrep(p_names{ii},str,'');
        end
        p_ids(ii) = str2double(p_names{ii});
    end
    [~,sorted_id] = sort(p_ids);
    S.data = S.data(:,sorted_id);
    S.property = S.property(:,sorted_id);
end
