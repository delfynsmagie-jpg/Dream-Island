"""Decors construits : pont, ponton, barque, camp d'Aubin, lampadaires, banc, panneau, pierre d'aube, interieur."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import star_mesh  # noqa: E402
from maison import z2, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, WHITE  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models")
R_ = np.random.default_rng(17)


def var(c, k=0.06):
    return np.clip(np.asarray(c) * R_.uniform(1 - k, 1 + k) + R_.normal(0, 0.008, 3), 0, 1)


def plank(sx, sy, sz, c, M=None, r=0.02):
    m = rbox(sx, sy, sz, r, 1, color=var(c)); m = z2(m)
    return m.transform(M) if M is not None else m


def post(x, z, y0, y1, r=0.075, c=WOOD, cap_=True):
    ms = [z2(sweep([(x, y0, z), (x + 0.01, (y0 + y1) / 2, z), (x, y1, z)], [r * 1.08, r, r * 0.96], 8, color=var(c), n=3))]
    if cap_: ms.append(z2(ellipsoid((r * 1.18, r * 0.62, r * 1.18), (x, y1, z), 9, 5, color=var(WOOD_L))))
    return ms


def rope(a, b, sag, r=0.022, c=hexc("#E6D3AC"), n=9):
    a, b = np.array(a, float), np.array(b, float); t = np.linspace(0, 1, n)[:, None]; P = a + (b - a) * t; P[:, 1] -= sag * 4 * (t[:, 0] * (1 - t[:, 0])); return z2(sweep(P, r, 5, color=c, caps=False))


def bridge():
    """Pont en arc : tablier du haut a y=0 aux extremites (pose sur les berges)."""
    ms = []; L, W = 6.6, 1.7; f = lambda x: 0.42 * (1 - (2 * x / L) ** 2)
    n = 19
    for i in range(n):
        x = -L / 2 + (i + 0.5) * L / n; sl = np.degrees(np.arctan(-0.42 * 8 * x / L ** 2)); ms.append(plank(L / n * 0.90, 0.075, W + R_.uniform(-0.05, 0.05), WOOD_L, T(x, f(x) - 0.04, 0) @ Rz(sl)))
    for s in (-1, 1):
        P = [(x, f(x) - 0.17, s * (W / 2 - 0.12)) for x in np.linspace(-L / 2, L / 2, 11)]; ms.append(z2(sweep(P, 0.095, 7, color=WOOD)))
        xs = (-L / 2 + 0.25, -1.15, 1.15, L / 2 - 0.25)
        for x in xs: ms += post(x, s * (W / 2 + 0.02), f(x) - 0.30, f(x) + 0.72, 0.07)
        for a, b in zip(xs[:-1], xs[1:]): ms.append(rope((a, f(a) + 0.62, s * (W / 2 + 0.02)), (b, f(b) + 0.62, s * (W / 2 + 0.02)), 0.10)); ms.append(rope((a, f(a) + 0.34, s * (W / 2 + 0.02)), (b, f(b) + 0.34, s * (W / 2 + 0.02)), 0.08, 0.018))
    return ms


def dock():
    """Ponton : dessus a y=0, avance vers +Z sur 11 m."""
    ms = []; n = 26; L, W = 11.0, 2.1
    for i in range(n): z = (i + 0.5) * L / n; ms.append(plank(W + R_.uniform(-0.08, 0.08), 0.08, L / n * 0.88, WOOD_L, T(R_.uniform(-0.02, 0.02), -0.04, z) @ Ry(R_.uniform(-0.7, 0.7))))
    for s in (-1, 1):
        ms.append(z2(rbox(0.13, 0.15, L, 0.03, 1, color=WOOD, center=(s * 0.80, -0.16, L / 2))))
        for z, h in ((0.5, 0.1), (3.4, 0.62), (6.9, 0.62), (10.6, 0.80)): ms += post(s * (W / 2 + 0.02), z, -2.4, h, 0.105, WOOD)
        for a, b in ((3.4, 6.9), (6.9, 10.6)): ms.append(rope((s * 1.07, 0.52, a), (s * 1.07, 0.52, b), 0.14, 0.026))
    for y in (0.40, 0.46, 0.52): ms.append(z2(sweep([(1.07 + np.cos(q) * 0.125, y - 0.05, 10.6 + np.sin(q) * 0.125) for q in np.linspace(0, 2 * np.pi, 13)[:-1]] + [(1.195, y - 0.05, 10.6)], 0.026, 5, color=hexc("#E6D3AC"), caps=False)))
    # seau, bouee et caisse
    bk = lathe([(0.0, 0.01), (0.13, 0.0), (0.165, 0.30), (0.150, 0.30), (0.12, 0.05), (0, 0.05)], 14, color=hexc("#7FB6D9")); bk.translate(-0.66, 0.0, 9.6); ms.append(z2(bk)); ms.append(z2(sweep([(-0.66 + np.cos(q) * 0.16, 0.30 + np.sin(q) * 0.17, 9.6) for q in np.linspace(0, np.pi, 9)], 0.012, 5, color=hexc("#8E8AA0"))))
    ms += crate(0.46, T(-0.62, 0.0, 7.6) @ Ry(14))
    return ms


def crate(s, M):
    ms = [z2(rbox(s, s * 0.86, s, 0.02, 1, color=WOOD, center=(0, s * 0.43, 0)))]
    for a in range(4):
        for y in (0.10, 0.76):
            b = rbox(s * 1.05, s * 0.13, 0.03, 0.008, 1, color=WOOD_L, center=(0, s * y, s / 2 + 0.008)); b.transform(Ry(90 * a)); ms.append(z2(b))
        b = rbox(0.055, s * 0.86, 0.035, 0.008, 1, color=WOOD_L, center=(s / 2 - 0.02, s * 0.43, s / 2 + 0.010)); b.transform(Ry(90 * a)); ms.append(z2(b))
    for m in ms: m.transform(M)
    return ms


def boat():
    def hull(p, g=0.0):
        q = p.copy(); t = np.clip(q[:, 2] / 1.75, -1, 1); w = 0.70 * np.sqrt(np.maximum(1 - np.abs(t) ** 2.6, 0.0)) + 0.02 + g; rise = 0.22 * t ** 2
        y = q[:, 1] - rise; k = np.clip((y + 0.42) / 0.42, 0, 1); half = w * (0.55 + 0.45 * np.sqrt(k)); return np.maximum((np.abs(q[:, 0]) - half) * 0.8, np.maximum(-(y + 0.42 + g), (np.abs(q[:, 2]) - 1.75 - g) * 0.8)).astype(F32)
    out = sdf_mesh(lambda p: smax(smax(hull(p), p[:, 1] - 0.22 * (p[:, 2] / 1.75) ** 2, 0.02), -hull(p + np.array([0, -0.09, 0], F32), -0.085), 0.02).astype(F32), (-0.85, -0.55, -1.9), (0.85, 0.35, 1.9), 0.045, 900, "objet", hexc("#F4F0E6"), project=1, ao=0.25)
    out.c[:, :3] = np.where(out.v[:, 1:2] - 0.22 * (out.v[:, 2:3] / 1.75) ** 2 < -0.16, hexc("#5FA9C4"), hexc("#FBF3E2")); out.c[(out.n[:, 1] > 0.12) & (out.c[:, 2] > out.c[:, 0] + 0.15), :3] = hexc("#D6AC7C"); ms = [z2(out)]      # dedans, un fond de bois : bleu, on croyait voir la mer au travers
    rim = [(np.sign(s) * 0.0 + s * (0.70 * np.sqrt(max(1 - abs(t) ** 2.6, 0)) + 0.02), 0.22 * t * t + 0.005, t * 1.75) for s, t in [(1, q) for q in np.linspace(-1, 1, 15)] + [(-1, q) for q in np.linspace(1, -1, 15)][1:-1]]; rim.append(rim[0]); ms.append(z2(sweep(rim, 0.052, 6, color=WOOD, caps=False)))
    for z in (-0.75, 0.55): ms.append(plank(1.22, 0.06, 0.28, WOOD_L, T(0, -0.10, z)))
    for s in (-1, 1): oar = [z2(sweep([(0, 0, -0.9), (0, 0, 0.6)], 0.026, 6, color=WOOD_L, n=2)), z2(ellipsoid((0.09, 0.018, 0.24), (0, 0, 0.80), 8, 5, color=hexc("#F27C5E")))]; [m.transform(T(0.34 * s, 0.05, 0.0) @ Ry(6 * s) @ Rx(-4)) for m in oar]; ms += oar
    st = star_mesh(0.13, 0.066, 0.05, color=hexc("#FFD35C")); st.transform(T(0.665, -0.08, 0.95) @ Ry(76)); ms.append(z2(st))
    return ms


def tent():
    """Tente d'Aubin : toile couleur d'aube, etoiles cousues, ouverte sur l'avant (+Z)."""
    ms = []; A = 1.45; H = 1.95; D = 2.7; n = 13; V, U = [], []; prof = [(-1, 0.0), (-0.86, 0.16), (-0.55, 0.52), (-0.24, 0.84), (0, 1.0), (0.24, 0.84), (0.55, 0.52), (0.86, 0.16), (1, 0.0)]
    for i in range(n):
        t = i / (n - 1); z = (0.5 - t) * D; sag = 0.10 * np.sin(np.pi * t)
        for x, y in prof: V.append((x * A * (1 + 0.04 * np.sin(np.pi * t)), y * H * (1 - 0.0 * t) - sag * (1 - abs(x)) * 1.0, z + 0.12 * (y * y) * (1 - 2 * t))); U.append((x, t))
    top = Mesh(V, grid_faces(n, len(prof)), uv=U); top.smooth_normals_by_position()
    if top.n[4][1] < 0: top.f = top.f[:, ::-1]; top.n = -top.n
    hgt = np.clip(top.v[:, 1] / H, 0, 1); c = np.where((hgt < 0.45)[:, None], mixc(hexc("#F7B08C"), hexc("#F190A8"), hgt / 0.45), mixc(hexc("#F190A8"), hexc("#A08CE4"), (hgt - 0.45) / 0.55)); top.c[:, :3] = c
    inn = top.copy(); inn.f = inn.f[:, ::-1]; inn.n = -inn.n; inn.c[:, :3] *= 0.62; ms += [z2(top), z2(inn)]
    back = Mesh([(x * A, y * H, -D / 2 - 0.12 * y * y) for x, y in prof] + [(0, 0, -D / 2)], [[9, j + 1, j] for j in range(8)]); back.n[:] = (0, 0, -1); back.color(hexc("#C58BC6")); b2 = back.copy(); b2.f = b2.f[:, ::-1]; b2.n = -b2.n; b2.color(hexc("#8D66A6")); ms += [z2(back), z2(b2)]
    for s in (-1, 1):                                                              # pans releves a l'entree
        fl = [(s * A * 0.97, 0.02, D / 2 + 0.02), (s * A * 0.52, 0.02, D / 2 + 0.16), (s * A * 0.62, 0.62, D / 2 + 0.13), (s * 0.05, H * 0.97, D / 2 + 0.12), (s * A * 0.52, 0.56 * H, D / 2 + 0.05)]; m = Mesh(fl, [[0, 1, 2], [0, 2, 4], [4, 2, 3]]); m.n[:] = (0, 0.1, 1); m.color(hexc("#FBC7A4")); m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.color(hexc("#E59E8E")); ms += [z2(m), z2(m2)]
        ms.append(z2(sweep([(s * 0.62, -0.02, D / 2 + 0.10), (0, H + 0.02, D / 2 + 0.14), (-s * 0.09, H + 0.24, D / 2 + 0.14)], 0.045, 7, color=WOOD, n=3))); ms.append(rope((s * A * 0.55, H * 0.52, D / 2 - 0.1), (s * (A + 0.75), 0.02, D / 2 + 0.35), 0.02, 0.014)); ms += post(s * (A + 0.76), D / 2 + 0.36, -0.1, 0.14, 0.035, WOOD_D, False)
        ms.append(rope((s * A * 0.55, H * 0.52, -D / 2 + 0.1), (s * (A + 0.75), 0.02, -D / 2 - 0.35), 0.02, 0.014))
    for x, y, z, r in ((0.80, 0.98, 0.55, 0.12), (0.52, 1.36, -0.25, 0.09), (1.02, 0.64, -0.55, 0.10), (-0.80, 0.98, 0.35, 0.11), (-0.52, 1.36, -0.45, 0.10), (-1.03, 0.64, 0.95, 0.08)):
        s_ = star_mesh(r, r * 0.5, 0.03, color=hexc("#FFF0BE")); nx = np.array([np.sign(x) * 0.80, 0.60, 0]); s_.transform(T(x + np.sign(x) * 0.055, y + 0.02, z) @ frame_from(nx) @ Rx(-90)); ms.append(z2(s_, 0, 0.55))
    ms.append(z2(rbox(1.7, 0.10, 1.5, 0.045, 2, color=hexc("#7C6BC9"), center=(0, 0.05, -0.35)))); ms.append(z2(ellipsoid((0.36, 0.11, 0.21), (0, 0.16, -0.88), 12, 7, color=hexc("#FFF3DC")))); bl = rbox(1.5, 0.10, 0.85, 0.05, 2, color=hexc("#F6B65C"), center=(0, 0.13, 0.02)); ms.append(z2(bl))
    # guirlande de fanions
    for i in range(7): t = (i + 0.5) / 7; x = -1.0 + 2.0 * t; y = H * 0.80 - 0.62 * abs(x) ** 1.4 * 1.0 - 0.10; tr = Mesh([(-0.075, 0, 0), (0.075, 0, 0), (0, -0.16, 0)], [[0, 2, 1], [0, 1, 2]]); tr.n[:] = (0, 0, 1); tr.color([hexc("#FFD35C"), hexc("#7FD0C0"), hexc("#F9A3B8"), hexc("#FFF6E6")][i % 4]); tr.translate(x, y, D / 2 + 0.17); ms.append(z2(tr))
    return ms


