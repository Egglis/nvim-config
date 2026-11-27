return {
  "sudo-tee/opencode.nvim",
  cmd = "Opencode",
  keys = {
    { "<leader>og", desc = "Toggle Opencode window" },
    { "<leader>oi", desc = "Open input window" },
    { "<leader>oI", desc = "Open input (new session)" },
  },
  dependencies = {
    "hrsh7th/nvim-cmp",
    "folke/snacks.nvim",
    {
      "MeanderingProgrammer/render-markdown.nvim",
      ft = { "markdown", "opencode_output" },
      opts = {
        anti_conceal = { enabled = false },
        file_types = { "markdown", "opencode_output" },
      },
    },
  },
  opts = {
    preferred_picker = "snacks",
    lock_session_to_directory = true,
    ui = {
      position = "right",
      window_width = 0.40,
      -- The global 'nowrap' (config/options.lua) would otherwise leave long prompts running off the edge.
      input = { text = { wrap = true } },
    },
    keymap = {
      input_window = {
        -- <M-m> is swallowed by the Windows terminal as a window-close key; use <leader>om instead.
        -- Normal mode only: an insert-mode <leader> mapping makes every typed space wait for timeoutlen.
        ["<M-m>"] = false,
        ["<leader>om"] = { "switch_mode", mode = "n" },
      },
    },
  },
  config = function(_, opts)
    require("opencode").setup(opts)

    -- The plugin remembers a model per agent mode; keep the current model when switching modes instead.
    local agent_model = require("opencode.services.agent_model")
    local Promise = require("opencode.promise")
    local state = require("opencode.state")
    local switch_to_mode = agent_model.switch_to_mode
    agent_model.switch_to_mode = Promise.async(function(mode)
      local model = state.current_model
      local ok = switch_to_mode(mode):await()
      if ok and model then
        state.model.set_model(model)
      end
      return ok
    end)

    -- The panel's windows are 'winfixbuf', so once the last code window closes nothing can show a file
    -- (and the panel can't close its own last window). Put a code window back on the left, with the most
    -- recently used file.
    local group = vim.api.nvim_create_augroup("OpencodeCodeWindow", { clear = true })
    local exiting = false
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = group,
      callback = function()
        exiting = true
      end,
    })
    vim.api.nvim_create_autocmd("WinClosed", {
      group = group,
      callback = function()
        vim.schedule(function()
          if exiting then
            return
          end
          local panel = false
          for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if vim.api.nvim_win_get_config(win).relative == "" then
              if not vim.bo[vim.api.nvim_win_get_buf(win)].filetype:match("^opencode") then
                return
              end
              panel = true
            end
          end
          if not panel then
            return
          end

          local last
          for _, info in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
            if vim.bo[info.bufnr].buftype == "" and (not last or info.lastused > last.lastused) then
              last = info
            end
          end
          local buf = last and last.bufnr or vim.api.nvim_create_buf(true, false)
          local win = vim.api.nvim_open_win(buf, true, { split = "left", win = -1 })
          vim.wo[win].winfixbuf = false
          vim.api.nvim_win_set_width(win, math.floor(vim.o.columns * (1 - opts.ui.window_width)))
        end)
      end,
    })
  end,
}
