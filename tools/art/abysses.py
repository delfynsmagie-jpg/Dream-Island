"""Les abysses : le relief du fond, ses jardins, ses betes, le temple englouti et ses gardiens.

python3 tools/art/abysses.py            tout refaire
python3 tools/art/abysses.py fond       le relief et le decor (assets/models/abysses.glb, data/abysses.json)
python3 tools/art/abysses.py temple     l'interieur du temple et ses monstres (assets/models/temple.glb)
Le relief est une grille de hauteurs : le jeu lit la meme que l'image (data/abysses.json).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from defis import *  # noqa: E402,F403
from defis import B, Cy, Sp, Tu, Ex, St, La, H, finish, mixc, plat_rect, PI, OUT, OR, INK, CREME, MIEL, ROSE, CYAN, round_poly  # noqa: E402
from meshlib import Mesh, T, S, Rx, Ry, Rz, F32, sdf_mesh, sd_ellipsoid, sd_capsule, sd_box, sd_torus, sd_tube, smin, smax, save_static, merge, grid_faces, smoothstep, ellipsoid  # noqa: E402
from meubles import z2  # noqa: E402

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
ROCHE, ROCHE_F, ROCHE_C = H("#4E6C98"), H("#2C466F"), H("#7F9CC0")
SABLE, SABLE_F = H("#A9C3CF"), H("#6E8FA8")
MOUSSE = H("#3F8F86"); LUM = H("#6FF0E6"); LUM_V = H("#B99AFF"); LUM_J = H("#FFE58F"); LUM_R = H("#FF9ACB"); OS = H("#EDE6D2"); OS_F = H("#C9BFA6")
PIERRE, PIERRE_F, PIERRE_C = H("#7C9CC4"), H("#4F6F9C"), H("#A9C4E0")
BLANC = H("#FFFFFF")


# --------------------------------------------------------------------------- le relief
def bruit(x, z, pas, graine):
    """Un bruit doux, toujours le meme."""
    g = np.random.default_rng(graine).random((80, 80)); u, v = np.asarray(x) / pas + 40, np.asarray(z) / pas + 60
    i, j = np.floor(u).astype(int) % 79, np.floor(v).astype(int) % 79; a, b = u - np.floor(u), v - np.floor(v); a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    return (g[i, j] * (1 - a) + g[i + 1, j] * a) * (1 - b) + (g[i, j + 1] * (1 - a) + g[i + 1, j + 1] * a) * b


Z_, P_ = [-110, -90, -76, -66, -57, -42, -33, -24, -9, 1, 18], [-30.0, -30.0, -28.5, -21.5, -16.5, -15.5, -9.5, -6.5, -4.5, -0.6, 0.0]
ZL, LL = [-110, -98, -86, -74, -64, -52, -38, -28, -14, -2, 18], [23, 26, 29, 23, 10.5, 22, 25, 13, 21, 13, 10]
def doux(z, a, b, n=9):
    t = np.linspace(-6, 6, n); return sum(np.interp(np.asarray(z) + q, a, b) for q in t) / n
def centre(z): return 7.0 * np.sin((np.asarray(z) + 10) / 19.0) * smoothstep(-2, -20, np.asarray(z))
def bord(x, z): return np.abs(np.asarray(x) - centre(z)) / doux(z, ZL, LL)


TEMPLE = (float(centre(-97.0)), -97.0)
EPAVE = (float(centre(-47.0)) + 11.0, -48.0)


def plat_ici(x, z, h):
    """Autour du temple et de l'epave, le fond est plat."""
    for (a, b), r, y in ((TEMPLE, 10.0, -30.0), (EPAVE, 7.5, -15.6)):
        k = smoothstep(r, r * 0.62, np.hypot(np.asarray(x) - a, np.asarray(z) - b)); h = h * (1 - k) + y * k
    return h


def hauteur(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); u = bord(x, z)
    b = (bruit(x, z, 8.0, 3) - 0.5) * 1.5 + (bruit(x, z, 3.2, 5) - 0.5) * 0.55
    h = plat_ici(x, z, doux(z, Z_, P_) + b)
    m = smoothstep(0.86, 1.30, u) * (12.0 + 6.0 * bruit(x, z, 6.0, 8)) + smoothstep(1.25, 1.7, u) * 7.0
    m = np.maximum(m, smoothstep(-102.5, -108.5, z) * 17.0); m = np.maximum(m, smoothstep(8.5, 14.5, z) * 11.0)
    return h + m * (0.90 + 0.20 * bruit(x, z, 2.4, 13))


def libre(x, z):
    e = 0.6; p = np.hypot(hauteur(x + e, z) - hauteur(x - e, z), hauteur(x, z + e) - hauteur(x, z - e)) / (2 * e)
    return (bord(x, z) < 0.95) & (np.asarray(z) > -101.5) & (np.asarray(z) < 9.0) & (p < 1.15)


X0, X1, ZA, ZB = -40, 40, -112, 18


def fond():
    """Le sol, en quatre morceaux ; la couleur dit la pente et la profondeur, la lumiere suit des veines dans la roche."""
    nx, nz = X1 - X0 + 1, ZB - ZA + 1; gx, gz = np.meshgrid(np.arange(X0, X1 + 1, dtype=float), np.arange(ZA, ZB + 1, dtype=float), indexing="ij")
    V = np.stack([gx.ravel(), hauteur(gx, gz).ravel(), gz.ravel()], 1); f = grid_faces(nx, nz); m0 = Mesh(V, f); m0.recompute_normals()
    if m0.n[:, 1].mean() < 0: f = f[:, ::-1]
    import fast_simplification
    v, f = fast_simplification.simplify(V.astype(F32), np.ascontiguousarray(f).astype(np.int32), target_count=13500, agg=3.0); v = np.asarray(v, float); v[:, 1] = hauteur(v[:, 0], v[:, 2])
    out = {}; c = v[f].mean(1)
    for k, (a, b) in enumerate(((-26, 99), (-55, -26), (-80, -55), (-999, -80))):
        g = f[(c[:, 2] >= a) & (c[:, 2] < b)]; ids, inv = np.unique(g, return_inverse=True); m = Mesh(v[ids], inv.reshape(-1, 3)); x, y, z = m.v.T
        e = 0.35; n = np.stack([hauteur(x - e, z) - hauteur(x + e, z), np.full_like(x, 2 * e), hauteur(x, z - e) - hauteur(x, z + e)], 1); m.n = (n / np.linalg.norm(n, axis=1, keepdims=True)).astype(F32)
        t = smoothstep(0.62, 0.88, m.n[:, 1])[:, None]; w = bruit(x, z, 2.1, 21)[:, None]; prof = np.clip(-y / 30.0, 0, 1)[:, None]
        roc = mixc(np.asarray(ROCHE_F, float), np.asarray(ROCHE, float), w); sab = mixc(np.asarray(SABLE_F, float), np.asarray(SABLE, float), np.clip(w * 1.3, 0, 1)); co = roc * (1 - t) + sab * t
        mo = smoothstep(0.52, 0.78, bruit(x, z, 5.0, 33))[:, None] * smoothstep(-24, -8, y)[:, None]; co = mixc(co, np.asarray(MOUSSE, float), mo * 0.75)
        co = mixc(co, co * np.array([0.62, 0.66, 0.92]), prof); m.c[:, :3] = np.clip(co, 0, 1); m.c[:, 3] = np.clip(0.62 + 0.38 * t[:, 0] + 0.10 * (w[:, 0] - 0.5), 0.3, 1)
        ve = np.abs(bruit(x, z, 4.2, 41) - 0.5); g_ = np.clip(1 - ve / 0.028, 0, 1) * smoothstep(-19, -26, y) * smoothstep(0.90, 0.60, m.n[:, 1]) * 0.75
        m.uv2 = np.stack([np.zeros(len(x)), g_], 1).astype(F32); k_ = g_ > 0.1; m.c[k_, :3] = mixc(m.c[k_, :3], np.asarray(LUM, float), np.clip(g_[k_, None] * 1.4, 0, 1)); m.uv = m.v[:, [0, 2]].copy(); m.mat = "objet"; out["fond_%d" % (k + 1)] = m
    return out


# --------------------------------------------------------------------------- plantes et coraux
def ruban(pts, larg, c0, c1, zone=0, glow=0.0, vers=(0, 0, 1)):
    """Une feuille : un ruban vu des deux cotes, qui s'affine."""
    P = np.array(pts, float); n = len(P); t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); w = np.cross(t, vers); w /= np.maximum(np.linalg.norm(w, axis=1, keepdims=True), 1e-6)
    k = np.linspace(0, 1, n); L = np.interp(k, [0, 0.25, 0.7, 1], [0.30, 1.0, 0.72, 0.04]) * larg; a, b = P - w * L[:, None], P + w * L[:, None]; V = np.stack([a, b], 1).reshape(-1, 3)
    f = [q for i in range(n - 1) for q in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))]; f = f + [tuple(j + 2 * n for j in q[::-1]) for q in f]; m = Mesh(np.vstack([V, V]), np.array(f)); m.recompute_normals()
    c = mixc(np.asarray(c0, float), np.asarray(c1, float), np.repeat(k, 2)[:, None]); m.c[:, :3] = np.vstack([c, c]); return z2(m, zone, glow)


def varech(graine=1, h=6.2, n=24):
    r = np.random.default_rng(graine); P = [(0.16 * np.sin(y * 0.9 + graine), y, 0.14 * np.cos(y * 0.7 + graine)) for y in np.linspace(0, h, 9)]; ms = [Tu(P, [0.045, 0.035, 0.018], 0, H("#4E7F4A"), 5)]
    for i in range(n):
        y = 0.45 + (h - 0.6) * i / (n - 1); a = i * 2.4 + r.uniform(-0.4, 0.4); L = 1.25 * (1.15 - 0.50 * y / h) * r.uniform(0.85, 1.2); d = np.array([np.cos(a), 0, np.sin(a)]); o = np.array([0.16 * np.sin(y * 0.9 + graine), y, 0.14 * np.cos(y * 0.7 + graine)])
        pts = [o + d * L * q + np.array([0, 0.34 * np.sin(q * 2.6) * L, 0]) for q in np.linspace(0, 1, 5)]; ms.append(ruban(pts, 0.175, H("#3F7A4E"), H("#A8C95E"), vers=(0, 1, 0)))
        if i % 4 == 0: ms.append(Sp(0.052, 0.062, 0.052, *(o + d * 0.07), 0, H("#D9C65A"), 7, 5))
    return ms


