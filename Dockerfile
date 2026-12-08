# EKF-SLAM-on-Manifold (RA-L 2017, "Convergence and Consistency Analysis for a 3-D Invariant-EKF SLAM")
# MATLAB code run with GNU Octave (no MATLAB licence needed).
#
# Build:  docker build --progress=plain -t osrr/romateng__ekf-slam-on-manifold:demo .
# Run:    docker run --rm --cpus=3 --name osrr_iekf3d osrr/romateng__ekf-slam-on-manifold:demo
#         (Monte Carlo of RI-EKF / FEJ-EKF / Robocentric-EKF / SO(3)-EKF at sigma=1% and 5%,
#          NRUNS=10 per condition by default; -e NRUNS=100 for the paper's count)
# Single condition / other filters:
#         docker run --rm --cpus=3 -e NRUNS=5 -e SIGMA_ODOM=0.01 -e SIGMA_OBSV=0.10 -e MAX_RANGE=25 \
#           -e FILTERS="REKF FEKF RocEKF EKF notREKF se3EKF" osrr/romateng__ekf-slam-on-manifold:demo \
#           octave-cli /opt/ekf-slam/docker/run_mc.m
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends octave && rm -rf /var/lib/apt/lists/*
ENV OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
COPY . /opt/ekf-slam
WORKDIR /opt/ekf-slam
CMD ["/opt/ekf-slam/docker/run_demo.sh"]
