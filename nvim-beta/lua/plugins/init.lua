return {
  {
    "nvim-tree/nvim-web-devicons",
    opts = function(_, opts)
      if vim.env.WEAPON_TEXT_ICONS ~= "1" then return end
      local labels = { go = "Go", rs = "Rs", py = "Py", sh = "Sh", bash = "Sh", lua = "Lu",
        js = "JS", ts = "TS", c = "C", cpp = "C+", yaml = "Y", yml = "Y", json = "{}", md = "Md" }
      opts.override = opts.override or {}
      opts.override_by_extension = opts.override_by_extension or {}
      for ext, label in pairs(labels) do
        local icon = { icon = label, name = "Text" .. ext, color = "#82aabb", cterm_color = "110" }
        opts.override[ext] = icon
        opts.override_by_extension[ext] = icon
      end
    end,
  },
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
