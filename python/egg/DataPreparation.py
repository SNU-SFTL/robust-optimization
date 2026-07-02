import numpy as np
from scipy.io import loadmat
from scipy.stats import boxcox
import matplotlib.pyplot as plt

from Utils import (
    save_to_pickle,
    load_from_pickle,
    normalize,
    find_indices
)

n_model = 17
n_well = 2601

"""
------------------------------------------------------------------------------
Data Preparation Script

This script handles loading raw .mat data, applying transformations (e.g.,
Box-Cox, normalization), and saving the processed data to .pkl files.

Each section is wrapped in a large comment block so you can easily enable/disable
parts as needed. 
------------------------------------------------------------------------------
"""


# ------------------------------------------------------------------------------
#  MAKE NPV_DATA
# ------------------------------------------------------------------------------
"""

npv_mat = loadmat(f'Raw/NPV_egg_99points_17models.mat')
npv_data = np.array(npv_mat['NPV'])
for idx in range(17):
    if idx in [3, 8]:
        continue
    npv = npv_data[:, idx]
    npv = normalize(npv)
    npv_data[:,idx] = npv
npv_data = np.delete(npv_data,[3,8], axis=1)
print(f'NPV Data Shape: {npv_data.shape}')
save_to_pickle(npv_data, f'Dataset/npv_egg_manuscript_normagain.pkl')
"""



# ------------------------------------------------------------------------------
# 2. MAKE TOF_DATA
#    For each model, loads the 4D time-of-flight array, transposes,
#    applies Box-Cox, reshapes, normalizes, then pickles the result.
# ------------------------------------------------------------------------------
"""


c = 1
for idx in range(n_model):
    if idx not in [3,8]:
        tof_data = loadmat(f'Raw/TOFall_Egg_model{idx+1}.mat')
        tof_data = np.array(tof_data['TOF4Dmap_all'])
        tof_data = np.transpose(tof_data, (3, 2, 0, 1))

        # Apply box cox transformation
        tof_data_flattened, _ = boxcox(tof_data.flatten()+0.0001)
        tof_data = tof_data_flattened.reshape((n_well, 7, 60, 60))

        tof_data = normalize(tof_data)

        print(f'TOF Data Shape: {tof_data.shape}')
        save_to_pickle(tof_data, f'Dataset/tofall_egg_{c}.pkl')
        c += 1
"""



"""
Active_ij & layer7 index

mat = loadmat('Raw/active_ij.mat')
active_ij = mat['active_ij_m']
active_ij -= 1
print(f"active_ij length: ", len(active_ij))
save_to_pickle(active_ij, 'Dataset/active_ij_egg.pkl')
"""

mat = loadmat('Raw/99points_ij.mat')
total_ij = mat['total_ij']
total_ij -= 1
print(f"total_ij length: ", len(total_ij))
save_to_pickle(total_ij, f'Dataset/99points_ij.pkl')


save_to_pickle(total_ij, f'Dataset/99points_ij.pkl')


"""
Make LOC_DATA

active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
total_ij = load_from_pickle(f'Dataset/99points_ij.pkl')
loc_data = np.zeros((99, 1, 60, 60), dtype=int)
for idx, [i, j] in enumerate(total_ij):
    loc_data[idx, 0, i, j] = 1
print(f'LOC Data Shape: {loc_data.shape}')
save_to_pickle(loc_data, f'Dataset/loc_egg.pkl')

active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
loc_data = np.zeros((2601, 1, 60, 60), dtype=int)
for idx, [i, j] in enumerate(active_ij):
    loc_data[idx, 0, i, j] = 1
print(f'LOC Data Shape: {loc_data.shape}')
save_to_pickle(loc_data, f'Dataset/loc_egg_all.pkl')
"""

