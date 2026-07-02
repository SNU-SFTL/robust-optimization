%{
SPDX-FileCopyrightText: © 2018 Hoonyoung Jeong (hoonyoung.jeong@snu.ac.kr)
SPDX-License-Identifier: BSD-3-Clause

*) st_rpt.data_name는 cmg 데이터 파일의 dat를 제외한 부분
*) st_rpt.path는 cmg 결과 파일이 있는 경로
*) C:\CMG\En1, C:\CMG\En2 등으로 여러 개 데이터 파일 불러올거면 st_rpt.path에 C:\CMG 할당하고 st_rpt.en_ids에 번호 지정
*) st_rpt.en_ids 비어 있으면 st_rpt.path에서 st_rpt.data_name 사용해서 작업함
*) Grid 결과, Well 결과 아래 예제 참고
*) Grid 결과에 st_rpt.USE_ALL_TIMES 사용하면 *ALL-TIMES 옵션 사용
*) Well 결과에 st_rpt.USE_ALL_TIMES 사용하면 시간 지정하지 않음. 자동으로 모든 시간 출력함.
*) 출력하고 싶은 시간은 일 단위로 st_rpt.days에 숫자로 추가
*) LGR 지정할 경우 Subgrid 주소를 '5 5 1' 입력
*) 기존 irf 확장자 모두 sr3로 변경

%% Read grid results
st_rpt = [];
st_rpt.path = sim.en_path;
st_rpt.USE_ALL_TIMES = false;
st_rpt.sr3 = true;
st_rpt.en_ids = [1 2 3];
st_rpt.prop_name = 'Gas Saturation';
st_rpt.days = sim.output_days;
st_rpt.LGR = '*OFF';
st_rpt.num_grids = G.cells.num;
st_rpt.data_name = sim.dat_name{il};
st_rpt.path_exe = 'C:\Program Files (x86)\CMG\BR\2019.10\Win_x64\EXE\report.exe';
Sg = get_cmg_results(st_rpt);

