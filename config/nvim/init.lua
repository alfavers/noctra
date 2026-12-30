-- Noctra editor. Isolated through NVIM_APPNAME, your own ~/.config/nvim is never touched.
vim.g.mapleader = " "
local o = vim.opt
o.number, o.relativenumber, o.cursorline, o.signcolumn = true, true, true, "yes"
o.termguicolors, o.laststatus, o.showmode, o.winborder = true, 3, false, "rounded"
o.expandtab, o.shiftwidth, o.tabstop, o.smartindent = true, 2, 2, true
o.ignorecase, o.smartcase, o.inccommand = true, true, "split"
o.splitright, o.splitbelow, o.scrolloff, o.wrap = true, true, 6, false
o.undofile, o.updatetime, o.timeoutlen, o.confirm = true, 250, 300, true
o.list, o.listchars = true, { tab = "  ", trail = "·", nbsp = "␣" }
o.fillchars = { eob = " ", diff = "╱", fold = " " }
o.completeopt = { "menuone", "noselect", "fuzzy" }
o.foldlevel = 99
o.ruler = false
vim.schedule(function() o.clipboard = "unnamedplus" end)
if vim.env.WSL_DISTRO_NAME then
  -- Copies through the terminal into Windows. Reading back would start a Windows program for every paste, so p uses
  -- what was copied in the editor, and Ctrl+Shift+V of the terminal pastes from Windows.
  local osc, last = require("vim.ui.clipboard.osc52"), { { "" }, "v" }
  local function copy(register)
    local send = osc.copy(register)
    return function(lines, kind)
      last = { lines, kind }
      send(lines)
    end
  end
  local function paste() return last end
  vim.g.clipboard = {
    name = "Windows Terminal",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end
vim.cmd.colorscheme("noctra")

-- Follow `noctra theme` while the editor is open. A half written file is ignored until the next check.
local palette = (vim.env.XDG_CACHE_HOME or (vim.env.HOME .. "/.cache")) .. "/noctra/theme/palette.lua"
local function motion(colors) vim.g.minianimate_disable = colors.motion == false end
do
  local ok, colors = pcall(dofile, palette)
  if ok and type(colors) == "table" then motion(colors) end
end
vim.uv.new_fs_poll():start(palette, 1000, vim.schedule_wrap(function()
  local ok, colors = pcall(dofile, palette)
  if ok and type(colors) == "table" then motion(colors) end
  if ok and type(colors) == "table" and vim.g.colors_name == "noctra" then vim.cmd.colorscheme("noctra") end
end))

-- The versions are pinned in nvim-pack-lock.json.
vim.pack.add({
  "https://github.com/nvim-mini/mini.nvim",
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/mason-org/mason.nvim",
  "https://github.com/mason-org/mason-lspconfig.nvim",
  "https://github.com/nvim-treesitter/nvim-treesitter",
}, { confirm = false })
-- Installed now, but loaded only when they are used.
local debugging = require("noctra.debug")
vim.pack.add(debugging.plugins, { confirm = false, load = function() end })

local function setup(name, opts) require("mini." .. name).setup(opts or {}) end
setup("icons")
MiniIcons.mock_nvim_web_devicons()
for _, name in ipairs({ "ai", "surround", "pairs", "move", "bracketed", "diff", "git", "tabline", "cursorword", "notify", "extra", "bufremove", "indentscope", "animate" }) do
  local opts = {}
  if name == "indentscope" then opts = { symbol = "│", options = { try_as_border = true }, draw = { animation = function() return vim.g.minianimate_disable and 0 or 20 end } } end
  if name == "animate" then opts = { scroll = { enable = false }, resize = { enable = false } } end
  if name == "diff" then opts = { view = { style = "sign", signs = { add = "▎", change = "▎", delete = "▁" } } } end
  setup(name, opts)
end
setup("statusline")
setup("completion", { lsp_completion = { source_func = "omnifunc" } })
setup("files", { windows = { preview = true, width_preview = 60 } })
setup("pick", { window = { config = function()
  local h, w = math.floor(0.7 * vim.o.lines), math.floor(0.7 * vim.o.columns)
  return { anchor = "NW", height = h, width = w, row = math.floor((vim.o.lines - h) / 2), col = math.floor((vim.o.columns - w) / 2) }
end } })
local hipatterns = require("mini.hipatterns")
hipatterns.setup({ highlighters = { hex = hipatterns.gen_highlighter.hex_color() } })
local clue = require("mini.clue")
clue.setup({
  triggers = {
    { mode = "n", keys = "<Leader>" }, { mode = "x", keys = "<Leader>" }, { mode = "n", keys = "g" },
    { mode = "n", keys = "[" }, { mode = "n", keys = "]" }, { mode = "n", keys = "z" }, { mode = "n", keys = "<C-w>" },
  },
  clues = {
    { mode = "n", keys = "<Leader>f", desc = "+find" }, { mode = "n", keys = "<Leader>g", desc = "+git" },
    { mode = "n", keys = "<Leader>c", desc = "+code" }, { mode = "n", keys = "<Leader>d", desc = "+debug" },
    { mode = "n", keys = "<Leader>t", desc = "+test" },
    clue.gen_clues.g(), clue.gen_clues.z(), clue.gen_clues.windows(), clue.gen_clues.square_brackets(),
  },
  window = { delay = 250, config = { width = "auto" } },
})

local starter = require("mini.starter")
local logo_file = vim.uv.fs_realpath(vim.fn.stdpath("config")) .. "/../logo.txt"
local function lazygit()
  vim.cmd("tabnew | terminal lazygit")
  vim.api.nvim_create_autocmd("TermClose", { buffer = 0, once = true, callback = function(ev) vim.schedule(function() pcall(vim.api.nvim_buf_delete, ev.buf, { force = true }) end) end })
  vim.cmd.startinsert()
end
-- The logo runs from pink to blue, like in the shell.
local function gradient(content)
  local n = 0
  for _, line in ipairs(content) do
    for _, unit in ipairs(line) do
      if unit.type == "header" then
        n = n + 1
        unit.hl = "NoctraLogo" .. math.min(n, 6)
      end
    end
  end
  return content
end
local function action(name, run) return { name = name, action = run, section = "Start" } end
starter.setup({
  header = table.concat(vim.fn.filereadable(logo_file) == 1 and vim.fn.readfile(logo_file) or { "N O C T R A" }, "\n"),
  items = {
    action("Files", "Pick files"), action("Text", "Pick grep_live"), action("Explorer", "lua MiniFiles.open()"),
    action("Lazygit", lazygit), action("New", "enew"), action("Quit", "qall"),
    starter.sections.recent_files(6, true, false),
  },
  content_hooks = { gradient, starter.gen_hook.adding_bullet("▌ "), starter.gen_hook.aligning("center", "center") },
  footer = "",
})
vim.api.nvim_create_autocmd("User", { pattern = "MiniStarterOpened", callback = function(ev)
  vim.o.laststatus = 0
  vim.api.nvim_create_autocmd({ "BufUnload", "BufLeave" }, { buffer = ev.buf, once = true, callback = function() vim.o.laststatus = 3 end })
end })

-- Syntax trees. The installer runs :NoctraParsers once, so no editor window has to wait for it.
local parsers = { "bash", "css", "diff", "dockerfile", "gitcommit", "git_rebase", "html", "ini", "javascript", "json", "lua", "make", "markdown",
  "markdown_inline", "python", "regex", "sql", "toml", "tsx", "typescript", "xml", "yaml" }
-- Every language stack brings its own, so that nobody waits for languages that are not in use.
for tool, list in pairs({
  node = { "angular", "astro", "graphql", "jsdoc", "prisma", "scss", "svelte", "vue" },
  python3 = { "htmldjango", "requirements" }, go = { "go", "gomod", "gosum", "gotmpl" }, rustc = { "rust" }, dart = { "dart" },
  java = { "java", "properties" }, kotlin = { "kotlin" }, php = { "blade", "php", "phpdoc" }, ruby = { "embedded_template", "ruby" },
  dotnet = { "c_sharp", "razor" }, cmake = { "c", "cmake", "cpp", "doxygen" }, zig = { "zig" }, swift = { "swift" },
  tofu = { "hcl", "terraform" }, helm = { "gotmpl", "helm" },
}) do
  if vim.fn.executable(tool) == 1 then vim.list_extend(parsers, list) end
end
vim.filetype.add({
  extension = { razor = "razor", cshtml = "razor" },
  pattern = {
    [".*%.blade%.php"] = "blade", [".*%.component%.html"] = "htmlangular",
    [".*/templates/.*%.ya?ml"] = function(path) if vim.fs.root(path, "Chart.yaml") then return "helm" end end,
    ["docker%-compose%.ya?ml"] = "yaml.docker-compose", ["docker%-compose%..*%.ya?ml"] = "yaml.docker-compose",
    ["compose%.ya?ml"] = "yaml.docker-compose", ["compose%..*%.ya?ml"] = "yaml.docker-compose",
  },
})
vim.treesitter.language.register("yaml", "yaml.docker-compose")
vim.api.nvim_create_user_command("NoctraParsers", function()
  require("nvim-treesitter").install(parsers):wait(300000)
end, {})
vim.api.nvim_create_autocmd("FileType", { callback = function(ev)
  -- Very large files stay fast without a syntax tree.
  if vim.fn.getfsize(vim.api.nvim_buf_get_name(ev.buf)) < 1500000 then pcall(vim.treesitter.start, ev.buf) end
end })

-- Language servers: installed in the background, matching the tools on this computer.
require("mason").setup({ ui = { border = "rounded" } })
local servers = { "lua_ls" }
local function add(tool, list) if vim.fn.executable(tool) == 1 then vim.list_extend(servers, list) end end
add("node", { "ts_ls", "eslint", "jsonls", "yamlls", "bashls", "html", "cssls", "basedpyright", "dockerls", "docker_compose_language_service" })
add("python3", { "ruff" })
add("go", { "gopls" })
add("rustc", { "rust_analyzer" })
add("php", { "phpactor" })
add("ruby", { "ruby_lsp" })
add("dotnet", { "csharp_ls" })
-- There is no download of clangd for Linux on ARM, there it has to come from the system.
if vim.fn.executable("clangd") == 1 then
  vim.lsp.enable("clangd")
elseif not (vim.uv.os_uname().sysname == "Linux" and vim.uv.os_uname().machine == "aarch64") then
  add("cmake", { "clangd" })
end
add("zig", { "zls" })
add("kotlin", { "kotlin_lsp" })
add("tofu", { "tofu_ls" })
add("helm", { "helm_ls" })
-- These run code of the project as soon as a file is open: its own compiler, plugins or build scripts. Like in other
-- editors, a project has to be trusted first. The answer is kept, :NoctraTrust changes it.
local trust_file = vim.fn.stdpath("state") .. "/trust.json"
local function trust_list()
  -- Without vim.fn, because tests ask from places where that is not allowed.
  local ok, list = pcall(function()
    local file = assert(io.open(trust_file))
    local text = file:read("*a")
    file:close()
    return vim.json.decode(text)
  end)
  return ok and type(list) == "table" and list or {}
end
local function trust_set(root, value)
  local list = trust_list()
  list[root] = value
  vim.fn.mkdir(vim.fn.fnamemodify(trust_file, ":h"), "p")
  vim.fn.writefile({ vim.json.encode(list) }, trust_file)
end
local function project_of(path) return vim.uv.fs_realpath(vim.fs.root(path, ".git") or vim.fs.dirname(path)) or "" end
local function project(buf) return project_of(vim.api.nvim_buf_get_name(buf)) end
local function inside(path, folder) return path == folder or vim.startswith(path, (folder:gsub("/$", "")) .. "/") end
local asking, waiting, later = {}, {}, {}
local function when_trusted(root, run)
  local answer = trust_list()[root]
  if answer ~= nil then return answer and run() end
  if #vim.api.nvim_list_uis() == 0 or later[root] then return end
  waiting[root] = waiting[root] or {}
  table.insert(waiting[root], run)
  if asking[root] then return end
  asking[root] = true
  vim.schedule(function()
    local choice = vim.fn.confirm("Trust this project?\n" .. root .. "\n\nIts language servers can run code from this folder.", "&Yes\n&No", 2)
    asking[root] = nil
    -- Without an answer the question comes back with the next start, not with the next file.
    if choice > 0 then trust_set(root, choice == 1) else later[root] = true end
    for _, go in ipairs(choice == 1 and waiting[root] or {}) do go() end
    waiting[root] = nil
  end)
end
vim.api.nvim_create_user_command("NoctraTrust", function(opts)
  local root = project(0)
  trust_set(root, not opts.bang)
  vim.notify((opts.bang and "Not trusted: " or "Trusted: ") .. root .. ". Open the file again.")
end, { bang = true })
local frameworks = { "vue_ls", "svelte", "astro", "angularls", "tailwindcss", "prismals", "graphql", "biome" }
for _, name in ipairs(vim.list_extend({ "ts_ls", "eslint", "basedpyright", "rust_analyzer", "gopls", "dartls", "jdtls", "phpactor", "ruby_lsp",
  "csharp_ls", "zls", "kotlin_lsp", "sourcekit", "denols", "tofu_ls", "clangd" }, frameworks)) do
  local config = vim.lsp.config[name] or {}
  local find, markers = config.root_dir, config.root_markers
  local framework = vim.list_contains(frameworks, name)
  local function lookup(buf, found)
    if type(find) == "function" then return find(buf, found) end
    found(find or vim.fs.root(buf, markers or { ".git" }))
  end
  vim.lsp.config(name, { root_dir = function(buf, done)
    local base = project(buf)
    local function start(root)
      -- rust_analyzer asks cargo first and answers at a moment when the editor allows only little.
      if vim.in_fast_event() then return vim.schedule(function() start(root) end) end
      local real = root and vim.uv.fs_realpath(root)
      -- Some servers fall back to the current folder, which may be another project.
      if not real or not inside(base, real) and not inside(real, base) then
        if framework then return end
        real = base
      end
      -- Servers take programs from their root. It can lie above the project that was asked about.
      when_trusted(base, function()
        if inside(real, base) then return done(real) end
        when_trusted(real, function() done(real) end)
      end)
    end
    -- Looking for a framework only reads files, and without one there is no reason to ask.
    if framework then return lookup(buf, start) end
    -- Their tools also read settings from folders above, and looking for the root can already start them.
    when_trusted(base, function()
      local top = debugging.highest(vim.api.nvim_buf_get_name(buf), vim.bo[buf].filetype)
      if not top or inside(top, base) then return lookup(buf, start) end
      when_trusted(top, function() lookup(buf, start) end)
    end)
  end })
end
-- These need no trust, because they never take their program from the project as the default configuration would.
for name, bin in pairs({ jsonls = "vscode-json-language-server", cssls = "vscode-css-language-server", html = "vscode-html-language-server", yamlls = "yaml-language-server" }) do
  vim.lsp.config(name, { cmd = { vim.fn.stdpath("data") .. "/mason/bin/" .. bin, "--stdio" } })
end
require("mason-lspconfig").setup({ ensure_installed = #vim.api.nvim_list_uis() > 0 and servers or {} })
-- These come with their language stack. For C and C++ there is clangd.
vim.lsp.config("sourcekit", { filetypes = { "swift" } })
for tool, name in pairs({ dart = "dartls", jdtls = "jdtls", ["sourcekit-lsp"] = "sourcekit", deno = "denols" }) do
  if vim.fn.executable(tool) == 1 then vim.lsp.enable(name) end
end

-- Frameworks: found in the package.json of the project. Their servers are installed when the first project needs them.
local needs = {
  vue_ls = { "vue", "nuxt" }, svelte = { "svelte" }, astro = { "astro" }, angularls = { "@angular/core" }, tailwindcss = { "tailwindcss" },
  prismals = { "prisma", "@prisma/client" }, graphql = { "graphql" }, biome = { "@biomejs/biome" },
}
-- Vue leaves the TypeScript part of its files to the TypeScript server, which needs a plugin for that.
local vue = vim.fn.stdpath("data") .. "/mason/packages/vue-language-server/node_modules/@vue/language-server"
local function vue_types()
  if not vim.uv.fs_stat(vue) then return end
  local types = vim.lsp.config.ts_ls.filetypes
  vim.lsp.config("ts_ls", {
    filetypes = vim.list_contains(types, "vue") and types or vim.list_extend(vim.deepcopy(types), { "vue" }),
    init_options = { plugins = { { name = "@vue/typescript-plugin", location = vue, languages = { "vue" } } } },
  })
end
vue_types()
local function dependencies(file)
  local found = {}
  -- In a monorepo the packages below use what the package at the top declares.
  for _, path in ipairs(vim.fs.find("package.json", { upward = true, path = vim.fs.dirname(file), stop = vim.env.HOME, limit = 5 })) do
    local ok, data = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(path), "\n")) end)
    for _, key in ipairs({ "dependencies", "devDependencies", "peerDependencies" }) do
      for name in pairs(ok and type(data) == "table" and type(data[key]) == "table" and data[key] or {}) do found[name] = true end
    end
  end
  return found
