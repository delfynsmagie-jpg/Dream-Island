"""Les grands ouvrages de la 0.25, a construire sur l'ile : la cabane dans les arbres, le skatepark, la piscine et son toboggan, le restaurant, la
montgolfiere, l'ecurie et la reserve. Et ce qui bouge autour : le ballon, le parachute, les anneaux du ciel, la bouee, la mangeoire.

Usage : python tools/art/domaines.py [bati|pieces] [noms]
  bati   -> assets/models/bat_<nom>.glb, leur fiche dans data/batiments_points.json et leur geometrie de jeu dans data/domaines.json
  pieces -> assets/models/domaines.glb
"""
import json, math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maisons_voisins as v  # noqa: E402
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, WOOD, WOOD_L, WOOD_D, CREAM, GOLD, PI, leaf, blossom  # noqa: E402,F401
from meubles import cushion  # noqa: E402,F401

WHITE = np.ones(3); FER = H("#5A5678"); ACIER = H("#C9CBDA"); MIEL = H("#FFC94D"); BETON = H("#D9D5E3"); CORDE = H("#D9BC8C")
JEU = {}                             # ce que le programme doit savoir : pentes, bassin, toboggan, box…


def disque(r0, r1, y, x=0, z=0, zone=0, c=None, seg=36, ep=0.03): return La([(r0, 0), (r1, 0), (r1, ep), (r0, ep), (r0, 0)] if r0 > 0 else [(0, 0), (r1, 0), (r1, ep), (0, ep)], x, y, z, zone, c, seg)


def plaque(hx, hz, y1, y0=-0.75, zone=0, c=None, evase=0.30, r=0.6, seg=9):
    """Une dalle a coins ronds, qui descend en s'evasant : elle reste posee meme si le terrain n'est pas tout a fait plat."""
    def tour(k, y):
        P = []
        for sx, sz, a0 in ((1, 1, 0), (-1, 1, PI / 2), (-1, -1, PI), (1, -1, 1.5 * PI)):
            for i in range(seg): a = a0 + (PI / 2) * i / (seg - 1); P.append((sx * (hx - r) + (r + k) * math.cos(a), y, sz * (hz - r) + (r + k) * math.sin(a)))
        return P + [P[0]]
    rows = [tour(0.0 - r * 0.0, y1), tour(0.045, y1 - 0.05), tour(0.05, 0.0), tour(evase, y0)]; n = len(rows[0]); V = [p for q in rows for p in q]; m = Mesh(np.array(V, float), grid_faces(4, n)); m.recompute_normals(); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(zone, c)); top = Mesh(np.array([(0, y1, 0)] + rows[0], float), [[0, i + 1, i + 2] for i in range(n - 1)]); top.recompute_normals()
    if top.n[:, 1].mean() < 0: top.f = top.f[:, ::-1]; top.n = -top.n
    top.color(col(zone, c)); return [z2(m, zone), z2(top, zone)]


def dalles(x0, x1, z0, z1, y, a, c, pas=0.62, trou=None):
    """Un carrelage en damier, avec un trou s'il le faut : des carreaux plats, poses a 35 mm au-dessus de y."""
    V, C_ = [], []; nx, nz = max(1, round((x1 - x0) / pas)), max(1, round((z1 - z0) / pas)); dx, dz = (x1 - x0) / nx, (z1 - z0) / nz; j_ = 0.010; H1, H2 = H(a), H(c)
    for i in range(nx):
        for j in range(nz):
            x, z = x0 + i * dx, z0 + j * dz
            if trou and trou[0] < x + dx / 2 < trou[1] and trou[2] < z + dz / 2 < trou[3]: continue
            V += [(x + j_, y + 0.035, z + j_), (x + dx - j_, y + 0.035, z + j_), (x + dx - j_, y + 0.035, z + dz - j_), (x + j_, y + 0.035, z + dz - j_)]; C_ += [H1 if (i + j) % 2 else H2] * 4
    F = [f for k in range(0, len(V), 4) for f in ([k, k + 2, k + 1], [k, k + 3, k + 2])]; m = Mesh(np.array(V, float), F); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(WHITE); m.c[:, :3] = np.array(C_); return [z2(m, 0), B(x1 - x0, 0.03, z1 - z0, (x0 + x1) / 2, y - 0.004, (z0 + z1) / 2, 0, H2 * 0.88, r=0.0, seg=1)] if not trou else [z2(m, 0)]


def tronc(path, r0, r1, c="#8A5E3E", seg=12, n=18): return Tu(path, [r0, r1], 0, H(c), seg, n=n)


def boule(x, y, z, r, c, k=1): m = Sp(r, r * 0.82, r, x, y, z, 0, H(c), 12, 8); m.v += (np.sin(m.v * 7.3 + k)[:, [1, 2, 0]]) * r * 0.045; return m


def barriere(x0, z0, x1, z1, y, h=0.62, pas=0.85, c=WOOD, pied=-0.5):
    """Des poteaux et deux lisses."""
    L = math.hypot(x1 - x0, z1 - z0); n = max(1, round(L / pas)); ms = []
    for i in range(n + 1): k = i / n; x, z = x0 + (x1 - x0) * k, z0 + (z1 - z0) * k; ms += [Cy(0.055, 0.05, h - pied, x, y + pied, z, 0, c, 8), Sp(0.062, 0.045, 0.062, x, y + h, z, 0, WOOD_L, 8, 5)]
    for f in (0.36, 0.78): ms.append(Tu([(x0, y + h * f, z0), ((x0 + x1) / 2, y + h * f - 0.015, (z0 + z1) / 2), (x1, y + h * f, z1)], 0.034, 0, WOOD_L, 6, n=5))
    return ms


# ------------------------------------------------------------------------------------------------- la cabane dans les arbres
def cabane():
    """Un gros arbre, une echelle, un plancher rond, et une petite maison coiffee d'une cupule de gland."""
    ms = []; Y = 2.55; R = 1.95
    ms += [tronc([(0.0, -0.5, -0.15), (0.05, 0.7, -0.12), (-0.04, 1.7, -0.10), (0.02, Y + 0.05, -0.1)], 0.62, 0.40), tronc([(0.02, Y, -0.55), (-0.25, Y + 1.6, -0.95), (-0.10, Y + 3.0, -1.15)], 0.32, 0.12), tronc([(-0.1, Y - 0.5, -0.2), (-1.0, Y + 0.5, -0.9), (-1.7, Y + 1.5, -1.2)], 0.22, 0.07), tronc([(0.1, Y - 0.6, -0.2), (1.1, Y + 0.4, -0.9), (1.75, Y + 1.5, -1.1)], 0.22, 0.07)]
    for a in (20, 95, 170, 245, 320): x, z = math.sin(math.radians(a)), math.cos(math.radians(a)); ms.append(tronc([(x * 0.38, 0.30, z * 0.38 - 0.12), (x * 0.78, 0.02, z * 0.78 - 0.12), (x * 1.12, -0.22, z * 1.12 - 0.12)], 0.17, 0.05, n=8, seg=8))
    # le plancher, ses rayons et ses etais
    for i in range(20): a = i * 2 * PI / 20; ms.append(B(0.60, 0.075, R * 0.94, 0, 0, 0, 0, WOOD_L if i % 2 else H("#D9AE78"), r=0.01, seg=1, M=T(math.sin(a) * R * 0.53, Y, math.cos(a) * R * 0.53) @ Ry(math.degrees(a))))
    ms += [disque(0, R * 0.98, Y - 0.03, zone=0, c=WOOD_L, ep=0.06), La([(R - 0.02, -0.03), (R + 0.05, -0.02), (R + 0.05, 0.09), (R - 0.02, 0.10)], 0, Y, 0, 0, WOOD, 40)] + [Tu([(math.sin(a) * 0.42, Y - 0.95, math.cos(a) * 0.42 - 0.1), (math.sin(a) * R * 0.86, Y - 0.02, math.cos(a) * R * 0.86)], 0.065, 0, WOOD, 7, n=2) for a in np.radians((45, 135, 225, 315))]
    # la rambarde, ouverte devant, en haut de l'echelle
    A = [a for a in range(-150, 151, 25) if abs(a) > 14] + [180]
    for a in A: r = math.radians(a); ms += [Cy(0.045, 0.040, 0.62, math.sin(r) * (R - 0.06), Y + 0.05, math.cos(r) * (R - 0.06), 0, WOOD, 7), Sp(0.052, 0.04, 0.052, math.sin(r) * (R - 0.06), Y + 0.69, math.cos(r) * (R - 0.06), 3, None, 7, 5)]
    for f in (0.32, 0.58):
        q = np.radians(np.linspace(24, 336, 34)); ms.append(Tu([(math.sin(a) * (R - 0.06), Y + 0.05 + f, math.cos(a) * (R - 0.06)) for a in q], 0.026, 0, CORDE, 5, n=60))
    # l'echelle
    for s in (-1, 1): ms.append(Tu([(s * 0.24, -0.25, R + 0.62), (s * 0.235, Y + 0.42, R - 0.02)], 0.045, 0, WOOD, 7, n=2))
    ms += [Tu([(-0.27, 0.12 + k * 0.29, R + 0.62 - (0.37 + k * 0.29) * 0.198), (0.27, 0.12 + k * 0.29, R + 0.62 - (0.37 + k * 0.29) * 0.198)], 0.034, 0, WOOD_L, 6, n=2) for k in range(9)]
    # la maisonnette
    rx, rz, h, y0, zc = 1.12, 0.98, 1.36, Y + 0.05, -0.42; w = []
    for i in range(22):
        a = (i + 0.5) * 2 * PI / 22; x, z = math.sin(a) * rx, math.cos(a) * rz
        if abs(x) < 0.34 and z > 0: continue
        w.append(B(0.325, h, 0.055, 0, 0, 0, 2, None, r=0.012, seg=1, M=T(x, 0, z) @ Ry(math.degrees(math.atan2(math.sin(a) / rx, math.cos(a) / rz)))))
    w += [La([(rx + 0.04, 0.0), (rx + 0.07, 0.03), (rx + 0.07, 0.12), (rx + 0.03, 0.14)], 0, 0, 0, 0, WOOD, 34, rz=rz / rx), Ex(arch_poly(0.62, 1.12), 0.05, 0, 0.02, rz + 0.01, 3, None, 0.01), Ex(arch_poly(0.72, 1.18), 0.03, 0, 0.01, rz - 0.02, 0, WOOD_D, 0.01), Sp(0.034, 0.034, 0.034, 0.21, 0.55, rz + 0.055, 0, GOLD, 8, 5), St(0.09, 0, 0.86, rz + 0.045, 0, GOLD, 0.02)]
    w += round_window(T(rx * 0.93, 0.78, rz * 0.42) @ Ry(64), 0.21, False, 1) + round_window(T(-rx * 0.93, 0.78, rz * 0.42) @ Ry(-64), 0.21, False, 2)
    # la cupule de gland : des ecailles en rangs, et sa queue
    cup = [dome(rx * 1.30, rz * 1.34, 0.72, 0.0, e=2.3, zone=1), dessous(rx, rz, 0.95, 1.31, 0.10, 0.0)]
    for k in range(6):
        t = 0.10 + k * 0.215; rr, yy = math.cos(t) ** (2 / 2.3), math.sin(t) ** (2 / 2.3); n = max(5, int(24 * rr))
        for i in range(n): a = (i + 0.5 * (k % 2)) * 2 * PI / n; s = Sp(0.155, 0.055, 0.105, 0, 0, 0, 1, None, 7, 4); s.c[:, :3] *= 0.86 + 0.12 * (k % 2); s.transform(T(math.sin(a) * rx * 1.30 * rr, 0.72 * yy + 0.015, math.cos(a) * rz * 1.34 * rr) @ Ry(math.degrees(a)) @ Rx(62 - 52 * yy)); cup.append(s)
    cup += [Tu([(0, 0.70, 0), (0.03, 0.88, 0.01), (0.13, 1.02, 0.02)], [0.075, 0.05], 0, H("#8A5E3E"), 8, n=7)]; w += incline(cup, T(0, h - 0.03, 0) @ Rz(-4)); ms += incline(w, T(0, y0, zc))
    # les feuillages, derriere et au-dessus, jamais devant la porte
    for i, (x, y, z, r) in enumerate(((-1.75, 4.15, -1.35, 0.92), (1.75, 4.20, -1.25, 0.95), (-0.95, 5.05, -1.55, 0.98), (0.75, 5.20, -1.55, 1.04), (-0.05, 5.85, -1.35, 0.92), (-2.15, 3.35, -0.75, 0.52), (2.15, 3.35, -0.7, 0.54), (0.0, 4.55, -2.05, 1.05))): ms.append(boule(x, y, z, r, ("#6DB56A", "#7FC476", "#5EA75F", "#8ED07E")[i % 4], i))
    # la balancoire, la lanterne, un nid et un panneau
    # (la balancoire est une piece a part, accrochee par le haut : elle se balance pour de vrai)
    bal = [Tu([(s * 0.17, 0, 0), (s * 0.17, 0.52 - Y + 0.05, 0)], 0.014, 0, CORDE, 5, n=2) for s in (-1, 1)] + [B(0.48, 0.05, 0.22, 0, 0.47 - Y + 0.05, 0, 3, None, r=0.02)]
    ms += lanterne(0.62, Y + 0.95, R - 0.05, 0.9) + [Tu([(0.62, Y + 0.62, R - 0.06), (0.62, Y + 1.14, R - 0.06), (0.62, Y + 1.12, R - 0.30)], 0.022, 0, WOOD, 6)]
    ms += [La([(0.0, 0.0), (0.16, 0.02), (0.20, 0.11), (0.15, 0.12), (0.10, 0.05), (0, 0.04)], 1.55, 4.06, -0.35, 0, H("#A97B4F"), 14)] + [Sp(0.05, 0.06, 0.05, 1.55 + d, 4.15, -0.35 + e, 0, H("#BFE3F2"), 7, 5) for d, e in ((-0.05, 0.03), (0.06, 0.0), (0.0, -0.06))]
    JEU["cabane"] = dict(echelle=[0.0, R + 0.78], haut=Y + 0.05, balancoire=[-1.32, 0.92, 0.47])
    return ms, dict(taille=[1.65, 1.65], sansmur=True, ronds=[[0, -0.1, 0.78], [-0.24, 2.42, 0.10], [0.24, 2.42, 0.10], [0, 2.30, 0.20]], porte=[0.0, 2.5], seuil=[0.0, 3.05], lum=[[0.62, Y + 0.95, 1.9], [0.0, Y + 0.7, 1.3]], actes=[[-1.32, 0.6, 1.35, 1.0, "balancelle", "Se balancer", "joie"]], mobiles=[["balancoire", -1.32, Y - 0.05, 0.92]], pieces=dict(balancoire=bal))


