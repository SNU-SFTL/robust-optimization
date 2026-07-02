clear; close all;
rt_fld = "E:\Projects\RO\Python\EggModel_manuscript";
img_fld = "C:\Users\YHJ\Box\RO\figures_manuscript";

cd(rt_fld)
load("Raw\egg_G_2.mat")
nx = 60; ny = 60; nz = 7;

font_name = "Times New Roman";
font_size = 16;
f_pos = [100 100 290 290];

active_ij_m = G.cells.ijk(G.cells.ijk(:,3)==nz,1:2);
n_active = size(active_ij_m,1);
active_idx_m = G.cells.indexMap(G.cells.ijk(:,3)==nz) - nx*ny*(nz-1);
%% Fig 13. Egg permeability
load("Raw\egg_perm.mat")
perm7 = perm(G.cells.indexMap(G.cells.ijk(:,3)==7),1);
logperm7 = log10(perm7);
% lorenz_constant = lorenz(reshape(perm(:,1),1,[]));
% fprintf("Lorenz constant of Eggmodel permeability: %.3f\n",lorenz_constant)
%% physical distance
physical_distance = zeros(2601, 1);
injection_well = [23, 35];
for idx = 1:length(active_ij_m)
    i = active_ij_m(idx, 1);
    j = active_ij_m(idx, 2);
    physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
end
physical_distance = (physical_distance - min(physical_distance)) / (max(physical_distance) - min(physical_distance));  % 정규화
%% Egg Base Case
close all;
load("models\Single\model1_0_predall.mat")
load("Raw\ij.mat")

train_idx = which_index(active_ij_m,train_ij);
val_idx = which_index(active_ij_m,val_ij);

m = min([true_NPV;pred_NPV],[],"all")/1e6;
M = max([true_NPV;pred_NPV],[],"all")/1e6;

for i = 3
    figure('Position',f_pos); hold on; axis equal; axis tight; grid on;
    switch i
        case 1
            r2 = get_R2(true_NPV(train_idx),pred_NPV(train_idx));
            plot_scatter(true_NPV(train_idx)/1e6,pred_NPV(train_idx)/1e6,[],font_size,r2)
            fn = sprintf("")
        case 2
            r2 = get_R2(true_NPV(val_idx),pred_NPV(val_idx));
            plot_scatter(true_NPV(val_idx)/1e6,pred_NPV(val_idx)/1e6,[],font_size,r2)
        case 3
            true_NPV([train_idx;val_idx])=[];
            pred_NPV([train_idx;val_idx])=[];
            r2 = get_R2(true_NPV,pred_NPV);
            plot_scatter(true_NPV/1e6,pred_NPV/1e6,[],font_size,r2)
    end
    clim([m M])
    set(gca,'FontName',font_name)
    %legend({"Prediction results","y=x"},"Location","southoutside")
end

load("models\Single\model1_0_predall.mat")
mispred1 = pred_NPV-true_NPV > 1.3e5;
mispred2 = true_NPV > 5e5 & pred_NPV < 4e5;

mispred = mispred1 | mispred2;
mispred_ij = active_ij_m(mispred,:);

figure;
plot_scatter(true_NPV/1e6,pred_NPV/1e6,[],font_size,[])
hold on;
scatter(true_NPV(mispred)/1e6,pred_NPV(mispred)/1e6,'red',LineWidth=2)
clim([m M])
set(gca,'FontName',font_name)
%legend({"Prediction results","y=x","Outliers"},"Location","southoutside")
hold off

