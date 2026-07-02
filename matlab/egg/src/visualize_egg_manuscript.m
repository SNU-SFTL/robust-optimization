clear; close all;
rt_fld = "E:\Projects\RO\Python\EggModel_manuscript";
img_fld = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";

cd(rt_fld)
load("Raw\egg_G_2.mat")
nx = 60; ny = 60; nz = 7;
injection_well = [23, 35];

font_name = "Times New Roman";
% font_size = 16;
% f_pos_scatter = [100 100 290 290];
% f_pos_map = [100 100 360 360];
f_pos_small = [100 100 180 180];
f_pos_big = [100 100 220 220];
f_pos_map_legend = [100 100 230 230];
map_font_size = 10;
font_size = 9;
active_ij_m = G.cells.ijk(G.cells.ijk(:,3)==nz,1:2);
n_active = size(active_ij_m,1);
active_idx_m = G.cells.indexMap(G.cells.ijk(:,3)==nz) - nx*ny*(nz-1);

lr = 0.001;
seed = 112;
% 편한 파일명용 lr 문자열
lr_str = compose("%.3g", lr);

%% Fig 13. Egg permeability
load("Raw\egg_perm.mat")
% for i = 1:5
%     perm7 = perm(G.cells.indexMap,i); %(G.cells.ijk(:,3)==7)
%     logperm7 = log10(perm7);
% 
%     figure('Position',f_pos_big);
%     % hold on; 
%     % scatter(injection_well(1)*8-4, injection_well(2)*8-4,'red','o','LineWidth',2,'SizeData',70)
%     plotCellData(G,logperm7,'EdgeAlpha',0.1) %,G.cells.ijk(:,3)==7
%     view(10,50)
%     % legend({"Injection well"},"Location","southoutside")
%     axis equal; axis tight; axis off; %grid on; box on; colorbar; 
%     set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
%     fn = fullfile(img_fld, sprintf('egg_log10perm_%d.png',i));
%     exportgraphics(gcf, fn, 'Resolution', 300);
% end

best_ij = [4,  39;   % case1 (DTOFCNN)
           25, 55;   % case2
           25, 25];  % case3
case_labels = ["Location 1", "Location 2", "Location 3"];
marker_colors = {'green', 'magenta', 'black'};
marker_styles = {'x', '^', '+'};

perm7 = perm(G.cells.indexMap,1); %(G.cells.ijk(:,3)==7)

figure('Position',f_pos_big);
hold on;
plotCellData(G,log10(perm7),'EdgeAlpha',0.1) %,G.cells.ijk(:,3)==7
scatter(injection_well(1)*8-4, injection_well(2)*8-4, 50, 'red', 'o', 'LineWidth', 1.5);
for k = 1:size(best_ij, 1)
    scatter(best_ij(k,1)*8-4, best_ij(k,2)*8-4, 80, marker_colors{k}, marker_styles{k}, 'LineWidth', 1.5);
end
hold off;
legend(["", "Injection well", case_labels], "Location", "southoutside")
axis equal; axis tight; axis on; colorbar; grid on; box on;
set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
fn = fullfile(img_fld, sprintf('egg_log10perm_%d_locations.png',1));
% exportgraphics(gcf, fn, 'Resolution', 300);
%% physical distance
physical_distance = zeros(2601, 1);

for idx = 1:length(active_ij_m)
    i = active_ij_m(idx, 1);
    j = active_ij_m(idx, 2);
    physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
end

%% Egg TOF
load("Raw\TOFI_Egg_model.mat")
TOFI_rz1 = TOFI(:,1);
TOFI_rz1_lyr7 = TOFI_rz1(G.cells.ijk(:,3)==7);


%% Fig.14 Trin/test/val
load(sprintf("samples_seed%d.mat",seed));
train_ij = active_ij_m(train_idx+1,:);
val_ij = active_ij_m(val_idx+1,:);

figure('Position',f_pos_big); hold on; axis equal; axis tight; grid on; box on;
scatter(train_ij(:,1)*8-4,train_ij(:,2)*8-4,'red','o','LineWidth',1.5,'SizeData',10)
scatter(val_ij(:,1)*8-4,val_ij(:,2)*8-4,'x','LineWidth',1.5,'SizeData',60,'MarkerEdgeColor',[0 0.7 0]);
%plotCellData(G,logperm7,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1) %,'FaceAlpha',0
hold off; colorbar;
set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
legend({"Training","Validation"},"Location","southoutside")
fn = fullfile(img_fld, sprintf('trainingpoints_seed%d.png', seed));
% exportgraphics(gcf, fn, 'Resolution', 300);
%% Fig 15. Egg Base Case: Scatter of TOF-CNN 
close all;
exp_name = "experiment_lhs_npvde";
pred_dir = fullfile(rt_fld, "models", exp_name);
fn = fullfile(pred_dir, sprintf("cnn_lr%s_seed%d_pred.mat",lr_str,seed));
S = load(fn);  % S.pred_NPV, S.true_NPV, S.r2
prefix = "Egg1";

pred_NPV = S.pred_NPV(:);
true_NPV = S.true_NPV(:);
pred_RSM = S.pred_RSM(:);

% 공통 축 범위 (백만 단위)
m = min([true_NPV; pred_NPV], [], "all")/1e6;
M = max([true_NPV; pred_NPV], [], "all")/1e6;

