-- Lazy rewrites its lock on install. Let git own the template, not that working copy.
local uv, fn = vim.uv, vim.fn
local template = fn.stdpath "config" .. "/lazy-lock.json"
local state = fn.stdpath "state" .. "/weapon-beta"
local lock = state .. "/lazy-lock.json"
local marker = state .. "/source.sha256"
local digest = fn.sha256("bootstrap-v2\n" .. table.concat(fn.readfile(template), "\n"))
if not uv.fs_stat(lock) or not uv.fs_stat(marker) or fn.readfile(marker)[1] ~= digest then
  fn.mkdir(state, "p")
  assert(uv.fs_copyfile(template, lock))
  assert(fn.writefile({ digest }, marker) == 0)
end

return {
  root = vim.g.weapon_data .. "/lazy",
  state = state .. "/lazy-state.json",
  lockfile = lock,
  defaults = { lazy = true },
  install = { missing = not require("weapon.platform").container, colorscheme = { "nvchad" } },
  checker = { enabled = false },
  change_detection = { enabled = false },
  rocks = { enabled = false },
  performance = {
    rtp = {
      disabled_plugins = {
        "2html_plugin", "getscript", "getscriptPlugin", "logipat", "netrw", "netrwPlugin",
        "netrwSettings", "netrwFileHandlers", "tutor", "vimball", "vimballPlugin",
      },
    },
  },
}
