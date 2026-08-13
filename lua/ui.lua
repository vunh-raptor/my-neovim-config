-- lua/ui.lua  -- the shared look: colorscheme, borders, statusline, pickers
--
-- The whole screen is meant to read as ONE uninterrupted surface, not a
-- patchwork of differently-shaded panels with rules between them. Three rules,
-- applied to every section (splits, file tree, telescope, floats, terminal,
-- popup menu):
--   1. one background        -> Normal, for every panel
--   2. no split separators   -> splits butt straight up against each other
--   3. one line colour       -> derived from Comment, floats only
-- Only floats keep a frame, because a popup sits ON TOP of a buffer and needs
-- an edge to be readable; its style comes from 'winborder' in lua/options.lua.

-- Plugins that draw their own frames instead of letting Neovim do it get handed
-- the same style. Telescope wants raw glyphs rather than a border name: the
-- edges top/right/bottom/left, then the corners clockwise from top-left.
local BORDER = vim.o.winborder
local BORDERCHARS = { "─", "│", "─", "│", "┌", "┐", "┘", "└" }

-- ── colorscheme ─────────────────────────────────────────────────────────────
-- Set before lualine so its `theme = "auto"` picks the right one. All three are
-- configured so `:colorscheme kanagawa` / `catppuccin` works at any time; the
-- last `colorscheme` call below is what you actually boot into.
require("onedark").setup({
  style = "dark", -- dark | darker | cool | deep | warm | warmer | light
})
require("kanagawa").setup({
  theme = "wave", -- wave | dragon (darker) | lotus (light)
})
require("catppuccin").setup({
  flavour = "mocha", -- latte | frappe | macchiato | mocha
})
-- :colorscheme rather than onedark's own load(), so the ColorScheme event fires
-- and the flattening below actually runs.
vim.cmd.colorscheme("onedark")

-- ── one background, one line colour ─────────────────────────────────────────
-- Themes give each panel its own shade (kanagawa dims the tree and floats,
-- catppuccin tints them). Flatten them onto Normal so nothing but a line marks
-- a section boundary. Links/derived colours rather than hex, so this re-tunes
-- itself on whichever colorscheme is active -- same pattern as lua/git.lua.

-- Panels that should share the editor's background.
local SURFACES = {
  "NormalFloat", "Pmenu",
  "NvimTreeNormal", "NvimTreeNormalNC", "NvimTreeEndOfBuffer",
  "TelescopeNormal", "TelescopePromptNormal",
  "TelescopeResultsNormal", "TelescopePreviewNormal",
  "WhichKeyNormal",
}

-- Split edges, painted in the background colour so they vanish. 'fillchars'
-- (lua/options.lua) already blanks the glyph; this catches the plugins that
-- draw their own edge anyway -- nvim-tree being the usual offender.
local SEPARATORS = {
  "WinSeparator", "VertSplit",
  "NvimTreeWinSeparator", "NvimTreeVertSplit",
}

