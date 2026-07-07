require("nvim-tree").setup({
  view = {
    width = 30,
    side = "left",
  },
  filters = {
    dotfiles = false,  -- show hidden files like .env
  },
  git = {
    enable = true,
    ignore = false,    -- show files in .gitignore
  },
  actions = {
    open_file = { quit_on_open = false },
  },
})
