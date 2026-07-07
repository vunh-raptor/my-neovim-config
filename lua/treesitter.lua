require("nvim-treesitter.configs").setup({
  ensure_installed = {
    "lua",
    "javascript",
    "typescript",
    "tsx",      -- covers JSX too
    "json",
    "html",
    "css",
    "yaml",     -- correct name instead of yml
    "python"
  },
  highlight = { enable = true },
  indent = { enable = true },
})
