folder_path = 'E:\Projects\Pohang_CCS\EggModel\Egg_Model_Data_Files_v2\Permeability_Realizations';
base_name_wild = 'PERM*_ECL.INC';
type = "ECL";
n_grid = 60*60*7;

perm = read_perm(folder_path,base_name_wild,type,n_grid);
%%
close all;
transformed_perm = zeros(size(perm));
n = size(perm,1);

% Bimodal Setup
mu1 = 1; % 첫 번째 모드의 평균
sigma1 = 0.2; % 첫 번째 모드의 표준편차
mu2 = 2.5; % 두 번째 모드의 평균
sigma2 = 0.2; % 두 번째 모드의 표준편차

pd1 = makedist('Normal', 'mu', mu1, 'sigma', sigma1);
pd2 = makedist('Normal', 'mu', mu2, 'sigma', sigma2);
x_values = linspace(min(mu1-3*sigma1, mu2-3*sigma2), max(mu1+3*sigma1, mu2+3*sigma2), n);

bimodal_pdf = pdf(pd1, x_values)/2 + pdf(pd2, x_values)/2;
bimodal_cdf = cumtrapz(x_values, bimodal_pdf); % PDF를 적분하여 CDF를 계산
bimodal_cdf = bimodal_cdf / max(bimodal_cdf); % CDF를 정규화

for i = 1:size(perm,2)
    logperm = log10(perm(:,i));
    
    % figure;
    % plotCellData(G,perm(G.cells.indexMap,i),'EdgeAlpha',.1,'EdgeColor','k')
    % colorbar
    % 
    % figure;
    % histogram(logperm)
    % title('log perm histogram');
    % xlabel('Value');
    % ylabel('Probability Density');
    
    % 기존 데이터 cdf 계산
    [sorted_perm, idx1] = sort(logperm);
    cdf = (1:n) / n;
    % cdf = cdf_(idx1);
    gm = fitgmdist(logperm, 2); 

    means = gm.mu;                % 각 분포의 평균
    stds = sqrt(squeeze(gm.Sigma)); % 각 분포의 표준편차 (Sigma는 분산이므로 제곱근 취함)
    weights = gm.ComponentProportion; % 각 컴포넌트의 가중치
    
    % figure;
    % plot(sorted_perm, cdf_, 'LineWidth', 2);
    % title('Cumulative Distribution Function (CDF)');
    % xlabel('Value');
    % ylabel('Probability');
    % grid on;
%%
    % figure;
    % plot(x_values, bimodal_cdf, 'LineWidth', 2);
    % title('Bimodal CDF')
%%
    % 분포 변환
    tmp = interp1(bimodal_cdf, x_values, cdf, 'linear');
    [~, original_order] = sort(idx1); % idx1을 사용하여 원래 순서를 복원하는 인덱스 생성
    transformed_logperm = tmp(original_order)';
    
    % figure;
    % histogram(transformed_logperm(:,i), 'Normalization', 'pdf');
    % title('Transformed Distribution using CDF');
    % xlabel('Value');
    % ylabel('Probability Density');
    transformed_perm(:,i) = 10.^transformed_logperm;
end
% min(transformed_perm, [],"all")
% max(transformed_perm, [],"all")
%%
for i = 1:10%:size(transformed_perm,2)
    figure;
    plotCellData(G,transformed_perm(G.cells.indexMap,i),'EdgeAlpha',.1,'EdgeColor','k')
    colorbar
end
%%
save_path = "E:\Projects\Pohang_CCS\EggModel\PermPor";
for i = 1:size(perm,2)
    file_name = sprintf("Bimodal_PERM%d.INC",i);
    fileID = fopen(fullfile(save_path, file_name), 'w');
    tmp_perm = transformed_perm(:,i);
    fprintf(fileID, 'PERMI\n');
    fprintf(fileID, '%d %d %d %d %d %d %d %d \n', tmp_perm);
    fclose(fileID);
end