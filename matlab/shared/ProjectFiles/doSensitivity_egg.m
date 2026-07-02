clc; clear; close all;
%% Set pth & Make dir
rt_fld = "E:\Projects\Pohang_CCS\EggModel";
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

%% Creating a cartesian grid system
dx = 8; dy = 8; dz = 4;
nx = 60; ny = 60; nz = 7;
depth = 4000;
[gx,gy] = ndgrid(0:dx:dx*nx,0:dy:dy*ny);
depz = zeros(size(gx));
for i = 1:size(gx,1)
    for j = 1:size(gx,2)
        depz(i,j) = depth;
    end
end
grdecl = cartesianGrdecl(0:dx:dx*nx,0:dy:dy*ny,0:dz:dz*nz,'depthz',depz);

% Add Null to grdecl
fileID = fopen('NULL.inc', 'r');
fgetl(fileID);
fgetl(fileID);
actnum = fscanf(fileID, '%d');
fclose(fileID);
grdecl.ACTNUM = actnum;
G = mcomputeGeometry(mprocessGRDECL(grdecl));
G.cells.inv_indexMap = sparse(double(G.cells.indexMap),ones(G.cells.num,1),transpose(1:G.cells.num),prod(G.cartDims),1);
G.cells.ijk = cell(3,1); [G.cells.ijk{1:3}] = ind2sub(G.cartDims, G.cells.indexMap); G.cells.ijk = [G.cells.ijk{:}];
%% Set Variables
train_pct = 5;
val_pct = 1;
seed = 20240206;

all_ij = G.cells.ijk(G.cells.ijk(:,3)==1,1:2);
% n_active = size(all_ij,1);

train_ij = uniformsampling(all_ij, train_pct);
val_ij = randomsampling(seed,all_ij,train_ij,val_pct);
test_ij = farsampling(all_ij, train_pct); % test도 far points라서 개수 똑같이 뽑음 

total_ij = [train_ij; val_ij; test_ij];
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);
vars.INJRATE = ones(1,length(vars.i))*3000;
vars.PRODRATE = ones(1,length(vars.i))*5;
vars.REF_PRES = ones(1,length(vars.i))*39179; % Reference Pressure at 4000m
vars.STOP_PRES = ones(1,length(vars.i))*72384; % Maximum Average Pressure of Trigger
%% Make simulation data files
en_ids = 1;%:20;
n_en = length(en_ids);
tpl_name = "eggmodel_bimodal";
tpl_pth = fullfile(tpl_fld, tpl_name+".tpl");
permpor_pth = "E:\Projects\Pohang_CCS\EggModel\PermPor";
for idx = 1:n_en % Index of Model Number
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
        tpl_fle = strrep(tpl_fle, "[en]", num2str(idx)); % 모든 케이스마다 모델 번호 바꿔주기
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
end
%% Run CMG
c = parcluster('Processes');
c.NumWorkers = 24;
parpool(c)
for idx = 1:n_en % Index of Model Number
    dir_path = fullfile(en_fld, "En" + idx);
    gem_exe = """C:\Program Files\CMG\GEM\2023.20\Win_x64\EXE\gm202320.exe""";
    parfor jdx = 1:size(total_ij,1)
        dat_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".dat");
        log_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".log");
        sr3_path = fullfile(dir_path, tpl_name +num2str(idx)+'-'+num2str(jdx)+".sr3");
        % if ~exist(sr3_path,"file")
        command = gem_exe+" -wd "+ dir_path +" -dimsum -f "+ dat_path +" -log "+ log_path;
        dos(command);
        % end
    end
end
%% Get CMG GEM Results - Settings
clc; clear; close all;
rt_fld = 'E:\Projects\Pohang_CCS\EggModel';
en_fld = fullfile(rt_fld, 'en');
src_fld = fullfile(rt_fld, 'src');
dat_fld = fullfile(rt_fld, 'dat');
fig_fld = fullfile(rt_fld, 'fig');
cd(src_fld);
%% Get CMG GEM Results - Well
train_pct = 5;
val_pct = 1;
seed = 20240206;
cd(src_fld);
load("egg_G.mat",'G');
all_ij = G.cells.ijk(G.cells.ijk(:,3)==3,1:2);
n_active = size(all_ij,1);

train_ij = uniformsampling(all_ij, train_pct);
val_ij = randomsampling(seed,all_ij,train_ij,val_pct);
test_ij = farsampling(all_ij, train_pct); % test도 far points라서 개수 똑같이 뽑음 

total_ij = [train_ij; val_ij; test_ij];
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);

nx = 60; ny = 60; nz = 7;
en_ids = 1;%:20;
n_en = length(en_ids);
n_case = size(total_ij,1);
tpl_name = "eggmodel_bimodal";
% n_days = 50*365;
co2credit = 50; % $/ton
brinecost = 1; % $/ton
discount_rate = 0.1;

NPV = zeros([n_case,n_en]);

for i = 1%:n_en
    for j = 1:n_case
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
        st_rpt.path_exe = "C:\Program Files\CMG\RESULTS\2023.20\Win_x64\exe\Report.exe";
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
        st_rpt.path_exe = "C:\Program Files\CMG\RESULTS\2023.20\Win_x64\exe\Report.exe";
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

%% Plot NPV Map
figure;
ax1 = axes;
plotCellData(G,data(G.cells.indexMap,1),'EdgeAlpha',.1,'EdgeColor','k')

ax2 = axes;
scatter(ax2,total_ij(:,1)*8,total_ij(:,2)*8,[],NPV,"filled")

linkaxes([ax1,ax2])

%%Hide the top axes
ax2.Visible = 'off';
ax2.XTick = [];
ax2.YTick = [];
%%Give each one its own colormap
colormap(ax1,'jet')
colormap(ax2,'default')
%%Then add colorbars and get everything lined up
set([ax1,ax2],'Position',[.17 .11 .685 .815]);
cb1 = colorbar(ax1,'Position',[.05 .11 .0675 .815]);
cb2 = colorbar(ax2,'Position',[.88 .11 .0675 .815]);