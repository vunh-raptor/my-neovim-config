return {
  -- LSP server manager
  { "williamboman/mason.nvim" },
  { "williamboman/mason-lspconfig.nvim" },
  { "neovim/nvim-lspconfig" },

  -- Completion engine + sources
  { "hrsh7th/nvim-cmp" },
  { "hrsh7th/cmp-nvim-lsp" },
  { "L3MON4D3/LuaSnip" },

  -- Treesitter (syntax highlighting / indentation)
  { "nvim-treesitter/nvim-treesitter", build = ":TSUpdate" },

  -- Fuzzy finder: search files & grep source
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
  },

  -- File explorer tree
  {
    "nvim-tree/nvim-tree.lua",
    version = "*",
    dependencies = { "nvim-tree/nvim-web-devicons" },
  },

  -- Statusline
  { "nvim-lualine/lualine.nvim" },

  -- Keymap hint popup
  { "folke/which-key.nvim" },

  -- Integrated terminal
  { "akinsho/toggleterm.nvim", version = "*" },
}
