# Agent Guide — Neovim Config

Personal Neovim config, which also holds my shell and terminal configs. What each feature does is specified
in `openspec/specs/<capability>/spec.md`: read the spec before changing a feature, and keep it in step. The
code is the reference for keys, plugins and options (in Neovim, `<leader>fk` lists the mappings).

---

## Runtimes and platforms

- **Two runtimes, one repo:** standalone Neovim (all plugins) and VSCode via vscode-neovim (no plugins, only
  keymaps that call VSCode commands). `init.lua` branches on `vim.g.vscode`; nothing plugin-related runs
  outside the standalone branch.
- **Two platforms, one `master`:** checked out on Windows (`%LOCALAPPDATA%\nvim`) and in WSL Fedora
  (`~/.config/nvim`). OS checks (`has("win32")`, `has("wsl")`) live in `config/options.lua`, plus the few
  in `keymaps/regular.lua` and `plugins/snacks.lua`. Plugin specs don't branch on the OS otherwise.
- Needs Neovim 0.12+. Required tools per platform: `docs/dependencies.md`.

---

## Code rules

- Modules outside `lua/plugins/` never `require` a plugin at load time, only inside functions that run after
  lazy.nvim has set up (otherwise a fresh install crashes before plugins are installed).
- Don't name a folder under `lua/` after a plugin module (e.g. `lua/lazy/`): it shadows `require`.
- One file per plugin in `lua/plugins/` (lazy.nvim finds them). A plugin's keymaps live in its spec file.
- Keymap files return a function; `init.lua` calls it.
- `keymaps/shared.lua` (both runtimes, no plugins) and `keymaps/vscode.lua` are the user's own: leave them as
  written unless asked.
- Every other mapping gets a `desc` (the pickers and which-key find mappings by it). Prefer `<cmd>…<CR>`.
- LSP: servers are data in `lua/lsp/servers.lua`; mason installs them and mason-lspconfig enables them.
  Buffer keymaps come from an `LspAttach` autocmd in `lua/lsp/keymaps.lua`. Formatting is
  `vim.lsp.buf.format()` only; no formatter or linter plugins.

---

## Design decisions

- **snacks.nvim is the UI toolkit:** pickers (also `vim.ui.select`), explorer, terminal, lazygit, notifier,
  dashboard. Prefer an unused snacks module over a new plugin. It loads at startup (`lazy = false`,
  `priority = 1000`) so its notifier replaces `vim.notify` before anything notifies. No icon plugin.
- **Pickers:** `<Esc>` never closes one (it switches to normal mode); `Ctrl+c` and `q` close.
- **Explorer:** netrw is not replaced (no `opts.explorer`), so `nvim .` works as before. The explorer source
  overrides snacks' `<c-c>` (→ cancel) and `<c-t>` (→ off) so the global terminal toggle works there.
- **Terminal zoom** moves the terminal into a float instead of showing it twice, because Neovim sizes a
  terminal to the smallest window showing it.
- **Keys a terminal can't send** (Ctrl+ø, Ctrl+æ) are sent by the terminal app as `\e[25~` / `\e[26~` and
  mapped on `<F13>` / `<F14>`. Both `windows-terminal/neovim.json` and `wezterm/wezterm.lua` do this; keep
  them in step.
- **Git keys** use `<leader>g…` letters other than `d`/`r`/`i` (the LSP keys), so none waits on `timeoutlen`.
- **lazygit on Windows:** snacks' `nvim-remote` edit preset is POSIX shell, which lazygit's `cmd /s /c` can't
  run, so `opts.lazygit.config.os` replaces it with cmd commands.
- **JSON:** every `.json` is `jsonc`, so `jsonls` accepts comments in `appsettings.json`, `.vscode/*.json` etc.
- **roslyn_ls:** `cmd` is overridden to mason's `roslyn-language-server` binary.
- **Tree-sitter:** `main` branch, which can't be lazy-loaded. Parsers install only for the languages listed
  at the top of `treesitter.lua`; everything else keeps regex highlighting.
- **WSL:** clipboard is `win32yank` when present (Neovim would otherwise pick WSLg's `wl-copy`), and
  `vim.ui.open` goes through `explorer.exe` unless `wslview` exists (`explorer.exe` exits 1 on success).
- **Windows shell:** pwsh; `:!` and `system()` run with `-NoProfile`, interactive terminals load the profile.
- **Repo accent:** a per-repo colour (from `.vscode/settings.json` `statusBar.background`, shared with VSCode,
  else a hash pick) tells terminal windows apart without touching the colorscheme. `repo_accent` owns
  `lualine.setup()` so it can rebuild the tinted theme on `:cd`.
- **Sessions** are per project, saved on exit, restored only on demand (never automatically).
- **Macros:** the default keys are kept. A which-key popup on `@` was tried and dropped: `@@` typed quickly
  after a macro then edited the wrong lines.
- **Same key, different meaning in VSCode** (separate code paths, on purpose): `<leader>ff` finds files here
  but searches the current file in VSCode; `<leader>fd` is diagnostics here, format in VSCode; `<leader>fg`,
  `<leader>fe` and `<leader>gr` differ too.
- **Norwegian keyboard:** `ø æ å Ø Æ Å` are free, easy-to-reach keys; good candidates for frequent actions.

---

## Other configs in this repo

A config folder installs itself with `<folder>/install.sh` (Linux) and/or `<folder>/install.ps1`
(Windows): safe to rerun, prints `ok` when already in place, keeps a replaced live file as `.bak`. The setup
scripts find these steps, so a new folder needs no other wiring.

- `powershell/` — copy of the live pwsh profile (`sprofile` copies the live one back).
- `shell/` — zsh profile; `install.sh` links `~/.zshrc` to `shell/.zshrc` and offers zsh as the login shell.
  Same aliases as the pwsh profile.
- `git/` — shared git settings (`config`) plus per-platform files (`linux`, `wsl`, `windows`); the install
  steps add them as `include.path` to the global git config. Identity stays machine-local.
- `windows-terminal/` — only the Neovim-related bindings; `install.ps1` merges them into the live settings.
- `wezterm/` — WezTerm config (Windows, opens Fedora); `install.ps1` writes `~/.wezterm.lua` as a loader.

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
