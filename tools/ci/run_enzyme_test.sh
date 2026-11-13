#!/bin/bash
#
# Build and run an Enzyme adjoint test (code_enz, input_enz) of a
# verification experiment, and check that ENZYME_MAIN's gradient check
# passed.
#
# Usage: run_enzyme_test.sh EXPERIMENT
# Needs FC/CC (LLVM flang and clang) and ENZYME_PREFIX in the environment.

set -euo pipefail

exp=$1
root=$(cd "$(dirname "$0")/../.." && pwd)
dir=$root/verification/$exp

: "${ENZYME_PREFIX:?set ENZYME_PREFIX to the Enzyme install}"

rm -rf "$dir/build_enz" "$dir/run_enz"
mkdir -p "$dir/build_enz" "$dir/run_enz"

cd "$dir/build_enz"
"$root/tools/genmake2" -rootdir "$root" -mods ../code_enz \
  -of "$root/tools/build_options/linux_amd64_flang"
make depend
make -j"$(nproc)"

cd "$dir/run_enz"
cp -r ../input_enz/* .
if test -x prepare_run ; then ./prepare_run ; fi
ln -sf ../build_enz/mitgcmuv .
# flang keeps large local arrays on the stack
ulimit -s unlimited
./mitgcmuv > output.txt 2>&1 || { tail -n 40 output.txt; exit 1; }
grep 'ENZYME_MAIN' output.txt
grep -q 'ENZYME_MAIN: gradient check PASSED' output.txt
