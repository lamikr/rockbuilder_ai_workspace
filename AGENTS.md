# Rockbuilder Build Infrastructure Project

## Overview

This is a meta-workspace. 
This repository provide context, instructions, and rules to AI
coding agents working on a rockbuilder software project that is
located outside of this repository on separate directory. 

Rockbuilder projects git repository location:
https://github.com/rocm/rockbuilder

**Important: Location of checked out source code for the rockbuilder project and
other
important directories are specified in the directory-map.md.file.

## Rockbuilder Overview

Rockbuilder is a python application to build ROCM_SDK and applications relying
from ROCM_SDK.

### Rockbuilder Main Functionality

1) Rockbuilder can read the rockbuilder configuration file (rockbuilder.cfg)
   for ROCM_SDK and Target GPU information for software builds
2) Rockbuilder can read application configuration files under apps-directory
   which ends with the .cfg extension.
   Application configuration file specifies how application can download source
   code, patch, build and install it.
3) Rockbuilder can patch the application source code with the application and
   version specific patch files
   after it has used git to checkout the correct version of application source
   code from the git repository.
   Patch filrs which are located under a following directory:
   patches/<APP_NAME>/<PATCH_DIR>
4) Rockbuilder can read the application list configuration files which ends with
   the .apps extension.
   Application list configuration files specify the list of applications that
   are build.
   Applications in the list are build in the order specified in the application
   list configuration file.
5) Rockbuilder will use ROCM_SDK for building most of the applications by adding
   ROCM_SDK's
   binary and library directories to correct PATH and LIBPATH environment
   variables.
6) Rockbuilder can be configured to use the ROCM_SDK
7) Rockbuilder will need to find the ROCM_SDK location before it can build the
   other applications except therock which configuration is specified in the
   therock.cfg.

### Rockbuilder Init and Config

When the user asks to **initialize** or **configure** RockBuilder (for example:
"do rockbuilder init and config for gfx90a"), follow the steps below. These are
workspace-specific setup steps, not application builds.

**Read first:**

1. `directory-map.md` — resolves `$ROCKBUILDER_HOME` and related paths on this
   system.
2. `$ROCKBUILDER_HOME/README.md` — canonical instructions for **Rockbuilder
   Initialization** and **Rockbuilder Configuration**.

**What each step means:**

- **Init:** In `$ROCKBUILDER_HOME`, run
  `source ./init_rcb_env.sh` (Linux) or
  `init_rcb_env.bat` (Windows). Done when `.venv` exists,
  dependencies are installed, and the venv is active.
- **Config:** Create or update
  `$ROCKBUILDER_HOME/rockbuilder.cfg` with the ROCm SDK source
  and GPU target(s). Done when `python rockbuilder.py --help`
  runs without launching the config UI.

**Agent notes:**

- `$ROCKBUILDER_HOME` is a path nickname (see `directory-map.md`), not an
  environment variable you must export.
- Prefer **manual configuration** (edit `rockbuilder.cfg` directly) in
  non-interactive terminals. The interactive UI requires a TTY and will fail in
  headless agent sessions.
- Init and config do **not** build the ROCm SDK unless the user explicitly asks
  for that next step.
- After config, verify by reading back GPU targets and the configured ROCm SDK
  path from `rockbuilder.cfg`.

**Example request:** "Configure rockbuilder for gfx90a with a new local ROCm SDK
build" → init venv, then write `rockbuilder.cfg` with `rocm_sdk_build` and `gpus
= ['gfx90a']` as shown in the README.

This workflow belongs in `AGENTS.md` (not a separate Cursor Skill): paths are
defined in this meta-workspace, and the README in the RockBuilder repo is the
single source of truth for command syntax.

### Adding a PyTorch application set from an older release

A PyTorch build is the complete ordered application set in an
`apps/pytorch_<version>[_amd].apps` file, not only the core `torch` project.
The set can include `deps_common`, AOTriton, Triton, PyTorch, torchvision,
torchaudio, TorchCodec, and other release-compatible components. RockBuilder
builds and installs them in the order listed.

For example, `apps/pytorch_2_12_amd.apps` contains:

```ini
[apps]
app_list=
    deps_common
    pytorch_aotriton_0_13b
    triton_3_71
    pytorch_2_12_amd
    pytorch_vision_2_71
