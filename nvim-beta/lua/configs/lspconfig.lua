require("nvchad.configs.lspconfig").defaults()

vim.lsp.config("gopls", {
  settings = {
    gopls = {
      completeUnimported = true,
      usePlaceholders = true,
      staticcheck = false,
      analyses = { unusedparams = true },
    },
  },
})

-- PATH includes Mason's bin, native packages and the tools baked into Docker.
-- Only register installed servers. Their own filetype rules control startup.
local function has(cmd) return vim.fn.executable(cmd) == 1 end
local servers = {
  gopls = "gopls",
  cssls = "vscode-css-language-server",
  html = "vscode-html-language-server",
  ts_ls = "typescript-language-server",
  rust_analyzer = "rust-analyzer",
  clangd = "clangd",
  bashls = "bash-language-server",
  yamlls = "yaml-language-server",
}
if has "pyright-langserver" then
  servers.pyright = "pyright-langserver"
else
  servers.pylsp = "pylsp"
end
if not has "lua-language-server" then vim.lsp.enable("lua_ls", false) end
for name, cmd in pairs(servers) do
  if has(cmd) then vim.lsp.enable(name) end
end

vim.diagnostic.config { virtual_text = false, virtual_lines = false, signs = false, underline = false }
