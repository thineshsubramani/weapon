-- A runner gets an absolute file path and calls done(directory, argv).
-- Pass arguments as data. Only weapon.terminal quotes them for the shell.
local fn = vim.fn
local function file_runner(...)
  local prefix = { ... }
  return function(path, done)
    local name = vim.fs.basename(path)
    if name:sub(1, 1) == "-" then name = "./" .. name end
    done(vim.fs.dirname(path), vim.list_extend(vim.deepcopy(prefix), { name }))
  end
end

local function bash(path, done)
  done(vim.fs.dirname(path), { "bash", "./" .. vim.fs.basename(path) })
end

local function python(path, done)
  local exe = require("weapon.platform").windows and "python" or "python3"
  if fn.executable(exe) == 0 then exe = exe == "python3" and "python" or "python3" end
  file_runner(exe)(path, done)
end

return {
  go = file_runner("go", "run"),
  python = python,
  sh = bash,
  bash = bash,
  rust = function(path, done) require("weapon.cargo").resolve(path, done) end,
}