```

#### Upstream and AMD/ROCm variants

The same PyTorch version can have two independent application sets:

1. **Upstream:** `apps/pytorch_<version>.apps`
   - Uses upstream components, including
     `https://github.com/pytorch/pytorch.git`.
2. **AMD/ROCm:** `apps/pytorch_<version>_amd.apps`
   - Uses AMD-maintained components where required. The core PyTorch
     configuration uses `https://github.com/rocm/pytorch.git`.

Always use the previous release of the **same variant** as the base. For
example, create `pytorch_2_13_amd.apps` from `pytorch_2_12_amd.apps`; do not use
an upstream `.apps` file as the base for an AMD/ROCm set.

#### Workflow

1. Copy the nearest previous `.apps` file of the same variant and rename it for
   the new PyTorch version.
2. Update the core PyTorch entry first. Create or update its `.cfg` file and
   verify at least:
   - `REPO_URL` (upstream or AMD/ROCm as appropriate)
   - `APP_VERSION`
   - `PYTORCH_BUILD_VERSION`
   - `PATCH_DIR`, when used
3. Determine the compatible versions of every related component from the
   target PyTorch release branches, tags, release metadata, or maintained
   compatibility matrix. Check AOTriton, Triton, torchvision, torchaudio, and
   TorchCodec individually. Do not infer compatibility only from similar
   version numbers.
4. Update the `.apps` entries to reference compatible existing component
   configurations, or add new component `.cfg` files when the required version
   is not already represented. A release does not need to contain every
   component; preserve intentional omissions.
5. Preserve dependency order: common dependencies and compiler/runtime
   components must precede PyTorch, and packages that build against PyTorch
   must follow it.
6. Review patches for **every referenced application configuration**, not just
   the core PyTorch configuration.

#### Reusing and rebasing patches

`PATCH_DIR` selects a versioned patch set. For example:

```ini
PATCH_DIR=rocm_release_2_12
```

selects patches below:

`patches/torch/rocm_release_2_12/torch/`

Patch phases can include directories such as `base`, `hipified`, and `debug`.
When creating a new release:

- Treat the previous release's patches only as candidates; never copy them
  forward without testing.
- Create a new version-specific `PATCH_DIR` when patches differ. Do not modify a
  patch directory still shared by an older application configuration.
- Apply each candidate patch to the exact source revision selected by the new
  `.cfg`.
- Remove patches whose changes are already upstream.
- Rebase patches that are still required, preserving their commit-message
  detail and `Signed-off-by` trailers.
- Validate patches in the same phase and filename order RockBuilder uses.
- Repeat this review for torch, Triton, AOTriton, torchvision, torchaudio,
  TorchCodec, and any other listed application that selects patches.

##### Mandatory commit-message preservation

This applies to every format-patch rebase, including application, TheRock, and
nested submodule patches:

1. Read and retain the complete original subject, body, and trailers before
   recreating the commit.
2. Preserve every factual detail in the body, including motivation, failure
   mode, affected platforms, environment variables, examples, and testing
   evidence. Reword only to fix syntax, grammar, or readability; never replace
   detailed rationale with a shorter summary.
3. Remove or materially change a detail only after verifying that it is
   obsolete or incorrect. Record that evidence and obtain explicit user
   approval before removing it.
4. Before replacing the patch, compare the old and new messages through the
   `---` separator. Confirm that every original factual statement is still
   represented and that all intentional trailers remain.

A patch rebase is incomplete even when it applies cleanly if its commit message
has lost rationale or evidence from the original.

