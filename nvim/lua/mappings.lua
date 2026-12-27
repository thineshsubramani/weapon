require "nvchad.mappings"
local map = vim.keymap.set
local host = require "weapon.platform"

map("n", ";", ":", { desc = "Enter command mode" })
map("t", "<Esc>", [[<C-\><C-n>]], { desc = "Leave terminal mode" })
map({ "n", "i", "t" }, "<C-q>", function()
  require("weapon.terminal").toggle()
end, { desc = "Switch between code and terminal" })

-- NvChad's default Space h creates an anonymous split on every press.
map("n", "<leader>h", function()
  require("weapon.terminal").focus()
end, { desc = "Focus the shared horizontal terminal" })

if host.container then
  -- Handle Alt+: directly instead of relying on the terminal splitting it into Esc and :.
  local opts = { desc = "Enter command mode" }
  map("n", "<M-:>", ":", opts)
  map({ "i", "x" }, "<M-:>", "<Esc>:", opts)
  map("t", "<M-:>", [[<C-\><C-n>:]], opts)
end

if host.local_tablet then
  -- Keep the first j immediate. Alt+h takes precedence over NvChad's split.
  for key, arrow in pairs { h = "Left", j = "Down", k = "Up", l = "Right" } do
    map({ "n", "i", "x", "c" }, "<M-" .. key .. ">", "<" .. arrow .. ">", { desc = "Move " .. arrow })
  end
else
  map("i", "jk", "<Esc>")
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("WeaponRun", { clear = true }),
  pattern = vim.tbl_keys(require "weapon.runners"),
  callback = function(ev)
    map("n", "<leader>r", function()
      require("weapon.terminal").run()
    end, { buffer = ev.buf, desc = "Run current file" })
  end,
})
