import numpy as np
import scipy.io
from Utils import save_to_pickle, normalize, load_from_pickle, plot_datadistribution, uniform_sampling, \
                   lhs_sampling, scatter_points_on_grid, convert_to_2d_indices, draw_accuracy_2, draw_npv
import matplotlib.pyplot as plt
from scipy.stats import boxcox
tof_data, _ = boxcox(tof_data.flatten()+1e-5)
for idx in range(1):
    #idx=idx+6
    """
    MAKE NPV_DATA

    # npv_data = scipy.io.loadmat(f'Raw/NPV_SimpleSynthetic_v3.mat')
    npv_data = scipy.io.loadmat(f'Raw/NPV_SimpleSynthetic_homogeneous.mat')
    npv_data = np.array(npv_data['NPV'])
    # npv_data = npv_data[:,idx-1]
    # npv_data = npv_data.reshape((3721, 1))
    
    # if idx == 2:
    #     points = [[35,32],[24,41],[32,43],[35,48]]
    #     for x, y in points:
    #         point_1d = 61 * y + x
    #         npv_data[point_1d] = (npv_data[point_1d-1] + npv_data[point_1d+1]) / 2
    npv_data = normalize(npv_data)
    print(f'NPV Data Shape: {npv_data.shape}')
    print(f'NPV Data Type: {type(npv_data)}')
    save_to_pickle(npv_data, f'Dataset/npv_case{idx}_v3.pkl')
    """


    """
    MAKE TOF_DATA

    tof_data = scipy.io.loadmat(f'Raw/TOF_Simple_all_case{idx}.mat')
    tof_data = np.array(tof_data['TOF4Dmap_all'])
    tof_data = np.transpose(tof_data, (3, 2, 0, 1))
    tof_data = np.rot90(tof_data, k=1, axes=(2, 3))
    tof_data = np.flip(tof_data, axis=2)
    #draw_npv(tof_data[1,0,:,:])
    save_to_pickle(tof_data, f'Dataset/tof_noboxcox_case{idx}.pkl')
    # Apply box cox transformation
    #
    # Utils.plot_datadistribution(tof_data.flatten(), 'TOF Distribution')
    tof_data, _ = boxcox(tof_data.flatten()+1e-5)
    tof_data = np.array(tof_data).reshape(3721, 1, 61, 61)

    # Utils.plot_datadistribution(tof_data.flatten(), 'TOF Distribution after boxcox')
    tof_data = normalize(tof_data)
    print(f'TOF Data Shape: {tof_data.shape}')
    draw_npv(tof_data[30, 0, :, :])
    save_to_pickle(tof_data, f'Dataset/tof_boxcox_case{idx}.pkl')
    """

    """
    Make LOC_DATA

    loc_data = np.zeros((3721, 1, 61, 61), dtype=int)
    for x in range(61):
        for y in range(61):
            loc_data[x*61+y, 0, x, y] = 1
    print(f'LOC Data Shape: {loc_data.shape}')
    save_to_pickle(loc_data, f'Dataset/loc_case{idx}.pkl')
    """

    """
    Make scalarTOF @ extraction_well loc data
    """
    tofi_data = scipy.io.loadmat(f'Raw/TOFI_Simple_all_case{idx}.mat')
    tofi_data = np.array(tofi_data['TOFI_map'])
    # tofi_data = np.reshape(tofi_data, (61, 61))
    tofi_data = np.rot90(tofi_data, k=1, axes=(0, 1))
    tofi_data = np.flip(tofi_data, axis=0)
    tofi_data_noboxcox = normalize(tofi_data)
    tofi_data_noboxcox = tofi_data_noboxcox.reshape((3721, 1))
    # plt.imshow(tofi_data, cmap='jet')
    save_to_pickle(tofi_data_noboxcox, f'Dataset/tofi_noboxcox_case{idx}.pkl')

    # # Utils.plot_datadistribution(tof_data.flatten(), 'TOF Distribution')
    tofi_data_boxcox, _ = boxcox(tofi_data.flatten()+1e-5)
    # Utils.plot_datadistribution(tof_data.flatten(), 'TOF Distribution after boxcox')
    tofi_data_boxcox = normalize(tofi_data_boxcox)
    print(f'TOFI Data Shape: {tofi_data_boxcox.shape}')
    save_to_pickle(tofi_data_boxcox, f'Dataset/tofi_boxcox_case{idx}.pkl')


    """
    Physical Distance
    
    physical_distance = np.zeros((3721, 1))
    for i in range(61):
        for j in range(61):
            physical_distance[i*61+j] = np.sqrt((i-30)**2 + (j-30)**2)
    physical_distance = normalize(physical_distance)
    print(f'Physical Distance Shape: {physical_distance.shape}')
    save_to_pickle(physical_distance, f'Dataset/pdist_case{idx}.pkl')
    """

    """
    Make Logperm Data
    """
    k_shale = [0.001, 0.01, 0.1, 0.01, 10, 10]
    k_sand = [100, 10, 1, 100, 10, 10]
    highperm = slice(22, 39)
    idx=5
    k = np.ones((61,61))*k_shale[idx]
    k[:, highperm] = k_sand[idx]
    k = k.reshape(61*61,1)
    logperm = np.log10(k)
    save_to_pickle(logperm, f'Dataset/logperm_case{idx+1}.pkl')


    # plt.imshow(physical_distance.reshape(61, 61), cmap='jet')

    # plt.imshow(tofi_data.reshape(61, 61), cmap='jet', vmin=0, vmax=1)

    # # plt.imshow(loc_data[0, 0], cmap='jet')

    # # plt.imshow(npv_data.reshape(61, 61), cmap='jet', vmin=0, vmax=1)

    # # plt.imshow(logperm.reshape(61, 61))

    # plt.colorbar()
    # plt.show()
    # plt.close()


