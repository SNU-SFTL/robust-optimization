function TOF_vector = calculateTOFMap2(G, well_ijk, n_well, TOF, k, phi)

    TOF_vector = zeros([G.cells.num, n_well]);

    for m = 1:n_well
        wl_ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,well_ijk{m}(:,1),well_ijk{m}(:,2),well_ijk{m}(:,3))));
        
        ai = double(k * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        aj = double(k * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        ak = double(k * milli * darcy * 0.1 / TOF.mu / TOF.Ct ./ phi);
        S = int32(wl_ind - 1); % a grid index starts from 0 in C++
        
        TOF_vector(:,m) = FMM_HJ_200921(ai,aj,ak,S,TOF.i,TOF.j,TOF.di,TOF.dj,TOF.sidx,TOF.num_nnz,TOF.dir,0.).^2/4/day;   
    end