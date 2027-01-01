"""Bande-son originale d'Island Crossing, entierement synthetisee (aucun echantillon externe).

Musiques : theme de l'aube (titre), journee, nuit, melodie d'ocarina. Ambiances et bruitages.
"""
import os
import subprocess
import sys

import numpy as np
from numba import njit
from scipy import signal

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(3)


def f(m): return 440.0 * 2 ** ((m - 69) / 12)


def env(n, a, d, s=0.0, r=0.0, hold=0.0):
    t = np.arange(n) / SR; e = np.minimum(t / max(a, 1e-4), 1.0); k = np.clip(t - a - hold, 0, None); return e * (s + (1 - s) * np.exp(-k / max(d, 1e-4)))


def fade(x, a=0.004, b=0.02):
    n = len(x); i, j = int(a * SR), int(b * SR); x = x.copy()
    if i: x[:i] *= np.linspace(0, 1, i)[(...,) + (None,) * (x.ndim - 1)]
    if j: x[-j:] *= np.linspace(1, 0, j)[(...,) + (None,) * (x.ndim - 1)]
    return x


def lp(x, fc, o=2): return signal.sosfilt(signal.butter(o, min(fc, SR * 0.45), "low", fs=SR, output="sos"), x, axis=0)


def hp(x, fc, o=2): return signal.sosfilt(signal.butter(o, fc, "high", fs=SR, output="sos"), x, axis=0)


def bp(x, a, b, o=2): return signal.sosfilt(signal.butter(o, [a, b], "band", fs=SR, output="sos"), x, axis=0)


@njit(cache=True)
def _ks(buf, n, damp, stretch):
    N = len(buf); out = np.zeros(n); p = 0; prev = 0.0
    for i in range(n):
        v = buf[p]; out[i] = v; nv = damp * ((1 - stretch) * v + stretch * prev); prev = v; buf[p] = nv; p += 1
        if p >= N: p = 0
    return out


def pluck(m, dur, bright=0.5, damp=0.996):
    """Corde pincee douce (ukulele)."""
    fr = f(m); N = max(2, int(SR / fr)); b = rng.uniform(-1, 1, N); b = np.convolve(np.r_[b, b, b], np.ones(int(2 + (1 - bright) * 9)) / int(2 + (1 - bright) * 9), "same")[N:2 * N]; x = _ks(b.astype(np.float64), int(dur * SR), damp, 0.5); x = signal.resample(x, int(len(x) * (SR / (N + 0.5)) / fr)); body = bp(x, 180, 900) * 0.5; return fade((x + body) * 0.5, 0.002, 0.05)


def kalimba(m, dur=1.6, v=1.0):
    n = int(dur * SR); t = np.arange(n) / SR; w = 2 * np.pi * f(m); x = np.sin(w * t) * np.exp(-t * 2.9) + 0.22 * np.sin(w * 2.0 * t) * np.exp(-t * 5) + 0.16 * np.sin(w * 5.42 * t) * np.exp(-t * 17) + 0.07 * np.sin(w * 8.2 * t) * np.exp(-t * 30); k = rng.normal(size=n) * np.exp(-t * 240) * 0.10; return fade(x * 0.6 * v + lp(k, 3500), 0.002, 0.08)


def musicbox(m, dur=2.6, v=1.0):
    n = int(dur * SR); t = np.arange(n) / SR; w = 2 * np.pi * f(m); x = np.sin(w * t) * np.exp(-t * 1.6) + 0.35 * np.sin(w * 3.0 * t + 0.3) * np.exp(-t * 4.2) + 0.12 * np.sin(w * 6.3 * t) * np.exp(-t * 9); return fade(x * 0.42 * v, 0.002, 0.15)


def epiano(m, dur, v=1.0):
    n = int(dur * SR); t = np.arange(n) / SR; w = 2 * np.pi * f(m); md = np.sin(w * t) * (0.9 * np.exp(-t * 2.4) + 0.12); x = np.sin(w * t + md) * np.exp(-t * 0.95); x += 0.12 * np.sin(w * 4 * t) * np.exp(-t * 11); return fade(lp(x, 2600) * 0.34 * v, 0.006, 0.12)


def pad(ms, dur, v=1.0, bright=900):
    n = int(dur * SR); t = np.arange(n) / SR; L, R = np.zeros(n), np.zeros(n)
    for m in ms:
        for d, p in ((-0.055, 0.25), (0.0, 0.5), (0.06, 0.75)):
            w = 2 * np.pi * f(m + d); ph = rng.uniform(0, 6.28); s = sum(np.sin(w * h * t + ph * h) / h ** 1.55 for h in range(1, 7)); L += s * (1 - p); R += s * p
    e = np.minimum(t / 0.9, 1) * np.minimum((dur - t) / 0.9, 1).clip(0); x = np.stack([L, R], 1) * e[:, None]; return lp(x, bright) * 0.052 * v


def bass(m, dur, v=1.0):
    n = int(dur * SR); t = np.arange(n) / SR; w = 2 * np.pi * f(m); x = np.sin(w * t) + 0.30 * np.sin(2 * w * t) * np.exp(-t * 5) + 0.10 * np.sin(3 * w * t) * np.exp(-t * 9); return fade(x * np.exp(-t * 1.5) * 0.5 * v, 0.008, 0.06)


def flute(m, dur, v=1.0, vib=5.0, breath=0.05, glide=None):
    n = int(dur * SR); t = np.arange(n) / SR; vibr = 0.0045 * np.sin(2 * np.pi * vib * t) * np.clip((t - 0.18) * 4, 0, 1); fr = f(m) * (1 + vibr)
    if glide: fr = fr * (1 + (f(glide) / f(m) - 1) * np.exp(-t * 26))
    ph = 2 * np.pi * np.cumsum(fr) / SR; x = np.sin(ph) + 0.16 * np.sin(2 * ph) + 0.10 * np.sin(3 * ph); nz = bp(rng.normal(size=n), f(m) * 0.9, min(f(m) * 2.4, 12000)) * breath * 4; e = np.minimum(t / 0.05, 1) * np.minimum((dur - t) / 0.09, 1).clip(0); return (x * 0.30 + nz) * e * v


def strings(m, dur, v=1.0): return pad([m], dur, v * 1.6, 1500)


class Mix:
    def __init__(self, dur): self.x = np.zeros((int(dur * SR) + SR * 6, 2)); self.wet = np.zeros_like(self.x); self.dur = dur

    def add(self, s, t, g=1.0, pan=0.0, send=0.25):
        i = int(t * SR); s = np.stack([s * np.sqrt(0.5 * (1 - pan)) * 1.414, s * np.sqrt(0.5 * (1 + pan)) * 1.414], 1) if s.ndim == 1 else s; n = min(len(s), len(self.x) - i)
        if n > 0: self.x[i:i + n] += s[:n] * g; self.wet[i:i + n] += s[:n] * g * send

    def render(self, rt=1.7, loop=True, peak=0.80, wetg=0.9):
        n = int(rt * 1.6 * SR); t = np.arange(n) / SR; r2 = np.random.default_rng(9); ir = r2.normal(size=(n, 2)) * np.exp(-t * 6.9 / rt)[:, None]; ir = lp(hp(ir, 220), 5200); ir[:int(0.012 * SR)] *= 0.2; ir /= np.sqrt((ir ** 2).sum(0)); w = np.stack([signal.fftconvolve(self.wet[:, c], ir[:, c]) for c in (0, 1)], 1)[:len(self.x)]
        y = self.x + w * wetg; N = int(self.dur * SR)
        if loop:                                                   # la queue de reverberation revient au debut : boucle sans couture
            tail = y[N:]; y = y[:N].copy(); k = min(len(tail), N); y[:k] += tail[:k]
        y = hp(y, 32); y = np.tanh(y / (np.abs(y).max() + 1e-9) * 1.15) / np.tanh(1.15); return y * peak


def write(name, x, q=4, mono=False):
    from scipy.io import wavfile
    x = np.asarray(x)
    if mono and x.ndim == 2: x = x.mean(1)
    wav = f"/tmp/_{name}.wav"; wavfile.write(wav, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16)); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), os.path.join(OUT, name + ".ogg")], check=True); os.remove(wav)


def norm(x, p=0.8): return x / (np.abs(x).max() + 1e-9) * p


# --------------------------------------------------------------------------- musiques
def seq(bars):
    """[[(note, duree), ...], ...] -> liste (temps, note, duree) ; None = silence."""
    out, t = [], 0.0
    for b in bars:
        for m, d in b:
            if m is not None: out.append((t, m, d))
            t += d
    return out


def music_day():
    bpm = 92; B = 60 / bpm; CH = [(41, (57, 60, 64, 67)), (45, (55, 60, 64, 67)), (46, (57, 58, 62, 65)), (48, (55, 58, 60, 64)), (41, (57, 60, 64, 67)), (38, (57, 60, 62, 65)), (43, (58, 62, 65, 67)), (48, (55, 58, 60, 64)),
                                  (46, (57, 58, 62, 65)), (46, (55, 60, 64, 67)), (45, (55, 60, 64, 67)), (38, (57, 60, 62, 65)), (43, (58, 62, 65, 67)), (48, (55, 58, 60, 64)), (41, (57, 60, 64, 65)), (41, (57, 60, 63, 65)),
                                  (46, (57, 58, 62, 65)), (46, (55, 58, 61, 65)), (45, (57, 60, 65, 67)), (38, (54, 60, 62, 66)), (43, (58, 62, 65, 67)), (48, (55, 58, 60, 64)), (41, (57, 60, 64, 67)), (48, (55, 58, 60, 65))]
    mel = seq([[(72, 1.5), (69, .5), (72, 1), (76, 1)], [(74, 1.5), (72, .5), (69, 2)], [(70, 1), (74, 1), (77, 1), (76, .5), (74, .5)], [(72, 3), (67, 1)], [(69, 1.5), (72, .5), (77, 1), (76, 1)], [(74, 1.5), (77, .5), (81, 2)], [(79, 1), (77, .5), (74, .5), (70, 1), (74, 1)], [(72, 3), (None, 1)],
               [(74, 1), (77, 1), (81, 1.5), (79, .5)], [(79, 1), (76, 1), (72, 2)], [(72, 1), (76, 1), (79, 1.5), (77, .5)], [(77, 1), (74, 1), (69, 2)], [(70, 1), (74, 1), (77, 1), (81, 1)], [(79, 1.5), (77, .5), (76, 1), (74, 1)], [(72, 2), (69, 1), (72, 1)], [(75, 2), (74, 1), (72, 1)],
               [(74, 1.5), (77, .5), (81, 1), (82, 1)], [(73, 1.5), (77, .5), (79, 2)], [(81, 1), (77, 1), (72, 1.5), (74, .5)], [(78, 1), (81, 1), (84, 1), (81, 1)], [(82, 1), (81, .5), (79, .5), (74, 1), (77, 1)], [(76, 1), (79, 1), (82, 1), (79, 1)], [(81, 2), (77, 1), (72, 1)], [(77, 1), (74, 1), (72, 2)]])
    M = Mix(len(CH) * 4 * B); pat = [(0, 0), (.5, 2), (1, 1), (1.5, 3), (2, 2), (2.5, 1), (3, 3), (3.5, 2)]
    for i, (bs, ch) in enumerate(CH):
        t0 = i * 4 * B; M.add(bass(bs, 1.9 * B, 0.95), t0, 0.62, 0, 0.05); M.add(bass(bs + (7 if i % 2 else 12), 1.2 * B, 0.7), t0 + 2 * B + (0.5 * B if i % 4 == 3 else 0), 0.5, 0, 0.05)
        for q, k in pat: M.add(pluck(ch[k] + (0 if q % 2 else 0), 1.5, 0.45), t0 + (q + (0.06 if q % 1 else 0)) * B + rng.uniform(0, 0.008), 0.30 * (1.0 if q in (0, 2) else 0.72), -0.32, 0.30)
        M.add(pad(ch, 4 * B + 0.8, 0.8, 1100), t0, 0.62, 0, 0.5)
        for q in range(8):                                          # maracas legere et tapotement
            n = int(0.09 * SR); s = hp(rng.normal(size=n), 5200) * np.exp(-np.arange(n) / SR * (55 if q % 2 else 85)); M.add(s, t0 + (q * .5 + (0.05 if q % 2 else 0)) * B, 0.050 if q % 2 else 0.028, 0.35, 0.12)
        for q in (1, 3): n = int(0.10 * SR); s = bp(rng.normal(size=n), 900, 2600) * np.exp(-np.arange(n) / SR * 60); M.add(s, t0 + q * B, 0.10, 0.12, 0.25)
        for q in (0, 2.5): n = int(0.16 * SR); tt = np.arange(n) / SR; M.add(np.sin(2 * np.pi * (52 * tt + 26 * (1 - np.exp(-tt * 34)) / 34 * 34 / 10)) * np.exp(-tt * 22), t0 + q * B, 0.20, 0, 0.02)
    for t, m, d in mel:
        v = 0.95 if t % 4 == 0 else 0.82; M.add(kalimba(m, 1.9, v), t * B + rng.uniform(0, 0.010), 0.44, 0.16, 0.42)
        if 32 <= t < 64: M.add(flute(m, d * B * 0.95, 0.55, breath=0.03), t * B, 0.20, -0.12, 0.55)
        if t >= 64 and d >= 1: M.add(musicbox(m + 12, 1.8, 0.7), t * B, 0.16, 0.45, 0.6)
    return M.render(1.6)


