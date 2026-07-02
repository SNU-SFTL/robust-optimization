function Objective = CNNObjFcn(seed,optimVars, train_map, val_map, test_map, train_NPV, val_NPV, test_NPV)

    filterSize = optimVars.filterSize;
    poolSize = optimVars.poolSize;
    learningRateExp = optimVars.learningRateExp;
    gpurng(seed);rng(seed);
    [~, ~, R2] = buildAndTrainCNN(seed,filterSize, poolSize, 10^learningRateExp, train_map, val_map, test_map, train_NPV, val_NPV, test_NPV);
    Objective = -R2;
end



