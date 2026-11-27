# Design

## Context

See `proposal.md` for the why. The current state:

- Install steps exist for two folders only, both Windows: `windows-terminal/install.ps1` (merges
  `neovim.json` into `settings.json`, keeps `.bak`, throws if Windows Terminal has never started) and
  `wezterm/install.ps1` (writes `~/.wezterm.lua` as a `dofile` loader, keeps `.bak`). Both are already
  rerunnable. `shell/.zshrc` is linked by hand (`docs/wsl.md` §6), the pwsh profile is copied by hand and
  copied back with `sprofile` (from `Documents\WindowsPowerShell`, i.e. the Windows PowerShell 5.1 path).
- `gates.sh deps` / `gates.ps1 deps` print `MISSING <tool> — <command>` lines, but not uniformly: some
  Windows lines use ` - `, the WSL `win32yank` line ends in `(see docs/wsl.md)`, the MSVC line ends in
  prose (`, with the C++ workload`), `stylua` (npm on Fedora) is checked before `node`, and Fedora's
  `npm config set prefix ~/.local` lives only in the docs. Windows doesn't check oh-my-posh (the pwsh
  profile's prompt) or scoop (the install command for fd and tree-sitter).
- This WSL machine's `~/.gitconfig` holds `user.*`, the Windows Credential Manager helper,
  `init.defaultBranch = master` and `core.autocrlf = input`, all set by hand from `docs/wsl.md` §5.
- `.gitattributes` already forces LF for `*.sh`.

## Goals / Non-Goals

**Goals:**
- A machine with the repo cloned to its usual place is one command away from set up, on each OS, and
  the same command brings an existing machine back in step after a pull.
- The tool list stays in one place per OS (the `deps` target, mirrored in `docs/dependencies.md`):
  setup reuses it instead of keeping a third copy.

**Non-Goals:**
- Bootstrapping before the clone: installing WSL/Fedora, `/etc/wsl.conf`, git and pwsh 7 themselves,
  and the clone stay manual steps in `docs/wsl.md` / `readme.md`.
