import pickle
import matplotlib.pyplot as plt
import numpy as np
import torch
from scipy.spatial import distance_matrix
from scipy.spatial.distance import cdist
import random

def save_to_pickle(data, file_name):
    with open(file_name, 'wb') as f:
        pickle.dump(data, f)


def load_from_pickle(file_name):
    with open(file_name, 'rb') as f:
        data = pickle.load(f)
    return data


def normalize(data, min_val=None, max_val=None):
    if min_val is None:
        min_val = np.min(data)
    if max_val is None:
        max_val = np.max(data)
    return (data - min_val) / (max_val - min_val)


def denormalize(data, min_val, max_val):
    return data * (max_val - min_val) + min_val

def find_indices(ij, points):
    index_map = {tuple(point): idx for idx, point in enumerate(ij)}
    indices = [index_map.get(tuple(p), -1) for p in points]
    return indices


def convert_to_1d_indices(ij, points, nx, ny):
    # Convert 2D coordinates to 1D indices (python indexing to python indexing)
    indices = points[:, 0] * ny + points[:, 1]
    return indices


def convert_to_2d_indices(indices_1d, nx, ny):
    # Convert 1D indices to 2D coordinates (python indexing to python indexing)
    i_coords = indices_1d // ny
    j_coords = indices_1d % ny
    return np.vstack((i_coords, j_coords)).T


def scatter_indices_on_grid(train, test, nx, ny):
    # Convert 1D indices to 2D coordinates
    train_2d = convert_to_2d_indices(train, nx, ny)
    test_2d = convert_to_2d_indices(test, nx, ny)

    # Create a 61x61 background grid
    background = np.zeros((nx, ny))

    # Scatter plot the points
    plt.imshow(background, cmap='gray', extent=[0, nx, 0, ny])
    plt.scatter(train_2d[:, 1], train_2d[:, 0], color='blue', marker='o')
    plt.scatter(test_2d[:, 1], test_2d[:, 0], color='red', marker='o')
    plt.title('Sampled Points on 60x60 Grid')
    plt.xlabel('X-axis')
    plt.ylabel('Y-axis')
    plt.show()


def scatter_points_on_grid(train, test, nx, ny, titlestr=None):
    # Create a 61x61 background grid
    background = np.zeros((nx, ny))

    # Scatter plot the points
    plt.imshow(background, cmap='gray', extent=[0, nx, 0, ny])
    plt.scatter(train[:, 0], train[:, 1], color='blue', marker='o')
    plt.scatter(test[:, 0], test[:, 1], color='red', marker='o')
    if titlestr:
        plt.title(titlestr)
    else:
        plt.title('Sampled Points on 60x60 Grid')
    plt.xlabel('X-axis')
    plt.ylabel('Y-axis')
    plt.gca().invert_yaxis()
    plt.show()


def scatter_points_on_map(mapvalues, active_ij, x, y, title=None, filename=None):
    # Create a background map
    background = np.zeros((nx, ny))

    plt.imshow(mapvalues, cmap='jet')
    plt.colorbar()

    plt.scatter(x, y, color='blue', marker='o')
    plt.title(title)
    plt.xlabel('X-axis')
    plt.ylabel('Y-axis')
    plt.gca().invert_yaxis()
    if title is not None:
        plt.title(title)
    if filename is not None:
        plt.savefig('image/'+filename+'.png')
    plt.show()


def r2_loss(output, target):
    target_mean = torch.mean(target)
    ss_tot = torch.sum((target - target_mean) ** 2)
    ss_res = torch.sum((target - output) ** 2)
    r2 = 1 - ss_res / ss_tot
    return r2


def draw_perm(active_idx, values, nx, ny, title=None, filename=None):
    values_map = np.zeros([nx*ny])
    for idx in range(len(active_idx)):
        values_map[active_idx[idx]] = values[idx]
    plt.imshow(values_map.reshape(nx,ny), cmap='jet')
    plt.colorbar()
    if title is not None:
        plt.title(title)
    if filename is not None:
        plt.savefig(f'image/{filename}.png')
    plt.show()


