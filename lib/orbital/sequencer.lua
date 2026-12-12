-- orbital sequencer: the tracks, their notes and patterns, and the playhead.
-- No screen or sound in here, so it can be tested on its own.
--
-- The sequencer keeps its own time, in seconds, which only moves while it plays, so
-- stopping holds the playhead and every pattern exactly where they are.
--
-- The playhead goes round once every BEATS_PER_REV beats of the master BPM, in
-- TICKS_PER_REV ticks. Each note sits at a tick on its track's ring. When the playhead
-- reaches it, the note's pattern plays through once: 1-16 steps, each a 16th note at the
-- pattern's own BPM (the master BPM unless it has one of its own, for polyrhythms).
-- If the playhead comes round again before the pattern has finished, it starts over.
-- A step is 0 for a rest, or a degree of the track's scale.

local Sequencer = {}
Sequencer.__index = Sequencer

Sequencer.BEATS_PER_REV = 4
Sequencer.TICKS_PER_REV = 64
Sequencer.STEPS_PER_BEAT = 4 -- 16th notes
Sequencer.MAX_STEPS = 16
Sequencer.MAX_DEGREE = 15

-- minor pentatonic, in semitones above the track's root
local SCALE = { 0, 3, 5, 7, 10 }

local function note(steps)
  return { pos = 0, length = #steps, steps = steps, bpm = nil, player = nil, last_step = 1 }
end

local function default_tracks()
  return {
    { -- track 1, the outer ring: bass
      root = 36, release = 1.2, cutoff = 900, amp = 0.5,
      notes = { note({ 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 4, 0, 3, 0 }) },
    },
    { -- track 2, the middle ring
      root = 48, release = 0.6, cutoff = 1800, amp = 0.35,
      notes = { note({ 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0 }) },
    },
    { -- track 3, the inner ring
      root = 60, release = 0.3, cutoff = 3000, amp = 0.25,
      notes = { note({ 5, 0, 3, 0, 7, 0, 5, 0, 3, 0, 5, 0, 8, 0, 7, 0 }) },
    },
  }
end

function Sequencer.new(bpm)
  local s = setmetatable({}, Sequencer)
  s.bpm = bpm or 75
  s.time = 0 -- the sequencer's own clock, in seconds
  s.pos = 0 -- the next tick the playhead will reach, 0 to TICKS_PER_REV - 1
  s.next_tick = 0 -- when it reaches it
  s.last_tick = nil -- when it reached the one before
  s.playing = false
  s.tracks = default_tracks()
  s.on_note = function() end -- set by the script: on_note(track, midi_note)
  return s
end

function Sequencer:tick_seconds()
  return 60 / self.bpm * Sequencer.BEATS_PER_REV / Sequencer.TICKS_PER_REV
end

-- a pattern's BPM: its own, or the master's
function Sequencer:pattern_bpm(n)
  return n.bpm or self.bpm
end

function Sequencer:step_seconds(n)
  return 60 / self:pattern_bpm(n) / Sequencer.STEPS_PER_BEAT
end

function Sequencer:midi_note(track, degree)
  local count = #SCALE
  local octave = (degree - 1) // count
  return track.root + octave * 12 + SCALE[(degree - 1) % count + 1]
end

-- the earliest thing still to happen: the playhead's next tick, or a pattern's next step
function Sequencer:next_event()
  local t, what = self.next_tick, "tick"
  for _, track in ipairs(self.tracks) do
    for _, n in ipairs(track.notes) do
      if n.player and n.player.next < t then t, what = n.player.next, n end
    end
  end
  return t, what
end

-- seconds until the next event
function Sequencer:time_to_next()
  return math.max(0, (self:next_event()) - self.time)
end

function Sequencer:play_step(t, n)
  local p = n.player
  local degree = n.steps[p.step]
  if degree and degree > 0 then self.on_note(t, self:midi_note(self.tracks[t], degree)) end
  n.last_step = p.step
  p.step = p.step + 1
  p.next = p.next + self:step_seconds(n)
  if p.step > n.length then n.player = nil end
end

local function find(self, target)
  for t, track in ipairs(self.tracks) do
    for _, n in ipairs(track.notes) do
      if n == target then return t end
    end
  end
end

-- Moves the sequencer's clock on by dt seconds, playing everything that falls in that time.
function Sequencer:advance(dt)
  self.time = self.time + dt
  for _ = 1, 10000 do
    local t, what = self:next_event()
    if t > self.time + 1e-9 then break end
    if what == "tick" then
      for _, track in ipairs(self.tracks) do
        for _, n in ipairs(track.notes) do
          if n.pos == self.pos then n.player = { step = 1, next = t } end
        end
      end
      self.last_tick = t
      self.pos = (self.pos + 1) % Sequencer.TICKS_PER_REV
      self.next_tick = t + self:tick_seconds()
    else
      self:play_step(find(self, what), what)
    end
  end
end

-- where to draw the playhead, in ticks: between the last tick and the next, `ahead` seconds
-- past the sequencer's clock (the time since it last advanced, for smooth drawing)
function Sequencer:playhead(ahead)
  if not self.last_tick then return self.pos end
  local span = self.next_tick - self.last_tick
  local frac = math.min(1, math.max(0, (self.time + (ahead or 0) - self.last_tick) / span))
  return self.pos - 1 + frac
end

-- The angle of a tick on the rings, in radians. Tick 0 is on the left, as in the
-- design, and the playhead goes clockwise from there.
function Sequencer.angle(pos)
  return math.pi + pos / Sequencer.TICKS_PER_REV * 2 * math.pi
end

return Sequencer
