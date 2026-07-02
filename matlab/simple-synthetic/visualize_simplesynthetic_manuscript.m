close all; clear
f_pos_scatter = [100 100 180 180];
f_pos_map = [100 100 230 230];
font_size = 9;

cd("E:\Projects\RO\Python\SimpleSynthetic")
img_fld = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";
load("Raw\G_Simple.mat")
dx = 8; dy = 8; dz = 4;
nx = 61; ny = 61; nz = 1;
depth = 3600;

% Permeability
k_shale = [0.001, 0.01, 0.1, 0.01, 10, 10];
k_sand = [100, 10, 1, 100, 10, 10];
highperm = 23:39;
k = zeros([61,61]);
k(highperm,:) = 1;
k_facies = reshape(k,[61*61,1]);

ic = 1;
k = ones([61,61])*k_shale(ic);
k(highperm,:) = k_sand(ic);
k = reshape(k,[61*61,1]);
logk = log10(k);
phi = ones(size(k))*0.2;
injection_well = [31, 31];

active_ij_m = zeros(nx*ny, 2);
index = 1;
for j = 1:ny
    for i = 1:nx
        active_ij_m(index, :) = [i, j];
        index = index + 1;
    end
end
active_idx_m = (1:nx*ny)';
model_name = 'Manuscript';
%% Fig 4. Perm map + injection well
figure('Position', f_pos_map); hold on; axis equal; axis tight; grid on; 
scatter(injection_well(1)*8-4,injection_well(2)*8-4,'red','LineWidth',1.5)
plotCellData(G,k,'EdgeAlpha',0.1)
legend({'Injection well'},'Location','southoutside')
set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");hold off;
colorbar; clim([0.001, 100])
figname = sprintf("%s\\SS_perm_inj.png",img_fld);
%exportgraphics(gcf,figname,'Resolution',300); 
%% Rel perm
% ---- Water relperm data ----
Sw  = [0.00 0.10 0.20 0.30 0.38 0.46 0.53 0.61 0.69 0.77 0.84 0.92 1.00];
krw = [0.00 0.00 0.00 0.00 0.000152 0.002439 0.012346 0.039018 0.09526 0.197531 0.36595 0.624295 1.00];

% ---- Gas relperm data ----
Sg  = [0.00 0.08 0.16 0.23 0.31 0.39 0.47 0.54 0.62 0.70];
krg = [0.00 0.00 0.000407 0.005831 0.024131 0.064892 0.140566 0.269314 0.484797 1.00];

% ---- 공통 축 만들기 (Sw vs. Sg 관계) ----
% 여기서는 Sw + Sg = 1 로 가정
Sw_fromSg = 1 - Sg;
f_pos = [100 100 400 300];
% ---- Plot ----
figure('Position',f_pos); hold on; grid on;
plot(Sw, krw, 'bo-','LineWidth',1.5,'MarkerFaceColor','b');       % water relperm
plot(Sw_fromSg, krg, 'rs-','LineWidth',1.5,'MarkerFaceColor','r'); % gas relperm (공통 Sw 축)
hold off;
xlabel('S_w');
ylabel('k_r');

axis tight; axis equal; box on; axis square;
xlim([0, 1]); ylim([0, 1])
set(gca,"FontName","Times New Roman", "FontSize",font_size-1)
legend('k_{rw} (water)','k_{rg} (gas)','Location','eastoutside');
fn = sprintf("%s\\Relperm.png",img_fld);
%exportgraphics(gcf,fn,"Resolution",300)
%% Fig 6. train/test/val
pct = 3;
seed = "0";
mt = 'uniform';
mv = 'lhs';
fn = sprintf("Dataset\\train_ij_%s_%dpct_%s.mat",mt,pct,seed);
load(fn)
train_coords = active_ij_m(train_1d+1,:);
seed2 = "0";
fn = sprintf("Dataset\\val_ij_%s_%dpct_%s.mat",mv,pct,seed2);
load(fn)
val_1d(4) = 573;
val_coords = active_ij_m(val_1d+1,:);

