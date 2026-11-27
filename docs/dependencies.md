# Dependencies

Every tool this repo needs. `pwsh ./gates.ps1 deps` (Windows) and `./gates.sh deps` (Linux, incl. WSL) check
each row for their platform, in this order, and print `MISSING <tool> — <install command>` for each one
that is missing. `setup.ps1` / `setup.sh` run those commands as they are, so each Install cell must stay a
single runnable command (pwsh on Windows, bash on Fedora), identical to the one in the `deps` target, and
come after the rows it needs (Node.js before the npm tools, scoop before what it installs). Notes belong in
the Why column.

| Tool | Version | Platform | Why | Install (Windows) | Install (Fedora) | Check | Auth check |
|------|---------|----------|-----|-------------------|------------------|-------|------------|
| Neovim | 0.12+ | all | The config itself; `build` gate (headless startup); nvim-treesitter's `main` branch needs 0.12. On Windows `winget install` also upgrades an older version | `winget install Neovim.Neovim` | `sudo dnf install neovim` | `nvim --version` (first line ≥ `NVIM v0.12`) | — |
| Git | any | all | lazy.nvim plugin bootstrap, version control | `winget install Git.Git` | `sudo dnf install git` | `git --version` | — |
| Node.js | 20+ | all | Runs the OpenSpec CLI; Mason installs the JSON language server (`jsonls`) with npm. On Fedora npm's global prefix is set to `~/.local`, so global installs need no sudo | `winget install OpenJS.NodeJS.LTS` | `sudo dnf install nodejs npm && npm config set prefix ~/.local` | `node --version` | — |
| StyLua | 2.x | all | `format` gate (`stylua --check`) | `winget install JohnnyMorganz.StyLua` | `npm i -g @johnnymorganz/stylua-bin` | `stylua --version` | — |
| OpenSpec CLI | 1.x | all | Change tracking, `validate` gate | `npm i -g @fission-ai/openspec` | `npm i -g @fission-ai/openspec` | `openspec --version` | — |
| OpenCode CLI | 1.x or 2.x | all | Server behind the `opencode.nvim` panel (`<leader>o…` in standalone Neovim) | `npm i -g @opencode/cli` | `npm i -g @opencode/cli` | `opencode --version` | provider connected: run `opencode`, then `/connect` (manual, once per platform) |
| PowerShell | 7+ | Windows | Runs `gates.ps1`; runtime shell for standalone Neovim on Windows (`:terminal`, `:!`, `system()`) | `winget install Microsoft.PowerShell` | — | `pwsh --version` | — |
| oh-my-posh | any | all | Prompt in the pwsh profile and `shell/.zshrc` (`ys` theme). The Fedora installer needs `awk`, which the Fedora WSL image lacks; themes go to `~/.cache/oh-my-posh/themes` | `winget install JanDeDobbeleer.OhMyPosh` | `sudo dnf install gawk unzip && curl -s https://ohmyposh.dev/install.sh \| bash -s -- -d ~/.local/bin` | `oh-my-posh --version` | — |
| scoop | any | Windows | Installs fd and tree-sitter (no winget packages) | `Invoke-RestMethod get.scoop.sh \| Invoke-Expression` | — | `Get-Command scoop` | — |
| ripgrep | any | all | snacks picker grep (`<leader>fa`/`<leader>fw` in standalone Neovim); files picker fallback when `fd` is missing | `winget install BurntSushi.ripgrep.MSVC` | `sudo dnf install ripgrep` | `rg --version` | — |
| fd | any | all | snacks projects picker (`<leader>fP`, `p` on the start screen) scans for projects with it; the files picker (`<leader>ff`) prefers it over `rg` | `scoop install fd` | `sudo dnf install fd-find` | `fd --version` | — |
| lazygit | any | all | Git panel (`<leader>gg` in standalone Neovim, through snacks). The Fedora COPR build is old (0.47) but works | `winget install JesseDuffield.lazygit` | `sudo dnf copr enable atim/lazygit && sudo dnf install lazygit` | `lazygit --version` | — |
| tree-sitter CLI | 0.26.1+ | all | nvim-treesitter (`main`) builds the C#, XML, JSON, PowerShell and Python parsers with it | `scoop install tree-sitter` | `sudo dnf install tree-sitter-cli` | `tree-sitter --version` (≥ 0.26.1) | — |
| C compiler (MSVC) | VS Build Tools with VC tools | Windows | The tree-sitter CLI compiles parsers with it (found through the VS installer; `cl` needn't be on `PATH`). The install adds the "Desktop development with C++" workload | `winget install Microsoft.VisualStudio.2022.BuildTools --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --passive --wait"` | — | `vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64` prints a path | — |
| gcc | any | Linux | The tree-sitter CLI compiles parsers with it | — | `sudo dnf install gcc` | `gcc --version` | — |
| make | any | Linux | The tree-sitter CLI builds parsers with it | — | `sudo dnf install make` | `make --version` | — |
| trash-cli | any | Linux | Explorer delete (`d` in `<leader>fe`) goes to the freedesktop trash; without a trash tool snacks deletes permanently | — | `sudo dnf install trash-cli` | `command -v trash` | — |
| zsh | 5.x | Linux | Login shell; runs `shell/.zshrc` (the aliases and prompt) and the terminal panel | — | `sudo dnf install zsh` | `zsh --version` | — |
| fzf | 0.48+ | Linux | `shell/.zshrc`: fuzzy `Ctrl+R` history, `Ctrl+T` file, `Alt+C` cd (`fzf --zsh`); without it `Ctrl+R` is zsh's plain history search | — | `sudo dnf install fzf` | `fzf --version` | — |
| zsh-autosuggestions | any | Linux | `shell/.zshrc`: grey history suggestion while typing | — | `sudo dnf install zsh-autosuggestions` | `/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh` exists | — |
| zsh-syntax-highlighting | any | Linux | `shell/.zshrc`: colours the command line as you type | — | `sudo dnf install zsh-syntax-highlighting` | `/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh` exists | — |
| win32yank | any | WSL | The `+`/`*` registers use the Windows clipboard through it (ships with Windows Neovim) | — | `mkdir -p ~/.local/bin && ln -sf "/mnt/c/Program Files/Neovim/bin/win32yank.exe" ~/.local/bin/` | `command -v win32yank.exe` | — |
