-- Exercise platform selection without changing the user's settings.
local host = require "weapon.platform"
if vim.env.WEAPON_TEST == "tablet" then
  assert(host.local_tablet)
  assert(vim.fn.maparg("jk", "i") == "")
  assert(vim.fn.maparg("<M-h>", "i"):lower() == "<left>")
  assert(vim.o.ttimeoutlen == 15)
else
  assert(host.windows == (vim.fn.has "win32" == 1))
  assert(vim.fn.maparg("jk", "i"):lower() == "<esc>")
end
