-- Breakpoints and single tests. Nothing here is loaded before the first of its keys is pressed.
local M = {}
local trusted, project_of, inside, map
local mason = vim.fn.stdpath("data") .. "/mason"

M.plugins = {
  "https://github.com/mfussenegger/nvim-dap",
  "https://github.com/rcarriga/nvim-dap-ui",
  "https://github.com/nvim-neotest/nvim-nio",
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/nvim-neotest/neotest",
  "https://github.com/nvim-neotest/neotest-python",
  "https://github.com/fredrikaverpil/neotest-golang",
  "https://github.com/marilari88/neotest-vitest",
  "https://github.com/nvim-neotest/neotest-jest",
}

local js = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
local debuggers = { python = "debugpy", go = "delve", rust = "codelldb" }
for _, kind in ipairs(js) do debuggers[kind] = "js-debug-adapter" end

local function say(text, level) vim.notify(text, level or vim.log.levels.INFO) end

-- Files that make the tools of a language run code. They are also looked for above the trusted folder.
local markers = {
  rust = { "Cargo.toml", ".cargo", "build.rs", "rust-toolchain.toml", "rust-toolchain" },
  go = { "go.mod", "go.work" },
  python = { "pyproject.toml", "setup.cfg", "setup.py", "pytest.ini", "tox.ini", "conftest.py", ".venv", "venv" },
  node = { "package.json", "node_modules" },
}
for _, tool in ipairs({ "vite", "vitest", "jest" }) do
  for _, ending in ipairs({ "ts", "mts", "cts", "js", "mjs", "cjs", "json" }) do table.insert(markers.node, tool .. ".config." .. ending) end
end
for _, kind in ipairs(js) do markers[kind] = markers.node end

-- The highest folder with such a file. The home folder belongs to the user and ends the search. A link has folders above
-- it in two places, and one outside of the project counts more.
function M.highest(path, kind)
  local home = vim.uv.fs_realpath(vim.env.HOME or "/")
  local project, best = project_of(path), nil
  for _, start in ipairs({ vim.uv.fs_realpath(path) or path, path }) do
    local found
    for dir in vim.fs.parents(start) do
      local real = vim.uv.fs_realpath(dir) or dir
      if real == home then break end
      for _, name in ipairs(markers[kind] or {}) do
        if vim.uv.fs_stat(vim.fs.joinpath(dir, name)) then found = real end
      end
    end
    if found and (not best or inside(best, project)) then best = found end
  end
  return best
end

local function allowed(path, kind)
  local project = project_of(path)
  local top = M.highest(path, kind)
  return trusted(project) == true and (not top or inside(top, project) or trusted(top) == true)
end

-- Every adapter asks for itself: tests are also looked for and started without one of the keys below, for example when
-- another file is opened or from the overview.
local refused = {}
local function careful(adapter, kind)
  local function good(path) return allowed(path, kind) end
  return setmetatable({
    root = function(dir)
      local root = adapter.root(dir)
      return root and good(root .. "/x") and root or nil
    end,
    is_test_file = function(path)
      if good(path) then return adapter.is_test_file(path) end
      refused[path] = true
      return false
    end,
    discover_positions = function(path) if good(path) then return adapter.discover_positions(path) end end,
    build_spec = function(args)
      local position = args.tree:data()
      if good(position.type == "dir" and position.path .. "/x" or position.path) then return adapter.build_spec(args) end
    end,
  }, { __index = adapter })
end

-- The debugger of a language is installed when it is needed for the first time.
local function with_debugger(kind, run)
  local buf = vim.api.nvim_get_current_buf()
  local name = debuggers[kind]
  if not name then return say("No debugger for " .. (kind == "" and "this file" or kind), vim.log.levels.WARN) end
  local registry = require("mason-registry")
  if registry.is_installed(name) then return run() end
  say("Installing " .. name)
  registry.refresh(vim.schedule_wrap(function()
    local ok, package = pcall(registry.get_package, name)
    if not ok then return say(name .. " was not found, see :Mason", vim.log.levels.WARN) end
    if package:is_installing() then return end
    package:install({}, vim.schedule_wrap(function(done)
      if not done then return say(name .. " could not be installed, see :Mason", vim.log.levels.WARN) end
      say(name .. " is ready")
      -- In another file by now: that one was not meant.
      if vim.api.nvim_get_current_buf() == buf and vim.fn.mode() == "n" then run() end
    end))
  end))
end

local function python(root)
  for _, dir in ipairs({ vim.env.VIRTUAL_ENV or "", root .. "/.venv", root .. "/venv" }) do
    if dir ~= "" and vim.fn.executable(dir .. "/bin/python") == 1 then return dir .. "/bin/python" end
  end
  return vim.fn.exepath("python3")
end

