-- keymaps.lua  -- global (non-LSP) keymaps. LSP maps live in lua/lsp.lua (LspAttach).

local opts = { noremap = true, silent = true }

-- Buffer navigation. Kept off <Tab>: in most terminals <Tab> and <C-i> are the
-- same keycode, so mapping <Tab> would clobber <C-i> (jumplist forward). ]b/[b
-- are unused by default, so nothing is lost.
vim.keymap.set("n", "]b", ":bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "[b", ":bprev<CR>", { desc = "Prev buffer" })
vim.keymap.set("n", "<leader>bd", ":bd<CR>", { desc = "Delete buffer" })

-- Telescope: search files & source
local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", function()
  -- hidden=true still shows dotfiles; dropping no_ignore makes telescope honor
  -- .gitignore, so node_modules/ and other ignored paths stay out of results.
  builtin.find_files({ hidden = true })
end, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", function()
  -- --hidden makes rg descend into dotdirs, .git/ included, so exclude it back
  -- out; the **/ prefix also covers submodule and nested-repo .git dirs.
  builtin.live_grep({
    additional_args = function() return { "--hidden", "--glob=!**/.git/*" } end,
  })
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

-- Copy the current file's path to the system clipboard. clipboard=unnamedplus
-- (see options.lua) makes the + register the OS clipboard, so setreg("+", ...)
-- lands straight in your paste buffer for chats/PRs/etc.
local function copy_path(modifier, label)
  return function()
    local path = vim.fn.expand("%" .. modifier)
    if path == "" then
      vim.notify("No file in this buffer", vim.log.levels.WARN)
      return
    end
    vim.fn.setreg("+", path)
    vim.notify("Copied " .. label .. ": " .. path)
  end
end

vim.keymap.set("n", "<leader>yp", copy_path(":p", "absolute path"), { desc = "Yank absolute file path" })
vim.keymap.set("n", "<leader>yr", copy_path("", "relative path"), { desc = "Yank relative file path" })
vim.keymap.set("n", "<leader>yn", copy_path(":t", "file name"), { desc = "Yank file name" })
vim.keymap.set("n", "<leader>yd", copy_path(":p:h", "directory"), { desc = "Yank file directory" })
