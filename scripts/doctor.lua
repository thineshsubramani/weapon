-- Run via nvim -l so a broken init or plugin cannot prevent diagnosis.
return function(profile, dst, backup)
  local fn, uv = vim.fn, vim.uv
  local function report(status, msg) print(("[%s] %s"):format(status, msg)) end
  report("OK", "Neovim " .. tostring(vim.version()))
  report(profile == "unmanaged" and "WARN" or "OK", "Profile " .. profile .. " at " .. dst)
  if uv.fs_lstat(backup) then report(uv.fs_stat(backup) and "INFO" or "WARN", "Original backup " .. backup) end
  if profile == "unmanaged" then return end
  local suffix = ({ default = "/weapon-beta", mobile = "/weapon-mobile", legacy = "" })[profile]
  local data = fn.stdpath("data") .. suffix
  local state = fn.stdpath("state") .. suffix .. (profile == "legacy" and "/weapon-lock.json" or "/lazy-lock.json")
  local function read(path)
    return vim.json.decode(table.concat(fn.readfile(path), "\n"))
  end
  local expected = read(dst .. "/lazy-lock.json")
  local ok, live = pcall(read, state)
  if not ok then report("WARN", "Working lock missing or invalid. Check first launch.") end
  local git = fn.executable("git") == 1
  if not git then report("WARN", "Git unavailable. Cannot check installed revisions.") end
  local total, matched = 0, 0
  for _, name in ipairs(vim.fn.sort(vim.tbl_keys(expected))) do
    local pin = expected[name].commit
    total = total + 1
    if ok and (not live[name] or live[name].commit ~= pin) then report("WARN", name .. " working lock differs") end
    local dir = data .. "/lazy/" .. name
    if not uv.fs_stat(dir) then
      report("WARN", name .. " missing")
    elseif git and uv.fs_stat(dir .. "/.git") then
      local result = vim.system({ "git", "-C", dir, "rev-parse", "HEAD" }, { text = true }):wait(3000)
      if result.code == 0 and vim.trim(result.stdout) == pin then matched = matched + 1
      else report("WARN", name .. " revision differs or cannot be read") end
    else report("WARN", name .. " revision unavailable") end
  end
  report(matched == total and "OK" or "WARN", ("%d/%d plugin revisions match"):format(matched,total))
  for _, tool in ipairs({ "rg", "gopls", "rust-analyzer", "bash-language-server", "lua-language-server" }) do
    local path = fn.exepath(tool)
    if path == "" then
      for _, ext in ipairs({ "", ".exe", ".cmd" }) do
        local mason = fn.stdpath("data") .. "/mason/bin/" .. tool .. ext
        if fn.executable(mason) == 1 then path = mason; break end
      end
    end
    report(path ~= "" and "OK" or "WARN", tool .. (path ~= "" and " on disk: " .. path or " missing"))
  end
end
