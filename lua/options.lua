-- lua/options.lua  -- sane editor defaults

local opt = vim.opt

opt.number = true          -- line numbers
opt.relativenumber = true  -- relative numbers for easy jumps
opt.mouse = "a"            -- mouse support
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
