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

-- Catppuccin styles the blame text as surface1 (#45475a), which is only ~1.8:1
-- contrast on the mocha background (#1e1e2e) -- it renders, but is effectively
-- invisible. Link it to Comment: still clearly faded against normal text, but
-- ~5.8:1. A link rather than a hex so it re-derives itself on a lighter flavour
-- like latte. Colorschemes clear custom highlights, and ui.lua applies catppuccin
-- *after* this file loads, so (re)apply it on every ColorScheme.
local function blame_highlight()
  vim.api.nvim_set_hl(0, "GitSignsCurrentLineBlame", { link = "Comment" })
end

vim.api.nvim_create_autocmd("ColorScheme", {
  desc = "Keep the inline git blame legible",
  callback = blame_highlight,
})
blame_highlight()

-- ── "git view": status/branch dashboard + full-file diff review ──────────────
-- Neogit   = magit-style panel (stage/commit, list & checkout branches, push).
-- Diffview = side-by-side diff of every changed file, plus file/branch history.
-- Telescope git pickers give the fastest fuzzy "list a branch, <CR> to switch".
require("diffview").setup({})
require("neogit").setup({
  -- Route Neogit's pickers/diffs through tools you already have installed.
  integrations = { telescope = true, diffview = true },
})

local tb = require("telescope.builtin")
local function gitmap(lhs, rhs, desc)
  vim.keymap.set("n", lhs, rhs, { desc = desc })
end

-- Dashboard + change review
gitmap("<leader>gg", "<cmd>Neogit<CR>", "Git view (Neogit status)")

-- Every DiffviewOpen/DiffviewFileHistory stacks another tabpage, and the plugin's
-- own DiffviewClose only closes the view you're standing in. Repeated opens
-- therefore pile up near-identical diff tabs, and closing one just drops you into
-- the next -- looking like the close key does nothing. So: reuse the working-tree
-- diff instead of stacking it, and close *all* views on quit.
local function diffview_open_or_focus()
  local lib = require("diffview.lib")
  local DiffView = require("diffview.scene.views.diff.diff_view").DiffView

  for _, view in ipairs(lib.views) do
    if view:instanceof(DiffView) and view.tabpage and vim.api.nvim_tabpage_is_valid(view.tabpage) then
      vim.api.nvim_set_current_tabpage(view.tabpage)
      return
    end
  end

  vim.cmd("DiffviewOpen")
end

local function diffview_close_all()
  local lib = require("diffview.lib")

  -- lib.views is mutated as each view is disposed, so walk a copy.
  for _, view in ipairs(vim.list_slice(lib.views)) do
    pcall(view.close, view)
    lib.dispose_view(view)
  end
end

gitmap("<leader>gd", diffview_open_or_focus, "Diff working tree (all changed files)")
gitmap("<leader>gf", "<cmd>DiffviewFileHistory %<CR>", "History of current file")
gitmap("<leader>gq", diffview_close_all, "Close all diff views")

-- Branches / commits (fuzzy list; <CR> checks out a branch)
gitmap("<leader>gB", tb.git_branches, "Branches (list / checkout)")
gitmap("<leader>gl", tb.git_commits, "Commits (log)")

-- ── Worktrees: work on multiple branches at once in separate checkouts ───────
-- Each worktree is a full checkout of one branch, so switching tasks is just
-- switching directories instead of stashing/checking-out in place.
vim.g.git_worktree = {
  change_directory_command = "cd",   -- update Neovim's cwd on switch
  update_on_change = true,
  update_on_change_command = "e .",
  clearjumps_on_change = true,       -- old worktree's jumplist doesn't leak into the new one
  confirm_telescope_deletions = true,
  autopush = false,
}

require("telescope").load_extension("git_worktree")

local Hooks = require("git-worktree.hooks")
Hooks.register(Hooks.type.SWITCH, function(path)
  tb.find_files({ cwd = path })
end)

-- Always create worktrees as a sibling of the main repo (../<repo>-<branch>),
-- rather than asking for a full path every time. Branch names can contain "/"
-- (e.g. feature/x), which isn't valid in a plain directory segment.
local function worktree_create()
  vim.ui.input({ prompt = "Branch (new or existing): " }, function(branch)
    if not branch or branch == "" then return end
    local repo_root = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
    local parent = vim.fn.fnamemodify(vim.fn.getcwd(), ":h")
    local dir_name = branch:gsub("/", "-")
    local path = parent .. "/" .. repo_root .. "-" .. dir_name
    require("git-worktree").create_worktree(path, branch)
  end)
end

gitmap("<leader>gw", "<cmd>Telescope git_worktree git_worktree<CR>", "Worktrees (list / switch / delete)")
gitmap("<leader>gwc", worktree_create, "Create worktree (new sibling checkout)")