-- Runs cargo without blocking the editor and hands over the programs it has built.
local function cargo(args, dir, done, failed)
  if vim.fn.executable("cargo") == 0 then
    say("cargo was not found", vim.log.levels.WARN)
    if failed then failed() end
    return
  end
  say("cargo " .. args[1] .. " …")
  local command = vim.list_extend({ "cargo" }, args)
  vim.system(vim.list_extend(command, { "--message-format=json" }), { cwd = dir, text = true }, vim.schedule_wrap(function(result)
    local programs, problem = {}, nil
    for line in vim.gsplit(result.stdout or "", "\n", { trimempty = true }) do
      local ok, data = pcall(vim.json.decode, line)
      if ok and type(data.executable) == "string" then table.insert(programs, data) end
      if ok and data.reason == "compiler-message" and data.message.level == "error" then problem = problem or data.message.rendered end
    end
    if result.code ~= 0 then
      say(problem or result.stderr, vim.log.levels.ERROR)
      if failed then failed() end
      return
    end
    done(programs)
  end))
end
M.cargo = cargo

local dap_ready, tests_ready
local function load_dap()
  if dap_ready then return require("dap") end
  dap_ready = true
  for _, name in ipairs({ "nvim-nio", "nvim-dap", "nvim-dap-ui" }) do vim.cmd.packadd(name) end
  local dap, ui = require("dap"), require("dapui")
  ui.setup({
    icons = { expanded = "▾", collapsed = "▸", current_frame = "▸" },
    floating = { border = "rounded" },
    controls = { enabled = false },
    layouts = {
      { position = "left", size = 0.28, elements = { { id = "scopes", size = 0.5 }, { id = "stacks", size = 0.25 }, { id = "breakpoints", size = 0.25 } } },
      { position = "bottom", size = 0.25, elements = { { id = "console", size = 0.5 }, { id = "repl", size = 0.5 } } },
    },
  })
  dap.listeners.before.attach.noctra = function() ui.open() end
  dap.listeners.before.launch.noctra = function() ui.open() end
  -- The output stays readable after the end, <Leader>du closes the view.
  for name, sign in pairs({
    DapBreakpoint = { "●", "DiagnosticError" }, DapBreakpointCondition = { "◆", "DiagnosticWarn" }, DapLogPoint = { "◆", "DiagnosticInfo" },
    DapBreakpointRejected = { "○", "Comment" }, DapStopped = { "▶", "DiagnosticOk", "Visual" },
  }) do vim.fn.sign_define(name, { text = sign[1], texthl = sign[2], linehl = sign[3] or "" }) end

  -- It would offer programs of the current folder, which can be another one than that of the file.
  dap.providers.configs["dap.launch.json"] = nil

  local function server(command, args)
    return { type = "server", host = "127.0.0.1", port = "${port}", executable = { command = mason .. "/bin/" .. command, args = args } }
  end
  dap.adapters.python = function(done, config)
    if config.request == "attach" then return done({ type = "server", host = config.connect.host, port = config.connect.port }) end
    done({ type = "executable", command = mason .. "/packages/debugpy/venv/bin/python", args = { "-m", "debugpy.adapter" } })
  end
  dap.adapters.go = server("dlv", { "dap", "-l", "127.0.0.1:${port}" })
  dap.adapters.codelldb = server("codelldb", { "--port", "${port}" })
  dap.adapters["pwa-node"] = server("js-debug-adapter", { "${port}", "127.0.0.1" })

  local function root() return M.root or vim.fn.getcwd() end
  dap.configurations.python = {
    { type = "python", request = "launch", name = "This file", program = "${file}", cwd = root, pythonPath = function() return python(root()) end, console = "integratedTerminal" },
  }
  dap.configurations.go = {
    { type = "go", request = "launch", name = "This package", program = "${fileDirname}" },
  }
  dap.configurations.rust = {
    { type = "codelldb", request = "launch", name = "This program", cwd = root, program = function()
      local thread = coroutine.running()
      local file = vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0))
      local function go(choice) coroutine.resume(thread, choice and choice.executable or dap.ABORT) end
      cargo({ "build" }, vim.fn.expand("%:p:h"), function(programs)
        if #programs < 2 then return go(programs[1]) end
        for _, item in ipairs(programs) do
          if vim.uv.fs_realpath(item.target.src_path) == file then return go(item) end
        end
        vim.ui.select(programs, { prompt = "Program", format_item = function(item) return item.target.name end }, go)
      end, go)
      return coroutine.yield()
    end },
  }
  for _, kind in ipairs(js) do
    dap.configurations[kind] = {
      { type = "pwa-node", request = "launch", name = "This file", program = "${file}", cwd = root, skipFiles = { "<node_internals>/**" } },
      { type = "pwa-node", request = "attach", name = "Running program (node --inspect)", port = 9229, cwd = root, skipFiles = { "<node_internals>/**" } },
    }
  end
  return dap
end

