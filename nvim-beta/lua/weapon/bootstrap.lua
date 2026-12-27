local root = vim.g.weapon_data .. "/lazy/"
local function bootstrap(name, repo, entry)
  local path = root .. name
  local function ready(dir)
    return vim.uv.fs_stat(dir .. "/" .. entry)
  end
  if ready(path) then return path end
  assert(vim.env.WEAPON_OFFLINE ~= "1", "Missing lazy.nvim in image. Rebuild weapon.")
  assert(not vim.uv.fs_stat(path), "Incomplete lazy.nvim checkout at " .. path)
  local lock = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath "config" .. "/lazy-lock.json"), "\n"))
  vim.fn.mkdir(root, "p")
  local tmp = path .. ".install-" .. vim.fn.getpid()
  assert(not vim.uv.fs_lstat(tmp), "Stale plugin install at " .. tmp)
  local function git(args)
    local r = vim.system(vim.list_extend({ "git" }, args), { text = true }):wait()
    if r.code ~= 0 then error(r.stderr) end
  end
  local ok, err = pcall(function()
    git { "clone", "--filter=blob:none", "--no-checkout", "https://github.com/" .. repo .. ".git", tmp }
    git { "-C", tmp, "checkout", "--detach", lock[name].commit }
    assert(ready(tmp), "Invalid checkout: " .. name)
    local moved, message = vim.uv.fs_rename(tmp, path)
    assert(moved or ready(path), message)
  end)
  if vim.uv.fs_stat(tmp) then vim.fn.delete(tmp, "rf") end
  if not ok then error("Could not install " .. name .. ": " .. tostring(err)) end
  return path
end

-- Load the imported NvChad spec on the first pass. Otherwise lazy rewrites
-- the working lock before it discovers NvChad's transitive dependencies.
vim.opt.rtp:prepend(bootstrap("lazy.nvim", "folke/lazy.nvim", "lua/lazy/init.lua"))
bootstrap("NvChad", "NvChad/NvChad", "lua/nvchad/plugins/init.lua")