figure('Position', f_pos_map); hold on; axis equal; axis tight; grid on; 
scatter(train_coords(:,1)*8-4,train_coords(:,2)*8-4,'red','LineWidth',1.5,'SizeData',10)
scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','x','LineWidth',1.5,'SizeData',60)
plotCellData(G,k_facies,'EdgeAlpha',0.1)
legend({'Training','Validation'},'Location','southoutside')
set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");hold off;
c = colorbar;
c.Ticks = [0 1];
c.TickLabels = ["0","1"];
figname = sprintf("%s\\SS_trainingpoints_basecase.png",img_fld);
%exportgraphics(gcf,figname,'Resolution',300);        

%% Fig 7. Inputs
physical_distance = zeros(2601, 1);
for idx = 1:length(active_ij_m)
    i = active_ij_m(idx, 1);
    j = active_ij_m(idx, 2);
    physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
end

for idx = 0

    load(sprintf("Raw/TOFI_Simple_all_case%d.mat",idx))
    load(sprintf("Raw/TOF_Simple_all_case%d.mat",idx))
    TOFI_boxcox = boxcox(TOFI_vector+0.0001);
    well_idx = 65;
    well_ij = active_ij_m(well_idx,:);
    TOF_noboxcox = reshape(TOF4Dmap_all(:,:,:,well_idx),[3721,1]);
    TOF_boxcox = boxcox(TOF_noboxcox+0.0001);
    for i = 2
        clf; close all;
        figure('Position', f_pos_map);
        switch i    
            case 1
                hold on; 
                scatter(injection_well(1)*8-4,injection_well(2)*8-4,'red','o','LineWidth',1.5); 
                scatter(well_ij(1)*8-4,well_ij(2)*8-4,'green','x','LineWidth',1.5); hold off;
                plotCellData(G,TOF_noboxcox,'EdgeAlpha',0.1)
                figname = sprintf("%s\\SS_TOF_Case%d.png",img_fld,idx);
                legend({"Injection Well","Extraction Well"},'location','southoutside')

            case 2
                hold on; scatter(injection_well(1)*8-4,injection_well(2)*8-4,'red','o','LineWidth',1.5); 
                scatter(well_ij(1)*8-4,well_ij(2)*8-4,'green','x','LineWidth',1.5); hold off;
                plotCellData(G,TOF_boxcox,'EdgeAlpha',0.1)
                legend({"Injection Well","Extraction Well"},'location','southoutside')
                figname = sprintf("%s\\SS_TOF_boxcox_Case%d.png",img_fld,idx);
            case 3
                plotCellData(G,logk,'EdgeAlpha',0.1)
                figname = sprintf("%s\\SS_Logperm_Case%d.png",img_fld,idx);
            case 4
                plotCellData(G,TOFI_boxcox,'EdgeAlpha',0.1)
                figname = sprintf("%s\\SS_TOFI_Case%d.png",img_fld,idx);
            case 5
                plotCellData(G,physical_distance,'EdgeAlpha',0.1)
                figname = sprintf("%s\\SS_PDIST_Case%d.png",img_fld,idx);
        end

        set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");
        colorbar; axis equal; axis tight; grid on; box on; 
        %exportgraphics(gcf,figname,'Resolution',300);
    end
