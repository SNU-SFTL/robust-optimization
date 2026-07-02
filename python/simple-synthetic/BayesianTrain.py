import warnings
warnings.filterwarnings("ignore")

import numpy as np
import torch
import os
from torch.utils.data import DataLoader
from torch.utils.tensorboard import SummaryWriter
from torch.nn import MSELoss
from tqdm import tqdm

from CNNModel import CNNModelPlus
from Utils import load_from_pickle, uniformsample, convert_to_1d_indices, scatter_indices_on_grid
from DatasetMaker import FuseScalarDataset

from bayes_opt import BayesianOptimization


# Device Setting
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("device: ", device)

def train(exp_name, model_name, hparams, loss_global):
    # Initialize Tensorboard
    writer = SummaryWriter(f'runs/{exp_name}/{model_name}')

    # Check write directory exists
    if not os.path.exists(f'./models/{exp_name}'):
        os.makedirs(f'./models/{exp_name}')

    # Build Model
    learning_rate = hparams['learning_rate']
    n_epochs = hparams['n_epochs']
    batch_size = hparams['batch_size']
    patience = hparams['patience']
    early_stop_epoch = hparams['early_stop_epoch']
    pool_size = hparams['pool_size']
    pool_stride = hparams['pool_stride']
    filter_size = hparams['filter_size']

    model = CNNModelPlus(filter_size=filter_size, pool_size=pool_size, pool_stride=pool_stride, additional_vars=2).to(device)
    criterion = MSELoss()
    optimizer = torch.optim.Adam(model.parameters(), lr=learning_rate)

    # Load Dataset
    loc = load_from_pickle('Dataset/loc_case0.pkl')
    tof = load_from_pickle('Dataset/tof_boxcox_case0.pkl')
    npv = load_from_pickle('Dataset/npv_case0.pkl')

    tofi = load_from_pickle('Dataset/tofi_boxcox_case0.pkl')
    pdist = load_from_pickle('Dataset/pdist_case0.pkl')

    '''
    plt.imshow(loc[0, 0], cmap='jet', vmin=0, vmax=1)
    plt.colorbar()
    plt.show()

    plt.imshow(tof[0, 0], cmap='jet', vmin=0, vmax=1)
    plt.colorbar()
    plt.show()

    npv_map = npv.reshape(61, 61)
    plt.imshow(npv_map, cmap='jet', vmin=0, vmax=1)
    plt.colorbar()
    plt.show()'''

    # Pick 2% sample points
    nx, ny = 61, 61
    sample_percent = 2
    all_ij = np.array([[i, j] for i in range(1, nx + 1) for j in range(1, ny + 1)])
    uniform_points = uniformsample(nx, ny, all_ij, sample_percent)
    # print(f'sampled percentage: {len(uniform_points) / (nx * ny) * 100}%')
    uniform_1d = convert_to_1d_indices(uniform_points, nx, ny)

    train_set = FuseScalarDataset([loc[uniform_1d], tof[uniform_1d]],
                            [tofi[uniform_1d], pdist[uniform_1d]],
                            npv[uniform_1d])

    num_samples = 10
    seed = 42
    np.random.seed(seed)
    sample_points = np.random.choice(len(loc), num_samples, replace=False)
    val_set = FuseScalarDataset([loc[sample_points], tof[sample_points]],
                                [tofi[sample_points], pdist[sample_points]],
                                npv[sample_points])

    # For visualization
    # scatter_indices_on_grid(uniform_1d, sample_points, nx, ny)

    # Load Dataset into DataLoader
    train_loader = DataLoader(train_set, batch_size=batch_size, shuffle=True)
    val_loader = DataLoader(val_set, batch_size=1, shuffle=False)

    # Train
    best_validation_loss = np.inf
    epochs_no_improve = 0
    # TQDM settings has to be changed when using jupyter notebook
    for epoch in tqdm(range(n_epochs), desc='Epoch'):
        model.train()
        total_train_loss = 0
        for batch_idx, (X, X2, y) in enumerate(train_loader):
            X, X2, y = X.to(device), X2.to(device), y.to(device)

            # Forward Pass
            y_pred = model(X, X2)

            # Calculate Loss
            loss = criterion(y_pred, y)

            # Backward Pass
            optimizer.zero_grad()
            loss.backward()
            optimizer.step()

            # Update Loss
            total_train_loss += loss.item()

        # Calculate Average Loss
        avg_train_loss = total_train_loss / len(train_loader)
        writer.add_scalar('Training Loss', avg_train_loss, epoch)

        # Validation using IoU score
        model.eval()
        total_validation_loss = 0
        with torch.no_grad():
            for batch_idx, (X, X2, y) in enumerate(val_loader):
                X, X2, y = X.to(device), X2.to(device), y.to(device)

                # Forward Pass
                y_pred = model(X, X2)

                loss = criterion(y_pred, y)
                total_validation_loss += loss.item()

        avg_validation_loss = total_validation_loss / len(val_loader)
        writer.add_scalar('Validation Loss', avg_validation_loss, epoch)

        # Early Stopping kicks in after 20 epochs
        if avg_validation_loss < best_validation_loss:
            best_validation_loss = avg_validation_loss
            epochs_no_improve = 0
            if best_validation_loss < loss_global:
                torch.save(model, f'./models/{exp_name}/{model_name}')
        else:
            epochs_no_improve += 1

        if epoch > early_stop_epoch and epochs_no_improve == patience:
            print(f'Early stopping at epoch {epoch-epochs_no_improve}')
            print(f'Best Validation Loss: {best_validation_loss}')
            break

    # For hyperparameter tuning in tensorboard
    writer.add_hparams({'lr': learning_rate, 'batch_size': batch_size, 'filter_size': filter_size, 'pool_size': pool_size}, {'loss': best_validation_loss})

    # print('Train Complete')
    print(f'Best Validation Loss: {best_validation_loss}')

    return best_validation_loss


