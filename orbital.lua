-- orbital
-- three tracks orbit a centre.
-- each track's note holds a
-- pattern that plays as the
-- playhead passes it.
--
-- K2: play / stop
-- E2: BPM
-- E3: scroll tracks, then notes
--     (turn left past the first
--     to go back)
-- K3: select

engine.name = "PolyPerc"

local Sequencer = include("lib/orbital/sequencer")
local UI = include("lib/orbital/ui")

local seq
local FPS = 30

-- what the controls are pointing at:
-- "home" with no track highlighted, a highlighted track, or a highlighted note on a selected track
local mode = "home" -- "home", "track" or "note"
local track_index = nil -- the highlighted (thick ring) track
local note_index = nil -- the highlighted (filled) note on that track

-- smooth playhead: the time of the last tick, to draw between ticks
local last_tick_time = 0
local held_pos = 0 -- where the playhead stopped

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

local function run_playhead()
  local next_time = util.time()
  while true do
    if seq.playing then
      seq:advance()
      last_tick_time = util.time()
      next_time = next_time + seq:tick_seconds()
      clock.sleep(math.max(0, next_time - util.time()))
    else
      clock.sleep(1 / 100)
      next_time = util.time()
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

  clock.run(run_playhead)
  clock.run(function()
    while true do
      clock.sleep(1 / FPS)
      redraw()
    end
  end)
end

-- where the playhead is drawn: between its last tick and the next one while it plays
local function playhead_pos()
  if not seq.playing then return held_pos end
  local frac = util.clamp((util.time() - last_tick_time) / seq:tick_seconds(), 0, 1)
  return seq.pos - 1 + frac
end

function key(n, z)
  if z ~= 1 then return end
  if n == 2 then
    if seq.playing then held_pos = playhead_pos() end
    seq.playing = not seq.playing
  elseif n == 3 then
    if mode == "home" and track_index then
      mode = "note"
      note_index = 1
    elseif mode == "note" then
      -- the pattern screen opens here once it's designed
      print("orbital: pattern screen for track " .. track_index .. " note " .. note_index .. " is not built yet")
    end
  end
  redraw()
end

function enc(n, d)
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
      local count = #seq.tracks[track_index].notes
      local i = note_index + d
      if i < 1 then
        mode = "home" -- back to choosing a track
        note_index = nil
      else
        note_index = math.min(i, count)
      end
    end
  end
  redraw()
end

function redraw()
  screen.clear()
  UI.bpm(seq.bpm)
  for t = 1, #seq.tracks do
    UI.track(t, t == track_index)
  end
  for t, track in ipairs(seq.tracks) do
    for i, note in ipairs(track.notes) do
      local selected = mode == "note" and t == track_index and i == note_index
      UI.note(t, Sequencer.angle(note.pos), selected)
    end
  end
  UI.playhead(Sequencer.angle(playhead_pos()))
  screen.update()
end
