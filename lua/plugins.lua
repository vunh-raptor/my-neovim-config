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
  -- Pin to the stable `master` branch: the `main` branch is a ground-up rewrite
  -- that drops the classic `require("nvim-treesitter.configs").setup()` API used
  -- in lua/treesitter.lua. Upstream recently made `main` the default branch, so
  -- without this pin lazy.nvim silently pulls the incompatible rewrite.
  { "nvim-treesitter/nvim-treesitter", branch = "master", build = ":TSUpdate" },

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

  -- Colorscheme (load first: high priority + not lazy so colors apply cleanly)
  { "catppuccin/nvim", name = "catppuccin", lazy = false, priority = 1000 },

  -- Statusline
  { "nvim-lualine/lualine.nvim" },

  -- Git change signs in the gutter + inline blame
  { "lewis6991/gitsigns.nvim" },

  -- Side-by-side diff viewer: review every changed file / file & branch history
  { "sindrets/diffview.nvim", dependencies = { "nvim-lua/plenary.nvim" } },

  -- Magit-style git dashboard: status, stage/commit, branch list & checkout
  {
    "NeogitOrg/neogit",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "sindrets/diffview.nvim",         -- powers Neogit's diff view
      "nvim-telescope/telescope.nvim",  -- powers Neogit's pickers
    },
  },

  -- Keymap hint popup
  { "folke/which-key.nvim" },

  -- Integrated terminal
  { "akinsho/toggleterm.nvim", version = "*" },
}
