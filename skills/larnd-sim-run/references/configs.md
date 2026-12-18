# Prepare and launch on Perlmutter

## Prepare a build

Set `skill_dir` to the absolute path of this skill in the Perlmutter checkout of `larnd-sim-example`. Create a campaign and build on scratch from a login node:

```bash
campaign=$(mktemp -d "${PSCRATCH:?}"/larnd-sim-run-"$(date -u +%Y%m%dT%H%M%SZ)"-XXXXXX)
bash "$skill_dir/scripts/prepare.sh" "$campaign/build" develop
```

Use the requested branch or tag in place of `develop`. The build loads `cudatoolkit/13.2` and `cray-python/3.12.12`, pins the CUDA wheels to 13.2 with CUDA Python bindings 13.5, and installs CuPy, numba-cuda, larnd-sim with the `runner` extra, matplotlib and awkward. Set `LARNDSIM_CUDA_MODULE` or `LARNDSIM_PYTHON_MODULE` before preparing, launching and validating to change modules, and record the change. Check that the modules exist with `module avail` first.

## Choose config and input

The config is the top-level key in `$campaign/build/larnd-sim/larndsim/config/config.yaml`. List the keys with `grep -E '^[A-Za-z0-9_]+:' <config.yaml>`. Known defaults from this repository:

The event counts below are the limits the repository's example scripts and runner YAMLs happen to use (`n_events` in `configs/*_runner.yaml`, `LARNDSIM_MAX_EVENTS` examples). They are not properties of the configs, and the input files contain more events. `larnd-sim.sh` without `LARNDSIM_MAX_EVENTS` simulates the whole file.

| Config | Detector | Default input (source) | Example event limit |
| --- | --- | --- | --- |
| `2x2` | 2×2 with module-to-module variation | `/global/cfs/cdirs/dune/www/data/2x2/simulation/productions/MiniRun5_1E19_RHC/MiniRun5_1E19_RHC.convert2h5/EDEPSIM_H5/0000000/MiniRun5_1E19_RHC.convert2h5.0000123.EDEPSIM.hdf5` (`larnd-sim.sh`, `configs/2x2_runner.yaml`) | 25 (`configs/2x2_runner.yaml`); `all` for the full file |
| `ndlar_light` | ND-LAr with light | `/global/cfs/cdirs/dune/users/abooth/nd-production/MicroProdN3p1/output/run-convert2h5/MicroProdN3p1_NDLAr_2E18_FHC.convert2h5.nu/EDEPSIM_H5/0000000/MicroProdN3p1_NDLAr_2E18_FHC.convert2h5.nu.0000079.EDEPSIM.hdf5` (`larnd-sim.ndlar.sh`) | 13 (NESAP reference workload) |
| `fsd` | Full-scale demonstrator, cosmics | `/global/cfs/projectdirs/dune/www/data/FSD/simulation/FSD_CosmicRun3/run-convert2h5/FSD_CosmicRun3.convert2h5/EDEPSIM_H5/0000000/FSD_CosmicRun3.convert2h5.0000000.EDEPSIM.hdf5` (`configs/fsd_runner.yaml`) | 100 (`configs/fsd_runner.yaml`) |

Other configs such as `2x2_mpvmpr`, `2x2_cosmic`, `2x2_no_modvar`, `ndlar`, `fsd_cube` and the `*_lut_fp16` variants need an input from the matching geometry and sample. Ask the user for the input if none is documented. The README's `2x2_mod2mod_variation` name is older; check that the requested name exists in the prepared config. Check that the input is readable (`test -r`) and that the config's response, LUT and threshold assets resolve in the installed package before launching.

## Launch

Set `account` to the authorized GPU project (for example `dune`), `config`, `input_file`, and `run_dir` to an unused path under the campaign. From a login node, submit one batch job that simulates on one A100 80 GB GPU and then validates:

```bash
bash "$skill_dir/scripts/submit.sh" "$account" "$campaign/build" "$config" "$input_file" "$run_dir" \
    --events 25 [--reference /abs/path/known-good.hdf5] [--no-plots] [--qos regular|shared|debug] [--time 01:00:00]
```

The helper refuses to submit while another `larnd-sim-run` job is active and prints the new job ID. Slurm stdout goes to `$campaign/slurm-<job-id>.out`. The default QOS is `regular` with a one-hour limit. A full 2×2 file needs about 30 minutes; allow more time for ND-LAr or for `--events all`. Use `debug` (30 minutes maximum) only for small checks. `shared` waits longer in the queue but allocates one GPU instead of a node.

For an explicitly requested interactive run, acquire one allocation, for example `salloc -A "$account" -q interactive -C 'gpu&hbm80g' -N 1 --gpus-per-node=1 -t 01:00:00`. Inside it run the two steps yourself:

```bash
bash "$skill_dir/scripts/run.sh" "$campaign/build" "$config" "$input_file" "$run_dir" 25
bash "$skill_dir/scripts/validate.sh" "$run_dir" [/abs/path/known-good.hdf5|-] [--no-plots]
```

`run.sh` clears `LARNDSIM_PROFILER`, leaves the CuPy memory pool at its default unless `LARNDSIM_DISABLE_CUPY_MEMPOOL` is exported, uses seed 321 by default, and writes `output.hdf5`, `sim.log`, `command.txt`, `run.env`, `environment.txt`, `config.yaml`, `simulation.patch`, `allocation.txt`, `start.utc`, `end.utc` and `exit-code` into the run directory.