#### Validation

1. Check out the complete set, not only the core PyTorch repository:

   ```bash
   ./rockbuilder.py --checkout apps/pytorch_<version>[_amd].apps
   ```

2. Confirm every selected branch, tag, or commit exists and every patch applies
   in its configured phase.
3. Build components in `.apps` order when diagnosing failures.
4. Run the complete `.apps` build before considering the new PyTorch release
   configuration finished.

### Rebasing therock base patches (`patches/therock/release/therock/base`)

Rockbuilder base patches modify the therock checkout under
`$ROCKBUILDER_HOME/src_apps/therock`.
Several base patches **add or update nested patch files** under:

`src_apps/therock/patches/amd-mainline/<submodule>/`

During `apps/therock.cfg` action **`CMD_PRE_CONFIG`**, `rcb_pre_config.py`
runs `build_tools/fetch_sources.py`, which applies amd-mainline patches to
submodule trees (for example `rocm-systems/`) with `git am`.

#### Two patch and commit-message layers

Treat both patch layers as format-patch commits:

1. **Rockbuilder patch:**
   `$ROCKBUILDER_HOME/patches/therock/release/therock/base/*.patch`
   Rockbuilder applies these commits to the therock repository during checkout.
2. **TheRock nested patch:**
   `$ROCKBUILDER_HOME/src_apps/therock/patches/amd-mainline/<submodule>/*.patch`
   The base patches create these files in therock. `CMD_PRE_CONFIG` later
   applies them to the pinned submodules with `git am`.

When rebasing either layer, preserve the original commit-message detail:

- Do not replace a detailed message with a shorter summary.
- Correct spelling, grammar, capitalization, and stale technical details.
- Keep the original subject text. If a `Subject:` header exceeds 72 characters,
  fold it onto continuation lines beginning with one space; do not discard
  words.
- Wrap body text at about 72 characters.
- Start with a standalone prose overview explaining the affected behavior,
  technical cause, and how this patch fixes it. Then use `Details:` and `Fix:`
  sections with `-` bullets; indent wrapped bullet lines by two spaces.
- Apply the Commit Message Best Practices below at every patch layer. An inner
  patch needs enough context to be understood without reading the outer PR.
- Preserve `Signed-off-by` and other intentional trailers.
- Apply these rules to the outer base-patch message and to the embedded nested
  patch message.

Example of a folded format-patch subject:

```text
Subject: [PATCH 11/21] rccl add more AMD GPUs
 to list of supported GPUs
```

The leading space on the continuation line is required email-header folding.
`git am` reconstructs it as one subject.

**Rebasing base patches is not done when the base series applies cleanly to
therock alone.** You must also verify that every nested amd-mainline patch
applies to the **submodule commit pinned by the target therock branch** (for
example `release/therock-10.0`).

**Workflow:**

1. Check out therock at the target branch and apply all rockbuilder base patches
   (or use `./rockbuilder.py apps/therock.cfg --checkout`).
2. For each submodule patch directory (for example
   `src_apps/therock/patches/amd-mainline/rocm-systems/`), reset the submodule
   to
   its pinned commit and apply patches in order:
   ```bash
   cd src_apps/therock/rocm-systems
   git am --abort 2>/dev/null; git reset --hard <submodule-pin>
   git am ../patches/amd-mainline/rocm-systems/*.patch
   ```
3. When a nested patch fails, recreate it against the current submodule tree
   (`git format-patch -1 HEAD` after fixing and committing locally), then update
   the **rockbuilder base patch** that embeds that file (for example
   `0011-*.patch`
   for `0005-rccl-*.patch`).
4. When the embedded nested patch changes, update the outer patch's added-file
   hunk count (`@@ -0,0 +1,N @@`) and diffstat. Prefer regenerating the outer
   patch rather than editing these values manually.
