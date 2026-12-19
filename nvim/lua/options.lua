require "nvchad.options"

local host = require "weapon.platform"
local o = vim.o
o.guicursor = "n-v-ve-c:block,i-ci:ver25,r-cr-o:hor20,t:block"

if host.container or host.termux then
  -- Avoid an external clipboard process on every delete, yank or paste.
  -- Use the explicit + register when a clipboard provider is available.
  o.clipboard = ""
end

if host.local_tablet then
  o.ttimeout = true
  o.ttimeoutlen = 15
  o.showcmd = false
  o.cursorlineopt = "number"
  vim.g.matchparen_timeout = 35
  vim.g.matchparen_insert_timeout = 12
end
