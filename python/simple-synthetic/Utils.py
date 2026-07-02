import pickle
import matplotlib.pyplot as plt
import numpy as np
import torch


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


def convert_to_1d_indices(points, nx, ny):
    # Convert 2D coordinates to 1D indices
    indices = points[:, 0] * ny + points[:, 1]
    return indices


def convert_to_2d_indices(indices_1d, nx, ny):
    # Convert 1D indices to 2D coordinates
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
    plt.title('Sampled Points on 61x61 Grid')
    plt.xlabel('X-axis')
    plt.ylabel('Y-axis')
    plt.show()


def r2_loss(output, target):
    target_mean = torch.mean(target)
    ss_tot = torch.sum((target - target_mean) ** 2)
    ss_res = torch.sum((target - output) ** 2)
    r2 = 1 - ss_res / ss_tot
    return r2


def draw_npv(npv, title=None):
    plt.imshow(npv, cmap='jet')
    plt.colorbar()
    if title is not None:
        plt.title(title)
    plt.show()

def draw_npv_2(npv, title=None, filename=None, font_size=18, fig_size_cm=4, dpi=300):
    # cm to inches
    cm2inch = 1 / 2.54
    fig, ax = plt.subplots(figsize=(fig_size_cm * cm2inch, fig_size_cm * cm2inch))

    # Font setting
    plt.rcParams['font.family'] = 'Times New Roman'
    plt.rcParams['font.size'] = font_size

    # Plot image
    im = ax.imshow(npv, cmap='jet')
    cbar = plt.colorbar(im, ax=ax, fraction=0.046, pad=0.04)
    cbar.ax.tick_params(labelsize=font_size)

    if title:
        ax.set_title(title, fontname='Times New Roman', fontsize=font_size)

    # Turn off axis ticks
    ax.set_xticks([])
    ax.set_yticks([])

    # Tight layout and save if needed
    fig.tight_layout()
    if filename:
        fig.savefig(filename, dpi=dpi, bbox_inches='tight')
    plt.show()

def draw_accuracy(y_true, y_pred, title=None):
    plt.scatter(y_true, y_pred, s=1, marker='o')
    plt.plot([min(y_true), max(y_true)], [min(y_true), max(y_true)], color='red')
    plt.xlabel('True Values')
    plt.ylabel('Predicted Values')
    if title is not None:
        plt.title(title)
    plt.show()


import matplotlib.pyplot as plt
from sklearn.metrics import r2_score

def draw_accuracy_2(
        y_true,
        y_pred,
        title=None,
        filename=None,
        font_size=18,  # soft‐coded font size
        fig_size_cm=4,  # soft‐coded figure size in cm
        dpi=300  # soft‐coded resolution
):
    """
    Scatter plot of true vs predicted with 1:1 line.
    """
    # Convert cm to inches
    cm2inch = 1 / 2.54
    fig, ax = plt.subplots(
        figsize=(fig_size_cm * cm2inch, fig_size_cm * cm2inch)
    )
    # Apply font settings
    plt.rc('font', family='Times New Roman', size=font_size)

    # Plot
    ax.scatter(y_true/1e6, y_pred/1e6, s=1, marker='o', linewidths=1)
    mn, mx = min(y_true/1e6), max(y_true/1e6)
    ax.plot([mn, mx], [mn, mx], color='red', linewidth=1.0)

    # Labels & title
    ax.set_xlabel('True Values [MM$]', fontname='Times New Roman', fontsize=font_size)
    ax.set_ylabel('Predicted Values [MM$]', fontname='Times New Roman', fontsize=font_size)

    if title:
        ax.set_title(title, fontname='Times New Roman', fontsize=font_size)
    ax.grid(True, linestyle='--', linewidth=0.5, alpha=0.7)
    fig.tight_layout()

    # R² 계산 및 좌상단 텍스트로 삽입
    r2 = r2_score(y_true, y_pred)
    ax.text(
        0.02, 0.95, f"$R^2$ = {r2:.3f}",
        transform=ax.transAxes,
        fontsize=font_size,
        verticalalignment='top',
        fontname='Times New Roman'
    )
    # Save if requested
    if filename:
        fig.savefig(
            filename,
            dpi=dpi,
            bbox_inches='tight'
        )
    plt.show()
