seed = 202121920;
total_pct = [1,2.5,4];
nx = 60; ny = 60;
ic = 2;
active_ij_m = G.cells.ijk(G.cells.ijk(:,3)==7,1:2);
n_active = size(active_ij_m,1);
active_idx_m = G.cells.indexMap(G.cells.ijk(:,3)==7) - 60*60*6;

%% permeability
perm7 = perm(G.cells.indexMap(G.cells.ijk(:,3)==7),1);
logperm7 = log10(perm7);

%% physical distance
% physical_distance = zeros(2601, 1);
% injection_well = [22, 34];  % 0-based index 적용
% for idx = 1:length(active_ij_m)
%     i = active_ij_m(idx, 1);
%     j = active_ij_m(idx, 2);
%     physical_distance(idx) = sqrt((i - injection_well(1))^2 + (j - injection_well(2))^2);
% end
% physical_distance = (physical_distance - min(physical_distance)) / (max(physical_distance) - min(physical_distance));  % 정규화
%% NPV maps
% pred_3d = zeros(size(G.cells.indexMap));
% true_3d = zeros(size(G.cells.indexMap));
% 
% pred_3d(G.cells.ijk(:,3)==7) = pred_NPV;
% true_3d(G.cells.ijk(:,3)==7) = true_NPV;
%% mispreds
% mispred1 = true_NPV < 3.3e5 & pred_NPV > 4.5e5; % 2601 중 예측 잘 못한 지점들 1로 표시
% mispred2 = true_NPV > 9e5 & pred_NPV < 9e5;
% mispred3 = true_NPV > 5e5 & true_NPV < 8e5 & pred_NPV < 4e5;
% 
% mispred1_idx = active_idx_m(mispred1);
% mispred2_idx = active_idx_m(mispred2);
% mispred3_idx = active_idx_m(mispred3);
% 
% mispred1_ij = active_ij_m(mispred1,:);
% mispred2_ij = active_ij_m(mispred2,:);
% mispred3_ij = active_ij_m(mispred3,:);

% % Mispred points on scatter
% figure; hold on; axis equal; axis tight; grid on; box on; 
% scatter(true_NPV,pred_NPV) 
% scatter(true_NPV(mispred1),pred_NPV(mispred1),'red')
% scatter(true_NPV(mispred2),pred_NPV(mispred2),'black')
% scatter(true_NPV(mispred3),pred_NPV(mispred3),'cyan')
% hold off
% ylabel('pred NPV'); xlabel('true NPV')
% title('Scatter plot and mispred points')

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
% training data points
sampling_train = {'uniform', 'tof', 'xytof', 'gradient', 'grad_penalty'};%{'xytof'};%
sampling_val = {'xytof', 'grad_penalty'};%{'uniform', 'tof', 'xytof', 'gradient'};%

points = {'training'};%,'mispred','mispred sample'};
maps = {'TOFI','logperm','predNPV','trueNPV'}; %{'physical distance'};%'logperm',,'predNPV','trueNPV'


