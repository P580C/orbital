-- orbital
-- three tracks orbit a centre.
-- each track's note holds a
-- pattern that plays as the
-- playhead passes it.
--
-- main screen
-- K2: play / stop
-- E2: BPM
-- E3: scroll tracks, then notes
--     (turn left past the first
--     to go back)
-- K3: select / open pattern
--
-- pattern screen
-- E2: choose a control
-- E3: adjust it
-- K2: exit (on Exit)
-- K3: BPM back to master,
--     or step count + 1

engine.name = "PolyPerc"

local Sequencer = include("lib/orbital/sequencer")
local UI = include("lib/orbital/ui")

local seq
local FPS = 30
local PATTERN_BPM_X = 105

local screen_name = "main" -- "main" or "pattern"

-- main screen: "home" with no track highlighted or a highlighted track, or "note" with a
-- highlighted note on the selected track
local mode = "home"
local track_index = nil -- the highlighted (thick ring) track
local note_index = nil -- the highlighted (filled) note on that track

-- pattern screen: the selected control, in E2's order: Exit, BPM, the whole pattern,
-- then its steps
local CONTROL_EXIT, CONTROL_BPM, CONTROL_PATTERN = 1, 2, 3
local control = CONTROL_EXIT

-- the wall-clock time the sequencer last advanced, for drawing the playhead between ticks
local last_advance = 0

local function midi_to_hz(n)
  return 440 * 2 ^ ((n - 69) / 12)
end

local function play_note(t, midi)
  local track = seq.tracks[t]
  engine.amp(track.amp)
  engine.release(track.release)
  engine.cutoff(track.cutoff)
  engine.hz(midi_to_hz(midi))
end

local function current_note()
  return seq.tracks[track_index].notes[note_index]
end

local function run_sequencer()
  last_advance = util.time()
  while true do
    if seq.playing then
      clock.sleep(math.max(0.001, seq:time_to_next()))
      if seq.playing then -- it may have been stopped while this slept
        local now = util.time()
        seq:advance(now - last_advance)
        last_advance = now
      end
    else
      clock.sleep(1 / 100)
      last_advance = util.time()
    end
  end
end

function init()
  screen.aa(0)
  screen.line_width(1)

  seq = Sequencer.new(75)
  seq.on_note = play_note

  params:add_separator("orbital", "orbital")
  params:add_number("bpm", "BPM", 20, 300, 75)
  params:set_action("bpm", function(v) seq.bpm = v end)
  params:bang()

  clock.run(run_sequencer)
  clock.run(function()
    while true do
      clock.sleep(1 / FPS)
      redraw()
    end
  end)
end

-- ---------- main screen ----------

local function main_key(n)
  if n == 2 then
    seq.playing = not seq.playing
    last_advance = util.time()
  elseif n == 3 then
    if mode == "home" and track_index then
      mode = "note"
      note_index = 1
    elseif mode == "note" then
      screen_name = "pattern"
      control = CONTROL_EXIT
    end
  end
end

local function main_enc(n, d)
  if n == 2 then
    params:delta("bpm", d)
  elseif n == 3 then
    if mode == "home" then
      local i = (track_index or 0) + d
      if i < 1 then
        track_index = nil
      else
        track_index = math.min(i, #seq.tracks)
      end
    elseif mode == "note" then
      local i = note_index + d
      if i < 1 then
        mode = "home" -- back to choosing a track
        note_index = nil
      else
        note_index = math.min(i, #seq.tracks[track_index].notes)
      end
    end
  end
end

local function draw_main()
  UI.bpm(seq.bpm)
  for t = 1, #seq.tracks do
    UI.track(t, t == track_index)
  end
  for t, track in ipairs(seq.tracks) do
    for i, n in ipairs(track.notes) do
      local selected = mode == "note" and t == track_index and i == note_index
      UI.note(t, Sequencer.angle(n.pos), selected)
    end
  end
  local ahead = seq.playing and (util.time() - last_advance) or 0
  UI.playhead(Sequencer.angle(seq:playhead(ahead)))
end

-- ---------- pattern screen ----------

local function pattern_key(n)
  local p = current_note()
  if n == 2 then
    if control == CONTROL_EXIT then
      screen_name = "main"
    elseif control > CONTROL_PATTERN then
      -- the step control screen opens here once it's designed
      print("orbital: step control for step " .. (control - CONTROL_PATTERN) .. " is not built yet")
    end
  elseif n == 3 then
    if control == CONTROL_BPM then
      p.bpm = nil -- back to the master BPM
    elseif control == CONTROL_PATTERN then
      p.length = p.length % Sequencer.MAX_STEPS + 1
    end
  end
end

local function pattern_enc(n, d)
  local p = current_note()
  if n == 2 then
    control = util.clamp(control + d, CONTROL_EXIT, CONTROL_PATTERN + p.length)
  elseif n == 3 then
    if control == CONTROL_BPM then
      p.bpm = util.clamp(seq:pattern_bpm(p) + d, 20, 300)
    elseif control == CONTROL_PATTERN then
      p.length = util.clamp(p.length + d, 1, Sequencer.MAX_STEPS)
    elseif control > CONTROL_PATTERN then
      local i = control - CONTROL_PATTERN
      p.steps[i] = util.clamp((p.steps[i] or 0) + d, 0, Sequencer.MAX_DEGREE)
    end
  end
end

local function draw_pattern()
  local p = current_note()
  -- a shorter pattern can leave the selection past its last step
  if control > CONTROL_PATTERN + p.length then control = CONTROL_PATTERN + p.length end
  local step = control > CONTROL_PATTERN and (control - CONTROL_PATTERN) or nil

  UI.exit(control == CONTROL_EXIT)
  UI.bpm(seq:pattern_bpm(p), PATTERN_BPM_X)
  if control == CONTROL_BPM then UI.dashed_box(UI.bpm_box(PATTERN_BPM_X)) end
  UI.pattern(p.steps, p.length, step)
  if control == CONTROL_PATTERN then UI.dashed_box(UI.pattern_box(p.length)) end
  UI.pattern_head(math.min(p.last_step, p.length))
end

-- ---------- norns ----------

function key(n, z)
  if z ~= 1 then return end
  if screen_name == "main" then main_key(n) else pattern_key(n) end
  redraw()
end

function enc(n, d)
  if screen_name == "main" then main_enc(n, d) else pattern_enc(n, d) end
  redraw()
end

function redraw()
  screen.clear()
  if screen_name == "main" then draw_main() else draw_pattern() end
  screen.update()
end