end
local seen = {}
local function prepare(buf)
  local file = vim.api.nvim_buf_get_name(buf)
  local dir = vim.fs.dirname(file)
  if file == "" or vim.bo[buf].buftype ~= "" or seen[dir] or vim.fn.executable("node") == 0 or #vim.api.nvim_list_uis() == 0 then return end
  local wanted, deps = {}, dependencies(file)
  for server, names in pairs(needs) do
    for _, name in ipairs(names) do
      if deps[name] and not vim.list_contains(wanted, server) then table.insert(wanted, server) end
    end
  end
  if #wanted == 0 then return end
  when_trusted(project(buf), function()
    if seen[dir] then return end
    seen[dir] = true
    local registry, packages = require("mason-registry"), require("mason-lspconfig").get_mappings().lspconfig_to_package
    local tries = 0
    local function load() registry.refresh(vim.schedule_wrap(function()
      -- At the very first start the list of all servers is still on its way.
      if not pcall(registry.get_package, packages[wanted[1]]) then
        tries = tries + 1
        return tries < 20 and vim.defer_fn(load, 3000)
      end
      for _, server in ipairs(wanted) do
        local ok, package = pcall(registry.get_package, packages[server])
        if ok and not package:is_installed() and not package:is_installing() then
          vim.notify("Installing " .. packages[server])
          package:install({}, vim.schedule_wrap(function(done)
            vim.notify(done and (packages[server] .. " is ready") or (packages[server] .. " could not be installed, see :Mason"))
            if done and server == "vue_ls" then
              for _, client in ipairs(vim.lsp.get_clients({ name = "ts_ls" })) do client:stop() end
              vue_types()
              vim.defer_fn(function() vim.lsp.enable("ts_ls") end, 500)
            end
          end))
        end
      end
    end)) end
    load()
  end)
