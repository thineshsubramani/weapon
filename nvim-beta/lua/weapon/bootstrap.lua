local path = vim.g.weapon_data .. "/lazy/lazy.nvim"
local function ready(dir)
  return vim.uv.fs_stat(dir .. "/lua/lazy/init.lua")
end

if not ready(path) then
  assert(vim.env.WEAPON_OFFLINE ~= "1", "Missing lazy.nvim in image. Rebuild weapon.")
  assert(not vim.uv.fs_stat(path), "Incomplete lazy.nvim checkout at " .. path)
  local lock = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath "config" .. "/lazy-lock.json"), "\n"))
  vim.fn.mkdir(vim.g.weapon_data .. "/lazy", "p")
  local tmp = path .. ".install-" .. vim.fn.getpid()
  assert(not vim.uv.fs_lstat(tmp), "Stale plugin install at " .. tmp)
  local function git(args)
    local r = vim.system(vim.list_extend({ "git" }, args), { text = true }):wait()
    if r.code ~= 0 then error(r.stderr) end
  end
  local ok, err = pcall(function()
    git { "clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", tmp }
    git { "-C", tmp, "checkout", "--detach", lock["lazy.nvim"].commit }
    assert(ready(tmp), "Invalid lazy.nvim checkout")
    local moved, message = vim.uv.fs_rename(tmp, path)
    assert(moved or ready(path), message)
  end)
  if vim.uv.fs_stat(tmp) then vim.fn.delete(tmp, "rf") end
  if not ok then error("Could not install lazy.nvim: " .. tostring(err)) end
end
vim.opt.rtp:prepend(path)
