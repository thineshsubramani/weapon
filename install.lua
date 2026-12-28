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
local requested, action = vim.env.LEGACY == "1" and "legacy" or "default", nil
for _, flag in ipairs(arg) do
  if flag:lower() == "--legacy" then requested = "legacy"
  elseif flag == "--mobile" then requested = "mobile"
  elseif flag:lower() == "--beta" or flag == "--default" then requested = "default"
  elseif not action and (flag == "--undo" or flag == "--status" or flag == "--dry-run" or flag == "--doctor") then
    action = flag
  else check(false, "usage: nvim -l install.lua [--mobile|--legacy] [--undo|--status|--dry-run|--doctor]") end
end
local root = fn.fnamemodify(arg[0], ":p:h")
local profiles = { default = root .. "/nvim-beta", legacy = root .. "/nvim", mobile = root .. "/nvim-mobile" }
local src = check(uv.fs_realpath(profiles[requested]), "missing " .. requested .. " nvim directory")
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
local profile = "unmanaged"
if current and current.type == "link" then
  for name, path in pairs(profiles) do
    if same(path, dst) then profile = name break end
  end
end
local managed = profile ~= "unmanaged"
if action == "--status" then
  print(profile)
  return
elseif action == "--doctor" then
  dofile(root .. "/scripts/doctor.lua")(profile, dst, backup)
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
if action == "--undo" then
  check(managed, "no link to this checkout at " .. dst)
  if windows then check(uv.fs_rmdir(dst)) else check(uv.fs_unlink(dst)) end
  if uv.fs_lstat(backup) then
    local ok, err = uv.fs_rename(backup, dst)
    if not ok then
      uv.fs_symlink(profiles[profile], dst, { dir = true, junction = windows })
      check(false, err)
    end
  end
  print("Unlinked weapon. Restart Neovim.")
  return
end
check(fn.executable "git" == 1, "install Git first")
if managed and same(src, dst) then print("Already linked: " .. dst) return end
check(managed or not uv.fs_lstat(backup), "backup already exists at " .. backup)
check(not same(src, dst), "the config is already the source directory")
if action == "--dry-run" then
  if managed then print("Would switch " .. profile .. " -> " .. src); return end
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
-- Stage only the old Weapon link when switching. Never touch the original backup.
local previous = managed and (temp .. ".previous") or backup
if current then
  check(not uv.fs_lstat(previous), "path already exists: " .. previous)
  local ok, err = uv.fs_rename(dst, previous)
  if not ok then discard() check(false, err) end
  if not managed then print("Backup: " .. backup) end
end
local ok, err = uv.fs_rename(temp, dst)
if not ok then
  discard()
  if current then check(uv.fs_rename(previous, dst)) end
  check(false, err)
end
if managed then
  if windows then check(uv.fs_rmdir(previous)) else check(uv.fs_unlink(previous)) end
end
print("Linked " .. dst .. " -> " .. src)
print("Open nvim to install plugins.")
