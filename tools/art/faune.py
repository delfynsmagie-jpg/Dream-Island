"""Poissons, insectes et fossiles : modeles (faune.glb) et fiches (data/faune.json).

Poissons : tete vers +X, ventre vers -Y. Insectes : tete vers +Z ; UV2.x = +1 ou -1 sur les ailes, que le
shader « aile » fait battre. Usage : python tools/art/faune.py [fiches]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, leaf, finish as _finish, R_  # noqa: E402

H = hexc
PI = np.pi
DATA = os.path.join(os.path.dirname(__file__), "..", "..", "data")
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models")


def shell(pts, col, col2=None, th=0.006, seg=None):
    """Petite nageoire ou aile plate (contour x, y), degrade du bord d'attache vers la pointe."""
    m = extrude(pts, th, "objet", col)
    if col2 is not None:
        P = np.asarray(pts, float); a = P[0]; d = np.linalg.norm(m.v[:, :2] - a, axis=1); k = np.clip(d / d.max(), 0, 1)[:, None]; m.c[:, :3] = H(col) * (1 - k) + H(col2) * k if isinstance(col, str) else col * (1 - k) + H(col2) * k
    else: m.c[:, :3] = H(col) if isinstance(col, str) else col
    return z2(m)


def eye(x, y, z, r, s, iris="#1d1b28", white="#ffffff"):
    return [Sp(r, r, r * 0.55, x, y, s * z, 0, H(white), 10, 7), Sp(r * 0.62, r * 0.62, r * 0.45, x + r * 0.10, y, s * (z + r * 0.30), 0, H(iris), 8, 6), Sp(r * 0.2, r * 0.2, r * 0.2, x + r * 0.28, y + r * 0.25, s * (z + r * 0.62), 0, H("#ffffff"), 5, 4)]


def fish(L=0.40, Hh=0.15, W=0.085, back="#7A8FA8", belly="#EEF3F6", fin="#8FA5BC", tail="fourche", prof=None, motif=None, m2="#33405a", eye_r=0.017, dorsal=(0.10, -0.12, 0.055), mouth=0.0, barb=0, fin2=None, big_fins=1.0):
    """Corps ventru, dos sombre et ventre clair, queue et nageoires. motif : rayures, taches, bandes, ligne, None."""
    prof = prof or [(0.0, 0.10), (0.07, 0.42), (0.18, 0.76), (0.34, 1.0), (0.52, 0.96), (0.70, 0.66), (0.86, 0.33), (1.0, 0.20)]
    t = np.linspace(0, 1, 15); r = np.interp(t, [p[0] for p in prof], [p[1] for p in prof]); seg = 16; a = np.linspace(0, 2 * PI, seg + 1); V, C, U = [], [], []; b, w = H(back), H(belly)
    for i, tt in enumerate(t):
        for q in a:
            y, z = np.sin(q), np.cos(q); V.append((L * (0.5 - tt), y * r[i] * Hh * 0.5 + mouth * (1 - tt) ** 4, z * r[i] * W * 0.5)); k = np.clip(y * 1.6 + 0.35, 0, 1); c = w * (1 - k) + b * k
            if motif == "rayures" and np.sin(tt * 26) > 0.35 and y > -0.35 and 0.18 < tt < 0.92: c = H(m2)
            if motif == "bandes" and np.sin(tt * 13.5 + 0.6) > 0.55 and 0.14 < tt < 0.95: c = H(m2)
            if motif == "taches" and np.sin(tt * 31 + y * 7) * np.sin(q * 5 + tt * 17) > 0.42 and y > -0.2: c = H(m2)
            if motif == "ligne" and abs(y - 0.12) < 0.17 and tt > 0.16: c = H(m2)
            if motif == "plaques" and np.sin(tt * 9 + 1.2) + np.sin(q * 2 + 0.6) > 0.75: c = H(m2)
            V[-1] = V[-1]; C.append(c); U.append((0, 0))
    m = Mesh(V, grid_faces(15, seg + 1), mat="objet"); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n * (m.v - [0, 0, 0]) * [0, 1, 1], 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); ms = [z2(m)]; x0 = -L * 0.5; f2 = fin2 or fin
    for q in (0, 14):                                                       # bouts fermes
        ms.append(Sp(L * 0.02, r[q] * Hh * 0.5, r[q] * W * 0.5, L * (0.5 - t[q]), mouth if q == 0 else 0, 0, 0, C[q * (seg + 1) + 4], 8, 6))
    T_ = Hh * 0.72
    tails = {"fourche": [(0, 0), (-0.32, 0.62), (-1.0, 1.0), (-0.62, 0.30), (-0.52, 0), (-0.62, -0.30), (-1.0, -1.0), (-0.32, -0.62)], "ronde": [(0, 0.05), (-0.35, 0.62), (-0.80, 0.66), (-1.02, 0.30), (-1.06, 0), (-1.02, -0.30), (-0.80, -0.66), (-0.35, -0.62)], "voile": [(0, 0), (-0.40, 0.85), (-1.35, 1.35), (-1.65, 0.70), (-1.25, 0.20), (-1.50, -0.40), (-1.25, -1.20), (-0.40, -0.80)], "droite": [(0, 0.04), (-0.36, 0.66), (-0.92, 0.80), (-0.84, 0), (-0.92, -0.80), (-0.36, -0.66)]}
    if tail: q = shell([(x * T_ * 0.62, y * T_ * 0.62) for x, y in tails[tail]][::-1], H(fin), f2); q.translate(x0 + 0.010, 0, 0); ms.append(q)
    if dorsal: d0, d1, dh = dorsal; q = shell([(d1 * L / 0.4, 0), (d0 * L / 0.4, 0), (d0 * L / 0.4 - 0.035, dh), (d1 * L / 0.4 + 0.01, dh * 0.45)], H(fin), f2); q.translate(0, Hh * 0.40, 0); ms.append(q)
    q = shell([(-0.16 * L / 0.4, 0), (-0.13 * L / 0.4, -0.042 * big_fins), (-0.07 * L / 0.4, 0)], H(fin), f2); q.translate(0, -Hh * 0.30, 0); ms.append(q)
    for s in (1, -1): q = shell([(0, 0), (-0.075 * big_fins, 0.018), (-0.095 * big_fins, -0.030 * big_fins), (-0.040, -0.040 * big_fins)][::-1], H(fin), f2, 0.004); q.transform(T(L * 0.20, -Hh * 0.10, s * W * 0.40) @ Ry(-s * 34)); ms.append(q)
    for s in (1, -1): ms += eye(L * 0.36, Hh * 0.10 + mouth * 0.6, W * 0.5 * np.interp(0.14, t, r) - 0.002, eye_r, s)
    for k in range(barb): s = 1 if k % 2 else -1; ms.append(Tu([(L * 0.47, -Hh * 0.10, s * 0.014), (L * 0.52, -Hh * 0.22, s * 0.05), (L * 0.46, -Hh * 0.42, s * 0.07)], [0.005, 0.0015], 0, H(back) * 0.7, 5, n=8))
    return ms


def anguille():
    t = np.linspace(0, 1, 26); P = np.stack([0.30 - 0.60 * t, 0.035 * np.sin(t * 7.5), 0.050 * np.sin(t * 7.5 + 1.2)], 1); ms = [z2(sweep(P, np.interp(t, [0, 0.08, 0.5, 1], [0.026, 0.036, 0.034, 0.008]), 10, "objet", H("#4C5A48")))]; m = ms[0]; k = np.clip((np.interp(m.v[:, 0], P[::-1, 0], P[::-1, 1]) - m.v[:, 1]) * 60, 0, 1)[:, None]; m.c[:, :3] = m.c[:, :3] * (1 - k) + H("#D9D3A0") * k
    for s in (1, -1): ms += eye(0.275, 0.012, 0.062 + s * 0.001 if s > 0 else -0.010, 0.010, s)
    return ms