"""

Sampling


# sampling_train = ['lhs']#['uniform', 'tof', 'xytof', 'gradient', 'gradpenalty','xygrad','xygradlhs', 'xytoflhs','tofcontour','gradcontour']
# sampling_val =['lhs']# ['uniform', 'tof', 'xytof', 'gradient', 'gradpenalty','xygrad','xygradlhs', 'xytoflhs']
sampling_method = ['lhs']
nx, ny = 61, 61
pct = 2.2
for idx in range(1):
    # seed = 0
    for seed in range(5):
        pct = 2.2
        for method in sampling_method:
            if method == 'uniform':
                train_1d = uniform_sampling(nx, ny, pct)
            elif method == 'lhs':
                train_1d = lhs_sampling(seed, nx, ny, pct)
            else:
                break
            pct = 3
            print(f'sampling method: {method}, number of training points: {len(train_1d)}')
            save_to_pickle(train_1d, f'Dataset/train_{method}_{pct}pct_{seed}.pkl')
            data_to_save = {'train_1d': train_1d}
            scipy.io.savemat(f'./Dataset/train_ij_{method}_{pct}pct_{seed}.mat', data_to_save)
            pct = 2.2
            if method == 'uniform':
                val_1d = uniform_sampling(nx, ny, pct/9)+2
            elif method == 'lhs':
                val_1d = lhs_sampling(seed, nx, ny, pct/9)
            else:
                break
            pct = 3
            print(f'sampling method: {method}, number of validation points: {len(val_1d)}')
            save_to_pickle(val_1d, f'Dataset/val_{method}_{pct}pct_{seed}.pkl')
            data_to_save = {'val_1d': val_1d}
            scipy.io.savemat(f'./Dataset/val_ij_{method}_{pct}pct_{seed}.mat', data_to_save)


            train_2d = convert_to_2d_indices(train_1d, nx, ny)
            val_2d = convert_to_2d_indices(val_1d, nx, ny)
            scatter_points_on_grid(train_2d, val_2d, nx, ny,f'{method}_{seed},{method}_{seed}')
       # """

# nx,ny = 61,61
# train_1d = load_from_pickle('Dataset/train_uniform_3pct_0.pkl')
#
# # save_to_pickle(train_1d, f'Dataset/train_uniform_3pct_0.pkl')
#
# val_1d = load_from_pickle('Dataset/val_lhs_3pct_0.pkl')
#
# # save_to_pickle(train_1d, f'Dataset/val_uniform_3pct_0.pkl')
# idx=0
# train_2d = convert_to_2d_indices(train_1d.squeeze(), nx, ny)
# val_2d = convert_to_2d_indices(val_1d, nx, ny)
# scatter_points_on_grid(train_2d, val_2d, nx, ny,[])
# npv = load_from_pickle(f'Dataset/npv_case{idx}.pkl')
# draw_accuracy_2(npv[val_1d], npv[val_1d], fig_size_cm=10, filename=[])




