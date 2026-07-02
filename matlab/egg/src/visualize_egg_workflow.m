%% 경로 설정
rt_fld = "E:\Projects\RO\Python\EggModel_manuscript";
img_fld = "C:\Users\YHJ\Box\RO\figures";
cd(rt_fld)

load("Raw\egg_G_2.mat")          % -> G 구조체
nx = 60; ny = 60; nz = 7;

font_name = "Times New Roman";
font_size = 18;

active_ij_m = G.cells.ijk(G.cells.ijk(:,3)==nz,1:2);
active_idx_m = G.cells.indexMap(G.cells.ijk(:,3)==nz) - nx*ny*(nz-1);

%% prediction 파일 불러오기
exp_name = "experiment_lhs_npvde";
pred_dir = fullfile(pwd, "models", exp_name);

% lr = 0.0005;
% seed = 261;

lr = 0.001;
seed = 112;
% 편한 파일명용 lr 문자열
lr_str = compose("%.3g", lr);

fn = fullfile(pred_dir, sprintf("cnn_lr%s_seed%d_pred.mat",lr_str,seed));
S = load(fn);  % S.pred_NPV, S.true_NPV, S.r2

pred_NPV = S.pred_NPV(:);
true_NPV = S.true_NPV(:);
pred_RSM = S.pred_RSM(:);

%% Training points with perm or not
load(sprintf("samples_seed%d.mat",seed));
train_ij = active_ij_m(train_idx+1,:);
val_ij = active_ij_m(val_idx+1,:);

figure; hold on; axis equal; axis tight; grid on;
scatter(train_ij(:,1),train_ij(:,2),'o','LineWidth',1.5)
scatter(val_ij(:,1),val_ij(:,2),'x','LineWidth',1.5)

xticks(0:10:60); yticks(0:10:60);
xlim([0 60]); ylim([0 60]);
hold off; 
set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
legend({"Training","Validation"},"Location","southoutside")
fn = fullfile(img_fld, sprintf('trainingpoints_seed%d.png', seed));
exportgraphics(gcf, fn, 'Resolution', 300);

%% 스캐터 그리기

% train/val 인덱스 불러오기
samp = load(fullfile(pwd, sprintf('samples_seed%d.mat', seed)), '-mat');
train_idx = samp.train_idx(:)+1;
val_idx   = samp.val_idx(:)+1;

% 공통 축 범위 (백만 단위)
m = min([true_NPV; pred_NPV], [], "all")/1e6;
M = max([true_NPV; pred_NPV], [], "all")/1e6;


for i = 1:3
    switch i
        case 1   % TRAIN
            idx   = train_idx(:);
            split = 'train';
        case 2   % VAL
            idx   = val_idx(:);
            split = 'val';
        case 3   % TEST
            mask = true(numel(true_NPV),1);
            mask([train_idx; val_idx]) = false;
            idx   = find(mask);
            split = 'test';
    end

    x = true_NPV(idx)/1e6;
    y = pred_NPV(idx)/1e6;

    % R^2
    r2 = get_R2(x, y);

    % 그림
    figure
    plot_scatter(x, y, [], font_size, r2);
    xlabel('True NPV [MM$]');
    ylabel('Predicted NPV [MM$]');grid on;
    set(gca, 'FontSize', font_size, 'FontName', "Times New Roman");
    legend({'Prediction results','y = x'}, 'Location','southoutside');

    % 저장 파일명
    fn = fullfile(img_fld, sprintf('scatter_%s_lr%s_seed%d.png', split, lr_str, seed));
    exportgraphics(gcf, fn, 'Resolution', 300);
end


figure;
plot_scatter(true_NPV/1e6,pred_RSM/1e6,[],font_size,r2_RSM)
clim([m M])
set(gca,'FontName',font_name)
legend({"Prediction results","y=x"},"Location","southoutside")
figname = sprintf("%s\\scatter_RSM_seed%d.png",img_fld,seed);
exportgraphics(gcf,figname,'Resolution',300);