"""
Make scalarTOF @ extraction_well loc data

active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
total_ij = load_from_pickle(f'Dataset/99points_ij.pkl')
n_well = len(total_ij)
tofi_data = loadmat(f'Raw/TOFI_7_Egg_17models.mat')
tofi_data = np.array(tofi_data['TOFI_7'])

total_idx = [np.where((active_ij[:, 0] == i) & (active_ij[:, 1] == j))[0][0] for i, j in total_ij]
tofi_scalar = tofi_data[total_idx,:]
tofi_scalar = np.delete(tofi_scalar,[3,8], axis=1)
tofi_scalar = normalize(tofi_scalar,0,35)

print("TOFI Data shape: ", tofi_scalar.shape)
print(f"TOFI min: {tofi_scalar.min()}, max: {tofi_scalar.max()}")

save_to_pickle(tofi_scalar, f'Dataset/tofi_egg_99points_manuscript.pkl')


tofi_scalar = tofi_data
tofi_scalar = np.delete(tofi_scalar,[3,8], axis=1)
tofi_scalar = normalize(tofi_scalar,0,35)

print("TOFI Data shape: ", tofi_scalar.shape)
print(f"TOFI min: {tofi_scalar.min()}, max: {tofi_scalar.max()}")

save_to_pickle(tofi_scalar, f'Dataset/tofi_egg_all_manuscript.pkl')
"""
"""
Physical Distance


active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
physical_distance = np.zeros((2601, 1))
injection_well = [22, 34]  # minus 1 for 0-based index
for idx, [i, j] in enumerate(active_ij):
    physical_distance[idx] = np.sqrt((i - injection_well[0]) ** 2 + (j - injection_well[1]) ** 2)
physical_distance = normalize(physical_distance).flatten()

print(f'Physical Distance Shape: {physical_distance.shape}')
save_to_pickle(physical_distance, f'Dataset/pdist_egg.pkl')
"""
##
"""
Permeability Map


perm_mat = loadmat(f'Raw/perm7_17models.mat')
perm7 = np.array(perm_mat['perm7_17models'])
perm7 = np.delete(perm7,[3,8], axis=1)
logperm7 = np.log10(perm7)
logperm7 = normalize(logperm7)
print(f'logperm7 Shape: {logperm7.shape}')
save_to_pickle(logperm7, f'Dataset/logperm7_manuscript.pkl')
"""
"""
Sampling
# """
# ij = loadmat(f'Raw/ij.mat')
# train_ij = ij["train_ij"]
# val_ij = 
# train_1d = np.zeros((ij['n_train'], 1))
# for idx, [i, j] in enumerate(train_ij):
#     tofi_scalar[idx] = tofi_2d[i, j]


# print(f'sampling method: {method}, number of validation points: {len(val_1d)}')
# save_to_pickle(val_1d, f'Dataset/val_{method}_{seed}.pkl')
# data_to_save = {'val_1d': val_1d}
# scipy.io.savemat(f'./Dataset/val_ij_{method}_{seed}.mat', data_to_save)

data = loadmat(f'Raw/ij.mat')
train_ij = data['train_ij']
val_ij = data['val_ij']
test_ij = data['test_ij']
# (108,324) -> (24,328)
# 112,328 -> 24,328
# 15,42 -> 3, 41
# --- (15,42)를 (3,41)로 교체
old = np.array([15, 42])
new = np.array([3, 41])
mask = np.all(train_ij == old, axis=1)
train_ij[mask] = new

alldata = loadmat(f'Raw/active_ij.mat')
all = alldata['active_ij_m']
train_1d = find_indices(all, train_ij)
val_1d = find_indices(all, val_ij)
test_1d = find_indices(all, test_ij)

train_1d = [t+5 for t in train_1d]
val_1d = [t+5 for t in val_1d]

save_to_pickle(train_1d, 'Dataset/train_1d_move.pkl')
save_to_pickle(val_1d, 'Dataset/val_1d_move.pkl')
# train_2d = active_ij[train_1d[:], :]
# val_2d = active_ij[val_1d[:], :]
# scatter_points_on_grid(train_2d, val_2d, nx, ny,f'{method}_{seed},{method}_{seed}')