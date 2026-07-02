%clear; close all;
rt_fld = "E:\Projects\RO\Python\EggModel_manuscript";
img_fld = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript\graphical_abstract";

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
font_size = 9;
active_ij_m = G.cells.ijk(G.cells.ijk(:,3)==nz,1:2);
n_active = size(active_ij_m,1);
active_idx_m = G.cells.indexMap(G.cells.ijk(:,3)==nz) - nx*ny*(nz-1);

va = 10; vb = 50;

lr = 0.001;
seed = 112;
% 편한 파일명용 lr 문자열
lr_str = compose("%.3g", lr);

%% Egg permeability
load("Raw\egg_perm.mat")
for i = 1:5
    perm7 = perm(G.cells.indexMap,i); %(G.cells.ijk(:,3)==7)
    logperm7 = log10(perm7);
    figure('Position',f_pos_big);
    plotCellData(G,logperm7,'EdgeAlpha',0.1)
    %view(va, vb)
    axis equal; axis tight; axis off; 
    set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
    fn = fullfile(img_fld, sprintf('egg_log10perm_flat_%d.png',i));
    exportgraphics(gcf, fn, 'Resolution', 300);
end
%% physical distance
physical_distance = zeros(2601, 1);
for idx = 1:length(active_ij_m)
    i = active_ij_m(idx, 1);
    j = active_ij_m(idx, 2);
    physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
end
%% TOF
TOF_path = "E:\Projects\RO\Python\EggModel_manuscript\Raw";
for i = 2
    fn = fullfile(TOF_path,sprintf("TOFall_Egg_model%d.mat",i));
    tofdata = load(fn);
    tof = tofdata.TOF4Dmap_all;
    for j = 1:500:2601
        toftemp = reshape(log(tof(:,:,:,j)), [], 1);
        toftemp(isinf(toftemp))=0;
        figure('Position',f_pos_big);       
        plotCellData(G,toftemp(G.cells.indexMap),'EdgeAlpha',0.1)
        %view(va, vb)
        axis equal; axis tight; axis off; 
        clim([-3,2])
        set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
        fn = fullfile(img_fld, sprintf('TOF_flat_rz%d_loc%d.png',i,j));
        exportgraphics(gcf, fn, 'Resolution', 300);
    end
end

%% Well location
rock.perm = repmat(100*milli*darcy, [G.cells.num, 1]);
rock.poro = repmat(0.5            , [G.cells.num, 1]);
ij_index = G.cells.ijk(G.cells.ijk(:,3)==7,1:2);
clf;
for j = 1:500:2601
    W = verticalWell([], G, rock, 23, 35, [],'Type', 'bhp', 'Val', 30*barsa(), ...
                    'Radius', 0.1, 'InnerProduct', 'ip_tpf', ...
                    'Comp_i', [0, 1]);%,'name','INJ');
    I = ij_index(j,1);
    J = ij_index(j, 2);
    W = verticalWell(W, G, rock, I, J, [],'Type', 'bhp', 'Val', 30*barsa(), ...
                    'Radius', 0.1, 'InnerProduct', 'ip_tpf', ...
                    'Comp_i', [0, 1]);%,'name', 'PROD');
    figure('Position',f_pos_big);
    plotWell(G,W, 'height',100); plotGrid(G,'EdgeAlpha',0.1) %'FaceColor','none',
    set(gca,'YDir','reverse');
    axis off; axis tight; axis equal;
    %view(va, vb)
    fn = fullfile(img_fld, sprintf('Gridflat_rz%d_loc%d.png',i,j));
    exportgraphics(gcf,fn,'Resolution',300);
    close(gcf);
end

%% Well Location Visualization (Binary Mask)
% 전체 격자 수만큼 0으로 채워진 데이터 생성
well_mask = zeros(G.cells.num, 1);

% 첫 번째 고정 유정 (I=23, J=35)의 선형 인덱스 찾기 및 1 대입
% G.cells.indexMap 등을 활용하거나 sub2ind 개념으로 인덱싱 가능
fixed_well_idx = find(G.cells.ijk(:,1)==23 & G.cells.ijk(:,2)==35);
well_mask(fixed_well_idx) = 1;

