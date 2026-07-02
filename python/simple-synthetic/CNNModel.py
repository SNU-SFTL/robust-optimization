import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader, TensorDataset
from sklearn.metrics import r2_score
import numpy as np
import math

def calculate_output_size(input_size, pool_size, pool_stride, num_layers):
    output_size = input_size
    for _ in range(num_layers):
        output_size = math.floor((output_size - pool_size) / pool_stride) + 1
    return output_size


class CNNModel(nn.Module):
    def __init__(self, in_channels=2, filter_size=6, pool_size=4, seed=42):
        super(CNNModel, self).__init__()
        torch.manual_seed(seed)

        self.conv_layers = nn.Sequential(
            nn.Conv2d(in_channels, 16, filter_size, padding='same'),  # (N, 16, 61, 61)
            nn.BatchNorm2d(16),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 16, 58, 58)

            nn.Conv2d(16, 32, filter_size, padding='same'),  # (N, 32, 58, 58)
            nn.BatchNorm2d(32),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 32, 55, 55)

            nn.Conv2d(32, 32, filter_size, padding='same'),  # (N, 32, 55, 55)
            nn.BatchNorm2d(32),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 32, 52, 52)

            nn.Conv2d(32, 64, filter_size, padding='same'),  # (N, 64, 52, 52)
            nn.BatchNorm2d(64),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 64, 49, 49)

            nn.Conv2d(64, 64, filter_size, padding='same'),  # (N, 64, 49, 49)
            nn.BatchNorm2d(64),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 64, 46, 46)

            nn.Conv2d(64, 128, filter_size, padding='same'),  # (N, 128, 46, 46)
            nn.BatchNorm2d(128),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 128, 43, 43)

            nn.Conv2d(128, 128, filter_size, padding='same'),  # (N, 128, 43, 43)
            nn.BatchNorm2d(128),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=1),  # (N, 128, 40, 40)
        )

        self.fc_layers = nn.Sequential(
            nn.Flatten(),
            nn.Linear(128*40*40, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(128, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(128, 1)
        )

    def forward(self, x):
        x = self.conv_layers(x)
        x = self.fc_layers(x)
        return torch.sigmoid(x)



class CNNModelPlus(nn.Module):
    def __init__(self, in_channels=2, filter_size=6, pool_size=4, pool_stride=1, additional_vars=2, seed=42, debug=False):
        super(CNNModelPlus, self).__init__()
        torch.manual_seed(seed)
        self.debug = debug

        self.conv_layers = nn.Sequential(
            nn.Conv2d(in_channels, 16, filter_size, padding='same'),  # (N, 16, 61, 61)
            nn.BatchNorm2d(16),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 16, 58, 58)

            nn.Conv2d(16, 32, filter_size, padding='same'),  # (N, 32, 58, 58)
            nn.BatchNorm2d(32),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 32, 55, 55)

            nn.Conv2d(32, 32, filter_size, padding='same'),  # (N, 32, 55, 55)
            nn.BatchNorm2d(32),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 32, 52, 52)

            nn.Conv2d(32, 64, filter_size, padding='same'),  # (N, 64, 52, 52)
            nn.BatchNorm2d(64),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 64, 49, 49)

            nn.Conv2d(64, 64, filter_size, padding='same'),  # (N, 64, 49, 49)
            nn.BatchNorm2d(64),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 64, 46, 46)

            nn.Conv2d(64, 128, filter_size, padding='same'),  # (N, 128, 46, 46)
            nn.BatchNorm2d(128),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 128, 43, 43)

            nn.Conv2d(128, 128, filter_size, padding='same'),  # (N, 128, 43, 43)
            nn.BatchNorm2d(128),
            nn.ReLU(),
            nn.MaxPool2d(pool_size, stride=pool_stride),  # (N, 128, 40, 40)
        )

        output_size = calculate_output_size(61, pool_size, pool_stride, 7)
        # print(output_size)

        self.fc_layers = nn.Sequential(
            nn.Flatten(),
            nn.Linear(128 * output_size * output_size+additional_vars, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),
            # nn.Linear(128, 128),
            # nn.BatchNorm1d(128),
            # nn.ReLU(),
            # nn.Dropout(0.4),
            nn.Linear(128, 1)
        )

    def forward(self, x, additional_vars):
        # print('CNNModelPlus')
        for layer in self.conv_layers:
            x = layer(x)
            # if self.debug and isinstance(layer, nn.MaxPool2d):
            #     print(f'After {layer}: {x.shape}')

        x = torch.flatten(x, 1)
        x = torch.cat((x, additional_vars), 1)
        x = self.fc_layers(x)
        return torch.sigmoid(x)


if __name__ == "__main__":
    # Create a random dataset
    X = torch.rand(100, 2, 61, 61)
    X2 = torch.rand(100, 2)

    print(f'Input Tensor Shape: {X.shape}')

    '''
    ### Convolution Layer에서는 padding='same'을 사용하여 feature map 크기가 바뀌지 않고
    pooling 관련 변수(pool_size, pool_stride)를 조정하여 feature map 크기를 바꿀 수 있습니다. 
    
    ### Model Instance를 생성할 때 debug option을 true로 설정하여 각 pooling layer 이후 
    feature map size 변화를 Monitoring 할 수 있습니다.
    
    ### pool_size, stride를 너무 크게 설정할 경우 뒷단에 있는 layer에서 featuremap size가
    음수가 되어 에러 발생할 수 있습니다.
    '''

    model = CNNModelPlus(pool_size=4, pool_stride=1, additional_vars=2, debug=True)

    y = model(X, X2)
    print(f'Output Tensor Shape: {y.shape}')
