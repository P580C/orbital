-- Checks the sequencer's timing without norns: lua5.4 test/sequencer_test.lua (from the repo root)
include = function(f) return dofile(f .. ".lua") end
local Sequencer = include("lib/orbital/sequencer")

local seq = Sequencer.new(75)
local played = {}
seq.on_note = function(t, midi) played[#played + 1] = { tick = seq.pos, track = t, midi = midi } end

for _ = 1, Sequencer.TICKS_PER_REV do seq:advance() end
local per_rev = #played
for _ = 1, Sequencer.TICKS_PER_REV do seq:advance() end

-- every note lands on a 16th-note step, and each pattern repeats every revolution
for _, p in ipairs(played) do
  assert(p.tick % Sequencer.TICKS_PER_STEP == 0, "a note fell between steps at tick " .. p.tick)
end
assert(#played == per_rev * 2, "the second revolution differs from the first")
for i = 1, per_rev do
  assert(played[i].tick == played[i + per_rev].tick and played[i].midi == played[i + per_rev].midi)
end

-- track 1's pattern: 1 . . . . . 1 . . . . . 4 . 3 .  => steps 1, 7, 13 and 15
local t1 = {}
for i = 1, per_rev do
  if played[i].track == 1 then t1[#t1 + 1] = played[i].tick end
end
assert(table.concat(t1, ",") == "0,24,48,56", "track 1 played at " .. table.concat(t1, ","))
assert(played[1].midi == 36, "track 1 starts on its root")

-- 75 BPM, 4 beats a revolution: 3.2 s round
assert(math.abs(seq:tick_seconds() * Sequencer.TICKS_PER_REV - 3.2) < 1e-9)
print("sequencer: ok, " .. per_rev .. " notes a revolution")
