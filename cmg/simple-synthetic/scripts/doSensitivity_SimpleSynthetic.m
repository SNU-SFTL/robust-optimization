clc; clear; close all;
%% Set pth & Make dir
rt_fld = "E:\Projects\RO\CMG\SimpleSynthetic";
en_fld = fullfile(rt_fld, "en");
src_fld = fullfile(rt_fld, "src");
dat_fld = fullfile(rt_fld, "dat");
tpl_fld = fullfile(rt_fld, "tpl");
img_fld = fullfile(rt_fld, "img");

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

%% Creating a cartesian grid system
cd(src_fld)
fn_G = "G_Simple.mat";
% load(fn_G)

dx = 8; dy = 8; dz = 4;
nx = 61; ny = 61; nz = 1;
depth = 3600;

cd(src_fld)
if exist(fn_G,"file")
    load(fn_G)
else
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
end

%% Set Variables
cd(src_fld)
% version = "uniform_2pct_0";
% train = load("train_ij_"+version+".mat");
% val = load("val_ij_"+version+".mat");
% 
all_ij = G.cells.ijk(:,1:2);
% train_ij = all_ij(train.train_1d+1,:);
% val_ij = all_ij(val.val_1d+1,:);
% 
% figure; hold on; axis equal; axis tight; grid on; xticks(1:10:61); yticks(1:10:61);
% scatter(train_ij(:,1),train_ij(:,2))
% scatter(val_ij(:,1),val_ij(:,2))
% legend({'train','val'},'Location','southoutside'); hold off
% xlim([1 61]); ylim([1 61]);

k_sand_cases = [100,10,1, 0, 0, 10, 1];
k_shale_cases = [0.001,0.01,0.1, 0, 0, 10, 1];


total_ij = all_ij;
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);

vars.INJRATE = ones(1,length(vars.i))*15000;
vars.PRODRATE = ones(1,length(vars.i))*30;
vars.REF_PRES = ones(1,length(vars.i))*10000; % Reference Pressure at 1000m
vars.STOP_PRES = ones(1,length(vars.i))*18400; % Maximum Average Pressure of Trigger
%% Make simulation data files
en_ids = 1:7;%:100;
n_en = length(en_ids);
tpl_name = "SimpleSynthetic";
tpl_pth = fullfile(tpl_fld, tpl_name+".tpl");

% for idx = 6%1:n_en % Index of Model Number
%     vars.kshale = ones(1,length(vars.i))*k_shale_cases(idx);
%     vars.ksand = ones(1,length(vars.i))*k_sand_cases(idx);
%     var_list = fieldnames(vars);
% 
%     dat_fld = fullfile(en_fld, "En" + idx);
%     if ~isdir(dat_fld)
%         mkdir(dat_fld);
%     end
% 
%     for jdx = 1:length(vars.i) % Index of Cases
%         tpl_fle = fileread(tpl_pth);
%         for kdx = 1:length(var_list) % Index of Variables
%             var = var_list{kdx}; 
%             ptn = "[" + var + "]";
%             if isnumeric(vars.(var)(jdx))
%                 tpl_fle = strrep(tpl_fle, ptn, num2str(vars.(var)(jdx)));
%             elseif iscellstr(vars.(var)(jdx)) || iscell(vars.(var)(jdx))
%                 tpl_fle = strrep(tpl_fle, ptn, vars.(var){jdx});
%             end
%         end
%         f_output = fullfile(dat_fld, tpl_name +num2str(idx)+'-'+num2str(jdx)+".dat");
%         fid = fopen(f_output, 'w');
%         fprintf(fid, '%s', tpl_fle);
%         fclose(fid);
%     end
% end
%% Run CMG
% c = parcluster('Processes');
% c.NumWorkers = 24;
% parpool(c)
for idx = 6%2:n_en % Index of Model Number
    dir_path = fullfile(en_fld, "En" + idx);
    gem_exe = """D:\Program Files\CMG\GEM\2024.20\Win_x64\EXE\gm202420.exe""";
    parfor jdx = 1:size(total_ij,1)
        dat_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".dat");
        log_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".log");
        sr3_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".sr3");
        if exist(sr3_path,"file")
            file_info = dir(sr3_path);
            file_bytes = file_info.bytes;
            if file_bytes/1024 < 100000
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
rt_fld = 'E:\Projects\RO\CMG\SimpleSynthetic';
en_fld = fullfile(rt_fld, 'en');
src_fld = fullfile(rt_fld, 'src');
dat_fld = fullfile(rt_fld, 'dat');
fig_fld = fullfile(rt_fld, 'fig');
cd(src_fld);
%% Get CMG GEM Results - Well
cd(src_fld)

nx = 61; ny = 61; nz = 1;
en_ids = 1:6;
n_en = length(en_ids);
n_case = size(total_ij,1);
tpl_name = "SimpleSynthetic";
% n_days = 50*365;
co2credit = 50; % $/ton
brinecost = 1; % $/ton
discount_rate = 0.1;

NPV = zeros([n_case,n_en]);

for i = 6%:n_en
    for j = 1:n_case
        if NPV(j,i) < 12e4 
            dat_name = sprintf('%s%d-%d',tpl_name,i,j);
            st_rpt = [];
            st_rpt.nx = nx;
            st_rpt.ny = ny;
            st_rpt.nz = nz;
            st_rpt.path = en_fld;
            st_rpt.en_ids = en_ids(i);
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
            st_rpt.en_ids = en_ids(i);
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
            
            % if size(t1,1)==size(t2,1)
            %     t = t1;
            % elseif size(t1,1) > size(t2,1)
            %     t_diff = size(t1,1) - size(t1,1);
            %     t = t1(t_diff+1:end);
            % elseif size(t1,1) < size(t2,1)
            %     t_diff = size(t1,1) - size(t1,1);
            %     t = t2(t_diff+1:end);
            % end
            N1 = pvvar(gas_incre*co2credit, discount_rate, t1);
            N2 = pvvar(water_incre*brinecost,discount_rate, t2);
            NPV(j,i) = N1-N2;
        end
    end
end
cd(src_fld)
save('NPV_SimpleSynthetic_v4.mat',"NPV")
%% Plot NPV Map
figure;
plotCellData(G,NPV(:,1),'EdgeAlpha',.1,'EdgeColor','k')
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