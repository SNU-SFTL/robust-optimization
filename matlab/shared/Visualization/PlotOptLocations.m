function h = PlotOptLocations(predactvNPV,NPVrank,all_prod_ij)
    [~, s_predactvidx] = sort(predactvNPV,1,"descend");
    topidx = s_predactvidx(1:NPVrank);
    h = figure;
    plot(all_prod_ij(topidx,2),all_prod_ij(topidx,1),'r*');
    box on, grid on;
    axis equal
    ylim([0 110]);
    xlim([0 70]);  
end