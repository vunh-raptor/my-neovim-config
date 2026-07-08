-- lua/git.lua  -- git change signs in the gutter + inline blame (gitsigns)

require("gitsigns").setup({
  signcolumn = true,          -- +/~/_ marks show added/changed/removed lines
  current_line_blame = true,  -- faded "who/when last touched this line" at EOL
  current_line_blame_opts = {
    delay = 300,
    virt_text_pos = "eol",
  },
  on_attach = function(buf)
    local gs = require("gitsigns")
    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc })
    end

    -- Jump between changed hunks (fall back to Vim's diff-mode ]c/[c in a diff).
    map("]c", function()
      if vim.wo.diff then vim.cmd.normal({ "]c", bang = true }) else gs.nav_hunk("next") end
    end, "Next git hunk")
    map("[c", function()
      if vim.wo.diff then vim.cmd.normal({ "[c", bang = true }) else gs.nav_hunk("prev") end
    end, "Prev git hunk")

    -- Inspect / act on the hunk under the cursor.
    map("<leader>gp", gs.preview_hunk, "Preview hunk")
    map("<leader>gb", function() gs.blame_line({ full = true }) end, "Blame line")
    map("<leader>gs", gs.stage_hunk, "Stage hunk")
    map("<leader>gr", gs.reset_hunk, "Reset hunk")
  end,
})
