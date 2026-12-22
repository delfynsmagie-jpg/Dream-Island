"""Genere l'ile de depart : relief, sols, riviere, chemins, zones et position de chaque element.

Sorties :
  data/ile.json                    disposition (arbres, rochers, fleurs, lieux) : c'est la sauvegarde "neuve" d'une ile
  data/ile_relief.bin              hauteurs float32 (321 x 321, pas de 0,5 m)
  data/ile_zones.bin               octets de zone (321 x 321) : 0 herbe, 1 sable, 2 chemin, 3 roche, 4 eau, 5 berge
  assets/models/ile_sol.glb        maillage du sol decoupe en dalles de 32 m
  assets/models/ile_eau.glb        ruban de riviere et cascade
  assets/textures/ile_sols.png     champs de transition sable / chemin / roche / nuance d'herbe
  assets/textures/ile_eau.png      profondeur et distance a la cote
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
SIZE, STEP = 160.0, 0.5
N = int(SIZE / STEP) + 1
ax = np.linspace(-SIZE / 2, SIZE / 2, N)
X, Z = np.meshgrid(ax, ax)            # X[ligne z, colonne x]
rng = np.random.default_rng(20261221)


def vnoise(seed, scale, octaves=3):
    """Bruit doux repetable, entre -1 et 1."""
    r = np.random.default_rng(seed); out = np.zeros((N, N)); amp = 1.0; tot = 0.0
    for o in range(octaves):
        s = scale / 2 ** o; n = int(SIZE / s) + 4
        g = r.uniform(-1, 1, (n, n))
        u = (X + SIZE / 2) / s; v = (Z + SIZE / 2) / s
        out += amp * ndi.map_coordinates(g, [v, u], order=3, mode="nearest"); tot += amp; amp *= 0.5
    return out / tot


def seg_field(pts, X=X, Z=Z):
    """Distance a une ligne brisee, et abscisse 0..1 le long de celle-ci."""
    P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    best = np.full(X.shape, 1e9); tt = np.zeros(X.shape)
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]; ab = b - a
        t = np.clip(((X - a[0]) * ab[0] + (Z - a[1]) * ab[1]) / (ab @ ab), 0, 1)
        d = np.hypot(X - a[0] - ab[0] * t, Z - a[1] - ab[1] * t)
        m = d < best; best = np.where(m, d, best); tt = np.where(m, (L[i] + t * (L[i + 1] - L[i])) / L[-1], tt)
    return best, tt


def curve(pts, n=60):
    return bezier([(p[0], 0, p[1]) for p in pts], n)[:, [0, 2]]


ss = smoothstep

# --------------------------------------------------------------------------- lieux
HOUSE = dict(x=-13.0, z=-4.0, rot=22.0)
CAMP = dict(x=19.5, z=3.0)
DOCK = dict(x=-9.0, z=35.5)
BRIDGE = dict(x=8.4, z=0.6, rot=4.0)
LOOKOUT = dict(x=-19.0, z=-33.0)
RIVER = curve([(4.6, -10.5), (8.4, -5.5), (8.6, 1.0), (5.2, 8.0), (0.6, 14.0), (2.2, 22.0), (0.6, 30.0), (-1.2, 38.0), (-1.6, 48.0)], 140)
UPPER = curve([(-3.5, -31.5), (-2.0, -26.5), (2.4, -22.0), (3.6, -17.0)], 40)
POND = (4.4, -11.6)
SPRING = (-3.8, -32.2)
PATHS = [curve(p, 50) for p in (
    [(-11.2, 0.6), (-8.0, 2.6), (-2.0, 1.6), (4.0, 0.8), (8.4, 0.6), (13.0, 1.0), (17.0, 2.4)],
    [(-9.0, 2.2), (-9.6, 9.0), (-11.6, 17.0), (-10.4, 26.0), (-9.0, 36.0)],
    [(-13.4, 1.4), (-20.0, 1.0), (-26.0, -5.0), (-28.5, -13.0), (-27.0, -21.0), (-22.5, -27.5), (-19.0, -31.5)],
)]


def build():
    # --- cote
    th = np.arctan2(Z, X); R = np.hypot(X, Z * 1.06)
    coast = 43.5 + 3.2 * np.sin(th * 2 + 0.6) + 2.4 * np.sin(th * 3 - 1.1) + 1.8 * np.sin(th * 5 + 2.0) + 2.2 * vnoise(3, 18)
    d = coast - R                                   # metres vers l'interieur
    # anse sableuse au sud (ponton) et a l'est (vue du camp)
    d = d - 5.0 * np.exp(-(((X + 6) / 11) ** 2 + ((Z - 45) / 7) ** 2)) - 3.5 * np.exp(-(((X - 43) / 7) ** 2 + ((Z - 2) / 10) ** 2))
    beach = np.interp(d, [-16, -8, -3, 0, 3.0, 6.5, 10.5, 14], [-3.4, -2.3, -0.85, 0.0, 0.34, 0.72, 1.12, 1.22])
    H = beach + ss(8, 16, d) * (0.26 * vnoise(11, 22, 2) + 0.10 * vnoise(12, 7, 2))
    # --- plateau au nord
    pl = np.minimum.reduce([np.hypot(X + 17, Z + 28) - 13.5, np.hypot(X + 2, Z + 31) - 13.0, np.hypot(X - 13, Z + 29) - 11.5, np.hypot(X - 23, Z + 24) - 7.0])
    pl = ndi.gaussian_filter(pl, 3) + 0.9 * vnoise(21, 9, 2)
    up = ss(1.25, -0.55, pl)
    # deux marches rocheuses sur le bord, plus vivant qu'une falaise droite
    step2 = ss(3.4, 2.0, pl + 0.8 * vnoise(22, 6, 2)) * 0.62
    top = 5.05 + 0.30 * vnoise(23, 16, 2)
    H = np.where(True, H + step2 * (1 - up) * ss(6, 11, d), H)
    H = H * (1 - up) + np.maximum(H, top) * up
    # falaise nord tombant dans la mer : le plateau garde sa hauteur pres de la cote
    sea = ss(2.0, -2.0, d)
    H = H * (1 - sea) + np.minimum(H, beach) * sea
    # --- rampe vers le plateau
    ramp = PATHS[2]; dr, tr = seg_field(ramp)
    hr = np.interp(tr, [0, 0.44, 0.80, 1.0], [1.2, 1.3, 5.0, 5.05])
    w = ss(4.2, 1.9, dr) * ss(0.36, 0.46, tr)
    H = H * (1 - w) + hr * w
    # --- replats : maison, camp, clairieres
    for (cx, cz, r0, r1, h) in ((HOUSE["x"], HOUSE["z"], 6.0, 9.5, 1.28), (CAMP["x"], CAMP["z"], 5.0, 8.0, 1.24), (LOOKOUT["x"], LOOKOUT["z"], 3.5, 6.0, 5.15), (BRIDGE["x"] - 4.2, BRIDGE["z"], 1.6, 3.6, 1.26), (BRIDGE["x"] + 4.2, BRIDGE["z"], 1.6, 3.6, 1.26)):
        w = ss(r1, r0, np.hypot(X - cx, Z - cz)); H = H * (1 - w) + h * w
    # --- eau douce : bassin, riviere, source
    dp = np.hypot((X - POND[0]) / 1.12, Z - POND[1]) - 4.9 + 0.5 * vnoise(31, 5, 2)
    drv, trv = seg_field(RIVER)
    width = np.interp(trv, [0, 0.1, 0.55, 0.8, 1], [1.5, 1.35, 1.45, 2.1, 3.6]) + 0.16 * vnoise(32, 4, 2)
    level = np.interp(trv, [0, 0.08, 0.60, 0.74, 1.0], [0.78, 0.78, 0.62, 0.02, 0.0])
    rv = drv - width
    fresh = np.minimum(dp, rv)
    lvl = np.where(dp < rv, 0.78, level)
    bed = lvl - 0.22 - 0.42 * ss(0.0, -1.5, fresh)
    bank = ss(1.5, 0.0, fresh)
    H = np.where(fresh < 0, np.minimum(H, bed), H * (1 - bank) + np.minimum(H, lvl + 0.10 + 0.35 * np.clip(fresh, 0, 1.5) / 1.5 * 1.2) * bank)
    du, tu = seg_field(UPPER); ds = np.hypot(X - SPRING[0], Z - SPRING[1]) - 3.0 + 0.4 * vnoise(33, 4, 2)
    upf = np.minimum(du - 1.05, ds); lu = 4.88
    ub = ss(1.2, 0.0, upf); inup = pl < 0.4
    H = np.where(inup & (upf < 0), np.minimum(H, lu - 0.20 - 0.35 * ss(0, -1.2, upf)), np.where(inup, H * (1 - ub) + np.minimum(H, lu + 0.10 + 0.4 * np.clip(upf, 0, 1.2)) * ub, H))
    Hs = ndi.gaussian_filter(H, 0.9)
    H = Hs
    water = (fresh < 0) | (inup & (upf < 0)) | (H < -0.02)
    # --- champs de sol (0,5 = frontiere, variation de 1 par 2 m)
    pd = np.minimum.reduce([seg_field(p)[0] for p in PATHS]) - 0.72
    pd = np.minimum(pd, np.hypot(X - CAMP["x"], Z - CAMP["z"]) - 3.1)
    pd = np.minimum(pd, np.hypot((X + 11.9) / 1.35, Z - 0.35) - 1.35)      # petite cour devant la maison
    pd = np.minimum(pd, np.hypot(X - LOOKOUT["x"], Z - LOOKOUT["z"]) - 2.2)
    pd = np.where(np.abs(X - BRIDGE["x"]) < 2.3, np.where(np.abs(Z - BRIDGE["z"]) < 1.6, 1.0, pd), pd)
    gy, gx = np.gradient(H, STEP); slope = np.hypot(gx, gy)
    sand = 7.6 - d + 1.4 * vnoise(41, 8, 2)
    sand = np.where(H > 2.4, -3, sand)
    sand = np.maximum(sand, np.where(inup, -3, (0.34 - np.abs(np.minimum(fresh, 2)) * 1.0) * 1.6 - 0.1))   # liseret de galets au bord de l'eau douce
    rock = (slope - 1.02) * 2.4
    enc = lambda f: np.clip(0.5 + f / 4.0, 0, 1)
    tone = 0.5 + 0.5 * (0.6 * vnoise(51, 14, 2) + 0.4 * vnoise(52, 5, 2))
    zones = np.zeros((N, N), np.uint8)
    zones[sand > 0] = 1; zones[pd < 0] = 2; zones[rock > 0] = 3; zones[(fresh < 0.7) & (fresh >= 0)] = 5; zones[water] = 4
    return dict(H=H, d=d, pl=pl, fresh=fresh, upf=np.where(inup, upf, 9), pd=pd, sand=sand, rock=rock, slope=slope, zones=zones, enc=enc, tone=tone, water=water, lvl=lvl)


def sample(F, x, z):
    u = (np.asarray(x) + SIZE / 2) / STEP; v = (np.asarray(z) + SIZE / 2) / STEP
    return ndi.map_coordinates(F, [np.atleast_1d(v), np.atleast_1d(u)], order=1, mode="nearest")


def save_textures(g):
    up = lambda F: ndi.zoom(F, (640 / N, 640 / N), order=1)
    tex = np.stack([up(g["enc"](g["sand"])), up(g["enc"](-g["pd"])), up(g["enc"](g["rock"])), up(g["tone"])], -1)
    Image.fromarray((np.clip(tex, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(ROOT, "assets/textures/ile_sols.png"))
    # eau de mer : R = profondeur (0..3 m), G = distance a la cote (0..8 m)
    depth = np.clip(-g["H"], 0, 3) / 3
    inside = g["H"] < 0
    dist = ndi.distance_transform_edt(inside) * STEP
    w = np.stack([up(depth), up(np.clip(dist, 0, 8) / 8), up(np.clip(dist, 0, 30) / 30)], -1)
    Image.fromarray((np.clip(w, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(ROOT, "assets/textures/ile_eau.png"))


def ground_mesh(g):
    import fast_simplification
    H, d = g["H"], g["d"]
    keep = d > -15
    idx = np.arange(N * N).reshape(N, N)
    a, b, c, e = idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]
    k = keep[:-1, :-1] & keep[:-1, 1:] & keep[1:, 1:] & keep[1:, :-1]
    F = np.concatenate([np.stack([a[k], e[k], c[k]], 1), np.stack([a[k], c[k], b[k]], 1)])
    V = np.stack([X.ravel(), H.ravel(), Z.ravel()], 1).astype(F32)
    used = np.unique(F); remap = np.full(N * N, -1); remap[used] = np.arange(len(used))
    V, F = V[used], remap[F]
    v, f = fast_simplification.simplify(V, F.astype(np.int32), target_count=25000, agg=3.0)
    v = np.asarray(v, F32); f = np.asarray(f)
    v[:, 1] = sample(H, v[:, 0], v[:, 2])
    gy, gx = np.gradient(ndi.gaussian_filter(H, 0.8), STEP)
    n = np.stack([-sample(gx, v[:, 0], v[:, 2]), np.ones(len(v)), -sample(gy, v[:, 0], v[:, 2])], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    # occlusion large : creux plus sombres
    big = ndi.gaussian_filter(H, 5); occ = np.clip(1 - np.clip(sample(big, v[:, 0], v[:, 2]) - v[:, 1], 0, 1.2) * 0.42, 0.45, 1)
    uv = np.stack([v[:, 0] / SIZE + 0.5, v[:, 2] / SIZE + 0.5], 1)
    fc = v[f].mean(1); cell = np.floor((fc[:, [0, 2]] + SIZE / 2) / 32).astype(int); out = {}
    for key in np.unique(cell, axis=0):
        m = (cell == key).all(1); ff = f[m]; u, inv = np.unique(ff, return_inverse=True)
        col = np.ones((len(u), 4), F32); col[:, 3] = occ[u]
        out["dalle_%d_%d" % tuple(key)] = Mesh(v[u], inv.reshape(-1, 3), n[u], uv[u], col, "sol")
    st = save_static(os.path.join(ROOT, "assets/models/ile_sol.glb"), out)
    print("sol :", sum(st.values()), "triangles,", len(st), "dalles")


def water_mesh(g):
    """Riviere : ruban qui suit le courant (UV.y = distance), bassin, source et cascade."""
    H = g["H"]; ms = {}

    def ribbon(P, half, lev, nu=7, y_off=0.0, fade=None):
        P = np.asarray(P, float); t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); nn = np.stack([-t[:, 1], t[:, 0]], 1)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        half = np.broadcast_to(half, len(P)); lev = np.broadcast_to(lev, len(P)); v, uv, c = [], [], []
        for i in range(len(P)):
            for s in np.linspace(-1, 1, nu):
                q = P[i] + nn[i] * s * half[i]; v.append((q[0], lev[i] + y_off, q[1])); uv.append((s * half[i], L[i]))
                k_ = 1.0 if fade is None else float(np.clip((L[i] - fade[0]) / (fade[1] - fade[0]), 0, 1)); c.append((k_, 1, 1, 1 - abs(s) ** 3))
        m = Mesh(v, grid_faces(len(P), nu), np.tile([0, 1, 0], (len(v), 1)), uv, c, "eau_douce")
        a, b, cc = (m.v[m.f[:, i]] for i in range(3))
        if np.cross(b - a, cc - a)[:, 1].mean() < 0: m.f = m.f[:, ::-1]
        return m
    t = np.linspace(0, 1, len(RIVER)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(RIVER, axis=0), axis=1))]; t = L / L[-1]
    lev = np.interp(t, [0, 0.08, 0.60, 0.74, 1.0], [0.78, 0.78, 0.62, 0.02, 0.0])
    keep = t < 0.80
    ms["riviere"] = ribbon(RIVER[keep][::2], np.interp(t[keep][::2], [0, 0.1, 0.55, 0.8, 1], [2.4, 2.2, 2.3, 3.0, 4.6]), lev[keep][::2], 7, 0.004, (1.6, 6.4))

    def pool(cx, cz, rx, rz, y):
        v, uv, c = [(cx, y, cz)], [(0, 0)], [(1, 1, 1, 1)]
        for k, r in enumerate((0.35, 0.65, 0.85, 1.0)):
            for a in np.linspace(0, 2 * np.pi, 36, endpoint=False):
                v.append((cx + np.cos(a) * rx * r, y, cz + np.sin(a) * rz * r)); uv.append((np.cos(a) * rx * r, np.sin(a) * rz * r)); c.append((1.0 if r < 0.9 else 0.0, 1, 1, 1 - r ** 3))
        f = [[0, 1 + (i + 1) % 36, 1 + i] for i in range(36)]
        for k in range(3):
            for i in range(36):
                a, b = 1 + k * 36 + i, 1 + k * 36 + (i + 1) % 36; f += [[a, b, b + 36], [a, b + 36, a + 36]]
        m = Mesh(v, f, np.tile([0, 1, 0], (len(v), 1)), uv, c, "eau_calme")
        a, b, cc = (m.v[m.f[:, i]] for i in range(3)); nrm = np.cross(b - a, cc - a)[:, 1]
        m.f[nrm < 0] = m.f[nrm < 0][:, ::-1]
        return m
    ms["bassin"] = pool(POND[0], POND[1], 7.0, 6.4, 0.785)
    ms["source"] = pool(SPRING[0], SPRING[1], 4.2, 4.2, 4.885)
    ms["ruisseau_haut"] = ribbon(UPPER[4:], 1.75, 4.88, 5)
    # cascade : le ruban franchit le bord du plateau
    e = UPPER[-1]; dirv = UPPER[-1] - UPPER[-3]; dirv /= np.linalg.norm(dirv); side = np.array([-dirv[1], dirv[0]])
    prof = [(0.0, 4.88), (0.5, 4.86), (0.95, 4.70), (1.25, 4.30), (1.42, 3.4), (1.55, 2.4), (1.66, 1.5), (1.78, 0.80), (1.86, 0.60)]
    v, uv, c = [], [], []; run = 0.0
    for i, (f_, y) in enumerate(prof):
        if i: run += np.hypot(f_ - prof[i - 1][0], y - prof[i - 1][1])
        for s in np.linspace(-1, 1, 9):
            w = 1.30 + 0.18 * run / 4; q = e + dirv * (f_ - 0.35 + 0.10 * (1 - s * s)) + side * s * w
            v.append((q[0], y, q[1])); uv.append((s * w, run)); c.append((1, 1, 1, 1 - abs(s) ** 4))
    m = Mesh(v, grid_faces(len(prof), 9), None, uv, c, "cascade")
    if m.n[4 * 9 + 4] @ np.array([dirv[0], 0.3, dirv[1]]) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    ms["cascade"] = m
    st = save_static(os.path.join(ROOT, "assets/models/ile_eau.glb"), ms); print("eau :", st)
    foot = e + dirv * 1.5
    return [float(foot[0]), 0.8, float(foot[1])], [float(dirv[0]), float(dirv[1])]


def scatter(g, waterfall):
    """Place chaque element de facon naturelle, sans chevauchement."""
    placed = []

    def free(x, z, r):
        return all((x - a) ** 2 + (z - b) ** 2 > (r + c) ** 2 for a, b, c in placed)

    def val(k, x, z): return float(sample(g[k], x, z)[0])

    def ok_ground(x, z, path=1.2, water=1.6, slope=0.45):
        return val("slope", x, z) < slope and val("pd", x, z) > path and val("fresh", x, z) > water and val("upf", x, z) > water * 0.7
    for x, z, r in ((HOUSE["x"], HOUSE["z"], 5.6), (CAMP["x"], CAMP["z"], 5.2), (LOOKOUT["x"], LOOKOUT["z"], 3.4), (DOCK["x"], DOCK["z"], 3.0), (BRIDGE["x"], BRIDGE["z"], 4.0)):
        placed.append((x, z, r))
    trees = []

    def tree(kind, x, z, s=1.0, r=1.55):
        placed.append((x, z, r)); trees.append(dict(t=kind, x=round(x, 2), z=round(z, 2), r=round(float(rng.uniform(0, 360)), 0), s=round(float(s), 2)))
    # arbres poses a la main autour des lieux importants
    for k, x, z, s in (("pommier", -20.5, -8.2, 1.05), ("cerisier", -6.0, -9.6, 1.12), ("cerisier", -20.6, 5.4, 1.0), ("pommier", -4.2, 7.2, 1.0), ("cerisier", 14.6, -4.6, 1.08), ("pommier", 25.8, 7.0, 1.0), ("cerisier", 11.8, -12.2, 1.10), ("pommier", 14.4, 8.2, 0.96)):
        tree(k, x, z, s, 1.8)

    def zone(kinds, n, cx, cz, rx, rz, gap, cond=lambda x, z: True, smin_=0.86, smax_=1.14, tries=900, **kw):
        c = 0
        for _ in range(tries):
            if c >= n: break
            a = rng.uniform(0, 2 * np.pi); q = np.sqrt(rng.uniform()); x, z = cx + np.cos(a) * rx * q, cz + np.sin(a) * rz * q
            if not cond(x, z) or not ok_ground(x, z, **kw) or not free(x, z, gap): continue
            tree(kinds[int(rng.integers(len(kinds)))], x, z, rng.uniform(smin_, smax_), gap); c += 1
    low = lambda x, z: 0.95 < val("H", x, z) < 2.0 and val("sand", x, z) < -1.0
    high = lambda x, z: val("H", x, z) > 4.6 and val("d", x, z) > 4
    zone(["pommier"], 7, -28, 9, 9, 8, 2.1, low)                      # verger
    zone(["cerisier"], 7, -21, 17, 10, 6, 2.0, low)                   # allee rose
    zone(["pommier", "sapin", "sapin", "cerisier"], 18, 22, 20, 14, 11, 1.7, low)   # petit bois
    zone(["sapin"], 17, -2, -30, 26, 11, 1.65, high)                  # sapins du plateau
    zone(["pommier", "cerisier"], 6, 25, -9, 8, 7, 2.2, low)
    beach = lambda x, z: 0.45 < val("H", x, z) < 1.05 and val("sand", x, z) > 0.8 and z > -14
    zone(["palmier"], 11, 0, 4, 46, 44, 3.4, beach, 0.9, 1.15, 4000)
    # rochers
    rocks = []
    for _ in range(3000):
        if len(rocks) >= 34: break
        x, z = rng.uniform(-46, 46, 2)
        hh = val("H", x, z); dd = val("d", x, z)
        edge = -0.6 < hh < 0.25 and -4 < dd < 1.0; meadow = 1.0 < hh < 2 and rng.uniform() < 0.05; cliff = 1.7 < val("pl", x, z) < 3.0 and hh < 3 and dd > 5 and val("pd", x, z) > 1.5
        if not (edge or meadow or cliff) or not free(x, z, 0.8) or val("fresh", x, z) < 1.2 or val("pd", x, z) < 1.4: continue
        s = rng.uniform(0.6, 1.5) if (edge or cliff) else rng.uniform(0.5, 0.9)
        rocks.append(dict(t="rocher%d" % rng.integers(1, 4), x=round(float(x), 2), z=round(float(z), 2), r=round(float(rng.uniform(0, 360))), s=round(float(s), 2))); placed.append((x, z, 0.75 * s))
    # rochers qui encadrent la cascade
    for dx, dz, s, k in ((-2.1, 0.3, 1.45, 1), (2.2, 0.2, 1.5, 2), (-2.7, 1.8, 1.0, 3), (2.9, 1.7, 0.95, 1)):
        rocks.append(dict(t="rocher%d" % k, x=round(waterfall[0] + dx, 2), z=round(waterfall[2] - 1.0 + dz, 2), r=int(rng.integers(360)), s=s))
    # buissons
    bushes = []
    for _ in range(3000):
        if len(bushes) >= 26: break
        x, z = rng.uniform(-40, 40, 2)
        if not (low(x, z) or high(x, z)) or not ok_ground(x, z, 0.9, 1.0) or not free(x, z, 0.95): continue
        bushes.append(dict(t=["buisson", "buisson_fleuri", "buisson_baies"][int(rng.integers(3))], x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(rng.uniform(0.85, 1.2)), 2))); placed.append((x, z, 0.9))
    # fleurs a cueillir : massifs
    flowers = []
    kinds = ["tulipe", "cosmos", "jacinthe", "marguerite"]
    beds = [(-16.6, 1.6, 1.5, "tulipe"), (-8.6, -2.4, 1.6, "cosmos"), (-17.8, -1.6, 1.2, "marguerite"), (1.6, 4.2, 1.8, "marguerite"), (12.6, 4.2, 1.6, "jacinthe"), (22.8, -1.2, 1.7, "cosmos"), (-1.6, -7.4, 1.9, "jacinthe"), (-25.0, 14.0, 2.4, "cosmos"), (-16.0, 21.0, 2.2, "tulipe"), (10.2, 13.2, 2.4, "marguerite"), (-6.0, 15.5, 2.0, "tulipe"), (-10.0, -29.0, 2.2, "jacinthe"), (8.0, -28.0, 2.2, "marguerite"), (-30.0, -2.0, 2.0, "marguerite"), (28.0, -4.0, 2.0, "tulipe")]
    for bx, bz, r, k in beds:
        c = 0
        for _ in range(160):
            if c >= int(4 + r * 3): break
            a = rng.uniform(0, 2 * np.pi); q = np.sqrt(rng.uniform()) * r; x, z = bx + np.cos(a) * q, bz + np.sin(a) * q
            if not ok_ground(x, z, 0.35, 0.7, 0.5) or val("sand", x, z) > -0.4 or any((x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.42 ** 2 for f in flowers) or not free(x, z, 0.1): continue
            kk = k if rng.uniform() < 0.86 else kinds[int(rng.integers(4))]
            flowers.append(dict(t=kk, c=int(rng.integers(4)), x=round(float(x), 2), z=round(float(z), 2))); c += 1
    for f in flowers:                                                                        # massif du camp : devant la tente, pas dessous
        if (f["x"] - 22.8) ** 2 + (f["z"] + 1.2) ** 2 < 1.75 ** 2: f["z"] = round(f["z"] - 2.7, 2)
    # champignons dans le petit bois et sur le plateau
    mush = []
    for _ in range(3000):
        if len(mush) >= 10: break
        t = trees[int(rng.integers(len(trees)))]
        if t["t"] != "sapin": continue
        a = rng.uniform(0, 2 * np.pi); x, z = t["x"] + np.cos(a) * 1.0, t["z"] + np.sin(a) * 1.0
        if not ok_ground(x, z, 0.5, 0.8) or any((x - m["x"]) ** 2 + (z - m["z"]) ** 2 < 9 for m in mush): continue
        mush.append(dict(x=round(float(x), 2), z=round(float(z), 2)))
    # points d'apparition sur la plage (coquillages, etoiles de mer, bois flotte)
    shore = []
    for _ in range(9000):
        if len(shore) >= 46: break
        x, z = rng.uniform(-48, 48, 2)
        if not (0.05 < val("H", x, z) < 0.55 and val("sand", x, z) > 1.2 and val("slope", x, z) < 0.35) or val("fresh", x, z) < 0.8 or not free(x, z, 0.45): continue
        if any((x - s[0]) ** 2 + (z - s[1]) ** 2 < 9 for s in shore): continue
        shore.append([round(float(x), 2), round(float(z), 2)])
    # branches et cailloux dans l'herbe
    drops = []
    for _ in range(9000):
        if len(drops) >= 30: break
        x, z = rng.uniform(-40, 40, 2)
        if not (low(x, z) or high(x, z)) or not ok_ground(x, z, 0.4, 0.9) or not free(x, z, 0.35): continue
        if any((x - s[0]) ** 2 + (z - s[1]) ** 2 < 16 for s in drops): continue
        drops.append([round(float(x), 2), round(float(z), 2)])
    return trees, rocks, bushes, flowers, mush, shore, drops


def main():
    g = build()
    for p in ("data", "assets/models", "assets/textures"): os.makedirs(os.path.join(ROOT, p), exist_ok=True)
    g["H"].astype("<f4").tofile(os.path.join(ROOT, "data/ile_relief.bin")); g["zones"].tofile(os.path.join(ROOT, "data/ile_zones.bin"))
    save_textures(g); ground_mesh(g); foot, fdir = water_mesh(g)
    trees, rocks, bushes, flowers, mush, shore, drops = scatter(g, foot)
    data = dict(version=1, taille=SIZE, pas=STEP, n=N, maison=HOUSE, camp=CAMP, ponton=DOCK, pont=BRIDGE, belvedere=LOOKOUT, cascade=dict(pied=foot, dir=fdir), bassin=list(POND), depart=[-9.6, 4.2],
                arbres=trees, rochers=rocks, buissons=bushes, fleurs=flowers, champignons=mush, rivage=shore, trouvailles=drops, chemins=[[[round(float(a), 2), round(float(b), 2)] for a, b in p[::3]] for p in PATHS])
    json.dump(data, open(os.path.join(ROOT, "data/ile.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    from collections import Counter
    print("arbres", Counter(t["t"] for t in trees), "| rochers", len(rocks), "| buissons", len(bushes), "| fleurs", len(flowers), "| champignons", len(mush), "| rivage", len(shore), "| trouvailles", len(drops))
    # apercu vu du ciel
    H = g["H"]; img = np.zeros((N, N, 3)); z = g["zones"]
    pal = {0: (0.52, 0.76, 0.42), 1: (0.96, 0.87, 0.66), 2: (0.80, 0.66, 0.48), 3: (0.62, 0.58, 0.60), 4: (0.36, 0.70, 0.86), 5: (0.88, 0.82, 0.70)}
    for k, c in pal.items(): img[z == k] = c
    sh = np.clip(1 + (np.gradient(H, axis=1) + np.gradient(H, axis=0)) * 0.55, 0.45, 1.35); img = np.clip(img * sh[..., None] * (0.9 + 0.03 * H[..., None].clip(-3, 6)), 0, 1)
    im = Image.fromarray((img * 255).astype(np.uint8)).resize((960, 960), Image.BILINEAR)
    from PIL import ImageDraw
    dr = ImageDraw.Draw(im); q = lambda x, z_: ((x / SIZE + 0.5) * 960, (z_ / SIZE + 0.5) * 960)
    col = {"pommier": "#2f8a3d", "cerisier": "#f08bb0", "sapin": "#1d5e50", "palmier": "#7bbf3a"}
    for t in trees: x, y = q(t["x"], t["z"]); dr.ellipse([x - 7, y - 7, x + 7, y + 7], fill=col[t["t"]])
    for t in rocks: x, y = q(t["x"], t["z"]); dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill="#777788")
    for t in bushes: x, y = q(t["x"], t["z"]); dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill="#59a14f")
    for t in flowers: x, y = q(t["x"], t["z"]); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#ff5fa2")
    for t in shore: x, y = q(*t); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#ffffff")
    for t in drops: x, y = q(*t); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#6b4a2f")
    for l, c in ((HOUSE, "#c0392b"), (CAMP, "#e67e22"), (DOCK, "#8e5b2f"), (LOOKOUT, "#8e44ad"), (BRIDGE, "#8e5b2f")):
        x, y = q(l["x"], l["z"]); dr.rectangle([x - 9, y - 9, x + 9, y + 9], outline=c, width=4)
    im.save("/tmp/ile.png")


if __name__ == "__main__":
    main()
