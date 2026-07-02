function lorenz_constant = lorenz(data)
    % 데이터 정렬 및 누적 분포 계산
    data = sort(data);
    cumulative_data = cumsum(data);
    cumulative_data = cumulative_data / cumulative_data(end);  % Normalize to 1

    % 누적 빈도 계산
    cumulative_freq = (1:length(data)) / length(data);

    % 로렌츠 상수 계산 (지니 계수의 절반)
    lorenz_area = trapz(cumulative_freq, cumulative_data);
    lorenz_constant = 0.5 - lorenz_area;

    % 로렌츠 곡선 시각화
    figure;
    plot([0, 1], [0, 1], 'k--', 'DisplayName', 'Perfect Equality');  % 대각선 (균일 분포)
    hold on;
    plot(cumulative_freq, cumulative_data, 'LineWidth', 2, 'DisplayName', 'Lorenz Curve');
    fill([cumulative_freq, 1], [cumulative_data, 1], 'r', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Area Difference');
    xlabel('Cumulative Frequency');
    ylabel('Cumulative Value');
    legend('show');
    title('Lorenz Curve');
    hold off;

    fprintf('Lorenz Constant: %.4f\n', lorenz_constant);
end