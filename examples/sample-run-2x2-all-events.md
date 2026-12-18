# Sample AI agent output: `2x2` run with all events

This is an example of what an AI agent produces when it follows `AGENTS.md` and the
[`larnd-sim-run` skill](../skills/larnd-sim-run/SKILL.md). It is for illustration only;
do not reuse its job ID, campaign directory or timings. User-specific scratch paths are
written as `$PSCRATCH`, and `<campaign>` stands for the campaign directory
`$PSCRATCH/larnd-sim-run-<UTC-timestamp>-<random-suffix>` that `mktemp` creates.

## Prompt

> Read `AGENTS.md` and use the `larnd-sim-run` skill. On Perlmutter, prepare the `develop`
> branch on scratch and submit one `2x2` run with all events and a wall time limit of
> `00:30:00`. Share the Slurm job ID, monitor it, and write the validation result to the
> run report.

## What the agent did

1. Confirmed the host is Perlmutter, no `larnd-sim-run` job was already active, and the
   default `2x2` input was readable.
2. Created the campaign `<campaign>` and ran `scripts/prepare.sh <campaign>/build develop`.
3. Confirmed that `2x2` is defined in the prepared `larndsim/config/config.yaml` and that
   its response, layout, threshold, pedestal and light LUT files resolve.
4. Submitted one job:

   ```bash
   bash "$skill_dir/scripts/submit.sh" "$account" "<campaign>/build" 2x2 "$input_file" \
       "<campaign>/run-2x2-all" --events all --time 00:30:00
   ```

5. Waited for the job to reach a terminal Slurm state, read `validation/result.txt`, and
   filled in the run report.

## Agent reply after submission

> I submitted the job and it's waiting in the queue.
>
> - **Slurm job ID:** `63373229`. It is PENDING with reason `Priority`.
> - **Campaign directory:** `<campaign>`
> - **Run directory:** `<campaign>/run-2x2-all`
> - **Slurm stdout:** `<campaign>/slurm-63373229.out`
> - **Simulator:** DUNE/larnd-sim `develop` at commit `69b8cbf3`, with no local patch.
> - **Run settings:** config `2x2`, all events of the default input, seed 321, no reference.
>   QOS `regular`, one A100 80 GB GPU, 30-minute wall time.
>
> **Wall time is tight:** the skill's guide says a full 2x2 file needs about 30 minutes.
> If Slurm stops the job at the limit, I'll keep the run directory and logs, but I won't
> resubmit unless you ask.

## Agent reply after the job finished

> The run passed validation, but only the completeness checks. You didn't give a reference
> file, so the output wasn't compared against a known-good result.
>
> | Check | Result |
> | --- | --- |
> | Exit code | PASS (0) |
> | Output check | PASS, with one warning |
> | Reference comparison | SKIP (no reference given) |
> | Plots | PASS |
>
> The input has 192 events and 189 are in the output. The 3 missing events most likely had
> no energy deposited in the active volume, so the check counts this as a warning.
>
> Report: `<campaign>/RUN_REPORT_2x2_63373229.md`

## Run report (`RUN_REPORT_2x2_63373229.md`)

Status — Validation PASS (completeness only; no reference comparison)

- Request and purpose — Prepare the `develop` branch on scratch and run one `2x2`
  simulation over all events of the default input with a 00:30:00 wall time, then validate.
- Simulator branch, commit and local patch — DUNE/larnd-sim `develop` @
  `69b8cbf3bc7b06f15bd2e3cc8a21ab240166f6d8`; no local patch (`simulation.patch` is empty).
- Config and effective `config.yaml` — `2x2` (module-to-module variation, light
  simulated); copy at `run-2x2-all/config.yaml`.
- Input file and event selection — `/global/cfs/cdirs/dune/www/data/2x2/simulation/productions/MiniRun5_1E19_RHC/MiniRun5_1E19_RHC.convert2h5/EDEPSIM_H5/0000000/MiniRun5_1E19_RHC.convert2h5.0000123.EDEPSIM.hdf5`;
  all events (no `--n_events`): 192 input events, 189 present in output.
- Seed and CuPy memory-pool setting — seed 321; CuPy memory pool at default.
- CUDA, modules and Python environment — `cudatoolkit/13.2`, `cray-python/3.12.12`;
  venv `<campaign>/build/venv` with cuda-toolkit 13.2, cuda-bindings 13.5, cupy-cuda13x
  14.3, numba-cuda 0.30 (full freeze in `run-2x2-all/environment.txt`).
- Slurm account, QOS and allocation — `$account` (GPU project), QOS `regular`, one
  `gpu&hbm80g` node, one A100 80 GB GPU for the simulation step, 30-minute limit.
- Campaign directory — `<campaign>`

| Run | Job ID | Config | Input | Events | Start UTC | End UTC | Elapsed (s) | Exit | Output check | Reference compare | Plots | Validation |
| --- | --- | --- | --- | ---: | --- | --- | ---: | ---: | --- | --- | --- | --- |
| 1 | 63373229 | `2x2` | MiniRun5_1E19_RHC `0000123` | all (192; 189 in output) | 2026-12-18T00:13:03 | 2026-12-18T00:33:08 | 1205 | 0 | PASS (1 WARN) | SKIP | PASS | PASS |

Elapsed times are informational only (simulator-reported time 1081 s).

### Artifacts

- Run directory — `<campaign>/run-2x2-all`
- Slurm stdout — `<campaign>/slurm-63373229.out`
- Simulation log — `<campaign>/run-2x2-all/sim.log`
- Output HDF5 — `<campaign>/run-2x2-all/output.hdf5` (1.5 GB; 309439 packets, 154236
  data packets, 136601 segments, 189 light waveforms)
- Validation result and logs — `<campaign>/run-2x2-all/validation/result.txt`,
  `check_output.log`, `plots.log`
- Validation PDF — `<campaign>/run-2x2-all/validation/output_validations.pdf`
- Reference file — none given

### Validation result (`validation/result.txt`)

```text
PASS exit-code: 0
  WARN: 3 selected events absent from output segments (may have no active-volume deposits): [123116, 123118, 123136]
PASS output-check: <campaign>/run-2x2-all/validation/check_output.log
SKIP compare: no reference given
PASS plots: <campaign>/run-2x2-all/validation/output_validations.pdf
Validation: PASS
```

### Notes

- The 3 missing events are consistent with events that have no active-volume deposits;
  this is a warning, not a failure.
- Without a reference the run is validated for completeness only, not correctness.
- The job used 1205 s of its 1800 s limit.
