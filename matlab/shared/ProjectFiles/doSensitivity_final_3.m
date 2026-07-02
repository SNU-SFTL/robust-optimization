clc; clear; close all;
%% Set pth & Make dir
rt_fld = "E:\Projects\Pohang_ShortCorrelationModel\MATLAB\";
en_fld = fullfile(rt_fld, "en");
src_fld = fullfile(rt_fld, "src");
dat_fld = fullfile(rt_fld, "dat");
tpl_fld = fullfile(rt_fld, "tpl");
fig_fld = fullfile(rt_fld, "fig");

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
if ~isfolder(fig_fld)
    mkdir(fig_fld);
end

%% Set Variables
train_pct = 1;
val_pct = 0.1;
seed = 20240112;

load(src_fld+ "\Pohanghang_G_refined.mat",'G');
all_ij = G.cells.ijk(G.cells.ijk(:,3)==3,1:2);
n_active = size(all_ij,1);

train_ij = uniformsampling(all_ij, train_pct);
val_ij = randomsampling(seed,all_ij,train_ij,val_pct);
test_ij = farsampling(all_ij, train_pct); % test도 far points라서 개수 똑같이 뽑음 

total_ij = [train_ij; val_ij; test_ij];
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);

%% Make simulation data files
en_ids = 1:20;
n_en = length(en_ids);
tpl_name = "pohanghang";
tpl_pth = fullfile(tpl_fld, tpl_name+".tpl");
permpor_pth = "E:\Projects\Pohang_ShortCorrelationModel\CMG\PermPor";
for idx = 1:n_en % Index of Model Number
    var_list = fieldnames(vars);

    dat_fld = fullfile(en_fld, "En" + idx);
    if ~isdir(dat_fld)
        mkdir(dat_fld);
    end

    COORD_fle = fullfile(tpl_fld, "CMG_New_Aquifer_coord_8layers.inc");
    ZCORN_fle = fullfile(tpl_fld, "CMG_New_Aquifer_zcorn_8layers.inc");
    % PERM_fle = fullfile(permpor_pth, "perm_"+num2str(idx)+".inc");
    % PORO_fle = fullfile(permpor_pth, "poro_"+num2str(idx)+".inc");

    cd(dat_fld);
    copyfile(COORD_fle);
    copyfile(ZCORN_fle);
    % copyfile(PERM_fle);
    % copyfile(PORO_fle);
    cd(rt_fld);
    
    for jdx = 1:length(vars.i) % Index of Cases
        tpl_fle = fileread(tpl_pth);
        tpl_fle = strrep(tpl_fle, "[en]", num2str(idx)); % 모델 바꿔주기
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
% c = parcluster('Processes');
% c.NumWorkers = 15;
% parpool(c)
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
        disp(idx-jdx)
        % end
    end
end
%% Get CMG GEM Results - Settings
% clc; clear; close all;
rt_fld = 'E:\Projects\Pohang_ShortCorrelationModel\MATLAB\';
en_fld = fullfile(rt_fld, 'en');
src_fld = fullfile(rt_fld, 'src');
dat_fld = fullfile(rt_fld, 'dat');
fig_fld = fullfile(rt_fld, 'fig');
cd(src_fld);
%% Get CMG GEM Results - Well
train_pct = 1;
val_pct = 0.1;
seed = 20240112;

load(src_fld+ "\Pohanghang_G_refined.mat",'G');
all_ij = G.cells.ijk(G.cells.ijk(:,3)==3,1:2);
n_active = size(all_ij,1);

train_ij = uniformsampling(all_ij, train_pct);
val_ij = randomsampling(seed,all_ij,train_ij,val_pct);
test_ij = farsampling(all_ij, train_pct); % test도 far points라서 개수 똑같이 뽑음 

total_ij = [train_ij; val_ij; test_ij];
vars.i = total_ij(:,1);
vars.j = total_ij(:,2);

nx = 110; ny = 70; nz = 8;
en_ids = 1:20;
n_en = length(en_ids);
n_case = size(total_ij,1);
% n_days = 50*365;
co2credit = 50; % $/ton
brinecost = 1; % $/ton
discount_rate = 0.1;

% NPV = zeros([n_case,n_en]);

for i = 1%:n_en
    for j = 80:n_case
        dat_name = sprintf('pohanghang%d-%d',i,j);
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
        st_rpt.well_name = 'INJD'; 
        st_rpt.n_headers = 6;
        st_rpt.prop_name = {'Cumulative Gas Mass(CO2) SC'};
        st_rpt.USE_ALL_TIMES = true;
        st_rpt.precision = 7;
        % st_rpt.days = 1:10;
        
        [cum_gas, t1] = get_cmg_results(st_rpt);
        gas_incre = [0; diff(cum_gas)/1000]; % ton 


        dat_name = sprintf('pohanghang%d-%d',i,j);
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