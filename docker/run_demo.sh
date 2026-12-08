#!/bin/bash
# Runs the Monte Carlo comparison for the paper's two noise conditions (Table II).
# Env: NRUNS (default 10 per condition), MAX_RANGE (default 20 = paper text), FILTERS.
set -u
export NRUNS=${NRUNS:-10}
export MAX_RANGE=${MAX_RANGE:-20}
fail=0
for cond in "0.01 0.01" "0.05 0.05"; do
  set -- $cond
  SIGMA_ODOM=$1 SIGMA_OBSV=$2 OUTFILE=/tmp/mc_$1_$2.txt octave-cli --no-gui --quiet /opt/ekf-slam/docker/run_mc.m 2>&1 | tee /tmp/log_$1_$2.txt
  grep -q "CLAIMS: PASS" /tmp/log_$1_$2.txt || fail=1
  grep -q "TABLE" /tmp/log_$1_$2.txt || fail=2
done
if [ $fail -eq 0 ]; then echo "[demo] RESULT: PASS"; elif [ $fail -eq 1 ]; then echo "[demo] RESULT: PARTIAL (ran, but paper claims not all met)"; else echo "[demo] RESULT: FAIL"; fi
