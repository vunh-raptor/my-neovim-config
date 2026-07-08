-- lua/ui.lua  -- colorscheme, statusline and keymap hint popup

-- Colorscheme: set before lualine so its `theme = "auto"` picks up catppuccin.
require("catppuccin").setup({
  flavour = "mocha", -- latte | frappe | macchiato | mocha
})
vim.cmd.colorscheme("catppuccin")

require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
  },
})

require("which-key").setup({})
