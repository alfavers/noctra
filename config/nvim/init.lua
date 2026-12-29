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
    { mode = "n", keys = "<Leader>c", desc = "+code" },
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
local parsers = { "bash", "css", "dart", "dockerfile", "go", "html", "java", "javascript", "json", "lua", "markdown", "markdown_inline", "python", "rust", "sql", "toml", "tsx", "typescript", "yaml" }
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
add("node", { "ts_ls", "eslint", "jsonls", "yamlls", "bashls", "html", "cssls", "basedpyright" })
add("go", { "gopls" })
add("rustc", { "rust_analyzer" })
-- These run code of the project as soon as a file is open: its own compiler, plugins or build scripts. Like in other
-- editors, a project has to be trusted first. The answer is kept, :NoctraTrust changes it.
local trust_file = vim.fn.stdpath("state") .. "/trust.json"
local function trust_list()
  local ok, list = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(trust_file), "\n")) end)
  return ok and type(list) == "table" and list or {}
end
local function trust_set(root, value)
  local list = trust_list()
  list[root] = value
  vim.fn.mkdir(vim.fn.fnamemodify(trust_file, ":h"), "p")
  vim.fn.writefile({ vim.json.encode(list) }, trust_file)
end
local function project(buf) return vim.uv.fs_realpath(vim.fs.root(buf, ".git") or vim.fs.dirname(vim.api.nvim_buf_get_name(buf))) or "" end
local asking, waiting = {}, {}
local function when_trusted(root, run)
  local answer = trust_list()[root]
  if answer ~= nil then return answer and run() end
  if #vim.api.nvim_list_uis() == 0 then return end
  waiting[root] = waiting[root] or {}
  table.insert(waiting[root], run)
  if asking[root] then return end
  asking[root] = true
  vim.schedule(function()
    local choice = vim.fn.confirm("Trust this project?\n" .. root .. "\n\nIts language servers can run code from this folder.", "&Yes\n&No", 2)
    asking[root] = nil
    if choice > 0 then trust_set(root, choice == 1) end
    for _, go in ipairs(choice == 1 and waiting[root] or {}) do go() end
    waiting[root] = nil
  end)
end
vim.api.nvim_create_user_command("NoctraTrust", function(opts)
  local root = project(0)
  trust_set(root, not opts.bang)
  vim.notify((opts.bang and "Not trusted: " or "Trusted: ") .. root .. ". Open the file again.")
end, { bang = true })
for _, name in ipairs({ "ts_ls", "eslint", "basedpyright", "rust_analyzer", "gopls", "dartls", "jdtls" }) do
  local config = vim.lsp.config[name] or {}
  local find, markers = config.root_dir, config.root_markers
  vim.lsp.config(name, { root_dir = function(buf, done)
    when_trusted(project(buf), function()
      if type(find) == "function" then return find(buf, done) end
      done(find or vim.fs.root(buf, markers or { ".git" }))
    end)
  end })
end
require("mason-lspconfig").setup({ ensure_installed = #vim.api.nvim_list_uis() > 0 and servers or {} })
-- These two come with their language stack.
if vim.fn.executable("dart") == 1 then vim.lsp.enable("dartls") end
if vim.fn.executable("jdtls") == 1 then vim.lsp.enable("jdtls") end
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
map("<Leader>cf", function() vim.lsp.buf.format() end, "Format")
map("<Leader>ca", vim.lsp.buf.code_action, "Action", { "n", "x" })
map("<Leader>cr", vim.lsp.buf.rename, "Rename")
map("gd", vim.lsp.buf.definition, "Definition")
map("<Leader>cd", vim.diagnostic.open_float, "Diagnostic")
map("<Leader>gh", function() MiniGit.show_at_cursor() end, "History")
vim.keymap.set("n", "<Leader>/", "gcc", { remap = true, desc = "Comment" })
vim.keymap.set("x", "<Leader>/", "gc", { remap = true, desc = "Comment" })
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
  if vim.g.format_on_save and #vim.lsp.get_clients({ bufnr = ev.buf, method = "textDocument/formatting" }) > 0 then
    vim.lsp.buf.format({ bufnr = ev.buf, timeout_ms = 2000 })
  end
end })

-- Your own settings come last and win. For example: vim.g.format_on_save = true
local own = (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")) .. "/noctra/nvim.lua"
if vim.uv.fs_stat(own) then dofile(own) end
