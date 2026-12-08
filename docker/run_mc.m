% Headless Monte Carlo comparison (replication driver, adapted from multi_comparison_3d.m).
% Env: NRUNS (default 10), FILTERS (default "REKF FEKF RocEKF EKF"), SIGMA_ODOM, SIGMA_OBSV, MAX_RANGE, SEED
more off; warning('off', 'all');
repo = '/opt/ekf-slam';
addpath([repo '/datagen_3d/']);
addpath([repo '/f_ekf_3dTest_mod/']);
addpath([repo '/se3_ekf_3d/']);
addpath([repo '/robotcentric_ekf_3d_mod/']);
addpath([repo '/right_ekf_3d_mod/']);
addpath([repo '/not_right_ekf_3d/']);
addpath([repo '/ekf_3d_mod/']);
addpath([repo '/lie_utils/']);
addpath([repo '/docker/octave/']);   % config.m override (env-driven noise), first on path
addpath(repo);                       % compute_rms_nees_ave.m

niter = str2double(getenv_def('NRUNS', '10'));
filters = strsplit(strtrim(getenv_def('FILTERS', 'REKF FEKF RocEKF EKF')), ' ');
seed = str2double(getenv_def('SEED', '1'));
randn('seed', seed); rand('seed', seed);
names = struct('REKF','RI-EKF','FEKF','FEJ-EKF','RocEKF','Robocentric-EKF','EKF','SO(3)-EKF', ...
               'notREKF','Pseudo-RI-EKF','se3EKF','SE(3)-EKF');
cfg_sod = getenv_def('SIGMA_ODOM','0.01'); cfg_sob = getenv_def('SIGMA_OBSV','0.10');
printf('[demo] Monte Carlo: %d runs, sigma_od=%s sigma_ob=%s range=%s filters=%s\n', niter, cfg_sod, cfg_sob, getenv_def('MAX_RANGE','25'), strjoin(filters, ','));
for f = 1:numel(filters)
  R.(filters{f}).position = []; R.(filters{f}).orientation = [];
  N.(filters{f}).pose = []; N.(filters{f}).orientation = [];
  T.(filters{f}) = 0;
end
cd(tempdir);
for i = 1:niter
  % Octave's save() does not append .mat, so gen_data's save('landmarks',...) creates a file
  % 'landmarks' that exist('landmarks') then finds -> the same map would be reused in every run.
  % MATLAB regenerates the landmarks each run; mimic that by deleting the file first.
  if exist(fullfile(pwd,'landmarks'), 'file'), delete(fullfile(pwd,'landmarks')); end
  data = gen_data(0);
  % as multi_comparison_3d.m: regenerate if the last pose has no observation (shorter result vectors)
  ntry = 0;
  while max(data.state(:,4)) < 499.9 && ntry < 20
    if exist(fullfile(pwd,'landmarks'), 'file'), delete(fullfile(pwd,'landmarks')); end
    data = gen_data(0); ntry = ntry + 1;
  end
  if ntry > 0, printf('[demo] run %d: data regenerated %d time(s) (last pose saw no landmark)\n', i, ntry); end
  for f = 1:numel(filters)
    fn = filters{f};
    t0 = tic;
    res = feval([fn '_SLAM'], data);
    [rp, ro, np, no] = feval([fn '_plot_rms_nees'], res, data, 0);
    T.(fn) = T.(fn) + toc(t0);
    if any(~isfinite([rp ro np no])), printf('[demo] run %d %s produced non-finite values\n', i, fn); end
    R.(fn).position(i,:) = rp; R.(fn).orientation(i,:) = ro;
    N.(fn).pose(i,:) = np; N.(fn).orientation(i,:) = no;
  end
  printf('[demo] run %d/%d done\n', i, niter); fflush(stdout);
end
printf('\n[demo] TABLE sigma_od=%s sigma_ob=%s, %d MC runs (time-averaged over the trajectory)\n', cfg_sod, cfg_sob, niter);
printf('%-16s %10s %10s %10s %10s %10s\n', 'filter', 'RMSpos(m)', 'RMSori', 'NEESori', 'NEESpose', 'sec/run');
out = struct();
for f = 1:numel(filters)
  fn = filters{f};
  [ra, na] = compute_rms_nees_ave(R.(fn), N.(fn));
  v = [mean(ra.position), mean(ra.orientation), mean(na.orientation), mean(na.pose)];
  out.(fn) = v;
  printf('%-16s %10.4f %10.5f %10.3f %10.3f %10.1f\n', names.(fn), v, T.(fn)/niter);
  printf('[demo] NEESPOSE_CURVE %s min=%.3f max=%.3f frac_in_[0.89,1.12]=%.2f\n', names.(fn), min(na.pose), max(na.pose), mean(na.pose>=0.89 & na.pose<=1.12));
end
save('-text', getenv_def('OUTFILE', '/tmp/mc_result.txt'), 'out', 'R', 'N');
% claims check (paper Table II): RI-EKF best RMS & NEES closest to 1
if isfield(out, 'REKF')
  ok = true; rek = out.REKF;
  for f = 1:numel(filters)
    fn = filters{f}; if strcmp(fn, 'REKF'), continue; end
    o = out.(fn);
    if ~(rek(1) <= o(1)), ok = false; printf('[demo] claim miss: RI-EKF RMSpos %.4f > %s %.4f\n', rek(1), names.(fn), o(1)); end
    if ~(abs(rek(4)-1) <= abs(o(4)-1)), ok = false; printf('[demo] claim miss: RI-EKF NEESpose %.3f not closer to 1 than %s %.3f\n', rek(4), names.(fn), o(4)); end
  end
  if rek(4) > 1.2 || rek(4) < 0.8, ok = false; printf('[demo] claim miss: RI-EKF NEESpose %.3f far from 1\n', rek(4)); end
  if ok, printf('[demo] CLAIMS: PASS\n'); else, printf('[demo] CLAIMS: FAIL\n'); end
end
