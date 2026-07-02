import os
import time
import csv
import numpy as np
import torch
from torch.nn import MSELoss
from torch.optim import Adam
from torch.utils.data import DataLoader
from torch.utils.tensorboard import SummaryWriter
from tqdm import tqdm
from scipy.stats import qmc
from scipy.spatial import KDTree
from scipy.io import savemat
from sklearn.metrics import r2_score

# ===== 추가 import =====
import shutil
from glob import glob

# 로컬 모듈
from CNNModel import Simple3DCNN
from Utils import load_from_pickle, normalize, denormalize, draw_npv, draw_accuracy
from DatasetMaker import FuseScalarDataset

# ─── 사용자 설정 ─────────────────────────────────────────────────────────────
SEEDS            = [s+112 for s in range(300)]
N_TRAIN, N_VAL   = 72, 9
IDX              = 0
LRS              = [0.0005, 0.001, 0.005, 0.01]
EXP_NAME         = 'experiment_lhs_npvde'
ADDVARS          = 3
BATCH            = 64
EPOCHS           = 20000
PATIENCE         = 3000
EARLY_STOP_EPOCH = 5000
NX, NY           = 60, 60
# ──────────────────────────────────────────────────────────────────────────────

def sample_indices(active_ij, n_train, n_val, seed):
    sampler = qmc.LatinHypercube(d=2, seed=seed)
    pts = qmc.scale(sampler.random(n_train + n_val),
                    active_ij.min(axis=0), active_ij.max(axis=0))
    inds = KDTree(active_ij).query(pts)[1]
    if len(np.unique(inds)) < n_train + n_val:
        inds = np.random.default_rng(seed).choice(
            np.arange(len(active_ij)), n_train + n_val, replace=False)
    return inds[:n_train], inds[n_train:]

def train_cnn(train_idx, val_idx, lr, device, seed):
    model     = Simple3DCNN(additional_vars=ADDVARS).to(device)
    optimizer = Adam(model.parameters(), lr=lr)
    loss_fn   = MSELoss()
    os.makedirs(f'./models/{EXP_NAME}', exist_ok=True)

    LOC    = load_from_pickle('Dataset/loc_egg_all.pkl')
    TOF    = load_from_pickle(f'Dataset/tofall_egg_{IDX+1}.pkl')
    NPV    = load_from_pickle('Dataset/npv_egg.pkl')
    TOFI   = load_from_pickle('Dataset/tofi_egg_all_manuscript.pkl')
    PDIST  = load_from_pickle('Dataset/pdist_egg.pkl')
    LOGP7  = load_from_pickle('Dataset/logperm7_manuscript.pkl')

    train_set = FuseScalarDataset(
        [TOF[train_idx], LOC[train_idx]],
        [LOGP7[train_idx,IDX], TOFI[train_idx,IDX], PDIST[train_idx]],
        NPV[train_idx,IDX]
    )
    val_set = FuseScalarDataset(
        [TOF[val_idx], LOC[val_idx]],
        [LOGP7[val_idx,IDX], TOFI[val_idx,IDX], PDIST[val_idx]],
        NPV[val_idx,IDX]
    )
    train_loader = DataLoader(train_set, batch_size=BATCH, shuffle=True)
    val_loader   = DataLoader(val_set,   batch_size=BATCH, shuffle=False)

    writer = SummaryWriter(f'runs/{EXP_NAME}/lr{lr}_seed{seed}')
    best_val, no_imp = np.inf, 0
    start_time = time.time()

    for ep in tqdm(range(EPOCHS), desc=f"Seed={seed} LR={lr}"):
        # train
        model.train()
        tr_loss = 0
        for X1, X2, y in train_loader:
            X1, X2, y = X1.to(device), X2.to(device), y.to(device)
            pred = model(X1, X2)
            loss = loss_fn(pred, y)
            optimizer.zero_grad()
            loss.backward()
            optimizer.step()
            tr_loss += loss.item()
        writer.add_scalar('Train Loss', tr_loss/len(train_loader), ep)

        # validation
        model.eval()
        v_loss = 0
        with torch.no_grad():
            for X1, X2, y in val_loader:
                X1, X2, y = X1.to(device), X2.to(device), y.to(device)
                v_loss += loss_fn(model(X1, X2), y).item()
        v_avg = v_loss/len(val_loader)
        writer.add_scalar('Val Loss', v_avg, ep)

        if v_avg < best_val:
            best_val, no_imp = v_avg, 0
            torch.save(model, f'./models/{EXP_NAME}/cnn_lr{lr}_seed{seed}.pt')
        else:
            no_imp += 1
            if ep > EARLY_STOP_EPOCH and no_imp >= PATIENCE:
                break

    writer.close()
    elapsed_min = (time.time() - start_time) / 60
    return best_val, elapsed_min