% for i = 1:3
%     switch i
%         case 1   % TRAIN
%             idx   = train_idx(:);
%             split = 'train';
%         case 2   % VAL
%             idx   = val_idx(:);
%             split = 'val';
%         case 3   % TEST
%             mask = true(numel(true_NPV),1);
%             mask([train_idx, val_idx]) = false;
%             idx   = find(mask);
%             split = 'test';
%     end
% 
%     x = true_NPV(idx)/1e6;
%     y = pred_NPV(idx)/1e6;
% 
%     % R^2
%     r2 = get_R2(x, y);
% 
%     % 그림
%     figure('Position',f_pos_small)
%     plot_scatter(x, y, [m,M],[], font_size, r2);
%     xlabel('True NPV');
%     ylabel('Predicted NPV');grid on;box on;
%     set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
% 
%     % 저장 파일명
%     fn = fullfile(img_fld, sprintf('scatter_%s_lr%s_seed%d.png', split, lr_str, seed));
%     exportgraphics(gcf, fn, 'Resolution', 300);
% end

[~, ii] = max(pred_NPV);
ij = active_ij_m(ii,:);
disp(ij)

% Pred Map
plot_egg_benchmark_npv_map(G, pred_NPV, ij, [m M], ...
    fullfile(img_fld, sprintf('%s_TOFCNNMap.png', prefix)), font_name, map_font_size, f_pos_map_legend);

% True Map
plot_egg_benchmark_npv_map(G, true_NPV, ij, [m M], ...
    fullfile(img_fld, sprintf('%s_TrueMap.png', prefix)), font_name, map_font_size, f_pos_map_legend);
%% Egg Basecase RSM Scatter & Map
poly = [22, 33, 44,55];
itp = ["linear", "nearest", "natural"];
method_names = [ ...
    "Poly" + string(poly), ...
    "Interp-" + itp, ...
    "Gaussian", ...
    "Lowess"
];
n_methods = 9;
preds = cell(n_methods, 1);
R2_RS = zeros([n_methods,1]);
  
train_coords_RS = [train_ij; val_ij]; 
train_idx_RS = [train_idx, val_idx]+1;
train_NPV_RS = true_NPV(train_idx_RS);
mean_NPV_RS = mean(train_NPV_RS);
std_NPV_RS = std(train_NPV_RS);
train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));

TOFI_RS = TOFI_rz1_lyr7(train_idx_RS);

test_ij = active_ij_m;
test_NPV = true_NPV;

x = train_coords_RS(:,1);
y = train_coords_RS(:,2);
z = TOFI_RS;
w = train_NPV_RS_scaled;

prefix = "Egg1_RSM2";

% Polynomial Methods
for p = 1:length(poly)
    Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
    pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Polynomial", num2str(poly(p)), mean_NPV_RS, std_NPV_RS, false);
    preds{p} = pred;
    R2_RS(p) = get_R2(test_NPV, pred);
end

% Interpolation Methods
for i = 1:length(itp)
    Surface = scatteredInterpolant(x, y, z, itp(i));
    pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Interpolation", itp(i), mean_NPV_RS, std_NPV_RS, false);
    preds{i + length(poly)} = pred;
    R2_RS(i + length(poly)) = get_R2(test_NPV, pred);
end

% Gaussian Method
Surface = fitGaussian([x, y], z);
pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Gaussian", [], mean_NPV_RS, std_NPV_RS, false);
preds{end-1} = pred;
R2_RS(end-1) = get_R2(test_NPV, pred);

% Lowess Method
[Surface, ~] = fit([x, y], z, 'lowess');
pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Lowess", [], mean_NPV_RS, std_NPV_RS, false);
preds{end} = pred;
R2_RS(end) = get_R2(test_NPV, pred);

% Best R2 selection
[best_r2, best_idx] = max(R2_RS);
best_pred = preds{best_idx};
best_method_name = method_names(best_idx);

disp(best_method_name)
disp(best_r2)

[~, ii] = max(best_pred);
ij = active_ij_m(ii,:);
disp(ij)
% Pred Map
plot_egg_benchmark_npv_map(G, best_pred, ij, [m M], ...
    fullfile(img_fld, sprintf('%s_predMap.png', prefix)), font_name, map_font_size, f_pos_map_legend);

% % Train Scatter
% figure('Position', f_pos_small);
% x = true_NPV(train_idx_RS+1)/1e6;
% y = best_pred(train_idx_RS+1)/1e6;
% r2 = get_R2(x,y);
% plot_scatter(x, y, [m,M], [], font_size, r2);
% xlabel('True NPV');
% ylabel('Predicted NPV'); 
% grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
% set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
% fn_RSM = sprintf("%s\\%s_RSMScatter_train.png", img_fld, prefix);
% exportgraphics(gcf, fn_RSM, 'Resolution', 300);
% 
% % Test Scatter
% figure('Position', f_pos_small);
% r2 = get_R2(test_NPV, best_pred);
% plot_scatter(test_NPV/1e6, best_pred/1e6, [m,M], [], font_size, r2);
% xlabel('True NPV');
% ylabel('Predicted NPV');
% grid on; box on; axis tight; axis equal; xlim([m, M]); ylim([m, M])
% set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
% 
% fn_RSM = sprintf("%s\\%s_RSMScatter_test.png", img_fld, prefix);
% exportgraphics(gcf, fn_RSM, 'Resolution', 300);
%% Egg Basecase RSM Scatter & Map (using x,y,z -> predict w)

