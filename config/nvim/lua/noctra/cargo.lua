-- Tests of Rust for neotest, run with cargo.
local nio = require("nio")
local lib = require("neotest.lib")
local M = { name = "cargo" }

M.root = lib.files.match_root_pattern("Cargo.toml")
function M.filter_dir(name) return name ~= "target" end
function M.is_test_file(path)
  if not vim.endswith(path, ".rs") then return false end
  local ok, text = pcall(lib.files.read, path)
  return ok and text:find("#%[[%w_:]*test") ~= nil
end

function M.discover_positions(path)
  return lib.treesitter.parse_positions(path, [[
    ((mod_item name: (identifier) @namespace.name) @namespace.definition)
    ((attribute_item (attribute [(identifier) @kind (scoped_identifier name: (identifier) @kind)]))
      . [(attribute_item) (line_comment)]* .
      (function_item name: (identifier) @test.name) @test.definition
      (#any-of? @kind "test" "rstest"))
  ]], { nested_namespaces = true, require_namespaces = false })
end

local function package(path) return vim.fs.root(path, "Cargo.toml") end

local function command(args, dir)
  local call = nio.wrap(function(done)
    local ok = pcall(vim.system, args, { text = true, cwd = dir }, done)
    if not ok then done({ code = 127, stdout = "" }) end
  end, 1)
  return call()
end

local function read(path)
  local ok, text = pcall(lib.files.read, path)
  return ok and text or ""
end

-- The program of the package that the file belongs to, and the name of its module there. Two programs can have tests of
-- the same name, so only this one is run.
local function place(path)
  local real, dir = vim.uv.fs_realpath(path) or path, vim.uv.fs_realpath(package(path))
  local result = command({ "cargo", "metadata", "--no-deps", "--format-version", "1" }, dir)
  local ok, data = pcall(vim.json.decode, result.stdout or "")
  if not ok then return nil, result.code == 127 and "cargo was not found" or "cargo cannot read this package" end
  local best
  for _, item in ipairs(data.packages or {}) do
    if vim.uv.fs_realpath(item.manifest_path) == dir .. "/Cargo.toml" then
      for _, target in ipairs(item.targets) do
        local source = vim.uv.fs_realpath(target.src_path)
        local kind = target.kind[1]
        if source and kind ~= "custom-build" then
          local rel = vim.fs.relpath(vim.fs.dirname(source), real)
          local found = { source = target.src_path, depth = #source, args = { "--lib" } }
          if kind == "bin" or kind == "test" or kind == "example" or kind == "bench" then found.args = { "--" .. kind, target.name } end
          if source == real then
            found.module = ""
            return found
          elseif rel then
            local module = rel:gsub("%.rs$", ""):gsub("/mod$", "")
            local first = vim.pesc(module:match("^[^/]+"))
            found.depth = #vim.fs.dirname(source)
            found.module = module:gsub("/", "::")
            if ("\n" .. read(source)):find("\n[^/\n]*mod%s+" .. first .. "%s*[;{]") and (not best or found.depth > best.depth) then best = found end
          end
        end
      end
    end
  end
  return best, "This file is not part of the package"
end

local function full_name(position, module)
  local parts = vim.split(position.id, "::", { plain = true })
  table.remove(parts, 1)
  if module ~= "" then table.insert(parts, 1, module) end
  return table.concat(parts, "::")
end

local function tests(tree, module)
  local found = {}
  for _, position in tree:iter() do
    if position.type == "test" then found[full_name(position, module)] = position.id end
  end
  return found
end

-- The program that holds the test, for the debugger.
local function program(dir, target)
  local done = nio.control.future()
  local args = vim.list_extend({ "test", "--no-run" }, target.args)
  vim.schedule(function() require("noctra.debug").cargo(args, dir, function(list) done.set(list) end, function() done.set({}) end) end)
  for _, item in ipairs(done.wait()) do
    if item.target.src_path == target.source then return item.executable end
  end
end

-- Nothing to run for this file. Without an answer neotest would end the run of all others as well.
local function nothing(names)
  local function finished()
    local path = nio.fn.tempname()
    nio.fn.writefile({}, path)
    return {
      is_complete = function() return true end,
      result = function() return 0 end,
      output = function() return path end,
      output_stream = function() return function() end end,
      attach = function() end,
      stop = function() end,
    }
  end
  return { command = {}, strategy = finished, context = { names = names, none = true } }
end

function M.build_spec(args)
  local position = args.tree:data()
  -- neotest then asks again for every file.
  if position.type == "dir" then return end
  local dir = package(position.path)
  if not dir then return end
  local target, problem = place(position.path)
  if not target then
    vim.schedule(function() vim.notify(vim.fs.basename(position.path) .. ": " .. problem, vim.log.levels.WARN) end)
    return nothing(tests(args.tree, ""))
  end
  local names = tests(args.tree, target.module)
  local list = vim.tbl_keys(names)
  if #list == 0 then return nothing({}) end
  table.sort(list)
  local run = vim.list_extend({ "cargo", "test" }, target.args)
  vim.list_extend(run, args.extra_args or {})
  vim.list_extend(run, { "--", "--color", "never", "--exact" })
  vim.list_extend(run, list)
  local spec = { command = run, cwd = dir, context = { names = names } }
  if args.strategy == "dap" then
    local file = program(dir, target)
    if not file then return nothing(names) end
    spec.strategy = { type = "codelldb", request = "launch", name = "Test", program = file, cwd = dir,
      args = vim.list_extend({ "--exact", "--nocapture", "--test-threads=1" }, list) }
  end
  return spec
end

function M.results(spec, result, tree)
  if spec.context.none then
    local skipped = {}
    for _, id in pairs(spec.context.names) do skipped[id] = { status = "skipped" } end
    return skipped
  end
  local path = tree:data().path
  local results, states = {}, { ok = "passed", FAILED = "failed", ignored = "skipped" }
  local ok, text = pcall(lib.files.read, result.output)
  text = ok and text:gsub("\27%[[%d;]*m", ""):gsub("\r", "") or ""
  -- Below that are the outputs of the tests, which can contain anything.
  local report = text:gsub("\nfailures:\n.*", "")
  for line in vim.gsplit(report, "\n") do
    local name, state = line:match("^test (.-) %.%.%. (ignored)")
    if not name then name, state = line:match("^test (.-) %.%.%. .-(%w+)$") end
    local id = name and spec.context.names[(name:gsub(" %- should panic$", ""))]
    if id and states[state] then
      local entry = { status = states[state], output = result.output }
      if entry.status == "failed" then
        local file, where, message = text:match("thread '" .. vim.pesc(name) .. "'[^\n]- panicked at ([^\n]-):(%d+):%d+:\n([^\n]*)")
        entry.short = message
        entry.errors = message and { { message = message, line = vim.endswith(path, "/" .. file) and tonumber(where) - 1 or nil } } or nil
      end
      results[id] = entry
    end
  end
  -- Nothing was run: the program was not built.
  if next(results) == nil and result.code ~= 0 then
    for _, id in pairs(spec.context.names) do
      results[id] = { status = "failed", output = result.output, short = text:match("(error[^\n]*)") }
    end
  end
  return results
end

return M
