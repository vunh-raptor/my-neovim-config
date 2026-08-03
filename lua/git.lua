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

-- Themes routinely style the blame text far too dim to read -- catppuccin mocha,
-- for one, uses surface1 (#45475a) on a #1e1e2e background, only ~1.8:1: it
-- renders, but is effectively invisible. Link it to Comment: still clearly faded
-- against normal text, but legible. A link rather than a hex so it re-derives
-- itself on whichever colorscheme is active, light or dark. Colorschemes clear
-- custom highlights, and ui.lua sets one *after* this file loads, so (re)apply
-- it on every ColorScheme.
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

-- ── merge conflicts ───────────────────────────────────────────────
-- Diffview's merge tool is the workflow. <leader>gm during a merge or rebase
-- opens the conflicted files with OURS | RESULT | THEIRS side by side. The
-- middle pane is the real file: edit it by hand, or pick a side with the keys
-- below, then :w. Nothing is ambiguous about which hunk you are acting on,
-- which is the whole reason this beats resolving markers in a plain buffer.
--
--   ]x / [x       next / previous conflict
--   <leader>co    take OURS           <leader>cO   ... for the whole file
--   <leader>ct    take THEIRS         <leader>cT
--   <leader>cb    take BASE           <leader>cB
--   <leader>ca    take both sides     <leader>cA
--   dx            drop the region     dX
--   <leader>gg    Neogit: stage the results and commit the merge
--
-- Those are Diffview's own defaults, set up by its merge_tool layout -- no
-- extra mapping needed here. It also blanks diagnostics in the merge panes on
-- its own, so the LSP does not paper the screen with errors about markers.

local MARKER = "^<<<<<<<"

---@return string[]  paths (repo-relative) git currently reports as unmerged
local function conflicted_files()
  local out = vim.fn.systemlist({ "git", "diff", "--name-only", "--diff-filter=U" })
  if vim.v.shell_error ~= 0 then return {} end
  return out
end

-- Entry point. Diffview shows the merge tool automatically when a merge is in
-- progress, so this is mostly about answering "is there anything to resolve?"
-- rather than opening an empty diff and leaving you to guess.
gitmap("<leader>gm", function()
  local files = conflicted_files()
  if #files == 0 then
    vim.notify("No conflicts -- nothing to merge", vim.log.levels.INFO)
    return
  end
  vim.notify(("%d conflicted file%s"):format(#files, #files == 1 and "" or "s"))
  diffview_open_or_focus()
end, "Resolve merge conflicts (3-way merge tool)")

-- Jump straight to a file when you would rather edit markers by hand than sit
-- in the merge tool -- one quickfix entry per conflict, not per file.
gitmap("<leader>gx", function()
  local items = {}
  for _, path in ipairs(conflicted_files()) do
    local lnum = 0
    for _, line in ipairs(vim.fn.readfile(path)) do
      lnum = lnum + 1
      if line:match(MARKER) then
        items[#items + 1] = { filename = path, lnum = lnum, text = line }
      end
    end
  end
  if #items == 0 then
    vim.notify("No conflict markers found", vim.log.levels.INFO)
    return
  end
  vim.fn.setqflist(items, "r")
  vim.cmd("copen")
end, "List every conflict (quickfix)")

-- ]x / [x work in the merge tool via Diffview's own maps; these cover a plain
-- buffer you opened directly. Plain search, so they either move the cursor or
-- say there is nothing to move to -- never a silent no-op.
local function jump_conflict(flags, msg)
  return function()
    if vim.fn.search(MARKER, flags) == 0 then
      vim.notify(msg, vim.log.levels.INFO)
    end
  end
end

vim.keymap.set("n", "]x", jump_conflict("W", "No conflict below"), { desc = "Next conflict" })
vim.keymap.set("n", "[x", jump_conflict("bW", "No conflict above"), { desc = "Prev conflict" })

-- Make the markers impossible to miss in a normal buffer. Extmarks rather than
-- :syntax match because treesitter highlighting would otherwise win and render
-- the markers as ordinary syntax errors. Recomputed on read/write only -- the
-- set of markers cannot change without one of those happening.
local marker_ns = vim.api.nvim_create_namespace("conflict_markers")

local function highlight_markers(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then return end
  vim.api.nvim_buf_clear_namespace(buf, marker_ns, 0, -1)
  for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    if line:match("^<<<<<<<") or line:match("^|||||||")
        or line:match("^=======") or line:match("^>>>>>>>") then
      vim.api.nvim_buf_set_extmark(buf, marker_ns, i - 1, 0, {
        line_hl_group = "ConflictMarker",
        priority = 200, -- above treesitter (100)
      })
    end
  end
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  desc = "Highlight conflict marker lines",
  callback = function(args) highlight_markers(args.buf) end,
})

-- Same reasoning as the blame highlight above: a link so it re-derives on any
-- colorscheme, reapplied because colorschemes clear custom highlights.
local function marker_highlight()
  vim.api.nvim_set_hl(0, "ConflictMarker", { link = "DiffText" })
end

vim.api.nvim_create_autocmd("ColorScheme", {
  desc = "Keep conflict markers visible across colorscheme changes",
  callback = marker_highlight,
})
marker_highlight()

-- Last line of defence: markers are what actually break the build, so say so at
-- the moment they would hit disk, whichever tool (or hand edit) left them.
vim.api.nvim_create_autocmd("BufWritePre", {
  desc = "Warn when saving a file that still has conflict markers",
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then return end
    local n = 0
    for _, l in ipairs(vim.api.nvim_buf_get_lines(args.buf, 0, -1, false)) do
      if l:match(MARKER) then n = n + 1 end
    end
    if n > 0 then
      vim.notify(
        ("Saving with %d unresolved conflict%s -- ]x to jump to them"):format(n, n == 1 and "" or "s"),
        vim.log.levels.WARN
      )
    end
  end,
})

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
