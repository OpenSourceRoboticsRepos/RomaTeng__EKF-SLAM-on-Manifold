% Merge several run_mc.m OUTFILEs (same condition, different SEEDs) and print the combined table.
% usage: octave-cli docker/merge_mc.m file1 file2 ...
more off; addpath('/opt/ekf-slam');
files = argv();
names = struct('REKF','RI-EKF','FEKF','FEJ-EKF','RocEKF','Robocentric-EKF','EKF','SO(3)-EKF','notREKF','Pseudo-RI-EKF','se3EKF','SE(3)-EKF');
RR = struct(); NN = struct();
for k = 1:numel(files)
  s = load(files{k});
  fns = fieldnames(s.R);
  for f = 1:numel(fns)
    fn = fns{f};
    if ~isfield(RR, fn), RR.(fn) = s.R.(fn); NN.(fn) = s.N.(fn);
    else
      RR.(fn).position = [RR.(fn).position; s.R.(fn).position]; RR.(fn).orientation = [RR.(fn).orientation; s.R.(fn).orientation];
      NN.(fn).pose = [NN.(fn).pose; s.N.(fn).pose]; NN.(fn).orientation = [NN.(fn).orientation; s.N.(fn).orientation];
    end
  end
end
fns = fieldnames(RR);
printf('[merge] %d runs from %d files\n', size(RR.(fns{1}).position,1), numel(files));
printf('%-16s %10s %10s %10s %10s\n', 'filter', 'RMSpos(m)', 'RMSori', 'NEESori', 'NEESpose');
for f = 1:numel(fns)
  fn = fns{f};
  [ra, na] = compute_rms_nees_ave(RR.(fn), NN.(fn));
  printf('%-16s %10.4f %10.5f %10.3f %10.3f\n', names.(fn), mean(ra.position), mean(ra.orientation), mean(na.orientation), mean(na.pose));
  printf('[merge] NEESPOSE_CURVE %s min=%.3f max=%.3f frac_in_[0.89,1.12]=%.2f\n', names.(fn), min(na.pose), max(na.pose), mean(na.pose>=0.89 & na.pose<=1.12));
end