def draw_npv(npv, title=None, filename=None):
    plt.figure()
    plt.imshow(npv, cmap='jet')
    plt.colorbar()
    #plt.clim(0, 1.2e6)
    if title is not None:
        plt.title(title)
    if filename is not None:
        plt.savefig('image/'+filename+'.png')
    # plt.show()


def draw_accuracy(y_true, y_pred, title=None, filename=None):
    plt.figure()
    plt.scatter(y_true, y_pred, s=1, marker='o')
    plt.plot([min(y_true), max(y_true)], [min(y_true), max(y_true)], color='red')
    plt.xlabel('True Values')
    plt.ylabel('Predicted Values')
    if title is not None:
        plt.title(title)
    if filename is not None:
        plt.savefig('image/'+filename+'.png')
    # plt.show()


def plot_datadistribution(data, title):
    plt.figure(figsize=(6, 6))
    plt.hist(data, bins=50, alpha=0.7, color='blue')
    plt.title(title)
    plt.xlabel('Value')
    plt.ylabel('Frequency')
    plt.grid(True)
    plt.show()


def uniformsample(active_ij, pct):
    # Calculate total number of points to sample based on percentage
    total_active_points = len(active_ij)
    target_points = int(total_active_points * pct / 100)

    # Create a list of sampled points based on the target number
    points_ij = []

    # Calculate grid size for uniform sampling
    grid_size = int(np.sqrt(target_points))  # Number of divisions along one axis

    # Determine the interval between sampled points
    max_i = max(i for i, j in active_ij)
    max_j = max(j for i, j in active_ij)

    step_i = max_i // grid_size if grid_size > 0 else 1
    step_j = max_j // grid_size if grid_size > 0 else 1

    # Generate uniformly spaced points
    for i in range(0, max_i + 1, step_i):
        for j in range(0, max_j + 1, step_j):
            points_ij.append([i, j])

    # Convert to set for easy lookup
    points_set = set((p_i, p_j) for p_i, p_j in points_ij)

    # Find indices in active_ij that match the sampled points
    uniform_1d = [p_idx for p_idx, (i, j) in enumerate(active_ij) if (i, j) in points_set]

    # If we have more points than target, randomly remove excess points
    if len(uniform_1d) > target_points:
        uniform_1d = np.array(uniform_1d)
        remove_indices = np.random.choice(len(uniform_1d), 
                                        size=len(uniform_1d) - target_points, 
                                        replace=False)
        uniform_1d = np.delete(uniform_1d, remove_indices, axis=0)

    return uniform_1d

def uniform_sampling(active_ij, pct, nx=60, ny=60):
    # Calculate total number of points to sample based on percentage
    num_sample_points = int(len(active_ij) * pct / 100)
    interval = int(np.ceil(np.sqrt(100 / pct)))
    # Create a list of sampled points based on the target number
    sampled_points = []

    # Calculate the center points
    center_x = round(nx / 2)
    center_y = round(ny / 2)

    for i in range(0, center_x + 1, interval):
        for j in range(0, center_y + 1, interval):
            points = np.array([
                [center_x + i, center_y + j],
                [center_x - i, center_y + j],
                [center_x + i, center_y - j],
                [center_x - i, center_y - j]
            ])
            for point in points:
                x, y = point
                # Add the adjusted point if it is still valid
                if (x, y) in active_ij and (x, y) not in sampled_points:
                    sampled_points.append((x, y))

            # Append valid points to sampled_points
    uniform_1d = [p_idx for p_idx, (i, j) in enumerate(active_ij) if (i, j) in sampled_points]
    uniform_1d = uniform_1d[0:num_sample_points]
    return uniform_1d

def closest(lst, k):
    return min(range(len(lst)), key=lambda i: abs(lst[i] - k))

