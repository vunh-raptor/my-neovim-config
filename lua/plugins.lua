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
  -- Track `main`: it is the only branch that supports Neovim 0.12+. The old
  -- `master` branch caps out at 0.11 and its injection queries throw inside the
  -- 0.12 highlighter ("attempt to call method 'range'"), which kills highlighting
  -- for the whole buffer. `main` needs the tree-sitter CLI (>=0.26.1) on PATH to
  -- build parsers, and explicitly does not support lazy-loading.
  -- Must stay on `main`: lua/treesitter.lua uses the rewrite's API, and the
  -- frozen `master` branch has no `install()` (crashes init on every start).
  { "nvim-treesitter/nvim-treesitter", branch = "main", lazy = false, build = ":TSUpdate" },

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

  -- Colorschemes (load first: high priority + not lazy so colors apply cleanly).
  -- onedark is the default; kanagawa and catppuccin stay installed to switch to.
  { "navarasu/onedark.nvim", lazy = false, priority = 1000 },
  { "rebelot/kanagawa.nvim", lazy = false, priority = 1000 },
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

  -- Worktrees: separate checkout per branch, so you can work on several at once
  {
    "polarmutex/git-worktree.nvim",
    version = "^2",
    dependencies = { "nvim-lua/plenary.nvim" },
  },

  -- Keymap hint popup
  { "folke/which-key.nvim" },

  -- Integrated terminal
  { "akinsho/toggleterm.nvim", version = "*" },
}
