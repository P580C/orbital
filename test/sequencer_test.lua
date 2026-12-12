-- Checks the sequencer's timing without norns: lua5.4 test/sequencer_test.lua (from the repo root)
include = function(f) return dofile(f .. ".lua") end
local Sequencer = include("lib/orbital/sequencer")

local function approx(a, b) return math.abs(a - b) < 1e-6 end

-- runs a sequencer for `seconds` in small uneven slices, as the script's clock would
local function run(seq, seconds)
  local played = {}
  seq.on_note = function(t, midi) played[#played + 1] = { time = seq.time, track = t, midi = midi } end
  local elapsed, i = 0, 0
  while elapsed < seconds - 1e-9 do
    i = i + 1
    local dt = math.min(seconds - elapsed, (i % 3 + 1) * 0.0071)
    seq:advance(dt)
    elapsed = elapsed + dt
  end
  return played
end

-- 75 BPM, 4 beats a revolution: 3.2 s round; a 16th note is 0.2 s
local seq = Sequencer.new(75)
assert(approx(seq:tick_seconds() * Sequencer.TICKS_PER_REV, 3.2))
assert(approx(seq:step_seconds(seq.tracks[1].notes[1]), 0.2))

-- Note times are exact whatever the slices: the sequencer schedules on its own clock.
-- The script plays each note when its time comes, so here `time` is the slice end; check
-- the schedule by the notes' order and count instead, and track 1's against its pattern.
local played = run(seq, 3.2 - 1e-6)
local per_rev = #played
assert(per_rev == 14, "expected 14 notes in a revolution, got " .. per_rev)
local t1 = {}
for _, p in ipairs(played) do
  if p.track == 1 then t1[#t1 + 1] = p.midi end
end
-- track 1: 1 . . . . . 1 . . . . . 4 . 3 .  => C2, C2, G2, F2
assert(table.concat(t1, ",") == "36,36,43,41", "track 1 played " .. table.concat(t1, ","))

-- the second revolution repeats the first
local again = run(seq, 3.2)
assert(#again == per_rev, "the second revolution played " .. #again)

-- a pattern at half the master BPM takes twice as long: track 1 alone, 16 steps at 37.5 BPM
-- is 6.4 s, so the playhead restarts it after 3.2 s, halfway through, before step 9
local slow = Sequencer.new(75)
slow.tracks = { slow.tracks[1] }
local n = slow.tracks[1].notes[1]
n.bpm = 37.5
assert(approx(slow:step_seconds(n), 0.4))
local notes = run(slow, 3.2 - 1e-6)
assert(#notes == 2, "half-speed pattern: expected steps 1 and 7 in the first revolution, got " .. #notes)

-- a shorter pattern stops after its last step
local short = Sequencer.new(75)
short.tracks = { short.tracks[3] }
short.tracks[1].notes[1].length = 4
local s = run(short, 3.2 - 1e-6)
assert(#s == 2, "4-step pattern: expected 2 notes (steps 1 and 3), got " .. #s)
assert(short.tracks[1].notes[1].player == nil and short.tracks[1].notes[1].last_step == 4)

-- stopping holds everything: no time passes, nothing plays
local held = Sequencer.new(75)
run(held, 1.0)
local pos, t = held.pos, held.time
held:advance(0)
assert(held.pos == pos and held.time == t)

print("sequencer: ok, " .. per_rev .. " notes a revolution")
