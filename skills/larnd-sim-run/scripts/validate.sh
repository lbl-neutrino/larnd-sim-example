#!/usr/bin/env bash
# Validate a finished run: exit code, output contents and events, optional
# comparison with a reference file, and the repository's validation PDF.
set -uo pipefail

if [[ $# -lt 1 || $# -gt 3 ]]; then
    printf 'Usage: %s <run-dir> [reference.hdf5|-] [--no-plots]\n' "$0" >&2
    exit 2
fi
run_dir=$(realpath -e -- "$1")
reference=${2:--}
plots=1
[[ "${3:-}" == --no-plots ]] && plots=0
script_dir=${LARNDSIM_SKILL_SCRIPTS:-$(cd -- "$(dirname -- "$0")" && pwd)}
repo_dir=$(cd -- "$script_dir/../../.." && pwd)

# shellcheck source=/dev/null
source "$run_dir/run.env"
source "$script_dir/environment.sh"
source "$build_dir/venv/bin/activate"
export HDF5_USE_FILE_LOCKING=0

out_dir="$run_dir/validation"
mkdir -p -- "$out_dir"
result="$out_dir/result.txt"
: > "$result"
status=0
record() { printf '%s\n' "$*" | tee -a "$result"; }

rc=$(cat "$run_dir/exit-code" 2>/dev/null || echo missing)
if [[ "$rc" == 0 ]]; then
    record "PASS exit-code: 0"
else
    record "FAIL exit-code: $rc"
    status=1
fi

output="$run_dir/output.hdf5"
charge_only=1
if [[ ! -r "$output" ]]; then
    record "FAIL output: $output missing or unreadable"
    status=1
else
    python "$script_dir/check_output.py" "$output" "$input_file" "$events" > "$out_dir/check_output.log" 2>&1
    check_rc=$?
    grep -E '^(WARN|FAIL):' "$out_dir/check_output.log" | sed 's/^/  /' | tee -a "$result"
    if [[ $check_rc == 0 ]]; then
        record "PASS output-check: $out_dir/check_output.log"
    else
        record "FAIL output-check: $out_dir/check_output.log"
        status=1
    fi
    grep -q '^charge_only=0' "$out_dir/check_output.log" && charge_only=0

    if [[ "$reference" != - ]]; then
        reference=$(realpath -e -- "$reference") || { record "FAIL compare: reference not found"; exit 1; }
        python "$build_dir/larnd-sim/cli/compare_files.py" --ref_file "$reference" \
            --sim_file "$output" --verbose > "$out_dir/compare.log" 2>&1
        compare_rc=$?
        case $compare_rc in
            0) record "PASS compare: $reference ($out_dir/compare.log)" ;;
            121) record "FAIL compare: $(grep -m1 'Failed tests' "$out_dir/compare.log") ($out_dir/compare.log)"; status=1 ;;
            *) record "FAIL compare: compare_files.py exited $compare_rc ($out_dir/compare.log)"; status=1 ;;
        esac
    else
        record "SKIP compare: no reference given"
    fi

    if [[ $plots == 1 ]]; then
        plot_args=(--sim_file "$output")
        [[ $charge_only == 1 ]] && plot_args+=(--charge_only)
        # The plot script writes the PDF to the current directory.
        if (cd -- "$out_dir" && python "$repo_dir/larndsim_validation.py" "${plot_args[@]}") > "$out_dir/plots.log" 2>&1; then
            record "PASS plots: $out_dir/output_validations.pdf"
        else
            # The plotting script assumes 2x2-style readout; treat failure as a warning.
            record "WARN plots: larndsim_validation.py failed ($out_dir/plots.log)"
        fi
    else
        record "SKIP plots: disabled"
    fi
fi

record "Validation: $([[ $status == 0 ]] && echo PASS || echo FAIL)"
exit "$status"