end
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue", "svelte", "astro", "html", "htmlangular", "css", "scss", "prisma", "graphql" },
  callback = function(ev) prepare(ev.buf) end,
})

-- The tool the project has chosen formats: its own Prettier, then Biome or Ruff, then any other language server.
local slow = {}
local function prettier(buf)
  local file, root = vim.uv.fs_realpath(vim.api.nvim_buf_get_name(buf)), project(buf)
  if not file or not trust_list()[root] then return end
  local up = { upward = true, path = vim.fs.dirname(file), stop = vim.env.HOME }
  local bin = vim.fs.find("node_modules/.bin/prettier", up)[1]
  -- Only below the trusted folder, and only if the project itself has chosen it and not one of its packages.
  if not bin or slow[bin] or not inside(vim.uv.fs_realpath(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(bin)))) or "", root) then return end
  local function configured(name) return vim.startswith(name, ".prettierrc") or vim.startswith(name, "prettier.config.") end
  if dependencies(file)["prettier"] or vim.fs.find(configured, up)[1] then return bin, file end
end
local function format(buf)
  local bin, file = prettier(buf)
  if bin then
    local before = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
    local ok, result = pcall(function()
      return vim.system({ bin, "--stdin-filepath", file }, { stdin = before, text = true, cwd = vim.fs.dirname(file) }):wait(3000)
    end)
    if ok and result.code == 0 then
      local after = result.stdout
      if after == "" then return end
      local lines = vim.split(after, "\n")
      -- Only lines that differ, from the end to the start, so that cursors and marks stay where they are.
      local hunks = vim.text.diff(before, after, { result_type = "indices", linematch = 200 })
      for i = #hunks, 1, -1 do
        local from, count, new, added = unpack(hunks[i])
        local start = count == 0 and from or from - 1
        vim.api.nvim_buf_set_lines(buf, start, start + count, false, vim.list_slice(lines, new, new + added - 1))
      end
      return
    end
    if ok and result.code == 124 then slow[bin] = true end
    -- Another tool takes over only for files Prettier does not know. With a syntax error the file stays as it is.
    if not ok or not (result.stderr or ""):find("No parser could be inferred", 1, true) then
      local reason = ok and (result.code == 124 and "no answer, not used until the next start" or vim.split(result.stderr or "", "\n")[1]) or tostring(result)
      return vim.notify("Prettier: " .. reason, vim.log.levels.WARN)
    end
  end
  local clients = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/formatting" })
  if #clients == 0 then return end
  local first
  for _, client in ipairs(clients) do if client.name == "biome" or client.name == "ruff" then first = client.id end end
  vim.lsp.buf.format({ bufnr = buf, id = first, timeout_ms = 3000 })