def flat_fish(col="#A98B62", spots="#7E6240", ray=False):
    ms = []; a = np.linspace(0, 2 * PI, 33)[:-1]; pts = [(np.cos(q) * (0.20 if not ray else 0.17) * (1 + (0.30 * abs(np.sin(q)) ** 3 if ray else 0)), np.sin(q) * (0.115 if not ray else 0.235) * (1 - (0.35 * abs(np.cos(q)) if ray else 0))) for q in a]; m = extrude(pts, 0.030, "objet", H(col), 0.012); m.transform(Rx(-90)); ms.append(z2(m)); ms.append(Sp(0.13, 0.026, 0.075, 0.01, 0.012, 0, 0, H(col) * 1.04, 14, 8))
    for i in range(11): q = R_.uniform(0, 2 * PI); r = R_.uniform(0.02, 0.10); ms.append(Sp(0.013, 0.004, 0.013, np.cos(q) * r * 1.3, 0.030 - r * 0.08, np.sin(q) * r * 0.8, 0, H(spots), 8, 4))
    if ray: ms.append(Tu([(-0.15, 0.0, 0), (-0.28, 0.01, 0.01), (-0.42, 0.0, -0.01)], [0.012, 0.002], 0, H(col) * 0.85, 6, n=9))
    else: q = shell([(-0.19, 0.03), (-0.27, 0.055), (-0.25, 0), (-0.27, -0.055), (-0.19, -0.03)], H(col) * 0.9); q.transform(Rx(-90)); ms.append(q)
    for s in (1, -1): ms += [Sp(0.016, 0.016, 0.016, 0.125, 0.036, s * 0.026, 0, H("#ffffff"), 8, 6), Sp(0.010, 0.010, 0.010, 0.132, 0.046, s * 0.026, 0, H("#1d1b28"), 7, 5)]
    return ms


def crustace(col="#E0664A", long=False, claw=1.0):
    c = H(col); ms = []
    if not long: ms += [Sp(0.135, 0.062, 0.100, 0, 0.075, 0, 0, c, 16, 10), Sp(0.10, 0.03, 0.07, 0, 0.045, 0.01, 0, H("#F6D2B0"), 12, 6)]
    else:
        for i in range(6): ms.append(Sp(0.050 - i * 0.004, 0.044 - i * 0.004, 0.036, 0, 0.060, 0.10 - i * 0.050, 0, c * (1.0 - 0.05 * (i % 2)), 12, 8))
        for k in (-1, 0, 1): ms.append(Sp(0.030, 0.008, 0.036, k * 0.040, 0.045, -0.215 + abs(k) * 0.016, 0, c * 0.92, 10, 5))
        for s in (1, -1): ms.append(Tu([(s * 0.018, 0.085, 0.13), (s * 0.06, 0.15, 0.22), (s * 0.12, 0.13, 0.30)], [0.004, 0.0015], 0, c * 0.9, 5, n=8))
    z0 = 0.075 if not long else 0.12
    for s in (1, -1):
        ms += [Tu([(s * (0.10 if not long else 0.04), 0.075, z0 * 0.6), (s * 0.165, 0.09, z0 + 0.02), (s * 0.150, 0.095, z0 + 0.075)], 0.017 * claw, 0, c, 8, n=8)]; m = Sp(0.036 * claw, 0.026 * claw, 0.052 * claw, 0, 0, 0, 0, c * 1.05, 12, 8); m.transform(T(s * 0.140, 0.10, z0 + 0.115)); ms.append(m); n = Sp(0.015 * claw, 0.017 * claw, 0.036 * claw, 0, 0, 0, 0, c * 1.05, 9, 6); n.transform(T(s * 0.100, 0.10, z0 + 0.130) @ Ry(s * 24)); ms.append(n)
        for k in range(3): zz = 0.045 - k * 0.045 - (0.02 if long else 0); x1 = 0.11 if not long else 0.045; ms.append(Tu([(s * x1 * 0.8, 0.065, zz), (s * (x1 + 0.055), 0.085, zz - 0.01), (s * (x1 + 0.085), 0.004, zz - 0.02)], [0.010, 0.005], 0, c * 0.9, 6, n=7))
        ex = 0.040 if not long else 0.020; ez = 0.085 if not long else 0.135; ms += [Cy(0.006, 0.006, 0.040, s * ex, 0.105, ez, 0, c, 6), Sp(0.016, 0.018, 0.016, s * ex, 0.155, ez, 0, H("#ffffff"), 8, 6), Sp(0.009, 0.011, 0.007, s * ex, 0.156, ez + 0.012, 0, H("#1d1b28"), 7, 5)]
    return ms


def pieuvre():
    c = H("#D9708A"); ms = [Sp(0.085, 0.100, 0.085, 0, 0.175, -0.01, 0, c, 16, 11), Sp(0.080, 0.05, 0.080, 0, 0.095, 0, 0, c, 14, 8)]
    for i in range(8): a = i * PI / 4 + 0.2; d = np.array([np.sin(a), 0, np.cos(a)]); t2 = np.cross(d, [0, 1, 0]) * (0.05 if i % 2 else -0.05); ms.append(Tu([tuple(d * 0.05 + [0, 0.08, 0]), tuple(d * 0.13 + [0, 0.035, 0]), tuple(d * 0.20 + [0, 0.014, 0] + t2), tuple(d * 0.21 + [0, 0.045, 0] + t2 * 2.0)], [0.026, 0.006], 0, c, 8, n=12))
    for s in (1, -1): ms += [Sp(0.018, 0.022, 0.012, s * 0.034, 0.150, 0.070, 0, H("#ffffff"), 9, 7), Sp(0.010, 0.014, 0.008, s * 0.034, 0.150, 0.080, 0, H("#1d1b28"), 8, 6)]
    return ms


def meduse():
    ms = [La([(0.115, 0), (0.125, 0.030), (0.105, 0.080), (0.060, 0.115), (0, 0.125)], 0, 0.17, 0, 0, H("#BFC7FF"), 20, glow=0.25), La([(0, 0.02), (0.10, 0.006), (0.115, 0)], 0, 0.168, 0, 0, H("#F7C6E4"), 20, glow=0.2)]
    for i in range(9): a = i * 2 * PI / 9; r = 0.085 if i % 2 else 0.05; ms.append(Tu([(np.sin(a) * r, 0.18, np.cos(a) * r), (np.sin(a) * r * 1.2, 0.10, np.cos(a) * r * 1.1), (np.sin(a + 0.4) * r, 0.05, np.cos(a + 0.4) * r), (np.sin(a) * r * 1.15, 0.0, np.cos(a) * r * 1.15)], [0.008, 0.002], 0, H("#E3B9F2") if i % 2 else H("#BFC7FF"), 5, n=11, glow=0.2))
    return ms


