function [] = write_cmg_perm_poro(cmg_dir,cmg_dat,en_ids,en_perm,en_poro,G)
    if nargin < 4
        en_perm = []; en_poro = [];
    end
    if nargin < 6
        G = [];
    end
    for im = en_ids
        strDir = [cmg_dir '/En' num2str(im)];
        if ~isdir(strDir); mkdir(strDir); end;
        copyfile(cmg_dat, [strDir '/']);
        if ~isempty(en_perm)
            if isempty(G)
                writeProperties([strDir '/PERM.cmginc'], en_perm(:,im), 'PERMI ALL');
            else
                tmp_perm = zeros(prod(G.cartDims),1);
                tmp_perm(G.cells.indexMap) = en_perm(:,im);
                writeProperties([strDir '/PERM.cmginc'], tmp_perm, 'PERMI ALL');
            end
        end
        if ~isempty(en_perm)
            if isempty(G)
                writeProperties([strDir '/PORO.cmginc'], en_poro(:,im), 'POR ALL');
            else
                tmp_poro = zeros(prod(G.cartDims),1);
                tmp_poro(G.cells.indexMap) = en_poro(:,im);
                writeProperties([strDir '/PORO.cmginc'], tmp_poro, 'POR ALL');
            end
        end
    end
end
