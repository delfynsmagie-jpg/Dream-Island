"""Les trois geants des eaux sombres : requin-baleine, poisson-lune geant, regalec geant.

python3 tools/art/geants.py        assets/models/geants.glb, en vraie taille, tels qu'on les voit du bateau : vus de dessus, tete vers +X
faune.py reprend les memes, en petit et debout, pour le sac, le musee et la photo de la prise (fonction « fiche »).
Alpha des sommets : ombre cuite. UV2.y = 1 : ce qui brille la nuit.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meubles import *  # noqa: E402,F403
from meubles import Sp, Tu, La, R_  # noqa: E402

H = hexc
PI = np.pi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")
lisse = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def tourne(m):
    """Normales vers l'exterieur."""
    m.smooth_normals_by_position(); return z2(m)


def pastille(p, n, r, c, glow=1.0, e=0.012):
    """Une tache claire posee sur la peau, juste au-dessus."""
    n = n / np.linalg.norm(n); u = np.cross(n, [0, 1, 0] if abs(n[1]) < 0.9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(n, u); k = 8
    V = [p + n * (e + r * 0.10)] + [p + n * e + (u * np.cos(a) + w * np.sin(a)) * r for a in np.arange(k) * 2 * PI / k]; F = [(0, 1 + i, 1 + (i + 1) % k) for i in range(k)]
    m = Mesh(np.array(V), np.array(F), np.tile(n, (k + 1, 1)), mat="objet")
    if np.dot(np.cross(m.v[1] - m.v[0], m.v[2] - m.v[0]), n) < 0: m.f = m.f[:, ::-1]
    m.c[:, :3] = H(c) if isinstance(c, str) else c; m = z2(m); m.uv2[:, 1] = glow; return m


def nageoire(lead, trail, up, ep, c1, c2, n=11, k=6):
    """Une nageoire entre deux bords (attache, … pointe), epaisse au milieu, fine au bout."""
    lead, trail = np.asarray(lead, float), np.asarray(trail, float); s = np.linspace(0, 1, n); res = lambda P: np.stack([np.interp(s, np.linspace(0, 1, len(P)), P[:, j]) for j in range(3)], 1); A, B_ = res(lead), res(trail); up = np.asarray(up, float); ms = []
    for a in (A, B_):                                                                            # des bords arrondis, pas des lignes brisees
        for _ in range(2): a[1:-1] = a[1:-1] * 0.5 + (a[:-2] + a[2:]) * 0.25
    for side in (1, -1):
        V, C = [], []
        for i in range(n):
            for q in np.linspace(0, 1, k): V.append(A[i] * (1 - q) + B_[i] * q + up * side * ep * np.sin(PI * min(q * 1.25, 1.0)) ** 0.8 * (1 - 0.85 * s[i])); f = np.clip(0.75 * s[i] + 0.35 * q, 0, 1); C.append(H(c1) * (1 - f) + H(c2) * f)
        m = Mesh(np.array(V), grid_faces(n, k), mat="objet"); m.recompute_normals()
        if np.mean(m.n @ (up * side)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C); ms.append(z2(m))
    return ms


def oeil(p, n, r, iris="#23263A"):
    n = np.asarray(n, float) / np.linalg.norm(n); p = np.asarray(p, float); u = np.array([0.6, 0.35, 0.2]); return [Sp(r, r, r, *(p - n * r * 0.35), 0, H(iris), 16, 11), Sp(r * 0.30, r * 0.30, r * 0.30, *(p + n * r * 0.42 + u * r * 0.42), 0, H("#FFFFFF"), 9, 7, glow=1.0), Sp(r * 0.14, r * 0.14, r * 0.14, *(p + n * r * 0.50 - u * r * 0.38), 0, H("#FFFFFF"), 7, 5, glow=1.0)]


def requin_baleine():
    """Neuf metres, une tete plate et large, cinq cretes claires et un ciel etoile sur le dos."""
    T_ = [0, .012, .045, .11, .20, .34, .50, .66, .80, .91, 1.0]; W = [.50, .86, 1.10, 1.22, 1.24, 1.16, .96, .66, .38, .19, .11]; Y1 = [.14, .26, .37, .47, .56, .66, .62, .47, .31, .20, .15]; Y0 = [.12, .24, .36, .46, .54, .60, .52, .38, .25, .17, .13]
    n, k = 58, 33; ts = np.linspace(0, 1, n) ** 1.25; f = lambda A: np.interp(ts, T_, A); w, h, b = f(W), f(Y1), f(Y0); x = 4.55 - 8.05 * ts
    for a in (w, h, b):
        for _ in range(3): a[1:-1] = a[1:-1] * 0.5 + (a[:-2] + a[2:]) * 0.25
    ang = np.linspace(0, 2 * PI, k); dos, dos2, cote, ventre = H("#2C5F92"), H("#234E7E"), H("#5C97C2"), H("#EEF6F8")
    def pt(i, a): c, s = np.cos(a), np.sin(a); return np.array([x[i], (h[i] if s > 0 else b[i]) * np.sign(s) * abs(s) ** 0.86, w[i] * np.sign(c) * abs(c) ** 0.80])
    V, C = [], []
    for i in range(n):
        for a in ang:
            s = np.sin(a); V.append(pt(i, a)); c = ventre * (1 - lisse(-0.30, 0.05, s)) + cote * lisse(-0.30, 0.05, s); q = lisse(0.10, 0.75, s); c = c * (1 - q) + (dos if (i // 2) % 2 else dos * 0.93 + dos2 * 0.07) * q; C.append(c)
    m = Mesh(np.array(V), grid_faces(n, k), mat="objet"); m.recompute_normals(); ctr = np.stack([np.repeat(x, k), np.zeros(n * k), np.zeros(n * k)], 1)
    if np.mean(np.sum(m.n * (m.v - ctr), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); ms = [tourne(m)]
    nez = Mesh(np.array([[x[0] + 0.05, 0.0, 0.0]] + [pt(0, a) for a in ang]), np.array([(0, 1 + j, 2 + j) for j in range(k - 1)]), mat="objet"); nez.recompute_normals()
    if nez.n[0][0] < 0: nez.f = nez.f[:, ::-1]; nez.n = -nez.n
    nez.c[:, :3] = cote; ms.append(z2(nez))
    # la bouche, large comme un sourire, et les ouies
    ms.append(Tu([(x[0] - 0.10 + 0.17 * np.cos(q * 1.35), -0.055, np.sin(q * 1.35) * 0.95) for q in np.linspace(-1, 1, 15)], 0.040, 0, H("#1D3A5C"), 6))
    for s in (1, -1):
        for j in range(5): i = int(np.argmin(abs(x - (2.75 - 0.17 * j)))); ms.append(Tu([pt(i, PI / 2 - s * (PI / 2 - a)) * 1.006 for a in np.linspace(0.05, 0.62, 6)], 0.017, 0, H("#1D3F66"), 5))
        ms += oeil(pt(int(np.argmin(abs(x - 4.12))), PI / 2 - s * (PI / 2 - 0.18)), (0.1, 0.35, s), 0.075)
    # cinq cretes claires, puis les taches : serrees sur la tete, en rangs sur le dos
    for a in (PI / 2, PI * 0.315, PI * 0.685, PI * 0.155, PI * 0.845):
        i1 = 50 if a == PI / 2 else 44; ms.append(Tu([pt(i, a) for i in range(9, i1, 3)], [0.030] * 6 + [0.012], 0, H("#7FB4D6"), 5, n=22))
    rng = np.random.default_rng(7); fin = np.linspace(0, 1, 400)
    for r_, xs in enumerate(np.arange(4.30, -3.0, -0.30)):
        i = int(np.argmin(abs(x - xs))); tete = xs > 2.6; nb = 13 if tete else 9
        for j in range(nb):
            a = PI * (0.055 + 0.89 * (j + (0.5 if r_ % 2 else 0.0)) / nb)
            if a > PI * 0.95 or rng.uniform() < 0.06: continue
            p = pt(i, a); g = np.array([0.0, np.sin(a) / max(h[i], 0.05), np.cos(a) / max(w[i], 0.05)]); r = rng.uniform(0.026, 0.040) if tete else rng.uniform(0.040, 0.078) * (0.55 + 0.45 * min(w[i], 1.0)); p = p + np.array([rng.uniform(-0.05, 0.05), 0, 0]); ms.append(pastille(p, g, r, "#F2FBFF"))
    # les nageoires, le dos, la queue
    b1, b2 = "#2C5F92", "#1F4672"
    for s in (1, -1):
        ms += nageoire([(1.95, -0.12, s * 1.02), (1.35, -0.20, s * 1.75), (0.50, -0.30, s * 2.45), (-0.15, -0.36, s * 2.75)], [(0.95, -0.14, s * 0.95), (0.50, -0.20, s * 1.45), (-0.02, -0.30, s * 2.15), (-0.18, -0.36, s * 2.74)], (0, 1, 0), 0.085, b1, b2)
        ms += nageoire([(-1.35, -0.22, s * 0.55), (-1.75, -0.28, s * 0.95), (-2.02, -0.30, s * 1.14)], [(-1.90, -0.20, s * 0.42), (-2.04, -0.27, s * 0.80), (-2.05, -0.30, s * 1.13)], (0, 1, 0), 0.040, b1, b2, 7, 5)
    ms += nageoire([(0.05, 0.50, 0), (-0.35, 0.98, 0), (-0.85, 1.36, 0), (-1.02, 1.42, 0)], [(-1.00, 0.44, 0), (-0.98, 0.78, 0), (-1.05, 1.18, 0), (-1.06, 1.41, 0)], (0, 0, 1), 0.060, b1, b2)
    ms += nageoire([(-1.95, 0.32, 0), (-2.25, 0.58, 0), (-2.46, 0.68, 0)], [(-2.45, 0.24, 0), (-2.46, 0.46, 0), (-2.48, 0.67, 0)], (0, 0, 1), 0.035, b1, b2, 7, 5)
    ms += nageoire([(-3.30, 0.10, 0), (-3.95, 0.72, 0), (-4.62, 1.42, 0), (-4.80, 1.55, 0)], [(-3.42, -0.02, 0), (-4.05, 0.28, 0), (-4.62, 0.98, 0), (-4.82, 1.54, 0)], (0, 0, 1), 0.055, b1, b2)
    ms += nageoire([(-3.30, -0.06, 0), (-3.72, -0.44, 0), (-4.05, -0.78, 0)], [(-3.45, 0.06, 0), (-3.92, -0.22, 0), (-4.07, -0.77, 0)], (0, 0, 1), 0.045, b1, b2, 8, 5)
    return ms


def lune_geante():
    """Quatre metres et demi. Il fait la sieste a plat, sur le cote, et salue le ciel avec ses deux grandes nageoires."""
    nr, na = 13, 65; an = np.linspace(0, 2 * PI, na); V, C = [], []; haut, bord, bas = H("#DDE5F2"), H("#8495BE"), H("#EEF2F8")
    ray = lambda a: 1.0 / np.sqrt((np.cos(a) / 2.05) ** 2 + (np.sin(a) / 1.62) ** 2) * (1 + 0.075 * np.exp(-(((a + PI) % (2 * PI) - PI) / 0.30) ** 2)) - 0.10 * lisse(PI * 0.74, PI * 0.90, abs((a + PI) % (2 * PI) - PI)) + (0.055 * np.cos(9 * a) * lisse(PI * 0.76, PI * 0.86, abs((a + PI) % (2 * PI) - PI)))
    dos = lambda r: 0.50 * (1 - r ** 2.4) ** 0.62; ms = []
    for s in (1, -1):
        V, C = [], []
        for i in range(nr):
            r = (i / (nr - 1)) ** 0.85
            for a in an: q = ray(a) * r; x_, z_ = q * np.cos(a), q * np.sin(a); V.append((x_, s * dos(r) + 0.0, z_)); f = lisse(0.55, 1.0, r + 0.05 * np.sin(5 * a)); C.append((haut if s > 0 else bas) * (1 - f) + bord * f)
        m = Mesh(np.array(V), grid_faces(nr, na), mat="objet"); m.recompute_normals()
        if np.mean(m.n[:, 1] * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C); ms.append(z2(m))
    y = lambda x_, z_: dos(min(np.hypot(x_, z_) / ray(np.arctan2(z_, x_)), 0.999))
    nn = lambda x_, z_: np.array([-(y(x_ + 0.02, z_) - y(x_ - 0.02, z_)) / 0.04, 1.0, -(y(x_, z_ + 0.02) - y(x_, z_ - 0.02)) / 0.04])
    pose = lambda x_, z_: np.array([x_, y(x_, z_), z_])
    # l'oeil, la joue, la petite bouche etonnee, l'ouie
    for q in (np.array([1, 1, 1]), np.array([1, -1, 1])): ms += oeil(pose(1.36, 0.20) * q, nn(1.36, 0.20) * q, 0.165) + [pastille(pose(1.06, -0.12) * q, nn(1.06, -0.12) * q, 0.20, "#F2A9B4", 0.0, 0.016)]
    ms += [La([(0.085, -0.05), (0.135, 0.0), (0.085, 0.05), (0.06, 0.0)], 0, 0, 0, 0, H("#6F7FA8"), 16).transform(T(2.20, 0.02, 0.0) @ Rz(-90)), Tu([pose(0.86, 0.42) + [0, 0.01, 0], pose(0.74, 0.18) + [0, 0.01, 0], pose(0.78, -0.10) + [0, 0.01, 0]], 0.022, 0, H("#7486B0"), 6, n=9)]
    ms += nageoire([pose(0.52, 0.10) + [0, 0.02, 0], pose(0.30, 0.42) + [0, 0.16, 0], pose(0.02, 0.44) + [0, 0.20, 0]], [pose(0.46, -0.16) + [0, 0.02, 0], pose(0.12, -0.10) + [0, 0.12, 0], pose(-0.04, 0.30) + [0, 0.19, 0]], (0, 1, 0), 0.035, "#9FB0D3", "#6E7FAE", 8, 6)
    for s in (1, -1): ms += nageoire([(-0.55, 0.0, s * 1.38), (-0.82, 0.03, s * 2.10), (-1.05, 0.06, s * 2.80), (-1.22, 0.08, s * 3.10)], [(-1.42, 0.0, s * 1.02), (-1.42, 0.03, s * 1.80), (-1.38, 0.06, s * 2.60), (-1.26, 0.08, s * 3.09)], (0, 1, 0), 0.100, "#8495BE", "#5F6FA0", 13, 7)
    rng = np.random.default_rng(12); mis = []
    for _ in range(500):
        a, r = rng.uniform(0, 2 * PI), rng.uniform(0.20, 0.90); q = ray(a) * r; x_, z_ = q * np.cos(a), q * np.sin(a)
        if x_ > 0.05 and abs(z_) < 0.72 or x_ > 1.0 or len(mis) > 30 or any(np.hypot(x_ - u, z_ - v) < 0.29 for u, v in mis): continue
        mis.append((x_, z_)); ms.append(pastille(pose(x_, z_), nn(x_, z_), rng.uniform(0.045, 0.125), "#FFFFFF", 1.0, 0.014))
    return ms


def regalec_geant():
    """Treize metres de ruban d'argent, couche sur le flanc : une crete rouge d'un bout a l'autre, et une couronne."""
    n, k = 120, 13; t = np.linspace(0, 1, n); x = 6.35 - 12.7 * t; w = np.interp(t, [0, .008, .03, .08, .5, .8, 1], [.10, .24, .40, .50, .47, .30, .035]); e = np.interp(t, [0, .01, .04, .5, 1], [.06, .15, .20, .16, .02]); cz = 0.28 * np.sin(t * 9.0) * np.interp(t, [0, .15, 1], [0.0, 1, 1])
    ang = np.linspace(0, 2 * PI, k); V, C = [], []; hi, lo, bl = H("#E6EEF7"), H("#7D93B4"), H("#B9CCE2")
    for i in range(n):
        for a in ang:
            s, c = np.sin(a), np.cos(a); V.append((x[i], e[i] * s, cz[i] + w[i] * c)); q = hi * (0.5 + 0.5 * max(s, 0)) + bl * (0.5 - 0.5 * max(s, 0)); C.append(lo if t[i] > 0.05 and np.sin(i * 0.92) > 0.74 and abs(c + 0.25 * np.sin(i * 0.4)) < 0.62 else q)
    m = Mesh(np.array(V), grid_faces(n, k), mat="objet"); m.recompute_normals(); ctr = np.stack([np.repeat(x, k), np.zeros(n * k), np.repeat(cz, k)], 1)
    if np.mean(np.sum(m.n * (m.v - ctr), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); ms = [tourne(m), Sp(0.13, 0.13, 0.20, 6.36, 0, 0, 0, H("#C9D6E6"), 14, 10)]
    # la crete, tout le long, qui brille un peu la nuit
    for s in (1, -1):
        V, C = [], []
        for i in range(2, n - 1): h = (0.34 * (1 + 0.22 * np.sin(i * 1.55)) if i % 2 else 0.25) * np.interp(t[i], [0, .04, .7, 1], [0.7, 1.15, 0.85, 0.2]); V += [(x[i], 0.0 + 0.006 * s, cz[i] + w[i] * 0.93), (x[i] - 0.05, 0.05 + 0.006 * s, cz[i] + w[i] + h)]; C += [H("#C93A50"), H("#FF7F86")]
        f = [q for i in range(len(V) // 2 - 1) for q in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))]; m = Mesh(np.array(V), np.array(f), mat="objet"); m.recompute_normals()
        if np.mean(m.n[:, 1] * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C); m = z2(m); m.uv2[:, 1] = np.tile([0.0, 0.55], len(V) // 2); ms.append(m)
    # la couronne et les deux longues rames
    for j in range(6):
        a = 0.35 + 0.17 * j; L = 1.75 - 0.10 * j; P = [np.array([6.12 - 0.11 * j, 0.06, 0.36 + 0.02 * j])]
        for q in np.linspace(0.2, 1, 6): P.append(P[0] + np.array([-np.sin(a) * L * q * 0.75 - 0.35 * q * q, 0.10 * np.sin(q * 3), np.cos(a) * L * q * 0.95]))
        ms += [Tu(P, [0.030, 0.012], 0, H("#D9455B"), 6, n=12), Sp(0.10, 0.03, 0.055, *P[-1], 0, H("#FF8A8F"), 10, 7, glow=0.8)]
    for s, L in ((1, 2.3), (-1, 2.0)): P = [np.array([5.55, -0.05, -0.38]) + np.array([-L * q, -0.05 * q, -0.55 * np.sin(q * 2.2) - 0.18 * s * q]) for q in np.linspace(0, 1, 7)]; ms += [Tu(P, [0.026, 0.014], 0, H("#D9455B"), 6, n=14), Sp(0.13, 0.03, 0.075, *P[-1], 0, H("#FF8A8F"), 10, 7, glow=0.8)]
    ms += oeil((6.02, 0.165, 0.06), (0, 1, 0), 0.105) + oeil((6.02, -0.165, 0.06), (0, -1, 0), 0.105)
    rng = np.random.default_rng(3)
    for i in range(9, n - 8, 3): ms.append(pastille(np.array([x[i], e[i] * 0.99, cz[i] + w[i] * rng.uniform(-0.45, 0.30)]), np.array([0, 1.0, 0]), rng.uniform(0.028, 0.055), "#DDF6FF", 1.0, 0.012))
    return ms


GEANTS = {"requin_baleine": requin_baleine, "lune_geante": lune_geante, "regalec_geant": regalec_geant}


def fiche(nom):
    """Le meme, en petit, debout sur le flanc comme les autres poissons (tete vers +X, dos vers +Y)."""
    ms = GEANTS[nom](); k, a = {"requin_baleine": (0.066, 0), "lune_geante": (0.082, 90), "regalec_geant": (0.050, -90)}[nom]; [m.transform(S(k) @ Rx(a)) for m in ms]
    for m in ms: m.mat = "objet"
    return ms


def main():
    parts = {}
    for k, fn in GEANTS.items():
        m = merge(fn(), "objet"); vertex_ao([m], 16, 0.7, 0.45); parts[k] = m; print(k, len(m.f), "triangles", np.round(m.v.min(0), 2), np.round(m.v.max(0), 2))
    print(save_static(os.path.join(OUT, "geants.glb"), parts))


if __name__ == "__main__":
    main()
