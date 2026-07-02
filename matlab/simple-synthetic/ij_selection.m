seed = 0;
total_pct = [1,2.5,4];
nx = 61; ny = 61;
ic = 1;
inj_ij = [31,31];

active_ij_m = zeros(nx*ny, 2);
index = 1;
for j = 1:ny
    for i = 1:nx
        active_ij_m(index, :) = [i, j];
        index = index + 1;
    end
end

active_idx_m = (1:nx*ny)';
%% permeability
k_shale = [0.001, 0.01, 0.1];
k_sand = [100, 10, 1];
highperm = 23:39;


%% physical distance
% physical_distance = zeros(2601, 1);
% injection_well = [22, 34];  % 0-based index 적용
% for idx = 1:length(active_ij_m)
%     i = active_ij_m(idx, 1);
%     j = active_ij_m(idx, 2);
%     physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
% end
% physical_distance = (physical_distance - min(physical_distance)) / (max(physical_distance) - min(physical_distance));  % 정규화
%% mispreds
mispred1 = true_NPV < 3.5e5 & pred_NPV > 4e5; % 2601 중 예측 잘 못한 지점들 1로 표시
mispred2 = true_NPV > 9e5 & pred_NPV < 8e5;
mispred3 = true_NPV > 5e5 & true_NPV < 8e5 & pred_NPV < 4e5;

% mispred1_idx = active_idx_m(mispred1);
% mispred2_idx = active_idx_m(mispred2);
% mispred3_idx = active_idx_m(mispred3);
% 
% mispred1_ij = active_ij_m(mispred1,:);
% mispred2_ij = active_ij_m(mispred2,:);
% mispred3_ij = active_ij_m(mispred3,:);

% % Mispred points on scatter
font_size = 14;
m = min(true_NPV/1e6,[],"all");
M = max(true_NPV/1e6,[],"all");
figure; hold on; axis equal; axis tight; grid on; box on;
plot(m:0.01:M,m:0.01:M,'Color','r','LineWidth',2)

scatter(true_NPV/1e6,pred_NPV/1e6,'blue') 
% scatter(true_NPV(mispred1),pred_NPV(mispred1),'red')
% scatter(true_NPV(mispred2),pred_NPV(mispred2),'black')
% scatter(true_NPV(mispred3),pred_NPV(mispred3),'cyan')

hold off
set(gca,'FontSize',font_size,'FontName','Times New Roman')
legend({'y = x','Prediction results'},'Location','southoutside')
ylabel('Pred NPV [MM$]'); xlabel('True NPV [MM$]')
% title('Scatter plot and mispred points')
saveas(gcf,'./image/Case1_simple.png')
%% boxcox
% trans_TOF = zeros(size(TOF_vector));
% for i = 1:size(TOF_vector,2)
%     trans_TOF(:,i) = boxcox(TOF_vector(:,i)+0.0001);
% end

