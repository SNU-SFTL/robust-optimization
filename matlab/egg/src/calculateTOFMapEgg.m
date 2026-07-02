
path = "E:\Projects\RO\Python\EggModel_RO\Raw";
cd(path)
load("egg_G_2.mat")
load 99points_ij.mat

prod_ij = total_ij;
n_well = size(prod_ij,1);

nx = 60; ny = 60; nz = 7;
well_ijk = cell([n_well,1]);
TOF4Dmap_all = zeros([nx,ny,nz,n_well]);

[TOF.i, TOF.j, TOF.di, TOF.dj, TOF.dir, TOF.sidx, TOF.num_nnz] = get_sparse_neighbors(G);
TOF.mu = 0.678 * centi * poise; % water viscosity
TOF.Ct = (7.25E-07 + 4.35e-007)/1000; % ct = cw + cr[1/Pa]
inj_ij = [23,35];
load egg_perm.mat
load realization_idx_2.mat
n_model = numel(realization_idx_2);
k = perm(G.cells.indexMap,realization_idx_2);
phi = ones(size(k))*0.2;
for im = 16:n_model %*20
    TOFI_vector = zeros([G.cells.num,n_well]); %2601*99
    for m = 1:n_well
        well_ijk{m} = [repmat(inj_ij,[7,1]),(1:7)'; prod_ij(m,1),prod_ij(m,2),7];
        wl_ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,well_ijk{m}(:,1),well_ijk{m}(:,2),well_ijk{m}(:,3))));
        ai = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        aj = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        ak = double(k(:,im) * milli * darcy * 0.1 / TOF.mu / TOF.Ct ./ phi);
        S = int32(wl_ind - 1); % a grid index starts from 0 in C++
        % TOF_vector = zeros([G.cells.num, n_well]);
        TOFI_vector(:,m) = FMM_YJ_241210_v2(ai,aj,ak,S,TOF.i,TOF.j,TOF.di,TOF.dj,TOF.sidx,TOF.num_nnz,TOF.dir,0.).^2/4/day;
    end

    for mm = 1:n_well
        TOF_full_train = zeros([nx*ny*nz, 1]);
        for idx = 1:size(TOFI_vector, 1)
            TOF_full_train(G.cells.indexMap(idx)) = TOFI_vector(idx, mm); % i 증가 후 j 증가하는 index
        end
        TOF_full_rs = reshape(TOF_full_train, [nx,ny,nz]); % 이렇게 하면 i,j 바뀌므로 90도 회전, TOF_vector를 잘 나타냄
        TOF4Dmap_all(:, :, :, mm) = TOF_full_rs; % well도 i 증가 후 j 증가하는 index
        if ismember(mm,[1,31,61])
            figure;imagesc(TOF_full_rs(:,:,7));colorbar;
        end
    end
    % figure;
    % plotCellData(G,TOF_vector,G.cells.ijk(:,3)==7,'EdgeAlpha',0)
    
    save(sprintf("TOF_Egg_model%d_99points",im),"TOF4Dmap_all");
end

%%
fn_TOFI = sprintf("TOFI_Egg_17models.mat");
fn_TOFI_7 = sprintf("TOFI_7_Egg_17models.mat");
TOFI = zeros([G.cells.num, n_model]);
TOFI_7 = zeros([2601,n_model]);
for im = 1:n_model %*20
    
    % TOFI
    well_ijk = {[repmat(inj_ij, 7, 1), (1:7)']};
    wl_ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,well_ijk{1}(:,1),well_ijk{1}(:,2),well_ijk{1}(:,3))));
    ai = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
    aj = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
    ak = double(k(:,im) * milli * darcy * 0.1 / TOF.mu / TOF.Ct ./ phi);
    S = int32(wl_ind - 1); % a grid index starts from 0 in C++
    TOFI_vector = FMM_YJ_241210_v2(ai,aj,ak,S,TOF.i,TOF.j,TOF.di,TOF.dj,TOF.sidx,TOF.num_nnz,TOF.dir,0.).^2/4/day;
    TOF_full_train = zeros([nx*ny*nz, 1]);
    for idx = 1:size(TOFI_vector, 1)
        TOF_full_train(G.cells.indexMap(idx)) = TOFI_vector(idx);
    end
    % TOFI_map = permute(reshape(TOF_full_train, [nx,ny,nz]),[2,1,3]);
    % figure; imagesc(TOFI_map(:,:,7)); colorbar
    TOFI(:,im) = TOFI_vector;
    TOFI_7(:,im) = TOFI_vector(G.cells.ijk(:,3)==7);
end
save(fn_TOFI,'TOFI');
save(fn_TOFI_7,'TOFI_7');

%% TOFall
path = "E:\Projects\RO\Python\EggModel_RO\Raw";
cd(path)
load("egg_G_2.mat")
load("active_ij.mat")

prod_ij = active_ij_m;
n_well = size(prod_ij,1);

nx = 60; ny = 60; nz = 7;
well_ijk = cell([n_well,1]);
TOF4Dmap_all = zeros([nx,ny,nz,n_well]);

[TOF.i, TOF.j, TOF.di, TOF.dj, TOF.dir, TOF.sidx, TOF.num_nnz] = get_sparse_neighbors(G);
TOF.mu = 0.678 * centi * poise; % water viscosity
TOF.Ct = (7.25E-07 + 4.35e-007)/1000; % ct = cw + cr[1/Pa]
inj_ij = [23,35];
load egg_perm.mat
load realization_idx_2.mat
n_model = numel(realization_idx_2);
k = perm(G.cells.indexMap,realization_idx_2);
phi = ones(size(k))*0.2;
for im = 1:n_model %*20
    TOFI_vector = zeros([G.cells.num,n_well]); %2601*99
    for m = 1:n_well
        well_ijk{m} = [repmat(inj_ij,[7,1]),(1:7)'; prod_ij(m,1),prod_ij(m,2),7];
        wl_ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,well_ijk{m}(:,1),well_ijk{m}(:,2),well_ijk{m}(:,3))));
        ai = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        aj = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        ak = double(k(:,im) * milli * darcy * 0.1 / TOF.mu / TOF.Ct ./ phi);
        S = int32(wl_ind - 1); % a grid index starts from 0 in C++
        % TOF_vector = zeros([G.cells.num, n_well]);
        TOFI_vector(:,m) = FMM_YJ_241210_v2(ai,aj,ak,S,TOF.i,TOF.j,TOF.di,TOF.dj,TOF.sidx,TOF.num_nnz,TOF.dir,0.).^2/4/day;
    end

    for mm = 1:n_well
        TOF_full_train = zeros([nx*ny*nz, 1]);
        for idx = 1:size(TOFI_vector, 1)
            TOF_full_train(G.cells.indexMap(idx)) = TOFI_vector(idx, mm); % i 증가 후 j 증가하는 index
        end
        TOF_full_rs = reshape(TOF_full_train, [nx,ny,nz]); % 이렇게 하면 i,j 바뀌므로 90도 회전, TOF_vector를 잘 나타냄
        TOF4Dmap_all(:, :, :, mm) = TOF_full_rs; % well도 i 증가 후 j 증가하는 index
        if ismember(mm,[1,31,61])
            figure;imagesc(TOF_full_rs(:,:,7));colorbar;
        end
    end
    % figure;
    % plotCellData(G,TOF_vector,G.cells.ijk(:,3)==7,'EdgeAlpha',0)
    
    save(sprintf("TOFall_Egg_model%d",im),"TOF4Dmap_all");
end