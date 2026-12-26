-- Runs inside a real Neovim instance. Never write to the mounted project.
local function run_python()
  local dir = vim.fn.tempname() .. " test"
  vim.fn.mkdir(dir, "p")
  local file = dir .. "/hello world.py"
  vim.fn.writefile({ 'print("weapon runner OK")' }, file)
  vim.cmd.edit(vim.fn.fnameescape(file))
  local editor = vim.api.nvim_get_current_win()
  for _ = 1, 2 do
    require("weapon.terminal").run()
    assert(vim.api.nvim_get_current_win() == editor, "runner took focus")
    local buf = vim.t.weapon_run_buffer
    assert(vim.wait(5000, function()
      return vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == "weapon runner OK"
    end), "runner lost output")
    assert(vim.api.nvim_get_current_win() == editor, "editor lost focus after output " .. vim.inspect {
      expected = editor, current = vim.api.nvim_get_current_win(), file = vim.api.nvim_buf_get_name(0),
      filetype = vim.bo.filetype, output = vim.t.weapon_output, windows = vim.api.nvim_list_wins(),
    })
  end
  vim.fn.delete(dir, "rf")
end

local function check()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  assert(require("chadrc").base46.theme == "ayu_dark")
  assert(vim.fn.maparg("<C-q>", "n", false, true).callback, "missing terminal switch")
  local plugins = require("lazy.core.config").plugins
  assert(plugins["cmp-path"] and not plugins["cmp-async-path"], "unexpected path source")
  for name, spec in pairs(plugins) do
    assert(vim.uv.fs_stat(spec.dir), "missing plugin: " .. name)
  end
  assert(plugins["nvim-dap-go"] and not package.loaded["dap-go"], "unexpected debugger state")
  assert(plugins.cheatsheet and not package.loaded.sheet, "Sheet must load on demand")
  assert(vim.fn.exists ":SheetUpdate" == 2, "missing Sheet updater")
  for _, mode in ipairs { "n", "i" } do
    for _, key in ipairs { "<M-f>", "<M-m>" } do
      assert(vim.fn.maparg(key, mode) ~= "", "missing Sheet key " .. key)
    end
  end
  local function settle()
    local done = false
    vim.schedule(function() done = true end)
    assert(vim.wait(2000, function() return done end, 5), "events did not drain")
  end
  -- NvChad may open its own floating window during startup. Test from
  -- the normal editing window and leave any existing UI windows alone.
  settle()
  local before, origin = {}, nil
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    before[w] = true
    if vim.api.nvim_win_get_config(w).relative == "" then origin = w end
  end
  assert(origin, "missing editing window")
  vim.api.nvim_set_current_win(origin)
  vim.cmd "SheetToggleSidebar"
  local sheet = require "sheet"
  assert(#sheet.lookup("go for cond struct") == 3)
  assert(sheet.limit() == 3 and #sheet.lookup("linux net") == 3)
  vim.cmd "SheetLimit 6"
  assert(#sheet.lookup("linux net") == 6)
  sheet.limit(3)
  assert(vim.api.nvim_win_get_position(0)[2] > 0, "expected right sidebar")
  vim.cmd "SheetToggleFloat"
  assert(vim.api.nvim_win_get_config(0).relative == "editor", "expected Sheet float")
  vim.cmd "SheetToggleFloat"
  -- Sheet defers window cleanup until after WinLeave and BufWipeout.
  -- Check focus after those events before starting the next independent scenario.
  settle()
  assert(vim.api.nvim_get_current_win() == origin, "Sheet lost source window")
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    assert(before[w], "Sheet left a window open")
  end
  local profile = vim.env.WEAPON_TEST
  if profile == "desktop" or profile == "tablet" then dofile "tests/platform.lua" end
  if profile == "full" or profile == "go" then
    for _, cmd in ipairs { "go", "gofmt", "gopls", "dlv" } do assert(vim.fn.executable(cmd) == 1, cmd) end
  end
  if profile == "full" or profile == "python" then
    assert(vim.fn.executable "python3" == 1 and vim.fn.executable "pylsp" == 1)
  end
  if profile == "full" then
    for _, cmd in ipairs { "vscode-html-language-server", "vscode-css-language-server", "typescript-language-server" } do
      assert(vim.fn.executable(cmd) == 1, cmd)
    end
  end
  vim.cmd "setfiletype go"
  assert(vim.fn.maparg(" r", "n", false, true).callback, "Go run mapping missing")
  assert(not package.loaded["dap-go"], "opening Go loaded debugger")
  if profile == "python" or profile == "full" then run_python() end
  assert(vim.v.errmsg == "", vim.v.errmsg)
end
local ok, err = pcall(check)
if not ok then
  io.stderr:write("weapon smoke failed: " .. tostring(err) .. "\n")
  vim.cmd "cquit 1"
end
print "weapon smoke passed"
