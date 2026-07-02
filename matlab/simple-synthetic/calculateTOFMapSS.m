close all; clear
f_pos_scatter = [100 100 180 180];
f_pos_map = [100 100 230 230];
font_size = 9;
path = "E:\Projects\RO\Python\SimpleSynthetic\Raw";
img_fld = "C:\Users\YHJ\Box\RO\figures_manuscript";

cd(path)

load("G_Simple.mat")
k_sand_cases = [100,  10,  1,  100,  1, 10];
k_shale_cases = [0.001,0.01,0.1,0.01,0.01, 10];
n_model = numel(k_sand_cases);

dx = 8; dy = 8; dz = 4;
nx = 61; ny = 61; nz = 1;
depth = 3600;

k = zeros([G.cells.num, n_model]);
for i = 1:n_model
    k_ = ones([nx,ny])*k_shale_cases(i);
    k_(23:39,:) = k_sand_cases(i);
    k(:,i) = reshape(k_, [G.cells.num, 1]);
end
phi = 0.2;

total_ij = G.cells.ijk(:,1:2);
inj_ij = [31, 31];
n_well = size(total_ij,1);
well_ijk = cell([n_well,1]);
%%
TOF4Dmap_all = zeros([nx,ny,nz,n_well]);
[TOF.i, TOF.j, TOF.di, TOF.dj, TOF.dir, TOF.sidx, TOF.num_nnz] = get_sparse_neighbors(G);
TOF.mu = 0.678 * centi * poise; % water viscosity
TOF.Ct = (7.25E-07 + 4.35E-7)/1000; % ct = cw + cr[1/Pa]

for im = 1%4:n_model
    TOF_vector = zeros([G.cells.num,n_well]);
    for m = 1:n_well
        well_ijk{m} = [inj_ij, 1; total_ij(m,1),total_ij(m,2),1];
        wl_ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,well_ijk{m}(:,1),well_ijk{m}(:,2),well_ijk{m}(:,3))));
        ai = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        aj = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
        ak = double(k(:,im) * milli * darcy * 0.1 / TOF.mu / TOF.Ct ./ phi);
        S = int32(wl_ind - 1); % a grid index starts from 0 in C++
        % TOF_vector = zeros([G.cells.num, n_well]);
        TOF_vector(:,m) = FMM_YJ_241210_v2(ai,aj,ak,S,TOF.i,TOF.j,TOF.di,TOF.dj,TOF.sidx,TOF.num_nnz,TOF.dir,0.).^2/4/day;
    end

    for mm = 1:n_well
        TOF_full_train = zeros([nx*ny*nz, 1]);
        for idx = 1:size(TOF_vector, 1)
            TOF_full_train(G.cells.indexMap(idx)) = TOF_vector(idx, mm); % i 증가 후 j 증가하는 index
        end
        TOF_full_rs = reshape(TOF_full_train, [nx,ny,nz]); % 이렇게 하면 i,j 바뀌므로 90도 회전, TOF_vector를 잘 나타냄
        TOF4Dmap_all(:, :, :, mm) = TOF_full_rs; % well도 i 증가 후 j 증가하는 index
        if ismember(mm,[1, 22, 23, 31, 61])
            disp(mm); 
            
            tofvec = reshape(TOF_full_rs(:,:,1), [nx*ny,1]);
            figure('Position', f_pos_map);
            hold on; scatter(inj_ij(1)*8-4,inj_ij(2)*8-4,'red','o','LineWidth',1.5); 
            scatter(total_ij(mm,1)*8-4,total_ij(mm,2)*8-4,'green','x','LineWidth',1.5); hold off;
            plotCellData(G,tofvec,'EdgeAlpha',0.1); colorbar;
            axis equal; axis tight; grid on; 
            set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");
            colorbar;
            legend({"Injection Well","Extraction Well"},'location','southoutside')
            figname = sprintf("%s\\SS_tof_%d.png",img_fld,mm);
            exportgraphics(gcf,figname,'Resolution',300); 

            [tofvec_boxcox,lambda] = boxcox(tofvec+1e-6);
            disp(lambda)
            figure('Position', f_pos_map);
            hold on; scatter(inj_ij(1)*8-4,inj_ij(2)*8-4,'red','o','LineWidth',1.5); 
            scatter(total_ij(mm,1)*8-4,total_ij(mm,2)*8-4,'green','x','LineWidth',1.5); hold off;
            plotCellData(G,tofvec_boxcox,'EdgeAlpha',0.1); colorbar;
            axis equal; axis tight; grid on; 
            set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");
            colorbar;
            legend({"Injection Well","Extraction Well"},'location','southoutside')
            figname = sprintf("%s\\SS_tof_boxcox_%d.png",img_fld,mm);
            exportgraphics(gcf,figname,'Resolution',300); 
        end
    end
    % figure;
    % plotCellData(G,TOF_vector,G.cells.ijk(:,3)==7,'EdgeAlpha',0)
    
    % save(sprintf("TOF_Simple_all_case%d",im),"TOF4Dmap_all");
end

%%

for im = 6%4:n_model
    % TOFI
    well_ijk = {[inj_ij, 1]};
    wl_ind = full(G.cells.inv_indexMap(sub2ind(G.cartDims,well_ijk{1}(:,1),well_ijk{1}(:,2),well_ijk{1}(:,3))));
    ai = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
    aj = double(k(:,im) * milli * darcy / TOF.mu / TOF.Ct ./ phi);
    ak = double(k(:,im) * milli * darcy * 0.1 / TOF.mu / TOF.Ct ./ phi);
    S = int32(wl_ind - 1); % a grid index starts from 0 in C++
    TOFI_vector = FMM_YJ_241210_v2(ai,aj,ak,S,TOF.i,TOF.j,TOF.di,TOF.dj,TOF.sidx,TOF.num_nnz,TOF.dir,0.).^2/4/day;
    TOFI_map= reshape(TOFI_vector,[nx,ny]);
    fn_TOFI = sprintf("TOFI_Simple_all_case%d.mat",im);
    save(fn_TOFI,'TOFI_map', 'TOFI_vector');
    figure;plotCellData(G,TOFI_vector,'EdgeAlpha',0.1);colorbar;
end
