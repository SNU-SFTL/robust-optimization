%% Egg base-case benchmark models: predict NPV and plot maps
% Models: TOF-CNN, RSM (TOFI), RF, SVR, CMOST DE
% Standalone companion to visualize_egg_manuscript.m
clear; close all;

rt_fld   = "E:\Projects\RO\Python\EggModel_manuscript";
img_fld  = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";
cmost_fn = "C:\Users\YHJ\Box\MyBOX\Research\RO\CMOST_DE.csv";

font_name = "Times New Roman";
font_size = 9;
map_font_size = 10;
f_pos_map_legend = [100 100 230 230];

lr = 0.001;
seed = 112;
lr_str = compose("%.3g", lr);
idx_limit_de = 81;

bayes_opt = struct( ...
    'Optimizer', 'bayesopt', ...
    'ShowPlots', false, ...
    'Verbose', 0, ...
    'UseParallel', false, ...
    'MaxObjectiveEvaluations', 40, ...
    'KFold', 5, ...
    'Repartition', true, ...
    'AcquisitionFunctionName', 'expected-improvement-plus');

script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..', '..'));
addpath(fullfile(script_dir, '..', '..', 'Functions-main', 'Functions-main', 'ProjectFiles'));
addpath(fullfile(script_dir, '..', '..', 'Functions-main', 'Functions-main', 'Tools'));

cd(rt_fld)
load("Raw\egg_G_2.mat")
nz = 7;
active_ij_m = G.cells.ijk(G.cells.ijk(:,3) == nz, 1:2);
layer7 = G.cells.ijk(:,3) == 7;

load("Raw\TOFI_Egg_model.mat")
TOFI_rz1 = TOFI(:, 1);
TOFI_rz1_lyr7 = TOFI_rz1(layer7);

load(sprintf("samples_seed%d.mat", seed))
train_ij = active_ij_m(train_idx + 1, :);
val_ij   = active_ij_m(val_idx + 1, :);

%% TOF-CNN (pre-trained)
exp_name = "experiment_lhs_npvde";
fn_cnn = fullfile(rt_fld, "models", exp_name, sprintf("cnn_lr%s_seed%d_pred.mat", lr_str, seed));
S = load(fn_cnn);
true_NPV = S.true_NPV(:);
pred_cnn = S.pred_NPV(:);

m = min([true_NPV; pred_cnn], [], "all") / 1e6;
M = max([true_NPV; pred_cnn], [], "all") / 1e6;
clim_npv = [m M];

train_coords_RS = [train_ij; val_ij];
train_idx_RS = [train_idx, val_idx] + 1;
test_ij = active_ij_m;
test_NPV = true_NPV;

train_NPV_RS = true_NPV(train_idx_RS);
mean_NPV_RS = mean(train_NPV_RS);
std_NPV_RS  = std(train_NPV_RS);

x = train_coords_RS(:, 1);
y = train_coords_RS(:, 2);
z = TOFI_rz1_lyr7(train_idx_RS);

ij_cnn = active_ij_m(find(pred_cnn == max(pred_cnn), 1), :);
disp("TOF-CNN optimal ij:"), disp(ij_cnn)
plot_egg_benchmark_npv_map(G, pred_cnn, ij_cnn, clim_npv, ...
    fullfile(img_fld, 'Egg1_TOFCNNMap.png'), font_name, map_font_size, f_pos_map_legend);
plot_egg_benchmark_npv_map(G, true_NPV, ij_cnn, clim_npv, ...
    fullfile(img_fld, 'Egg1_TrueMap.png'), font_name, map_font_size, f_pos_map_legend);

%% RSM (TOFI-based, best of 9 methods)
poly = [22, 33, 44, 55];
itp = ["linear", "nearest", "natural"];
method_names = ["Poly" + string(poly), "Interp-" + itp, "Gaussian", "Lowess"];
n_methods = numel(method_names);
preds = cell(n_methods, 1);
R2_RS = zeros(n_methods, 1);

for p = 1:numel(poly)
    surface = fit([x, y], z, ['poly', num2str(poly(p))]);
    preds{p} = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, ...
        surface, "Polynomial", num2str(poly(p)), mean_NPV_RS, std_NPV_RS, false);
    R2_RS(p) = get_R2(test_NPV, preds{p});
end

for i = 1:numel(itp)
    surface = scatteredInterpolant(x, y, z, itp(i));
    idx = i + numel(poly);
    preds{idx} = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, ...
        surface, "Interpolation", itp(i), mean_NPV_RS, std_NPV_RS, false);
    R2_RS(idx) = get_R2(test_NPV, preds{idx});
end

surface = fitGaussian([x, y], z);
preds{end-1} = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, ...
    surface, "Gaussian", [], mean_NPV_RS, std_NPV_RS, false);
R2_RS(end-1) = get_R2(test_NPV, preds{end-1});

[surface, ~] = fit([x, y], z, 'lowess');
preds{end} = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, ...
    surface, "Lowess", [], mean_NPV_RS, std_NPV_RS, false);
R2_RS(end) = get_R2(test_NPV, preds{end});

[best_r2, best_idx] = max(R2_RS);
pred_rsm = preds{best_idx};
fprintf("RSM best: %s, R2 = %.4f\n", method_names(best_idx), best_r2);

