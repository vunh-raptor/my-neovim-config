-- lua/corner_graphic.lua
-- A small image badge pinned to a corner of the editor. The picture is drawn with
-- Block Element glyphs (U+2580..U+259F): the sub-pixel bitmap is tiled into 2x2
-- quadrants, fg = lit sub-pixels, bg = the rest, reproducing a small image's
-- colours. These glyphs exist in every monospace font, so it survives fonts that
-- lack the 2x3 sextant glyphs (Fantasque Sans Mono, JetBrainsMono, ...) while
-- still drawing the picture's full vertical resolution (two rows per source row).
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
  row_offset = 1,          -- cells in from the top/bottom edge
  col_offset = 1,          -- cells in from the left/right edge
  -- Frameless: the badge is decoration, not a panel, so it gets no edge. Set it
  -- to vim.o.winborder to frame it like the config's floats, or to any literal
  -- style; border_fg = "AUTO" then follows the UI's line colour.
  border     = "none",     -- none | single | double | rounded | solid | shadow
  border_fg  = "AUTO",     -- border colour; "AUTO" = the UI's line colour
  shadow       = false,    -- soft drop shadow behind the box
  shadow_blend = 65,       -- shadow transparency: 0 = solid black, 100 = invisible
  scale        = 0.75,     -- picture size vs. the stored pixels (1 = as authored)
  h_padding  = 0,          -- spaces of horizontal padding inside the box
  winblend   = 0,          -- 0 = opaque, higher = more see-through

  bg        = "AUTO",   -- frame fill; set to the picture's background, "AUTO", or a hex
  text_fg   = "#e5c890",   -- caption colour
  text_bold = true,

  -- Picture: one string per cell-row; each cell is 14 hex chars (2 pattern + fg
  -- RGB + bg RGB) holding 2x3 sub-pixels. Generated from image.
  -- 32x6 cells (64x18 sub-pixels) renders as 32 cols x 9 rows; with ~1:2 cells
  -- that is 32:18 on screen = 16:9. Both cols and rows must stay whole, so 16:9
  -- only lands exactly at multiples of 32 cols / 9 rendered rows.
  pixels = {
    "08e8e8f0------2ce8e8f0------04e8e8f0------00------------00------------00------------00------------00------------00------------00------------04b2b3b8------00------------00------------00------------00------------00------------29e8e8f0------2bda251d------3fda251d------3fda251d------3fda251d------3cda251d------3cda251d------30da251d------30da251d------00------------00------------00------------00------------00------------00------------00------------",
    "00------------00------------00------------30e8e8f0------3c000000------07e8e8f000000003e8e8f000000003e8e8f000000003e8e8f000000003e8e8f00000003de8e8f0------34000000------10e8e8f0------00------------00------------00------------2ad2d4d5------2ada251d------3fda251d------3fda251d------3fda251d------3fda251d------3fda251d------1fda251dffdd003fda251d------3fda251d------3fda251d------3fda251d------3fda251d------3fda251d------3fda251d------3fda251d------",
    "00------------00------------2ae8e8f0------01e8e8f00000003f000000------3f000000------3f000000------3f000000------3f000000------3f000000------3f000000------3f000000------2be8e8f00000003dcfcfcf------00------------00------------2ad2d4d5------2ada251d------3fda251d------3fda251d------3fda251d------0fda251dffdd000fda251dffdd003effdd00da251d3cffdd00da251d0fda251dffdd002fda251dffdd003fda251d------3fda251d------3fda251d------3fda251d------17da251d------",
    "08e8e8f0------04e8e8f0------02484950------0b484950------342c2b3b------30aeb1b7------30afb0b6------304e4e59------30b3b3b8------30b3b3b8------30c6c7cb------382f2e36------16dfdfdf------03dfdfdf------00------------00------------3ae8e8e8------2ada251d------3fda251d------3fda251d------3fda251d------3dda251dffdd003bffdd00da251d1fffdd00da251d2fffdd00da251d13ffdd00da251d3fda251d------3fda251d------3fda251d------3fda251d------3fda251d------00------------",
    "00------------20c4cdd2------3e273643------2b273643c9c9cb03b2b9c0d2d1d303b2b9c0d2d1d303bfbfc3d0d2d503bfbfc3cdd2d53cd5d8dbb3b3b814d5d8dbb5b8bc03cecfd2f9f8f72bcecfd2f6f6f6034a4b50e4e4e53df3f2f3------3cf3f2f3------3e4d4f55------38c5c5c8e8e8e82ada251d------3fda251d------3fda251d------3fda251d------3dda251dffdd003eda251dffdd003fda251d------3fda251d------3cda251dffdd003fda251d------3fda251d------3fda251d------3fda251d------3fda251d------14da251d------",
    "00------------0ac1c2c5------0f273b4f------0f273b4f------0fd3d2d3------0fd0cfd2------0fd0cfd2------0fbcbfc3------0fd5d8db------0fd5d8db------0fd3d6dc------0fd1d1d3------07e4e4e5------0be4e4e5------0f21232e------0721232e------0bc5c5c8------00------------00------------00------------00------------00------------02da251d------03da251d------0bda251d------0fda251d------3fda251d------0fda251d------0fda251d------0fda251d------0fda251d------05da251d------",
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

-- The UI's line colour as "#rrggbb", for border_fg = "AUTO". Read off
-- FloatBorder, which lua/ui.lua points at that colour for every framed section.
local function editor_line()
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = "FloatBorder", link = false })
  if ok and hl and hl.fg then return string.format("#%06x", hl.fg) end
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

