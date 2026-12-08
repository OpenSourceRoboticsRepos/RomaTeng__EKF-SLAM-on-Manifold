---
venue: RAL
year: 2017
repo: RomaTeng__EKF-SLAM-on-Manifold
url: https://github.com/RomaTeng/EKF-SLAM-on-Manifold
commit: 12d7d8d
paper: Convergence and Consistency Analysis for a 3-D Invariant-EKF SLAM
languages: MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, docker/run_demo.sh, docker/run_mc.m, docker/merge_mc.m, docker/octave/config.m, docker/octave/getenv_def.m
base_image: ubuntu:24.04 (+ apt octave 8.4.0)
gpu_required: "no"
data: synthetic (repo's 3-D simulator, 300 random landmarks, 501 poses per run)
demo: GNU Octave Monte Carlo of RI-EKF, FEJ-EKF, Robocentric-EKF, SO(3)-EKF (+ Pseudo-RI-EKF, SE(3)-EKF) at the paper's two noise levels, printing Table II-style RMS/NEES and a claims check
run_command: docker build --progress=plain -t osrr/romateng__ekf-slam-on-manifold:demo . && docker run --rm --cpus=3 --name osrr_iekf3d osrr/romateng__ekf-slam-on-manifold:demo
result: partial
result_detail: "Table II ranking reproduced at both noise levels (50 MC runs at 1%, 30 at 5%). RI-EKF is best in RMS and NEES: NEES pose 0.98 / 1.12 (paper 1.01 / 1.01). SO(3)-EKF 1.29 / 4.09 (paper 1.35 / 3.1). SE(3)-EKF diverges. Absolute RMS is 2.5-3.7x the paper's: RI-EKF 0.63 m / 4.26 m vs 0.25 / 1.16. At 5%, RI-EKF NEES stays in the 95% band only 56% of the time"
fixes: Octave save() does not append .mat (gen_data writes 'data' and 'landmarks'; 'data' clashes with the repo's data/ dir and 'landmarks' is then reused by exist()) -> run in a temp dir and delete it each run; README per-filter workflow needs lie_utils/datagen_3d on the path (addpath in driver); regenerate data when the last pose sees no landmark (as multi_comparison_3d.m) to avoid 499 vs 500 length mismatch; env-driven config.m override for the paper's noise levels; headless driver without figures
image_size: 888 MB
build_minutes: 1
work_minutes: 75
date: "2026-12-08"
---

## Summary

MATLAB code for the 3-D Invariant-EKF (RI-EKF) SLAM paper. It contains a 3-D simulator and filters: RI-EKF, FEJ-EKF, SO(3)-EKF ("EKF"), Robocentric-EKF, Pseudo-RI-EKF and SE(3)-EKF. Everything runs unchanged in GNU Octave 8.4 (Ubuntu 24.04 apt) in Docker, with no MATLAB-only functions to shim. The upstream scripts themselves fail in Octave because of a `save` file-extension difference. A headless driver (`docker/run_mc.m`, adapted from `multi_comparison_3d.m`) runs the Monte Carlo comparison at the paper's two noise settings (σod = σob = 1% and 5%).

The paper's qualitative and ranking claims are reproduced at both noise levels:
- RI-EKF has the lowest RMS and its NEES is closest to 1.
- FEJ-EKF comes second.
- SO(3)-EKF and Robocentric-EKF are inconsistent, much more so at 5% noise.
- Pseudo-RI-EKF is poor.
- SE(3)-EKF diverges.

The absolute RMS values are 2.5 to 3.7 times larger than in Table II. At 5% noise, the RI-EKF pose-NEES curve leaves the 95% band in about 44% of the steps (paper Fig. 3, right, stays inside). The result is therefore **partial**.

## Repository

- `datagen_3d/`: simulator (`config.m` noise/landmarks/FoV, `gen_trajectory.m`, `gen_data.m`).
- Filter folders `<name>/<X>_SLAM.m`, `_propagate`, `_update`, `_plot_rms_nees`:
  - `right_ekf_3d_mod` (RI-EKF)
  - `f_ekf_3dTest_mod` (FEJ)
  - `robotcentric_ekf_3d_mod`
  - `ekf_3d_mod` (SO(3))
  - `not_right_ekf_3d` (Pseudo-RI)
  - `se3_ekf_3d`
  - Older variants: `right_ekf_3d`, `f_ekf_3d`, `ekf_3d`, `*_mod2`, `f_ekf_3dTest`.
- `lie_utils/`: SO(3) helpers.
- Scripts: `comparison_3d.m` (1 run with plots), `multi_comparison_3d.m` (100 runs with plots and a mean table), `compute_rms_nees_ave.m`.
- `doc/RA-L.PDF`: the paper.
- No Dockerfile, no licence file. HEAD is `12d7d8d`.

## Steps

1. Read the README, the scripts and the paper (Section VI, Table II, Fig. 3).
   - Paper settings: 300 landmarks, range < 20 m, 120° FoV, 500 steps, 100 MC runs, σod = σob ∈ {1%, 5%}.
   - Repo defaults: `SIGMA_ODOM=0.01`, `SIGMA_OBSV=0.10`, `MAX_RANGE=25`.
   - The trajectory in `gen_trajectory.m` spans about 100 x 80 x 40 m (radius 10 x [5,4,2]); the paper says 50 m x 40 m x 20 m.
2. Dockerfile: `ubuntu:24.04` + `apt install octave` (8.4.0), repo copied to `/opt/ekf-slam`, `OMP/OPENBLAS_NUM_THREADS=1`. The build took about 46 s.
3. Running the upstream entry points in Octave:
   - `comparison_3d` (repo root) fails with `error: save: unable to open output file 'data'`. `gen_data.m` ends with `save data data`. MATLAB appends `.mat`, but Octave writes a file literally named `data`, which clashes with the repo's `data/` directory. `multi_comparison_3d.m` calls `gen_data` too, so it fails the same way.
   - README step "run `datagen_3d/gen_data.m`" (from inside the folder) fails with `'so3_log' undefined`.
   - README step "run `REKF_SLAM.m`" in `right_ekf_3d` fails with `'jaco_r' undefined`. `lie_utils/` is not on the path; this is the same path problem as in 2018.
4. Wrote `docker/run_mc.m`, a headless version of `multi_comparison_3d.m`:
   - Uses the same `addpath` order, runs in a temp dir and draws no figures.
   - Filters are selectable via `FILTERS`. It prints a Table II-style table plus a NEES-curve band check and a claims check (RI-EKF RMS position lowest, NEES pose closest to 1, within [0.8, 1.2]).
   - `docker/octave/config.m` overrides `datagen_3d/config.m` (earlier on the path) so that `SIGMA_ODOM`, `SIGMA_OBSV`, `MAX_RANGE` and `N_LANDMARKS` come from env vars. The defaults are the upstream values.
5. Found a second Octave `save` side effect: `save('landmarks','landmarks')` creates a file `landmarks`, and `exist('landmarks')` then returns 2. From the second run on, every run would reuse the first map. In MATLAB `exist` does not match `landmarks.mat`, so each run gets a fresh map. Fix: the driver deletes the file before each `gen_data`.
6. The first 5% run crashed at run 4 with `=: nonconformant arguments (op1 is 1x500, op2 is 1x499)`. When the last pose observes no landmark, the result is one step shorter. `multi_comparison_3d.m` handles this by regenerating once (`max(data.state(:,4))<499.9`). The driver now regenerates until the result is full length; 3 regenerations happened in the 5% runs.
7. Monte Carlo runs, all 6 filters, range 20 m (paper text), `--cpus=3`, one Octave thread per container:
   - σ = 1%: 50 runs in one container, about 47 min, roughly 55 s/run for all 6 filters.
   - σ = 5%: first started as 50 runs, but it was slower (about 75 s/run), so I stopped it after 10 runs and replaced it with two parallel containers of 15 runs each (SEED 2 and 3). `docker/merge_mc.m` merges them into 30 runs.
   - Host load during the runs: 1.1 to 3.2 (uptime), with 2 to 3 of my containers and other replications running.
8. Checked the default CMD (`docker/run_demo.sh`: both conditions, 4 main filters) with `NRUNS=2`. It took about 5.5 min and ended with `[demo] RESULT: PARTIAL (ran, but paper claims not all met)`. With only 2 runs (SEED 1), SO(3)-EKF had a lower RMS than RI-EKF at 1% and RI-EKF's NEES was 0.69 / 1.43. The claims check needs tens of runs to be stable, so use the default `NRUNS=10` or more.

## Result

σod = σob = 1%, 50 MC runs (paper: 100 runs, Table II top):

| filter | RMS pos (m) | RMS ori (rad) | NEES ori | NEES pose | paper RMS pos / RMS ori / NEES ori / NEES pose |
|---|---|---|---|---|---|
| RI-EKF | 0.632 | 0.0146 | 0.998 | 0.975 | 0.25 / 0.0058 / 1.02 / 1.01 |
| FEJ-EKF | 0.692 | 0.0161 | 1.237 | 1.202 | 0.29 / 0.0071 / 1.12 / 1.14 |
| SO(3)-EKF | 0.726 | 0.0166 | 1.367 | 1.287 | 0.32 / 0.0065 / 1.34 / 1.35 |
| Robocentric-EKF | 0.686 | 0.0150 | 1.156 | 2.129 | 0.31 / 0.0060 / 1.04 / 1.15 |
| Pseudo-RI-EKF | 0.766 | 0.0167 | 1.443 | 3.847 | 0.65 / 0.0081 / 2.91 / 10 |
| SE(3)-EKF | 64.7 | 2.15 | 1.4e6 | 1.2e6 | Diverge |

σod = σob = 5%, 30 MC runs (2 x 15, merged):

| filter | RMS pos (m) | RMS ori (rad) | NEES ori | NEES pose | paper |
|---|---|---|---|---|---|
| RI-EKF | 4.260 | 0.0854 | 1.036 | 1.116 | 1.16 / 0.027 / 1.0 / 1.01 |
| FEJ-EKF | 4.741 | 0.0954 | 1.438 | 1.581 | 1.24 / 0.029 / 1.05 / 1.13 |
| SO(3)-EKF | 6.274 | 0.1159 | 4.399 | 4.091 | 2.0 / 0.043 / 3.7 / 3.1 |
| Robocentric-EKF | 5.373 | 0.0994 | 2.012 | 4.043 | 2.4 / 0.041 / 3.0 / 7.5 |
| Pseudo-RI-EKF | 8.510 | 0.1531 | 6.539 | 47.6 | 3.90 / 0.041 / 1.77 / 92 |
| SE(3)-EKF | 71.1 | 2.20 | 5.3e4 | 4.0e4 | Diverge |

Average NEES of the RI-EKF pose over time (Fig. 3; 95% bound [0.89, 1.12]):
- 1%: min 0.83, max 1.15, 91% of steps inside the bound.
- 5%: min 0.90, max 1.42, 56% inside; the excursions are above the bound.

Excerpt (1% run):
```
[demo] TABLE sigma_od=0.01 sigma_ob=0.01, 50 MC runs (time-averaged over the trajectory)
filter            RMSpos(m)     RMSori    NEESori   NEESpose    sec/run
RI-EKF               0.6323    0.01455      0.998      0.975        6.0
[demo] NEESPOSE_CURVE RI-EKF min=0.829 max=1.151 frac_in_[0.89,1.12]=0.91
FEJ-EKF              0.6920    0.01610      1.237      1.202       11.8
Robocentric-EKF      0.6861    0.01504      1.156      2.129       12.2
SO(3)-EKF            0.7261    0.01658      1.367      1.287       12.4
Pseudo-RI-EKF        0.7658    0.01666      1.443      3.847        5.9
SE(3)-EKF           64.7252    2.14657 1434394.689 1185675.677        4.9
[demo] CLAIMS: PASS
```

Assessment:
- **Reproduced:**
  - RI-EKF outperforms all other filters in RMS (position and orientation) and in NEES, at both noise levels.
  - RI-EKF is consistent at 1%.
  - SO(3)-EKF becomes strongly inconsistent at 5% (NEES about 4).
  - Robocentric-EKF degrades at high noise.
  - SE(3)-EKF diverges.
  - Pseudo-RI-EKF has a large pose NEES.
  - RI-EKF runs about 2x faster than FEJ/SO(3)/Robocentric in this code.
- **Not reproduced:**
  - Absolute RMS values are 2.5x (1%) to 3.7x (5%) the Table II values for every filter.
  - At 5%, RI-EKF's time-averaged NEES is 1.12 (paper 1.01) and its curve exceeds the upper bound in about 44% of the steps.
  - At 1%, Robocentric-EKF's pose NEES is 2.1 (paper 1.15), dominated by spikes (max 19.8).

A likely cause is that the released simulator differs from the paper's setting: the trajectory is twice the stated size (100 x 80 x 40 m), and the repo defaults are σob = 10% and range 25 m. The repo is marked "under construction". I only changed the noise level and the range.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/RomaTeng__EKF-SLAM-on-Manifold.git
cd RomaTeng__EKF-SLAM-on-Manifold
docker build --progress=plain -t osrr/romateng__ekf-slam-on-manifold:demo .
# default: both noise levels, 4 main filters, NRUNS=10 each (~15-20 min on one core per container)
docker run --rm --cpus=3 --name osrr_iekf3d osrr/romateng__ekf-slam-on-manifold:demo
# one condition, all 6 filters, keep per-run arrays:
mkdir -p out
docker run --rm --cpus=3 -v $PWD/out:/out -e NRUNS=50 -e SIGMA_ODOM=0.05 -e SIGMA_OBSV=0.05 -e MAX_RANGE=20 \
  -e SEED=2 -e OUTFILE=/out/mc_0.05_s2.txt -e FILTERS="REKF FEKF RocEKF EKF notREKF se3EKF" \
  osrr/romateng__ekf-slam-on-manifold:demo octave-cli /opt/ekf-slam/docker/run_mc.m
# merge several seeds of the same condition:
docker run --rm -v $PWD/out:/out osrr/romateng__ekf-slam-on-manifold:demo \
  octave-cli /opt/ekf-slam/docker/merge_mc.m /out/mc_0.05_s2.txt /out/mc_0.05_s3.txt
```

## Comparison with Try to Start It! (2018)

The 2018 review (ref. [4], Table II) ran this code on MATLAB R2015a. It needed "a proper definition of the path" and then worked; the fixed version was published on icra2017.github.io.
- **Still present:** the README workflow for running single filters (`datagen_3d/gen_data.m`, then `REKF_SLAM.m` inside a filter folder) still fails because `lie_utils/` (and `datagen_3d/` for the filters) is not on the path (`'so3_log' undefined`, `'jaco_r' undefined`). The repo has not changed since then: last commit "Record my control paper", README still "Under construction". The top-level `comparison_3d.m` and `multi_comparison_3d.m` do set the path themselves; in MATLAB they should run as-is.
- **Fixed:** nothing upstream. In this replication the path is set by the driver.
- **New (Octave instead of MATLAB):**
  - `save name var` without `.mat` makes `comparison_3d.m` and `multi_comparison_3d.m` fail in Octave (file `data` vs directory `data/`) and silently freezes the landmark map across runs.
  - The upstream scripts open figures (not headless) and write into the repo (`data/<i>.mat`, `landmarks.mat`).
  - The paper's noise conditions are not the repo defaults and must be set by editing `config.m` (done here by an env-driven override).
  - Quantitatively, the Table II absolute RMS values are not reproduced, although the ranking is.
  - No MATLAB-only functions needed shims.

## Limitations / notes

- Fewer MC runs than the paper: 50 at 1% and 30 at 5%, versus 100. The 5% run was split over 2 seeds. Ten runs from the stopped first 5% container, and 3 from the crashed one, are not included.
- MAX_RANGE was set to 20 m (paper text). The repo's 25 m was not used for the tables.
- Timings: about 6 s/run for RI-EKF and about 12 to 17 s/run for the others (σ 1% / 5%). Each container was single-threaded under `--cpus=3`; host load was 1.1 to 3.2.
- The figures (Fig. 3 curves) were not plotted; only summary statistics of the NEES curves are reported.
- No GPU used. The containers were run with `--rm`, and none are left running.