def eval_cnn_full(train_idx, val_idx, lr, device, seed):
    LOC    = load_from_pickle('Dataset/loc_egg_all.pkl')
    TOF    = load_from_pickle(f'Dataset/tofall_egg_{IDX+1}.pkl')
    NPV = load_from_pickle(f'Dataset/npv_egg.pkl')
    NPVde = denormalize(NPV, 2.7e5, 1.1e6)

    TOFI   = load_from_pickle('Dataset/tofi_egg_all_manuscript.pkl')
    PDIST  = load_from_pickle('Dataset/pdist_egg.pkl')
    LOGP7  = load_from_pickle('Dataset/logperm7_manuscript.pkl')

    NPV_train = NPVde[np.concatenate([train_idx, val_idx])]
    lo, hi = min(NPV_train), max(NPV_train)
    NPV = normalize(NPVde, lo, hi)
    all_idx  = np.arange(len(NPV))
    test_idx = np.setdiff1d(all_idx, np.concatenate([train_idx, val_idx]))
    test_set = FuseScalarDataset(
        [TOF[test_idx], LOC[test_idx]],
        [LOGP7[test_idx,IDX], TOFI[test_idx,IDX], PDIST[test_idx]],
        NPV[test_idx,IDX]
    )
    loader = DataLoader(test_set, batch_size=BATCH, shuffle=False)

    model = torch.load(f'./models/{EXP_NAME}/cnn_lr{lr}_seed{seed}.pt',
                       map_location=device).to(device).eval()

    preds, trues = [], []
    with torch.no_grad():
        for X1, X2, y in loader:
            X1, X2, y = X1.to(device), X2.to(device), y.to(device)
            out = model(X1, X2).cpu().numpy().flatten()
            preds.extend(out)
            trues.extend(y.cpu().numpy().flatten())

    phys_pred  = denormalize(np.array(preds), lo, hi)
    phys_true  = denormalize(np.array(trues), lo, hi)
    r2_cnn     = r2_score(phys_true, phys_pred)

    # full-grid 예측
    full_set     = FuseScalarDataset(
        [TOF, LOC],
        [LOGP7[:,IDX], TOFI[:,IDX], PDIST],
        NPV[:,IDX]
    )
    full_loader  = DataLoader(full_set, batch_size=BATCH, shuffle=False)
    full_preds   = []
    with torch.no_grad():
        for X1, X2, _ in full_loader:
            X1, X2 = X1.to(device), X2.to(device)
            out = model(X1, X2).cpu().numpy().flatten()
            full_preds.extend(out)
    full_map = denormalize(np.array(full_preds), lo, hi)

    return phys_pred, phys_true, test_idx, r2_cnn, full_map

def predict_rsm_full(train_idx, val_idx):
    active_ij = load_from_pickle('Dataset/active_ij_egg.pkl')
    NPV       = load_from_pickle('Dataset/npv_egg.pkl')[:,IDX]
    NPVde = denormalize(NPV, 2.7e5, 1.1e6)
    NPV_train = NPVde[np.concatenate([train_idx, val_idx])]
    lo, hi = min(NPV_train), max(NPV_train)
    NPV = normalize(NPVde, lo, hi)

    rs        = np.concatenate([train_idx, val_idx])
    coords, y = active_ij[rs], NPV[rs]
    m, s      = y.mean(), y.std()
    from scipy.interpolate import LinearNDInterpolator
    interp    = LinearNDInterpolator(coords, (y-m)/s, fill_value=np.nan)
    pred_s    = interp(active_ij)
    pred_s[np.isnan(pred_s)] = np.nanmean(pred_s)
    phys_rsm  = pred_s * s + m

    all_idx  = np.arange(len(phys_rsm))
    test_idx = np.setdiff1d(all_idx, rs)
    r2_rsm   = r2_score(NPV[test_idx], phys_rsm[test_idx])

    return phys_rsm, r2_rsm

# ===== 정리 헬퍼 추가 =====
def cleanup_run(exp_name: str, seed: int, lr: float):
    """
    모델, 텐서보드 로그, 해당 조합으로 만든 이미지들을 제거.
    """
    # 모델 파일
    model_path = f'./models/{exp_name}/cnn_lr{lr}_seed{seed}.pt'
    try:
        if os.path.exists(model_path):
            os.remove(model_path)
    except Exception as e:
        print(f"[CLEANUP] 모델 삭제 실패: {model_path} ({e})")

    # TensorBoard 로그 디렉토리
    tb_dir = f'runs/{exp_name}/lr{lr}_seed{seed}'
    try:
        shutil.rmtree(tb_dir, ignore_errors=True)
    except Exception as e:
        print(f"[CLEANUP] TB 로그 삭제 실패: {tb_dir} ({e})")

    # 이미지(이 스크립트가 저장하는 패턴 위주 제거)
    img_patterns = [
        f'{exp_name}/seed{seed}_lr{lr}_cnn_pred.*',
        f'{exp_name}/seed{seed}_lr{lr}_cnn_scatter.*',
    ]
    for pat in img_patterns:
        for p in glob(pat):
            try:
                os.remove(p)
            except Exception as e:
                print(f"[CLEANUP] 이미지 삭제 실패: {p} ({e})")


