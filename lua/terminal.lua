-- lua/terminal.lua  -- integrated terminal (toggleterm)

require("toggleterm").setup({
  open_mapping = [[<C-\>]],   -- press Ctrl-\ in normal OR terminal mode to toggle
  size = 15,
  direction = "horizontal",
  -- Off on purpose: shading tints the terminal split a different shade of the
  -- background, which is the one thing the rest of the UI avoids (see ui.lua).
  -- The separator line is what tells you where the terminal starts.
  shade_terminals = false,
  close_on_exit = true,
  start_in_insert = true,
  persist_size = true,
  shell = vim.o.shell,
})

-- Buffer-local keys inside any terminal window (both :ter and toggleterm).
vim.api.nvim_create_autocmd("TermOpen", {
  pattern = "term://*",
  callback = function(args)
    local o = { buffer = args.buf, silent = true }
    -- Leave terminal-mode. Single <Esc> is left free for TUIs (htop, fzf, lazygit).
    vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], o)
    -- Jump straight to another window from terminal-mode.
    vim.keymap.set("t", "<C-h>", [[<C-\><C-n><C-w>h]], o)
    vim.keymap.set("t", "<C-j>", [[<C-\><C-n><C-w>j]], o)
    vim.keymap.set("t", "<C-k>", [[<C-\><C-n><C-w>k]], o)
    vim.keymap.set("t", "<C-l>", [[<C-\><C-n><C-w>l]], o)
  end,
})

-- Resize the current window (works on the terminal too, from Normal mode).
vim.keymap.set("n", "<C-Up>",    ":resize +2<CR>",          { silent = true, desc = "Grow window height" })
vim.keymap.set("n", "<C-Down>",  ":resize -2<CR>",          { silent = true, desc = "Shrink window height" })
vim.keymap.set("n", "<C-Left>",  ":vertical resize -2<CR>", { silent = true, desc = "Shrink window width" })
vim.keymap.set("n", "<C-Right>", ":vertical resize +2<CR>", { silent = true, desc = "Grow window width" })
