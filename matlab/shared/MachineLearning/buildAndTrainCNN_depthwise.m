function [net, pred, R2, ME] = buildAndTrainCNN_depthwise(filterSize, stride, poolSize, minibatchSize, train_map, val_map, test_map, train_NPV, val_NPV, test_NPV)
    
    try

        BNrelu = [... % abbreviation
                batchNormalizationLayer
                reluLayer];
        end_layer = [...
                BNrelu
                dropoutLayer(0.4)
                fullyConnectedLayer(1)
                batchNormalizationLayer
                regressionLayer];
        layers = [
            imageInputLayer(size(train_map(:,:,:,1)), 'Normalization', 'zerocenter') 
            
            groupedConvolution2dLayer(filterSize, 16, 2, 'Padding', 'same', 'WeightsInitializer', 'glorot') % 2개의 그룹
            BNrelu
            averagePooling2dLayer(poolSize, 'Stride', stride)
        
            groupedConvolution2dLayer(filterSize, 32, 4, 'Padding', 'same', 'WeightsInitializer', 'glorot') % 4개의 그룹
            BNrelu
            averagePooling2dLayer(poolSize, 'Stride', stride)
        
            groupedConvolution2dLayer(filterSize, 64, 8, 'Padding', 'same', 'WeightsInitializer', 'glorot') % 8개의 그룹
            BNrelu
            averagePooling2dLayer(poolSize, 'Stride', stride)
        
            groupedConvolution2dLayer(filterSize, 128, 16, 'Padding', 'same', 'WeightsInitializer', 'glorot') % 16개의 그룹
            BNrelu
            averagePooling2dLayer(poolSize, 'Stride', stride)         

            fullyConnectedLayer(128)
            end_layer];
        % 
        % options = trainingOptions('sgdm', ...
        %     'MaxEpochs', 100, ... 
        %     'MiniBatchSize', minibatchSize, ... 
        %     'InitialLearnRate', 0.01, ... 
        %     'ValidationData', {val_map, val_NPV}, ...
        %     'Verbose', false, ...
        %     'Plots', 'training-progress');

        options = trainingOptions('adam', ...
            'MiniBatchSize',minibatchSize, ...
            'MaxEpochs',100, ...
            'InitialLearnRate',0.01, ...
            'ValidationData',{val_map,val_NPV}, ...% 'ValidationFrequency', floor(size(train_NPV,1)/minibatchSize), ...
            'Verbose',false, ...
            'LearnRateSchedule','piecewise', ...
            'LearnRateDropFactor',0.1, ...
            'LearnRateDropPeriod',20);
    
        net = trainNetwork(train_map, train_NPV, layers, options);
        pred = predict(net, test_map);
        R2 = get_R2(test_NPV, pred);
    
    catch ME
        
        disp(['Error occurred: ', ME.message]);
        net = []; % Return an empty network
        R2 = -1; % Assign a high loss to indicate poor performance
        pred = [];
    end

end