for j = 1:500:2601
    % 현재 반복문의 유정 위치 (I, J) 인덱스 추출
    curr_I = ij_index(j,1);
    curr_J = ij_index(j,2);
    
    % 해당 위치의 cell index를 찾아 mask를 1로 설정
    curr_well_idx = find(G.cells.ijk(:,1)==curr_I & G.cells.ijk(:,2)==curr_J);
    
    % 루프마다 새로 그리기 위해 임시 마스크 생성 (기존 고정 유정 + 현재 유정)
    temp_mask = well_mask;
    temp_mask(curr_well_idx) = 1;
    
    figure('Position', f_pos_big);
    
    % 1은 하얀색, 0은 검은색(또는 배경색)으로 표현하기 위한 처리
    % 'EdgeColor', 'none'을 주면 격자 테두리 없이 깔끔하게 유정 위치만 보입니다.
    plotCellData(G, temp_mask, 'EdgeColor', 'none');
    
    % Colormap 설정: [0, 0, 0]은 검정(0), [1, 1, 1]은 하얀색(1)
    colormap([0 0 0; 1 1 1]); 
    caxis([0 1]);
    
    set(gca, 'YDir', 'reverse');
    axis off; axis tight; axis equal;
    view(0, 90); % 평면도로 설정 (필요시 조정)

    fn = fullfile(img_fld, sprintf('Gridflat_rz%d_loc%d.png', i, j));
    exportgraphics(gcf, fn, 'Resolution', 300);
    close(gcf); % 메모리 관리를 위해 루프 끝에서 닫아주는 것이 좋습니다.
end
%% Robust - TOF-CNN Scatter & Map
dat_fld= "E:\Projects\RO\Python\EggModel_manuscript";
img_fld = "C:\Users\YHJ\Box\MyBOX\Research\RO\figures_manuscript\graphical_abstract";
cd(dat_fld)
model_name = "OnlyTests";
lr = 0.001;
fn = fullfile('models', model_name, sprintf('lr%g_pred_test_all_2.mat',lr));
data = load(fn);

prefix = "Egg";
pred_NPV = data.avg_pred_NPV_test_top10;
true_NPV = data.avg_true_NPV_test_top10;

% % 2) cmin, cmax, R² 계산
cmax = max([pred_NPV; true_NPV], [], 'all');
cmin = min([pred_NPV; true_NPV], [], 'all');
r2   = get_R2(true_NPV, pred_NPV);
m = cmin/1e6; M = cmax/1e6;

pred_NPV_all = data.pred_NPV_all;

for i = 1:size(pred_NPV_all,2)
    pred_3d = zeros(size(G.cells.indexMap));
    pred_3d(G.cells.ijk(:,3)==7) = pred_NPV_all(:,i);
    figure('Position',f_pos_big);
    plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");
    axis off; axis tight; axis equal;
    figname = sprintf("%s\\%s_pred_rz%d_lr%g.png",img_fld,prefix,i,lr);
    exportgraphics(gcf,figname,'Resolution',300);
end
% Avg Pred map
avg_pred_NPV_all = data.avg_pred_NPV_all_top10;
[~, ii] = max(avg_pred_NPV_all);
ij = active_ij_m(ii,:);
disp("TOF-CNN")
disp(ij)
pred_3d = zeros(size(G.cells.indexMap));
pred_3d(G.cells.ijk(:,3)==7) = avg_pred_NPV_all;

figure('Position',f_pos_big);
plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
set(gca,'YDir','reverse','Fontsize',font_size,'Fontname',"Times New Roman");
axis off; axis tight; axis equal;
figname = sprintf("%s\\%s_pred_lr%g.png",img_fld,prefix,lr);
exportgraphics(gcf,figname,'Resolution',300);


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
    
    % Gaussian method
    Surface = fitGaussian([x, y], z);
    pred = predAndPlotResponseSurface(train_ij_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Gaussian", [], mean_NPV_RS, std_NPV_RS, []);
    preds{end-1,idx} = pred;
    preds_all{end-1,idx} = predAndPlotResponseSurface(train_ij_RS, active_ij_m, train_NPV_RS, dummy_npv, Surface, "Gaussian", [], mean_NPV_RS, std_NPV_RS, []);
    R2_RS(end-1,idx) = get_R2(test_NPV, pred);
    
    % Lowess method
    [Surface, ~] = fit([x, y], z, 'lowess');
    pred = predAndPlotResponseSurface(train_ij_RS, test_ij, train_NPV_RS, test_NPV, Surface, "Lowess", [], mean_NPV_RS, std_NPV_RS, []);
    preds{end,idx} = pred;
    preds_all{end,idx} = predAndPlotResponseSurface(train_ij_RS, active_ij_m, train_NPV_RS, dummy_npv, Surface, "Lowess", [], mean_NPV_RS, std_NPV_RS, []);
    R2_RS(end,idx) = get_R2(test_NPV, pred);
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
legend({"Optimal Location"},"Location","southoutside")
fn = sprintf("%s\\Egg_RSM2_robust_predmap.png",img_fld);
%exportgraphics(gcf,fn,"Resolution",300)