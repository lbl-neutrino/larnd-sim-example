#!/usr/bin/env bash
# Create a fresh larnd-sim build (upstream checkout + venv) on Perlmutter scratch.
set -eo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
    printf 'Usage: %s <new-build-dir> [branch-or-tag]\n' "$0" >&2
    exit 2
fi
build_dir=$(realpath -m -- "$1")
branch=${2:-develop}
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
source "$script_dir/environment.sh"

mkdir -- "$build_dir"
git clone --branch "$branch" https://github.com/DUNE/larnd-sim.git "$build_dir/larnd-sim"
git -C "$build_dir/larnd-sim" rev-parse HEAD | tee "$build_dir/simulation-commit"
printf 'CUDA module: %s\nPython module: %s\nBranch: %s\n' \
    "$cuda_module" "$python_module" "$branch" > "$build_dir/build.txt"

python3 -m venv "$build_dir/venv"
source "$build_dir/venv/bin/activate"
python -m pip install --upgrade pip setuptools wheel
printf '%s\n' "cuda-toolkit==${toolkit_version}.*" 'cuda-bindings==13.5.*' \
    "nvidia-nvjitlink==${toolkit_version}.*" > "$build_dir/cuda-constraints.txt"
# matplotlib and awkward are needed by the repository's validation plots.
python -m pip install -c "$build_dir/cuda-constraints.txt" \
    'cupy-cuda13x' 'numba-cuda[cu13]' matplotlib awkward -e "$build_dir/larnd-sim[runner]"
python -m pip check
if ! cli_help=$(simulate_pixels.py --help 2>&1); then
    printf '%s\n' "$cli_help" >&2
    exit 1
fi
printf 'Build ready: %s\n' "$build_dir"