end
%% Fig 8. Scatter of TOF-CNN
close all;
dat_fld= "E:\Projects\RO\Python\SimpleSynthetic";
cd(dat_fld)
load("Raw\NPV_SimpleSynthetic_v3.mat")
load("Raw\NPV_SimpleSynthetic_homogeneous.mat")
img_fld = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";
model_name = "Manuscript3";
prefix = "SS";
n_opt= 10;
thres=0.014;
lrs = [0.001, 0.05, 0.01, 0.005];
clf; close all;
test_ij = active_ij_m;
for idx = 6
    lr = lrs(1);

    cd(dat_fld)
    fn = fullfile('models', model_name, sprintf('Newval_move_lr%g_case%d_pred.mat',lr,idx));
    data = load(fn);
    pred_NPV = data.pred_NPV;
    true_NPV = data.true_NPV;
    cmax = max([pred_NPV; true_NPV], [], 'all');
    cmin = min([pred_NPV; true_NPV], [], 'all');
    r2   = get_R2(true_NPV, pred_NPV);
    m = cmin; M = cmax;

    cd(img_fld)
    for i = 4:5
        pred_NPV = data.pred_NPV;
        true_NPV = data.true_NPV;
        switch i
            case 1
                figure('Position', f_pos_scatter);
                x = true_NPV(train_1d+1)/1e6;
                y = pred_NPV(train_1d+1)/1e6;
                r2   = get_R2(x, y);
                plot_scatter(x,y,[m, M], [], font_size, r2)
                xlim([m, M]); ylim([m, M])
                figname = sprintf("%s\\%s_Scatter_lr%.3f_case%d_train.png",img_fld,prefix,lr,idx);
            case 2
                figure('Position', f_pos_scatter);
                x = true_NPV(val_1d+1)/1e6;
                y = pred_NPV(val_1d+1)/1e6;
                r2   = get_R2(x, y);
                plot_scatter(x,y, [m, M],[], font_size, r2)
                xlim([m, M]); ylim([m, M])
                figname = sprintf("%s\\%s_Scatter_lr%.3f_case%d_val.png",img_fld,prefix,lr,idx);
            case 3
                figure('Position', f_pos_scatter);
                true_NPV([train_1d+1; val_1d'+1])=[];
                pred_NPV([train_1d+1; val_1d'+1])=[];
                x = true_NPV/1e6;
                y = pred_NPV/1e6;
                r2   = get_R2(x, y);
                plot_scatter(x, y, [m, M],[], font_size, r2)
                xlim([m, M]); ylim([m, M])
                figname = sprintf("%s\\%s_Scatter_lr%.3f_case%d_test.png",img_fld,prefix,lr,idx);
                % disp(files(k).name)
                % disp(r2)
            case 4
                figure('Position', f_pos_map); hold on;
                % [max_pred_val, opt_idx] = max(pred_NPV);
                % opt_loc = test_ij(opt_idx, :); % Extract X, Y coordinate of the max value
                % scatter(opt_loc(1)*8-4, opt_loc(2)*8-4, 120, 'red','LineWidth', 1.5, "SizeData",50)
                
                % [top_vals, top_indices] = maxk(pred_NPV, n_opt);
                % top_locs = test_ij(top_indices, :);
                max_val = max(pred_NPV);
                top_indices = find(pred_NPV >= (1-thres) * max_val); 
                top_locs = test_ij(top_indices, :);
                %scatter(top_locs(:,1)*8-4, top_locs(:,2)*8-4, 10, 'red', 'LineWidth', 1)

                plotCellData(G,pred_NPV,'EdgeAlpha',0.1)
                clim([m M]); colorbar; hold off;
                %legend({"Optimal Location"},"Location","southoutside")
                figname = sprintf("%s\\%s_Predmap_nolocs_lr%.3f_case%d.png",img_fld,prefix,lr,idx);
            case 5
                figure('Position', f_pos_map);hold on;
                % [max_pred_val, opt_idx] = max(pred_NPV);
                % opt_loc = test_ij(opt_idx, :); % Extract X, Y coordinate of the max value
                % scatter(opt_loc(1)*8-4, opt_loc(2)*8-4, 120, 'red','LineWidth', 1.5, "SizeData",50)
                
                % [top_vals, top_indices] = maxk(true_NPV, n_opt);
                % top_locs = test_ij(top_indices, :);
                
                max_val = max(true_NPV);
                top_indices = find(true_NPV >= (1-thres) * max_val); 
                top_locs = test_ij(top_indices, :);
                %scatter(top_locs(:,1)*8-4, top_locs(:,2)*8-4, 10, 'red', 'LineWidth', 1)

                plotCellData(G,true_NPV,'EdgeAlpha',0.1)
                clim([m M]); colorbar; hold off;
                %legend({"Optimal Location"},"Location","southoutside")
                figname = sprintf("%s\\%s_Truemap_nolocs_lr%.3f_case%d.png",img_fld,prefix,lr,idx);
        end
        
        set(gca,'FontSize',font_size,'FontName',"Times New Roman");
        grid on; box on; axis tight; axis equal;
       exportgraphics(gcf,figname,'Resolution',300);
    end
end

%% Fig 9 & 11. Response Surface
poly = [22, 33, 44,55];
itp = ["linear", "nearest", "natural"];
cd("E:\Projects\RO\Python\SimpleSynthetic")
load("Raw\NPV_SimpleSynthetic_homogeneous.mat")
scale_m = min(NPV,[],"all");
scale_M = max(NPV,[],"all");
n_methods = length(poly) + length(itp) + 2; % 9개 방법
method_names = [ ...
    "Poly" + string(poly), ...
    "Interp-" + itp, ...
    "Gaussian", ...
    "Lowess"
];
preds = cell(n_methods, 3);
R2_RS = zeros([n_methods,3]);
rng(1004)
for idx = 6
    
    % lr = lrs(1);
    % cd(dat_fld)
    % fn = fullfile('models', model_name, sprintf('Newval_move_lr%g_case%d_pred.mat',lr,idx));
    % data = load(fn);
    % if idx==6
    %     true_NPV = data.true_NPV*1E6;
    %     pred_NPV = backtrans_NPV(data.pred_NPV,scale_m, scale_M)*1E6;
    % else
    %     true_NPV = data.true_NPV;
    %     pred_NPV = backtrans_NPV(data.pred_NPV,scale_m, scale_M);
    % end
    % cmax = max([true_NPV], [], 'all');
    % cmin = min([true_NPV], [], 'all');
    % r2   = get_R2(true_NPV, pred_NPV);
    % m = cmin/1e6; 
    % M = cmax/1e6;
    % 
    % seed = "0";
    % train_coords_RS = [train_coords; val_coords]; 
    % train_1d_RS = double([train_1d', val_1d])+1;
    % train_NPV_RS = true_NPV(train_1d_RS);
    % mean_NPV_RS = mean(train_NPV_RS);
    % std_NPV_RS = std(train_NPV_RS);
    % train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));
    % 
    % test_ij = active_ij_m;
    % % test_ij(train_1d_RS,:) = [];
    % 
    % test_NPV = true_NPV;
    % % test_NPV(train_1d_RS) = [];
    % 
    % x = train_coords_RS(:,1);
    % y = train_coords_RS(:,2);
    % z = train_NPV_RS_scaled;
    % 
    % % Polynomial Methods
    % for p = 1:length(poly)
    %     Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
    %     pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Polynomial", num2str(poly(p)), mean_NPV_RS, std_NPV_RS, false);
    %     preds{p,idx+1} = pred;
    %     R2_RS(p,idx+1) = get_R2(test_NPV, pred);
    % end
    % 
    % % Interpolation Methods
    % for i = 1:length(itp)
    %     Surface = scatteredInterpolant(x, y, z, itp(i));
    %     pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Interpolation", itp(i), mean_NPV_RS, std_NPV_RS, false);
    %     preds{i + length(poly),idx+1} = pred;
    %     R2_RS(i + length(poly),idx+1) = get_R2(test_NPV, pred);
    % end
    % 
    % % Gaussian Method
    % Surface = fitGaussian([x, y], z);
    % pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Gaussian", [], mean_NPV_RS, std_NPV_RS, false);
    % preds{end-1,idx+1} = pred;
    % R2_RS(end-1,idx+1) = get_R2(test_NPV, pred);
    % 
    % % Lowess Method
    % [Surface, ~] = fit([x, y], z, 'lowess');
    % pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Lowess", [], mean_NPV_RS, std_NPV_RS, false);
    % preds{end,idx+1} = pred;
    % R2_RS(end,idx+1) = get_R2(test_NPV, pred);
    % 
    % % Best R2 selection
    % [best_r2, best_idx] = max(R2_RS);
    % best_pred = preds{best_idx(end),idx+1};
    % best_method_name = method_names(best_idx);
    % 
    % disp(best_method_name(idx+1))
    % disp(best_r2(idx+1))
    % % [max_pred_val, opt_idx] = max(best_pred);
    % % opt_loc = test_ij(opt_idx, :); % Extract X, Y coordinate of the max value
    % 
    % figure('Position', f_pos_map); hold on;
    % plotCellData(G,true_NPV/1E6,'EdgeAlpha',0.1); hold off;
    % colorbar; clim([m M]); 
    % axis equal; axis tight; grid on; box on;
    % set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
    % figname = sprintf("%s\\%s_trueMap_case%d.png",img_fld,prefix,idx);
    % exportgraphics(gcf,figname,'Resolution',300);
    % 
    figure('Position', f_pos_map); hold on;
    % % [top_vals, top_indices] = maxk(best_pred, n_opt);
    % % top_locs = test_ij(top_indices, :);
    % 
    % max_val = max(best_pred);
    % top_indices = find(best_pred >= (1-thres) * max_val); 
    % top_locs = test_ij(top_indices, :);
    % scatter(top_locs(:,1)*8-4, top_locs(:,2)*8-4, 50, 'red', 'LineWidth', 1.5)
    % 
    % scatter(opt_loc(1)*8-4, opt_loc(2)*8-4, 120, 'red','LineWidth', 1.5, "SizeData",50)
    plotCellData(G,best_pred/1E6,'EdgeAlpha',0.1); hold off;
    colorbar; clim([0 1]); 
    axis equal; axis tight; grid on; box on;
    set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
    %legend({"Optimal Location"},"Location","southoutside")
    figname = sprintf("%s\\%s_RSMMap_nolocs_case%d.png",img_fld,prefix,idx);
    exportgraphics(gcf,figname,'Resolution',300);
    % 
    % % Plot Scatter for best method
    % cd(img_fld);
    % % figure('Position', f_pos_scatter);
    % % x = true_NPV(train_1d_RS+1)/1e6;
    % % y = best_pred(train_1d_RS+1)/1e6;
    % % r2 = get_R2(x,y);
    % % plot_scatter(x, y, [m,M],[], font_size, r2);
    % % xlabel('True NPV');
    % % ylabel('Predicted NPV'); 
    % % grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
    % % set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
    % % fn_RSM = sprintf("%s\\%s_RSMScatter_case%d_train.png", img_fld, prefix, idx);
    % % % exportgraphics(gcf, fn_RSM, 'Resolution', 300);
    % % 
    % figure('Position', f_pos_scatter);
    % r2 = get_R2(test_NPV/1e6, best_pred/1e6);
    % plot_scatter(test_NPV/1e6, best_pred/1e6, [m,M],[], font_size, r2);
    % xlabel('True NPV');
    % ylabel('Predicted NPV');
    % grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
    % set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
    % 
    % fn_RSM = sprintf("%s\\%s_RSMScatter_case%d_test.png", img_fld, prefix, idx);
    % exportgraphics(gcf, fn_RSM, 'Resolution', 300);
    % 
    % 
    % 
    
    % ---------------------------------------------------------
    % MACHINE LEARNING MODELS: RF, Gradient Boosting, SVR (Tuned)
    % ---------------------------------------------------------
    X_train = train_coords_RS;
    Y_train = train_NPV_RS;
    X_test  = test_ij;
    
    disp('Training Tuned Machine Learning Models...');
    
    % ---- 1. Random Forest (Bagged Regression Trees) ----
    % Key improvements:
    %   - More trees (200 vs default 100) → reduces variance
    %   - Limit leaf size to allow deeper trees (captures more spatial detail)
    %   - OptimizeHyperparameters for MinLeafSize if you have time budget
    
    % % ---- 1. Random Forest — parallel OK for Bag ----
    % rf_template = templateTree( ...
    %     'MinLeafSize',   3, ...        % was 10 — allow finer splits
    %     'MaxNumSplits',  50000, ...    % was 10000 — deeper trees
    %     'NumVariablesToSample', 'all'); % try all features (good when features are few)
    % 
    % mdl_rf = fitrensemble(X_train, Y_train, ...
    %     'Method',            'Bag', ...
    %     'NumLearningCycles', 180, ...
    %     'Learners',          rf_template, ...
    %     'Options',           statset('UseParallel', true));  % OK for Bag
    % 
    % pred_rf = predict(mdl_rf, X_test);
    % % 
    % % % ---- 3. SVR ----
    % y_mean = mean(Y_train);
    % y_std  = std(Y_train);
    % 
    % Y_train_scaled = (Y_train - y_mean) / y_std;
    % 
    % mdl_svr = fitrsvm( ...
    %     X_train, ...
    %     Y_train_scaled, ...
    %     'KernelFunction', 'gaussian', ...
    %     'Standardize', true, ...
    %     'OptimizeHyperparameters', ...
    %         {'BoxConstraint','KernelScale','Epsilon'}, ...
    %     'HyperparameterOptimizationOptions', struct( ...
    %         'AcquisitionFunctionName', 'expected-improvement-plus', ...
    %         'KFold', 5, ...
    %         'MaxObjectiveEvaluations', 40, ...
    %         'ShowPlots', true, ...
    %         'UseParallel', true, ...
    %         'Verbose', 1));
    % 
    % pred_scaled = predict(mdl_svr, X_test);
    % 
    % pred_svr = pred_scaled * y_std + y_mean;
    % 
    % % ---- Diagnostics (optional but recommended) ----
    % % Check OOB error for RF to confirm convergence
    % % ---- Diagnostics ----
    % figure;
    % oobCurve = oobLoss(mdl_rf, 'Mode', 'cumulative');  % loss per tree, cumulative
    % plot(oobCurve); xlabel('Number of Trees'); ylabel('OOB MSE');
    % title('RF OOB Error vs Trees — confirm plateau');
    % % Cross-validate all three on training set
    % cv_rf  = kfoldLoss(crossval(mdl_rf,  'KFold', 5));
    % cv_svr = kfoldLoss(crossval(mdl_svr, 'KFold', 5));
    % fprintf('5-fold CV MSE — RF: %.4f | SVR: %.4f\n', cv_rf, cv_svr);
    % 
    % --- Mapping and Plotting Optimal Locations ---
    
    ml_methods = {"RandomForest", "SVR"};
    ml_preds = {pred_rf, pred_svr};
    
    for m_idx = 1:length(ml_methods)
        curr_method = ml_methods{m_idx};
        curr_pred = ml_preds{m_idx};
        
        m = min(curr_pred);
        M = max(curr_pred);
        % Find Optimal Location (Maximum Predicted NPV)
        [max_pred_val, opt_idx] = max(curr_pred);
        opt_loc = X_test(opt_idx, :); % Extract X, Y coordinate of the max value
    
        % 1. Plot Prediction Map
        figure('Position', f_pos_map);
        % scatter(opt_loc(1)*8-4, opt_loc(2)*8-4, 120, 'red','LineWidth', 1.5, "SizeData",50)
        %hold on;
        [top_vals, top_indices] = maxk(curr_pred, n_opt);
        top_locs = test_ij(top_indices, :);
        %scatter(top_locs(:,1)*8-4, top_locs(:,2)*8-4, 50, 'red', 'LineWidth', 1.5)
         
        plotCellData(G, curr_pred/1e6, 'EdgeAlpha', 0.1); 
        axis equal; axis tight; grid on; box on;
        cb = colorbar;
        clim([0 1]);
        set(gca, 'YDir', 'reverse', 'FontSize', font_size, 'FontName', "Times New Roman");
        set(cb, 'FontSize', font_size, 'FontName', "Times New Roman");
        set(findall(gcf, 'Type', 'Legend'), 'FontName', "Times New Roman", 'FontSize', font_size);
        figname_map = sprintf("%s\\%s_%s_Map_noloc_case%d.png", img_fld, prefix, curr_method, idx);
        %hold off;
        %legend({"Optimal Location"},"Location","southoutside")
        %title(ml_methods(m_idx))
        exportgraphics(gcf, figname_map, 'Resolution', 300);
    
        % 2. Plot Scatter (True vs Predicted)
        figure('Position', f_pos_scatter);
        r2_ml = get_R2(test_NPV, curr_pred);
        plot_scatter(test_NPV/1e6, curr_pred/1e6, [m/1e6, M/1e6], [], font_size, r2_ml);
        xlabel('True NPV');
        ylabel('Predicted NPV');
        %title(ml_methods(m_idx))
        grid on; box on; axis tight; xlim([m/1e6, M/1e6]); ylim([m/1e6, M/1e6]);
        set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
        figname_scatter = sprintf("%s\\%s_%s_Scatter_case%d_test.png", img_fld, prefix, curr_method, idx);
        % exportgraphics(gcf, figname_scatter, 'Resolution', 300);
    end
    
end