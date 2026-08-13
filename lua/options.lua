-- lua/options.lua  -- sane editor defaults

local opt = vim.opt

opt.number = true          -- line numbers
opt.relativenumber = true  -- relative numbers for easy jumps
opt.mouse = "a"            -- mouse support

-- WSL ships no clipboard tool, so Neovim's "+/"* registers are dead by default
-- (:checkhealth reports "No clipboard tool found"), which breaks system yank AND
-- paste. Bridge them to the Windows clipboard: clip.exe to copy, PowerShell
-- Get-Clipboard to paste. argv (list) form sidesteps shell quoting. If you'd
-- rather avoid PowerShell's paste lag, install win32yank.exe and delete this block
-- (Neovim auto-detects win32yank).
if vim.fn.has("wsl") == 1 then
  vim.g.clipboard = {
    name = "WslClipboard",
    copy = {
      ["+"] = { "clip.exe" },
      ["*"] = { "clip.exe" },
    },
    -- Get-Clipboard hands back Windows CRLF line endings. Without stripping the
    -- \r, every pasted line arrives with a trailing ^M. Matches the WSL recipe
    -- in :h clipboard.
    paste = {
      ["+"] = { "powershell.exe", "-NoProfile", "-NoLogo", "-Command", "[Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace(\"`r\", \"\"))" },
      ["*"] = { "powershell.exe", "-NoProfile", "-NoLogo", "-Command", "[Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace(\"`r\", \"\"))" },
    },
    cache_enabled = 0,
  }
end

opt.clipboard = "unnamedplus" -- use system clipboard
opt.ignorecase = true      -- case-insensitive search...
opt.smartcase = true       -- ...unless the query has capitals
opt.termguicolors = true   -- 24-bit colors
opt.signcolumn = "yes"     -- keep space for diagnostics/git signs
opt.expandtab = true       -- spaces instead of tabs
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true
opt.wrap = false
opt.scrolloff = 6          -- keep cursor away from top/bottom edge
opt.splitright = true
opt.splitbelow = true
opt.undofile = true        -- persistent undo

-- ── one border for the whole editor ─────────────────────────────────────────
-- Single source of truth for the UI's line style: set here (before any plugin
-- config runs) so every file that draws a frame can read it back off vim.o.
-- 0.11+: 'winborder' is the default border for every float Neovim opens itself
-- -- LSP hover, diagnostic floats, vim.ui.select/input, :checkhealth. Plugins
-- that insist on their own `border` are pointed at it in lua/ui.lua.
opt.winborder = "single"   -- none | single | double | rounded | solid | shadow

-- Splits are divided by nothing at all -- no rule, no shading. What separates
-- the tree from the editor from the terminal is their own content (icons, line
-- numbers, a prompt), which is as minimal as this gets. Blanking the glyphs here
-- is only half of it; lua/ui.lua also paints WinSeparator in the background
-- colour, because a few plugins draw their own edge regardless of 'fillchars'.
-- eob = " " drops the `~` filler rows past the end of a buffer.
opt.fillchars = {
  eob = " ",
  vert = " ", horiz = " ",
  verthoriz = " ", vertleft = " ", vertright = " ",
  horizup = " ", horizdown = " ",
}

opt.pumheight = 12         -- cap the completion popup instead of half the screen