5. Validate both layers:
   - Parse the outer patch with `git apply --numstat <base-patch>`.
   - Apply the complete nested patch series, in filename order, to the exact
     pinned submodule revision.
   - Do not leave an empty placeholder patch: `fetch_sources.py` does not pass
     `--allow-empty` to `git am`. Remove and renumber it, or create a harmless,
     context-valid replacement.
6. Re-run `./rockbuilder.py apps/therock.cfg` and confirm **`CMD_PRE_CONFIG`**
   completes (fetch_sources applies all amd-mainline patches).

**Common 10.0 deltas:** RCCL removed `trace_hwreg` from `common.h` (drop that
hunk
from rccl GPU patches); amdsmi now uses `find_package(amd_smi CONFIG)` (lib64
ordering patches may be obsolete—replace with a context-valid placeholder commit
or remove and renumber the series).

### Rockbuilder Build Commands

## ROCM_SDK?

ROCM_SDK is AMD's open-source platform for GPU computing. It includes:

- HIP (Heterogeneous-Interface for Portability) - CUDA alternative
- ROCM_SDK runtime and drivers
- Math libraries (rocBLAS, rocFFT, etc.)
- Developer tools and compilers

## Build Infrastructure Focus

As a build infra team member, typical work involves:

- CMake build system configuration
- CI/CD pipeline maintenance
- Build dependency management
- Cross-platform build support
- Build performance optimization
- Package generation and distribution

## Common Tasks

### Building

- Builds typically happen in separate build trees (see directory-map.md)

### Source Navigation

- Source code is across multiple repositories and worktrees
- Git submodules are used extensively
- When editing build configs, check both source tree CMakeLists.txt and build
  tree caches

### Testing

- Unit tests, integration tests, and packaging tests
- Tests may run on different GPU architectures (gfx906, gfx908, gfx90a, etc.)

## Conventions & Gotchas

### Coding Standards

**Follow the style guides in the TheRock documentation:**

- [Python Style Guide][python-style] — all Python code.
- [CMake Style Guide][cmake-style] — CMake build configuration.
- [Bash Style Guide][bash-style] — shell scripts.
- [Actions Style Guide][actions-style] — CI/CD workflows.
  File: `github_actions_style_guide.md`

[python-style]: ../TheRock/docs/development/style_guides/python_style_guide.md
[cmake-style]: ../TheRock/docs/development/style_guides/cmake_style_guide.md
[bash-style]: ../TheRock/docs/development/style_guides/bash_style_guide.md
[actions-style]: ../TheRock/docs/development/style_guides/

Key principles across all languages:

- **Fail-fast**: Never silently continue on errors - raise exceptions
  immediately
- **Explicit over implicit**: Code should be self-documenting
- **Validate output**: Check that operations actually succeeded
- **DRY/YAGNI/KISS**: Don't repeat yourself, you aren't gonna need it, keep it
  simple

### Return Value Convention

- Use only one `return` statement in each method.
- Store a scalar or single-object return value in a variable named `ret`.
- Store a list or other array-like return value in a variable named `ret_arr`.
- Perform conditional result selection by assigning to that variable, then
  return it once at the end of the method.

### Bash Command Conventions

These conventions keep Bash tool calls consistent with the permission rules in
`settings.local.json`, reducing unnecessary permission prompts.

- **Paths**: For WSL projects, use Linux paths such as `/home/...` and run
  commands inside the target WSL distribution. Do not use Windows paths or
  host-side PowerShell/cmd commands to edit WSL files.
- **Testing**: Use `python -m pytest <path>` (not bare `pytest`, not `python
  test_file.py`, not `cd <dir> && python -m pytest`). Passing the test path as
  an argument matches the single `python -m pytest:*` permission rule regardless
  of which directory the tests are in.
- **Linting**: Use `pre-commit run` (not bare `pre-commit` or `python -m
  pre_commit`).
