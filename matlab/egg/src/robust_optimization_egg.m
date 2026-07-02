clc; clear; close all;
%% Set pth & Make dir
rt_fld = "E:\Projects\RO\CMG\EggModel";
en_fld = fullfile(rt_fld, "en");
src_fld = fullfile(rt_fld, "src");
dat_fld = fullfile(rt_fld, "dat");
tpl_fld = fullfile(rt_fld, "tpl");
% fig_fld = fullfile(rt_fld, "fig");

cd(rt_fld);
if ~isfolder(en_fld)
    mkdir(en_fld);
end
if ~isfolder(src_fld)
    mkdir(src_fld);
end
if ~isfolder(dat_fld)
    mkdir(dat_fld);
end
if ~isfolder(tpl_fld)
    mkdir(tpl_fld);
end
% if ~isfolder(fig_fld)
%     mkdir(fig_fld);
% end

%% 모델 인덱스 찾기 
dx = 8; dy = 8; dz = 4;
nx = 60; ny = 60; nz = 7;
depth = 1000;
%%
all_ijk = G.cells.ijk;
all_ij = G.cells.ijk(G.cells.ijk(:,3)==7,1:2);
inj_ijk = [23,35,7]; 
inj_idx = G.cells.indexMap(find(all(all_ijk == inj_ijk, 2))); % 23663/25200

n_realizations = 15;
perm_thres = 70;
inj_perm = perm(inj_idx,:);
high_inj_idx_2 = sort(find(inj_perm > perm_thres)); % thres 이상인 realization의 인덱스와 값 찾기
realization_idx_2 = high_inj_idx_2;%(1:n_realizations);

idx_7 = G.cells.indexMap(G.cells.ijk(:,3)==7);
total_idx = findIndices(all_ij,total_ij);

perm7_17models = perm(idx_7, realization_idx_2);
perm7_17models_99points = perm7_17models(total_idx,:);
%% 샘플링 수행
seed = 0;
total_pct = 3.5;

ic = 1;
all_ij = G.cells.ijk(G.cells.ijk(:,3)==7,1:2);
n_active = size(all_ij,1);
% 
% n_train = floor(n_active*total_pct/100*0.8);
% n_val = floor(n_active*total_pct/100*0.1);
% n_test = floor(n_active*total_pct/100*0.2);
% 
% train_ij = randomsampling_lhs(seed, all_ij, [], n_train);
% val_ij = randomsampling_lhs(seed+1, all_ij, train_ij, n_val);
% test_ij =randomsampling_lhs(seed+2, all_ij, [train_ij;val_ij], n_test);
% 
% % Plot ij
figure; hold on; axis equal; axis tight; grid on;
scatter(train_ij(:,1),train_ij(:,2),'o','LineWidth',1.5)
scatter(val_ij(:,1),val_ij(:,2),'diamond','LineWidth',1.5)
scatter(test_ij(:,1),test_ij(:,2),'x','LineWidth',1.5)
legend({'Training','Validation','Test'},"Location","southoutside"); hold off
xticks(0:10:60); yticks(0:10:60);
xlim([0 60]); ylim([0 60]);
set(gca,'YDir','reverse', 'FontSize', font_size-1, 'FontName',font_name);
fn = sprintf("%s\\trainingpoints_robust.png", img_fld);
exportgraphics(gcf, fn, 'Resolution', 300);
% 
% total_ij = [train_ij; val_ij; test_ij];
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);
vars.INJRATE = ones(1,length(vars.i))*15000;
vars.PRODRATE = ones(1,length(vars.i))*30;
vars.REF_PRES = ones(1,length(vars.i))*10000; % Reference Pressure at 1000m
vars.STOP_PRES = ones(1,length(vars.i))*18400; % Maximum Average Pressure of Trigger
%% Make simulation data files

