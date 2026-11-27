# Agent Guide — Neovim Config

This document provides context for AI agents working on this Neovim configuration repository.

---

## Repository Purpose

This is a personal Neovim configuration that supports **two runtime environments**:

1. **Standalone Neovim** — full plugin stack, LSP, completions, pickers, etc.
2. **VSCode via vscode-neovim extension** — minimal mode; no plugins loaded, only keymaps that delegate to VSCode commands.

The same config repo is used for both. The entry point (`init.lua`) branches on `vim.g.vscode` at startup.

**Platforms:** the same `master` is checked out on Windows (`%LOCALAPPDATA%\nvim`) and in WSL (Fedora,
`~/.config/nvim`). Platform checks are `has("win32")` and `has("wsl")`, kept in `config/options.lua` (shell,
WSL clipboard, WSL URL opener) plus the few existing ones in `keymaps/regular.lua` and `plugins/snacks.lua`.
Plugin specs don't branch on the OS otherwise.

---

## Directory Structure

```
nvim/
├── init.lua                        # Entry point — conditional boot logic
├── AGENTS.md                       # This file
├── gates.ps1                       # OpenSpec gate targets (build/format/validate/deps), Windows
├── gates.sh                        # Same targets for Linux/WSL (bash); keep the two in step
├── stylua.toml                     # Lua formatting standard (used by the format gate)
├── docs/dependencies.md            # Required tools per platform, checked by `gates.ps1 deps` / `gates.sh deps`
├── openspec/                       # OpenSpec specs and changes
├── .opencode/                      # OpenSpec /opsx-* commands and skills
├── readme.md                       # Minimal readme
├── TODO.md                         # Ideas not yet started (each becomes an OpenSpec change)
├── lazy-lock.json                  # Pinned plugin versions (commit lockfile)
├── nvim.code-workspace             # VSCode workspace for editing this config
├── .vscode/settings.json           # Tells VSCode Lua LSP to recognize `vim` global
├── powershell/
│   └── Microsoft.PowerShell_profile.ps1  # PowerShell profile (aliases, oh-my-posh)
├── shell/
│   └── .zshrc                      # zsh profile for Linux/WSL (same aliases, oh-my-posh); ~/.zshrc links to it
├── windows-terminal/
│   ├── neovim.json                 # Only the Neovim-related Windows Terminal actions + key bindings (Ctrl+ø zoom, Ctrl+æ normal mode)
│   └── install.ps1                 # Merges neovim.json into the live Windows Terminal settings.json (from WSL: pwsh.exe -ExecutionPolicy Bypass)
├── wezterm/
│   ├── wezterm.lua                 # WezTerm config: default domain WSL:FedoraLinux-45 (in ~), Hack Nerd Font Mono, no tab bar/padding (tokyonight bg fills the leftover strip), Ctrl+ø/Ctrl+æ → <F13>/<F14>, Ctrl+C copies a selection (else passes through), Ctrl+V/right-click paste
│   └── install.ps1                 # Writes ~/.wezterm.lua as a dofile() loader of wezterm.lua (old file kept as .bak)
└── lua/
    ├── config/
    │   ├── options.lua             # All vim options (clipboard only in standalone)
    │   ├── lazy.lua                # lazy.nvim bootstrap + setup
    │   ├── repo_accent.lua         # Per-repo accent color (statusline block + terminal title)
    │   ├── session.lua             # Per-project session: saved on exit, restored on demand
    │   ├── macros.lua              # Macro list/run/edit helpers for the <leader>fm picker
    │   └── key_hints.lua           # On/off state of which-key/precognition/hardtime, saved across restarts
    ├── keymaps/
    │   ├── shared.lua              # Active in BOTH Neovim and VSCode
    │   ├── vscode.lua              # VSCode-only (calls vscode.action())
    │   └── regular.lua             # Standalone Neovim-only
    ├── lsp/
    │   ├── servers.lua             # LSP server definitions (data only, no requires)
    │   └── keymaps.lua             # Buffer-local LSP keymaps + :Format (LspAttach autocmd)
    ├── plugins/                    # One file per plugin; auto-discovered by lazy.nvim
    │   ├── theme.lua               # tokyonight colorscheme
    │   ├── lualine.lua             # Statusline
    │   ├── lsp.lua                 # mason, mason-lspconfig, nvim-lspconfig, fidget, lazydev
    │   ├── cmp.lua                 # nvim-cmp autocompletion
    │   ├── opencode.lua            # sudo-tee/opencode.nvim AI chat panel (+ render-markdown)
    │   ├── snacks.lua              # folke/snacks.nvim (start screen + terminal + picker + file explorer + lazygit)
    │   ├── treesitter.lua          # nvim-treesitter (main): parsers + tree-sitter highlighting
    │   ├── grapple.lua             # File marks on <leader>h… (like VSCode's harpoon)
    │   ├── which-key.lua           # which-key popup of next keys, <leader> group names
    │   ├── precognition.lua        # Motion hints in the buffer (toggle)
    │   └── hardtime.lua            # Habit trainer: blocks repeated hjkl (toggle)
```

---

## Boot Logic (`init.lua`)

```
init.lua
  ├── config/options.lua            (always)
  ├── keymaps/shared.lua            (always)
  ├── if vim.g.vscode:
  │     └── keymaps/vscode.lua
  └── else:
        ├── keymaps/regular.lua
        ├── config/repo_accent.lua  (setup: title + autocmds)
        ├── config/session.lua      (setup: sessionoptions, :SessionRestore, save on VimLeavePre)
        └── config/lazy.lua         (loads all plugins)
```

**Plugins are never loaded in VSCode mode.** Do not add plugin requires outside the `else` branch.
Modules outside `plugins/` must not `require` a plugin at load time — only inside functions that run
after lazy.nvim has set up (otherwise a fresh install crashes before plugins are installed).
Don't name a folder under `lua/` after a plugin module (e.g. `lua/lazy/`) — it shadows `require`.

---

## Keybinding Architecture

The leader key is `<Space>`.

### Conventions