def tof_sampling(tof, n_all, pct):
    # TOF-based sampling excluding extreme values
    tof = np.array(tof).flatten()
    sorted_tof = np.sort(tof) 
    cdf = np.cumsum(np.ones_like(sorted_tof)) / len(sorted_tof)

    num_samples = int(n_all * pct / 100 * 0.9)
    intervals = np.linspace(0, 1, num_samples)
    sampled_tof = np.interp(intervals, cdf, sorted_tof)

    plt.figure(figsize=(10, 6))
    plt.plot(sorted_tof, cdf, label="TOF CDF", color="blue")
    plt.xlabel("TOF values")
    plt.ylabel("Cumulative Probability")
    plt.title("CDF of TOF with Sampled TOF values")

    # 샘플링된 TOF 값을 CDF에서 위치 표시
    sampled_indices = []  # 샘플링된 TOF의 인덱스를 저장할 리스트
    for sample in sampled_tof:
        index = np.searchsorted(sorted_tof, sample, side="right") - 1
        cdf_value = cdf[index] if index >= 0 else 0
        plt.plot(sample, cdf_value, 'ro')  # 샘플링된 값을 빨간색 점으로 표시
        sampled_indices.append(index)  # 인덱스를 리스트에 추가

    plt.legend()
    plt.grid()
    plt.show()
    return sampled_indices  # 샘플링된 TOF의 인덱스를 반환

    """Generate 3D points using Halton sequence."""
    samples = []
    for i in range(num_samples):
        x = halton_sequence(i, 2)
        y = halton_sequence(i, 3)
        tof = halton_sequence(i, 5)
        samples.append([x, y, tof])
    return np.array(samples)

def xyz_tof_sampling(active_ij, tof_values, pct):
    """
    Perform uniform grid sampling in normalized x-y-tof space.
    
    Parameters:
    - active_ij: array of [i, j] coordinates (2D array, shape: [N, 2])
    - tof_values: TOF values corresponding to each coordinate (1D array, shape: [N])
    - pct: 전체 포인트 중 샘플링할 비율 (%)
    - num_samples_per_axis: 각 축당 샘플 수
    
    Returns:
    - sampled_indices: indices of sampled points (1D numpy array)
    """
    # Ensure the inputs are numpy arrays
    active_ij = np.asarray(active_ij)
    tof_values = np.asarray(tof_values)
    
    # Normalize the x, y, and tof axes
    normalized_x = normalize(active_ij[:, 0])
    normalized_y = normalize(active_ij[:, 1])
    normalized_tof = np.squeeze(normalize(tof_values))
    
    # Combine normalized coordinates into a single array
    normalized_coords = np.stack([normalized_x, normalized_y, normalized_tof], axis=1)
    
    # Define grid points for uniform sampling
    num_samples_per_axis = int(np.cbrt(len(active_ij) * pct / 100))
    grid_axes = [
        np.linspace(0, 1, num_samples_per_axis),
        np.linspace(0, 1, num_samples_per_axis),
        np.linspace(0, 1, num_samples_per_axis),
    ]
    grid_points = np.array(np.meshgrid(*grid_axes, indexing='ij')).reshape(3, -1).T

    # Find the closest data point to each grid point
    from scipy.spatial import cKDTree
    tree = cKDTree(normalized_coords)
    _, indices = tree.query(grid_points)

    # Return unique indices (remove duplicates)
    sampled_indices = np.unique(indices)

    return sampled_indices

