function randomPoints = randomsampling(seed, all_ij, exclude_ij, samplePercent)
    rng(seed)
    totalPoints = size(all_ij, 1);
    numSamplePoints = round(totalPoints * samplePercent / 100);

    isInValidPoints = ismember(all_ij, exclude_ij, 'rows');
    remainingPoints = all_ij(~isInValidPoints, :);

    selectedIndices = randperm(size(remainingPoints, 1), numSamplePoints);
    randomPoints = remainingPoints(selectedIndices, :);  
end