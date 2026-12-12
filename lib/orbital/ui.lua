-- orbital ui: draws the screen from the design's elements, at its sizes and places.

local UI = {}

UI.CX, UI.CY = 84, 32
UI.TRACK_RADIUS = { 25, 15, 6 } -- tracks 1-3: 50, 30 and 12 px circles
UI.NOTE_RADIUS = { 4, 3, 2 } -- their notes: 8, 6 and 4 px dots
UI.PLAYHEAD_TIP, UI.PLAYHEAD_BASE = 31, 34 -- the 3x4 triangle, just outside track 1

local function point(radius, angle)
  -- ---------- the note pattern screen ----------

local function pixels(x0, y0, rows)
  for dy, row in ipairs(rows) do
    for dx = 1, #row do
      if row:sub(dx, dx) == "#" then screen.rect(x0 + dx - 1, y0 + dy - 1, 1, 1) end
    end
  end
  screen.fill()
end

-- the Exit control: a return arrow (11x7) at x8,y8, in a dashed box when selected
UI.EXIT_X, UI.EXIT_Y = 8, 8
local ARROW = {
  "..#........",
  ".##........",
  "##########.",
  ".##......##",
  "..#.......#",
  ".........##",
  "..########.",
}
local EXIT_BOX = { -- around the arrow, from 3 px up and left of it
  "###...######...###",
  "#................#",
  "..................",
  "..................",
  "..................",
  "#................#",
  "#................#",
  "#................#",
  "#................#",
  "..................",
  "..................",
  "..................",
  "#................#",
  "###...######...###",
}

function UI.exit(selected)
  screen.level(15)
  pixels(UI.EXIT_X, UI.EXIT_Y, ARROW)
  if selected then pixels(UI.EXIT_X - 3, UI.EXIT_Y - 3, EXIT_BOX) end
end

-- a dashed box like Exit's, for controls the design gives no selected look (BPM, the pattern)
function UI.dashed_box(x0, y0, x1, y1)
  screen.level(15)
  local function on(i, len) -- 3 on at each end, 3 off / 6 on between
    if i < 3 or i >= len - 3 then return true end
    return ((i - 3) % 9) >= 3
  end
  local w, h = x1 - x0 + 1, y1 - y0 + 1
  for i = 0, w - 1 do
    if on(i, w) then screen.rect(x0 + i, y0, 1, 1); screen.rect(x0 + i, y1, 1, 1) end
  end
  for i = 1, h - 2 do
    if on(i, h) then screen.rect(x0, y0 + i, 1, 1); screen.rect(x1, y0 + i, 1, 1) end
  end
  screen.fill()
end

-- the Pattern row: one 5x2 bar per step, 7 px apart, from x8 along y50-51.
-- A step with a note has a 4 px block above its bar; the selected step is a 6 px
-- block, or with a note, a 2 px mark above the note block.
UI.PATTERN_X, UI.PATTERN_Y = 8, 50
UI.STEP_PITCH, UI.STEP_W = 7, 5

function UI.step_x(i)
  return UI.PATTERN_X + (i - 1) * UI.STEP_PITCH
end

function UI.pattern(steps, length, selected_step)
  screen.level(15)
  local y = UI.PATTERN_Y
  for i = 1, length do
    local x = UI.step_x(i)
    local has_note = (steps[i] or 0) > 0
    if i == selected_step and not has_note then
      screen.rect(x, y - 4, UI.STEP_W, 6)
    else
      screen.rect(x, y, UI.STEP_W, 2)
      if has_note then screen.rect(x, y - 5, UI.STEP_W, 4) end
      if has_note and i == selected_step then screen.rect(x, y - 8, UI.STEP_W, 2) end
    end
  end
  screen.fill()
end

-- the Pattern Head: a 3x4 triangle pointing up, under step i
function UI.pattern_head(i)
  local cx = UI.step_x(i) + 2
  local y = UI.PATTERN_Y + 6
  screen.level(15)
  screen.rect(cx, y, 1, 1)
  screen.rect(cx - 1, y + 1, 3, 3)
  screen.fill()
end

-- the area each pattern screen control covers, for its dashed box
function UI.bpm_box(x) return x - 3, 5, x + 18, 26 end
function UI.pattern_box(length)
  return UI.PATTERN_X - 3, UI.PATTERN_Y - 11, UI.step_x(length) + UI.STEP_W + 2, UI.PATTERN_Y + 4
end

return UI.CX + math.cos(angle) * radius, UI.CY + math.sin(angle) * radius
end

-- "BPM" over its value, with the text's top-left at x, y + 1 (as the design places it)
function UI.bpm(bpm, x)
  x = x or 8
  screen.level(15)
  screen.move(x, 13)
  screen.text("BPM")
  screen.move(x, 23)
  screen.text(string.format("%d", bpm))
end

-- a selected track: a solid ring 4 px thick, from 2 px inside the circle to 2 px outside.
-- Drawn pixel by pixel (each pixel whose centre falls in the ring) so the device matches the design.
local function thick_ring(r)
  local inner, outer = r - 2, r + 2
  for y = math.floor(UI.CY - outer), math.ceil(UI.CY + outer) do
    for x = math.floor(UI.CX - outer), math.ceil(UI.CX + outer) do
      local d = math.sqrt((x + 0.5 - UI.CX) ^ 2 + (y + 0.5 - UI.CY) ^ 2)
      if d >= inner and d <= outer then screen.rect(x, y, 1, 1) end
    end
  end
  screen.fill()
