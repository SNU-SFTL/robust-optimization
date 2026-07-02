function [] = writeProperties(fileName, arrProperty, addSTR, sim_name)
if nargin < 4
    sim_name = 'cmg';
end
fid = fopen(fileName, 'w');
fprintf(fid, '%s\n', addSTR);
fprintf(fid, '%.6f\n', arrProperty);
%for j = 1:3
	%for i = 1:length(arrProperty)
	%	fprintf(fid, '%f\n', arrProperty(i));
	%end
%end
if strcmpi(sim_name,'ECL')
    fprintf(fid, '/\n');
else
    fprintf(fid, '\n');
end
fclose(fid);
