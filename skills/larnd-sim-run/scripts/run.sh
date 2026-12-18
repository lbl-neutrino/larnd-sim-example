#!/usr/bin/env bash
# Run one larnd-sim simulation on one Perlmutter GPU inside a Slurm allocation.
set -eo pipefail

if [[ $# -lt 4 || $# -gt 6 ]]; then
    printf 'Usage: %s <build-dir> <config> <input-file> <new-run-dir> [events|all] [seed]\n' "$0" >&2
    exit 2
fi
: "${SLURM_JOB_ID:?Run inside a Slurm allocation}"
build_dir=$(realpath -e -- "$1")
config=$2
input_file=$(realpath -e -- "$3")
run_dir=$(realpath -m -- "$4")
events=${5:-all}
seed=${6:-321}
if [[ ! -f "$input_file" || ! -r "$input_file" ]]; then
    printf 'Input file is not readable: %s\n' "$input_file" >&2
    exit 2
fi
if [[ "$events" != all && ! "$events" =~ ^[1-9][0-9]*$ ]] || [[ ! "$seed" =~ ^[0-9]+$ ]]; then
    printf 'Events must be a positive integer or "all"; seed must be a non-negative integer.\n' >&2
    exit 2
fi
# Slurm spools the batch script, so the submitter exports the original script directory.
script_dir=${LARNDSIM_SKILL_SCRIPTS:-$(cd -- "$(dirname -- "$0")" && pwd)}
source "$script_dir/environment.sh"
source "$build_dir/venv/bin/activate"

checkout="$build_dir/larnd-sim"
revision=$(git -C "$checkout" rev-parse HEAD)
if [[ "$revision" != "$(cat "$build_dir/simulation-commit")" ]]; then
    printf 'The simulator revision changed after the build. Prepare a fresh build.\n' >&2
    exit 1
fi
config_file="$checkout/larndsim/config/config.yaml"
if ! grep -q "^${config}:" "$config_file"; then
    printf 'Config "%s" is not defined in %s\n' "$config" "$config_file" >&2
    exit 2
fi

export HDF5_USE_FILE_LOCKING=0 PYTHONUNBUFFERED=1
unset LARNDSIM_PROFILER

mkdir -- "$run_dir"
printf 'Run artifacts: %s\n' "$run_dir"
printf '%s\n' "$SLURM_JOB_ID" > "$run_dir/job-id"
cp -- "$0" "$run_dir/launch.sh"
scontrol show job "$SLURM_JOB_ID" > "$run_dir/allocation.txt"
git -C "$checkout" diff HEAD > "$run_dir/simulation.patch"
cp -- "$config_file" "$run_dir/config.yaml"
# Machine-readable run settings, read by validate.sh.
{
    printf 'config=%q\ninput_file=%q\nevents=%q\nseed=%q\nrevision=%q\nbuild_dir=%q\n' \
        "$config" "$input_file" "$events" "$seed" "$revision" "$build_dir"
} > "$run_dir/run.env"
{
    printf 'Host: %s\nSimulator: %s\nBranch: %s\nConfig: %s\nInput: %s\nEvents: %s\nSeed: %s\nCUDA_HOME: %s\nDisable CuPy memory pool: %s\n' \
        "$(hostname)" "$revision" "$(git -C "$checkout" branch --show-current)" \
        "$config" "$input_file" "$events" "$seed" "$CUDA_HOME" "${LARNDSIM_DISABLE_CUPY_MEMPOOL:-unset}"
    module -t list
    python -V
    python -m pip freeze
} > "$run_dir/environment.txt" 2>&1

sim_args=("$config" --input_filename "$input_file" --output_filename "$run_dir/output.hdf5" --rand_seed "$seed")
if [[ "$events" != all ]]; then
    sim_args+=(--n_events "$events")
fi
printf '%q ' simulate_pixels.py "${sim_args[@]}" > "$run_dir/command.txt"
printf '\n' >> "$run_dir/command.txt"

date -u +%FT%T.%NZ > "$run_dir/start.utc"
rc=0
srun --ntasks=1 --gpus-per-task=1 --kill-on-bad-exit=1 --unbuffered \
    --output="$run_dir/sim.log" simulate_pixels.py "${sim_args[@]}" || rc=$?
date -u +%FT%T.%NZ > "$run_dir/end.utc"
printf '%s\n' "$rc" > "$run_dir/exit-code"
printf 'Simulation exit code: %s\n' "$rc"
exit "$rc"