def touffe(graine=4, n=11, h=0.75):
    r = np.random.default_rng(graine); ms = []
    for i in range(n):
        a = i * 2.4; q = 0.05 + 0.20 * np.sqrt(i / n); o = np.array([np.cos(a) * q, 0, np.sin(a) * q]); L = h * r.uniform(0.6, 1.1); d = np.array([np.cos(a), 0, np.sin(a)]) * 0.32 * L
        ms.append(ruban([o, o + d * 0.25 + [0, L * 0.45, 0], o + d * 0.7 + [0, L * 0.82, 0], o + d * 1.25 + [0, L, 0]], 0.030, H("#2F7F72"), H("#8FE0B4"), vers=(np.sin(a), 0, -np.cos(a))))
    return ms


def corail_cerf(graine=2, zone=1):
    r = np.random.default_rng(graine); ms = []
    def br(o, d, L, e, k):
        p = o + d * L * 0.5 + r.uniform(-0.04, 0.04, 3); q = o + d * L; ms.append(Tu([tuple(o), tuple(p), tuple(q)], [e, e * 0.72], zone, None, 6, n=5)); ms.append(Sp(e * 0.86, e * 0.95, e * 0.86, *q, 0, H("#FFF4E2"), 7, 5, glow=0.55 if k == 0 else 0.0))
        if k > 0:
            for s in range(2 + (r.random() < 0.45)):
                a = r.uniform(0, 2 * PI); t = np.array([np.cos(a), 0.9, np.sin(a)]); e2 = d * 0.75 + t * 0.62; e2 /= np.linalg.norm(e2); br(q, e2, L * r.uniform(0.62, 0.82), e * 0.72, k - 1)
    for i in range(4): a = i * PI / 2 + 0.5; d = np.array([np.cos(a) * 0.55, 1.0, np.sin(a) * 0.55]); d /= np.linalg.norm(d); br(np.array([np.cos(a) * 0.07, 0.0, np.sin(a) * 0.07]), d, r.uniform(0.34, 0.46), 0.062, 2)
    return ms


def corail_eventail(graine=5):
    r = np.random.default_rng(graine); ms = [Tu([(0, 0, 0), (0.02, 0.22, 0)], [0.055, 0.042], 1, None, 7, n=3)]
    for i, a in enumerate(np.linspace(-1.15, 1.15, 11)):
        L = 0.98 * np.cos(a * 0.62) * r.uniform(0.92, 1.05); P = [(np.sin(a * q ** 0.75) * L * q, 0.18 + np.cos(a * q) * L * q, 0.05 * np.sin(q * 3 + i)) for q in np.linspace(0, 1, 6)]; ms.append(Tu(P, [0.026, 0.018, 0.009], 1, None, 5)); ms.append(Sp(0.020, 0.020, 0.020, *P[-1], 0, H("#FFE9F4"), 6, 4, glow=0.5))
    for q in (0.38, 0.58, 0.78): ms.append(Tu([(np.sin(a * q ** 0.75) * 0.98 * np.cos(a * 0.62) * q, 0.18 + np.cos(a * q) * 0.98 * np.cos(a * 0.62) * q, 0.02) for a in np.linspace(-1.1, 1.1, 15)], 0.010, 1, None, 4))
    return ms


def corail_tubes(graine=7):
    r = np.random.default_rng(graine); ms = []
    for i in range(7):
        a = i * 2.4; q = 0.27 * np.sqrt(i / 7.0); h = r.uniform(0.50, 1.10) * (1.1 - q); e = r.uniform(0.085, 0.125); x, z = np.cos(a) * q, np.sin(a) * q; M = T(x, 0, z) @ Rz(-np.cos(a) * 14 * q * 3) @ Rx(np.sin(a) * 14 * q * 3)
        ms += [La([(e * 0.72, 0), (e * 0.86, h * 0.45), (e * 1.10, h * 0.94), (e * 1.02, h), (e * 0.74, h * 0.985), (e * 0.62, h * 0.80), (0, h * 0.78)], 0, 0, 0, 1, None, 11, M=M), La([(0, h * 0.80), (e * 0.60, h * 0.81)], 0, 0, 0, 0, LUM_J, 10, glow=0.85, M=M)]
    return ms


def corail_cerveau(graine=9, R=0.46):
    m = ellipsoid((R, R * 0.74, R * 0.96), (0, R * 0.30, 0), 34, 20); d = m.v - np.array([0, R * 0.30, 0]); a, b = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1] / (R * 0.74), -1, 1)); g = np.sin(a * 7 + 2.4 * np.sin(b * 5)) * np.cos(b * 6 + 1.7 * np.sin(a * 3)); m.v += d * (0.055 * g)[:, None]
    m.v[:, 1] = np.maximum(m.v[:, 1], -0.03); m.recompute_normals(); m.c[:, :3] = np.clip(0.74 + 0.24 * g, 0, 1)[:, None]; return [z2(m, 1)]


def anemone(graine=3, n=19):
    r = np.random.default_rng(graine); ms = [La([(0, 0), (0.20, 0), (0.16, 0.10), (0.20, 0.24), (0.12, 0.27), (0, 0.25)], 0, 0, 0, 2, None, 16)]
    for i in range(n):
        a = i * 2.4; q = 0.03 + 0.15 * np.sqrt(i / n); o = np.array([np.cos(a) * q, 0.24, np.sin(a) * q]); d = np.array([np.cos(a), 0, np.sin(a)]); L = r.uniform(0.26, 0.40); P = [o, o + d * 0.06 + [0, L * 0.5, 0], o + d * (0.10 + q * 0.9) + [0, L * 0.92, 0]]
        ms += [Tu([tuple(p) for p in P], [0.026, 0.020], 1, None, 5, n=5), Sp(0.030, 0.030, 0.030, *P[-1], 0, LUM_R, 7, 5, glow=0.9)]
    return ms


def lanternes(graine=6, n=5, c=LUM):
    """La lumiere des profondeurs : des ampoules au bout de longues tiges."""
    r = np.random.default_rng(graine); ms = []
    for i in range(n):
        a = i * 2.4 + 0.4; h = r.uniform(0.85, 1.9); d = np.array([np.cos(a), 0, np.sin(a)]); o = d * r.uniform(0.03, 0.16); P = [o, o + d * 0.10 + [0, h * 0.5, 0], o + d * 0.34 + [0, h * 0.92, 0], o + d * 0.55 + [0, h * 0.90, 0]]; e = r.uniform(0.085, 0.140)
        ms += [Tu([tuple(p) for p in P], [0.030, 0.020, 0.013], 0, H("#3F6F8E"), 6, n=9), La([(0, 0), (e * 0.55, -e * 0.10), (e, -e * 0.85), (e * 0.80, -e * 1.55), (0, -e * 1.75)], *(P[-1]), 0, c, 12, glow=1.0), La([(0, e * 0.22), (e * 0.62, 0.0), (e * 0.70, -e * 0.24)], *(P[-1]), 0, H("#5E93AE"), 12)]
    return ms


def rocher(graine, r=0.9, plat_=0.72, mousse=True):
    g = np.random.default_rng(graine); D = [(g.uniform(-0.45, 0.45, 3) * r * [1, 0.4, 1], g.uniform(0.45, 0.8) * r) for _ in range(5)]
    def fn(p):
        d = None
        for c, q in D: e = sd_ellipsoid(p, tuple(c + [0, r * 0.25, 0]), (q, q * plat_, q * 0.9)); d = e if d is None else smin(d, e, 0.16 * r)
        return d - F32(0.03 * r) * np.sin(p[:, 0] * 9 / r).astype(F32) * np.sin(p[:, 1] * 8 / r).astype(F32) * np.sin(p[:, 2] * 7 / r).astype(F32)
    m = sdf_mesh(fn, (-1.4 * r, -0.25 * r, -1.4 * r), (1.4 * r, 1.3 * r, 1.4 * r), 0.085 * r, 260, "objet", ROCHE, ao=0.3 * r); k = np.clip(m.v[:, 1] / r, 0, 1)[:, None]; m.c[:, :3] = mixc(np.asarray(ROCHE_F, float), np.asarray(ROCHE_C, float), k * 0.9)
    if mousse: q = smoothstep(0.55, 0.9, m.n[:, 1])[:, None]; m.c[:, :3] = mixc(m.c[:, :3], np.asarray(MOUSSE, float), q * 0.8)
    return [z2(m)]


def arche_roche():
    def fn(p):
        d = sd_torus(p, (0, 0.2, 0), 3.3, 0.95, 2, (1, 1.15, 1)); d = smin(d, sd_ellipsoid(p, (-3.4, -0.3, 0.2), (1.5, 1.7, 1.4)), 0.7); d = smin(d, sd_ellipsoid(p, (3.3, -0.2, -0.2), (1.7, 1.5, 1.5)), 0.7)
        return d - F32(0.16) * np.sin(p[:, 0] * 2.1).astype(F32) * np.sin(p[:, 1] * 2.4 + 1).astype(F32) * np.sin(p[:, 2] * 2.6).astype(F32)
    m = sdf_mesh(fn, (-5.4, -1.4, -2.2), (5.4, 5.4, 2.2), 0.16, 1300, "objet", ROCHE, ao=0.8); q = smoothstep(0.5, 0.9, m.n[:, 1])[:, None]; m.c[:, :3] = mixc(mixc(np.asarray(ROCHE_F, float), np.asarray(ROCHE_C, float), np.clip(m.v[:, 1:2] / 4.5, 0, 1)), np.asarray(MOUSSE, float), q * 0.7); return [z2(m)]