def round_window(M, r, bac, seed): return b.round_window(M, r, bac, seed)


def dessous(rx, rz, r0, r1, y0, y1, zone=1, k=0.80): return v.dessous(rx, rz, r0, r1, y0, y1, zone, k)


# ------------------------------------------------------------------------------------------------- le skatepark
SK = dict(hx=5.55, hz=3.55, y=0.07, r=1.50, x0=3.72, long=1.45, larg=2.55, box=[1.55, 0.62, 0.50, 1.02], rampe=[-1.55, 1.55, 2.28, 0.40])


def quart(s):
    """Un quart de tube : la courbe, ses cotes, la plateforme et son tuyau brillant."""
    R, X0, L, W, y = SK["r"], SK["x0"], SK["long"], SK["larg"], SK["y"]; t = np.linspace(0, L, 15); hh = R - np.sqrt(R * R - t * t); top = hh[-1]; P = [(X0 + a, y + c) for a, c in zip(t, hh)]; fin = SK["hx"] - 0.10; ms = []
    V, F = [], []
    for x, h in P: V += [(s * x, h, -W), (s * x, h, W)]
    m = Mesh(np.array(V, float), grid_faces(len(P), 2)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(3, None)); ms.append(z2(m, 3))
    for k in range(3):                                      # trois bandes claires en travers
        a, c = 0.34 + k * 0.36, 0.40 + k * 0.36; q = [p for p in np.linspace(a, c, 4)]; U = []
        for d in q: h = R - math.sqrt(R * R - d * d); U += [(s * (X0 + d - 0.004), y + h + 0.007, -W), (s * (X0 + d - 0.004), y + h + 0.007, W)]
        u = Mesh(np.array(U, float), grid_faces(4, 2)); u.recompute_normals()
        if u.n[:, 1].mean() < 0: u.f = u.f[:, ::-1]; u.n = -u.n
        u.color(CREAM); ms.append(z2(u, 0))
    poly = [(X0 - 0.02, y - 0.02)] + P + [(fin, y + top), (fin, y - 0.02)]
    for z in (-W, W): e = extrude([(s * a, c) for a, c in (poly if s > 0 else poly[::-1])], 0.05, color=v_wh2(), bevel=0.008); e.translate(0, 0, z + (0.025 if z > 0 else -0.025)); ms.append(z2(e, 1))
    ms += [B(fin - X0 - L, 0.05, 2 * W, s * (X0 + L + fin) / 2, y + top - 0.045, 0, 0, WOOD_L, r=0.01, seg=1), B(0.06, top, 2 * W, s * fin, y, 0, 1, None, r=0.01, seg=1), Tu([(s * (X0 + L), y + top + 0.012, -W), (s * (X0 + L), y + top + 0.012, W)], 0.035, 0, ACIER, 8, n=2)]
    for z in np.linspace(-W, W, 6): ms.append(Cy(0.032, 0.032, 0.46, s * (fin - 0.03), y + top, z, 0, FER, 7))
    ms += [Tu([(s * (fin - 0.03), y + top + h, -W), (s * (fin - 0.03), y + top + h, W)], 0.026, 0, FER, 6, n=2) for h in (0.24, 0.46)]
    SK["haut"] = round(float(top), 3); return ms


def v_wh2(): return np.ones(3)


def bosse():
    X1, X2, h, W = SK["box"]; y = SK["y"]; ms = []
    for s in (-1, 1): e = extrude([(s * X1, 0), (s * X2, h), (s * X2, 0)][::s], 2 * W, color=v_wh2(), bevel=0.012); e.translate(0, y, 0); ms.append(z2(e, 3))
    ms += [B(2 * X2, h, 2 * W, 0, y, 0, 1, None, r=0.012, seg=1), Ex([(math.sin(k * PI / 5) * (0.46 if k % 2 == 0 else 0.20), math.cos(k * PI / 5) * (0.46 if k % 2 == 0 else 0.20)) for k in range(10)][::-1], 0.012, 0, y + h + 0.006, 0, 0, MIEL, 0.002, M=Rx(-90))]
    return ms


def casque(x, y, z, k=1.0, zone=1):
    """Un casque de skate, grand comme un toit."""
    ms = [dome(1.0, 1.12, 0.86, 0.0, e=2.35, zone=zone), La([(0.96, 0.0), (1.05, -0.03), (1.07, 0.06), (0.99, 0.10)], 0, 0, 0, 3, seg=34, rz=1.12)] + [Sp(0.075, 0.05, 0.24, sx * 0.40, 0.80, sz * 0.05, 0, H("#4A4570"), 9, 6) for sx in (-1, 0, 1) for sz in (0,)] + [Sp(0.06, 0.045, 0.17, sx * 0.24, 0.72, 0.58, 0, H("#4A4570"), 8, 5) for sx in (-1, 1)] + [St(0.24, 0, 0.36, 1.10, 0, GOLD, 0.05, M=Rx(-16))]
    ms += [Tu([(s * 0.97, 0.02, 0.18), (s * 0.80, -0.62, 0.30), (0, -0.86, 0.34)], 0.032, 0, H("#4A4570"), 6) for s in (-1, 1)]; return incline(ms, T(x, y, z) @ T(0, 0, 0) @ scale(k))


def scale(k): M = np.eye(4); M[0, 0] = M[1, 1] = M[2, 2] = k; return M


