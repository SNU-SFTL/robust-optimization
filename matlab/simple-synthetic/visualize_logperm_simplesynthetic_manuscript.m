%% 2D log10(permeability) map with optimal extraction location — SimpleSynthetic
% Same marker/legend rules as Egg visualize_egg_manuscript.m (Fig 13) and plume.m
close all; clear;

dat_fld = char("E:\Projects\RO\Python\SimpleSynthetic");
img_fld = char("C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript");

model_name = "Manuscript3";
lr         = 0.001;
thres      = 0.014;
case_idx   = 0;

injection_well = [31, 31];
case_label = "Location 1";
ext_color  = 'green';
ext_marker = 'x';

f_pos_map  = [100 100 230 230];
font_size  = 9;
font_name  = "Times New Roman";
perm_clim  = [-3, 2];   % log10(k); use [] for auto

k_shale   = [0.001, 0.01, 0.1, 0.01, 10, 10];
k_sand    = [100, 10, 1, 100, 10, 10];
highperm  = 23:39;
nx = 61; ny = 61;

cd(dat_fld)
load("Raw\G_Simple.mat")

active_ij_m = zeros(nx * ny, 2);
index = 1;
for j = 1:ny
    for i = 1:nx
        active_ij_m(index, :) = [i, j];
        index = index + 1;
    end
end

pred_fn = fullfile(dat_fld, 'models', model_name, ...
    sprintf('Newval_move_lr%g_case%d_pred.mat', lr, case_idx));
if ~isfile(pred_fn)
    error("Prediction file not found: %s", pred_fn);
end

pred_data = load(pred_fn);
pred_NPV  = pred_data.pred_NPV(:);
[~, opt_idx] = max(pred_NPV);
opt_ij = active_ij_m(opt_idx, :);

k2d = ones(nx, ny) * k_shale(case_idx + 1);
k2d(highperm, :) = k_sand(case_idx + 1);
logk = log10(reshape(k2d, [nx * ny, 1]));

figure('Position', f_pos_map);
hold on;
plotCellData(G, logk, 'EdgeAlpha', 0.1);
scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5);
scatter(opt_ij(1)*8-4, opt_ij(2)*8-4, 80, ext_color, ext_marker, 'LineWidth', 1.5);
hold off;
colorbar;
if ~isempty(perm_clim)
    clim(perm_clim);
end
axis equal; axis tight; grid on; box on;
set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', font_name);
legend({'', 'Injection well', 'Optimal Location'}, 'Location', 'southoutside');

out_fn = fullfile(img_fld, sprintf('SS_log10perm_case%d_%s.png', case_idx, case_label));
exportgraphics(gcf, out_fn, 'Resolution', 300);
fprintf("Case %d: opt_idx=%d, ij=[%d %d] -> %s\n", ...
    case_idx, opt_idx, opt_ij(1), opt_ij(2), out_fn);
