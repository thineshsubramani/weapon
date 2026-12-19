return {
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        go = { "gofmt" },
        python = { "ruff_format" },
        rust = { "rustfmt" },
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    config = function() require "configs.lspconfig" end,
  },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    -- Parser builds are opt-in. No compiler or parser downloads during bootstrap.
    build = false,
  },
}