- Running Windows steps from WSL or the reverse (each script does its own OS; user's choice).
- macOS, other distros' package managers (install commands stay Fedora `dnf`).
- Logins (opencode `/connect`, GitHub credentials).
- Uninstall.

## Decisions

### D1. Setup discovers `*/install.sh` / `*/install.ps1`, one level deep, in name order
`setup.sh` runs `bash <folder>/install.sh` for every match of `*/install.sh`; `setup.ps1` runs
`pwsh -NoProfile -File <folder>/install.ps1` for every `*/install.ps1`. Each step runs in its own process
with the repo root as working directory, so a step that throws (both existing scripts use
`$ErrorActionPreference = "Stop"`) fails alone with a non-zero exit, and setup carries on and names it in
the summary. Each step is announced with a `== <folder>` header.
*Alternative:* an explicit list in each setup script. Rejected: the TODO's point is "add a folder, it's
part of setup", and an explicit list is a second place to forget.

### D2. Setup reuses `deps` output as the install list
Setup runs `gates.* deps` as a child process, keeps its output, and parses lines matching
`^MISSING (.+?) — (.+)$` into (tool, command). For each, in order, it asks
`Install <tool>? <command> [y/N/a(ll)/q(uit)]`; `a` says yes to the rest, `q` stops offering. Commands run
with `bash -c` / `pwsh -NoProfile -Command`. Then it runs `deps` again and prints its output; the closing
`DEPS_EXIT` decides setup's exit code together with the install steps.
- One round only: a command that only works after an earlier one (npm tools after node) is ordered after
  it by `deps` itself (spec: config-health "Install order"). If an earlier one failed, the later one fails
  too and is reported; rerunning setup is the retry.
- `--yes` / `-Yes` answers yes to everything. Without it, when stdin isn't a terminal
  (`[ -t 0 ]` / `[Console]::IsInputRedirected`), setup offers nothing and prints the list.
- Windows: winget/scoop installs don't change the running process's `PATH`. Before the closing check,
  setup reloads `$env:Path` from the Machine and User environment, so the child `deps` sees new tools.
*Alternative:* a separate install table in setup, or `deps --install`. Rejected: a third copy of the tool
list, or mixing an interactive installer into a gate that must stay a pure check.

### D3. `deps` lines become runnable
In both `gates.*`: one separator (` — `), no trailing prose, and checks reordered so prerequisites come
first. Concretely:
- Fedora `node`: `sudo dnf install nodejs npm && npm config set prefix ~/.local`; `node` moves before
  `stylua`, `openspec`, `opencode`.
- WSL `win32yank`: `mkdir -p ~/.local/bin && ln -sf "/mnt/c/Program Files/Neovim/bin/win32yank.exe" ~/.local/bin/`.
- Windows MSVC: `winget install Microsoft.VisualStudio.2022.BuildTools --override "--add
  Microsoft.VisualStudio.Workload.VCTools --includeRecommended --passive --wait"`.
- Windows new rows: `scoop` (`Invoke-RestMethod get.scoop.sh | Invoke-Expression`, before `fd` and
  `tree-sitter`), `oh-my-posh` (`winget install JanDeDobbeleer.OhMyPosh`, which also provides the
  `themes` folder the profile reads).
`docs/dependencies.md` rows match the commands exactly.

### D4. Install steps: link or loader, `.bak` once, no change when already in place
Every step first checks whether the live file is already what it would write (the link target, or the
loader's exact text) and then prints `ok` and does nothing; otherwise it moves the old file to `.bak` and
writes. This is what `wezterm/install.ps1` already does.
- `shell/install.sh`: `~/.zshrc` → symlink to `<repo>/shell/.zshrc` (absolute path of the checkout, so a
  clone outside `~/.config/nvim` still works). If the login shell (`getent passwd $USER`) isn't zsh, ask
  `Make zsh your login shell? [y/N]` and run `sudo usermod -s "$(command -v zsh)" "$USER"`; skipped when
  zsh isn't installed yet (the next setup run, after `deps` installed it, offers it).
- `powershell/install.ps1`: writes the loader `. "<repo>\powershell\Microsoft.PowerShell_profile.ps1"` to
  both `<Documents>\PowerShell\Microsoft.PowerShell_profile.ps1` (pwsh 7's `$PROFILE`) and
  `<Documents>\WindowsPowerShell\Microsoft.PowerShell_profile.ps1` (5.1, where `sprofile` copied from
  today). `<Documents>` is `[Environment]::GetFolderPath('MyDocuments')`, which follows OneDrive
  redirection. A `-DocumentsPath` parameter overrides it for testing, like `-SettingsPath` in
  `windows-terminal/install.ps1`. `sprofile` and its `phelp` line go from the profile.
*Alternative:* symlinks for the pwsh profile. Rejected: need Developer Mode or admin on Windows.

### D5. git: include files, not a managed `~/.gitconfig`
`git/config` holds shared settings (`init.defaultBranch = master`), `git/linux.config`
`core.autocrlf = input`, `git/windows.config` `core.autocrlf = true`, `git/wsl.config` the Windows
Credential Manager helper path from `docs/wsl.md`. The install steps add each applicable absolute path
with `git config --global --add include.path <path>` unless `--get-all include.path` already lists it.
Includes are appended at the end of `~/.gitconfig`, so the repo's values win over older hand-set
duplicates, which are left alone (spec: keep everything else). If `user.name` or `user.email` is unset,
the step asks for them when interactive and setup isn't `--yes`; otherwise it prints the
`git config --global user.…` commands.
WSL detection is the same as `gates.sh`'s `is_wsl` (copied into `git/install.sh`; a shared helper file
for one function isn't worth it).
*Alternative:* link `~/.gitconfig` to a repo file. Rejected: the identity and any machine-local settings
would then live in the repo.

### D6. Output and exit code like the gates
Setup ends with a summary (failed steps, missing tools left) and `SETUP_EXIT:<n>`: 0 only if every step
exited 0 and the closing `deps` printed `DEPS_EXIT:0`. It ends with the reminder to run `opencode` →
`/connect` once per platform. `setup.ps1` starts with `#Requires -Version 7`.

### D7. Line endings and exec bits
`setup.sh` gets the exec bit in git (`git update-index --chmod=+x`); `*/install.sh` are run with `bash`
by setup, so they need none but get it for running by hand. `.gitattributes` already covers `*.sh`;
`git/*.config` and `git/config` get `text eol=lf` (git reads either, but one checkout serves both
platforms).

## Risks / Trade-offs

- [Windows Terminal never started on a new machine → `windows-terminal/install.ps1` throws] → the step
  fails alone, the summary says why; start Windows Terminal once and rerun setup.
- [Install commands run with `sudo` or UAC prompts mid-setup] → each is shown before it runs and needs a
  yes (unless `--yes`).
- [`deps` output format becomes an interface setup depends on] → the format is now a spec requirement
  (config-health), and both scripts sit next to each other in the repo.
- [Old hand-set `core.autocrlf` / `credential.helper` in `~/.gitconfig` duplicate the include] → harmless
  (the include comes later and wins); the user can delete them.
- [Removing `sprofile`] → a machine whose live profile isn't yet the loader keeps working; setup replaces
  it (with `.bak`), after which `sprofile` has no purpose.

## Migration Plan

On this PC: run `./setup.sh` in WSL (expect: `~/.zshrc` already `ok`, git includes added, nothing to
install) and `pwsh ./setup.ps1` on Windows (pwsh profile becomes the loader, old one in `.bak`; diff the
`.bak` against the repo file first so nothing only-live is lost). Rollback: restore the `.bak` files and
remove the `include.path` lines with `git config --global --unset-all include.path`.