def xygrad_sampling(active_ij, active_idx, tof_values, pct, nx=60, ny=60):
    """
    Perform uniform grid sampling in normalized x-y-gradient space.
    """
    # Create full TOF map and calculate gradients
    gradient_magnitude = calculate_gradients(active_ij, tof_values)
    
    # Normalize the x, y, and tof axes
    normalized_x = normalize(active_ij[:, 0])
    normalized_y = normalize(active_ij[:, 1])
    normalized_grad = np.squeeze(normalize(gradient_magnitude))
    
    # Combine normalized coordinates into a single array
    normalized_coords = np.stack([normalized_x, normalized_y, normalized_grad], axis=1)
    
    # Define grid points for uniform sampling
    num_samples_per_axis = int(np.cbrt(len(active_ij) * pct / 100))
    grid_axes = [
        np.linspace(0, 1, num_samples_per_axis),
        np.linspace(0, 1, num_samples_per_axis),
        np.linspace(0, 1, num_samples_per_axis),
    ]
    grid_points = np.array(np.meshgrid(*grid_axes, indexing='ij')).reshape(3, -1).T

    # Find the closest data point to each grid point
    from scipy.spatial import cKDTree
    tree = cKDTree(normalized_coords)
    _, indices = tree.query(grid_points)

    # Return unique indices (remove duplicates)
    sampled_indices = np.unique(indices)

    return sampled_indices

def lhs_sampling(seed, active_ij, nx, ny, pct):

    import numpy as np
    from pyDOE import lhs
    import random
    random.seed(seed)  # 시드 설정
    np.random.seed(seed)  # 시드 설정
    active_ij = np.array(active_ij)
    active_set = {tuple(point) for point in active_ij}  # set으로 변환해 빠른 검색 지원

    # 샘플 개수 계산 (총 샘플링 개수)
    total_points = len(active_ij)
    num_samples = int(total_points * pct / 100)
    if num_samples < 1:
        raise ValueError("샘플 비율이 너무 낮아 유효한 샘플을 생성할 수 없습니다.")
    
    # 유효 샘플링된 좌표 저장
    sampled_points = set()
    
    # LHS 샘플링 루프
    while len(sampled_points) < num_samples:
        # LHS 샘플 생성 (0~1 범위)
        lhs_samples = lhs(n=2, samples=num_samples, criterion='maximin')

        # 격자 크기(nx, ny)에 맞춰 스케일링
        scaled_samples = lhs_samples * np.array([nx - 1, ny - 1])

        # 스케일링된 샘플을 정수형 좌표로 변환
        scaled_samples = np.round(scaled_samples).astype(int)

        # active_ij에 해당하는 점만 필터링
        valid_points = {tuple(point) for point in scaled_samples if tuple(point) in active_set}

        # 유효한 점 추가 (중복 없이)
        sampled_points.update(valid_points)

        # 유효한 점이 부족할 경우 강제로 종료
        if len(valid_points) == 0:
            raise ValueError("유효한 점이 부족하여 샘플링을 완료할 수 없습니다.")

    # 최종 샘플링된 점 개수 맞추기 (과도하게 뽑힌 경우 조정)
    sampled_points = list(sampled_points)[:num_samples]

    # active_ij에서 샘플링된 좌표의 인덱스 반환
    index_map = {tuple(point): idx for idx, point in enumerate(active_ij)}
    sampled_indices = [index_map[point] for point in sampled_points]

    return sampled_indices

def xytof_lhs(seed, active_ij, tof_values, pct):
    random.seed(seed)  # 시드 설정
    np.random.seed(seed)  # 시드 설정
    # Ensure the inputs are numpy arrays
    active_ij = np.asarray(active_ij)
    tof_values = np.asarray(tof_values)
    
    # Normalize the x, y, and tof axes
    normalized_x = normalize(active_ij[:, 0])
    normalized_y = normalize(active_ij[:, 1])
    normalized_tof = np.squeeze(normalize(tof_values))
    
    # Combine normalized coordinates into a single array
    normalized_coords = np.stack([normalized_x, normalized_y, normalized_tof], axis=1)
    
    # Define grid points for Latin Hypercube Sampling
    from pyDOE import lhs
    num_samples = int(len(active_ij) * pct / 100)
    grid_points = lhs(3, samples=num_samples, criterion='maximin')

    # Find the closest data point to each grid point
    from scipy.spatial import cKDTree
    tree = cKDTree(normalized_coords)
    _, indices = tree.query(grid_points)

    # If the number of unique indices is less than desired, resample
    while len(indices) < num_samples:
        additional_samples = num_samples - len(indices)
        additional_grid_points = lhs(3, samples=additional_samples, criterion='maximin')
        _, additional_indices = tree.query(additional_grid_points)
        indices = np.unique(np.concatenate((indices, additional_indices)))

    return indices[:num_samples]  # 원하는 샘플 수만큼 반환