def campfire():
    ms = []
    for i in range(9): a = i * 2 * np.pi / 9; ms.append(z2(ellipsoid((0.15, 0.115, 0.12), (np.cos(a) * 0.50, 0.055, np.sin(a) * 0.50), 7, 5, color=var(STONE, 0.1))))
    for i in range(5): a = i * 2 * np.pi / 5 + 0.3; ms.append(z2(sweep([(np.cos(a) * 0.36, 0.03, np.sin(a) * 0.36), (np.cos(a) * 0.03, 0.34, np.sin(a) * 0.03)], [0.062, 0.050], 6, color=var(WOOD_D, 0.1), n=2)))
    ash = disc(0.44, 16, 0.012, color=hexc("#5A4A50")); ms.append(z2(ash)); em = ellipsoid((0.20, 0.06, 0.20), (0, 0.04, 0), 9, 5, color=hexc("#FF9A4A")); ms.append(z2(em, 0, 1.0)); return ms


def flame():
    fl = []
    for r, h, c, tw in ((0.17, 0.62, "#FF8A3C", 0.0), (0.115, 0.44, "#FFC04A", 0.4), (0.060, 0.26, "#FFF1B0", 0.8)):
        m = lathe([(0.0, 0.0), (r * 0.72, 0.03 * h), (r, 0.22 * h), (r * 0.74, 0.50 * h), (r * 0.34, 0.78 * h), (0.0, h)], 9, "flamme", hexc(c)); m.uv = np.stack([np.full(len(m.v), tw), m.v[:, 1] / h], 1).astype(F32); fl.append(m)
    return fl