- **Prefer separate tool calls over `&&` chains**: Permission matching treats
  `cmd1 && cmd2` as a single command string, so chained commands may not match
  individual rules. Use separate Bash tool calls when possible.
- **Copy files into scratch before processing**: Files outside permissioned
  directories (e.g. `/mnt/c/...`, `~/.therock/`) trigger repeated permission
  prompts. Copy them into `/d/scratch/claude/` first, then work from there.

### Git Workflow

#### Branch Naming

Use the pattern: `users/<username>/<short-description>`

Examples:

- `users/scotttodd/add-simde-third-party`
- `users/scotttodd/fix-cmake-detection`

#### Creating a Branch and Committing

```bash
# Create and switch to a new branch
cd /develop/therock
git checkout -b users/scotttodd/<description>

# Stage changes
git add <files>

# Write a structured message, then commit the staged changes
cat > /tmp/rockbuilder-commit-message.txt <<'EOF'
module: Describe the corrected behavior

Explain the affected behavior and its technical cause.
Describe how this change fixes the problem.

Details:
- Explain the relevant dependency or failure mode.

Fix:
- Describe the corrective implementation.

Signed-off-by: Mika Laitio <mika.laitio@amd.com>
EOF
git commit -F /tmp/rockbuilder-commit-message.txt

# Verify commit
git log -1 --stat
```

#### Commit Message Best Practices

Apply this style to new and explicitly rewritten outer commits, TheRock
format-patch messages, and nested component patch messages.

- **Subject:** start with the affected module and a concrete change. Describe
  configurations and behavior, not machine names.
- **Length:** target **50-character** commit, PR and issue titles on one line.
  Wrap body prose and bullets at about **72 characters**, indenting continuations.
  Keep URLs, identifiers, code and trailers intact. Fold long format-patch
  `Subject:` headers with a leading space; the reconstructed subject is the title.
- **Opening description:** use short prose paragraphs before any bullet sections.
  Explain what failed or was missing, its technical cause, and how the patch fixes
  it. Use enough sentences for understanding; avoid vague one-line summaries.
  Describe the old failure in past tense and the resulting behavior in present tense.
- **Standalone context:** identify relevant components, dependencies and platforms.
  Each inner patch must explain its own problem and solution without relying on
  the outer PR or repeating an unrelated full-series description.
- **Sections:** use `Details:` with `-` bullets for technical causes, constraints
  and dependencies; use `Fix:` bullets for corrective changes and resulting behavior.
- **Final implementation:** omit abandoned approaches, unpublished repairs and
  routine development chronology. Preserve useful rationale, compatibility details
  and intentional trailers when rebasing; follow user directions about removals.
- **No extra chapters:** omit `Testing`, `Tests`, `Validation` and `Tools used`
  sections unless requested. Still perform appropriate checks and record results
  in task notes or review records.
- **Footer:** keep `Signed-off-by: Mika Laitio <mika.laitio@amd.com>` and any
  project-required trailers, such as Mesa AI attribution. Do not add a tool chapter
  or any `Co-authored-by: Cursor` trailer.
- **Source comments:** explain why critical ordering, compiler compatibility,
  runtime paths or quoting are needed when not obvious. Do not narrate routine code.
- **References:** do not add issue or PR references to new messages; tag them in
  the PR. Commit hashes are allowed. Preserve original factual references on rebases.

Example:

```text
amd-mesa: Resolve SDK LLVM at runtime

CDNA readback failed because Mesa's LLVM backend was
disabled. Enabling it also required the driver to
find the matching SDK LLVM library at runtime.

Build Mesa against SDK LLVM and link relative paths
so the installed driver works without environment
overrides.

Details:
- ACO excludes CDNA in the pinned Mesa revisions.
- Mesa and its LLVM dependency need consistent
  build-time and runtime library selection.

Fix:
- Use the declared SDK LLVM dependency.
- Link the driver with $ORIGIN:$ORIGIN/../../llvm/lib
  so the SDK can be relocated.

Signed-off-by: Mika Laitio <mika.laitio@amd.com>
```