en_ids = [realization_idx, 53, 83];
n_en = length(en_ids);
tpl_name = "eggmodel_bimodal";
tpl_pth = fullfile(tpl_fld, tpl_name+".tpl");
permpor_pth = "E:\Projects\RO\CMG\EggModel\PermPor";
for idx = 16:n_en % Index of Model Number
    % if ismember(en_ids(idx),[41, 55, 61, 76])
    %     continue
    % else
        var_list = fieldnames(vars);
    
        dat_fld = fullfile(en_fld, "En" + idx);
        if ~isdir(dat_fld)
            mkdir(dat_fld);
        end
    
        NULL_fle = fullfile(tpl_fld, "NULL.inc");
    
        cd(dat_fld);
        copyfile(NULL_fle);
        cd(rt_fld);
        
        for jdx = 1:length(vars.i) % Index of Cases
            tpl_fle = fileread(tpl_pth);
            tpl_fle = strrep(tpl_fle, "[en]", num2str(en_ids(idx))); % 모든 케이스마다 perm 번호 바꿔주기
            for kdx = 1:length(var_list) % Index of Variables
                var = var_list{kdx}; 
                ptn = "[" + var + "]";
                if isnumeric(vars.(var)(jdx))
                    tpl_fle = strrep(tpl_fle, ptn, num2str(vars.(var)(jdx)));
                elseif iscellstr(vars.(var)(jdx)) || iscell(vars.(var)(jdx))
                    tpl_fle = strrep(tpl_fle, ptn, vars.(var){jdx});
                end
            end
            f_output = fullfile(dat_fld, tpl_name +num2str(idx)+'-'+num2str(jdx)+".dat");
            fid = fopen(f_output, 'w');
            fprintf(fid, '%s', tpl_fle);
            fclose(fid);
        end
    % end
end
%% Run CMG
c = parcluster('Processes');
c.NumWorkers = 8;
parpool(c)
for idx = 1:n_en % Index of Model Number
    dir_path = fullfile(en_fld, "En" + idx);
    gem_exe = """D:\Program Files\CMG\GEM\2024.20\Win_x64\EXE\gm202420.exe""";
    parfor jdx = 1:size(total_ij,1)
        dat_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".dat");
        log_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".log");
        sr3_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".sr3");
        if exist(sr3_path,"file")
            file_info = dir(sr3_path);
            file_bytes = file_info.bytes;
            if file_bytes/1024 < 1000
                command = gem_exe+" -wd "+ dir_path +" -dimsum -f "+ dat_path +" -log "+ log_path;
                dos(command);
            end
        else
            command = gem_exe+" -wd "+ dir_path +" -dimsum -f "+ dat_path +" -log "+ log_path;
            dos(command);
        end
    end
end
%% Get CMG GEM Results - Settings
% clc; clear; close all;
rt_fld = 'E:\Projects\RO\CMG\EggModel';
en_fld = fullfile(rt_fld, 'en');
src_fld = fullfile(rt_fld, 'src');
dat_fld = fullfile(rt_fld, 'dat');
fig_fld = fullfile(rt_fld, 'fig');
cd(src_fld);
%% Get CMG GEM Results - Well
seed = 0;
total_pct = 3.5;

cd(src_fld);
load("egg_G.mat",'G');
all_ij = G.cells.ijk(G.cells.ijk(:,3)==7,1:2);
n_active = size(all_ij,1);

n_train = floor(n_active*total_pct/100*0.8);
n_val = floor(n_active*total_pct/100*0.1);
n_test = floor(n_active*total_pct/100*0.2);

train_ij = randomsampling_lhs(seed, all_ij, [], n_train);
val_ij = randomsampling_lhs(seed+1, all_ij, train_ij, n_val);
test_ij =randomsampling_lhs(seed+2, all_ij, [train_ij;val_ij], n_test);

total_ij = [train_ij; val_ij; test_ij];
% total_ij = all_ij;
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);

nx = 60; ny = 60; nz = 7;
en_ids = realization_idx_2;
n_en = length(en_ids);
n_case = size(total_ij,1);
tpl_name = "eggmodel_bimodal";
% n_days = 50*365;
co2credit = 50; % $/ton
brinecost = 1; % $/ton
discount_rate = 0.1;