poly = [22, 33, 44, 55];
itp = ["linear", "nearest", "natural"];
method_names = [ ...
    "Poly" + string(poly), ...
    "Interp-" + itp, ...
    "Gaussian", ...
    "Lowess"
];

n_methods = 9;
preds = cell(n_methods, 1);
R2_RS = zeros([n_methods,1]);

train_coords_RS = [train_ij; val_ij];
train_idx_RS = [train_idx, val_idx] + 1;

train_NPV_RS = true_NPV(train_idx_RS);

mean_NPV_RS = mean(train_NPV_RS);
std_NPV_RS  = std(train_NPV_RS);

% Target values (w)
w = double(trans_NPV(train_NPV_RS, mean_NPV_RS, std_NPV_RS));

% Inputs
x = train_coords_RS(:,1);
y = train_coords_RS(:,2);
z = TOFI_rz1_lyr7(train_idx_RS);
% Test inputs
test_x = active_ij_m(:,1);
test_y = active_ij_m(:,2);
test_z = TOFI_rz1_lyr7;

test_NPV = true_NPV;

prefix = "Egg1_RSM_DTOF";
% Polynomial Methods

poly_models = ["linear", "quadratic", "purequadratic"];

for p = 1:length(poly_models)

    mdl = fitlm([x y z], w, poly_models(p));

    % Predict scaled values
    pred_scaled = predict(mdl, [test_x test_y test_z]);

    % Inverse transform
    pred = backtrans_NPV(pred_scaled, mean_NPV_RS, std_NPV_RS);

    preds{p} = pred;

    R2_RS(p) = get_R2(test_NPV, pred);

end

% Interpolation Methods
for i = 1:length(itp)
    % 3D scattered interpolant
    Surface = scatteredInterpolant(x, y, z, w, itp(i), 'nearest');
    pred_scaled = Surface(test_x, test_y, test_z);
    pred = backtrans_NPV(pred_scaled, mean_NPV_RS, std_NPV_RS);
    preds{i + length(poly)} = pred;
    R2_RS(i + length(poly)) = get_R2(test_NPV, pred);
end
% 
% % Gaussian Method
% idx_gauss = offset + length(itp) + 1;
% mdl_gpr = fitrgp([x y z], w, ...
%     'KernelFunction', 'squaredexponential', ...
%     'Standardize', true);
% pred_scaled = predict(mdl_gpr, [test_x test_y test_z]);
% pred = backtrans_NPV(pred_scaled, mean_NPV_RS, std_NPV_RS);
% preds{idx_gauss} = pred;
% R2_RS(idx_gauss) = get_R2(test_NPV, pred);
% 
% % Lowess Method
% idx_lowess = idx_gauss + 1;
% mdl_lowess = fitrensemble([x y z], w, ...
%     'Method', 'LSBoost', ...
%     'NumLearningCycles', 100);
% pred_scaled = predict(mdl_lowess, [test_x test_y test_z]);
% pred = backtrans_NPV(pred_scaled, mean_NPV_RS, std_NPV_RS);
% preds{idx_lowess} = pred;
% R2_RS(idx_lowess) = get_R2(test_NPV, pred);

% Best R2 selection
[best_r2, best_idx] = max(R2_RS);
best_pred = preds{best_idx};
best_method_name = method_names(best_idx);

disp(best_method_name)
disp(best_r2)

% Optimal location
[~, ii] = max(best_pred);
ij = active_ij_m(ii,:);
disp(ij)

% Pred Map
plot_egg_benchmark_npv_map(G, best_pred, ij, [m M], ...
    fullfile(img_fld, sprintf('%s_predMap.png', prefix)), font_name, map_font_size, f_pos_map_legend);

% Train Scatter
figure('Position', f_pos_small);
x = true_NPV(train_idx_RS+1)/1e6;
y = best_pred(train_idx_RS+1)/1e6;
r2 = get_R2(x,y);
plot_scatter(x, y, [m,M], [], font_size, r2);
xlabel('True NPV');
ylabel('Predicted NPV'); 
grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
fn_RSM = sprintf("%s\\%s_RSMScatter_train.png", img_fld, prefix);
exportgraphics(gcf, fn_RSM, 'Resolution', 300);

%% Egg Basecase Random Forest Scatter & Map
% Note: Assuming x, y, z, test_ij, test_NPV, etc. are already defined exactly as in your RSM code.

prefix_rf = "Egg1_RF"; % Updated prefix for RF file names

% 1. Train Random Forest Model
% fitrensemble with 'Bag' creates a Random Forest of regression trees.
num_trees = 100; % You can tune the number of trees (100 is a standard starting point)
rf_model = fitrensemble([x, y], z, 'Method', 'Bag', 'NumLearningCycles', num_trees);

% 2. Predict on the test grid
% Predict the scaled NPV across all active cells
pred_rf_scaled = predict(rf_model, test_ij);

% Inverse transform the predictions back to the original NPV scale
% Assuming your trans_NPV function performed standard scaling: (val - mean)/std
pred_rf = (pred_rf_scaled * std_NPV_RS) + mean_NPV_RS;

