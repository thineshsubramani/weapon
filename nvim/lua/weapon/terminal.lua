local M = {}
local api, fn = vim.api, vim.fn

local function visible(win)
  return win and api.nvim_win_is_valid(win) and api.nvim_win_get_tabpage(win) == api.nvim_get_current_tabpage()
end

local function terminal(win)
  return visible(win) and vim.bo[api.nvim_win_get_buf(win)].buftype == "terminal"
end

function M.toggle()
  local tab = vim.t
  if vim.bo.buftype == "terminal" then
    vim.cmd.stopinsert()
    if visible(tab.weapon_editor) and not terminal(tab.weapon_editor) then
      api.nvim_set_current_win(tab.weapon_editor)
      if tab.weapon_insert then vim.cmd.startinsert() end
    else
      vim.cmd "wincmd p"
    end
    return
  end

  tab.weapon_insert = api.nvim_get_mode().mode:sub(1, 1) == "i"
  tab.weapon_editor = api.nvim_get_current_win()
  vim.cmd.stopinsert()
  local win = tab.weapon_shell
  if not terminal(win) then
    win = nil
    for _, candidate in ipairs(api.nvim_tabpage_list_wins(0)) do
      if terminal(candidate) and candidate ~= tab.weapon_output then
        win = candidate
        break
      end
    end
  end
  if win then
    api.nvim_set_current_win(win)
  else
    vim.cmd "vnew | terminal"
  end
  tab.weapon_shell = api.nvim_get_current_win()
  vim.cmd.startinsert()
end

function M.run()
  local path = api.nvim_buf_get_name(0)
  local cmd
  if vim.bo.filetype == "go" then
    cmd = { "go", "run", path }
  else
    local python = require("weapon.platform").windows and "python" or "python3"
    if fn.executable(python) == 0 then python = python == "python3" and "python" or "python3" end
    cmd = { python, path }
  end
  if path == "" or fn.executable(cmd[1]) ~= 1 then
    return vim.notify("Save the file and check " .. cmd[1] .. " on PATH", vim.log.levels.WARN)
  end
  vim.cmd.update()

  -- A dedicated output split per tab. Never inject commands into a user's shell.
  local editor, tab = api.nvim_get_current_win(), vim.t
  local win = tab.weapon_output
  local buf = api.nvim_create_buf(false, true)
  if terminal(win) and api.nvim_win_get_buf(win) == tab.weapon_run_buffer then
    local prev = vim.b[tab.weapon_run_buffer].terminal_job_id
    if prev and fn.jobwait({ prev }, 0)[1] == -1 then pcall(fn.jobstop, prev) end
    api.nvim_win_set_buf(win, buf)
  else
    vim.cmd "botright 12split"
    win = api.nvim_get_current_win()
    api.nvim_win_set_buf(win, buf)
  end
  tab.weapon_output, tab.weapon_run_buffer = win, buf
  api.nvim_set_current_win(win)
  local ok, job = pcall(fn.jobstart, cmd, { term = true, cwd = vim.fs.dirname(path) })
  if ok and job > 0 then vim.bo[buf].bufhidden = "wipe" end
  if visible(editor) then api.nvim_set_current_win(editor) end
  if not ok or job <= 0 then
    api.nvim_buf_delete(buf, { force = true })
    vim.notify("Could not start " .. cmd[1], vim.log.levels.ERROR)
  end
end

return M
