-- lua/lsp.lua  -- Code intelligence (LSP) setup for Neovim 0.11+

-- 1. Package manager for language servers (:Mason to open the UI)
require("mason").setup()

-- 2. Completion capabilities so servers know nvim-cmp is available
local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok_cmp then
  capabilities = cmp_lsp.default_capabilities(capabilities)
end

-- Apply the shared capabilities to every server that gets enabled.
vim.lsp.config("*", { capabilities = capabilities })

-- Server-specific tweaks
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" }, -- Neovim embeds LuaJIT, not PUC Lua 5.4
      diagnostics = { globals = { "vim" } }, -- stop "undefined global vim" warnings
      -- `globals` above only says *that* `vim` exists, not what's in it, so the
      -- Neovim API resolves to nothing: no completion and no go-to-definition on
      -- vim.api.*. Putting the runtime on the library path indexes the real meta.
      workspace = {
        library = {
          vim.env.VIMRUNTIME .. "/lua",
          "${3rd}/luv/library", -- vim.uv / vim.loop
        },
        checkThirdParty = false, -- don't prompt about the luv definitions
      },
    },
  },
})

-- 3. Auto-install the servers we want and enable them.
--    mason-lspconfig (v2) enables installed servers via vim.lsp.enable() for us.
require("mason-lspconfig").setup({
  ensure_installed = {
    "lua_ls",   -- Lua
    "ts_ls",    -- JavaScript / TypeScript
    "pyright",  -- Python
    "html",     -- HTML
    "cssls",    -- CSS
    "jsonls",   -- JSON
  },
})

-- 4. Buffer-local keymaps, attached only once a language server connects.
vim.api.nvim_create_autocmd("LspAttach", {
  desc = "LSP keymaps",
  callback = function(args)
    local map = function(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = args.buf, desc = desc })
    end
    -- Browse definitions/references/implementations in a Telescope picker with a
    -- preview, so you stay in your buffer and only jump when you pick an entry.
    local tb = require("telescope.builtin")
    map("gd", tb.lsp_definitions, "Go to definition")
    map("gD", vim.lsp.buf.declaration, "Go to declaration")
    map("gr", tb.lsp_references, "References")
    map("gi", tb.lsp_implementations, "Go to implementation")
    map("K", vim.lsp.buf.hover, "Hover documentation")
    map("<leader>rn", vim.lsp.buf.rename, "Rename symbol")
    map("<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("<leader>ld", vim.diagnostic.open_float, "Line diagnostics")
    map("<leader>lf", function() vim.lsp.buf.format({ async = true }) end, "Format buffer")
    map("[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Prev diagnostic")
    map("]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
  end,
})

-- 5. Diagnostics appearance
vim.diagnostic.config({
  -- One glyph for every severity: the colour already says which is which, and a
  -- single mark keeps the sign column a straight line instead of a ragged mix of
  -- E/W/I/H letters sitting next to the git signs.
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "●",
      [vim.diagnostic.severity.WARN]  = "●",
      [vim.diagnostic.severity.INFO]  = "●",
      [vim.diagnostic.severity.HINT]  = "●",
    },
  },
  virtual_text = { prefix = "●", spacing = 2 },
  underline = true,
  update_in_insert = false,
  severity_sort = true,
})