def skatepark():
    HX, HZ, y = SK["hx"], SK["hz"], SK["y"]; ms = plaque(HX, HZ, y, zone=0, c=BETON, r=0.5) + quart(1) + quart(-1) + bosse()
    # des formes peintes au sol
    for x, z, r, c in ((-2.7, 1.9, 0.62, "#F7A5B8"), (2.75, -1.8, 0.70, "#8CC4F4"), (-2.55, -1.75, 0.46, "#6CC9AD"), (2.6, 1.5, 0.42, "#FFD35C")): ms.append(disque(0, r, y - 0.018, x, z, 0, H(c), 26, 0.024))
    ms += [Ex([(math.sin(k * PI / 5) * (0.42 if k % 2 == 0 else 0.18), math.cos(k * PI / 5) * (0.42 if k % 2 == 0 else 0.18)) for k in range(10)][::-1], 0.012, -2.7, y + 0.010, 1.9, 0, CREAM, 0.002, M=Rx(-90)), Ex([(math.sin(k * PI / 5) * (0.46 if k % 2 == 0 else 0.20), math.cos(k * PI / 5) * (0.46 if k % 2 == 0 else 0.20)) for k in range(10)][::-1], 0.012, 2.75, y + 0.010, -1.8, 0, CREAM, 0.002, M=Rx(-90))]
    # la barre a glisser
    a, c, z, h = SK["rampe"]; ms += [Tu([(a, y + h, z), (c, y + h, z)], 0.034, 0, MIEL, 8, n=2)] + [Tu([(x, y, z - 0.16), (x, y + h - 0.02, z), (x, y, z + 0.16)], 0.026, 0, FER, 6) for x in (a + 0.22, 0, c - 0.22)]
    # l'arche d'entree : deux poteaux, un bandeau, et le grand casque. Une piece a part : elle s'efface pendant la partie, pour qu'on voie toute la piste
    zf = HZ - 0.28; arche = []
    for s in (-1, 1): arche += [Cy(0.13, 0.11, 2.15, s * 1.05, y, zf, 2, None, 12), Cy(0.17, 0.17, 0.16, s * 1.05, y, zf, 3, None, 12), Sp(0.13, 0.13, 0.13, s * 1.05, y + 0.95, zf + 0.09, 0, GOLD, 9, 6)]
    arche += [B(2.62, 0.40, 0.15, 0, y + 2.02, zf, 2, None, r=0.07, seg=3)] + casque(0, y + 2.40, zf - 0.02, 0.86) + [Ex([(-0.30, 0.03), (0.30, 0.03), (0.38, 0.09), (0.36, 0.12), (0.28, 0.07), (-0.28, 0.07), (-0.36, 0.12), (-0.38, 0.09)], 0.04, 0, y + 2.16, zf + 0.10, 3, None, 0.006)] + [Cy(0.035, 0.035, 0.05, s * 0.20, 0, 0, 0, FER, 10, M=T(s * 0.20, y + 2.155, zf + 0.10) @ Rx(90) @ T(-s * 0.20, 0, 0)) for s in (-1, 1)]
    # un banc, une poubelle, un lampadaire : rien sur la piste
    ms += [B(1.5, 0.07, 0.34, 0, y + 0.36, -HZ + 0.32, 0, WOOD_L, r=0.02)] + [B(0.08, 0.36, 0.28, s * 0.58, y, -HZ + 0.32, 0, FER, r=0.02) for s in (-1, 1)] + [Cy(0.15, 0.18, 0.44, 1.15, y, -HZ + 0.34, 3, None, 12)]
    for s in (-1, 1): ms += [Cy(0.05, 0.04, 2.3, s * 2.55, y, -HZ + 0.26, 0, FER, 8), Tu([(s * 2.55, y + 2.28, -HZ + 0.26), (s * 2.55, y + 2.46, -HZ + 0.40), (s * 2.55, y + 2.40, -HZ + 0.62)], 0.03, 0, FER, 6), Sp(0.13, 0.08, 0.13, s * 2.55, y + 2.34, -HZ + 0.64, 0, H("#FFE6A8"), 10, 7, glow=1.0)]
    JEU["skatepark"] = dict(SK); W = SK["larg"] + 0.08; xm, lx = (SK["x0"] + 0.25 + HX) / 2, (HX - SK["x0"] - 0.25) / 2
    return ms, dict(taille=[HX, HZ], ouvert=True, planchers=[[0, 0, HX, HZ, y]], seuil=[0.0, HZ + 0.7], obstacles=[[HX - 0.13, 0, 0.05, W - 0.01], [0.13 - HX, 0, 0.05, W - 0.01], [0, 2.28, 1.45, 0.10], [0, -HZ + 0.32, 0.78, 0.20]], ronds=[[1.05, zf, 0.16], [-1.05, zf, 0.16], [1.15, -HZ + 0.34, 0.2], [2.55, -HZ + 0.26, 0.09], [-2.55, -HZ + 0.26, 0.09]],
                    lum=[[2.55, 2.3, -2.9], [-2.55, 2.3, -2.9]], actes=[[0.0, 0.7, 2.45, 1.5, "skate", "Prendre une planche", "skateboard"]], mobiles=[["arche", 0, 0, 0]], pieces=dict(arche=arche))


# ------------------------------------------------------------------------------------------------- la piscine
PI_ = dict(hx=4.95, hz=3.75, y=0.46, eau=0.37, fond=0.03, bassin=[-2.45, 3.75, -1.55, 2.65], tour=[-3.72, -2.35, 2.52])
TOBO = [(-3.12, 2.52, -2.35), (-2.35, 2.44, -2.44), (-1.25, 2.20, -2.62), (0.10, 1.92, -2.66), (1.35, 1.66, -2.38), (2.15, 1.40, -1.62), (2.20, 1.16, -0.68), (1.55, 0.95, 0.02), (0.60, 0.76, 0.34), (-0.35, 0.60, 0.42)]


def rail(P, n=64):
    """Une courbe souple qui passe par tous les points."""
    q = [np.array(P[0]) * 2 - np.array(P[1])] + [np.array(p, float) for p in P] + [np.array(P[-1]) * 2 - np.array(P[-2])]; out = []
    for k in range(n):
        u = k / (n - 1) * (len(P) - 1); i = min(int(u), len(P) - 2); t = u - i; a, c, d, e = q[i:i + 4]; out.append(0.5 * (2 * c + (d - a) * t + (2 * a - 5 * c + 4 * d - e) * t * t + (3 * c - a - 3 * d + e) * t ** 3))
    return np.array(out)


def gouttiere(P, r=0.36, zone=1, ep=0.045):
    """Le toboggan : une demi-coque ouverte vers le ciel, avec un rebord rond de chaque cote."""
    n = len(P); D = np.gradient(P, axis=0); D /= np.linalg.norm(D, axis=1)[:, None]; S = np.cross(np.tile([0, 1.0, 0], (n, 1)), D); S /= np.linalg.norm(S, axis=1)[:, None]; U = np.cross(D, S); ms = []; t = np.radians(np.linspace(-98, 98, 13))
    for rr, flip in ((r, False), (r + ep, True)):
        V = np.concatenate([[P[i] + S[i] * math.sin(a) * rr - U[i] * math.cos(a) * rr + U[i] * r for a in t] for i in range(n)]); m = Mesh(V, grid_faces(n, len(t))); m.recompute_normals(); up = np.mean(np.sum(m.n.reshape(n, len(t), 3)[:, 6] * U, 1))
        if (up < 0) != flip: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(col(zone, None)); m.c[:, :3] *= 0.86 if flip else 1.0; ms.append(z2(m, zone))
    for a in (t[0], t[-1]): ms.append(Tu([tuple(P[i] + S[i] * math.sin(a) * (r + ep / 2) - U[i] * math.cos(a) * (r + ep / 2) + U[i] * r) for i in range(n)], 0.042, 3, None, 7, n=n))
    return ms


def parasol(x, z, y, z1=1, z2_=2, h=1.95, r=1.05):
    ms = [Cy(0.20, 0.22, 0.10, x, y, z, 0, BETON, 14), Cy(0.03, 0.03, h, x, y, z, 0, WOOD_L, 8), Sp(0.05, 0.07, 0.05, x, y + h + 0.30, z, 0, GOLD, 8, 6)]
    for i in range(8):
        a0, a1 = i * PI / 4, (i + 1) * PI / 4; V = [(0, 0.30, 0)]; V += [(math.sin(a) * r * k, 0.30 - 0.36 * k ** 1.6 - (0.02 if j == 1 else 0) * k, math.cos(a) * r * k) for k in (0.5, 1.0) for j, a in enumerate((a0, (a0 + a1) / 2, a1))]
        m = Mesh(np.array(V, float), [[0, 1, 2], [0, 2, 3], [1, 4, 5], [1, 5, 2], [2, 5, 6], [2, 6, 3]]); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        z = z; zz = z1 if i % 2 else z2_; m.color(col(zz, None)); d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.c[:, :3] *= 0.78; m.translate(x, y + h, z); d.translate(x, y + h - 0.012, z); ms += [z2(m, zz), z2(d, zz)]
    return ms


def transat(x, z, y, ry, zone=1):
    ms = [B(0.05, 0.05, 1.30, s * 0.28, 0.20, 0.0, 0, WOOD_L, r=0.012) for s in (-1, 1)] + [B(0.05, 0.20, 0.05, sx * 0.28, 0, sz * 0.55, 0, WOOD, r=0.012) for sx in (-1, 1) for sz in (-1, 1)]
    ms += [B(0.56, 0.075, 0.86, 0, 0.24, 0.20, zone, None, r=0.035, seg=3), B(0.56, 0.075, 0.62, 0, 0, 0, zone, None, r=0.035, seg=3, M=T(0, 0.40, -0.42) @ Rx(-58)), B(0.38, 0.10, 0.17, 0, 0, 0, 3, None, r=0.05, seg=3, M=T(0, 0.60, -0.52) @ Rx(-58))]; return incline(ms, T(x, y, z) @ Ry(ry))


def bouee(x, y, z, c="#FF8D78", R=0.36, r=0.13, k=10):
    ms = []
    for i in range(k): q = np.linspace(i * 2 * PI / k, (i + 1) * 2 * PI / k, 4); ms.append(Tu([(x + math.sin(a) * R, y, z + math.cos(a) * R) for a in q], r, 0, H(c) if i % 2 else CREAM, 10, caps=False))
    return ms


