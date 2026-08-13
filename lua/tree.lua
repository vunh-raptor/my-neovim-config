require("nvim-tree").setup({
  view = {
    width = 30,
    side = "left",
    -- Git state already shows as an icon next to each name, so the extra gutter
    -- column was empty space that pushed the tree out of line with the editor.
    signcolumn = "no",
  },
  renderer = {
    -- The cwd is in the statusline; repeating it as a header just costs a row.
    root_folder_label = false,
    -- Off: one guide per nesting level puts a stack of vertical rules down the
    -- sidebar, which is exactly the chrome the rest of the UI removes.
    -- Indentation alone already shows the nesting.
    indent_markers = { enable = false },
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