end
-- Tailwind and others add rules of their own to CSS.
for _, kind in ipairs({ "css", "scss", "less" }) do vim.lsp.config("cssls", { settings = { [kind] = { lint = { unknownAtRules = "ignore" } } } }) end
vim.lsp.config("lua_ls", { settings = { Lua = { workspace = { library = { vim.env.VIMRUNTIME } }, telemetry = { enable = false } } } })
vim.diagnostic.config({ virtual_text = { prefix = "●" }, severity_sort = true, float = { source = true } })

local map = function(keys, action, desc, mode) vim.keymap.set(mode or "n", keys, action, { desc = desc }) end
map("<Esc>", "<cmd>nohlsearch<cr>", "Clear search")
map("<Leader><Leader>", "<cmd>Pick files<cr>", "Files")
map("<Leader>ff", "<cmd>Pick files<cr>", "Files")
map("<Leader>fg", "<cmd>Pick grep_live<cr>", "Text")
map("<Leader>fb", "<cmd>Pick buffers<cr>", "Buffers")
map("<Leader>fr", "<cmd>Pick oldfiles<cr>", "Recent")
map("<Leader>fs", "<cmd>Pick lsp scope='document_symbol'<cr>", "Symbols")
map("<Leader>fd", "<cmd>Pick diagnostic<cr>", "Diagnostics")
map("<Leader>e", function()
  local name = vim.api.nvim_buf_get_name(0)
  MiniFiles.open(vim.uv.fs_stat(name) and name or nil)
end, "Explorer")
map("<Leader>gd", function() MiniDiff.toggle_overlay(0) end, "Diff")
map("<Leader>gl", "<cmd>Pick git_commits<cr>", "Log")
map("<Leader>gg", lazygit, "Lazygit")
map("<Leader>cf", function() format(vim.api.nvim_get_current_buf()) end, "Format")
map("<Leader>ca", vim.lsp.buf.code_action, "Action", { "n", "x" })
map("<Leader>cr", vim.lsp.buf.rename, "Rename")
map("gd", vim.lsp.buf.definition, "Definition")
map("<Leader>cd", vim.diagnostic.open_float, "Diagnostic")
map("<Leader>gh", function() MiniGit.show_at_cursor() end, "History")
vim.keymap.set("n", "<Leader>/", "gcc", { remap = true, desc = "Comment" })
vim.keymap.set("x", "<Leader>/", "gc", { remap = true, desc = "Comment" })
debugging.setup({ map = map, project_of = project_of, inside = inside, when_trusted = when_trusted, trusted = function(root) return trust_list()[root] end })
map("<Leader>x", function() MiniBufremove.delete() end, "Close buffer")
map("<Leader>?", "<cmd>Pick keymaps<cr>", "All keys")

