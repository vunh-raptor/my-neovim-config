-- lua/ui.lua  -- statusline and keymap hint popup

require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
  },
})

require("which-key").setup({})
