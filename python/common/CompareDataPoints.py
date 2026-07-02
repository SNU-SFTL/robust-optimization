import os
import numpy as np
import sys

# 필요 시 Utils 경로 추가 (예: 최상위 폴더에 있을 경우)
# sys.path.append("..")
# from Utils import load_from_pickle

from Utils import load_from_pickle, normalize


def compare_arrays(arr_v3, arr_ro, var_name="Variable", tol=1e-8):
    """
    두 배열(arr_v3, arr_ro)의 shape와 값을 비교하여 완벽히 동일한지 확인합니다.
    tol은 값 비교 시 사용하는 절대/상대 오차 범위입니다. (모두 정수라면 0으로 두어도 됩니다.)

    Returns:
        str: 비교 결과 요약 문자열
    """
    # 먼저 shape 비교
    if arr_v3.shape != arr_ro.shape:
        return (f"[{var_name}] Shape 다른 값!\n"
                f" - EggModel_v3 shape: {arr_v3.shape}\n"
                f" - EggModel_RO shape: {arr_ro.shape}")

    # shape 같다면, 실제 값 비교 (정수형, 실수형 구분 없이)
    # 완벽하게 같은지, 아니면 allclose로 비교할지 결정
    # 여기서는 np.allclose를 사용 (절대/상대 오차 tol, rtol 설정)
    if np.allclose(arr_v3, arr_ro, atol=tol, rtol=1e-5):
        return f"[{var_name}] 모든 값이 동일(또는 오차 범위 내). shape={arr_v3.shape}"
    else:
        # 다를 경우, 어느 정도 차이가 있는지 출력
        diff = np.abs(arr_v3 - arr_ro)
        max_diff = diff.max()
        return (f"[{var_name}] 값이 다릅니다. shape={arr_v3.shape}, max diff={max_diff}")


def safe_load_pickle(file_path):
    """
    주어진 file_path가 존재하면 load_from_pickle 하여 반환,
    아니면 None과 함께 에러 메시지 출력
    """
    if not os.path.isfile(file_path):
        print(f" - [Warning] File not found: {file_path}")
        return None
    return load_from_pickle(file_path)


