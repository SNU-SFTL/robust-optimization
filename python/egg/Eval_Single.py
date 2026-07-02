import numpy as np
import torch
from torch.utils.data import DataLoader
from tqdm import tqdm
from sklearn.metrics import r2_score
from scipy.io import savemat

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
NPV = load_from_pickle(f'Dataset/npv_egg.pkl')
TOFI = load_from_pickle(f'Dataset/tofi_egg_all_manuscript.pkl')
PDIST = load_from_pickle(f'Dataset/pdist_egg.pkl')
LOGPERM7 = load_from_pickle(f'Dataset/logperm7_manuscript.pkl')

active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
active_idx = load_from_pickle(f'Dataset/active_idx.pkl')
lrs = [0.001, 0.005, 0.01, 0.05]
all_1d = [i for i in range(2601)]
for lr in lrs:
    seed, idx = 0, 0
    model_name = f'model1_lr{lr}_{seed}'
    exp_name = 'training_move' #'Single' #'20241120'
    model_path = f'./models/{exp_name}/{model_name}'

    TOF = load_from_pickle(f'Dataset/tofall_egg_{idx+1}.pkl')
    # train_1d = load_from_pickle(f'Dataset/train_lhs_{seed}.pkl')
    # val_1d = load_from_pickle(f'Dataset/val_lhs_{seed}.pkl')
    train_1d = load_from_pickle(f'Dataset/train_1d+5.pkl')
    val_1d = load_from_pickle(f'Dataset/val_1d+5.pkl')
    exclude = set(train_1d + val_1d)

    # 제외한 결과
    test_1d = [x for x in all_1d if x not in exclude]
    #test_1d = all_1d

    test_set = FuseScalarDataset([TOF[test_1d, :, :, :], LOC[test_1d, :, :, :]],
                                 [LOGPERM7[test_1d, idx], TOFI[test_1d, idx], PDIST[test_1d]],
                                 NPV[test_1d, idx])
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

    r2 = r2_score(true_values, pred_values)
    print(f'R2 of {model_name}: {r2}')

    m, M = min(NPV[:, idx]), max(NPV[:, idx])
    pred_values = denormalize(np.array(pred_values), m, M)
    true_values = denormalize(np.array(true_values), m, M)
    draw_accuracy(true_values, pred_values, f'R2 = {r2:.2f}', 'scatter_'+model_name)

    # # Draw NPV maps
    # active_idx = load_from_pickle(f'Dataset/active_idx.pkl')
    # pred_map = np.zeros(nx*ny, dtype=int)
    # true_map = np.zeros(nx*ny, dtype=int)
    # for i in range(len(active_idx)):
    #     pred_map[active_idx[i]] = pred_values[i]
    # for i in range(len(active_idx)):
    #     true_map[active_idx[i]] = true_values[i]
    #
    # draw_npv(pred_map.reshape(nx, ny), f'pred NPV Map, R2 = {r2:.2f}', 'pred_'+model_name)
    # draw_npv(true_map.reshape(nx, ny), 'true NPV Map')

    data_to_save = {
        'pred_NPV': pred_values,
        'true_NPV': true_values,
        'r2': r2
    }
    savemat(f'./models/{exp_name}/{model_name}_pred.mat', data_to_save)