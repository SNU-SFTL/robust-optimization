%% TOFI + per-location TOF map — SimpleSynthetic case 0 (box-cox)
% Standalone companion to visualize_simplesynthetic_manuscript.m
close all; clear;

dat_fld   = "E:\Projects\RO\Python\SimpleSynthetic";
img_fld   = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";
f_pos     = [100 100 230 230];
font_size = 9;
font_name = "Times New Roman";

model_name = "Manuscript3";
lr         = 0.001;
thres      = 0.014;
idx        = 0;
injection_well = [31, 31];
boxcox_offset = 1e-4;

% Extraction marker (aligned with Egg case1)
ext_color = 'green';
ext_marker = 'x';

cd(dat_fld)
load("Raw\G_Simple.mat")
nx = 61; ny = 61;
active_ij_m = zeros(nx*ny, 2);
index = 1;
for j = 1:ny
    for i = 1:nx
        active_ij_m(index, :) = [i, j];
        index = index + 1;
    end
end

pred_fn = fullfile(dat_fld, 'models', model_name, ...
    sprintf('Newval_move_lr%g_case%d_pred.mat', lr, idx));
tofi_fn = fullfile(dat_fld, 'Raw', sprintf('TOFI_Simple_all_case%d.mat', idx));
tof_fn  = fullfile(dat_fld, 'Raw', sprintf('TOF_Simple_all_case%d.mat', idx));

if ~isfile(tofi_fn), error("TOFI file not found: %s", tofi_fn); end
if ~isfile(tof_fn),  error("TOF file not found: %s", tof_fn); end
if ~isfile(pred_fn), error("Prediction file not found: %s", pred_fn); end

pred_data = load(pred_fn);
pred_NPV  = pred_data.pred_NPV(:);

max_val     = max(pred_NPV);
top_indices = find(pred_NPV >= (1 - thres) * max_val);
[~, opt_idx] = max(pred_NPV);
opt_ij = active_ij_m(opt_idx, :);

%% --- Combined TOFI map ---
load(tofi_fn, "TOFI_vector")
TOFI_map = boxcox(TOFI_vector + boxcox_offset);

figure('Position', f_pos);
hold on;
plotCellData(G, TOFI_map, 'EdgeAlpha', 0.1);
scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5);
scatter(opt_ij(1)*8-4, opt_ij(2)*8-4, 80, ext_color, ext_marker, 'LineWidth', 1.5);
hold off;
colorbar;
axis equal; axis tight; grid on; box on;
set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', font_name);
legend({"", "Injection well", "Optimal extraction well"}, 'Location', 'southoutside');

out_fn = fullfile(img_fld, sprintf('SS_TOFI_boxcox_optimal_case%d_lr%.3f.png', idx, lr));
exportgraphics(gcf, out_fn, 'Resolution', 300);
fprintf("Saved %s\n", out_fn);

%% --- TOF map at optimal extraction location ---
load(tof_fn, "TOF4Dmap_all")
TOF_map = boxcox(reshape(TOF4Dmap_all(:,:,:,opt_idx), [nx*ny, 1]) + boxcox_offset);

figure('Position', f_pos);
hold on;
plotCellData(G, TOF_map, 'EdgeAlpha', 0.1);
scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5);
scatter(opt_ij(1)*8-4, opt_ij(2)*8-4, 80, ext_color, ext_marker, 'LineWidth', 1.5);
hold off;
colorbar;
axis equal; axis tight; grid on; box on;
set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', font_name);
legend({"", "Injection well", "Optimal Location"}, 'Location', 'southoutside');

out_fn = fullfile(img_fld, sprintf('SS_TOF_boxcox_optimal_case%d_lr%.3f.png', idx, lr));
exportgraphics(gcf, out_fn, 'Resolution', 300);
fprintf("Case %d: opt_idx=%d, ij=[%d %d], n_within_thres=%d -> %s\n", ...
    idx, opt_idx, opt_ij(1), opt_ij(2), numel(top_indices), out_fn);