% 3. Calculate metrics and find optimal location
R2_RF = get_R2(test_NPV, pred_rf);

disp("Random Forest Model R2:")
disp(R2_RF)

[~, ii] = max(pred_rf);
ij = active_ij_m(ii,:);
disp(ij)
% --- Plotting Section ---

% Pred Map
plot_egg_benchmark_npv_map(G, pred_rf, ij, [m M], ...
    fullfile(img_fld, sprintf('%s_predMap.png', prefix_rf)), font_name, map_font_size, f_pos_map_legend);

% Pred Map
% figure('Position', f_pos_small);
% t = tiledlayout(1,1, 'Padding', 'tight'); % 여백 최소화
% nexttile;
% hold on;
% scatter(ij(1)*8-4, ij(2)*8-4, 50, 'red', 'LineWidth', 2); % SizeData 대신 3번째 인자 사용
% plotCellData(G, pred_rf/1E6, G.cells.ijk(:,3)==7, 'EdgeAlpha', 0.1);
% colorbar; clim([m M]); axis equal tight; grid on; box on;
% set(gca, 'YDir', 'reverse', 'Fontsize', font_size, 'Fontname', "Times New Roman");
% legend([],"Optimal Location", "Location", "southoutside");
% exportgraphics(gcf, sprintf("%s\\%s_predMap.png", img_fld, prefix_rf), 'Resolution', 300);

% Train Scatter
figure('Position', f_pos_small);
% Using your existing indexing logic to isolate train data
x_train_plot = true_NPV(train_idx_RS+1)/1e6;
y_train_plot = pred_rf(train_idx_RS+1)/1e6; 
r2_train = get_R2(x_train_plot, y_train_plot);
plot_scatter(x_train_plot, y_train_plot, [m, M], [], font_size, r2_train);
xlabel('True NPV');
ylabel('Predicted NPV'); 
grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
fn_RF_train = sprintf("%s\\%s_RFScatter_train.png", img_fld, prefix_rf);
exportgraphics(gcf, fn_RF_train, 'Resolution', 300); 

% Test Scatter
figure('Position', f_pos_small);
plot_scatter(test_NPV/1e6, pred_rf/1e6, [m, M], [], font_size, R2_RF);
xlabel('True NPV');
ylabel('Predicted NPV');
grid on; box on; axis tight; axis equal; xlim([m, M]); ylim([m, M])
set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");

fn_RF_test = sprintf("%s\\%s_RFScatter_test.png", img_fld, prefix_rf);
exportgraphics(gcf, fn_RF_test, 'Resolution', 300);

%% Egg Basecase Support Vector Regression (SVR) Scatter & Map
prefix_svr = "Egg1_SVR";

% 1. Train SVR Model
% Using a Gaussian kernel to capture the non-linear spatial distribution
% Standardize=true ensures the coordinate features (x,y) are scaled internally by the SVM
svr_model = fitrsvm([x, y], z, 'KernelFunction', 'gaussian', 'Standardize', true);

% 2. Predict on the test grid and inverse transform
pred_svr_scaled = predict(svr_model, test_ij);
pred_svr = (pred_svr_scaled * std_NPV_RS) + mean_NPV_RS;

% 3. Calculate metrics and find optimal location
R2_SVR = get_R2(test_NPV, pred_svr);

disp("Support Vector Regression R2:")
disp(R2_SVR)

[~, ii_svr] = max(pred_svr);
ij_svr = active_ij_m(ii_svr,:);
disp(ij_svr)
% --- Plotting Section (SVR) ---

% Pred Map
plot_egg_benchmark_npv_map(G, pred_svr, ij_svr, [m M], ...
    fullfile(img_fld, sprintf('%s_predMap.png', prefix_svr)), font_name, map_font_size, f_pos_map_legend);

% % Train Scatter
% figure('Position', f_pos_small);
% x_train_plot_svr = true_NPV(train_idx_RS+1)/1e6;
% y_train_plot_svr = pred_svr(train_idx_RS+1)/1e6; 
% r2_train_svr = get_R2(x_train_plot_svr, y_train_plot_svr);
% plot_scatter(x_train_plot_svr, y_train_plot_svr, [m, M], [], font_size, r2_train_svr);
% xlabel('True NPV');
% ylabel('Predicted NPV'); 
% grid on; box on; axis tight; xlim([m, M]); ylim([m, M])
% set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
% fn_SVR_train = sprintf("%s\\%s_Scatter_train.png", img_fld, prefix_svr);
% exportgraphics(gcf, fn_SVR_train, 'Resolution', 300);
% 
% % Test Scatter
% figure('Position', f_pos_small);
% plot_scatter(test_NPV/1e6, pred_svr/1e6, [m, M], [], font_size, R2_SVR);
% xlabel('True NPV');
% ylabel('Predicted NPV');
% grid on; box on; axis tight; axis equal; xlim([m, M]); ylim([m, M])
% set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");

fn_SVR_test = sprintf("%s\\%s_Scatter_test.png", img_fld, prefix_svr);
exportgraphics(gcf, fn_SVR_test, 'Resolution', 300);
%% Mispreds
mispred1 = pred_NPV-true_NPV > 2.5e5;
mispred2 = -pred_NPV+true_NPV > 3e5;

