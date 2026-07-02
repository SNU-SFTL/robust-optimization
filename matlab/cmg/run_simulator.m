function c_str_cmd = run_simulator(sim_type,dat_paths,bool_ret_str_cmd)
    if nargin < 3
        bool_ret_str_cmd = false;
    end
    if strcmp(sim_type,'cmg_imex')
        if ispc()
            strCmd = '"C:\Program Files\CMG\IMEX\2023.20\Win_x64\EXE\mx202320.exe" -wait -dd -log';
        else
            strCmd = 'RunSim.sh imex 2015.10 -jacpar -parasol 48 -wait -dd -log';
        end
    elseif strcmp(sim_type,'cmg_gem')
        if ispc()
            strCmd = '"C:\Program Files\CMG\GEM\2023.20\Win_x64\EXE\gm202320.exe" -wait -dd -log';
        else
            strCmd = 'RunSim.sh gem 2015.10 -jacpar -parasol 48 -wait -dd -log';
        end
    end
    
    if ~iscell(dat_paths)
        dat_path_bak = dat_paths;
        clear dat_path
        dat_paths = cell(1);
        dat_paths{1} = dat_path_bak;
    end
    
    c_str_cmd = cell(length(dat_paths),1);
    for ii_m = 1:length(dat_paths)
        if ispc()
            dat_paths{ii_m} = strrep(dat_paths{ii_m},'/','\');
        end
        if strncmp(sim_type,'cmg',3)
            cmd = [strCmd ' -f "' dat_paths{ii_m} '" > NUL'];
        end
        if bool_ret_str_cmd
            tic
            dos(cmd);
            runtime = toc;
            %tmpCount = mydisp(tmpCount, '%s\n', [dat_paths{ii_m} ' : ' num2str(runtime) 's']);
            disp([dat_paths{ii_m} ' : ' num2str(runtime) 's'])
        else
            c_str_cmd{ii_m} = cmd;
        end
    end
end