Put PR and issue titles and bodies in separate Markdown code blocks for copying.
Preserve blank paragraphs and insert actual newlines around column 72: the user
copies PR descriptions into GitHub merge commit messages. GitHub's visual wrapping
does not insert line breaks, so relying on it leaves long lines in Git history.

#### GPG Signing

- **NEVER retry failed commits with `--no-gpg-sign`**
  - The user uses a hardware device (YubiKey, etc.) to sign commits
  - If signing times out, wait for the user to retry manually
  - Do not attempt to bypass GPG signing under any circumstances

#### Submodules

- Git submodules are used extensively
- When editing build configs, check both source tree and build tree caches

#### Running Git in Other Directories

- Use `git -C <path>` instead of `cd <path> && git ...`
- This matches existing Bash permission rules and avoids unnecessary permission
  prompts
- Example: `git -C /d/projects/TheRock log --oneline -10` (not `cd
  /d/projects/TheRock && git log --oneline -10`)

### Review Workflow

Code reviews happen at two levels: **comprehensive reviews** (full PR/branch
analysis) and **inline reviews** (quick feedback during iteration).

#### Comprehensive Code Reviews

When you say "review this PR" or "review my branch", Claude performs a
comprehensive code review using the system in `reviews/`.

**Triggers** - any of these invoke the review system:

```
Review this PR: https://github.com/ROCM_SDK/TheRock/pull/2761
Review PR https://github.com/ROCM_SDK/TheRock/pull/2761
Can you review https://github.com/ROCM_SDK/TheRock/pull/2761
Review my current branch
Do a style review of my changes
```

**Skills:**

| Command | Description |
|---------|-------------|
| `/review-pr <URL> [types...]` | Review a GitHub PR |
| `/review-branch [types...]` | Review the current local branch |

**Review types** (optional - defaults to comprehensive):
- `style` - Code formatting, naming, conventions
- `tests` - Test coverage and quality
- `documentation` - Docs, comments, help text
- `architecture` - Design, patterns, structure
- `security` - Vulnerabilities, validation, secrets
- `performance` - Efficiency, scaling, resources

**Examples:**

```bash
# Comprehensive review (all aspects)
/review-pr https://github.com/ROCM_SDK/TheRock/pull/2761

# Focused reviews
/review-pr https://github.com/ROCM_SDK/TheRock/pull/2761 style
/review-branch tests security

# Natural language
Review this PR with focus on architecture:
https://github.com/ROCM_SDK/TheRock/pull/2761
Do a security review of my branch
```

**Output files:**
- PR reviews: `reviews/pr_{REPO}_{NUMBER}.md` (or `_style.md`, `_tests.md`,
  etc.)
- Branch reviews: `reviews/local_{COUNTER}_{branch-name}.md`

**Severity levels:**
- `❌ BLOCKING` - Must fix before human review
- `⚠️ IMPORTANT` - Should fix before human review
- `💡 SUGGESTION` - Nice to have
- `📋 FUTURE WORK` - Out of scope for this PR

**Documentation:** See `reviews/README.md` for full details.

#### Inline Reviews (Quick Iteration)

For quick feedback during development, add inline comments with `RVW:` or
`RVWY:` markers:

| Marker | Meaning |
|--------|---------|
| `RVW:` | Discuss - Claude proposes fix, waits for confirmation |
| `RVWY:` | YOLO - Claude makes the fix without asking |

```python
# RVW: This logic seems backwards - let's discuss
# RVWY: Add error handling here
```

Then ask Claude to "process review comments" or "fix the RVW comments".

#### Documenting Experiments

When running local experiments (e.g., testing with downloaded CI artifacts),
always include full command + output in the review or notes — not just a
prose summary. Others need to see exactly what was run and what came back.

