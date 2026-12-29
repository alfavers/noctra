-- Colours come from the active Noctra palette (noctra theme <name>).
local cache = (vim.env.XDG_CACHE_HOME or (vim.env.HOME .. "/.cache")) .. "/noctra/theme/palette.lua"
local ok, p = pcall(dofile, cache)
if not ok then
  vim.cmd.colorscheme("default")
  return
end
vim.cmd("highlight clear")
vim.o.background = p.kind
vim.g.colors_name = "noctra"

local groups = {
  Normal = { fg = p.fg, bg = p.bg }, NormalFloat = { fg = p.fg, bg = p.bg_alt }, FloatBorder = { fg = p.accent, bg = p.bg_alt },
  FloatTitle = { fg = p.accent, bg = p.bg_alt, bold = true },
  CursorLine = { bg = p.bg_alt }, CursorLineNr = { fg = p.accent, bold = true }, LineNr = { fg = p.muted }, SignColumn = { bg = p.bg },
  Visual = { bg = p.bg_sel }, Search = { fg = p.bg, bg = p.yellow }, IncSearch = { fg = p.bg, bg = p.orange }, CurSearch = { link = "IncSearch" },
  MatchParen = { fg = p.orange, bold = true }, WinSeparator = { fg = p.bg_sel }, NonText = { fg = p.bg_sel }, Folded = { fg = p.fg_dim, bg = p.bg_alt },
  Pmenu = { fg = p.fg_dim, bg = p.bg_alt }, PmenuSel = { fg = p.fg, bg = p.bg_sel, bold = true }, PmenuThumb = { bg = p.muted }, PmenuMatch = { fg = p.accent, bold = true },
  StatusLine = { fg = p.fg_dim, bg = p.bg_alt }, StatusLineNC = { fg = p.muted, bg = p.bg_alt }, Title = { fg = p.accent, bold = true }, Directory = { fg = p.blue },
  Comment = { fg = p.muted, italic = true }, Constant = { fg = p.orange }, String = { fg = p.green }, Number = { fg = p.orange },
  Identifier = { fg = p.fg }, Function = { fg = p.blue }, Statement = { fg = p.purple }, Keyword = { fg = p.purple }, Operator = { fg = p.cyan },
  PreProc = { fg = p.pink }, Type = { fg = p.yellow }, Special = { fg = p.cyan }, Delimiter = { fg = p.fg_dim }, Todo = { fg = p.bg, bg = p.yellow, bold = true },
  ["@variable"] = { fg = p.fg }, ["@variable.builtin"] = { fg = p.red }, ["@variable.parameter"] = { fg = p.fg_dim, italic = true },
  ["@property"] = { fg = p.cyan }, ["@tag"] = { fg = p.blue }, ["@tag.attribute"] = { fg = p.yellow }, ["@constructor"] = { fg = p.yellow },
  ["@markup.heading"] = { fg = p.accent, bold = true }, ["@markup.link"] = { fg = p.blue, underline = true }, ["@markup.raw"] = { fg = p.green },
  DiffAdd = { bg = p.diff_add }, DiffDelete = { fg = p.red, bg = p.diff_del }, DiffChange = { bg = p.bg_alt }, DiffText = { bg = p.diff_text },
  Added = { fg = p.green }, Changed = { fg = p.yellow }, Removed = { fg = p.red },
  DiagnosticError = { fg = p.red }, DiagnosticWarn = { fg = p.yellow }, DiagnosticInfo = { fg = p.blue }, DiagnosticHint = { fg = p.cyan }, DiagnosticOk = { fg = p.green },
  DiagnosticUnderlineError = { sp = p.red, undercurl = true }, DiagnosticUnderlineWarn = { sp = p.yellow, undercurl = true },
  LspReferenceText = { bg = p.bg_sel }, LspInlayHint = { fg = p.muted, bg = p.bg_alt },
  MiniStatuslineModeNormal = { fg = p.bg, bg = p.accent, bold = true }, MiniStatuslineModeInsert = { fg = p.bg, bg = p.green, bold = true },
  MiniStatuslineModeVisual = { fg = p.bg, bg = p.yellow, bold = true }, MiniStatuslineModeReplace = { fg = p.bg, bg = p.red, bold = true },
  MiniStatuslineModeCommand = { fg = p.bg, bg = p.orange, bold = true }, MiniStatuslineModeOther = { fg = p.bg, bg = p.cyan, bold = true },
  MiniStatuslineDevinfo = { fg = p.fg, bg = p.bg_sel }, MiniStatuslineFileinfo = { fg = p.fg, bg = p.bg_sel }, MiniStatuslineFilename = { fg = p.fg_dim, bg = p.bg_alt },
  MiniTablineCurrent = { fg = p.fg, bg = p.bg_sel, bold = true }, MiniTablineVisible = { fg = p.fg_dim, bg = p.bg_alt }, MiniTablineHidden = { fg = p.muted, bg = p.bg_alt }, MiniTablineFill = { bg = p.bg },
  MiniTablineModifiedCurrent = { fg = p.yellow, bg = p.bg_sel, bold = true }, MiniTablineModifiedHidden = { fg = p.yellow, bg = p.bg_alt }, MiniTablineModifiedVisible = { fg = p.yellow, bg = p.bg_alt },
  MiniStarterHeader = { fg = p.accent }, MiniStarterSection = { fg = p.blue, bold = true }, MiniStarterItemBullet = { fg = p.bg_sel }, MiniStarterItemPrefix = { fg = p.pink, bold = true }, MiniStarterCurrent = { fg = p.fg, bold = true },
  MiniIndentscopeSymbol = { fg = p.accent }, MiniCursorword = { bg = p.bg_alt }, MiniCursorwordCurrent = { bg = p.bg_alt },
  MiniPickMatchCurrent = { bg = p.bg_sel }, MiniPickMatchRanges = { fg = p.accent, bold = true }, MiniPickPrompt = { fg = p.accent, bg = p.bg_alt },
  MiniDiffSignAdd = { fg = p.green }, MiniDiffSignChange = { fg = p.yellow }, MiniDiffSignDelete = { fg = p.red },
}
local function channel(color, i) return tonumber(color:sub(i, i + 1), 16) end
for n = 1, 6 do
  local mixed = "#"
  for _, i in ipairs({ 2, 4, 6 }) do
    local from, to = channel(p.pink, i), channel(p.blue, i)
    mixed = mixed .. ("%02x"):format(math.floor(from + (to - from) * (n - 1) / 5))
  end
  groups["NoctraLogo" .. n] = { fg = mixed }
end
for name, value in pairs(groups) do vim.api.nvim_set_hl(0, name, value) end
for i, color in ipairs({ p.bg_alt, p.red, p.green, p.yellow, p.blue, p.purple, p.cyan, p.fg_dim, p.muted, p.red, p.green, p.orange, p.blue, p.pink, p.cyan, p.fg }) do
  vim.g["terminal_color_" .. (i - 1)] = color
end
