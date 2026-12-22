"""Vegetation, rochers et petits objets a ramasser."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import star_mesh  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "assets", "models")
WOOD, WOOD_D, WOOD_L = hexc("#9C7355"), hexc("#6F5042"), hexc("#CDA06C")


def fib(n):
    i = np.arange(n) + 0.5
    ph = np.arccos(1 - 2 * i / n); th = np.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1)


def blob_sdf(blobs, k=0.35):
    def fn(p):
        d = None
        for c, r in blobs:
            s = sd_ellipsoid(p, c, r) if np.size(r) == 3 else sd_sphere(p, c, r)
            d = s if d is None else smin(d, s, k)
        return d
    return fn


def leaf_tuft(size, rng, blades=3, cup=0.25, round_=False):
    """Petite touffe : quelques feuilles en eventail, pliees au milieu ou arrondies."""
    v, f = [], []
    if round_:
        for b in range(blades):
            a = (b - (blades - 1) / 2) * 0.95 + rng.uniform(-0.2, 0.2); L = size * rng.uniform(0.85, 1.12); w = size * 0.27; ca, sa = np.cos(a), np.sin(a); o = len(v)
            for (x, y, z) in ((0, 0, 0), (-w * 0.92, L * 0.38, cup * size * 0.10), (-w * 0.80, L * 0.76, cup * size * 0.28), (0, L, cup * size * 0.50), (w * 0.80, L * 0.76, cup * size * 0.28), (w * 0.92, L * 0.38, cup * size * 0.10)):
                v.append((x * ca + y * sa, -x * sa + y * ca, z))
            f += [[o, o + 1, o + 2], [o, o + 2, o + 3], [o, o + 3, o + 4], [o, o + 4, o + 5]]
        return np.array(v, float), np.array(f)
    for b in range(blades):
        a = (b - (blades - 1) / 2) * 0.85 + rng.uniform(-0.15, 0.15); L = size * rng.uniform(0.85, 1.12); w = size * 0.30
        ca, sa = np.cos(a), np.sin(a); o = len(v)
        for (x, y, z) in ((0, 0, 0), (-w, L * 0.45, cup * size * 0.25), (0, L * 0.52, -cup * size * 0.18), (w, L * 0.45, cup * size * 0.25), (0, L, cup * size * 0.55)):
            v.append((x * ca + y * sa, -x * sa + y * ca, z))
        f += [[o, o + 1, o + 2], [o, o + 2, o + 3], [o + 1, o + 4, o + 2], [o + 2, o + 4, o + 3]]
    return np.array(v, float), np.array(f)


def canopy(blobs, colors, n_tufts, size, seed=1, core_tris=360, k=0.35, droop=0.45, blades=3, round_=True):
    """Feuillage touffu : noyau sombre + touffes de feuilles, normales arrondies pour un eclairage tendre."""
    rng = np.random.default_rng(seed); fn = blob_sdf(blobs, k)
    lo = np.min([np.asarray(c) - np.max(r) for c, r in blobs], 0) - 0.1; hi = np.max([np.asarray(c) + np.max(r) for c, r in blobs], 0) + 0.1
    dark, mid, light = [np.asarray(c) for c in colors]
    core = sdf_mesh(lambda p: fn(p) + F32(size * 0.24), lo, hi, 0.09, core_tris, "feuillage", dark * 0.86 + mid * 0.14)
    ctr = np.mean([np.asarray(c) for c, _ in blobs], 0); H0, H1 = lo[1], hi[1]
    pts = []
    vol = sum(np.mean(np.atleast_1d(r)) ** 2 for _, r in blobs)
    for c, r in blobs:
        rr = np.broadcast_to(np.asarray(r, float), (3,)); m = int(n_tufts * 1.6 * np.mean(rr) ** 2 / vol)
        pts.append(np.asarray(c) + fib(m) * rr)
    P = np.concatenate(pts).astype(F32); keep = np.abs(fn(P)) < 0.09; P = P[keep]
    rng.shuffle(P); P = P[:n_tufts]
    e = 0.03; G = np.stack([fn(P + np.eye(3, dtype=F32)[i] * e) - fn(P - np.eye(3, dtype=F32)[i] * e) for i in range(3)], 1); G /= np.linalg.norm(G, axis=1, keepdims=True)
    V, FF, NN, CC, UU = [], [], [], [], []; off = 0
    for p, g in zip(P, G):
        tv, tf = leaf_tuft(size * rng.uniform(0.82, 1.18), rng, blades, round_=round_)
        # direction des feuilles : vers l'exterieur et un peu vers le bas
        d = np.array([g[0], g[1] * 0.35 - droop, g[2]]) + rng.normal(0, 0.28, 3); d -= g * np.dot(d, g) * 0.72; d /= np.linalg.norm(d) + 1e-9
        z = g - d * np.dot(g, d); z /= np.linalg.norm(z) + 1e-9; x = np.cross(d, z)
        B = np.stack([x, d, z], 1); w = p - d * size * 0.35 + g * size * 0.02 + tv @ B.T
        V.append(w); FF.append(tf + off); off += len(tv)
        nn = g * 0.86 + np.array([0, 0.34, 0]); nn /= np.linalg.norm(nn); NN.append(np.tile(nn, (len(tv), 1)))
        h = np.clip((w[:, 1] - H0) / (H1 - H0), 0, 1); t = np.clip(0.15 + 0.70 * h + 0.22 * g[1] + rng.uniform(-0.16, 0.16), 0, 1)
        c = np.where((t < 0.5)[:, None], dark + (mid - dark) * (t * 2)[:, None], mid + (light - mid) * (t * 2 - 1)[:, None])
        tipb = (tv[:, 1] / (size * 1.1)).clip(0, 1) * 0.10
        CC.append(np.clip(c + tipb[:, None], 0, 1)); UU.append(np.stack([np.full(len(tv), rng.uniform()), tv[:, 1] / size], 1))
    leaves = Mesh(np.concatenate(V), np.concatenate(FF), np.concatenate(NN), np.concatenate(UU), np.concatenate(CC), "feuillage")
    # occlusion douce : interieur et dessous plus sombres
    depth = np.clip((leaves.v[:, 1] - H0) / (H1 - H0), 0, 1); leaves.c[:, 3] = 0.62 + 0.38 * depth ** 0.8
    core.c[:, 3] = 0.55; core.uv[:] = (0.5, 0.0)
    return [core, leaves]


def trunk(path, radii, color=WOOD, dark=WOOD_D, seg=9, n=9, roots=5, seed=0, mat="bois"):
    m = sweep(path, radii, seg, mat, color, n=n)
    rng = np.random.default_rng(seed)
    if roots:
        y0 = np.asarray(path)[0][1]; h = 0.42
        a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = np.clip(1 - (m.v[:, 1] - y0) / h, 0, 1) ** 2
        s = 1 + k * (0.55 + 0.45 * np.cos(a * roots + 0.7)); m.v[:, 0] *= s; m.v[:, 2] *= s; m.smooth_normals_by_position()
    a = np.arctan2(m.v[:, 0], m.v[:, 2])
    streak = 0.5 + 0.5 * np.sin(a * 7 + m.v[:, 1] * 3.0)
    m.c[:, :3] = mixc(dark, color, 0.35 + 0.65 * streak); m.c[:, 3] = np.clip(0.62 + (m.v[:, 1] - np.asarray(path)[0][1]) * 0.5, 0.5, 1)
    return m


def tree_apple():
    b = [((0, 2.62, 0), 1.02), ((0.72, 2.25, 0.18), 0.74), ((-0.70, 2.30, 0.10), 0.76), ((0.10, 2.20, 0.68), 0.70), ((-0.10, 2.28, -0.68), 0.74), ((0.22, 3.20, 0.05), 0.72)]
    cols = (hexc("#2F7447"), hexc("#58A34A"), hexc("#A5CF5E"))
    t = [trunk([(0, -0.15, 0), (0.05, 0.7, 0.02), (-0.03, 1.4, 0), (0, 2.1, 0)], [0.24, 0.17, 0.15, 0.10], seed=1),
         trunk([(0, 1.25, 0), (0.35, 1.7, 0.10), (0.60, 2.1, 0.16)], [0.10, 0.075, 0.04], roots=0, seg=6, n=5), trunk([(0, 1.35, 0), (-0.32, 1.8, 0.02), (-0.58, 2.2, 0.06)], [0.095, 0.07, 0.04], roots=0, seg=6, n=5)]
    return t + canopy(b, cols, 400, 0.31, 3), t + canopy(b, cols, 74, 0.66, 4, 200, blades=2)


def tree_cherry():
    b = [((0.05, 2.72, 0), (1.12, 0.80, 1.05)), ((0.92, 2.42, 0.20), (0.78, 0.56, 0.72)), ((-0.92, 2.52, -0.05), (0.84, 0.60, 0.76)), ((0.10, 2.42, 0.86), (0.78, 0.54, 0.66)), ((-0.12, 2.52, -0.86), (0.80, 0.56, 0.68)), ((0.15, 3.18, 0.0), (0.76, 0.54, 0.72))]
    cols = (hexc("#C65C8D"), hexc("#EC8DB2"), hexc("#FDD0DE"))
    w, d = hexc("#8A5A52"), hexc("#5E3B40")
    t = [trunk([(0, -0.15, 0), (0.10, 0.6, 0.0), (-0.06, 1.25, 0.03), (0.02, 1.95, 0)], [0.25, 0.17, 0.15, 0.10], w, d, seed=2),
         trunk([(0, 1.05, 0), (0.42, 1.55, 0.10), (0.78, 2.15, 0.18)], [0.105, 0.08, 0.04], w, d, roots=0, seg=6, n=5), trunk([(-0.03, 1.15, 0), (-0.45, 1.65, -0.04), (-0.80, 2.25, -0.05)], [0.10, 0.075, 0.04], w, d, roots=0, seg=6, n=5)]
    return t + canopy(b, cols, 420, 0.29, 5, droop=0.35), t + canopy(b, cols, 78, 0.64, 6, 200, droop=0.35, blades=2)


def tree_pine():
    out = []
    rng = np.random.default_rng(9)
    dark, mid, light = hexc("#1C574F"), hexc("#35826B"), hexc("#83C49A")
    for lod in (0, 1):
        ms = [trunk([(0, -0.15, 0), (0.02, 0.6, 0), (0, 1.3, 0)], [0.20, 0.15, 0.12], hexc("#8A6250"), hexc("#5D4038"), seed=3)]
        tiers = [(0.62, 1.32, 1.05), (1.30, 1.10, 0.98), (1.95, 0.88, 0.90), (2.55, 0.66, 0.84), (3.10, 0.42, 0.72)]
        for k, (y, R, h) in enumerate(tiers):
            cone = lathe([(R * 0.80, y + 0.10), (R * 0.52, y + h * 0.42), (R * 0.16, y + h), (0.0, y + h * 1.12)], 12, "feuillage", dark * 0.9 + mid * 0.1); cone.c[:, 3] = 0.6; cone.uv[:] = (0.5, 0)
            ms.append(cone)
            for ring_ in range(3 if lod == 0 else 1):
                n = int((17 if lod == 0 else 9) * (0.55 + 0.45 * R / 1.32)) + (2 if ring_ == 0 else 0)
                rr = R * (0.84 - 0.27 * ring_); yy = y + 0.20 + h * 0.24 * ring_
                V, FF, NN, CC, UU = [], [], [], [], []; off = 0
                for i in range(n):
                    a = (i + 0.5 * (ring_ % 2) + rng.uniform(-0.15, 0.15)) * 2 * np.pi / n; out_ = np.array([np.cos(a), 0, np.sin(a)])
                    size = (0.50 if lod == 0 else 0.86) * (0.72 + 0.32 * R / 1.32)
                    tv, tf = leaf_tuft(size, rng, 3 if lod == 0 else 2, 0.35)
                    d = out_ * 0.80 + np.array([0, -0.62, 0]) + rng.normal(0, 0.08, 3); d /= np.linalg.norm(d)
                    g = out_ * 0.72 + np.array([0, 0.70, 0]); z = g - d * np.dot(g, d); z /= np.linalg.norm(z); x = np.cross(d, z)
                    w = out_ * rr * 0.80 + np.array([0, yy + 0.12, 0]) + tv @ np.stack([x, d, z], 1).T
                    V.append(w); FF.append(tf + off); off += len(tv)
                    nn = out_ * 0.72 + np.array([0, 0.62, 0]); NN.append(np.tile(nn / np.linalg.norm(nn), (len(tv), 1)))
                    t = np.clip(tv[:, 1] / size, 0, 1) * 0.62 + rng.uniform(-0.05, 0.16) + 0.10 * k / 4
                    c = np.where((t < 0.5)[:, None], dark + (mid - dark) * (t * 2)[:, None], mid + (light - mid) * (t * 2 - 1)[:, None])
                    CC.append(np.concatenate([np.clip(c, 0, 1), np.full((len(tv), 1), 0.72 + 0.28 * k / 4)], 1)); UU.append(np.stack([np.full(len(tv), rng.uniform()), tv[:, 1] / size * 0.8], 1))
                ms.append(Mesh(np.concatenate(V), np.concatenate(FF), np.concatenate(NN), np.concatenate(UU), np.concatenate(CC), "feuillage"))
        out.append(ms)
    return out


def tree_palm():
    out = []
    path = [(0, -0.2, 0), (0.12, 0.9, 0.0), (0.42, 1.9, 0.02), (0.92, 2.95, 0.05)]
    for lod in (0, 1):
        t = trunk(path, [0.23, 0.165, 0.145, 0.135], hexc("#C49A6C"), hexc("#8F6A4A"), 8, 15 if lod == 0 else 6, 4, seed=4)
        ringm = 0.5 + 0.5 * np.sin(t.v[:, 1] * 26); t.c[:, :3] = mixc(hexc("#8F6A4A"), hexc("#D3AC7C"), 0.25 + 0.75 * ringm)
        ms = [t]; top = np.array(path[-1]); rng = np.random.default_rng(3)
        for i in range(9):
            a = i * 2 * np.pi / 9 + 0.2; o = np.array([np.cos(a), 0, np.sin(a)]); L = 1.75 * rng.uniform(0.92, 1.08); lift = 0.62 if i % 2 else 0.40
            P = bezier([top, top + o * L * 0.35 + np.array([0, lift * 0.62, 0]), top + o * L * 0.75 + np.array([0, lift * 0.38, 0]), top + o * L + np.array([0, -0.42, 0])], 11 if lod == 0 else 6)
            side = np.cross(o, [0, 1, 0]); V, FF, NN, CC, UU = [], [], [], [], []; n = len(P); lo_, hi_ = hexc("#3C8F55"), hexc("#A3D568")
            # nervure et folioles separees : silhouette legere et decoupee
            m_ = 13 if lod == 0 else 6; tt = np.linspace(0.04, 0.985, m_); C = bezier(P, 60)
            for q, t_ in enumerate(tt):
                p0 = C[int(t_ * 59)]; tg = C[min(59, int(t_ * 59) + 2)] - C[max(0, int(t_ * 59) - 2)]; tg /= np.linalg.norm(tg) + 1e-9
                LL = (0.60 * np.sin(np.pi * min(1, t_ * 0.86 + 0.16)) ** 0.7 + 0.05) * (1.0 if lod == 0 else 1.12); w = (0.050 if lod == 0 else 0.125) * (1.15 - 0.4 * t_)
                for s in (-1, 1):
                    d = side * s * 0.86 + tg * 0.62 + np.array([0, -0.30 - 0.25 * t_, 0]); d /= np.linalg.norm(d); w3 = np.cross(d, [0, 1, 0]); w3 /= np.linalg.norm(w3) + 1e-9; o_ = len(V)
                    V += [p0 + tg * 0.0, p0 + d * LL * 0.45 + w3 * w, p0 + d * LL * 0.45 - w3 * w, p0 + d * LL + np.array([0, -0.10 * LL, 0])]; FF += [[o_, o_ + 1, o_ + 2], [o_ + 1, o_ + 3, o_ + 2]]
                    nn = np.array([o[0] * 0.25 + side[0] * s * 0.30, 1, o[2] * 0.25 + side[2] * s * 0.30]); nn /= np.linalg.norm(nn); NN += [nn] * 4
                    base = mixc(lo_, hi_, np.array([0.18 + 0.55 * t_ + 0.14 * (i % 2)]).clip(0, 1))[0]; tip = mixc(lo_, hi_, np.array([0.55 + 0.45 * t_]).clip(0, 1))[0]
                    CC += [np.r_[base * 0.88, 0.80], np.r_[base, 0.95], np.r_[base, 0.95], np.r_[tip, 1.0]]; UU += [(0.3 + 0.05 * q, 0.1), (0.3 + 0.05 * q, 0.5), (0.3 + 0.05 * q, 0.5), (0.3 + 0.05 * q, 0.9)]
            m = Mesh(V, FF, NN, UU, CC, "feuillage")
            rib = sweep(P, [0.030, 0.020, 0.008], 4, "feuillage", hexc("#7DB85C"), caps=False); rib.uv[:] = (0.4, 0.2); m = merge([m, rib])
            ms.append(m)
        for s in range(3):
            a = s * 2.1 + 0.5; ms.append(ellipsoid(0.125, top + np.array([np.cos(a) * 0.17, -0.14, np.sin(a) * 0.17]), 9, 7, "bois", hexc("#7A5236")))
        out.append(ms)
    return out


def bushes():
    G = {}
    b = [((0, 0.36, 0), (0.52, 0.42, 0.48)), ((0.36, 0.28, 0.12), 0.32), ((-0.36, 0.30, -0.02), 0.34), ((0.02, 0.28, -0.32), 0.32)]
    g = canopy(b, (hexc("#347A46"), hexc("#5EAB4C"), hexc("#A2D364")), 110, 0.20, 11, 160, 0.18)
    G["buisson"] = g
    fl = []
    for i, p in enumerate(fib(20)):
        if p[1] < 0.05: continue
        q = np.array([0, 0.34, 0]) + p * np.array([0.62, 0.46, 0.58]); f = flower_head("rond", 0.062); f.transform(T(*q) @ frame_from(p)); f.c[:, :3] = np.where(f.uv2[:, :1] > 0.5, hexc("#FFF3F7") if i % 3 else hexc("#FBC4DA"), f.c[:, :3]); f.uv2 = None; f.mat = "feuillage"; f.uv[:] = (0.5, 0.5); fl.append(f)
    G["buisson_fleuri"] = canopy(b, (hexc("#2F7550"), hexc("#55A35A"), hexc("#97CB6E")), 100, 0.20, 12, 160, 0.18) + fl
    br = [ellipsoid(0.048, np.array([0, 0.34, 0]) + p * np.array([0.58, 0.44, 0.55]), 7, 5, "feuillage", hexc("#E8485C")) for p in fib(34) if p[1] > -0.05]
    for m in br: m.uv[:] = (0.5, 0.3)
    G["buisson_baies"] = canopy(b, (hexc("#2C6B4B"), hexc("#4C9857"), hexc("#86C169")), 100, 0.20, 13, 160, 0.18) + br
    # versions lointaines, qui servent aussi a projeter l'ombre
    dot = lambda ms, col, n: [ellipsoid(0.075, m.v.mean(0), 5, 3, "feuillage", col) for m in ms[::max(1, len(ms) // n)]]
    G["buisson_loin"] = canopy(b, (hexc("#347A46"), hexc("#5EAB4C"), hexc("#A2D364")), 26, 0.37, 11, 90, 0.18, blades=2)
    G["buisson_fleuri_loin"] = canopy(b, (hexc("#2F7550"), hexc("#55A35A"), hexc("#97CB6E")), 24, 0.37, 12, 90, 0.18, blades=2) + dot(fl, hexc("#FFE6EF"), 7)
    G["buisson_baies_loin"] = canopy(b, (hexc("#2C6B4B"), hexc("#4C9857"), hexc("#86C169")), 24, 0.37, 13, 90, 0.18, blades=2) + dot(br, hexc("#E8485C"), 8)
    for k in ("buisson_fleuri_loin", "buisson_baies_loin"):
        for m in G[k][-8:]:
            if len(m.v) < 40: m.uv[:] = (0.5, 0.5)
    return G


def rocks():
    G = {}
    specs = {1: [((0, 0.22, 0), (0.62, 0.42, 0.50)), ((0.30, 0.16, 0.18), (0.40, 0.28, 0.36))], 2: [((0, 0.34, 0), (0.46, 0.56, 0.42)), ((-0.34, 0.14, 0.10), (0.36, 0.26, 0.32))], 3: [((0, 0.14, 0), (0.70, 0.26, 0.52)), ((0.16, 0.26, -0.08), (0.38, 0.22, 0.32))]}
    for k, bl in specs.items():
        r = np.random.default_rng(40 + k); pl = [(v / np.linalg.norm(v), r.uniform(0.34, 0.50)) for v in r.normal(size=(9, 3))]

        def fn(p, bl=bl, pl=pl):
            d = blob_sdf(bl, 0.10)(p); c = np.asarray(bl[0][0])
            for n, h in pl: d = smax(d, sd_plane(p - np.asarray(c, F32), n * np.array([1, 1.3, 1]), h), 0.05)
            return d
        m = sdf_mesh(fn, (-0.85, -0.25, -0.75), (0.85, 0.95, 0.75), 0.03, 260, "pierre", hexc("#B7B2C2"), ao=0.2)
        up = smoothstep(0.35, 0.80, m.n[:, 1]); m.c[:, :3] = mixc(mixc(hexc("#8E8AA3"), hexc("#C9C4CF"), np.clip(m.v[:, 1] * 1.6 + 0.2, 0, 1)), hexc("#9CC46B"), up * (0.75 if k != 2 else 0.35))
        G["rocher%d" % k] = m
    return G


def flower_head(kind, R=0.08):
    """Fleurs originales ; uv2.x = 1 sur les petales (teintes par exemplaire)."""
    ms = []

    def petal(m): m.uv2 = np.tile([1.0, 0.0], (len(m.v), 1)).astype(F32); return m

    def solid(m): m.uv2 = np.zeros((len(m.v), 2), F32); return m
    if kind == "rond":
        for i in range(5):
            a = i * 2 * np.pi / 5; e = ellipsoid((R * 0.50, R * 0.16, R * 0.42), (0, 0, 0), 5, 3, "fleur", (1, 1, 1)); e.transform(Ry(np.degrees(-a)) @ T(R * 0.62, 0, 0) @ Rz(16)); ms.append(petal(e))
        ms.append(solid(ellipsoid((R * 0.32, R * 0.24, R * 0.32), (0, R * 0.10, 0), 6, 3, "fleur", hexc("#FFD35C"))))
    elif kind == "cosmos":
        for i in range(8):
            a = i * 2 * np.pi / 8; L = R * 1.15; w = R * 0.42
            v = [(0.10 * R, 0, 0), (0.55 * L, 0.10 * R, -w), (0.55 * L, 0.02 * R, 0), (0.55 * L, 0.10 * R, w), (L, 0.18 * R, -w * 0.55), (L * 0.94, 0.12 * R, 0), (L, 0.18 * R, w * 0.55)]
            m = Mesh(v, [[0, 2, 1], [0, 3, 2], [1, 2, 5], [1, 5, 4], [2, 3, 6], [2, 6, 5]], mat="fleur"); m.transform(Ry(np.degrees(-a)) @ Rz(10)); m.n[:] = m.n * 0.5 + np.array([0, 0.8, 0]); m.n /= np.linalg.norm(m.n, axis=1, keepdims=True)
            m.c[:, :3] = np.array([0.80, 1, 1, 1, 1, 0.94, 1])[:, None]; ms.append(petal(m))
        ms.append(solid(ellipsoid((R * 0.26, R * 0.20, R * 0.26), (0, R * 0.08, 0), 9, 5, "fleur", hexc("#FFC845"))))
    elif kind == "tulipe":
        cup = lathe([(R * 0.10, -R * 0.10), (R * 0.62, R * 0.18), (R * 0.74, R * 0.62), (R * 0.60, R * 1.18), (R * 0.52, R * 1.10), (R * 0.10, R * 0.40)], 12, "fleur", (1, 1, 1))
        a = np.arctan2(cup.v[:, 0], cup.v[:, 2]); hi = cup.v[:, 1] > R * 0.9; cup.v[hi, 1] += (np.cos(a[hi] * 3) * R * 0.24).astype(F32); cup.recompute_normals(); cup.smooth_normals_by_position()
        cup.c[:, :3] = (0.80 + 0.20 * np.clip(cup.v[:, 1] / R, 0, 1))[:, None]; ms.append(petal(cup))
    elif kind == "jacinthe":
        for i in range(17):
            y = i * R * 0.17; a = i * 2.4; r = R * 0.44 * (1 - i / 22); e = ellipsoid((R * 0.26 * (1 - i / 34), R * 0.22, R * 0.26 * (1 - i / 34)), (np.cos(a) * r, y, np.sin(a) * r), 5, 3, "fleur", np.array([1, 1, 1]) * (0.82 + 0.18 * (i % 3) / 2)); ms.append(petal(e))
        ms.append(petal(ellipsoid((R * 0.17, R * 0.24, R * 0.17), (0, R * 2.95, 0), 6, 4, "fleur", (1, 1, 1))))
    elif kind == "marguerite":
        for i in range(10):
            a = i * 2 * np.pi / 10; e = ellipsoid((R * 0.44, R * 0.07, R * 0.17), (0, 0, 0), 4, 3, "fleur", (1, 1, 1)); e.transform(Ry(np.degrees(-a)) @ T(R * 0.66, 0, 0) @ Rz(8)); ms.append(petal(e))
        ms.append(solid(ellipsoid((R * 0.34, R * 0.22, R * 0.34), (0, R * 0.06, 0), 9, 5, "fleur", hexc("#FFC23C"))))
    return merge(ms)


def flowers():
    G = {}
    green, dg = hexc("#6DB558"), hexc("#4B9148")
    for kind, h, R, tilt in (("tulipe", 0.30, 0.092, 6), ("cosmos", 0.38, 0.100, 24), ("jacinthe", 0.17, 0.092, 0), ("marguerite", 0.26, 0.100, 20)):
        st = sweep([(0, -0.03, 0), (0.012, h * 0.5, 0), (0, h, 0)], [0.011, 0.009, 0.010], 5, "fleur", dg, n=4, caps=False); lv = []
        for i in range(3 if kind != "tulipe" else 2):
            a = i * 2.2 + 0.4; L = h * (0.75 if kind in ("tulipe", "jacinthe") else 0.45); y0 = 0.0 if kind in ("tulipe", "jacinthe") else h * 0.30 * (1 + 0.4 * i); w = 0.030 if kind != "cosmos" else 0.016
            v = [(0, y0, 0), (L * 0.35, y0 + L * 0.42, -w), (L * 0.40, y0 + L * 0.38, 0), (L * 0.35, y0 + L * 0.42, w), (L * 0.70, y0 + L * 0.62, 0)]
            m = Mesh(v, [[0, 2, 1], [0, 3, 2], [1, 2, 4], [2, 3, 4]], mat="fleur"); m.transform(Ry(np.degrees(a))); m.n[:] = (0, 1, 0); m.color(green); lv.append(m)
        head_ = flower_head(kind, R); head_.transform(T(0, h, 0) @ Rx(tilt)); parts = [st] + lv
        for m in parts: m.uv2 = np.zeros((len(m.v), 2), F32)
        full = merge(parts + [head_], "fleur"); full.uv = np.stack([np.zeros(len(full.v)), np.clip(full.v[:, 1] / 0.5, 0, 1)], 1).astype(F32); full.c[:, 3] = np.clip(0.55 + full.v[:, 1] * 2, 0, 1)
        G["fleur_" + kind] = full
    return G


def small_items():
    """Objets a ramasser, visibles a la meme echelle que dans la main."""
    G = {}
    # pomme de reve : une petite etoile claire sur la peau
    a = lathe([(0.0, 0.012), (0.045, 0.0), (0.082, 0.030), (0.094, 0.082), (0.080, 0.132), (0.044, 0.152), (0.016, 0.140), (0.0, 0.128)], 16, "objet", hexc("#F0585A"))
    a.c[:, :3] = mixc(hexc("#F6A35C"), hexc("#EC4B57"), np.clip(a.v[:, 1] / 0.10, 0, 1)); st = sweep([(0, 0.128, 0), (0.006, 0.160, 0), (0.020, 0.185, 0)], [0.007, 0.006], 5, "objet", hexc("#7C5640"), n=4)
    lf = ellipsoid((0.040, 0.006, 0.019), (0.045, 0.172, 0.004), 8, 4, "objet", hexc("#7CC25A")); lf.transform(T(0.02, 0.16, 0) @ Rz(22) @ T(-0.02, -0.16, 0)); sm = star_mesh(0.024, 0.012, 0.006, mat="objet", color=hexc("#FFE9A6")); sm.transform(T(0, 0.092, 0.090))
    G["pomme"] = [a, st, lf, sm]
    c = ellipsoid((0.105, 0.115, 0.105), (0, 0.112, 0), 14, 10, "objet", hexc("#8A5E3E")); c.c[:, :3] = mixc(hexc("#6B452D"), hexc("#A67A52"), 0.5 + 0.5 * np.sin(np.arctan2(c.v[:, 0], c.v[:, 2]) * 11))
    G["noix_coco"] = [c] + [ellipsoid(0.013, (np.cos(q) * 0.030, 0.205, np.sin(q) * 0.030 + 0.030), 6, 4, "objet", hexc("#3F2A20")) for q in (0.5, 2.6, 4.7)]
    # coquillages
    sp = []
    for i in range(26):
        t = i / 25; ang = t * 4.6 * np.pi; r = 0.052 * (1 - t) ** 1.1 + 0.002; sp.append((np.cos(ang) * r, 0.020 + t * 0.125, np.sin(ang) * r))
    s = sweep(sp, [0.052, 0.034, 0.016, 0.004], 8, "objet", hexc("#FBE3CF")); s.c[:, :3] = mixc(hexc("#F7B79C"), hexc("#FFF4E4"), 0.5 + 0.5 * np.sin(s.v[:, 1] * 95)); s.transform(T(0, 0.045, 0) @ Rz(78) @ T(0, -0.03, 0))
    G["coquillage_spirale"] = [s]
    fan = []
    for i in range(9):
        q = (i - 4) * 0.30; e = sweep([(0, 0.0, 0), (np.sin(q) * 0.055, np.cos(q) * 0.055, 0.020), (np.sin(q) * 0.105, np.cos(q) * 0.098, 0.006)], [0.008, 0.017, 0.013], 6, "objet", hexc("#F9A9B8") if i % 2 else hexc("#FFD9DC"), n=5); fan.append(e)
    fan.append(ellipsoid((0.026, 0.014, 0.012), (0, -0.004, 0.002), 8, 5, "objet", hexc("#F28CA2"))); fm = merge(fan); fm.transform(T(0, 0.018, -0.045) @ Rx(74)); G["coquillage_eventail"] = [fm]
    nac = lathe([(0.0, 0.0), (0.075, 0.006), (0.098, 0.022), (0.078, 0.044), (0.0, 0.058)], 18, "nacre", hexc("#EDE4FF")); nac.c[:, :3] = mixc(hexc("#D8C9FF"), hexc("#CFF5F1"), 0.5 + 0.5 * np.sin(np.arctan2(nac.v[:, 0], nac.v[:, 2]) * 3)); nac.transform(S(1, 1, 0.82))
    G["coquillage_nacre"] = [nac, ellipsoid(0.021, (0.018, 0.062, 0.010), 10, 7, "nacre", hexc("#FFFFFF"))]
    # etoile de mer
    e = sdf_mesh(lambda p: _starfish(p), (-0.13, -0.01, -0.13), (0.13, 0.05, 0.13), 0.006, 460, "objet", hexc("#FF9A62"), ao=0.03); d = np.hypot(e.v[:, 0], e.v[:, 2]); e.c[:, :3] = mixc(hexc("#FFC98A"), hexc("#F97B5A"), np.clip(d / 0.11, 0, 1))
    G["etoile_de_mer"] = [e] + [ellipsoid(0.0065, (np.sin(k * 1.2566) * r, 0.032 - r * 0.13, np.cos(k * 1.2566) * r), 5, 4, "objet", hexc("#FFF0D0")) for k in range(5) for r in (0.03, 0.055, 0.078)]
    # branche, bois flotte, caillou, champignon, plume
    b = trunk([(-0.20, 0.03, 0.02), (-0.06, 0.05, -0.02), (0.08, 0.035, 0.02), (0.21, 0.055, 0.0)], [0.022, 0.027, 0.024, 0.014], hexc("#A97A54"), hexc("#7A5540"), 7, 8, 0, mat="objet"); b.c[:, 3] = 1
    tw = sweep([(0.05, 0.045, 0.0), (0.09, 0.08, -0.05), (0.11, 0.105, -0.09)], [0.013, 0.010, 0.006], 5, "objet", hexc("#8F6547"), n=4); G["branche"] = [b, tw, _leaf((0.115, 0.11, -0.095), 0.05, 40)]
    dr = trunk([(-0.24, 0.045, 0.0), (-0.08, 0.055, 0.04), (0.10, 0.05, -0.02), (0.25, 0.075, 0.03)], [0.030, 0.040, 0.034, 0.016], hexc("#D9CDBD"), hexc("#A99C90"), 7, 8, 0, mat="objet"); dr.c[:, 3] = 1; G["bois_flotte"] = [dr]
    r = sdf_mesh(lambda p: smin(sd_ellipsoid(p, (0, 0.045, 0), (0.095, 0.055, 0.075)), sd_ellipsoid(p, (0.03, 0.06, 0.01), (0.055, 0.045, 0.05)), 0.03), (-0.12, -0.02, -0.1), (0.12, 0.13, 0.1), 0.01, 180, "objet", hexc("#B9B4C4")); r.c[:, :3] = mixc(hexc("#9691A8"), hexc("#D6D1DA"), np.clip(r.v[:, 1] * 9, 0, 1)); G["caillou"] = [r]
    cap_ = lathe([(0.0, 0.085), (0.060, 0.075), (0.088, 0.088), (0.080, 0.125), (0.048, 0.158), (0.0, 0.172)], 14, "objet", hexc("#F27C5E")); cap_.c[:, :3] = np.where((cap_.n[:, 1:2] < -0.2), hexc("#FFE9D2"), hexc("#EF6E58")); stem = lathe([(0.030, 0.0), (0.024, 0.04), (0.026, 0.09)], 10, "objet", hexc("#FFF2DF"))
    dots = [ellipsoid((0.013, 0.006, 0.013), (np.cos(q) * rr, y, np.sin(q) * rr), 7, 4, "objet", hexc("#FFF6E6")) for q, rr, y in ((0.4, 0.058, 0.142), (2.2, 0.062, 0.138), (4.0, 0.056, 0.144), (5.4, 0.030, 0.165), (3.0, 0.02, 0.170))]
    G["champignon"] = [cap_, stem] + dots
    st5 = star_mesh(0.085, 0.043, 0.050, mat="etoile", color=hexc("#FFE27A")); st5.transform(T(0, 0.085, 0)); G["poussiere_etoile"] = [st5]
    return G


def _leaf(p, s, rot=0.0):
    m = ellipsoid((s, s * 0.14, s * 0.46), (s, 0, 0), 8, 4, "objet", hexc("#86C95F")); m.transform(T(*p) @ Ry(rot) @ Rz(18)); return m


def _starfish(p):
    d = None
    for k in range(5):
        a = k * 2 * np.pi / 5; s = sd_capsule(p * np.array([1, 1.5, 1], F32), (0, 0.022, 0), (np.sin(a) * 0.095, 0.014, np.cos(a) * 0.095), 0.034, 0.013) / 1.5
        d = s if d is None else smin(d, s, 0.022)
    return smax(d, -p[:, 1], 0.006)


def grass():
    """Touffes d'herbe legeres (geometrie, sans transparence)."""
    G = {}; rng = np.random.default_rng(8)
    for name, n, h in (("herbe", 7, 0.24), ("herbe_haute", 9, 0.40), ("trefle", 0, 0)):
        if name == "trefle":
            ms = []
            for i in range(4):
                a = i * 1.7; c = np.array([np.cos(a) * 0.07, 0.05 + 0.012 * i, np.sin(a) * 0.07])
                for k in range(3):
                    q = k * 2.094 + i; e = disc(0.028, 6, 0, "herbe", hexc("#7CC45E")); e.transform(T(*(c + np.array([np.cos(q) * 0.027, 0, np.sin(q) * 0.027])))); ms.append(e)
            m = merge(ms); m.uv = np.stack([np.full(len(m.v), 0.7), np.full(len(m.v), 0.6)], 1).astype(F32); G[name] = m; continue
        V, FF, UU, NN = [], [], [], []
        for i in range(n):
            a = rng.uniform(0, 2 * np.pi); r = rng.uniform(0, 0.10); b = np.array([np.cos(a) * r, -0.02, np.sin(a) * r]); q = rng.uniform(0, np.pi); s = np.array([np.cos(q), 0, np.sin(q)]) * 0.022 * (1.3 if name == "herbe_haute" else 1)
            hh = h * rng.uniform(0.65, 1.1); lean = np.array([np.cos(a), 0, np.sin(a)]) * hh * rng.uniform(0.15, 0.55); o = len(V)
            V += [b - s, b + s, b + lean * 0.35 + s * 0.8 + [0, hh * 0.55, 0], b + lean * 0.35 - s * 0.8 + [0, hh * 0.55, 0], b + lean + [0, hh, 0]]
            FF += [[o, o + 1, o + 2], [o, o + 2, o + 3], [o + 3, o + 2, o + 4]]; k = rng.uniform(); UU += [(k, 0), (k, 0), (k, 0.55), (k, 0.55), (k, 1)]; NN += [(0, 1, 0)] * 5
        G[name] = Mesh(V, FF, NN, UU, mat="herbe")
    # roseaux au bord de l'eau
    ms = []
    for i in range(6):
        a = i * 1.05; b = np.array([np.cos(a) * 0.10, -0.1, np.sin(a) * 0.10]); hh = 0.75 + 0.22 * (i % 3)
        m = sweep([b, b + [0.02, hh * 0.5, 0], b + [0.05 * np.cos(a), hh, 0.05 * np.sin(a)]], [0.012, 0.010, 0.006], 4, "herbe", (1, 1, 1), n=4, caps=False); m.uv = np.stack([np.full(len(m.v), 0.2), np.clip(m.v[:, 1] / 1.0, 0, 1)], 1).astype(F32); ms.append(m)
        if i % 2 == 0:
            t = ellipsoid((0.022, 0.075, 0.022), b + np.array([0.05 * np.cos(a), hh - 0.02, 0.05 * np.sin(a)]), 6, 5, "bois", hexc("#8A5E3E")); ms.append(t)
    G["roseaux"] = ms
    return G