mispred = mispred1 | mispred2;
mispred_ij1 = active_ij_m(mispred1,:);
mispred_ij2 = active_ij_m(mispred2,:);
mispred_ij = active_ij_m(mispred,:);

figure("Position",f_pos_big);
plot_scatter(true_NPV/1e6,pred_NPV/1e6,[m,M],[],font_size,[])
hold on;
scatter(true_NPV(mispred)/1e6,pred_NPV(mispred)/1e6,'green','diamond',LineWidth=1,SizeData=50)

clim([m M])
set(gca,'FontName',font_name)
lgd = legend({"","","Outliers"},"Location","southoutside");
figname = sprintf("%s\\Egg1_outliers_on_scatter.png",img_fld);
exportgraphics(gcf,figname,'Resolution',300);
%% Mispred & training points
for i = 1:2
    figure('Position',f_pos_big); hold on; axis equal; axis tight; grid on; box on;
    scatter(train_ij(:,1)*8-4,train_ij(:,2)*8-4,'red','o','LineWidth',1,'SizeData',10)
    scatter(mispred_ij(:,1)*8-4,mispred_ij(:,2)*8-4,'green','diamond','LineWidth',1,'SizeData',20)
    % scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','LineWidth',1.5)
    switch i
        case 1
            plotCellData(G,logperm7,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
            tag = "perm";
        case 2
            plotCellData(G,true_NPV/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
            tag = "true";
    end
    clim([m M]); hold off; colorbar; 
    set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
    legend({"Training","Outliers"},"Location","southoutside")
    figname = sprintf("%s\\Egg1_outliers_on_%s.png",img_fld,tag);
    exportgraphics(gcf,figname,'Resolution',300);
end

%% boxcox
trans_TOF = zeros(size(TOF_vector));
for i = 1:size(TOF_vector,2)
    trans_TOF(:,i) = boxcox(TOF_vector(:,i)+0.0001);
end
TOFI_boxcox = boxcox(TOFI_vector+0.0001);

%% Robust - TOF-CNN Scatter & Map
dat_fld= "E:\Projects\RO\Python\EggModel_manuscript";
img_fld = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript";

cd(dat_fld)
load('Raw\NPV_egg_99points_new.mat')
load("Raw\99points_1d_idx.mat")
test_1d = test_1d(2:2:end);
total_ij = active_ij_m(total_1d+1,:);
train_ij = active_ij_m(train_1d+1,:);
val_ij = active_ij_m(val_1d+1,:);
test_ij = active_ij_m(test_1d+1,:);

figure('Position', f_pos_big); hold on; axis equal; axis tight; grid on; box on;
scatter(train_ij(:,1)*8-4,train_ij(:,2)*8-4,'red','o','LineWidth',1.5,'SizeData',10)
scatter(val_ij(:,1)*8-4,val_ij(:,2)*8-4,'green','x','LineWidth',1.5,'SizeData',50)
scatter(test_ij(:,1)*8-4,test_ij(:,2)*8-4,'blue','diamond','LineWidth',1.5,'SizeData',10)
plotGrid(G,'EdgeAlpha',0.2,'FaceAlpha',0)
legend({'Training','Validation','Test'},'Location','southoutside')
set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");hold off;
figname = sprintf("%s\\Egg_Robust_trainingpoints_basecase.png",img_fld);
%exportgraphics(gcf,figname,'Resolution',300);        
%%
model_name = "OnlyTests";
lr = 0.001;
fn = fullfile('models', model_name, sprintf('lr%g_pred_test_all.mat',lr));
data = load(fn);

prefix = "EggRobust";
pred_NPV = data.avg_pred_NPV_test_top10;
true_NPV = data.avg_true_NPV_test_top10;

% % 2) cmin, cmax, R² 계산
cmax = max([pred_NPV; true_NPV], [], 'all');
cmin = min([pred_NPV; true_NPV], [], 'all');
r2   = get_R2(true_NPV, pred_NPV);
m = cmin/1e6; M = cmax/1e6;

figure('Position',f_pos_small);
plot_scatter(true_NPV/1e6,pred_NPV/1e6,[m,M],[],font_size,r2)
xlim([m, M]); ylim([m, M])
axis equal; axis tight; grid on; box on;
set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
figname = sprintf("%s\\%s_Scatter_lr%g_test.png",img_fld,prefix,lr);
%exportgraphics(gcf,figname,'Resolution',300);
            
% Avg Pred map
pred_NPV_all = data.avg_pred_NPV_all_top10;
[~, ii] = max(pred_NPV_all);
ij = active_ij_m(ii,:);
disp("TOF-CNN")
disp(ij)
pred_3d = zeros(size(G.cells.indexMap));
pred_3d(G.cells.ijk(:,3)==7) = pred_NPV_all;

figure('Position',f_pos_big);hold on;
scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red','LineWidth', 1.5, "SizeData",50)
plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
colorbar; clim([m,M]); axis equal; axis tight; grid on; box on;
set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");
legend({"Optimal Location"},"Location","southoutside")
figname = sprintf("%s\\%s_pred_lr%g.png",img_fld,prefix,lr);
%exportgraphics(gcf,figname,'Resolution',300);

%%  Robust RSM Calculation

train_ij_RS = [train_ij; val_ij];
top_10_1d = data.top_10_1d;

poly = [22, 33, 44,55];
itp = ["linear", "nearest", "natural"];

num_idx = 15;
num_methods = 9;
preds = cell(num_methods, 10);
preds_all = cell(num_methods, 10);
R2_RS = zeros(num_methods,10);

for idx = 1:num_idx
    if ismember(idx,top_10_1d+1)
        
    else
        continue
    end
    train_idx_RS = 1:81;
    train_NPV_RS = NPV(train_idx_RS, idx);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS = std(train_NPV_RS);
    train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS, mean_NPV_RS, std_NPV_RS))';
    
    test_idx = 83:2:99;
    test_NPV = NPV(test_idx, idx);
    dummy_npv = zeros(2601,1);
    
    x = train_ij_RS(:,1);
    y = train_ij_RS(:,2);
    z = train_NPV_RS_scaled';
  
    % Polynomial methods
    for p = 1:length(poly)
        Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
        pred = predAndPlotResponseSurface(train_ij_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Polynomial", num2str(poly(p)), mean_NPV_RS, std_NPV_RS, []);
        preds{p,idx} = pred;
        R2_RS(p,idx) = get_R2(test_NPV, pred);
        preds_all{p,idx} = predAndPlotResponseSurface(train_ij_RS, active_ij_m, train_NPV_RS, dummy_npv, Surface, "Polynomial", num2str(poly(p)), mean_NPV_RS, std_NPV_RS, []);
    end
    
    % Interpolation methods
    for i = 1:length(itp)
        Surface = scatteredInterpolant(x, y, z, itp(i));
        pred = predAndPlotResponseSurface(train_ij_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Interpolation", itp(i), mean_NPV_RS, std_NPV_RS, []);
        preds{i+4,idx} = pred;
        preds_all{i+4,idx} = predAndPlotResponseSurface(train_ij_RS, active_ij_m, train_NPV_RS, dummy_npv, Surface, "Interpolation", itp(i), mean_NPV_RS, std_NPV_RS, []);
        R2_RS(i+4,idx) = get_R2(test_NPV, pred);
    end
 
end
%% Fig . Robust RSM Scatter & Map
% each model's 최적 방법 선택
[best_r2_rsm, best_idx_rsm] = max(R2_RS);
best_preds = cell2mat(preds(best_idx_rsm));
best_preds_all = cell2mat(preds_all(best_idx_rsm));


% 전체 idx에 대한 평균
mean_pred = mean(best_preds,2);
mean_pred_all = mean(best_preds_all, 2);
mean_true_NPV = mean(NPV(test_idx, top_10_1d+1),2);
final_R2 = get_R2(mean_true_NPV,mean_pred);
m = min([mean_pred_all; mean_true_NPV],[],"all")/1e6;
M = max([mean_pred_all; mean_true_NPV],[],"all")/1e6;

% Training data scatter plot
figure('Position',f_pos_small);
plot_scatter(mean_true_NPV/1e6, mean_pred/1e6, [m,M],[], font_size, final_R2); %[m,M],
axis tight; axis equal; grid on; box on;
set(gca, 'FontSize', font_size, 'FontName', 'Times New Roman');
xlim([m, M]); ylim([m, M])
fn = sprintf("%s\\Egg_RSM2_Robust_scatter_test.png",img_fld);
%exportgraphics(gcf,fn,'Resolution',300);

% Pred map
pred_3d = zeros(size(G.cells.indexMap));
pred_3d(G.cells.ijk(:,3)==7) = mean_pred_all;
[a, i] = max(mean_pred_all);
ij = active_ij_m(i,:);

disp("RSM")
disp(ij)
figure('Position',f_pos_big);hold on;
scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red','LineWidth', 1.5, "SizeData",50)
plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1);

set(gca,"YDir","reverse","FontName",font_name, "FontSize",font_size)
axis tight; axis equal; grid on; box on; colorbar; clim([m,M]);
legend({"Optimal Location"},"Location","southoutside")
fn = sprintf("%s\\Egg_RSM2_robust_predmap.png",img_fld);
%exportgraphics(gcf,fn,"Resolution",300)

figure('Position',f_pos_small);
plot_scatter(true_NPV/1e6,pred_NPV/1e6,[m,M],[],font_size,r2)
xlim([m, M]); ylim([m, M])
axis equal; axis tight; grid on; box on;
set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
figname = sprintf("%s\\Egg_RSM2_Scatter_lr%g_test.png",img_fld,lr);
%exportgraphics(gcf,figname,'Resolution',300);
% %% Robust Perm map
% top_10_1d = sort(top_10_1d,"ascend");
% robust_perms = perm(G.cells.indexMap(G.cells.ijk(:,3)==7),top_10_1d+1);
% robust_logperms = log10(robust_perms);
% cmin = min(robust_logperms,[],"all"); cmax = max(robust_logperms,[],"all");
% for i = 1:size(robust_logperms,2)
%     figure('Position',f_pos_small); grid on; box on; axis tight; axis equal; colorbar;
%     plotCellData(G,robust_logperms(:,i),G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
%     set(gca,'YDir','reverse','FontSize',font_size-2,'FontName',"Times New Roman")
%     fn = fullfile(img_fld, sprintf("Perm_realization%d.png",i));
%     %exportgraphics(gcf,fn,"Resolution",200)
% end
%% Robust Machine Learning Calculation (RF, SVM) Independently
seed = 100;
rng(seed)
train_ij_RS = [train_ij; val_ij];
top_10_1d = data.top_10_1d;
valid_idx_list = top_10_1d + 1;

num_idx = 15;
num_test = length(83:2:99);
num_active = size(active_ij_m, 1);

method_names = ["Random_Forest", "SVM"];

% Pre-allocate storage matrices (rows = grid cells, columns = realizations)
preds_rf = zeros(num_test, num_idx);
preds_svm = zeros(num_test, num_idx);

preds_all_rf = zeros(num_active, num_idx);
preds_all_svm = zeros(num_active, num_idx);

for idx = 1:num_idx
    if ~ismember(idx, valid_idx_list)
        continue
    end
    
    % --- 1. Data Extraction & Scaling ---
    train_idx_RS = 1:81;
    train_NPV_RS = NPV(train_idx_RS, idx);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS = std(train_NPV_RS);
    train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS, mean_NPV_RS, std_NPV_RS))';
    
    test_idx = 83:2:99;
    test_NPV = NPV(test_idx, idx);
    
    x = train_ij_RS(:,1);
    y = train_ij_RS(:,2);
    z = train_NPV_RS_scaled';
    
    % --- 2. Random Forest ---
    rf_model = fitrensemble([x, y], z, 'Method', 'Bag', 'NumLearningCycles', 100);
    preds_rf(:, idx) = (predict(rf_model, test_ij) * std_NPV_RS) + mean_NPV_RS;
    preds_all_rf(:, idx) = (predict(rf_model, active_ij_m) * std_NPV_RS) + mean_NPV_RS;
    
    % --- 3. Support Vector Regression (SVR) ---
    svm_model = fitrsvm([x, y], z, 'KernelFunction', 'gaussian', 'Standardize', true);
    preds_svm(:, idx) = (predict(svm_model, test_ij) * std_NPV_RS) + mean_NPV_RS;
    preds_all_svm(:, idx) = (predict(svm_model, active_ij_m) * std_NPV_RS) + mean_NPV_RS;