def music_night():
    bpm = 63; B = 60 / bpm; CH = [(38, (57, 61, 64, 66)), (47, (57, 61, 62, 66)), (43, (55, 59, 62, 66)), (45, (57, 61, 64, 66)), (42, (57, 62, 64, 66)), (43, (55, 59, 62, 69)), (40, (55, 59, 62, 66)), (45, (55, 59, 62, 64)), (43, (55, 59, 62, 66)), (42, (57, 61, 64, 69)), (40, (55, 59, 62, 67)), (38, (57, 62, 66, 69)), (43, (55, 59, 62, 66)), (43, (55, 58, 62, 64)), (38, (57, 61, 64, 66)), (45, (55, 59, 62, 64))]
    mel = seq([[(78, 2), (76, 1), (73, 1)], [(74, 3), (None, 1)], [(71, 1), (74, 1), (78, 2)], [(76, 3), (None, 1)], [(78, 1), (81, 1), (83, 2)], [(81, 1.5), (78, .5), (74, 2)], [(76, 1), (79, 1), (78, 1), (74, 1)], [(76, 3), (None, 1)], [(79, 2), (78, 1), (74, 1)], [(73, 1), (76, 1), (81, 2)], [(79, 1), (78, 1), (76, 1), (74, 1)], [(74, 3), (69, 1)], [(71, 1), (74, 1), (79, 2)], [(78, 1), (74, 1), (70, 2)], [(69, 1), (74, 1), (78, 2)], [(76, 2), (None, 2)]])
    M = Mix(len(CH) * 4 * B)
    for i, (bs, ch) in enumerate(CH):
        t0 = i * 4 * B; M.add(pad(ch, 4 * B + 1.6, 1.0, 780), t0, 0.95, 0, 0.55); M.add(bass(bs, 3.4 * B, 0.7), t0, 0.40, 0, 0.12)
        for q, k in ((0, 0), (1, 1), (1.5, 2), (2.5, 3), (3, 2)): M.add(epiano(ch[k], 2.4, 0.8), t0 + q * B + rng.uniform(0, 0.02), 0.30, -0.22, 0.5)
    for t, m, d in mel: M.add(musicbox(m, 3.0, 0.9), t * B + rng.uniform(0, 0.018), 0.34, 0.2, 0.75); M.add(musicbox(m + 12, 2.0, 0.4), t * B + 0.012, 0.09, 0.4, 0.9)
    return M.render(2.7, peak=0.72)


THEME = [[(71, 1), (74, 1), (79, 1)], [(78, 2), (74, 1)], [(76, 1), (79, 1), (83, 1)], [(81, 3)], [(79, 1), (78, 1), (76, 1)], [(74, 2), (71, 1)], [(72, 1), (76, 1), (69, 1)], [(74, 3)],
         [(71, 1), (74, 1), (79, 1)], [(78, 1), (75, 1), (78, 1)], [(79, 1), (83, 1), (88, 1)], [(87, 1.5), (84, 1.5)], [(83, 1), (79, 1), (74, 1)], [(76, 1), (79, 1), (81, 1)], [(78, 1.5), (76, .5), (78, 1)], [(79, 3)]]


def music_title():
    bpm = 108; B = 60 / bpm; CH = [(43, (59, 62, 67)), (47, (57, 62, 66)), (48, (60, 64, 67)), (50, (57, 62, 66)), (40, (59, 64, 67)), (47, (57, 62, 66)), (45, (60, 64, 69)), (50, (57, 60, 66)), (43, (59, 62, 67)), (47, (57, 59, 63)), (40, (59, 64, 67)), (48, (57, 60, 63)), (50, (59, 62, 67)), (40, (59, 64, 67)), (45, (57, 60, 66)), (43, (59, 62, 67))]
    M = Mix(32 * 3 * B)
    for r in range(2):
        o = r * 16 * 3 * B
        for i, (bs, ch) in enumerate(CH):
            t0 = o + i * 3 * B; M.add(pad([x for x in ch] + ([ch[0] + 12] if r else []), 3 * B + 1.0, 1.0, 1000 + 500 * r), t0, 0.80, 0, 0.55); M.add(bass(bs, 2.5 * B, 0.8), t0, 0.42, 0, 0.08)
            for q, k in ((1, 1), (2, 2)): M.add(pluck(ch[k], 1.4, 0.5), t0 + q * B, 0.24, -0.3, 0.35); M.add(pluck(ch[0], 1.4, 0.5), t0 + q * B + 0.012, 0.17, -0.25, 0.35)
            if r: [M.add(kalimba(ch[(q + i) % 3] + 12, 1.2, 0.6), t0 + (q * .5 + .5) * B, 0.13, 0.42, 0.5) for q in range(5)]
        for t, m, d in seq(THEME):
            if r == 0: M.add(musicbox(m, 2.6, 0.95), o + t * B, 0.40, 0.12, 0.6)
            else: M.add(flute(m, d * B * 0.97, 0.9, breath=0.035), o + t * B, 0.30, 0.05, 0.5); M.add(musicbox(m + 12, 1.8, 0.5), o + t * B, 0.13, 0.35, 0.7)
    return M.render(2.1)


def ocarina():
    B = 60 / 84; M = Mix(16 * 3 * B + 3.0)
    prev = None
    for t, m, d in seq(THEME): M.add(flute(m - 5, d * B * 0.96, 0.95, 4.6, 0.055, None if prev is None else prev - 5), t * B, 0.6, 0, 0.35); prev = m
    return M.render(1.5, True, 0.7)


# --------------------------------------------------------------------------- ambiances
def loopable(x, xf=1.5):
    n = int(xf * SR); a = np.linspace(0, 1, n)[:, None] if x.ndim == 2 else np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(a) + x[-n:] * np.sqrt(1 - a); return y


def waves(dur=22):
    n = int((dur + 1.5) * SR); t = np.arange(n) / SR; out = np.zeros((n, 2))
    for c in (0, 1):
        nz = rng.normal(size=n); low = lp(nz, 420) * 2.2; hi = bp(nz, 700, 5200)
        e = np.zeros(n)
        for k, (p, w) in enumerate(((7.4, 1.0), (11.2, 0.7))): ph = (t / p + 0.13 * c + 0.4 * k) % 1.0; e += w * np.where(ph < 0.36, (ph / 0.36) ** 2.0, np.exp(-(ph - 0.36) * 5.2))
        out[:, c] = low * (0.20 + 0.32 * e) + hi * (0.02 + 0.22 * e ** 1.6)
    return norm(loopable(out), 0.6)


def birds(dur=26):
    n = int((dur + 1.5) * SR); x = np.zeros((n, 2)); r = np.random.default_rng(21)

    def chirp(f0, f1, d, tr=0, dep=0): t = np.arange(int(d * SR)) / SR; fr = np.interp(t / d, [0, 0.5, 1], [f0, (f0 + f1) / 2 * 1.06, f1]) * (1 + dep * np.sin(2 * np.pi * tr * t)); return np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.8

    def put(s, t, p, g): i = int(t * SR); k = min(len(s), n - i); x[i:i + k, 0] += s[:k] * g * (1 - p); x[i:i + k, 1] += s[:k] * g * p
    t = 0.4
    while t < dur - 1.5:
        kind = r.integers(4); p, g = r.uniform(0.12, 0.88), r.uniform(0.25, 0.8)
        if kind == 0: [put(chirp(b, b * 0.84, 0.10), t + i * 0.16, p, g * 0.7) for b in [r.uniform(2600, 3400)] for i in range(int(r.integers(2, 5)))]
        elif kind == 1: put(chirp(r.uniform(2100, 2600), r.uniform(3000, 3600), 0.30, 28, 0.04), t, p, g * 0.6); put(chirp(3300, 2500, 0.18), t + 0.36, p, g * 0.5)
        elif kind == 2: [put(chirp(b * (1 + 0.12 * (i % 2)), b * (1.05 + 0.12 * (i % 2)), 0.07), t + i * 0.095, p, g * 0.45) for b in [r.uniform(3400, 4300)] for i in range(int(r.integers(4, 9)))]
        else: put(chirp(1250, 1080, 0.24), t, p, g * 0.55); put(chirp(1010, 950, 0.34), t + 0.34, p, g * 0.55)        # petit "cou-cou" lointain
        t += r.uniform(0.7, 2.4)
    d = np.zeros_like(x); k = int(0.21 * SR); d[k:] = lp(x[:-k][:, ::-1], 2600) * 0.32; nz = bp(rng.normal(size=(n, 2)), 300, 1200) * 0.010; return norm(loopable(x + d + nz), 0.5)


def crickets(dur=14):
    n = int((dur + 1.5) * SR); t = np.arange(n) / SR; x = np.zeros((n, 2))
    for fr, rate, p, g, o in ((4150, 2.1, 0.25, 0.7, 0.0), (4620, 1.55, 0.75, 0.55, 0.3), (3820, 2.7, 0.55, 0.35, 0.6)):
        ph = (t * rate + o) % 1.0; e = np.where(ph < 0.42, np.sin(np.pi * ph / 0.42), 0) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 31 * t))) ; s = lp(np.sin(2 * np.pi * fr * t) * e, 7000) * g; x[:, 0] += s * (1 - p); x[:, 1] += s * p
    nz = lp(rng.normal(size=(n, 2)), 500) * 0.10; return norm(loopable(x * 0.5 + nz), 0.32)


def water_loop(dur, a, b, bub, g):
    n = int((dur + 1.0) * SR); x = bp(rng.normal(size=(n, 2)), a, b); r = np.random.default_rng(31)
    for _ in range(int(bub * dur)):
        i = r.integers(0, n - 4000); d = int(r.uniform(0.02, 0.07) * SR); t = np.arange(d) / SR; f0 = r.uniform(400, 1500); s = np.sin(2 * np.pi * (f0 * t + f0 * 3 * t * t)) * np.exp(-t * 60) * r.uniform(0.3, 1.4); p = r.uniform(); x[i:i + d, 0] += s * p; x[i:i + d, 1] += s * (1 - p)
    return norm(loopable(x, 1.0), g)


def fire(dur=9):
    n = int((dur + 1.0) * SR); x = lp(rng.normal(size=n), 260) * 0.9; r = np.random.default_rng(41)
    for _ in range(int(15 * dur)): i = r.integers(0, n - 3000); d = int(r.uniform(0.002, 0.018) * SR); x[i:i + d] += bp(rng.normal(size=max(d, 40)), 900, 7000)[:d] * np.exp(-np.arange(d) / d * 4) * r.uniform(0.5, 3.0)
    return norm(loopable(x, 1.0), 0.5)


def lava(dur=12):
    """La coulee du volcan : un grondement sourd, de grosses bulles qui montent et eclatent, et la croute qui craque."""
    n = int((dur + 1.2) * SR); r = np.random.default_rng(57); t = np.arange(n) / SR
    x = np.stack([lp(r.normal(size=n), 95, 3) * 5.5 * (0.75 + 0.25 * np.sin(2 * np.pi * t / 5.3 + k)) for k in (0.0, 1.1)], 1)
    for _ in range(int(3.4 * dur)):                      # « blop » : une note grave qui remonte d'un coup, puis l'eclat
        d = r.uniform(0.09, 0.26); m = int(d * SR); i = int(r.uniform(0, dur) * SR); u = np.arange(m) / m; f0 = r.uniform(62, 150)
        fr = f0 * (1 + 1.5 * u ** 2.2); b = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.sin(np.pi * u ** 0.7) ** 1.3 * r.uniform(0.35, 1.0)
        e = bp(r.normal(size=m), 300, 1500) * np.exp(-np.abs(u - 0.93) * 34) * 0.9 * r.uniform(0.2, 0.8); p = r.uniform(0.2, 0.8); m = min(m, n - i); x[i:i + m, 0] += (b + e)[:m] * (1 - p) * 1.5; x[i:i + m, 1] += (b + e)[:m] * p * 1.5
    for _ in range(int(9 * dur)): i = int(r.integers(0, n - 3000)); d = int(r.uniform(0.001, 0.008) * SR) + 40; x[i:i + d] += (bp(r.normal(size=d), 1200, 6000) * np.exp(-np.arange(d) / d * 5) * r.uniform(0.15, 0.8))[:, None]
    return norm(loopable(x, 1.0), 0.55)


