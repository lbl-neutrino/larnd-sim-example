#!/usr/bin/env bash
# Submit one single-GPU larnd-sim simulation + validation batch job on Perlmutter.
set -eo pipefail

usage() {
    printf 'Usage: %s <account> <build-dir> <config> <input-file> <new-run-dir> [options]\n' "$0" >&2
    printf '  --events N|all   events to simulate (default all)\n' >&2
    printf '  --seed N         random seed (default 321)\n' >&2
    printf '  --reference F    known-good HDF5 for compare_files.py\n' >&2
    printf '  --no-plots       skip the validation PDF\n' >&2
    printf '  --qos Q          regular|shared|debug (default regular)\n' >&2
    printf '  --time T         wall time (default 01:00:00; debug max 00:30:00)\n' >&2
    exit 2
}
[[ $# -lt 5 ]] && usage
account=$1
build_dir=$(realpath -e -- "$2")
config=$3
input_file=$(realpath -e -- "$4")
run_dir=$(realpath -m -- "$5")
shift 5
events=all seed=321 reference=- plots=1 qos=regular wall_time=01:00:00
while [[ $# -gt 0 ]]; do
    case $1 in
        --events) events=${2:?}; shift 2 ;;
        --seed) seed=${2:?}; shift 2 ;;
        --reference) reference=$(realpath -e -- "${2:?}"); shift 2 ;;
        --no-plots) plots=0; shift ;;
        --qos) qos=${2:?}; shift 2 ;;
        --time) wall_time=${2:?}; shift 2 ;;
        *) usage ;;
    esac
done

if [[ ! -r "$build_dir/simulation-commit" || ! -r "$build_dir/venv/bin/activate" ||
      ! -f "$input_file" || ! -r "$input_file" || -e "$run_dir" ]]; then
    printf 'Provide a prepared build, a readable input file and an unused run directory.\n' >&2
    exit 2
fi
if ! grep -q "^${config}:" "$build_dir/larnd-sim/larndsim/config/config.yaml"; then
    printf 'Config "%s" is not defined in the prepared simulator.\n' "$config" >&2
    exit 2
fi
campaign=$(cd -- "$(dirname -- "$run_dir")" && pwd)

job_name=larnd-sim-run
active_jobs=$(squeue --me --noheader --name="$job_name" --format='%i %T %j')
if [[ -n "$active_jobs" ]]; then
    printf 'Existing %s jobs in Slurm:\n%s\n' "$job_name" "$active_jobs" >&2
    exit 1
fi

export LARNDSIM_SKILL_SCRIPTS
LARNDSIM_SKILL_SCRIPTS=$(cd -- "$(dirname -- "$0")" && pwd)
exec sbatch --parsable --account="$account" --qos="$qos" --constraint='gpu&hbm80g' \
    --nodes=1 --ntasks=1 --gpus-per-task=1 --cpus-per-task=32 --time="$wall_time" \
    --job-name="$job_name" --output="$campaign/slurm-%j.out" \
    "$LARNDSIM_SKILL_SCRIPTS/job.sh" "$build_dir" "$config" "$input_file" "$run_dir" \
    "$events" "$seed" "$reference" "$plots"