%% Read well results
st_rpt = [];
st_rpt.path = 'H:\Research\RS2019_FP\cmg\grp';
st_rpt.LGR = '*OFF';
st_rpt.USE_ALL_TIMES = false;
st_rpt.sr3 = true;
st_rpt.num_grids = [];
st_rpt.en_ids = [1 2 3];
st_rpt.data_name = 'RS2019_FP';
st_rpt.days = [30 60];
st_rpt.group_name = 'Default-Field-PRO';
%st_rpt.well_name = 'wl1';
st_rpt.n_headers = 6;
st_rpt.prop_name = {'Gas Rate SC'};
st_rpt.path_exe = 'C:\Program Files (x86)\CMG\BR\2019.10\Win_x64\EXE\report.exe';
field_hist = get_cmg_results(st_rpt);
%}
function [ret,times] = get_cmg_results(st_rpt)
    if ~isfield(st_rpt,'run')
        st_rpt.run = true;
    end
    if ~isfield(st_rpt,'read')
        st_rpt.read = true;
    end
    if ~isfield(st_rpt,'write_rwd')
        st_rpt.write_rwd = true;
    end
    if ~isfield(st_rpt,'sr3')
        st_rpt.sr3 = true;
    end
    if ~isfield(st_rpt,'rwd')
        st_rpt.rwd = [st_rpt.data_name '.rwd'];
    end
    if ~isfield(st_rpt,'rwo')
        st_rpt.rwo = [st_rpt.data_name '.rwo'];
    end
    if ~isfield(st_rpt,'remove_rwo')
        st_rpt.remove_rwo = true;
    end
    if ~isfield(st_rpt,'path_exe')
        if ispc()
            %st_rpt.path_exe = 'C:/Program Files (x86)/CMG/BR/2015.10/Win_x64/EXE/report.exe';
            st_rpt.path_exe = 'C:/Program Files (x86)/CMG/BR/2019.10/Win_x64/EXE/report.exe';
        else
            st_rpt.path_exe = 'report.exe';
        end
    end
    if ~isfield(st_rpt,'precision')
        st_rpt.precision = 7;
    end
    if ~isfield(st_rpt,'specials')
        st_rpt.specials = false;
    end
    if ~isfield(st_rpt,'well_name')
        st_rpt.well_name = [];
    end
    if ~isfield(st_rpt,'n_headers')
        st_rpt.n_headers = 5;
    end
    if ~isfield(st_rpt,'sector_name')
        st_rpt.sector_name = [];
    end
    if ~isfield(st_rpt,'group_name')
        st_rpt.group_name = [];
    end
    if ~isfield(st_rpt,'LGR')
        st_rpt.lgr = '*OFF';
    end
    if ~isfield(st_rpt,'uba')
        st_rpt.uba = [];
    end
    if ~isfield(st_rpt,'USE_ALL_TIMES')
        st_rpt.USE_ALL_TIMES = true;
    end
    %st_rpt.sr3 = sprintf('%s.sr3',st_rpt.data_name);
    %st_rpt.irf = sprintf('%s.irf',st_rpt.data_name);
    if isfield(st_rpt,'en_ids')
        tmp_path = st_rpt.path;
        st_rpt.path = cell(length(st_rpt.en_ids),1);
        for ii = 1:length(st_rpt.en_ids)
            if ispc()
                st_rpt.path{ii} = [tmp_path '/En' num2str(st_rpt.en_ids(ii))];
            else
                st_rpt.path{ii} = [tmp_path '/En' num2str(st_rpt.en_ids(ii))];
            end
        end
    else
        if ~iscell(st_rpt.path)
            st_rpt.path = {st_rpt.path};
        end
    end
    if isfield(st_rpt,'days')
        if size(st_rpt.days,1) > size(st_rpt.days,2)
            st_rpt.days = st_rpt.days';
        end
    end
    num_realizations = length(st_rpt.path);
    curr_dir = pwd();
    
    if ~isempty(st_rpt.well_name) || ~isempty(st_rpt.sector_name) || ~isempty(st_rpt.group_name)
        if ~iscell(st_rpt.prop_name)
            tmp_name = st_rpt.prop_name;
            st_rpt.prop_name = cell(1,1);
            st_rpt.prop_name{1} = tmp_name;
        end
        num_props = length(st_rpt.prop_name);
        if isfield(st_rpt,'days')
            str_times = regexprep(num2str(st_rpt.days,'%.2f '),'\s+','\n');
        end
        if st_rpt.read && isfield(st_rpt,'days')
            ret = zeros(length(st_rpt.days),num_props,num_realizations);
        else
            ret = [];
            times = [];
        end
        for ii_p = 1:num_realizations
            cd(st_rpt.path{ii_p});
            if st_rpt.write_rwd
                fid = fopen(st_rpt.rwd, 'w');
                if st_rpt.sr3
                    fprintf(fid, 'FILES ''%s.sr3''\n', st_rpt.data_name);
                else
                    fprintf(fid, 'FILES ''%s.irf''\n', st_rpt.data_name);
                end
                fprintf(fid, 'PRECISION %d\n', st_rpt.precision);
                fprintf(fid, 'TIME ON\n');
                fprintf(fid, 'SPREADSHEET\n');
                if ~st_rpt.USE_ALL_TIMES
                    fprintf(fid, 'TIMES-FOR %s\n', str_times);
                end
                fprintf(fid, 'TABLE-FOR\n');
                fprintf(fid, '	COLUMN-FOR PARAMETERS ');
                for ii = 1:num_props
                    fprintf(fid, '''%s'' ', st_rpt.prop_name{ii});
                end
                fprintf(fid, '\n');
                if ~isempty(st_rpt.well_name)
                    fprintf(fid, '	WELLS ''%s''\n',st_rpt.well_name);
                elseif ~isempty(st_rpt.sector_name)
                    fprintf(fid, '	SECTORS ''%s''\n',st_rpt.sector_name);
                elseif ~isempty(st_rpt.group_name)
                    fprintf(fid, '	GROUPS ''%s''\n',st_rpt.group_name);
                end
                fprintf(fid, 'TABLE-END\n');
                fclose(fid);
            end
            if st_rpt.run
                run_rpt(st_rpt);
            end
            if st_rpt.read
                fid = fopen(st_rpt.rwo, 'r');
                if fid > 0
                    for k=1:st_rpt.n_headers
                        tmp_line = fgetl(fid);
                        if ~isempty(strfind(tmp_line,'COMPONENT'))
                            fgetl(fid); fgetl(fid); fgetl(fid);
                        end
                    end
                    buf = transpose(fscanf(fid, strtrim(repmat('%f ',1,num_props+1)), [num_props+1 inf]));
                    if ii_p == 1
                        times = buf(:,1);
                    end
                    ret(:,:,ii_p) = buf(:,2:end);
                    fclose(fid);
                end
            end
        end
    elseif st_rpt.specials
        if ~iscell(st_rpt.prop_name)
            tmp_name = st_rpt.prop_name;
            st_rpt.prop_name = cell(1,1);
            st_rpt.prop_name{1} = tmp_name;
        end
        num_props = length(st_rpt.prop_name);
        if isfield(st_rpt,'days')
            str_times = regexprep(num2str(st_rpt.days,'%.2f '),'\s+','\n');
        end
        if st_rpt.read && isfield(st_rpt,'days')
            ret = zeros(length(st_rpt.days),num_props,num_realizations);
        else
            ret = [];
            times = [];
        end
        for ii_p = 1:num_realizations
            cd(st_rpt.path{ii_p});
            if st_rpt.write_rwd
                fid = fopen(st_rpt.rwd, 'w');
                fprintf(fid, 'FILES ''%s.sr3''\n', st_rpt.data_name);
                fprintf(fid, 'TIME ON\n');
                fprintf(fid, 'SPREADSHEET\n');
                if ~st_rpt.USE_ALL_TIMES
                    fprintf(fid, 'TIMES-FOR %s\n', str_times);
                end
                fprintf(fid, 'TABLE-FOR\n');
                fprintf(fid, '	COLUMN-FOR SPECIALS ');
                for ii = 1:num_props
                    fprintf(fid, '''%s'' ', st_rpt.prop_name{ii});
                end
                fprintf(fid, '\n');
                fprintf(fid, 'TABLE-END\n');
                fclose(fid);
            end
            if st_rpt.run
                run_rpt(st_rpt);
            end
            if st_rpt.read
                fid = fopen(st_rpt.rwo, 'r');
                for k=1:6
                    tmp_line = fgetl(fid);
                    if ~isempty(strfind(tmp_line,'COMPONENT'))
                        fgetl(fid); fgetl(fid);
                    end
                end
                buf = transpose(fscanf(fid, '%f %f', [num_props+1 inf]));
                if ii_p == 1
                    times = buf(:,1);
                end
                ret(:,:,ii_p) = buf(:,2:end);
                fclose(fid);
            end
        end
    else
        if st_rpt.read
            ret = zeros(st_rpt.num_grids,length(st_rpt.days),num_realizations);
            times = zeros(length(st_rpt.days),1);
        else
            ret = [];
            times = [];
        end
        for ii_p = 1:num_realizations
            cd(st_rpt.path{ii_p});
            if st_rpt.USE_ALL_TIMES
                if st_rpt.write_rwd
                    write_rwd(st_rpt,'*ALL-TIMES');
                end
                if st_rpt.run
                    run_rpt(st_rpt);
                end
                if st_rpt.read
                    fid = fopen(st_rpt.rwo, 'r');
                    for ii = 1:length(st_rpt.days)
                        [ret(:,ii,ii_p),times(ii)]=read_grid_prop_for_single_time(fid,st_rpt.num_grids);
                    end
                    fclose(fid);
                end
                if exist(st_rpt.rwo,'file') && st_rpt.remove_rwo
                    delete(st_rpt.rwo);
                end
            else
                if isempty(st_rpt.uba)
                    if st_rpt.USE_ALL_TIMES
                        if st_rpt.write_rwd
                            write_rwd(st_rpt,'*ALL-TIMES');
                        end
                        if st_rpt.run
                            run_rpt(st_rpt);
                        end
                        if st_rpt.read
                            fid = fopen(st_rpt.rwo, 'r');
                            ii_t = 1;
                            while ~feof(fid)
                                [tmp_ret,tmp_time]=read_grid_prop_for_single_time(fid,st_rpt.num_grids);
                                if ii_t <= length(st_rpt.days) && tmp_time == st_rpt.days(ii_t)
                                    %if mod(ii_t,10) == 0
                                    %    fprintf('%f\n',tmp_time);
                                    %end
                                    ret(:,ii_t,ii_p) = tmp_ret;
                                    times(ii_t) = tmp_time;
                                    ii_t = ii_t + 1;
                                end
                            end
                            fclose(fid);
                        end
                    else
                        for ii = 1:length(st_rpt.days)
                            if st_rpt.write_rwd
                                write_rwd(st_rpt,st_rpt.days(ii));
                            end
                            if st_rpt.run
                                run_rpt(st_rpt);
                            end
                            if st_rpt.read
                                fid = fopen(st_rpt.rwo, 'r');
                                %if length(times) <= 1
                                %    [times]=read_grid_prop_for_single_time(fid,st_rpt.num_grids);
                                %else
                                    [ret(:,ii,ii_p),times(ii)]=read_grid_prop_for_single_time(fid,st_rpt.num_grids);
                                %end
                                fclose(fid);
                            end
                        end
                    end
                else
                    if st_rpt.write_rwd
                        write_rwd_uba(st_rpt,'*ALL-TIMES');
                    end
                    if st_rpt.run
                        run_rpt(st_rpt);
                    end
                    if st_rpt.read
                        fid = fopen(st_rpt.rwo, 'r');
                        tmp_c = textscan(fid,'%s %f %s %s %f','delimiter','\t');
                        tmp_ret = tmp_c{end};
                        tmp_time = tmp_c{2};
                        ii_t = 1;
                        for ii_tt = 1:length(tmp_time)
                            if tmp_time(ii_tt) == st_rpt.days(ii_t)
                                ret(:,ii_t,ii_p) = tmp_ret(ii_tt);
                                times(ii_t) = tmp_time(ii_tt);
                                ii_t = ii_t + 1;
                            end
                        end
                        fclose(fid);
                    end
                end
                if exist(st_rpt.rwo,'file') && st_rpt.remove_rwo
                    delete(st_rpt.rwo);
                end
            end
        end
    end
    cd(curr_dir);
end

function run_rpt(st_rpt)
    if ispc()
        str_cmd = sprintf('"%s" -f %s -o %s > NUL',st_rpt.path_exe,st_rpt.rwd,st_rpt.rwo);
    else
        str_cmd = sprintf('"%s" -f %s -o %s > /dev/null',st_rpt.path_exe,st_rpt.rwd,st_rpt.rwo);
    end
    dos(str_cmd);
end

function write_rwd(st_rpt,days)
    fid = fopen(st_rpt.rwd, 'w');
    if st_rpt.sr3
        fprintf(fid, 'FILES ''%s.sr3''\n', st_rpt.data_name);
    else
        fprintf(fid, 'FILES ''%s.irf''\n', st_rpt.data_name);
    end
    fprintf(fid, 'SPREADSHEET\n');
    fprintf(fid, 'PROPERTY-FOR ''%s'' %s *MATRIX *REFINED %s *GSLIB', ...
        st_rpt.prop_name,num2str(days),st_rpt.LGR);
    fprintf(fid, '\n');
    fclose(fid);
end

function write_rwd_uba(st_rpt,days)
    fid = fopen(st_rpt.rwd, 'w');
    if st_rpt.sr3
        fprintf(fid, 'FILES ''%s.sr3''\n', st_rpt.data_name);
    else
        fprintf(fid, 'FILES ''%s.irf''\n', st_rpt.data_name);
    end
    fprintf(fid, 'SPREADSHEET\n');
    fprintf(fid, 'PROPERTY-FOR ''%s'' %s *ONE-BLOCK ''%s''', ...
        st_rpt.prop_name,num2str(days),st_rpt.uba);
    fprintf(fid, '\n');
    fclose(fid);
end

function [grid_prop, time] = read_grid_prop_for_single_time(fid, n)
    header = fgetl(fid);
    time = sscanf(header, '%*[^0123456789]%f', 1);
    line = fgetl(fid);
    n_col = str2num(line);
    for k=1:n_col
        fgetl(fid);
    end
    for k=1:n
        line = fgetl(fid);
        data = split(line, ' ');
        grid_prop(k, 1) = str2double(data{end});
    end
end
