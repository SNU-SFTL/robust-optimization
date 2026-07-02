function lhsPoints = randomsampling_lhs(seed, all_ij, exclude_ij, numSamples)
    % Set the random seed for reproducibility
    rng(seed);
    
    % Exclude invalid points
    if exclude_ij
        isInvalid = ismember(all_ij, exclude_ij, 'rows');
        validPts = all_ij(~isInvalid, :);
    else
        validPts = all_ij;
    end
    
    % Generate Latin Hypercube Samples
    lhsIndices = lhsdesign(numSamples, 2, 'iterations', 100);
    
    % Scale samples to the range of valid points
    lhsX = round(lhsIndices(:, 1) * (max(validPts(:, 1)) - 1) + 1);
    lhsY = round(lhsIndices(:, 2) * (max(validPts(:, 2)) - 1) + 1);
    
    % Combine the samples into a single matrix
    lhsPoints = [lhsX, lhsY];
    
    % Filter valid points
    lhsPoints = unique(lhsPoints, 'rows');
    lhsPoints = lhsPoints(ismember(lhsPoints, validPts, 'rows'), :);
    
    % If the number of unique points is less than the required sample size, 
    % randomly sample additional points from valid points
    while size(lhsPoints, 1) < numSamples
        % Number of additional samples needed
        additionalSamplesNeeded = numSamples - size(lhsPoints, 1);
        
        % Generate random additional samples
        additionalIndices = lhsdesign(additionalSamplesNeeded, 2, 'iterations', 100);
        additionalX = round(additionalIndices(:, 1) * (max(validPts(:, 1)) - 1) + 1);
        additionalY = round(additionalIndices(:, 2) * (max(validPts(:, 2)) - 1) + 1);
        additionalPts = [additionalX, additionalY];
        
        % Ensure additional points are valid and unique
        additionalPts = unique(additionalPts, 'rows');
        additionalPts = additionalPts(ismember(additionalPts, validPts, 'rows'), :);
        
        % Combine with existing points
        lhsPoints = unique([lhsPoints; additionalPts], 'rows');
    end
    
    % Limit the points to the desired sample size
    lhsPoints = lhsPoints(1:numSamples, :);
end