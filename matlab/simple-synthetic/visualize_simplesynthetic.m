nx = 61; ny = 61;
ic = 1;
f_pos = [100 100 290 290];

active_ij_m = zeros(nx*ny, 2);
index = 1;
for j = 1:ny
    for i = 1:nx
        active_ij_m(index, :) = [i, j];
        index = index + 1;
    end
end
active_idx_m = (1:nx*ny)';

k_shale = [0.001, 0.01, 0.1, 0.01];
k_sand = [100, 10, 1, 100];
highperm = 23:39;
cd("E:\Projects\RO\Python\SimpleSynthetic")
physical_distance = zeros(2601, 1);
injection_well = [31, 31]; 
for idx = 1:length(active_ij_m)
    i = active_ij_m(idx, 1);
    j = active_ij_m(idx, 2);
    physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
end
physical_distance = (physical_distance - min(physical_distance)) / (max(physical_distance) - min(physical_distance));

load("Raw\G_Simple.mat")
dx = 8; dy = 8; dz = 4;
nx = 61; ny = 61; nz = 1;
depth = 3600;

% 격자 생성
G = cartGrid([nx, ny, nz], [nx*dx, ny*dy, nz*dz]);

% 깊이에 맞춰 Z 좌표 이동
G = computeGeometry(G);
G.cells.centroids(:,3) = G.cells.centroids(:,3) + depth;
G.faces.centroids(:,3) = G.faces.centroids(:,3) + depth;
G.nodes.coords(:,3) = G.nodes.coords(:,3) + depth;
G.cells.inv_indexMap = sparse( ...
    double(G.cells.indexMap), ...
    ones(G.cells.num,1), ...
    transpose(1:G.cells.num), ...
    prod(G.cartDims), ...
    1 ...
    );
G.cells.ijk = cell(3, 1);
[G.cells.ijk{1:3}] = ind2sub(G.cartDims, G.cells.indexMap);
G.cells.ijk = [G.cells.ijk{:}];
save("Raw\G_Simple.mat","G")

pct = 3;
seed = "0";
mt = 'uniform';
mv = 'lhs';
model_name = 'Manuscript';%'addlogperm_1fc';
img_fld = "C:\Users\YHJ\Box\RO\figures_manuscript";
% Load ij
fn = sprintf("Dataset\\train_ij_%s_%dpct_%s.mat",mt,pct,seed);
load(fn)
train_coords = active_ij_m(train_1d+1,:);
seed2 = "0";
fn = sprintf("Dataset\\val_ij_%s_%dpct_%s.mat",mv,pct,seed2);
load(fn)
val_1d(4) = 573;
val_coords = active_ij_m(val_1d+1,:);

k = zeros([61,61]);
k(highperm,:) = 1;
k_v = reshape(k,[61*61,1]);

% Plot ij
figure('Position', [100 100 400 400]); hold on; axis equal; axis tight; grid on; 
xlim([1 61]); ylim([1 61])
xticks(10:10:60); yticks(10:10:60)
scatter(train_coords(:,1)-0.5,train_coords(:,2)-0.5,'red','LineWidth',1.5)
scatter(val_coords(:,1)-0.5,val_coords(:,2)-0.5,'green','x','LineWidth',1.5)
plotCellData(G,k_v,'EdgeAlpha',0.1)
legend({'Training','Validation'},'Location','southoutside')
set(gca,'YDir','reverse','Fontsize',18,'Fontname',"Times New Roman");hold off;
c = colorbar;
c.Ticks = [0 1];
c.TickLabels = ["0","1"];
figname = sprintf("%s\\ij_%dpct_%s_%s_%s_%s_onperm2.png",img_fld,pct,mt,seed,mv,seed2);
exportgraphics(gcf,figname,'Resolution',300);        
%[~, train_1d] = ismember(train_coords, active_ij_m, 'rows');
%% Visualize Input 
for idx = 4%0:2
    k = ones([61,61])*k_shale(idx);
    k(highperm,:) = k_sand(idx);
    k = reshape(k,[61*61,1]);
    logk = log10(k);
    phi = ones(size(k))*0.2;
    
    load(sprintf("Raw/TOFI_Simple_all_case%d.mat",idx))
    load(sprintf("Raw/TOF_Simple_all_case%d.mat",idx))
    trans_TOFI = boxcox(TOFI_vector+0.0001);
    trans_TOFI = (trans_TOFI - min(trans_TOFI,[],"all")) / (max(trans_TOFI,[],"all") - min(trans_TOFI,[],"all"));
    well_idx = 65;
    well_ij = active_ij_m(well_idx,:);
    TOF_vector = reshape(TOF4Dmap_all(:,:,:,well_idx),[3721,1]);
    trans_TOF = boxcox(TOF_vector+0.0001);
    %TOF_vector = (TOF_vector - min(TOF_vector,[],"all")) / (max(TOF_vector,[],"all") - min(TOF_vector,[],"all"));
    %trans_TOF = (trans_TOF - min(trans_TOF,[],"all")) / (max(trans_TOF,[],"all") - min(trans_TOF,[],"all"));
    for i = 2:5
        clf; close all;
        figure('Position', f_pos);
        switch i
            
            case 2
                plotCellData(G,TOF_vector,'EdgeAlpha',0.1)
                hold on; scatter(well_ij(1)-0.5,well_ij(2)-0.5,'red','o','LineWidth',1.5); hold off;
                figname = sprintf("%s\\TOF_Case%d.png",img_fld,idx);
            case 3
                plotCellData(G,trans_TOF,'EdgeAlpha',0.1)
                hold on; scatter(well_ij(1)-0.5,well_ij(2)-0.5,'red','o','LineWidth',1.5); hold off;
                figname = sprintf("%s\\TOF_boxcox_Case%d.png",img_fld,idx);
            % case 4
            %     plotCellData(G,k,'EdgeAlpha',0.1)
            %     figname = sprintf("%s\\Perm_Case%d_%dpct_%s_%s_%s_%s.png",img_fld,idx,pct,mt,seed,mv,seed);
            case 5
                plotCellData(G,logk,'EdgeAlpha',0.1)
                figname = sprintf("%s\\Logperm_Case%d_%dpct_%s_%s_%s_%s.png",img_fld,idx,pct,mt,seed,mv,seed);
            case 6
                plotCellData(G,trans_TOFI,'EdgeAlpha',0.1)
                figname = sprintf("%s\\TOFI_Case%d_%dpct_%s_%s_%s_%s.png",img_fld,idx,pct,mt,seed,mv,seed);
            case 7
                plotCellData(G,physical_distance,'EdgeAlpha',0.1)
                figname = sprintf("%s\\PDIST_Case%d_%dpct_%s_%s_%s_%s.png",img_fld,idx,pct,mt,seed,mv,seed);
        end
        if i ~= 1
            set(gca,'YDir','reverse','Fontsize',14,'Fontname',"Times New Roman");

        else
            set(gca,'Fontsize',14,'Fontname',"Times New Roman");
             
        end
        axis equal; axis tight; grid on; box on; colorbar;
        exportgraphics(gcf,figname,'Resolution',300);
    end
