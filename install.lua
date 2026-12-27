-- Run with nvim -l install.lua [--undo]. No shell-specific path handling.
local uv, fn = vim.uv, vim.fn
local function check(value, msg)
  if not value then
    io.stderr:write("weapon: " .. tostring(msg) .. "\n")
    os.exit(1)
  end
  return value
end
check(fn.has "nvim-0.12" == 1, "Neovim 0.12+ required")
check(not arg[2] and (not arg[1] or arg[1] == "--undo" or arg[1] == "--status" or arg[1] == "--dry-run"),
  "usage: nvim -l install.lua [--undo|--status|--dry-run]")
local root = fn.fnamemodify(arg[0], ":p:h")
local src = check(uv.fs_realpath(root .. "/nvim"), "missing nvim directory")
local dst = fn.stdpath "config"
local backup = dst .. ".before-weapon"
local windows = fn.has "win32" == 1
local function same(a, b)
  local x, y = uv.fs_realpath(a), uv.fs_realpath(b)
  if not x or not y then return false end
  if windows then return x:lower() == y:lower() end
  return x == y
end
local current = uv.fs_lstat(dst)
local linked = current and current.type == "link" and same(src, dst)
if arg[1] == "--status" then
  print(linked and "linked" or "unmanaged")
  return
end
-- A checkout nested in the directory being replaced would move with its backup.
local parent = root
while parent ~= "" do
  check(not same(parent, dst), "move this checkout outside " .. dst .. " first")
  local up = fn.fnamemodify(parent, ":h")
  if up == parent then break end
  parent = up
end
if arg[1] == "--undo" then
  check(linked, "no link to this checkout at " .. dst)
  if windows then check(uv.fs_rmdir(dst)) else check(uv.fs_unlink(dst)) end
  if uv.fs_lstat(backup) then
    local ok, err = uv.fs_rename(backup, dst)
    if not ok then
      uv.fs_symlink(src, dst, { dir = true, junction = windows })
      check(false, err)
    end
  end
  print("Unlinked weapon. Restart Neovim.")
  return
end
check(fn.executable "git" == 1, "install Git first")
if linked then print("Already linked: " .. dst) return end
check(not uv.fs_lstat(backup), "backup already exists at " .. backup)
check(not same(src, dst), "the config is already the source directory")
if arg[1] == "--dry-run" then
  if current then print("Would back up " .. dst .. " to " .. backup) end
  print("Would link " .. dst .. " -> " .. src)
  return
end
fn.mkdir(fn.fnamemodify(dst, ":h"), "p")
-- Verify the new link before moving any existing configuration.
local temp = dst .. ".weapon-" .. fn.getpid()
check(uv.fs_symlink(src, temp, { dir = true, junction = windows }))
local function discard()
  if windows then uv.fs_rmdir(temp) else uv.fs_unlink(temp) end
end
if not same(temp, src) then discard() check(false, "link verification failed") end
if current then
  local ok, err = uv.fs_rename(dst, backup)
  if not ok then discard() check(false, err) end
  print("Backup: " .. backup)
end
local ok, err = uv.fs_rename(temp, dst)
if not ok then
  discard()
  if current then check(uv.fs_rename(backup, dst)) end
  check(false, err)
end
print("Linked " .. dst .. " -> " .. src)
print("Open nvim to install plugins.")
