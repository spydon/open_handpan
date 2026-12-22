// Builds audio.wav from the recorded D Kurd strikes in samples/ and the score in score.js.
const fs = require('fs');
const { execFileSync } = require('child_process');
const path = require('path');
const { events } = require('./score.js');
const SR = 48000, DUR = 30.0, LEN = Math.round(SR * DUR);

// Each file is one strike recorded on a Zoom H4essential, noise-reduced and cut at the onset.
function load(file) {
  const raw = execFileSync('ffmpeg', ['-loglevel', 'error', '-i', path.join(__dirname, 'samples', file), '-f', 'f32le', '-ac', '2', '-ar', String(SR), '-'], { maxBuffer: 1 << 28 });
  const x = new Float32Array(raw.buffer, raw.byteOffset, raw.length / 4), n = x.length / 2;
  const L = new Float32Array(n), R = new Float32Array(n);
  for (let i = 0; i < n; i++) { L[i] = x[i * 2]; R[i] = x[i * 2 + 1]; }
  return { L, R };
}
const S = {};
for (const f of fs.readdirSync(path.join(__dirname, 'samples')).sort()) {
  const k = f.replace(/_\d+\.flac$/, '').replace('tak', 'T');
  (S[k] ??= []).push(load(f));
}
// Harmonic cleanup: after the attack, keep only bins near the note's partials.
function fft(re, im) {
  const n = re.length;
  for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
  for (let len = 2; len <= n; len <<= 1) { const a = -2 * Math.PI / len, wr = Math.cos(a), wi = Math.sin(a);
    for (let i = 0; i < n; i += len) { let cr = 1, ci = 0; for (let k = 0; k < len / 2; k++) { const h = i + k + len / 2, vr = re[h] * cr - im[h] * ci, vi = re[h] * ci + im[h] * cr;
      re[h] = re[i + k] - vr; im[h] = im[i + k] - vi; re[i + k] += vr; im[i + k] += vi; const t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t; } } }
}
function harmonicClean(ch, f0, attack = 0.08) {
  const N = 4096, HOP = 1024, out = new Float32Array(ch.length);
  const win = Float64Array.from({ length: N }, (_, i) => Math.sqrt(.5 - .5 * Math.cos(2 * Math.PI * i / N)));
  const mask = new Float64Array(N / 2 + 1);
  for (let k = 0; k <= N / 2; k++) {
    const f = k * SR / N, h = Math.max(1, Math.round(f / f0)), d = Math.abs(f - h * f0), bw = 12 + .02 * h * f0;
    mask[k] = h <= 16 ? Math.max(0.03, Math.exp(-((d / bw) ** 2))) : 0.03;
  }
  for (let s = -N; s < ch.length; s += HOP) {
    const re = new Float64Array(N), im = new Float64Array(N);
    for (let i = 0; i < N; i++) { const j = s + i; re[i] = j >= 0 && j < ch.length ? ch[j] * win[i] : 0; }
    fft(re, im);
    const mid = (s + N / 2) / SR, mix = Math.min(1, Math.max(0, (mid - attack) / 0.08)); // 0 = keep everything
    for (let k = 0; k <= N / 2; k++) { const g = 1 - mix + mix * mask[k]; re[k] *= g; im[k] *= g; if (k && k < N / 2) { re[N - k] *= g; im[N - k] *= g; } }
    for (let i = 0; i < N; i++) im[i] = -im[i];
    fft(re, im);
    for (let i = 0; i < N; i++) { const j = s + i; if (j >= 0 && j < ch.length) out[j] += re[i] / N * win[i] * (HOP * 2 / N); }
  }
  return out;
}
const FREQ = { D3: 146.83, A3: 220, Bb3: 233.08, C4: 261.63, D4: 293.66, E4: 329.63, F4: 349.23, G4: 392, A4: 440, C5: 523.25, D5: 587.33 };