def xygrad_lhs(seed, active_ij, active_idx, tof_values, pct, nx=60, ny=60):
    random.seed(seed)  # 시드 설정
    np.random.seed(seed)  # 시드 설정
    # Create full TOF map and calculate gradients
    gradient_magnitude = calculate_gradients(active_ij, active_idx, tof_values)
    # gradient_magnitude = gradient_magnitude[active_idx]

    # Normalize the x, y, and tof axes
    normalized_x = normalize(active_ij[:, 0])
    normalized_y = normalize(active_ij[:, 1])
    normalized_grad = np.squeeze(normalize(gradient_magnitude))
    
    # Combine normalized coordinates into a single array
    normalized_coords = np.stack([normalized_x, normalized_y, normalized_grad], axis=1)
    
    # Define grid points for Latin Hypercube Sampling
    from pyDOE import lhs
    num_samples = int(len(active_ij) * pct / 100)
    grid_points = lhs(3, samples=num_samples, criterion='maximin')

    # Find the closest data point to each grid point
    from scipy.spatial import cKDTree
    tree = cKDTree(normalized_coords)
    _, indices = tree.query(grid_points)

    # If the number of unique indices is less than desired, resample
    while len(indices) < num_samples:
        additional_samples = num_samples - len(indices)
        additional_grid_points = lhs(3, samples=additional_samples, criterion='maximin')
        _, additional_indices = tree.query(additional_grid_points)
        indices = np.unique(np.concatenate((indices, additional_indices)))

    return indices[:num_samples]  # 원���는 샘플 수만큼 반환

def simple_gradient_sampling(active_ij, tof_values, n_all, pct, nx=60, ny=60):
    # Create TOF map
    tof_map = np.zeros((nx, ny))
    for idx, (i, j) in enumerate(active_ij):
        tof_map[i, j] = tof_values[idx]
    
    # Calculate gradients
    gradient_x = np.gradient(tof_map, axis=0)
    gradient_y = np.gradient(tof_map, axis=1)
    gradient_magnitude = np.sqrt(gradient_x**2 + gradient_y**2)
    
    # Get gradient values at active points
    gradient_values = np.array([gradient_magnitude[i, j] for i, j in active_ij])
    
    # Calculate sampling parameters
    n_train = int(n_all * pct / 100 * 0.9)
    sorted_indices = np.argsort(gradient_values)
    sorted_grad = gradient_values[sorted_indices]
    cdf = np.linspace(1 / len(sorted_grad), 1, len(sorted_grad))
    
    # Sample based on uniform distribution over CDF
    sample_positions = np.linspace(0, 1, n_train, endpoint=False) + (0.5 / n_train)
    sampled_indices = []
    for pos in sample_positions:
        idx = np.searchsorted(cdf, pos, side='right') - 1
        sampled_indices.append(sorted_indices[idx])
    
    # Visualization
    plt.figure(figsize=(10, 6))
    plt.plot(sorted_grad, cdf, label="Gradient CDF", color="blue")
    plt.xlabel("Gradient values")
    plt.ylabel("Cumulative Probability")
    plt.title("CDF of Gradient with Sampled values")
    
    for idx in sampled_indices:
        gradient_value = gradient_values[idx]
        cdf_value = cdf[np.where(sorted_grad == gradient_value)[0][0]]
        plt.plot(gradient_value, cdf_value, 'ro', label="Sampled Point" if idx == sampled_indices[0] else "")
    
    plt.legend()
    plt.grid()
    plt.show()
    
    return sampled_indices  # 샘플링된 gradient 인덱스를 반환

