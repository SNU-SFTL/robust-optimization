function uniformPoints = uniformsampling(nx, ny, all_ij, samplePercent)
    xRange = 1:nx;
    yRange = 1:ny;
    totalPoints = numel(xRange) * numel(yRange);
    numSamplePoints = round(totalPoints * samplePercent / 100);
    
    uniformPoints = [];
    while size(uniformPoints, 1) < numSamplePoints
        intervalX = round(length(xRange) / sqrt(numSamplePoints));
        intervalY = round(length(yRange) / sqrt(numSamplePoints));
        sampledX = xRange(1:intervalX:end);
        sampledY = yRange(1:intervalY:end);

        [X, Y] = meshgrid(sampledX, sampledY);
        sampledPoints = [X(:), Y(:)];
        newPoints = [];

        for idx = 1:size(sampledPoints, 1)
            point = sampledPoints(idx, :);
            if any(ismember(all_ij, point, 'rows'))
                newPoints = [newPoints; point];
            end
        end
        
        uniformPoints = [uniformPoints; newPoints];
        uniformPoints = unique(uniformPoints, 'rows'); % Ensure unique points
        
        if size(uniformPoints, 1) >= numSamplePoints
            uniformPoints = uniformPoints(1:numSamplePoints, :); % Trim to required size
            break;
        end
    end
end