// After the attack keep only the partials of each note, which removes room noise from the long tails.
for (const [k, v] of Object.entries(S)) if (FREQ[k]) for (const s of v) { s.L = harmonicClean(s.L, FREQ[k]); s.R = harmonicClean(s.R, FREQ[k]); }
// The ding gets a gentle low shelf (+3 dB below ~180 Hz) so its fundamental carries.
for (const s of S.D3) for (const ch of [s.L, s.R]) {
  const A = Math.pow(10, 3 / 40), w = 2 * Math.PI * 180 / SR, al = Math.sin(w) / 2 * Math.SQRT2, c = Math.cos(w), sq = 2 * Math.sqrt(A) * al;
  const b0 = A * ((A + 1) - (A - 1) * c + sq), b1 = 2 * A * ((A - 1) - (A + 1) * c), b2 = A * ((A + 1) - (A - 1) * c - sq);
  const a0 = (A + 1) + (A - 1) * c + sq, a1 = -2 * ((A - 1) + (A + 1) * c), a2 = (A + 1) + (A - 1) * c - sq;
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < ch.length; i++) { const x0 = ch[i], y0 = (b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0; x2 = x1; x1 = x0; y2 = y1; y1 = y0; ch[i] = y0; }
}
// Level-match: normalise each strike's attack peak; taks sit lower.
for (const [k, v] of Object.entries(S)) for (const s of v) {
  let pk = 0; for (let i = 0; i < Math.min(s.L.length, SR * .3); i++) pk = Math.max(pk, Math.abs(s.L[i]), Math.abs(s.R[i]));
  const g = (k === 'T' ? .45 : .8) / pk; for (let i = 0; i < s.L.length; i++) { s.L[i] *= g; s.R[i] *= g; }
}

// Place the strikes, alternating between the recorded takes of each note.
const pan = { D3: 0, A3: 0, Bb3: -.3, C4: .3, D4: -.45, E4: .45, F4: -.35, G4: .35, A4: 0, T: .1 };
const L = new Float32Array(LEN), R = new Float32Array(LEN), used = {};
for (const e of events) {
  const vs = S[e.note]; used[e.note] = (used[e.note] ?? -1) + 1;
  const s = vs[used[e.note] % vs.length];
  const p = pan[e.note] ?? 0, gL = Math.min(1, 1 - p), gR = Math.min(1, 1 + p);
  const s0 = Math.round(e.t * SR), g = Math.pow(e.vel, 1.3);
  for (let i = 0; i < s.L.length && s0 + i < LEN; i++) { L[s0 + i] += s.L[i] * g * gL; R[s0 + i] += s.R[i] * g * gR; }
}

// Light stereo reverb (Freeverb) to glue the dry room recording.
function freeverb(inp, spread) {
  const cb = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map(d => ({ b: new Float32Array(Math.round((d + spread) * SR / 44100)), i: 0, s: 0 }));
  const ab = [556, 441, 341, 225].map(d => ({ b: new Float32Array(Math.round((d + spread) * SR / 44100)), i: 0 }));
  const out = new Float32Array(LEN);
  for (let n = 0; n < LEN; n++) {
    const x = inp[n] * 0.015; let y = 0;
    for (const c of cb) { const o = c.b[c.i]; c.s = o * .7 + c.s * .3; c.b[c.i] = x + c.s * .84; c.i = (c.i + 1) % c.b.length; y += o; }
    for (const a of ab) { const o = a.b[a.i]; a.b[a.i] = y + o * .5; a.i = (a.i + 1) % a.b.length; y = o - y; }
    out[n] = y;
  }
  return out;
}
const rL = freeverb(L, 0), rR = freeverb(R, 23);
const oL = new Float32Array(LEN), oR = new Float32Array(LEN); let peak = 0;
for (let i = 0; i < LEN; i++) {
  const fade = Math.min(1, (DUR - i / SR) / 1.5);
  oL[i] = (L[i] + 1.1 * rL[i]) * fade; oR[i] = (R[i] + 1.1 * rR[i]) * fade;
  peak = Math.max(peak, Math.abs(oL[i]), Math.abs(oR[i]));
}
const g = 0.89 / peak;
const out = Buffer.alloc(44 + LEN * 4);
out.write('RIFF', 0); out.writeUInt32LE(36 + LEN * 4, 4); out.write('WAVEfmt ', 8); out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20);
out.writeUInt16LE(2, 22); out.writeUInt32LE(SR, 24); out.writeUInt32LE(SR * 4, 28); out.writeUInt16LE(4, 32); out.writeUInt16LE(16, 34);
out.write('data', 36); out.writeUInt32LE(LEN * 4, 40);
for (let i = 0; i < LEN; i++) { out.writeInt16LE(Math.round(Math.tanh(oL[i] * g) * 32767), 44 + i * 4); out.writeInt16LE(Math.round(Math.tanh(oR[i] * g) * 32767), 46 + i * 4); }
fs.writeFileSync(path.join(__dirname, 'audio.wav'), out);
console.log('wrote audio.wav');
