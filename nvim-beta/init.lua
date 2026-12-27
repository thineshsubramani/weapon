if vim.fn.has "nvim-0.12" == 0 then
  error "Weapon needs Neovim 0.12 or newer"
end

vim.g.weapon_beta = true
vim.g.weapon_data = vim.fn.stdpath("data") .. "/weapon-beta"
vim.g.mapleader = " "
vim.g.base46_cache = vim.g.weapon_data .. "/base46/"
require "weapon.bootstrap"

require("lazy").setup({
  { "NvChad/NvChad", branch = "v2.5", lazy = false, import = "nvchad.plugins" },
  { import = "plugins" },
}, require "configs.lazy")

-- A previous NvChad install may have cached a different theme.
local cache = vim.g.base46_cache
local marker = cache .. "weapon-theme"
local theme = require("chadrc").base46.theme
if not vim.uv.fs_stat(cache .. "defaults") or not vim.uv.fs_stat(cache .. "statusline")
  or not vim.uv.fs_stat(marker) or vim.fn.readfile(marker)[1] ~= theme then
  require("base46").load_all_highlights()
  vim.fn.writefile({ theme }, marker)
end
dofile(cache .. "defaults")
dofile(cache .. "statusline")
require "options"
require "nvchad.autocmds"
require "mappings"