if __name__ == '__main__':
    exp_name = 'Bayesian'
    param_bounds = {'lr': (0.1, 0.001),
    batch_list = [64, 128, 256]
    filter_size_list = [2, 3, 4, 5, 6]
    pool_size_list = [2, 3, 4]
    pool_stride_list = [1,]

    loss_global = np.inf
    best_hparams = {
        'learning_rate': None,
        'batch_size': None,
        'filter_size': None,
        'pool_size': None,
        'pool_stride': None,
    }

    for lr in lr_list:
        for batch_size in batch_list:
            for filter_size in filter_size_list:
                for pool_size in pool_size_list:
                    for pool_stride in pool_stride_list:
                        hparams = {
                            'learning_rate': lr,  # Learning Rate
                            'n_epochs': 10000,  # Number of Epochs
                            'batch_size': batch_size,  # Batch Size
                            'patience': 250,  # Early stopping patience, make to INF to disable early stopping
                            'early_stop_epoch': 1000, # Early stopping starts after this epoch
                            'filter_size': filter_size,  # Filter Size
                            'pool_size': pool_size,  # Pool Size
                            'pool_stride': pool_stride  # Pool Stride
                        }
                        print(f'\nTraining with {hparams}')
                        try:
                            loss = train(exp_name, 'CNN_Best', hparams, loss_global)
                            if loss < loss_global:
                                loss_global = loss
                                best_hparams['learning_rate'] = lr
                                best_hparams['batch_size'] = batch_size
                                best_hparams['filter_size'] = filter_size
                                best_hparams['pool_size'] = pool_size
                                best_hparams['pool_stride'] = pool_stride
                        except:
                            print(f'Exception Occurred with {hparams}')

    print('\n\nSearch Complete')
    print('Best Validation Loss: ', loss_global)
    print('Best Hyperparameters: ', best_hparams)


    # USE tensorboard --logdir=runs to see the specified results