def cheminee(graine=1, h=2.6):
    """Une cheminee du fond : il en sort des bulles tiedes, et l'on y reprend de l'air."""
    r = np.random.default_rng(graine); a = np.linspace(0, 1, 9); prof = [(0.0, 0.0)] + [(0.62 * (1 - q) ** 0.8 + 0.24 + 0.05 * np.sin(q * 21 + graine), q * h) for q in a] + [(0.17, h * 0.985), (0.13, h * 0.88)]
    ms = [La(prof, 0, 0, 0, 0, H("#4A4A6E"), 14), La([(0, h * 0.90), (0.15, h * 0.905)], 0, 0, 0, 0, H("#FFB56A"), 12, glow=1.0)]
    for i in range(6): q = i * 1.9; ms.append(Sp(r.uniform(0.10, 0.18), r.uniform(0.07, 0.13), r.uniform(0.10, 0.18), np.cos(q) * 0.62, r.uniform(0.05, 0.7), np.sin(q) * 0.62, 0, (H("#E07A5A"), H("#C9A25A"), H("#8E6FB5"))[i % 3], 8, 5))
    return ms


# --------------------------------------------------------------------------- grandes choses
def cotes():
    """Une tres vieille baleine, endormie depuis toujours : on passe entre ses cotes."""
    ms = []; n = 9
    for i in range(n):
        x = -4.6 + i * 1.12; k = np.sin((i + 1.2) / (n + 1.4) * PI); h = 1.2 + 2.3 * k
        for s in (-1, 1): ms.append(Tu([(x, 0.30 + 0.25 * k, 0), (x + 0.10, h * 0.80, s * h * 0.42), (x + 0.22, h * 0.92, s * h * 0.78), (x + 0.30, h * 0.52, s * h * 0.98), (x + 0.24, -0.1, s * h * 0.80)], [0.16, 0.13, 0.11, 0.08], 0, OS, 7, n=11))
    for i in range(17): x = -5.6 + i * 0.66; q = 0.24 * np.interp(i, [0, 4, 9, 16], [0.8, 1.15, 1.1, 0.42]); ms += [Sp(q * 1.25, q, q, x, 0.28 + 0.16 * np.sin(i / 16 * PI), 0, 0, OS if i % 2 else OS_F, 9, 6), Sp(q * 0.5, q * 1.7, q * 0.4, x, 0.46 + 0.16 * np.sin(i / 16 * PI), 0, 0, OS_F, 7, 5)]
    fn = lambda p: smax(smin(sd_ellipsoid(p, (-7.6, 0.75, 0), (1.9, 0.85, 1.05)), sd_ellipsoid(p, (-6.4, 0.95, 0), (1.0, 0.85, 1.15)), 0.4), -np.minimum.reduce([sd_ellipsoid(p, (-6.7, 1.0, s * 1.15), (0.42, 0.36, 0.42)) for s in (-1, 1)] + [sd_ellipsoid(p, (-8.0, 0.35, 0), (1.8, 0.35, 0.62))]), 0.12)
    c = sdf_mesh(fn, (-9.8, -0.4, -1.5), (-5.2, 2.0, 1.5), 0.10, 700, "objet", OS, ao=0.5); c.c[:, :3] = mixc(np.asarray(OS_F, float), np.asarray(OS, float), np.clip(c.v[:, 1:2] / 1.4, 0, 1)); ms.append(z2(c))
    for x, z, q in ((-3.2, 1.6, 5), (1.0, -1.9, 6), (3.6, 1.3, 8)): ms += [m.transform(T(x, 0.0, z) @ S(0.8)) for m in lanternes(q, 3, LUM_V)]
    return ms


def coquille(haut, R=0.78, n=19):
    """Une valve de l'huitre geante, cotelee. La charniere est a l'origine, elle s'ouvre vers +z."""
    V, C = [], []; na, nr = n * 2 + 1, 7
    for i in range(na):
        a = np.radians(-104 + 208 * i / (na - 1)); w = 1.0 + 0.075 * np.cos(i * PI)
        for j in range(nr): t = j / (nr - 1); r = R * t * w * (0.78 + 0.22 * np.cos(a * 0.8)); y = 0.36 * R * np.sin(t * PI * 0.62) * (1.0 + 0.10 * np.cos(i * PI)); V.append((np.sin(a) * r, y if haut else -y * 0.8, 0.10 + np.cos(a) * r + R * 0.12)); C.append(0.62 + 0.38 * t if i % 2 else 0.52 + 0.34 * t)
    f = grid_faces(na, nr); m = Mesh(np.array(V), f); m.recompute_normals()
    if (m.n[:, 1].mean() < 0) == haut: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.asarray(H("#8E7FC2") if haut else H("#7A6CB0"), float) * np.array(C)[:, None] * 1.25; m.c[:, :3] = np.clip(m.c[:, :3], 0, 1); i_ = m.copy(); i_.f = i_.f[:, ::-1]; i_.n = -i_.n; i_.v = i_.v * [0.985, 1, 0.985] + [0, -0.022 if haut else 0.022, 0.004]; i_.c[:, :3] = np.clip(np.asarray(H("#FFE9F2"), float) * (0.72 + 0.30 * np.array(C)[:, None]), 0, 1)
    return [z2(m), z2(i_)]


def huitre(): return coquille(False) + [Sp(0.46, 0.13, 0.40, 0, -0.03, 0.62, 0, H("#FFB9CC"), 18, 10), Sp(0.30, 0.05, 0.10, 0, 0.0, 0.10, 0, H("#6F62A0"), 12, 6)]
def huitre_haut(): return coquille(True)
def perle_geante(): return [Sp(0.175, 0.175, 0.175, 0, 0, 0, 0, H("#3A3450"), 20, 14), Sp(0.050, 0.036, 0.030, -0.070, 0.085, 0.130, 0, H("#D9CCFF"), 9, 6, glow=0.8)]


def hippocampe_statue():
    """Un gardien de pierre, en forme d'hippocampe."""
    fn = lambda p: smin(smin(sd_tube(p, [(0, 1.55, 0.10), (0, 1.95, -0.05), (0, 2.55, 0.0), (0, 3.05, 0.22)], [0.30, 0.42, 0.30, 0.26], 12), sd_tube(p, [(0, 1.55, 0.10), (0, 1.05, 0.28), (0, 0.62, 0.10), (0, 0.55, -0.22), (0, 0.85, -0.30), (0, 0.98, -0.08)], [0.28, 0.20, 0.15, 0.12, 0.09, 0.06], 16), 0.10), smin(sd_ellipsoid(p, (0, 3.20, 0.24), (0.27, 0.28, 0.32)), sd_capsule(p, (0, 3.12, 0.45), (0, 2.98, 0.88), 0.12, 0.10), 0.10), 0.12)
    m = sdf_mesh(fn, (-0.6, 0.3, -0.6), (0.6, 3.7, 1.1), 0.055, 1100, "objet", PIERRE, ao=0.35); m.c[:, :3] = mixc(np.asarray(PIERRE_F, float), np.asarray(PIERRE_C, float), np.clip((m.v[:, 1:2] - 0.4) / 3.0, 0, 1)); ms = [z2(m), B(1.10, 0.46, 1.10, 0, 0, 0, 0, PIERRE_F, 0.05), B(0.90, 0.16, 0.90, 0, 0.44, 0, 0, PIERRE_C, 0.04)]
    for k in range(7):
        y = 1.30 + 0.24 * k; q = np.interp(y, [0.62, 1.05, 1.55, 1.95, 2.55, 3.05], [0.15, 0.20, 0.30, 0.42, 0.30, 0.26]) * 1.01; z = np.interp(y, [0.62, 1.05, 1.55, 1.95, 2.55, 3.05], [0.10, 0.28, 0.10, -0.05, 0.0, 0.22])
        ms.append(Tu([(np.sin(a) * q, y, z + np.cos(a) * q) for a in np.linspace(0, 2 * PI, 19)], 0.030, 0, PIERRE_C, 5))
    ms += [Sp(0.055, 0.065, 0.03, s * 0.225, 3.28, 0.36, 0, LUM, 9, 7, glow=1.0) for s in (-1, 1)] + [ruban([(0, 3.44, 0.10), (0, 3.62, -0.06), (0, 3.60, -0.32), (0, 3.36, -0.46)], 0.16, PIERRE_C, PIERRE, vers=(1, 0, 0))]
    return ms


def colonne(h=4.2, cassee=False):
    ms = [B(1.05, 0.28, 1.05, 0, 0, 0, 0, PIERRE_F, 0.05), Cy(0.46, 0.44, 0.16, 0, 0.28, 0, 0, PIERRE_C, 20)]; n = 16; a = np.linspace(0, 2 * PI, 2 * n + 1)[:-1]; pts = [(np.cos(q) * (0.38 if i % 2 else 0.345), np.sin(q) * (0.38 if i % 2 else 0.345)) for i, q in enumerate(a)]
    f = Ex(pts, h - 0.9, 0, 0, 0, 0, PIERRE, 0.0, M=T(0, 0.44 + (h - 0.9) / 2, 0) @ Rx(-90)); f.c[:, :3] = mixc(np.asarray(PIERRE_F, float), np.asarray(PIERRE, float), np.clip(f.v[:, 1:2] / h, 0, 1)); ms.append(f)
    if not cassee: ms += [Cy(0.42, 0.52, 0.20, 0, h - 0.46, 0, 0, PIERRE_C, 20), B(1.10, 0.26, 1.10, 0, h - 0.26, 0, 0, PIERRE_F, 0.05)]
    for k in range(5): q = k * 1.7; ms.append(Sp(0.10, 0.07, 0.05, np.cos(q) * 0.40, 0.8 + 0.5 * k * h / 5, np.sin(q) * 0.40, 0, (H("#FF9A9A"), H("#FFD27A"), H("#8FE0C8"))[k % 3], 7, 5))
    return ms