def log_seat():
    m = sweep([(-0.62, 0.17, 0), (0.0, 0.18, 0.02), (0.62, 0.17, 0)], [0.175, 0.165, 0.175], 10, color=WOOD, n=5); a = np.arctan2(m.v[:, 1] - 0.17, m.v[:, 2]); m.c[:, :3] = mixc(WOOD_D, WOOD, 0.4 + 0.6 * (0.5 + 0.5 * np.sin(a * 6))); ms = [z2(m)]
    for s in (-1, 1): d = disc(0.155, 14, 0, color=WOOD_L); d.transform(T(0.632 * s, 0.17, 0) @ Rz(-90 * s)); ms.append(z2(d)); d2 = disc(0.085, 12, 0, color=WOOD_L * 0.86); d2.transform(T(0.637 * s, 0.17, 0) @ Rz(-90 * s)); ms.append(z2(d2))
    ms.append(z2(rbox(0.62, 0.05, 0.40, 0.022, 2, color=hexc("#7FB9B2"), center=(0, 0.345, 0)))); return ms


def telescope():
    ms = []
    for i in range(3): a = i * 2 * np.pi / 3 + 0.5; ms.append(z2(sweep([(np.cos(a) * 0.36, 0, np.sin(a) * 0.36), (0, 0.80, 0)], [0.022, 0.028], 6, color=WOOD, n=2)))
    ms.append(z2(ellipsoid(0.055, (0, 0.82, 0), 9, 6, color=hexc("#D9A441")))); parts = [(lathe([(0.0, -0.36), (0.062, -0.36), (0.062, 0.05), (0.0, 0.05)], 12, color=hexc("#4F6FC4"))), lathe([(0.0, 0.02), (0.085, 0.02), (0.085, 0.42), (0.0, 0.42)], 14, color=hexc("#4F6FC4")), lathe([(0.0, 0.40), (0.098, 0.40), (0.098, 0.48), (0.080, 0.48), (0.0, 0.46)], 14, color=hexc("#E6B54A")), lathe([(0.0, -0.44), (0.040, -0.44), (0.046, -0.34), (0.0, -0.34)], 10, color=hexc("#E6B54A"))]
    for m in parts: m.transform(T(0, 0.92, 0) @ Rx(56)); ms.append(z2(m))
    return ms


