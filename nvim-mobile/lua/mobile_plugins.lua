return {
  -- Load the lookup code before the first Alt key. Keep topic JSON on demand.
  {
    "thineshsubramani/cheatsheet",
    lazy = false,
    opts = { blend = 0, color = false, suggestions = 6 },
    config = function(_, opts)
      local sheet = require "sheet"
      sheet.setup(opts)
      sheet.lookup("") -- warm the topic index without opening a window
    end,
  },
  {
    "hrsh7th/nvim-cmp",
    event = function() return { "VeryLazy" } end,
    opts = function(_, opts)
      opts.enabled = function()
        return vim.bo.buftype == "" and vim.bo.filetype ~= "sheet"
      end
      opts.completion.autocomplete = false -- Ctrl+Space on demand
    end,
  },
  {
    "windwp/nvim-autopairs",
    opts = function(_, opts)
      table.insert(opts.disable_filetype, "sheet")
    end,
  },
  { "lukas-reineke/indent-blankline.nvim", enabled = false },
  {
    "nvim-tree/nvim-tree.lua",
    opts = {
      hijack_netrw = false, -- already disabled before startup by lazy.nvim
      filesystem_watchers = { enable = false },
      git = { enable = false },
      diagnostics = { enable = false },
    },
  },
}
