function plot_scatter(true, pred, mM, titlestr,font_size,R2)
    if mM
        m = mM(1);
        M = mM(2);
    else
        m = min([true;pred],[],"all");
        M = max([true;pred],[],"all");
    end

    % figure;
    scatter(true,pred,'LineWidth',2)
    hold on
    plot(m:0.001:M,m:0.001:M,'Color','r','LineStyle',"-","LineWidth",1)
    hold off
    xlim([m, M]); ylim([m, M])
    if R2
        if R2 > 0.99
            R2 = 0.99;
        end
        % 현재 축 범위
        xL = xlim;
        yL = ylim;
        
        % offset (축 범위의 5%)
        dx = 0.1 * range(xL);
        dy = 0.1 * range(yL);
        
        % 문자열
        str = sprintf('R^{2} = %.2f', R2);
        
        % 좌측 상단 + 살짝 띄우기
        text(xL(1) + dx, yL(2) - dy, str, ...
            'FontSize', font_size, ...
            'FontName', 'Times New Roman', ...
            'VerticalAlignment', 'top', ...
            'HorizontalAlignment', 'left');
        % dim = [0.3 0.6 0.4 0.4];  % right lower corner: 0.46 0.3 0.3 0.3, left top corner: 0.34 0.64 0.3 0.3
        % str = sprintf('R^{2} = %.2f',R2);
        % annotation('textbox',dim,'String',str,'LineStyle','none','FontSize',font_size);
    end
    xlabel('True NPV');
    ylabel('Predicted NPV');
    title(titlestr);
    set(gca,"fontsize",font_size);
    axis equal; box on; grid on; axis tight
end