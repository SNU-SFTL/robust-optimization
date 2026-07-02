function en_rock = generate_prior_models(n_models,G,c_wells,c_rocks,seed,fn_en_rock)
    if exist(fn_en_rock,'file')
        load(fn_en_rock);
    else
        c_rocks{1}.n_realizations = n_models;
        en_rock = sgsim_using_SGeMS(c_wells,G,true,c_rocks,seed,[],'C:\Program Files\SGeMS');
        en_rock = en_rock{1};
        save(fn_en_rock,'en_rock');
    end
end