def gradient_sampling(active_ij, tof_values, pct, nx=60, ny=60, min_prob=0.2):
    """
    Gradient-based sampling with distance penalty.
    
    Parameters:
    - active_ij: array of [i,j] coordinates
    - tof_values: TOF values corresponding to each coordinate
    - pct: percentage of total points to sample
    - nx, ny: grid dimensions
    - min_prob: minimum probability for any point to be selected (0 to 1)
    - distance_weight: weight for distance penalty (higher values increase spread)
    """
    total_points = len(active_ij)
    n_samples = int(total_points * pct / 100)
    
    # Create full TOF map and calculate gradients
    tof_map = np.zeros((nx, ny))
    for idx, (i, j) in enumerate(active_ij):
        tof_map[i, j] = tof_values[idx]
    
    gradient_x = np.gradient(tof_map, axis=0)
    gradient_y = np.gradient(tof_map, axis=1)
    gradient_magnitude = np.sqrt(gradient_x**2 + gradient_y**2)
    
    # Get gradient values and create initial probabilities
    gradient_values = np.array([gradient_magnitude[i, j] for i, j in active_ij])
    
    # Normalize gradient values
    if np.max(gradient_values) > 0:
        gradient_values = gradient_values / np.max(gradient_values)
    
    # Sequential sampling with enhanced distance penalty
    sampled_indices = []
    remaining_indices = list(range(len(active_ij)))
    
    min_distance_threshold = 2.5  # 최소 거리 기준
    max_attempts = 10  # 최대 시도 횟수
    
    while len(sampled_indices) < n_samples:
        if sampled_indices:
            for _ in range(max_attempts):
                # 확률 계산 및 샘플링
                prob = (1 - min_prob) * gradient_values[remaining_indices] + min_prob
                prob /= prob.sum()
                idx = np.random.choice(remaining_indices, size=1, p=prob)[0]
                
                # 거리 계산 (벡터화된 연산)
                distances = np.linalg.norm(
                    active_ij[sampled_indices] - active_ij[idx], axis=1
                )
                
                # 모든 거리가 threshold보다 크면 채택
                if np.all(distances > min_distance_threshold):
                    sampled_indices.append(idx)
                    remaining_indices.remove(idx)
                    break
            else:  # max_attempts 동안 적절한 점을 찾지 못한 경우
                # 남은 점들 중 가장 먼 점 선택 (벡터화된 연산)
                distances = cdist(
                    active_ij[remaining_indices], 
                    active_ij[sampled_indices]
                ).min(axis=1)
                best_idx = remaining_indices[np.argmax(distances)]
                sampled_indices.append(best_idx)
                remaining_indices.remove(best_idx)
        else:
            # 첫 점 선택
            prob = (1 - min_prob) * gradient_values + min_prob
            prob /= prob.sum()
            idx = np.random.choice(remaining_indices, size=1, p=prob)[0]
            sampled_indices.append(idx)
            remaining_indices.remove(idx)
    
    sampled_indices = np.array(sampled_indices)
    
    # Visualization
    plt.figure(figsize=(5, 5))
    plt.imshow(tof_map, cmap='jet')
    plt.colorbar()
    sampled_points = active_ij[sampled_indices]
    plt.scatter(sampled_points[:,1], sampled_points[:,0], 
               c='red', s=20, alpha=0.6, label='Sampled points')
    plt.title(f'Sampled Points ({pct}% = {n_samples} points)')
    plt.legend()
    
    plt.tight_layout()
    plt.show()
    
    return sampled_indices

