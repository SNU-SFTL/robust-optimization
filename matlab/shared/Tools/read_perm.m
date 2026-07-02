function perm = read_perm(folder_path,base_name_wild,type,n_grid)
    % 해당 폴더에서 파일들을 모두 찾기
    files = dir(fullfile(folder_path, base_name_wild));
    
    % 데이터를 저장할 빈 배열 초기화
    perm = zeros(n_grid, length(files));
    if type == "GEM"
        xstr = 'PERMI';
        ystr = 'PERMJ';
    elseif type == "ECL"
        xstr = 'PERMX';
        ystr = 'PERMY';
    end
    
    % 파일 끝까지 반복
    for k = 1:length(files)
        index = 1;
        in_permi_section = false;
        file_name = files(k).name;
        fileID = fopen(fullfile(folder_path, file_name), 'r');
        while ~feof(fileID)
            % 한 줄 읽기
            line = fgetl(fileID);
            
            % PERMI 이후 PERMJ 이전의 줄인지 확인
            if contains(line, xstr)
                in_permi_section = true;
                continue;
            elseif contains(line, ystr)
                break;
            end
            
            % PERMI 이후 PERMJ 이전의 줄에 있는 숫자들을 추출하여 배열에 추가
            if in_permi_section
                % 현재 줄에서 읽어들인 숫자들을 배열에 추가
                numbers = sscanf(line, '%f');
                num_elements = numel(numbers);
                perm(index:index+num_elements-1,k) = numbers;
                index = index + num_elements;
            end
        end
        
        % 파일 닫기
        fclose(fileID);
    end
end