def compare_data_points(
        point_idx=10,
        ro_model_idx=0,
        eggmodel_v3_dataset_path="EggModel_v3\\Dataset",
        eggmodel_ro_dataset_path="EggModel_RO\\Dataset"
):
    """
    EggModel_v3와 EggModel_RO 각각에서 동일 파일들(loc_egg, npv_egg, tof_egg 등)을
    로드한 뒤, point_idx 위치(0~98)에 해당하는 데이터가 정확히 같은지 비교합니다.

    Args:
        point_idx (int): 비교할 점(0 <= point_idx < 99).
        ro_model_idx (int): EggModel_RO에서 사용할 tof_egg_{ro_model_idx}.pkl 인덱스.
        eggmodel_v3_dataset_path (str): EggModel_v3 안 Dataset 폴더 경로.
        eggmodel_ro_dataset_path (str): EggModel_RO 안 Dataset 폴더 경로.
    """
    print(f"\n===== Compare data for point_idx={point_idx}, ro_model_idx={ro_model_idx+1} =====")

    # -------------------------------------------------------------------------
    # 1) 파일 이름 설정 (사용자가 실제 있는지 확인해야 함)
    #    EggModel_v3 쪽: 예시로 loc_egg.pkl, npv_egg.pkl, tof_egg.pkl
    #    EggModel_RO 쪽: loc_egg.pkl, npv_egg.pkl, tof_egg_{ro_model_idx}.pkl
    #    => 필요 시 pdist, tofi, logperm 등도 추가 가능
    # -------------------------------------------------------------------------
    v3_loc_path = os.path.join(eggmodel_v3_dataset_path, "loc_egg.pkl")
    v3_npv_path = os.path.join(eggmodel_v3_dataset_path, "npv_egg.pkl")
    v3_tof_path = os.path.join(eggmodel_v3_dataset_path, "tof_egg.pkl")
    v3_ij_path = os.path.join(eggmodel_v3_dataset_path, "active_ij_egg.pkl")

    ro_loc_path = os.path.join(eggmodel_ro_dataset_path, "loc_egg.pkl")
    ro_npv_path = os.path.join(eggmodel_ro_dataset_path, "npv_egg.pkl")
    # RO 쪽은 모델 인덱스에 따라 파일명이 달라짐 (tof_egg_{ro_model_idx}.pkl)
    ro_tof_path = os.path.join(eggmodel_ro_dataset_path, f"tof_egg_{ro_model_idx+1}.pkl")
    ro_ij_path = os.path.join(eggmodel_ro_dataset_path, "99points_ij.pkl")

    # -------------------------------------------------------------------------
    # 2) 데이터 불러오기 (존재하지 않을 경우 None)
    # -------------------------------------------------------------------------
    print("\n--- Loading files from EggModel_v3 ---")
    v3_loc_data = safe_load_pickle(v3_loc_path)
    v3_npv_data = safe_load_pickle(v3_npv_path)
    v3_tof_data = safe_load_pickle(v3_tof_path)
    v3_ij_data = safe_load_pickle(v3_ij_path)

    print("\n--- Loading files from EggModel_RO ---")
    ro_loc_data = safe_load_pickle(ro_loc_path)
    ro_npv_data = safe_load_pickle(ro_npv_path)
    ro_npv_data = normalize(ro_npv_data, 2.7e5, 1.1e6)
    ro_tof_data = safe_load_pickle(ro_tof_path)
    ro_ij_data = safe_load_pickle(ro_ij_path)

    # 불러온 데이터가 하나라도 None이면 비교 불가
    if (v3_loc_data is None or v3_npv_data is None or v3_tof_data is None or
            ro_loc_data is None or ro_npv_data is None or ro_tof_data is None):
        print("\n데이터 파일이 존재하지 않아 비교를 중단합니다.")
        return

    # -------------------------------------------------------------------------
    # 3) point_idx 위치의 슬라이스 추출
    #
    #    파일 구조 예시 (수정 필요):
    #    - loc_egg: shape=(99, 1, 60, 60)
    #    - npv_egg: shape=(99,) or (99,1)
    #    - tof_egg: shape=(99, 7, 60, 60)
    # -------------------------------------------------------------------------
    point_ij = ro_ij_data[point_idx]
    v3_idx = np.where((v3_ij_data[:, 0] == point_ij[0]) & (v3_ij_data[:, 1] == point_ij[1]))[0]
    ro_idx = point_idx

    try:
        # loc_egg
        loc_v3_slice = v3_loc_data[v3_idx].squeeze(0)  # (1, 60, 60)...
        loc_ro_slice = ro_loc_data[ro_idx]

        # npv_egg
        npv_v3_slice = v3_npv_data[v3_idx].squeeze(0)  # scalar or shape (1,)
        npv_ro_slice = ro_npv_data[ro_idx, ro_model_idx]

        # tof_egg
        tof_v3_slice = v3_tof_data[v3_idx].squeeze(0)  # (7, 60, 60)...
        tof_ro_slice = np.moveaxis(ro_tof_data[ro_idx],1,2)
    except IndexError as e:
        print(f"\n[Error] ro_idx={ro_idx}가 데이터 범위를 벗어남: {e}")
        return

    # -------------------------------------------------------------------------
    # 4) shape/값 비교
    # -------------------------------------------------------------------------
    print("\n=== Compare loc_egg at point_idx ===")
    print(compare_arrays(loc_v3_slice, loc_ro_slice, var_name="loc_egg"))

    print("\n=== Compare npv_egg at point_idx ===")
    # npv가 scalar(예: shape=())일 수도 있으니 배열로 변환 후 비교
    npv_v3_arr = np.array(npv_v3_slice, ndmin=1)
    npv_ro_arr = np.array(npv_ro_slice, ndmin=1)
    print(compare_arrays(npv_v3_arr, npv_ro_arr, var_name="npv_egg"))

    print("\n=== Compare tof_egg at point_idx ===")
    print(compare_arrays(tof_v3_slice, tof_ro_slice, var_name="tof_egg"))

    print("\nAll comparisons done.\n")


if __name__ == "__main__":
    # 실제 존재하는 경로로 수정 필요!
    # 아래 EggModel_v3/Dataset, EggModel_RO/Dataset이 실제로는
    # Python/EggModel_v3/Dataset 이런 식일 수도 있음.

    # 예시: point_idx=10, ro_model_idx=1
    compare_data_points(
        point_idx=9,  # 0~98 범위에서 원하는 인덱스
        ro_model_idx=0,  # EggModel_RO에서 tof_egg_1.pkl과 비교
        eggmodel_v3_dataset_path="EggModel_v3\\Dataset",
        eggmodel_ro_dataset_path="EggModel_RO\\Dataset"
    )
