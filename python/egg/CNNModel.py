import torch
import torch.nn as nn
import math


def calculate_output_size(input_size, pool_size, pool_stride, num_layers):
    output_size = input_size
    for _ in range(num_layers):
        output_size = math.floor((output_size - pool_size) / pool_stride) + 1
    return output_size


class CNNModelPlus(nn.Module):
    def __init__(self, in_channels=8, filter_size=6, pool_size=4, pool_stride=1, additional_vars=2, seed=42, debug=False):
        super(CNNModelPlus, self).__init__()
        torch.manual_seed(seed)
        self.debug = debug

        self.conv_layers = nn.Sequential(
            nn.Conv2d(in_channels, 16, filter_size, padding='same'),  # (N, 16, 60, 60)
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

        output_size = calculate_output_size(60, pool_size, pool_stride, 7)
        # print(output_size)

        self.fc_layers = nn.Sequential(
            nn.Flatten(),
            nn.Linear(128 * output_size * output_size+additional_vars, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(128, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(128, 1)
        )

    def forward(self, x, additional_vars):
        x = self.conv_layers(x)
        x = torch.flatten(x, 1)
        x = torch.cat((x, additional_vars), 1)
        x = self.fc_layers(x)
        return torch.sigmoid(x)


class CNN_3d(nn.Module):
    def __init__(self, additional_vars=2, seed=42):
        super(CNN_3d, self).__init__()
        torch.manual_seed(seed)

        # 3D Convolutional Layers
        self.conv_layers = nn.Sequential(
            # First Conv Layer: Downsample to (7, 30, 30) using kernel=(1, 3, 3)
            nn.Conv3d(1, 16, kernel_size=(1, 3, 3), stride=(1, 2, 2), padding=(0, 1, 1)),
            nn.BatchNorm3d(16),
            nn.ReLU(),

            # Feature Extraction Layer (stride=1)
            nn.Conv3d(16, 32, kernel_size=(3, 3, 3), stride=(1, 1, 1), padding=1),
            nn.BatchNorm3d(32),
            nn.ReLU(),

            # Second Conv Layer: Downsample
            nn.Conv3d(32, 32, kernel_size=(3, 3, 3), stride=(2, 2, 2), padding=1),
            nn.BatchNorm3d(32),
            nn.ReLU(),

            # Feature Extraction Layer (stride=1)
            nn.Conv3d(32, 64, kernel_size=(3, 3, 3), stride=(1, 1, 1), padding=1),
            nn.BatchNorm3d(64),
            nn.ReLU(),

            # Third Conv Layer: Downsample
            nn.Conv3d(64, 64, kernel_size=(3, 3, 3), stride=(2, 2, 2), padding=1),
            nn.BatchNorm3d(64),
            nn.ReLU(),

            # Feature Extraction Layer (stride=1)
            nn.Conv3d(64, 128, kernel_size=(3, 3, 3), stride=(1, 1, 1), padding=1),
            nn.BatchNorm3d(128),
            nn.ReLU(),

            # Fourth Conv Layer: Downsample
            nn.Conv3d(128, 128, kernel_size=(3, 3, 3), stride=(2, 2, 2), padding=1),
            nn.BatchNorm3d(128),
            nn.ReLU()
        )

        # Fully Connected Layers
        self.flatten_dim = 128 * 1 * 4 * 4  # downsampled feature map size
        self.fc_layers = nn.Sequential(
            nn.Linear(self.flatten_dim + additional_vars, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(128, 64),
            nn.BatchNorm1d(64),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(64, 1)
        )

    def forward(self, x, scalars):
        # Add channel dimension: (B, 7, 60, 60) -> (B, 1, 7, 60, 60)
        x = x.unsqueeze(1)

        # 3D Convolutional Layers
        x = self.conv_layers(x)  # Output shape: (B, 128, 2, 4, 4)

        # Flatten the convolutional output
        x = x.view(x.size(0), -1)  # Flatten -> (B, flatten_dim)

        # Concatenate scalars
        x = torch.cat((x, scalars), dim=1)  # Concatenate -> (B, flatten_dim + additional_vars)

        # Fully Connected Layers
        x = self.fc_layers(x)

        return torch.sigmoid(x)

class Simple3DCNN(nn.Module):
    def __init__(self, additional_vars=2, seed=42):
        super(Simple3DCNN, self).__init__()
        torch.manual_seed(seed)
        self.conv_layers = nn.Sequential(
            nn.Conv3d(1, 16, kernel_size=3, stride=1, padding=1),  # (B, 1, D, H, W) -> (B, 16, D, H, W)
            nn.BatchNorm3d(16),
            nn.ReLU(),
            nn.MaxPool3d(kernel_size=2, stride=2,padding=0,ceil_mode=True),                 # (B, 16, D, H, W) -> (B, 16, D/2, H/2, W/2)

            nn.Conv3d(16, 32, kernel_size=3, stride=1, padding=1), # (B, 16, ...) -> (B, 32, ...)
            nn.BatchNorm3d(32),
            nn.ReLU(),
            nn.MaxPool3d(kernel_size=2, stride=2,padding=0,ceil_mode=True),                  # (B, 32, ...) -> (B, 32, ...)

            nn.Conv3d(32, 64, kernel_size=3, stride=1, padding=1),  # (B, 32, ...) -> (B, 64, ...)
            nn.BatchNorm3d(64),
            nn.ReLU(),
            nn.MaxPool3d(kernel_size=2, stride=2,padding=0,ceil_mode=True), # (B, 64, ...) -> (B, 64, ...)

            nn.Conv3d(64, 128, kernel_size=3, stride=1, padding=1),  # (B, 64, ...) -> (B, 128, ...)
            nn.BatchNorm3d(128),
            nn.ReLU(),
            nn.MaxPool3d(kernel_size=2, stride=2, padding=0, ceil_mode=True)  # (B, 128, ...) -> (B, 128, ...)
        )

        self.flatten_dim = 128 * 1 * 4 * 4  # downsampled feature map size
        self.fc_layers = nn.Sequential(
            nn.Linear(self.flatten_dim + additional_vars, 128),
            nn.BatchNorm1d(128),
            nn.ReLU(),
            nn.Dropout(0.4),

            # nn.Linear(128, 128),
            # nn.BatchNorm1d(128),
            # nn.ReLU(),
            # nn.Dropout(0.4),

            nn.Linear(128, 1)
        )

    def forward(self, x, scalars):
        # Add channel dimension: (B, 7, 60, 60) -> (B, 1, 7, 60, 60)
        x = x.unsqueeze(1)
        # 3D Convolutional Layers
        x = self.conv_layers(x)  # Output shape: (B, 128, 2, 4, 4)
        # Flatten the convolutional output
        x = x.view(x.size(0), -1)  # Flatten -> (B, flatten_dim)
        # Concatenate scalars
        x = torch.cat((x, scalars), dim=1)  # Concatenate -> (B, flatten_dim + additional_vars)
        # Fully Connected Layers
        x = self.fc_layers(x)
        return torch.sigmoid(x)

    
if __name__ == "__main__":
    # Initialize the model
    model = Simple3DCNN(additional_vars=2)

    # Example Input
    batch_size = 8
    input_tensor = torch.randn(batch_size, 7, 60, 60)  # (B, 7, 60, 60)
    scalar_tensor = torch.randn(batch_size, 2)  # (B, additional_vars)

    # Forward Pass
    output = model(input_tensor, scalar_tensor)
    print(output.shape)  # Output: (B, 1)