def group(ms):
    ms = ms if isinstance(ms, list) else [ms]; by = {}
    for m in ms: by.setdefault(m.mat, []).append(m)
    return [merge(v, k) for k, v in by.items()]


def one_surface(ms):
    """Tronc et feuillage dans une seule surface (uv2.x = 1 : bois, sans transparence)."""
    out = []
    for m in ms:
        m = m.copy(); wood = m.mat == "bois"; m.uv2 = np.tile([1.0 if wood else 0.0, 0.0], (len(m.v), 1)).astype(F32)
        if wood: m.uv[:] = (0.5, 0.0)
        out.append(m)
    return [merge(out, "feuillage")]


def main():
    T_ = {}
    for name, fn in (("pommier", tree_apple), ("cerisier", tree_cherry), ("sapin", tree_pine), ("palmier", tree_palm)):
        hi, lo = fn(); T_[name] = one_surface(hi); T_[name + "_loin"] = one_surface(lo)
    print("arbres", save_static(os.path.join(OUT, "arbres.glb"), T_))
    P = {**{k: one_surface(v) for k, v in bushes().items()}, **{k: group(v) for k, v in rocks().items()}, **{k: group(v) for k, v in grass().items()}}
    print("plantes", save_static(os.path.join(OUT, "plantes.glb"), P))
    print("fleurs", save_static(os.path.join(OUT, "fleurs.glb"), flowers()))
    print("objets", save_static(os.path.join(OUT, "objets.glb"), {k: group(v) for k, v in small_items().items()}))


if __name__ == "__main__":
    main()
