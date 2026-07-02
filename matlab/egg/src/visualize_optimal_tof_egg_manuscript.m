%% TOFI + per-location TOF maps (Egg model manuscript)
% Standalone companion to visualize_egg_manuscript.m
% 1) Single box-cox TOFI map with all optimal locations
% 2) Box-cox TOF map at each extraction well location
close all; clear;

rt_fld   = "E:\Projects\RO\Python\EggModel_manuscript";
img_fld  = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";
f_pos    = [100 100 220 220];
font_size = 9;
font_name = "Times New Roman";
nz = 7;
realization_idx = 1;
boxcox_offset = 1e-4;

% Color limits. Use [] for auto, or [cmin cmax].
tofi_clim = [];
tof_clim  = [-4 2];
% tof_clim = {[], [-3 2], []};  % per case override

injection_well = [23, 35];
best_ij = [4,  39;   % case1 (DTOFCNN)
           25, 55;   % case2
           25, 25];  % case3
case_labels = ["Location 1", "Location 2", "Location 3"];
marker_colors = {'green', 'magenta', 'black'};
marker_styles = {'x', '^', '+'};

cd(rt_fld)
load("Raw\egg_G_2.mat")
active_ij_m = G.cells.ijk(G.cells.ijk(:,3) == nz, 1:2);
layer7 = G.cells.ijk(:,3) == 7;

%% --- Combined TOFI map ---
tofi_fn = fullfile(rt_fld, "Raw", "TOFI_Egg_model.mat");
if ~isfile(tofi_fn)
    error("TOFI file not found: %s", tofi_fn);
end
load(tofi_fn, "TOFI")
TOFI_rz1  = TOFI(:, realization_idx);
TOFI_lyr7 = boxcox(TOFI_rz1(G.cells.ijk(:,3) == 7) + boxcox_offset);

figure('Position', f_pos);
hold on;
plotCellData(G, TOFI_lyr7, layer7, 'EdgeAlpha', 0.1);
scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5);
for k = 1:size(best_ij, 1)
    ij = best_ij(k, :);
    scatter(ij(1)*8-4, ij(2)*8-4, 80, marker_colors{k}, marker_styles{k}, 'LineWidth', 1.5);
end
hold off;
colorbar;
if ~isempty(tofi_clim), clim(tofi_clim); end
axis equal; axis tight; grid on; box on;
set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', font_name);
legend(["", "Injection well", case_labels], 'Location', 'southoutside');

out_fn = fullfile(img_fld, sprintf('Egg_TOFI_boxcox_optimal_locations_rz%d.png', realization_idx));
exportgraphics(gcf, out_fn, 'Resolution', 300);
fprintf("Saved %s\n", out_fn);

%% --- Per-location TOF maps ---
tof_fn = fullfile(rt_fld, "Raw", sprintf("TOFall_Egg_model%d.mat", realization_idx));
if ~isfile(tof_fn)
    error("TOF file not found: %s", tof_fn);
end
load(tof_fn, "TOF4Dmap_all")

for k = 1:size(best_ij, 1)
    ij = best_ij(k, :);
    well_idx = find(active_ij_m(:,1) == ij(1) & active_ij_m(:,2) == ij(2), 1);
    if isempty(well_idx)
        warning("No active cell for %s at ij = [%d, %d]. Skipping.", case_labels(k), ij(1), ij(2));
        continue
    end

    tof_vec  = reshape(TOF4Dmap_all(:,:,:,well_idx), [], 1);
    tof_plot = boxcox(tof_vec + boxcox_offset);
    tof_plot = tof_plot(G.cells.indexMap);

    figure('Position', f_pos);
    hold on;
    plotCellData(G, tof_plot, layer7, 'EdgeAlpha', 0.1);
    scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5);
    scatter(ij(1)*8-4, ij(2)*8-4, 80, marker_colors{k}, marker_styles{k}, 'LineWidth', 1.5);
    hold off;
    colorbar;
    if iscell(tof_clim)
        case_clim = tof_clim{k};
    else
        case_clim = tof_clim;
    end
    if ~isempty(case_clim), clim(case_clim); end
    axis equal; axis tight; grid on; box on;
    set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', font_name);
    legend(["", "Injection well", case_labels(k)], 'Location', 'southoutside');

    out_fn = fullfile(img_fld, sprintf('Egg_TOF_boxcox_%s_rz%d.png', case_labels(k), realization_idx));
    exportgraphics(gcf, out_fn, 'Resolution', 300);
    fprintf("Saved %s  (well_idx=%d, ij=[%d %d])\n", out_fn, well_idx, ij(1), ij(2));
end

for k = 1:size(best_ij, 1)
    fprintf("  %s: ij=[%d %d]\n", case_labels(k), best_ij(k,1), best_ij(k,2));
end
