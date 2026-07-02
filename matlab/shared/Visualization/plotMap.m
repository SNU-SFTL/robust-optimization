function plotMap(G,property,font_size,font_name,file_path)
    
    if mean(property,"all")>1e5
        property = property / 1e6;
    end
    if size(property,1) == prod(G.cartDims)
        Map = property(G.cells.indexMap-110*70);
    else
        Map = zeros([G.cells.num, 1]);
        for idx = 1:size(property, 1)
            Map(idx) = property(idx);
        end
    end
    figure;
    plotCellData(G,Map,'EdgeAlpha',.1,'EdgeColor','k')
    grid off; box off; axis equal; axis off; axis tight;
    colorbar('FontSize',font_size,'location','westoutside','FontName',font_name,"AxisLocation","in");
    daspect([1 1 0.25])
    if file_path
        exportgraphics(gcf,[file_path, '.jpg'],"Resolution",300)
    end
end