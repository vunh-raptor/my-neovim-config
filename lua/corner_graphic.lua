-- lua/corner_graphic.lua
-- A small image badge pinned to a corner of the editor. The picture is drawn with
-- half-block glyphs: each terminal cell shows two vertical pixels ("▀", fg = top
-- pixel, bg = bottom pixel), so it reproduces the real colours of a small image.
-- A full-width caption sits below it. Non-focusable float, no image protocol
-- needed -- works in Windows Terminal / WSL (needs termguicolors).
--
-- The `pixels` data is generated from an image (see scratchpad/astronaut2.py):
-- regenerate by pointing that script at a new PNG.
--
-- ============================== CUSTOMIZE ME ==============================
local config = {
  enabled    = true,       -- draw on startup
  corner     = "NE",       -- NE | NW | SE | SW
  row_offset = 0,          -- cells in from the top/bottom edge
  col_offset = 1,          -- cells in from the left/right edge
  border     = "rounded",  -- none | single | double | rounded | solid | shadow
  border_fg  = "#8888b8",  -- border colour
  shadow       = true,     -- soft drop shadow behind the box
  shadow_blend = 65,       -- shadow transparency: 0 = solid black, 100 = invisible
  h_padding  = 0,          -- spaces of horizontal padding inside the box
  winblend   = 0,          -- 0 = opaque, higher = more see-through

  bg        = "AUTO",   -- frame fill; set to the picture's background, "AUTO", or a hex
  text_fg   = "#e5c890",   -- caption colour
  text_bold = true,

  -- Picture: one string per cell-row; each cell is 12 hex chars (top RGB + bottom
  -- RGB), drawn as "▀" with fg = top pixel, bg = bottom pixel. Generated from image.
  pixels = {
    "20e8e8f0------34e8e8f0------00------------00------------00------------00------------00------------20b2b3b8------00------------00------------00------------00------------21e8e8f0------1035353c------00------------00------------00------------00------------00------------00------------00------------00------------204a7fd0------00------------",
    "00------------01e8e8f0------00------------00------------00------------301f212d------30bbbcbf------30bebfc1------00------------00------------00------------00------------2ad2d4d4------2ada251d452e343fda251d------3fda251d------3cda251d62151a3cffdd00------34da251d------30da251d------30541219------306b131a------1b4a7fd0------014a7fd0------",
    "00------------00------------20b7b7b9------3e424245------2c000000c0c0c23c000000b3b3b63400000044465311babbc0bcbdbf24000000d2d2d234cfcfcf------00------------00------------2ad2d4d5------2ada251d442e353fda251d------35da251dffdd002fffdd00da251d3fffdd00------1fffdd00da251d3ada251dffdd003fda251d------1fda251d660512017d0411------00------------",
    "00------------00------------3ed2d2d3------3f000000------3d0000000000001b0000000000003f000000------3d0000002627363e000000d1d1d415000000ebebeb153b3c41------00------------2ad2d4d4------2ada251d442e353fda251d------3fda251d------1effdd00da251d3cda251dffdd002dffdd00da251d3fda251d------3fda251d------3dda251d------00------------00------------",
    "20e8e8f0------00------------2b484950------142c2b3b------00------------00------------00------------00------------282f2e36------1edfdfdf------013e4045------00------------2ad1d4d4------174f2f36------014b0613------0253040f------03da251d------0bda251d------0fda251d------0fda251d------0fda251d------0fda251d------013a020d------00------------",
    "00------------2031424d------3c273643------3db2b9c0aeb1b73dafb3baafb0b63cbfbfc34e4e59014c4d58b3b3b801bdbdc1c6c7cb01c7c9cdcecfd23d4a4b50------10ededed------384d4f55------19e8e8e8ddddde1dededed4c4d5400------------00------------00------------00------------00------------00------------00------------08202131------244b4d58------34b0a0e0------",
    "00------------3ec4cdd2------05c9c9cb273b4f2dd2d1d3d3d2d301d4d2d3d0cfd201d0d2d5cdd2d515faf9f8d5d8db35b5b8bcf9f8f705f6f6f6d1d1d33de4e4e5f5f4f409f3f2f3f1f1f10169829c859eb701fbf9f8c5c5c81031333a------00------------00------------00------------08012459------00------------00------------00------------00------------00------------01b0a0e0------",
    "00------------03c1c2c5------033b3f50------03bdbdc1------03c0bec1------03bcbfc3------03d4d3d5------03424753------03d3d6dc------01363843------03232530------0121232e------02c3c3c5------0122242f------00------------00------------00------------00------------00------------00------------014a7fd0------0f91740f------00------------00------------",
  },

  -- Smooth (real font) caption lines below the picture: { text, colour }.
  text = {
    { "welcome back", "#e8e8f0" },
    { "James ST", "#f2c14e" },
  },
}
-- =========================================================================

