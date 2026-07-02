function [prj,sim,scp_in,gmsh] = initialize_prj_sim(prj_name,prj_root_path,sim_root_path,simulator,tacc,case_name)
    if nargin < 4
        tacc = 'wrangler';
    end
    if nargin < 5
        case_name = [];
    end
    prj.name = prj_name; prj.root_path = prj_root_path;
    if ~exist(prj.root_path,'dir'); mkdir(prj.root_path); end;
    
    prj.mat_path = [prj_root_path '/mat'];
    if ~exist(prj.mat_path,'dir'); mkdir(prj.mat_path); end;
    
    prj.mat_en_rock_path = [prj_root_path '/mat/en_rock'];
    if ~exist(prj.mat_en_rock_path,'dir'); mkdir(prj.mat_en_rock_path); end;
    
    prj.mat_en_path = [prj_root_path '/mat/en'];
    if ~exist(prj.mat_en_path,'dir'); mkdir(prj.mat_en_path); end;
    
    prj.fig_path = [prj.root_path '/figures'];
    if ~exist(prj.fig_path,'dir'); mkdir(prj.fig_path); end;
    
    prj.sgems_tmp_path = [prj_root_path '/sgems'];
    tmp_default_mkdir = {prj.root_path,prj.mat_path,prj.fig_path,prj.sgems_tmp_path};
    
    prj.tacc_work_path = '/work/04154/dragory';
    prj.tacc_path = [prj.tacc_work_path '/simulations/' prj_name];
    prj.tacc_matlab_apps_path = [prj.tacc_work_path '/apps/matlab_lib'];
    
    scp_in.exe_path = 'C:/Program Files (x86)/WinSCP/WinSCP.com';
    scp_in.id = 'dragory';
    scp_in.server = [tacc '.tacc.utexas.edu'];
    %if ~isfield(scp_in,'server')
    %    scp_in.server = 'wrangler.tacc.utexas.edu';
    %end
    scp_in.ssh_key = 'C:/Users/jeongh/Desktop/ssh-keys/ssh_private_key.ppk';
    gmsh = [];
    if ~exist('simulator','var')
        gmsh.exe_path = '"F:/Program files/gmsh-2.13.0-Windows/gmsh.exe"';
        gmsh.template = 'F:/Dropbox/paper/projection/BEG/Cranfield/gmsh/cranfield_template.geo';
        gmsh.input = 'F:/Dropbox/paper/projection/BEG/Cranfield/gmsh/cranfield.geo';
        gmsh.output = 'F:/Dropbox/paper/projection/BEG/Cranfield/gmsh/cranfield.msh';
        gmsh.input_par.nz = nz;
        
        sim.name = 'pflotran';
        sim.path = [sim_root_path '/pflotran'];
        sim.en_path = [sim.path '/en'];
        sim.fn_hdf5 = [sim.path '/poro_perm.h5'];
        sim.template = [sim.path '/usg_template.in'];
        sim.in = [sim.en_path '/usg.in'];
        %sim.obs_path = [sim.path '/obs'];
        sim.en_results_path = [sim.path '/results/en'];
        %sim.obs_results_path = [sim.path '/results/obs'];

        if exist('c_obs','var')
            for ii_c = 1:length(c_obs)
                c_obs{ii_c}.sim.path = [sim.obs_path '/' c_obs{ii_c}.case_name];
                c_obs{ii_c}.fn_hdf5 = [c_obs{ii_c}.sim.path '/poro_perm.h5'];
                c_obs{ii_c}.sim.in = [c_obs{ii_c}.sim.path '/usg.in'];
                if ~exist(c_obs{ii_c}.sim.path,'dir')
                    mkdir(c_obs{ii_c}.sim.path)
                end
            end
        end
        clear ii_*
        %tmp_mkdir = {sim.path,sim.en_path,sim.en_results_path,sim.obs_results_path};
        tmp_mkdir = {sim.path,sim.en_path,sim.en_results_path};

        sim.tacc_path = '/data/04154/dragory/simulations';
        sim.tacc_en_path = [sim.tacc_path '/' prj_name '/en'];
        %sim.tacc_obs_path = [sim.tacc_path '/' prj_name '/obs'];
    else
        sim.name = simulator;
        sim.path = [sim_root_path '/' simulator];
        sim.en_path = [sim.path '/en'];
        %sim.obs_path = [sim.path '/obs'];
        sim.en_results_path = [sim.path '/results/en'];
        if strcmpi(simulator,'ECL')
            sim.in = [sim.en_path '/' prj_name '.DATA'];
            sim.template = [sim.path '/' prj_name '_template.DATA'];
        else
            sim.in = [sim.en_path '/' prj_name '.dat'];
            sim.template = [sim.path '/' prj_name '_template.dat'];
        end
        sim.tacc_path = ['/work/04154/dragory/simulations/' prj_name '/' sim.name];
        sim.tacc_en_path = ['/work/04154/dragory/simulations/' prj_name '/' sim.name '/en'];
        tmp_mkdir = {sim.path,sim.en_path,sim.en_results_path};
        %tmp_mkdir = {sim.path,sim.en_path,sim.en_results_path,sim.obs_path};
        %if strcmp(simulator,'cmg')
        %end
    end
    
    sim.obs = sim;
    for tmp_fn = fieldnames(sim.obs)'
        sim.obs.(tmp_fn{1}) = strrep(sim.obs.(tmp_fn{1}),'/en','/obs');
    end

    for tmp_path = {tmp_default_mkdir{:},tmp_mkdir{:}}
        if ~exist(tmp_path{1},'dir'); mkdir(tmp_path{1}); end
    end
    
    if ~isempty(case_name)
        prj.case_name = case_name;
        prj.mat_case_path = [prj.root_path '/mat/' prj.case_name];
        if ~exist(prj.mat_case_path,'dir'); mkdir(prj.mat_case_path); end;
        prj.fig_case_path = [prj.fig_path '/' prj.case_name];
        if ~exist(prj.fig_case_path,'dir'); mkdir(prj.fig_case_path); end;
        prj.mat_en_path = [prj.root_path '/mat/' prj.case_name '/en'];
        if ~exist(prj.mat_en_path,'dir'); mkdir(prj.mat_en_path); end;
        prj.mat_en_rock_path = [prj.root_path '/mat/' prj.case_name '/en_rock'];
        if ~exist(prj.mat_en_rock_path,'dir'); mkdir(prj.mat_en_rock_path); end;
    end
    
    clear tmp*
end
