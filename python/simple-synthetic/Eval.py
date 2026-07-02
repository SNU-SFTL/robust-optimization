import matplotlib.pyplot as plt
import numpy as np
import torch
import os

from torch.utils.data import DataLoader
from torch.utils.tensorboard import SummaryWriter
from torch.nn import MSELoss
from tqdm import tqdm
import sys
from sklearn.metrics import r2_score


from Utils import load_from_pickle, r2_loss, denormalize, draw_npv_2, draw_accuracy_2
from DatasetMaker import FuseDataset, FuseScalarDataset
import scipy.io
pct = 3
lrs = [0.001, 0.01, 0.005, 0.05]
for idx in range(1):
    for lr in lrs:
        idx=0
        #lr = 0.001
        for seed in range(1):
            seed, seedv = 0, 4
            sv='lhs'
            sampling_method = ['uniform']#['tofcontour', 'gradcontour']lhs
            for sp in sampling_method:
                exp_name = 'Manuscript3'
                model_name = f'Newval_move_lr{lr}_case{idx}_noboxcox_boxcoxtofi'#f'{st}_{sv}'f'Case{idx}_noboxcox'#e_{sp}_{seed}_{sv}_{seedv}_{pct}pct_case{idx}
                model_path = f'./models/{exp_name}/{model_name}'

                device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
                print("device: ", device)

                model = torch.load(model_path).to(device)
                model.eval()

                # Load Dataset
                loc = load_from_pickle(f'Dataset/loc_case0.pkl')
                tof = load_from_pickle(f'Dataset/tof_noboxcox_case{idx}.pkl')
                npv = load_from_pickle(f'Dataset/npv_case{idx}_v3.pkl')

                tofi = load_from_pickle(f'Dataset/tofi_boxcox_case{idx}.pkl').reshape(-1, 1)
                pdist = load_from_pickle(f'Dataset/pdist_case0.pkl')
                logperm = load_from_pickle(f'Dataset/logperm_case{idx}.pkl')

                test_data = FuseScalarDataset([tof, loc],
                                        [logperm, tofi, pdist],
                                        npv)

                val_loader = DataLoader(test_data, batch_size=128, shuffle=False)

                npvs = []
                true_values = []

                with torch.no_grad():
                    for _, (X, X2, y) in tqdm(enumerate(val_loader)):
                        X, X2, y = X.to(device), X2.to(device), y.to(device)
                        y_pred = model(X, X2)
                        npvs.extend(y_pred.cpu().numpy())
                        true_values.extend(y.cpu().numpy())

                r2 = r2_score(true_values, npvs)
                print(f'R2 of {model_path}: {r2}')
                # npv_data = scipy.io.loadmat(f'Raw/NPV_SimpleSynthetic_v3.mat')
                # npv_data = np.array(npv_data['NPV'])
                # npv_data = npv_data[:,idx-1]
                npv_data = scipy.io.loadmat(f'Raw/NPV_SimpleSynthetic_homogeneous.mat')
                npv_data = np.array(npv_data['NPV'])
                npv_map = denormalize(np.array(npvs), min(npv_data), max(npv_data))
                true_values = denormalize(np.array(true_values), min(npv_data), max(npv_data))
                print( min(npv_data), max(npv_data))
                draw_accuracy_2(true_values, npv_map, fig_size_cm=10, filename="image/python_scatter_test.png")
                draw_npv_2(npv_map.reshape(61, 61), fig_size_cm=10, filename="image/python_map_test.png")

                data_to_save = {
                    'pred_NPV': npv_map,
                    'true_NPV': true_values,
                    'r2': r2
                }
                print(idx)
                break
                scipy.io.savemat(f'./models/{exp_name}/{model_name}_pred.mat', data_to_save)

                # sub = np.array(true_values) - np.array(npvs)
                # print(sum(sub))
                # boxcox_lamda = 0.14

                # np.save('npv_map.npy', npv_map)
                val_1d = load_from_pickle(f'Dataset/val_{sv}_{pct}pct_{seedv}.pkl')
                val_1d[3] = 573
                draw_accuracy_2(true_values[val_1d], npv_map[val_1d], fig_size_cm=10, filename="image/python_scatter_val.png")
