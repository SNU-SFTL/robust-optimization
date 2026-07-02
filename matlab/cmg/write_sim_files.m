function [] = write_sim_files(sim,en_ids,n_pb,en_perm,en_poro,G)
    if nargin < 4
        en_perm = []; en_poro = [];
    end
    if nargin < 6
        G = [];
    end
    for ip = 0:n_pb
        for im = en_ids
            if ip == 0
                strDir = [sim.en_path '/En' num2str(im)];
            else
                strDir = [sim.en_path '/En' num2str(im) '_' num2str(ip)];
            end
            if ~isdir(strDir); mkdir(strDir); end
            copyfile(sim.in, [strDir '/']);
            if ~isempty(en_perm)
                if isempty(G)
                    tmp_perm = en_perm(:,im);
                else
                    tmp_perm = zeros(prod(G.cartDims),1);
                    tmp_perm(G.cells.indexMap) = en_perm(:,im);
                end

                switch lower(sim.name)
                    case 'cmg'
                        writeProperties([strDir '/PERM.inc'], tmp_perm, 'PERMI ALL');
                    case 'ecl'
                        writeProperties([strDir '/PERM.inc'], tmp_perm, 'PERMX', sim.name);
                end
            end
            if ~isempty(en_perm)
                if isempty(G)
                    tmp_poro = en_poro(:,im);
                else
                    tmp_poro = zeros(prod(G.cartDims),1);
                    tmp_poro(G.cells.indexMap) = en_poro(:,im);
                end

                switch lower(sim.name)
                    case 'cmg'
                        writeProperties([strDir '/PORO.inc'], tmp_poro, 'POR ALL');
                    case 'ecl'
                        writeProperties([strDir '/PORO.inc'], tmp_poro, 'PORO', sim.name);
                end
            end
        end
    end
end
