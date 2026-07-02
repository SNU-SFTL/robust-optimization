import numpy as np
import torch
from torch.utils.data import DataLoader
from tqdm import tqdm
from sklearn.metrics import r2_score
from scipy.io import savemat, loadmat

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
loc = load_from_pickle('Dataset/loc_egg_all.pkl')
tofi = load_from_pickle('Dataset/tofi_egg_all_manuscript.pkl')
pdist = load_from_pickle('Dataset/pdist_egg.pkl')
logperm7 = load_from_pickle('Dataset/logperm7_manuscript.pkl')
active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
active_idx = load_from_pickle(f'Dataset/active_idx.pkl')
npv_mat = loadmat(f'Raw/NPV_egg_99points_17models.mat')
npv_data = np.array(npv_mat['NPV'])
# pred_idx = range(2601)
# dummy_npv = np.zeros(len(pred_idx))
npv = loadmat(f'Raw/NPV_case0.mat')
npv = npv['NPV']
# pred_NPV = np.zeros((2601, 15))
exp_name = 'Onlytests'  # 3.0: delete the file before training, 3.1: val batch size 9 train 64, 3.2: patience 5000 17models, 3.3: tofi changed to 7th layer
lr = 0.001
for idx in range(1):
    m, M = min(npv_data[:, idx]), max(npv_data[:, idx])
    npv = normalize(npv, m, M)
    model_name = f'model{idx+1}_lr{lr}'
    model_path = f'./models/{exp_name}/{model_name}'

    tof = load_from_pickle(f'Dataset/tofall_egg_{idx+1}.pkl')

    test_set = FuseScalarDataset([tof, loc],
                                    [logperm7[:, idx], tofi[:, idx], pdist],
                                    npv)
    test_loader = DataLoader(test_set, batch_size=128, shuffle=False)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print("device: ", device)
    model = torch.load(model_path).to(device)
    model.eval()

    pred_values = []
    true_values = []
    with torch.no_grad():
        for _, (X, X2, y) in tqdm(enumerate(test_loader)):
            X, X2, y = X.to(device), X2.to(device), y.to(device)
            y_pred = model(X, X2)
            pred_values.extend(y_pred.cpu().numpy())
            true_values.extend(y.cpu().numpy())

    pred_values = denormalize(np.array(pred_values), m, M).squeeze()
    true_values = denormalize(np.array(pred_values), m, M).squeeze()
    # pred_NPV[:,idx] = pred_values.squeeze()
    r2 = r2_score(true_values, pred_values)
    print(f'R2 of {model_name}: {r2}')

    # Draw NPV maps
    pred_map = np.zeros(nx*ny, dtype=int)
    for i in range(len(active_idx)):
        pred_map[active_idx[i]] = pred_values[i]

    draw_npv(pred_map.reshape(nx, ny), f'pred NPV Map, Model {idx+1}', f"pred_model{idx+1}")

# avg_pred_NPV = np.mean(pred_NPV,1)
# data_to_save = {
#         'pred_NPV':pred_NPV,
#         'avg_pred_NPV': avg_pred_NPV
#     }
# savemat(f'./models/{exp_name}/{model_name}_pred_all.mat', data_to_save)
#
#
# pred_robust_map = np.zeros(nx*ny, dtype=int)
# for i in range(len(active_idx)):
#     pred_robust_map[active_idx[i]] = avg_pred_NPV[i]
# draw_npv(pred_robust_map.reshape(nx, ny), f'pred robust NPV Map, Model {idx+1}', "pred_robust")