def lamp_post():
    """Lampadaire fleur de nuit : une clochette lumineuse penche au bout d'une tige."""
    P = [(0, -0.15, 0), (0.0, 0.9, 0), (0.02, 1.75, 0), (0.20, 2.15, 0), (0.44, 2.12, 0)]; ms = [z2(sweep(P, [0.065, 0.045, 0.038, 0.030, 0.024], 8, color=hexc("#4E6E63"), n=14))]
    b = lathe([(0.10, 0.0), (0.17, 0.03), (0.055, 0.12), (0.0, 0.13)], 10, color=hexc("#4E6E63")); ms.append(z2(b)); bell = lathe([(0.175, -0.27), (0.160, -0.19), (0.130, -0.09), (0.060, -0.02), (0.0, 0.0)], 12, color=hexc("#8E9BE8")); a = np.arctan2(bell.v[:, 0], bell.v[:, 2]); k = np.clip(-bell.v[:, 1] / 0.27, 0, 1) ** 2; bell.v[:, 0] *= 1 + 0.16 * k * np.cos(a * 5); bell.v[:, 2] *= 1 + 0.16 * k * np.cos(a * 5); bell.smooth_normals_by_position(); inn = bell.copy(); inn.f = inn.f[:, ::-1]; inn.n = -inn.n; inn.color(hexc("#FFE9AE"))
    for m, g in ((bell, 0.0), (inn, 0.9)): m.transform(T(0.50, 2.10, 0) @ Rz(14)); ms.append(z2(m, 0, g))
    ms.append(z2(ellipsoid(0.075, (0.535, 1.90, 0), 10, 7, color=hexc("#FFF0B8")), 0, 1.0))
    for y, r, s in ((0.62, 130, 0.20), (1.12, -40, 0.17)): lf = ellipsoid((s, 0.012, s * 0.36), (s, 0, 0), 8, 4, color=hexc("#6E9C78")); lf.transform(T(0, y, 0) @ Ry(r) @ Rz(28)); ms.append(z2(lf))
    return ms