-- The picture is authored at 2x3 sub-pixels per cell, but the sextant glyphs
-- (U+1FB00..) that pack 2x3 into one cell are missing from many Nerd Fonts
-- (Fantasque Sans Mono, JetBrainsMono, ...) and render as tofu. So we rebuild
-- the whole sub-pixel bitmap and re-tile it into 2x2 quadrants drawn with Block
-- Elements (U+2580..U+259F) -- present in every monospace font and tiled
-- natively by Windows Terminal. Two output rows per source row keeps the FULL
-- vertical resolution (no down-sampling).
local QUAD = {  -- index = TL + TR*2 + BL*4 + BR*8   (which sub-pixels are fg)
  [0] = " ", "▘", "▝", "▀", "▖", "▌", "▞", "▛", "▗", "▚", "▐", "▜", "▄", "▙", "▟", "█",
}
local BIT = { 1, 2, 4, 8 }

-- Squared RGB distance between "#rrggbb" strings; a nil (transparent) sub-pixel
-- never matches a real colour.
local function color_dist(a, b)
  if a == b then return 0 end
  if not a or not b then return math.huge end
  local ar, ag, ab = tonumber(a:sub(2, 3), 16), tonumber(a:sub(4, 5), 16), tonumber(a:sub(6, 7), 16)
  local br, bg, bb = tonumber(b:sub(2, 3), 16), tonumber(b:sub(4, 5), 16), tonumber(b:sub(6, 7), 16)
  return (ar - br) ^ 2 + (ag - bg) ^ 2 + (ab - bb) ^ 2
end

