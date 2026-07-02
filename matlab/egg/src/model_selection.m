close all;

% for i = 1:10 % size(perm,2)
%     figure;
%     plotCellData(G,perm(G.cells.indexMap,i),'EdgeAlpha',0.1)
%     hold on; colorbar;
%     scatter(23*8-4,35*8-4,'red','*')
%     hold off;
% end


% (23,35,7) = 17689
inj_idx = 17689;
inj_perm = perm(inj_idx,:);
high_inj_idx = find(inj_perm > 90); % 5 이상인 realization의 인덱스와 값 찾기
high_inj_perm = inj_perm(high_inj_idx);
% for i = 1:numel(high_inj_perm)
%     figure;
%     plotCellData(G,perm(G.cells.indexMap,high_inj_perm(i)),G.cells.ijk(:,3)==7,'EdgeAlpha',0.1)
%     hold on; colorbar;
%     scatter(23*8-4,35*8-4,'red','*')
%     hold off;
% end