%% mispred
mispred1 = pred_NPV-true_NPV > 2.5e5;
mispred2 = -pred_NPV+true_NPV > 3e5;

mispred = mispred1 | mispred2;
mispred_ij1 = active_ij_m(mispred1,:);
mispred_ij2 = active_ij_m(mispred2,:);
mispred_ij = active_ij_m(mispred,:);

figure;
plot_scatter(true_NPV/1e6,pred_NPV/1e6,[],font_size-1,[])
hold on;
scatter(true_NPV(mispred1)/1e6,pred_NPV(mispred1)/1e6,'red','o',LineWidth=1,SizeData=70)
scatter(true_NPV(mispred2)/1e6,pred_NPV(mispred2)/1e6,'red','x',LineWidth=1,SizeData=100)

clim([m M])
set(gca,'FontName',font_name)
lgd = legend({"Prediction results","y=x","Overestimated Outliers","Underestimated Outliers"},"Location","southoutside");
%lgd.Layout.Tile = 'south';   % 하단 중앙 배치
lgd.FontSize = 14;
figname = sprintf("%s\\outliers_on_scatter.png",img_fld);
exportgraphics(gcf,figname,'Resolution',300);
%% Training + Mispred on pred map
NPV_merged = [pred_NPV, true_NPV];
legend_label = {"Predicted NPV Map","True NPV Map"};
fn_label = {"pred","true","RSM"};
for i = 1:2
    figure; hold on; axis equal; axis tight; grid on; 
    NPV = NPV_merged(:,i);
    plotCellData(G,NPV/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    scatter(mispred_ij1(:,1)*8-4,mispred_ij1(:,2)*8-4,'red','o','LineWidth',1.5)
    scatter(mispred_ij2(:,1)*8-4,mispred_ij2(:,2)*8-4,'red','x','LineWidth',1.5)
    %scatter(train_ij(:,1)*8-4,train_ij(:,2)*8-4,'cyan','x','LineWidth',1.5)
    % scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','LineWidth',1.5)
    clim([m M]); hold off; colorbar; 
    set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
    legend({legend_label{i}, "Overestimated Outliers","Underestimated Outliers"},"Location","southoutside")
    figname = sprintf("%s\\%s_lr%s_seed%d.png",img_fld,fn_label{i},lr_str,seed);
    exportgraphics(gcf,figname,'Resolution',300);
end
%%
NPV_merged = [pred_NPV, true_NPV, pred_RSM];
legend_label = {"Predicted NPV Map","True NPV Map", "Predicted NPV Map"};
fn_label = {"pred","true","RSM"};
for i = 1:3
    figure; hold on; axis equal; axis tight; grid on; 
    NPV = NPV_merged(:,i);
    plotCellData(G,NPV/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    [~, ii] = max(NPV);
    ij = active_ij_m(ii,:);
    disp(fn_label{i})
    disp(ij)

    hold on
    scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
    colorbar; set(gca,'YDir','reverse','FontSize',font_size,'FontName',font_name); clim([m,M]); 
    hold off
    legend({legend_label{i}, "Selected Location"},"Location","southoutside")
    figname = sprintf("%s\\%s_lr%s_seed%d.png",img_fld,fn_label{i},lr_str,seed);
    exportgraphics(gcf,figname,'Resolution',300);
end

%% Robust training points

load("Raw\99points_ij.mat")
figure; hold on; axis equal; axis tight; grid on;
scatter(train_ij(:,1),train_ij(:,2),'o','LineWidth',1.5)
scatter(val_ij(:,1),val_ij(:,2),'x','LineWidth',1.5)
scatter(test_ij(:,1),test_ij(:,2),'diamond','LineWidth',1.5)

xticks(0:10:60); yticks(0:10:60);
xlim([0 60]); ylim([0 60]);
hold off; 
set(gca,'YDir','reverse', 'FontSize', font_size-1, 'FontName',font_name);
legend({"Training","Validation", "Test"},"Location","southoutside")
fn = fullfile(img_fld, 'trainingpoints_robust.png');
exportgraphics(gcf, fn, 'Resolution', 300);