end

%% Robust Machine Learning Calculation with Hyperparameter Tuning
seed = 100;
rng(seed)

train_ij_RS = [train_ij; val_ij];
top_10_1d = data.top_10_1d;
valid_idx_list = top_10_1d + 1;

num_idx = 15;
test_idx = 83:2:99;
num_test = length(test_idx);
num_active = size(active_ij_m, 1);

preds_rf  = nan(num_test, num_idx);
preds_svm = nan(num_test, num_idx);
preds_all_rf  = nan(num_active, num_idx);
preds_all_svm = nan(num_active, num_idx);

% Hyperparameter optimization setting
opt = struct( ...
    'Optimizer', 'bayesopt', ...
    'ShowPlots', false, ...
    'Verbose', 0, ...
    'UseParallel', false, ...
    'MaxObjectiveEvaluations', 40, ...
    'KFold', 5, ...
    'Repartition', true, ...
    'AcquisitionFunctionName', 'expected-improvement-plus');

for idx = 1:num_idx

    if ~ismember(idx, valid_idx_list)
        continue
    end

    fprintf('Tuning realization idx = %d\n', idx);

    % 1. Data extraction and scaling
    train_idx_RS = 1:81;

    train_NPV_RS = NPV(train_idx_RS, idx);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS  = std(train_NPV_RS);

    z = double(trans_NPV(train_NPV_RS, mean_NPV_RS, std_NPV_RS));
    z = z(:);

    X_train = train_ij_RS(:, 1:2);

    test_NPV = NPV(test_idx, idx);

    % 2. Tuned Random Forest
    rng(seed + idx)

    rf_model = fitrensemble( ...
        X_train, z, ...
        'Method', 'Bag', ...
        'OptimizeHyperparameters', {'NumLearningCycles', ...
                                    'MinLeafSize', ...
                                    'MaxNumSplits', ...
                                    'NumVariablesToSample'}, ...
        'HyperparameterOptimizationOptions', opt);

    preds_rf(:, idx) = predict(rf_model, test_ij) * std_NPV_RS + mean_NPV_RS;
    preds_all_rf(:, idx) = predict(rf_model, active_ij_m) * std_NPV_RS + mean_NPV_RS;

    % 3. Tuned Support Vector Regression
    rng(seed + idx)

    svm_model = fitrsvm( ...
        X_train, z, ...
        'KernelFunction', 'gaussian', ...
        'Standardize', true, ...
        'OptimizeHyperparameters', {'BoxConstraint', ...
                                    'KernelScale', ...
                                    'Epsilon'}, ...
        'HyperparameterOptimizationOptions', opt);

    preds_svm(:, idx) = predict(svm_model, test_ij) * std_NPV_RS + mean_NPV_RS;
    preds_all_svm(:, idx) = predict(svm_model, active_ij_m) * std_NPV_RS + mean_NPV_RS;
