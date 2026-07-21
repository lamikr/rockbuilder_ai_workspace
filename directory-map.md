# Rockbuilder Directory Map

This document maps out where all Rockbuilder-related directories live on this system.

**Update the paths below to match your actual setup.**

## Repository Aliases

| Alias                | Path                                               | Notes |
|----------------------|----------------------------------------------------|-------|
| rockbuilder_ai_tools | /home/lamikr/own/rock/src/sdk/rockbuilder_ai_tools | This meta-workspace used for working with the rockbuilder|
| rockbuilder          | /home/lamikr/own/rock/src/sdk/rockbuilder          | Main rockbuilder build repo                              |

## Directories

### Usage of Relative Paths

**Important:** Use relative paths when editing files.

For example:

- rockbuilder_ai_tools directory: `/home/lamikr/own/rock/src/sdk/rockbuilder_ai_tools`
- Rockbuilder directory: `/home/lamikr/own/rock/src/sdk/rockbuilder`
- Relative path to edit a file in rockbuilder: `../rockbuilder/README.md`

### Relative paths to rocm_sdk related direcoties under rockbuilder directory

- ROCM_SDK_SRC_ROOT: rockbuilder/src_apps/therock
- ROCK_SDK_BUILD_ROOT: rockbuilder/src_apps/therock/build
- ROCM_SDK: rockbuilder/src_apps/therock/build/dist/rocm
- ROCM_HOME: Same than ROCM_SDK location