# --------------------------------------------------------------------------- bruitages
def step(kind, k):
    r = np.random.default_rng(k * 17 + len(kind)); n = int(0.17 * SR); t = np.arange(n) / SR; nz = r.normal(size=n)
    if kind == "herbe": x = bp(nz, 700 + 90 * k, 3600) * (np.exp(-t * 42) + 0.5 * np.exp(-((t - 0.045) * 60) ** 2)); x += lp(nz, 200) * np.exp(-t * 50) * 0.9
    elif kind == "sable": x = bp(nz, 1500, 6500) * np.sin(np.pi * np.clip(t / 0.13, 0, 1)) ** 1.4 * 0.6; x += lp(nz, 240) * np.exp(-t * 45) * 0.8
    elif kind == "terre": x = bp(nz, 260, 1500 + 120 * k) * np.exp(-t * 58) + 0.5 * lp(nz, 170) * np.exp(-t * 40)
    elif kind == "bois": f0 = 175 + 22 * k; x = np.sin(2 * np.pi * f0 * t) * np.exp(-t * 38) * 0.8 + np.sin(2 * np.pi * f0 * 2.72 * t) * np.exp(-t * 60) * 0.35 + bp(nz, 800, 2800) * np.exp(-t * 120) * 0.35
    elif kind == "pierre": x = bp(nz, 1800, 5200) * np.exp(-t * 120) + np.sin(2 * np.pi * (520 + 40 * k) * t) * np.exp(-t * 95) * 0.3
    else: x = bp(nz, 500, 3200) * np.exp(-t * 20) * 0.7 + np.sin(2 * np.pi * (420 * t + 900 * t * t)) * np.exp(-t * 28) * 0.4
    return fade(norm(x, 0.5), 0.002, 0.03)


def bell_run(notes, gap, d=1.2, inst=None, tail=0.8):
    inst = inst or musicbox; M = Mix(len(notes) * gap + d + tail)
    for i, m in enumerate(notes): [M.add(inst(q, d + 0.6), i * gap, 0.5, 0.0, 0.45) for q in (m if isinstance(m, (list, tuple)) else [m])]
    return M.render(1.2, False, 0.72)[:int((len(notes) * gap + d + tail) * SR)]


def sfx():
    S = {}
    for k in ("herbe", "sable", "terre", "bois", "pierre", "eau"):
        for i in range(3): S[f"pas_{k}_{i + 1}"] = step(k, i)
    t = lambda d: np.arange(int(d * SR)) / SR
    x = t(0.22); S["prendre"] = fade(np.sin(2 * np.pi * (520 * x + 1500 * x * x)) * np.exp(-x * 13) * 0.6 + 0.3 * np.sin(2 * np.pi * (1040 * x + 3000 * x * x)) * np.exp(-x * 18))
    S["cueillir"] = fade(norm(bp(rng.normal(size=len(t(0.13))), 1800, 6000) * np.exp(-t(0.13) * 40), 0.35) + 0.0); y = np.zeros(int(0.42 * SR)); y[:len(S["cueillir"])] += S["cueillir"]; i = int(0.05 * SR); y[i:i + len(S["prendre"])] += S["prendre"] * 0.8; S["cueillir"] = fade(y)
    x = t(0.95); e = np.sin(np.pi * np.clip(x / 0.9, 0, 1)) ** 0.7 * (0.55 + 0.45 * np.sin(2 * np.pi * 9 * x) ** 2); S["arbre"] = fade(norm(bp(rng.normal(size=len(x)), 1400, 7500) * e, 0.55))
    x = t(0.20); S["chute"] = fade(norm(np.sin(2 * np.pi * (165 * x - 180 * x * x)) * np.exp(-x * 24) + lp(rng.normal(size=len(x)), 900) * np.exp(-x * 70) * 0.7, 0.7))
    x = t(0.24); S["saut"] = fade(np.sin(2 * np.pi * (260 * x + 620 * x * x)) * np.exp(-x * 9) * np.minimum(x * 60, 1) * 0.42)
    x = t(0.07); S["ui_clic"] = fade(np.sin(2 * np.pi * 880 * x) * np.exp(-x * 75) * 0.5 + np.sin(2 * np.pi * 1760 * x) * np.exp(-x * 110) * 0.2)
    S["ui_ouvrir"] = bell_run([76, 81], 0.055, 0.35, kalimba, 0.15); S["ui_fermer"] = bell_run([79, 74], 0.055, 0.3, kalimba, 0.12); S["ui_valider"] = bell_run([72, 79, 84], 0.07, 0.6, kalimba, 0.3); S["refus"] = bell_run([65, 62], 0.11, 0.35, kalimba, 0.15)
    S["coeur"] = bell_run([76, 80, 83, 88], 0.085, 0.9); S["quete"] = bell_run([67, 71, 74, 79, (83, 79), (86, 79)], 0.12, 1.5); S["cadeau"] = bell_run([(72, 76), (79, 84)], 0.14, 1.0)
    x = t(0.55); cr = bp(rng.normal(size=len(x)), 300, 1300) * (np.exp(-((x - 0.10) * 16) ** 2) * 0.4); S["porte"] = fade(norm(cr + np.where(x > 0.30, np.sin(2 * np.pi * 120 * x) * np.exp(-(x - 0.30).clip(0) * 30), 0) * 0.8 + np.where(x > 0.30, bp(rng.normal(size=len(x)), 500, 2500) * np.exp(-(x - 0.30).clip(0) * 60), 0) * 0.35, 0.6))
    M = Mix(5.2)
    for i, m in enumerate((55, 62, 67, 71, 74, 79, 83, 86, 91, 95)): M.add(musicbox(m, 3.2), 0.12 * i ** 1.08, 0.34, -0.4 + 0.09 * i, 0.8)
    M.add(pad((55, 62, 67, 71, 74), 4.8, 1.3, 1800), 0.2, 1.0, 0, 0.6); S["magie"] = M.render(2.6, False, 0.8)[:int(5.6 * SR)]
    x = t(0.34); S["manger"] = fade(norm(bp(rng.normal(size=len(x)), 900, 4500) * (np.exp(-((x - 0.03) * 60) ** 2) + 0.8 * np.exp(-((x - 0.17) * 60) ** 2) + 0.6 * np.exp(-((x - 0.29) * 60) ** 2)), 0.5))
    x = t(0.5); S["plouf"] = fade(norm(bp(rng.normal(size=len(x)), 350, 3800) * np.exp(-x * 10) + np.sin(2 * np.pi * (300 * x + 700 * x * x)) * np.exp(-x * 12) * 0.5, 0.55))
    x = t(0.16); S["photo"] = fade(norm(hp(rng.normal(size=len(x)), 2500) * (np.exp(-x * 160) + 0.8 * np.exp(-(((x - 0.075) * 200).clip(0))) * (x > 0.075)), 0.5)); S["dodo"] = bell_run([79, 76, 72, 67], 0.30, 2.0)
    # voix : syllabes douces, entre fredonnement et ocarina, a hauteur variable en jeu
    vow = [(700, 1150), (420, 850), (320, 2100), (460, 1750), (560, 950), (380, 1900), (620, 1400), (300, 800)]
    for i, (f1, f2) in enumerate(vow):
        d = 0.115; x = t(d); f0 = 285 * (1 + 0.05 * np.sin(np.pi * x / d)); ph = 2 * np.pi * np.cumsum(f0) / SR; src = sum(np.sin(ph * h) / h ** 1.1 for h in range(1, 16)); a = signal.sosfilt(signal.butter(1, [f1 * 0.78, f1 * 1.28], "band", fs=SR, output="sos"), src) + 0.55 * signal.sosfilt(signal.butter(1, [f2 * 0.85, f2 * 1.18], "band", fs=SR, output="sos"), src) + 0.30 * np.sin(ph)
        S[f"voix_{i + 1}"] = fade(norm(a * np.sin(np.pi * np.clip(x / d, 0, 1)) ** 0.55, 0.5), 0.006, 0.02)
    return S


def sfx2():
    """Bruits des outils, de la construction, de la peche, des commerces et du temps qu'il fait."""
    S = {}; t = lambda d: np.arange(int(d * SR)) / SR; nz = lambda x: rng.normal(size=len(x))
    knock = lambda x, f0, k: np.sin(2 * np.pi * f0 * x) * np.exp(-x * k)
    x = t(0.30); S["hache"] = fade(norm(knock(x, 205, 30) + 0.6 * knock(x, 560, 55) + bp(nz(x), 700, 3400) * np.exp(-x * 75) * 0.9 + bp(nz(x), 1500, 5000) * np.exp(-((x - 0.10) * 40) ** 2) * 0.12, 0.75))
    x = t(0.45); S["pioche"] = fade(norm(knock(x, 1850, 14) * 0.30 + knock(x, 2960, 20) * 0.20 + knock(x, 330, 45) * 0.7 + bp(nz(x), 1800, 6500) * np.exp(-x * 60) * 0.8 + bp(nz(x), 700, 2600) * np.exp(-((x - 0.13) * 26) ** 2) * 0.16, 0.7))
    x = t(0.26); S["marteau"] = fade(norm(knock(x, 420, 38) + 0.5 * knock(x, 1130, 48) + bp(nz(x), 900, 3800) * np.exp(-x * 110) * 0.7, 0.7))
    x = t(0.24); S["poser"] = fade(norm(knock(x, 190 , 26) + 0.45 * knock(x, 470, 45) + lp(nz(x), 1100) * np.exp(-x * 65) * 0.6, 0.62)); S["ranger"] = bell_run([79, 72], 0.06, 0.25, kalimba, 0.1); S["tourner"] = fade(norm(knock(t(0.09), 640, 60) + 0.4 * knock(t(0.09), 1280, 80), 0.35))
    x = t(0.42); S["creuser"] = fade(norm(bp(nz(x), 300, 1900) * (np.exp(-((x - 0.06) * 22) ** 2) + 0.7 * np.exp(-((x - 0.25) * 17) ** 2)) + knock(x, 120, 22) * 0.4, 0.6))
    x = t(0.16); S["pinceau"] = fade(norm(bp(nz(x), 1100, 4200) * np.sin(np.pi * x / 0.16) ** 1.3 + knock(x, 230, 40) * 0.35, 0.34)); x = t(0.5); S["terrain"] = fade(norm(lp(nz(x), 420) * np.sin(np.pi * x / 0.5) ** 1.2 + bp(nz(x), 500, 1600) * np.sin(np.pi * x / 0.5) ** 2 * 0.25, 0.6))
    x = t(1.0); dr = sum(np.sin(2 * np.pi * (rng.uniform(700, 1700) * (x - a) + 900 * (x - a) ** 2)) * np.exp(-(x - a).clip(0) * 55) * (x > a) for a in rng.uniform(0.05, 0.85, 16)); S["arroser"] = fade(norm(bp(nz(x), 1600, 6500) * np.sin(np.pi * x) ** 0.6 * 0.55 + dr * 0.35, 0.5))
    x = t(0.30); S["semer"] = fade(norm(sum(bp(nz(x), 2200, 7000) * np.exp(-((x - a) * 190) ** 2) for a in (0.03, 0.08, 0.12, 0.18, 0.23)), 0.4)); S["recolter"] = bell_run([74, 79, 83], 0.05, 0.5, kalimba, 0.2)
    x = t(0.38); S["lancer"] = fade(norm(bp(nz(x), 700, 4200) * np.sin(np.pi * np.clip(x / 0.3, 0, 1)) ** 2.2 + 0.0, 0.40)); x = t(0.42); S["filet"] = fade(norm(bp(nz(x), 500, 2900) * np.sin(np.pi * np.clip(x / 0.34, 0, 1)) ** 2.6, 0.48))
    x = t(0.24); S["bouchon"] = fade(norm(np.sin(2 * np.pi * (520 * x + 800 * x * x)) * np.exp(-x * 18) + bp(nz(x), 600, 2600) * np.exp(-x * 30) * 0.4, 0.42)); x = t(0.60); ck = sum(knock((x - a).clip(0), 1500 + 130 * (i % 3), 160) * (x > a) for i, a in enumerate(np.arange(0.0, 0.56, 0.042))); S["moulinet"] = fade(norm(ck + bp(nz(x), 2500, 7000) * 0.02, 0.40))
    S["prise"] = bell_run([67, 72, 76, 79, 84], 0.075, 1.1); S["rate"] = bell_run([69, 65, 60], 0.13, 0.5, kalimba, 0.2); S["songes"] = bell_run([88, 93], 0.05, 0.7, musicbox, 0.3); S["niveau"] = bell_run([60, 64, 67, 72, (76, 72), (79, 76), (84, 79, 72)], 0.105, 2.0)
    S["succes"] = bell_run([72, 76, 79, (84, 76), (88, 79)], 0.09, 1.4); S["message"] = bell_run([84, 88, 84], 0.09, 0.6, musicbox, 0.3); S["depart"] = bell_run([(60, 67), (64, 72), (67, 76)], 0.16, 1.2, epiano, 0.6); S["tic"] = fade(norm(knock(t(0.06), 1400, 90), 0.4)); S["gong"] = bell_run([(48, 55, 60, 67)], 0.1, 3.0, musicbox, 1.0)
    x = t(2.6); S["tonnerre"] = fade(norm(lp(nz(x), 150) * (np.exp(-((x - 0.25) * 3.2) ** 2) + 0.7 * np.exp(-((x - 0.95) * 2.0) ** 2) + 0.4 * np.exp(-((x - 1.7) * 1.8) ** 2)) + bp(nz(x), 150, 700) * np.exp(-((x - 0.16) * 9) ** 2) * 0.35, 0.75), 0.02, 0.5)
    x = t(0.9); ap = sum(bp(nz(x), 900, 3200) * np.exp(-(x - a).clip(0) * 90) * (x > a) * rng.uniform(0.5, 1) for a in np.sort(rng.uniform(0.0, 0.75, 26))); S["bravo"] = fade(norm(ap, 0.45), 0.004, 0.12); x = t(0.7); S["bulle"] = fade(norm(sum(np.sin(2 * np.pi * (f_ * (x - a) + 1400 * (x - a) ** 2)) * np.exp(-(x - a).clip(0) * 26) * (x > a) for a, f_ in ((0.0, 420), (0.14, 560), (0.25, 480), (0.40, 690))), 0.4))
    x = t(1.1); S["train"] = fade(norm((np.sin(2 * np.pi * 523 * x) + np.sin(2 * np.pi * 659 * x) + 0.8 * np.sin(2 * np.pi * 784 * x)) * np.sin(np.pi * np.clip(x / 1.0, 0, 1)) ** 0.5 * 0.4 + bp(nz(x), 1500, 5000) * 0.10 * np.sin(np.pi * np.clip(x / 1.0, 0, 1)), 0.45), 0.02, 0.2)
    return S


