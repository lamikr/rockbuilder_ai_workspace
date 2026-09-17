# Rockbuilder Directory Map

This document maps out where all Rockbuilder related directories live on this system.

**Update the paths below to match your actual setup.**

## Environment Variables

| Alias               | Notes |
|---------------------|-------------------------------------------------------------------------------  |
| ROCKBUILDER_AI_WS   | This dir for ai usage, repo: https://github.com/lamikr/rockbuilder_ai_workspace |
| ROCKBUILDER_HOME    | Main rockbuilder src directory, repo: https://github.com/ROCm/rockbuilder       |
| ROCM_SDK_SRC_ROOT   | Therock source code root directory, checked out by rockbuilder                  |
| ROCM_SDK_BUILD_ROOT | Build directory for therock build containing also temporarily files             |
| ROCM_HOME           | Install directory for therock build with binaries, libs and development files   |

## Directories

**Important:** Use relative paths related to environment variables when editing files.

- ROCKBUILDER_AI_WS    = . (this directory)
- ROCKBUILDER_HOME     = $ROCKBUILDER_AI_WS/rockbuilder
- ROCM_SDK_SRC_ROOT    = $ROCKBUILDER_HOME/src_apps/therock
- ROCM_SDK_BUILD_ROOT  = $ROCKBUILDER_HOME/src_apps/therock/build
- ROCM_HOME            = $ROCKBUILDER_HOME/src_apps/therock/build/dist/rocm
- ROCM_SDK             = $ROCM_HOME
- AITER_CDNA2_HOME     = $ROCKBUILDER_AI_WS/aiter-cdna2
