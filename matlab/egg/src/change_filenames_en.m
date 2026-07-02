% 기본 경로 및 하위 폴더 설정
mainFolder = 'E:\Projects\RO\CMG\EggModel\en';
subFolders = {'En8', 'En10', 'En12', 'En15'};

for i = 1:length(subFolders)
    folderName = subFolders{i};
    folderPath = fullfile(mainFolder, folderName);
    
    % 폴더명에서 숫자 추출 (예: 'En8' → '8')
    folderNumTokens = regexp(folderName, '\d+', 'match');
    if isempty(folderNumTokens)
        warning('폴더 %s 에서 숫자를 찾을 수 없습니다. 건너뜁니다.', folderName);
        continue;
    end
    folderNumStr = folderNumTokens{1};
    
    % 폴더 내 모든 항목 확인 (디렉토리 제외)
    items = dir(folderPath);
    for j = 1:length(items)
        if items(j).isdir
            continue;
        end
        oldName = items(j).name;
        oldFullPath = fullfile(folderPath, oldName);
        
        % "bimodal" 뒤에 오는 숫자 추출
        tokens = regexp(oldName, '(bimodal)(\d+)', 'tokens');
        if isempty(tokens)
            continue;
        end
        tokenPair = tokens{1};
        fileNumStr = tokenPair{2};
        
        % 파일 내 숫자가 이미 폴더 번호와 일치하면 변경하지 않음
        if strcmp(fileNumStr, folderNumStr)
            continue;
        end
        
        % replacement string 생성: "bimodal" 다음 숫자를 폴더 번호로 변경 (뒤의 '-' 이후는 그대로 유지)
        repStr = sprintf('$1%s', folderNumStr);
        newName = regexprep(oldName, '(bimodal)(\d+)', repStr);
        newFullPath = fullfile(folderPath, newName);
        
        fprintf('Renaming "%s" to "%s"\n', oldName, newName);
        movefile(oldFullPath, newFullPath);
    end
end