end
%% Visualize Output 
close all;
dat_fld= "E:\Projects\RO\Python\SimpleSynthetic";
cd(dat_fld)
load("Raw\NPV_SimpleSynthetic_v3.mat")

model_name = "Manuscript3";
files = dir(fullfile('models', model_name, '*move*lr*_case2_pred.mat'));

img_fld = "C:\Users\YHJ\Box\RO\figures";
cd(img_fld)
font_size = 16;

poly = [22, 33, 44,55];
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
    %clf;
    fn_full = fullfile(files(k).folder, files(k).name);
    [~, fn_base, ~] = fileparts(fn_full);
    [parent, model_name] = fileparts(files(k).folder);

    % Split: {'Case3','mt','seed','mv','seed','5pct','pred'}
    parts = split(fn_base, '_');

    % idx: Case<idx> 에서 숫자만
    pre = sscanf(parts{2}, '%s');
    lr = sscanf(parts{3}, 'lr%f');
    idx = sscanf(parts{4}, 'case%d');
    %version = sscanf(parts{1}, 'NewSS%s');
    % % 다음 네 토큰을 그대로 문자열로
    % mt   = parts{2}; 
    % seed = parts{3};
    % mv   = parts{4};
    % pct: '<pct>pct' 에서 숫자만
    % pct = sscanf(parts{6}, '%dpct');
    
    dat_tag = fn_base;
    % % 1) .mat 파일 로드
    prefix = "SS_3"+pre;
    data = load(fn_full);
    pred_NPV = data.pred_NPV;
    true_NPV = data.true_NPV;
    
    if idx == 4
        all_NPV = NPV(:,idx);
    else
        all_NPV = NPV(:,idx+1);
    end
    % 
    % % 2) cmin, cmax, R² 계산
    cmax = max([pred_NPV; true_NPV], [], 'all');
    cmin = min([pred_NPV; true_NPV], [], 'all');
    r2   = get_R2(true_NPV, pred_NPV);
    m = cmin/1e6; M = cmax/1e6;

 
    for i = 4%
        % 1:3%5
        %clf; close all;
        figure('Position', f_pos_scatter);
        pred_NPV = data.pred_NPV;
        true_NPV = data.true_NPV;
        switch i
            case 1
                x = true_NPV(train_1d+1)/1e6;
                y = pred_NPV(train_1d+1)/1e6;
                r2   = get_R2(x, y);
                plot_scatter(x,y, [], font_size, r2)
                xlim([m, M]); ylim([m, M])
                %legend({'Prediction results','y = x'}, 'Location','southoutside')
                figname = sprintf("%s\\%s_Scatter_lr%.3f_case%d_train.png",img_fld,prefix,lr,idx);
            case 2
                x = true_NPV(val_1d+1)/1e6;
                y = pred_NPV(val_1d+1)/1e6;
                r2   = get_R2(x, y);
                plot_scatter(x,y, [], font_size, r2)
                xlim([m, M]); ylim([m, M])
                %legend({'Prediction results','y = x'}, 'Location','southoutside')
                figname = sprintf("%s\\%s_Scatter_lr%.3f_case%d_val.png",img_fld,prefix,lr,idx);
            case 3
                true_NPV([train_1d+1; val_1d'+1])=[];
                pred_NPV([train_1d+1; val_1d'+1])=[];
                x = true_NPV/1e6;
                y = pred_NPV/1e6;
                r2   = get_R2(x, y);
                plot_scatter(x,y, [], font_size, r2)
                xlim([m, M]); ylim([m, M])
                %legend({'Prediction results','y = x'}, 'Location','southoutside')
                figname = sprintf("%s\\%s_Scatter_lr%.3f_case%d_test.png",img_fld,prefix,lr,idx);
                disp(files(k).name)
                disp(r2)
            case 4
                plotCellData(G,pred_NPV/1e6,'EdgeAlpha',0.1)
                clim([m M]); colorbar;
                figname = sprintf("%s\\%s_Predmap_lr%.3f_case%d.png",img_fld,prefix,lr,idx);
            case 5
                plotCellData(G,true_NPV/1E6,'EdgeAlpha',0.1)
                clim([m M]); colorbar;
                figname = sprintf("%s\\%s_Truemap_lr%.3f_case%d.png",img_fld,prefix,lr,idx);
        end
        
        set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
        grid on; box on;
        exportgraphics(gcf,figname,'Resolution',300);
    end
end
%% 
for k = 1:numel(files)
    % Response Surface
    cd(dat_fld)
    true_NPV = data.true_NPV;
    seed = "0";
    train_coords_RS = [train_coords; val_coords]; 
    train_1d_RS = double([train_1d', val_1d])+1;
    train_NPV_RS = true_NPV(train_1d_RS);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS = std(train_NPV_RS);
    train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));

    test_ij = active_ij_m;
    % test_ij(train_1d_RS,:) = [];

    test_NPV = true_NPV;
    % test_NPV(train_1d_RS) = [];

    x = train_coords_RS(:,1);
    y = train_coords_RS(:,2);
    z = train_NPV_RS_scaled;

    % Polynomial Methods
    for p = 1:length(poly)
        Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
        pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Polynomial", num2str(poly(p)), mean_NPV_RS, std_NPV_RS, false);
        preds{p,k} = pred;
        R2_RS(p,k) = get_R2(test_NPV, pred);
    end

    % Interpolation Methods
    for i = 1:length(itp)
        Surface = scatteredInterpolant(x, y, z, itp(i));
        pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Interpolation", itp(i), mean_NPV_RS, std_NPV_RS, false);
        preds{i + length(poly),k} = pred;
        R2_RS(i + length(poly),k) = get_R2(test_NPV, pred);
    end

    % Gaussian Method
    Surface = fitGaussian([x, y], z);
    pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Gaussian", [], mean_NPV_RS, std_NPV_RS, false);
    preds{end-1,k} = pred;
    R2_RS(end-1,k) = get_R2(test_NPV, pred);

    % Lowess Method
    [Surface, ~] = fit([x, y], z, 'lowess');
    pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Lowess", [], mean_NPV_RS, std_NPV_RS, false);
    preds{end,k} = pred;
    R2_RS(end,k) = get_R2(test_NPV, pred);

    % Best R2 selection
    [best_r2, best_idx] = max(R2_RS);
    best_pred = preds{best_idx,k};
    best_method_name = method_names(best_idx);

    disp(files(k).name)
    disp(best_method_name(k))
    disp(best_r2(k))

    figure('Position', f_pos);
    plotCellData(G,best_pred/1E6,'EdgeAlpha',0.1)
    colorbar; clim([m M]); 
    axis equal; axis tight; grid on; box on;
    set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
    figname = sprintf("%s\\%s_RSMMap_case%d.png",img_fld,prefix,idx);
    exportgraphics(gcf,figname,'Resolution',300);
    
    % Plot Scatter for best method
    cd(img_fld);
    figure('Position', f_pos);
    x = true_NPV(train_1d+1)/1e6;
    y = best_pred(train_1d+1)/1e6;
    plot_scatter(x, y, [], font_size, best_r2(k));
    xlabel('True NPV');
    ylabel('Predicted NPV'); 
    grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
    set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
    
    figure('Position', f_pos);
    plot_scatter(test_NPV/1e6, best_pred/1e6, [], font_size, best_r2(k));
    xlabel('True NPV');
    ylabel('Predicted NPV');
    % title(sprintf('Scatter Plot - Best Method: %s, R^2 = %.2f', best_method_name, best_r2));
    grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
    set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
    %legend({'Prediction results','y = x'}, 'Location','southoutside');

    fn_RSM = sprintf("%s\\%s_RSMScatter_case%d.png", img_fld, prefix, idx);
    exportgraphics(gcf, fn_RSM, 'Resolution', 300);
end