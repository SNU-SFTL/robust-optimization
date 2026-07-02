function write_cmg_files(prj,sim,G,en_rock,en_ids)
    if nargin < 5 || isempty(en_ids)
        en_ids = 1:prj.n_models;
    end
    if size(en_rock.perm,2) == 1 && max(en_ids) > 1
        en_rock.perm = repmat(en_rock.perm,1,max(en_ids));
        en_rock.poro = repmat(en_rock.poro,1,max(en_ids));
    end
    tmp_st.PRJ_NAME = prj.name;
    tmp_st.INJ_RATE = sim.INJ_RATE;
    fill_template(tmp_st,sim.template,sim.in);
    if isempty(en_rock)
        write_cmg_perm_poro(sim.en_path,sim.in,en_ids);
    else
        write_cmg_perm_poro(sim.en_path,sim.in,en_ids,en_rock.perm,en_rock.poro);
    end
    disp('Done writing cmg data files!')
end