def temple_facade():
    """Le temple englouti : des marches, des colonnes, un fronton en coquille, et une grande porte ronde."""
    ms = [B(13.0 - 1.1 * k, 0.34, 7.0 - 1.1 * k, 0, 0.34 * k, -0.4 * k, 0, (PIERRE_F, PIERRE, PIERRE_C)[k], 0.05) for k in range(3)]; y = 1.0
    for x in (-4.6, -2.75, 2.75, 4.6): ms += [m.transform(T(x, y, 0.9)) for m in colonne(4.4)]
    ms += [m.transform(T(-5.9, 0.35, 2.9)) for m in colonne(2.2, True)] + [m.transform(T(5.7, 0.45, 3.1) @ Rz(84)) for m in colonne(2.9, True)]
    ms += [B(10.9, 4.5, 0.9, 0, y, -1.7, 0, PIERRE_F, 0.06), B(11.4, 0.62, 3.6, 0, y + 4.4, -0.4, 0, PIERRE, 0.08), B(11.8, 0.22, 4.0, 0, y + 5.0, -0.4, 0, PIERRE_C, 0.06)]
    a = np.linspace(0, PI, 25); ms.append(Ex([(np.cos(q) * 3.9, np.sin(q) * 2.7) for q in a], 0.9, 0, y + 5.2, 0.5, 0, PIERRE, 0.05))      # le fronton : une coquille
    for q in np.linspace(0.16, PI - 0.16, 11): ms.append(Tu([(np.cos(q) * 0.5, y + 5.25 + np.sin(q) * 0.35, 1.0), (np.cos(q) * 2.2, y + 5.25 + np.sin(q) * 1.55, 1.16), (np.cos(q) * 3.75, y + 5.25 + np.sin(q) * 2.6, 1.0)], [0.07, 0.17, 0.15], 0, PIERRE_C, 7, n=9))
    ms += [Sp(0.42, 0.42, 0.20, 0, y + 5.55, 1.10, 0, LUM, 18, 12, glow=1.0)]
    t = np.linspace(0, 2 * PI, 49); ms.append(Tu([(np.cos(q) * 1.72, y + 1.78 + np.sin(q) * 1.72, -1.18) for q in t], 0.24, 0, PIERRE_C, 9)); ms.append(Cy(1.62, 1.62, 0.10, 0, 0, 0, 0, H("#1E2C55"), 40, M=T(0, y + 1.78, -1.26) @ Rx(90)))
    for k in range(12): q = k * PI / 6 + PI / 12; ms.append(Sp(0.085, 0.085, 0.05, np.cos(q) * 1.72, y + 1.78 + np.sin(q) * 1.72, -0.95, 0, LUM_J if k % 2 else LUM, 9, 6, glow=1.0))
    for s in (-1, 1): ms += [m.transform(T(s * 3.7, 0.34, 3.1) @ Ry(-s * 14)) for m in hippocampe_statue()]
    return ms


def porte_ronde():
    """La porte : une roue de pierre qui roule sur le cote."""
    ms = [Cy(1.60, 1.60, 0.30, 0, 0, 0, 0, PIERRE, 44, M=Rx(90) @ T(0, -0.15, 0), b=0.05)] + [Tu([(np.cos(q) * r, np.sin(q) * r, 0.17) for q in np.linspace(0, 2 * PI, 41)], 0.05, 0, PIERRE_C, 6) for r in (1.42, 0.62)]
    for k in range(8): q = k * PI / 4; ms.append(Tu([(np.cos(q) * 0.62, np.sin(q) * 0.62, 0.16), (np.cos(q + 0.25) * 1.02, np.sin(q + 0.25) * 1.02, 0.20), (np.cos(q) * 1.40, np.sin(q) * 1.40, 0.16)], 0.045, 0, PIERRE_C, 6, n=7))
    return ms + [Sp(0.34, 0.34, 0.14, 0, 0, 0.18, 0, LUM, 18, 10, glow=1.0), Sp(0.13, 0.20, 0.06, 0, 0, 0.30, 0, H("#1E2C55"), 12, 8)]


# --------------------------------------------------------------------------- betes du large
def meduse(c1=LUM_V, c2=LUM_R):
    ms = [La([(0, 0.40), (0.20, 0.385), (0.36, 0.28), (0.44, 0.10), (0.42, 0.0), (0.36, 0.03), (0.33, 0.12), (0.18, 0.24), (0, 0.27)], 0, 0, 0, 1, None, 26, glow=0.62), Sp(0.13, 0.10, 0.13, 0, 0.20, 0, 0, c2, 12, 8, glow=1.0)]
    ms += [Sp(0.034, 0.034, 0.034, np.cos(q) * 0.425, 0.03, np.sin(q) * 0.425, 0, LUM_J, 6, 5, glow=1.0) for q in np.linspace(0, 2 * PI, 13)[:-1]]
    for k in range(9): q = k * 2 * PI / 9; e = 0.30 if k % 2 else 0.17; L = 0.95 if k % 2 else 0.62; ms.append(Tu([(np.cos(q) * e, 0.05, np.sin(q) * e), (np.cos(q + 0.3) * e * 1.05, -L * 0.45, np.sin(q + 0.3) * e * 1.05), (np.cos(q - 0.2) * e * 0.8, -L, np.sin(q - 0.2) * e * 0.8)], [0.026, 0.016, 0.006], 1, None, 5, n=8, glow=0.55))
    return ms


def baudroie():
    """Un poisson-lanterne : une enorme bouche, et une petite lampe pour lire le soir."""
    fn = lambda p: smin(smax(sd_ellipsoid(p, (0, 0, 0), (0.42, 0.46, 0.58)), -sd_ellipsoid(p, (0, -0.10, 0.56), (0.36, 0.15, 0.30)), 0.05), sd_ellipsoid(p, (0, 0.02, -0.62), (0.10, 0.16, 0.26)), 0.14)
    m = sdf_mesh(fn, (-0.6, -0.6, -1.0), (0.6, 0.6, 0.8), 0.045, 900, "objet", H("#4A3F7A"), ao=0.25); m.c[:, :3] = mixc(np.asarray(H("#7A6CB5"), float), np.asarray(H("#3A3168"), float), np.clip(m.v[:, 1:2] / 0.8 + 0.5, 0, 1)); ms = [z2(m)]
    for s in (-1, 1): ms += [Sp(0.085, 0.085, 0.06, s * 0.24, 0.17, 0.44, 0, H("#F4FBE0"), 12, 8, glow=0.7), Sp(0.036, 0.045, 0.03, s * 0.255, 0.17, 0.490, 0, INK, 8, 6), ruban([(s * 0.36, -0.05, 0.05), (s * 0.60, -0.02, -0.10), (s * 0.78, -0.12, -0.22)], 0.13, H("#6A5CA6"), H("#A99AE8"), vers=(0, 1, 0))]
    for k in range(9):
        x = -0.24 + 0.06 * k; bas, haut = 0.50 * np.sqrt(max(1 - (x / 0.370) ** 2, 0)) - 0.035, 0.575 * np.sqrt(max(1 - (x / 0.42) ** 2, 0)) - 0.045
        ms += [La([(0.021, 0), (0, 0.085)], x, -0.235, bas, 0, BLANC, 5), La([(0.021, 0), (0, -0.075)], x, 0.040, haut, 0, BLANC, 5)]
    ms += [ruban([(0, 0.0, -0.80), (0, 0.10, -1.00), (0, 0.16, -1.20)], 0.20, H("#6A5CA6"), H("#A99AE8"), vers=(1, 0, 0)), ruban([(0, 0.42, -0.05), (0, 0.62, -0.18), (0, 0.66, -0.40)], 0.13, H("#6A5CA6"), H("#A99AE8"), vers=(1, 0, 0)), Tu([(0, 0.42, 0.22), (0, 0.80, 0.42), (0, 0.84, 0.78), (0, 0.62, 0.94)], [0.030, 0.014], 0, H("#8E7FC2"), 6, n=12), Sp(0.080, 0.080, 0.080, 0, 0.56, 0.95, 0, LUM_J, 14, 10, glow=1.0)]
    return ms


def petit_poisson():
    m = ellipsoid((0.045, 0.085, 0.17), (0, 0, 0), 8, 6); m.v[:, 0] *= 1 - 0.55 * np.clip(-m.v[:, 2] / 0.17, 0, 1); k = np.clip(m.v[:, 1:2] / 0.17 + 0.5, 0, 1); m.recompute_normals(); m.c[:, :3] = 0.70 + 0.30 * k
    return [z2(m, 1, 0.25), ruban([(0, 0, -0.14), (0, 0.0, -0.21), (0, 0.0, -0.27)], 0.085, BLANC, BLANC, 1, 0.25, vers=(1, 0, 0)), Sp(0.012, 0.014, 0.010, 0.036, 0.022, 0.095, 0, INK, 5, 4), Sp(0.012, 0.014, 0.010, -0.036, 0.022, 0.095, 0, INK, 5, 4)]


def rayon():
    """Un rayon de soleil qui descend du haut."""
    n = 14; a = np.linspace(0, 2 * PI, n + 1); V = [(np.cos(q) * r, y, np.sin(q) * r) for y, r in ((0, 1.0), (-11.0, 2.3)) for q in a]; m = Mesh(np.array(V), grid_faces(2, n + 1)); m.recompute_normals(); m.uv = np.array([(k / n, j) for j in (0.0, 1.0) for k in range(n + 1)]); return [z2(m, 0, 1.0)]


# --------------------------------------------------------------------------- l'interieur du temple (memes noms et memes tailles que le manoir)
MUR_T, MUR_TF, MUR_TC = H("#5E83B4"), H("#3C5B8A"), H("#8FB3D9")


