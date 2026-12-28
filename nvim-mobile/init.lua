assert(vim.fn.has "nvim-0.12" == 1, "Weapon needs Neovim 0.12 or newer")

-- Reuse the pinned bootstrap, language runners and keys. Never source the
-- desktop init or add its after/plugin directory to this profile.
local fn, uv = vim.fn, vim.uv
local config = fn.stdpath "config"
local shared = vim.fs.dirname(assert(uv.fs_realpath(config))) .. "/nvim-beta/lua/"
package.path = package.path .. ";" .. shared .. "?.lua;" .. shared .. "?/init.lua"
vim.g.weapon_mobile = true
vim.g.mapleader = " "
vim.g.weapon_data = fn.stdpath("data") .. "/weapon-mobile"
vim.g.base46_cache = vim.g.weapon_data .. "/base46/"
require "weapon.bootstrap"

local state = fn.stdpath("state") .. "/weapon-mobile"
local lock = state .. "/lazy-lock.json"
local marker = state .. "/source.sha256"
local template = config .. "/lazy-lock.json"
local digest = fn.sha256(table.concat(fn.readfile(template), "\n"))
if not uv.fs_stat(lock) or not uv.fs_stat(marker) or fn.readfile(marker)[1] ~= digest then
  fn.mkdir(state, "p")
  assert(uv.fs_copyfile(template, lock))
  assert(fn.writefile({ digest }, marker) == 0)
end

require("lazy").setup({
  { "NvChad/NvChad", branch = "v2.5", lazy = false, import = "nvchad.plugins" },
  require "plugins",
  require "plugins.debug",
  require "plugins.sheet",
  require "mobile_plugins",
}, {
  root = vim.g.weapon_data .. "/lazy",
  lockfile = lock,
  state = state .. "/lazy-state.json",
  defaults = { lazy = true },
  install = { colorscheme = { "nvchad" } },
  checker = { enabled = false },
  change_detection = { enabled = false },
  rocks = { enabled = false },
  performance = { rtp = { disabled_plugins = { "netrw", "netrwPlugin", "tutor", "matchparen" } } },
})

local cache = vim.g.base46_cache
if not uv.fs_stat(cache .. "defaults") or not uv.fs_stat(cache .. "statusline") then
  require("base46").load_all_highlights()
end
dofile(cache .. "defaults")
dofile(cache .. "statusline")
require "options"
require "nvchad.autocmds"
require "mappings"
require "mobile"
