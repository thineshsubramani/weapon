local M = {}
local api, fn = vim.api, vim.fn
local host = require "weapon.platform"

local function visible(win)
  return win and api.nvim_win_is_valid(win) and api.nvim_win_get_tabpage(win) == api.nvim_get_current_tabpage()
end

-- Match NvChad's Alt+h identity. Never use a random terminal (e.g. a remote SSH session).
local function horizontal()
  for _, term in pairs(vim.g.nvchad_terms or {}) do
    if term.id == "htoggleTerm" and api.nvim_buf_is_valid(term.buf) then
      local job = vim.b[term.buf].terminal_job_id
      if job and fn.jobwait({ job }, 0)[1] == -1 then
        return term.buf, fn.bufwinid(term.buf), job
      end
    end
  end
end

local function show()
  local term = require "nvchad.term"
  local buf, win, job = horizontal()
  if not buf or win == -1 then
    term.toggle { pos = "sp", id = "htoggleTerm" }
    buf, win, job = horizontal()
  end
  if not buf or win == -1 then error "Could not open the horizontal terminal" end
  vim.bo[buf].bufhidden = "hide"
  return buf, win, job
end

function M.toggle()
  local tab = vim.t
  if vim.bo.buftype == "terminal" then
    vim.cmd.stopinsert()
    if visible(tab.weapon_editor) and vim.bo[api.nvim_win_get_buf(tab.weapon_editor)].buftype ~= "terminal" then
      api.nvim_set_current_win(tab.weapon_editor)
      if tab.weapon_insert then vim.cmd.startinsert() end
    else
      vim.cmd "wincmd p"
    end
    return
  end
  M.focus()
end

function M.focus()
  local tab = vim.t
  if vim.bo.buftype ~= "terminal" then
    tab.weapon_insert = api.nvim_get_mode().mode:sub(1, 1) == "i"
    tab.weapon_editor = api.nvim_get_current_win()
  end
  vim.cmd.stopinsert()
  local _, win = show()
  api.nvim_set_current_win(win)
  vim.cmd.startinsert()
end

-- On Linux, compare the shell's process group and the foreground group of its PTY.
local function busy(job)
  local file = io.open("/proc/" .. fn.jobpid(job) .. "/stat", "r")
  if not file then return false end
  local stat = file:read "*a"
  file:close()
  local group, fg = stat:match("^%d+ %(.+%) %S+ %S+ (%d+) %S+ %S+ (%-?%d+)")
  return fg and tonumber(fg) > 0 and group ~= fg
end

local function quote(s)
  if s:match("^[%w_./%-]+$") then return s end
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function join(argv, escape)
  local words = {}
  for i, arg in ipairs(argv) do words[i] = escape(arg) end
  return table.concat(words, " ")
end

local function command(dir, argv, height)
  local shell = fn.fnamemodify(vim.o.shell, ":t:r"):lower()
  if shell == "cmd" then
    local function windows(arg)
      if arg:find('[%%!^"]') then error "Use PowerShell for this filename" end
      return '"' .. arg .. '"'
    end
    local cmd = join(argv, windows)
    return ("pushd %s && (cls & echo %s & %s & popd)"):format(windows(dir), cmd, cmd)
  end
  if shell == "pwsh" or shell == "powershell" then
    local function ps(s) return "'" .. s:gsub("'", "''") .. "'" end
    return ("Push-Location -LiteralPath %s -ErrorAction Stop; try { Clear-Host; Write-Host %s; & %s } finally { Pop-Location }")
      :format(ps(dir), ps(table.concat(argv, " ")), join(argv, ps))
  end

  -- Scroll old rows into history before homing the cursor. No clear/reset or buffer replacement.
  local cmd = join(argv, quote)
  local fmt = "\\033[999B" .. string.rep("\\n", height) .. "\\033[H%s\\n"
  local script = "cd " .. quote(dir) .. " && printf '" .. fmt .. "' " .. quote(cmd) .. " && " .. cmd
  if shell == "fish" then return "sh -c " .. quote(script) end
  return " (" .. script .. ")"
end

local function warn(msg)
  vim.notify(msg, vim.log.levels.WARN)
end

local function execute(dir, argv)
  if not dir then return warn(argv) end
  if dir:find("%c") or table.concat(argv):find("%c") then return warn("Invalid control character in runner") end
  if fn.executable(argv[1]) ~= 1 then return warn("Missing executable on PATH: " .. argv[1]) end
  local editor = api.nvim_get_current_win()
  vim.t.weapon_editor, vim.t.weapon_insert = editor, false
  local ok, err = pcall(function()
    local buf, win, job = show()
    if busy(job) then
      vim.notify("Alt+h terminal is busy. Finish the foreground job first.", vim.log.levels.WARN)
      return
    end
    api.nvim_win_set_cursor(win, { api.nvim_buf_line_count(buf), 0 })
    api.nvim_chan_send(job, command(dir, argv, api.nvim_win_get_height(win)) .. "\r")
  end)
  vim.cmd.stopinsert()
  if visible(editor) then api.nvim_set_current_win(editor) end
  if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
end

-- Cargo and target selection are asynchronous. A later run supersedes
-- any pending lookup, and switching files must never redirect its output.
local generation = 0
function M.run()
  local runner = require("weapon.runners")[vim.bo.filetype]
  if not runner then return end
  local buf, editor = api.nvim_get_current_buf(), api.nvim_get_current_win()
  local path = api.nvim_buf_get_name(buf)
  if path == "" or path:find("%c") then return warn("Save a named file before running") end
  vim.cmd.update()
  generation = generation + 1
  local id = generation
  runner(path, function(dir, argv)
    if id ~= generation then return end
    if editor ~= api.nvim_get_current_win() or buf ~= api.nvim_get_current_buf()
      or api.nvim_buf_get_name(buf) ~= path then return end
    execute(dir, argv)
  end)
end

return M
