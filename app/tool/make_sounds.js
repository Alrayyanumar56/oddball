// Generates Oddball's music loops and sound effects as small mono WAV files.
// Everything is synthesised here (sine tones, envelopes, a soft echo), so the
// app ships no third-party audio and there is nothing to license.
// Run from app/:  node tool/make_sounds.js
const fs = require("fs");
const path = require("path");

const RATE = 22050;
const out = path.join(__dirname, "..", "assets", "audio");
fs.mkdirSync(out, { recursive: true });

function wav(name, samples) {
  const data = Buffer.alloc(samples.length * 2);
  let peak = 0;
  for (const s of samples) peak = Math.max(peak, Math.abs(s));
  const gain = peak > 0.98 ? 0.98 / peak : 1;
  samples.forEach((s, i) => data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, s * gain)) * 32767), i * 2));
  const h = Buffer.alloc(44);
  h.write("RIFF", 0); h.writeUInt32LE(36 + data.length, 4); h.write("WAVE", 8);
  h.write("fmt ", 12); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22);
  h.writeUInt32LE(RATE, 24); h.writeUInt32LE(RATE * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34);
  h.write("data", 36); h.writeUInt32LE(data.length, 40);
  fs.writeFileSync(path.join(out, name + ".wav"), Buffer.concat([h, data]));
}

const buf = (sec) => new Float32Array(Math.round(sec * RATE));
const hz = (midi) => 440 * Math.pow(2, (midi - 69) / 12);

/// A bell-ish note: fundamental plus a soft octave, exponential decay.
function bell(b, start, freq, dur, amp, decay = 6) {
  const s0 = Math.round(start * RATE), n = Math.round(dur * RATE);
  for (let i = 0; i < n && s0 + i < b.length; i++) {
    const t = i / RATE;
    const env = Math.min(1, t / 0.004) * Math.exp(-decay * t);
    b[s0 + i] += amp * env * (Math.sin(2 * Math.PI * freq * t) + 0.25 * Math.sin(4 * Math.PI * freq * t) + 0.08 * Math.sin(6 * Math.PI * freq * t));
  }
}

/// A slow pad chord with a gentle attack and release, wrapping round the loop end.
function pad(b, start, dur, midis, amp) {
  const s0 = Math.round(start * RATE), n = Math.round(dur * RATE), att = 0.9 * RATE, rel = 1.1 * RATE;
  for (let i = 0; i < n + rel; i++) {
    const t = i / RATE;
    const env = i < att ? i / att : i < n ? 1 : Math.max(0, 1 - (i - n) / rel);
    let v = 0;
    for (const m of midis) {
      const f = hz(m);
      v += Math.sin(2 * Math.PI * f * t) + 0.3 * Math.sin(2 * Math.PI * f * 1.003 * t);
    }
    b[(s0 + i) % b.length] += amp * env * v / midis.length;
  }
}

function echo(b, delaySec, feedback) {
  const d = Math.round(delaySec * RATE);
  for (let i = d; i < b.length; i++) b[i] += b[i - d] * feedback;
  for (let i = 0; i < d; i++) b[i] += b[b.length - d + i] * feedback * 0.6; // wrap so the loop is seamless
}

// ---------- Music: home (slow, warm) ----------
{
  const beat = 60 / 72, bars = 8, b = buf(bars * 4 * beat);
  const chords = [[60, 64, 67, 71], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 65]]; // Cmaj7 Am7 Fmaj7 G7
  const arp = [[72, 76, 79, 83, 79, 76, 74, 76], [69, 72, 76, 79, 76, 72, 71, 72], [65, 69, 72, 76, 72, 69, 67, 69], [67, 71, 74, 77, 74, 71, 69, 71]];
  for (let bar = 0; bar < bars; bar++) {
    const c = bar % 4, t0 = bar * 4 * beat;
    pad(b, t0, 4 * beat, chords[c], 0.22);
    bell(b, t0, hz(chords[c][0] - 12), 3, 0.18, 1.2); // soft bass
    for (let k = 0; k < 8; k++) if (bar >= 1 || k % 2 === 0) bell(b, t0 + k * beat / 2, hz(arp[c][k]), 1.2, 0.09, 4);
  }
  echo(b, beat * 0.75, 0.28);
  wav("music_home", b);
}

