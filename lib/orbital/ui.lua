-- orbital ui: draws the screen from the design's elements, at its sizes and places.

local UI = {}

UI.CX, UI.CY = 84, 32
UI.TRACK_RADIUS = { 25, 15, 6 } -- tracks 1-3: 50, 30 and 12 px circles
UI.NOTE_RADIUS = { 4, 3, 2 } -- their notes: 8, 6 and 4 px dots
UI.PLAYHEAD_TIP, UI.PLAYHEAD_BASE = 31, 34 -- the 3x4 triangle, just outside track 1

local function point(radius, angle)
  return UI.CX + math.cos(angle) * radius, UI.CY + math.sin(angle) * radius
end

function UI.bpm(bpm)
  screen.level(15)
  screen.move(8, 12)
  screen.text("BPM")
  screen.move(8, 19)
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

return UI
