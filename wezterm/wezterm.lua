-- WezTerm config (Windows). ~/.wezterm.lua loads this file (see install.ps1), so edits here apply on save.
local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

-- Same font as Windows Terminal (Nerd Font icons for snacks, lualine, oh-my-posh). Characters it lacks
-- fall back to Windows' symbol/emoji fonts, then to WezTerm's bundled fallbacks.
config.font = wezterm.font_with_fallback({
  "Hack Nerd Font Mono",
  "Segoe UI Symbol",
  "Segoe UI Emoji",
})

-- No tab bar, no padding around the terminal
config.enable_tab_bar = false
config.window_padding = { left = 0, right = 0, top = 0, bottom = 0 }

-- The window is rarely an exact number of rows/columns, so a few pixels are left over at the bottom and
-- right. Give them tokyonight night's background so they blend in with Neovim, and snap resizes to
-- whole cells (ignored when maximized or snapped).
config.colors = { background = "#1a1b26" }
config.use_resize_increments = true

-- Like Windows Terminal: Ctrl++ / Ctrl+- change the font size inside the window (more or fewer
-- rows/columns) instead of resizing the window.
config.adjust_window_size_when_changing_font_size = false

-- New windows open Fedora (WSL) in the Linux home folder, with the login shell (zsh)
local wsl_domains = wezterm.default_wsl_domains()
for _, dom in ipairs(wsl_domains) do
  dom.default_cwd = "~"
end
config.wsl_domains = wsl_domains
config.default_domain = "WSL:FedoraLinux-45"

-- Same Neovim keys as windows-terminal/neovim.json:
-- Ctrl+ø -> <F13> (terminal zoom), Ctrl+æ -> <F14> (terminal/normal mode toggle)
config.keys = {
  { key = "ø", mods = "CTRL", action = act.SendString("\x1b[25~") },
  { key = "æ", mods = "CTRL", action = act.SendString("\x1b[26~") },

  -- Like Windows Terminal: Ctrl+C copies when text is selected (and clears the selection), otherwise it
  -- reaches the program as usual (interrupt, Neovim's <C-c>). Ctrl+V always pastes, so in Neovim use
  -- Ctrl+Q for visual block mode.
  {
    key = "c",
    mods = "CTRL",
    action = wezterm.action_callback(function(window, pane)
      if window:get_selection_text_for_pane(pane) ~= "" then
        window:perform_action(act.CopyTo("Clipboard"), pane)
        window:perform_action(act.ClearSelection, pane)
      else
        window:perform_action(act.SendKey({ key = "c", mods = "CTRL" }), pane)
      end
    end),
  },
  { key = "v", mods = "CTRL", action = act.PasteFrom("Clipboard") },

  -- Zoom the text. The Norwegian + key sends "+" with no Shift, which WezTerm's defaults don't bind.
  { key = "+", mods = "CTRL", action = act.IncreaseFontSize },
  { key = "-", mods = "CTRL", action = act.DecreaseFontSize },
  { key = "0", mods = "CTRL", action = act.ResetFontSize },
}

-- Right-click pastes, like Windows Terminal.
config.mouse_bindings = {
  {
    event = { Down = { streak = 1, button = "Right" } },
    mods = "NONE",
    action = act.PasteFrom("Clipboard"),
  },
}

return config