def sfx3():
    """Rame, fusee, feu d'artifice, cloche de visite, declic d'echange."""
    S = {}; t = lambda d: np.arange(int(d * SR)) / SR; nz = lambda x: rng.normal(size=len(x))
    x = t(1.0); S["rame"] = fade(norm(bp(nz(x), 260, 1500) * np.sin(np.pi * np.clip(x / 0.75, 0, 1)) ** 1.8 * 0.8 + bp(nz(x), 1200, 4200) * np.exp(-((x - 0.16) * 12) ** 2) * 0.35 + sum(np.sin(2 * np.pi * (f_ * (x - a) + 1500 * (x - a) ** 2)) * np.exp(-(x - a).clip(0) * 42) * (x > a) * 0.16 for a, f_ in ((0.62, 700), (0.74, 940), (0.86, 620))), 0.5), 0.02, 0.1)
    x = t(1.0); S["fusee"] = fade(norm(np.sin(2 * np.pi * (520 * x + 620 * x * x + 9 * np.sin(2 * np.pi * 14 * x))) * np.sin(np.pi * x) ** 0.8 * 0.5 + bp(nz(x), 1800, 6000) * np.sin(np.pi * x) * 0.25, 0.4), 0.05, 0.2)
    x = t(2.2); cr = np.zeros(len(x))
    for a in np.sort(rng.uniform(0.22, 1.7, 70)): i = int(a * SR); m = min(len(x) - i, 260); cr[i:i + m] += hp(rng.normal(size=300), 2500)[:m] * np.exp(-np.arange(m) / 38) * rng.uniform(0.2, 1) * np.exp(-a * 1.1)
    S["artifice"] = fade(norm(lp(nz(x), 190) * np.exp(-x * 5.5) * 2.4 + np.sin(2 * np.pi * (62 * x + 30 * np.exp(-x * 20))) * np.exp(-x * 9) * 1.1 + bp(nz(x), 400, 2600) * np.exp(-x * 16) * 0.5 + cr * 0.30, 0.8), 0.003, 0.4)
    S["visite"] = bell_run([(72, 79), (76, 84), (79, 88)], 0.14, 1.6, musicbox, 0.8); S["echange"] = bell_run([79, 84, 79, 86], 0.07, 0.6, kalimba, 0.3); S["declic"] = fade(norm(np.sin(2 * np.pi * 2100 * t(0.05)) * np.exp(-t(0.05) * 120) + 0.5 * bp(nz(t(0.05)), 1500, 6000) * np.exp(-t(0.05) * 160), 0.4))
    return S


def rolling(dur=3.0):
    """Roues sur le sol : un souffle grave et regulier, avec de petits cliquetis."""
    n = int((dur + 1.0) * SR); x = bp(rng.normal(0, 1, n), 90, 620, 2) * 0.9 + bp(rng.normal(0, 1, n), 900, 2600, 2) * 0.16; t = np.arange(n) / SR
    x *= 1 + 0.22 * np.sin(2 * np.pi * 7.0 * t) + 0.10 * np.sin(2 * np.pi * 13.0 * t + 1)
    for k in np.arange(0.05, dur + 0.9, 0.143): i = int((k + rng.uniform(-0.01, 0.01)) * SR); m = int(0.03 * SR); x[i:i + m] += (bp(rng.normal(0, 1, m), 500, 2200) * np.exp(-np.arange(m) / SR * 190) * 0.9)[:max(0, n - i)]
    return norm(loopable(x, 1.0), 0.5)


def bike_bell():
    """Sonnette de guidon : deux coups clairs."""
    n = int(1.3 * SR); t = np.arange(n) / SR; one = sum(a * np.sin(2 * np.pi * f_ * t + p) * np.exp(-t * d) for f_, a, d, p in ((2093, 1.0, 5.0, 0), (2637, 0.6, 6.0, 1), (4190, 0.45, 9.0, 2), (5510, 0.25, 14.0, 0.5))); one[:60] *= np.linspace(0, 1, 60); x = np.zeros(n); k = int(0.135 * SR); x += one; x[k:] += one[:-k] * 0.9
    return norm(fade(x, 0.0, 0.2), 0.55)


def rain(dur=12):
    n = int((dur + 1.5) * SR); x = bp(rng.normal(size=(n, 2)), 1100, 9000, 1) * 0.35 + lp(rng.normal(size=(n, 2)), 420) * 0.10
    for _ in range(int(dur * 120)):
        i = int(rng.uniform(0, n - 900)); m = int(rng.uniform(140, 520)); tt = np.arange(m) / SR; x[i:i + m, int(rng.integers(2))] += np.sin(2 * np.pi * rng.uniform(1400, 5200) * tt) * np.exp(-tt * rng.uniform(260, 700)) * rng.uniform(0.05, 0.35)
    return norm(loopable(x), 0.5)


def wind(dur=16):
    n = int((dur + 1.5) * SR); t = np.arange(n) / SR; g = 0.55 + 0.25 * np.sin(2 * np.pi * t / 7.7) + 0.20 * np.sin(2 * np.pi * t / 3.1 + 1.0); x = bp(rng.normal(size=(n, 2)), 180, 900, 1) * g[:, None] + bp(rng.normal(size=(n, 2)), 700, 2200, 1) * (g ** 2)[:, None] * 0.25; return norm(loopable(x), 0.5)


