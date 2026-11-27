# Spec Delta

## Purpose

Sets up a new or existing computer from a clone of this repo with one rerunnable command per OS: it
installs every config folder's files into place and gets the tools in `docs/dependencies.md` installed.

## ADDED Requirements

### Requirement: One setup script per OS
The repo root SHALL contain `setup.sh` (bash, Linux including WSL) and `setup.ps1` (PowerShell 7, Windows). Each SHALL run from any working directory, act on the checkout it lives in, and end by printing `SETUP_EXIT:<n>` and exiting with `<n>`.

#### Scenario: Run on Linux
- **WHEN** the user runs `./setup.sh` in WSL from any folder
- **THEN** the install steps and dependency check of that checkout run, and it prints `SETUP_EXIT:0` and exits 0 when every step succeeded and the closing check printed `DEPS_EXIT:0`

#### Scenario: Run on Windows
- **WHEN** the user runs `pwsh ./setup.ps1` on Windows
- **THEN** the Windows install steps and the Windows dependency check run

### Requirement: Config folders install themselves
Each config folder that needs an install step SHALL provide `<folder>/install.sh` for Linux and/or `<folder>/install.ps1` for Windows. A setup script SHALL run every such step for its own OS, one folder at a time in name order, and SHALL NOT run the other OS's steps.

#### Scenario: New folder is picked up
- **WHEN** a folder `foo/` with `foo/install.sh` is added and `./setup.sh` is run
- **THEN** `foo/install.sh` runs without any change to `setup.sh`

#### Scenario: Windows-only folder in WSL
- **WHEN** `./setup.sh` runs in WSL
- **THEN** `wezterm/install.ps1` and `windows-terminal/install.ps1` are not run

#### Scenario: A step fails
- **WHEN** one folder's install step exits non-zero
- **THEN** the remaining steps and the dependency check still run, the failed folder is named in the summary, and the setup script exits non-zero

### Requirement: Setup is rerunnable
Running a setup script again SHALL leave a machine that is already set up unchanged. An install step SHALL replace a live file that isn't already its own link or loader only after keeping it as `<file>.bak`.

#### Scenario: Second run
- **WHEN** `./setup.sh` is run twice in a row with all tools installed
- **THEN** the second run changes no file, offers no install, and ends with `DEPS_EXIT:0`

#### Scenario: Existing profile
- **WHEN** `~/.zshrc` is a regular file and `./setup.sh` runs
- **THEN** the old file is kept as `~/.zshrc.bak` and `~/.zshrc` becomes the link to the repo's `shell/.zshrc`

### Requirement: Missing tools are offered for install
After the install steps, a setup script SHALL run the dependency check (`gates.sh deps` / `gates.ps1 deps`). For each tool reported missing it SHALL show the install command and ask before running it; nothing is installed without a yes. It SHALL then run the dependency check again and report its result.

#### Scenario: Install one tool
- **WHEN** `fzf` is missing and the user answers yes for it
- **THEN** setup runs `sudo dnf install fzf`, and the closing dependency check no longer lists fzf

#### Scenario: Not a terminal
- **WHEN** a setup script runs without `--yes` and its input isn't a terminal
- **THEN** it offers nothing, installs nothing, and lists the missing tools with their commands

#### Scenario: Decline
- **WHEN** the user answers no to every offered install
- **THEN** nothing is installed, and the closing check lists the same missing tools and prints `DEPS_EXIT:1`

#### Scenario: Install all without asking
- **WHEN** a setup script is run with `--yes` (`-Yes` on Windows)
- **THEN** every offered install command is run without a prompt

#### Scenario: An install fails
- **WHEN** an install command exits non-zero
- **THEN** setup says so, carries on with the next offered tool, and the closing check still lists the tool

### Requirement: Logins are left to the user
A setup script SHALL NOT run a login or authentication. When a dependency needs one (e.g. opencode `/connect`), setup SHALL print the command for the user to run.

#### Scenario: opencode provider
- **WHEN** setup finishes
- **THEN** it reminds the user to run `opencode` and `/connect` once on this platform, and runs neither itself

### Requirement: Shared git settings
The repo SHALL hold shared git settings in `git/config` and per-platform settings in `git/linux.config`, `git/wsl.config` and `git/windows.config`. Its install steps SHALL add include lines for the files that apply to the platform to the global git config, once each, and keep everything else in it.

#### Scenario: Include added once
- **WHEN** `git/install.sh` runs twice in WSL
- **THEN** `git config --global --get-all include.path` lists `git/config`, `git/linux.config` and `git/wsl.config` once each, and the existing `user.name` is unchanged

#### Scenario: Line endings per platform
- **WHEN** setup has run on Windows and in WSL
- **THEN** `git config core.autocrlf` is `true` on Windows and `input` in WSL

#### Scenario: Identity is machine-local
- **WHEN** `git config --global user.email` is unset and the git install step runs interactively
- **THEN** it asks for the name and email and writes them to the global config, not to a repo file
