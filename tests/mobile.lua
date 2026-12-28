local api = vim.api
local function check()
  assert(vim.g.weapon_mobile and not vim.g.weapon_beta)
  assert(vim.g.weapon_data == vim.fn.stdpath("data") .. "/weapon-mobile")
  local sheet = assert(package.loaded.sheet, "Sheet not ready")
  assert(sheet.limit() == 3 and #sheet.lookup("go for cond struct") == 3)
  local _, _, choices = sheet.lookup("go ", 1, 1, 35)
  assert(#choices == 6)
  assert(vim.fn.maparg("jk", "i") == "")
  local function arrows()
    for key, dir in pairs { h = "left", j = "down", k = "up", l = "right" } do
      for _, mode in ipairs { "n", "x", "i", "c", "t" } do
        assert(vim.fn.maparg("<M-" .. key .. ">", mode):lower() == "<" .. dir .. ">", mode .. " Alt+" .. key)
      end
    end
  end
  arrows()
  assert(vim.fn.maparg("<M-f>", "n") ~= "" and vim.fn.maparg("<M-m>", "i") ~= "")
  vim.cmd "Lazy load nvim-cmp"
  local cmp = require("cmp").get_config()
  assert(cmp.completion.autocomplete == false and cmp.enabled())
  local editor = api.nvim_get_current_win()
  vim.o.columns, vim.o.lines = 145, 40
  vim.cmd "setfiletype go"
  assert(vim.fn.maparg(" r", "n", false, true).callback)
  vim.cmd "NvimTreeToggle"
  api.nvim_set_current_win(editor)
  vim.cmd "SheetToggleSidebar"
  assert(vim.bo.filetype == "sheet" and not cmp.enabled())
  assert(api.nvim_win_get_width(0) == 35)
  api.nvim_buf_set_lines(0, 0, -1, false, { "go for" })
  vim.cmd "doautocmd TextChangedI"
  local panes = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local b = api.nvim_win_get_buf(win)
    if vim.bo[b].filetype == "sheet" or vim.bo[b].filetype == "NvimTree" then
      panes[win] = api.nvim_buf_get_lines(b, 0, -1, false)
    end
  end
  assert(vim.tbl_count(panes) == 3, "missing side panes")
  api.nvim_set_current_win(editor)
  api.nvim_buf_set_lines(0, 0, -1, false, vim.split(string.rep("line\n", 120), "\n"))
  vim.cmd "doautocmd TextChangedI"
  vim.cmd "normal! 80Gzt"
  vim.cmd "redraw"
  vim.wait(80)
  for win, lines in pairs(panes) do
    assert(vim.deep_equal(lines, api.nvim_buf_get_lines(api.nvim_win_get_buf(win), 0, -1, false)))
  end
  vim.cmd "SheetToggleSidebar"
  vim.cmd "SheetToggleFloat"
  assert(api.nvim_win_get_config(0).relative == "editor" and vim.wo.winblend == 0)
  vim.cmd "SheetToggleFloat"
  assert(api.nvim_get_current_win() == editor)
  local term = require "weapon.terminal"
  term.focus()
  local buf = assert(term.shell())
  arrows()
  term.toggle()
  assert(api.nvim_get_current_win() == editor)
  term.focus()
  assert(buf == term.shell())
  term.toggle()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  print "mobile checks passed"
end
local ok, err = xpcall(check, debug.traceback)
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd "cquit 1"
end
