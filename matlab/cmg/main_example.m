%% Initialize
case_name = 'BASE';
prj_name = 'CCS_TEST';
prj_root_path = ['D:/Research/' prj_name];
sim_root_path = ['D:/Research/' prj_name];
if ispc()
    [prj,sim,scp_in] = initialize_prj_sim(prj_name,prj_root_path,sim_root_path,'cmg','wrangler',case_name);
else
    [prj,sim,scp_in] = initialize_prj_sim(prj_name,['/work/04154/dragory/simulations/' prj_name],['/work/04154/dragory/simulations/' prj_name],'cmg','ls5',case_name);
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

%en_rock.poro = 0.3/6 * (log10(en_rock.perm) + 2) + 0.05;

%% Plot
figure
plotCellData(G,en_rock.poro)
aspec