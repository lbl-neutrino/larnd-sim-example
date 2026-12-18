#!/usr/bin/env bash
# Perlmutter modules shared by build, launch and validation. Source, do not execute.
cuda_module=${LARNDSIM_CUDA_MODULE:-cudatoolkit/13.2}
python_module=${LARNDSIM_PYTHON_MODULE:-cray-python/3.12.12}
module load "$cuda_module"
module unload python 2>/dev/null || true
module load "$python_module"
toolkit_version=${cuda_module#*/}
export CUDA_PATH="${CUDA_HOME:?CUDA module did not set CUDA_HOME}"
export PYTHONNOUSERSITE=1