end
%% Fig . Robust ML Scatter & Maps per Method

% Calculate Robust Means across the valid realizations only
mean_true_NPV = mean(NPV(test_idx, valid_idx_list), 2);

mean_pred_rf = mean(preds_rf(:, valid_idx_list), 2);
mean_pred_all_rf = mean(preds_all_rf(:, valid_idx_list), 2);

mean_pred_svm = mean(preds_svm(:, valid_idx_list), 2);
mean_pred_all_svm = mean(preds_all_svm(:, valid_idx_list), 2);

% Find Optimal Locations for each method
[~, i_rf] = max(mean_pred_all_rf);  ij_rf = active_ij_m(i_rf, :);
[~, i_svm] = max(mean_pred_all_svm); ij_svm = active_ij_m(i_svm, :);


% Display the locations in the command window
disp("--- Robust Optimal Locations ---")
disp("Random Forest (I, J): "), disp(ij_rf)
disp("SVM (I, J): "), disp(ij_svm)

% Group data for easy plotting loops
methods_data_all = {mean_pred_all_rf, mean_pred_all_svm};
methods_data_test = {mean_pred_rf, mean_pred_svm};
opt_locs = {ij_rf, ij_svm};

% Calculate a global colorbar scale so all 3 maps are visually comparable
m = min([mean_pred_all_rf; mean_pred_all_svm; mean_true_NPV], [], "all") / 1e6;
M = max([mean_pred_all_rf; mean_pred_all_svm; mean_true_NPV], [], "all") / 1e6;

