function [] = convert_grdecl_to_cmg(fn_grdecl,fn_cmg)
    f_grdecl = fileread(fn_grdecl);
    [~,tmp_pos1] = regexp(f_grdecl,'SPECGRID\r\n');
    tmp_pos2 = strfind(f_grdecl,'/');
    tmp_dim = strsplit(f_grdecl(tmp_pos1+1:tmp_pos2));
    tmp_grid = sprintf('GRID CORNER %s %s %s\n',tmp_dim{1},tmp_dim{2},tmp_dim{3});
    f_grdecl(1:tmp_pos2) = [];
    f_grdecl = strrep(f_grdecl,'/','');
    f_grdecl = strrep(f_grdecl,'ACTNUM','NULL');
    f_grdecl = [tmp_grid,f_grdecl];
    fid = fopen(fn_cmg,'w');
    fprintf(fid,'%s',f_grdecl);
    fclose(fid);
end

