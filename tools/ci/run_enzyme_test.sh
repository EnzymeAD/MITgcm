#!/bin/bash
#
# Build and run the Enzyme adjoint (code_enz, input_enz) of a verification
# experiment, and compare its gradient check with a reference adjoint's.
#
# Usage: run_enzyme_test.sh EXPERIMENT [TOLERANCE [REFERENCE]]
# Needs FC/CC (LLVM flang and clang) and ENZYME_PREFIX in the environment.
# TOLERANCE is the largest relative difference allowed between the Enzyme
# and the reference adjoint gradients (default 1e-8). REFERENCE is the
# output file in the experiment's results/ to compare with (default
# output_adm.txt, the TAF adjoint; e.g. output_tap_adj.txt for Tapenade's).

set -euo pipefail

exp=$1
tol=${2:-1e-8}
ref=${3:-output_adm.txt}
root=$(cd "$(dirname "$0")/../.." && pwd)
dir=$root/verification/$exp

: "${ENZYME_PREFIX:?set ENZYME_PREFIX to the Enzyme install}"

rm -rf "$dir/build_enz" "$dir/run_enz"
mkdir -p "$dir/build_enz" "$dir/run_enz"

cd "$dir/build_enz"
# experiments whose preprocessed source extends beyond column 72
# (bottom_ctrl_5x5) say so in build/genmake_local; take only that setting
grep -s "^USE_EXTENDED_SRC=" "$dir/build/genmake_local" > genmake_local || true
"$root/tools/genmake2" -rootdir "$root" -mods ../code_enz -enzyme \
  -of "$root/tools/build_options/linux_amd64_flang"
make depend
make -j"$(nproc)" enz_adj

cd "$dir/run_enz"
cp -r ../input_enz/* .
if test -x prepare_run ; then ./prepare_run ; fi
ln -sf ../build_enz/mitgcmuv_enz_adj .
# flang keeps large local arrays on the stack (isomip needs more than 8 MB).
# Use a large finite limit and log it: the run still crashed on the CI
# runners even after "ulimit -s unlimited".
echo "stack limit: soft $(ulimit -s) hard $(ulimit -Hs)"
ulimit -s 4194304 || ulimit -s "$(ulimit -Hs)"
echo "stack limit for the run: $(ulimit -s)"
./mitgcmuv_enz_adj > output.txt 2>&1 || { tail -n 40 output.txt; exit 1; }

# "(PID.TID 0000.0001) grdchk output (g):  Id  FC1-FC2/(2*EPS)  ADJ GRAD(FC)
#  1-FDGRD/ADGRD": Id is field 6 and ADJ GRAD(FC) is field 8
grads() { grep 'grdchk output (g)' "$1" | awk '{ print $6, $8 }'; }
grads output.txt > enzyme.grad
grads "$dir/results/$ref" > ref.grad
test -s enzyme.grad || { echo "no gradient check in output.txt"; exit 1; }
paste enzyme.grad ref.grad | awk -v tol="$tol" -v ref="$ref" '
  { d = $2 - $4; s = ($4 < 0 ? -$4 : $4); r = (s > 0 ? d / s : d)
    if (r < 0) r = -r
    printf "point %d: enzyme %.13e " ref " %.13e rel.diff %.2e\n", $1, $2, $4, r
    if (r > tol) bad = 1 }
  END { if (NR == 0 || bad) { print "FAILED (tolerance " tol ")"; exit 1 }
        print "PASSED (tolerance " tol ")" }'