def plot_datadistribution(data, title):
    plt.figure(figsize=(6, 6))
    plt.hist(data, bins=50, alpha=0.7, color='blue')
    plt.title(title)
    plt.xlabel('Value')
    plt.ylabel('Frequency')
    plt.grid(True)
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
        plt.title(f'Sampled Points on {nx}x{ny} Grid')
    plt.xlabel('X-axis')
    plt.ylabel('Y-axis')
    plt.gca().invert_yaxis()
    plt.show()

def uniform_sampling(nx, ny, sample_percent):
    num_sample_points = round(nx * ny * sample_percent / 100)

    # Determine the interval for sampling
    interval = int(np.floor(np.sqrt(100 / sample_percent)))

    # Calculate the center points
    center_x = round(nx / 2)
    center_y = round(ny / 2)

    # Sample points symmetrically around the center
    sampled_points = []  # Initialize sampled points list

    for i in range(0, center_x + 1, interval):
        for j in range(0, center_y + 1, interval):
            points = np.array([
                [center_x + i, center_y + j],
                [center_x - i, center_y + j],
                [center_x + i, center_y - j],
                [center_x - i, center_y - j]
            ])

            # Adjust boundary points and add to valid_points
            for point in points:
                x, y = point

                # Adjust x, y if it is near the boundary
                if abs(x) <= 3:  # Close to the left boundary
                    x = 0
                elif abs(x - nx) <= 3:  # Close to the right boundary
                    x = nx - 1
                if abs(y) <= 3:  # Close to the bottom boundary
                    y = 0
                elif abs(y - ny) <= 3:  # Close to the top boundary
                    y = ny - 1

                # Add the adjusted point if it is still valid
                if 0 <= x < nx and 0 <= y < ny and (x, y) not in sampled_points:
                    sampled_points.append((x,y))

            # Append valid points to sampled_points
    sampled_points = sampled_points[0:num_sample_points]
    sampled_indices = convert_to_1d_indices(np.array(sampled_points), nx, ny)

    return sampled_indices


def lhs_sampling(seed, nx, ny, pct):
    from pyDOE import lhs
    import random
    random.seed(seed)
    np.random.seed(seed)

    # 샘플 개수 계산 (총 샘플링 개수)
    total_points = nx * ny
    num_samples = int(total_points * pct / 100)

    # 유효 샘플링된 좌표 저장
    sampled_points = set()

    # LHS 샘플 생성 (0~1 범위), 처음부터 1.5배 생성
    lhs_samples = lhs(n=2, samples=int(num_samples*1.5), criterion='maximin')

    # 격자 크기(nx, ny)에 맞춰 스케일링 후 정수형 좌표로 변환
    scaled_samples = lhs_samples * np.array([nx - 1, ny - 1])
    scaled_samples = np.round(scaled_samples).astype(int)

    # 유효한 점 추가 (중복 없이)
    valid_points = {tuple(point) for point in scaled_samples if 0 <= point[0] < nx and 0 <= point[1] < ny}
    sampled_points.update(valid_points)

    # 최종 샘플링된 점 개수 맞추기 (과도하게 뽑힌 경우 조정)
    sampled_points = list(sampled_points)[:num_samples]

    # 샘플링된 좌표의 인덱스 반환
    sampled_indices = convert_to_1d_indices(np.array(sampled_points), nx, ny)  # numpy 배열�� 변환

    return sampled_indices


if __name__ == '__main__':
    nx, ny = 61, 61
    sample_percent = 2
    all_ij = np.array([[i, j] for i in range(1, nx+1) for j in range(1, ny+1)])
    train_1d = uniform_sampling(nx, ny, sample_percent)

    # Scatter plot the points
    scatter_indices_on_grid(train_1d, np.array([0, 1, 62, 123, 3720]), nx, ny)