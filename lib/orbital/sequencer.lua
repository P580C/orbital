-- orbital sequencer: the tracks, their notes and the playhead's position.
-- No screen or sound in here, so it can be tested on its own.
--
-- The playhead goes round once every BEATS_PER_REV beats, in TICKS_PER_REV ticks.
-- Each note sits at a tick on its track's ring. When the playhead reaches it, the
-- note's pattern starts: one step every TICKS_PER_STEP ticks (a 16th note), 1-16 steps.
-- A step is 0 for a rest, or a degree of the track's scale.

local Sequencer = {}
Sequencer.__index = Sequencer

Sequencer.BEATS_PER_REV = 4
Sequencer.TICKS_PER_STEP = 4
Sequencer.STEPS_PER_REV = 16
Sequencer.TICKS_PER_REV = Sequencer.STEPS_PER_REV * Sequencer.TICKS_PER_STEP
Sequencer.MAX_STEPS = 16

-- minor pentatonic, in semitones above the track's root
local SCALE = { 0, 3, 5, 7, 10 }

local function default_tracks()
  return {
    { -- track 1, the outer ring: bass
      root = 36, release = 1.2, cutoff = 900, amp = 0.5,
      notes = { { pos = 0, steps = { 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 4, 0, 3, 0 } } },
    },
    { -- track 2, the middle ring
      root = 48, release = 0.6, cutoff = 1800, amp = 0.35,
      notes = { { pos = 0, steps = { 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0 } } },
    },
    { -- track 3, the inner ring
      root = 60, release = 0.3, cutoff = 3000, amp = 0.25,
      notes = { { pos = 0, steps = { 5, 0, 3, 0, 7, 0, 5, 0, 3, 0, 5, 0, 8, 0, 7, 0 } } },
    },
  }
end

function Sequencer.new(bpm)
  local s = setmetatable({}, Sequencer)
  s.bpm = bpm or 75
  s.pos = 0 -- the playhead's tick, 0 to TICKS_PER_REV - 1
  s.playing = false
  s.tracks = default_tracks()
  s.on_note = function() end -- set by the script: on_note(track, midi_note)
  return s
end

function Sequencer:tick_seconds()
  return 60 / self.bpm / (Sequencer.TICKS_PER_REV / Sequencer.BEATS_PER_REV)
end

function Sequencer:midi_note(track, degree)
  local n = #SCALE
  local octave = (degree - 1) // n
  return track.root + octave * 12 + SCALE[(degree - 1) % n + 1]
end

-- Plays whatever falls on the playhead's current tick, then moves it on one tick.
function Sequencer:advance()
  for t, track in ipairs(self.tracks) do
    for _, note in ipairs(track.notes) do
      local since = (self.pos - note.pos) % Sequencer.TICKS_PER_REV
      if since % Sequencer.TICKS_PER_STEP == 0 then
        local step = since // Sequencer.TICKS_PER_STEP + 1
        local degree = note.steps[step]
        if degree and degree > 0 then self.on_note(t, self:midi_note(track, degree)) end
      end
    end
  end
  self.pos = (self.pos + 1) % Sequencer.TICKS_PER_REV
end

-- The angle of a tick on the rings, in radians. Tick 0 is on the left, as in the
-- design, and the playhead goes clockwise from there.
function Sequencer.angle(pos)
  return math.pi + pos / Sequencer.TICKS_PER_REV * 2 * math.pi
end

return Sequencer
