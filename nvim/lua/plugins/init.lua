return {
  -- Keep path completion on the same host as the rest of the plugin pins.
  { "https://codeberg.org/FelipeLema/cmp-async-path.git", enabled = false },
  {
    "hrsh7th/nvim-cmp",
    dependencies = { "hrsh7th/cmp-path" },
    opts = function(_, opts)
      for _, source in ipairs(opts.sources) do
        if source.name == "async_path" then source.name = "path" end
      end
    end,
  },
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
