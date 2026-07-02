import numpy as np
import torch
import os
from torch.utils.data import DataLoader
from torch.utils.tensorboard import SummaryWriter
from torch.nn import MSELoss
from tqdm import tqdm
import scipy.io
import time
import sys
from scipy.stats import boxcox
import matplotlib.pyplot as plt


from CNNModel import CNNModel, CNNModelPlus
import Utils
from Utils import load_from_pickle, convert_to_1d_indices, scatter_indices_on_grid, normalize
from DatasetMaker import FuseScalarDataset

# Device Setting
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("device: ", device)

def train(idx, exp_name, model_name, hparams, addvars, train_1d, val_1d):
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

    model = CNNModelPlus(additional_vars=addvars).to(device)
    criterion = MSELoss()
    optimizer = torch.optim.Adam(model.parameters(), lr=learning_rate)

    # Load Dataset
    loc = load_from_pickle(f'Dataset/loc_case0.pkl')
    #tof = load_from_pickle(f'Dataset/tof_boxcox_case{idx}.pkl')
    tof = load_from_pickle(f'Dataset/tof_noboxcox_case{idx}.pkl')
    npv = load_from_pickle(f'Dataset/npv_case{idx}_v3.pkl')

    #tofi = load_from_pickle(f'Dataset/tofi_boxcox_case{idx}.pkl')
    tofi = load_from_pickle(f'Dataset/tofi_boxcox_case{idx}.pkl').reshape([-1,1])
    pdist = load_from_pickle(f'Dataset/pdist_case0.pkl')
    logperm = load_from_pickle(f'Dataset/logperm_case{idx}.pkl')

    # Pick 2% sample points
    nx, ny = 61, 61

    train_set = FuseScalarDataset([tof[train_1d], loc[train_1d]],
                                  [logperm[train_1d], tofi[train_1d], pdist[train_1d]],
                                  npv[train_1d])

    val_set = FuseScalarDataset([tof[val_1d], loc[val_1d]],
                                [logperm[val_1d], tofi[val_1d], pdist[val_1d]],
                                npv[val_1d])

    # For visualization
    # scatter_indices_on_grid(uniform_1d, sample_points, nx, ny)

    # Load Dataset into DataLoader
    train_loader = DataLoader(train_set, batch_size=batch_size, shuffle=True)
    val_loader = DataLoader(val_set, batch_size=1, shuffle=False)

    # Train
    start_time = time.time()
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

            torch.save(model, f'./models/{exp_name}/{model_name}')
        else:
            epochs_no_improve += 1

        if epoch > early_stop_epoch and epochs_no_improve == patience:
            print(f'Early stopping at epoch {epoch-epochs_no_improve}')
            print(f'Best Validation Loss: {best_validation_loss}')
            break

    # For hyperparameter tuning in tensorboard
    # writer.add_hparams({'lr': learning_rate, 'ew': edge_weight, 'epoch': n_epochs, 'batch': batch_size}, {'iou': best_iou})
    end_time = time.time()
    print('Train Complete')
    print(f'Best Validation Loss: {best_validation_loss}')

    # tensorboard --logdir=runs
    elapsed_time = end_time - start_time
    hours, rem = divmod(elapsed_time, 3600)
    minutes, seconds = divmod(rem, 60)
    print(f"Training completed in: {int(hours)}h {int(minutes)}m {int(seconds)}s")

    return best_validation_loss


if __name__ == '__main__':
    pct = 3
    lrs = [0.001, 0.01, 0.005, 0.05]
    for idx in range(1):
        idx=0
        for lr in lrs:
            seed = 0
            seedv = 4
            addvars = 3
            #lr = 0.001
            hparams = {
                'learning_rate': lr,  # Learning Rate
                'n_epochs': 20000,  # Number of Epochs
                'batch_size': 64,  # Batch Size
                'patience': 3000,  # Early stopping patience, make to INF to disable early stopping
                'early_stop_epoch': 5000  # Early stopping starts after this epoch
            }
            sampling_method = ['uniform']
            sv = 'lhs'
            for sp in sampling_method:
                    train_1d = load_from_pickle(f'Dataset/train_{sp}_{pct}pct_{seed}.pkl')
                    val_1d = load_from_pickle(f'Dataset/val_{sv}_{pct}pct_{seedv}.pkl')
                    val_1d[3] = 573
                    #val_1d[-1] = 3687
                    exp_name = 'Manuscript3'
                    model_name = f'Newval_move_lr{lr}_case{idx}_noboxcox_boxcoxtofi'#f'{st}_{sv}'noboxcox'#e_{sp}_{seed}_{sv}_{seedv}_{pct}pct_case{idx}
                    print(model_name)
                    train(idx, exp_name, model_name, hparams, addvars, np.squeeze(train_1d), np.squeeze(val_1d.T))
            # For hyper parameter tuning, use nested for loop for each hyper parameter
            # USE tensorboard --logdir=runs to see the specified results