for k = 1:2
    current_method = method_names(k);
    
    % --- Scatter Plot ---
    final_R2 = get_R2(mean_true_NPV, methods_data_test{k});
    
    figure('Position', f_pos_small);
    plot_scatter(mean_true_NPV/1e6, methods_data_test{k}/1e6, [m, M], [], font_size, final_R2);
    % title(strrep(current_method, '_', ' '), 'FontName', 'Times New Roman', 'FontSize', font_size);
    axis tight; axis equal; grid on; box on;
    set(gca, 'FontSize', font_size, 'FontName', 'Times New Roman');
    xlim([m, M]); ylim([m, M]);
    
    fn_scatter = sprintf("%s\\Egg_%s_Robust_scatter.png", img_fld, current_method);
    exportgraphics(gcf, fn_scatter, 'Resolution', 300);
    
    % --- Prediction Map ---
    pred_3d = zeros(size(G.cells.indexMap));
    pred_3d(G.cells.ijk(:,3)==7) = methods_data_all{k};
    ij_opt = opt_locs{k};
    
    figure('Position', f_pos_big);
    t = tiledlayout(1,1, 'Padding', 'tight'); % 여백 최소화
    nexttile;
    hold on;
    scatter(ij_opt(1)*8-4, ij_opt(2)*8-4, 120, 'red', 'LineWidth', 1.5, "SizeData", 50)
    plotCellData(G, pred_3d/1e6, G.cells.ijk(:,3)==7, 'EdgeAlpha', 0.1);

    cb = colorbar;
    clim([m, M]);
    set(gca, "YDir", "reverse", "FontName", font_name, "FontSize", font_size)
    axis tight; axis equal; grid on; box on;
    lgd = legend({sprintf("Optimal location", strrep(current_method, '_', ' '))}, "Location", "southoutside");
    set(cb, 'FontName', font_name, 'FontSize', font_size);
    set(lgd, 'FontName', font_name, 'FontSize', font_size);
    
    fn_map = sprintf("%s\\Egg_%s_robust_predmap.png", img_fld, current_method);
    exportgraphics(gcf, fn_map, "Resolution", 300)
end

%% CMOST DE Map (up to index 90)

% 1. Read the CSV file
% Assuming the CSV is in the current working directory
data_cmost = readtable('C:\Users\YHJ\Box\MyBOX\Research\RO\CMOST_DE.csv');

% 2. Filter data until index = 90
idx_limit = 81;
sub_data = data_cmost(data_cmost.index <= idx_limit, :);

% Extract required arrays
i_coords = sub_data.i;
j_coords = sub_data.j;
npv_vals = sub_data.ExcelCal001;

% 3. Find optimal location up to index 90
[~, max_idx] = max(npv_vals);
opt_i = i_coords(max_idx);
opt_j = j_coords(max_idx);

disp("--- Optimal Location Found up to Index 90 ---")
disp(["i: ", num2str(opt_i), ", j: ", num2str(opt_j)])

% 4. Prepare the 3D grid data array 
% We initialize with NaNs so we know which cells are empty
pred_3d = NaN(size(G.cells.indexMap));

% Map the (i, j) values to the grid layer (Assuming layer 3 == 7)
layer_idx = find(G.cells.ijk(:,3) == 7); 

for k = 1:height(sub_data)
    % Find the matching linear index for the cell with this (i,j) in the target layer
    match = find(G.cells.ijk(:,1) == i_coords(k) & ...
                 G.cells.ijk(:,2) == j_coords(k) & ...
                 G.cells.ijk(:,3) == 7);
             
    if ~isempty(match)
        pred_3d(match) = npv_vals(k);
    end
end

% 5. --- Plotting Section ---
sampled_cells = find(~isnan(pred_3d));
plot_egg_benchmark_npv_map(G, pred_3d, [opt_i, opt_j], [m M], ...
    fullfile(img_fld, sprintf('CMOST_DE_Map_Index%d.png', idx_limit)), ...
    font_name, map_font_size, f_pos_map_legend, sampled_cells);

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