# CLAUDE.md

## What this is
MATLAB code for Zhang, Wu, Song, Huang, Dissanayake, "Convergence and Consistency Analysis for a 3-D
Invariant-EKF SLAM", IEEE RA-L 2017 (ICRA 2017). Paper PDF: `doc/RA-L.PDF`. It simulates a 6-DoF robot
moving on a closed 3-D trajectory among 300 random point landmarks (RGB-D-like xyz observations) and
compares EKF-SLAM variants by RMS error and NEES of the robot pose (Monte Carlo).

## Layout
- `datagen_3d/` - simulator: `config.m` (noise levels, #landmarks, FoV/range), `gen_trajectory.m`, `gen_data.m`
  (returns/saves `data` struct: `state` matrix of odometry+observations, ground-truth poses, landmarks).
- Filters (each folder has `<X>_SLAM.m`, `<X>_propagate.m`, `<X>_update.m`, `<X>_plot_rms_nees.m`):
  - `right_ekf_3d_mod/` REKF = RI-EKF (the paper's invariant EKF on G(N))
  - `f_ekf_3dTest_mod/` FEKF = FEJ-EKF
  - `robotcentric_ekf_3d_mod/` RocEKF = Robocentric-EKF
  - `ekf_3d_mod/` EKF = SO(3)-EKF (standard)
  - `not_right_ekf_3d/` notREKF = Pseudo-RI-EKF; `se3_ekf_3d/` se3EKF = SE(3)-EKF
  - un-suffixed / `*_mod2` / `f_ekf_3dTest` folders are older variants of the same filters.
- `lie_utils/` - SO(3) exp/log, right Jacobian, skew.
- `comparison_3d.m` (one run, plots), `multi_comparison_3d.m` (100 MC runs, plots + mean table),
  `compute_rms_nees_ave.m`.
- Functions with the same names exist in several folders; which one is used depends on `addpath` order.

## Run (MATLAB)
From the repo root: `comparison_3d` or `multi_comparison_3d`. Running single filters from inside their
folders (as the README suggests) needs `lie_utils/` and `datagen_3d/` on the path first.

## Octave notes
- Works in GNU Octave 8.4 without shims for the computation.
- Octave's `save name var` does NOT append `.mat`: `gen_data` then writes files `data` (fails in the repo root
  because `data/` is a directory) and `landmarks` (which `exist('landmarks')` then finds, so the same map would
  be reused). The replication driver runs in a temp dir and deletes `landmarks` before each run.

## Docker (replication)
- `Dockerfile`: ubuntu:24.04 + apt `octave`; repo copied to `/opt/ekf-slam`.
- `docker/run_demo.sh` (default CMD): Monte Carlo at the paper's two noise levels (1%/1%, 5%/5%), range 20 m,
  `NRUNS` (default 10) runs each, prints a table and `[demo] RESULT: PASS|PARTIAL|FAIL`.
- `docker/run_mc.m`: headless driver (env `NRUNS`, `FILTERS`, `SIGMA_ODOM`, `SIGMA_OBSV`, `MAX_RANGE`, `SEED`, `OUTFILE`).
- `docker/octave/config.m`: env-driven override of `datagen_3d/config.m` (defaults = upstream values).
```
docker build --progress=plain -t osrr/romateng__ekf-slam-on-manifold:demo .
docker run --rm --cpus=3 --name osrr_iekf3d osrr/romateng__ekf-slam-on-manifold:demo
```
