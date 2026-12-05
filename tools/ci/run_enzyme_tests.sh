#!/bin/bash
#
# Run tools/ci/run_enzyme_test.sh for a shard of the experiments in a list,
# several at a time.
#
# Usage: run_enzyme_tests.sh LIST [SHARD NSHARDS [JOBS]]
# LIST has one experiment per line, "NAME [TOLERANCE [REFERENCE [VARIANT]]]"
# (see run_enzyme_test.sh; "-" keeps a field's default); blank lines and
# lines starting with # are skipped.
# A NAME starting with ! is expected to fail: its failure is reported as
# XFAIL and does not fail the shard, while a pass (XPASS) does, so that the
# ! is removed once the experiment is fixed.
# The shard takes the experiments whose index i (counted from 0) has
# i % NSHARDS == SHARD, and runs up to JOBS
# (default 4) of them at once. Most of each Enzyme build is a single
# ThinLTO backend (the module that Enzyme differentiates), which uses one
# core, so several builds share one machine well.
# Needs the environment of run_enzyme_test.sh (FC, CC, ENZYME_PREFIX).

set -uo pipefail

list=$1
shard=${2:-0}
nshards=${3:-1}
njobs=${4:-4}
here=$(cd "$(dirname "$0")" && pwd)
logs=$(cd "$here/../.." && pwd)/verification/enzyme_logs

exps=()
tols=()
refs=()
vars=()
labels=()
xfails=()
i=0
while read -r name tol ref variant _ ; do
  case $name in ''|'#'*) continue ;; esac
  if (( i % nshards == shard )) ; then
    if [[ $name == '!'* ]] ; then xfails+=(1) ; name=${name#!} ; else xfails+=(0) ; fi
    exps+=("$name")
    tols+=("${tol:-}")
    refs+=("${ref:-}")
    vars+=("${variant:-}")
    labels+=("$name${variant:+.$variant}")
  fi
  i=$((i + 1))
done < "$list"

if (( ${#exps[@]} == 0 )) ; then
  echo "shard $shard of $nshards: no experiments"
  exit 0
fi

echo "shard $shard of $nshards: ${labels[*]} ($njobs at a time," \
  "$(nproc) cores, $(free -g | awk '/^Mem:/ { print $2 }') GB)"
rm -rf "$logs"
mkdir -p "$logs"

# run_one LABEL EXPERIMENT TOLERANCE REFERENCE VARIANT
run_one() {
  local start=$SECONDS label=$1
  shift
  "$here/run_enzyme_test.sh" "$@" > "$logs/$label.log" 2>&1
  echo $? > "$logs/$label.status"
  echo "$label finished in $(( (SECONDS - start) / 60 )) min (exit $(cat "$logs/$label.status"))"
}

for k in "${!exps[@]}" ; do
  while (( $(jobs -rp | wc -l) >= njobs )) ; do wait -n ; done
  echo "starting ${labels[k]}"
  run_one "${labels[k]}" "${exps[k]}" "${tols[k]}" "${refs[k]}" "${vars[k]}" &
done
wait

status=0
summary=
for k in "${!labels[@]}" ; do
  e=${labels[k]}
  if [ "$(cat "$logs/$e.status" 2>/dev/null)" = 0 ] ; then r=PASSED ; else r=FAILED ; fi
  if (( xfails[k] )) ; then
    if [ $r = PASSED ] ; then r=XPASS ; status=1 ; else r=XFAIL ; fi
  elif [ $r = FAILED ] ; then
    status=1
  fi
  echo "::group::$e $r"
  cat "$logs/$e.log"
  echo "::endgroup::"
  summary+="$e: $r"$'\n'
done
printf '%s' "$summary"
exit $status
