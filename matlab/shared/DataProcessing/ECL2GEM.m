% 경로 설정
folder_path = 'E:\Projects\Pohang_CCS\EggModel\Egg_Model_Data_Files_v2\Permeability_Realizations';

% 해당 폴더에서 "PERM*_ECL.INC" 파일들을 모두 찾기
files = dir(fullfile(folder_path, 'PERM*_ECL.INC'));

% 각 파일에 대해 루프
for k = 1:length(files)
    % 파일명 불러오기
    file_name = files(k).name;
    
    % 파일을 읽기 모드로 열기
    file_id = fopen(fullfile(folder_path, file_name), 'r');
    
    % 파일 내용을 읽기
    file_contents = fread(file_id, '*char')';
    
    % 파일 닫기
    fclose(file_id);
    
    % "PERMX"를 "PERMI"로, "PERMY"를 "PERMJ"로, "PERMZ"를 "PERMK"로 변경
    file_contents = strrep(file_contents, 'PERMX', 'PERMI');
    file_contents = strrep(file_contents, 'PERMY', 'PERMJ');
    file_contents = strrep(file_contents, 'PERMZ', 'PERMK');
    
    % "/" 기호 삭제
    file_contents = strrep(file_contents, '/', '');
    
    % 새 파일명 생성 ("PERM*_ECL.INC" -> "PERM*_GEM.INC")
    new_file_name = strrep(file_name, '_ECL.INC', '_GEM.inc');
    
    % 수정된 내용을 새 파일에 쓰기 모드로 열기
    new_file_id = fopen(fullfile(folder_path, new_file_name), 'w');
    
    % 수정된 내용을 새 파일에 쓰기
    fwrite(new_file_id, file_contents);
    
    % 새 파일 닫기
    fclose(new_file_id);
end