%% Training + Mispred on pred map
for i = 1
    figure; hold on; axis equal; axis tight; grid on; 
    scatter(train_ij(:,1)*8-4,train_ij(:,2)*8-4,'red','o','LineWidth',1.5)
    scatter(mispred_ij(:,1)*8-4,mispred_ij(:,2)*8-4,'green','x','LineWidth',1.5)
    % scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','LineWidth',1.5)
    switch i
        case 1
            plotCellData(G,pred_NPV/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
        case 2
            plotCellData(G,true_NPV/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    end
   
    clim([m M])
    hold off; colorbar; 
    set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name);
    legend({"Outliers"},"Location","southoutside")
end
%%
for i = 1:2
    figure; hold on; axis equal; axis tight; grid on; 
    switch i
        case 1
            NPV = pred_NPV;
        case 2
            NPV = true_NPV;
    end
    [~, ii] = max(NPV);
    ij = active_ij_m(ii,:);
    hold on
    scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
    plotCellData(G,NPV/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    colorbar; set(gca,'YDir','reverse','FontSize',font_size,'FontName',font_name); clim([m,M]); 
    hold off
    legend({"Selected Location"},"Location","southoutside")
    figname = sprintf("%s\\TrueMap.png",img_fld);
    exportgraphics(gcf,figname,'Resolution',300);
end

%% RSM pred map
%train_coords_RS = [train_ij; val_ij]; %train_ij;% 
train_1d_RS = [train_idx; val_idx];%train_idx;%
train_coords_RS = active_ij_m(train_1d_RS,:);
train_NPV_RS = true_NPV(train_1d_RS);
mean_NPV_RS = mean(train_NPV_RS);
std_NPV_RS = std(train_NPV_RS);
m = min(train_NPV_RS)/1e6; M = max(train_NPV_RS)/1e6;
train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));
x = train_coords_RS(:,1);
y = train_coords_RS(:,2);
z = train_NPV_RS_scaled;

Surface = scatteredInterpolant(x, y, z, 'natural');
pred = predAndPlotResponseSurface(train_coords_RS,active_ij_m,train_NPV_RS,true_NPV,Surface,"Interpolation",'natural',mean_NPV_RS,std_NPV_RS,false);
R2 = get_R2(true_NPV, pred);
display(R2)
figure; hold on; axis equal; axis tight; grid on; colorbar;