def hippocampe():
    c = H("#F0A640"); P = [(0.02, 0.33, 0), (-0.02, 0.27, 0), (0.035, 0.19, 0), (0.01, 0.10, 0), (-0.035, 0.05, 0), (-0.01, 0.01, 0), (0.030, 0.030, 0), (0.012, 0.055, 0)]; ms = [Tu(P, [0.022, 0.036, 0.046, 0.034, 0.022, 0.016, 0.011, 0.007], 0, c, 10, n=30), Sp(0.034, 0.030, 0.026, 0.032, 0.335, 0, 0, c, 12, 8), Tu([(0.05, 0.330, 0), (0.105, 0.310, 0)], [0.013, 0.016], 0, c, 8, n=3)]
    for i, (x, y) in enumerate(((0.015, 0.372), (-0.010, 0.352), (-0.022, 0.318))): ms.append(Sp(0.010, 0.016, 0.006, x, y, 0, 0, H("#E5685A"), 7, 5))
    q = shell([(-0.02, 0.0), (-0.075, 0.035), (-0.080, -0.025), (-0.03, -0.04)], H("#F7D08A"), "#E5685A"); q.translate(0.0, 0.20, 0); ms.append(q)
    for s in (1, -1): ms += eye(0.045, 0.342, 0.022, 0.011, s)
    return ms


def lune():
    ms = fish(0.34, 0.30, 0.085, "#7F8FB5", "#E4EAF4", "#6D7CA2", None, [(0, 0.2), (0.08, 0.55), (0.25, 0.92), (0.5, 1.0), (0.75, 0.95), (0.92, 0.70), (1, 0.4)], None, dorsal=None, eye_r=0.016)
    for s in (1, -1): q = shell([(-0.02, 0), (-0.10, 0.0), (-0.115, 0.15), (-0.075, 0.17)] if s > 0 else [(-0.10, 0.0), (-0.02, 0), (-0.075, -0.17), (-0.115, -0.15)], H("#6D7CA2")); q.translate(-0.02, s * 0.12, 0); ms.append(q)
    return ms


def lanterne():
    ms = fish(0.30, 0.19, 0.13, "#3D3556", "#6E5F8E", "#54497A", "ronde", [(0, 0.55), (0.12, 0.85), (0.35, 1.0), (0.6, 0.72), (0.85, 0.32), (1, 0.18)], None, dorsal=(-0.02, -0.10, 0.04), eye_r=0.020); ms += [Tu([(0.05, 0.085, 0), (0.11, 0.185, 0), (0.185, 0.165, 0)], [0.007, 0.004], 0, H("#54497A"), 6, n=10), Sp(0.022, 0.022, 0.022, 0.192, 0.158, 0, 0, H("#FFE58A"), 10, 7, glow=1.0)]
    for i in range(5): ms.append(St(0.009, 0.145 - 0.004 * abs(i - 2), -0.045, (i - 2) * 0.018, 0, H("#FFFFFF"), 0.008))
    return ms


def axolotl():
    c = H("#F5B3C4"); ms = [Tu([(0.10, 0.045, 0), (0, 0.050, 0), (-0.12, 0.040, 0), (-0.26, 0.050, 0.03)], [0.046, 0.050, 0.034, 0.006], 0, c, 12, n=18), Sp(0.066, 0.046, 0.064, 0.145, 0.062, 0, 0, c, 14, 9)]
    for s in (1, -1):
        for k in range(3): ms.append(Tu([(0.115, 0.075, s * 0.045), (0.085 - k * 0.02, 0.115 + 0.012 * (2 - k), s * (0.085 + 0.012 * k)), (0.075 - k * 0.028, 0.140 + 0.018 * (1 - k), s * (0.115 + 0.010 * k))], [0.009, 0.004], 0, H("#E5637F"), 6, n=7))
        ms += eye(0.175, 0.080, 0.046, 0.010, s)
        for x in (0.06, -0.08): ms.append(Tu([(x, 0.035, s * 0.035), (x + 0.02, 0.018, s * 0.075), (x + 0.045, 0.006, s * 0.080)], [0.013, 0.008], 0, c, 6, n=6))
    q = shell([(0.02, 0), (-0.24, 0.0), (-0.20, 0.045), (-0.06, 0.038)], H("#F9CBD6"), "#E99BB2"); q.translate(-0.02, 0.055, 0); return ms + [q]


# ---------------------------------------------------------------------------------- insectes
def wing(pts, base, edge, s, z=0.0, spots=(), y=0.0, tilt=0.0):
    """Aile plate : s = +1 a gauche, -1 a droite ; bord sombre, taches claires. UV2.x porte le cote."""
    P = np.asarray(pts, float) * [s, 1]; P = P if s > 0 else P[::-1]; c = P.mean(0); n = len(P); rings = []
    for k in (0.0, 0.45, 0.80, 1.0): rings.append(c + (P - c) * k)
    V = np.concatenate(rings); m = Mesh(np.c_[V[:, 0], np.zeros(len(V)), V[:, 1]], grid_faces(4, n, close_v=True), mat="objet"); m.n[:] = (0, 1, 0); col = [H(base), H(base), H(base) * 0.96, H(edge)]; m.c[:, :3] = np.repeat(np.array(col), n, 0); out = [m]
    for (x, zz, r, cc) in spots: d = disc(r, 9, 0.0015, "objet", H(cc)); d.translate(x * s, 0, zz); out.append(d)
    m = merge(out); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.v[:, 1] -= 0.0008; m = merge([m, b]); m.translate(0, y, z); m.c[:, 3] = 1.0; m.uv2 = np.tile([float(s), 0.0], (len(m.v), 1)).astype(F32); m.mat = "aile"; return m


UP = [(0.004, 0.0), (0.030, 0.050), (0.075, 0.085), (0.118, 0.092), (0.130, 0.070), (0.112, 0.030), (0.080, -0.004), (0.030, -0.012)]
LOW = [(0.004, 0.0), (0.040, -0.004), (0.085, -0.012), (0.100, -0.040), (0.082, -0.078), (0.050, -0.088), (0.022, -0.060)]
TAILED = [(0.004, 0.0), (0.040, -0.004), (0.085, -0.012), (0.098, -0.042), (0.080, -0.072), (0.078, -0.120), (0.064, -0.118), (0.054, -0.078), (0.022, -0.060)]


def papillon(a, b, e, spots=(), spots2=(), low=LOW, body="#3a3140", k=1.0, glow=0.0):
    ms = [Sp(0.0075, 0.0075, 0.045, 0, 0, -0.005, 0, H(body), 8, 6), Sp(0.009, 0.009, 0.010, 0, 0.002, 0.044, 0, H(body), 8, 6)]
    for s in (1, -1): ms += [wing(UP, a, e, s, 0.004, spots), wing(low, b, e, s, -0.004, spots2, -0.002), Tu([(s * 0.003, 0.006, 0.050), (s * 0.018, 0.018, 0.085), (s * 0.026, 0.018, 0.096)], [0.0016, 0.0028], 0, H(body), 4, n=6)]
    for m in ms:
        m.transform(S(k, k, k))
        if glow and m.mat == "aile": m.uv2[:, 1] = glow
    return ms