trans_TOFI = boxcox(TOFI_vector+0.0001);
trans_TOFI = (trans_TOFI - min(trans_TOFI,[],"all")) / (max(trans_TOFI,[],"all") - min(trans_TOFI,[],"all"));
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
pct = 2;
sampling_method = {'uniform'};
points = {'training'};%,'mispred','mispred sample'};
maps = {'predNPV','trueNPV'}; %{'physical distance'};%'logperm',,'predNPV','trueNPV','TOFI','logperm',
model_name = 'addlogperm_1fc';
for idx = 0:2
    k = ones([61,61])*k_shale(idx+1);
    k(highperm,:) = k_sand(idx+1);
    k = reshape(k,[61*61,1]);
    logk = log10(k);
    phi = ones(size(k))*0.2;
    
    lorenz_constant = lorenz(k');
    fprintf("Lorenz constant of Case %d permeability: %.3f\n",idx,lorenz_constant)
    for seed = 0
        % seed = "[]";
        % seed = 0;
        for s = 1:length(sampling_method)
            seed = num2str(seed);
            mt = sampling_method{s};
            fn = sprintf("Dataset\\train_ij_%s_%dpct_%s.mat",mt,pct,seed);
            load(fn)
            train_coords = active_ij_m(train_1d+1,:);
    
            mv = sampling_method{s};
            fn = sprintf("Dataset\\val_ij_%s_%dpct_%s.mat",mv,pct,seed);
            load(fn)
            val_coords = active_ij_m(val_1d+1,:);
            
            fn = sprintf("models\\%s\\Case%d_%s_%s_%s_%s_%dpct_pred.mat",model_name,idx,mt,seed,mv,seed,pct);
            load(fn)
            r2 = get_R2(true_NPV, pred_NPV);
            [rho, pval] = corr(true_NPV, pred_NPV, 'Type', 'Spearman');
            fprintf("Case %d - Spearman's rho: %.4f, p-value: %.4f\n", idx, rho, pval);
            figure; 
            scatter(true_NPV,pred_NPV) 
            axis equal; axis tight; grid on; box on; 
            ylabel('pred NPV'); xlabel('true NPV')
            title(sprintf("Scatter plot - %s, %s, %dpct (R2 = %.2f)",mt,mv,pct,r2))
            figname = sprintf("image\\%s\\Scatter_Case%d_%dpct_%s_%s_%s_%s.png",model_name,idx,pct,mt,seed,mv,seed);
            exportgraphics(gcf,figname,'Resolution',300);
    
            for i = 1:numel(points)
                for j = 1:numel(maps)
                    point = points{i};
                    figure; hold on; axis equal; axis tight; grid on; 
                    switch point
                        % case False
                        %     continue
                        case 'training'
                            scatter(train_coords(:,1),train_coords(:,2),'red','LineWidth',1.5)
                            % scatter(test_ij(:,1),test_ij(:,2),'red')
                            scatter(val_coords(:,1),val_coords(:,2),'green','LineWidth',1.5)
                            legend({'train','val'},'Location','southoutside')
    
                        case 'mispred'
                            scatter(mispred1_ij(:,1)*30-15,mispred1_ij(:,2)*30-15,'red','LineWidth',1.5)
                            scatter(mispred2_ij(:,1)*30-15,mispred2_ij(:,2)*30-15,'black','LineWidth',1.5)
                            scatter(mispred3_ij(:,1)*30-15,mispred3_ij(:,2)*30-15,'cyan','LineWidth',1.5)
    
                        case 'mispred sample'
                            scatter(mispred1_ij(10:10:30,1)*8-4,mispred1_ij(10:10:30,2)*8-4,'red','o','LineWidth',1.5)
                            % scatter(mispred2_ij(:,1)*8,mispred2_ij(:,2)*8,'green')
                            % scatter(mispred3_ij(:,1)*8,mispred3_ij(:,2)*8,'cyan')
                    end
                    
                    map = maps{j};
                    cmax = max([pred_NPV;true_NPV],[],"all");
                    cmin = min([pred_NPV;true_NPV],[],"all");
                    switch map
                        % case False
                        %     continue
                        case 'predNPV'
                            plotCellData(G,pred_NPV,'EdgeAlpha',0.1)
                            clim([cmin cmax])
    
                        case 'trueNPV'
                            plotCellData(G,true_NPV,'EdgeAlpha',0.1)
                            clim([cmin cmax])
    
                        case 'perm'
                            plotCellData(G,k,'EdgeAlpha',0.1)
    
                        case 'logperm'
                            plotCellData(G,logk,'EdgeAlpha',0.1)
    
                        case 'TOFI'
                            plotCellData(G,trans_TOFI,'EdgeAlpha',0.1)
    
                        case 'physical distance'
                            plotCellData(G,physical_distance,'EdgeAlpha',0.1)
                    end
    
                    hold off; colorbar; set(gca,'YDir','reverse');
                    titlestr1 = point + " points on " + map + " map";
                    if point == "training"
                        titlestr2 =  "(train:" + num2str(length(train_1d)) + ", val:" + num2str(length(val_1d)) +")";
                    else
                        titlestr2 = [];
                    end
                    title({titlestr1, titlestr2})
    
                    figname = sprintf("image\\%s\\Case%d_%dpct_%s_%s_%s_%s_%s.png",model_name,idx,pct,titlestr1,mt,seed,mv,seed);
                    exportgraphics(gcf,figname,'Resolution',300);
                    close all;
                end
            end        
set(gca,'YDir','reverse','Fontsize',14,'Fontname',"Times New Roman");
exportgraphics(gcf,"ij_simple.png",'Resolution',300);
            % Response Surface
            % seed = str2double(seed)+1;
            % train_coords_RS = [train_coords; val_coords]; 
            % train_1d_RS = [train_1d, val_1d]+1;
            % train_NPV_RS = true_NPV(train_1d_RS);
            % mean_NPV_RS = mean(train_NPV_RS);
            % std_NPV_RS = std(train_NPV_RS);
            % train_NPV_RS_scaled = double(trans_NPV(train_NPV_RS,mean_NPV_RS,std_NPV_RS));
            % 
            % test_ij = active_ij_m;
            % test_NPV = true_NPV;
            % 
            % x = train_coords_RS(:,1);
            % y = train_coords_RS(:,2);
            % z = train_NPV_RS_scaled;
            % 
            % h = figure;
            % for p = 1:length(poly)
            %     subplot(3,3,p);
            %     Surface = fit([x, y], z, ['poly', num2str(poly(p))]);
            %     pred = predAndPlotResponseSurface(train_coords_RS, test_ij, train_NPV_RS,test_NPV,Surface,"Polynomial",num2str(poly(p)),mean_NPV_RS,std_NPV_RS);
            %     R2_RS(p,seed) = get_R2(test_NPV, pred);
            %     plot_scatter(test_NPV, pred,{"Polynomial"+num2str(poly(p)),"R2 = "+num2str(R2_RS(p))}, font_size);
            % end
            % 
            % for i = 1:length(itp)
            %     subplot(3,3,i+4);
            %     Surface = scatteredInterpolant(x, y, z, itp(i));
            %     pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Interpolation",itp(i),mean_NPV_RS,std_NPV_RS);
            %     R2_RS(i+4,seed) = get_R2(test_NPV, pred);
            %     plot_scatter(test_NPV, pred, {"Interpolation - "+itp(i),"R2 = "+num2str(R2_RS(i+4))},font_size);    
            % end
            % 
            % % Gaussian
            % subplot(3,3,8);
            % Surface = fitGaussian(x, y, z);
            % pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Gaussian",[],mean_NPV_RS,std_NPV_RS);
            % R2_RS(end-1,seed) = get_R2(test_NPV, pred);
            % plot_scatter(test_NPV, pred, {"Gaussian","R2 = "+num2str(R2_RS(end-1))}, font_size);
            % 
            % % Lowess
            % subplot(3,3,9);
            % [Surface, ~] = fit([x, y], z, 'lowess');
            % pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Lowess",[],mean_NPV_RS,std_NPV_RS);
            % R2_RS(end,seed) = get_R2(test_NPV, pred);
            % plot_scatter(test_NPV, pred, {"Lowess","R2 = "+num2str(R2_RS(end))}, font_size); 
            % 
            % sgtitle(sprintf("Response Surface Results - seed %s",seed))
            % fn_scatter_RS = sprintf("image\\RS_case%d_%dpct_%s.png",idx,pct,mt);
            % h.Units = 'inches';
            % h.OuterPosition = [0.25 0.25 11 12];
            % exportgraphics(h,fn_scatter_RS)
            % 
            % % save(sprintf("results_manuscript_case%d.mat",case_nums(ic)),"train_ij","val_ij","test_ij","test_NPV","NPV","pred_test","pred_all","R2_test","R2_test","R2_RS");
        end
    end
end