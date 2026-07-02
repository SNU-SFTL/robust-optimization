clc; clear; close all;
%% Set pth & Make dir.
rt_fld = "D:\Research\POSCO_Sleipner\SensitivityAnalysis";
en_fld = fullfile(rt_fld, "en");
src_fld = fullfile(rt_fld, "src");
dat_fld = fullfile(rt_fld, "dat");
tpl_fld = fullfile(rt_fld, "tpl");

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
%% Set Variables for 9th layer (2 ensemble members)
sa_ratio = 0.1;
rp = 1 + sa_ratio;
rm = 1 - sa_ratio;
vars.PRES = [8.3e3,8.3e3*rp,8.3e3*rm, 8.3e3,8.3e3,8.3e3, 8.3e3,8.3e3,8.3e3];
vars.TRES1 = [33.5,33.5,33.5, 33.5,33.5*rp,33.5*rm, 33.5,33.5,33.5];%[32.7134, 33]; % reservoir temp at 800m
vars.TRES2 = [41,41,41, 41,41*rp,41*rm, 41,41,41];% at 1012m [41, 42]; % reservoir temp at 1000m
vars.PERMH = [2000,2000,2000, 2000,2000,2000, 2000,2000*rp,2000*rm]; 
vars.PERMV = vars.PERMH .* [0.1,0.1,0.1, 0.1,0.1,0.1, 0.1,0.1,0.1];
vars.PORO = [0.35,0.35,0.35, 0.35,0.35,0.35, 0.35,0.35,0.35];
vars.SALINITY = [0.5732,0.5732,0.5732, 0.5732,0.5732,0.5732, 0.5732,0.5732,0.5732]; % molar mass = 58.44g/mol
vars.INJ_RATE = [146.4646,146.4646,146.4646, 146.4646,146.4646,146.4646, 146.4646,146.4646,146.4646];
vars.krCO2 = [1,1,1, 1,1,1, 1,1,1];%[1.0, 1.0]; % max rel perm of co2
vars.Sg_cr = [0.02,0.02,0.02, 0.02,0.02,0.02, 0.02,0.02,0.02]; % critical gas saturation
vars.DTMAX = [50,50,50, 50,50,50, 50,50,50];
%% Make simulation data files
tpl_name = "SLEIPNER_L9_base";
tpl_pth = fullfile(tpl_fld, tpl_name+".tpl");
n_en = length(vars.PRES);

for idx = 1:n_en
    tpl_fle = fileread(tpl_pth);
    var_list = fieldnames(vars);
    for jdx = 1:length(var_list)
        var = var_list{jdx};
        ptn = "[" + var + "]";
        tpl_fle = strrep(tpl_fle, ptn, num2str(vars.(var)(idx)));
    end
    
    dat_fld = fullfile(en_fld, "En" + idx);
    if ~isdir(dat_fld)
        mkdir(dat_fld);
    end

    COORD_fle = fullfile(tpl_fld, "COORD.GRDECL");
    ZCORN_fle = fullfile(tpl_fld, "ZCORN.GRDECL");
    cd(dat_fld);
    copyfile(COORD_fle);
    copyfile(ZCORN_fle);
    cd(rt_fld);

    f_output = fullfile(dat_fld, tpl_name+".dat");
    fid = fopen(f_output, 'w');
    fprintf(fid, '%s', tpl_fle);
    fclose(fid);
end
%% Run CMG GEM
str_cmd = """" + "C:\Program Files (x86)\CMG\GEM\2022.10\Win_x64\EXE\gm202210.exe" + """";
for idx = 1:n_en
    dat_fld = fullfile(en_fld, "En" + idx);
    cd(dat_fld)
    dat_fle = fullfile(dat_fld, tpl_name+".dat");
    % cmd = [strCmd ' -f "' dat_pth '" > NUL'];
    cmd = str_cmd + " -f " + """" + dat_fle + """";
    tic;
    dos(cmd);
    runtime = toc;
    disp(dat_fld + " : " + num2str(runtime) + "s")
    cd(rt_fld)
