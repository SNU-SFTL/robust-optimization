function en_rock = sgsim_using_SGeMS(c_wells,G,bool_grid,c_rocks,seed,sgems_facies, ...
                    GSTLAPPLIHOME,sgems_path)
    if nargin < 6
        sgems_facies = [];
    end
    if nargin < 7
        GSTLAPPLIHOME = 'C:\Program Files\SGeMS';
    end
    if nargin < 8
        sgems_path = 'C:\Program Files\SGeMS\sgems.exe';
    end
    tmp_en_rock = cell(length(c_rocks),1);
    c_f = cell(length(c_rocks),1);
   
    for ii_r = 1:length(c_rocks)
        f = c_rocks{ii_r};
        f.name_h = ['hard_' f.name];
        f.fn_hard = write_hard_data(c_wells,G,c_rocks{ii_r},f.name_h,bool_grid);
        if bool_grid
            f.fn_loc_est = '';
        else
            f.fn_loc_est = [f.sgems_tmp_path '\loc_est.sgems'];
            loc_est = [G.cells.centroids repmat(-999,G.cells.num,1)];
            sgems_write_pointset(fn_loc_est,loc_est,{'X','Y','Z','dummy'},f.name);
        end
        f.fn_dist = cell(f.n_prop,1);
        f.name_d = cell(f.n_prop,1);
        for ii = 1:f.n_prop
            f.fn_dist{ii} = [f.sgems_tmp_path '\dist_' f.name '_' f.prop_names{ii} '.sgems'];
            f.name_d{ii} = ['dist_' f.name '_' f.prop_names{ii}];
            write_sgems_rv_dist(f.fn_dist{ii},f.mean(ii),f.std(ii),f.name_d{ii});
        end
        f.fn_output = [f.sgems_tmp_path '\' f.name '.sgems'];
        f = rmfield(f,'prop_func');
        c_f{ii_r} = f;
    end

    if isempty(sgems_facies)
        tmp_st.name_f = ''; tmp_st.fn_facies = ''; tmp_st.prefix_f = '';
        en_facies = [];
    else
        tmp_st.name_f = sgems_facies.grid_name;
        tmp_st.fn_facies = sgems_facies.fn;
        tmp_st.prefix_f = sgems_facies.prefix_f;
        S = sgems_sort(sgems_read(sgems_facies.fn),{tmp_st.prefix_f,'__real'});
        en_facies = S.data(:,1:c_rocks{1}.n_realizations);
    end
    tmp_st.nx = G.cartDims(1); tmp_st.ny = G.cartDims(2); tmp_st.nz = G.cartDims(3);
    tmp_st.seed_num = seed;
    tmp_st.facies_info = convert_facies_info(c_f);
    
    fn_template = [c_rocks{1}.sgems_tmp_path '\template_sim.py'];
    write_sgsim_template(fn_template);
    fn_sgems_py = [c_rocks{1}.sgems_tmp_path '\sim.py'];
    fill_template(tmp_st,fn_template,fn_sgems_py);
    run_sgems_py(GSTLAPPLIHOME,sgems_path,fn_sgems_py);
    
    for ii_r = 1:length(c_f)
        S = sgems_read(c_f{ii_r}.fn_output);
        for ii = 1:c_rocks{ii_r}.n_prop
            S = sgems_sort(S,{c_rocks{ii_r}.prop_names{ii},'__real0'});
            tmp_bool = strncmp(S.property,c_rocks{ii_r}.prop_names{ii},length(c_rocks{ii_r}.prop_names{ii}));
            if bool_grid
                %tmp_en_rock{ii_r}.(c_rocks{ii_r}.prop_names{ii}) = flip_z_dir(c_rocks{ii_r}.prop_func{ii}(S.data(:,tmp_bool)),G.cartDims);
                tmp_en_rock{ii_r}.(c_rocks{ii_r}.prop_names{ii}) = c_rocks{ii_r}.prop_func{ii}(S.data(:,tmp_bool));
            else
                tmp_en_rock{ii_r}.(c_rocks{ii_r}.prop_names{ii}) = c_rocks{ii_r}.prop_func{ii}(S.data(:,tmp_bool));
            end
        end
        clear S
    end
    if isempty(en_facies)
        en_rock = tmp_en_rock;
    else
        en_rock = cookie_cutter(c_rocks,en_facies,tmp_en_rock);
    end 
end

function str_f = convert_facies_info(c_f)
    str_f = '{';
    for ii_f = 1:length(c_f)
        str_f = [str_f,sprintf('''%s'': {',c_f{ii_f}.name)];
        fn_list = fieldnames(c_f{ii_f});
        for ii = 1:length(fn_list)
            fn = fn_list{ii};
            str_f = [str_f,sprintf('''%s'': ',fn)];
            if ischar(c_f{ii_f}.(fn)) || length(c_f{ii_f}.(fn)) <= 1
                if ischar(c_f{ii_f}.(fn))
                    c_f{ii_f}.(fn) = strrep(c_f{ii_f}.(fn),'\','/');
                    str_f = [str_f,sprintf('''%s'', ',c_f{ii_f}.(fn))];
                else
                    str_f = [str_f,sprintf('%f, ',c_f{ii_f}.(fn))];
                end
            else
                str_f = [str_f,sprintf('[')];
                if iscell(c_f{ii_f}.(fn))
                    for ij = 1:length(c_f{ii_f}.(fn))
                        c_f{ii_f}.(fn){ij} = strrep(c_f{ii_f}.(fn){ij},'\','/');
                        str_f = [str_f,sprintf('''%s'', ',c_f{ii_f}.(fn){ij})];
                    end
                else
                    for ij = 1:length(c_f{ii_f}.(fn))
                        str_f = [str_f,sprintf('%f, ',c_f{ii_f}.(fn)(ij))];
                    end
                end
                str_f = [str_f,sprintf('], ')];
            end
        end
        str_f = [str_f '},'];
    end
    str_f = [str_f '}'];
end

function en_rock = cookie_cutter(c_rocks,en_facies,tmp_en_rock)
    for ii = 1:c_rocks{1}.n_prop
        en_rock.(c_rocks{1}.prop_names{ii}) = zeros(size(en_facies),'single');
    end
    for ii_r = 1:length(c_rocks)
        for ii = 1:c_rocks{ii_r}.n_prop
            tmp = en_rock.(c_rocks{ii_r}.prop_names{ii});
            tmptmp = tmp_en_rock{ii_r}.(c_rocks{ii_r}.prop_names{ii});
            tmp_bool = en_facies==c_rocks{ii_r}.facies_code;
            tmp(tmp_bool) = tmptmp(tmp_bool);
            en_rock.(c_rocks{ii_r}.prop_names{ii}) = tmp;
        end
    end
end

function run_sgems_py(GSTLAPPLIHOME,sgems_path,fn_py)
    setenv('GSTLAPPLIHOME', GSTLAPPLIHOME);
    system(['"' sgems_path '" -s ' fn_py]);
end

function fn_hard_data = write_hard_data(c_wells,G,rock,name_hard_data,bool_grid)
    hard_data = [];
    header = {'X','Y','Z',rock.prop_names{:}};
    for iw = 1:length(c_wells)
        if isfield(c_wells{iw}.path,'hard') && ~isempty(c_wells{iw}.path.hard)
            bool_facies = c_wells{iw}.path.facies == rock.facies_code;
            if bool_grid
                loc = c_wells{iw}.path.ijk;
                %loc(:,3) = flip_k_ind(loc(:,3),G.cartDims(3));
            else
                cind = G.cells.inv_indexMap(c_wells{iw}.path.ind);
                loc = G.cells.centroids(cind,:);
            end
            tmp_hard_data = loc(bool_facies,:);
            for ii = 1:rock.n_prop
                tmp_hard_data = [tmp_hard_data c_wells{iw}.path.hard(bool_facies,ii)];
            end
            hard_data = [hard_data;tmp_hard_data];
        end
    end
    if isempty(hard_data)
        hard_data = [-999 -999 -999 ones(1,rock.n_prop)*-999];
    end
    fn_hard_data = [rock.sgems_tmp_path '\hard_' rock.name '.sgems'];
    sgems_write_pointset(fn_hard_data,hard_data,header,name_hard_data);
end

function write_sgsim_template(fn_template)
    fid = fopen(fn_template,'w');
    fprintf(fid,'import sgems\n');
    fprintf(fid,'grid_info = ''[!nx]::[!ny]::[!nz]::1::1::1::1::1::1''\n');
    fprintf(fid,'\n');
    fprintf(fid,'#facies_info = {''ss'': {''facies_code'':1, ''prop_names'': [''poro'',''perm''], ''min'': [0.01,-2], ''max'': [0.35,4], ''azimuths'': [45,45], ''vario'': [''Spherical'',''Spherical''], ''r_max'': [10,10], ''r_med'': [5,5], ''r_min'': [1,1], ''fn_loc_est'':'' '', ''fn_hard'': '' '', ''name_h'': '' '', ''cosim'': [0,1], ''corr'': [0,0.7], ''fn_dist'': ['' '','' ''], ''name_d'': ['' '','' ''], ''output'': '' ''}}\n');
    fprintf(fid,'\n');
    fprintf(fid,'name_f = ''[!name_f]''\n');
    fprintf(fid,'prefix_f = ''[!prefix_f]''\n');
    fprintf(fid,'fn_facies = ''[!fn_facies]''\n');
    fprintf(fid,'facies_info = [!facies_info]\n');
    fprintf(fid,'tmp_seed = [!seed_num]\n');
    fprintf(fid,'\n');
    fprintf(fid,'if fn_facies:\n');
    fprintf(fid,'	sgems.execute(''LoadObjectFromFile  ''+fn_facies+''::All'')\n');
    fprintf(fid,'\n');
    fprintf(fid,'for facies in facies_info:\n');
    fprintf(fid,'	fn_hard = facies_info[facies][''fn_hard'']\n');
    fprintf(fid,'	if fn_hard:\n');
    fprintf(fid,'		sgems.execute(''LoadObjectFromFile  ''+fn_hard+''::All'')\n');
    fprintf(fid,'   \n');
    fprintf(fid,'	for fn_dist in facies_info[facies][''fn_dist'']:\n');
    fprintf(fid,'		sgems.execute(''LoadObjectFromFile  ''+fn_dist+''::All'')\n');
    fprintf(fid,'	\n');
    fprintf(fid,'for facies in facies_info:\n');
    fprintf(fid,'	facies_code = facies_info[facies][''facies_code'']\n');
    fprintf(fid,'	fn_loc_est = facies_info[facies][''fn_loc_est'']\n');
    fprintf(fid,'	\n');
    fprintf(fid,'\n');
    fprintf(fid,'	if fn_loc_est:\n');
    fprintf(fid,'		sgems.execute(''LoadObjectFromFile  ''+fn_loc_est+''::All'')\n');
    fprintf(fid,'	else:\n');
    fprintf(fid,'		sgems.execute(''NewCartesianGrid  '' + facies + ''::'' + grid_info)\n');
    fprintf(fid,'\n');
    fprintf(fid,'	name_h= facies_info[facies][''name_h'']\n');
    fprintf(fid,'	Nb_Realizations= int(facies_info[facies][''n_realizations''])\n');
    fprintf(fid,'\n');
    fprintf(fid,'	for ii in range(len(facies_info[facies][''prop_names''])):\n');
    fprintf(fid,'		prop = facies_info[facies][''prop_names''][ii]\n');
    fprintf(fid,'		azimuth = facies_info[facies][''azimuths''][ii]\n');
    fprintf(fid,'		r_max = facies_info[facies][''r_max''][ii]\n');
    fprintf(fid,'		r_med = facies_info[facies][''r_med''][ii]\n');
    fprintf(fid,'		r_min = facies_info[facies][''r_min''][ii]\n');
    fprintf(fid,'		v_min = facies_info[facies][''min''][ii]\n');
    fprintf(fid,'		v_max = facies_info[facies][''max''][ii]\n');
    fprintf(fid,'		vario = facies_info[facies][''vario''][ii]\n');
    fprintf(fid,'		cosim = int(facies_info[facies][''cosim''][ii])\n');
    fprintf(fid,'		name_d = facies_info[facies][''name_d''][ii]\n');
    fprintf(fid,'		corr = facies_info[facies][''corr''][ii]\n');
    fprintf(fid,'\n');
    fprintf(fid,'		for i in range(Nb_Realizations):\n');
    fprintf(fid,'			if name_f:\n');
    fprintf(fid,'				sgems.execute(''CopyProperty  ''+name_f+''::''+prefix_f+str(i)+''::''+facies+''::facies::1::0'')\n');
    fprintf(fid,'				sgems.execute(''DeleteObjectRegions  ''+facies+''::facies_map'')\n');
    fprintf(fid,'				sgems.execute(''SetRegionFromPropertyIf  ''+facies+''::facies_map::facies::''+str(facies_code)+''::''+str(facies_code))\n');
    fprintf(fid,'				name_region = ''facies_map''\n');
    fprintf(fid,'			else:\n');
    fprintf(fid,'				name_region = ''''\n');
    fprintf(fid,'\n');
    fprintf(fid,'			if cosim:\n');
    fprintf(fid,'				name_d_sec = facies_info[facies][''name_d''][cosim-1]\n');
    fprintf(fid,'				prop_sec = facies_info[facies][''prop_names''][cosim-1]\n');
    fprintf(fid,'				v_min_sec = facies_info[facies][''min''][cosim-1]\n');
    fprintf(fid,'				v_max_sec = facies_info[facies][''max''][cosim-1]\n');
    fprintf(fid,'\n');
    fprintf(fid,'				sgems.execute(''RunGeostatAlgorithm  cosgsim::/GeostatParamUtils/XML::<parameters>  <algorithm name="cosgsim" />     <Grid_Name  value="''+facies+''"  region="''+name_region+''" />     <Property_Name  value="''+prop+str(i)+''" />     <Nb_Realizations  value="1" />     <Seed  value="''+str(tmp_seed)+''" />     <Kriging_Type  value="Simple Kriging (SK)"  />     <Cokriging_Type  value="Markov Model 1"  />     <Primary_Harddata_Grid  value="''+name_h+''"  />     <Primary_Variable  value="''+prop+''"  />     <Assign_Hard_Data  value="1"  />     <Max_Conditioning_Data_1  value="12" />     <Search_Ellipsoid_1  value="''+str(r_max*1.5)+'' ''+str(r_med*1.5)+'' ''+str(r_min*1.5)+''  ''+str(azimuth)+'' 0 0" />    <Transform_Primary_Variable  value="1"  />     <nonParamCdf_primary  ref_on_file ="0"  ref_on_grid ="1"  break_ties ="0" filename =""   grid ="''+name_d+''"  property ="VALUE">  <LTI_type  function ="Power"  extreme ="''+str(v_min)+''"  omega ="3" />  <UTI_type  function ="Power"  extreme ="''+str(v_max)+''"  omega ="0.333" />  </nonParamCdf_primary>    <Secondary_Harddata_Grid  value="''+facies+''"  region="''+name_region+''" />     <Secondary_Variable  value="''+prop_sec+str(i)+''__real0"  />     <Transform_Secondary_Variable  value="1"  />     <nonParamCdf_secondary  ref_on_file ="0"  ref_on_grid ="1"  break_ties ="0" filename =""   grid ="''+name_d_sec+''"  property ="VALUE">  <LTI_type  function ="Power"  extreme ="''+str(v_min_sec)+''"  omega ="3" />  <UTI_type  function ="Power"  extreme ="''+str(v_max_sec)+''"  omega ="0.333" />  </nonParamCdf_secondary>    <Variogram_C11  nugget="0" structures_count="1"  >    <structure_1  contribution="1"  type="''+vario+''"   >      <ranges max="''+str(r_max)+''"  medium="''+str(r_med)+''"  min="''+str(r_min)+''"   />      <angles x="''+str(azimuth)+''"  y="0"  z="0"   />    </structure_1>  </Variogram_C11>    <Correl_Z1Z2  value="''+str(corr)+''" />   </parameters>   '')	\n');
    fprintf(fid,'			else:\n');
    fprintf(fid,'				sgems.execute(''RunGeostatAlgorithm  sgsim::/GeostatParamUtils/XML::<parameters>  <algorithm name="sgsim" />     <Grid_Name  value="''+facies+''"  region="''+name_region+''" />     <Property_Name  value="''+prop+str(i)+''" />     <Nb_Realizations  value="1" />     <Seed  value="''+str(tmp_seed)+''" />     <Kriging_Type  value="Simple Kriging (SK)"  />     <Assign_Hard_Data  value="1"  />     <Hard_Data  grid="''+name_h+''"   property="''+prop+''"  />     <Max_Conditioning_Data  value="12" />     <Search_Ellipsoid  value="''+str(r_max*1.5)+'' ''+str(r_med*1.5)+'' ''+str(r_min*1.5)+''  ''+str(azimuth)+'' 0 0" />    <Use_Target_Histogram  value="1"  />     <nonParamCdf  ref_on_file ="0"  ref_on_grid ="1"  break_ties ="0" filename =""   grid ="''+name_d+''"  property ="VALUE">  <LTI_type  function ="Power"  extreme ="''+str(v_min)+''"  omega ="3" />  <UTI_type  function ="Power"  extreme ="''+str(v_max)+''"  omega ="0.333" />  </nonParamCdf>    <Variogram  nugget="0" structures_count="1"  >    <structure_1  contribution="1"  type="''+vario+''"   >      <ranges max="''+str(r_max)+''"  medium="''+str(r_med)+''"  min="''+str(r_min)+''"   />      <angles x="''+str(azimuth)+''"  y="0"  z="0"   />    </structure_1>  </Variogram>  </parameters>   '')\n');
    fprintf(fid,'			\n');
    fprintf(fid,'			if name_f:\n');
    fprintf(fid,'				sgems.execute(''DeleteProperties ''+name_f+''::facies'')\n');
    fprintf(fid,'			tmp_seed = tmp_seed + 1\n');
    fprintf(fid,'			\n');
    fprintf(fid,'	sgems.execute(''SaveGeostatGrid  '' + facies + ''::'' + facies_info[facies][''fn_output''] + ''::sgems'')		\n');
    fclose(fid);
end
