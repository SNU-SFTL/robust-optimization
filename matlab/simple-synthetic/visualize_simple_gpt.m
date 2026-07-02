%% Visualize Output 
dat_fld= "E:\Projects\RO\Python\SimpleSynthetic";
cd(dat_fld)
load("Raw\NPV_SimpleSynthetic_v3.mat")

model_name = "Manuscript3";
files = dir(fullfile('models', model_name, '*move*lr0.001_case1_pred.mat'));

img_fld = "C:\Users\YHJ\Box\RO\figures";
cd(img_fld)
font_size = 18;

poly = [22, 33, 44, 55];
itp = ["linear", "nearest", "natural"];

n_methods = length(poly) + length(itp) + 2; % 9개 방법
method_names = [ ...
    "Poly" + string(poly), ...
    "Interp-" + itp, ...
    "Gaussian", ...
    "Lowess"
];
preds = cell(n_methods, numel(files));
R2_RS = zeros([n_methods,numel(files)]);

for k = 1:numel(files)
    fn_full = fullfile(files(k).folder, files(k).name);
    [~, fn_base, ~] = fileparts(fn_full);

    % 파일명 파싱
    parts = split(fn_base, '_');
    pre = sscanf(parts{2}, '%s');
    lr  = sscanf(parts{3}, 'lr%f');
    idx = sscanf(parts{4}, 'case%d');

    prefix = "SS_3" + pre;
    data = load(fn_full);
    pred_NPV = data.pred_NPV;
    true_NPV = data.true_NPV;
    
    if idx == 4
        all_NPV = NPV(:,idx);
    else
        all_NPV = NPV(:,idx+1);
    end
    
    cmax = max([pred_NPV; true_NPV], [], 'all');
    cmin = min([pred_NPV; true_NPV], [], 'all');
    m = cmin/1e6; M = cmax/1e6;

    % ---- Scatter Plots (Train/Val/Test) ----
    for i = 3  % 필요 시 1:3
        figname = fullfile(img_fld, sprintf("%s_Scatter_lr%.3f_case%d_%s.png", ...
                   prefix, lr, idx, scatterTag(i)));
        makeScatter(i, true_NPV, pred_NPV, m, M, font_size, figname);
    end

    % ---- Response Surface ----
    cd(dat_fld)
    seed = "0"; %#ok<NASGU>
    train_coords_RS = [train_coords; val_coords]; 
    train_1d_RS = double([train_1d', val_1d])+1;
    train_NPV_RS = true_NPV(train_1d_RS);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS = std(train_NPV_RS);
    train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));

    test_ij = active_ij_m;
    test_NPV = true_NPV;

    x = train_coords_RS(:,1);
    y = train_coords_RS(:,2);
    z = train_NPV_RS_scaled;

    % Polynomial Methods
    for p = 1:length(poly)
        Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
        pred = predAndPlotResponseSurface(train_coords_RS, test_ij, ...
            train_NPV_RS, test_NPV, Surface, "Polynomial", num2str(poly(p)), ...
            mean_NPV_RS, std_NPV_RS, false);
        preds{p,k} = pred;
        R2_RS(p,k) = get_R2(test_NPV, pred);
    end

    % Interpolation Methods
    for i = 1:length(itp)
        Surface = scatteredInterpolant(x, y, z, itp(i));
        pred = predAndPlotResponseSurface(train_coords_RS, test_ij, ...
            train_NPV_RS, test_NPV, Surface, "Interpolation", itp(i), ...
            mean_NPV_RS, std_NPV_RS, false);
        preds{i + length(poly),k} = pred;
        R2_RS(i + length(poly),k) = get_R2(test_NPV, pred);
    end

    % Gaussian Method
    Surface = fitGaussian([x, y], z);
    pred = predAndPlotResponseSurface(train_coords_RS, test_ij, ...
        train_NPV_RS, test_NPV, Surface, "Gaussian", [], ...
        mean_NPV_RS, std_NPV_RS, false);
    preds{end-1,k} = pred;
    R2_RS(end-1,k) = get_R2(test_NPV, pred);

    % Lowess Method
    [Surface, ~] = fit([x, y], z, 'lowess');
    pred = predAndPlotResponseSurface(train_coords_RS, test_ij, ...
        train_NPV_RS, test_NPV, Surface, "Lowess", [], ...
        mean_NPV_RS, std_NPV_RS, false);
    preds{end,k} = pred;
    R2_RS(end,k) = get_R2(test_NPV, pred);

    % Best R2 selection
    [best_r2, best_idx] = max(R2_RS(:,k));
    best_pred = preds{best_idx,k};
    best_method_name = method_names(best_idx);

    disp(files(k).name)
    disp(best_method_name)
    disp(best_r2)

    % ---- Best Map ----
    figure();
    plotCellData(G,best_pred/1E6,'EdgeAlpha',0.1)
    clim([m M]); colorbar;
    axis equal; axis tight; grid on; box on;
    set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
    figname = fullfile(img_fld, sprintf("%s_RSMMap_case%d.png",prefix,idx));
    exportgraphics(gcf,figname,'Resolution',300);
    
    % ---- Best Scatter ----
    figure;
    plot_scatter(test_NPV/1e6, best_pred/1e6, [], font_size, best_r2);
    xlabel('True NPV'); ylabel('Predicted NPV');
    grid on;
    set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
    fn_RSM = fullfile(img_fld, sprintf("%s_RSMScatter_case%d.png", prefix, idx));
    exportgraphics(gcf, fn_RSM, 'Resolution', 300);
end

%% Helper Functions
function tag = scatterTag(i)
    switch i
        case 1, tag = "train";
        case 2, tag = "val";
        case 3, tag = "test";
    end
end

function makeScatter(split_id, true_NPV, pred_NPV, m, M, font_size, figname)
    switch split_id
        case 1
            x = true_NPV(train_1d+1)/1e6;
            y = pred_NPV(train_1d+1)/1e6;
        case 2
            x = true_NPV(val_1d+1)/1e6;
            y = pred_NPV(val_1d+1)/1e6;
        case 3
            mask = true(size(true_NPV));
            mask([train_1d+1; val_1d'+1]) = false;
            x = true_NPV(mask)/1e6;
            y = pred_NPV(mask)/1e6;
    end
    r2 = get_R2(x, y);
    figure;
    plot_scatter(x,y, [], font_size, r2)
    xlim([m, M]); ylim([m, M])
    set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
    axis equal; axis tight; grid on; box on;
    exportgraphics(gcf,figname,'Resolution',300);
end