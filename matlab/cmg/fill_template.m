%{
SPDX-FileCopyrightText: © 2018 Hoonyoung Jeong (hoonyoung.jeong@snu.ac.kr)
SPDX-License-Identifier: BSD-3-Clause

[Example]
tmp_st.PRJ_NAME = 'TEST';
tmp_st.DTMAX = 1;
fid = fill_template(tmp_st,'sim_data.template','sim_data.dat');
% fill_template replaces '[!PRJ_NAME]' with 'TEST' and '[!DTMAX]' with '1'.
% If you want to change the pattern string,
fid = fill_template(tmp_st,'sim_data.template','sim_data.dat','[#attr_name]');
%}

function fid = fill_template(st,f_tempalte,f_output,pattern)
    if nargin < 4; pattern = '[!attr_name]'; end
    template = fileread(f_tempalte);
    fn_list = fieldnames(st);
    for ii = 1:length(fn_list)
        fn = fn_list{ii};
        if ~iscell(st.(fn))
            tmp_pattern = strrep(pattern,'attr_name',fn);
            if isnumeric(st.(fn))
                tmp_value = num2str(st.(fn));
            else
                tmp_value = st.(fn);
            end
            tmp_value = strrep(tmp_value,'\','/');
            template = strrep(template,tmp_pattern,tmp_value);
        end
    end
    fid = fopen(f_output,'w');
    fprintf(fid,'%s',template);
    fclose(fid);
end