def blocs(w, h, e, x0=0.0, y0=0.0, graine=3):
    """Un pan de vieilles pierres : des assises decalees, un peu de guerre lasse, des coquillages pris dans le mortier."""
    r = np.random.default_rng(graine); ms = [B(w, h, e, x0, y0, 0, 0, MUR_TF, 0.004)]; n = max(1, int(round(h / 0.5)))
    for j in range(n):
        y = y0 + j * h / n; m = max(1, int(round(w / 0.75))); d = 0.5 if j % 2 else 0.0; X = np.clip(np.array([-w / 2] + [(-w / 2 + (k + d) * w / m) for k in range(1 if d == 0 else 0, m + 1)] + [w / 2]), -w / 2, w / 2); X = np.unique(np.round(X, 3))
        for a, b in zip(X[:-1], X[1:]):
            if b - a > 0.12: c = mixc(np.asarray(MUR_T, float), np.asarray(MUR_TC, float), r.uniform(0, 0.45)); ms.append(B(b - a - 0.05, h / n - 0.05, 0.05, x0 + (a + b) / 2, y + 0.025, e / 2 + 0.005, 0, c, 0.015))
    return ms


def pan_t(w=2.0, graine=3): return blocs(w, 2.72, 0.16, graine=graine) + [B(w, 0.20, 0.34, 0, 2.70, 0, 0, MUR_TC, 0.03), B(w, 0.16, 0.30, 0, 0, 0, 0, MUR_TF, 0.02), B(w, 0.06, 0.24, 0, 1.52, 0, 0, MIEL, 0.01)]
def pan_simple(): return pan_t(graine=5) + [Sp(0.10, 0.10, 0.05, 0.55, 0.82, 0.13, 0, H("#FFB08F"), 9, 6), St(0.13, -0.45, 2.10, 0.14, 0, H("#FF9A7A"), 0.03)]


def pan_hublot():
    """Un hublot sur l'eau noire : la lumiere des profondeurs passe au travers."""
    y = 1.72; ms = pan_t(graine=8) + [Cy(0.60, 0.60, 0.08, 0, 0, 0, 0, H("#6FE3F0"), 34, M=T(0, y, 0.09) @ Rx(90), glow=0.80), Tu([(np.cos(q) * 0.62, y + np.sin(q) * 0.62, 0.16) for q in np.linspace(0, 2 * PI, 37)], 0.085, 0, OR, 8)]
    ms += [Sp(0.045, 0.045, 0.04, np.cos(q) * 0.62, y + np.sin(q) * 0.62, 0.245, 0, H("#B9852F"), 8, 5) for q in np.linspace(0, 2 * PI, 9)[:-1]]
    ms += [Ex([(0.20, 0), (0.05, 0.11), (-0.12, 0.05), (-0.26, 0.12), (-0.22, 0), (-0.26, -0.12), (-0.12, -0.05), (0.05, -0.10)], 0.012, 0.06, y + 0.06, 0.185, 0, H("#2F5E9E"), 0.003), Ex([(0.10, 0), (0.02, 0.05), (-0.06, 0.02), (-0.13, 0.06), (-0.11, 0), (-0.13, -0.06), (-0.06, -0.02), (0.02, -0.05)], 0.012, -0.22, y - 0.24, 0.185, 0, H("#3F74B4"), 0.003)]
    return ms


