save_path = "D:\Projects\RO\CMG\EggModel\en\sharp";  
file_name = "NPV.INC";
indexMap_7 = G.cells.indexMap(G.cells.ijk(:,3)==7);

NPV_inc = zeros(60*60*7,1);
for i = 1:length(NPV)
    NPV_inc(indexMap_7(i)) = NPV(i);
end
fileID = fopen(fullfile(save_path, file_name), 'w');
fprintf(fileID, 'PERMK\n');
fprintf(fileID, '%f %f %f %f %f %f %f %f \n', NPV_inc);
fclose(fileID);