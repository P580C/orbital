# orbital

A sequencer for monome norns. Three tracks orbit a centre, and a playhead goes round them.
Each track holds a note, and each note holds a pattern of 1-16 steps that plays as the playhead
passes it.

This is a rewrite in progress. The main screen and the note pattern screen work; the step
control screen is still being designed.

## Main screen

- **K2** plays and stops. Stopping holds the playhead and every pattern where they are.
- **E2** sets the master BPM (default 75).
- **E3** scrolls the tracks; the highlighted track gets a thick ring. Turn it left past the first
  track to clear the highlight.
- **K3** selects the highlighted track. E3 then scrolls that track's notes; the highlighted note is
  filled. Turn left past the first note to go back to the tracks.
- **K3** on a note opens its pattern screen.

## Note pattern screen

- **E2** chooses a control: Exit, BPM, the whole pattern, then each step. The selected control
  gets a dashed box, or for a step, a taller block.
- **E3** adjusts it: the pattern's BPM, its number of steps (1-16), or a step's note (0 is a rest).
- **K2** on Exit goes back to the main screen. On a step it will open that step's control screen,
  once that exists.
- **K3** on BPM resets the pattern to the master BPM. On the whole pattern it adds a step
  (16 wraps to 1).
- The small triangle under the row shows the step the pattern last played.

## How it plays

The playhead goes round once every 4 beats of the master BPM. When it passes a note, the note's
pattern plays through once, one step per 16th note at the pattern's BPM. At the master BPM a
16-step pattern fills one revolution exactly; give a pattern its own BPM for polyrhythms (if the
playhead comes round before a slow pattern has finished, it starts over). Track 1 (outer) plays
bass, track 2 the middle and track 3 (inner) the top, on a minor pentatonic scale, through the
PolyPerc engine.

## Try it in a browser

Play it at https://p580c.github.io/orbital/ (rebuilt from master on every push).


norns-web is included in `tools/norns-web` as a git subtree. It runs the script's own Lua in the
browser, with `lib/Engine_PolyPerc.js` standing in for the PolyPerc engine (norns ignores it).

```
node tools/norns-web/serve.mjs .
```

Open http://localhost:8800/. The page is only the screen and its controls: the small circles are
keys and the large ones with a white dot are encoders. K1 and E1 are above the screen; K2, K3, E2
and E3 are below it, left to right (in a short window they sit either side of the screen).

Press the keys, and scroll over the encoders or drag them up and down. From the keyboard, A/S/D are
K1/K2/K3, and Y/H, U/J and I/K turn E1, E2 and E3. Sound starts with your first press. The page
reloads when you save a file.

Its look is in `web/preview.css` and `web/preview.js`, named in `norns-web.json`. Loading those two
is a local addition to norns-web (`skin` in `tools/norns-web/manifest.mjs`), so keep it when pulling
a newer norns-web.

Checks, with Lua 5.4:

```
lua test/sequencer_test.lua
cd tools/norns-web && lua test/headless.lua /path/to/orbital
```

## Install on norns

Copy this folder into `dust/code/orbital` (over SFTP or with maiden) and load orbital from the
menu. It has no dependencies.

## License

GPL-3.0, see LICENSE.
