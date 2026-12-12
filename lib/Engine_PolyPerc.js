// A Web Audio stand-in for norns' PolyPerc engine, for norns-web (norns ignores this file).
// PolyPerc: a pulse wave through a Moog-style low pass, on a percussive envelope, one voice
// per note. The same commands: hz plays a note; amp, pw, release, cutoff, gain and pan set
// the next notes. A sketch of the sound, not the SuperCollider DSP.
NornsWeb.engines.PolyPerc = () => {
  let ctx = null;
  let out = null;
  const waves = new Map(); // pulse width -> PeriodicWave
  const s = { amp: 0.5, pw: 0.5, release: 0.5, cutoff: 1000, gain: 2, pan: 0 };

  // a pulse wave of width pw, from its Fourier series
  function pulse(pw) {
    const key = Math.round(pw * 100);
    if (!waves.has(key)) {
      const n = 64;
      const real = new Float32Array(n);
      const imag = new Float32Array(n);
      const w = key / 100;
      for (let k = 1; k < n; k++) {
        real[k] = (2 / (k * Math.PI)) * Math.sin(k * Math.PI * w) * Math.cos(k * Math.PI * w);
        imag[k] = (2 / (k * Math.PI)) * Math.sin(k * Math.PI * w) * Math.sin(k * Math.PI * w);
      }
      waves.set(key, ctx.createPeriodicWave(real, imag));
    }
    return waves.get(key);
  }

  const set = (k, lo, hi) => (v) => { s[k] = Math.min(hi, Math.max(lo, +v)); };

  return {
    start(c, o) { ctx = c; out = o; },
    amp: set("amp", 0, 1),
    pw: set("pw", 0.01, 0.99),
    release: set("release", 0.01, 10),
    cutoff: set("cutoff", 20, 20000),
    gain: set("gain", 0, 4),
    pan: set("pan", -1, 1),
    hz(freq) {
      if (!ctx) return; // sound not switched on yet
      const t = ctx.currentTime + 0.005;
      const end = t + 0.01 + s.release;

      const osc = ctx.createOscillator();
      osc.setPeriodicWave(pulse(s.pw));
      osc.frequency.value = +freq;

      // MoogFF is a 24 dB low pass with resonance from its gain (0-4)
      const f1 = ctx.createBiquadFilter();
      const f2 = ctx.createBiquadFilter();
      for (const f of [f1, f2]) {
        f.type = "lowpass";
        f.frequency.value = s.cutoff;
        f.Q.value = 0.5 + s.gain * 1.5;
      }

      const env = ctx.createGain();
      env.gain.setValueAtTime(0, t);
      env.gain.linearRampToValueAtTime(s.amp * 0.6, t + 0.01);
      env.gain.exponentialRampToValueAtTime(0.0001, end);

      const pan = ctx.createStereoPanner();
      pan.pan.value = s.pan;

      osc.connect(f1).connect(f2).connect(env).connect(pan).connect(out);
      osc.start(t);
      osc.stop(end + 0.05);
      osc.onended = () => pan.disconnect();
    },
  };
};