def sfx_ville():
    """La ville : la corne du paquebot, la note des cloches d'Octave (une seule, jouee plus ou moins haut), le carillon de la tour."""
    n = int(3.2 * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for m, a in ((41, 1.0), (46, 0.8), (50, 0.55)):                             # trois tuyaux graves qui s'accordent
        for d in (-0.05, 0.05): ph = 2 * np.pi * f(m + d) * t * (1 - 0.006 * np.exp(-t * 5)); x += a * sum(np.sin(h * ph) / h ** 1.15 for h in range(1, 10))
    e = np.clip(t / 0.22, 0, 1) * np.clip((2.3 - t) / 0.55, 0, 1) ** 1.5; x = lp(x * e, 900) + 0.10 * bp(rng.normal(size=n), 300, 1800) * e
    M = Mix(3.2); M.add(x, 0.0, 0.5, 0.0, 0.75); corne = norm(M.render(1.8, False, 0.7), 0.62)
    M = Mix(1.7); M.add(musicbox(72, 1.6, 1.0), 0.0, 0.6, 0.0, 0.3); M.add(kalimba(72, 1.4, 0.8), 0.0, 0.4, 0.0, 0.3); car = norm(M.render(0.4, False, 0.5), 0.6)
    return {"corne": corne, "carillon": car, "cloches": bell_run([(64, 76), (60, 72), (62, 74), (55, 67)], 0.62, 2.4, musicbox, 1.0)}


def voix(dur, notes, formants, dents=1.0, souffle=0.03, trem=(0.0, 0.0), a=0.012, r=0.05):
    """Petite voix d'animal : une source riche en harmoniques, sculptee par des resonances qui glissent.
    notes : [(instant de 0 a 1, note)] ; formants : [(instant, frequence 1, frequence 2)]."""
    n = int(dur * SR); t = np.arange(n) / SR; u = t / dur; m = np.interp(u, [k[0] for k in notes], [k[1] for k in notes]); ph = 2 * np.pi * np.cumsum(f(m)) / SR
    x = sum(np.sin(h * ph) / h ** dents for h in range(1, 22)) + souffle * 10 * rng.normal(size=n)
    if trem[1] > 0: x *= 1 - trem[1] * (0.5 + 0.5 * np.sin(2 * np.pi * trem[0] * t))
    out = np.zeros(n); B = 512; w = np.hanning(2 * B); X = np.r_[x, np.zeros(2 * B)]; O = np.zeros(n + 2 * B)       # resonances recalculees toutes les 12 ms
    fr = np.fft.rfftfreq(2 * B, 1 / SR)
    for i in range(0, n, B):
        k = min(1.0, (i + B) / n); f1 = np.interp(k, [q[0] for q in formants], [q[1] for q in formants]); f2 = np.interp(k, [q[0] for q in formants], [q[2] for q in formants])
        g = 0.05 + np.exp(-((fr - f1) / (0.20 * f1)) ** 2) + 0.65 * np.exp(-((fr - f2) / (0.16 * f2)) ** 2); O[i:i + 2 * B] += np.fft.irfft(np.fft.rfft(X[i:i + 2 * B] * w) * g)
    out = O[:n] * np.clip(t / a, 0, 1) * np.clip((dur - t) / r, 0, 1); return out


def suite(*morceaux):
    """Morceaux [(instant, son, force)] mis bout a bout."""
    n = int(max(t * SR + len(x) for t, x, _ in morceaux)) + 800; out = np.zeros(n)
    for t, x, v in morceaux: i = int(t * SR); out[i:i + len(x)] += x / (np.abs(x).max() + 1e-9) * v
    return out


def sfx_betes():
    """Compagnons et ferme : des voix rondes et douces, jamais criardes."""
    o = {}
    wouf = lambda k: voix(0.15, [(0, 62 + k), (0.25, 69 + k), (1, 56 + k)], [(0, 620, 1250), (0.4, 900, 1500), (1, 480, 1000)], 0.9, 0.05, a=0.006, r=0.07)
    o["jappe"] = norm(suite((0.0, wouf(4), 0.85), (0.20, wouf(6), 1.0)), 0.55)
    o["miaou"] = norm(voix(0.62, [(0, 70), (0.22, 78), (0.55, 76), (1, 68)], [(0, 520, 1900), (0.35, 950, 1700), (0.75, 700, 1050), (1, 420, 850)], 1.25, 0.015, a=0.05, r=0.16), 0.5)
    pip = lambda k, d=0.09: voix(d, [(0, 84 + k), (0.4, 90 + k), (1, 85 + k)], [(0, 1300, 2600), (1, 1500, 2900)], 1.6, 0.01, a=0.008, r=0.04)
    o["couine"] = norm(suite((0.0, pip(0), 0.8), (0.13, pip(3), 1.0), (0.27, pip(1, 0.07), 0.6)), 0.42)
    n = int(0.75 * SR); t = np.arange(n) / SR; g = voix(0.75, [(0, 45), (0.3, 50), (1, 43)], [(0, 380, 900), (0.5, 620, 1250), (1, 340, 800)], 0.75, 0.04, (31, 0.75), a=0.05, r=0.22); o["ronron"] = norm(g + 0.20 * np.abs(g).max() * bp(rng.normal(size=n), 900, 3200) * np.exp(-((t - 0.52) / 0.09) ** 2), 0.52)
    o["nuage"] = norm(suite((0.0, voix(0.42, [(0, 72), (0.3, 76), (1, 73)], [(0, 700, 1500), (1, 600, 1300)], 1.5, 0.02, (8, 0.4), a=0.03, r=0.15), 0.75), (0.05, kalimba(84, 0.7, 1.0), 0.45), (0.17, kalimba(88, 0.7, 1.0), 0.40)), 0.45)
    cot = lambda k, d=0.085: voix(d, [(0, 66 + k), (0.3, 72 + k), (1, 60 + k)], [(0, 900, 1900), (1, 700, 1500)], 0.9, 0.05, a=0.005, r=0.04)
    o["cot"] = norm(suite((0.0, cot(0), 0.7), (0.17, cot(1), 0.75), (0.32, cot(0), 0.7), (0.50, voix(0.30, [(0, 66), (0.35, 77), (1, 70)], [(0, 850, 1800), (0.4, 1150, 2100), (1, 800, 1500)], 0.95, 0.04, a=0.01, r=0.12), 1.0)), 0.46)
    o["piou"] = norm(suite(*[(0.14 * k, pip(5 + (k % 2) * 3, 0.075), 0.8 + 0.1 * k) for k in range(3)]), 0.34)
    o["bele"] = norm(voix(0.85, [(0, 60), (0.12, 64), (0.8, 63), (1, 59)], [(0, 600, 1300), (0.2, 780, 1500), (1, 620, 1250)], 0.85, 0.03, (8.5, 0.55), a=0.04, r=0.20), 0.46)
    n = int(1.6 * SR); t = np.arange(n) / SR; b = np.zeros(n)
    for m, v, p in ((55, 1.0, 0.0), (55.4, 0.8, 1.3), (57.8, 0.5, 2.1)): ph = 2 * np.pi * np.cumsum(f(m + 0.5 * np.sin(2 * np.pi * 1.7 * t + p) + 0.3 * np.sin(2 * np.pi * 5.1 * t + p))) / SR; b += v * sum(np.sin(h * ph) / h for h in range(1, 12))
    o["bourdonne"] = norm(lp(b, 1500) * np.sin(np.pi * np.clip(t / 1.6, 0, 1)) ** 0.7, 0.30)
    def clic(k): m_ = int(0.11 * SR); q = np.arange(m_) / SR; return hp(rng.normal(size=m_), 2600) * (np.exp(-q * 70) + 0.8 * np.exp(-np.clip(q - 0.045, 0, None) * 90) * (q > 0.045)) + 0.25 * np.sin(2 * np.pi * (3300 + 260 * k) * q) * np.exp(-q * 60)
    o["ciseaux"] = norm(suite(*[(0.17 * k, clic(k), 0.8 + 0.1 * (k % 2)) for k in range(4)]), 0.40)
    n = int(0.55 * SR); t = np.arange(n) / SR; o["renifle"] = norm(sum(np.roll(bp(rng.normal(size=n), 700, 3000) * np.exp(-((t - 0.05) / 0.028) ** 2), int(k * 0.15 * SR)) for k in range(3)), 0.26)
    return o


def echo(x, dt=0.19, k=0.42, n=5, fc=2600):
    """Les parois renvoient le son, de plus en plus sourd."""
    d = int(dt * SR); y = np.zeros(len(x) + d * n); g = x.copy(); y[:len(x)] += x
    for i in range(1, n + 1): g = lp(g, fc / (1 + 0.35 * i)) * k; y[d * i:d * i + len(g)] += g
    return y


def sfx_grotte():
    """La grotte : goutte, cristal, eboulis, pierre qui roule, cloche-champignon, racines, oeuf."""
    o = {}; T_ = lambda d: np.arange(int(d * SR)) / SR
    t = T_(0.22); g = np.sin(2 * np.pi * np.cumsum(820 + 900 * (1 - np.exp(-t * 26))) / SR) * np.exp(-t * 26) * (1 - np.exp(-t * 900)); o["goutte"] = norm(fade(echo(g, 0.23, 0.46, 6)), 0.55)
    t = T_(1.1); c = sum(a * np.sin(2 * np.pi * q * t) * np.exp(-t * d) for q, a, d in ((1976, 1.0, 5.5), (2793, 0.6, 7.0), (4186, 0.42, 9.0), (5588, 0.22, 13.0))); c += 0.8 * bp(rng.normal(size=len(t)), 1500, 6000) * np.exp(-t * 60) + 0.7 * np.sin(2 * np.pi * 180 * t) * np.exp(-t * 40); o["cristal"] = norm(fade(c), 0.62)
    n = int(1.35 * SR); e = np.zeros(n)
    for i in range(26): at = 0.02 + 1.0 * rng.random() ** 1.5; m = int(rng.uniform(0.05, 0.16) * SR); q = np.arange(m) / SR; fq = rng.uniform(70, 260); b = (np.sin(2 * np.pi * fq * q * (1 - q)) * 0.9 + lp(rng.normal(size=m), rng.uniform(700, 2400)) * 1.6) * np.exp(-q * rng.uniform(24, 60)) * rng.uniform(0.3, 1.0) * (1.25 - at * 0.8); k = int(at * SR); e[k:k + m] += b[:max(0, min(m, n - k))]
    o["eboulis"] = norm(fade(e + 0.25 * lp(rng.normal(size=n), 420) * np.exp(-T_(1.35)[:n] * 3.0)), 0.72)
    t = T_(2.0); a = np.clip(t / 0.3, 0, 1) * np.clip((2.0 - t) / 0.45, 0, 1); r = lp(rng.normal(size=len(t)), 260) * 3.0 * (0.62 + 0.38 * np.sin(2 * np.pi * np.cumsum(5.0 + 2.2 * np.sin(np.pi * t / 2.0)) / SR)) + 0.35 * bp(rng.normal(size=len(t)), 500, 1700) * (0.5 + 0.5 * np.sin(2 * np.pi * 11.0 * t)) ** 3; r[-int(0.10 * SR):] += 1.6 * np.sin(2 * np.pi * 62 * T_(0.10)) * np.exp(-T_(0.10) * 30); o["rouler"] = norm(fade(r * a), 0.70)
    t = T_(1.9); F0 = 523.25; c = np.sin(2 * np.pi * F0 * t) * np.exp(-t * 2.4) + 0.42 * np.sin(2 * np.pi * F0 * 2.0 * t) * np.exp(-t * 4.0) + 0.20 * np.sin(2 * np.pi * F0 * 2.76 * t + 0.3) * np.exp(-t * 6.5) + 0.10 * np.sin(2 * np.pi * F0 * 5.4 * t) * np.exp(-t * 14); c += 0.10 * bp(rng.normal(size=len(t)), 900, 2600) * np.exp(-t * 45); c *= 1 - np.exp(-t * 420); o["cloche_lune"] = norm(fade(echo(c, 0.21, 0.26, 3), 0.002, 0.2), 0.62)
    t = T_(1.5); w = bp(rng.normal(size=len(t)), 900, 4200) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 3.1 * t + np.sin(t * 9)))) * np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** 0.8; q = np.sin(2 * np.pi * np.cumsum(150 + 70 * np.sin(2 * np.pi * 1.1 * t) + 26 * np.sin(2 * np.pi * 21 * t)) / SR); o["racines"] = norm(fade(w * 0.8 + 0.5 * lp(np.sign(q) * np.abs(q) ** 0.4, 900) * np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** 2), 0.50)
    n = int(0.32 * SR); e = np.zeros(n)
    for at, v in ((0.0, 1.0), (0.018, 0.6), (0.055, 0.45), (0.09, 0.7), (0.14, 0.3), (0.19, 0.25)): m = int(0.05 * SR); q = np.arange(m) / SR; k = int(at * SR); e[k:k + m] += v * (hp(rng.normal(size=m), 1800) * np.exp(-q * 190) + 0.5 * np.sin(2 * np.pi * 720 * q) * np.exp(-q * 120))[:min(m, n - k)]
    o["oeuf_craque"] = norm(fade(e), 0.60); return o


def sfx_aventures():
    """Boire, ventre qui gargouille, elan des patins, rayon du vaisseau, etoiles lancees, ombres qui eclatent."""
    S = {}; t = lambda d: np.arange(int(d * SR)) / SR; nz = lambda x: rng.normal(size=len(x)); ch = lambda f0, f1, d: np.sin(2 * np.pi * np.cumsum(np.linspace(f0, f1, int(d * SR))) / SR)
    # deux gorgees : un petit claquement humide, puis une bulle qui descend
    x = t(0.95); e = np.zeros(len(x))
    for a, f0 in ((0.02, 520), (0.36, 470), (0.66, 430)):
        i = int(a * SR); q = t(0.20); g = np.sin(2 * np.pi * np.cumsum(f0 * (0.55 + 0.9 * np.exp(-q * 22))) / SR) * np.exp(-q * 17) + bp(nz(q), 900, 3200) * np.exp(-q * 70) * 0.35; e[i:i + len(q)] += g
    S["boire"] = fade(norm(lp(e, 3800), 0.6), 0.003, 0.05)
    x = t(1.1); m = 52 + 22 * np.sin(2 * np.pi * 1.7 * x) + 12 * np.sin(2 * np.pi * 5.1 * x); g = signal.sawtooth(2 * np.pi * np.cumsum(m) / SR); am = np.clip(np.sin(2 * np.pi * 8.5 * x) * 0.5 + 0.6, 0, 1) * np.sin(np.pi * np.clip(x / 1.1, 0, 1)) ** 0.7
    S["ventre"] = fade(norm(bp(g * am + 0.2 * nz(x) * am, 70, 620), 0.55), 0.02, 0.1)
    x = t(0.95); S["elan"] = fade(norm(bp(nz(x), 500, 5200) * np.exp(-((x - 0.20) * 5.2) ** 2) * 0.55 + ch(260, 980, 0.95) * np.exp(-x * 3.4) * 0.45 + ch(390, 1470, 0.95) * np.exp(-x * 4.2) * 0.25 + 0.12 * bp(nz(x), 2600, 7800) * np.exp(-x * 2.6), 0.65), 0.006, 0.12)
    x = t(0.24); S["tir"] = fade(norm(ch(1500, 620, 0.24) * np.exp(-x * 20) + 0.45 * np.sin(2 * np.pi * 2349 * x) * np.exp(-x * 30) + 0.2 * hp(nz(x), 4000) * np.exp(-x * 60), 0.42), 0.002, 0.03)
    # une ombre eclate en etoiles : un « pop » mou, puis une pluie de clochettes
    x = t(0.9); e = np.sin(2 * np.pi * np.cumsum(150 + 420 * np.exp(-x * 34)) / SR) * np.exp(-x * 20) * 0.9
    for k, n in enumerate((84, 88, 91, 96)): i = int((0.05 + 0.055 * k) * SR); q = t(0.5); w = np.sin(2 * np.pi * f(n) * q) * np.exp(-q * 11) + 0.35 * np.sin(2 * np.pi * f(n) * 2.76 * q) * np.exp(-q * 22); j = min(len(w), len(e) - i); e[i:i + j] += w[:j] * 0.26
    S["ombre_eclate"] = fade(norm(e, 0.62), 0.002, 0.08)
    x = t(0.55); S["ombre_grogne"] = fade(norm(bp(signal.sawtooth(2 * np.pi * np.cumsum(92 + 46 * np.sin(np.pi * x / 0.55) + 6 * np.sin(2 * np.pi * 23 * x)) / SR), 120, 1300) * np.sin(np.pi * x / 0.55) ** 0.8, 0.42), 0.02, 0.08)
    x = t(0.42); S["aie"] = fade(norm(ch(700, 260, 0.42) * np.exp(-x * 7) * 0.7 + bp(nz(x), 300, 1800) * np.exp(-x * 26) * 0.6, 0.6), 0.002, 0.06)
    x = t(2.6); v = 0.5 + 0.5 * np.sin(2 * np.pi * (3.0 * x + 2.2 * x * x)); w = np.sin(2 * np.pi * np.cumsum(180 + 520 * (x / 2.6) ** 1.6) / SR); S["rayon"] = fade(norm((w * 0.6 + 0.35 * np.sin(2 * np.pi * np.cumsum(271 + 780 * (x / 2.6) ** 1.6) / SR)) * (0.45 + 0.55 * v) * np.clip(x / 0.5, 0, 1) + 0.10 * bp(nz(x), 1500, 6000) * (x / 2.6) ** 2, 0.55), 0.05, 0.30)
    x = t(1.5); e = np.zeros(len(x))
    for k, (n, a) in enumerate(((57, 0.0), (64, 0.16), (69, 0.32), (76, 0.50))): i = int(a * SR); q = t(1.0); w = (np.sin(2 * np.pi * f(n) * q) + 0.4 * np.sin(4 * np.pi * f(n) * q) + 0.2 * np.sin(6 * np.pi * f(n) * q)) * np.exp(-q * 3.2); j = min(len(w), len(e) - i); e[i:i + j] += w[:j] * 0.4
    S["vague_ombres"] = fade(norm(lp(e, 3600), 0.55), 0.004, 0.25)
    x = t(0.8); S["etoile_geante"] = fade(norm(ch(180, 1400, 0.8) * np.exp(-x * 2.8) * 0.4 + bp(nz(x), 700, 7000) * np.exp(-((x - 0.12) * 6) ** 2) * 0.5 + np.sin(2 * np.pi * 78 * x) * np.exp(-x * 9) * 0.8, 0.75), 0.003, 0.15)
    return S