-- One floating terminal that keeps running while it is hidden.
local term = { buf = -1, win = -1 }
local function toggle_terminal()
  if vim.api.nvim_win_is_valid(term.win) then return vim.api.nvim_win_hide(term.win) end
  local fresh = not vim.api.nvim_buf_is_valid(term.buf)
  if fresh then
    term.buf = vim.api.nvim_create_buf(false, true)
    vim.keymap.set("t", "<C-\\>", toggle_terminal, { buffer = term.buf, desc = "Terminal" })
    -- Ctrl+\ is taken here, so this is the way to scroll and copy.
    vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { buffer = term.buf, desc = "Normal mode" })
  end
  local w, h = math.floor(vim.o.columns * 0.85), math.floor(vim.o.lines * 0.75)
  term.win = vim.api.nvim_open_win(term.buf, true, { relative = "editor", width = w, height = h, col = math.floor((vim.o.columns - w) / 2),
    row = math.floor((vim.o.lines - h) / 2) - 1, title = " Terminal ", title_pos = "center" })
  if fresh then vim.fn.jobstart({ vim.o.shell }, { term = true, on_exit = function() pcall(vim.api.nvim_buf_delete, term.buf, { force = true }) end }) end
  vim.cmd.startinsert()
end
map("<C-\\>", toggle_terminal, "Terminal")
map("<Leader>w", "<cmd>write<cr>", "Save")
map("<Leader>q", "<cmd>quit<cr>", "Quit")
map("<C-h>", "<C-w>h", "Left window")
map("<C-j>", "<C-w>j", "Lower window")
map("<C-k>", "<C-w>k", "Upper window")
map("<C-l>", "<C-w>l", "Right window")
vim.api.nvim_create_autocmd("TextYankPost", { callback = function() (vim.hl.hl_op or vim.hl.on_yank)({ timeout = 150 }) end })
vim.api.nvim_create_autocmd("BufWritePre", { callback = function(ev)
  if vim.g.format_on_save then format(ev.buf) end
end })

-- Your own settings come last and win. For example: vim.g.format_on_save = true
local own = (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")) .. "/noctra/nvim.lua"
if vim.uv.fs_stat(own) then dofile(own) end