def piscine():
    HX, HZ, y, ye, yf = (PI_[k] for k in ("hx", "hz", "y", "eau", "fond")); x0, x1, z0, z1 = PI_["bassin"]; ms = []
    # le tour du bassin : une plage de dalles, posee sur un muret
    for ax, bx, az, bz in ((-HX, x0, -HZ, HZ), (x1, HX, -HZ, HZ), (x0, x1, z1, HZ), (x0, x1, -HZ, z0)): ms += [B(bx - ax, y - 0.04, bz - az, (ax + bx) / 2, 0, (az + bz) / 2, 0, BETON, r=0.0, seg=1), B(bx - ax, 0.70, bz - az, (ax + bx) / 2, -0.70, (az + bz) / 2, 0, H("#C9C2D4"), r=0.0, seg=1)]
    ms += dalles(-HX, HX, -HZ, HZ, y - 0.035, "#FFF4DF", "#F3DDBD", 0.58, (x0 + 0.02, x1 - 0.02, z0 + 0.02, z1 - 0.02))
    # l'interieur : petits carreaux bleus, une etoile au fond, une margelle ronde
    ms += [B(x1 - x0, 0.03, z1 - z0, (x0 + x1) / 2, yf - 0.03, (z0 + z1) / 2, 0, H("#7FD3EE"), r=0.0, seg=1)] + dalles(x0, x1, z0, z1, yf - 0.028, "#8FDCF2", "#6FC8E8", 0.42)
    for ax, az, w, d in (((x0 + x1) / 2, z0, x1 - x0, 0.05), ((x0 + x1) / 2, z1, x1 - x0, 0.05), (x0, (z0 + z1) / 2, 0.05, z1 - z0), (x1, (z0 + z1) / 2, 0.05, z1 - z0)): ms += [B(w, y - yf, d, ax, yf, az, 0, H("#5DB9DE"), r=0.0, seg=1)]
    ms += [Ex([(math.sin(k * PI / 5) * (0.80 if k % 2 == 0 else 0.36), math.cos(k * PI / 5) * (0.80 if k % 2 == 0 else 0.36)) for k in range(10)][::-1], 0.01, 1.1, yf + 0.014, 1.35, 0, H("#FFE08A"), 0.002, M=Rx(-90))]
    ms += [Tu([(ax, y + 0.02, az), (bx, y + 0.02, bz)], 0.075, 2, None, 8, n=2) for ax, az, bx, bz in ((x0, z0, x1, z0), (x1, z0, x1, z1), (x1, z1, x0, z1), (x0, z1, x0, z0))] + [Sp(0.078, 0.078, 0.078, ax, y + 0.02, az, 2, None, 10, 7) for ax in (x0, x1) for az in (z0, z1)]
    # la tour, son echelle, son toit : un grand chapeau de paille
    tx, tz, ty = PI_["tour"]; e = 0.56
    for sx in (-1, 1):
        for sz in (-1, 1): ms.append(Cy(0.075, 0.065, ty + 1.42 - 0.0, tx + sx * e, y, tz + sz * e, 2, None, 9))
    ms += [B(2 * e + 0.22, 0.10, 2 * e + 0.22, tx, ty - 0.02 + 0.0, tz, 0, WOOD_L, r=0.03)] + [Tu([(tx - e, ty + h, tz - e), (tx - e, ty + h, tz + e)], 0.032, 3, None, 6, n=2) for h in (0.34, 0.62)] + [Tu([(tx - e, ty + h, tz + e), (tx + e, ty + h, tz + e)], 0.032, 3, None, 6, n=2) for h in (0.34, 0.62)]
    ms += [Tu([(tx + s * 0.22, y, tz - e - 0.42), (tx + s * 0.22, ty + 0.62, tz - e - 0.02)], 0.034, 0, ACIER, 7, n=2) for s in (-1, 1)] + [Tu([(tx - 0.24, y + 0.20 + k * 0.27, tz - e - 0.42 + (0.20 + k * 0.27) * 0.149), (tx + 0.24, y + 0.20 + k * 0.27, tz - e - 0.42 + (0.20 + k * 0.27) * 0.149)], 0.028, 0, ACIER, 6, n=2) for k in range(8)]
    PAILLE = H("#EFC777"); hat = [dome(0.78, 0.78, 0.58, 0.05, e=2.5, zone=0, c=PAILLE), ruban(0.79, 0.79, 0.06, 0.17, 3), bord(0.76, 0.76, 0.62, 0.04, 0.07, onde=0.05, k=4, tombe=0.10, zone=0, c=PAILLE), dessous(1, 1, 0.70, 1.34, 0.03, -0.09, 0)] + v.fleurette(0.42, 0.20, 0.66, "#F7A5B8", 0.17, 30); hat[3].color(PAILLE); hat[3].c[:, :3] *= 0.78
    ms += incline(hat, T(tx, ty + 1.86, tz) @ Rz(5)) + gouttiere(rail(TOBO))
    # les pieds du toboggan : dehors du bassin, ou bien fins dans l'eau
    R_T = rail(TOBO); [ms.append(Cy(0.05, 0.05, max(0.05, p[1] - y - 0.05), p[0], y if p[2] < z0 else yf, p[2], 2, None, 8)) for p in (R_T[16], R_T[27])]; p = R_T[40]; ms.append(Cy(0.045, 0.045, p[1] - yf - 0.03, p[0], yf, p[2], 2, None, 8))
    # le plongeoir
    px = x1 + 0.72; ms += [B(0.42, 0.52, 0.52, px, y, 0.95, 2, None, r=0.06, seg=2), B(1.75, 0.055, 0.40, px - 0.62, y + 0.55, 0.95, 3, None, r=0.025, seg=2)] + [Tu([(px + 0.12, y + 0.5, 0.95 + s * 0.24), (px + 0.12, y + 1.05, 0.95 + s * 0.24), (px - 0.45, y + 1.05, 0.95 + s * 0.24), (px - 0.45, y + 0.58, 0.95 + s * 0.24)], 0.022, 0, ACIER, 6) for s in (-1, 1)]
    # les marches, l'echelle du bassin, les transats, le parasol
    ms += [B(1.9, 0.24, 0.42, 0.2, 0, HZ + 0.19, 0, H("#FFF4DF"), r=0.03), B(1.9, 0.60, 0.42, 0.2, -0.60, HZ + 0.19, 0, H("#C9C2D4"), r=0.0, seg=1)] + [Tu([(-1.6 + s * 0.20, yf + 0.05, z1 - 0.10), (-1.6 + s * 0.20, y + 0.34, z1 - 0.06), (-1.6 + s * 0.20, y + 0.36, z1 + 0.26), (-1.6 + s * 0.20, y, z1 + 0.30)], 0.026, 0, ACIER, 7) for s in (-1, 1)] + [B(0.40, 0.035, 0.10, -1.6, 0.10 + k * 0.12, z1 - 0.09, 0, ACIER, r=0.01) for k in range(3)]
    ms += transat(-4.15, 1.55, y, 74) + transat(-4.15, 2.75, y, 74, 3) + parasol(-4.45, 0.62, y) + incline(bouee(0, 0, 0), T(-4.44, y + 0.14, -0.62)) + [Sp(0.24, 0.24, 0.24, 4.42, y + 0.24, 2.95, 3, None, 14, 10)]
    ms += lanterne(HX - 0.35, y + 1.32, -HZ + 0.62, 1.0) + [Cy(0.045, 0.04, 1.52, HX - 0.35, y, -HZ + 0.36, 0, WOOD, 8)] + lanterne(HX - 0.35, y + 1.32, HZ - 0.12, 1.0) + [Cy(0.045, 0.04, 1.52, HX - 0.35, y, HZ - 0.38, 0, WOOD, 8)]
    JEU["piscine"] = dict(PI_, toboggan=[[round(float(c), 3) for c in p] for p in rail(TOBO, 40)], echelle=[tx, tz - e - 0.75], plongeoir=[px + 0.05, 0.95, px - 1.46, y + 0.61])
    cx, cz, bx, bz = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2
    return ms, dict(taille=[HX, HZ], ouvert=True, planchers=[[0, 0, HX, HZ, y], [0.2, HZ + 0.19, 0.95, 0.24, 0.23]], seuil=[0.2, HZ + 0.95], obstacles=[[cx, cz, bx - 0.10, bz - 0.10], [tx, tz, e - 0.10, e - 0.10], [px + 0.02, 0.95, 0.26, 0.30], [-4.15, 1.55, 0.62, 0.30], [-4.15, 2.75, 0.62, 0.30]], ronds=[[-4.45, 0.62, 0.20], [-4.44, -0.62, 0.34], [4.42, 2.95, 0.22], [HX - 0.35, -HZ + 0.36, 0.10], [HX - 0.35, HZ - 0.38, 0.10], [float(R_T[16][0]), float(R_T[16][2]), 0.12]],
                    # le tour du bassin, pas a pas : le graphe des chemins, d'une case par metre, pourrait manquer ces passages
                    allees=[[[0.2, HZ + 0.95], [0.2, 3.20], [-2.94, 3.20], [-2.94, -1.0], [-2.80, -1.7], [-2.80, -3.0], [tx, tz - e - 0.42]], [[0.2, HZ + 0.95], [0.2, 3.20], [3.55, 3.20], [4.15, 2.35], [4.20, 1.70]]],
                    lum=[[4.6, 1.75, -3.1], [4.6, 1.75, 3.6]], actes=[[-1.6, 0.9, 2.98, 1.15, "baignade", "Se baigner", "nager"], [tx, 0.9, tz - e - 0.55, 1.10, "toboggan", "Monter au toboggan", "piscine"], [px + 0.30, 0.9, 0.95, 1.05, "plongeoir", "Plonger", "sauter"]])