def sfx_nuages():
    """Le Monde des Nuages : le train du ciel, les soleils qui se levent, la baleine et son petit, le coussin, le rire."""
    S = {}; t = lambda d: np.arange(int(d * SR)) / SR
    def glisse(points, d, harm=(1.0, 0.35, 0.12), vib=(3.1, 0.006), fc=1200):
        x = t(d); m = np.interp(x / d, [p[0] for p in points], [p[1] for p in points]); m = lp(np.r_[np.full(4000, m[0]), m], 9)[4000:]; ph = 2 * np.pi * np.cumsum(f(m) * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * x))) / SR; return lp(sum(a * np.sin((k + 1) * ph) for k, a in enumerate(harm)), fc) * np.sin(np.pi * x / d) ** 0.7
    S["chant_baleine"] = fade(norm(echo(np.r_[glisse([(0, 45), (0.35, 52), (0.7, 50), (1, 43)], 2.5), np.zeros(int(0.25 * SR)), glisse([(0, 50), (0.4, 57), (1, 48)], 1.7) * 0.8], 0.42, 0.40, 4, 1400), 0.55), 0.05, 0.5)
    S["petite_baleine"] = fade(norm(echo(np.r_[glisse([(0, 69), (0.35, 77), (1, 72)], 0.40, vib=(7, 0.012), fc=3200), np.zeros(int(0.06 * SR)), glisse([(0, 72), (0.5, 81), (1, 79)], 0.34, vib=(8, 0.012), fc=3600)], 0.16, 0.30, 3, 3000), 0.45), 0.01, 0.2)
    def leve(notes, gap, d, tenue, puissance):
        n = int(d * SR); x = t(d); y = np.zeros((n, 2)); nappe = pad(tenue, d, 1.0, 1400 + 900 * puissance)[:n]; y[:len(nappe)] += nappe * (np.clip(x[:len(nappe)] / (d * 0.55), 0, 1) ** 1.6)[:, None] * 6.0
        for k, m in enumerate(notes):
            s = musicbox(m, 2.4, 0.8 + 0.2 * k / len(notes)) + 0.5 * np.r_[kalimba(m, 1.5), np.zeros(int(2.4 * SR) - int(1.5 * SR))][:int(2.4 * SR)]; i = int((0.05 + k * gap) * SR); j = min(len(s), n - i); p = -0.6 + 1.2 * ((k * 0.37) % 1)
            if j > 0: y[i:i + j] += np.stack([s[:j] * (1 - p) * 0.5, s[:j] * (1 + p) * 0.5], 1)
        w = hp(rng.normal(size=n), 5000) * np.exp(-((x - d * 0.45) / (d * 0.20)) ** 2) * 0.05 * puissance; return fade(norm(y + w[:, None], 0.72), 0.01, d * 0.3)
    S["soleil_leve"] = leve([65, 69, 72, 76, 77, 81, 84, 88, 89], 0.14, 3.4, (53, 57, 60, 64), 0.7)
    S["grand_soleil"] = leve([60, 64, 67, 71, 72, 76, 79, 83, 84, 88, 91, 95, 96], 0.17, 6.0, (48, 55, 60, 64, 67, 71), 1.4)
    x = t(0.62); b = np.sin(2 * np.pi * np.cumsum(150 + 260 * np.exp(-x * 9) * (1 + 0.55 * np.sin(2 * np.pi * 15 * x) * np.exp(-x * 4))) / SR) * np.exp(-x * 7); S["rebond"] = fade(norm(b + 0.3 * lp(rng.normal(size=len(x)), 900) * np.exp(-x * 40), 0.62), 0.003, 0.1)
    hi = lambda k, d=0.10: voix(d, [(0, 76 + k), (0.35, 81 + k), (1, 75 + k)], [(0, 700, 2300), (1, 560, 2000)], 1.3, 0.06, a=0.010, r=0.05)
    S["rire"] = norm(suite(*[(0.125 * k, hi(j), v) for k, (j, v) in enumerate(((0, 0.8), (2, 1.0), (1, 0.9), (-1, 0.75), (-3, 0.55)))]), 0.42)
    n = int(3.0 * SR); y = np.zeros((n, 2))
    for k, m in enumerate((60, 64, 67, 71, 74, 76, 79, 83, 86, 88)):
        s = pluck(m, 2.2, 0.8, 0.9985) * (0.55 + 0.05 * k); i = int(0.055 * k * SR); j = min(len(s), n - i); p = -0.7 + 0.15 * k; y[i:i + j] += np.stack([s[:j] * (1 - p) * 0.5, s[:j] * (1 + p) * 0.5], 1)
    for m, a in ((84, 0.62), (91, 0.72), (95, 0.82)): s = musicbox(m, 2.1, 0.8); i = int(a * SR); j = min(len(s), n - i); y[i:i + j] += s[:j, None] * 0.6
    S["decouverte"] = fade(norm(y, 0.62), 0.004, 0.8)
    # le train du ciel : un sifflet a trois notes, puis des bouffees de vapeur en coton
    d = 3.6; x = t(d); y = np.zeros(len(x))
    for a, l, v in ((0.0, 0.42, 0.8), (0.52, 0.95, 1.0)):
        q = t(l); s = sum(np.sin(2 * np.pi * f(m) * (1 + 0.004 * np.sin(2 * np.pi * 5 * q)) * q) * g for m, g in ((72, 1.0), (76, 0.8), (79, 0.7), (84, 0.25))) * np.minimum(q / 0.05, 1) * np.minimum((l - q) / 0.16, 1).clip(0); i = int(a * SR); y[i:i + len(s)] += s * 0.20 * v
    for k in range(9): a = 1.45 + 0.52 * k * 0.93 ** k; q = t(0.24); s = bp(rng.normal(size=len(q)), 260, 1900) * np.exp(-q * 15) * np.minimum(q / 0.02, 1); i = int(a * SR); j = min(len(s), len(y) - i); (j > 0) and y.__setitem__(slice(i, i + j), y[i:i + j] + s[:j] * 0.55)
    S["train_ciel"] = fade(norm(echo(y, 0.21, 0.30, 3, 3400), 0.55), 0.005, 0.6); return S


def sfx_mer():
    """En mer : les bouees-cloches (une seule note, jouee plus ou moins haut), le petit moteur, le phare qui s'eveille, et ceux que l'on y croise."""
    S = {}; t = lambda d: np.arange(int(d * SR)) / SR
    # une cloche ronde, posee sur l'eau : partiels de bronze, un leger battement
    x = t(2.2); w = 2 * np.pi * f(72); b = sum(a * np.sin(w * r * x + p) * np.exp(-x * k) for r, a, k, p in ((0.5, 0.35, 1.3, 0.0), (1.0, 1.0, 1.7, 0.3), (1.003, 0.5, 1.6, 0.0), (2.0, 0.42, 3.0, 0.5), (2.41, 0.22, 4.2, 0.0), (3.01, 0.20, 5.5, 0.2), (4.52, 0.10, 9.0, 0.0)))
    c = bp(rng.normal(size=len(x)), 1800, 5200) * np.exp(-x * 90) * 0.35; S["cloche_bouee"] = fade(norm(echo((b + c) * (1 + 0.10 * np.sin(2 * np.pi * 3.1 * x)), 0.23, 0.18, 2, 2600), 0.55), 0.002, 0.5)
    # le moteur : vingt-six petits coups en deux secondes, la boucle se referme juste
    d = 2.0; n = int(d * SR); y = np.zeros(2 * n); g = np.random.default_rng(5)
    for k in range(52): q = t(0.11); i = int(k * d / 26 * SR); v = (1.0, 0.78, 0.9, 0.72)[k % 26 % 4]; p = (np.sin(2 * np.pi * (74 + 40 * np.exp(-q * 60)) * q) * np.exp(-q * 34) + 0.35 * bp(np.random.default_rng(k % 26).normal(size=len(q)), 240, 1500) * np.exp(-q * 48)) * v; j = min(len(p), 2 * n - i); y[i:i + j] += p[:j]
    x = t(d); hum = 0.10 * np.sin(2 * np.pi * 52 * x) + 0.05 * np.sin(2 * np.pi * 104 * x); S["moteur"] = norm(lp(np.r_[y[n:], y[n:]] + np.r_[hum, hum], 1700)[n:], 0.50)
    # le macareux grogne comme une porte de grenier, en plus tendre
    gr = lambda d, a, b, v: (voix(d, [(0, a), (0.45, b), (1, a - 2)], [(0, 520, 1350), (0.5, 640, 1500), (1, 430, 1150)], 1.15, 0.05, (17.0, 0.55), 0.03, 0.09), v)
    S["macareux"] = norm(suite(*[(o, *gr(d, a, b, v)) for o, d, a, b, v in ((0.0, 0.34, 55, 60, 0.9), (0.40, 0.52, 53, 59, 1.0))]), 0.42)
    # Mamie Ecaille : un tres long « mmmh » qui revient de loin
    m = voix(1.7, [(0, 36), (0.35, 41), (0.7, 39), (1, 34)], [(0, 230, 620), (0.5, 330, 780), (1, 220, 560)], 1.5, 0.02, (4.2, 0.22), 0.18, 0.45); S["tortue"] = fade(norm(echo(lp(m, 1500), 0.17, 0.25, 2, 900), 0.50), 0.02, 0.3)
    # le dauphin : trois cliquetis, puis un sifflement qui rit
    y = np.zeros(int(1.0 * SR))
    for k in range(11): q = t(0.012); i = int((0.02 + 0.026 * k * (1 - 0.018 * k)) * SR); y[i:i + len(q)] += hp(np.random.default_rng(k).normal(size=len(q)), 3200) * np.exp(-q * 480) * 0.5
    q = t(0.52); no = np.interp(q / 0.52, [0, 0.18, 0.36, 0.55, 0.75, 1], [86, 95, 89, 98, 91, 96]); ph = 2 * np.pi * np.cumsum(f(no) * (1 + 0.012 * np.sin(2 * np.pi * 22 * q))) / SR; y[int(0.33 * SR):int(0.33 * SR) + len(q)] += (np.sin(ph) + 0.15 * np.sin(2 * ph)) * np.sin(np.pi * q / 0.52) ** 0.6 * 0.45
    S["dauphin"] = fade(norm(echo(y, 0.12, 0.22, 2, 5000), 0.40), 0.003, 0.15)
    # le phare s'eveille : la lampe ronronne, puis la corne de brume salue, et trois eclats
    d = 4.2; x = t(d); y = np.zeros(len(x)); y += (np.sin(2 * np.pi * np.cumsum(np.interp(x, [0, 1.1], [38, 98])) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(np.interp(x, [0, 1.1], [76, 196])) / SR)) * np.interp(x, [0, 0.9, 1.4, 2.0], [0, 0.35, 0.18, 0])
    for a, l, ms in ((1.0, 1.9, (41, 48, 53)),):
        q = t(l); s_ = sum(np.sin(2 * np.pi * f(m) * q + 0.6 * np.sin(2 * np.pi * f(m) * q)) * g_ for m, g_ in zip(ms, (1.0, 0.6, 0.5))) * np.minimum(q / 0.16, 1) * np.minimum((l - q) / 0.5, 1).clip(0); i = int(a * SR); y[i:i + len(s_)] += lp(s_, 900) * 0.42
    for m, a in ((77, 1.05), (81, 1.22), (84, 1.40), (89, 1.62)): s_ = musicbox(m, 2.0, 0.7); i = int(a * SR); j = min(len(s_), len(y) - i); y[i:i + j] += s_[:j] * 0.55
    S["phare"] = fade(norm(echo(y, 0.27, 0.22, 3, 2200), 0.60), 0.01, 0.8); return S


