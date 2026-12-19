-- Lazy rewrites its lock on install. Let git own the template, not that working copy.
local uv, fn = vim.uv, vim.fn
local template = fn.stdpath "config" .. "/lazy-lock.json"
local lock = fn.stdpath "state" .. "/weapon-lock.json"
local local_file = uv.fs_stat(lock)
if not local_file or uv.fs_stat(template).mtime.sec > local_file.mtime.sec then
  fn.mkdir(fn.stdpath "state", "p")
  assert(uv.fs_copyfile(template, lock))
end

return {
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
