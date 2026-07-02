%% Initialize
fclose all;
case_name = '3D';
prj_name = 'CCS_2D_TEST';
if ispc()
    [prj,sim,scp_in] = initialize_prj(prj_name,['D:/Research/' prj_name],'cmg','wrangler',case_name);
else
    [prj,sim,scp_in] = initialize_prj(prj_name,['/work/04154/dragory/simulations/' prj_name],'cmg','ls5',case_name);
end

%% Build a structure
[G,grd,layers,G_km,grd_km] = build_structure(prj,sim);

%% Set up rock properties
c_rocks = get_rock_data(prj);

%% Set up well configuration     
[c_wells,inj_wells,mon_wells] = get_wells(G,layers,c_rocks,prj.case_name);

%% Generate ensemble models
prj.n_models = 1;
en_rock = generate_prior_models(prj.n_models,G,c_wells,c_rocks,...
    762017,[prj.mat_case_path '/en_rock.mat']);

en_rock.poro = 0.3/6 * (log10(en_rock.perm) + 2) + 0.05;

%% Write cmg files
sim.output_dt = 1/24/4; %10;
sim.output_days = (10:10:730)';
sim.period = max(sim.output_days);
sim.dtmax = [0 1];
sim.CPOR = 1e-6;
sim.DTWELL = 1/24;
qi = 10000;
tbl_q = [0  qi];
q_times      = tbl_q(:,1);
c_wells{1}.q = tbl_q(:,2);
tbl_grid_out = {0,  'OUTSRF GRID NONE'; ...
                720, 'OUTSRF GRID SG PRES'};
write_cmg_files(prj,sim,G,c_rocks,[],en_rock,1:prj.n_models);
write_well_inc(q_times,sim,c_wells,1,'../WELLS.cmginc','../TIMES.cmginc',tbl_grid_out);

%% Plot en_rock
for im = 1:1
    figure;
    plotCellData(G_km,log10(en_rock.perm(:,im)),'EdgeAlpha',.025,'EdgeColor','k');
    daspect([1 1 0.5]);box on; grid on; axis(grd_km.axis); 
    colorbar; view(0,90); set(gca,'color','none');
    %export_fig(fullfile(prj.fig_path,'logperm'),'-transparent','-png','-r300');
    savefig(fullfile(prj.fig_case_path,'log10_perm'))

    %{
    figure;
    plotCellData(G_km,en_rock.poro(:,im),'EdgeAlpha',.025,'EdgeColor','k');
    daspect([1 1 0.05]);box on; grid on; axis(grd_km.axis); 
    colorbar; view(0,90); set(gca,'color','none');
    %export_fig(fullfile(prj.fig_path,'poro'),'-transparent','-png','-r300');
    %}
end

%% Read SG
st_rpt = [];
st_rpt.path = sim.en_path;
st_rpt.ALL_TIMES = false;
st_rpt.en_ids = 1;
st_rpt.prop_name = 'Gas Saturation';
st_rpt.days = 730;
st_rpt.LGR = '*OFF';
st_rpt.num_grids = G.cells.num;
st_rpt.data_name = 'CCS_2D_TEST';
st_rpt.run = false;
st_rpt.read = true;
st_rpt.write_rwd = false;
st_rpt.rwd = 'SCO2.rwd';
st_rpt.rwo = 'SCO2.rwo';
st_rpt.remove_rwo = false;
SG = get_cmg_results(st_rpt);

%% Plot SG
figure;
plotCellData(G_km,SG,SG>0.001,'EdgeAlpha',.025,'EdgeColor','k');
daspect([1 1 0.5]);box on; grid on; axis(grd_km.axis); 
view(0,90); set(gca,'color','none'); colorbar; 
savefig(fullfile(prj.fig_case_path,'SG'))

%{
figure;
plotCellData(G_km,SG,SG>0.001,'EdgeAlpha',.025,'EdgeColor','k');
daspect([1 1 0.5]);box on; grid on; axis(grd_km.axis); 
view(40,40); set(gca,'color','none'); colorbar; 
export_fig(fullfile(prj.fig_case_path,'SG_3D'),'-transparent','-png','-r300');
%}

%% Read PRES
st_rpt = [];
st_rpt.path = sim.en_path;
st_rpt.ALL_TIMES = false;
st_rpt.en_ids = 1;
st_rpt.prop_name = 'Pressure';
st_rpt.days = 730;
st_rpt.LGR = '*OFF';
st_rpt.num_grids = G.cells.num;
st_rpt.data_name = 'CCS_2D_TEST';
st_rpt.run = false;
st_rpt.read = true;
st_rpt.write_rwd = false;
st_rpt.rwd = 'PRES.rwd';
st_rpt.rwo = 'PRES.rwo';
st_rpt.remove_rwo = false;
PRES = get_cmg_results(st_rpt);

%% Plot PRES
figure;
plotCellData(G_km,PRES,'EdgeAlpha',.025,'EdgeColor','k');
daspect([1 1 0.5]);box on; grid on; axis(grd_km.axis); 
colorbar; view(0,90); set(gca,'color','none');
%export_fig(fullfile(prj.fig_case_path,'PRES'),'-transparent','-png','-r300');
savefig(fullfile(prj.fig_case_path,'PRES'))

%% Read SCO2.h5
en_SCO2 = h5read(fullfile(prj.mat_case_path,'SCO2.h5'),'/Gas Saturation/365 DAYS')';

%% Plot en_SCO2
im = 1000;
figure;
plotCellData(G_km,en_SCO2(:,im),en_SCO2(:,im)>0.001,'EdgeAlpha',.025,'EdgeColor','k');
daspect([1 1 0.05]);box on; grid on; axis(grd_km.axis); 
colorbar; view(0,90); set(gca,'color','none');
%export_fig(fullfile(prj.fig_path,'SG'),'-transparent','-png','-r300');

%% Read SCO2.h5
en_P = h5read(fullfile(prj.mat_case_path,'Pressure.h5'),'/Pressure/365 DAYS')';

%% Plot en_SCO2
im = 1;
figure;
plotCellData(G_km,en_P(:,im),en_P(:,im)>0.001,'EdgeAlpha',.025,'EdgeColor','k');
daspect([1 1 0.05]);box on; grid on; axis(grd_km.axis); 
colorbar; view(0,90); set(gca,'color','none');
%export_fig(fullfile(prj.fig_path,'SG'),'-transparent','-png','-r300');

%% Save en_rock en_SCO2 en_P
save(fullfile(prj.mat_case_path,'Alex.mat'),'en_rock','en_SCO2','en_P')