def gradient_sampling_optimized(active_ij, tof_values, pct, nx=60, ny=60, min_prob=0.2, distance_weight=2.0):
    """
    Optimized gradient-based sampling with distance penalty.
    
    Parameters:
    - active_ij: array of [i,j] coordinates
    - tof_values: TOF values corresponding to each coordinate
    - pct: percentage of total points to sample
    - nx, ny: grid dimensions
    - min_prob: minimum probability for any point to be selected (0 to 1)
    - distance_weight: weight for distance penalty (higher values increase spread)
    """
    total_points = len(active_ij)
    n_samples = int(total_points * pct / 100)
    
    # Create full TOF map and calculate gradients
    tof_map = np.zeros((nx, ny))
    for idx, (i, j) in enumerate(active_ij):
        tof_map[i, j] = tof_values[idx]
    
    gradient_x = np.gradient(tof_map, axis=0)
    gradient_y = np.gradient(tof_map, axis=1)
    gradient_magnitude = np.sqrt(gradient_x**2 + gradient_y**2)
    
    # Get gradient values and create initial probabilities
    gradient_values = np.array([gradient_magnitude[i, j] for i, j in active_ij])
    
    # Normalize gradient values
    if np.max(gradient_values) > 0:
        gradient_values = gradient_values / np.max(gradient_values)
    
    # Precompute distance matrix
    distance_matrix = np.linalg.norm(active_ij[:, None, :] - active_ij[None, :, :], axis=2)
    
    # Sequential sampling with distance-aware probabilities
    sampled_indices = []
    remaining_indices = list(range(len(active_ij)))
    
    while len(sampled_indices) < n_samples:
        if sampled_indices:
            # Calculate distances from already sampled points
            distances = distance_matrix[remaining_indices][:, sampled_indices].min(axis=1)
            distance_weights = np.exp(-distances / distance_weight)  # Distance penalty

            # Combine gradient values and distance weights into probabilities
            prob = gradient_values[remaining_indices] * distance_weights
            prob = (1 - min_prob) * prob + min_prob
        else:
            # Initial sampling based purely on gradient values
            prob = gradient_values[remaining_indices]
            prob = (1 - min_prob) * prob + min_prob
        
        # Normalize probabilities to sum to 1
        prob = prob / prob.sum()
        
        # Sample one index
        idx = np.random.choice(remaining_indices, size=1, p=prob)[0]
        sampled_indices.append(idx)
        remaining_indices.remove(idx)
    
    return np.array(sampled_indices)

def calculate_gradients(active_ij, active_idx, tof_values, nx=60, ny=60):
    # Create full TOF map
    tof_map = np.zeros((nx, ny))
    for idx, (i, j) in enumerate(active_ij):
        tof_map[i, j] = tof_values[idx]
    
    # Calculate gradients in the east-west (x) direction
    grad_east = np.abs(np.roll(tof_map, -1, axis=1) - tof_map)  # n+1 - n
    grad_west = np.abs(tof_map - np.roll(tof_map, 1, axis=1))  # n - n-1
    gradient_x = np.minimum(grad_east, grad_west)  # 동서 방향의 작은 값 선택

    # Calculate gradients in the north-south (y) direction
    grad_north = np.abs(np.roll(tof_map, 1, axis=0) - tof_map)  # n - n-1
    grad_south = np.abs(tof_map - np.roll(tof_map, -1, axis=0))  # n+1 - n
    gradient_y = np.minimum(grad_north, grad_south)  # 남북 방향의 작은 값 선택

    # Calculate the final gradient magnitude using the root mean square
    gradient_magnitude = np.sqrt((gradient_x**2 + gradient_y**2) / 2)
    # plt.imshow(gradient_magnitude, cmap='viridis')  # 수정: grad_map을 이미지로 표시
    # plt.colorbar() 
    # plt.show()
    gradient_magnitude = gradient_magnitude.reshape(nx*ny, 1)
    gradient_magnitude = gradient_magnitude[active_idx]

    return gradient_magnitude

