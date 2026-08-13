-- lua/completion.lua  -- autocomplete popup (nvim-cmp) fed by the LSP

local cmp = require("cmp")
local luasnip = require("luasnip")

cmp.setup({
  -- cmp draws its own floats and defaults to borderless, so it has to be told
  -- the editor's border explicitly -- 'winborder' (lua/options.lua) never
  -- reaches it. Without this the completion popup is the one section on screen
  -- with no frame.
  window = {
    completion = cmp.config.window.bordered({ border = vim.o.winborder }),
    documentation = cmp.config.window.bordered({ border = vim.o.winborder }),
  },
  snippet = {
    expand = function(args)
      luasnip.lsp_expand(args.body)
    end,
  },
  mapping = cmp.mapping.preset.insert({
    ["<C-b>"] = cmp.mapping.scroll_docs(-4),
    ["<C-f>"] = cmp.mapping.scroll_docs(4),
    ["<C-Space>"] = cmp.mapping.complete(),
    ["<C-e>"] = cmp.mapping.abort(),
    ["<CR>"] = cmp.mapping.confirm({ select = true }),
    ["<Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_next_item()
      elseif luasnip.expand_or_jumpable() then
        luasnip.expand_or_jump()
      else
        fallback()
      end
    end, { "i", "s" }),
    ["<S-Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item()
      elseif luasnip.jumpable(-1) then
        luasnip.jump(-1)
      else
        fallback()
      end
    end, { "i", "s" }),
  }),
  sources = cmp.config.sources({
    { name = "nvim_lsp" },
    { name = "luasnip" },
  }),
})
