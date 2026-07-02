function c_wells = get_well_data(ij_wells,w_names,G,layers,c_rocks,seed,q,w_types,cdf_a,cdf_b)
    if nargin < 6; seed = []; end;
    if nargin < 7; q = []; end;
    if nargin < 8; w_types = []; end;
    %if ~isempty(seed); rng(seed); end;
    num_wells = size(ij_wells,1);
    if nargin < 9
        cdf_a = ones(num_wells,1) * 0.95;
        cdf_b = ones(num_wells,1) * 0.05;
    end
    c_wells = cell(size(ij_wells,1),1);
    inzone_k = reshape(find(layers.type == 1),1,[]);
    for iw = 1:num_wells
        if isempty(w_names)
            c_wells{iw}.name = ['W' num2str(iw)];
        else
            if iscell(w_names)
                c_wells{iw}.name = w_names{iw};
            else
                c_wells{iw}.name = [w_names num2str(iw)];
            end
        end
        if ~isempty(q)
            c_wells{iw}.q = q(iw) * w_types(iw);
        end
        if ~isempty(w_types)
            c_wells{iw}.type = w_types(iw);
        end
        c_wells{iw}.ij = ij_wells(iw,:);
        c_wells{iw}.path.ijk = [repmat(c_wells{iw}.ij,G.cartDims(3),1) (1:G.cartDims(3))'];
        c_wells{iw}.path.ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,c_wells{iw}.path.ijk(:,1), ...
                                  c_wells{iw}.path.ijk(:,2),c_wells{iw}.path.ijk(:,3))));
        c_wells{iw}.path.len = length(c_wells{iw}.path.ind);
        
        c_wells{iw}.perf.k = inzone_k';
        
        c_wells{iw}.perf.ijk = [repmat(c_wells{iw}.ij,length(c_wells{iw}.perf.k),1) c_wells{iw}.perf.k];
        c_wells{iw}.perf.ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,c_wells{iw}.perf.ijk(:,1), ...
                                  c_wells{iw}.perf.ijk(:,2),c_wells{iw}.perf.ijk(:,3))));
        c_wells{iw}.perf.len = length(c_wells{iw}.perf.ind);
        
        tmp_cdf_high = cdf_a(iw) + cdf_b(iw)*rand(length(c_wells{iw}.path.ind),1);
        tmp_cdf = tmp_cdf_high;

        ii_r = 1;
        c_wells{iw}.path.hard = zeros(length(tmp_cdf),c_rocks{ii_r}.n_prop);
        c_wells{iw}.path.facies = ones(c_wells{iw}.path.len,1);
        for ii = 1:c_rocks{ii_r}.n_prop
            c_wells{iw}.path.hard(:,ii) = norminv(tmp_cdf,c_rocks{ii_r}.mean(ii),c_rocks{ii_r}.std(ii));
        end
    end
    clear ii_r tmp_cdf ii
end
