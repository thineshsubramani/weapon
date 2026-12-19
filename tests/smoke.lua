-- Runs inside a real Neovim instance. Never write to the mounted project.
local function check()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  assert(require("chadrc").base46.theme == "ayu_dark")
  assert(vim.fn.maparg("<C-q>", "n", false, true).callback, "missing terminal switch")
  local plugins = require("lazy.core.config").plugins
  for name, spec in pairs(plugins) do
    assert(vim.uv.fs_stat(spec.dir), "missing plugin: " .. name)
  end
  assert(plugins["nvim-dap-go"] and not package.loaded["dap-go"], "unexpected debugger state")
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
  assert(vim.v.errmsg == "", vim.v.errmsg)
end
local ok, err = pcall(check)
if not ok then
  io.stderr:write("weapon smoke failed: " .. tostring(err) .. "\n")
  vim.cmd "cquit 1"
end
print "weapon smoke passed"
