import numpy as np
import torch
from torch.utils.data import DataLoader
from tqdm import tqdm
from sklearn.metrics import r2_score
from scipy.io import loadmat, savemat
import matplotlib.pyplot as plt

# Custom imports
from Utils import (
    load_from_pickle,
    find_indices,
    normalize, denormalize,
    draw_accuracy,
    draw_npv
)
from DatasetMaker import FuseScalarDataset

nx, ny = 60, 60
    
# Load Dataset
LOC = load_from_pickle(f'Dataset/loc_egg_all.pkl')
npv_mat = loadmat(f'Raw/NPV_egg_99points_17models.mat')
npv = np.array(npv_mat['NPV'])
npv = np.delete(npv,[3,8], axis=1)
NPV = load_from_pickle(f'Dataset/npv_egg_manuscript_normagain.pkl')
TOFI = load_from_pickle(f'Dataset/tofi_egg_all_manuscript.pkl')
PDIST = load_from_pickle(f'Dataset/pdist_egg.pkl')
LOGPERM7 = load_from_pickle(f'Dataset/logperm7_manuscript.pkl')
dummy_npv = np.zeros((2601,))
active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
active_idx = load_from_pickle(f'Dataset/active_idx.pkl')

mat = loadmat('Raw/99points_1d_idx.mat')
test_1d = torch.tensor(mat['test_1d']).squeeze()
test_1d = test_1d[0:-1:2]
test_idx = torch.tensor(mat['test_idx']).squeeze()
test_idx = test_idx[0:-1:2]

lrs = [0.001]#[0.001, 0.005, 0.01, 0.05]
exp_name = 'OnlyTests'

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("device: ", device)

for lr in lrs:

    pred_NPV = np.zeros((len(test_1d), 15))
    true_NPV = np.zeros((len(test_1d), 15))
    r2s = np.zeros((15, 1))
    pred_NPV_all = np.zeros((len(active_idx), 15))
    # Prediction for all location
    for idx in range(15):

        model_name = f'model{idx+1}_lr{lr}'
        model_path = f'./models/{exp_name}/{model_name}'

        try:
            model = torch.load(model_path).to(device)
            model.eval()
        except FileNotFoundError:
            print(f"There is no model named {model_name}")
            continue

        TOF = load_from_pickle(f'Dataset/tofall_egg_{idx+1}.pkl')

        #------------------- Prediction for test location
        test_set = FuseScalarDataset([TOF[test_1d, :, :, :], LOC[test_1d, :, :, :]],
                                     [LOGPERM7[test_1d, idx], TOFI[test_1d, idx], PDIST[test_1d]],
                                     NPV[test_idx, idx])
        test_loader = DataLoader(test_set, batch_size=128, shuffle=False)

        pred_values = []
        true_values = []

        with torch.no_grad():
            for _, (X, X2, y) in tqdm(enumerate(test_loader)):
                X, X2, y = X.to(device), X2.to(device), y.to(device)
                y_pred = model(X, X2)
                pred_values.extend(y_pred.cpu().numpy())
                true_values.extend(y.cpu().numpy())
        r2 = r2_score(true_values, pred_values)
        print(f'R2 of {model_name}: {r2}')

        m, M = min(npv[:, idx]), max(npv[:, idx])
        pred_values = denormalize(np.array(pred_values), m, M)
        true_values = denormalize(np.array(true_values), m, M)

        # draw_accuracy(true_values, pred_values, f'R2 = {r2:.2f}', 'scatter_' + model_name)

        pred_NPV[:, idx] = pred_values.squeeze()
        true_NPV[:, idx] = true_values.squeeze()
        r2s[idx] = r2

        # ------------------- Prediction for all location
        test_set = FuseScalarDataset([TOF, LOC],
                                     [LOGPERM7[:, idx], TOFI[:, idx], PDIST],
                                     dummy_npv)
        test_loader = DataLoader(test_set, batch_size=128, shuffle=False)

        pred_values = []
        with torch.no_grad():
            for _, (X, X2, y) in tqdm(enumerate(test_loader)):
                X, X2, y = X.to(device), X2.to(device), y.to(device)
                y_pred = model(X, X2)
                pred_values.extend(y_pred.cpu().numpy())

        m, M = min(npv[:, idx]), max(npv[:, idx])
        pred_values = denormalize(np.array(pred_values), m, M)

        pred_NPV_all[:, idx] = pred_values.squeeze()


    # ------------------- Average test data prediction
    avg_pred_NPV = np.mean(pred_NPV, 1)
    avg_true_NPV = np.mean(true_NPV, 1)
    r2_robust = r2_score(avg_pred_NPV, avg_true_NPV)
    #draw_accuracy(avg_true_NPV, avg_pred_NPV, f'R2 = {r2_robust:.2f}','Onlytests')

    # Calculate R2 scores and sort
    r2_flat = r2s.flatten()
    top10_indices = np.argsort(r2_flat)[::-1][:10]

    # Select top 10 predictions and true values
    pred_NPV_top10 = pred_NPV[:, top10_indices]
    true_NPV_top10 = true_NPV[:, top10_indices]
    avg_pred_NPV_top10 = np.mean(pred_NPV_top10, axis=1)
    avg_true_NPV_top10 = np.mean(true_NPV_top10, axis=1)
    r2_top10 = r2_score(avg_true_NPV_top10, avg_pred_NPV_top10)
    print(f'Top 10 average R2: {r2_top10:.2f}')

    # Scatter plot
    plt.figure(figsize=(8, 8))
    plt.scatter(avg_true_NPV_top10, avg_pred_NPV_top10, c='blue', edgecolors='k', alpha=0.7)
    plt.plot([min(avg_true_NPV_top10), max(avg_true_NPV_top10)],
             [min(avg_true_NPV_top10), max(avg_true_NPV_top10)], 'r--', lw=2)

    plt.xlabel('Average True NPV')
    plt.ylabel('Average Predicted NPV')
    plt.title(f'Scatter Plot of Top 10 Models (R² = {r2_top10:.2f})')
    plt.grid(True)
    plt.tight_layout()
    #plt.show()

    # ------------------- Average all data prediction
    pred_NPV_all = pred_NPV_all[:,top10_indices]
    avg_pred_NPV_all = np.mean(pred_NPV_all, 1)
    # Draw NPV maps
    predall_map = np.zeros(nx*ny, dtype=int)
    for i in range(len(active_idx)):
       predall_map[active_idx[i]] = avg_pred_NPV_all[i]

    #draw_npv(predall_map.reshape(nx, ny), f'Avg pred NPV Map', f"avgpredmap")
    data_to_save = {
        'pred_NPV': pred_NPV,
        'true_NPV': true_NPV,
        'pred_NPV_all': pred_NPV_all,
        'avg_pred_NPV_test': avg_pred_NPV,
        'avg_true_NPV_test': avg_true_NPV,
        'avg_true_NPV_test_top10': avg_true_NPV_top10,
        'avg_pred_NPV_test_top10': avg_pred_NPV_top10,
        'r2_top10': r2_top10,
        'avg_pred_NPV_all_top10': avg_pred_NPV_all,
        'r2': r2s,
        'top_10_1d': top10_indices
    }
    savemat(f'./models/{exp_name}/lr{lr}_pred_test_all_2.mat', data_to_save)



    # pred_robust_map = np.zeros(nx*ny, dtype=int)
    # for i in range(len(active_idx)):
    #     pred_robust_map[active_idx[i]] = avg_pred_NPV[i]
    # draw_npv(pred_robust_map.reshape(nx, ny), f'pred robust NPV Map, lr {lr}', []) # f"pred_robust_lr{lr}.png"