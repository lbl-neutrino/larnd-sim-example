# Monitor, validate and report

## Monitor

Run `bash "$skill_dir/scripts/status.sh" "$job_id" "$run_dir" "$campaign/slurm-$job_id.out"` on Perlmutter. The two paths are optional. It shows the Slurm state, pending reason and start estimate, `sacct` accounting, and the tails of the Slurm stdout, `sim.log` and `validation/result.txt`. Record the job ID, campaign, run directory and stdout path in the thread so monitoring can resume from another device without resubmitting. While queued, report the scheduler reason. While running, report the latest simulation progress line or any traceback.

## Validate

`validate.sh` runs automatically after the simulation in a batch job, or manually after `run.sh`. It writes `validation/result.txt` with one `PASS`, `FAIL`, `WARN` or `SKIP` line per check and a final `Validation: PASS|FAIL`:

1. **Exit code**: `exit-code` must be 0.
2. **Output check** (`check_output.py`): `output.hdf5` opens and contains `packets`, `mc_packets_assn` and `segments` with at least one data packet. The output event IDs must lie within the first *N* input event IDs selected by `--n_events`. Selected events missing from the output are a warning, because events without active-volume deposits can drop out. The log also records whether light was simulated.
3. **Reference comparison** (when `--reference` is given): upstream `cli/compare_files.py --verbose` compares packets and light waveforms within its default tolerances. Exit 0 passes and 121 means failed tests. The reference must use the same config, input, event count and seed, typically from a `develop` build or a previous validated run. Without a reference the check is skipped and the run is validated for completeness only, not correctness.
4. **Plots**: the repository's `larndsim_validation.py` writes `validation/output_validations.pdf`, adding `--charge_only` when no light was simulated. The plotting script assumes 2×2-style readout, so a failure is a warning. Report it, but it does not fail validation.

A Slurm `COMPLETED` state alone is not enough; read `result.txt`. For a failed check, read the referenced log (`sim.log`, `check_output.log`, `compare.log`, `plots.log`), diagnose the cause, and preserve the run directory. To make a new reference, validate a run without `--reference`, confirm it with the user, and record its path.

## Report

Copy the [run report template](../assets/run-report.md) to `RUN_REPORT_<config>_<UTC-date-or-job-id>.md` in the campaign directory. Fill in the simulator branch and commit, local patch, config, input, events, seed, modules and Python environment, the Slurm job ID and accounting (`sacct` `Start`, `End`, `ElapsedRaw`), the run directory, and each validation line with links to its log, output HDF5, PDF and reference. When comparing several configs or branches, add one table row per run. Elapsed time is informational only; do not compute a FOM. Share the report path and the overall verdict in the thread.