def beetle(c, c2=None, L=1.0, horn=None, spots=0, stripe=None, legs="#2a2430"):
    c = H(c); c2 = H(c2) if c2 else c * 0.75; ms = [Sp(0.040, 0.030, 0.056, 0, 0.032, -0.012, 0, c, 14, 9), Sp(0.031, 0.022, 0.022, 0, 0.030, 0.045, 0, c2, 12, 7), Sp(0.018, 0.014, 0.014, 0, 0.026, 0.066, 0, c2 * 0.8, 9, 6), Tu([(0, 0.0635, 0.035), (0, 0.0655, -0.01), (0, 0.045, -0.062)], 0.0016, 0, c * 0.55, 4, n=8)]
    for i in range(spots): s = 1 if i % 2 else -1; z = 0.018 - (i // 2) * 0.026; x = 0.018 + 0.004 * (i // 2 == 1); ms.append(Sp(0.0078, 0.003, 0.0078, s * x, 0.032 + 0.030 * np.sqrt(max(0.05, 1 - (x / 0.040) ** 2 - ((z + 0.012) / 0.056) ** 2)), z, 0, H("#2a2430"), 8, 4))
    for s in (1, -1):
        for k in range(3): z = 0.036 - k * 0.030; ms.append(Tu([(s * 0.026, 0.022, z), (s * 0.056, 0.032, z + 0.010 - k * 0.012), (s * 0.066, 0.001, z + 0.016 - k * 0.018)], [0.004, 0.002], 0, H(legs), 5, n=6))
        ms.append(Tu([(s * 0.008, 0.030, 0.076), (s * 0.026, 0.044, 0.092)], [0.0018, 0.0028], 0, H(legs), 4, n=4))
        if horn == "lucane": ms.append(Tu([(s * 0.010, 0.026, 0.074), (s * 0.034, 0.030, 0.104), (s * 0.012, 0.032, 0.134)], [0.0065, 0.0025], 0, c2 * 0.8, 6, n=8))
    if horn == "corne": ms.append(Tu([(0, 0.030, 0.074), (0, 0.046, 0.104), (0, 0.080, 0.112)], [0.008, 0.003], 0, c2 * 0.8, 7, n=8))
    for m in ms: m.transform(S(L, L, L))
    return ms


def bee(a="#F6C453", b="#4a3428", k=1.0, fat=1.0):
    ms = [Sp(0.018 * fat, 0.017 * fat, 0.018, 0, 0.0, 0.020, 0, H("#E8B24A") if fat < 1.2 else H("#F2A93B"), 10, 7), Sp(0.013, 0.013, 0.012, 0, 0.0, 0.042, 0, H(b), 9, 6)]
    for i in range(4): ms.append(Sp(0.020 * fat * (1 - 0.13 * i), 0.019 * fat * (1 - 0.13 * i), 0.011, 0, -0.001 * i, 0.002 - i * 0.012, 0, H(a if i % 2 == 0 else b), 10, 6))
    for s in (1, -1): ms += [wing([(0.004, 0.0), (0.026, 0.018), (0.058, 0.016), (0.062, 0.0), (0.040, -0.012)], "#E8F2FF", "#B9CBE6", s, 0.016, (), 0.014), Tu([(s * 0.005, 0.008, 0.052), (s * 0.016, 0.018, 0.066)], [0.0015, 0.0025], 0, H(b), 4, n=4)]
    for m in ms: m.transform(S(k, k, k))
    return ms


def libellule(c="#4FB3C9", e="#2c5a78"):
    ms = [Sp(0.012, 0.012, 0.018, 0, 0, 0.024, 0, H(c), 10, 7), Sp(0.015, 0.012, 0.011, 0, 0.001, 0.048, 0, H(e), 10, 7), Tu([(0, 0, 0.01), (0, 0.004, -0.07), (0, -0.002, -0.135)], [0.0075, 0.005], 0, H(c), 7, n=12)]
    for s in (1, -1): ms += [wing([(0.004, 0.004), (0.050, 0.018), (0.112, 0.014), (0.118, 0.002), (0.060, -0.008), (0.004, -0.004)], "#E6F6FF", c, s, 0.026, (), 0.006), wing([(0.004, 0.004), (0.045, 0.008), (0.104, -0.002), (0.106, -0.016), (0.050, -0.020), (0.004, -0.006)], "#E6F6FF", c, s, 0.006, (), 0.004), Sp(0.007, 0.008, 0.007, s * 0.010, 0.003, 0.052, 0, H("#1d2b3a"), 7, 5)]
    return ms


def sauteur(c="#7DBB4E", d="#4E8A3A", wings=True):
    ms = [Sp(0.016, 0.018, 0.060, 0, 0.034, -0.012, 0, H(c), 10, 7), Sp(0.015, 0.018, 0.018, 0, 0.042, 0.050, 0, H(c) * 1.05, 10, 7)]
    if wings: ms.append(Sp(0.013, 0.014, 0.062, 0, 0.046, -0.030, 0, H(d), 9, 6))
    for s in (1, -1):
        ms += [Tu([(s * 0.014, 0.034, -0.010), (s * 0.030, 0.082, -0.050), (s * 0.034, 0.002, -0.085)], [0.0085, 0.0025], 0, H(d), 6, n=9), Sp(0.005, 0.007, 0.005, s * 0.012, 0.050, 0.058, 0, H("#1d1b28"), 6, 5), Tu([(s * 0.005, 0.056, 0.062), (s * 0.018, 0.078, 0.095), (s * 0.030, 0.070, 0.135)], [0.0016, 0.0008], 0, H(d), 4, n=7)]
        for z in (0.026, 0.002): ms.append(Tu([(s * 0.012, 0.028, z), (s * 0.034, 0.038, z + 0.012), (s * 0.040, 0.001, z + 0.018)], [0.0035, 0.0018], 0, H(d), 5, n=5))
    return ms


def cigale():
    ms = [Sp(0.022, 0.020, 0.050, 0, 0.024, -0.004, 0, H("#6E7A4A"), 12, 8), Sp(0.026, 0.017, 0.016, 0, 0.024, 0.048, 0, H("#7F8C55"), 11, 7)]
    for s in (1, -1): ms += [Sp(0.008, 0.008, 0.008, s * 0.024, 0.026, 0.054, 0, H("#C9553F"), 7, 5), wing([(0.002, 0.03), (0.030, 0.026), (0.036, -0.030), (0.020, -0.090), (0.002, -0.070)], "#EAF3E0", "#8FA36A", s, 0.0, (), 0.043)]
    return ms


def mante():
    c = H("#86C06A"); ms = [Tu([(0, 0.055, -0.080), (0, 0.062, -0.010), (0, 0.120, 0.045)], [0.018, 0.009], 0, c, 9, n=12), Sp(0.020, 0.014, 0.012, 0, 0.134, 0.052, 0, c, 9, 6), Sp(0.017, 0.012, 0.050, 0, 0.070, -0.045, 0, H("#6AA652"), 9, 6)]
    for s in (1, -1):
        ms += [Sp(0.007, 0.008, 0.007, s * 0.018, 0.140, 0.056, 0, H("#F3F0C8"), 6, 5), Tu([(s * 0.006, 0.108, 0.038), (s * 0.026, 0.088, 0.075), (s * 0.018, 0.122, 0.098), (s * 0.012, 0.098, 0.112)], [0.007, 0.0028], 0, c, 6, n=12)]
        for z in (0.0, -0.030): ms.append(Tu([(s * 0.008, 0.060, z), (s * 0.045, 0.078, z + 0.005), (s * 0.060, 0.001, z + 0.010)], [0.0035, 0.0018], 0, c * 0.85, 5, n=6))
    return ms


def phasme():
    c = H("#9A7A52"); ms = [Tu([(0, 0.030, -0.11), (0, 0.036, 0.0), (0, 0.032, 0.11)], [0.0065, 0.0060], 0, c, 7, n=10), Sp(0.009, 0.008, 0.012, 0, 0.034, 0.118, 0, c * 1.05, 8, 5)]
    for s in (1, -1):
        for z in (0.07, 0.0, -0.05): ms.append(Tu([(s * 0.004, 0.032, z), (s * 0.055, 0.050, z + 0.02), (s * 0.080, 0.001, z + 0.03)], [0.0032, 0.0016], 0, c * 0.9, 5, n=6))
        ms.append(Tu([(s * 0.004, 0.038, 0.125), (s * 0.02, 0.05, 0.18)], [0.0016, 0.0010], 0, c, 4, n=4))
    return ms


def escargot():
    ms = [Tu([(0, 0.014, -0.085), (0, 0.016, 0.0), (0, 0.022, 0.060), (0, 0.055, 0.082)], [0.008, 0.024, 0.020, 0.016], 0, H("#E9CFA0"), 10, n=16)]
    for i in range(26): t = i / 25; a = t * 4.6 * PI; r = 0.046 * (1 - t) ** 0.8; ms.append(Sp(0.030 * (1 - 0.70 * t), 0.030 * (1 - 0.70 * t), 0.030 * (1 - 0.70 * t), 0.018 * t, 0.066 + np.sin(a) * r, -0.018 + np.cos(a) * r, 0, mixc(H("#C97B55"), H("#F0C08A"), np.array([0.5 + 0.5 * np.sin(a * 1.5)]))[0], 9, 6))
    for s in (1, -1): ms += [Tu([(s * 0.007, 0.062, 0.088), (s * 0.016, 0.092, 0.100)], [0.0035, 0.0025], 0, H("#E9CFA0"), 5, n=4), Sp(0.0055, 0.0055, 0.0055, s * 0.017, 0.096, 0.101, 0, H("#3a3140"), 6, 5)]
    return ms


# ---------------------------------------------------------------------------------- fossiles
STONE_C, BONE = H("#B8A78E"), H("#F2E8D2")


def slab(seed=1, s=(0.17, 0.045, 0.14)):
    r = np.random.default_rng(seed); m = ellipsoid(s, (0, s[1] * 0.8, 0), 14, 7, "objet", STONE_C); m.v[:, [0, 2]] *= 1 + 0.10 * np.sin(np.arctan2(m.v[:, 0], m.v[:, 2]) * 3 + seed)[:, None]; m.v[:, 1] = np.clip(m.v[:, 1], 0, s[1] * 1.42); m.v += r.uniform(-0.003, 0.003, m.v.shape); m.recompute_normals(); return z2(m)


def ammonite():
    ms = []; n = 46
    for i in range(n): t = i / (n - 1); a = t * 5.4 * PI; r = 0.128 * (1 - t) ** 0.85 + 0.004; k = 0.040 * (1 - t * 0.86); ms.append(Sp(k, k * 0.86, k * 0.62, np.cos(a) * r, 0.145 + np.sin(a) * r, 0, 0, mixc(H("#C98F5E"), H("#F0CFA0"), np.array([0.5 + 0.5 * (i % 2)]))[0], 9, 6))
    return ms


def trilobite():
    c = H("#A98662"); ms = [slab(2), Sp(0.085, 0.030, 0.050, 0, 0.062, 0.072, 0, c, 14, 8), Sp(0.040, 0.034, 0.040, 0, 0.066, 0.070, 0, c * 1.12, 12, 7)]
    for i in range(8): w = 0.080 - 0.006 * i; z = 0.034 - i * 0.019; ms += [Tu([(-w, 0.052, z - 0.012), (-0.022, 0.074, z), (0.022, 0.074, z), (w, 0.052, z - 0.012)], 0.0088, 0, c * (1.0 + 0.07 * (i % 2)), 6, n=11)]
    return ms + [Sp(0.032, 0.016, 0.024, 0, 0.060, -0.122, 0, c, 10, 6)]


def dent():
    m = extrude([(-0.075, 0.10), (-0.060, 0.02), (0.0, -0.13), (0.060, 0.02), (0.075, 0.10), (0.0, 0.075)][::-1], 0.040, "objet", BONE, 0.014); m.c[m.v[:, 1] > 0.055, :3] = H("#A98662"); m.translate(0, 0.135, 0); return [z2(m)]


def feuille_f():
    ms = [slab(5)]
    for i in range(7):
        z = 0.075 - i * 0.026; w = 0.075 * np.sin((i + 1.2) / 8.4 * PI)
        for s in (1, -1): ms.append(Tu([(0, 0.066, z), (s * w * 0.6, 0.066, z + 0.014), (s * w, 0.063, z + 0.030)], [0.0065, 0.0030], 0, H("#6E5A44"), 5, n=6))
    return ms + [Tu([(0, 0.067, 0.098), (0.004, 0.068, 0), (0, 0.066, -0.110)], 0.0055, 0, H("#5E4A38"), 6, n=8)]


def poisson_f():
    ms = [slab(8), Sp(0.026, 0.012, 0.022, 0.090, 0.066, 0, 0, BONE, 10, 6), Sp(0.006, 0.005, 0.006, 0.096, 0.076, 0.004, 0, H("#5E4A38"), 6, 4), Tu([(0.085, 0.066, 0), (-0.085, 0.066, 0)], 0.0055, 0, BONE, 6, n=3)]
    for i in range(8):
        x = 0.060 - i * 0.018; w = 0.052 * np.sin((8 - i) / 9 * PI * 0.85)
        for s in (1, -1): ms.append(Tu([(x, 0.066, 0), (x - 0.012, 0.064, s * w)], [0.0042, 0.0020], 0, BONE, 5, n=4))
    for s in (1, -1): ms.append(Tu([(-0.085, 0.066, 0), (-0.120, 0.063, s * 0.040)], [0.006, 0.0025], 0, BONE, 5, n=4))
    return ms


def oeuf_f():
    m = ellipsoid((0.085, 0.115, 0.085), (0, 0.130, 0), 18, 13, "objet", H("#D9C4A0")); g = np.sin(m.v[:, 0] * 90) * np.sin(m.v[:, 1] * 70 + 1) * np.sin(m.v[:, 2] * 85 + 2) > 0.25; m.c[g, :3] = H("#A98662"); return [z2(m), slab(3, (0.12, 0.030, 0.11))]


def empreinte():
    ms = [slab(6, (0.18, 0.040, 0.17)), La([(0.050, 0.006), (0.036, 0.001), (0, 0.0)], 0, 0.0585, -0.045, 0, H("#7E6A52"), 16)]
    for a in (-34, 0, 34): m = La([(0.020, 0.005), (0.014, 0.001), (0, 0.0)], 0, 0, 0, 0, H("#7E6A52"), 12); m.transform(T(0, 0.0585, -0.045) @ Ry(a) @ T(0, 0, 0.098) @ S(1.0, 1.0, 2.1)); ms.append(m)
    return ms


def ambre():
    m = ellipsoid((0.10, 0.125, 0.075), (0, 0.125, 0), 9, 7, "objet", H("#F2A93B")); r = np.random.default_rng(4); m.v += r.uniform(-0.010, 0.010, m.v.shape); m = m.flat(); m.c[:, :3] *= r.uniform(0.86, 1.10, (len(m.v) // 3, 1)).repeat(3, 0); q = z2(m, 0, 0.22); return [q, Sp(0.012, 0.012, 0.024, 0.02, 0.14, 0.070, 0, H("#5E3A20"), 8, 6), Tu([(0.02, 0.14, 0.072), (0.045, 0.155, 0.070)], 0.0022, 0, H("#5E3A20"), 4, n=3), Tu([(0.02, 0.14, 0.072), (-0.006, 0.152, 0.070)], 0.0022, 0, H("#5E3A20"), 4, n=3)]


def crane():
    ms = [Sp(0.090, 0.070, 0.085, 0, 0.115, -0.03, 0, BONE, 16, 11), Sp(0.055, 0.042, 0.090, 0, 0.090, 0.075, 0, BONE, 14, 9), Sp(0.050, 0.018, 0.085, 0, 0.036, 0.055, 0, BONE * 0.95, 12, 6)]
    for s in (1, -1): ms += [Sp(0.026, 0.026, 0.020, s * 0.058, 0.132, 0.026, 0, H("#4A3B34"), 10, 7), Sp(0.007, 0.008, 0.006, s * 0.016, 0.112, 0.156, 0, H("#4A3B34"), 6, 5), Tu([(s * 0.050, 0.170, -0.05), (s * 0.085, 0.215, -0.09), (s * 0.090, 0.245, -0.14)], [0.018, 0.004], 0, BONE, 7, n=8)]
    for i in range(6): s = 1 if i % 2 else -1; z = 0.140 - (i // 2) * 0.028; ms.append(La([(0.008, 0), (0.0, -0.022)], s * 0.036, 0.066, z, 0, H("#FFFFFF"), 6))
    return ms


def vertebre():
    ms = [Cy(0.052, 0.052, 0.080, 0, 0.055, 0, 0, BONE, 16), La([(0.058, 0), (0.050, 0.010)], 0, 0.052, 0, 0, BONE * 0.95, 16), La([(0.050, 0), (0.058, 0.010)], 0, 0.128, 0, 0, BONE * 0.95, 16), Tu([(0, 0.095, -0.04), (0, 0.120, -0.12)], [0.022, 0.012], 0, BONE, 8, n=5)]
    for s in (1, -1): ms.append(Tu([(s * 0.04, 0.095, -0.01), (s * 0.125, 0.115, -0.03)], [0.020, 0.010], 0, BONE, 8, n=5))
    return ms


def griffe(): return [Tu([(-0.05, 0.02, 0), (0.02, 0.085, 0), (0.05, 0.17, 0), (0.02, 0.25, 0)], [0.045, 0.040, 0.026, 0.003], 0, H("#6E5F52"), 12, n=18), Sp(0.050, 0.030, 0.045, -0.05, 0.022, 0, 0, BONE, 12, 7)]


def os_long():
    ms = [Tu([(-0.14, 0.05, 0), (0, 0.062, 0.006), (0.14, 0.05, 0)], [0.024, 0.019], 0, BONE, 10, n=10)]
    for x in (-0.150, 0.150):
        for s in (1, -1): ms.append(Sp(0.032, 0.030, 0.028, x, 0.050, s * 0.022, 0, BONE, 11, 8))
    return ms


# ---------------------------------------------------------------------------------- fiches
# nom, genre, eaux, saisons (P E A H), heures, meteo, taille (cm), rarete, valeur, ombre, description
P = "printemps"; E = "ete"; A_ = "automne"; Hv = "hiver"; TOUT = [P, E, A_, Hv]
FISH = {
 "goujon": (lambda: fish(0.24, 0.075, 0.055, "#8C8A62", "#F0EBD0", "#A9A578", "fourche", motif="taches", m2="#6B6846", eye_r=0.013), "Goujon", "m", ["riviere"], TOUT, [0, 24], [], [8, 16], 0, 24, 1, "Petit, vif, et persuadé d'être un requin."),
 "truite": (lambda: fish(0.38, 0.12, 0.075, "#7B8F6A", "#F6EFD8", "#C98F6A", "droite", motif="taches", m2="#C0563F"), "Truite", "f", ["riviere"], [P, E, A_], [4, 11], [], [24, 52], 1, 90, 3, "Elle remonte le courant en ronchonnant."),
 "carpe": (lambda: fish(0.42, 0.17, 0.10, "#9C7B4A", "#F0D9A8", "#B98F55", "fourche", motif="rayures", m2="#8A6A3C", barb=2, mouth=-0.02), "Carpe", "f", ["riviere", "lac"], TOUT, [0, 24], [], [30, 78], 0, 60, 4, "Muette. On ne lui a jamais posé de question."),
 "perche": (lambda: fish(0.32, 0.13, 0.075, "#8FA35A", "#F3F0CE", "#E07A4A", "fourche", motif="bandes", m2="#55683A", dorsal=(0.10, -0.08, 0.070)), "Perche", "f", ["riviere", "lac"], TOUT, [8, 20], [], [18, 40], 0, 42, 2, "Ses rayures sont verticales. Ça l'allonge."),
 "saumon": (lambda: fish(0.48, 0.15, 0.09, "#D9705E", "#F9DDD0", "#C0563F", "droite", mouth=0.012), "Saumon", "m", ["riviere"], [A_], [0, 24], [], [55, 105], 2, 260, 5, "Il rentre chez lui. Il a gardé la clé."),
 "anguille": (anguille, "Anguille", "f", ["riviere"], [E, A_], [18, 6], [], [40, 95], 2, 230, 4, "Elle n'a jamais fait un trajet en ligne droite."),
 "brochet": (lambda: fish(0.52, 0.12, 0.075, "#6A8052", "#E9ECC8", "#8A7A4A", "fourche", [(0, 0.16), (0.10, 0.48), (0.26, 0.86), (0.45, 1), (0.7, 0.92), (0.88, 0.42), (1, 0.22)], "taches", "#A9BC7A", dorsal=(-0.09, -0.16, 0.045)), "Brochet", "m", ["riviere", "lac"], [P, A_, Hv], [6, 18], [], [50, 110], 2, 210, 5, "Un sourire plein de dents et aucune blague."),
 "ecrevisse": (lambda: crustace("#B4503C", True, 0.9), "Écrevisse", "f", ["riviere"], [P, E], [16, 23], [], [7, 14], 1, 80, 1, "Elle avance à reculons. Elle voit d'où elle vient."),
 "poisson_rouge": (lambda: fish(0.26, 0.13, 0.085, "#F2703E", "#FFC98A", "#FF9A5A", "voile", fin2="#FFE0B8", big_fins=1.3), "Poisson rouge", "m", ["lac", "etang"], TOUT, [0, 24], [], [8, 20], 1, 100, 1, "Il a oublié pourquoi il est là. Toi aussi, parfois."),
 "koi": (lambda: fish(0.42, 0.14, 0.095, "#FBF6EE", "#FFFFFF", "#FFE3D0", "fourche", motif="plaques", m2="#E5553C", barb=2), "Carpe koï", "f", ["lac", "etang"], TOUT, [5, 20], [], [35, 72], 2, 380, 4, "Un tableau qui nage."),
 "tanche": (lambda: fish(0.36, 0.14, 0.09, "#5E7044", "#C9C98A", "#54633C", "ronde", eye_r=0.013), "Tanche", "f", ["lac", "etang"], [P, E, A_], [0, 24], [], [22, 48], 0, 48, 3, "Elle aime la vase. Il en faut pour tous les goûts."),
 "silure": (lambda: fish(0.56, 0.15, 0.12, "#4F5560", "#C9CBC4", "#444A54", "ronde", [(0, 0.40), (0.1, 0.8), (0.28, 1.0), (0.5, 0.78), (0.8, 0.40), (1, 0.18)], barb=4, eye_r=0.012, dorsal=(0.06, 0.01, 0.045), mouth=-0.01), "Silure", "m", ["lac"], [E, A_], [20, 5], [], [90, 210], 3, 620, 6, "Il dit qu'il a connu le lac tout petit."),
 "axolotl": (axolotl, "Axolotl", "m", ["lac", "etang"], [P, E], [0, 24], ["pluie", "brouillard"], [15, 28], 3, 720, 2, "Il sourit. On ne sait pas depuis quand."),
 "sardine": (lambda: fish(0.24, 0.07, 0.045, "#5E86B8", "#F2F6FA", "#8FB0D0", "fourche", motif="ligne", m2="#8FD0E8", eye_r=0.013), "Sardine", "f", ["mer"], TOUT, [0, 24], [], [10, 20], 0, 22, 1, "Elle se sent un peu seule sans sa boîte."),
 "maquereau": (lambda: fish(0.34, 0.095, 0.065, "#2F7A86", "#EEF6F4", "#3F8F98", "fourche", motif="rayures", m2="#1D4F5C"), "Maquereau", "m", ["mer"], [E, A_], [0, 24], [], [24, 42], 0, 40, 2, "Rayé comme un transat."),
 "daurade": (lambda: fish(0.36, 0.18, 0.08, "#C98A8E", "#FBEFEA", "#E0A08E", "fourche", dorsal=(0.12, -0.12, 0.060), eye_r=0.020), "Daurade", "f", ["mer"], TOUT, [6, 20], [], [25, 55], 1, 110, 3, "Elle porte une petite couronne dorée. Discrètement."),
 "bar": (lambda: fish(0.42, 0.13, 0.08, "#7F93A6", "#F3F7F9", "#8FA3B4", "fourche", motif="ligne", m2="#5C6E80", dorsal=(0.10, -0.02, 0.060)), "Bar", "m", ["mer"], TOUT, [0, 24], [], [35, 80], 0, 70, 4, "Non, il ne sert pas à boire."),
 "sole": (lambda: flat_fish(), "Sole", "f", ["mer"], TOUT, [0, 24], [], [22, 48], 1, 120, 3, "Plate, mais pleine d'humour."),
 "clown": (lambda: fish(0.24, 0.12, 0.075, "#F2803A", "#F9A65A", "#F2803A", "ronde", motif="bandes", m2="#FFFFFF", fin2="#2f2a3a"), "Poisson-clown", "m", ["mer"], [E], [0, 24], [], [6, 12], 1, 130, 1, "Très sérieux, en réalité."),
 "lune": (lune, "Poisson-lune", "m", ["mer"], [E, A_], [4, 21], [], [120, 260], 3, 780, 6, "La mer aussi a sa lune. Elle est en dessous."),
 "hippocampe": (hippocampe, "Hippocampe", "m", ["mer"], [P, E, A_], [0, 24], [], [6, 14], 2, 240, 1, "Il galope très, très lentement."),
 "thon": (lambda: fish(0.58, 0.20, 0.14, "#34507F", "#E6EDF4", "#F2C94A", "fourche", [(0, 0.12), (0.10, 0.55), (0.28, 0.95), (0.42, 1), (0.66, 0.70), (0.86, 0.22), (1, 0.12)], dorsal=(0.08, 0.0, 0.060)), "Thon", "m", ["mer"], [P, E], [0, 24], [], [110, 240], 3, 700, 6, "Une torpille qui a bon caractère."),
 "crabe": (lambda: crustace("#E0664A"), "Crabe", "m", ["mer"], [P, E, A_], [0, 24], [], [8, 18], 1, 85, 2, "Il marche de côté pour surprendre."),
 "homard": (lambda: crustace("#3F5C93", True, 1.35), "Homard", "m", ["mer"], [A_, Hv], [0, 24], [], [28, 60], 2, 340, 4, "Bleu de naissance. Ne parle pas de cuisson."),
 "pieuvre": (pieuvre, "Pieuvre", "f", ["mer"], [P, E, Hv], [0, 24], [], [35, 90], 1, 170, 3, "Huit bras, et jamais assez pour les câlins."),
 "meduse": (meduse, "Méduse", "f", ["mer"], [E], [0, 24], [], [10, 35], 0, 34, 2, "Elle danse. Regarde, mais ne touche pas."),
 "raie": (lambda: flat_fish("#7F7A92", "#B9B4CC", True), "Raie", "f", ["mer"], [E, A_], [4, 21], [], [60, 150], 2, 280, 5, "Elle vole, mais mouillée."),
 "lanterne": (lanterne, "Poisson-lanterne", "m", ["mer"], [A_, Hv], [19, 5], [], [18, 40], 3, 680, 3, "Il a peur du noir. Il s'est débrouillé."),
 "coelacanthe": (lambda: fish(0.56, 0.18, 0.12, "#4A5F8A", "#8FA3C4", "#3A4C72", "ronde", motif="taches", m2="#D9E2F0", dorsal=(0.10, 0.02, 0.065), big_fins=1.7), "Cœlacanthe", "m", ["mer"], TOUT, [0, 24], ["pluie", "orage", "neige"], [120, 190], 3, 1200, 6, "On le croyait disparu. Il était juste en retard."),
 "nuage": (lambda: fish(0.32, 0.16, 0.12, "#DDE6FA", "#FFFFFF", "#F7D6E6", "voile", fin2="#C9D8F7", big_fins=1.4), "Poisson-nuage", "m", ["mer", "riviere", "lac", "etang"], TOUT, [4, 9], ["brouillard"], [20, 45], 3, 900, 3, "Il est tombé d'un matin. On ne le voit que dans la brume."),
 "aurore": (lambda: fish(0.40, 0.15, 0.09, "#2E9A8E", "#8E6BD6", "#5FD6A0", "voile", motif="ligne", m2="#B6F7D8", fin2="#B98CF2", big_fins=1.4), "Carpe d'aurore", "f", ["lac", "etang"], [Hv], [20, 5], [], [40, 80], 3, 1000, 4, "Chaque écaille se souvient d'une nuit d'hiver."),
}
# nom, genre, mode de vie, saisons, heures, meteo exclue, rarete, valeur, description
BUG = {
 "pieride": (lambda: papillon("#FFFFFF", "#F6F6EE", "#D9DCCB", [(0.085, 0.055, 0.008, "#6E6A78")]), "Piéride", "f", "fleur", [P, E, A_], [6, 19], 0, 18, "Un bout de papier qui a décidé de partir."),
 "citron": (lambda: papillon("#F7E04A", "#F2D438", "#D9B82E", [(0.080, 0.045, 0.006, "#F29A3C")]), "Papillon citron", "m", "fleur", [P, E], [6, 19], 0, 22, "Le premier du printemps. Il a mis un réveil."),
 "paon": (lambda: papillon("#C9502F", "#B5452C", "#4a2a2a", [(0.095, 0.070, 0.014, "#5B7FD0"), (0.095, 0.070, 0.007, "#F6E3A0")], [(0.072, -0.040, 0.015, "#3F5CA8"), (0.072, -0.040, 0.007, "#201a28")]), "Paon-du-jour", "m", "fleur", [P, E, A_], [7, 19], 1, 70, "Il te regarde avec des yeux qui ne sont pas des yeux."),
 "machaon": (lambda: papillon("#F6DE7A", "#F2D560", "#2f2a35", [(0.060, 0.050, 0.010, "#3a3340")], [(0.060, -0.055, 0.010, "#4A7FD0"), (0.052, -0.076, 0.007, "#D9553F")], TAILED), "Machaon", "m", "fleur", [E], [8, 18], 2, 190, "Il a des queues à sa redingote."),
 "azure": (lambda: papillon("#5FA3F2", "#6FB0F6", "#E9F2FF", k=0.72), "Azuré", "m", "fleur", [P, E], [8, 18], 1, 60, "Un éclat de ciel, petit format."),
 "monarque": (lambda: papillon("#F28A2E", "#F29A3E", "#2a2030", [(0.112, 0.072, 0.006, "#FFFFFF"), (0.100, 0.082, 0.005, "#FFFFFF")], k=1.12), "Monarque", "m", "fleur", [A_], [8, 17], 1, 95, "Il traverse des continents sur un coup de vent."),
 "papillon_lune": (lambda: papillon("#BFF0D6", "#CFF5E0", "#8FD6B8", [(0.075, 0.048, 0.009, "#F7E79A")], [(0.062, -0.045, 0.008, "#F7B8C9")], TAILED, "#F4F0E4", 1.25, 0.5), "Papillon de lune", "m", "fleur", [E], [21, 4], 3, 620, "Il ne vit qu'une semaine. Il ne perd pas une nuit."),
 "givre": (lambda: papillon("#E6F2FF", "#D6E6FF", "#9FBCEB", [(0.085, 0.060, 0.010, "#FFFFFF")], [(0.066, -0.045, 0.010, "#FFFFFF")], LOW, "#8FA6CC", 1.05, 0.4), "Papillon de givre", "m", "fleur", [Hv], [7, 18], 2, 260, "Il fond si on lui parle trop chaudement."),
 "coccinelle": (lambda: beetle("#E5462F", "#2a2430", 0.75, None, 6), "Coccinelle", "f", "fleur", [P, E, A_], [7, 19], 0, 20, "Elle a perdu un point. Elle le cherche."),
 "abeille": (lambda: bee(), "Abeille", "f", "fleur", [P, E], [7, 18], 0, 26, "Elle travaille en chantant. En si bémol."),
 "bourdon": (lambda: bee("#F7D25A", "#33261f", 1.35, 1.35), "Bourdon", "m", "fleur", [P, E, A_], [7, 19], 0, 30, "Rond, poilu, convaincu d'être aérodynamique."),
 "libellule": (lambda: libellule(), "Libellule", "f", "eau", [E, A_], [8, 19], 1, 65, "Elle s'arrête en plein ciel pour réfléchir."),
 "libellule_rouge": (lambda: libellule("#D9553F", "#6E2A2A"), "Libellule rouge", "f", "eau", [A_], [8, 18], 1, 90, "Elle annonce la fin des glaces."),
 "sauterelle": (lambda: sauteur(), "Sauterelle", "f", "sol", [E, A_], [8, 19], 0, 24, "Toujours un bond d'avance."),
 "grillon": (lambda: sauteur("#5A4636", "#3f3026", False), "Grillon", "m", "sol", [E, A_], [18, 5], 0, 28, "Musicien de nuit, cherche public."),
 "cigale": (cigale, "Cigale", "f", "tronc", [E], [8, 18], 1, 55, "Elle ne sait faire qu'un bruit, mais elle y croit."),
 "scarabee": (lambda: beetle("#E0B23C", "#B98A2A", 1.05, None, 0, legs="#6E5220"), "Scarabée doré", "m", "tronc", [E], [18, 6], 2, 240, "Il brille même quand il fait semblant de rien."),
 "lucane": (lambda: beetle("#5A3426", "#3f241c", 1.15, "lucane"), "Lucane", "m", "tronc", [E], [18, 6], 2, 280, "De grandes pinces, un grand timide."),
 "rhinoceros": (lambda: beetle("#7A4A30", "#54301f", 1.15, "corne"), "Scarabée-rhinocéros", "m", "tronc", [E, A_], [19, 6], 3, 460, "Le plus fort du monde. À sa taille."),
 "hanneton": (lambda: beetle("#A5683A", "#5E4632", 0.95), "Hanneton", "m", "tronc", [P], [17, 23], 0, 32, "Il vole comme on tombe dans un escalier."),
 "luciole": (lambda: beetle("#3F3A4E", "#D9553F", 0.62) + [Sp(0.016, 0.012, 0.018, 0, 0.018, -0.036, 0, H("#D8FF7A"), 9, 6, glow=1.0)], "Luciole", "f", "nuit", [E], [20, 3], 1, 85, "Une étoile qui a préféré l'herbe."),
 "mante": (mante, "Mante", "f", "fleur", [A_], [8, 18], 1, 100, "Elle prie. Personne ne sait pour quoi."),
 "phasme": (phasme, "Phasme", "m", "tronc", [E, A_], [0, 24], 2, 170, "Tu l'as déjà vu. Tu as cru que c'était une brindille."),
 "escargot": (escargot, "Escargot", "m", "pluie", TOUT, [0, 24], 0, 26, "Il arrive."),
}
BONES = {
 "ammonite": (ammonite, "Ammonite", "f", 0, 90, "Elle s'est enroulée pour se protéger du temps. Ça a marché."),
 "trilobite": (trilobite, "Trilobite", "m", 1, 160, "Il a vu les premières vagues. Il les trouvait déjà froides."),
 "dent_geante": (dent, "Dent géante", "f", 0, 110, "La petite souris n'est jamais passée. Trop peur."),
 "feuille_fossile": (feuille_f, "Fougère de pierre", "f", 0, 80, "Une feuille d'automne, il y a trois cents millions d'automnes."),
 "poisson_fossile": (poisson_f, "Poisson de pierre", "m", 1, 170, "Il nage encore, mais très lentement."),
 "oeuf_fossile": (oeuf_f, "Œuf fossile", "m", 1, 200, "Il éclora peut-être. Personne n'ose s'asseoir dessus."),
 "empreinte": (empreinte, "Empreinte", "f", 0, 95, "Quelqu'un de très grand est passé. Il allait par là."),
 "ambre": (ambre, "Ambre", "m", 2, 320, "Une goutte de soleil avec un moustique dedans."),
 "crane_reveur": (crane, "Crâne du Rêveur", "m", 2, 420, "Première pièce du grand squelette du musée. Il a l'air de bonne humeur."),
 "vertebre": (vertebre, "Vertèbre du Rêveur", "f", 1, 260, "Une parmi cent douze. Quasar les a comptées."),
 "griffe": (griffe, "Griffe du Rêveur", "f", 1, 280, "Pour se gratter, pas pour griffer. C'est ce qu'il disait."),
 "os_long": (os_long, "Fémur du Rêveur", "m", 1, 270, "Aubin a voulu le lancer. Quasar s'est évanoui."),
}


def fiches():
    out = {}
    for i, (k, v) in enumerate(FISH.items()): out["p_" + k] = dict(nom=v[1], genre=v[2], type="poisson", glb="faune", mesh="p_" + k, eaux=v[3], saisons=v[4], heures=v[5], meteo=v[6], taille_cm=v[7], rarete=v[8], valeur=v[9], ombre=v[10], desc=v[11], n=i + 1)
    for i, (k, v) in enumerate(BUG.items()): out["i_" + k] = dict(nom=v[1], genre=v[2], type="insecte", glb="faune", mesh="i_" + k, vie=v[3], saisons=v[4], heures=v[5], rarete=v[6], valeur=v[7], desc=v[8], n=i + 1)
    for i, (k, v) in enumerate(BONES.items()): out["f_" + k] = dict(nom=v[1], genre=v[2], type="fossile", glb="faune", mesh="f_" + k, rarete=v[3], valeur=v[4], desc=v[5], n=i + 1)
    json.dump(out, open(os.path.join(DATA, "faune.json"), "w"), ensure_ascii=False, indent=1); print("fiches", len(FISH), len(BUG), len(BONES))


def main():
    fiches()
    if "fiches" in sys.argv: return
    parts = {}
    for pre, D in (("p_", FISH), ("i_", BUG), ("f_", BONES)):
        for k, v in D.items():
            ms = v[0](); wings = [m for m in ms if m.mat == "aile"]; body = merge([m for m in ms if m.mat != "aile"], "objet"); vertex_ao([body], 18, 0.35, 0.55); parts[pre + k] = [body] + ([merge(wings, "aile")] if wings else [])
    r = save_static(os.path.join(OUT, "faune.glb"), parts); print({k: v for k, v in r.items()}, "total", sum(r.values()))


if __name__ == "__main__":
    main()