def sfx_sifflet():
    """Deux doigts dans la bouche : on siffle son bateau. Une note qui monte, une qui redescend ; un peu de souffle autour."""
    def note(d, ms, v):
        q = np.arange(int(d * SR)) / SR; no = np.interp(q / d, np.linspace(0, 1, len(ms)), ms); ph = 2 * np.pi * np.cumsum(f(no) * (1 + 0.006 * np.sin(2 * np.pi * 6.5 * q))) / SR
        e = np.minimum(q / 0.03, 1) * np.minimum((d - q) / 0.07, 1).clip(0); return (np.sin(ph) + 0.06 * np.sin(2 * ph) + 0.10 * bp(rng.normal(size=len(q)), 1500, 4200)) * e * v
    y = np.zeros(int(1.25 * SR))
    for o, d, ms, v in ((0.0, 0.34, (86, 91, 94, 94), 0.9), (0.42, 0.55, (95, 95, 91, 88, 87), 1.0)): s_ = note(d, ms, v); i = int(o * SR); y[i:i + len(s_)] += s_
    return {"sifflet": fade(norm(echo(y, 0.16, 0.22, 3, 4200), 0.42), 0.003, 0.2)}



def sfx_vol():
    """Dans les airs : le moteur en etoile du biplan, et les pales de l'helicoptere. Deux boucles de deux secondes qui se referment juste."""
    S = {}; d = 2.0; n = int(d * SR); x = np.arange(n) / SR; g = np.random.default_rng(12)
    def souffle(a, b):                                     # un bruit qui boucle : on le taille dans ses frequences
        X = np.fft.rfft(g.normal(size=n)); q = np.fft.rfftfreq(n, 1 / SR); X *= np.exp(-((np.log(np.maximum(q, 1)) - np.log((a * b) ** 0.5)) / np.log((b / a) ** 0.5)) ** 2); y = np.fft.irfft(X, n); return y / np.abs(y).max()
    y = sum(a * np.sin(2 * np.pi * 62 * k * x + p) for k, a, p in ((1, 1.0, 0), (2, 0.72, 0.4), (3, 0.46, 1.1), (4, 0.30, 0.2), (5, 0.20, 2.0), (6, 0.14, 0.7), (8, 0.08, 1.3)))
    y = y * (1 + 0.34 * np.sin(2 * np.pi * 31 * x) + 0.16 * np.sin(2 * np.pi * 15.5 * x + 1)) + 0.55 * souffle(180, 900) * (1 + 0.5 * np.sin(2 * np.pi * 31 * x))
    S["moteur_avion"] = norm(y, 0.46)
    y = np.zeros(n)
    for k in range(24):
        q = np.arange(int(0.12 * SR)) / SR; c = (np.sin(2 * np.pi * (58 + 46 * np.exp(-q * 55)) * q) * np.exp(-q * 30) + 0.42 * lp(np.random.default_rng(k % 4).normal(size=len(q)), 900) * np.exp(-q * 38)) * (1.0 if k % 2 == 0 else 0.82)
        i = int(k * n / 24); idx = (i + np.arange(len(q))) % n; y[idx] += c
    S["pales"] = norm(y + 0.10 * souffle(240, 1300) + 0.16 * np.sin(2 * np.pi * 116 * x), 0.50)
    # traverser un anneau : trois notes de cristal qui montent, et un souffle qui passe
    y = np.zeros(int(1.1 * SR))
    for m, a in ((79, 0.0), (83, 0.07), (88, 0.14)): s_ = musicbox(m, 1.0, 0.8); i = int(a * SR); j = min(len(s_), len(y) - i); y[i:i + j] += s_[:j]
    q = np.arange(int(0.42 * SR)) / SR; y[:len(q)] += bp(g.normal(size=len(q)), 700, 3800) * np.sin(np.pi * q / 0.42) ** 2 * 0.22
    S["anneau"] = fade(norm(y, 0.55), 0.003, 0.3); return S


def sfx_circuit():
    """Au Circuit Etincelle : le moteur rond d'une petite voiture, celui, plus vif, d'une moto, et des pneus qui chantent. Trois boucles."""
    S = {}; d = 2.0; n = int(d * SR); x = np.arange(n) / SR; g = np.random.default_rng(21)
    def souffle(a, b):                                     # un bruit qui boucle : on le taille dans ses frequences
        X = np.fft.rfft(g.normal(size=n)); q = np.fft.rfftfreq(n, 1 / SR); X *= np.exp(-((np.log(np.maximum(q, 1)) - np.log((a * b) ** 0.5)) / np.log((b / a) ** 0.5)) ** 2); y = np.fft.irfft(X, n); return y / np.abs(y).max()
    # la voiture : des explosions douces et regulieres (toutes les frequences tombent juste sur deux secondes)
    y = sum(a * np.sin(2 * np.pi * 92 * k * x + p) for k, a, p in ((0.5, 0.55, 0.3), (1, 1.0, 0), (1.5, 0.30, 1.0), (2, 0.60, 0.4), (3, 0.40, 1.1), (4, 0.24, 0.2), (5, 0.16, 2.0), (6, 0.11, 0.7), (8, 0.06, 1.3)))
    y = np.tanh(y * 0.9) * (1 + 0.20 * np.sin(2 * np.pi * 46 * x) + 0.08 * np.sin(2 * np.pi * 7 * x)) + 0.30 * souffle(260, 1500) * (1 + 0.6 * np.sin(2 * np.pi * 46 * x)); S["moteur_voiture"] = norm(lp(np.r_[y, y], 2600)[n:], 0.42)
    # la moto : deux cylindres qui se repondent, plus haut et plus nerveux
    y = sum(a * np.sin(2 * np.pi * 124 * k * x + p) for k, a, p in ((0.5, 0.75, 0.0), (1, 1.0, 0.5), (1.5, 0.52, 1.7), (2, 0.62, 0.9), (2.5, 0.30, 0.1), (3, 0.36, 2.0), (4, 0.24, 0.6), (5, 0.15, 1.4), (7, 0.08, 0.3)))
    y = np.tanh(y * 1.1) * (1 + 0.42 * np.sin(2 * np.pi * 31 * x) + 0.12 * np.sin(2 * np.pi * 62 * x + 1)) + 0.26 * souffle(500, 2800) * (1 + 0.7 * np.sin(2 * np.pi * 62 * x)); S["moteur_moto"] = norm(lp(np.r_[y, y], 3400)[n:], 0.38)
    # les pneus : un chant voile qui hesite entre trois notes, sans jamais crier
    m = np.cumsum(1 + 0.010 * np.sin(2 * np.pi * 5 * x) + 0.006 * np.sin(2 * np.pi * 13 * x)); m = m / m[-1] * n / SR; y = sum(a * np.sin(2 * np.pi * round(fr * d) / d * m + p) for fr, a, p in ((742, 1.0, 0), (1113, 0.42, 1.0), (1484, 0.20, 0.4)))
    y = y * (0.6 + 0.4 * souffle(9, 30)) * 0.5 + 0.9 * souffle(900, 3200); S["derapage"] = norm(lp(np.r_[y, y], 4200)[n:], 0.36)
    q = np.arange(int(0.55 * SR)) / SR; z = np.sin(2 * np.pi * np.cumsum(np.interp(q / 0.55, [0, 0.5, 1], [620, 980, 380])) / SR) * np.sin(np.pi * q / 0.55) ** 0.7 * 0.5 + bp(g.normal(size=len(q)), 800, 3600) * np.sin(np.pi * q / 0.55) ** 2 * 0.4
    S["glissade"] = fade(norm(echo(z, 0.09, 0.2, 2, 3000), 0.46), 0.005, 0.15); return S


def sfx_abysses():
    """Un coeur qui bat trop vite, et le bruit d'un battement de pieds."""
    S = {}; t = np.arange(int(0.42 * SR)) / SR; g = lambda t0, a: np.where(t > t0, np.sin(2 * np.pi * (52 * (t - t0) + 2.4 * (1 - np.exp(-(t - t0) * 34)))) * np.exp(-(t - t0) * 21), 0) * a
    S["coeur_bat"] = norm(lp(g(0.0, 1.0) + g(0.16, 0.72), 320), 0.9)
    return S


def sfx_v025():
    """0.25 : la sonnerie du telephone, deux mains qui se tapent, le poney, le sonar, le ballon geant, les bornes d'arcade, la montgolfiere, le dragon."""
    o = {}
    n = int(0.9 * SR); ring = np.zeros(int(1.9 * SR))
    for k, (m, t0) in enumerate([(79, 0.0), (84, 0.13), (88, 0.26), (84, 0.62), (88, 0.75), (91, 0.88)]):
        x = kalimba(m, 0.9, 0.8); i = int(t0 * SR); ring[i:i + len(x)] += x[:len(ring) - i]
    o["sonnerie"] = norm(fade(ring, 0.002, 0.2), 0.62)
    t = np.arange(int(0.22 * SR)) / SR
    o["tape"] = norm(fade(bp(rng.normal(0, 1, len(t)), 700, 5200) * np.exp(-t * 60) + 0.5 * np.sin(2 * np.pi * 240 * t) * np.exp(-t * 45), 0.001, 0.05), 0.7)
    n = int(1.15 * SR); t = np.arange(n) / SR
    fr = 620 + 260 * np.sin(np.pi * np.minimum(t / 0.35, 1)) - 330 * np.clip(t - 0.35, 0, 1); fr = fr + 38 * np.sin(2 * np.pi * 13 * t)
    ph = 2 * np.pi * np.cumsum(fr) / SR; x = sum(np.sin(ph * k) / k ** 1.1 for k in range(1, 9)) * (0.7 + 0.3 * np.sin(2 * np.pi * 13 * t + 1)) + rng.normal(0, 0.22, n)
    o["hennit"] = norm(fade(bp(x, 420, 3600) * env(n, 0.03, 0.5, 0.0, hold=0.45), 0.01, 0.2), 0.5)
    g = np.zeros(int(1.2 * SR))
    for t0, v in [(0.0, 1.0), (0.13, 0.8), (0.26, 0.9), (0.60, 1.0), (0.73, 0.8), (0.86, 0.9)]:
        k = int(0.09 * SR); u = np.arange(k) / SR; hit = (np.sin(2 * np.pi * (190 - 500 * u) * u) * np.exp(-u * 55) + 0.35 * bp(rng.normal(0, 1, k), 500, 2400) * np.exp(-u * 90)) * v; i = int(t0 * SR); g[i:i + k] += hit
    o["sabots"] = norm(g, 0.42)
    n = int(2.2 * SR); t = np.arange(n) / SR; x = np.sin(2 * np.pi * 880 * t) * np.exp(-t * 3.2); o["sonar"] = norm(fade(echo(x, 0.42, 0.45, 3)[:n], 0.004, 0.3), 0.4)
    t = np.arange(int(0.3 * SR)) / SR; o["frappe"] = norm(fade(np.sin(2 * np.pi * (150 * t - 130 * t * t)) * np.exp(-t * 16) + 0.25 * bp(rng.normal(0, 1, len(t)), 300, 1800) * np.exp(-t * 60), 0.001, 0.05), 0.8)
    def bip(ms, d, v=0.45):
        out = []
        for m in ms:
            t = np.arange(int(d * SR)) / SR; q = lp(np.sign(np.sin(2 * np.pi * f(m) * t)), 5200) * np.exp(-t * 6); out.append(fade(q, 0.002, 0.01))
        return norm(np.concatenate(out), v)
    o["borne_ok"] = bip([84, 88, 91], 0.07); o["borne_rate"] = bip([64, 60, 55], 0.12); o["borne_jeu"] = bip([72, 76, 79, 84, 79, 84], 0.09); o["borne_bip"] = bip([88], 0.05, 0.3)
    n = int(1.5 * SR); t = np.arange(n) / SR; x = lp(rng.normal(0, 1, n), 900) + 0.4 * bp(rng.normal(0, 1, n), 1200, 3800); o["bruleur"] = norm(fade(x * env(n, 0.08, 0.35, 0.0, hold=0.75), 0.02, 0.3), 0.5)
    n = int(0.7 * SR); t = np.arange(n) / SR; x = lp(rng.normal(0, 1, n), 1500) * np.exp(-((t - 0.12) / 0.07) ** 2) * 2 + lp(rng.normal(0, 1, n), 500) * np.exp(-t * 5) * 0.7; o["toile"] = norm(fade(x, 0.004, 0.2), 0.62)
    n = int(1.3 * SR); t = np.arange(n) / SR; fr = 150 - 46 * t + 9 * np.sin(2 * np.pi * 21 * t); ph = 2 * np.pi * np.cumsum(fr) / SR; x = sum(np.sin(ph * k + 0.3 * k) / k for k in range(1, 12)) * (0.75 + 0.25 * np.sin(2 * np.pi * 27 * t)) + rng.normal(0, 0.35, n)
    o["dragon"] = norm(fade(bp(x, 110, 1700) * env(n, 0.09, 0.35, 0.0, hold=0.5), 0.02, 0.3), 0.6)
    n = int(1.1 * SR); t = np.arange(n) / SR; x = lp(rng.normal(0, 1, n), 700) * (0.55 + 0.45 * np.sin(2 * np.pi * 1.8 * t - 1.2)); o["ailes"] = norm(fade(x * np.sin(np.pi * t / t[-1]), 0.05, 0.2), 0.45)
    n = int(1.6 * SR); t = np.arange(n) / SR; x = bp(rng.normal(0, 1, n), 500, 2600) * (0.4 + 0.6 * t / t[-1]); o["toboggan"] = norm(fade(x, 0.05, 0.25), 0.4)
    return o


