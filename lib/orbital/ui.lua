-- orbital ui: draws the screen from the design's elements, at its sizes and places.

local UI = {}

UI.CX, UI.CY = 84, 32
UI.TRACK_RADIUS = { 25, 15, 6 } -- tracks 1-3: 50, 30 and 12 px circles
UI.NOTE_RADIUS = { 4, 3, 2 } -- their notes: 8, 6 and 4 px dots
UI.PLAYHEAD_TIP, UI.PLAYHEAD_BASE = 31, 34 -- the 3x4 triangle, just outside track 1

local TAU = 2 * math.pi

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

function UI.track(n, dashed)
  local r = UI.TRACK_RADIUS[n]
  screen.level(15)
  if not dashed then
    screen.circle(UI.CX, UI.CY, r)
    screen.stroke()
    return
  end
  -- dashes about 2 px long with 2 px gaps
  local dashes = math.max(4, math.floor(TAU * r / 4))
  local step = TAU / dashes
  for i = 0, dashes - 1 do
    local a = i * step
    screen.move(point(r, a))
    screen.arc(UI.CX, UI.CY, r, a, a + step / 2)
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
