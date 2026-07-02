function c_rocks = get_rock_data(prj)
    if strcmp(prj.case_name, '3D')
        
        ii_r = 1;
        c_rocks{ii_r}.name = 'ss';
        c_rocks{ii_r}.facies_code = 1;
        c_rocks{ii_r}.prop_names = {'poro','perm'};
        c_rocks{ii_r}.prop_func = {@(x) x,@(x) 10.^x};
        c_rocks{ii_r}.n_prop = length(c_rocks{ii_r}.prop_names);
        %c_rocks{ii_r}.mean = [0.2,2.00];
        %c_rocks{ii_r}.std = [0.05,0.60];
        c_rocks{ii_r}.mean = [0.2,1.00];
        c_rocks{ii_r}.std = [0.05,1.00];
        c_rocks{ii_r}.min = zeros(c_rocks{ii_r}.n_prop,1);
        c_rocks{ii_r}.max = zeros(c_rocks{ii_r}.n_prop,1);
        for ii = 1:c_rocks{ii_r}.n_prop
            c_rocks{ii_r}.min(ii) = norminv(0.005,c_rocks{ii_r}.mean(ii),c_rocks{ii_r}.std(ii));
            c_rocks{ii_r}.max(ii) = norminv(0.995,c_rocks{ii_r}.mean(ii),c_rocks{ii_r}.std(ii));
        end
        c_rocks{ii_r}.sgems_tmp_path = prj.sgems_tmp_path;
        %c_rocks{ii_r}.r_max = [40;40];
        %c_rocks{ii_r}.r_med = [15;15];
        c_rocks{ii_r}.r_max = [20;20];
        c_rocks{ii_r}.r_med = [10;10];
        c_rocks{ii_r}.r_min = [5;5];
        c_rocks{ii_r}.vario = {'Gaussian','Gaussian'};
        c_rocks{ii_r}.azimuths = [80;80];
        c_rocks{ii_r}.cosim = [0,1];
        c_rocks{ii_r}.corr = [0,0.7];
        c_rocks{ii_r}.ratio_kv_kh = 0.1;

        c_rocks{ii_r}.prop_func{2}([c_rocks{ii_r}.min(2) c_rocks{ii_r}.max(2)]);
        clear ii_r
    else
        ii_r = 1;
        c_rocks{ii_r}.name = 'ss';
        c_rocks{ii_r}.facies_code = 1;
        c_rocks{ii_r}.prop_names = {'poro','perm'};
        c_rocks{ii_r}.prop_func = {@(x) x,@(x) 10.^x};
        c_rocks{ii_r}.n_prop = length(c_rocks{ii_r}.prop_names);
        %c_rocks{ii_r}.mean = [0.2,2.00];
        %c_rocks{ii_r}.std = [0.05,0.60];
        c_rocks{ii_r}.mean = [0.2,1.00];
        c_rocks{ii_r}.std = [0.05,1.00];
        c_rocks{ii_r}.min = zeros(c_rocks{ii_r}.n_prop,1);
        c_rocks{ii_r}.max = zeros(c_rocks{ii_r}.n_prop,1);
        for ii = 1:c_rocks{ii_r}.n_prop
            c_rocks{ii_r}.min(ii) = norminv(0.005,c_rocks{ii_r}.mean(ii),c_rocks{ii_r}.std(ii));
            c_rocks{ii_r}.max(ii) = norminv(0.995,c_rocks{ii_r}.mean(ii),c_rocks{ii_r}.std(ii));
        end
        c_rocks{ii_r}.sgems_tmp_path = prj.sgems_tmp_path;
        %c_rocks{ii_r}.r_max = [40;40];
        %c_rocks{ii_r}.r_med = [15;15];
        c_rocks{ii_r}.r_max = [30;30];
        c_rocks{ii_r}.r_med = [20;20];
        c_rocks{ii_r}.r_min = [3;3];
        c_rocks{ii_r}.vario = {'Gaussian','Gaussian'};
        c_rocks{ii_r}.azimuths = [0;0];
        c_rocks{ii_r}.cosim = [0,1];
        c_rocks{ii_r}.corr = [0,0.7];
        c_rocks{ii_r}.ratio_kv_kh = 0.1;

        c_rocks{ii_r}.prop_func{2}([c_rocks{ii_r}.min(2) c_rocks{ii_r}.max(2)]);
        clear ii_r
    end
end
