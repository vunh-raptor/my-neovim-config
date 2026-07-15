-- lua/treesitter.lua  -- syntax highlighting / indentation via tree-sitter
--
-- nvim-treesitter `main` is a ground-up rewrite: there is no `configs.setup()`
-- and no `ensure_installed` / `highlight` / `indent` tables any more. The plugin
-- now only installs parsers + queries; the features come from Neovim itself:
--   highlight -> vim.treesitter.start()                   (built in)
--   indent    -> require("nvim-treesitter").indentexpr()  (still experimental)
--   injection -> automatic, no setup needed
-- See :h treesitter-highlight.

-- Parser names (not filetypes) -- `tsx` covers .tsx, `javascript` covers .jsx.
local parsers = {
  "lua",
  "javascript",
  "typescript",
  "tsx",
  "json",
  "html",
  "css",
  "yaml",
  "python",
}

-- Filetypes to turn tree-sitter on for. These deliberately differ from the
-- parser names above: Neovim already maps typescriptreact -> tsx and
-- javascriptreact -> javascript, so vim.treesitter.start() resolves them.
local filetypes = {
  "lua",
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
  "json",
  "html",
  "css",
  "yaml",
  "python",
}

-- Async, and a no-op once the parsers are present, so this is safe to run on
-- every startup. Parsers land in stdpath("data").."/site", not the plugin dir.
require("nvim-treesitter").install(parsers)

vim.api.nvim_create_autocmd("FileType", {
  desc = "Enable tree-sitter highlighting + indentation",
  pattern = filetypes,
  callback = function(args)
    -- A parser can be absent on first launch (install() is still running) or
    -- fail to build; an uncaught error here would break opening the file at all.
    if not pcall(vim.treesitter.start, args.buf) then
      return
    end
    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end,
})
