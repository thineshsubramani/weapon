local api, o = vim.api, vim.o
o.clipboard, o.smoothscroll = "", false
o.showcmd, o.ruler, o.cursorline = false, false, false
o.statusline = " %f %m%r%=%y "
o.ttimeout, o.ttimeoutlen = true, 60
o.guicursor = "n-v-ve-c:block,i-ci:ver25,r-cr-o:hor20,t:ver25"
local group = api.nvim_create_augroup("WeaponMobile", { clear = true })

-- Alt+h is Left everywhere on the tablet, including inside a running shell.
-- Keep Space h and Ctrl+q for the shared terminal and Space H to hide it.
if vim.fn.maparg("jk", "i"):lower() == "<esc>" then vim.keymap.del("i", "jk") end
for key, arrow in pairs { h = "Left", j = "Down", k = "Up", l = "Right" } do
  vim.keymap.set({ "n", "x", "i", "c", "t" }, "<M-" .. key .. ">", "<" .. arrow .. ">",
    { desc = "Tablet " .. arrow, nowait = true })
end
vim.keymap.set("n", "<leader>H", function() require("weapon.terminal").toggle_shell() end,
  { desc = "Toggle shared shell" })
api.nvim_create_autocmd("FileType", {
  group = group, pattern = "sheet",
  callback = function(ev)
    -- Let the prompt's buffer-local Up/Down handlers select suggestions.
    for key, arrow in pairs { j = "Down", k = "Up" } do
      vim.keymap.set({ "i", "n" }, "<M-" .. key .. ">", "<" .. arrow .. ">",
        { buffer = ev.buf, remap = true, nowait = true })
    end
  end,
})

-- Some Termux builds report horizontal margins but scroll across both panes.
-- On direct xterm launches, repair the display after a scroll or line split.
-- One pending repaint at most, never a redraw for each typed character.
if not (vim.env.TERM or ""):match("^xterm") or vim.env.TMUX or vim.env.STY then return end
local pending = false
local function repair()
  if pending or vim.fn.winnr("$") < 2 then return end
  pending = true
  vim.defer_fn(function()
    pending = false
    if vim.fn.winnr("$") > 1 then vim.cmd "redraw!" end
  end, 45)
end
api.nvim_create_autocmd("WinScrolled", {
  group = group,
  callback = function()
    local delta = vim.v.event.all
    if delta and (delta.topline > 0 or delta.skipcol > 0) then repair() end
  end,
})
api.nvim_create_autocmd({ "BufEnter", "TextChanged", "TextChangedI", "TextChangedP" }, {
  group = group,
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" then return end
    local count = api.nvim_buf_line_count(ev.buf)
    if vim.b[ev.buf].mobile_lines == count then return end
    if ev.event ~= "BufEnter" then repair() end
    vim.b[ev.buf].mobile_lines = count
  end,
})
