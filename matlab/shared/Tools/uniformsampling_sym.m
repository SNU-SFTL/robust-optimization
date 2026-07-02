function uniformPoints = uniformsampling_sym(nx, ny, all_ij, samplePercent)
    % Calculate the total number of points and the number of sample points
    totalPoints = nx * ny;
    numSamplePoints = round(totalPoints * samplePercent / 100);
    
    % Determine the interval for sampling
    interval = floor(sqrt(totalPoints / numSamplePoints));
    
    % Calculate the center points
    centerX = round(nx / 2);
    centerY = round(ny / 2);
    
    % Initialize the sampled points list
    sampledPoints = [];
    
    % Sample points symmetrically around the center
    for i = 0:interval:centerX
        for j = 0:interval:centerY
            points = [centerX + i, centerY + j;
                      centerX - i, centerY + j;
                      centerX + i, centerY - j;
                      centerX - i, centerY - j];
                  
            % Filter out-of-bound points
            validPoints = points(points(:,1) > 0 & points(:,1) <= nx & points(:,2) > 0 & points(:,2) <= ny, :);
            
            % Append valid points to sampledPoints
            sampledPoints = [sampledPoints; validPoints];
        end
    end
    sampledPoints = unique(sampledPoints,"rows");
    % Filter points that are in all_ij
    uniformPoints = sampledPoints(ismember(sampledPoints, all_ij, 'rows'), :);
end
