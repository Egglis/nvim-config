# Spec Delta

## ADDED Requirements

### Requirement: Dependency lines carry a runnable install command
On both platforms, every line `deps` prints for a missing tool SHALL have the form `MISSING <tool> — <install>`, where `<install>` is a shell command (bash on Linux, pwsh on Windows) that installs it when run as is, with no comments or prose. Tools SHALL be checked in an order that lets their commands run top to bottom.

#### Scenario: Runnable command
- **WHEN** `fzf` is missing and `./gates.sh deps` runs
- **THEN** it prints `MISSING fzf — sudo dnf install fzf`

#### Scenario: Install order
- **WHEN** Node.js and StyLua are both missing on Fedora
- **THEN** the `node` line comes before the `stylua` line, and its command also sets npm's global prefix to `~/.local`

#### Scenario: Same separator on Windows
- **WHEN** `rg` is missing and `pwsh ./gates.ps1 deps` runs
- **THEN** it prints `MISSING rg — winget install BurntSushi.ripgrep.MSVC`

### Requirement: Windows dependency check covers the profile's tools
`pwsh ./gates.ps1 deps` SHALL also check oh-my-posh (the pwsh profile's prompt) and scoop (installs fd and tree-sitter), with matching rows in `docs/dependencies.md`, and scoop SHALL be checked before the tools it installs.

#### Scenario: oh-my-posh missing on Windows
- **WHEN** `oh-my-posh` is not on `PATH` and `pwsh ./gates.ps1 deps` runs
- **THEN** it prints a `MISSING oh-my-posh — winget install JanDeDobbeleer.OhMyPosh` line and `DEPS_EXIT:1`
