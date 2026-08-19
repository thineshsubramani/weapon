require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

-- Swap Ctrl+J and Ctrl+K for window navigation
map("n", "<C-j>", "<C-w>k", { desc = "Window move UP" })
map("n", "<C-k>", "<C-w>j", { desc = "Window move DOWN" })

--- THIS REST OF CONFIGS //////// 
map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")
--
-- -- Exit terminal mode using Esc
vim.keymap.set('t', '<Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })


-- Track if the code editor was in insert mode before jumping
local was_in_insert = false

local function toggle_terminal_focus()
  local mode = vim.api.nvim_get_mode().mode

  if vim.bo.buftype == "terminal" then
    -- Leaving terminal: Go to normal mode, jump back to code
    vim.cmd([[stopinsert]])
    vim.cmd([[wincmd p]])
    
    -- If you were typing in the code before, go back into insert mode instantly
    if was_in_insert then
      vim.cmd([[startinsert]])
    end
  else
    -- Leaving code: Save whether you were currently typing
    if mode:sub(1, 1) == "i" then
      was_in_insert = true
      vim.cmd([[stopinsert]]) -- Temporarily escape to normal mode to allow the jump
    else
      was_in_insert = false
    end

    -- Find the open terminal window
    local term_win = nil
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].buftype == "terminal" then
        term_win = win
        break
      end
    end

    -- Jump to terminal and force write mode immediately
    if term_win then
      vim.api.nvim_set_current_win(term_win)
      vim.cmd([[startinsert]])
    else
      -- Fallback: Create a split if terminal isn't open
      vim.cmd("vsplit | terminal")
      vim.cmd([[startinsert]])
    end
  end
end

-- Bind to ALL modes: Normal (n), Terminal (t), and Insert (i) using safe Alt+t
map("n", "<C-q>", toggle_terminal_focus, { desc = "Toggle focus" })
map("t", "<C-q>", toggle_terminal_focus, { desc = "Toggle focus" })
map("i", "<C-q>", toggle_terminal_focus, { desc = "Toggle focus" })


