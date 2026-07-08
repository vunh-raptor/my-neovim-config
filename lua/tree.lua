require("nvim-tree").setup({
  view = {
    width = 30,
    side = "left",
  },
  -- Reveal & highlight the currently open file in the tree as you switch files.
  update_focused_file = {
    enable = true,
    update_root = false, -- highlight the file without changing the tree root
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