- Each keymap file **returns a function** — it does not execute on require. `init.lua` calls the returned function.
- `shared.lua` — safe for both environments; no plugin dependencies allowed. Leave this file as the user wrote it unless asked.
- `vscode.lua` — may use `require('vscode').action(...)` freely. Leave this file as the user wrote it unless asked.
- `regular.lua` — may use any plugin or Neovim-only API.
- Every mapping outside `shared.lua`/`vscode.lua` gets a `desc`. Prefer `<cmd>…<CR>` over `:…<CR>`.
- LSP keymaps live in `lua/lsp/keymaps.lua` (buffer-local, set from an `LspAttach` autocmd).
- Plugin-specific keymaps (e.g., the pickers) live inside the plugin's own spec file in `plugins/`.

---

## Keymaps Reference

### Shared — `lua/keymaps/shared.lua`
Active in both standalone Neovim and VSCode.

| Keys | Mode | Action |
|------|------|--------|
| `<leader>y` | n, v | Yank to system clipboard (`"+y`) |
| `<leader>p` | n, v | Paste from system clipboard (`"+p`) |
| `<` | v | Indent left, keep selection |
| `>` | v | Indent right, keep selection |
| `<C-s>` | n | Save file |
| `<Esc>` | n | Clear search highlight |
| `<C-u>` | n | Half-page up + re-center |
| `<C-d>` | n | Half-page down + re-center |
| `B` | n, v | Jump to first word of line (`0w`) |
| `E` | n, v | Jump to end of line (`$`) |
| `<C-a>` | n | Select all (`ggVG`) |
| `Ø` | n | Jump cursor into next quoted string (Norwegian keyboard) |

---

### VSCode-Only — `lua/keymaps/vscode.lua`
Only active when running inside VSCode via vscode-neovim. All mappings delegate to VSCode commands via `require('vscode').action(...)`.

| Keys | Mode | VSCode Command |
|------|------|----------------|
| `K` | n, v | Move line(s) up |
| `J` | n, v | Move line(s) down |
| `<leader>pn` | n, v | Next diagnostic/problem |
| `<leader>pp` | n, v | Previous diagnostic/problem |
| `<leader>fa` | n, v | Global search (Periscope) |
| `<leader>fd` | n, v | Format document |
| `<leader>ff` | n, v | Search in current file (Periscope) |
| `<leader>ku` | n, v | Remove comment |
| `<leader>kc` | n, v | Add comment |
| `<leader>gr` | n, v | Go to references |
| `<leader>fe` | n | Focus file explorer |
| `<leader>fg` | n | Focus Source Control panel |
| `<leader>ha` | n, v | Harpoon: add current file |
| `<leader>hh` | n, v | Harpoon: quick pick |
| `<leader>he` | n, v | Harpoon: edit list |
| `<leader>h1`–`h9` | n, v | Harpoon: jump to slot 1–9 |
| `<leader>le` | n, v | Show all open editors |
| `<leader>ee` | n, v | Focus left editor group |
| `<leader>bb` | n, v | Toggle sidebar |
| `<leader>tt` | n, v | Toggle terminal |
| `<leader>tr` | n, v | Move panel to right |
| `<leader>tb` | n, v | Move panel to bottom |

---

### Standalone Neovim — `lua/keymaps/regular.lua`
Active only in standalone Neovim.

| Keys | Mode | Action |
|------|------|--------|
| `<M-q>` (Alt+Q) | n | Go back to the last buffer (`:b#`). Windows Terminal's own `alt+q` (Close pane) binding was removed so the key reaches Neovim |
| `Ctrl+æ` (`<F14>`) | t, n | Toggle a terminal between terminal mode and normal mode (see Terminal) |
| `<leader>ns` | n | Open the .NET user secrets (`%APPDATA%\Microsoft\UserSecrets\<UserSecretsId>\secrets.json`) of the current `.csproj`, else the nearest one above the current file/cwd. Creates the file as `{}` if missing; warns if there's no `.csproj` or no `<UserSecretsId>` |
| `<leader>bd` | n | Close the current buffer, keeping the window (`Snacks.bufdelete`; defined in `plugins/snacks.lua`) |
| `<leader>bo` | n | Close all other buffers (`Snacks.bufdelete.other`; defined in `plugins/snacks.lua`) |
| `<leader>ul` | n | Toggle line wrap in the current window, with an on/off notification (defined in `plugins/snacks.lua`; see Options) |
| `<leader>qs` | n | Restore this project's session (see Sessions) |
| `n` / `N` | n | Next / previous search match, centred (`nzzzv`/`Nzzzv`: a count still applies, a closed fold around the match opens) |

`clipboard = unnamedplus` is set in `config/options.lua`, standalone only.

---

### LSP — `lua/lsp/keymaps.lua` (buffer-local, set from an `LspAttach` autocmd)
These are only active in buffers where an LSP server has attached.

