import os
import pickle
import numpy as np
import scipy.io

def convert_pkl_to_mat(folder_path):
    # mat 폴더 생성 (없으면)
    mat_folder = os.path.join(folder_path, "mat")
    os.makedirs(mat_folder, exist_ok=True)

    # 모든 pkl 파일 처리
    for filename in os.listdir(folder_path):
        if filename.endswith(".pkl"):
            pkl_path = os.path.join(folder_path, filename)

            # pkl 파일 열기
            with open(pkl_path, 'rb') as f:
                data = pickle.load(f)

            # 확인: data는 numpy array여야 함
            if not isinstance(data, np.ndarray):
                print(f"[Warning] {filename} is not a numpy array. Skipped.")
                continue

            # mat 파일로 저장
            mat_filename = os.path.splitext(filename)[0] + ".mat"
            mat_path = os.path.join(mat_folder, mat_filename)

            scipy.io.savemat(mat_path, {'data': data})

            print(f"[Done] {filename} → mat/{mat_filename}")

# 사용 예시
folder = './Dataset'  # 여기에 폴더 경로 입력
convert_pkl_to_mat(folder)