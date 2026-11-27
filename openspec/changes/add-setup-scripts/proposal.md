# Proposal

## Why

Setting up a new computer (or a rebuilt one) today means following `readme.md` and `docs/wsl.md` by hand:
link `~/.zshrc`, copy the pwsh profile, run `windows-terminal/install.ps1` and `wezterm/install.ps1`, set
git options, then work through every `MISSING` line from `gates.* deps`. Each step is easy to forget, and
the pwsh profile is a copy that drifts from the repo until `sprofile` copies it back. One rerunnable
script per OS makes a new machine a clone plus one command, and keeps an existing one in step after a
pull.

## What Changes

- New `setup.sh` (Linux/WSL) and `setup.ps1` (Windows) at the repo root. Each runs every config folder's
  install step for its own OS, then runs `gates.* deps`, offers to install each missing tool with the
  command `deps` prints, and runs `deps` again to report the result. Safe to run again: steps that are
  already in place change nothing.
- Convention: a config folder installs itself with `<folder>/install.sh` and/or `<folder>/install.ps1`.
  The setup scripts find them, so a new config folder needs no change to the setup scripts.
- New `shell/install.sh`: links `~/.zshrc` to `shell/.zshrc` (old file kept as `.bak`), and offers to make
  zsh the login shell.
- New `powershell/install.ps1`: writes the live pwsh profile(s) as a one-line loader that dot-sources the
  repo file, like `wezterm/install.ps1`. **BREAKING:** `sprofile` is removed: the repo file is the live
  profile, so there is nothing to copy back.
- New `git/` folder: shared git settings in `git/config` plus per-OS files, included from the global
  `~/.gitconfig` by `git/install.sh` / `git/install.ps1` (in WSL also the Windows Credential Manager
  helper). Name and email stay machine-local; setup asks for them when unset.
- `gates.ps1 deps` and `gates.sh deps`: every `MISSING` line names a command setup can run as is (same
  ` — ` separator on both, node installed before the npm tools, the npm prefix set with node on Fedora).
  New Windows rows: oh-my-posh (the pwsh profile's prompt) and scoop (installs fd and tree-sitter).
- `readme.md`, `docs/wsl.md`, `docs/dependencies.md` and `AGENTS.md` describe setup through the scripts.

## Capabilities

### New Capabilities

- `machine-setup`: the per-OS setup scripts, the per-folder install convention, offering to install
  missing tools, rerunnability, and the shared git config.

### Modified Capabilities

- `shell-profile`: the pwsh profile is installed as a loader of the repo file (like the zsh link), and
  `sprofile` goes away.
- `config-health`: the dependency check on both platforms prints a runnable install command for each
  missing tool, and Windows checks oh-my-posh and scoop.

## Impact

- New files: `setup.sh`, `setup.ps1`, `shell/install.sh`, `powershell/install.ps1`, `git/config`,
  `git/linux.config`, `git/wsl.config`, `git/windows.config`, `git/install.sh`, `git/install.ps1`.
- Changed: `gates.sh`, `gates.ps1` (`deps` lines), `powershell/Microsoft.PowerShell_profile.ps1`
  (`sprofile` removed), `.gitattributes`/exec bits, `docs/dependencies.md`, `docs/wsl.md`, `readme.md`,
  `AGENTS.md`, `TODO.md`.
- Live files the scripts write on a machine: `~/.zshrc`, `~/.gitconfig` (an include line only), the pwsh
  `$PROFILE` files, `~/.wezterm.lua` and Windows Terminal's `settings.json` (through the existing install
  scripts).
- No Neovim (Lua) code changes.