-- Reduce 4 sub-pixel colours (strings, or nil = transparent) to the fg + bg +
-- fg-mask a single quadrant glyph can draw: lit (mask) sub-pixels show fg, the
-- rest bg. Transparent is kept as the (unlit) background so real colours stay.
local function quantize4(sp)
  local order, count = {}, {}
  for i = 1, 4 do
    local k = sp[i] or false             -- false stands in for transparent
    if count[k] == nil then order[#order + 1] = k; count[k] = 0 end
    count[k] = count[k] + 1
  end
  table.sort(order, function(a, b) return count[a] > count[b] end)
  local c1, c2 = order[1], order[2]      -- the two most common values
  local function real(x) return x ~= false and x or nil end
  local fg, bg
  if c1 == false then fg, bg = real(c2), nil
  elseif c2 == nil or c2 == false then fg, bg = real(c1), nil
  else fg, bg = real(c1), real(c2) end
  local mask = 0
  for i = 1, 4 do
    local v = sp[i]
    local lit
    if bg == nil then lit = v ~= nil     -- colour = lit, transparent = unlit
    else lit = color_dist(v, fg) <= color_dist(v, bg) end
    if lit then mask = mask + BIT[i] end
  end
  return fg, bg, mask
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
  local border_fg = (config.border_fg == "AUTO") and editor_line() or config.border_fg
  vim.api.nvim_set_hl(0, "CornerGfxBorder", { fg = hex_or_nil(border_fg), bg = box_hex })

  local img_w = (config.pixels[1] and #config.pixels[1] / 14) or 0

  -- The picture is stored at a fixed sub-pixel resolution, so resizing happens
  -- here: out_w/out_h are the sub-pixel dimensions actually drawn, and render_w
  -- the cell columns they pack into (2 sub-pixels per cell). scale = 1 draws it
  -- at the authored size.
  local scale = config.scale or 1
  local sub_h = #config.pixels * 3
  local out_w = math.max(1, math.floor(img_w * 2 * scale + 0.5))
  local out_h = math.max(1, math.floor(sub_h * scale + 0.5))
  local render_w = math.ceil(out_w / 2)

  local text_w = 0
  for _, t in ipairs(config.text or {}) do
    text_w = math.max(text_w, vim.fn.strdisplaywidth(t[1]))
  end
  local inner = math.max(render_w, text_w)
  if inner == 0 then return end
  local width = inner + 2 * config.h_padding

  local lines, marks, li = {}, {}, 0

  -- Decode the cells once. Each cell is 14 chars: 2 hex fg-pattern (which of the
  -- 2x3 sub-pixels TL/TR/ML/MR/BL/BR are fg) + fg (6 hex or "------") + bg. A
  -- "------" colour is transparent -> shows the frame/editor background.
  local cells = {}
  for cr, rowstr in ipairs(config.pixels) do
    cells[cr] = {}
    for cc = 0, img_w - 1 do
      local seg = rowstr:sub(cc * 14 + 1, cc * 14 + 14)
      local ft, bt = seg:sub(3, 8), seg:sub(9, 14)
      cells[cr][cc + 1] = {
        pat = tonumber(seg:sub(1, 2), 16) or 0,
        fg = ft ~= "------" and ("#" .. ft) or nil,
        bg = bt ~= "------" and ("#" .. bt) or nil,
      }
    end
  end

  -- Colour of one sub-pixel (0-based row/col in the full bitmap) or nil.
  local function subpixel(subrow, subcol)
    local cell = cells[math.floor(subrow / 3) + 1]
    cell = cell and cell[math.floor(subcol / 2) + 1]
    if not cell then return nil end
    local bitpos = (subrow % 3) * 2 + (subcol % 2)     -- 0=TL .. 5=BR
    local lit = math.floor(cell.pat / (2 ^ bitpos)) % 2 == 1
    return lit and cell.fg or cell.bg
  end

  -- One output sub-pixel = the most common colour of the source block it covers
  -- (a 1x1 block, i.e. subpixel() itself, when scale = 1).
  local function sample(subrow, subcol)
    if scale == 1 then return subpixel(subrow, subcol) end
    local r0, c0 = math.floor(subrow / scale), math.floor(subcol / scale)
    local r1 = math.max(r0, math.floor((subrow + 1) / scale) - 1)
    local c1 = math.max(c0, math.floor((subcol + 1) / scale) - 1)
    local order, count = {}, {}
    for r = r0, r1 do
      for c = c0, c1 do
        local k = subpixel(r, c) or false        -- false stands in for transparent
        if count[k] == nil then order[#order + 1] = k; count[k] = 0 end
        count[k] = count[k] + 1
      end
    end
    table.sort(order, function(a, b) return count[a] > count[b] end)
    local top = order[1]
    return top ~= false and top or nil
  end

  -- Picture rows: walk the bitmap 2x2 at a time -> two output rows per source
  -- row, so every sub-pixel row is drawn (full vertical resolution).
  local left = math.floor((width - render_w) / 2) -- centre the picture
  for orow = 0, math.ceil(out_h / 2) - 1 do
    li = li + 1
    local s, byte = string.rep(" ", left), left
    for ocol = 0, render_w - 1 do
      local sr, sc = orow * 2, ocol * 2
      local fg, bg, mask = quantize4({
        sample(sr, sc), sample(sr, sc + 1),
        sample(sr + 1, sc), sample(sr + 1, sc + 1),
      })
      if mask == 0 then
        s = s .. " "
        byte = byte + 1
      else
        local ch = QUAD[mask]
        s = s .. ch
        marks[#marks + 1] = { row = li - 1, col = byte, end_col = byte + #ch, hl = hl_for(fg, bg) }
        byte = byte + #ch
      end
    end
    lines[li] = s .. string.rep(" ", width - left - render_w)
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
      -- Explicitly borderless: 'winborder' (lua/options.lua) is the default for
      -- any float that doesn't say, and a framed shadow defeats the point.
      border = "none",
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
