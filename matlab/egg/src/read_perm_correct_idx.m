% 기본 설정
folder_path = 'E:\Projects\RO\CMG\EggModel\PermPor';
n_grid = 60*60*7;
n_files = 100;
perm_new = zeros(n_grid, n_files);

for i = 1:n_files
    % 파일명 생성 (예: Case1_Bimodal_PERM1.INC, Case1_Bimodal_PERM2.INC, ...)
    file_name = sprintf('Case1_Bimodal_PERM%d.INC', i);
    file_path = fullfile(folder_path, file_name);
    
    % 파일 존재 여부 확인
    if ~exist(file_path, 'file')
        warning('파일이 존재하지 않습니다: %s', file_path);
        continue;
    end
    
    fid = fopen(file_path, 'r');
    if fid == -1
        error('파일을 열 수 없습니다: %s', file_path);
    end
    
    % 첫 번째 줄(헤더) 건너뛰기
    fgetl(fid);
    
    % 투과율 값 읽기 (공백으로 구분된 숫자)
    file_data = fscanf(fid, '%f');
    fclose(fid);
    
    % 데이터 개수 확인 (n_grid와 일치하지 않을 경우 경고)
    if length(file_data) < n_grid
        warning('파일 %s 의 데이터 개수가 예상치보다 적습니다.', file_name);
    elseif length(file_data) > n_grid
        warning('파일 %s 의 데이터 개수가 예상치보다 많습니다. 처음 %d개의 값만 사용합니다.', file_name, n_grid);
        file_data = file_data(1:n_grid);
    end
    
    perm_new(:, i) = file_data;
end
