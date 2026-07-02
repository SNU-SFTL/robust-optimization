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

# Device Setting
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("device: ", device)
def train(idx, exp_name, model_name, hparams, addvars, n_train, n_val):
    seed = 1111
    np.random.seed(seed)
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
    LOC = load_from_pickle(f'Dataset/loc_egg.pkl') 
    TOF = load_from_pickle(f'Dataset/tof_egg_{idx+1}.pkl')
    NPV = load_from_pickle(f'Dataset/npv_egg_all.pkl')
    
    TOFI = load_from_pickle(f'Dataset/tofi_egg_99points_manuscript.pkl')
    PDIST = load_from_pickle(f'Dataset/pdist_egg.pkl')
    LOGPERM7 = load_from_pickle(f'Dataset/logperm7_manuscript.pkl')

    active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
    # active_idx = load_from_pickle(f'Dataset/active_idx.pkl')
    train_1d = load_from_pickle(f'Dataset/train_lhs_2.pkl')
    val_1d = load_from_pickle(f'Dataset/val_lhs_2.pkl')

    train_idx = list(range(len(train_1d)))
    val_idx = list(range(len(train_1d), len(train_1d)+len(val_1d)))

    total_idx = find_indices(active_ij, total_ij)
    train_idx_all = [total_idx[i] for i in train_idx]
    val_idx_all = [total_idx[i] for i in val_idx]

    train_set = FuseScalarDataset([TOF[train_1d, :, :, :], LOC[train_1d, :, :, :]],
                                  [LOGPERM7[train_1d, idx], TOFI[train_1d, idx], PDIST[train_1d]],
                                  NPV[train_1d, idx])

    val_set = FuseScalarDataset([TOF[val_1d], LOC[val_1d, :, :, :]],
                                [LOGPERM7[val_1d, idx], TOFI[val_1d, idx], PDIST[val_1d]],
                                NPV[val_1d, idx])
    #check_full_dataset_stats(train_set)    
    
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

def check_full_dataset_stats(dataset, dataset_name="Dataset"):
    import numpy as np
    print(f"\n=== Checking full {dataset_name} statistics ===")

    # We’ll aggregate all data in-memory for stats.
    # If your dataset is very large, consider sampling.
    all_X_3d = []
    all_X_scalar = []
    all_y = []

    for idx in range(len(dataset)):
        X_3d, X_scalar, y = dataset[idx]
        all_X_3d.append(X_3d.numpy())
        all_X_scalar.append(X_scalar.numpy())
        all_y.append(y.numpy())

    all_X_3d = np.array(all_X_3d)
    all_X_scalar = np.array(all_X_scalar)
    all_y = np.array(all_y)

    # Print shapes
    print(f"X_3d shape: {all_X_3d.shape}")
    print(f"X_scalar shape: {all_X_scalar.shape}")
    print(f"Labels (NPV) shape: {all_y.shape}")

    # Print stats for X_3d
    print(f"[X_3d] min={all_X_3d.min():.4f}, max={all_X_3d.max():.4f}, "
          f"mean={all_X_3d.mean():.4f}")

    # Print stats for X_scalar
    print(f"[X_scalar] min={all_X_scalar.min():.4f}, max={all_X_scalar.max():.4f}, "
          f"mean={all_X_scalar.mean():.4f}")

    # Print stats for labels
    print(f"[Labels] min={all_y.min():.4f}, max={all_y.max():.4f}, "
          f"mean={all_y.mean():.4f}")
    print("============================================\n")

# Usage example:
# check_full_dataset_stats(train_set, "Training Set")
# check_full_dataset_stats(val_set, "Validation Set")


if __name__ == '__main__':
    lr = 0.01    
    addvars = 3
    hparams = {
        'learning_rate': lr,  # Learning Rate
        'n_epochs': 20000,  # Number of Epochs
        'batch_size': 64,  # Batch Size
        'patience': 5000,  # Early stopping patience, make to INF to disable early stopping
        'early_stop_epoch': 3000  # Early stopping starts after this epoch
    }
    n_train, n_val = 72, 9
    exp_name = 'Manuscript' # 3.0: delete the file before training, 3.1: val batch size 9 train 64, 3.2: patience 5000 17models, 3.3: tofi changed to 7th layer

    for idx in range(15):
        model_name = f'model{idx+1}'
        
        train(idx, exp_name, model_name, hparams, addvars, n_train, n_val)
# For hyper parameter tuning, use nested for loop for each hyper parameter
# USE tensorboard --logdir=runs to see the specified results