# ------------------------------------------------------------------------------------------------- le restaurant
def restaurant():
    """La toque : un grand bandeau plisse, et une calotte qui deborde."""
    rx, rz, h = 3.05, 2.35, 2.45; ms = corps(rx, rz, h, fen=(), degs=(24, -24, 66, -66, 118, -118, 152, -152, 180), sur=0.30) + marquise(2.2, 2.08, rz + 0.02)
    # deux grandes vitrines
    for a in (-44, 44):
        x, z, ny = b.on_wall(math.radians(a), rx, rz, 0.07); g = [B(1.05, 0.95, 0.05, 0, 0, 0, 0, H("#FFE9B8"), r=0.03, glow=0.75), B(1.17, 0.09, 0.09, 0, -0.07, 0.01, 3, None, r=0.02), B(1.17, 0.09, 0.09, 0, 0.93, 0.01, 3, None, r=0.02)] + [B(0.09, 1.02, 0.09, s * 0.55, -0.03, 0.01, 3, None, r=0.02) for s in (-1, 0, 1)] + [B(1.10, 0.05, 0.24, 0, -0.16, 0.12, 0, WOOD, r=0.015)]
        g += [Cy(0.07, 0.05, 0.10, -0.36 + k * 0.24, -0.11, 0.12, 0, H("#D98A5E"), 9) for k in range(4)] + [Sp(0.085, 0.09, 0.085, -0.36 + k * 0.24, 0.04, 0.12, 0, H("#6DB56A"), 8, 6) for k in range(4)]; ms += incline(g, T(x, 0.86, z) @ Ry(ny))
    ms += b.fenetre(90, rx, rz, 1.25, 0.34, False) + b.fenetre(-90, rx, rz, 1.25, 0.34, False)
    n = 26; seg = n * 4; a = np.linspace(0, 2 * PI, seg + 1); V = []
    for y, k in ((-0.05, 1.03), (0.0, 1.06), (0.55, 1.06), (1.02, 1.05)): f = 1 + 0.018 * np.cos(a * n) * (y > 0); V.append(np.stack([np.sin(a) * rx * k * f, np.full(seg + 1, y), np.cos(a) * rz * k * f], 1))
    band = Mesh(np.concatenate(V), grid_faces(4, seg + 1)); band.recompute_normals(); band.smooth_normals_by_position()
    if np.mean(np.sum(band.n[:, [0, 2]] * band.v[:, [0, 2]], 1)) < 0: band.f = band.f[:, ::-1]; band.n = -band.n
    band.color(col(1, None)); bouffe = []; q = np.linspace(-0.55, PI / 2 * 0.985, 13); ph = np.linspace(0, 2 * PI, 61); W = []
    for t in q: r = math.cos(t) ** 0.72 * 1.22; k = 1 + 0.050 * np.cos(ph * 9) * max(0.0, math.cos(t)); W.append(np.stack([np.sin(ph) * rx * r * k, np.full(61, 1.42 + 0.98 * math.sin(t)), np.cos(ph) * rz * r * k], 1))
    cal = Mesh(np.concatenate(W), grid_faces(len(q), 61)); cal.recompute_normals(); cal.smooth_normals_by_position()
    if np.mean(np.sum(cal.n * (cal.v - [0, 1.3, 0]), 1)) < 0: cal.f = cal.f[:, ::-1]; cal.n = -cal.n
    cal.color(col(1, None)); toque = [z2(band, 1), z2(cal, 1), dessous(rx, rz, 1.04, 1.03, 0.98, 0.94)] + [ruban(rx * 1.07, rz * 1.07, 0.10, 0.26, 3)] + [St(0.34, 0, 0.62, rz * 1.09, 0, GOLD, 0.06)]
    ms += coiffe(toque, rx, rz, T(0.06, h - 0.10, 0) @ Rz(-3), 0.30, 1.1)
    ms += enseigne(rx * 0.90, 2.02, rz * 0.70, lambda: [Ex([(-0.11, -0.10), (0.11, -0.10), (0.11, 0.02), (0.15, 0.07), (0.09, 0.14), (0.0, 0.16), (-0.09, 0.14), (-0.15, 0.07), (-0.11, 0.02)], 0.02, 0, 0, 0, 0, CREAM, 0.006), B(0.22, 0.035, 0.03, 0, -0.10, 0.006, 3, None, r=0.006)])
    # la terrasse : deux tables, un parasol, l'ardoise du jour
    for s in (-1, 1):
        x, z = s * 2.35, rz + 0.72; ms += [Cy(0.38, 0.38, 0.05, x, 0.62, z, 2, None, 20), Cy(0.045, 0.045, 0.62, x, 0, z, 0, FER, 8), Cy(0.20, 0.22, 0.05, x, 0, z, 0, FER, 14), Cy(0.05, 0.035, 0.12, x, 0.67, z, 0, H("#BFE3F2"), 9), Sp(0.07, 0.05, 0.07, x, 0.83, z, 0, H("#FF8D78"), 8, 6)]
        for q_ in (-1, 1): ms += [Cy(0.19, 0.19, 0.06, x + q_ * 0.56, 0.36, z, 3, None, 14)] + [Tu([(x + q_ * 0.56 + 0.12 * math.sin(k), 0.36, z + 0.12 * math.cos(k)), (x + q_ * 0.56 + 0.17 * math.sin(k), 0, z + 0.17 * math.cos(k))], 0.018, 0, FER, 5, n=2) for k in (0.5, 2.6, 4.7)]
    ms += incline([B(0.52, 0.78, 0.04, 0, 0.0, 0, 0, WOOD, r=0.02), B(0.44, 0.62, 0.05, 0, 0.10, 0.004, 0, H("#3E4A48"), r=0.01), Tu([(-0.13, 0.60, 0.032), (0.0, 0.62, 0.032), (0.13, 0.60, 0.032)], 0.010, 0, CREAM, 4, n=4), Tu([(-0.14, 0.44, 0.032), (0.10, 0.44, 0.032)], 0.008, 0, CREAM, 4, n=2), Tu([(-0.14, 0.32, 0.032), (0.14, 0.32, 0.032)], 0.008, 0, H("#FFD35C"), 4, n=2)], T(1.18, 0, rz + 0.52) @ Ry(-14) @ Rx(-12))
    ms += lanterne(-1.05, 1.62, rz + 0.36) + lanterne(1.05, 1.62, rz + 0.36)
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0, 1.6, rz + 0.9], [-2.1, 1.3, rz + 0.5], [2.1, 1.3, rz + 0.5]], ronds=[[-2.35, rz + 0.72, 0.40], [2.35, rz + 0.72, 0.40], [1.18, rz + 0.52, 0.26]], fumee=[-1.55, h + 1.95, -0.7])


