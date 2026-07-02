function Surface = fitGaussian(train_ij_RS, train_NPV_RS_scaled)
    gaussianEqn = 'A*exp(-((x-x0)^2/(2*sigma_x^2) + (y-y0)^2/(2*sigma_y^2)))';
    fitObject = fittype(gaussianEqn, 'independent', {'x', 'y'}, 'dependent', 'z');
    x = train_ij_RS(:,1);
    y = train_ij_RS(:,2);
    z = train_NPV_RS_scaled;
    % [A, x0, y0, sigma_x, sigma_y]
    initialGuess = [max(x), mean(x), mean(y), std(x), std(y)];
    fitOpts = fitoptions('Method', 'NonlinearLeastSquares', ...
                         'StartPoint', initialGuess);
    [Surface, ~] = fit([x, y], z,fitObject,fitOpts);
end