- Inline the full `$ command` and its output in markdown code blocks
- If logs are too large to inline, save them to a local file (e.g., in
  `/d/scratch/claude/`) so they can be uploaded to a gist for sharing
- Always test with the ROCM_SDK-built libraries, not system-installed ones;
  comparing against system versions can be useful for diagnosing issues
  but isn't the target test configuration

### Task Tracking

Track work items in `tasks/active/`.

**Quick reference:**
- Start a task: `/task task-name` or "I'm working on task-name"
- Create new task: Copy `tasks/example-task.md` template
- Complete a task: Move to `tasks/completed/`

### Tools

- [List common tools: compilers, rocm-cmake, etc.]

## Reference

- [ROCM_SDK Documentation](https://rocm.docs.amd.com/)
- [TheRock repository](https://github.com/ROCM_SDK/TheRock)

## Notes

[Add your ongoing notes, discoveries, and context here as you work]
- Note that TheRock is a super-project. The builds under the submodules (like
  rocm-systems) are sub-projects. Since dependency management is handled by the
  super-project, you want to refer to those build rules. For example, in the
  case of ROCR-Runtime and clr, see the `core/CMakeLists.txt` file. This is
  documented in docs/development/build_system.md.
- Never do `git push` without explicit authorization.
- Do not amend commits without explicit authorization. Stage changes and ask for
  reviews before commiting.
- Don't be a sycophant and stroke my ego about how right I am when I make
  suggestions. Remember that I can be wrong too and feel free to engage in light
  debate if my reasoning seems unsound but accept when I make a decision.
- Don't claim that the result of work is "production" code or use shaky metrics
  to justify how things are progressing. Just say how things are without
  superlatives.
- Before committing to rocm-kpack, run pre-commit.
- When writing design docs, always include an "Alternatives Considered" section
  to list major, rejected options. Don't include nit-picky differences, just
  major architectural alternatives.


# AGENTS.md

# Codex Instructions for This Workspace

This repository contains for ROCM_SDK build infrastructure work. The
source repositories usually live beside this repo, not inside it. Start by
reading `directory-map.md`, then open the relevant task, review, or plan docs.

`AGENTS.md` is the shared instruction source for Codex and Claude Code.
In Codex, adapt Claude-specific mechanics as follows:

- Claude slash commands in `.claude/commands/` are workflow recipes for Codex.
  Treat requests like `/review-pr`, `/review-branch`, `/task`, and `/wip` as
  natural-language instructions, not as commands Codex can execute directly.
- Claude subagents in `.claude/agents/` are specialist notes. Read them when
  they match the task. Do not spawn Codex subagents unless the user explicitly
  asks for delegated or parallel agent work.
- Output styles under `.claude/output-styles/` are Claude-specific. Follow the
  user's current tone and the normal Codex response rules.

## Workspace Rules

- Check the active repository with `git status --short` before editing.
- Keep file lines at 120 characters or fewer; commit, PR and issue text follows
  the 50/72 targets above.
- Prefer a statement, function call, or expression on one line when the
  complete line stays within 120 characters. Do not wrap it solely to satisfy
  a shorter line-length convention.
- Never revert, reset, amend, push, or force-push unless the user explicitly
  asks for that operation.
- Prefer relative paths in commands and patches where practical. When reporting
  changed files, use clickable absolute links.
- Use `rg`/`rg --files` for searches.
- Use `git -C <path>` when operating on sibling ROCM_SDK repositories from this
  meta-workspace.
- Avoid long ROCM_SDK builds unless the user asks for them or confirms the
  scope.
  Configure and inspect first; build the smallest useful target.

### Mandatory Unix Line Endings

These requirements apply to every text file without exception:

- **NEVER write DOS/Windows CRLF or mixed line endings. Always write Unix LF.**
- This prohibition includes source, configuration, documentation, scripts,
  generated text, patch files, batch files, and newly created files.
- For WSL/Linux workspaces, use Linux-native tools for reads, writes, edits,
  formatting, generation, copying, and line-ending checks.
- Never use Windows PowerShell, `cmd.exe`, Windows-native formatters, or
  host-side file APIs to write files under WSL paths.
- EOL verification always covers the **entire changed working tree**, including
  changes which existed before the current task. Never limit checks to files
  believed to be in scope, files intentionally touched, or a hand-picked path
  list.
- Before editing, inspect every modified, staged, and untracked file for CRLF
  or mixed endings. Repeat this repository-wide inspection before reporting
  completion.
- Use Git-generated file lists for verification. For example, inspect all
  tracked changes with `git diff HEAD --name-only -z` and all new files with
  `git ls-files --eol --others --exclude-standard`.
- Every changed or new text file must report `w/lf`. Binary files may report
  `w/-`.
- If any changed or new text file reports `w/crlf` or `w/mixed`, normalize the
  complete file to LF immediately while preserving its content.
- LF normalization of changed or new text files is always required hygiene and
  is in scope. Never classify it as unrelated cleanup, preserve CRLF because it
  was pre-existing, or postpone it for another task.
- Re-run the repository-wide EOL inspection after formatters, generators,
  patch application, file copies, tests, or any other command which may write
  files.
- `git diff --check` is an additional check; it is not an EOL verification
  substitute.
- A task is not complete while any changed or new text file has CRLF or mixed
  endings. Do not claim completion, success, or clean validation until every
  such file has been converted and rechecked.

## GitHub And Network Access

The Codex sandbox may block outbound sockets and may not see the Windows
keyring token used by `gh`. If a sandboxed `gh` or remote Git command fails with
a socket or auth error, rerun the same operation with sandbox escalation instead
of trying to work around the sandbox.

Useful checks:

```powershell
gh auth status
gh api user --jq .login
git -C C:\Dev\TheRock-pub ls-remote --exit-code origin HEAD
```

## Review Workflow

For PR reviews, follow `reviews/README.md`, `reviews/REVIEW_GUIDELINES.md`, and
`reviews/REVIEW_TYPES.md`.

- Fetch PR metadata with `gh pr view <URL> --json ...`.
- Fetch diffs with `gh pr diff <URL>`.
- When available, use CI evidence from `gh api`/`gh run` to confirm or reject
  hypotheses from the diff.
- Write the result to `reviews/pr_{REPO}_{NUMBER}.md` or a focused
  `reviews/pr_{REPO}_{NUMBER}_{TYPE}.md`.

For local branch reviews:

- Determine the target repository and base branch before diffing.
- Use the next `reviews/local_{COUNTER}_{branch-name}.md` name.
- Lead with findings, ordered by severity, with precise file/line references.

## Task Workflow

Tasks live under `tasks/active/` and `tasks/completed/`. When the user switches
tasks, read the task file, note any `repositories:` frontmatter, and summarize
status, blockers, and likely next steps before changing code.

## Commit Attribution

When any AI agent creates commits:

- Follow the Commit Message Best Practices above, including the explanatory
  prose overview and `Details:` / `Fix:` bullets. Apply the same standard to
  outer commits and embedded format-patch messages.
- Do not add `Testing` or `Tools used` chapters unless the user requests them.
- Preserve the required `Signed-off-by` trailer and any attribution mandated by
  the affected project. Do not add the Claude Code footer from `CLAUDE.md`.
- The exact trailer `Co-authored-by: Cursor <cursoragent@cursor.com>` is
  forbidden, as is any other `Co-authored-by: Cursor` trailer.
- After every successful commit or amend, inspect the final message using
  `git log -1 --format=%B`. Confirm the structure, 50/72 targets,
  required trailers, and absence of prohibited or unrequested sections.
- If automation adds a forbidden Cursor trailer, remove it immediately with an
  amend and inspect the message again before reporting completion.
