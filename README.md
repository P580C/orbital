# orbital

A sequencer for monome norns. Three tracks orbit a centre, and a playhead goes round them.
Each track holds a note, and each note holds a pattern of 1-16 steps that plays as the playhead
passes it.

This is a rewrite in progress. The main screen, track selection and note selection work. The
note pattern screen is still being designed, so for now each note plays a built-in pattern.

## Controls

- **K2** plays and stops. Stopping holds the playhead where it is.
- **E2** sets the BPM (default 75).
- **E3** scrolls the tracks; the highlighted track gets a thick ring. Turn it left past the first track to
  clear the highlight.
- **K3** selects the highlighted track. E3 then scrolls that track's notes; the highlighted note is
  filled. Turn left past the first note to go back to the tracks.
- **K3** on a note will open its pattern screen, once that exists.

The playhead goes round once every 4 beats. A pattern step is a 16th note, so a 16-step pattern
fills one revolution. Track 1 (outer) plays bass, track 2 the middle and track 3 (inner) the top,
on a minor pentatonic scale, through the PolyPerc engine.

## Try it in a browser

Play it at https://p580c.github.io/orbital/ (rebuilt from master on every push).


norns-web is included in `tools/norns-web` as a git subtree. It runs the script's own Lua in the
browser, with `lib/Engine_PolyPerc.js` standing in for the PolyPerc engine (norns ignores it).

```
node tools/norns-web/serve.mjs .
```

Open http://localhost:8800/ and press Start sound. Keys: S is K2, D is K3; U/J turn E2 and I/K
turn E3 (or scroll and drag the encoders). The page reloads when you save a file.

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
