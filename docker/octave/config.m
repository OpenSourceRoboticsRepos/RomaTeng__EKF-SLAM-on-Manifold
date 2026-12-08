% Replication override of datagen_3d/config.m (placed earlier on the Octave path).
% Same values as upstream, but noise levels / sensor range can be set via env vars
% so that the paper's Table II conditions can be simulated without editing upstream files.
N_LANDMARKS = str2double(getenv_def('N_LANDMARKS', '300'));
ADD_NOISE = 1;
SIGMA_ODOM = str2double(getenv_def('SIGMA_ODOM', '0.01'));   % upstream: 0.01
SIGMA_OBSV = str2double(getenv_def('SIGMA_OBSV', '0.10'));   % upstream: 0.10
ODOM_NOISE = 2*diag([0.05^2,0.05^2,0.05^2, 0.05^2,0.05^2,0.05^2]);
OBSV_NOISE = 2*0.05^2*eye(3);
MAX_DEGREE = 2*pi/3;                                          % as upstream
MAX_RANGE  = str2double(getenv_def('MAX_RANGE', '25.0'));     % upstream: 25 (paper text: 20)
