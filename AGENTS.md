# larnd-sim example on Perlmutter

## Run and validate larnd-sim

Use the [larnd-sim-run skill](skills/larnd-sim-run/SKILL.md) to build, launch, monitor and validate larnd-sim simulations on NERSC Perlmutter. It links to the config and input guide, batch and interactive launch scripts, validation checks and the run report template. The skill covers Perlmutter only. It runs simulations with a selected detector config (for example `2x2`, `ndlar_light` or `fsd`) and validates the output; it does not compute a FOM.

Submit at most one Slurm job per explicit request, and monitor an existing `larnd-sim-run` job instead of submitting another. The [README](README.md) describes the manual `run.sh` / `lar_runner.py` workflow and the profiling setup.

## Example prompts

Open this checkout with any AI agent that has authenticated Perlmutter access, such as Codex or Claude.

**Config run with validation**

> Read `AGENTS.md` and use the `larnd-sim-run` skill. On Perlmutter, prepare the `develop` branch on scratch and submit one `ndlar_light` run with 13 events and a wall time limit of `01:00:00`. Share the Slurm job ID, monitor it, and write the validation result to the run report.

Set the wall time to fit the run; it is passed to `submit.sh --time` (default `01:00:00`, `debug` QOS maximum `00:30:00`). Use `--events all` with a longer limit for a full input file.

**Branch check against a reference**

> Read `AGENTS.md` and use the `larnd-sim-run` skill. Prepare branch `<my-branch>` and submit one `2x2` run with `<N>` events on the default input, compared against `<reference.hdf5>`. Report whether `compare_files.py` passes.

`<N>` is your choice, not a property of the `2x2` config. It must match the event count, input, config and seed used to make the reference file.

**Status**

> Read `AGENTS.md` and use the `larnd-sim-run` skill. Report the status and latest log lines of job `<job-id>`.