for t = 1:length(sampling_train)
    for v = 1:length(sampling_val)
        mt = sampling_train{t};
        fn = sprintf("Dataset\\train_ij_%s.mat",mt);
        load(fn) 
        train_coords = active_ij_m(train_1d+1,:);
        
        mv = sampling_val{v};
        fn = sprintf("Dataset\\val_ij_%s.mat",mv);
        load(fn)
        val_coords = active_ij_m(val_1d+1,:);

        fn = sprintf("models\\sampling_methods\\%s_%s_pred.mat",mt,mv);
        load(fn)
        pred_3d = zeros(size(G.cells.indexMap));
        true_3d = zeros(size(G.cells.indexMap));
        pred_3d(G.cells.ijk(:,3)==7) = pred_NPV;
        true_3d(G.cells.ijk(:,3)==7) = true_NPV;
        r2 = get_R2(true_NPV, pred_NPV);
        
        figure; axis equal; axis tight; grid on; box on; 
        scatter(true_NPV,pred_NPV) 
        ylabel('pred NPV'); xlabel('true NPV')
        title(sprintf("Scatter plot - %s, %s (R2 = %.2f)",mt, mv,r2))
        figname = "image\\Scatter_" + mt+ "_" + mv + ".png";
        exportgraphics(gcf,figname,'Resolution',300); close;

        for i = 1:numel(points)
            point = points{i};
            figure; axis equal; axis tight; grid on; %hold on; 
            titlestr2 = [];
            switch point
                case 'training and validation'
                    scatter(train_coords(:,1)*8-4,train_coords(:,2)*8-4,'red','LineWidth',1.5)
                    scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','LineWidth',1.5)
                    titlestr2 =  "(train:" + num2str(length(train_1d)) + ", val:" + num2str(length(val_1d)) +")";

                case 'training'
                    scatter(train_coords(:,1)*8-4,train_coords(:,2)*8-4,'red','LineWidth',1.5)
                    titlestr2 =  "(train:" + num2str(length(train_1d))+")";

                case 'validation'
                    scatter(val_coords(:,1)*8-4,val_coords(:,2)*8-4,'green','LineWidth',1.5)
                    titlestr2 =  "(val:" + num2str(length(val_1d)) +")";

                case 'mispred'
                    scatter(mispred1_ij(:,1)*8-4,mispred1_ij(:,2)*8-4,'red','LineWidth',1.5)
                    scatter(mispred2_ij(:,1)*8-4,mispred2_ij(:,2)*8-4,'black','LineWidth',1.5)
                    scatter(mispred3_ij(:,1)*8-4,mispred3_ij(:,2)*8-4,'cyan','LineWidth',1.5)
    
                case 'mispred sample'
                    scatter(mispred1_ij(10:10:30,1)*8-4,mispred1_ij(10:10:30,2)*8-4,'red','o','LineWidth',1.5)
                    % scatter(mispred2_ij(:,1)*8,mispred2_ij(:,2)*8,'green')
                    % scatter(mispred3_ij(:,1)*8,mispred3_ij(:,2)*8,'cyan')
            end
            colorbar; set(gca,'YDir','reverse'); %hold off; 
            titlestr1 = point + " points";
            title({titlestr1, titlestr2})

            figname = "image\\" + titlestr1 + "_" + mt+ "_" + mv + ".png";
            exportgraphics(gcf,figname,'Resolution',300);
            close;
        end

        for j = 1:numel(maps)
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

            colorbar; set(gca,'YDir','reverse'); %hold off; 
            titlestr1 = point + " points on " + map + " map";
            if point == "training"
                titlestr2 =  "(train:" + num2str(length(train_1d)) + ", val:" + num2str(length(val_1d)) +")";
            else
                titlestr2 = [];
            end
            title({titlestr1, titlestr2})

            figname = "image\\" + titlestr1 + "_" + mt+ "_" + mv + ".png";
            exportgraphics(gcf,figname,'Resolution',300);
            close;
        end
        end        
    end
end
%% Response Surface
%{
train_coords_RS = [train_coords; val_coords]; 
rng(seed)
poly = [22, 33, 44,55];
itp = ["linear", "nearest", "natural"];
font_size = 10;
R2_RS = zeros([length([poly,itp])+2,1]);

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
    R2_RS(p) = get_R2(test_NPV, pred);
    plot_scatter(test_NPV, pred,{"Polynomial"+num2str(poly(p)),"R2 = "+num2str(R2_RS(p))}, font_size);
end

for i = 1:length(itp)
    subplot(3,3,i+4);
    Surface = scatteredInterpolant(x, y, z, itp(i));
    pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Interpolation",itp(i),mean_NPV_RS,std_NPV_RS);
    R2_RS(i+4) = get_R2(test_NPV, pred);
    plot_scatter(test_NPV, pred, {"Interpolation - "+itp(i),"R2 = "+num2str(R2_RS(i+4))},font_size);    
end

% Gaussian
subplot(3,3,8);
Surface = fitGaussian(x, y, z);
pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Gaussian",[],mean_NPV_RS,std_NPV_RS);
R2_RS(end-1) = get_R2(test_NPV, pred);
plot_scatter(test_NPV, pred, {"Gaussian","R2 = "+num2str(R2_RS(end-1))}, font_size);

% Lowess
subplot(3,3,9);
[Surface, ~] = fit([x, y], z, 'lowess');
pred = predAndPlotResponseSurface(train_coords_RS,test_ij,train_NPV_RS,test_NPV,Surface,"Lowess",[],mean_NPV_RS,std_NPV_RS);
R2_RS(end) = get_R2(test_NPV, pred);
plot_scatter(test_NPV, pred, {"Lowess","R2 = "+num2str(R2_RS(end))}, font_size); 

sgtitle(sprintf("Response Surface Results - Case %d",case_nums(ic)))
% cd(img_fld)
fn_scatter_RS = sprintf("Scatter_RS_case%d_test%.1f.png",case_nums(ic),test_pct);
h.Units = 'inches';
h.OuterPosition = [0.25 0.25 11 12];
exportgraphics(h,fn_scatter_RS)

% save(sprintf("results_manuscript_case%d.mat",case_nums(ic)),"train_ij","val_ij","test_ij","test_NPV","NPV","pred_test","pred_all","R2_test","R2_test","R2_RS");
%}