def bench():
    ms = []
    for z in (-0.12, 0.05): ms.append(plank(1.35, 0.055, 0.155, WOOD_L, T(0, 0.27, z)))
    for y, z in ((0.47, -0.235), (0.63, -0.265)): ms.append(plank(1.35, 0.125, 0.045, WOOD_L, T(0, y, z) @ Rx(-10)))
    for s in (-1, 1):
        ms.append(z2(sweep([(0.54 * s, 0.0, 0.13), (0.54 * s, 0.22, 0.10), (0.54 * s, 0.24, -0.16), (0.54 * s, 0.70, -0.31)], 0.034, 6, color=hexc("#5C7E74"), n=10))); ms.append(z2(sweep([(0.54 * s, 0.0, -0.26), (0.54 * s, 0.24, -0.17)], 0.032, 6, color=hexc("#5C7E74"), n=2)))
    return ms


def signpost():
    ms = post(0, 0, -0.15, 1.42, 0.062)
    for y, r, c, L in ((1.16, 18, "#F2C46B", 0.78), (0.86, 196, "#8FC7BE", 0.70), (0.58, 100, "#F3A6A0", 0.62)):
        poly = [(-0.10, -0.095), (L - 0.12, -0.095), (L, 0.0), (L - 0.12, 0.095), (-0.10, 0.095)]; b = extrude(poly, 0.05, color=hexc(c), bevel=0.012); b.transform(T(0, y, 0) @ Ry(r) @ T(0, 0, 0.075)); ms.append(z2(b))
        for i in range(3): d = rbox(0.09 if i != 1 else 0.13, 0.026, 0.012, 0.004, 1, color=hexc("#6B4A3A")); d.transform(T(0, y, 0) @ Ry(r) @ T(0.10 + i * 0.15, 0, 0.104)); ms.append(z2(d))
    st = star_mesh(0.11, 0.056, 0.05, color=hexc("#FFE08A")); st.translate(0, 1.56, 0); ms.append(z2(st, 0, 0.8)); return ms


def dawn_stone():
    """Pierre d'aube du belvedere : etoile tombee, sertie dans un cercle de menhirs."""
    ms = []; base = lathe([(0.0, 0.0), (1.15, 0.0), (1.12, 0.12), (0.95, 0.20), (0.0, 0.22)], 20, color=STONE); ms.append(z2(base)); st = star_mesh(0.78, 0.40, 0.52, color=hexc("#FFD9A8")); st.c[:, :3] = mixc(hexc("#FFB59A"), hexc("#B9A6F2"), np.clip((st.v[:, 1] + 0.7) / 1.4, 0, 1)); st.transform(T(0, 0.86, 0) @ Rz(9) @ Rx(-6)); ms.append(z2(st, 0, 0.75))
    for i in range(6): a = i * np.pi / 3 + 0.4; e = sdf_mesh(lambda p: sd_box(p, (0, 0.30, 0), (0.17, 0.34, 0.12), 0.09), (-0.25, -0.1, -0.2), (0.25, 0.7, 0.2), 0.035, 120, "objet", var(STONE, 0.08)); e.transform(T(np.cos(a) * 1.72, 0, np.sin(a) * 1.72) @ Ry(np.degrees(-a) + 90) @ Rz(R_.uniform(-6, 6)) @ S(1, R_.uniform(0.7, 1.15), 1)); ms.append(z2(e)); s = star_mesh(0.075, 0.038, 0.02, color=hexc("#FFE9B8")); s.transform(T(np.cos(a) * 1.61, 0.32, np.sin(a) * 1.61) @ Ry(np.degrees(-a) - 90)); ms.append(z2(s, 0, 1.0))
    return ms


def fence():
    ms = []
    for x in (-0.62, 0.62): ms += post(x, 0, -0.15, 0.62, 0.055, WOOD)
    for y in (0.24, 0.46): ms.append(plank(1.34, 0.075, 0.045, WOOD_L, T(0, y, 0.0) @ Rz(R_.uniform(-1.5, 1.5))))
    return ms


# --------------------------------------------------------------------------- interieur
def room():
    """Piece ronde de 5,4 m ; l'avant (+Z) est ouvert pour la camera."""
    ms = []; n = 24; Rr = 2.75; a = np.linspace(np.radians(42), np.radians(318), n * 2 + 1); V = []; U = []
    for y in (0.0, 0.42, 0.44, 1.6, 2.7):
        for q in a: V.append((np.sin(q) * Rr, y, np.cos(q) * Rr * 0.92)); U.append((q * Rr, y))
    w = Mesh(V, grid_faces(5, len(a)), uv=U); w.smooth_normals_by_position()
    if np.mean(np.sum(w.n[:, [0, 2]] * w.v[:, [0, 2]], 1)) > 0: w.f = w.f[:, ::-1]; w.n = -w.n
    w.mat = "mur"; w.uv2 = np.zeros((len(w.v), 2), F32); w.color(WHITE); ms.append(w)
    fl = disc(Rr, 48, 0, color=WHITE); fl.v[:, 2] *= 0.92; fl.v[fl.v[:, 2] > 1.95, 2] = 1.95; fl.uv = fl.v[:, [0, 2]].copy(); fl.mat = "plancher"; fl.uv2 = np.zeros((len(fl.v), 2), F32); ms.append(fl)
    ob = []; pl = [(np.sin(q) * (Rr - 0.03), 0.075, np.cos(q) * (Rr - 0.03) * 0.92) for q in a]; ob.append(z2(sweep(pl, 1.0, 4, color=WOOD, section=[(-0.035, -0.08), (0.035, -0.08), (0.035, 0.08), (-0.035, 0.08)])))
    top = [(np.sin(q) * (Rr - 0.02), 2.66, np.cos(q) * (Rr - 0.02) * 0.92) for q in a]; ob.append(z2(sweep(top, 0.085, 6, color=WOOD)))
    for q in np.radians([62, 118, 180, 242, 298]): b = rbox(0.15, 2.7, 0.11, 0.03, 1, color=WOOD); b.transform(T(np.sin(q) * (Rr - 0.04), 1.35, np.cos(q) * (Rr - 0.04) * 0.92) @ Ry(np.degrees(q))); ob.append(z2(b))
    edge = rbox(4.3, 0.10, 0.12, 0.03, 1, color=WOOD, center=(0, -0.05, 1.98)); ob.append(z2(edge))
    return ms + ob


