-- keymaps.lua  -- global (non-LSP) keymaps. LSP maps live in lua/lsp.lua (LspAttach).

local opts = { noremap = true, silent = true }

-- Buffer navigation
vim.keymap.set("n", "<Tab>", ":bnext<CR>", opts)
vim.keymap.set("n", "<S-Tab>", ":bprev<CR>", opts)
vim.keymap.set("n", "<leader>bd", ":bd<CR>", { desc = "Delete buffer" })

-- Telescope: search files & source
local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", function()
  builtin.find_files({ hidden = true, no_ignore = true })
end, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", function()
  builtin.live_grep({ additional_args = function() return { "--hidden" } end })
end, { desc = "Live grep (search in files)" })
vim.keymap.set("n", "<leader>fw", builtin.grep_string, { desc = "Grep word under cursor" })
vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Find buffers" })
vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Help tags" })
vim.keymap.set("n", "<leader>fs", builtin.lsp_document_symbols, { desc = "Document symbols" })
vim.keymap.set("n", "<leader>fd", builtin.diagnostics, { desc = "Diagnostics list" })

-- File explorer tree
vim.keymap.set("n", "<leader>e", ":NvimTreeToggle<CR>", { desc = "Toggle file explorer" })
vim.keymap.set("n", "<leader>o", ":NvimTreeFocus<CR>", { desc = "Focus file explorer" })

-- Terminal open/toggle is handled by toggleterm's open_mapping (<C-\>);
-- terminal-mode escape/nav/resize keys live in lua/terminal.lua.