def cumgrad_sampling(active_ij, active_idx, tof_values, n_all, pct, nx=60, ny=60):

    gradient_values = calculate_gradients(active_ij, active_idx, tof_values) # active gradients
    sorted_indices = np.array(sorted(range(len(gradient_values)), key=lambda i: (gradient_values[i], i))) # 정렬시 인덱스 2601 중 몇번째인지
    c_gradient = np.cumsum(gradient_values[sorted_indices]) # 큰값이 더 커지도록 계산
    c_gradient = normalize(c_gradient) # 0과 1 사이로 스케일링
    # Calculate sampling parameters
    n_sample = int(n_all * pct / 100 * 0.9)
    sample_values = np.linspace(0, 1, n_sample) # 0과 1사이에서 균등 샘플링
    indices = np.searchsorted(c_gradient, sample_values) # c_gradient에서 sample_values와 비슷한 값 인덱스 찾기 - 정렬된것들 중 몇번째인지
    sampled_indices = sorted_indices[indices[:]]
    
    return sampled_indices  # 샘플링된 gradient 인덱스를 반환

def contour_sampling(active_ij, values, n_all, pct, nx=60, ny=60):
    value_map = np.zeros((nx, ny))
    for idx, (i, j) in enumerate(active_ij):
        value_map[i, j] = values[idx]
    
    x = range(60)
    y = range(60)
    X, Y = np.meshgrid(x, y)
    Z = value_map

    contour = plt.contour(X, Y, Z, levels=4, colors='black')  # 등고선
    contourf = plt.contourf(X, Y, Z, levels=4, cmap='viridis')  # 색상이 있는 등고선
    plt.colorbar(contourf)  # 색상바 추가
    plt.title("Contour")
    plt.xlabel("X축")
    plt.ylabel("Y축")
    plt.show()
    
    # 샘플링할 총 점 개수
    num_samples = int(n_all * pct / 100)

    # 모든 등고선의 점을 하나의 리스트로 합치기
    all_points = np.array(active_ij)
    active_set = {tuple(point) for point in all_points}  # active_ij를 set으로 변환하여 빠른 검색 지원

    # 유효한 점 필터링
    valid_points = [point for point in all_points if tuple(point) in active_set]
    if not valid_points:
        raise ValueError("No valid points to sample from.")

    sampled_indices = set()

    while len(sampled_indices) < num_samples:
        if not valid_points:
            raise ValueError("Not enough valid points to sample the required number of indices.")

        # 샘플링
        sampled_points = random.sample(valid_points, min(num_samples - len(sampled_indices), len(valid_points)))
        indices = find_indices(active_ij, sampled_points)

        # 유효한 인덱스 추가 및 중복 제거
        valid_indices = [idx for idx in indices if idx != -1 and idx not in sampled_indices]
        sampled_indices.update(valid_indices)

        # 선택된 점을 valid_points에서 제거
        valid_points = [point for point in valid_points if tuple(point) not in {tuple(active_ij[idx]) for idx in valid_indices}]

    # 최종 결과를 리스트로 변환
    sampled_indices = list(sampled_indices)
    return sampled_indices

if __name__ == '__main__':
    nx, ny = 60, 60
    active_ij = load_from_pickle(f'Dataset/active_ij_egg.pkl')
    active_idx = load_from_pickle(f'Dataset/active_idx.pkl')
    n_all = len(active_idx)
    TOFI = load_from_pickle(f'Dataset/tofi_egg.pkl')

    pct = 3

    train_1d = cumgrad_sampling(active_ij, active_idx, TOFI, n_all, pct)
    val_1d = cumgrad_sampling(active_ij, active_idx, TOFI, n_all, pct*0.15)
    train_2d = active_ij[train_1d[:], :]
    val_2d = active_ij[val_1d[:], :]
    scatter_points_on_grid(train_2d, val_2d, nx, ny)