def furniture():
    from maison import round_window
    G = {}
    # lit nuage
    b = [z2(rbox(1.18, 0.22, 1.85, 0.06, 2, color=WOOD_L, center=(0, 0.20, 0)))]; b += [z2(ellipsoid(0.075, (x, 0.075, z), 9, 6, color=WOOD)) for x in (-0.50, 0.50) for z in (-0.82, 0.82)]; b.append(z2(rbox(1.08, 0.20, 1.75, 0.08, 2, color=hexc("#FFF9EE"), center=(0, 0.38, 0.0)))); q = rbox(1.20, 0.17, 1.18, 0.08, 3, color=WHITE, center=(0, 0.45, 0.32)); b.append(z2(q, 1)); fold = rbox(1.21, 0.075, 0.24, 0.035, 2, color=hexc("#FFF6E2"), center=(0, 0.53, -0.24)); b.append(z2(fold)); b.append(z2(ellipsoid((0.36, 0.105, 0.20), (0, 0.55, -0.62), 14, 8, color=hexc("#FFFFFF"))))
    hd = sdf_mesh(lambda p: smax(blob_([((-0.38, 0.72, 0), 0.26), ((0, 0.90, 0), 0.34), ((0.38, 0.72, 0), 0.26), ((0, 0.55, 0), 0.42)])(p), np.abs(p[:, 2]) - F32(0.055), 0.04), (-0.7, 0.2, -0.1), (0.7, 1.3, 0.1), 0.03, 420, "objet", hexc("#EDE7FF")); hd.translate(0, 0, -0.95); b.append(z2(hd))
    for x, y, r in ((-0.32, 0.56, 0.055), (0.18, 0.56, 0.075), (0.38, 0.56, 0.045), (-0.08, 0.56, 0.045)): s = star_mesh(r, r * 0.5, 0.016, color=hexc("#FFE08A")); s.transform(T(x, y - 0.018, 0.18 + r * 5) @ Rx(-90)); b.append(z2(s))
    G["lit"] = b
    # armoire-miroir : le dressing
    w = [z2(rbox(1.15, 1.78, 0.52, 0.06, 2, color=WHITE, center=(0, 0.95, 0)), 3)]; w += [z2(ellipsoid(0.06, (x, 0.05, z), 8, 5, color=WOOD)) for x in (-0.46, 0.46) for z in (-0.17, 0.17)]
    a = np.linspace(0, np.pi, 13); arch = [(-0.215, 0.32)] + [(-np.cos(t) * 0.215, 1.42 + np.sin(t) * 0.215) for t in a] + [(0.215, 0.32)]
    for s in (-1, 1):
        mir = extrude(arch, 0.02, color=hexc("#CFEAF4")); mir.translate(0.272 * s, 0, 0.262); mir.c[:, :3] = mixc(hexc("#A9D6EA"), hexc("#F2FBFF"), np.clip((mir.v[:, 1] - 0.3 + mir.v[:, 0] * 0.6) / 1.4, 0, 1)); w.append(z2(mir)); fr = [(x + 0.272 * s, y, 0.272) for x, y in arch] + [(arch[0][0] + 0.272 * s, arch[0][1], 0.272)]; w.append(z2(sweep(fr, 0.022, 6, color=WOOD_L, caps=False))); w.append(z2(ellipsoid(0.030, (0.035 * s, 0.92, 0.285), 8, 6, color=hexc("#F6C453"))))
    crn = rbox(1.27, 0.10, 0.62, 0.04, 2, color=WOOD_L, center=(0, 1.86, 0)); w.append(z2(crn)); s = star_mesh(0.13, 0.066, 0.05, color=hexc("#FFE08A")); s.translate(0, 1.99, 0.22); w.append(z2(s, 0, 0.7)); G["armoire"] = w
    # table ronde et tabourets
    t = [z2(lathe([(0.0, 0.40), (0.50, 0.40), (0.53, 0.43), (0.50, 0.47), (0.0, 0.47)], 24, color=WOOD_L)), z2(lathe([(0.24, 0.0), (0.20, 0.05), (0.07, 0.12), (0.065, 0.34), (0.16, 0.41)], 14, color=WOOD))]; t.append(z2(lathe([(0.0, 0.472), (0.30, 0.472), (0.30, 0.478), (0.0, 0.478)], 20, color=hexc("#FFF1E0")))); va = lathe([(0.0, 0.478), (0.055, 0.478), (0.085, 0.545), (0.050, 0.635), (0.060, 0.665), (0.045, 0.665), (0.0, 0.60)], 14, color=hexc("#7FB9D9")); t.append(z2(va))
    from nature import flower_head
    for i, c in enumerate(("#FF8FA6", "#FFD35C", "#C9A2F5")): f = flower_head("cosmos", 0.072); an = i * 2.1; f.transform(T(np.cos(an) * 0.075, 0.82 + 0.03 * i, np.sin(an) * 0.075) @ Rx(28 * np.sin(an)) @ Rz(-28 * np.cos(an))); p = f.uv2[:, 0] > 0.5; f.c[p, :3] *= hexc(c); t.append(z2(f)); t.append(z2(sweep([(0, 0.62, 0), (np.cos(an) * 0.075, 0.82 + 0.03 * i, np.sin(an) * 0.075)], 0.007, 4, color=hexc("#5FA05A"), n=2)))
    cup_ = lathe([(0.0, 0.478), (0.038, 0.478), (0.052, 0.545), (0.043, 0.545), (0.0, 0.50)], 12, color=hexc("#F9A3B8")); cup_.translate(0.27, 0, 0.14); t.append(z2(cup_)); G["table"] = t
    st = [z2(lathe([(0.0, 0.23), (0.185, 0.23), (0.205, 0.265), (0.185, 0.30), (0.0, 0.305)], 18, color=hexc("#F6B65C")))]
    for i in range(3): a_ = i * 2 * np.pi / 3; st.append(z2(sweep([(np.cos(a_) * 0.17, 0, np.sin(a_) * 0.17), (np.cos(a_) * 0.10, 0.24, np.sin(a_) * 0.10)], 0.026, 6, color=WOOD, n=2)))
    G["tabouret"] = st
    # etagere
    e = [z2(rbox(1.0, 0.05, 0.26, 0.015, 1, color=WOOD_L, center=(0, y, 0))) for y in (0.04, 0.46, 0.88, 1.30)] + [z2(rbox(0.055, 1.34, 0.27, 0.015, 1, color=WOOD, center=(x, 0.67, 0))) for x in (-0.50, 0.50)]; cols = ["#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#F3A6B8"]; x = -0.42
    for i in range(9): h = R_.uniform(0.22, 0.32); wd = R_.uniform(0.045, 0.075); e.append(z2(rbox(wd, h, 0.18, 0.008, 1, color=hexc(cols[i % 6]), center=(x + wd / 2, 0.905 + h / 2, 0)))); x += wd + 0.006
    x = -0.05
    for i in range(6): h = R_.uniform(0.22, 0.30); wd = R_.uniform(0.045, 0.075); e.append(z2(rbox(wd, h, 0.18, 0.008, 1, color=hexc(cols[(i * 2 + 1) % 6]), center=(x + wd / 2, 0.485 + h / 2, 0)))); x += wd + 0.006
    gl = ellipsoid(0.115, (-0.26, 0.64, 0), 14, 9, color=hexc("#8FC7E8")); e += [z2(gl), z2(lathe([(0.08, 0.485), (0.06, 0.52), (0.015, 0.545)], 10, color=WOOD).translate(-0.26, 0, 0))]; pot = lathe([(0.0, 1.325), (0.075, 1.325), (0.095, 1.44), (0.080, 1.44), (0.0, 1.42)], 12, color=hexc("#E9A28B")); pot.translate(0.28, 0, 0); e.append(z2(pot))
    for i in range(9): an = i * 2.4; lf = ellipsoid((0.10, 0.012, 0.036), (0.09, 0, 0), 7, 3, color=mixc(hexc("#4E9A62"), hexc("#94CF78"), np.array([i / 9]))[0]); lf.transform(T(0.28, 1.43, 0) @ Ry(np.degrees(an)) @ Rz(62 - i * 5)); e.append(z2(lf))
    st_ = star_mesh(0.085, 0.043, 0.04, color=hexc("#FFE08A")); st_.translate(-0.24, 1.42, 0); e.append(z2(st_, 0, 0.8)); G["etagere"] = e
    # lampe lune, tapis, plante, fenetre
    l = [z2(lathe([(0.0, 0), (0.16, 0.0), (0.16, 0.03), (0.03, 0.06), (0.022, 0.10)], 14, color=WOOD)), z2(sweep([(0, 0.05, 0), (0, 0.70, 0), (0.05, 1.18, 0), (0.24, 1.36, 0)], 0.018, 6, color=WOOD, n=10)), z2(ellipsoid(0.165, (0.27, 1.20, 0), 16, 11, color=hexc("#FFF0C2")), 0, 1.0), z2(lathe([(0.05, 1.345), (0.035, 1.375), (0.0, 1.38)], 8, color=WOOD).translate(0.27, 0, 0))]; G["lampe"] = l
    G["tapis"] = [z2(lathe([(0.0, 0.0), (1.02, 0.0), (1.05, 0.012), (1.02, 0.024), (0.0, 0.024)], 32, color=hexc("#FFF1DC"))), z2(lathe([(0.0, 0.025), (0.86, 0.025), (0.86, 0.0275), (0.0, 0.0275)], 32, color=WHITE), 1), z2(lathe([(0.0, 0.028), (0.70, 0.028), (0.70, 0.0305), (0.0, 0.0305)], 32, color=hexc("#FFF1DC")))]; s = star_mesh(0.52, 0.27, 0.012, color=hexc("#FFE08A")); s.transform(T(0, 0.034, 0) @ Rx(-90)); G["tapis"].append(z2(s))
    p = [z2(lathe([(0.0, 0.0), (0.15, 0.0), (0.20, 0.27), (0.17, 0.27), (0.0, 0.24)], 16, color=hexc("#F3D9C0")))]
    for i in range(11): an = i * 2.4; L = 0.30 + 0.02 * i; lf = ellipsoid((L * 0.5, 0.012, 0.085), (L * 0.5, 0, 0), 9, 4, color=mixc(hexc("#3E8650"), hexc("#8CCB6E"), np.array([i / 11]))[0]); lf.transform(T(0, 0.26, 0) @ Ry(np.degrees(an)) @ Rz(78 - i * 5)); p.append(z2(lf))
    G["plante"] = p; G["fenetre"] = round_window(T(0, 0, 0), 0.40, False); c = []
    for s in (-1, 1): V = [(s * (0.44 + 0.16 * u + 0.02 * np.sin(v * 9)), 0.52 - 1.05 * v, 0.05 + 0.03 * np.sin(u * 14)) for v in np.linspace(0, 1, 6) for u in np.linspace(0, 1, 7)]; m = Mesh(V, grid_faces(6, 7)); m.recompute_normals(); m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; [c.append(z2(k.color(WHITE), 1)) for k in (m, m2)]
    c.append(z2(sweep([(-0.72, 0.53, 0.05), (0.72, 0.53, 0.05)], 0.020, 6, color=WOOD, n=2))); G["rideaux"] = c
    # tableau : l'ile en miniature
    fr = [z2(rbox(0.72, 0.52, 0.05, 0.015, 1, color=WOOD_L)), z2(rbox(0.62, 0.42, 0.02, 0.004, 1, color=hexc("#BFE3F2"), center=(0, 0, 0.022)))]; sea = rbox(0.62, 0.15, 0.01, 0.003, 1, color=hexc("#58B4D6"), center=(0, -0.135, 0.030)); fr.append(z2(sea)); isl = extrude([(np.cos(t_) * 0.21, max(-0.02, np.sin(t_) * 0.10)) for t_ in np.linspace(0, 2 * np.pi, 21)[:-1]], 0.008, color=hexc("#8CC46A")); isl.translate(0, -0.075, 0.036); fr.append(z2(isl)); d = disc(0.045, 14, 0, color=hexc("#FFE08A")); d.transform(T(0.17, 0.10, 0.035) @ Rx(90)); fr.append(z2(d)); rf = Mesh([(-0.05, 0.01, 0.045), (0.05, 0.01, 0.045), (0.035, 0.12, 0.045)], [[0, 1, 2]]); rf.color(hexc("#5E73D6")); rf.n[:] = (0, 0, 1); fr.append(z2(rf)); G["tableau"] = fr
    return G


