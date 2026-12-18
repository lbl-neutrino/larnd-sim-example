---
name: larnd-sim-run
description: Build, launch, monitor and validate larnd-sim simulations on NERSC Perlmutter with a chosen detector config (2x2, ndlar_light, fsd, …) and input. Use for config runs, branch or optimization checks against a reference output, validation plots, Slurm status and log tails, and run reports. No FOM and no Vista.
---

# larnd-sim run and validation (Perlmutter)

- Verify the host is Perlmutter and the session is authenticated. For a status request, look up the existing job and read its logs with the [status helper](references/validation.md#monitor). Do not request compute for status or log inspection.
- For a launch, read [configs.md](references/configs.md) to pick the config and its matching input. The config must exist in the prepared simulator's `larndsim/config/config.yaml`, and the input must come from the same detector geometry. Label every result with the actual config, input, event count, seed and simulator commit.
- Submit at most one Slurm job or allocation per explicit launch request. If a `larnd-sim-run` job is already pending or running, monitor it. A repeat, replacement, retry or a second config requires a new explicit request.
- Work on `$PSCRATCH`. Create one UTC-timestamped campaign directory per request with a prepared build and a distinct, unused directory for each run. Reuse a campaign's build when comparing configs or repeating runs, so the simulator revision and environment stay fixed. A different branch or upstream revision requires a fresh build.
- The simulator is a separate upstream checkout of [DUNE/larnd-sim](https://github.com/DUNE/larnd-sim) created by `scripts/prepare.sh`. Record its commit and any local patch. Leave the repository's own `larnd-sim/` and venvs untouched unless the user asks to use them.
- Monitor about once an hour unless the user sets a cadence. Report the job ID, state, queue reason, latest meaningful log line and failures.
- A run counts as validated only when [validation.md](references/validation.md#validate) passes: zero exit code, readable HDF5 with the selected events, and a passing reference comparison when a reference was given. Preserve failed runs and their logs, diagnose the cause, and wait for an explicit request before retrying.
- Write the result with the [run report template](assets/run-report.md) as `RUN_REPORT_<config>_<UTC-date-or-job-id>.md` in the campaign directory and share its path and the validation verdict in the thread.
