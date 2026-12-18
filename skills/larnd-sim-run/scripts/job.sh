#!/usr/bin/env bash
# Batch entry point: simulate, then validate in the same allocation.
# Usage: job.sh <build-dir> <config> <input-file> <run-dir> <events> <seed> <reference|-> <plots:1|0>
set -o pipefail
script_dir=${LARNDSIM_SKILL_SCRIPTS:?submit.sh exports LARNDSIM_SKILL_SCRIPTS}
bash "$script_dir/run.sh" "$1" "$2" "$3" "$4" "$5" "$6"
sim_rc=$?
if [[ ! -d "$4" ]]; then
    exit "$sim_rc"
fi
validate_args=("$4" "$7")
[[ "$8" == 0 ]] && validate_args+=(--no-plots)
bash "$script_dir/validate.sh" "${validate_args[@]}"
validate_rc=$?
exit $(( sim_rc != 0 ? sim_rc : validate_rc ))