def pan_mosaique():
    """Une mosaique : un poulpe couronne, fait de mille petits carreaux."""
    ms = pan_t(graine=11) + [B(1.30, 1.42, 0.05, 0, 1.02, 0.10, 0, H("#F2E3C2"), 0.01)]; r = np.random.default_rng(4); n, k = 15, 17; carre = []
    for i in range(n):
        for j in range(k):
            x, y = -0.59 + 1.18 * i / (n - 1), 1.09 + 1.28 * j / (k - 1); u, v = x, y - 1.78; tete = np.hypot(u / 0.28, (v - 0.08) / 0.32) < 1; bras_ = v < -0.12 and v > -0.62 and np.abs(np.sin(u * 11.5 + v * 3)) > 0.52 and abs(u) < 0.52; cour = 0.40 < v < 0.52 and abs(u) < 0.20 + (0.0 if v < 0.46 else (0.02 if i % 2 else -0.3))
            c = H("#D9654F") if tete or bras_ else (OR if cour else mixc(np.asarray(H("#3F8FB4"), float), np.asarray(H("#7FD0D9"), float), r.random())); c = INK if tete and abs(abs(u) - 0.11) < 0.045 and abs(v - 0.06) < 0.05 else c
            carre.append((x, y, c))
    V = np.array([(x + a * 0.036, y + b * 0.034, 0.153) for x, y, _ in carre for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); f = np.array([(4 * i + a, 4 * i + b, 4 * i + c) for i in range(len(carre)) for a, b, c in ((0, 1, 2), (0, 2, 3))])
    m = Mesh(V, f); m.recompute_normals(); m.c[:, :3] = np.repeat(np.array([np.asarray(c, float)[:3] for _, _, c in carre]), 4, axis=0); ms.append(z2(m))
    return ms


def pan_porte_t():
    ms = []
    for s in (-1, 1): ms += [m.translate(s * 1.5, 0, 0) for m in blocs(1.0, 2.72, 0.16, graine=14 + s)] + [B(1.0, 0.20, 0.34, s * 1.5, 2.70, 0, 0, MUR_TC, 0.03)]
    ms += [B(2.0, 0.40, 0.16, 0, 2.50, 0, 0, MUR_TF, 0.004), B(2.0, 0.20, 0.34, 0, 2.70, 0, 0, MUR_TC, 0.03)] + [m.transform(T(s * 1.06, 0, 0.06) @ S(0.42, 0.60, 0.42)) for s in (-1, 1) for m in colonne(4.2)]
    a = np.linspace(0, PI, 17); ms.append(Ex([(np.cos(q) * 1.12, np.sin(q) * 0.72) for q in a], 0.20, 0, 2.56, 0.08, 0, MUR_TC, 0.03)); ms += [Tu([(np.cos(q) * 0.12, 2.60 + np.sin(q) * 0.10, 0.20), (np.cos(q) * 1.05, 2.60 + np.sin(q) * 0.66, 0.20)], [0.03, 0.055], 0, MUR_TF, 6, n=3) for q in np.linspace(0.2, PI - 0.2, 8)]
    return ms + [Sp(0.17, 0.17, 0.08, 0, 2.80, 0.24, 0, LUM, 14, 9, glow=1.0)]


def battant_t():
    """Un battant de bronze verdi : une moitie de grande coquille."""
    ms = [B(0.97, 2.42, 0.09, 0.485, 0.02, 0, 0, H("#3F8F86"), 0.02)]
    for f in (1, -1):
        for k in range(6): q = np.radians(8 + 15 * k); ms.append(Tu([(0.93, 0.55, f * 0.055), (0.93 - np.sin(q) * 0.45, 0.55 + np.cos(q) * 0.85, f * 0.080), (max(0.06, 0.93 - np.sin(q) * 0.98), 0.55 + np.cos(q) * 1.60, f * 0.055)], [0.020, 0.050, 0.040], 0, H("#6FC4B4"), 6, n=7))
        ms.append(Sp(0.075, 0.075, 0.05, 0.86, 0.52, f * 0.08, 0, OR, 11, 8))
    return ms


def pan_bas_t(w=2.0): return [B(w, 0.34, 0.20, 0, 0, 0, 0, MUR_TF, 0.02), B(w, 0.09, 0.30, 0, 0.34, 0, 0, MUR_TC, 0.03)]


def dalle_t():
    """Quatre dalles de pierre polies par l'eau, une etoile de mosaique au milieu."""
    r = np.random.default_rng(17); ms = []
    for x in (-0.5, 0.5):
        for z in (-0.5, 0.5): ms.append(plat_rect(x, z, 0.965, 0.965, 0.0, mixc(H("#6F93BE"), H("#5A7DAA"), np.array([r.random()]))))
    ms.append(plat_rect(0, 0, 2.0, 2.0, -0.006, H("#38557F"))); return ms + [Ex([(np.cos(k * PI / 5) * (0.26 if k % 2 == 0 else 0.12), np.sin(k * PI / 5) * (0.26 if k % 2 == 0 else 0.12)) for k in range(10)], 0.004, 0, 0, 0, 0, H("#A9D8E6"), 0.001, M=T(0, 0.002, 0) @ Rx(-90))]


def tapis_t():
    """Un chemin de mosaique, des vagues d'un bord a l'autre."""
    ms = [plat_rect(0, 0, 1.60, 2.0, 0.012, H("#2F6FA0")), plat_rect(-0.74, 0, 0.09, 2.0, 0.014, OR), plat_rect(0.74, 0, 0.09, 2.0, 0.014, OR)]
    for z in (-0.75, -0.25, 0.25, 0.75): X = np.linspace(-0.66, 0.66, 23); ms.append(Ex([(x, 0.05 * np.sin(x * 14) + 0.045) for x in X] + [(x, 0.05 * np.sin(x * 14) - 0.045) for x in X[::-1]], 0.003, 0, 0, 0, 0, H("#7FD0E0") if z in (-0.75, 0.25) else H("#F2E3C2"), 0.0, M=T(0, 0.014, z) @ Rx(-90)))
    return ms


def candelabre():
    """Un corail apprivoise : il porte trois lanternes des profondeurs."""
    ms = [La([(0, 0), (0.26, 0), (0.22, 0.08), (0.10, 0.14), (0, 0.15)], 0, 0, 0, 0, MUR_TF, 16), Tu([(0, 0.1, 0), (0.05, 0.60, 0.02), (0, 1.15, 0)], [0.075, 0.055, 0.045], 0, H("#E07F8A"), 8, n=9)]
    for x, y in ((-0.36, 1.52), (0.0, 1.62), (0.36, 1.48)): ms += [Tu([(0, 0.95, 0), (x * 0.7, 1.15, 0), (x, y - 0.10, 0)], [0.045, 0.028], 0, H("#E07F8A"), 7, n=7), Sp(0.105, 0.125, 0.105, x, y, 0, 0, LUM_J, 14, 10, glow=1.0)]
    return ms


def coffre_t():
    ms = [B(0.98, 0.46, 0.64, 0, 0, 0, 0, H("#4F8F9E"), 0.04)] + [B(0.09, 0.48, 0.67, x, 0, 0, 0, OR, 0.012) for x in (-0.40, 0.40)] + [B(1.00, 0.07, 0.67, 0, 0.41, 0, 0, OR, 0.012), B(0.86, 0.03, 0.52, 0, 0.43, 0, 0, H("#1E2C55"), 0.0)]
    ms += [Sp(0.07, 0.05, 0.07, x, 0.12 + 0.1 * k, 0.33, 0, H("#FFB9A8"), 8, 5) for k, x in enumerate((-0.2, 0.15, 0.02))]; return ms + [Sp(0.060, 0.060, 0.060, x, 0.47, z, 0, c, 10, 8, glow=0.6) for x, z, c in ((-0.22, 0.05, LUM_J), (0.05, -0.08, LUM), (0.24, 0.07, LUM_R), (-0.02, 0.12, BLANC))]


def couvercle_t():
    n = 13; ms = []; f = lambda r, h: [(np.cos(a) * r + 0.33, np.sin(a) * h) for a in np.linspace(PI, 0, n)]
    ms.append(Ex(f(0.33, 0.25), 0.98, 0, 0, 0, 0, H("#5FA3B2"), 0.01, M=Ry(-90))); ms += [Ex(f(0.345, 0.265), 0.09, 0, 0, 0, 0, OR, 0.004, M=T(x, 0, 0) @ Ry(-90)) for x in (-0.40, 0.40)]
    return ms + [Sp(0.13, 0.15, 0.06, 0, -0.02, 0.67, 0, OR, 14, 9), Sp(0.045, 0.045, 0.03, 0, -0.01, 0.725, 0, LUM, 9, 6, glow=0.9)]


def fontaine_t():
    """La fontaine aux bulles : une grande coquille pleine d'air frais."""
    ms = [La([(0, 0), (0.62, 0), (0.60, 0.10), (0.34, 0.20), (0.28, 0.40), (0.62, 0.62), (0.74, 0.74), (0.66, 0.76), (0.50, 0.66), (0, 0.60)], 0, 0, 0, 0, MUR_TC, 30), Cy(0.60, 0.60, 0.02, 0, 0.66, 0, 0, H("#8FE8FF"), 30, glow=0.55)]
    ms += [Tu([(np.cos(q) * 0.30, 0.42, np.sin(q) * 0.30), (np.cos(q) * 0.60, 0.60, np.sin(q) * 0.60), (np.cos(q) * 0.74, 0.76, np.sin(q) * 0.74)], [0.03, 0.055, 0.045], 0, MUR_TF, 6, n=6) for q in np.linspace(0, 2 * PI, 17)[:-1]]
    return ms + [Sp(r, r, r, x, y, z, 0, H("#E6FBFF"), 12, 9, glow=0.75) for r, x, y, z in ((0.16, 0, 0.86, 0), (0.10, 0.22, 0.98, 0.08), (0.12, -0.18, 1.06, -0.05), (0.08, 0.05, 1.24, 0.06), (0.055, -0.08, 1.40, 0.02))]


def buse_t(): return [Cy(0.38, 0.35, 0.03, 0, 0, 0, 0, MUR_TF, 24), couronne(0.25, 0.32, 0.034, LUM)] + [Sp(0.045, 0.02, 0.045, np.cos(q) * 0.13, 0.035, np.sin(q) * 0.13, 0, INK, 7, 4) for q in np.linspace(0, 2 * PI, 6)[:-1]]
def geyser(): return [La([(0, 0), (0.22, 0.05), (0.27, 0.45), (0.21, 0.95), (0.28, 1.35), (0.02, 1.70)], 0, 0, 0, 0, H("#A9F2FF"), 14, glow=0.9), La([(0, 0.02), (0.12, 0.08), (0.15, 0.45), (0.10, 0.95), (0.01, 1.45)], 0, 0, 0, 0, BLANC, 10, glow=1.0)]


def trone_t():
    """Le lit du Roi Bernard : une grande coquille, un coussin de sable, une montagne de bricoles perdues en mer."""
    ms = [m.transform(T(0, 0.55, -0.75) @ Rx(-62) @ S(2.1)) for m in coquille(True)] + [Sp(1.35, 0.34, 1.05, 0, 0.12, 0.05, 0, H("#E9D3A6"), 26, 12)]
    return ms + [Cy(0.20, 0.17, 0.34, -1.15, 0.10, 0.50, 0, H("#8A5A3E"), 12, M=Rz(14)), Sp(0.20, 0.20, 0.20, 1.15, 0.25, 0.42, 0, H("#FF8D78"), 14, 10), B(0.42, 0.30, 0.32, 0.92, 0.05, -0.30, 0, H("#4F8F9E"), 0.03), La([(0, 0), (0.10, 0), (0.10, 0.22), (0.035, 0.30), (0.035, 0.40), (0, 0.40)], -0.95, 0.22, -0.20, 0, H("#6FB48E"), 12)]


# --------------------------------------------------------------------------- les gardiens
def crabe():
    fn = lambda p: smin(sd_ellipsoid(p, (0, 0.30, 0), (0.36, 0.20, 0.27)), sd_ellipsoid(p, (0, 0.24, 0.08), (0.30, 0.14, 0.24)), 0.05); m = sdf_mesh(fn, (-0.5, 0, -0.4), (0.5, 0.6, 0.45), 0.035, 420, "objet", BLANC, ao=0.15); m.c[:, :3] = 0.70 + 0.30 * np.clip(m.v[:, 1:2] / 0.48, 0, 1); ms = [z2(m, 1)]
    for s in (-1, 1):
        for k, a in enumerate((0.35, 0.0, -0.35)): z = 0.02 - 0.13 * k; ms.append(Tu([(s * 0.28, 0.25, z), (s * 0.50, 0.34, z - 0.05 * a), (s * 0.60, 0.02, z - 0.12 * k + 0.10)], [0.045, 0.035, 0.018], 1, None, 6, n=6))
        ms += [Tu([(s * 0.27, 0.28, 0.18), (s * 0.46, 0.34, 0.32), (s * 0.40, 0.40, 0.46)], [0.05, 0.055], 1, None, 7, n=6), Sp(0.130, 0.115, 0.155, s * 0.36, 0.44, 0.54, 1, None, 12, 8), Sp(0.045, 0.040, 0.105, s * 0.30, 0.49, 0.67, 0, H("#FFF1DC"), 8, 6), Sp(0.040, 0.035, 0.085, s * 0.42, 0.42, 0.68, 0, H("#FFF1DC"), 8, 6)]
        ms += [Tu([(s * 0.10, 0.44, 0.18), (s * 0.12, 0.60, 0.22)], 0.022, 1, None, 6, n=3), Sp(0.066, 0.066, 0.066, s * 0.12, 0.64, 0.23, 0, BLANC, 11, 8), Sp(0.030, 0.036, 0.020, s * 0.12, 0.64, 0.290, 0, INK, 8, 6), Ex([(-0.06, 0), (0.06, 0.0), (0.06, 0.018), (-0.06, 0.018)], 0.02, s * 0.12, 0.695, 0.270, 0, INK, 0.003, M=Rz(s * 20))]
    return ms


def globe():
    m = ellipsoid((0.34, 0.32, 0.36), (0, 0.42, 0), 22, 15); k = np.clip((m.v[:, 1:2] - 0.10) / 0.64, 0, 1); m.c[:, :3] = 0.72 + 0.28 * k; ms = [z2(m, 1), Sp(0.27, 0.22, 0.27, 0, 0.31, 0.08, 0, H("#FFF6E2"), 18, 11)]
    n = 30
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n; r = np.sqrt(1 - y * y); a = i * 2.39996; d = np.array([np.cos(a) * r, y, np.sin(a) * r])
        if d[2] > 0.72: continue
        z = d; x = np.cross([0.1, 1, 0.2], z); x /= np.linalg.norm(x); w = np.cross(z, x); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = x, z, -w; ms.append(La([(0.034, 0), (0, 0.13)], 0, 0, 0, 0, H("#FFE9A8"), 6, M=T(*(np.array([0, 0.42, 0]) + d * [0.33, 0.31, 0.35])) @ M))
    for s in (-1, 1): ms += [Sp(0.080, 0.090, 0.05, s * 0.15, 0.52, 0.30, 0, BLANC, 12, 8), Sp(0.036, 0.048, 0.02, s * 0.15, 0.52, 0.345, 0, INK, 8, 6), ruban([(s * 0.32, 0.42, 0.02), (s * 0.46, 0.46, -0.06), (s * 0.54, 0.40, -0.14)], 0.10, BLANC, BLANC, 2, vers=(0, 1, 0))]
    return ms + [Tu([(np.cos(q) * 0.055, 0.385 + np.sin(q) * 0.045, 0.385) for q in np.linspace(0, 2 * PI, 13)], 0.020, 0, H("#FF9A9A"), 6), ruban([(0, 0.44, -0.33), (0, 0.50, -0.48), (0, 0.50, -0.60)], 0.13, BLANC, BLANC, 2, vers=(1, 0, 0))]


def meduse_t():
    ms = [La([(0, 0.34), (0.18, 0.325), (0.30, 0.22), (0.35, 0.06), (0.33, 0.0), (0.26, 0.05), (0, 0.10)], 0, 0, 0, 1, None, 22, glow=0.45)]
    for s in (-1, 1): ms += [Sp(0.060, 0.070, 0.035, s * 0.115, 0.17, 0.265, 0, BLANC, 11, 8), Sp(0.027, 0.036, 0.018, s * 0.115, 0.165, 0.298, 0, INK, 7, 5)]
    for k in range(8): q = k * PI / 4; ms.append(Tu([(np.cos(q) * 0.22, 0.05, np.sin(q) * 0.22), (np.cos(q + 0.4) * 0.24, -0.18, np.sin(q + 0.4) * 0.24), (np.cos(q) * 0.18, -0.42, np.sin(q) * 0.18)], [0.028, 0.018, 0.008], 2, None, 5, n=6, glow=0.4))
    return ms + [Tu([(-0.04, 0.10, 0.300), (0, 0.085, 0.310), (0.04, 0.10, 0.300)], 0.010, 0, INK, 5, n=6)]


def oursin():
    ms = [Sp(0.27, 0.25, 0.27, 0, 0.30, 0, 1, None, 18, 12)]; n = 46
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n; r = np.sqrt(1 - y * y); a = i * 2.39996; d = np.array([np.cos(a) * r, y, np.sin(a) * r])
        if d[2] > 0.80 and abs(d[1]) < 0.45: continue
        x = np.cross([0.1, 1, 0.2], d); x /= np.linalg.norm(x); w = np.cross(d, x); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = x, d, -w; ms.append(La([(0.026, 0), (0, 0.24)], 0, 0, 0, 2, None, 5, M=T(*(np.array([0, 0.30, 0]) + d * 0.24)) @ M))
    for s in (-1, 1): ms += [Sp(0.056, 0.062, 0.04, s * 0.085, 0.345, 0.250, 0, BLANC, 10, 7), Sp(0.026, 0.032, 0.02, s * 0.085, 0.340, 0.285, 0, INK, 7, 5), Ex([(-0.055, 0), (0.055, 0), (0.055, 0.018), (-0.055, 0.018)], 0.02, s * 0.085, 0.405, 0.275, 0, INK, 0.003, M=Rz(s * 24))]
    return [m.translate(0, -0.30, 0) for m in ms]                                          # il roule : son centre est a l'origine


def homard():
    """Un gros homard en gilet : lent, solide, tres a cheval sur l'etiquette."""
    fn = lambda p: smin(smin(sd_ellipsoid(p, (0, 0.62, 0.05), (0.44, 0.52, 0.40)), sd_ellipsoid(p, (0, 1.10, 0.10), (0.33, 0.32, 0.32)), 0.10), sd_tube(p, [(0, 0.45, -0.25), (0, 0.32, -0.62), (0, 0.42, -0.95)], [0.34, 0.26, 0.17], 10), 0.10)
    m = sdf_mesh(fn, (-0.7, 0, -1.3), (0.7, 1.6, 0.7), 0.055, 900, "objet", BLANC, ao=0.25); m.c[:, :3] = 0.68 + 0.32 * np.clip(m.v[:, 1:2] / 1.4, 0, 1); ms = [z2(m, 1)] + [Tu([(np.cos(q) * (0.33 - 0.035 * k), 0.40 + 0.02 * k + np.sin(q) * (0.30 - 0.03 * k), -0.36 - 0.17 * k) for q in np.linspace(0.1, PI - 0.1, 11)], 0.035, 2, None, 5) for k in range(4)]
    for s in (-1, 1):
        ms += [Tu([(s * 0.38, 0.78, 0.10), (s * 0.72, 0.72, 0.22), (s * 0.78, 0.98, 0.42)], [0.10, 0.11], 1, None, 8, n=8), Sp(0.23, 0.30, 0.15, s * 0.80, 1.24, 0.46, 1, None, 16, 11), Sp(0.10, 0.22, 0.09, s * 0.70, 1.52, 0.50, 1, None, 11, 8), Sp(0.08, 0.17, 0.08, s * 0.94, 1.50, 0.50, 1, None, 10, 7)]
        ms += [Sp(0.085, 0.095, 0.06, s * 0.13, 1.20, 0.36, 0, BLANC, 12, 9), Sp(0.036, 0.046, 0.022, s * 0.13, 1.20, 0.415, 0, INK, 8, 6), Tu([(s * 0.10, 1.40, 0.22), (s * 0.22, 1.72, 0.28), (s * 0.52, 1.92, 0.10)], [0.022, 0.009], 1, None, 5, n=9)] + [Tu([(s * 0.30, 0.35, 0.18 - 0.17 * k), (s * 0.52, 0.32, 0.18 - 0.17 * k), (s * 0.56, 0.02, 0.16 - 0.17 * k)], [0.05, 0.028], 2, None, 6, n=5) for k in range(3)]
    ms += [ruban([(0, 0.42, -0.95), (dx, 0.40, -1.20), (dx * 1.8, 0.34, -1.38)], 0.15, BLANC, BLANC, 2, vers=(0, 1, 0)) for dx in (-0.16, 0.0, 0.16)]
    return ms + [Sp(0.10, 0.055, 0.05, s * 0.09, 0.98, 0.40, 0, OR, 9, 6) for s in (-1, 1)] + [Sp(0.045, 0.045, 0.05, 0, 0.98, 0.42, 0, H("#D99A2E"), 8, 6), Tu([(-0.09, 1.06, 0.405), (0, 1.03, 0.425), (0.09, 1.06, 0.405)], 0.014, 0, INK, 5, n=7)]


def roi_bernard():
    """Le Roi Bernard : un bernard-l'ermite grand comme une cabane, une couronne trop petite, une coquille pleine de souvenirs."""
    ms = []                                                                               # la coquille : une spirale de boules
    def fn(p):
        d = None
        for i in range(15):
            t = i / 14; a = t * 5.2 * PI; r = 1.18 * (1 - t) ** 1.15 + 0.10; e = 0.62 * (1 - t) ** 1.0; c = (0.10 + 1.45 * t, 1.50 + 0.55 * t + np.sin(a) * e, -0.55 - 0.15 * t + np.cos(a) * e * 0.9); q = sd_ellipsoid(p, c, (r * 0.80, r, r)); d = q if d is None else smin(d, q, 0.05)
        return d
    m = sdf_mesh(fn, (-1.3, -0.1, -2.1), (2.2, 3.2, 1.0), 0.075, 2600, "objet", BLANC, ao=0.35); t = np.clip((m.v[:, 0:1] + 0.9) / 2.8, 0, 1); b = 0.5 + 0.5 * np.sin(m.v[:, 0:1] * 13 + 2.2 * np.arctan2(m.v[:, 1:2] - 1.6, m.v[:, 2:3] + 0.6)); m.c[:, :3] = np.clip(mixc(np.asarray(H("#F2D9B0"), float), np.asarray(H("#C97F6A"), float), np.clip(0.75 * b + 0.25 * t, 0, 1)), 0, 1); ms.append(z2(m)); m0 = m
    corps = lambda p: smin(smin(sd_ellipsoid(p, (-0.05, 0.95, 0.62), (0.72, 0.60, 0.62)), sd_ellipsoid(p, (-0.02, 1.42, 0.95), (0.55, 0.46, 0.44)), 0.18), np.minimum.reduce([sd_tube(p, [(s * 0.55, 0.95, 0.75), (s * 1.10, 0.95, 1.05), (s * 1.20, 1.10, 1.45)], [0.22, 0.24, 0.20], 10) for s in (-1, 1)]), 0.12)
    m = sdf_mesh(corps, (-1.6, 0.2, -0.2), (1.6, 2.2, 1.9), 0.065, 1500, "objet", BLANC, ao=0.3); m.c[:, :3] = mixc(np.asarray(H("#B8433A"), float), np.asarray(H("#F5815E"), float), np.clip((m.v[:, 1:2] - 0.4) / 1.4, 0, 1)); ms.append(z2(m)); R_, R2 = H("#E8604A"), H("#FFD9B0")
    for s, k in ((-1, 1.0), (1, 1.45)):                                                        # une grande pince, une petite
        ms += [Sp(0.36 * k, 0.40 * k, 0.30 * k, s * 1.28, 1.28 + 0.14 * k, 1.62, 0, R_, 20, 13), Tu([(s * 1.28 - 0.17 * k, 1.45 + 0.30 * k, 1.66), (s * 1.28 - 0.20 * k, 1.45 + 0.62 * k, 1.72), (s * 1.28 - 0.04 * k, 1.45 + 0.84 * k, 1.74)], [0.15 * k, 0.12 * k, 0.05 * k], 0, R_, 10, n=8), Tu([(s * 1.28 + 0.19 * k, 1.45 + 0.26 * k, 1.66), (s * 1.28 + 0.27 * k, 1.45 + 0.56 * k, 1.72), (s * 1.28 + 0.10 * k, 1.45 + 0.80 * k, 1.74)], [0.13 * k, 0.10 * k, 0.04 * k], 0, R_, 10, n=8)] + [Sp(0.05 * k, 0.05 * k, 0.04 * k, s * 1.28 + 0.08 * k * q, 1.30 + 0.16 * k, 1.62 + 0.30 * k, 0, R2, 7, 5) for q in (-1.6, 0, 1.6)]
        for j in range(3): z = 0.75 - 0.42 * j; ms.append(Tu([(s * 0.52, 0.75, z), (s * 1.28, 1.05 - 0.08 * j, z + 0.10), (s * 1.62, 0.50, z + 0.16), (s * 1.74, 0.0, z + 0.22)], [0.15, 0.13, 0.09, 0.04], 0, R_, 9, n=12))
        ms += [Tu([(s * 0.22, 1.72, 1.05), (s * 0.27, 2.10, 1.16)], [0.085, 0.07], 0, R_, 9, n=4), Sp(0.225, 0.235, 0.20, s * 0.28, 2.26, 1.20, 0, BLANC, 18, 13), Sp(0.095, 0.125, 0.05, s * 0.26, 2.26, 1.385, 0, INK, 12, 9), Sp(0.030, 0.030, 0.02, s * 0.26 + 0.035, 2.315, 1.430, 0, BLANC, 7, 5), Tu([(s * 0.10, 2.50, 1.30), (s * 0.44, 2.56 + 0.02, 1.26)], 0.040, 0, H("#8A2F2A"), 6, n=3), Tu([(s * 0.12, 1.60, 1.30), (s * 0.40, 1.80, 1.75), (s * 0.85, 2.10, 1.95)], [0.035, 0.012], 0, R_, 6, n=10)]
    ms += [Tu([(-0.20, 1.27, 1.36), (0, 1.20, 1.41), (0.20, 1.27, 1.36)], 0.035, 0, H("#5B1F2A"), 7, n=9)] + [Sp(0.11, 0.075, 0.07, s * 0.36, 1.32, 1.30, 0, H("#FFB08F"), 10, 7) for s in (-1, 1)]
    q = np.linspace(0, 2 * PI, 31); h = m0.v[(np.abs(m0.v[:, 0] - 0.05) < 0.25) & (np.abs(m0.v[:, 2] + 0.55) < 0.25), 1].max(); M = T(0.05, h - 0.10, -0.55) @ Rz(-8) @ S(1.15); ms += [m.transform(M) for m in [Tu([(np.cos(a) * 0.42, 0.05, np.sin(a) * 0.42) for a in q], 0.060, 0, OR, 7)] + [Tu([(np.cos(a) * 0.42, 0.05, np.sin(a) * 0.42), (np.cos(a) * 0.48, 0.42, np.sin(a) * 0.48)], [0.085, 0.02], 0, OR, 7, n=4) for a in q[:-1:5]] + [Sp(0.060, 0.060, 0.060, np.cos(a) * 0.485, 0.45, np.sin(a) * 0.485, 0, c, 9, 7, glow=0.7) for a, c in zip(q[:-1:5], (LUM, LUM_R, LUM_J, LUM, LUM_R, LUM_J))]]
    ms += [Sp(0.17, 0.13, 0.17, 0.75, 2.85, -0.35, 0, H("#FF9AB0"), 10, 7), Cy(0.09, 0.075, 0.30, 1.25, 2.55, -0.50, 0, H("#6FB48E"), 10), St(0.20, -0.72, 2.10, 0.10, 0, H("#FFC46A"), 0.05, M=Ry(-40))]
    return ms


DECOR = {"varech": lambda: varech(1), "varech_2": lambda: varech(8, 4.6, 18), "touffe": touffe, "corail_cerf": corail_cerf, "corail_eventail": corail_eventail, "corail_tubes": corail_tubes, "corail_cerveau": corail_cerveau, "anemone": anemone,
         "lanternes": lanternes, "lanternes_v": lambda: lanternes(12, 4, LUM_V), "rocher_1": lambda: rocher(3, 1.0), "rocher_2": lambda: rocher(9, 1.7, 0.9), "rocher_3": lambda: rocher(15, 0.6, 0.65), "rocher_noir": lambda: rocher(21, 1.3, 1.1, False), "arche_roche": arche_roche, "cheminee": cheminee, "cotes": cotes,
         "huitre": huitre, "huitre_haut": huitre_haut, "perle_geante": perle_geante, "temple_facade": temple_facade, "porte_ronde": porte_ronde, "colonne": lambda: colonne(3.4), "colonne_cassee": lambda: colonne(1.9, True), "hippocampe": hippocampe_statue,
         "meduse": meduse, "baudroie": baudroie, "petit_poisson": petit_poisson, "rayon": rayon}
TEMPLE_ = {"pan": pan_simple, "pan_fenetre": pan_hublot, "pan_portrait": pan_mosaique, "pan_porte": pan_porte_t, "battant": battant_t, "pan_bas": pan_bas_t, "dalle": dalle_t, "tapis_long": tapis_t, "bougies": candelabre, "armure": lambda: [m.transform(S(0.62)) for m in hippocampe_statue()], "coffre": coffre_t,
           "couvercle": couvercle_t, "fontaine": fontaine_t, "buse": buse_t, "feu_froid": geyser, "trone": trone_t, "crabe": crabe, "globe": globe, "meduse": meduse_t, "oursin": oursin, "homard": homard, "bernard": roi_bernard}
SANS_OMBRE = ("dalle", "tapis_long", "feu_froid", "buse", "rayon", "varech", "varech_2", "touffe", "petit_poisson")


def fini(n, ms):
    if n in SANS_OMBRE: m = merge(ms, "objet"); return m
    return finish(ms)


def semis(graine, n, a, b, ecart, dans=0.88, dehors=0.0, evite=()):
    """Des endroits au hasard dans une tranche de profondeur, jamais l'un sur l'autre : [x, z, angle, taille]."""
    r = np.random.default_rng(graine); out = []
    for _ in range(n * 60):
        if len(out) >= n: break
        z = r.uniform(a, b); L = float(doux(z, ZL, LL)); x = float(centre(z)) + r.uniform(-1, 1) * L * dans; u = float(bord(x, z))
        if u < dehors or not bool(libre(x, z)) or any(np.hypot(x - p[0], z - p[1]) < ecart for p in out) or any(np.hypot(x - p[0], z - p[1]) < p[2] for p in evite): continue
        out.append([round(x, 2), round(z, 2), round(float(r.uniform(0, 360)), 0), round(float(r.uniform(0.75, 1.3)), 2)])
    return out


def ecrire_fond():
    gros = [(TEMPLE[0], TEMPLE[1], 9.5), (EPAVE[0], EPAVE[1], 6.5), (0, 3, 4.0)]; C = float(centre(-84.0)); BAL = (C - 13.0, -83.0); ARC = (float(centre(-29.5)), -29.5); gros += [(BAL[0], BAL[1], 8.0), (ARC[0], ARC[1], 4.0)]
    vents = [(round(float(centre(z)) + dx, 1), z) for z, dx in ((-20.0, -8.0), (-44.0, -9.0), (-70.0, 9.0), (-89.0, 13.0))]; gros += [(x, z, 3.0) for x, z in vents]
    huitres = [[round(float(centre(z)) + dx, 1), z, a] for z, dx, a in ((-16.0, 11.0, 200), (-41.0, 15.0, 235), (-55.0, -11.0, 60), (-77.0, -16.0, 40), (-92.0, -14.0, 70))]; gros += [(q[0], q[1], 2.2) for q in huitres]
    plantes = {"varech": semis(1, 34, -58, -31, 2.0, 0.92, 0.18, gros), "varech_2": semis(2, 26, -56, -9, 2.2, 0.92, 0.35, gros), "touffe": semis(3, 80, -60, 5, 1.4, 0.92, 0, gros), "corail_cerf": semis(4, 26, -34, 2, 2.0, 0.9, 0.2, gros), "corail_eventail": semis(5, 20, -56, -4, 2.2, 0.92, 0.3, gros),
               "corail_tubes": semis(6, 18, -52, -4, 2.4, 0.9, 0.2, gros), "corail_cerveau": semis(7, 16, -34, 2, 2.4, 0.9, 0.15, gros), "anemone": semis(8, 22, -74, -12, 2.2, 0.9, 0.1, gros), "lanternes": semis(9, 30, -101, -60, 2.4, 0.92, 0.15, gros), "lanternes_v": semis(10, 24, -100, -62, 2.6, 0.92, 0.15, gros)}
    roches = {"rocher_1": semis(21, 16, -98, 4, 5.0, 0.94, 0.45, gros), "rocher_2": semis(22, 9, -96, -8, 8.0, 0.92, 0.62, gros), "rocher_3": semis(23, 24, -98, 5, 3.0, 0.92, 0.2, gros), "rocher_noir": semis(24, 10, -99, -64, 6.0, 0.92, 0.5, gros)}
    dur = gros + [(p[0], p[1], 1.6 * p[3]) for k in roches for p in roches[k]]
    prises = {"corail_lumineux": semis(31, 11, -34, -6, 4.0, 0.80, 0.1, dur), "eponge_abysse": semis(32, 9, -58, -28, 4.0, 0.80, 0.1, dur), "ecaille_abysse": semis(33, 8, -78, -46, 4.0, 0.80, 0.1, dur), "cristal_marin": semis(34, 8, -98, -62, 4.0, 0.82, 0.2, dur), "encre_etoile": semis(35, 8, -99, -72, 4.0, 0.82, 0.1, dur)}
    nx, nz = X1 - X0 + 1, ZB - ZA + 1; gx, gz = np.meshgrid(np.arange(X0, X1 + 1, dtype=float), np.arange(ZA, ZB + 1, dtype=float), indexing="ij"); h = hauteur(gx, gz); ok = libre(gx, gz)
    d = {"x0": X0, "z0": ZA, "nx": nx, "nz": nz, "h": [int(round(v * 100)) for v in h.ravel()], "ok": "".join("1" if v else "0" for v in ok.ravel()), "depart": [0.0, 3.0], "temple": [round(TEMPLE[0], 2), TEMPLE[1]], "epave": [round(EPAVE[0], 2), EPAVE[1]], "baleine": [round(BAL[0], 2), BAL[1]], "arche": [round(ARC[0], 2), ARC[1]],
         "vents": [[a, b] for a, b in vents], "huitres": huitres, "plantes": plantes, "roches": roches, "prises": prises}
    json.dump(d, open(os.path.join(DATA, "abysses.json"), "w"), separators=(",", ":")); print({k: len(v) for k, v in {**plantes, **roches, **prises}.items()}, "temple", d["temple"], "libre %.0f %%" % (100 * ok.mean()))


def main(quoi=()):
    if not quoi or "fond" in quoi:
        ecrire_fond(); out = dict(fond())
        for k, f in DECOR.items(): out[k] = fini(k, f())
        r = save_static(os.path.join(OUT, "abysses.glb"), out); print("abysses", {k: int(v) for k, v in r.items()}, sum(r.values()))
    if not quoi or "temple" in quoi:
        out = {k: fini(k, f()) for k, f in TEMPLE_.items()}; r = save_static(os.path.join(OUT, "temple.glb"), out); print("temple", {k: int(v) for k, v in r.items()})


if __name__ == "__main__":
    main(sys.argv[1:])