% NPV = zeros([n_case, n_en]);

for i = 16:n_en
    for j = 1:n_case
        if NPV(j,i) == 0 
            dat_name = sprintf('%s%d-%d',tpl_name,i,j);
            st_rpt = [];
            st_rpt.nx = nx;
            st_rpt.ny = ny;
            st_rpt.nz = nz;
            st_rpt.path = en_fld;
            st_rpt.en_ids = i;%en_ids(i);
            st_rpt.LGR = '*OFF';
            st_rpt.num_grids = [];%st_rpt.nx * st_rpt.ny * st_rpt.nz;
            st_rpt.data_name = dat_name;
            st_rpt.path_exe = "D:\Program Files\CMG\RESULTS\2024.20\Win_x64\exe\Report.exe";
            st_rpt.well_name = 'CO2_INJECTOR'; 
            st_rpt.n_headers = 6;
            st_rpt.prop_name = {'Cumulative Gas Mass(CO2) SC'};
            st_rpt.USE_ALL_TIMES = true; 
            st_rpt.precision = 7;
            % st_rpt.days = 1:10;
            
            [cum_gas, t1] = get_cmg_results(st_rpt);
            gas_incre = [0; diff(cum_gas)/1000]; % ton 
    
    
            dat_name = sprintf('%s%d-%d',tpl_name,i,j);
            st_rpt = [];
            st_rpt.nx = nx;
            st_rpt.ny = ny;
            st_rpt.nz = nz;
            st_rpt.path = en_fld;
            st_rpt.en_ids = i;%en_ids(i);
            st_rpt.LGR = '*OFF';
            st_rpt.num_grids = [];%st_rpt.nx * st_rpt.ny * st_rpt.nz;
            st_rpt.data_name = dat_name;
            st_rpt.path_exe = "D:\Program Files\CMG\RESULTS\2024.20\Win_x64\exe\Report.exe";
            st_rpt.well_name = 'PROD'; 
            st_rpt.n_headers = 6;
            st_rpt.prop_name = {'Cumulative Water SC'};
            st_rpt.USE_ALL_TIMES = true;
            st_rpt.precision = 7;
            % st_rpt.days = 1:10;
    
            [cum_water, t2] = get_cmg_results(st_rpt);
            water_incre = [0; diff(cum_water)/1000]; % ton
            
            if size(t1,1)==size(t2,1)
                t = t1;
            elseif size(t1,1) > size(t2,1)
                t_diff = size(t1,1) - size(t1,1);
                t = t1(t_diff+1:end);
            elseif size(t1,1) < size(t2,1)
                t_diff = size(t1,1) - size(t1,1);
                t = t2(t_diff+1:end);
            end
            
            N1 = pvvar(gas_incre*co2credit, discount_rate, t1);
            N2 = pvvar(water_incre*brinecost,discount_rate, t2);
            NPV(j,i) = N1-N2;
        end
    end
end

%% Plot NPV Map
figure;
% ax1 = axes;
plotCellData(G,NPV,G.cells.ijk(:,3)==7,'EdgeAlpha',.1,'EdgeColor','k')
colorbar


figure;
plotCellData(G,perm(G.cells.indexMap,1),G.cells.ijk(:,3)==7,'EdgeAlpha',.1,'EdgeColor','k')
colorbar
% plotMap(G,NPV,12,'Times',[])
% ax2 = axes;
% scatter(ax2,total_ij(:,1)*8,total_ij(:,2)*8,[],NPV,"filled")
% 
% linkaxes([ax1,ax2])
% 
% %%Hide the top axes
% ax2.Visible = 'off';
% ax2.XTick = [];
% ax2.YTick = [];
% %%Give each one its own colormap
% colormap(ax1,'jet')
% colormap(ax2,'default')
% %%Then add colorbars and get everything lined up
% set([ax1,ax2],'Position',[.17 .11 .685 .815]);
% cb1 = colorbar(ax1,'Position',[.05 .11 .0675 .815]);
% cb2 = colorbar(ax2,'Position',[.88 .11 .0675 .815]);