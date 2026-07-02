# Robust Optimization (RO)

Code-only monorepo for robust optimization of well placement using CMG simulation,
MATLAB analysis, and PyTorch 3D-CNN surrogate models.

Extracted from `E:\Projects\RO` (2026-07-02). Large datasets and simulation outputs
are **not** included; place them under `data/` locally or use external storage.

## Structure

```
robust-optimization/
├── matlab/
│   ├── shared/           Shared functions (data processing, ML, tools, visualization)
│   ├── cmg/              CMG workflow utilities (file generation, result parsing)
│   ├── egg/src/          Egg benchmark RO, TOF, plume, manuscript figures
│   └── simple-synthetic/ SimpleSynthetic RO and visualization
├── python/
│   ├── egg/              Egg 3D-CNN training/evaluation (manuscript pipeline)
│   ├── simple-synthetic/ SimpleSynthetic 3D-CNN pipeline
│   └── common/           Shared Python utilities
├── cmg/
│   └── simple-synthetic/
│       ├── tpl/          CMG input templates (.dat, .tpl)
│       └── scripts/      Sensitivity and RO driver scripts
├── cmost/                CMOST project definition and study configs (.cms)
└── data/                 Local datasets and run outputs (gitignored)
```

## Canonical sources (original paths)

| This repo | Original |
|-----------|----------|
| `matlab/shared/` | `RO/Matlab/Functions-main/Functions-main/` |
| `matlab/cmg/` | `RO/Matlab/HJ_MATLAB-main/HJ_MATLAB-main/` |
| `matlab/egg/src/` | `RO/Matlab/EggModel/src/` |
| `matlab/simple-synthetic/` | `RO/Matlab/SimpleSynthetic/` |
| `python/egg/` | `RO/Python/EggModel_manuscript/` |
| `python/simple-synthetic/` | `RO/Python/SimpleSynthetic/` |
| `python/common/` | `RO/Python/Utils.py`, `CompareDataPoints.py` |
| `cmg/simple-synthetic/tpl/` | `RO/CMG/SimpleSynthetic/tpl/` |
| `cmg/simple-synthetic/scripts/` | `RO/CMG/SimpleSynthetic/src/` |
| `cmost/` | `RO/RobustOptimization.cmp`, `RO/RobustOptimization.cmpd/*.cms` |

## Local data layout

Copy or symlink from the original project as needed:

```
data/
├── python/egg/{Dataset,runs,Raw,models}/
├── python/simple-synthetic/{Dataset,runs,Raw,models}/
├── cmg/simple-synthetic/{en,dat}/
└── cmost/{*.cmsd,*.sr3,*.out}/
```

Original locations: `E:\Projects\RO\Python\EggModel_manuscript\`, etc.

## Workflow (high level)

1. **CMG** — Run simulations using templates in `cmg/simple-synthetic/tpl/` or CMOST studies in `cmost/`.
2. **MATLAB** — Process NPV/TOF results, robust optimization, manuscript figures (`matlab/egg/`, `matlab/simple-synthetic/`).
3. **Python** — Train/evaluate 3D-CNN surrogates (`python/egg/`, `python/simple-synthetic/`).

## Requirements

- MATLAB (R2020b+ recommended; `.mlx` live scripts used)
- CMG suite (GEM/CMOST) for reservoir simulation
- Python 3.8+ with PyTorch (see scripts for model architecture)

> `requirements.txt` is not yet pinned; derive dependencies from import statements in `python/`.

## Archived (not in this repo)

The following folders in `E:\Projects\RO` were excluded as duplicates or old versions:

- `Python/EggModel_manuscript - 복사본/` (exact duplicate)
- `Python/EggModel_v2`, `v3`, `v4`, `EggModel`, `EggModel_yk`, `EggModel_RO`
- `CMG/**/en/`, `**/dat/` (simulation outputs)
- `RobustOptimization.cmpd/*.cmsd/` (CMOST run data)
