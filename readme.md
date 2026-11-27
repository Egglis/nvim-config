# nvim

My Neovim config, for Windows and WSL (Fedora). It also works inside VSCode through vscode-neovim, with keymaps only. Also contains my pwsh and zsh profiles.

## Install

- **Windows:** clone to `%LOCALAPPDATA%\nvim`
- **WSL:** clone to `~/.config/nvim`, see [docs/wsl.md](docs/wsl.md)
- **zsh profile** (WSL): run `./shell/install.sh`. It links `~/.zshrc` to `shell/.zshrc` (an existing file is
  kept as `.bak`) and offers to make zsh the login shell.
- **git** (WSL): run `./git/install.sh`. It includes `git/config`, `git/linux.config` and `git/wsl.config`
  from `~/.gitconfig` (default branch, line endings, Windows Credential Manager) and asks for your name and
  email if unset.
- **Windows Terminal** (both): run `pwsh windows-terminal/install.ps1` from the repo on Windows. It adds
  the Neovim key bindings (Ctrl+ø zooms the terminal, Ctrl+æ toggles terminal mode) to Windows Terminal's
  `settings.json`, keeping everything else. From WSL: `pwsh.exe -ExecutionPolicy Bypass -File "$(wslpath -w
  windows-terminal/install.ps1)"` (Windows won't run an unsigned script from the WSL share otherwise). The
  live file is `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json`.
- **WezTerm** (Windows): run `pwsh wezterm/install.ps1`. It writes `~/.wezterm.lua` as a one-line loader of
  `wezterm/wezterm.lua`, so repo edits apply on save. Opens Fedora (WSL `FedoraLinux-45`) in `~`, no tab bar or padding, and
  Ctrl+ø / Ctrl+æ send the same keys as in Windows Terminal. Copy/paste like Windows Terminal: Ctrl+C copies a
  selection (otherwise it interrupts as usual), Ctrl+V and right-click paste. Ctrl++ / Ctrl+- / Ctrl+0 zoom the text inside the window (the window keeps its size). An existing `~/.wezterm.lua` is
  kept as `.bak`.

Required tools: [docs/dependencies.md](docs/dependencies.md). What each feature does: [openspec/specs/](openspec/specs/). Rules and
design decisions: [AGENTS.md](AGENTS.md).
