function [G,grd,layers,G_km,grd_km] = build_structure(prj,sim,load_G)
    if nargin < 3; load_G = true; end;
    
    fn_G_mat = fullfile(prj.mat_case_path,'G.mat');
    if load_G && exist(fn_G_mat,'file')
        load(fn_G_mat);
    else
        if strcmp(prj.case_name, '3D')
            layers.top_depth = 1500;
            layers.dz = ones(16,1) * 5;
            layers.nz = length(layers.dz);
            layers.type = zeros(layers.nz,1); %0=seal, 1=inzone, 2=azmi
            layers.type(layers.nz-1:layers.nz) = 1;
            % or 1=perforated

            spacing.nx = 64;
            spacing.ny = 64;
            spacing.dx = ones(spacing.nx,1) * 10;
            spacing.dy = ones(spacing.ny,1) * 10;

            tmp_x = [0;cumsum(spacing.dx)];
            tmp_y = [0;cumsum(spacing.dy)];
            tmp_z = [layers.top_depth;cumsum(layers.dz)+layers.top_depth];

            grdecl = cartesianGrdecl(tmp_x,tmp_y,tmp_z);
            G = mcomputeGeometry(mprocessGRDECL(grdecl));
            G.cells.inv_indexMap = sparse(double(G.cells.indexMap),ones(G.cells.num,1),transpose(1:G.cells.num),prod(G.cartDims),1);
            G.cells.ijk = cell(3,1); [G.cells.ijk{1:3}] = ind2sub(G.cartDims, G.cells.indexMap); G.cells.ijk = [G.cells.ijk{:}];
            writeGRDECL(grdecl,[sim.path '\' prj.name '.grdecl']);
            convert_grdecl_to_cmg([sim.path '\' prj.name '.grdecl'],[sim.path '\' prj.name '.cmginc']);
            clear grdecl

            grd.axis = [min(G.nodes.coords(:,1)) max(G.nodes.coords(:,1)) ...
                        min(G.nodes.coords(:,2)) max(G.nodes.coords(:,2)) ...
                        min(G.nodes.coords(:,3)) max(G.nodes.coords(:,3))];
            G_km = G;
            G_km.nodes.coords = G_km.nodes.coords / 1000;
            G_km = mcomputeGeometry(G_km);
            grd_km = grd;
            grd_km.axis = grd_km.axis / 1000;
            if load_G
                save(fn_G_mat,'G','grd','G_km','grd_km','layers');
            end

            %%{
            tmp_rock.poro = ones(G.cells.num,1) * 0.2;
            tmp_rock.perm = ones(G.cells.num,3) * 1 * milli * darcy;

            figure; hold on
            plotGrid(G,'EdgeAlpha',.1,'EdgeColor','k');daspect([1 1 0.05]); view(25,40); axis tight;
            %for iw = 1:size(ij_inj,1)
            %    tmp_ij = ij_inj(iw,:);
            %    W = verticalWell([], G, tmp_rock, tmp_ij(1), tmp_ij(2), 1:G.cartDims(3), 'Name', 'INJ', 'Radius', 0.001);
            %    plotWell(G, W, 'fontsize', 16, 'color', 'k', 'height', 50);
            %end
            %%}
        else
            layers.top_depth = 1500;
            layers.dz = ones(1,1) * 15;
            layers.nz = length(layers.dz);
            layers.type = [ones(1,1)*1]; %0=seal, 1=inzone, 2=azmi

            spacing.nx = 128;
            spacing.ny = 128;
            spacing.dx = ones(spacing.nx,1) * 10;
            spacing.dy = ones(spacing.ny,1) * 10;

            tmp_x = [0;cumsum(spacing.dx)];
            tmp_y = [0;cumsum(spacing.dy)];
            tmp_z = [layers.top_depth;cumsum(layers.dz)+layers.top_depth];

            grdecl = cartesianGrdecl(tmp_x,tmp_y,tmp_z);
            G = mcomputeGeometry(mprocessGRDECL(grdecl));
            G.cells.inv_indexMap = sparse(double(G.cells.indexMap),ones(G.cells.num,1),transpose(1:G.cells.num),prod(G.cartDims),1);
            G.cells.ijk = cell(3,1); [G.cells.ijk{1:3}] = ind2sub(G.cartDims, G.cells.indexMap); G.cells.ijk = [G.cells.ijk{:}];
            writeGRDECL(grdecl,[sim.path '\' prj.name '.grdecl']);
            convert_grdecl_to_cmg([sim.path '\' prj.name '.grdecl'],[sim.path '\' prj.name '.cmginc']);
            clear grdecl

            grd.axis = [min(G.nodes.coords(:,1)) max(G.nodes.coords(:,1)) ...
                        min(G.nodes.coords(:,2)) max(G.nodes.coords(:,2)) ...
                        min(G.nodes.coords(:,3)) max(G.nodes.coords(:,3))];
            G_km = G;
            G_km.nodes.coords = G_km.nodes.coords / 1000;
            G_km = mcomputeGeometry(G_km);
            grd_km = grd;
            grd_km.axis = grd_km.axis / 1000;
            if load_G
                save(fn_G_mat,'G','grd','G_km','grd_km','layers');
            end

            %%{
            tmp_rock.poro = ones(G.cells.num,1) * 0.2;
            tmp_rock.perm = ones(G.cells.num,3) * 1 * milli * darcy;

            figure; hold on
            plotGrid(G,'EdgeAlpha',.1,'EdgeColor','k');daspect([1 1 0.05]); view(25,40); axis tight;
            %for iw = 1:size(ij_inj,1)
            %    tmp_ij = ij_inj(iw,:);
            %    W = verticalWell([], G, tmp_rock, tmp_ij(1), tmp_ij(2), 1:G.cartDims(3), 'Name', 'INJ', 'Radius', 0.001);
            %    plotWell(G, W, 'fontsize', 16, 'color', 'k', 'height', 50);
            %end
            %%}
        end
    end    
end

