import os
import time
import numpy as np
import torch
import glob

from torch.nn import MSELoss
from torch.optim import Adam
from torch.utils.data import DataLoader
from torch.utils.tensorboard import SummaryWriter
from tqdm import tqdm

# Local module imports
from CNNModel import Simple3DCNN
from Utils import (
    load_from_pickle,
    find_indices,
    normalize
)
from DatasetMaker import FuseScalarDataset
from scipy.io import loadmat
# Device Setting
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("device: ", device)
def train(idx, exp_name, model_name, hparams, addvars, seed):

    np.random.seed(1111)
    # Build Model
    learning_rate = hparams['learning_rate']
    n_epochs = hparams['n_epochs']
    batch_size = hparams['batch_size']
    patience = hparams['patience']
    early_stop_epoch = hparams['early_stop_epoch']

    model = Simple3DCNN(additional_vars=addvars).to(device)

    criterion = MSELoss()
    optimizer = torch.optim.Adam(model.parameters(), lr=learning_rate)

    if not os.path.exists(f'./models/{exp_name}'):
        os.makedirs(f'./models/{exp_name}')

    # Load Dataset
    LOC = load_from_pickle(f'Dataset/loc_egg_all.pkl')
    TOF = load_from_pickle(f'Dataset/tofall_egg_{idx+1}.pkl')
    NPV = load_from_pickle(f'Dataset/npv_egg_manuscript_normagain.pkl')

    TOFI = load_from_pickle(f'Dataset/tofi_egg_all_manuscript.pkl')
    PDIST = load_from_pickle(f'Dataset/pdist_egg.pkl')
    LOGPERM7 = load_from_pickle(f'Dataset/logperm7_manuscript.pkl')

    active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
    # active_idx = load_from_pickle(f'Dataset/active_idx.pkl')
    # train_1d = load_from_pickle(f'Dataset/train_lhs_{seed}.pkl')
    # val_1d = load_from_pickle(f'Dataset/val_lhs_{seed}.pkl')
    mat = loadmat('Raw/99points_1d_idx.mat')
    train_1d = torch.tensor(mat['train_1d']).squeeze()
    val_1d = torch.tensor(mat['val_1d']).squeeze()
    train_idx = torch.tensor(mat['train_idx']).squeeze()
    val_idx = torch.tensor(mat['val_idx']).squeeze()

    train_set = FuseScalarDataset([TOF[train_1d, :, :, :], LOC[train_1d, :, :, :]],
                                  [LOGPERM7[train_1d, idx], TOFI[train_1d, idx], PDIST[train_1d]],
                                  NPV[train_idx, idx])

    val_set = FuseScalarDataset([TOF[val_1d], LOC[val_1d, :, :, :]],
                                [LOGPERM7[val_1d, idx], TOFI[val_1d, idx], PDIST[val_1d]],
                                NPV[val_idx, idx])

    # Load Dataset into DataLoader
    train_loader = DataLoader(train_set, batch_size=batch_size, shuffle=True)
    val_loader = DataLoader(val_set, batch_size=9, shuffle=False)

    # Initialize Tensorboard
    file_list = glob.glob(os.path.join(f'runs/{exp_name}/{model_name}', "*"))
    for file in file_list:
        if os.path.isfile(file):
            os.remove(file)
    writer = SummaryWriter(f'runs/{exp_name}/{model_name}')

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
        writer.close()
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
    # writer.add_hparams({'lr': learning_rate, 'epoch': n_epochs, 'batch': batch_size})
    end_time = time.time()
    print('Train Complete')
    print(f'Best Validation Loss: {best_validation_loss}')

    elapsed_time = end_time - start_time
    hours, rem = divmod(elapsed_time, 3600)
    minutes, seconds = divmod(rem, 60)
    print(f"Training completed in: {int(hours)}h {int(minutes)}m {int(seconds)}s")
    writer.close()
    return best_validation_loss

# Usage example:
# check_full_dataset_stats(train_set, "Training Set")
# check_full_dataset_stats(val_set, "Validation Set")


if __name__ == '__main__':
    lrs = [0.001, 0.005, 0.01, 0.05]
    addvars = 3
    seed = 0
    exp_name = 'OnlyTests'
    for lr in lrs:
        for idx in range(15):
            hparams = {
                'learning_rate': lr,  # Learning Rate
                'n_epochs': 20000,  # Number of Epochs
                'batch_size': 64,  # Batch Size
                'patience': 5000,  # Early stopping patience, make to INF to disable early stopping
                'early_stop_epoch': 3000  # Early stopping starts after this epoch
            }
            model_name = f'model{idx+1}_lr{lr}'
            print(model_name)
            train(idx, exp_name, model_name, hparams, addvars, seed)
# For hyper parameter tuning, use nested for loop for each hyper parameter
# USE tensorboard --logdir=runs to see the specified results