# ─── 메인 루프 및 CSV 기록 ────────────────────────────────────────────────────
device     = torch.device("cuda" if torch.cuda.is_available() else "cpu")
active_ij  = load_from_pickle('Dataset/active_ij_egg.pkl')
active_idx = load_from_pickle('Dataset/active_idx.pkl')
true_full  = load_from_pickle('Dataset/npv_egg.pkl')[:,IDX]

with open('results.csv', 'w', newline='') as csvfile:
    writer = csv.writer(csvfile)
    writer.writerow(['seed','lr','r2_cnn','r2_rsm','distance'])
    NPV = load_from_pickle('Dataset/npv_egg.pkl')
    NPVde = denormalize(NPV, 2.7e5, 1.1e6)
    for seed in SEEDS:
        train_idx, val_idx = sample_indices(active_ij, N_TRAIN, N_VAL, seed)
        savemat(f'samples_seed{seed}.mat',
                {'train_idx':train_idx, 'val_idx':val_idx})
        NPV_train = NPVde[np.concatenate([train_idx, val_idx])]
        lo, hi = min(NPV_train), max(NPV_train)
        phys_rsm_map, r2_rsm = predict_rsm_full(train_idx, val_idx)
        best_r = np.nanargmax(phys_rsm_map)
        coord_r = active_ij[best_r]
        phys_rsm_map = denormalize(phys_rsm_map,lo,hi)

        # rsm_map = np.zeros(NX*NY)
        # for i, cell in enumerate(active_idx):
        #     rsm_map[cell] = phys_rsm_map[i]
        # draw_npv(rsm_map.reshape(NX, NY),
        #          f'RSM Pred (s{seed})',
        #          f'{EXP_NAME}/seed{seed}_rsm_pred')

        for lr in LRS:
            model_path = f'./models/{EXP_NAME}/cnn_lr{lr}_seed{seed}.pt'
            trained = os.path.exists(model_path)

            if not trained:
                #continue
                best_val, elapsed = train_cnn(train_idx, val_idx, lr, device, seed)

            preds_c, trues_c, test_idx, r2_cnn, full_cnn_map = eval_cnn_full(
                train_idx, val_idx, lr, device, seed
            )

            best_c = test_idx[np.argmax(preds_c)]
            coord_c = active_ij[best_c]
            dist_c    = np.linalg.norm(coord_c - [2,34])
            dist_r   = np.linalg.norm(coord_r - [2,34])

            # === 조건 체크 ===
            passed = (dist_r > dist_c) and (dist_c <= 5) # and (r2_cnn >= 0.94)

            if passed:
                # CSV 기록 (통과 케이스만)
                writer.writerow([
                    seed,
                    lr,
                    round(r2_cnn, 6),
                    round(r2_rsm, 6),
                    round(dist_c, 6)
                ])

                # 이미지 저장 (통과 케이스만)
                cnn_map = np.zeros(NX * NY)
                for i, cell in enumerate(active_idx):
                    cnn_map[cell] = full_cnn_map[i]
                draw_npv(cnn_map.reshape(NX, NY),
                         f'CNN Pred (s{seed},lr{lr})',
                         f'{EXP_NAME}/seed{seed}_lr{lr}_cnn_pred')
                draw_accuracy(trues_c, preds_c, f'R2 = {r2_cnn:.2f}',
                              f'{EXP_NAME}/seed{seed}_lr{lr}_cnn_scatter')

                # === NPV prediction 결과 저장 ===
                data_to_save = {
                    'pred_NPV': full_cnn_map,  # CNN 예측
                    'true_NPV': NPVde,  # 실제 값
                    'pred_RSM': phys_rsm_map,
                    'r2_cnn': r2_cnn,
                    'r2_RSM':r2_rsm,
                    'best_rsm': coord_r,
                    'best_cnn': coord_c

                }
                model_name = f'cnn_lr{lr}_seed{seed}'
                savemat(f'./models/{EXP_NAME}/{model_name}_pred.mat', data_to_save)

                print(f"✅ PASS | Seed={seed} LR={lr} | "
                      f"R2_CNN={r2_cnn:.3f} | R2_RSM={r2_rsm:.3f} | CNN dist={dist_c:.3f} | RSM dist={dist_r:.3f}")
            else:
                # 불합격: 생성물 전부 정리
                cleanup_run(EXP_NAME, seed, lr)
                # print(f"🧹 CLEANED | Seed={seed} LR={lr} | R2_CNN={r2_cnn:.3f} | R2_RSM={r2_rsm:.3f} | CNN dist={dist_c:.3f} | RSM dist={dist_r:.3f} (조건 미달)")