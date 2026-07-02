%% Get CMG GEM Results - Settings
clc; clear; close all;

rt_fld = 'D:\Projects\RO\CMG\EggModel';
en_fld = fullfile(rt_fld, 'en');
src_fld = fullfile(rt_fld, 'src');
dat_fld = fullfile(rt_fld, 'dat');
fig_fld = 'C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript'%;fullfile(rt_fld, 'fig');

cd(src_fld);
load("egg_G.mat", 'G');

all_ij = G.cells.ijk(G.cells.ijk(:,3)==7, 1:2);
n_active = size(all_ij, 1);
nx = 60; ny = 60; nz = 7;

tpl_name = "eggmodel_bimodal";

% Method table: name, i, j (best well location per method)
% methods = {'DTOFCNN', 'RSM', 'RF', 'SVR', 'noprod'};
% best_ij = [4, 39;   % tof_cnn
%            55, 25;  % RMS
%            51, 13;  % RF
%            57, 15;
%            0,0]; % SVR

methods = {'best_DTOFCNN', 'case1', 'case2'};
best_ij = [4,  39;   % case1 (DTOFCNN)
           25, 55;   % case2
           25, 25];  % case3
case_labels = ["Location 1", "Location 2", "Location 3"];
marker_colors = {'green', 'magenta', 'black'};
marker_styles = {'x', '^', '+'};
f_pos_big = [100 100 220 220];
font_size = 9;   
font_name = "times new roman";
injection_well = [23, 35];
%% Loop over methods
cd(en_fld)

for m = 1:length(methods)
    method = methods{m};
    i_best = best_ij(m, 1);
    j_best = best_ij(m, 2);

    % Build sr3 filename
    sr3_name = sprintf('%s_%s', tpl_name, method);

    % Configure report settings
    st_rpt = [];
    st_rpt.path      = en_fld;
    st_rpt.USE_ALL_TIMES = false;
    st_rpt.sr3       = true;
    st_rpt.en_ids    = 1;
    st_rpt.prop_name = 'Gas Saturation';
    st_rpt.days      = [10000];
    st_rpt.LGR       = '*OFF';
    %st_rpt.num_grids = G.cells.num;
    st_rpt.num_grids = prod(G.cartDims);

    st_rpt.data_name = sr3_name;
    st_rpt.path_exe  = 'D:\Program Files\CMG\RESULTS\2024.20\Win_x64\exe\Report.exe';

    % Extract gas saturation
    Sg = get_cmg_results(st_rpt);
    %18553*1*3
    % Sg = squeeze(Sg);
    Sg(Sg<0)=NaN;
    t_idx = size(Sg, 2);  % or 1, 2, etc.
    Sg_plot = Sg(:, t_idx);
    
    % Then plot
    % figure;
    % hold on
    % scatter(best_ij(m,1)*8-4, best_ij(m,2)*8-4,50, "red","o",LineWidth=1.5)
    % plotCellData(G, Sg_plot(G.cells.indexMap), 'EdgeAlpha', 0.1, 'EdgeColor', 'k');
    % colorbar; box on; grid on; axis tight, daspect([1 1 0.2])
    % %title(sprintf('Gas Saturation  — %s', method));
    % set(gca, 'ZDir', 'normal','YDir','reverse')
    % hold off;

    figure('Position', f_pos_big);
    t = tiledlayout(1,1, 'Padding', 'tight'); % 여백 최소화
    nexttile;
    hold on;
    plotCellData(G, Sg_plot(G.cells.indexMap), G.cells.ijk(:,3)==7, 'EdgeAlpha', 0.1);
    scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5, 'SizeData', 50)
    scatter(best_ij(m,1)*8-4, best_ij(m,2)*8-4, 120, marker_colors{m}, marker_styles{m}, 'LineWidth', 1.5)
    hold off;
    set(gca, "YDir", "reverse", "FontName", font_name, "FontSize", font_size)
    axis tight; axis equal; grid on; box on; colorbar; clim([0, 0.6]);
    legend({"", "Injection well", case_labels(m)}, "Location", "southoutside")
    % Optionally save figure
    saveas(gcf, fullfile(fig_fld, sprintf('Sg_plume_%s.png', case_labels(m))));
end



