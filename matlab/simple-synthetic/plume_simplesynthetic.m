%% Gas saturation plume — SimpleSynthetic (manuscript case 0)
% Same marker/legend rules as EggModel/src/plume.m
% Requires CMG sr3: {cmg_rt_fld}/En{en_id}/SimpleSynthetic{en_id}-{opt_idx}.sr3
clc; clear; close all;

dat_fld    = char("E:\Projects\RO\Python\SimpleSynthetic");
cmg_rt_fld = char("E:\Projects\RO\CMG\SimpleSynthetic\en");
fig_fld    = char("C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript");

model_name = "Manuscript3";
lr         = 0.001;
thres      = 0.014;
case_idx   = 0;
en_id      = case_idx + 1;   % CMG folder En1 for case 0
sim_days   = 50 * 365;       % match robust_optimization_simplesynthetic.m

injection_well = [31, 31];
case_label = "Location 1";
ext_color  = 'green';
ext_marker = 'x';

f_pos_big = [100 100 220 220];
font_size = 9;
font_name = "times new roman";
sg_clim   = [0, 0.6];

script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));

cd(dat_fld)
load("Raw\G_Simple.mat")
nx = 61; ny = 61; nz = 1;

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

tpl_name  = "SimpleSynthetic";
data_name = sprintf('%s%d-%d', tpl_name, en_id, opt_idx);
sr3_path  = fullfile(cmg_rt_fld, sprintf('En%d', en_id), [data_name '.sr3']);
if ~isfile(sr3_path)
    error('SR3 not found: %s', sr3_path);
end

st_rpt = [];
st_rpt.path           = cmg_rt_fld;
st_rpt.USE_ALL_TIMES  = false;
st_rpt.sr3            = true;
st_rpt.en_ids         = en_id;
st_rpt.prop_name      = 'Gas Saturation';
st_rpt.days           = sim_days;
st_rpt.LGR            = '*OFF';
st_rpt.num_grids      = nx * ny * nz;
st_rpt.data_name      = char(data_name);
st_rpt.path_exe       = char('D:\Program Files\CMG\RESULTS\2024.20\Win_x64\exe\Report.exe');

Sg = get_cmg_results(st_rpt);
Sg(Sg < 0) = NaN;
t_idx = size(Sg, 2);
Sg_plot = Sg(:, t_idx);

figure('Position', f_pos_big);
t = tiledlayout(1, 1, 'Padding', 'tight');
nexttile;
hold on;
plotCellData(G, Sg_plot(G.cells.indexMap), 'EdgeAlpha', 0.1);
scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5, 'SizeData', 50);
scatter(opt_ij(1)*8-4, opt_ij(2)*8-4, 120, ext_color, ext_marker, 'LineWidth', 1.5);
hold off;
set(gca, 'YDir', 'reverse', 'FontName', font_name, 'FontSize', font_size);
axis tight; axis equal; grid on; box on; colorbar; clim(sg_clim);
legend({'', 'Injection well', 'Optimal Location'}, 'Location', 'southoutside');

out_fn = fullfile(fig_fld, sprintf('SS_Sg_plume_case%d_%s.png', case_idx, case_label));
saveas(gcf, out_fn);
fprintf("Case %d (En%d): opt_idx=%d, ij=[%d %d] -> %s\n", ...
    case_idx, en_id, opt_idx, opt_ij(1), opt_ij(2), out_fn);
