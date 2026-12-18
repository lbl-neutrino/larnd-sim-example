#!/usr/bin/env bash
# Show Slurm state and log tails for one larnd-sim run.
set -uo pipefail
if [[ $# -lt 1 || $# -gt 3 || ! "$1" =~ ^[0-9]+$ ]]; then
    printf 'Usage: %s <job-id> [run-dir] [slurm-stdout]\n' "$0" >&2
    exit 2
fi

export TZ=UTC
date -u +%FT%TZ
# squeue drops the job after it exits. Always query accounting separately.
squeue -j "$1" -o '%i|%T|%M|%S|%R' 2>/dev/null
sacct -X -nP -j "$1" --format=JobID,State,ExitCode,NNodes,AllocTRES,Start,End,ElapsedRaw
accounting_status=$?

show_tail() {
    printf '\n== %s\n' "$1"
    tail -c 8192 -- "$1" | tr '\r' '\n' | tail -n "${2:-30}"
}

if [[ $# -eq 3 && -r "$3" ]]; then
    show_tail "$3"
fi
if [[ $# -ge 2 ]]; then
    [[ -r "$2/sim.log" ]] && show_tail "$2/sim.log"
    [[ -r "$2/exit-code" ]] && printf '\nSimulation exit code: %s\n' "$(cat "$2/exit-code")"
    [[ -r "$2/validation/result.txt" ]] && show_tail "$2/validation/result.txt" 50
fi
exit "$accounting_status"