-- The gutter -- line numbers, git/diagnostic signs, fold column. These cannot
-- just link to Normal: a line number has to stay dimmer than the code next to
-- it, so only the background is overwritten. Themes give this column a shade of
-- its own (kanagawa's bg_gutter), which reads as a stripe down the left of every
-- window -- the one boundary left after the split separators went.
local GUTTER = {
  "LineNr", "LineNrAbove", "LineNrBelow", "CursorLineNr",
  "SignColumn", "CursorLineSign", "FoldColumn", "CursorLineFold",
}

-- The sign glyphs drawn *in* that column tint their own background too, so
-- every git mark and diagnostic would sit in a little chip of its own. Matched
-- by prefix instead of listed by name: gitsigns alone defines a dozen groups
-- once the staged variants are counted, and the set moves between releases.
local GUTTER_PREFIXES = { "GitSigns", "DiagnosticSign" }

-- Frames around floats, which DO keep a line: a popup overlaps the buffer
-- underneath it, so without an edge there is nothing to say where it ends.
local LINES = {
  "FloatBorder", "FloatTitle",
  "TelescopeBorder", "TelescopePromptBorder",
  "TelescopeResultsBorder", "TelescopePreviewBorder",
  "TelescopeTitle", "TelescopePromptTitle",
  "TelescopeResultsTitle", "TelescopePreviewTitle",
  "WhichKeyBorder",
}

local function flatten_sections()
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
  -- Comment is the one colour a theme guarantees is legible-but-recessive, so
  -- it makes a good line colour without hard-coding a hex per colorscheme.
  local line = { fg = comment.fg or normal.fg, bg = normal.bg }

  for _, group in ipairs(SURFACES) do
    vim.api.nvim_set_hl(0, group, { link = "Normal" })
  end
  for _, group in ipairs(SEPARATORS) do
    vim.api.nvim_set_hl(0, group, { fg = normal.bg, bg = normal.bg })
  end
  for _, group in ipairs(GUTTER) do
    -- Read the group back and overwrite only `bg`, so the theme keeps its say
    -- over how dim a line number or how loud an error sign is.
    local spec = vim.api.nvim_get_hl(0, { name = group, link = false })
    spec.bg = normal.bg
    -- `default = true` comes back out of nvim_get_hl for any group defined with
    -- `hi default`, and handing it back to nvim_set_hl means "only if unset" --
    -- i.e. the write is silently dropped. Strip it so ours is a real override.
    spec.default = nil
    vim.api.nvim_set_hl(0, group, spec)
  end
  for name, spec in pairs(vim.api.nvim_get_hl(0, { link = false })) do
    if spec.bg and spec.bg ~= normal.bg then
      for _, prefix in ipairs(GUTTER_PREFIXES) do
        -- ...but not the `*Ln` variants: those tint a whole buffer line to mark
        -- a staged hunk, so the background IS the signal there, not chrome.
        if vim.startswith(name, prefix) and not name:match("Ln$") then
          spec.bg = normal.bg
          spec.default = nil
          vim.api.nvim_set_hl(0, name, spec)
        end
      end
    end
  end
  for _, group in ipairs(LINES) do
    vim.api.nvim_set_hl(0, group, line)
  end
end

-- Colorschemes clear custom highlights, so reapply on every switch.
vim.api.nvim_create_autocmd("ColorScheme", {
  desc = "Keep every section on one background with one line colour",
  callback = flatten_sections,
})

-- ── statusline ──────────────────────────────────────────────────────────────
require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
    -- Flat: no powerline arrows or chevrons. Sections are told apart by spacing
    -- alone, which is the same "lines, not blocks" rule as the rest of the UI.
    component_separators = "",
    section_separators = "",
  },
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch", "diff" },
    -- path = 1 shows the file's path relative to the cwd, so you can always see
    -- where the open file lives (0 = name only, 2 = absolute, 3 = abs+shorten).
    lualine_c = { { "filename", path = 1 } },
    -- encoding/fileformat are utf-8/unix on effectively every file here, so they
    -- were constant noise. Diagnostics move right, next to the other file state.
    lualine_x = { "diagnostics", "filetype" },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
})

-- ── pickers ─────────────────────────────────────────────────────────────────
-- Telescope has never been setup() in this config, so it drew rounded frames
-- while everything else was square. Same glyphs as BORDER, same flat colours.
require("telescope").setup({
  defaults = {
    borderchars = BORDERCHARS,
    -- Prompt on top and results filling downward, so the best match is always
    -- in the same place instead of flipping to the bottom of the list.
    sorting_strategy = "ascending",
    layout_config = { prompt_position = "top" },
    prompt_prefix = "› ",
    selection_caret = "› ",
    entry_prefix = "  ",
  },
})

-- ── keymap hints ────────────────────────────────────────────────────────────
require("which-key").setup({
  win = { border = BORDER },
})

-- Applied last: several setups above define their own highlight groups, and
-- this has to be the final word on them.
flatten_sections()