end
%% Get CMG GEM Results - Settings
% clc; clear; close all;
rt_fld = "D:\Research\POSCO_Sleipner\SensitivityAnalysis";
en_fld = fullfile(rt_fld, "en");
src_fld = fullfile(rt_fld, "src");
dat_fld = fullfile(rt_fld, "dat");
dat_name = 'SLEIPNER_L9_base';
cd(src_fld);
%% Make Grid
grdecl = readGRDECL(fullfile(dat_fld, "SLEIPNER.grdecl"));
G = mcomputeGeometry(processGRDECL(grdecl));
%% Plot Grid
figure;
hold on
plotGrid(G, 'EdgeAlpha', .1, 'EdgeColor', 'k');
daspect([1 1 0.25]);
view(0,0);
axis tight;
%% Get CMG GEM Results - Grid
st_rpt = [];
st_rpt.nx = 64;
st_rpt.ny = 118;
st_rpt.nz = 263;
st_rpt.path = en_fld;
st_rpt.USE_ALL_TIMES = false;
st_rpt.en_ids = 1;%[1,2]; 
st_rpt.prop_name = 'Gas Saturation';
% {'Pressure', 'Gas Saturation', 'Mineral(Halite)', 'Porosity - Effective Current'};
st_rpt.days = 720;
st_rpt.LGR = '*OFF';
st_rpt.num_grids = st_rpt.nx * st_rpt.ny * st_rpt.nz;
st_rpt.data_name = dat_name;
st_rpt.path_exe = "C:\Program Files (x86)\CMG\RESULTS\2022.10\Win_x64\exe\Report.exe";
[grid_data, times] = get_cmg_results(st_rpt);
%% Plot Results - Grid
en_idx = 1;
t_idx = 24;
grid_data_3d = zeros(st_rpt.nx, st_rpt.ny, st_rpt.nz);
for kkdx = 1:st_rpt.nz
    for jjdx = 1:st_rpt.ny
        for iidx = 1:st_rpt.nx
            grid_data_3d(iidx, jjdx, (st_rpt.nz + 1) - kkdx) = grid_data((kkdx-1)*st_rpt.nx*st_rpt.ny + (jjdx-1)*st_rpt.nx + iidx);
        end
    end
end

%% View - I
[i, j, k] = ind2sub(G.cartDims, 1:G.cells.num);
clf;
plotGrid(G, 'FaceAlpha', 0, 'EdgeAlpha', 0.05)
plotCellData(G, reshape(grid_data_3d(:, :, :), [], 1), i == 31)
view(90, 0)
daspect([1 1 0.2])
colormap('jet');
colorbar
clim([0 0.7])
%% View - J
[i, j, k] = ind2sub(G.cartDims, 1:G.cells.num);
clf;
plotGrid(G, 'FaceAlpha', 0, 'EdgeAlpha', 0.05)
plotCellData(G, reshape(grid_data_3d(:, :, :), [], 1), j == 43)
view(0, 0)
daspect([1 1 0.2])
colormap('jet');
colorbar
clim([0 0.7])
%% View - K
[i, j, k] = ind2sub(G.cartDims, 1:G.cells.num);
clf;
plotGrid(G, 'FaceAlpha', 0, 'EdgeAlpha', 0.05)
plotCellData(G, reshape(grid_data_3d(:, :, :), [], 1), k == 11)
view(0, 90)
daspect([1 1 0.2])
colormap('jet');
colorbar
clim([0 0.7])
%% Get CMG GEM Results - Well
st_rpt = [];
st_rpt.nx = 64;
st_rpt.ny = 118;
st_rpt.nz = 263;
st_rpt.path = en_fld;
st_rpt.USE_ALL_TIMES = false;
st_rpt.LGR = '*OFF';
st_rpt.num_grids = st_rpt.nx * st_rpt.ny * st_rpt.nz;
st_rpt.en_ids = [1 2];
st_rpt.data_name = dat_name;
st_rpt.days = 30:30:720;
%st_rpt.group_name = 'Default-Field-PRO';
st_rpt.well_name = 'INJECTOR';
st_rpt.n_headers = 6;
st_rpt.prop_name = {'Well Bottom-hole Pressure', 'Gas Rate SC'};
st_rpt.path_exe = "C:\Program Files (x86)\CMG\RESULTS\2022.10\Win_x64\exe\Report.exe";
[field_hist, times] = get_cmg_results(st_rpt);
%% Plot Results - Well
type_idx = 1;
en_idx = 1;
well_data = field_hist(:, type_idx, en_idx);
figure                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               
plot(times, well_data)
axis tight
box on