def blob_(b):
    from nature import blob_sdf
    return blob_sdf(b, 0.06)


def main():
    G = {"pont": bridge(), "ponton": dock(), "barque": boat(), "tente": tent(), "feu": campfire(), "rondin": log_seat(), "telescope": telescope(), "lampadaire": lamp_post(), "banc": bench(), "panneau": signpost(), "pierre_aube": dawn_stone(), "cloture": fence(), "caisse": crate(0.5, T())}
    out = {}
    for k, ms in G.items(): m = merge(ms, "objet"); vertex_ao([m], 18, 0.7, 0.75, ground=(None if k in ("pont", "ponton", "barque") else 0.0)); g_ = m.uv2[:, 1] > 0.4; m.c[g_, 3] = 1; out[k] = m
    out["flamme"] = flame()
    print("decors", save_static(os.path.join(OUT, "decors.glb"), {k: (group_(v) if isinstance(v, list) else v) for k, v in out.items()}))
    I = {"piece": group_(room())}
    for k, ms in furniture().items(): m = merge(ms, "objet"); vertex_ao([m], 18, 0.5, 0.7, ground=(0.0 if k not in ("fenetre", "rideaux", "tableau") else None)); g_ = m.uv2[:, 1] > 0.4; m.c[g_, 3] = 1; I[k] = m
    print("interieur", save_static(os.path.join(OUT, "interieur.glb"), I))


def group_(ms):
    by = {}
    for m in ms: by.setdefault(m.mat, []).append(m)
    return [merge(v, k) for k, v in by.items()]


if __name__ == "__main__":
    main()