ij_rsm = active_ij_m(find(pred_rsm == max(pred_rsm), 1), :);
disp("RSM optimal ij:"), disp(ij_rsm)
plot_egg_benchmark_npv_map(G, pred_rsm, ij_rsm, clim_npv, ...
    fullfile(img_fld, 'Egg1_RSM2_predMap.png'), font_name, map_font_size, f_pos_map_legend);

%% Random Forest (Bayesian hyperparameter optimization)
rng(seed);
fprintf("Tuning Random Forest hyperparameters...\n");
rf_model = fitrensemble( ...
    [x, y], z, ...
    'Method', 'Bag', ...
    'OptimizeHyperparameters', {'NumLearningCycles', ...
                                'MinLeafSize', ...
                                'MaxNumSplits', ...
                                'NumVariablesToSample'}, ...
    'HyperparameterOptimizationOptions', bayes_opt);
disp("RF best hyperparameters:"), disp(rf_model.HyperparameterOptimizationResults.XAtMinObjective);

pred_rf = predict(rf_model, test_ij) * std_NPV_RS + mean_NPV_RS;
R2_RF = get_R2(test_NPV, pred_rf);
fprintf("RF R2 = %.4f\n", R2_RF);

ij_rf = active_ij_m(find(pred_rf == max(pred_rf), 1), :);
disp("RF optimal ij:"), disp(ij_rf)
plot_egg_benchmark_npv_map(G, pred_rf, ij_rf, clim_npv, ...
    fullfile(img_fld, 'Egg1_RF_predMap.png'), font_name, map_font_size, f_pos_map_legend);

%% SVR (Bayesian hyperparameter optimization)
rng(seed);
fprintf("Tuning SVR hyperparameters...\n");
svr_model = fitrsvm( ...
    [x, y], z, ...
    'KernelFunction', 'gaussian', ...
    'Standardize', true, ...
    'OptimizeHyperparameters', {'BoxConstraint', ...
                                'KernelScale', ...
                                'Epsilon'}, ...
    'HyperparameterOptimizationOptions', bayes_opt);
disp("SVR best hyperparameters:"), disp(svr_model.HyperparameterOptimizationResults.XAtMinObjective);

pred_svr = predict(svr_model, test_ij) * std_NPV_RS + mean_NPV_RS;
R2_SVR = get_R2(test_NPV, pred_svr);
fprintf("SVR R2 = %.4f\n", R2_SVR);

ij_svr = active_ij_m(find(pred_svr == max(pred_svr), 1), :);
disp("SVR optimal ij:"), disp(ij_svr)
plot_egg_benchmark_npv_map(G, pred_svr, ij_svr, clim_npv, ...
    fullfile(img_fld, 'Egg1_SVR_predMap.png'), font_name, map_font_size, f_pos_map_legend);

%% CMOST DE
data_cmost = readtable(cmost_fn);
sub_data = data_cmost(data_cmost.index <= idx_limit_de, :);
i_coords = sub_data.i;
j_coords = sub_data.j;
npv_vals = sub_data.ExcelCal001;

[~, max_idx] = max(npv_vals);
opt_i = i_coords(max_idx);
opt_j = j_coords(max_idx);
fprintf("CMOST DE optimal ij: [%d %d]\n", opt_i, opt_j);

pred_de = NaN(size(G.cells.indexMap));
for k = 1:height(sub_data)
    match = find(G.cells.ijk(:,1) == i_coords(k) & ...
                 G.cells.ijk(:,2) == j_coords(k) & ...
                 G.cells.ijk(:,3) == 7);
    if ~isempty(match)
        pred_de(match) = npv_vals(k);
    end
end

sampled_cells = find(~isnan(pred_de));
plot_egg_benchmark_npv_map(G, pred_de, [opt_i, opt_j], clim_npv, ...
    fullfile(img_fld, sprintf('CMOST_DE_Map_Index%d.png', idx_limit_de)), ...
    font_name, map_font_size, f_pos_map_legend, sampled_cells);

fprintf("Done. Figures saved to %s\n", img_fld);

function plot_egg_benchmark_npv_map(G, npv_vals, ij, clim_range, figname, font_name, font_size, f_pos, plot_cells)
    if nargin < 9 || isempty(plot_cells)
        plot_cells = G.cells.ijk(:,3) == 7;
    end

    figure('Position', f_pos);
    hold on;
    plotCellData(G, npv_vals/1E6, plot_cells, 'EdgeAlpha', 0.1);
    h_opt = scatter(ij(1)*8-4, ij(2)*8-4, 60, 'red', 'o', 'LineWidth', 1.5, 'SizeData', 50);
    hold off;
    cb = colorbar;
    clim(clim_range);
    axis tight; axis equal; grid on; box on;
    set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', font_name);
    set(cb, 'FontSize', font_size, 'FontName', font_name);
    lgd = legend(h_opt, 'Optimal Location', 'Location', 'southoutside');
    set(lgd, 'FontName', font_name, 'FontSize', font_size);
    exportgraphics(gcf, figname, 'Resolution', 300, 'BackgroundColor', 'white');
end
