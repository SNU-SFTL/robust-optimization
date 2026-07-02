function pred = predAndPlotResponseSurface(train_ij_RS, test_ij, train_NPV_RS, test_NPV, Surface, FitMethod,FitMethodOption, meanNPV, stdNPV, plot)
    [xGrid, yGrid] = meshgrid(linspace(min(train_ij_RS(:,1)), max(train_ij_RS(:,1)), 100), ...
                              linspace(min(train_ij_RS(:,2)), max(train_ij_RS(:,2)), 100));

    if FitMethod == "Gaussian"
        zGrid = feval(Surface, xGrid, yGrid);
    else
        zGrid = Surface(xGrid, yGrid);
    end
    zGrid = arrayfun(@(x) backtrans_NPV(x, meanNPV, stdNPV), zGrid);
    pred = backtrans_NPV(Surface(test_ij(:,1), test_ij(:,2)),meanNPV, stdNPV);
    if plot
        % figure;
        mesh(xGrid, yGrid, zGrid);
        hold on;
        plot3(train_ij_RS(:,1), train_ij_RS(:,2), train_NPV_RS, 'bo', 'MarkerFaceColor', 'b'); % Blue circles
    
        
        plot3(test_ij(:,1), test_ij(:,2), pred, 'ro', 'MarkerFaceColor', 'r'); % Red circles
        plot3(test_ij(:,1), test_ij(:,2), test_NPV, 'ro', 'MarkerFaceColor', 'green'); % Red circles
    
        xlabel('i');
        ylabel('j');
        zlabel('NPV');
        title(['Response Surface using ', FitMethod, ' - ', FitMethodOption]);
        legend('Surface', 'Actual (Training Data)', 'Predicted (Test Data)');
    
    %             saveas(gcf, sprintf("%s\\Scaled_lhs_mdl%d_response_surface_%s-%s.png", obj.ImgPath, obj.mdl_id, FitMethod, FitMethodOption));
    
        hold off;
    end
end

% 다시 봐야함ㄴ