local M = {}
local ns = vim.api.nvim_create_namespace("corner_graphic")
local state = { win = nil, buf = nil, shadow = nil, sbuf = nil }

local function hex_or_nil(c)
  return (c and c ~= "NONE") and c or nil
end

-- Editor background as "#rrggbb" (or "NONE"), for bg = "AUTO".
local function editor_bg()
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = "Normal" })
  if ok and hl and hl.bg then return string.format("#%06x", hl.bg) end
  return "NONE"
end

-- One highlight group per (fg,bg) pair; cache cleared each show().
local hl_cache, hl_seq = {}, 0
local function hl_for(fg, bg)
  local key = (fg or "-") .. "|" .. (bg or "-")
  if hl_cache[key] then return hl_cache[key] end
  hl_seq = hl_seq + 1
  local name = "CornerGfx" .. hl_seq
  local spec = {}
  if fg and fg ~= "NONE" then spec.fg = fg end
  if bg and bg ~= "NONE" then spec.bg = bg end
  vim.api.nvim_set_hl(0, name, spec)
  hl_cache[key] = name
  return name
end

-- Sextant glyph (2x3 sub-pixels) from a 6-bit fg-pattern
-- (bit0=TL, bit1=TR, bit2=ML, bit3=MR, bit4=BL, bit5=BR). The dedicated block
-- (U+1FB00..) skips the four patterns that already exist as block elements.
local function sextant(p)
  if p == 0 then return " " end
  if p == 63 then return "█" end   -- full
  if p == 21 then return "▌" end   -- left column
  if p == 42 then return "▐" end   -- right column
  local rank = p - 1
  if p > 21 then rank = rank - 1 end
  if p > 42 then rank = rank - 1 end
  return vim.fn.nr2char(0x1FB00 + rank)
end

function M.hide()
  if state.shadow and vim.api.nvim_win_is_valid(state.shadow) then
    vim.api.nvim_win_close(state.shadow, true)
  end
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    vim.api.nvim_win_close(state.win, true)
  end
  if state.sbuf and vim.api.nvim_buf_is_valid(state.sbuf) then
    vim.api.nvim_buf_delete(state.sbuf, { force = true })
  end
  if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
    vim.api.nvim_buf_delete(state.buf, { force = true })
  end
  state.win, state.buf, state.shadow, state.sbuf = nil, nil, nil, nil
end

