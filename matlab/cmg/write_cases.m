function fn_case_dat = write_cases(prj,sim,fn_template,fn_sim,en_ids)
    fn_case_dat = cell(length(en_ids),1);
    for ic = 1:length(en_ids)
        im = en_ids(ic);
        strDir = [sim.en_path '/En' num2str(im)];
        if ~isfolder(strDir)
            mkdir(strDir);
        end

        tmp_st.INJ_RATE = sim.INJ_RATE(ic);
        tmp_output_days_inj = 30:30:sim.inj_period(ic);
        tmp_output_days_post_inj = sim.inj_period(ic)+360:360:360*50;

        str_TIMES1 = sprintf('TIME %.2f\r\n',tmp_output_days_inj);
        str_TIMES2 = sprintf('SHUTIN ''CO2_INJECTOR''\r\nDTMAX 90\r\n');
        str_TIMES3 = sprintf('TIME %.2f\r\n',tmp_output_days_post_inj);
        tmp_st.TIMES = [str_TIMES1 str_TIMES2 str_TIMES3];

        fill_template(tmp_st,[sim.path '/' fn_template],[strDir '/' fn_sim]);
        fn_case_dat{ic} = [strDir '/' prj.name '.dat'];
    end
end
