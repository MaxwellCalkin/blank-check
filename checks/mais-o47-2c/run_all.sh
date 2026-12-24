#!/usr/bin/env bash
# all parts, 10 at a time, one thread each. usage: PYTHON=python ./run_all.sh OUTDIR
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1; P=${PYTHON:-python}; O=${1:-out}; N=40; mkdir -p "$O"
"$P" test_check_2c.py > "$O/test.log" 2>&1 & "$P" check_2c.py cross > "$O/cross.log" 2>&1 & wait
seq ${FROM:-0} ${TO:-$((N-1))} | xargs -P 10 -I{} sh -c "nice -n 10 '$P' check_2c.py {} $N > '$O/part{}.log' 2>&1"
cat "$O/test.log" "$O/cross.log"; echo "parts passed: $(grep -l PASS "$O"/part*.log | wc -l) of $N"
