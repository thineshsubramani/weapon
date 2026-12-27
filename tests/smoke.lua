-- Runs inside a real Neovim instance. Never write to the mounted project.
-- Run in a scratch project with spaces, using NvChad's actual Alt+h shell.
local function runner_test(profile)
  local api = vim.api
  local dir = vim.fn.tempname() .. " test"
  vim.fn.mkdir(dir, "p")
  local runner = require "weapon.terminal"
  local term = require "nvchad.term"
  local function alt_h()
    if vim.g.weapon_beta then runner.toggle_shell() else term.toggle { pos = "sp", id = "htoggleTerm" } end
    vim.cmd.stopinsert()
  end
  local function shell()
    if vim.g.weapon_beta then return runner.shell() end
    for _, t in pairs(vim.g.nvchad_terms) do
      if t.id == "htoggleTerm" then return t.buf end
    end
  end
  local editor = api.nvim_get_current_win()
  local function press(key, mode)
    local map = vim.fn.maparg(key, mode or "n", false, true)
    assert(map.callback, "missing mapping: " .. key)
    map.callback()
  end
  if profile == "full" then
    alt_h()
    api.nvim_set_current_win(editor)
  elseif profile == "python" then
    press(" h")
    assert(shell() == api.nvim_get_current_buf(), "Space h created an unrelated shell")
    press("<C-q>", "t")
    assert(api.nvim_get_current_win() == editor, "Space h lost the editor")
  end
  local buf = shell()
  local job
  local function lines()
    return api.nvim_buf_get_lines(buf, 0, -1, false)
  end
  local function await(text)
    local found = vim.wait(60000, function()
      return vim.tbl_contains(lines(), text)
    end, 20)
    assert(found, "missing " .. text .. " in " .. vim.inspect(lines()))
    assert(api.nvim_get_current_win() == editor, "runner stole focus")
  end
  local function run(name, source, expected)
    local file = dir .. "/" .. name
    vim.fn.writefile(source, file)
    vim.cmd.edit(vim.fn.fnameescape(file))
    assert(vim.fn.maparg(" r", "n", false, true).callback, "missing runner mapping for " .. name)
    runner.run()
    assert(api.nvim_get_current_win() == editor, "runner took focus")
    buf = buf or shell()
    assert(buf and shell() == buf and vim.fn.bufwinid(buf) ~= -1, "runner lost shared shell")
    job = job or vim.bo[buf].channel
    assert(job == vim.bo[buf].channel, "runner replaced interactive shell")
    await(expected)
    -- Wait for the shell to regain the foreground after Cargo forwards program output.
    api.nvim_chan_send(job, "echo ready-" .. expected:gsub(" ", "-") .. "\r")
    await("ready-" .. expected:gsub(" ", "-"))
  end
  local python = profile == "python"
  if python then
    run("hello world.py", { 'print("first run")' }, "first run")
  else
    run("test.go", { "package main", 'func main() { println("first run") }' }, "first run")
    assert(vim.tbl_contains(lines(), "go run test.go"), "missing Go command")
  end
  local shell_win = vim.fn.bufwinid(buf)
  api.nvim_win_set_height(shell_win, 5)
  local height = api.nvim_win_get_height(shell_win)
  for _, cmd in ipairs { "SheetToggleSidebar", "SheetToggleSidebar", "SheetToggleSidebar", "SheetToggleFloat", "SheetToggleFloat" } do
    vim.cmd(cmd)
    assert(api.nvim_win_get_height(shell_win) == height, cmd .. " resized the shell")
    assert(api.nvim_win_get_buf(shell_win) == buf and vim.bo[buf].channel == job, "Sheet replaced shell")
  end
  assert(api.nvim_get_current_win() == editor, "Sheet lost runner focus")
  local function round_trip(key)
    press(key)
    assert(api.nvim_get_current_buf() == buf, "jump opened another terminal: " .. key)
    assert(vim.bo[buf].channel == job, "jump replaced shell process")
    press("<C-q>", "t")
    assert(api.nvim_get_current_win() == editor, "Ctrl+Q lost original editor")
  end
  local windows = #api.nvim_list_wins()
  round_trip("<C-q>")
  round_trip(" h")
  round_trip("<C-q>")
  assert(#api.nvim_list_wins() == windows, "extra split after jumping")
  alt_h()
  assert(vim.fn.bufwinid(buf) == -1, "expected hidden terminal")
  round_trip("<C-q>")
  assert(#api.nvim_list_wins() == windows, "extra split after restoring terminal")
  api.nvim_chan_send(job, "echo interactive-shell-ok\r")
  await("interactive-shell-ok")
  if python then
    run("hello world.py", { 'print("second run")' }, "second run")
  else
    run("test.go", { "package main", 'func main() { println("second run") }' }, "second run")
  end
  assert(vim.tbl_contains(lines(), "first run"), "previous output lost")
  alt_h()
  assert(vim.fn.bufwinid(buf) == -1, "Alt+h did not hide shell")
  if profile == "go" or profile == "go-rust" then
    run("test.go", { "package main", 'func main() { println("third run") }' }, "third run")
  else
    run("hello world.py", { 'print("third run")' }, "third run")
  end
  api.nvim_chan_send(job, "echo still-interactive\r")
  await("still-interactive")
  run("run me.sh", { "#!/usr/bin/env bash", '[[ -f "./run me.sh" ]] && echo bash-run-ok' }, "bash-run-ok")
  if profile == "go-rust" or (profile == "python" and vim.env.WEAPON_TEST == "desktop") then
    assert(vim.fn.executable("cargo") == 1, "CI needs Cargo")
    local function write(name, lines)
      vim.fn.writefile(lines, dir .. "/" .. name)
    end
    vim.fn.mkdir(dir .. "/app/src/bin/worker", "p")
    vim.fn.mkdir(dir .. "/app/examples", "p")
    write("Cargo.toml", { "[workspace]", 'members = ["app"]', 'resolver = "2"' })
    write("app/Cargo.toml", { "[package]", 'name = "demo-app"', 'version = "0.1.0"', 'edition = "2021"' })
    local function rust(file, marker, command)
      run("app/" .. file, { 'fn main() { println!("' .. marker .. '"); }' }, marker)
      assert(vim.tbl_contains(lines(), command), "missing " .. command)
    end
    rust("src/main.rs", "default-ok", "cargo run")
    rust("src/bin/feed.rs", "feed-ok", "cargo run --bin feed")
    rust("src/bin/worker/main.rs", "worker-ok", "cargo run --bin worker")
    rust("src/main.rs", "main-ok", "cargo run --bin demo-app")
    rust("examples/demo.rs", "example-ok", "cargo run --example demo")
    write("app/Cargo.toml", {
      "[package]", 'name = "demo-app"', 'version = "0.1.0"', 'edition = "2021"',
      'default-run = "feed"', "[[bin]]", 'name = "custom"', 'path = "src/tool.rs"',
    })
    rust("src/tool.rs", "custom-ok", "cargo run --bin custom")
    local function expect(file, wanted)
      local result
      require("weapon.cargo").resolve(dir .. "/app/" .. file, function(cwd, args)
        result = cwd and table.concat(args, " ") or args
      end)
      assert(vim.wait(10000, function() return result ~= nil end), "unresolved " .. file)
      assert(result == wanted, tostring(result) .. " expected " .. wanted)
    end
    write("app/src/util.rs", { "" })
    write("app/src/bin/worker/helper.rs", { "" })
    expect("src/util.rs", "cargo run --bin feed")
    expect("src/bin/worker/helper.rs", "cargo run --bin worker")
    write("app/Cargo.toml", { "[package]", 'name = "demo-app"', 'version = "0.1.0"', 'edition = "2021"' })
    local select = vim.ui.select
    vim.ui.select = function(items, _, callback)
      for _, t in ipairs(items) do if t.name == "worker" then return callback(t) end end
    end
    expect("src/util.rs", "cargo run --bin worker")
    vim.ui.select = select
  end
  vim.fn.delete(dir, "rf")
end

local function check()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  assert(require("chadrc").base46.theme == "ayu_dark")
  assert(vim.fn.maparg("<C-q>", "n", false, true).callback, "missing terminal switch")
  local plugins = require("lazy.core.config").plugins
  if vim.env.WEAPON_EXPECT_LEGACY then
    assert((vim.g.weapon_beta == true) == (vim.env.WEAPON_EXPECT_LEGACY == "0"), "wrong Docker profile")
    assert(not vim.uv.fs_stat(plugins.cheatsheet.dir .. "/.git"), "plugin history leaked into image")
  end
  -- Verify pins in the seed stage before stripping Git metadata for offline use.
  if vim.g.weapon_beta and vim.env.WEAPON_OFFLINE ~= "1" then
    local pins = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json"), "\n"))
    for name, pin in pairs(pins) do
      local dir = vim.g.weapon_data .. "/lazy/" .. name
      local rev = vim.system({ "git", "-C", dir, "rev-parse", "HEAD" }, { text = true }):wait()
      assert(rev.code == 0 and vim.trim(rev.stdout) == pin.commit, "beta pin mismatch: " .. name)
    end
  end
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
  for query, suffix in pairs({ ["linux journ"] = "xe", ["k events"] = "last", ["k logs"] = "latest",
    ["kubectl"] = "port-forward", ["git"] = "merge-rebase", ["go map"] = "delete", ["linux net"] = "curl" }) do
    vim.api.nvim_buf_set_lines(0,0,-1,false,{query})
    vim.cmd "doautocmd TextChangedI"
    local found = false
    for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local b = vim.api.nvim_win_get_buf(w)
      if vim.bo[b].filetype == "sheet" and b ~= vim.api.nvim_get_current_buf() then
        local rows = vim.api.nvim_buf_get_lines(b,0,3,false)
        for _, row in ipairs(rows) do
          assert(vim.fn.strdisplaywidth(row) <= 35, "suggestion wrapped")
          assert(not row:find("…", 1, true), "truncated suggestion: " .. row)
          if row:find(suffix,1,true) then found = true end
        end
      end
    end
    assert(found, "hidden suffix for " .. query)
  end
  vim.api.nvim_buf_set_lines(0,0,-1,false,{"go "})
  vim.cmd "doautocmd TextChangedI"
  local _, _, suggestions = sheet.lookup("go ")
  assert(#suggestions == 9, "expected three columns of suggestions")
  local function press_sheet(key)
    vim.fn.maparg(key, "i", false, true).callback()
  end
  for _ = 1, 3 do press_sheet("<Down>") end
  press_sheet("<Tab>")
  assert(vim.api.nvim_get_current_line() == suggestions[4].text, "second column completion")
  vim.cmd "SheetSuggestions 5"
  local _, _, fewer = sheet.lookup("go ")
  assert(#fewer == 5 and sheet.limit() == 3)
  vim.cmd "SheetSuggestions fill"
  vim.cmd "SheetLimit 6"
  assert(#sheet.lookup("linux net") == 6)
  sheet.limit(3)
  assert(vim.api.nvim_win_get_width(0) == 35, "expected 35-column Sheet")
  assert(vim.api.nvim_win_get_position(0)[2] > 0, "expected right sidebar")
  for _, cmd in ipairs({ "SheetLeft", "SheetRight" }) do
    vim.cmd(cmd)
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "sheet" then
        assert(vim.api.nvim_win_get_width(win) == 35, cmd .. " ignored width")
      end
    end
  end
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
  if profile == "rust" or profile == "go-rust" then
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")
    local function exec(args)
      local r = vim.system(args, { cwd = dir, text = true }):wait(30000)
      assert(r.code == 0, r.stderr)
      return vim.trim(r.stdout)
    end
    assert(exec({ "rustc", "--version" }):match("^rustc "))
    exec({ "cargo", "init", "--bin", "--vcs", "none", "--name", "weapon_check", "." })
    vim.fn.writefile({ 'fn main() { println!("rust-ok"); }' }, dir .. "/src/main.rs")
    assert(exec({ "cargo", "run", "--offline", "--quiet" }) == "rust-ok")
    vim.fn.delete(dir, "rf")
  end
  if profile == "full" or profile == "go" or profile == "go-rust" then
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
  if profile == "python" or profile == "full" or profile == "go" or profile == "go-rust" then runner_test(profile) end
  if profile == "desktop" and not require("weapon.platform").windows then runner_test("python") end
  assert(vim.v.errmsg == "", vim.v.errmsg)
end
local ok, err = pcall(check)
if not ok then
  io.stderr:write("weapon smoke failed: " .. tostring(err) .. "\n")
  vim.cmd "cquit 1"
end
print "weapon smoke passed"