# ------------------------------------------------------------------------------------------------- la montgolfiere
def fuseaux(R, n=12, z1=1, z2_=2, y0=0.0):
    """L'enveloppe : douze fuseaux gonfles, un feston, et une etoile sur chacun des plus clairs."""
    ms = []; prof = [(0.30, -1.42), (0.42, -1.20), (0.62, -0.90), (0.84, -0.50), (0.97, -0.10), (1.0, 0.22), (0.94, 0.56), (0.76, 0.86), (0.46, 1.07), (0.16, 1.15), (0.0, 1.16)]
    P = rail([(r, y, 0) for r, y in prof], 26)
    for i in range(n):
        V = []; m_ = 5
        for r, y, _ in P:
            for j in range(m_): a = (i + j / (m_ - 1)) * 2 * PI / n; k = 1 + 0.035 * math.sin(PI * j / (m_ - 1)); V.append((math.sin(a) * max(r, 0) * k * R, y0 + y * R, math.cos(a) * max(r, 0) * k * R))
        m = Mesh(np.array(V, float), grid_faces(len(P), m_)); m.recompute_normals()
        if np.mean(np.sum(m.n * (m.v - [0, y0, 0]), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        zz = z1 if i % 2 else z2_; m.color(col(zz, None)); ms.append(z2(m, zz))
        a = (i + 0.5) * 2 * PI / n
        if i % 2 == 0: ms.append(St(0.16 * R, 0, 0, 0, 3, None, 0.03, M=T(math.sin(a) * R * 1.035, y0 + 0.24 * R, math.cos(a) * R * 1.035) @ Ry(math.degrees(a)) @ Rx(-6)))
        f = [(math.sin(a + t * PI / n) * R * 0.985, y0 - 0.30 * R - 0.10 * R * (1 - t * t), math.cos(a + t * PI / n) * R * 0.985) for t in np.linspace(-1, 1, 7)]; ms.append(Tu(f, 0.022 * R, 3, None, 5, n=8))
    # un petit haut-de-forme, tout la-haut
    ms += incline([Cy(0.30, 0.30, 0.05, 0, 0, 0, 0, H("#4A4570"), 18), Cy(0.19, 0.21, 0.34, 0, 0.04, 0, 0, H("#4A4570"), 18), Cy(0.196, 0.198, 0.07, 0, 0.07, 0, 3, None, 18)], T(0.0, y0 + 1.14 * R, 0) @ Rz(-9) @ scale(R * 0.62)); return ms


def nacelle(y0=0.0):
    """Le panier d'osier, ses sacs de sable, le bruleur et ses quatre cordes."""
    ms = [La([(0.0, 0.0), (0.44, 0.0), (0.50, 0.05), (0.55, 0.52), (0.50, 0.52), (0.46, 0.08), (0.0, 0.06)], 0, y0, 0, 0, H("#C9925A"), 22), La([(0.49, 0.50), (0.57, 0.50), (0.585, 0.56), (0.53, 0.60), (0.48, 0.56)], 0, y0, 0, 3, None, 24)]
    for k in range(4): r = 0.485 + 0.018 * k; ms.append(Tu([(math.sin(a) * (r + 0.012), y0 + 0.09 + k * 0.11, math.cos(a) * (r + 0.012)) for a in np.linspace(0, 2 * PI, 25)], 0.017, 0, H("#A8713F") if k % 2 else H("#E0B27A"), 5, n=40, caps=False))
    for i in range(4): a = PI / 4 + i * PI / 2; ms += [Tu([(math.sin(a) * 0.52, y0 + 0.55, math.cos(a) * 0.52), (math.sin(a) * 0.40, y0 + 1.62, math.cos(a) * 0.40)], 0.013, 0, CORDE, 5, n=2), Tu([(math.sin(a) * 0.52, y0 + 0.55, math.cos(a) * 0.52), (math.sin(a) * 0.22, y0 + 1.30, math.cos(a) * 0.22)], 0.018, 0, FER, 6, n=2)]
    for i in range(4): a = i * PI / 2; ms += [Sp(0.10, 0.13, 0.09, math.sin(a) * 0.63, y0 + 0.30, math.cos(a) * 0.63, 0, H("#B79A72"), 9, 7), Tu([(math.sin(a) * 0.60, y0 + 0.42, math.cos(a) * 0.60), (math.sin(a) * 0.55, y0 + 0.56, math.cos(a) * 0.55)], 0.012, 0, WOOD_D, 4, n=2)]
    return ms + [Cy(0.12, 0.10, 0.16, 0, y0 + 1.26, 0, 0, ACIER, 14), Cy(0.055, 0.075, 0.10, 0, y0 + 1.42, 0, 0, FER, 12)]


def montgolfiere():
    """L'aire de depart : un plancher rond en etoile, des piquets, une manche a air et le tableau des vents."""
    R = 2.45; ms = [La([(0, 0.20), (R - 0.04, 0.20), (R, 0.16), (R + 0.03, 0.0), (R + 0.28, -0.7)], 0, 0, 0, 0, WOOD, 44)]
    for i in range(24): a = (i + 0.5) * 2 * PI / 24; ms.append(B(0.60, 0.05, R * 0.66, 0, 0, 0, 0, WOOD_L if i % 2 else H("#D9AE78"), r=0.008, seg=1, M=T(math.sin(a) * R * 0.665, 0.18, math.cos(a) * R * 0.665) @ Ry(math.degrees(a))))
    ms += [disque(0, R * 0.36, 0.185, zone=3, ep=0.05), Ex([(math.sin(k * PI / 5) * (0.70 if k % 2 == 0 else 0.31), math.cos(k * PI / 5) * (0.70 if k % 2 == 0 else 0.31)) for k in range(10)][::-1], 0.02, 0, 0.245, 0, 0, CREAM, 0.003, M=Rx(-90)), Tu([(math.sin(a) * (R - 0.10), 0.245, math.cos(a) * (R - 0.10)) for a in np.linspace(0, 2 * PI, 41)], 0.05, 1, None, 7, n=70, caps=False)]
    for a in (45, 135, 225, 315): r = math.radians(a); ms += [Cy(0.075, 0.06, 0.44, math.sin(r) * 2.05, 0.20, math.cos(r) * 2.05, 0, WOOD, 9), Sp(0.085, 0.05, 0.085, math.sin(r) * 2.05, 0.65, math.cos(r) * 2.05, 3, None, 9, 6), Tu([(math.sin(r) * 2.05, 0.50, math.cos(r) * 2.05), (math.sin(r) * 1.35, 0.42, math.cos(r) * 1.35), (math.sin(r) * 0.58, 0.72, math.cos(r) * 0.58)], 0.018, 0, CORDE, 5, n=10)]
    ms += [Cy(0.045, 0.035, 2.55, -1.95, 0.18, -0.72, 2, None, 8)] + [La([(0.17 - 0.028 * k, 0), (0.17 - 0.028 * (k + 1), 0.24)], 0, 0, 0, 1 if k % 2 == 0 else 0, None if k % 2 == 0 else CREAM, 12, M=T(-1.95 - 0.10 - 0.235 * k, 2.58 - 0.045 * k, -0.72) @ Rz(96)) for k in range(4)]
    ms += incline([B(0.06, 0.95, 0.06, s * 0.36, 0, 0, 0, WOOD, r=0.015) for s in (-1, 1)] + [B(0.92, 0.56, 0.05, 0, 0.52, 0.02, 2, None, r=0.03), B(1.02, 0.08, 0.10, 0, 1.06, 0.02, 3, None, r=0.02), Tu([(-0.30, 0.90, 0.055), (0.05, 0.93, 0.055), (0.24, 0.84, 0.055), (0.12, 0.79, 0.055)], 0.018, 0, H("#5B9BE0"), 5), Tu([(-0.30, 0.76, 0.055), (-0.02, 0.78, 0.055), (0.12, 0.71, 0.055)], 0.018, 0, H("#8CC4F4"), 5)], T(1.62, 0.20, -1.18) @ Ry(-36))
    ms += [Sp(0.20, 0.17, 0.18, 1.25, 0.34, 1.50, 0, H("#B79A72"), 10, 7), Sp(0.18, 0.15, 0.17, 1.55, 0.33, 1.22, 0, H("#C9AC82"), 10, 7), Sp(0.17, 0.14, 0.16, 1.40, 0.58, 1.38, 0, H("#B79A72"), 10, 7)] + lanterne(-1.05, 1.18, 1.98, 0.9) + [Cy(0.035, 0.03, 1.36, -1.05, 0.18, 1.72, 0, WOOD, 7)]
    RB = 1.62; JEU["montgolfiere"] = dict(sol=0.25, nacelle=[0, 0, 0], rayon=RB, haut=round(1.42 + 1.42 * RB + 1.16 * RB, 2), siege=0.08)
    return ms, dict(taille=[2.45, 2.45], ouvert=True, planchers=[[0, 0, 2.35, 2.35, 0.24]], seuil=[0.0, 3.15], ronds=[[0, 0, 0.72], [-1.95, -0.72, 0.09], [1.40, 1.36, 0.34], [-1.05, 1.72, 0.08], [1.45, 1.45, 0.10], [-1.45, 1.45, 0.10], [1.45, -1.45, 0.10], [-1.45, -1.45, 0.10]], obstacles=[[1.62, -1.18, 0.46, 0.12]], lum=[[-1.05, 1.18, 1.98]],
                    actes=[[0.0, 0.8, 0.0, 1.45, "montgolfiere", "Monter dans la nacelle", "ballon"]], mobiles=[["ballon", 0, 0.25, 0]], pieces=dict(ballon=nacelle() + incline(fuseaux(RB), T(0, 1.42 + 1.42 * RB, 0))))


# ------------------------------------------------------------------------------------------------- l'ecurie
def botte(x, y, z, ry=0, k=1.0): return incline([B(0.74, 0.40, 0.46, 0, 0, 0, 0, H("#EBC56C"), r=0.07, seg=2)] + [B(0.035, 0.415, 0.475, s * 0.20, -0.006, 0, 0, H("#C9704E"), r=0.01, seg=1) for s in (-1, 1)] + [Tu([(dx, 0.40, dz), (dx * 1.3, 0.47 + 0.03 * (i % 3), dz * 1.4)], 0.010, 0, H("#F6DC93"), 4, n=2) for i, (dx, dz) in enumerate(((-0.28, 0.12), (-0.10, -0.14), (0.05, 0.10), (0.22, -0.05), (0.31, 0.14)))], T(x, y, z) @ Ry(ry) @ scale(k))


def fer_a_cheval(R=0.30, c=GOLD): return [Tu([(math.sin(a) * R * 0.86, math.cos(a) * R, 0) for a in np.radians(np.linspace(-148, 148, 17))], R * 0.17, 0, c, 8, n=30)]


def ecurie():
    """Trois stalles ouvertes sur le devant, sous un grand chapeau de cow-boy."""
    rx, rz, h = 3.20, 2.25, 2.35; ms = []; ZF = 1.55
    ms += b.socle(rx, rz, 7, trou=9.0) + [B(2 * rx - 0.2, 0.06, 2 * rz - 0.2, 0, 0.0, 0, 0, H("#D9AE78"), r=0.02, seg=1), B(2 * rx + 0.2, 0.60, 2 * rz + 0.2, 0, -0.60, 0, 0, b.STONE_D, r=0.0, seg=1)]
    ms += [B(2 * rx, h, 0.14, 0, 0, -rz + 0.10, 2, None, r=0.02, seg=1)] + [B(0.14, h, rz + ZF, s * (rx - 0.05), 0, (ZF - rz) / 2, 2, None, r=0.02, seg=1) for s in (-1, 1)]
    ms += [B(0.05, h - 0.3, 0.05, -rx + 0.3 + i * 0.42, 0.2, -rz + 0.02, 0, WOOD, r=0.01, seg=1) for i in range(15)] + [B(2 * rx - 0.3, 0.7, 0.02, 0, 0.12, -rz + 0.185, 0, WOOD, r=0.0, seg=1)]
    for x in (-rx + 0.05, -1.03, 1.03, rx - 0.05): ms += [B(0.19, h + 0.10, 0.19, x, 0, ZF + 0.02, 0, WOOD, r=0.03), B(0.24, 0.12, 0.24, x, 0, ZF + 0.02, 3, None, r=0.03)]
    for x in (-1.03, 1.03): ms += [B(0.10, 1.15, rz + ZF - 0.2, x, 0, (ZF - rz) / 2, 0, WOOD_L, r=0.03, seg=1), B(0.14, 0.09, rz + ZF - 0.1, x, 1.13, (ZF - rz) / 2, 0, WOOD, r=0.03)]
    ms += [B(2 * rx + 0.1, 0.24, 0.24, 0, h - 0.24, ZF + 0.02, 0, WOOD, r=0.04)]
    # les demi-portes : une croix, une ferrure, et un nom sur chacune
    for i, x in enumerate((-2.08, 0.0, 2.08)):
        ms += [B(1.80, 0.72, 0.07, x, 0.10, ZF + 0.05, 1, None, r=0.03), B(1.80, 0.08, 0.10, x, 0.78, ZF + 0.05, 0, CREAM, r=0.02), B(1.80, 0.07, 0.09, x, 0.10, ZF + 0.05, 0, CREAM, r=0.02)] + [Tu([(x - s * 0.82, 0.18, ZF + 0.095), (x + s * 0.82, 0.76, ZF + 0.095)], 0.030, 0, CREAM, 5, n=2) for s in (-1, 1)] + [Sp(0.045, 0.045, 0.03, x + 0.74, 0.48, ZF + 0.12, 0, GOLD, 8, 5)]
        ms += incline(fer_a_cheval(0.13), T(x, h - 0.12, ZF + 0.17))
        ms += [Sp(0.70, 0.10, 0.55, x, 0.05, -0.6, 0, H("#F0D287"), 14, 6)]
    # le chapeau : une calotte pincee, un ruban, un bord releve sur les cotes
    dh = 1.45; cal = dome(rx * 0.80, rz * 0.86, dh, 0.14, e=2.9, seg=48, n=13, zone=1); u = cal.v; k = np.clip((u[:, 1] - 0.75) / 0.85, 0, 1); u[:, 1] -= 0.40 * k * np.exp(-(u[:, 0] / 0.55) ** 2) * (0.7 + 0.3 * np.clip(u[:, 2], -1, 1)); u[:, 0] *= 1 - 0.10 * k * np.clip(u[:, 2] / rz, 0, 1); cal.recompute_normals(); cal.smooth_normals_by_position()
    a = np.linspace(0, 2 * PI, 57); rows = []
    for t, dy in ((0.70, 0.10), (0.92, 0.07), (1.08, 0.03), (1.22, 0.0), (1.30, 0.02), (1.27, -0.05), (1.05, -0.05), (0.78, -0.02)):
        lift = 0.62 * np.abs(np.sin(a)) ** 2.6 * np.clip((t - 0.85) / 0.45, 0, 1) ** 1.4 - 0.16 * np.cos(a) ** 2 * np.clip((t - 0.85) / 0.45, 0, 1); rows.append(np.stack([np.sin(a) * rx * t, 0.12 + dy + lift, np.cos(a) * rz * t * 1.06], 1))
    br = Mesh(np.concatenate(rows), grid_faces(len(rows), 57)); br.recompute_normals(); br.smooth_normals_by_position()
    if br.n[57 * 2: 57 * 3, 1].mean() < 0: br.f = br.f[:, ::-1]; br.n = -br.n
    br.color(col(1, None)); br.c[57 * 5:, :3] *= 0.80
    ms += incline([cal, z2(br, 1), ruban(rx * 0.805, rz * 0.865, 0.16, 0.25, 3), St(0.26, 0, 0.32, rz * 0.90, 0, GOLD, 0.06)], T(0, h + 0.20, -0.22) @ Rz(2.0))
    # devant : l'abreuvoir, le foin, la barre ou l'on attache les poneys, la carriole a carottes
    ms += [B(0.95, 0.36, 0.46, 2.35, 0, ZF + 0.95, 0, WOOD, r=0.04), B(0.83, 0.05, 0.34, 2.35, 0.31, ZF + 0.95, 0, H("#7FD3EE"), r=0.01)] + botte(-2.75, 0, ZF + 0.92, 12) + botte(-2.05, 0, ZF + 1.02, -9) + botte(-2.42, 0.41, ZF + 0.95, 4) + lanterne(-1.03, 1.80, ZF + 0.42, 0.95) + lanterne(1.03, 1.80, ZF + 0.42, 0.95)
    JEU["ecurie"] = dict(stalles=[[-2.08, -0.35], [0.0, -0.35], [2.08, -0.35]], devant=ZF + 0.62, sol=0.06)
    return ms, dict(taille=[rx + 0.08, rz + 0.06], ouvert=True, seuil=[0.0, ZF + 1.6], obstacles=[[0, (ZF - rz) / 2 + 0.05, rx + 0.05, (rz + ZF) / 2 + 0.10], [2.35, ZF + 0.95, 0.48, 0.24], [-2.42, ZF + 0.95, 0.76, 0.28]], lum=[[-1.03, 1.7, ZF + 0.6], [1.03, 1.7, ZF + 0.6]], actes=[[-1.30, 0.8, ZF + 0.55, 1.10, "poney", "Le poney", "fer"], [0.35, 0.8, ZF + 0.55, 1.10, "bebes", "Les bébés animaux", "patte"]])


# ------------------------------------------------------------------------------------------------- la reserve
def reserve():
    """Un grand enclos : une mare, un abri de roche, deux arbres, une mangeoire, et un casque d'explorateur sur le portail."""
    HX, HZ, y = 5.45, 4.25, 0.05; ms = plaque(HX, HZ, y, zone=0, c=H("#A9CF7E"), r=0.9, evase=0.45); G = 0.95
    for x0, z0, x1, z1 in ((-HX + 0.25, HZ - 0.25, -G, HZ - 0.25), (G, HZ - 0.25, HX - 0.25, HZ - 0.25), (HX - 0.25, HZ - 0.25, HX - 0.25, -HZ + 0.25), (HX - 0.25, -HZ + 0.25, -HX + 0.25, -HZ + 0.25), (-HX + 0.25, -HZ + 0.25, -HX + 0.25, HZ - 0.25)): ms += barriere(x0, z0, x1, z1, y, 0.72, 0.95)
    # le portail
    zf = HZ - 0.25
    for s in (-1, 1): ms += [Cy(0.15, 0.13, 2.05, s * G, y, zf, 0, WOOD, 11), Cy(0.19, 0.19, 0.14, s * G, y, zf, 3, None, 11)]
    ms += [B(2 * G + 0.62, 0.40, 0.14, 0, y + 1.92, zf, 2, None, r=0.05, seg=2), Tu([(-G - 0.28, y + 1.90, zf), (0, y + 1.86, zf), (G + 0.28, y + 1.90, zf)], 0.05, 0, WOOD, 7)]
    for i, (dx, dy, r) in enumerate(((0, 0, 0.085), (-0.095, 0.10, 0.045), (-0.032, 0.145, 0.047), (0.034, 0.145, 0.047), (0.097, 0.10, 0.045))): ms.append(Sp(r, r * 0.92, 0.03, dx, y + 2.05 + dy, zf + 0.08, 3, None, 10, 6))
    casq = [dome(0.86, 0.96, 0.66, 0.0, e=2.2, zone=1), bord(0.84, 0.94, 0.34, 0.0, 0.07, tombe=0.14, zone=1), dessous(1, 1.1, 0.82, 1.17, 0.0, -0.17, 1), ruban(0.868, 0.968, 0.02, 0.15, 3), Sp(0.07, 0.05, 0.07, 0, 0.67, 0, 3, None, 9, 6)] + [Tu([(math.sin(a) * 0.87 * math.cos(t) ** 0.9, 0.66 * math.sin(t) ** 0.9 + 0.005, math.cos(a) * 0.97 * math.cos(t) ** 0.9) for t in np.linspace(0.08, 1.45, 9)], 0.014, 1, None, 5, n=12) for a in np.radians((45, 135, 225, 315))]; ms += incline(casq, T(0, y + 2.36, zf) @ Rz(4))
    # la mare
    mx, mz = -2.85, -1.55; ms += [disque(0, 1.36, y - 0.02, mx, mz, 0, H("#6FC8E8"), 30, 0.035)]; rng = np.random.default_rng(5)
    for i in range(17): a = i * 2 * PI / 17 + rng.uniform(-0.08, 0.08); s = rng.uniform(0.16, 0.25); ms.append(Sp(s, s * 0.55, s * 0.85, mx + math.sin(a) * 1.42, y + 0.02, mz + math.cos(a) * 1.42, 0, H(("#CFC6D8", "#BDB4C9", "#DDD5E2")[i % 3]), 8, 5))
    for x, z, a in ((mx + 0.5, mz - 0.6, 20), (mx - 0.55, mz + 0.35, 140)): ms += [disque(0, 0.20, y + 0.014, x, z, 0, H("#6DB56A"), 12, 0.012)] + incline(blossom(0, 0.05, 0, 0.085, H("#F7A5B8")), T(x, y + 0.01, z))
    for i in range(9): a = 3.7 + i * 0.14; h = 0.55 + 0.25 * (i % 3); x, z = mx + math.sin(a) * 1.62, mz + math.cos(a) * 1.62; ms += [Tu([(x, y, z), (x + 0.03, y + h, z + 0.02)], 0.014, 0, H("#6DB56A"), 4, n=2)] + ([Cy(0.030, 0.030, 0.17, x + 0.03, y + h - 0.03, z + 0.02, 0, H("#8A5E3E"), 7)] if i % 2 else [])
    # l'abri de roche
    ax, az = 3.25, -2.45
    for x, h, z, r, k in ((-0.95, 0.55, 0.0, 0.62, 0), (0.95, 0.60, 0.0, 0.66, 1), (0.0, 1.22, -0.10, 0.98, 2), (-0.55, 1.02, -0.35, 0.72, 3), (0.62, 1.05, -0.35, 0.74, 4)): m = Sp(r, r * 0.68, r * 0.80, ax + x, y + h * 0.82, az + z, 0, H(("#C9C0D3", "#BBB1C8", "#D5CDDD")[k % 3]), 10, 7); m.v += np.sin(m.v * 5.1 + k)[:, [2, 0, 1]] * 0.05; ms.append(m)
    ms += [Sp(0.62, 0.52, 0.30, ax, y + 0.36, az + 0.42, 0, H("#4A4466"), 14, 9), Sp(0.60, 0.07, 0.42, ax, y + 0.03, az + 0.72, 0, H("#EBC56C"), 14, 6)] + [boule(ax - 0.25, y + 1.80, az - 0.1, 0.24, "#7FC476", 3), boule(ax + 0.35, y + 1.74, az - 0.2, 0.19, "#6DB56A", 5)]
    # deux arbres en parasol
    for x, z, h, r in ((3.55, 1.05, 2.05, 1.05), (-3.75, 1.65, 1.75, 0.88)): ms += [tronc([(x, -0.3, z), (x + 0.10, h * 0.55, z), (x - 0.06, h, z)], 0.17, 0.10)] + [tronc([(x + 0.04, h * 0.72, z), (x + sx * r * 0.45, h + 0.12, z + sz * r * 0.35)], 0.075, 0.04, n=6, seg=7) for sx, sz in ((-1, 0.4), (1, -0.3), (0.2, 1))]; m = Sp(r, r * 0.34, r * 0.92, x, h + 0.30, z, 0, H("#7FBF6A"), 18, 9); m.v += np.sin(m.v * 6.0)[:, [1, 2, 0]] * 0.05; ms += [m, boule(x - r * 0.30, h + 0.56, z - 0.1, r * 0.42, "#92CF7C", 2), boule(x + r * 0.35, h + 0.52, z + 0.05, r * 0.36, "#6FB260", 4)]
    # la mangeoire, une souche, des touffes et le panneau des pattes
    gx, gz = 1.75, 2.35; ms += [B(1.10, 0.20, 0.46, gx, y + 0.30, gz, 0, WOOD, r=0.03), B(0.98, 0.05, 0.34, gx, y + 0.45, gz, 0, H("#D9C08A"), r=0.01)] + [B(0.10, 0.34, 0.50, gx + s * 0.46, y, gz, 0, WOOD_D, r=0.02) for s in (-1, 1)] + [Cy(0.25, 0.22, 0.34, -0.55, y, -2.9, 0, H("#A97B4F"), 14), disque(0, 0.20, y + 0.33, -0.55, -2.9, 0, H("#E0B988"), 14, 0.02)]
    ms += incline([B(0.07, 0.95, 0.07, 0, 0, 0, 0, WOOD, r=0.015), B(0.80, 0.50, 0.05, 0, 0.72, 0.03, 2, None, r=0.03), B(0.90, 0.07, 0.10, 0, 1.20, 0.03, 3, None, r=0.02)] + [Sp(r, r, 0.02, dx * 0.9 - 0.18, 0.93 + dy * 0.9, 0.06, 3, None, 8, 5) for dx, dy, r in ((0, 0, 0.065), (-0.075, 0.08, 0.034), (-0.025, 0.115, 0.036), (0.028, 0.115, 0.036), (0.078, 0.08, 0.034))] + [Tu([(0.06, 1.02 - k * 0.09, 0.062), (0.30, 1.02 - k * 0.09, 0.062)], 0.012, 0, H("#8E86B8"), 4, n=2) for k in range(3)], T(-1.95, y, HZ - 0.72) @ Ry(18))
    for x, z in ((-0.4, 0.6), (1.2, -0.7), (2.4, 0.2), (-1.7, 1.1), (0.7, 1.5), (4.4, 2.9), (-4.6, 3.1), (0.3, -1.7)):
        for k in range(5): a = k * 1.3; ms.append(Tu([(x, y, z), (x + math.sin(a) * 0.05, y + 0.12, z + math.cos(a) * 0.05), (x + math.sin(a) * 0.13, y + 0.20, z + math.cos(a) * 0.13)], [0.016, 0.004], 0, H("#8CC267") if k % 2 else H("#79B35A"), 4, n=5))
    JEU["reserve"] = dict(hx=HX - 0.6, hz=HZ - 0.6, sol=y, mare=[mx, mz, 1.40], abri=[ax, az, 1.35], mangeoire=[gx, gz], arbres=[[3.55, 1.05], [-3.75, 1.65]])
    c = 0.10; return ms, dict(taille=[HX, HZ], ouvert=True, planchers=[[0, 0, HX, HZ, y]], seuil=[0.0, HZ + 0.8], obstacles=[[-(HX - 0.25 + G) / 2, zf, (HX - 0.25 - G) / 2, c], [(HX - 0.25 + G) / 2, zf, (HX - 0.25 - G) / 2, c], [HX - 0.25, 0, c, HZ - 0.25], [-HX + 0.25, 0, c, HZ - 0.25], [0, -HZ + 0.25, HX - 0.25, c], [gx, gz, 0.56, 0.24]], ronds=[[-G, zf, 0.18], [G, zf, 0.18], [mx, mz, 1.45], [ax, az, 1.40], [3.55, 1.05, 0.22], [-3.75, 1.65, 0.22], [-0.55, -2.9, 0.26], [-1.95, HZ - 0.72, 0.16]],
                    actes=[[gx, 0.7, gz, 1.45, "mangeoire", "Remplir la mangeoire", "epi"], [-1.95, 0.8, HZ - 0.72, 1.20, "carnet_reserve", "Le carnet des pattes", "reserve"]])


b.LISTE.clear(); b.LISTE.update(cabane=cabane, skatepark=skatepark, piscine=piscine, restaurant=restaurant, montgolfiere=montgolfiere, ecurie=ecurie, reserve=reserve)
b.COULEURS.update(cabane=[["#8A5E3E", "#E9C79A", "#F0704E"], ["#5E8A4A", "#F3E2C2", "#5B9BE0"], ["#7A5A8C", "#EAD7BE", "#FFC94D"]], skatepark=[["#7A66F2", "#FFF3DE", "#FF8D78"], ["#3E9FB8", "#FFF6E2", "#FFC94D"], ["#4B4A66", "#F1F4FA", "#6CC9AD"], ["#E0679A", "#FFF3FA", "#8CC4F4"]],
                  piscine=[["#FF8D78", "#FFFFFF", "#5B9BE0"], ["#6CC9AD", "#FFF6E2", "#FF8D78"], ["#FFC94D", "#FFFFFF", "#E0679A"], ["#8F7EE6", "#FFFFFF", "#FFC94D"]], restaurant=[["#FFFFFF", "#F6D9B8", "#D9584F"], ["#FFFFFF", "#DDEBE0", "#3E8E6E"], ["#FFF6E2", "#D9E2F4", "#5B6FC0"], ["#FFFFFF", "#F7E0E6", "#A8456E"]],
                  montgolfiere=[["#F0704E", "#FFF3DE", "#FFC94D"], ["#5B9BE0", "#FFFFFF", "#FFC94D"], ["#8F7EE6", "#FFE3EE", "#FFD35C"], ["#4FA38B", "#FFF6E2", "#FF8D78"]], ecurie=[["#A8653E", "#E9C79A", "#D9584F"], ["#5E4636", "#F3E2C2", "#3E8E6E"], ["#D9B27A", "#FBEBD3", "#5B6FC0"]], reserve=[["#E3CFA0", "#FFF3DE", "#A8653E"], ["#B9C48E", "#FFF6E2", "#4F7A4A"], ["#D9C3E0", "#FFF6FF", "#7A66C2"]])
b.OMBRES.update(restaurant=(3.05, 2.35, 2.5, 2.5, 0.85))


def bati(noms):
    """Comme batiments.main, avec en plus les pieces qui bougent et la geometrie de jeu."""
    P = os.path.join(b.ROOT, "data/batiments_points.json"); info = json.load(open(P)); chemin = os.path.join(b.ROOT, "data/domaines.json"); jeu = json.load(open(chemin)) if os.path.exists(chemin) else {}
    for k in noms or b.LISTE:
        ms, p = b.LISTE[k](); pieces = p.pop("pieces", {}); m = merge(ms, "objet"); vertex_ao([m], 24, 1.1, 0.85, ground=0.0); m.c[m.uv2[:, 1] > 0.4, 3] = 1.0; out = {k: m}; p["haut"] = round(float(m.v[:, 1].max()), 2); p["var"] = b.COULEURS[k]; info[k] = p
        if k in b.OMBRES: out[k + "_ombre"] = b.ombre(*b.OMBRES[k])
        for n, l in pieces.items(): q = merge(l, "objet"); vertex_ao([q], 16, 0.9, 0.7, ground=None); q.c[q.uv2[:, 1] > 0.4, 3] = 1.0; out[n] = q
        print(k, save_static(os.path.join(b.ROOT, "assets/models/bat_%s.glb" % k), out), "haut", p["haut"], flush=True)
    jeu.update(JEU); json.dump(info, open(P, "w"), ensure_ascii=False, indent=1); json.dump(jeu, open(chemin, "w"), ensure_ascii=False, indent=1, default=float)


# ------------------------------------------------------------------------------------------------- ce qui bouge
def parachute():
    """Une voile en huit fuseaux, ses suspentes, et le petit harnais."""
    ms = []; R = 1.55
    for i in range(10):
        V = []
        for t in np.linspace(0.02, 1.25, 8):
            for j in range(4): a = (i + j / 3) * 2 * PI / 10; k = 1 + 0.05 * math.sin(PI * j / 3) * math.sin(t); V.append((math.sin(a) * R * math.sin(t) * k, 2.35 + R * 0.72 * (math.cos(t) - math.cos(1.25)) - 0.06 * math.sin(PI * j / 3) * (t > 1.2), math.cos(a) * R * math.sin(t) * k))
        m = Mesh(np.array(V, float), grid_faces(8, 4)); m.recompute_normals()
        if np.mean(m.n[:, 1]) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        z = 1 if i % 2 else 2; m.color(col(z, None)); d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.c[:, :3] *= 0.78; d.v = d.v * [0.985, 1, 0.985] - np.array([0, 0.02, 0]); ms += [z2(m, z), z2(d, z)]
        a = i * 2 * PI / 10; ms.append(Tu([(math.sin(a) * R * math.sin(1.25), 2.35, math.cos(a) * R * math.sin(1.25)), (0.17 * (1 if math.sin(a) >= 0 else -1), 1.02, 0.0)], 0.006, 0, CREAM, 3, n=2))
    return ms + [Tu([(math.sin(a) * R * math.sin(1.25), 2.35, math.cos(a) * R * math.sin(1.25)) for a in np.linspace(0, 2 * PI, 31)], 0.022, 3, None, 5, n=40, caps=False)]


def anneau_ciel(): return [Tu([(math.sin(a) * 1.75, math.cos(a) * 1.75, 0) for a in np.linspace(0, 2 * PI, 49)], 0.13, 0, H("#FFD35C"), 10, n=72, caps=False, glow=0.55)] + [incline([Sp(0.20, 0.20, 0.10, 0, 0, 0, 0, CREAM, 10, 7, glow=0.4)], T(math.sin(a) * 1.75, math.cos(a) * 1.75, 0))[0] for a in np.linspace(0, 2 * PI, 9)[:-1]]


def cible():
    """Le rond d'arrivee, peint sur l'herbe : trois couronnes et une etoile."""
    return [disque(1.55, 2.30, 0.0, zone=0, c=H("#FF8D78"), seg=44, ep=0.035), disque(0.85, 1.55, 0.0, zone=0, c=CREAM, seg=38, ep=0.035), disque(0, 0.85, 0.0, zone=0, c=H("#5B9BE0"), seg=30, ep=0.035), Ex([(math.sin(k * PI / 5) * (0.60 if k % 2 == 0 else 0.27), math.cos(k * PI / 5) * (0.60 if k % 2 == 0 else 0.27)) for k in range(10)][::-1], 0.02, 0, 0.045, 0, 0, H("#FFD35C"), 0.003, M=Rx(-90))]


def canard():
    """La bouee canard de la piscine."""
    J = H("#FFD84F"); return [Tu([(math.sin(a) * 0.42, 0.10, math.cos(a) * 0.42) for a in np.linspace(0, 2 * PI, 25)], 0.17, 0, J, 12, n=40, caps=False), Tu([(0, 0.18, 0.50), (0, 0.46, 0.62), (0, 0.60, 0.56)], [0.12, 0.10], 0, J, 10), Sp(0.17, 0.16, 0.18, 0, 0.68, 0.58, 0, J, 14, 10), Sp(0.085, 0.032, 0.10, 0, 0.64, 0.77, 0, H("#FF9A3D"), 10, 6), Sp(0.10, 0.06, 0.05, 0, 0.20, -0.62, 0, J, 9, 6)] + [Sp(0.024, 0.032, 0.014, s * 0.085, 0.73, 0.725, 0, H("#2C2540"), 8, 6) for s in (-1, 1)]


def gamelle(): return [La([(0, 0), (0.17, 0), (0.20, 0.10), (0.17, 0.11), (0.14, 0.05), (0, 0.045)], 0, 0, 0, 1, None, 20), disque(0, 0.145, 0.05, zone=0, c=H("#E6B04F"), seg=16, ep=0.03)]


def biberon(): return [Cy(0.06, 0.06, 0.20, 0, 0, 0, 0, H("#FFF6E2"), 14), Cy(0.062, 0.062, 0.06, 0, 0.18, 0, 1, None, 14), Sp(0.030, 0.050, 0.030, 0, 0.26, 0, 0, H("#F2B48C"), 9, 7)]


def panier_carottes(): return [La([(0, 0), (0.15, 0), (0.19, 0.17), (0.16, 0.17), (0.13, 0.03), (0, 0.03)], 0, 0, 0, 0, H("#C9925A"), 18)] + [incline([La([(0, 0), (0.030, 0.05), (0.036, 0.17), (0, 0.19)], 0, 0, 0, 0, H("#FF9A3D"), 9), Tu([(0, 0.18, 0), (0.01, 0.27, 0.01)], 0.012, 0, H("#6DB56A"), 4, n=2)], T(dx, 0.07, dz) @ Rz(rz)) for dx, dz, rz in ((-0.07, 0.03, 14), (0.05, 0.05, -12), (0.0, -0.05, 4))][0] + [incline([La([(0, 0), (0.030, 0.05), (0.036, 0.17), (0, 0.19)], 0, 0, 0, 0, H("#FF9A3D"), 9)], T(dx, 0.07, dz) @ Rz(rz))[0] for dx, dz, rz in ((0.05, 0.05, -12), (0.0, -0.05, 4))]


PIECES = dict(parachute=parachute, anneau_ciel=anneau_ciel, cible=cible, canard=canard, gamelle=gamelle, biberon=biberon, panier_carottes=panier_carottes)


def pieces():
    out = {}
    for k, fn in PIECES.items(): m = merge(fn(), "objet"); vertex_ao([m], 16, 0.8, 0.6, ground=None); m.c[m.uv2[:, 1] > 0.4, 3] = 1.0; out[k] = m
    print(save_static(os.path.join(b.ROOT, "assets/models/domaines.glb"), out))


if __name__ == "__main__":
    quoi = sys.argv[1:]
    if not quoi or quoi[0] == "bati": bati(quoi[1:])
    if not quoi or quoi[0] == "pieces": pieces()