function M.show()
  M.hide()
  hl_cache, hl_seq = {}, 0

  local box_bg = (config.bg == "AUTO") and editor_bg() or config.bg
  local box_hex = hex_or_nil(box_bg)
  vim.api.nvim_set_hl(0, "CornerGfxFrame", { bg = box_hex })
  vim.api.nvim_set_hl(0, "CornerGfxText", { fg = hex_or_nil(config.text_fg), bg = box_hex, bold = config.text_bold })
  vim.api.nvim_set_hl(0, "CornerGfxBorder", { fg = hex_or_nil(config.border_fg), bg = box_hex })

  local img_w = (config.pixels[1] and #config.pixels[1] / 14) or 0
  local text_w = 0
  for _, t in ipairs(config.text or {}) do
    text_w = math.max(text_w, vim.fn.strdisplaywidth(t[1]))
  end
  local inner = math.max(img_w, text_w)
  if inner == 0 then return end
  local width = inner + 2 * config.h_padding

  local lines, marks, li = {}, {}, 0

  -- Picture rows: each cell is a 2x3 sextant block, encoded as 14 chars = 2 hex
  -- fg-pattern (which of TL/TR/ML/MR/BL/BR are fg) + fg (6 hex or "------") + bg. A
  -- "------" colour is transparent -> that part shows the frame/editor background.
  for _, rowstr in ipairs(config.pixels) do
    li = li + 1
    local left = math.floor((width - img_w) / 2) -- centre the picture
    local s, byte = string.rep(" ", left), left
    for c = 0, img_w - 1 do
      local seg = rowstr:sub(c * 14 + 1, c * 14 + 14)
      local pat = tonumber(seg:sub(1, 2), 16)
      if pat == 0 then
        s = s .. " "
        byte = byte + 1
      else
        local ft, bt = seg:sub(3, 8), seg:sub(9, 14)
        local fg = ft ~= "------" and ("#" .. ft) or nil
        local bg = bt ~= "------" and ("#" .. bt) or nil
        local ch = sextant(pat)
        s = s .. ch
        marks[#marks + 1] = { row = li - 1, col = byte, end_col = byte + #ch, hl = hl_for(fg, bg) }
        byte = byte + #ch
      end
    end
    lines[li] = s .. string.rep(" ", width - left - img_w)
  end

  -- Caption rows: each entry is { text, colour }, centred and rendered as real
  -- (smooth) terminal text below the picture.
  for _, t in ipairs(config.text or {}) do
    li = li + 1
    local str = t[1]
    local hl = hl_for(hex_or_nil(t[2] or config.text_fg), box_hex)
    local disp = vim.fn.strdisplaywidth(str)
    local left = math.floor((width - disp) / 2) -- centre the caption
    lines[li] = string.rep(" ", left) .. str .. string.rep(" ", width - left - disp)
    local byte = left
    for _, ch in ipairs(vim.fn.split(str, "\\zs")) do
      if ch ~= " " and ch ~= "　" then
        marks[#marks + 1] = { row = li - 1, col = byte, end_col = byte + #ch, hl = hl }
      end
      byte = byte + #ch
    end
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m.row, m.col, { end_col = m.end_col, hl_group = m.hl })
  end
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"

  -- Anchor from the top-left, computing the corner ourselves (border included).
  local height = #lines
  local bsz = (config.border == "none" or config.border == nil) and 0 or 1
  local total_w, total_h = width + 2 * bsz, height + 2 * bsz
  local vert, horiz = config.corner:sub(1, 1), config.corner:sub(2, 2)
  local row = (vert == "N") and config.row_offset
    or (vim.o.lines - vim.o.cmdheight - total_h - config.row_offset)
  local col = (horiz == "W") and config.col_offset
    or (vim.o.columns - total_w - config.col_offset)

  -- Soft drop shadow behind the box (offset to the bottom-right).
  if config.shadow then
    local sbuf = vim.api.nvim_create_buf(false, true)
    local blank = {}
    for _ = 1, total_h do blank[#blank + 1] = string.rep(" ", total_w) end
    vim.api.nvim_buf_set_lines(sbuf, 0, -1, false, blank)
    vim.bo[sbuf].bufhidden = "wipe"
    vim.api.nvim_set_hl(0, "CornerGfxShadow", { bg = "#000000" })
    local swin = vim.api.nvim_open_win(sbuf, false, {
      relative = "editor", anchor = "NW",
      row = math.max(0, row + 1), col = math.max(0, col + 1),
      width = total_w, height = total_h,
      focusable = false, style = "minimal", noautocmd = true, zindex = 9,
    })
    vim.wo[swin].winhighlight = "Normal:CornerGfxShadow,NormalFloat:CornerGfxShadow,EndOfBuffer:CornerGfxShadow"
    vim.wo[swin].winblend = config.shadow_blend
    state.shadow, state.sbuf = swin, sbuf
  end

  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor", anchor = "NW",
    row = math.max(0, row), col = math.max(0, col),
    width = width, height = height,
    focusable = false, style = "minimal", border = config.border,
    noautocmd = true, zindex = 10,
  })
  vim.wo[win].winhighlight =
    "Normal:CornerGfxFrame,NormalFloat:CornerGfxFrame,FloatBorder:CornerGfxBorder,EndOfBuffer:CornerGfxFrame"
  vim.wo[win].winblend = config.winblend

  state.win, state.buf = win, buf
end

function M.toggle()
  if state.win and vim.api.nvim_win_is_valid(state.win) then M.hide() else M.show() end
end

local group = vim.api.nvim_create_augroup("CornerGraphic", { clear = true })
vim.api.nvim_create_autocmd({ "VimResized", "ColorScheme" }, {
  group = group,
  callback = function()
    if state.win and vim.api.nvim_win_is_valid(state.win) then M.show() end
  end,
})

vim.api.nvim_create_user_command("CornerGraphicToggle", M.toggle, { desc = "Toggle corner badge" })
vim.keymap.set("n", "<leader>tg", M.toggle, { desc = "Toggle corner graphic" })

if config.enabled then
  if vim.v.vim_did_enter == 1 then
    M.show()
  else
    vim.api.nvim_create_autocmd("VimEnter", { group = group, once = true, callback = function() M.show() end })
  end
end

return M
