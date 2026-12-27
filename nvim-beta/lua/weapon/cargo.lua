local M = {}

local function canonical(path)
  return vim.fs.normalize(vim.uv.fs_realpath(path) or path)
end

local function under(path, dir)
  return vim.startswith(path, dir .. "/")
end

-- Match explicit target paths first. A helper file under a multi-file target
-- belongs to that target, while shared src/ modules use the package default.
local function select_target(path, packages, done)
  local package, root, owner, depth
  local function launch(dir, target)
    local kind = target.kind[1]
    if kind == "test" then
      done(dir, { "cargo", "test", "--test", target.name })
    elseif kind == "example" then
      done(dir, { "cargo", "run", "--example", target.name })
    else
      done(dir, { "cargo", "run", "--bin", target.name })
    end
  end

  for _, pkg in ipairs(packages) do
    local dir = vim.fs.dirname(canonical(pkg.manifest_path))
    if under(path, dir) and (not root or #dir > #root) then
      package, root = pkg, dir
    end
    for _, target in ipairs(pkg.targets) do
      local kind = target.kind[1]
      if kind == "bin" or kind == "example" or kind == "test" then
        local src = canonical(target.src_path)
        if src == path then
          if kind == "bin" and src == dir .. "/src/main.rs" then
            local count = 0
            for _, entry in ipairs(pkg.targets) do
              if entry.kind[1] == "bin" then count = count + 1 end
            end
            if count == 1 then return done(dir, { "cargo", "run" }) end
          end
          return launch(dir, target)
        end
        local parent = vim.fs.dirname(src)
        if vim.fs.basename(src) == "main.rs" and parent ~= dir .. "/src"
          and under(path, parent) and #parent > (depth or 0) then
          owner, depth = { dir, target }, #parent
        end
      end
    end
  end
  if owner and owner[1] == root then return launch(root, owner[2]) end
  if not package then return done(nil, "No Cargo workspace member owns this file") end

  local bins = {}
  for _, target in ipairs(package.targets) do
    if target.kind[1] == "bin" then
      if target.name == package.default_run then return launch(root, target) end
      table.insert(bins, target)
    end
  end
  if #bins == 0 then return done(nil, "No binary target in " .. package.name .. ". Open an executable example or test.") end
  if #bins == 1 then return launch(root, bins[1]) end
  vim.ui.select(bins, {
    prompt = "Run binary in " .. package.name,
    format_item = function(t) return t.name end,
  }, function(choice)
    if choice then vim.schedule(function() launch(root, choice) end) end
  end)
end

function M.resolve(path, done)
  if vim.fn.executable "cargo" ~= 1 then return done(nil, "Install Cargo and put it on PATH") end
  path = canonical(path)
  local dir = vim.fs.root(path, "Cargo.toml")
  if not dir then return done(nil, "No Cargo.toml above this Rust file") end
  -- No dependency resolution or compilation on the editor thread.
  vim.system({ "cargo", "metadata", "--no-deps", "--format-version", "1" },
    { cwd = dir, text = true }, vim.schedule_wrap(function(result)
      if result.code ~= 0 then return done(nil, vim.trim(result.stderr or "cargo metadata failed")) end
      local ok, data = pcall(vim.json.decode, result.stdout)
      if not ok or not data.packages then return done(nil, "Invalid Cargo metadata") end
      select_target(path, data.packages, done)
    end))
end

return M