[~, ii] = max(pred);
ij = active_ij_m(ii,:);
hold on
scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
plotCellData(G,pred/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
set(gca,'YDir','reverse', 'FontSize', font_size, 'FontName',font_name); clim([m M])
legend({"Selected Location"},"Location","southoutside")
figname = sprintf("%s\\Scatter_RSM.png",img_fld);
%% boxcox
trans_TOF = zeros(size(TOF_vector));
for i = 1:size(TOF_vector,2)
    trans_TOF(:,i) = boxcox(TOF_vector(:,i)+0.0001);
end

trans_TOFI = boxcox(TOFI_vector+0.0001);
%trans_TOFI = (trans_TOFI - min(trans_TOFI,[],"all")) / (max(trans_TOFI,[],"all") - min(trans_TOFI,[],"all"));
%% mispred 중 몇개만 골라 각각의 TOFI 위에 표시 
%{
for i = 1:3:7%nnz(mispred1)
    mispredTOF = trans_TOF(:,mispred1);
    figure; axis equal; axis tight; grid on; hold on;
    set(gca,'YDir','reverse'); colorbar

    plotCellData(G,mispredTOF(:,i),G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    scatter(mispred1_ij(i,1)*8-4,mispred1_ij(i,2)*8-4,'red','o')
    hold off
    title("boxcox TOF - layer 7, idx "+num2str(mispred1_idx(i)))
end
%}
%% Points on Maps

poly = [22, 33, 44,55];
itp = ["linear", "nearest", "natural"];
font_size = 10;
R2_RS = zeros([length([poly,itp])+2,4]);

% training data points
% sampling_train = {'cumgrad'};%{'uniform', 'tof', 'xytof', 'gradient', 'gradpenalty'};%{'xygrad'};%
% sampling_val = {'cumgrad'};%{'uniform', 'tof', 'xytof', 'gradient', 'gradpenalty'};%{'xygrad'};%
sampling_method = {'lhs'};
points = {'training'};%,'mispred','mispred sample'};
maps = {'TOFI'};%,'logperm','predNPV','trueNPV'}; %{'physical distance'};%'logperm',,'predNPV','trueNPV'
for seed = 0%:4
% seed = "[]";
    for s = 1:length(sampling_method)
        % for t = 1:length(sampling_train)
        %     for v = 1:length(sampling_val)
                seed = num2str(seed);
                % % mt = sampling_train{t};
                % mt = sampling_method{s};
                % fn = sprintf("Dataset\\train_ij_%s_%s.mat",mt,seed);
                % load(fn) 
                % train_coords = active_ij_m(train_1d+1,:);
                % % mv = sampling_val{v};
                % mv = sampling_method{s};
                % fn = sprintf("Dataset\\val_ij_%s_%s.mat",mv,seed);
                % load(fn)
                % val_coords = active_ij_m(val_1d+1,:);
                
                % fn = sprintf("models\\sampling_methods_cdfsampling\\%s_%s_%s_%s_pred.mat",mt,seed,mv,seed);
                % load(fn)
                % pred_3d = zeros(size(G.cells.indexMap));
                % true_3d = zeros(size(G.cells.indexMap));
                % pred_3d(G.cells.ijk(:,3)==7) = pred_NPV;
                % true_3d(G.cells.ijk(:,3)==7) = true_NPV;
                % r2 = get_R2(true_NPV, pred_NPV);
                % [rho, pval] = corr(true_NPV, pred_NPV, 'Type', 'Spearman');
                % fprintf("Eggmodel - Spearman's rho: %.4f, p-value: %.4f\n", rho, pval);
                % figure; 
                % scatter(true_NPV,pred_NPV) 
                % axis equal; axis tight; grid on; box on; 
                % ylabel('pred NPV'); xlabel('true NPV')
                % title(sprintf("Scatter plot - %s, %s (R2 = %.2f)",mt, mv,r2))
                % figname = sprintf("image\\cdf_sampling\\Scatter_%s_%s_%s_%s.png",mt,seed,mv,seed);
                % exportgraphics(gcf,figname,'Resolution',300);
        
                for i = 1:numel(points)
                    for j = 1:numel(maps)
                        point = points{i};
                        figure; hold on; axis equal; axis tight; grid on; 
                        switch point
                            case 'training'
                                scatter(train_coords(:,1)*8-4,train_coords(:,2)*8-4,'red','LineWidth',1.5)
                                % scatter(test_ij(:,1),test_ij(:,2),'red')
                                scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','LineWidth',1.5)
                                legend({'train','val','map'},'Location','southoutside')
        
                            case 'mispred'
                                scatter(mispred1_ij(:,1)*8-4,mispred1_ij(:,2)*8-4,'red','LineWidth',1.5)
                                scatter(mispred2_ij(:,1)*8-4,mispred2_ij(:,2)*8-4,'black','LineWidth',1.5)
                                scatter(mispred3_ij(:,1)*8-4,mispred3_ij(:,2)*8-4,'cyan','LineWidth',1.5)
        
                            case 'mispred sample'
                                scatter(mispred1_ij(10:10:30,1)*8-4,mispred1_ij(10:10:30,2)*8-4,'red','o','LineWidth',1.5)
                                % scatter(mispred2_ij(:,1)*8,mispred2_ij(:,2)*8,'green')
                                % scatter(mispred3_ij(:,1)*8,mispred3_ij(:,2)*8,'cyan')
                        end
                        
                        map = maps{j};
                        switch map
                            case 'predNPV'
                                plotCellData(G,pred_3d,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
                                clim([0 1.2e6])
        
                            case 'trueNPV'
                                plotCellData(G,true_3d,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
                                clim([0 1.2e6])
        
                            case 'perm'
                                plotCellData(G,perm(G.cells.indexMap,1),G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
        
                            case 'logperm'
                                plotCellData(G,logperm7,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
        
                            case 'TOFI'
                                plotCellData(G,trans_TOFI,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
        
                            case 'physical distance'
                                plotCellData(G,physical_distance,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
                        end
        
                        hold off; colorbar; set(gca,'YDir','reverse');
                        titlestr1 = point + " points on " + map + " map";
                        if point == "training"
                            titlestr2 =  "(train:" + num2str(length(train_1d)) + ", val:" + num2str(length(val_1d)) +")";
                        else
                            titlestr2 = [];
                        end
                        title({titlestr1, titlestr2})
        
                        figname = sprintf("image\\cdf_sampling\\%s_%s_%s_%s_%s.png",titlestr1,mt,seed,mv,seed);
                        exportgraphics(gcf,figname,'Resolution',300);
                        close all;
                    end
                end        
            % end
   end

    % Response Surface
    seed = str2num(seed)+1;
    train_coords_RS = [train_coords; val_coords]; 
    train_1d_RS = [train_1d, val_1d]+1;
    train_NPV_RS = true_NPV(train_1d_RS);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS = std(train_NPV_RS);
    train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));
    
    test_ij = active_ij_m;
    test_NPV = true_NPV;
    
    x = train_coords_RS(:,1);
    y = train_coords_RS(:,2);
    z = train_NPV_RS_scaled;
    
    h = figure;
    for p = 1:length(poly)
        subplot(3,3,p);
        Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
        pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS,test_NPV,Surface,"Polynomial",num2str(poly(p)),mean_NPV_RS,std_NPV_RS);
        R2_RS(p,seed) = get_R2(test_NPV, pred);
        plot_scatter(test_NPV, pred,{"Polynomial"+num2str(poly(p)),"R2 = "+num2str(R2_RS(p))}, font_size);
    end
    
    for i = 1:length(itp)
        subplot(3,3,i+4);
        Surface = scatteredInterpolant(x, y, z, itp(i));
        pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Interpolation",itp(i),mean_NPV_RS,std_NPV_RS);
        R2_RS(i+4,seed) = get_R2(test_NPV, pred);
        plot_scatter(test_NPV, pred, {"Interpolation - "+itp(i),"R2 = "+num2str(R2_RS(i+4))},font_size);    
    end
    
%    Gaussian
    subplot(3,3,8);
    Surface = fitGaussian(x, y, z);
    pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Gaussian",[],mean_NPV_RS,std_NPV_RS);
    R2_RS(end-1,seed) = get_R2(test_NPV, pred);
    plot_scatter(test_NPV, pred, {"Gaussian","R2 = "+num2str(R2_RS(end-1))}, font_size);
    
    % Lowess
    subplot(3,3,9);
    [Surface, ~] = fit([x, y], z, 'lowess');
    pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Lowess",[],mean_NPV_RS,std_NPV_RS);
    R2_RS(end,seed) = get_R2(test_NPV, pred);
    plot_scatter(test_NPV, pred, {"Lowess","R2 = "+num2str(R2_RS(end))}, font_size); 
    
    sgtitle(sprintf("Response Surface Results - seed %s",seed))
    cd(img_fld)
    fn_scatter_RS = sprintf("Scatter_RS_case%d_test%.1f.png",case_nums(ic),test_pct);
    h.Units = 'inches';  
    h.OuterPosition = [0.25 0.25 11 12];
    % exportgraphics(h,fn_scatter_RS)
    % 
    % save(sprintf("results_manuscript_case%d.mat",case_nums(ic)),"train_ij","val_ij","test_ij","test_NPV","NPV","pred_test","pred_all","R2_test","R2_test","R2_RS");
end



%% Averaged pred map

load("models\Ensemble\eval_results_selected.mat")

figure;
plot_scatter(avg_true/1e6,avg_pred/1e6,[],font_size,ensemble_r2)
legend({'Prediction results','y=x'},"Location","southoutside");
set(gca,"FontName",font_name, "FontSize",font_size)
fn = sprintf("%s\\Robust_scatter.png",img_fld);
exportgraphics(gcf,fn,"Resolution",300)


% load("models\Ensemble\all_pred.mat")
% load("Raw\egg_G_2.mat")
% % 
% [a, i] = max(avg_pred);
% ij = active_ij_m(i,:);
% figure;
% plotCellData(G,avg_pred/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1);
% hold on
% scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
% set(gca,"YDir","reverse","FontName",font_name, "FontSize",font_size)
% axis tight; axis equal; box on; colorbar;
% fn = sprintf("%s\\Robust_avg_pred_map.png",img_fld);
% exportgraphics(gcf,fn,"Resolution",300)

%% Points on Maps

poly = [22, 33, 44,55];
itp = ["linear", "nearest", "natural"];
font_size = 14;
R2_RS = zeros([length([poly,itp])+2,15]);

num_idx = 15;
num_methods = 9;

dat_fld= "E:\Projects\RO\Python\EggModel_manuscript";
cd(dat_fld)

model_name = "OnlyTests";
files = dir(fullfile('models', model_name, 'lr0.001_pred_test_all.mat'));

img_dir = "C:\Users\YHJ\Box\RO\figures_manuscript";

points = {'training','mispred'};%,'mispred sample'};
maps = {'predNPV','trueNPV'};%,'logperm','predNPV','trueNPV'}; %{'physical distance'};%'logperm',,'predNPV','trueNPV'


for k = 1:numel(files)
    %clf;
    fn_full = fullfile(files(k).folder, files(k).name);
    [~, fn_base, ~] = fileparts(fn_full);
    [parent, model_name] = fileparts(files(k).folder);

    % Split: {'Case3','mt','seed','mv','seed','5pct','pred'}
    parts = split(fn_base, '_');

    % idx: Case<idx> 에서 숫자만
    lr = sscanf(parts{1}, 'lr%f');

    dat_tag = fn_base;
    prefix = "top10";
    % % 1) .mat 파일 로드
    data = load(fn_full);
    pred_NPV = data.avg_pred_NPV_test_top10;
    true_NPV = data.avg_true_NPV_test_top10;

    % % 2) cmin, cmax, R² 계산
    cmax = max([pred_NPV; true_NPV], [], 'all');
    cmin = min([pred_NPV; true_NPV], [], 'all');
    r2   = get_R2(true_NPV, pred_NPV);
    m = cmin/1e6; M = cmax/1e6;
    
    for i = 1:2
        figure('Position',f_pos);
        switch i
            case 1
                plot_scatter(true_NPV/1e6,pred_NPV/1e6,[],font_size,r2)
                xlim([m, M]); ylim([m, M])
                %legend({'Prediction results','y = x'}, 'Location','southoutside')
                figname = sprintf("%s\\%s_Scatter_lr%.3f_test.png",img_fld,prefix,lr);
                
            case 2
                pred_NPV_all = data.avg_pred_NPV_all_top10;

                [~, ii] = max(pred_NPV_all);
                ij = active_ij_m(ii,:);

                pred_3d = zeros(size(G.cells.indexMap));
                pred_3d(G.cells.ijk(:,3)==7) = pred_NPV_all;
                plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
                hold on
                scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
                colorbar; set(gca,'YDir','reverse'); clim([m,M]); 
                figname = sprintf("%s\\%s_predmap_lr%.3f_all.png",img_fld,prefix,lr);
        end
        axis equal; axis tight; grid on; box on;
        set(gca,'Fontsize',font_size,'Fontname',"Times New Roman");
        exportgraphics(gcf,figname,'Resolution',300);
        % close all;
    end

    % for i = 1:numel(points)
    %     for j = 1:numel(maps)
    %         point = points{i};
    %         figure; hold on; axis equal; axis tight; grid on; 
    %         switch point
    %             case 'training'
    %                 scatter(train_ij(:,1)*8-4,train_ij(:,2)*8-4,'red','LineWidth',1.5)
    %                 % scatter(test_ij(:,1),test_ij(:,2),'red')
    %                 scatter(val_ij(:,1)*8-4,val_ij(:,2)*8-4,'green','LineWidth',1.5)
    %                 legend({'train','val','map'},'Location','southoutside')
    % 
    %             case 'mispred'
    %                 scatter(mispred1_ij(:,1)*8-4,mispred1_ij(:,2)*8-4,'red','LineWidth',1.5)
    %                 scatter(mispred2_ij(:,1)*8-4,mispred2_ij(:,2)*8-4,'black','LineWidth',1.5)
    %                 scatter(mispred3_ij(:,1)*8-4,mispred3_ij(:,2)*8-4,'cyan','LineWidth',1.5)
    % 
    %             case 'mispred sample'
    %                 scatter(mispred1_ij(10:10:30,1)*8-4,mispred1_ij(10:10:30,2)*8-4,'red','o','LineWidth',1.5)
    %                 % scatter(mispred2_ij(:,1)*8,mispred2_ij(:,2)*8,'green')
    %                 % scatter(mispred3_ij(:,1)*8,mispred3_ij(:,2)*8,'cyan')
    %         end
    % 
    %         map = maps{j};
    %         switch map
    %             case 'predNPV'
    %                 plotCellData(G,pred_3d,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    %                 clim([m,M])
    % 
    %             case 'trueNPV'
    %                 plotCellData(G,true_3d,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    %                 clim([m,M])
    % 
    %             case 'perm'
    %                 plotCellData(G,perm(G.cells.indexMap,1),G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    % 
    %             case 'logperm'
    %                 plotCellData(G,logperm7,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    % 
    %             case 'TOFI'
    %                 plotCellData(G,trans_TOFI,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    % 
    %             case 'physical distance'
    %                 plotCellData(G,physical_distance,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
    %         end
    % 
    %         hold off; colorbar; set(gca,'YDir','reverse');
    %         titlestr1 = point + " points on " + map + " map";
    %         if point == "training"
    %             titlestr2 =  "(train:" + num2str(length(train_1d)) + ", val:" + num2str(length(val_1d)) +")";
    %         else
    %             titlestr2 = [];
    %         end
    %         % title({titlestr1, titlestr2})
    % 
    %         figname = sprintf("%s\\%s_lr%.3f_idx%d.png",img_dir,titlestr1,lr,idx+1);
    %         exportgraphics(gcf,figname,'Resolution',300);
    %         close all;
    %     end
    % end        
end
%%
load('Raw\NPV_egg_99points_new.mat')
load("Raw\99points_1d_idx.mat")
total_ij = active_ij_m(total_1d,:);
train_ij = active_ij_m(train_1d,:);
val_ij = active_ij_m(val_1d,:);
train_ij_RS = [train_ij; val_ij];

preds = cell(num_methods, 10);
preds_all = cell(num_methods, 10);
R2_RS = zeros(num_methods,10);


for idx = 1:15
    if ismember(idx,top_10_1d+1)
        
    else
        continue
    end
    train_NPV_RS = NPV(1:81, idx);
    mean_NPV_RS = mean(train_NPV_RS);
    std_NPV_RS = std(train_NPV_RS);
    train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS, mean_NPV_RS, std_NPV_RS))';
    
    test_idx = 82:2:99;
    test_ij = total_ij(test_idx,:);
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

% each model's 최적 방법 선택
[best_r2_rsm, best_idx_rsm] = max(R2_RS);
best_preds = cell2mat(preds(best_idx_rsm));
best_preds_all = cell2mat(preds_all(best_idx_rsm));

% 전체 idx에 대한 평균
mean_pred = mean(best_preds,2);
mean_pred_all = mean(best_preds_all, 2);
mean_true_NPV = mean(NPV(test_idx, top_10_1d+1),2);
final_R2 = get_R2(mean_true_NPV,mean_pred);

% scatter plot
figure('Position',f_pos);
plot_scatter(mean_true_NPV/1e6, mean_pred/1e6, [], 18, final_R2);
axis tight; axis equal;grid on;
set(gca, 'FontSize', 18, 'FontName', 'Times New Roman');
xlim([0.3 0.7]); ylim([0.3 0.7]);
%legend({'Prediction results','y=x'},'Location','southoutside')
fn = sprintf("%s\\RSM_scatter_test2.png",img_fld);
exportgraphics(gcf,fn,'Resolution',300);

pred_3d = zeros(size(G.cells.indexMap));
pred_3d(G.cells.ijk(:,3)==7) = mean_pred_all;
[a, i] = max(mean_pred_all);
ij = active_ij_m(i,:);
figure('Position',f_pos);
plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1);
hold on
scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
set(gca,"YDir","reverse","FontName",font_name, "FontSize",font_size)
axis tight; axis equal; box on; colorbar;
clim([m,M]);
fn = sprintf("%s\\RSM_avg_pred_map2.png",img_fld);
exportgraphics(gcf,fn,"Resolution",300)
%% Averaged pred map

load("models\Ensemble\eval_results_selected.mat")

figure('Position',f_pos);
plot_scatter(avg_true/1e6,avg_pred/1e6,[],font_size,ensemble_r2)
% legend({'Prediction results','y=x'},"Location","southoutside");
set(gca,"FontName",font_name, "FontSize",font_size)
fn = sprintf("%s\\Robust_scatter.png",img_fld);
exportgraphics(gcf,fn,"Resolution",300)


% load("models\Ensemble\all_pred.mat")
% load("Raw\egg_G_2.mat")
% 
% [a, i] = max(avg_pred);
% ij = active_ij_m(i,:);
% figure;
% plotCellData(G,avg_pred/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1);
% hold on
% scatter(ij(1)*8-4, ij(2)*8-4, 120, 'red',LineWidth=2.5)
% set(gca,"YDir","reverse","FontName",font_name, "FontSize",font_size)
% axis tight; axis equal; box on; colorbar;
% fn = sprintf("%s\\Robust_avg_pred_map.png",img_fld);
% exportgraphics(gcf,fn,"Resolution",300)

%%
figure('Position',f_pos);
npv1 = best_preds_all(:,1);
r21 = get_R2(npv1/1e6, NPV/1e6);
plot_scatter(npv1/1e6, NPV/1e6, [], 18, r21);
axis tight; axis equal;grid on; %xlim([m, M]); ylim([m, M])
set(gca, 'FontSize', 18, 'FontName', 'Times New Roman');
% legend({'Prediction results','y=x'},'Location','southoutside')
fn = sprintf("C:\\Users\\YHJ\\Downloads\\RSM_scatter_test2_case1.png");
exportgraphics(gcf,fn,'Resolution',300);
pred_3d = zeros(size(G.cells.indexMap));
pred_3d(G.cells.ijk(:,3)==7) = npv1;
[a, i] = max(npv1);
ij = active_ij_m(i,:);
figure;
plotCellData(G,pred_3d/1e6,G.cells.ijk(:,3)==7,'EdgeAlpha',0.1);
set(gca,"YDir","reverse","FontName",font_name, "FontSize",font_size)
axis tight; axis equal; box on; colorbar;
clim([min(NPV)/1e6, max(NPV)/1e6])
fn = sprintf("%s\\RSM_avg_pred_map2_case1.png",img_fld);
exportgraphics(gcf,fn,"Resolution",300)

% %% Rel perm
% % ---- Water relperm data ----
% Sw  = [0.00 0.10 0.20 0.30 0.38 0.46 0.53 0.61 0.69 0.77 0.84 0.92 1.00];
% krw = [0.00 0.00 0.00 0.00 0.000152 0.002439 0.012346 0.039018 0.09526 0.197531 0.36595 0.624295 1.00];
% 
% % ---- Gas relperm data ----
% Sg  = [0.00 0.08 0.16 0.23 0.31 0.39 0.47 0.54 0.62 0.70];
% krg = [0.00 0.00 0.000407 0.005831 0.024131 0.064892 0.140566 0.269314 0.484797 1.00];
% 
% % ---- 공통 축 만들기 (Sw vs. Sg 관계) ----
% % 여기서는 Sw + Sg = 1 로 가정
% Sw_fromSg = 1 - Sg;
% f_pos = [100 100 400 400];
% % ---- Plot ----
% figure('Position',f_pos); hold on; grid on;
% plot(Sw, krw, 'bo-','LineWidth',1.5,'MarkerFaceColor','b');       % water relperm
% plot(Sw_fromSg, krg, 'rs-','LineWidth',1.5,'MarkerFaceColor','r'); % gas relperm (공통 Sw 축)
% hold off;
% xlabel('S_w');
% ylabel('k_r');
% 
% axis tight; axis equal; box on; axis square;
% xlim([0, 1]); ylim([0, 1])
% set(gca,"FontName",font_name, "FontSize",font_size-4)
% legend('k_{rw} (water)','k_{rg} (gas)','Location','north');
% fn = sprintf("%s\\Relperm.png",img_fld);
% exportgraphics(gcf,fn,"Resolution",300)
