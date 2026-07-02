%% Organized Egg Model Script
% Modularized sections: initialization, data loading, computation, visualization

%% Initialization
rt_fld    = 'E:\Projects\RO\Python\EggModel_manuscript';
img_fld   = 'C:\Users\YHJ\Box\RO\figures';
addpath(genpath(rt_fld));
cd(rt_fld);

% global font_name
% global font_size
font_name = 'Times New Roman';
font_size = 18;

%% Load Grid and Active Cells
load('Raw/egg_G_2.mat');    % Loads G
nx = 60; ny = 60; nz = 7;
active_layer = nz;
active_cells = G.cells.ijk(:,3) == active_layer;
active_ij    = G.cells.ijk(active_cells,1:2);
n_active     = size(active_ij,1);
active_idx   = G.cells.indexMap(active_cells) - nx*ny*(nz-1);

%% Permeability Metrics
load('Raw/egg_perm.mat');     % Loads perm
perm_layer    = perm(G.cells.indexMap(active_cells),1);
logperm_layer = log10(perm_layer);

%% Normalized Physical Distance
injection_well    = [23,35];
dist_vec          = sqrt(sum((active_ij - injection_well).^2,2));
physical_distance = normalize(dist_vec);

%% Load NPV Data and Indices
load('models/Single/model1_0_predall.mat');  % true_NPV, pred_NPV
load('Raw/ij.mat');                          % train_ij, val_ij, total_ij

train_idx = findIndex(active_ij, train_ij);
val_idx   = findIndex(active_ij, val_ij);
test_mask([train_idx; val_idx]) = false;
test_idx  = find(test_mask);

true_NPV_m = true_NPV/1e6;
pred_NPV_m = pred_NPV/1e6;
R2_train   = get_R2(true_NPV(train_idx), pred_NPV(train_idx));
R2_val     = get_R2(true_NPV(val_idx),   pred_NPV(val_idx));
R2_test    = get_R2(true_NPV(test_idx),  pred_NPV(test_idx));

%% Scatter Plots: Training, Validation, Test
plotScatter(true_NPV_m, pred_NPV_m, train_idx, 'Training',   R2_train, font_name, font_size);
plotScatter(true_NPV_m, pred_NPV_m, val_idx,   'Validation', R2_val, font_name, font_size);
plotScatter(true_NPV_m, pred_NPV_m, test_idx,  'Test',       R2_test, font_name, font_size);

%% Identify and Plot Mispredictions
thr1 = (pred_NPV - true_NPV) > 1.3e5;
thr2 = (true_NPV>5e5) & (pred_NPV<4e5);
mispred = thr1 | thr2;
plotScatterWithOutliers(true_NPV_m, pred_NPV_m, mispred, 'Outliers', font_name, font_size);
plotMap(active_ij, mispred, 'Misprediction Locations', font_name, font_size);

%% Box-Cox Transform and TOFI Map
load('Raw/TOFI_Egg_model.mat');
TOFI_vector = TOFI(:,1);
trans_TOFI = boxcox(TOFI_vector + 1e-4);
trans_TOFI = normalize(trans_TOFI);
plotMapData(G, trans_TOFI, active_cells, 'TOFI', font_name, font_size);

%% Utility Functions
function idx = findIndex(active_ij, coords)
    [~, idx] = ismember(coords, active_ij, 'rows');
    idx(idx==0) = [];
end

function plotScatter(true_v, pred_v, idx, label, R2, font_name, font_size)
    figure; hold on; grid on; axis equal; axis tight;
    scatter(true_v(idx), pred_v(idx), 'filled');
    plot([min(true_v) max(true_v)], [min(true_v) max(true_v)], 'k--');
    legend({label, 'y=x'}, 'Location','best');
    title(sprintf('%s (R^2=%.2f)', label, R2));
    set(gca, 'FontName', font_name, 'FontSize', font_size);
end

function plotScatterWithOutliers(true_v, pred_v, mask, label, font_name, font_size)
    figure; hold on; grid on; axis equal; axis tight;
    scatter(true_v, pred_v, 'o');
    scatter(true_v(mask), pred_v(mask), 'r', 'LineWidth', 1.5);
    plot([min(true_v) max(true_v)], [min(true_v) max(true_v)], 'k--');
    legend({'Data','Outliers','y=x'}, 'Location','best');
    title(label);
    set(gca, 'FontName', font_name, 'FontSize', font_size);
end

function plotMap(active_ij, mask, titleStr, font_name, font_size)
    figure; hold on; axis equal; axis tight; grid on;
    scatter(active_ij(~mask,1), active_ij(~mask,2), 'o');
    scatter(active_ij(mask,1),  active_ij(mask,2),  'ro', 'LineWidth', 1.5);
    title(titleStr); set(gca, 'YDir','reverse');
    set(gca, 'FontName', font_name, 'FontSize', font_size);
end

function plotMapData(G, data, mask, titleStr, font_name, font_size)
    figure; plotCellData(G, data, mask, 'EdgeAlpha', 0.1);
    colorbar; set(gca, 'YDir','reverse');
    title(titleStr); axis equal; axis tight;
    set(gca, 'FontName', font_name, 'FontSize', font_size);
end

function y = normalize(x)
    y = (x - min(x)) ./ (max(x) - min(x));
end