end

-- a track: a 1 px outline, or a thick ring when it is selected
function UI.track(n, selected)
  local r = UI.TRACK_RADIUS[n]
  screen.level(15)
  if selected then
    thick_ring(r)
  else
    screen.circle(UI.CX, UI.CY, r)
    screen.stroke()
  end
end

-- a note: an outlined ring, or a filled dot when it is selected
function UI.note(n, angle, selected)
  local r = UI.NOTE_RADIUS[n]
  local x, y = point(UI.TRACK_RADIUS[n], angle)
  screen.level(0) -- hide the track's line under the dot
  screen.circle(x, y, r)
  screen.fill()
  screen.level(15)
  if selected then
    screen.circle(x, y, r)
    screen.fill()
  else
    screen.circle(x, y, r - 0.5)
    screen.stroke()
  end
end

-- the play head: a small triangle outside track 1, pointing at the centre
function UI.playhead(angle)
  local tx, ty = point(UI.PLAYHEAD_TIP, angle)
  local bx, by = point(UI.PLAYHEAD_BASE, angle)
  local px, py = -math.sin(angle), math.cos(angle)
  screen.level(15)
  for s = -1.5, 1.5, 0.5 do
    screen.move(bx + px * s, by + py * s)
    screen.line(tx, ty)
    screen.stroke()
  end
end

-- ---------- the note pattern screen ----------

local function pixels(x0, y0, rows)
  for dy, row in ipairs(rows) do
    for dx = 1, #row do
      if row:sub(dx, dx) == "#" then screen.rect(x0 + dx - 1, y0 + dy - 1, 1, 1) end
    end
  end
  screen.fill()
end

-- the Exit control: a return arrow (11x7) at x8,y8, in a dashed box when selected
UI.EXIT_X, UI.EXIT_Y = 8, 8
local ARROW = {
  "..#........",
  ".##........",
  "##########.",
  ".##......##",
  "..#.......#",
  ".........##",
  "..########.",
}
local EXIT_BOX = { -- around the arrow, from 3 px up and left of it
  "###...######...###",
  "#................#",
  "..................",
  "..................",
  "..................",
  "#................#",
  "#................#",
  "#................#",
  "#................#",
  "..................",
  "..................",
  "..................",
  "#................#",
  "###...######...###",
}

function UI.exit(selected)
  screen.level(15)
  pixels(UI.EXIT_X, UI.EXIT_Y, ARROW)
  if selected then pixels(UI.EXIT_X - 3, UI.EXIT_Y - 3, EXIT_BOX) end
end

-- a dashed box like Exit's, for controls the design gives no selected look (BPM, the pattern)
function UI.dashed_box(x0, y0, x1, y1)
  screen.level(15)
  local function on(i, len) -- 3 on at each end, 3 off / 6 on between
    if i < 3 or i >= len - 3 then return true end
    return ((i - 3) % 9) >= 3
  end
  local w, h = x1 - x0 + 1, y1 - y0 + 1
  for i = 0, w - 1 do
    if on(i, w) then screen.rect(x0 + i, y0, 1, 1); screen.rect(x0 + i, y1, 1, 1) end
  end
  for i = 1, h - 2 do
    if on(i, h) then screen.rect(x0, y0 + i, 1, 1); screen.rect(x1, y0 + i, 1, 1) end
  end
  screen.fill()
end

-- the Pattern row: one 5x2 bar per step, 7 px apart, from x8 along y50-51.
-- A step with a note has a 4 px block above its bar; the selected step is a 6 px
-- block, or with a note, a 2 px mark above the note block.
UI.PATTERN_X, UI.PATTERN_Y = 8, 50
UI.STEP_PITCH, UI.STEP_W = 7, 5

function UI.step_x(i)
  return UI.PATTERN_X + (i - 1) * UI.STEP_PITCH
end

function UI.pattern(steps, length, selected_step)
  screen.level(15)
  local y = UI.PATTERN_Y
  for i = 1, length do
    local x = UI.step_x(i)
    local has_note = (steps[i] or 0) > 0
    if i == selected_step and not has_note then
      screen.rect(x, y - 4, UI.STEP_W, 6)
    else
      screen.rect(x, y, UI.STEP_W, 2)
      if has_note then screen.rect(x, y - 5, UI.STEP_W, 4) end
      if has_note and i == selected_step then screen.rect(x, y - 8, UI.STEP_W, 2) end
    end
  end
  screen.fill()
end

-- the Pattern Head: a 3x4 triangle pointing up, under step i
function UI.pattern_head(i)
  local cx = UI.step_x(i) + 2
  local y = UI.PATTERN_Y + 6
  screen.level(15)
  screen.rect(cx, y, 1, 1)
  screen.rect(cx - 1, y + 1, 3, 3)
  screen.fill()
end

-- the area each pattern screen control covers, for its dashed box
function UI.bpm_box(x) return x - 3, 5, x + 18, 26 end
function UI.pattern_box(length)
  return UI.PATTERN_X - 3, UI.PATTERN_Y - 11, UI.step_x(length) + UI.STEP_W + 2, UI.PATTERN_Y + 4
end

return UI
