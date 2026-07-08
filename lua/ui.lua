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
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch", "diff", "diagnostics" },
    -- path = 1 shows the file's path relative to the cwd, so you can always see
    -- where the open file lives (0 = name only, 2 = absolute, 3 = abs+shorten).
    lualine_c = { { "filename", path = 1 } },
    lualine_x = { "encoding", "fileformat", "filetype" },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
})

require("which-key").setup({})