// ---------- Music: in game (lighter, a bit quicker) ----------
{
  const beat = 60 / 96, bars = 8, b = buf(bars * 4 * beat);
  const chords = [[62, 65, 69, 72], [55, 59, 62, 65], [60, 64, 67, 71], [57, 60, 64, 67]]; // Dm7 G7 Cmaj7 Am7
  const tune = [74, 77, 81, 77, 79, 76, 74, 72];
  for (let bar = 0; bar < bars; bar++) {
    const c = bar % 4, t0 = bar * 4 * beat;
    pad(b, t0, 4 * beat, chords[c], 0.16);
    for (let k = 0; k < 4; k++) bell(b, t0 + k * beat, hz(chords[c][0] - 24 + (k % 2 ? 7 : 0)), beat, 0.16, 5); // walking pluck bass
    for (let k = 0; k < 8; k++) {
      const note = chords[c][(k * 3) % 4] + 12;
      bell(b, t0 + k * beat / 2, hz(note), 0.6, k % 2 ? 0.05 : 0.07, 7);
    }
    if (bar % 2 === 1) tune.forEach((m, k) => bell(b, t0 + k * beat / 2, hz(m + (c === 2 ? -2 : 0)), 0.8, 0.06, 5));
  }
  echo(b, beat * 0.5, 0.22);
  wav("music_game", b);
}

// ---------- Sound effects ----------
// Recipes from the ui-sound-design skill, tuned "subtle, professional": quiet,
// short, sine or band-passed noise, exponential decays, nothing buzzy.
function bandpassNoise(b, start, dur, centre, q, vol, centreEnd = centre) {
  const s0 = Math.round(start * RATE), n = Math.round(dur * RATE);
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < n && s0 + i < b.length; i++) {
    const t = i / RATE, fc = centre * Math.pow(centreEnd / centre, t / dur);
    const w = 2 * Math.PI * fc / RATE, alpha = Math.sin(w) / (2 * q), a0 = 1 + alpha;
    const x = Math.random() * 2 - 1;
    const y = ((alpha) * x - alpha * x2 - (-2 * Math.cos(w)) * y1 - (1 - alpha) * y2) / a0;
    x2 = x1; x1 = x; y2 = y1; y1 = y;
    b[s0 + i] += vol * Math.exp(-5 * t / dur) * Math.min(1, t / 0.002) * y;
  }
}
function sweep(b, start, dur, f0, f1, vol) {
  const s0 = Math.round(start * RATE), n = Math.round(dur * RATE); let ph = 0;
  for (let i = 0; i < n; i++) { const t = i / RATE; ph += 2 * Math.PI * (f0 * Math.pow(f1 / f0, t / dur)) / RATE; b[s0 + i] += vol * Math.min(1, t / 0.004) * Math.exp(-4.6 * t / dur) * Math.sin(ph); }
}
function tone(b, start, dur, f, vol) { sweep(b, start, dur, f, f, vol); }
const NORM = 0.5; // final level: effects sit well under the music
function sfx(name, sec, draw) { const b = buf(sec); draw(b); let p = 0; for (const v of b) p = Math.max(p, Math.abs(v)); for (let i = 0; i < b.length; i++) b[i] = b[i] / (p || 1) * NORM * (sfx.level[name] ?? 1); wav("sfx_" + name, b); }
sfx.level = { tap: 0.35, toggleOn: 0.4, toggleOff: 0.4, card: 0.55, reveal: 0.6, success: 0.7, fail: 0.6, win: 0.8 };

sfx("tap", 0.07, (b) => bandpassNoise(b, 0, 0.06, 1200, 1, 1));            // soft click
sfx("toggleOn", 0.1, (b) => sweep(b, 0, 0.08, 550, 650, 1));                // minimal toggle, rising
sfx("toggleOff", 0.1, (b) => sweep(b, 0, 0.08, 650, 550, 1));               // and falling
sfx("card", 0.12, (b) => bandpassNoise(b, 0, 0.1, 2600, 1.2, 1, 900));      // papery flick
sfx("reveal", 0.09, (b) => sweep(b, 0, 0.07, 900, 480, 1));                 // bubble pop
sfx("success", 0.4, (b) => { tone(b, 0, 0.18, 1046.5, 1); tone(b, 0.09, 0.3, 1318.5, 1); }); // C6 then E6
sfx("fail", 0.35, (b) => { tone(b, 0, 0.16, 392, 1); tone(b, 0.1, 0.24, 311.1, 0.9); });      // G4 then Eb4, soft
sfx("win", 0.9, (b) => { [523.3, 659.3, 784, 1046.5].forEach((f, k) => tone(b, k * 0.09, 0.5, f, 0.8)); });
console.log("written to", out);