def choc(fr, d, v=1.0, dur=0.3, bruit=0.25, b=(900, 5200)):
    """Un petit choc de matiere : quelques resonances qui s'eteignent vite, et un clic."""
    n = int(dur * SR); t = np.arange(n) / SR; x = sum(k * np.sin(2 * np.pi * q * t + i) * np.exp(-t / (d / (1 + 0.5 * i))) for i, (q, k) in enumerate(fr)); return fade((x + bp(rng.normal(size=n), *b) * np.exp(-t / 0.006) * bruit * 3) * v, 0.0008, 0.02)


def sfx_maisons():
    """0.27, les maisons de jeux : le club et la balle, les quilles, la neige, le flash, le couteau, le tampon, les mecanismes de la Chambre Close."""
    bois = lambda q, v=1.0, d=0.045: choc([(q, 1.0), (q * 2.32, 0.4), (q * 4.1, 0.15)], d, v, 0.25)
    def pose_(dur, l):
        x = np.zeros(int(dur * SR))
        for t0, y, v in l: i = int(t0 * SR); m = min(len(y), len(x) - i); x[i:i + m] += y[:m] * v
        return x
    o = {}
    o["golf_coup"] = norm(choc([(1750, 1.0), (3300, 0.5), (620, 0.7)], 0.022, 1.0, 0.16, 0.5, (1800, 8000)), 0.75)
    o["golf_mur"] = norm(bois(760), 0.6)
    o["golf_coupe"] = norm(pose_(0.75, [(0.0, bois(1250, 0.6, 0.02), 0.7), (0.10, bois(1120, 0.6, 0.02), 0.6), (0.18, bois(1180, 0.6, 0.02), 0.5), (0.24, bois(1060, 0.6, 0.02), 0.45), (0.30, choc([(410, 1.0), (880, 0.4)], 0.09, 1.0, 0.4, 0.1), 1.0), (0.33, kalimba(84, 0.4), 0.5)]), 0.75)
    l = [(0.0, choc([(180, 1.0), (420, 0.6)], 0.08, 1.0, 0.3, 0.4), 0.9)]
    for k in range(15): t0 = abs(rng.normal(0.02, 0.16)) + 0.004 * k; l.append((t0, bois(rng.uniform(640, 1500), 1.0, rng.uniform(0.03, 0.06)), 0.85 * np.exp(-t0 * 2.6)))
    o["quilles"] = norm(pose_(1.1, l), 0.85)
    n = int(0.26 * SR); t = np.arange(n) / SR; o["neige_choc"] = norm(fade((lp(rng.normal(size=n), 1900) * np.exp(-t / 0.045) * 2.2 + lp(rng.normal(size=n), 420) * np.exp(-t / 0.07) * 2.0), 0.002, 0.04), 0.7)
    n = int(0.9 * SR); t = np.arange(n) / SR; o["flash"] = norm(pose_(1.0, [(0.0, choc([(2400, 1.0), (900, 0.5)], 0.015, 1.0, 0.1, 0.6, (2000, 9000)), 0.9), (0.02, fade(bp(rng.normal(size=n), 1200, 9000) * np.exp(-t / 0.10), 0.001, 0.05), 0.8), (0.16, fade(np.sin(2 * np.pi * np.cumsum(2200 + 5200 * (t / t[-1]) ** 0.6) / SR) * np.exp(-((t - 0.35) / 0.28) ** 2), 0.05, 0.1)[:int(0.8 * SR)], 0.07)]), 0.7)
    coup = lambda v: fade(choc([(210, 1.0), (430, 0.5)], 0.05, v, 0.16, 0.2) + bp(rng.normal(size=int(0.16 * SR)), 1500, 5200) * np.exp(-np.arange(int(0.16 * SR)) / SR / 0.018) * 0.9 * v, 0.001, 0.02)
    o["hachoir"] = norm(pose_(0.62, [(0.0, coup(1.0), 1.0), (0.13, coup(0.9), 0.9), (0.26, coup(1.0), 1.0), (0.39, coup(0.95), 0.95)]), 0.75)
    o["tampon"] = norm(pose_(0.5, [(0.0, choc([(118, 1.2), (240, 0.6)], 0.09, 1.0, 0.35, 0.15), 1.0), (0.0, fade(lp(rng.normal(size=int(0.12 * SR)), 2600) * np.exp(-np.arange(int(0.12 * SR)) / SR / 0.03), 0.001, 0.02), 0.8), (0.19, choc([(520, 0.5), (1400, 0.3)], 0.03, 1.0, 0.1, 0.3), 0.35)]), 0.85)
    o["levier"] = norm(pose_(0.7, [(0.03 * k, choc([(1900, 0.6), (3100, 0.3)], 0.012, 1.0, 0.06, 0.4), 0.35) for k in range(5)] + [(0.17, choc([(290, 1.0), (1130, 0.5), (2210, 0.3)], 0.13, 1.0, 0.5, 0.3), 1.0)]), 0.75)
    o["serrure"] = norm(pose_(1.0, [(0.0, choc([(1500, 0.8), (2900, 0.4)], 0.02, 1.0, 0.1, 0.5), 0.6), (0.14, choc([(680, 1.0), (1720, 0.6)], 0.05, 1.0, 0.2, 0.4), 1.0), (0.24, kalimba(79, 0.7), 0.5), (0.34, kalimba(86, 0.7), 0.5)]), 0.75)
    n = int(1.9 * SR); t = np.arange(n) / SR; g = np.cumsum(62 + 26 * np.sin(2 * np.pi * 0.7 * t) + np.repeat(rng.uniform(-9, 9, 60), n // 60 + 1)[:n]) / SR; gr = bp(signal.sawtooth(2 * np.pi * g), 300, 2400) * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 1.3 * t))) * np.sin(np.pi * np.clip(t / 1.7, 0, 1)) ** 0.7
    o["grande_porte"] = norm(fade(gr * 0.8 + lp(rng.normal(size=n), 140) * 3.0 * np.sin(np.pi * np.clip(t / 1.8, 0, 1)), 0.05, 0.1) + pose_(1.9, [(1.62, choc([(95, 1.0), (210, 0.5)], 0.14, 1.0, 0.28, 0.1), 1.1)])[:n], 0.7)
    return o


def sous_leau(dur=16):
    """Ce que l'on entend la tete sous l'eau : un grondement tres doux qui va et vient, et des bulles."""
    n = int((dur + 1.5) * SR); t = np.arange(n) / SR; x = lp(rng.normal(size=(n, 2)), 190, 3) * (0.72 + 0.28 * np.sin(2 * np.pi * t / dur * 2))[:, None] * 5.0; x += bp(rng.normal(size=(n, 2)), 260, 620) * 0.22 * (0.5 + 0.5 * np.sin(2 * np.pi * t / dur * 3 + 1))[:, None]; r = np.random.default_rng(12)
    for _ in range(int(1.5 * dur)):                                                          # des grappes de bulles
        i0 = r.integers(0, n - 30000); p = r.uniform(0.2, 0.8)
        for k in range(r.integers(3, 8)):
            i = i0 + int(k * r.uniform(0.03, 0.08) * SR); d = int(r.uniform(0.03, 0.08) * SR)
            if i + d >= n: break
            q = np.arange(d) / SR; f0 = r.uniform(280, 780); s = np.sin(2 * np.pi * (f0 * q + f0 * 4 * q * q)) * np.exp(-q * 46) * np.minimum(q / 0.004, 1) * r.uniform(0.5, 1.6); x[i:i + d, 0] += s * p; x[i:i + d, 1] += s * (1 - p)
    return norm(loopable(lp(x, 1500), 1.5), 0.42)


if __name__ == "__main__":
    what = sys.argv[1:] or ["musique", "ambiance", "bruits", "bruits2", "bruits3", "roues", "ville", "betes", "grotte", "aventures", "nuages", "mer", "abysses", "lave", "maisons"]
    if "abysses" in what:
        for k, v in sfx_abysses().items(): write(k, v, 3, True)
        write("sous_leau", sous_leau(), 2)
    if "mer" in what:
        for k, v in sfx_mer().items(): write(k, v, 3, True)
    if "lave" in what: write("lave", lava(), 2)
    if "mer" in what or "sifflet" in what:
        for k, v in sfx_sifflet().items(): write(k, v, 3, True)
    if "maisons" in what:
        for k, v in sfx_maisons().items(): write(k, v, 3, True)
    if "v025" in what:
        for k, v in sfx_v025().items(): write(k, v, 3, True)
    if "nuages" in what:
        for k, v in sfx_nuages().items(): write(k, v, 3, v.ndim == 1)
    if "circuit" in what:
        for k, v in sfx_circuit().items(): write(k, v, 3, True)
    if "vol" in what:
        for k, v in sfx_vol().items(): write(k, v, 3, True)
    if "aventures" in what:
        for k, v in sfx_aventures().items(): write(k, v, 3, True)
    if "grotte" in what:
        for k, v in sfx_grotte().items(): write(k, v, 3, True)
    if "betes" in what:
        for k, v in sfx_betes().items(): write(k, v, 3, True)
    if "ville" in what:
        for k, v in sfx_ville().items(): write(k, v, 3, True)
    if "bruits3" in what:
        for k, v in sfx3().items(): write(k, v, 3, v.ndim == 2 and k not in ("visite",))
    if "bruits2" in what:
        for k, v in sfx2().items(): write(k, v, 3, v.ndim == 2 and k not in ("niveau", "succes", "gong", "depart"))
        write("pluie", rain(), 2); write("vent", wind(), 2)
    if "musique" in what: write("musique_titre", music_title(), 4); write("musique_jour", music_day(), 4); write("musique_nuit", music_night(), 4); write("ocarina", ocarina(), 3, True)
    if "ambiance" in what: write("vagues", waves(), 2); write("oiseaux", birds(), 2); write("grillons", crickets(), 2); write("riviere", water_loop(8, 380, 2600, 26, 0.45), 2); write("cascade", water_loop(7, 220, 5200, 8, 0.6), 2); write("feu", fire(), 2, True)
    if "roues" in what: write("roule", rolling(), 2, True); write("sonnette", bike_bell(), 3, True)
    if "bruits" in what:
        for k, v in sfx().items(): write(k, v, 3, v.ndim == 2 and k not in ("magie", "quete"))
    fs = os.listdir(OUT); print(len(fs), "sons,", round(sum(os.path.getsize(os.path.join(OUT, x)) for x in fs if x.endswith(".ogg")) / 1e6, 2), "Mo")
