-- init.lua
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    lazypath
  })
end
vim.opt.rtp:prepend(lazypath)

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Editor options (load before plugins so they apply everywhere)
require("options")

-- Load plugins
require("lazy").setup("plugins")

-- Load configs (order: plugins that others depend on first)
require("treesitter")   -- syntax
require("lsp")          -- language servers + diagnostics
require("completion")   -- autocomplete popup (needs lsp capabilities)
require("tree")         -- file explorer
require("git")          -- git gutter signs + blame (gitsigns)
require("ui")           -- statusline + which-key
require("terminal")     -- integrated terminal
require("keymaps")      -- global keymaps
require("corner_graphic") -- pixel-art badge pinned to a screen corner