local function load_tests()
  if tests_ready then return require("neotest") end
  tests_ready = true
  load_dap()
  for _, name in ipairs({ "plenary.nvim", "neotest", "neotest-python", "neotest-golang", "neotest-vitest", "neotest-jest" }) do vim.cmd.packadd(name) end
  local neotest = require("neotest")
  -- It calls functions of the editor where they are not allowed, unless it waits for the right moment.
  local jest = require("neotest-jest")({})
  local build = jest.build_spec
  jest.build_spec = function(args)
    require("nio").scheduler()
    return build(args)
  end
  neotest.setup({
    adapters = {
      careful(require("neotest-python")({ dap = { justMyCode = true }, python = python }), "python"),
      careful(require("neotest-golang")({
        dap_mode = "manual",
        dap_manual_config = { name = "Test", type = "go", request = "launch", mode = "test" },
      }), "go"),
      careful(require("neotest-vitest"), "node"),
      careful(jest, "node"),
      careful(require("noctra.cargo"), "rust"),
    },
    icons = { passed = "✓", failed = "✗", running = "●", skipped = "–", unknown = "?" },
    floating = { border = "rounded" },
    output = { open_on_run = false },
    quickfix = { enabled = false },
  })
  return neotest
end

-- Tests and programs run code of the project, so it has to be trusted like for the language servers.
local function guarded(run)
  return function()
    -- In the views of the debugger and of the tests. What they start is checked by the adapters.
    if vim.bo.buftype ~= "" then return dap_ready and run() end
    local buf = vim.api.nvim_get_current_buf()
    local path = vim.api.nvim_buf_get_name(buf)
    if path == "" then return end
    local root = project_of(path)
    local top = M.highest(path, vim.bo.filetype)
    local function go() if vim.api.nvim_get_current_buf() == buf then run() end end
    local function ask(folder, next)
      if trusted(folder) == false then return say("This project is not trusted, see :NoctraTrust", vim.log.levels.WARN) end
      M.when_trusted(folder, next)
    end
    ask(root, function()
      if not top or inside(top, root) then return go() end
      ask(top, go)
    end)
  end
end

local function start()
  local dap = load_dap()
  if dap.session() then return dap.continue() end
  local kind = vim.bo.filetype
  with_debugger(kind, function()
    M.root = project_of(vim.api.nvim_buf_get_name(0))
    dap.continue({ filetype = kind })
  end)
end

local function save() if vim.bo.modified and vim.bo.buftype == "" then vim.cmd("silent update") end end
local function test(run)
  return guarded(function()
    save()
    local neotest, path = load_tests(), vim.api.nvim_buf_get_name(0)
    if not refused[path] then return run(neotest) end
    -- Trusted since then: the file has to be read again.
    refused[path] = nil
    vim.api.nvim_exec_autocmds("BufWritePost", { group = "neotest.Client", buffer = 0 })
    vim.defer_fn(function() run(neotest) end, 500)
  end)
end

function M.setup(options)
  trusted, project_of, inside, map, M.when_trusted = options.trusted, options.project_of, options.inside, options.map, options.when_trusted
  local function step(name) return function() if dap_ready and require("dap").session() then require("dap")[name]() else say("No program is being debugged") end end end
  map("<Leader>db", function() load_dap().toggle_breakpoint() end, "Breakpoint")
  map("<Leader>dB", function()
    vim.ui.input({ prompt = "Stop if: " }, function(text) if text and text ~= "" then load_dap().set_breakpoint(text) end end)
  end, "Breakpoint with condition")
  map("<Leader>dc", guarded(start), "Start or continue")
  map("<Leader>dn", step("step_over"), "Next line")
  map("<Leader>di", step("step_into"), "Into the function")
  map("<Leader>do", step("step_out"), "Out of the function")
  map("<Leader>dx", step("terminate"), "Stop")
  map("<Leader>dv", function() if dap_ready then require("dapui").eval(nil, { enter = true }) end end, "Value under the cursor", { "n", "x" })
  map("<Leader>du", function() load_dap() require("dapui").toggle() end, "View on and off")
  map("<F5>", guarded(start), "Start or continue")
  map("<F9>", function() load_dap().toggle_breakpoint() end, "Breakpoint")
  map("<F10>", step("step_over"), "Next line")
  map("<F11>", step("step_into"), "Into the function")

  map("<Leader>tt", test(function(neotest) neotest.run.run() end), "Test at the cursor")
  map("<Leader>tf", test(function(neotest) neotest.run.run(vim.api.nvim_buf_get_name(0)) end), "Tests of this file")
  map("<Leader>ta", test(function(neotest) neotest.run.run({ suite = true }) end), "All tests")
  map("<Leader>tl", test(function(neotest) neotest.run.run_last() end), "Last test again")
  map("<Leader>td", guarded(function()
    save()
    with_debugger(vim.bo.filetype, function() load_tests().run.run({ strategy = "dap" }) end)
  end), "Debug the test")
  map("<Leader>to", test(function(neotest) neotest.output.open({ enter = true }) end), "Output")
  map("<Leader>ts", test(function(neotest) neotest.summary.toggle() end), "Overview")
  map("<Leader>tx", test(function(neotest) neotest.run.stop() end), "Stop")
end

return M
