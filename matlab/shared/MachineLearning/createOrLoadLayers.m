function layers = createOrLoadLayers(mat_path,excel_path)
    if exist([mat_path 'layer_candidates.mat'])
        load([mat_path 'layer_candidates.mat'],"layers")
    else
    n_f = table2array(readtable([excel_path 'n_f.xlsx']));
    n_cand = length(n_f(:,1)); % the number of layer candidates
    layers = cell([n_cand,6]);

    inputlayer = imageInputLayer([nx, ny, paydepth+1],'Name','input');
    BNrelu = [... % abbreviation
        batchNormalizationLayer
        reluLayer];
    end_layer = [...
        BNrelu
        dropoutLayer(0.4)
        fullyConnectedLayer(1)
        batchNormalizationLayer
        regressionLayer];
    
    layerData = zeros([n_cand,4]);
    count = 1;
    for stride = 1:2
        for fltrsz = 2:4
            for ic = 1:n_cand % 각 후보에 대하여 layer 만들기
                tmplyr = inputlayer;
                for id = 1:nnz(n_f(ic,:))
                    tmplyr = [ ...
                            tmplyr
                            convolution2dLayer(fltrsz,n_f(ic,id),'Padding','same','WeightsInitializer','glorot')
                            BNrelu
                            averagePooling2dLayer(fltrsz,'Stride',stride)];
                end
                layers{ic,count} = [ ...
                        tmplyr
                        fullyConnectedLayer(n_f(ic,nnz(n_f(ic,:))))
                        end_layer];
                layerData(count,1) = stride;
                layerData(count,2) = fltrsz;
                layerData(count,3) = max(n_f(ic,:));
                layerData(count,4) = n_f(ic,id);
                count = count+1;       
            end
        end
    end

    layers = reshape(layers,[n_cand*(count-1),1]);
    layers_kim = [ ...
        imageInputLayer([nx, ny, 9],'Name','input')
        convolution2dLayer(3,32,'Padding','same','WeightsInitializer','glorot')
        BNrelu
        averagePooling2dLayer(3,'Stride',2)
        convolution2dLayer(3,64,'Padding','same','WeightsInitializer','glorot')
        BNrelu
        averagePooling2dLayer(2,'Stride',2)
        convolution2dLayer(3,64,'Padding','same','WeightsInitializer','glorot')
        BNrelu
        averagePooling2dLayer(2,'Stride',2)
        convolution2dLayer(3,128,'Padding','same','WeightsInitializer','glorot')
        BNrelu
        averagePooling2dLayer(2,'Stride',2)
        convolution2dLayer(3,128,'Padding','same','WeightsInitializer','glorot')
        BNrelu
        averagePooling2dLayer(2,'Stride',2)
        fullyConnectedLayer(128)
        end_layer];
    
    layers{1} = layers_kim;
end