| Keys | Action |
|------|--------|
| `<leader>rn` | Rename symbol |
| `<leader>ca` | Code actions |
| `<leader>cf` | Format the buffer with the attached server (`vim.lsp.buf.format()`; like VSCode's Format Document, e.g. JSON via `jsonls`) |
| `<leader>gd` | Picker: go to definition |
| `<leader>gr` | Picker: go to references |
| `<leader>gi` | Picker: go to implementation |
| `<leader>td` | Picker: type definition |
| `<leader>ds` | Picker: document symbols |
| `<leader>ws` | Picker: workspace symbols (live search) |
| `K` | Hover documentation |
| `<C-k>` | Signature help |
| `gD` | Go to declaration |

User command `:Format` → `vim.lsp.buf.format()` (same as `<leader>cf`).

---

### Start screen — `lua/plugins/snacks.lua`
Standalone only. snacks dashboard, shown when Neovim starts with **no** file or folder argument (plain
`nvim`); `nvim file` and `nvim .` open as before.

- **Header:** the repo name in the repo's accent color (same repo as the top bar), or "Neovim" outside a
  repo.
- **Recent files:** 5, only from the current repo when inside one, otherwise from anywhere (folders left
  by `nvim .` are skipped).
- **Projects:** 10, git roots of recent files. Confirming one does a **global** `:cd` there (the accent
  follows) and opens the file picker, like `<leader>fP` (whose list can differ a little).
- Recent files and projects get keys `1`–`9`, `0`, then letters; never a menu key or `h j k l q`.
  `j`/`k` + `<CR>` work too.

| Key | Action |
|-----|--------|
| `s` | Restore this project's session (only shown when one is saved; see Sessions) |
| `f` | Find files (`<leader>ff`) |
| `g` | Live grep (`<leader>fa`) |
| `r` | Recent files picker (`<leader>fr`) |
| `p` | Projects picker (`<leader>fP`) |
| `n` | New empty buffer, in insert mode |
| `c` | Global `:cd` to the Neovim config, then the file picker |
| `L` | `:Lazy` |
| `q` | Quit (`:qa`) |

---

### Pickers — `lua/plugins/snacks.lua`
Standalone only. snacks.nvim picker (snacks loads at startup, see Notifications). Its picker also
replaces `vim.ui.select` (e.g. code actions). opencode.nvim uses it too (`preferred_picker = "snacks"`).

Closing: `Ctrl+c` closes a picker while typing and in normal mode; `q` closes it in normal mode. `<Esc>`
never closes it: while typing it switches to normal mode (move with `j`/`k`); in normal mode it does
nothing.

| Keys | Action |
|------|--------|
| `<leader>ff` | Find files |
| `<leader>fa` | Live grep across the project (needs `rg`) |
| `<leader>fb` | Open buffers (most recent first). Close buffers from it: `<C-x>` while typing, `dd` in normal mode; `<Tab>` first to select several |
| `<leader>fh` | Help tags |
| `<leader>fr` | Recent files |
| `<leader>fw` | Grep the word under the cursor (n) or the selection (x) |
| `<leader>fd` | Diagnostics |
| `<leader>fg` | Git status (changed files) |
| `<leader>fR` | Resume the last picker with its query |
| `<leader>fm` | Macros (registers `a`–`z`): `<CR>` runs one, `<C-e>` edits it (see Macros) |
| `<leader>fP` | Recent projects (needs `fd`): confirming one does a **global** `:cd` there (repo accent follows) and opens the file picker |
| `<leader>fp` | Command palette: normal-mode key mappings + `:` commands in one list |
| `<leader>fk` | Key mappings (all modes) |
| `<leader>fc` | `:` commands |
| `<C-f>` (n, x) | Search the current file: fuzzy list of the buffer's lines in a centred float like the other pickers, with a preview pane of the file at the selected line; `<CR>` jumps to the match (`Snacks.picker.lines`, layout set in `opts.picker.sources.lines`). Like VSCode's Ctrl+F it **reopens with the last query** (applied to the current file, even after other pickers; `Snacks.picker.resume({ source = "lines" })`). **`<C-f>` inside it clears the query** and leaves you typing (a source key, so there `<C-f>` no longer scrolls the preview; `<C-b>` still scrolls up). In visual mode the selection starts a new search. Replaces Vim's page-down `<C-f>` (use `<C-d>`); in VSCode `<C-f>` is untouched |

In the palette and `<leader>fk`, mappings are found by their `desc`; mappings without one are listed only
by their keys. Confirming a mapping replays its keys. Confirming a command (palette, `<leader>fc`) runs it
if it's a user/plugin command that needs no argument (e.g. `:Lazy`); anything else, including built-ins
like `:edit`, is typed on the command line for you to finish.

> Note: `<leader>ff` means **find files** in Neovim and **search in current file** in VSCode. `<leader>fa` is a project-wide search in both. `<leader>fd` is diagnostics here but **format document** in VSCode (here: `<leader>cf`), and `<leader>fg` is git status here but **focus Source Control** in VSCode. `<leader>fe` **toggles** the file tree here but only **focuses** VSCode's explorer. These are separate code paths (not a runtime conflict) but be aware of the semantic difference. `<leader>g…` is git here (see Git), except `<leader>gd/gr/gi`, which are LSP keys; in VSCode `<leader>gr` is Go to References.

---

### File explorer — `lua/plugins/snacks.lua`
Standalone only (in VSCode `<leader>fe` focuses VSCode's explorer and `<leader>e` is unmapped). snacks' explorer, a picker source, so
it follows the picker conventions. Opened with `<leader>fe`/`<leader>e`; no new plugin, plain snacks glyphs (no
icon plugin). netrw is not replaced (no `opts.explorer`), so `nvim .` opens as before.

- `<leader>fe` toggles a **centred float laid out like the git pickers**: the tree of Neovim's cwd (with
  a filter line) on the left, a **preview** of the file under the cursor on the right (stacked when the
  screen is under 120 columns). The cursor starts in the tree, on the current file. Git status and
  diagnostics are marked.
- Opening a file (`<CR>`/`l`) opens it and **closes the float**, like the other pickers; `<leader>fe`
  reopens it at that file. `<CR>` on a folder expands/collapses it. Moving out of the float closes it.
- **`<leader>e`** toggles the same tree as the **sidebar** instead (kept as an alternative to the float):
  40 columns on the right, stays open when a file is opened (`<C-w>h`/`<C-w>l` move between it and the
  editor). Its preview is on by default and is laid over the **editor window** (a sidebar has no preview
  pane); it hides while you're in the editor and comes back in the tree. Both keys open the one
  explorer, so either key closes whichever tree is open.
- Config: `opts.picker.sources.explorer` sets the pickers' layout rule with `preview = true`,
  `jump = { close = true }`, `auto_close = true`, and overrides two of snacks' tree keys: `<c-c>` →
  `cancel` (snacks: `tcd`) and `<c-t>` → `false` (snacks: open a terminal), so the global terminal toggle
  applies. `<leader>e` passes call-level opts (they beat the source's): `preset = "sidebar"`,
  `preview = "main"`, `position = "right"`, `jump = { close = false }`, `auto_close = false`.

| Keys (in the tree) | Action |
|------|--------|
| `a` | Add a file in the folder under the cursor; a name ending in `/` makes a folder |
| `r` | Rename |
| `m` / `c` | Move / copy |
| `d` | Delete: asks first, then sends it to the trash (Recycle Bin on Windows, freedesktop trash via `trash-cli` on Linux) |
| `y` / `p` | Yank / paste files |
| `P` | Hide / show the preview (shown by default) |
| `H` / `I` | Show hidden / ignored files |
| `<BS>` / `h` | Go up to the parent folder / close a folder |
| `i` or `/` | Jump to the filter line |
| `?` | All keys |
| `Ctrl+c`, `q` | Close the tree (`<Esc>` doesn't) |
| `<C-t>` | Terminal toggle, as everywhere else |

---

### OpenCode — `lua/plugins/opencode.lua`
Standalone only. Uses the plugin's default keymaps (prefix `<leader>o`); the panel opens on the right at
40% width, and sessions are scoped to Neovim's cwd. Full list: `:help opencode.nvim` or the plugin's
`docs/configuration.md`.

| Keys | Action |
|------|--------|
| `<leader>og` | Toggle the OpenCode panel |
| `<leader>oi` | Open prompt (current session) |
| `<leader>oI` | Open prompt in a **new session** for the current workspace |
| `<leader>os` | Select session |
| `<leader>od` | Review OpenCode's changes (diff) |
| `<leader>oy` | (visual) Add selection to context |
| `<leader>oq` | Close the panel |

In the prompt: `<CR>` (normal) / `<S-CR>` sends, `@` mention, `/` slash commands, `<Esc>` closes.

---

### Key hints — `lua/plugins/which-key.lua`, `precognition.lua`, `hardtime.lua`
Standalone only (none load in VSCode). Three helpers, each with a toggle key that flips it and shows an
on/off notification. The state is saved in `stdpath("state")/key-hints.json` (`lua/config/key_hints.lua`)
and used on the next start; a missing or broken file means the defaults (which-key on, the others off).

| Keys | Action |
|------|--------|
| `<leader>uw` | which-key popup on/off. On: after a prefix like `<leader>` and 200 ms, a popup lists the next keys, with group names (`b` buffers, `c` code, `f` find, `g` git, `h` marks, `n` .NET, `o` opencode, `q` session, `t` terminal, `u` toggles). Off: no popup, but which-key still holds the prefix, so after `<leader>` it waits for the next key instead of timing out |
| `<leader>up` | precognition on/off: motion hints around the cursor in the current buffer. The first-word and end-of-line spots are labelled `B`/`E` (the `shared.lua` keys) instead of `^`/`$`, and the WORD-motion `B`/`E` hints are hidden |
| `<leader>uh` | hardtime on/off: pressing `h`/`j`/`k`/`l` (and similar) more than 3 times within a second is blocked with a hint; arrow keys are disabled. Not in snacks windows (pickers, explorer, terminals, lazygit) or the OpenCode panel; the mouse keeps working |

which-key loads on `VeryLazy`; precognition and hardtime load on `VeryLazy` only when saved on, otherwise on
their toggle key. hardtime's own setup runs 500 ms after it loads, so blocking starts then. Mappings with a
`desc` show up in the popup by name; hardtime's mappings use `desc = "which_key_ignore"`.

---

### Notifications & editor visuals — `lua/plugins/snacks.lua`
Standalone only. This is why snacks loads at startup (`lazy = false`, `priority = 1000`): its notifier
must replace `vim.notify` before anything notifies.

- **Notifications:** `vim.notify` (marks, toggles, plugins, LSP) shows as stacked popups top-right, gone
  after 3 s. `<leader>fn` lists past ones in a picker. Plain `:echo` messages still go to the (hidden,
  `cmdheight=0`) command line; `:messages` shows them.
- **Indent guides** (`snacks.indent`): a thin line per indent level, the current block's line
  highlighted; no animation. Only in file buffers (not pickers, terminals, the start screen).
- **Word highlights** (`snacks.words`): other uses of the symbol under the cursor are highlighted, from
  the LSP (`documentHighlight`), so only in buffers with a server (Lua, JSON, C#).

| Keys | Action |
|------|--------|
| `<leader>fn` | Notification history picker |
| `]]` / `[[` | Next / previous use of the symbol under the cursor (snacks.words; replaces Vim's section jumps, normal mode only) |

---

### Terminal — `lua/plugins/snacks.lua`
Standalone only (in VSCode the same keys drive VSCode's terminal). Snacks terminal running `vim.o.shell`
(pwsh with the profile on Windows, the login shell on Linux) in Neovim's cwd. No shell starts until a
key below is used. Hiding keeps the process running.

| Keys | Mode | Action |
|------|------|--------|
| `<leader>tt` | n | Focus terminal 1; hide it if already in it |
| `<C-t>` | n, t | Same as `<leader>tt`, but also works while typing in the terminal (hides the current one). Replaces Vim's tag-pop `<C-t>` |
| `N<leader>tt` | n | Same for terminal N (e.g. `2<leader>tt`) |
| `<leader>tf` | n | Focus a terminal in the current file's folder (one per folder; Neovim's cwd for buffers with no file); in a terminal it hides it |
| `<leader>tø` | n | Zoom: move the current terminal out of its split into a centred float (90% of the screen, rounded border, editor dimmed behind, the mode shown in the bottom border); again moves it back to the split. Outside a terminal it opens terminal 1 (`N<leader>tø`: terminal N) zoomed |
| `Ctrl+ø` | n, t | Same as `<leader>tø`, also while typing in the terminal. Windows Terminal sends Ctrl+ø as a plain `ø`, so its `settings.json` binds `ctrl+sc(39)` (the ø key) to `sendInput` `\u001b[25~`, which Neovim reads as `<F13>`; the mapping is on `<F13>`. That binding lives in `windows-terminal/neovim.json`; `pwsh windows-terminal/install.ps1` merges it into the live settings. Without it Ctrl+ø just types `ø`. (Alt+z is Windows Terminal's own pane zoom and never reaches Neovim) |
| `<leader>tr` | n | Move all terminals back to a right split (default) |
| `<leader>tb` | n | Move all terminals to the bottom (remembered for the session) |
| `<Esc><Esc>` | t | Terminal → normal mode (snacks' default: two `<Esc>` in quick succession; a single `<Esc>` reaches the program after a short delay). `<C-\><C-n>` (built-in) always works too |
| `Ctrl+æ` | t, n | Toggle: terminal mode → normal mode at once, and in a terminal's normal mode back to terminal mode (elsewhere it does nothing). Any terminal buffer (`keymaps/regular.lua`). Windows Terminal binds `ctrl+sc(40)` (the æ key) to `sendInput` `\u001b[26~`, read as `<F14>` (`windows-terminal/neovim.json`) |
| `q` | n (in terminal) | Hide the panel |

A terminal belongs to the cwd it was opened in: after `:cd`, `<leader>tt` opens a new one; the old one
keeps running and returns when you `:cd` back. A `<leader>tf` terminal whose folder is the cwd is the
same terminal as `<leader>tt`'s. `<leader>tr`/`<leader>tb` move only these shell terminals (including
the `<leader>tf` ones), not the lazygit float.

Zoom moves the terminal rather than showing it twice (Neovim sizes a terminal to the smallest window
showing it). Any way the float closes (unzoom, `<C-t>`, `q`, `<leader>tr`/`tb`, the shell exiting)
puts back the split options, so a hidden zoomed terminal returns as a split. The split comes back at its
default size (40%), not a size you dragged it to. lazygit isn't zoomable (it's already a float).

---

### Git — `lua/plugins/snacks.lua`
Standalone only. `<leader>gd`/`gr`/`gi` stay the LSP keys (see LSP); the git keys use the other letters,
so none of them waits on `timeoutlen`. Needs `lazygit`.

| Keys | Action |
|------|--------|
| `<leader>gg` | lazygit in a float (`Snacks.lazygit()`), themed from the colorscheme, for Neovim's cwd repo |
| `<leader>gs` | Git status picker (same as `<leader>fg`): `<Tab>` stages/unstages, `<C-r>` restores |
| `<leader>gl` | Git log picker, with each commit's diff in the preview |
| `<leader>gf` | Commits that changed the current file (follows renames) |
| `<leader>gb` | Branches: `<CR>` checks out, `<C-a>` adds, `<C-x>` deletes |
| `<leader>gB` | Blame for the current line (commit, author, message) in a float |
| `<leader>go` | Open the current file at the cursor line on the remote (GitHub) in the browser |

Outside a git repo the pickers show a "Command failed"/"No results" notification and `<leader>go` says
"Not in a git repo" (snacks' gitbrowse would otherwise raise its internal `__ignore__` error).

In lazygit, `q` quits and closes the float. `e` on a file closes the float and opens the file in **this**
Neovim (at the line, from the staging view); lazygit keeps running, so the next `<leader>gg` returns to
the same session. `<C-t>` inside lazygit hides it (the terminal toggle sees a snacks terminal), so
lazygit's own `ctrl+t` (external diff tool) is not reachable.

On Windows, snacks' `nvim-remote` edit preset uses POSIX shell syntax that lazygit's `cmd /s /c` can't
run, so `opts.lazygit.config.os` replaces it with cmd commands (`nvim --server %NVIM% --remote …`);
snacks writes them into `stdpath("cache")/lazygit-theme.yml`.

---

### Completion (nvim-cmp) — `lua/plugins/cmp.lua`
Insert/select mode. Sources: lazydev, LSP, path, buffer. LSP snippets expand via Neovim's built-in `vim.snippet`.
Menu and documentation have rounded borders; each item is `icon text Kind` (icons from snacks' picker
kind icons, the same as the LSP symbol pickers; the kind name dimmed on the right). Ghost text: the rest
of the selected item shows greyed out after the cursor.

| Keys | Action |
|------|--------|
| `<C-n>` | Next completion item |
| `<C-p>` | Previous completion item |
| `<Tab>` | Next item, else jump to next snippet placeholder, else fallback |
| `<S-Tab>` | Previous item, else jump to previous snippet placeholder, else fallback |
| `<CR>` | Confirm selection |

---

### Marks — `lua/plugins/grapple.lua`
Standalone only (in VSCode the same keys run vscode-harpoon). A short, hand-picked list of files per
project with fixed numbers, instead of tabs or a buffer bar (grapple.nvim, lazy on the keys and
`:Grapple`; no icons). Project = the git root of Neovim's cwd, else the cwd (a custom grapple scope,
re-resolved on `DirChanged`, so `:cd` switches lists at once). Lists are saved in
`stdpath("data")/grapple` (one JSON file per project), so Windows and WSL keep separate lists.

| Keys | Action |
|------|--------|
| `<leader>ha` | Mark the current file (added at the end), or unmark it if it's marked. Notifies "Marked 3: name" / "Unmarked name"; buffers without a file: "Only files can be marked" |
| `<leader>hh` | Picker of the marks (snacks source `grapple`), numbered in list order, with a preview; `<CR>` opens the file at its saved cursor. No marks: snacks says "No results found" |
| `<leader>he` | grapple's window with the list: `<CR>` or `1`–`9` opens, `dd` removes, moving lines reorders, `R` renames, `<C-s>` / `\|` open in a split; `q`/`<Esc>` close and apply the edits |
| `<leader>h1`–`h9` | Open mark N at its saved cursor; "No mark N" when there's none |

Marking never opens or closes buffers; unmarking keeps the buffer open. Numbers shift when a mark is
removed (`<leader>he` shows the order). The statusline shows `h3` after the file name when the current
file is mark 3 (the mark's name if it was renamed with `R`); that component loads grapple when the first
file buffer is shown, so marks show before any `<leader>h` key.

---

### Macros
The default keys are kept as they are (in both environments); this config only makes macros visible.

| Keys | Action (built in) |
|------|--------|
| `qq` … `q` | Record into register `q` (any `a`–`z` works), then stop |
| `Q` | Replay the **last recorded** register; `3Q` three times |
| `@q` / `@@` | Run register `q` / repeat the last register run |
| `V` (lines) + `Q` or `@q` | Run the macro once on each selected line (Neovim's `v_Q-default`/`v_@-default`) |
| `:reg q` | Show a register's keys |

Standalone only:
- **Recording indicator:** while recording, the statusline shows a red `REC @q` block right after the
  mode (`lualine.lua`); `RecordingEnter`/`RecordingLeave` refresh lualine at once. It doesn't rely on the
  command line, so it survives `cmdheight=0`.
- **`<leader>fm` macro picker** (`plugins/snacks.lua` source `macros`, helpers in `config/macros.lua`):
  the non-empty registers `a`–`z`, keys shown readably (`A;<Esc>j`, a literal `<` as `<lt>`) with a
  preview. `<CR>` runs the macro once in the window you came from (same as typing `@q`: mappings inside
  the macro apply). `<C-e>` opens it in a one-line float (`macro://q`): `:w` stores the edited keys back
  into the register (key names like `<Esc>`/`<CR>` become the keys), `q`/`<Esc>`/`:q!` close it,
  unsaved edits are dropped. With no macros, snacks says "No results found".
- No popup on `@`: a which-key register popup there was tried and dropped, because `@@` typed quickly
  after a macro then edited the wrong lines. which-key's popup on `"` still lists registers.

---

## Plugins

All plugin specs live in `lua/plugins/`. lazy.nvim auto-discovers every file in that directory — **no manual registration is needed**. Just create a new file and return a valid plugin spec.

| Plugin | File | Purpose |
|--------|------|---------|
| `folke/tokyonight.nvim` | `theme.lua` | Colorscheme (`night` style) |
| `nvim-lualine/lualine.nvim` | `lualine.lua` | Statusline: repo block, mode, `REC @q` · branch, diff, diagnostics · path from the cwd with `[+]`/`[RO]`, grapple mark (`h3`) · search count, selection size in visual mode (`4 lines`/`12 chars`/`4x12`), attached LSP servers (`roslyn_ls` + spinner/`✓` progress), filetype · progress, location. No encoding/fileformat |
| `neovim/nvim-lspconfig` | `lsp.lua` | LSP client configs |
| `mason-org/mason.nvim` | `lsp.lua` | LSP/tool installer UI |
| `mason-org/mason-lspconfig.nvim` | `lsp.lua` | Installs + enables servers (v2, `automatic_enable`) |
| `j-hui/fidget.nvim` | `lsp.lua` | LSP progress spinner |
| `folke/lazydev.nvim` | `lsp.lua` | Neovim API types for `lua_ls` (loads on `ft=lua`; also a cmp source) |
| `hrsh7th/nvim-cmp` | `cmp.lua` | Completion engine (rounded borders, snacks kind icons, ghost text) |
| `hrsh7th/cmp-nvim-lsp` | `cmp.lua` | LSP completion source |
| `hrsh7th/cmp-path` | `cmp.lua` | Path completion source |
| `hrsh7th/cmp-buffer` | `cmp.lua` | Buffer-words completion source |
| `sudo-tee/opencode.nvim` | `opencode.lua` | OpenCode chat panel on the right (lazy: `<leader>og/oi/oI`, `:Opencode`) |
| `MeanderingProgrammer/render-markdown.nvim` | `opencode.lua` | Renders markdown in OpenCode output (`ft` markdown/opencode_output) |
| `folke/which-key.nvim` | `which-key.lua` | Next-key popup with `<leader>` group names (`VeryLazy`; `<leader>uw` toggles, see Key hints) |
| `tris203/precognition.nvim` | `precognition.lua` | Motion hints in the buffer (`<leader>up`; loads at start only when saved on) |
| `m4xshen/hardtime.nvim` | `hardtime.lua` | Habit trainer (`<leader>uh`; loads at start only when saved on) |
| `MunifTanjim/nui.nvim` | `hardtime.lua` | hardtime's dependency (its `:Hardtime report` window) |
| `cbochs/grapple.nvim` | `grapple.lua` | File marks per project on `<leader>h…` (lazy: those keys, `:Grapple`, or the statusline's mark component on the first file buffer; see Marks) |
| `folke/snacks.nvim` | `snacks.lua` | Start screen, terminal panel, pickers, file explorer, lazygit float, buffer delete, notifications, indent guides and word highlights (`opts = { dashboard, terminal, lazygit, notifier, indent, words, picker }`, the explorer under `picker.sources.explorer`, the `<leader>fm` macro list under `picker.sources.macros`, the `<leader>hh` mark list under `picker.sources.grapple`; **not lazy**, `priority = 1000`, so the notifier replaces `vim.notify` before anything notifies; each snacks module still loads on first use) |
| `nvim-treesitter/nvim-treesitter` | `treesitter.lua` | `main` branch, **not lazy** (the branch doesn't support it). Installs the C#, XML, JSON, PowerShell and Python parsers and starts tree-sitter highlighting for them (see Syntax Highlighting) |

---

## Syntax Highlighting (`lua/plugins/treesitter.lua`)

Standalone only. Tree-sitter highlighting for `cs`, `xml` (`.csproj` etc.), `json`, `jsonc` (the `json`
parser, registered for it), `ps1` and `python` buffers, started from a `FileType` autocmd. Lua, Markdown, Vimscript and help use the parsers Neovim
ships, as before. Other filetypes keep regex `syntax`.

- Parsers (`c_sharp`, `xml` + `dtd`, `json`, `powershell`, `python`) install in the background on start,
  only the missing ones, into `stdpath("data")/site`. This needs the tree-sitter CLI and MSVC (see
  `docs/dependencies.md`); without the CLI nothing installs. `:TSUpdate` runs when the plugin updates.
- A file opened before its parser exists keeps regex highlighting without an error; `:e` picks up
  tree-sitter once the install has finished.
- The language and filetype lists sit at the top of `treesitter.lua`. To add a language, add its parser
  name and filetype there.

---

## LSP Configuration

LSP server definitions live in `lua/lsp/servers.lua` (`name = { settings = ..., filetypes = ... }`). The `lsp.lua` plugin spec reads it inside `config` and uses Neovim's native LSP API (added in 0.11; the config itself needs 0.12+, see `docs/dependencies.md`): `vim.lsp.config("*", { capabilities })` for shared settings, `vim.lsp.config(name, server)` per server, and mason-lspconfig v2 to install and `vim.lsp.enable` them. Buffer keymaps come from `lua/lsp/keymaps.lua`. Diagnostics are configured in `lsp.lua`'s `config` (inline virtual text, severity-sorted, rounded float).

**Currently configured servers:**

| Server | Notes |
|--------|-------|
| `lua_ls` | Lua Language Server; configured for Neovim API awareness via lazydev |
| `jsonls` | JSON/JSONC (`vscode-json-language-server`, the one VSCode uses): validation and formatting. Mason package `json-lsp`, installed with npm (needs Node) |
| `roslyn_ls` | C# (Roslyn). Mason package `roslyn-language-server`, so `cmd` is overridden to that binary. Needs the .NET SDK; roots at the nearest `.sln`, else `.csproj` |

To add a new language server:
1. Add an entry to `lua/lsp/servers.lua`.
2. Mason will auto-install it and mason-lspconfig enables it; it picks up the shared capabilities and the `LspAttach` keymaps.

No external formatter or linter plugins are currently configured. Formatting goes through `vim.lsp.buf.format()`.

---

## Sessions (`lua/config/session.lua`)

Standalone only. Leaving Neovim (`:qa`, `:qa!`, closing the window) saves a session for the **project**:
the repo root (same rule as the repo accent: git, else `.vscode`), otherwise Neovim's cwd. Files are
`stdpath("state")/sessions/<path with \ / : as %>.vim`.

- Saved: open file buffers, windows/splits, tabs, sizes, folds, cursor positions, cwd
  (`sessionoptions = buffers,curdir,folds,tabpages,winsize`). Terminals, floats, the explorer sidebar and
  other non-file windows are closed first and not saved.
- Quitting with no file buffers open (e.g. from the start screen) keeps the previous session.
- Restore it from that project: `s` on the start screen, `<leader>qs`, `:SessionRestore`, or `nvc` in
  the shell (`nvim +SessionRestore`, defined in both shell profiles). It refuses while a buffer has
  unsaved changes.

---

## Shell profiles

The prompt and everyday aliases are kept in the repo for both platforms:

- **Windows:** `powershell/Microsoft.PowerShell_profile.ps1`, a copy of the live pwsh profile (`sprofile`
  copies the live one back into the repo; pwsh-only).
- **Linux/WSL:** `shell/.zshrc`, used live through a link (`ln -s ~/.config/nvim/shell/.zshrc ~/.zshrc`), so
  repo edits apply to the next shell. Puts `~/.local/bin` on `PATH`, `EDITOR=nvim`, history, `compinit`.
- Same aliases in both: `nconfig` (config folder), `nvc` (`nvim +SessionRestore`), `nvimf` (`nvim .`),
  `desk`/`doc` (Desktop/Documents), `phelp` (lists them). In WSL `desk`/`doc` go to the Windows user's
  folders; `%USERPROFILE%` is looked up with `cmd.exe` on first use and cached, so shell startup starts no
  Windows process.
- Same prompt: oh-my-posh `ys`. zsh reads it from `~/.cache/oh-my-posh/themes/ys.omp.json` (the installer's
  default); without oh-my-posh, zsh keeps its default prompt with no error.

---

## Repo Accent (`lua/config/repo_accent.lua`)

Standalone only. Tells terminal windows apart without touching the colorscheme:

- The statusline starts with the repo's folder name on the repo's **accent color** (first item of
  `lualine_a`, before the mode); the rest of the statusline (sections b/c/x/y) is a 45% tint of it.
- A full-width top bar (tabline, `showtabline=2`) on the accent shows the repo name. This hides the tab
  list inside repos.
- Lualine's `config` hands its opts to `repo_accent.attach_lualine()`, which owns `lualine.setup()` so the
  tinted theme (a copy of `lualine.themes.auto`) can be rebuilt on a repo change.
- Outside a repo: no block, untinted statusline, no top bar.
- The terminal title (`title`/`titlestring`) is the repo folder name — Windows Terminal shows it on the tab.
- Repo = git root of Neovim's cwd (`vim.fs.root(cwd, ".git")`), else the nearest folder with a `.vscode`
  folder (never the home dir — `~/.vscode` is VSCode's data folder). Re-evaluated on
  `VimEnter`/`DirChanged`; opening a file from another repo does not change it.
- Accent source: the repo's `.vscode/settings.json` → `workbench.colorCustomizations` →
  `statusBar.background`, else `titleBar.activeBackground` (`#rrggbb`; comments/trailing commas OK).
  Otherwise a stable pick from 9 tokyonight colors by hash of the folder name.
- To pin a repo's color, set `"statusBar.background"` there (VSCode picks it up too). Changes apply on
  restart or `:cd .`.

---

## Options (`lua/config/options.lua`)

| Option | Value |
|--------|-------|
| Leader | `<Space>` |
| `updatetime` | 250ms |
| `timeoutlen` | 300ms |
| `tabstop` / `shiftwidth` / `softtabstop` | 2, `expandtab` on |
| `scrolloff` | 8 |
| `number` + `relativenumber` | true |
| `hlsearch` | false in VSCode; **true** in standalone (matches stay highlighted until `<Esc>`/`:noh`) |
| `incsearch` | true |
| `ignorecase` + `smartcase` | true |
| `termguicolors` | true |

Standalone only (not in VSCode): `hlsearch` (see above; the statusline shows the match count, e.g.
`[3/7]`, while matches are highlighted: lualine's `searchcount`, first in `lualine_x`),
`clipboard=unnamedplus`, `undofile`, `signcolumn=yes`, `cmdheight=0` (the command line appears only
while typing `:`/`/` or for messages), `showmode=false` (lualine shows the mode), `fillchars` `eob: ` (no `~`
past the end of a buffer), `cursorline`, `splitright`, `splitbelow`, `nowrap` (code doesn't wrap; long
lines scroll sideways, `sidescrolloff=8`) with `linebreak` + `breakindent`, and `wrap` turned back on for
`markdown`, `text` and `gitcommit` buffers (a `FileType` autocmd; the OpenCode output wraps on its own and
its prompt via `ui.input.text.wrap`; `<leader>ul` toggles wrap in the current window with an on/off
notification, `Snacks.toggle.option` in `plugins/snacks.lua`, not saved across restarts),
`synmaxcol=300` (regex highlighting stops at column 300), `g:matchparen_timeout`/`g:matchparen_insert_timeout`
= 20 ms (bracket matching gives up sooner; Neovim's defaults are 300/60), `.props`/`.targets` files → `xml`
filetype, every `.json` file → `jsonc` (JSON with comments, so `jsonls` doesn't flag `//` comments in
`appsettings.json`, `.vscode/*.json` etc.; strict JSON files lose that check).

Shell, per platform (standalone only):
- **Windows:** `shell=pwsh` (falls back to `powershell`) with the `:h shell-powershell` flags. `:!`/`system()`
  run with `-NoProfile`; an interactive terminal loads the PowerShell profile.
- **Linux/WSL:** Neovim's defaults (`$SHELL` with `-c`), so the login shell (zsh) is used.

WSL only (`has("wsl")`, standalone):
- **Clipboard:** `g:clipboard = "win32yank"` when `win32yank.exe` is on `PATH`, so `+`/`*` are the Windows
  clipboard (Neovim would otherwise pick WSLg's `wl-copy`). Without it, Neovim chooses as usual.
- **URL opener:** unless `wslview` exists, `vim.ui.open` is wrapped to open URLs and files (via `wslpath -w`)
  with `/mnt/c/Windows/explorer.exe`, exiting 0 (explorer.exe exits 1 on success). Covers `gx`, `:Open`,
  `<leader>go`. A caller's own `opt.cmd` is left alone.

---

## Norwegian Keyboard Notes

The user types on a Norwegian keyboard. Some bindings use Norwegian characters as convenient Vim keys:

- `Ø` (shared) — jump into next quoted string

When adding new bindings, consider that characters like `Ø`, `Æ`, `Å`, `ø`, `æ`, `å` are reachable home-row-adjacent keys on this layout and are good candidates for frequent-action bindings.

---

## Known Issues / Tech Debt

| Issue | Location | Details |
|-------|----------|---------|
| None currently tracked | | |

---

## How to Add Things

### New plugin
Create `lua/plugins/myplugin.lua` returning a lazy.nvim spec. No registration needed.

### New keymap (standalone Neovim only)
Add to `lua/keymaps/regular.lua` inside the returned function.

### New keymap (VSCode only)
Add to `lua/keymaps/vscode.lua`. Use `require('vscode').action('command.id')`.

### New keymap (both environments)
Add to `lua/keymaps/shared.lua`. Must not depend on any plugin.

### New LSP server
Add to `lua/lsp/servers.lua`. Mason handles installation automatically.

---

## OpenSpec workflow

<!-- egg-setup: egg-setup 1, 2026-10-30 -->

Changes are tracked with OpenSpec. Build them with `/opsx-apply`, following this loop on top of it.
Notes go in the change's `devlog/` folder via the `egg-devlog` skill.

### Gates

Run through `gates.ps1` on Windows (`pwsh ./gates.ps1 <target>`) or `gates.sh` on Linux/WSL
(`./gates.sh <target>`); a gate passed only if you saw its `LABEL_EXIT:0`. Quote exit lines, never
paraphrase them. The commands below use the Windows form; `./gates.sh <target>` is the same target.

- `pwsh ./gates.ps1 build` — starts Neovim headless with `init.lua`; fails on any startup error.
  (`gates.sh` points `stdpath("config")` at its own checkout, so it also works from `/mnt/c/...`.)
- `pwsh ./gates.ps1 format` — `stylua --check` over `init.lua` and `lua/`, using `stylua.toml`.
- `pwsh ./gates.ps1 validate` — `openspec validate --strict` on every active change.
- `pwsh ./gates.ps1 gates` — all of the above.

`pwsh ./gates.ps1 deps` is separate: it checks that every tool and login in `docs/dependencies.md` is
present (each script checks its own platform's rows).

The two scripts mirror each other: a change to a gate or a `deps` check lands in **both** `gates.ps1`
and `gates.sh`, plus the matching `docs/dependencies.md` row. Running Linux Neovim against the Windows
checkout (`/mnt/c/...`) can rewrite `lazy-lock.json` with LF endings; `git checkout -- lazy-lock.json`
if only the endings changed.

### Git

Personal project: commit straight to `master` (the repo's main branch) and push to `origin/master`. No
feature branches, no pull requests. (`origin/main` is an unrelated 2024 history; ignore it.)

### Starting a change

1. Ask which change to build, even if there is only one (`pwsh ./gates.ps1 changes`).
2. Resume point: the newest devlog note's `## Next` and the first unticked task in `tasks.md`. In a
   fresh session, the `egg-pickup` skill does this and steps 3–5.
3. `pwsh ./gates.ps1 deps` → `DEPS_EXIT:0`. If not, stop: offer to install what's missing, and hand any
   login to the user as `!<cmd>` — never try to authenticate yourself.
4. Clean working tree (unless resuming a recorded stop), `pwsh ./gates.ps1 validate` green, on `master`.
5. Read `proposal.md`, `design.md`, and the specs the change touches.

A task that needs a tool, SDK, service or login not in `docs/dependencies.md` is a stop: ask before
adding it. Once agreed, add its row there and its check to the `deps` target in `gates.ps1` and/or
`gates.sh` (whichever platforms need it) in the same section commit, and say why in a devlog note.

### Each section (`## N.` in `tasks.md`), in order

1. Note the base commit (`git rev-parse --short HEAD`) — in a start note for larger sections.
2. Implement the section's tasks, with tests. Write a devlog note for any non-obvious decision.
3. **Self-review** `git diff <base>` plus untracked files, against the spec requirements rather than
   just the tasks: missing requirements, untested behaviour, swallowed errors, dead or stub code,
   contracts that drifted from earlier sections, violations of `design.md ## Decisions`.
   Fix what you find.
4. `pwsh ./gates.ps1 gates` — all green. A section may land red only as a deliberate, stated call (e.g.
   a test a later section turns green), recorded in the devlog note and the commit body.
5. Tick the section's tasks and write the section-done devlog note. Assume the context will be cleared
   before the next section, so the note must be enough to resume from alone. Its `## Next` names the
   next section and its first task (or the whole-change review, after the last section). It also records
   anything this session knows that the repo doesn't: the user's answers, gotchas you hit, deferred
   nits, decisions in flight. Then make **one commit** for the section:
   ```
   feat(<change-name>): <section summary> (§N)

   - N.1 <task summary>
   - N.2 <task summary>
   ```
6. **Hand off.** Run the `egg-handoff` skill to check that a cold session can resume from the repo
   alone. Then end the turn by asking whether the user wants to start a new session (`/new`) or restart
   `opencode` before the next step. If they'd rather keep going, continue in this session.

### Finishing a change

1. Self-review the whole change, `git diff <first-section-base>..HEAD`: duplicated abstractions,
   leftover scaffolding, cross-section drift, and whether the spec is genuinely satisfied.
2. Write the change-done devlog note and report to the user. Then **offer** an independent code review
   of the change before archiving (e.g. a fresh-context `general` subagent reviewing
   `git diff <first-section-base>..HEAD` against the specs), and run it if they say yes.
3. Fixes from either review don't land as loose commits. Add them to `tasks.md` as one or more new
   sections (`## N+1. Review fixes: <theme>`), agree them with the user, and build them with the
   section loop above, hand-off included. Then return to step 2.
4. Once the review is done or declined and no fix sections are open, **offer** `/opsx-archive`, and
   wait for a yes.

### Stop and ask

Stop when: a requirement is ambiguous or contradicts the spec or design; scope would change; a task
needs human verification (how keymaps feel in real Neovim or inside VSCode via vscode-neovim,
theme/statusline look, LSP behaviour in a live buffer); or gates won't go green after two honest
attempts.

To stop: leave work uncommitted and tasks unticked; write a `stopped-…` devlog note stating exactly what
blocked and the question; end the turn with the question — for human verification, a copy-pasteable
recipe. Never decide a product question yourself and flag it afterwards.

Before the user ends a session or clears the context at any other point, run the `egg-handoff` skill.
Resume with the `egg-pickup` skill.
