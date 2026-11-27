# Spec Delta

## ADDED Requirements

### Requirement: PowerShell profile is the repo file
On Windows, the live pwsh profile SHALL be a one-line loader that dot-sources the repo's `powershell/Microsoft.PowerShell_profile.ps1`, so edits in the repo are the live profile without a copy step. Installing it SHALL keep a profile that isn't the loader as `.bak`.

#### Scenario: Profile is the repo file
- **WHEN** `powershell/install.ps1` has run and a new pwsh starts
- **THEN** the profile's aliases are available, and editing the repo file changes the next shell's profile

#### Scenario: Existing profile kept
- **WHEN** `$PROFILE` holds the user's own profile and `powershell/install.ps1` runs
- **THEN** the old file is kept as `$PROFILE.bak` and `$PROFILE` becomes the loader

## MODIFIED Requirements

### Requirement: Same aliases in both profiles
The zsh profile SHALL provide the PowerShell profile's aliases with the same names and effect: `nconfig` goes to the Neovim config folder, `nvc` starts Neovim restoring the project's session, `nvimf` opens Neovim on the current folder, `desk` and `doc` go to the Desktop and Documents folders, and `phelp` lists them.

#### Scenario: Go to the config
- **WHEN** the user types `nconfig` in zsh
- **THEN** the working directory becomes the Neovim config folder (`~/.config/nvim`)

#### Scenario: Restore the session
- **WHEN** the user types `nvc` in zsh inside a project
- **THEN** Neovim starts and restores that project's saved session

#### Scenario: Help lists the aliases
- **WHEN** the user types `phelp` in zsh
- **THEN** each alias above is listed with a one-line description

#### Scenario: No copy-back alias
- **WHEN** the user types `sprofile` in pwsh
- **THEN** it is not a command (the repo file is already the live profile)
