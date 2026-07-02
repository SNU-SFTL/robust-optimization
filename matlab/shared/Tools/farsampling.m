function farPoints = farsampling(nx,ny,all_ij, samplePercent)
    xRange = 1:nx;
    yRange = 1:ny;
    totalPoints = numel(xRange) * numel(yRange);
    numSamplePoints = round(totalPoints * samplePercent / 100);
    
    intervalX = round(length(xRange) / sqrt(numSamplePoints));
    intervalY = round(length(yRange) / sqrt(numSamplePoints));
    sampledX = xRange(1+round(intervalX/2):intervalX:end);
    sampledY = yRange(1+round(intervalY/2):intervalY:end);
    
    [X, Y] = meshgrid(sampledX, sampledY);
    sampledPoints = [X(:), Y(:)];
    farPoints = [];
    for idx = 1:size(sampledPoints, 1)
        point = sampledPoints(idx, :);
        if any(ismember(all_ij, point, 'rows'))
            farPoints = [farPoints; point];
        end
    end
end