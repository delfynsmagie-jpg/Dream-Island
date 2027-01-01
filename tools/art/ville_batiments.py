"""Batiments de Belle-Etoile : boutiques, immeubles, grande tour, scene, grande roue, fontaine, paquebot et embarcadere.

Meme regle que sur l'ile : chaque maison porte un chapeau. En ville, les murs montent plus haut et les chapeaux sont plus fous.
UV2.x : 1 = chapeau, 2 = murs, 3 = accent ; UV2.y = lumiere la nuit.
Sorties : assets/models/bat_<nom>.glb, assets/models/ville_decor.glb, et les fiches dans data/batiments_points.json.
Usage : python tools/art/ville_batiments.py [noms]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as BA  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, leaf, foliage, blossom, round_poly, arch_poly, col, CREAM, GOLD, METAL, LEAF, PI, H, supel, wall_shell, STONE_D, on_wall, socle, murs, porte, lanterne, marquise, enseigne, dome, bord, ruban, coiffe, incline, pot_fleuri, fanion  # noqa: E402

LOIN = False                             # vrai : on fabrique la version simple, vue de loin


def Bo(w, h, d, x=0, y=0, z=0, zone=2, c=None, glow=0.0, dos=False):
    """Boite toute simple (la face arriere, contre le mur, n'est pas dessinee) : dix triangles."""
    X0, X1, Y0, Y1, Z0, Z1 = x - w / 2, x + w / 2, y, y + h, z - d / 2, z + d / 2; F_ = [((X0, Y0, Z1), (X1, Y0, Z1), (X1, Y1, Z1), (X0, Y1, Z1), (0, 0, 1)), ((X1, Y0, Z1), (X1, Y0, Z0), (X1, Y1, Z0), (X1, Y1, Z1), (1, 0, 0)), ((X0, Y0, Z0), (X0, Y0, Z1), (X0, Y1, Z1), (X0, Y1, Z0), (-1, 0, 0)), ((X0, Y1, Z1), (X1, Y1, Z1), (X1, Y1, Z0), (X0, Y1, Z0), (0, 1, 0)), ((X0, Y0, Z0), (X1, Y0, Z0), (X1, Y0, Z1), (X0, Y0, Z1), (0, -1, 0))]
    if dos: F_.append(((X1, Y0, Z0), (X0, Y0, Z0), (X0, Y1, Z0), (X1, Y1, Z0), (0, 0, -1)))
    V = [q for f in F_ for q in f[:4]]; m = Mesh(V, [t for k in range(len(F_)) for t in ([4 * k, 4 * k + 1, 4 * k + 2], [4 * k, 4 * k + 2, 4 * k + 3])]); m.n = np.array([f[4] for f in F_ for _ in range(4)], F32); m.color(col(zone, c)); return z2(m, zone, glow)


FER = H("#4A4766"); PIERRE = H("#F3EDE4"); VITRE = H("#9ED8EE"); NOIR = H("#3B3A52")


# --------------------------------------------------------------------------- facades
def angle_pour(x, rx, rz):
    """Angle du mur avant dont l'abscisse vaut x."""
    lo, hi = -PI / 2, PI / 2
    for _ in range(40):
        m = (lo + hi) / 2
        if supel(np.array([m]), rx, rz)[0][0] < x: lo = m
        else: hi = m
    return (lo + hi) / 2


def au_mur(rx, rz, y, x=None, a=None, off=0.05):
    """Repere colle au mur, tourne vers l'exterieur : par abscisse sur la facade, ou par angle (degres)."""
    q = angle_pour(x, rx, rz) if a is None else np.radians(a); px, pz, ny = on_wall(q, rx, rz, off); return T(px, y, pz) @ Ry(ny)


def pose(ms, M): [m.transform(M) for m in ms]; return ms


def corniche(rx, rz, y, w=0.07, h=0.10, c=PIERRE, zone=0, n=36):
    if LOIN: n = 16
    q = np.linspace(0, 2 * PI, n + 1); x, z = supel(q, rx + w * 0.5, rz + w * 0.5); P = np.stack([x, np.full(n + 1, y), z], 1); P[-1] = P[0]
    return [z2(sweep(P, 1.0, 4, color=col(zone, c), caps=False, section=[(-w, -h / 2), (w, -h / 2), (w, h / 2), (-w, h / 2)]), zone)]


def fen(w=0.60, h=1.02, volets=True, bac=False, balcon=False, seed=0, arc=True):
    """Haute fenetre de ville : encadrement clair, vitre qui s'allume la nuit, volets, jardiniere ou balcon."""
    f = arch_poly if arc else (lambda a, b: [(-a / 2, 0), (a / 2, 0), (a / 2, b), (-a / 2, b)])
    if LOIN:
        ms = [Bo(w + 0.15, h + 0.10, 0.06, 0, -0.04, 0.0, 0, PIERRE), Bo(w, h - 0.05, 0.05, 0, 0, 0.03, 0, VITRE, glow=1.0)]
        return ms + ([Bo(w * 0.44, h * 0.9, 0.04, s * (w / 2 + 0.10 + w * 0.22), 0, 0.02, 3) for s in (-1, 1)] if volets else []) + ([Bo(w + 0.22, 0.24, 0.2, 0, -0.22, 0.12, 0, H("#6FAE62"))] if bac else []) + ([Bo(w + 0.62, 0.50, 0.40, 0, -0.14, 0.20, 0, FER)] if balcon else [])
    ms = [Ex(f(w + 0.15, h + 0.08), 0.05, 0, -0.04, 0.0, 0, PIERRE, 0.0), Ex(f(w, h), 0.04, 0, 0, 0.030, 0, VITRE, 0.0, glow=1.0), Bo(0.028, h - 0.06, 0.022, 0, 0, 0.058, 0, WHITE), Bo(w - 0.02, 0.028, 0.022, 0, h * 0.52, 0.058, 0, WHITE), Bo(w + 0.24, 0.055, 0.14, 0, -0.10, 0.03, 0, PIERRE)]
    if volets:
        for s in (-1, 1): x = s * (w / 2 + 0.10 + w * 0.22); ms.append(Bo(w * 0.44, h * 0.90, 0.040, x, 0.0, 0.02, 3)); ms += [Bo(w * 0.34, 0.035, 0.05, x, h * k, 0.03, 3) for k in (0.18, 0.42, 0.66)]
    if bac:
        r = np.random.default_rng(seed); ms.append(Bo(w + 0.22, 0.15, 0.17, 0, -0.22, 0.10, 0, WOOD)); cs = ("#FF8FA6", "#FFD35C", "#FFFFFF", "#C9A2F5")
        ms += [Sp(0.095, 0.07, 0.08, -w * 0.46 + k * w * 0.31, -0.05 + r.uniform(-0.01, 0.03), 0.12, 0, mixc(H("#4E9A50"), H("#8CCB62"), np.array([r.uniform()]))[0], 6, 3) for k in range(4)] + [Sp(0.050, 0.045, 0.045, -w * 0.42 + k * w * 0.28, 0.02 + r.uniform(-0.01, 0.02), 0.17, 0, H(cs[int(r.integers(4))]), 5, 3) for k in range(4)]
    if balcon:
        W = w + 0.62; ms += [Bo(W, 0.07, 0.44, 0, -0.16, 0.20, 0, PIERRE)] + [Bo(W, 0.040, 0.040, 0, 0.39, 0.38, 0, FER), Bo(W, 0.025, 0.025, 0, -0.05, 0.38, 0, FER)] + [Bo(0.035, 0.035, 0.40, s * (W / 2 - 0.02), 0.39, 0.19, 0, FER) for s in (-1, 1)]
        ms += [Bo(0.022, 0.46, 0.022, x, -0.09, 0.38, 0, FER) for x in np.linspace(-W / 2 + 0.03, W / 2 - 0.03, 9)] + [Bo(0.022, 0.46, 0.022, s * (W / 2 - 0.02), -0.09, 0.20, 0, FER) for s in (-1, 1)]
    return ms


def vitrine(w=1.25, h=1.35, c=None, objets=()):
    """Devanture : grande vitre, cadre de couleur et ce qu'on y expose."""
    ms = [Bo(w + 0.20, h + 0.20, 0.09, 0, -0.10, 0.0, 3), Bo(w, h, 0.05, 0, 0.0, 0.040, 0, H("#BFE8F4"), glow=0.75)]
    if LOIN: return ms
    ms += [Bo(w + 0.26, 0.10, 0.22, 0, -0.18, 0.06, 0, PIERRE), Bo(w + 0.26, 0.07, 0.16, 0, h + 0.10, 0.04, 0, PIERRE)] + [Bo(0.030, h, 0.03, x, 0, 0.07, 3) for x in (-w / 6, w / 6)] + [Bo(w, 0.03, 0.03, 0, h * 0.72, 0.07, 3)]
    return ms + [m for o in objets for m in o]


def store(w, y, z, d=0.75, n=7, z1=1, z3=3):
    """Store raye, en pente douce, avec son feston."""
    tomb = 0.24; ms = []; M = np.degrees(np.arctan2(tomb, d))
    if LOIN: n = 3
    for i in range(n):
        x = -w / 2 + (i + 0.5) * w / n; zc = z1 if i % 2 else z3; b = Bo(w / n + 0.004, 0.03, d + 0.03, 0, 0, 0, zc); b.transform(T(x, y - tomb / 2, z + d / 2) @ Rx(M)); ms.append(b)
        ms.append(Ex([(-w / n / 2, 0), (w / n / 2, 0), (w / n / 2, -0.07), (0, -0.14), (-w / n / 2, -0.07)], 0.02, x, y - tomb + 0.01, z + d, zc, bevel=0.0))
    return ms + [Tu([(s * w / 2, y - tomb, z + d - 0.05), (s * w / 2, y - tomb - 0.45, z + 0.02)], 0.016, 0, WOOD_D, 4, n=2) for s in (-1, 1)]


def porte_ville(rz):
    """Porte a deux battants, imposte vitree et perron."""
    M = T(0, 0, rz); ms = [Ex(arch_poly(1.34, 2.24), 0.12, 0, 0, 0.02, 0, PIERRE, 0.0), Ex(arch_poly(1.10, 2.08), 0.08, 0, 0.06, 0.08, 3, bevel=0.0), Bo(1.62, 0.12, 0.62, 0, 0, 0.32, 0, PIERRE), Bo(1.02, 0.03, 0.42, 0, 0.115, 0.38, 3)]
    ms += [Bo(0.40, 0.62, 0.04, s * 0.26, 1.02, 0.135, 0, VITRE, glow=0.9) for s in (-1, 1)] + [Bo(0.40, 0.52, 0.035, s * 0.26, 0.32, 0.135, 0, WOOD_L) for s in (-1, 1)] + [Bo(0.025, 1.78, 0.03, 0, 0.12, 0.13, 0, WOOD_D)]
    if not LOIN: ms += [Sp(0.045, 0.045, 0.045, s * 0.085, 0.98, 0.175, 0, GOLD, 7, 5) for s in (-1, 1)] + [St(0.10, 0, 1.92, 0.135, 0, GOLD, 0.02)]
    return pose(ms, M)


def etages(rx, rz, ys, xs, h=1.02, cotes=True, arriere=True, volets=True, balcons=(), bacs=(), w=0.60, seed=0):
    """Rangees de fenetres : facade, cotes, arriere."""
    ms = []; k = seed
    for i, y in enumerate(ys):
        for j, x in enumerate(xs): k += 1; ms += pose(fen(w, h, volets, (i, j) in bacs or i in bacs, (i, j) in balcons or i in balcons, k), au_mur(rx, rz, y, x))
        if cotes:
            for a in (90, -90): k += 1; ms += pose(fen(w, h, False, seed=k), au_mur(rx, rz, y, a=a))
        if arriere: ms += [m for a in (162, -162) for m in pose(fen(w * 0.92, h * 0.94, False), au_mur(rx, rz, y, a=a))]
    return ms


def mur_ville(rx, rz, h, c=None):
    """Mur haut, decoupe en rangs pour que le degrade de lumiere reste doux."""
    ys = np.unique(np.r_[0.0, 0.5, 1.4, np.arange(2.4, h - 0.6, 1.2), h - 0.5, h]); w = wall_shell(rx, rz, [(0.02 if y < 1 else 0.0, y) for y in ys] + [(-0.10, h + 0.02), (-0.6, h + 0.05)], color=WHITE if c is None else c); w = z2(w, 2); w.grand_mur = True; return [w]


def corps_ville(rx, rz, h, bandes, seed=2, trou=0.75, c=None):
    ms = mur_ville(rx, rz, h, c) + corniche(rx, rz, 0.20, 0.09, 0.40, H("#CFC6D0"))
    for y in bandes: ms += corniche(rx, rz, y)
    return ms + porte_ville(rz)


def lierre_mur(rx, rz, h, seed, cote): return BA.lierre(rx, rz, h, seed, 60, (cote,))


# --------------------------------------------------------------------------- chapeaux de ville
def melon(rx, rz, h, k=1.0, c=None):
    return [bord(rx * 0.98, rz * 0.98, 0.42 * k, 0.0, 0.14, 0.0, 2, -0.08), dome(rx * 0.93, rz * 0.93, h, 0.04, e=2.7), ruban(rx * 0.935, rz * 0.935, 0.10, 0.30, 3)]


def canotier(rx, rz, h):
    hat = [bord(rx * 0.98, rz * 0.98, 0.62, 0.0, 0.10, 0.0, 2, 0.02), La([(1.0, 0), (1.0, h - 0.10), (0.97, h - 0.02), (0, h)], 0, 0.02, 0, 1, seg=36, rx=rx * 0.84, rz=rz * 0.84), ruban(rx * 0.845, rz * 0.845, 0.12, h * 0.48, 3)]
    return hat + [La([(1.0, 0), (1.010, 0.012), (1.0, 0.024)], 0, y, 0, 1, seg=30, rx=rx * 0.845, rz=rz * 0.845) for y in np.arange(h * 0.62, h - 0.08, 0.13)]


def haut(rx, rz, h, evase=1.05):
    return [bord(rx * 0.92, rz * 0.92, 0.55, 0.0, 0.14, 0.0, 2, -0.10), La([(1.0, 0.0), (0.975, h * 0.35), (0.99, h * 0.7), (evase, h - 0.10), (evase - 0.02, h - 0.02), (0, h)], 0, 0, 0, 1, seg=34, rx=rx * 0.82, rz=rz * 0.82), ruban(rx * 0.825, rz * 0.825, 0.08, 0.42, 3), La([(1.0, 0), (1.03, 0.02), (1.0, 0.045)], 0, 0.52, 0, 0, GOLD, 34, rx=rx * 0.82, rz=rz * 0.82)]


# --------------------------------------------------------------------------- boutiques
def mille_tiroirs():
    """Grand magasin : une commode geante aux tiroirs ouverts, sous un melon de verre."""
    rx, rz, h = 3.45, 2.55, 6.1; ms = corps_ville(rx, rz, h, (2.55, 4.35, 6.0), 3); r = np.random.default_rng(6)
    for x in (-2.0, 2.0): ms += pose(vitrine(1.45, 1.30), au_mur(rx, rz, 0.72, x))
    ms += store(2.0, 2.42, rz + 0.02, 0.85, 7)
    for i, y in enumerate((2.78, 3.56, 4.58, 5.34)):
        for j, x in enumerate((-1.95, 1.95)):
            d = (0.16, 0.62, 0.34, 0.20, 0.46, 0.16, 0.24, 0.66)[i * 2 + j]; M = au_mur(rx, rz, y, x, off=0.0); dr = [B(1.75, 0.62, d + 0.05, 0, 0, d / 2, 0, WOOD_L, r=0.03), B(1.86, 0.70, 0.08, 0, -0.04, d + 0.04, 3, r=0.03), Sp(0.085, 0.085, 0.07, -0.42, 0.31, d + 0.13, 0, GOLD, 9, 6), Sp(0.085, 0.085, 0.07, 0.42, 0.31, d + 0.13, 0, GOLD, 9, 6)]
            if d > 0.30: dr += [Sp(0.16, 0.13, 0.13, q, 0.66, d * 0.62, 0, mixc(H("#4E9A50"), H("#9BD66E"), np.array([r.uniform()]))[0], 7, 5) for q in np.linspace(-0.66, 0.66, 6)] + [m for q, c in ((-0.45, "#FF8FA6"), (0.05, "#FFD35C"), (0.5, "#C9A2F5")) for m in blossom(q, 0.80, d * 0.72, 0.15, H(c), Rx(30))]
            ms += pose(dr, M)
    ms += etages(rx, rz, (2.85, 4.62), (0.0,), 1.10, balcons=(0,), bacs=(1,), seed=3)
    hat = [bord(rx * 0.99, rz * 0.99, 0.62, 0.0, 0.18, 0.0, 2, -0.10), ruban(rx * 0.965, rz * 0.965, 0.10, 0.42, 3), dome(rx * 0.95, rz * 0.95, 1.95, 0.12, e=2.3, zone=0, c=H("#BFE6F2"))]; hat[-1].uv2[:, 1] = 0.75
    hat += [Tu([(np.sin(a) * rx * 0.962 * np.cos(t) ** 0.87, 0.14 + 1.96 * np.sin(t) ** 0.87, np.cos(a) * rz * 0.962 * np.cos(t) ** 0.87) for t in np.linspace(0.22, PI / 2, 10)], 0.042, 0, GOLD, 5) for a in np.linspace(0, 2 * PI, 11)[:-1]]
    hat += [La([(1.0, 0), (1.02, 0.03), (1.0, 0.06)], 0, y, 0, 0, GOLD, 30, rx=rx * 0.955 * q, rz=rz * 0.955 * q) for y, q in ((0.95, 0.915), (1.55, 0.72))] + [Sp(0.20, 0.20, 0.20, 0, 2.18, 0, 0, GOLD, 10, 7), St(0.26, 0, 2.60, 0, 0, GOLD, 0.07, glow=0.6)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.5, 1.4); return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[1.1, 1.5, rz + 0.4], [-2.0, 1.4, rz + 0.6], [2.0, 1.4, rz + 0.6]], ombre=(rx, rz, h, 1.9, 0.35))


def paillette():
    """Haute couture : un bibi penche, un noeud immense et une plume."""
    rx, rz, h = 2.72, 2.30, 5.2; ms = corps_ville(rx, rz, h, (2.50, 5.1), 5)
    for x in (-1.62, 1.62): ms += pose(vitrine(0.98, 1.36, objets=[mannequin(3 if x < 0 else 1)]), au_mur(rx, rz, 0.70, x))
    ms += store(1.7, 2.36, rz + 0.02, 0.70, 5, 1, 2) + etages(rx, rz, (2.85,), (-1.45, 0.0, 1.45), 1.45, balcons=((0, 1),), bacs=((0, 0), (0, 2)), seed=11, w=0.66)
    # guirlande de perles sous la corniche
    q = np.linspace(-1.05, 1.05, 27); ms += [Sp(0.045, 0.045, 0.045, *(lambda p: (p[0], 4.92 - 0.22 * abs(np.sin(a * 7.5)), p[1]))(on_wall(a, rx, rz, 0.12)[:2]), 0, H("#FFF6E8"), 6, 4) for a in q]
    hat = [La([(1.30, 0.0), (1.34, 0.06), (1.10, 0.34), (0.55, 0.50), (0, 0.54)], 0, 0, 0, 1, seg=36, rx=rx * 0.86, rz=rz * 0.86), ruban(rx * 1.10, rz * 1.10, 0.03, 0.12, 0, GOLD)]
    for s in (-1, 1):                                                       # le noeud
        for k, (L, W, up) in enumerate(((1.55, 0.72, 20), (1.05, 0.46, -28))):
            V = []; n = 9
            for t in np.linspace(0, 1, 9): w = W * (0.22 + 0.78 * np.sin(PI * min(1.0, t * 0.62 + 0.10))); V += [(s * L * t, w * np.sin(a) * 0.62, w * np.cos(a) * 0.62 * (0.55 + 0.45 * t)) for a in np.linspace(0, 2 * PI, n)]
            m = Mesh(V, grid_faces(9, n)); m.recompute_normals(); m.smooth_normals_by_position()
            if np.mean(np.sum(m.n * (m.v - m.v.mean(0)), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(col(3, None)); m.transform(T(0.12, 0.86, 0.35) @ Rz(s * up)); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] *= 0.78; hat += [z2(m, 3), z2(b, 3)]
    hat += [Sp(0.30, 0.34, 0.30, 0.12, 0.88, 0.35, 3, seg=12, rings=8), St(0.16, 0.12, 0.88, 0.68, 0, GOLD, 0.05, glow=0.4)]
    P = np.array(bezier([(-0.5, 0.55, -0.2), (-1.1, 1.6, -0.5), (-0.6, 2.7, -0.7), (0.5, 3.1, -0.9)], 18)); hat.append(Tu(P, [0.045, 0.012], 0, WHITE, 5)); hat += [leaf(0.62 * (0.45 + 0.55 * np.sin(PI * i / 17)), 0.085, T(*P[i]) @ Ry(18) @ Rz(np.degrees(np.arctan2(*(P[min(i + 1, 17)] - P[i - 1])[[1, 0]])) + s * 40), H("#FFF3F6") * (1.0 if s > 0 else 0.93), 0) for i in range(2, 18) for s in (-1, 1)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.10, 0) @ Rz(-9) @ Rx(4), 0.1, 0.6)
    ms += enseigne(rx * 0.90, 1.90, rz * 0.72, lambda: [St(0.17, 0, 0, 0, 0, GOLD, 0.03)]); return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0.95, 1.5, rz + 0.4], [-1.6, 1.4, rz + 0.5], [1.6, 1.4, rz + 0.5]], ombre=(rx, rz, h, 0.9, 0.4))


def mannequin(zone=3):
    return [Cy(0.02, 0.02, 0.42, 0, 0.02, 0.12, 0, GOLD, 6), La([(0.05, 0), (0.17, 0.06), (0.10, 0.34), (0.13, 0.52), (0.05, 0.60), (0.035, 0.68), (0, 0.69)], 0, 0.36, 0.12, zone, seg=12, rx=1.0, rz=0.62)]


def coiffeur():
    """Le salon porte une perruque bouclee, un peigne et trois bigoudis."""
    rx, rz, h = 2.60, 2.20, 4.7; ms = corps_ville(rx, rz, h, (2.45, 4.6), 7); r = np.random.default_rng(9)
    for x in (-1.55, 1.55): ms += pose(vitrine(0.92, 1.28), au_mur(rx, rz, 0.72, x))
    ms += store(1.7, 2.34, rz + 0.02, 0.70, 5, 2, 3) + etages(rx, rz, (2.80,), (-1.35, 0.0, 1.35), 1.10, bacs=((0, 1),), seed=17)
    # enseigne de barbier : cylindre a rubans
    for s in (-1, 1): ms += [Cy(0.12, 0.12, 0.62, s * 0.98, 1.15, rz + 0.16, 0, WHITE, 12), Sp(0.13, 0.08, 0.13, s * 0.98, 1.80, rz + 0.16, 0, GOLD, 10, 6), Sp(0.13, 0.07, 0.13, s * 0.98, 1.14, rz + 0.16, 0, GOLD, 10, 6)] + [Tu([(s * 0.98 + np.cos(t + p) * 0.125, 1.18 + t / 7.0 * 0.58, rz + 0.16 + np.sin(t + p) * 0.125) for t in np.linspace(0, 7, 16)], 0.022, z_, c, 4) for p, z_, c in ((0, 3, None), (PI, 1, None))]
    hat = [dome(rx * 1.02, rz * 1.02, 1.35, 0.0, e=2.3)]
    for ring, (y, q, n, s) in enumerate(((0.02, 1.10, 15, 0.42), (0.55, 1.02, 13, 0.42), (1.05, 0.78, 10, 0.42), (1.42, 0.42, 6, 0.40))):
        for i in range(n):
            a = (i + 0.5 * (ring % 2)) * 2 * PI / n; k = s * r.uniform(0.9, 1.12); c = np.array([np.sin(a) * rx * q, y, np.cos(a) * rz * q])
            hat.append(Sp(k, k * 0.92, k, *c, 1, seg=10, rings=7)); hat.append(Tu([(c[0] + np.cos(t) * k * (0.62 - t * 0.055) * np.cos(a) + np.sin(a) * k * 0.86, c[1] + np.sin(t) * k * (0.62 - t * 0.055), c[2] - np.cos(t) * k * (0.62 - t * 0.055) * np.sin(a) + np.cos(a) * k * 0.86) for t in np.linspace(0, 8.5, 17)], 0.045, 1, H("#FFFFFF") * 0.86, 4))
    for s in (-1, 1): hat += [Sp(0.30 - 0.03 * k, 0.26, 0.30 - 0.03 * k, s * (rx + 0.30), -0.35 - 0.40 * k, 0.55, 1, seg=10, rings=7) for k in range(4)] + [Sp(0.12, 0.10, 0.12, s * (rx + 0.30), -1.88, 0.55, 3, seg=8, rings=5)]
    for k, (x, a) in enumerate(((-0.75, 12), (0.05, -4), (0.85, -16))): hat += pose([Cy(0.21, 0.21, 0.78, 0, -0.39, 0, 3, seg=14), *[La([(0.215, 0), (0.24, 0.02), (0.215, 0.04)], 0, y, 0, 0, WHITE, 14) for y in (-0.30, -0.10, 0.10, 0.28)]], T(x, 1.92 - 0.10 * abs(x), 0.45) @ Rz(90 + a))
    hat += pose([B(0.95, 0.16, 0.06, 0, 0.42, 0, 0, GOLD, r=0.03)] + [B(0.055, 0.50, 0.045, -0.42 + 0.093 * k, -0.05, 0, 0, GOLD, r=0.012) for k in range(10)], T(1.15, 1.55, -0.55) @ Rz(-24) @ Rx(-12))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(2), 0.2, 1.1); ms += enseigne(-rx * 0.90, 1.88, rz * 0.70, lambda: [Tu([(-0.12, -0.14, 0), (0.08, 0.12, 0)], 0.020, 0, METAL, 5, n=2), Tu([(0.12, -0.14, 0), (-0.08, 0.12, 0)], 0.020, 0, METAL, 5, n=2)] + [La([(0.045, -0.012), (0.065, 0), (0.045, 0.012)], x, 0.15, 0, 3, seg=10, M=Rx(90)) for x in (-0.10, 0.10)])
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0.95, 1.5, rz + 0.4]], ombre=(rx, rz, h, 1.9, 0.35))


def casserole():
    """Le restaurant, sous sa casserole : le couvercle se souleve, ca sent bon."""
    rx, rz, h = 2.95, 2.35, 4.6; ms = corps_ville(rx, rz, h, (2.50, 4.5), 9); inox = H("#D5D8E4")
    for x in (-1.78, 1.78): ms += pose(vitrine(1.15, 1.30), au_mur(rx, rz, 0.72, x))
    ms += store(2.5, 2.40, rz + 0.02, 1.0, 9, 3, 2) + etages(rx, rz, (2.82,), (-1.7, -0.57, 0.57, 1.7), 1.02, bacs=(0,), seed=23, volets=False)
    hat = [La([(0.90, -0.02), (0.985, 0.10), (1.0, 0.24), (1.0, 1.30), (1.05, 1.36), (1.05, 1.42), (0.96, 1.42), (0.95, 0.4), (0, 0.4)], 0, 0, 0, 0, inox, 40, rx=rx * 0.98, rz=rz * 0.98), ruban(rx * 0.985, rz * 0.985, 0.42, 0.42, 1)]
    for s in (-1, 1): hat.append(Tu([(s * rx * 0.96, 0.72, -0.42), (s * (rx * 0.96 + 0.52), 0.80, -0.36), (s * (rx * 0.96 + 0.52), 0.80, 0.36), (s * rx * 0.96, 0.72, 0.42)], 0.085, 0, NOIR, 8))
    lid = [La([(1.04, 0.0), (1.06, 0.06), (0.80, 0.34), (0.35, 0.50), (0, 0.54)], 0, 0, 0, 1, seg=38, rx=rx * 0.98, rz=rz * 0.98), La([(1.0, 0), (1.03, 0.04), (1.0, 0.08)], 0, 0.0, 0, 0, inox, 38, rx=rx * 1.02, rz=rz * 1.02), Cy(0.07, 0.07, 0.22, 0, 0.52, 0, 0, NOIR, 8), Sp(0.26, 0.18, 0.26, 0, 0.82, 0, 0, NOIR, 12, 8)]
    hat += pose(lid, T(0.10, 1.58, 0) @ Rz(-9)) + [Sp(0.42, 0.30, 0.42, -rx * 0.55, 1.52, rz * 0.35, 0, H("#FFF3DC"), 10, 7), Sp(0.34, 0.26, 0.34, -rx * 0.70, 1.50, -rz * 0.10, 0, H("#F6E2B8"), 10, 7), Sp(0.24, 0.18, 0.24, -rx * 0.35, 1.52, rz * 0.62, 0, H("#FF8D78"), 9, 6)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.5); ms += enseigne(rx * 0.90, 1.86, rz * 0.72, lambda: [Tu([(-0.06, -0.15, 0), (-0.06, 0.15, 0)], 0.014, 0, METAL, 5, n=2), La([(0, 0), (0.05, 0.02), (0.04, 0.08), (0, 0.10)], 0.07, 0.05, 0, 0, METAL, 8), Tu([(0.07, -0.15, 0), (0.07, 0.08, 0)], 0.014, 0, METAL, 5, n=2)])
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0.95, 1.5, rz + 0.4], [0, 1.8, rz + 1.1]], fumee=[-1.7, h + 2.1, 0.4], ombre=(rx, rz, h, 1.7, 0.7))


def octave():
    """Musique et jouets : un grand tambour, ses baguettes, et un plumet de fanfare."""
    rx, rz, h = 2.65, 2.25, 4.6; ms = corps_ville(rx, rz, h, (2.45, 4.5), 11)
    for x in (-1.60, 1.60): ms += pose(vitrine(0.98, 1.30, objets=[[La([(0.02, 0), (0.20, 0.02), (0.13, 0.20), (0.17, 0.36), (0.04, 0.46), (0, 0.46)], 0, 0.10, 0.13, 0, H("#C97B3E"), 14, rz=0.35), Tu([(0, 0.5, 0.15), (0, 1.0, 0.15)], 0.022, 0, WOOD_D, 5, n=2)]]), au_mur(rx, rz, 0.70, x))
    ms += store(1.7, 2.34, rz + 0.02, 0.70, 7) + etages(rx, rz, (2.80,), (-1.40, 0.0, 1.40), 1.05, balcons=((0, 1),), seed=29)
    # une portee court sur la facade
    for k in range(3): q = np.linspace(-0.95, 0.95, 21); P = np.array([on_wall(a, rx, rz, 0.07) for a in q]); ms.append(Tu([(P[i][0], 4.10 + 0.10 * k + 0.09 * np.sin(q[i] * 5), P[i][1]) for i in range(21)], 0.013, 0, NOIR, 4))
    for i, a in enumerate(np.linspace(-0.85, 0.85, 7)): x, z, ny = on_wall(a, rx, rz, 0.10); y = 4.14 + 0.09 * np.sin(a * 5) + 0.10 * (i % 3); ms += [Sp(0.07, 0.052, 0.04, x, y, z, 3 if i % 2 else 1, seg=8, rings=5), Tu([(x + 0.06, y, z), (x + 0.06, y + 0.26, z)], 0.012, 0, NOIR, 4, n=2)]
    hat = [La([(1.0, 0.0), (1.0, 1.35), (0, 1.36)], 0, 0, 0, 1, seg=40, rx=rx * 0.98, rz=rz * 0.98)] + [La([(1.0, 0), (1.05, 0.03), (1.05, 0.17), (1.0, 0.20)], 0, y, 0, 0, GOLD, 40, rx=rx * 0.985, rz=rz * 0.985) for y in (-0.02, 1.20)] + [La([(0, 0), (0.94, 0), (0.94, 0.02), (0, 0.05)], 0, 1.38, 0, 0, H("#FFF6E6"), 36, rx=rx * 0.98, rz=rz * 0.98)]
    n = 20
    for i in range(n): a0, a1 = i * 2 * PI / n, (i + 1) * 2 * PI / n; f = lambda a, y: (np.sin(a) * rx * 1.02, y, np.cos(a) * rz * 1.02); hat.append(Tu([f(a0, 0.18 if i % 2 else 1.18), f(a1, 1.18 if i % 2 else 0.18)], 0.030, 0, WHITE, 4, n=5))
    for s, a in ((-1, 26), (1, -30)): hat += pose([Tu([(-1.35, 0, 0), (1.15, 0, 0)], [0.050, 0.075], 0, WOOD_L, 7, n=2), Sp(0.17, 0.14, 0.14, -1.42, 0, 0, 0, WOOD_L, 9, 6)], T(0.2 * s, 1.62, 0.5 * s) @ Ry(a + (180 if s > 0 else 0)) @ Rz(-5))
    hat += [Cy(0.10, 0.13, 0.24, -rx * 0.62, 1.40, -0.2, 0, GOLD, 10)] + [Sp(0.24 + 0.05 * np.sin(k * 0.9), 0.22, 0.24, -rx * 0.62 + 0.05 * k, 1.78 + k * 0.26, -0.2, 3, seg=9, rings=6) for k in range(6)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-2), 0.3, 1.5); ms += enseigne(rx * 0.90, 1.88, rz * 0.72, lambda: [Sp(0.08, 0.06, 0.04, -0.03, -0.10, 0, 3, seg=9, rings=6), Tu([(0.045, -0.10, 0), (0.045, 0.16, 0), (0.13, 0.08, 0)], 0.016, 3, seg=5, n=8)])
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0.95, 1.5, rz + 0.4]], ombre=(rx, rz, h, 1.45, 0.98))


def verriere():
    """La serre-fleuriste : murs de verre et canotier fleuri."""
    rx, rz, h = 2.85, 2.35, 3.7; fer = H("#F7F3EC"); ms = [z2(wall_shell(rx, rz, [(0.02, 0.0), (0.02, 0.62), (0.0, 0.64)], color=WHITE), 2)] + corniche(rx, rz, 0.20, 0.09, 0.40, H("#CFC6D0")) + porte_ville(rz)
    g = wall_shell(rx - 0.05, rz - 0.05, [(0.0, 0.60), (0.0, h)], color=H("#BDEAE4")); ms.append(z2(g, 0, 0.55))
    for a in np.linspace(0, 2 * PI, 23)[:-1]:
        x, z, ny = on_wall(a, rx, rz, 0.0)
        if abs(x) < 0.62 and z > 0: continue
        ms.append(Tu([(x, 0.6, z), (x, h, z)], 0.038, 0, fer, 5, n=2))
    for y in (0.64, 1.70, 2.72, h - 0.02): ms += corniche(rx, rz, y, 0.05, 0.07, fer)
    r = np.random.default_rng(5)                                            # la verdure derriere les vitres
    for i in range(46): a = r.uniform(0, 2 * PI); x, z, ny = on_wall(a, rx, rz, 0.03); ms.append(Sp(0.16, 0.15, 0.05, x, 0.72 + abs(r.normal(0, 0.55)), z, 0, mixc(H("#3E8A58"), H("#A6DB7C"), np.array([r.uniform()]))[0], 6, 4)) if not (abs(x) < 0.7 and z > 0) else None
    for a in (-58, -36, 36, 58, 92, -92): x, z, ny = on_wall(np.radians(a), rx, rz, 0.10); ms += [m for k in range(2) for m in blossom(x, 0.95 + 0.52 * k, z, 0.17, H(("#FF8FA6", "#FFD35C", "#C9A2F5", "#FFFFFF")[int(r.integers(4))]), Ry(ny) @ Rx(80))]
    ms += store(1.9, 2.42, rz + 0.04, 0.75, 7, 3, 2)
    hat = canotier(rx, rz, 1.35)
    for i, a in enumerate(np.linspace(-78, 78, 9)): x, z = np.sin(np.radians(a)) * rx * 0.93, np.cos(np.radians(a)) * rz * 0.93; hat += blossom(x, 0.36 + 0.10 * (i % 2), z, 0.40 - 0.03 * abs(i - 4), H(("#FF8FA6", "#FFFFFF", "#FFD35C", "#C9A2F5", "#FF9E7A")[i % 5]), Ry(a) @ Rx(80)) + [leaf(0.46, 0.14, T(x, 0.24, z) @ Ry(a) @ Rz(200 + i * 40) @ Rx(90))]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rx(3) @ Rz(4), 0.3, 1.3)
    for i, x in enumerate((-2.4, -1.9, -1.4, 1.4, 1.9, 2.4)): ms += incline(pot_fleuri(("#FF8FA6", "#FFD35C", "#C9A2F5", "#FFFFFF", "#FF9E7A", "#8CC4F4")[i], 0.20, 0.28), T(x, 0, rz + 0.42 + 0.16 * (i % 2)))
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0, 1.8, rz + 0.8], [0, 2.4, 0]], ombre=(rx, rz, h, 1.35, 0.95))


def palais_jeux():
    """Le palais des jeux : bonnet de fou a grelots et ampoules partout."""
    rx, rz, h = 3.05, 2.45, 4.6; ms = corps_ville(rx, rz, h, (4.5,), 15)
    for x in (-1.85, 1.85): ms += pose(vitrine(1.20, 1.50), au_mur(rx, rz, 0.70, x))
    # grand panneau lumineux
    M = T(0, 2.95, rz + 0.10); ms += pose([Ex(round_poly(1.75, 0.62), 0.14, 0, 0, 0, 1, bevel=0.03), Ex(round_poly(1.55, 0.44), 0.06, 0, 0, 0.12, 0, H("#FFF3CF"), 0.01, glow=0.9)] + [Sp(0.055, 0.055, 0.055, np.sign(np.cos(a)) * abs(np.cos(a)) ** 0.45 * 1.65, np.sign(np.sin(a)) * abs(np.sin(a)) ** 0.45 * 0.53, 0.16, 0, H("#FFE08A"), 7, 5, glow=1.0) for a in np.linspace(0, 2 * PI, 27)[:-1]] + [St(0.24, x, 0, 0.21, z_, None, 0.05) for x, z_ in ((-0.95, 3), (0.95, 3))] + [Ex(round_poly(0.24, 0.24), 0.06, 0, 0, 0.17, 3, bevel=0.02)] + [Sp(0.045, 0.045, 0.02, x, y, 0.24, 0, WHITE, 6, 4) for x, y in ((-0.10, 0.10), (0.10, -0.10), (0, 0), (0.10, 0.10), (-0.10, -0.10))], M)
    ms += etages(rx, rz, (2.9,), (), 1.0, seed=31); ms += store(1.8, 2.30, rz + 0.02, 0.70, 7, 1, 3)
    hat = [La([(1.04, -0.05), (1.06, 0.10), (1.0, 0.36)], 0, 0, 0, 0, GOLD, 40, rx=rx * 0.98, rz=rz * 0.98), dome(rx * 0.96, rz * 0.96, 1.05, 0.20, e=2.4)]
    horns = [((-1, 0.0), 1), ((1, 0.0), 3), ((0, 1), 3), ((0, -1), 1)]
    for (sx, sz), zc in (((-1, 0.25), 3), ((1, 0.25), 1), ((-0.35, -0.6), 1), ((0.45, -0.55), 3)):
        L = 2.7 if abs(sx) == 1 else 2.0; P = bezier([(sx * 0.5, 0.75, sz), (sx * L * 0.62, 2.55, sz * 1.1), (sx * L * 1.05, 2.45, sz * 1.2), (sx * L * 1.18, 1.35, sz * 1.25)], 14); hat.append(z2(sweep(P, np.linspace(0.78, 0.10, 14), 14, color=WHITE), zc)); e = P[-1]; hat += [Sp(0.22, 0.22, 0.22, e[0], e[1] - 0.16, e[2], 0, GOLD, 11, 8), B(0.30, 0.035, 0.05, e[0], e[1] - 0.24, e[2] + 0.18, 0, NOIR, r=0.01)]
    n = 14
    for i in range(n): a = i * 2 * PI / n; x, z = np.sin(a) * rx * 1.02, np.cos(a) * rz * 1.02; hat += [Ex([(-0.40, 0), (0.40, 0), (0, -0.62)], 0.06, 0, 0, 0, 1 if i % 2 else 3, bevel=0.01, M=T(x, 0.12, z) @ Ry(np.degrees(a))), Sp(0.085, 0.085, 0.085, x * 1.02, -0.56, z * 1.02, 0, GOLD, 7, 5)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.2)
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0, 2.9, rz + 1.0], [-1.8, 1.4, rz + 0.6], [1.8, 1.4, rz + 0.6]], ombre=(rx, rz, h, 1.9, 0.5))


def voisins():
    """La Maison des Voisins : cent boites aux lettres et un gros bonnet a pompon."""
    rx, rz, h = 2.75, 2.25, 4.3; ms = corps_ville(rx, rz, h, (2.45,), 17); r = np.random.default_rng(12); cs = ("#F08A7A", "#8CC4F4", "#FFD166", "#8DCFB0", "#C9A2F5", "#FFF3DE")
    for x in (-1.62, 1.62):                                                 # murs de boites aux lettres
        M = au_mur(rx, rz, 0.70, x); ms += pose([B(1.10, 1.36, 0.10, 0, -0.04, 0, 0, WOOD, r=0.02)] + [m for i in range(4) for j in range(5) for m in (Bo(0.225, 0.215, 0.06, -0.375 + 0.25 * i, 0.03 + 0.25 * j, 0.075, 0, H(cs[int(r.integers(6))])), Bo(0.12, 0.020, 0.02, -0.375 + 0.25 * i, 0.16 + 0.25 * j, 0.112, 0, NOIR))], M)
    ms += store(1.7, 2.34, rz + 0.02, 0.70, 5, 3, 2) + etages(rx, rz, (2.80,), (-1.45, 0.0, 1.45), 1.02, bacs=(0,), seed=37)
    hat = [La([(1.0, -0.05), (1.10, 0.02), (1.12, 0.30), (1.10, 0.58), (1.0, 0.64)], 0, 0, 0, 3, seg=40, rx=rx * 0.98, rz=rz * 0.98)] + [Tu([(np.sin(a) * rx * 1.09, 0.0, np.cos(a) * rz * 1.09), (np.sin(a) * rx * 1.10, 0.60, np.cos(a) * rz * 1.10)], 0.130, 3, seg=6, n=2) for a in np.linspace(0, 2 * PI, 61)[:-1]]
    hat += [dome(rx * 0.99, rz * 0.99, 2.05, 0.45, e=2.1)]
    for k in range(5):                                                      # mailles : rangs de chevrons
        t = 0.20 + k * 0.22; q = np.cos(t) ** 0.95; y = 0.45 + 2.05 * np.sin(t) ** 0.95; n = int(34 * q) // 2 * 2
        hat.append(Tu([(np.sin(a) * rx * 1.0 * q, y + 0.07 * (i % 2), np.cos(a) * rz * 1.0 * q) for i, a in enumerate(np.linspace(0, 2 * PI, n + 1))], 0.035, 3 if k % 2 else 0, None if k % 2 else WHITE, 4, caps=False))
    hat += [Sp(0.13, 0.13, 0.13, *(np.array([np.sin(b) * np.cos(e), np.sin(e), np.cos(b) * np.cos(e)]) * 0.46 + np.array([0, 2.78, 0])), 0, H("#FFF6E8") * r.uniform(0.94, 1.0), 6, 4) for b, e in zip(np.arange(60) * 2.399, np.arcsin(np.linspace(-0.98, 0.98, 60)))] + [Sp(0.44, 0.44, 0.44, 0, 2.78, 0, 0, H("#FFF6E8"), 12, 8)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.03, 0) @ Rz(3), 0.4, 1.5); return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[0.95, 1.5, rz + 0.4]], ombre=(rx, rz, h, 2.4, 0.3))


# --------------------------------------------------------------------------- immeubles
def imm_melon():
    rx, rz, h = 2.70, 2.25, 6.6; ms = corps_ville(rx, rz, h, (2.45, 4.50, 6.5), 21)
    for x in (-1.55, 1.55): ms += pose(fen(0.70, 1.15, True, True, seed=2), au_mur(rx, rz, 0.88, x))
    ms += etages(rx, rz, (2.80, 4.82), (-1.5, 0, 1.5), balcons=((0, 1), (1, 0), (1, 2)), bacs=((0, 0), (0, 2)), seed=40) + lanterne(0.95, 1.36, rz + 0.30)
    ms += coiffe(melon(rx, rz, 1.35), rx, rz, T(0, h + 0.05, 0) @ Rz(-3), 0.3, 1.2) + cheminee(1.4, h + 0.9, -0.6); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]], fumee=[1.4, h + 2.0, -0.6], ombre=(rx, rz, h, 1.35, 0.5))


def cheminee(x, y, z):
    return [B(0.42, 0.95, 0.42, x, y - 0.1, z, 0, H("#D98A70"), r=0.03), B(0.52, 0.10, 0.52, x, y + 0.80, z, 0, PIERRE, r=0.02), Cy(0.10, 0.09, 0.22, x, y + 0.88, z, 0, H("#C9744F"), 9)]


def imm_canotier():
    rx, rz, h = 2.60, 2.20, 8.5; ms = corps_ville(rx, rz, h, (2.45, 4.45, 6.45, 8.4), 23)
    for x in (-1.5, 1.5): ms += pose(fen(0.70, 1.15, True, seed=2), au_mur(rx, rz, 0.88, x))
    ms += etages(rx, rz, (2.78, 4.78, 6.78), (-1.42, 0, 1.42), balcons=((0, 0), (0, 2), (1, 1), (2, 0), (2, 2)), bacs=((1, 0), (1, 2), (2, 1)), seed=50) + lanterne(-0.95, 1.36, rz + 0.30) + lierre_mur(rx, rz, 6.5, 6, 72)
    ms += coiffe(canotier(rx, rz, 0.95), rx, rz, T(0, h + 0.05, 0) @ Rz(3), 0.2, 1.0); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[-0.95, 1.36, rz + 0.30]], ombre=(rx, rz, h, 0.95, 0.95))


def imm_pointu():
    rx, rz, h = 2.65, 2.25, 6.4; ms = corps_ville(rx, rz, h, (2.45, 4.45, 6.3), 25)
    for x in (-1.52, 1.52): ms += pose(fen(0.70, 1.15, True, True, seed=5), au_mur(rx, rz, 0.88, x))
    ms += etages(rx, rz, (2.78, 4.74), (-1.45, 0, 1.45), balcons=((1, 1),), bacs=((0, 0), (0, 1), (0, 2)), seed=60) + lanterne(0.95, 1.36, rz + 0.30); HT = 3.6
    hat = [bord(rx * 0.98, rz * 0.98, 0.34, 0.0, 0.14, 0.0, 2, 0.06), La([(1.0, 0), (0.80, 0.55), (0.42, 1.75), (0.14, 2.9), (0.03, HT), (0, HT)], 0, 0.02, 0, 1, seg=34, rx=rx * 0.97, rz=rz * 0.97)] + [La([(1.0, 0), (1.03, 0.03), (1.0, 0.07)], 0, y, 0, 3, seg=32, rx=rx * 0.97 * q, rz=rz * 0.97 * q) for y, q in ((0.60, 0.79), (1.15, 0.61), (1.80, 0.415))]
    for x in (-0.95, 0.95): hat += pose([B(0.70, 0.75, 0.70, 0, 0, -0.20, 2, r=0.03), *pose(fen(0.42, 0.54, False), T(0, 0.06, 0.16)), Ex([(-0.48, 0), (0.48, 0), (0, 0.42)], 0.80, 0, 0.74, -0.16, 1, bevel=0.02)], T(x, 0.22, rz * 0.80))
    hat += [Sp(0.12, 0.12, 0.12, 0, HT + 0.06, 0, 0, GOLD, 9, 6), St(0.20, 0, HT + 0.36, 0, 0, GOLD, 0.05, glow=0.5)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.03, 0), 0.4, 1.2); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]], ombre=(rx, rz, h, 3.6, 0.03))


def imm_haut():
    rx, rz, h = 2.45, 2.10, 10.2; ms = corps_ville(rx, rz, h, (2.45, 4.40, 6.35, 8.30, 10.1), 27)
    for x in (-1.42, 1.42): ms += pose(fen(0.62, 1.15, True, seed=5), au_mur(rx, rz, 0.88, x))
    ms += etages(rx, rz, (2.76, 4.71, 6.66, 8.61), (-1.30, 0, 1.30), balcons=((0, 1), (1, 1), (2, 1), (3, 1)), bacs=((0, 0), (0, 2), (2, 0), (2, 2)), seed=70, w=0.56) + lanterne(0.95, 1.36, rz + 0.30)
    ms += coiffe(haut(rx, rz, 1.9), rx, rz, T(0, h + 0.05, 0) @ Rz(-2), 0.3, 1.2); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]], ombre=(rx, rz, h, 1.9, 0.85))


def imm_beret():
    rx, rz, h = 2.80, 2.30, 4.75; ms = corps_ville(rx, rz, h, (2.45, 4.65), 29)
    for x in (-1.62, 1.62): ms += pose(fen(0.72, 1.15, True, True, seed=8), au_mur(rx, rz, 0.88, x))
    ms += etages(rx, rz, (2.80,), (-1.55, 0, 1.55), balcons=((0, 0), (0, 2)), bacs=((0, 1),), seed=80) + lanterne(-0.95, 1.36, rz + 0.30) + lierre_mur(rx, rz, 4.4, 9, -70)
    hat = [dome(rx * 1.26, rz * 1.28, 1.10, 0.32, e=2.5, f=0.012), ruban(rx * 1.02, rz * 1.02, -0.08, 0.26, 3), Tu([(0.0, 1.40, 0), (0.03, 1.62, 0.02), (0.12, 1.74, 0.02)], [0.085, 0.055], 1, seg=8, n=6)]; under = La([(1.03, 0.10), (1.20, 0.18), (1.26, 0.33)], 0, 0, 0, 1, seg=34, rx=rx, rz=rz * 1.01); under.c[:, :3] *= 0.86; hat.append(under)
    ms += coiffe(hat, rx, rz, T(0.10, h + 0.04, 0) @ Rz(-5)); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[-0.95, 1.36, rz + 0.30]], ombre=(rx * 1.1, rz * 1.1, h, 1.3, 0.5))


# --------------------------------------------------------------------------- les maisons de defis (voir tools/art/defis.py pour l'interieur)
def arene():
    """L'arene Boum : un enorme casque de mousse, et une paire de gants dans chaque vitrine."""
    rx, rz, h = 2.85, 2.35, 4.7; ms = corps_ville(rx, rz, h, (2.45, 4.6), 41)
    gant = lambda s: [Sp(0.20, 0.23, 0.10, s * 0.24, 0.66, 0.10, 1, None, 14, 9), Sp(0.085, 0.13, 0.07, s * 0.07, 0.62, 0.13, 1, None, 10, 7), Bo(0.26, 0.15, 0.13, s * 0.25, 0.33, 0.10, 0, WHITE)]
    for x in (-1.78, 1.78): ms += pose(vitrine(1.05, 1.40, objets=(gant(-1), gant(1))), au_mur(rx, rz, 0.72, x))
    ms += etages(rx, rz, (2.85,), (-1.60, 1.60), 1.0, seed=91) + store(1.75, 2.32, rz + 0.02, 0.70, 5, 1, 3) + lanterne(-1.05, 1.36, rz + 0.30) + lanterne(1.05, 1.36, rz + 0.30)
    hat = [dome(rx * 1.00, rz * 1.00, 1.75, 0.16, e=2.5)] + [Tu([(np.sin(a) * rx * 1.02, 0.12, np.cos(a) * rz * 1.02) for a in np.linspace(0, 2 * PI, 41)], 0.30, 3, None, 9)]
    for s in (-1, 0, 1):                                                    # les boudins, d'avant en arriere
        hat.append(Tu([(s * rx * 0.46 * (0.55 + 0.45 * np.cos(t)), 0.16 + 1.86 * np.sin(max(t, 0.02) if t < PI else PI) ** 0.86 * (0.92 if s else 1.0), rz * 0.99 * np.cos(t)) for t in np.linspace(0.10, PI - 0.10, 22)], 0.17, 3, None, 8))
    for s in (-1, 1): hat += [Sp(0.34, 0.62, 0.66, s * rx * 1.03, -0.02, 0.05, 1, None, 18, 11), Sp(0.13, 0.30, 0.34, s * (rx * 1.03 + 0.27), -0.02, 0.05, 3, None, 14, 9)]
    hat += [St(0.52, 0, 0.78, rz * 1.02 + 0.10, 0, GOLD, 0.10, glow=0.35)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-2), 0.4, 1.2)
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[-1.05, 1.36, rz + 0.30], [1.05, 1.36, rz + 0.30]], ombre=(rx, rz, h, 1.9, 0.6))


def stade():
    """Le Stade : un ballon plus grand que la maison en guise de chapeau, un petit but dans chaque vitrine, et des fanions."""
    from stade import pastille
    rx, rz, h = 2.85, 2.35, 4.7; ms = corps_ville(rx, rz, h, (2.45, 4.6), 47)
    but_ = [Tu([(-0.42, 0.10, 0.06), (-0.42, 0.62, 0.06), (0.42, 0.62, 0.06), (0.42, 0.10, 0.06)], 0.030, 0, WHITE, 7)] + [Tu([(x, 0.10, 0.02), (x, 0.60, 0.02)], 0.007, 0, WHITE, 4) for x in np.linspace(-0.34, 0.34, 6)] + [Tu([(-0.42, y, 0.02), (0.42, y, 0.02)], 0.007, 0, WHITE, 4) for y in (0.24, 0.38, 0.52)] + [Sp(0.15, 0.15, 0.15, 0.13, 0.25, 0.14, 1, None, 14, 10)]
    for x in (-1.78, 1.78): ms += pose(vitrine(1.05, 1.40, objets=(but_,)), au_mur(rx, rz, 0.72, x))
    ms += etages(rx, rz, (2.85,), (-1.60, 1.60), 1.0, seed=93) + store(1.75, 2.32, rz + 0.02, 0.70, 5, 1, 3) + lanterne(-1.05, 1.36, rz + 0.30) + lanterne(1.05, 1.36, rz + 0.30)
    R = 2.62; g = (1 + 5 ** 0.5) / 2; V = [np.array(v, float) / np.linalg.norm(v) for v in [(0, s, t * g) for s in (-1, 1) for t in (-1, 1)] + [(s, t * g, 0) for s in (-1, 1) for t in (-1, 1)] + [(s * g, 0, t) for s in (-1, 1) for t in (-1, 1)]]
    hat = [Sp(R, R, R, 0, R * 0.62, 0, 0, WHITE, 44, 28)]
    for i, n in enumerate(V):
        if n[1] > -0.55: q = pastille(n, R, 0.40, 1 + i % 3); q.transform(T(0, R * 0.62, 0)); hat.append(q)
    for i in range(12):
        for j in range(i):
            if abs(np.linalg.norm(V[i] - V[j]) - 1.0514) < 0.01 and V[i][1] + V[j][1] > -0.7: a, b_ = V[i], V[j]; P = [a * (1 - t) + b_ * t for t in np.linspace(0.34, 0.66, 7)]; hat.append(Tu([tuple(p / np.linalg.norm(p) * R * 1.0 + np.array([0, R * 0.62, 0])) for p in P], 0.045, 0, H("#AAB4D0"), 5))
    hat += [Tu([(np.sin(a) * rx * 0.98, 0.10, np.cos(a) * rz * 0.98) for a in np.linspace(0, 2 * PI, 41)], 0.30, 1, None, 9)] + [Tu([(np.sin(a) * rx * 1.00, 0.44, np.cos(a) * rz * 1.00) for a in np.linspace(0, 2 * PI, 41)], 0.16, 3, None, 8)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-4), 0.4, 1.2)
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[-1.05, 1.36, rz + 0.30], [1.05, 1.36, rz + 0.30]], ombre=(rx, rz, h, 2.4, 0.6))


def manoir():
    """Le manoir des Ombres : une haute maison grise sous un chapeau de sorcier tout tordu, et des yeux derriere les vitres."""
    rx, rz, h = 2.70, 2.30, 6.3; ms = corps_ville(rx, rz, h, (2.45, 4.45, 6.2), 43); VIOLET_ = H("#6B4FC0"); ORANGE = H("#FFC46B")
    for x in (-1.55, 1.55): ms += pose(fen(0.72, 1.20, True, seed=3), au_mur(rx, rz, 0.86, x))
    ms += etages(rx, rz, (2.80, 4.76), (-1.48, 0, 1.48), 1.08, balcons=((1, 1),), seed=95) + lierre_mur(rx, rz, 5.6, 8, 70) + lierre_mur(rx, rz, 3.6, 5, -66)
    for y, x in ((3.28, -1.48), (5.22, 1.48), (5.26, 0.0)):                 # quelqu'un regarde
        M = au_mur(rx, rz, y, x); ms += pose([Sp(0.062, 0.085, 0.030, s * 0.105, 0, 0.075, 0, ORANGE, 10, 7, glow=1.0) for s in (-1, 1)] + [Sp(0.022, 0.050, 0.020, s * 0.105, 0, 0.105, 0, NOIR, 7, 5) for s in (-1, 1)], M)
    for s in (-1, 1): ms += lanterne(s * 0.98, 1.36, rz + 0.30)
    HT = 4.0; P = bezier([(0, 0.05, 0), (0.05, 1.5, 0), (0.10, 2.7, 0.0), (0.95, HT + 0.2, 0.1), (1.85, HT - 0.75, 0.25)], 20); R_ = np.interp(np.linspace(0, 1, 20), [0, 0.12, 0.45, 0.72, 0.9, 1.0], [2.30, 1.78, 0.98, 0.46, 0.20, 0.05])
    cone = z2(sweep(P, R_, 26, color=col(1, None), caps=True), 1); cone.v[:, 2] *= rz / rx
    hat = [bord(rx * 1.02, rz * 1.02, 0.78, 0.0, 0.15, 0.10, 3, -0.14), cone, ruban(rx * 0.865, rz * 0.865, 0.10, 0.42, 3), Ex(round_poly(0.62, 0.50, 0.06) if False else [(-0.31, -0.25), (0.31, -0.25), (0.31, 0.25), (-0.31, 0.25)], 0.08, 0, 0.32, rz * 0.90, 0, GOLD, 0.02), Ex([(-0.19, -0.14), (0.19, -0.14), (0.19, 0.14), (-0.19, 0.14)], 0.05, 0, 0.32, rz * 0.90 + 0.05, 0, NOIR, 0.01)]
    hat += [Ex([(-0.28, -0.24), (0.26, -0.20), (0.30, 0.22), (-0.22, 0.27)], 0.03, 0, 0, 0, 3, None, 0.01, M=T(-0.62, 1.52, rz * 0.62) @ Rx(-24) @ Rz(12))] + [Bo(0.03, 0.10, 0.03, x, y, 0, 0, WHITE).transform(T(-0.62, 1.50, rz * 0.62 + 0.03) @ Rx(-24) @ Rz(12)) for x, y in ((-0.25, 0.20), (0.0, 0.22), (0.24, 0.16), (-0.24, -0.28), (0.0, -0.27), (0.24, -0.24))]
    tip = P[-1]; hat += [Tu([tuple(tip), (tip[0] + 0.04, tip[1] - 0.22, tip[2])], 0.014, 0, GOLD, 5), St(0.24, tip[0] + 0.05, tip[1] - 0.44, tip[2] + 0.02, 0, GOLD, 0.06, glow=0.7)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.03, 0) @ Rz(2), 0.4, 1.5)
    return ms, dict(taille=[rx + 0.12, rz + 0.14], lum=[[-0.98, 1.36, rz + 0.30], [0.98, 1.36, rz + 0.30]], ombre=(rx, rz, h, 3.6, 0.06))


def parcours():
    """Le Grand Parcours : une casquette de toutes les couleurs, avec son helice, et des modules de mousse en vitrine."""
    rx, rz, h = 2.85, 2.35, 4.5; ms = corps_ville(rx, rz, h, (2.45, 4.4), 47)
    mousse = lambda s: [Bo(0.34, 0.30, 0.16, -0.26, 0.02, 0.09, 1 if s > 0 else 3), Bo(0.34, 0.30, 0.16, 0.10, 0.02, 0.09, 0, H("#FFD166")), Bo(0.34, 0.30, 0.16, -0.08, 0.33, 0.09, 3 if s > 0 else 1), Sp(0.13, 0.13, 0.09, 0.38, 0.16, 0.12, 0, H("#7FD9B4"), 12, 8)]
    for x in (-1.78, 1.78): ms += pose(vitrine(1.05, 1.40, objets=(mousse(np.sign(x)),)), au_mur(rx, rz, 0.72, x))
    ms += etages(rx, rz, (2.78,), (-1.60, 0.0, 1.60), 1.0, bacs=((0, 1),), seed=97) + store(1.75, 2.32, rz + 0.02, 0.70, 7, 1, 3) + lanterne(-1.05, 1.36, rz + 0.30)
    hat = []; n = 8; HD = 1.70
    for k in range(n):                                                      # huit quartiers, trois couleurs
        a0, a1 = k * 2 * PI / n, (k + 1) * 2 * PI / n; A = np.linspace(a0, a1, 6); Tt = np.linspace(0, PI / 2, 8); V = [(np.sin(a) * rx * 1.0 * np.cos(t) ** 0.8, 0.10 + HD * np.sin(t) ** 0.86, np.cos(a) * rz * 1.0 * np.cos(t) ** 0.8) for a in A for t in Tt]
        m = Mesh(np.array(V), grid_faces(6, 8)); m.recompute_normals()
        if np.mean(np.sum(m.n * m.v, 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        zc, cc = [(1, None), (0, H("#FFD166")), (3, None), (0, H("#7FD9B4"))][k % 4]; m.c[:, :3] = col(zc, cc)[:3]; m.mat = "objet"; hat.append(z2(m, zc)); hat.append(Tu([(np.sin(a0) * rx * 1.005 * np.cos(t) ** 0.8, 0.11 + HD * np.sin(t) ** 0.86, np.cos(a0) * rz * 1.005 * np.cos(t) ** 0.8) for t in np.linspace(0, PI / 2 - 0.02, 12)], 0.035, 0, WHITE, 5))
    hat += [Tu([(np.sin(a) * rx * 1.02, 0.08, np.cos(a) * rz * 1.02) for a in np.linspace(0, 2 * PI, 41)], 0.14, 0, WHITE, 7)]
    vis = Ex([(np.sin(a) * rx * 0.92, np.cos(a) * 1.35) for a in np.linspace(-PI / 2, PI / 2, 17)], 0.10, 0, 0, 0, 1, None, 0.03, M=T(0, 0.02, rz * 0.80) @ Rx(98)); hat.append(vis)
    hat += [Cy(0.07, 0.06, 0.52, 0, HD + 0.02, 0, 0, METAL, 9), Sp(0.13, 0.11, 0.13, 0, HD + 0.60, 0, 0, GOLD, 12, 8)]
    for s, zc in ((1, 1), (-1, 3)): hat.append(Ex([(0.05, -0.06), (0.75, -0.26), (1.30, -0.20), (1.42, 0.0), (1.30, 0.20), (0.75, 0.24), (0.05, 0.06)], 0.05, 0, 0, 0, zc, None, 0.015, M=T(0, HD + 0.60, 0) @ Ry(24 + (0 if s > 0 else 180)) @ Rx(-72)))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(3), 0.4, 1.2)
    return ms, dict(taille=[rx + 0.14, rz + 0.16], lum=[[-1.05, 1.36, rz + 0.30]], ombre=(rx, rz, h, 1.8, 0.4))


# --------------------------------------------------------------------------- grande tour
def grande_tour():
    """Trois hauts-de-forme empiles, quatre cadrans et une etoile au sommet."""
    rx, rz, h = 3.30, 3.05, 5.6; ms = corps_ville(rx, rz, h, (3.05, 5.5), 31); r = np.random.default_rng(3)
    ms += [Ex(arch_poly(2.3, 2.75), 0.16, 0, 0.05, rz - 0.02, 0, PIERRE, 0.03), Ex(arch_poly(1.9, 2.45), 0.10, 0, 0.05, rz + 0.10, 3, bevel=0.02)] + pose(porte_ville(rz), T(0, 0, 0.20)) + [B(3.4, 0.12, 1.5, 0, -0.06, rz + 0.55, 0, PIERRE, r=0.04), B(1.0, 0.03, 1.3, 0, 0.065, rz + 0.62, 0, H("#C9485B"), r=0.01)]
    for x in (-2.0, 2.0): ms += pose(vitrine(1.05, 1.55), au_mur(rx, rz, 0.80, x))
    ms += etages(rx, rz, (3.45,), (-2.0, -0.70, 0.70, 2.0), 1.35, balcons=(0,), seed=90, w=0.62)
    y = h
    for k, (q, H1) in enumerate(((0.92, 5.4), (0.74, 4.6), (0.56, 3.4))):   # les trois chapeaux
        a, b = rx * q, rz * q; tier = [bord(a, b, 0.70 - 0.12 * k, 0.0, 0.18, 0.0, 2, -0.12), La([(1.0, 0.0), (0.965, H1 * 0.35), (0.98, H1 * 0.75), (1.05, H1 - 0.12), (1.03, H1 - 0.02), (0, H1)], 0, 0, 0, 1, seg=40, rx=a, rz=b), ruban(a * 1.0, b * 1.0, 0.10, 0.62, 3), La([(1.0, 0), (1.03, 0.03), (1.0, 0.07)], 0, 0.74, 0, 0, GOLD, 38, rx=a, rz=b), La([(1.05, 0), (1.09, 0.05), (1.05, 0.11)], 0, H1 - 0.10, 0, 0, GOLD, 38, rx=a, rz=b)]
        n = 14                                                               # rambarde autour du bord
        tier += [Tu([(np.sin(t) * (a + 0.50 - 0.10 * k), 0.14, np.cos(t) * (b + 0.50 - 0.10 * k)), (np.sin(t) * (a + 0.50 - 0.10 * k), 0.56, np.cos(t) * (b + 0.50 - 0.10 * k))], 0.020, 0, GOLD, 4, n=2) for t in np.linspace(0, 2 * PI, 25)[:-1]] + [Tu([(np.sin(t) * (a + 0.50 - 0.10 * k), 0.58, np.cos(t) * (b + 0.50 - 0.10 * k)) for t in np.linspace(0, 2 * PI, 41)], 0.030, 0, GOLD, 5, caps=False)]
        for t in np.radians([0, 90, 180, 270]):
            f = lambda yy, off=0.02: T(np.sin(t) * (a * 0.985 + off), yy, np.cos(t) * (b * 0.985 + off)) @ Ry(np.degrees(t))
            if k == 1: tier += pose([La([(0, 0), (0.92, 0), (0.92, 0.07), (0, 0.08)], 0, 0, 0, 0, CREAM, 34, glow=0.85), La([(0.90, 0), (1.06, 0.07), (0.90, 0.16)], 0, 0, 0, 0, GOLD, 34)] + [Sp(0.05, 0.025, 0.05, np.sin(u) * 0.76, 0.09, np.cos(u) * 0.76, 0, H("#5B4A7A"), 6, 4) for u in np.linspace(0, 2 * PI, 13)[:-1]], f(2.55) @ Rx(91))
            else: tier += [m for yy in ((1.35, 3.25) if k == 0 else (1.25,)) for m in pose(fen(0.62, 1.25, False), f(yy, 0.0))]
        if k != 1: tier += [m for t in np.radians([45, 135, 225, 315]) for yy in ((1.35, 3.25) if k == 0 else (1.25,)) for m in pose(fen(0.52, 1.10, False), T(np.sin(t) * a * 0.985, yy, np.cos(t) * b * 0.985) @ Ry(np.degrees(t)))]
        ms += pose(tier, T(0, y, 0)); y += H1
    ms += [La([(0.62, 0), (0.45, 0.10), (0.16, 0.40), (0.12, 1.2), (0, 1.25)], 0, y, 0, 0, GOLD, 18), Sp(0.24, 0.24, 0.24, 0, y + 1.30, 0, 0, GOLD, 12, 8), St(0.95, 0, y + 2.10, 0, 0, GOLD, 0.26, glow=1.0)]
    z1 = rz * 0.74 * 0.985 + 0.12; yk = h + 5.4 + 2.55
    return ms, dict(taille=[rx + 0.16, rz + 0.16], lum=[[1.0, 1.7, rz + 0.8], [-1.0, 1.7, rz + 0.8], [0, y + 2.3, 1.2]], seuil=[0, rz + 1.75], porte=[0, rz + 0.45], cadrans=[[0, yk, z1, 0], [rx * 0.74 * 0.985 + 0.12, yk, 0, 90], [0, yk, -z1, 180], [-(rx * 0.74 * 0.985 + 0.12), yk, 0, 270]], sommet=round(y, 2), ombre=(rx, rz, h, 13.4, 0.55))


# --------------------------------------------------------------------------- l'embarcadere (sur l'ile du joueur) et le paquebot
def grand_port():
    """La gare maritime : casquette de capitaine, pendule et grandes baies."""
    rx, rz, h = 3.05, 2.25, 2.75; ms = corps(rx, rz, h, fen=(), cote=True, bois_=H("#7FA6C4"), seed=33, sur=0.30)
    for x in (-1.80, 1.80): ms += pose(vitrine(1.15, 1.35), au_mur(rx, rz, 0.70, x))
    ms += store(2.2, 2.30, rz + 0.02, 0.85, 7, 3, 1)
    band = [La([(1.0, -0.10), (1.06, -0.04), (1.06, 0.56), (1.0, 0.62)], 0, 0, 0, 3, seg=38, rx=rx, rz=rz)] + [La([(1.05, 0), (1.085, 0.035), (1.05, 0.07)], 0, yy, 0, 0, GOLD, 38, rx=rx, rz=rz) for yy in (0.02, 0.44)]
    top = dome(rx * 1.30, rz * 1.32, 1.05, 0.80, e=2.6, f=0.02); under = La([(1.02, 0.56), (1.26, 0.72), (1.30, 0.82)], 0, 0, 0, 1, seg=38, rx=rx, rz=rz * 1.01); a = np.linspace(-0.85, 0.85, 17); V = []
    for d, dy in ((0.0, 0.0), (0.62, -0.12), (1.05, -0.34), (1.03, -0.41), (0.55, -0.20), (0.0, -0.08)):
        for q in a: w = np.cos(q / 0.85 * PI / 2) ** 0.45 if abs(q) < 0.849 else 0.02; V.append((np.sin(q) * (rx * 1.05 + d * w), dy * w, np.cos(q) * (rz * 1.05 + d * w)))
    vis = Mesh(V, grid_faces(6, 17)); vis.recompute_normals(); vis.smooth_normals_by_position()
    if vis.n[17:34, 1].mean() < 0: vis.f = vis.f[:, ::-1]; vis.n = -vis.n
    vis.color(H("#2E2D4A")); hat = band + [top, under, z2(vis)]
    ecu = [La([(0, 0), (0.44, 0), (0.44, 0.05), (0, 0.06)], 0, 0, 0, 0, CREAM, 26, M=Rx(90), glow=0.5), La([(0.42, 0), (0.54, 0.05), (0.42, 0.11)], 0, 0, 0, 0, GOLD, 26, M=Rx(90))] + [Sp(0.030, 0.030, 0.018, np.sin(u) * 0.34, np.cos(u) * 0.34, 0.065, 0, H("#5B4A7A"), 6, 4) for u in np.linspace(0, 2 * PI, 13)[:-1]]
    ecu += [leaf(0.34, 0.075, T(s * 0.62 * np.cos(t), 0.62 * np.sin(t), 0.02) @ Rz(np.degrees(t) + 70 if s > 0 else 110 - np.degrees(t)) @ Rx(90), GOLD, 0) for s in (-1, 1) for t in np.radians(np.arange(-70, 60, 22))]
    hat += incline(ecu, T(0, 0.52, rz * 1.13)); hat += fanion(rx * 0.5, 1.72, -0.2, 3, None, 1.5); ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.5, 1.6)
    ms += incline(bouee(), T(-2.72, 1.45, rz * 0.60) @ Ry(-58) @ S(1.25)) + [Tu([(2.9, 0, 1.7), (2.98, 2.3, 1.65)], 0.055, 0, WOOD, 7, n=2), Cy(0.20, 0.13, 0.26, 2.96, 2.0, 1.95, 0, GOLD, 12)] + incline(valises(), T(2.15, 0, rz + 0.55) @ Ry(-14))
    return ms, dict(taille=[rx + 0.14, rz + 0.14], lum=[[0.95, 1.5, rz + 0.4], [-1.8, 1.4, rz + 0.5]], horloge=[0, h + 0.05 + 0.52, rz * 1.13 + 0.075], ombre=(rx, rz, h, 1.75, 0.7))


def valises():
    ms = []
    for x, y, w, hh, d, c in ((0, 0, 0.62, 0.42, 0.24, "#C97B4E"), (0.08, 0.43, 0.46, 0.30, 0.22, "#5E73D6"), (-0.62, 0, 0.36, 0.58, 0.24, "#D9709A")): ms += [B(w, hh, d, x, y, 0, 0, H(c), r=0.045, seg=2)] + [B(0.045, hh + 0.01, d + 0.015, x + s * w * 0.28, y, 0, 0, H("#F6E3C8"), r=0.01) for s in (-1, 1)] + [Tu([(x - 0.09, y + hh, 0), (x - 0.07, y + hh + 0.07, 0), (x + 0.07, y + hh + 0.07, 0), (x + 0.09, y + hh, 0)], 0.018, 0, NOIR, 5)]
    return ms


def paquebot():
    """L'Etoile des Mers : 24 m de la proue a la poupe, deux ponts, une cheminee haut-de-forme."""
    n = 41; xs = np.linspace(-11.6, 12.4, n); demi = lambda x: 2.75 * np.clip(1 - np.clip((x - 4.0) / 8.45, 0, 1) ** 2.2, 0, 1) ** 0.72 * (1 - 0.16 * np.clip((-x - 7.6) / 4.0, 0, 1) ** 2); quille = lambda x: 0.10 + 0.55 * np.clip((x - 6.0) / 6.4, 0, 1) ** 2; livet = lambda x: 2.25 + 0.95 * np.clip((x - 3.0) / 9.4, 0, 1) ** 2 + 0.22 * np.clip((-x - 6.0) / 5.6, 0, 1) ** 2; ms = []
    def peau(k0, k1, c, zone=0, nl=5):
        for s in (-1, 1):
            V = []
            for k in np.linspace(k0, k1, nl):
                for x in xs: y0, y1 = -0.95 + quille(x) * 0.4, livet(x); y = y0 + (y1 - y0) * k; f = 0.70 + 0.30 * k ** 0.6; V.append((x + (0.95 * k if x > 11.0 else 0.55 * k * np.clip((x - 7) / 5, 0, 1)), y, s * demi(x) * f))
            m = Mesh(V, grid_faces(nl, n)); m.recompute_normals(); m.smooth_normals_by_position()
            if np.mean(m.n[:, 2] * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(col(zone, None if zone else H(c))); ms.append(z2(m, zone))
        # tableau arriere
        V = [(-11.6, -0.95 + quille(-11.6) * 0.4 + (livet(-11.6) + 0.95 - quille(-11.6) * 0.4) * k, s * demi(-11.6) * (0.70 + 0.30 * k ** 0.6)) for k in np.linspace(k0, k1, nl) for s in (-1, 1)]; m = Mesh(V, grid_faces(nl, 2)); m.recompute_normals()
        if m.n[:, 0].mean() > 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(col(zone, None if zone else H(c))); ms.append(z2(m, zone))
    peau(0.0, 0.34, "#D9584F"); peau(0.34, 0.40, "#FFFFFF", nl=2); peau(0.40, 0.86, "", 1); peau(0.86, 1.0, "#FFFFFF", nl=2)
    def pont(y, x0, x1, k, c="#D9B58A", dy=lambda x: 0.0):
        q = np.linspace(x0, x1, 25); V = [(x, y + dy(x), s * demi(x) * k) for s in (-1, 1) for x in q]; m = Mesh(V, grid_faces(2, 25)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(H(c)); return z2(m)
    ms.append(pont(-0.10, -11.5, 12.6, 0.97, dy=lambda x: livet(x)))
    # lisse et garde-corps
    for s in (-1, 1): P = [(x, livet(x) + 0.62, s * demi(x) * 0.98) for x in np.linspace(-11.4, 12.3, 34)]; ms += [Tu(P, 0.045, 0, WOOD_L, 6), Tu([(x, y - 0.30, z) for x, y, z in P], 0.022, 0, WHITE, 4)] + [Tu([(x, y - 0.66, z), (x, y, z)], 0.024, 0, WHITE, 4, n=2) for x, y, z in P[::2]]
    # hublots
    for s in (-1, 1):
        for x in np.arange(-10.0, 9.6, 1.25): y = 1.15 + 0.10 * np.clip((x - 5) / 5, 0, 1); z = demi(x) * (0.70 + 0.30 * ((y + 0.95) / (livet(x) + 0.95)) ** 0.6) + 0.02; ms += pose([La([(0, 0), (0.17, 0), (0, 0.02)], 0, 0, 0, 0, VITRE, 14, glow=1.0), La([(0.16, 0), (0.23, 0.02), (0.23, 0.05), (0.16, 0.05)], 0, 0, 0, 0, GOLD, 14)], T(x, y, s * z) @ Rx(90 * s))
    # rouf, deux etages de cabines et passerelle
    def cabine(x0, x1, w, y, hh, zone=0, c=WHITE): return B(x1 - x0, hh, w, (x0 + x1) / 2, y, 0, zone, c, r=0.22, seg=3)
    y1 = 2.18; ms += [cabine(-8.4, 5.4, 3.7, y1, 1.75), cabine(-8.8, 5.9, 4.3, y1 + 1.72, 0.12, 0, H("#F1E8EA")), cabine(-6.6, 3.8, 3.1, y1 + 1.82, 1.65), cabine(-7.0, 4.3, 3.7, y1 + 3.45, 0.12, 0, H("#F1E8EA")), cabine(0.4, 3.6, 3.0, y1 + 3.55, 1.45), cabine(0.0, 4.1, 3.6, y1 + 4.98, 0.12, 3)]
    for s in (-1, 1):
        for x in np.arange(-7.6, 5.0, 1.30): ms += pose(fen(0.62, 0.80, False, arc=False), T(x, y1 + 0.52, s * 1.86) @ Ry(0 if s > 0 else 180))
        for x in np.arange(-5.9, 3.4, 1.30): ms += pose(fen(0.62, 0.78, False), T(x, y1 + 2.28, s * 1.56) @ Ry(0 if s > 0 else 180))
        ms += [Tu([(x, y1 + 2.45, s * 2.1) for x in np.linspace(-8.7, 5.8, 12)], 0.030, 0, WOOD_L, 5)] + [Tu([(x, y1 + 1.80, s * 2.1), (x, y1 + 2.45, s * 2.1)], 0.018, 0, WHITE, 4, n=2) for x in np.linspace(-8.7, 5.8, 13)]
        ms += [Sp(0.95, 0.30, 0.34, x, y1 + 2.25, s * 2.32, 0, H("#FF9E6A"), 14, 8) for x in (-4.6, -1.4)] + [B(1.7, 0.05, 0.10, x, y1 + 2.36, s * 2.32, 0, WHITE, r=0.01) for x in (-4.6, -1.4)]    # chaloupes
        ms += pose(incline(bouee(), S(1.0)), T(4.6, y1 + 1.0, s * 1.92))
    for z in (-0.95, 0.0, 0.95): ms += pose([Ex(round_poly(0.42, 0.40), 0.05, 0, 0, 0, 0, VITRE, 0.01, glow=1.0)], T(3.60, y1 + 4.25, z) @ Ry(90))
    # cheminees : deux hauts-de-forme
    for x, k in ((-1.7, 1.0), (-4.6, 0.86)): ms += pose(pose([La([(1.30, -0.10), (1.34, -0.02), (0.92, 0.06)], 0, 0, 0, 1, seg=26), La([(0.86, 0), (0.80, 0.9), (0.84, 1.8), (0.96, 2.30), (0.93, 2.36), (0.74, 2.34), (0.72, 1.6), (0, 1.6)], 0, 0, 0, 1, seg=26), La([(0.85, 0), (0.90, 0.03), (0.88, 0.50), (0.82, 0.54)], 0, 0.10, 0, 3, seg=26), St(0.26, 0, 1.30, 0.86, 0, GOLD, 0.05), St(0.26, 0, 1.30, -0.86, 0, GOLD, 0.05, M=Ry(180))], S(k)), T(x, y1 + 3.60, 0) @ Rz(5))
    # mats et guirlande de fanions
    ms += [Tu([(8.6, livet(8.6), 0), (8.3, 9.2, 0)], [0.12, 0.05], 0, WOOD, 8, n=2), Tu([(-9.6, livet(-9.6), 0), (-9.9, 7.4, 0)], [0.10, 0.04], 0, WOOD, 8, n=2)]; cs = ("#FF8D78", "#FFD166", "#8DCFB0", "#8CC4F4", "#C9A2F5")
    for A, C in (((12.9, 3.5, 0), (8.3, 9.1, 0)), ((8.3, 9.1, 0), (-1.7, 8.2, 0)), ((-1.7, 8.2, 0), (-9.9, 7.3, 0)), ((-9.9, 7.3, 0), (-11.7, 3.2, 0))):
        A, C = np.array(A), np.array(C); L = np.linalg.norm(C - A); P = [A + (C - A) * t - np.array([0, 0.055 * L * np.sin(PI * t), 0]) for t in np.linspace(0, 1, 15)]; ms.append(Tu(P, 0.014, 0, H("#E6D3AC"), 4))
        for i, t in enumerate(np.arange(0.5, L - 0.2, 0.62)): p = A + (C - A) * (t / L) - np.array([0, 0.055 * L * np.sin(PI * t / L), 0]); q = Ex([(-0.17, 0), (0.17, 0), (0, -0.36)], 0.012, 0, 0, 0, 0, H(cs[i % 5]), 0.0); q.transform(T(*p)); ms.append(q)
    ms += fanion(-11.5, 2.4, 0, 3, None, 1.4)
    # nom peint a l'avant : une etoile de chaque bord
    for s in (-1, 1): ms.append(St(0.42, 0, 0, 0, 0, GOLD, 0.05, M=np.eye(4))); ms[-1].transform(T(9.62, 1.72, s * (demi(9.45) * 0.949 + 0.05)) @ Ry(90 - 90 * s + 33 * s))
    return ms, None


def passerelle():
    """Passerelle d'embarquement, du quai au pont ; l'origine est au bord du quai."""
    ms = [B(1.30, 0.07, 0.30, 0, 0.0, 0, 0, WOOD_L * R_.uniform(0.92, 1.05), r=0.012, M=T(0, 0.04 + 0.95 * k / 10, 0.10 + 0.28 * k)) for k in range(11)] + [Tu([(s * 0.62, 0.0, 0), (s * 0.62, 0.95, 3.0)], 0.06, 0, WOOD, 6, n=2) for s in (-1, 1)]
    for s in (-1, 1): ms += [Tu([(s * 0.66, y + 0.02, z), (s * 0.66, y + 0.82, z)], 0.030, 0, GOLD, 6, n=2) for y, z in ((0.0, 0.05), (0.48, 1.5), (0.95, 2.95))] + [Tu([(s * 0.66, 0.80, 0.05), (s * 0.66, 1.16, 0.80), (s * 0.66, 1.28, 1.5), (s * 0.66, 1.64, 2.25), (s * 0.66, 1.75, 2.95)], 0.026, 0, H("#C9485B"), 5)]
    return ms


QUAI_Y = 1.05                             # hauteur du plancher, au-dessus de la mer


def quai_ile():
    """Le grand quai de l'ile : 15 m sur 8,6 de planches sur pilotis, large escalier vers la plage, mats, fanions et rose des vents.

    Origine : milieu du plancher, au niveau de la mer ; le large est vers +z, la plage vers -z. L'escalier descend a droite."""
    r = np.random.default_rng(12); Y = QUAI_Y; L, P = 7.5, 4.3; ms = []; clair, fonce = H("#D9B58A"), H("#B98F66"); teck = lambda: mixc(clair, fonce, np.array([r.uniform(0, 0.75)]))[0]
    for k in range(30):                                                     # planches, en deux longueurs decalees
        x = -L + 0.25 + 0.5 * k; c = 0.9 if k % 2 else -1.1
        for z0, z1 in ((-P, c), (c, P)): ms.append(Bo(0.475, 0.09, z1 - z0 - 0.02, x, Y - 0.09, (z0 + z1) / 2, 0, teck(), dos=True))
    ms.append(Bo(2 * L - 0.1, 0.05, 2 * P - 0.1, 0, Y - 0.15, 0, 0, H("#5E4634"), dos=True))       # le noir entre les planches
    ms += [B(2 * L + 0.24, 0.26, 0.20, 0, Y - 0.27, s * P, 0, WOOD, r=0.04) for s in (-1, 1)] + [B(0.20, 0.26, 2 * P, s * L, Y - 0.27, 0, 0, WOOD, r=0.04) for s in (-1, 1)]
    # pilotis : ils plongent jusqu'au fond, ceux du bord depassent en tetes rondes
    for x in np.linspace(-L, L, 7):
        for z in (-P + 0.3, 0.0, P): h = Y + (0.34 if z == P and abs(x - 2.5) > 1.6 else -0.1); ms.append(Cy(0.17, 0.155, h + 3.3, x, -3.3, z + (0.14 if z == P else 0), 0, WOOD_D * r.uniform(0.9, 1.1), 9, b=0.05))
    for x in np.linspace(-L, L, 7):                                         # croisillons, vus depuis l'eau
        if x < L - 0.1: ms += [Tu([(x, 0.62, P + 0.02), (x + 2.5, -0.85, P + 0.02)], 0.055, 0, WOOD_D, 5, n=2), Tu([(x, -0.85, P + 0.06), (x + 2.5, 0.62, P + 0.06)], 0.055, 0, WOOD_D, 5, n=2)]
    # escalier vers la plage, six metres de large
    x0, x1 = 0.9, 6.9; xm = (x0 + x1) / 2
    for k in range(5): ms.append(B(x1 - x0, 0.50, 0.47, xm, Y - 0.15 * (k + 1) - 0.50, -P - 0.22 - 0.44 * k, 0, teck(), r=0.03))
    for x in (x0 - 0.10, x1 + 0.10):
        ms += [Tu([(x, Y - 0.06, -P + 0.05), (x, Y - 0.84, -P - 2.30)], 0.12, 0, WOOD, 6, n=2)]
        for z, y in ((-P + 0.10, Y), (-P - 2.20, Y - 0.78)): ms += [Cy(0.085, 0.075, 1.02, x, y - 0.05, z, 0, WOOD_L, 9), La([(0.10, 0), (0.12, 0.03), (0.09, 0.07), (0, 0.10)], x, y + 0.96, z, 0, GOLD, 10)]
        ms += [Tu([(x, Y + 0.80, -P + 0.10), (x, Y + 0.36, -P - 1.05), (x, Y + 0.02, -P - 2.20)], 0.035, 0, H("#F6E3C8"), 6)]
        ms += pose(pot_fleuri("#5E73D6", 0.21, 0.28), T(x + (0.42 if x > xm else -0.42), Y - 0.84, -P - 2.35))
    # garde-corps de corde, sur les cotes et au fond
    def corde(Q):
        o = [Cy(0.075, 0.065, 0.92, x, Y - 0.02, z, 0, WOOD_L, 8) for x, z in Q] + [Sp(0.085, 0.07, 0.085, x, Y + 0.93, z, 0, GOLD, 9, 5) for x, z in Q]
        for (xa, za), (xb, zb) in zip(Q[:-1], Q[1:]): o += [Tu([(xa + (xb - xa) * t, Y + h - 0.16 * np.sin(PI * t), za + (zb - za) * t) for t in np.linspace(0, 1, 7)], 0.026, 0, H("#F0E2C4"), 5) for h in (0.82, 0.46)]
        return o
    ms += corde([(L - 0.12, z) for z in (-P + 0.12, -1.4, 1.4, P - 0.25)]) + corde([(-L + 0.12, z) for z in (0.95, P - 0.25)]) + corde([(x0 - 0.10 - 0.02, -P + 0.12), (-0.10, -P + 0.12)])
    # bittes d'amarrage et cordages loves
    for x in (-6.4, -2.2, 6.0):
        ms += [La([(0.20, 0), (0.18, 0.05), (0.13, 0.10), (0.13, 0.32), (0.22, 0.39), (0.22, 0.46), (0.12, 0.52), (0, 0.53)], x, Y, P - 0.42, 0, FER, 14)]
        ms += [Tu([(x + 0.62 + np.cos(a) * (0.16 + 0.018 * a), Y + 0.035 + 0.05 * (a > 12.6), P - 0.62 + np.sin(a) * (0.16 + 0.018 * a)) for a in np.linspace(0, 25, 44)][::(1 if x > 0 else 2)], 0.034, 0, H("#EAD9B5"), 5)]
    # rose des vents incrustee devant l'escalier
    cx, cz = xm, -0.7; plat_ = lambda m, y: m.transform(T(cx, y, cz) @ Rx(-90))
    ms += [La([(1.72, 0), (1.72, 0.012), (1.86, 0.012), (1.86, 0)], cx, Y, cz, 0, H("#7E9CC8"), 40), La([(1.34, 0), (1.34, 0.010), (1.40, 0.010), (1.40, 0)], cx, Y, cz, 0, H("#7E9CC8"), 36)]
    for n_, R0, c0, c1, y, rot in ((4, 1.30, "#8FB0DA", "#6F8FC4", Y + 0.004, PI / 4), (4, 1.66, "#F6D58A", "#E3AC4A", Y + 0.010, 0.0)):
        for k in range(n_):
            a = rot + k * PI / 2; pt = (np.cos(a) * R0, np.sin(a) * R0)
            for s, c in ((1, c0), (-1, c1)):
                q = (np.cos(a + s * PI / 4) * R0 * 0.24, np.sin(a + s * PI / 4) * R0 * 0.24); V = [(cx, y, cz), (cx + pt[0], y, cz + pt[1]), (cx + q[0], y, cz + q[1])]; m = Mesh(V, [[0, 1, 2]]); m.recompute_normals()
                if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
                m.color(H(c)); ms.append(z2(m))
    # deux mats a lanterne et leur guirlande de fanions
    mats = [(-7.05, P - 1.15), (0.35, -P + 0.45), (7.05, P - 1.15)]
    for x, z in mats:
        ms += [La([(0.24, 0), (0.24, 0.06), (0.17, 0.12), (0.13, 0.40), (0.075, 0.52)], x, Y, z, 0, FER, 12), Tu([(x, Y + 0.4, z), (x, Y + 3.7, z)], [0.075, 0.055], 0, H("#F6EFE6"), 8, n=2), Sp(0.10, 0.10, 0.10, x, Y + 3.78, z, 0, GOLD, 10, 7)]
        ms += [Tu([(x, Y + 2.95, z), (x + 0.16, Y + 3.12, z), (x + 0.42, Y + 3.10, z), (x + 0.50, Y + 2.92, z)], 0.030, 0, FER, 6), La([(0.05, 0.40), (0.17, 0.32), (0.19, 0.28)], x + 0.50, Y + 2.52, z, 0, FER, 12), Sp(0.15, 0.17, 0.15, x + 0.50, Y + 2.70, z, 0, H("#FFE7B0"), 12, 8, glow=1.0)]
    cs = ("#FF8D78", "#FFD35C", "#7CC7E8", "#A6D98A", "#C9A2F5", "#FFFFFF")
    for (xa, za), (xb, zb) in zip(mats[:-1], mats[1:]):
        A, C = np.array([xa, Y + 3.62, za]), np.array([xb, Y + 3.62, zb]); W = np.linalg.norm(C - A); f = lambda t: A + (C - A) * t - np.array([0, 0.10 * W * np.sin(PI * t), 0]); cap = np.degrees(np.arctan2(-(zb - za), xb - xa))
        ms.append(Tu([f(t) for t in np.linspace(0, 1, 17)], 0.014, 0, WHITE, 4))
        for i, t in enumerate(np.arange(0.35, W - 0.2, 0.52)): q = Ex([(-0.16, 0), (0.16, 0), (0, -0.32)], 0.012, 0, 0, 0, 0, H(cs[i % 6]), 0.0); q.transform(T(*f(t / W)) @ Ry(cap)); ms.append(q)
    # de quoi embarquer : caisses, tonneau, malles
    for x, z, t, a in ((6.55, -3.55, 0.74, 8), (5.72 + 1.0, -2.72, 0.52, -14)): ms += pose([B(t, t, t, 0, 0, 0, 0, H("#C99A66"), r=0.03)] + [B(t + 0.03, 0.09, t + 0.03, 0, q, 0, 0, H("#A87A4C"), r=0.012) for q in (0.02, t - 0.11)] + [B(0.09, t, t + 0.035, s * (t / 2 - 0.05), 0, 0, 0, H("#A87A4C"), r=0.012) for s in (-1, 1)], T(x, Y, z) @ Ry(a))
    ms += [La([(0.27, 0), (0.33, 0.18), (0.345, 0.38), (0.33, 0.58), (0.27, 0.76), (0.24, 0.76), (0.24, 0.72), (0, 0.72)], -0.35, Y, -3.55, 0, H("#A87448"), 16)] + [La([(0.337, 0), (0.352, 0.03), (0.350, 0.07), (0.340, 0.10)], -0.35, Y + q, -3.55, 0, FER, 16) for q in (0.16, 0.50)]
    ms += incline(valises(), T(4.35, Y, P - 0.95) @ Ry(-22)) + incline(bouee(), T(7.40, Y + 0.62, 0.0) @ Ry(-90) @ S(0.95))
    return ms


def socle_port():
    """Sous la maison du port : un plancher sur pilotis, colle au ponton. Origine : milieu de la maison, au niveau du plancher ; le large est vers +x."""
    r = np.random.default_rng(5); X, Z = 2.80, 2.49; ms = []; clair, fonce = H("#C99A66"), H("#A87A4C"); teck = lambda: mixc(clair, fonce, np.array([r.uniform(0, 0.8)]))[0]
    for k in range(10): ms.append(Bo(2 * X, 0.09, 0.475, 0, -0.11, -Z + 0.249 + 0.498 * k, 0, teck(), dos=True))
    ms.append(Bo(2 * X - 0.1, 0.05, 2 * Z - 0.1, 0, -0.17, 0, 0, H("#5E4634"), dos=True))
    ms += [B(2 * X + 0.10, 0.22, 0.16, 0, -0.30, s * (Z - 0.04), 0, WOOD, r=0.04) for s in (-1, 1)] + [B(0.16, 0.22, 2 * Z, s * X, -0.30, 0, 0, WOOD, r=0.04) for s in (-1, 1)]
    for x in (-X + 0.15, 0.0, X):
        for z in (-Z + 0.05, 0.0, Z - 0.15): ms.append(Cy(0.15, 0.135, (3.56 if x < X else 3.86), x, -3.6, z, 0, WOOD_D * r.uniform(0.9, 1.1), 9, b=0.05))
    for a, b in ((-Z + 0.05, 0.0), (0.0, Z - 0.15)): ms += [Tu([(X + 0.02, -0.34, a), (X + 0.02, -1.55, b)], 0.05, 0, WOOD_D, 5, n=2), Tu([(X + 0.05, -1.55, a), (X + 0.05, -0.34, b)], 0.05, 0, WOOD_D, 5, n=2)]
    # pneus de corde contre lesquels les barques s'appuient, et une echelle vers l'eau
    for z in (-1.45, 1.15): ms += pose([La([(0.16, -0.055), (0.24, 0.0), (0.16, 0.055), (0.12, 0.0), (0.16, -0.055)], 0, 0, 0, 0, H("#F0E2C4"), 14, M=Rz(90))], T(X + 0.12, -0.50, z))
    ms += [Tu([(X + 0.16, 0.10, z), (X + 0.16, -1.6, z)], 0.032, 0, FER, 6) for z in (-0.62, -0.18)] + [Tu([(X + 0.16, y, -0.62), (X + 0.16, y, -0.18)], 0.024, 0, FER, 5, n=2) for y in np.arange(-1.45, 0.0, 0.27)]
    return ms


# --------------------------------------------------------------------------- decors de la ville
def scene():
    """Scene ouverte : plancher, conque etoilee, enceintes et marches."""
    ms = [B(9.2, 0.56, 4.4, 0, 0, 0, 0, H("#8E6A58"), r=0.05), B(9.4, 0.08, 4.6, 0, 0.54, 0, 0, WOOD_L, r=0.03)] + [B(0.05, 0.012, 4.4, x, 0.618, 0, 0, WOOD, r=0.002) for x in np.linspace(-4.2, 4.2, 13)] + [B(1.6, 0.19 * (3 - k), 0.36, sx * 3.4, 0, 2.38 + 0.36 * k, 0, PIERRE, r=0.02) for k in range(3) for sx in (-1, 1)]
    V = []; nu, nv = 9, 25                                                  # la conque
    for u in np.linspace(0, 1, nu):
        for v in np.linspace(0, PI, nv): R0 = 4.5 - 1.0 * u ** 1.6; V.append((np.cos(v) * R0, 0.55 + np.sin(v) * R0 * 0.98, 1.55 - 3.55 * u))
    m = Mesh(V, grid_faces(nu, nv)); m.recompute_normals(); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n[:, :2] * m.v[:, :2], 1)) > 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(2, None)); o = m.copy(); o.f = o.f[:, ::-1]; o.n = -o.n; o.color(col(1, None)); ms += [z2(m, 2), z2(o, 1)]
    v = np.linspace(0, PI, 25); P = [(np.cos(a) * 3.5, 0.55 + np.sin(a) * 3.43, -1.98) for a in v]; fond = Mesh([(0, 0.55, -1.98)] + P, [[0, k, k + 1] for k in range(1, 25)]); fond.recompute_normals()
    if fond.n[:, 2].mean() < 0: fond.f = fond.f[:, ::-1]; fond.n = -fond.n
    fond.color(H("#3D3A72")); dos = fond.copy(); dos.v[:, 2] -= 0.06; dos.f = dos.f[:, ::-1]; dos.n = -dos.n; ms += [z2(fond), z2(dos)]; r = np.random.default_rng(2)      # de derriere aussi, on voit un fond
    ms += [Tu([(np.cos(a) * 4.52, 0.55 + np.sin(a) * 4.44, 1.58) for a in v], 0.17, 3, seg=8)] + [Sp(0.10, 0.10, 0.10, np.cos(a) * 4.52, 0.55 + np.sin(a) * 4.44, 1.78, 0, H("#FFE08A"), 8, 6, glow=1.0) for a in np.linspace(0.10, PI - 0.10, 17)]
    ms += [St(r.uniform(0.10, 0.26), np.cos(a) * q, 0.75 + np.sin(a) * q, -1.94, 0, H("#FFE9A8"), 0.03, glow=1.0) for a, q in zip(np.linspace(0.25, PI - 0.25, 13), (2.9, 1.7, 2.5, 1.2, 2.9, 2.0, 2.7, 1.5, 2.9, 1.9, 2.5, 1.2, 2.8))] + [St(0.70, 0, 5.15, 1.62, 0, GOLD, 0.16, glow=1.0)]
    ms += pose([St(0.10 + 0.05 * (i % 4), np.cos(a) * q, 0.75 + np.sin(a) * q, 2.06, 0, H("#FFE9A8"), 0.03, glow=1.0) for i, (a, q) in enumerate(zip(np.linspace(0.22, PI - 0.22, 13), (2.8, 1.9, 2.6, 1.3, 2.9, 2.1, 2.6, 1.4, 2.9, 1.8, 2.5, 1.3, 2.8)))], Ry(180))      # ses etoiles du dos
    for s in (-1, 1): ms += [B(1.0, 1.9, 0.8, s * 5.35, 0, 0.9, 0, H("#4A4766"), r=0.08, seg=2)] + [La([(0, 0), (q, 0), (q + 0.04, 0.03), (q, 0.06), (q * 0.5, 0.02), (0, 0.05)], s * 5.35, y, 1.30, 0, c, 18, M=Rx(90)) for y, q, c in ((0.58, 0.34, H("#C9BEDC")), (1.25, 0.24, H("#C9BEDC")), (1.63, 0.10, GOLD))]
    # micro, tambour et clavier
    ms += [Tu([(0, 0.62, 1.2), (0, 1.55, 1.2)], 0.018, 0, METAL, 5, n=2), Cy(0.16, 0.14, 0.03, 0, 0.62, 1.2, 0, NOIR, 12), Sp(0.055, 0.07, 0.055, 0, 1.62, 1.2, 0, NOIR, 8, 6)] + [Cy(0.42, 0.42, 0.42, -1.6, 0.62, -0.7, 3, seg=18), Cy(0.40, 0.40, 0.02, -1.6, 1.04, -0.7, 0, CREAM, 18), Cy(0.24, 0.24, 0.20, -2.3, 0.92, -0.4, 1, seg=14), Cy(0.24, 0.24, 0.20, -0.95, 0.92, -0.5, 1, seg=14), Tu([(-2.3, 0.62, -0.4), (-2.3, 0.92, -0.4)], 0.02, 0, METAL, 5, n=2), Tu([(-0.95, 0.62, -0.5), (-0.95, 0.92, -0.5)], 0.02, 0, METAL, 5, n=2)]
    ms += [B(1.5, 0.12, 0.46, 1.8, 1.22, -0.5, 1, r=0.03), B(1.36, 0.02, 0.22, 1.8, 1.34, -0.40, 0, WHITE, r=0.004)] + [Tu([(1.8 + s * 0.6, 0.62, -0.5 - s * 0.15), (1.8 - s * 0.6, 1.22, -0.5 + s * 0.15)], 0.025, 0, METAL, 5, n=2) for s in (-1, 1)]
    return ms, dict(taille=[4.7, 2.3], lum=[[-3.0, 3.2, 1.9], [3.0, 3.2, 1.9], [0, 3.8, 0.4]], planchers=[[0, 0, 4.6, 2.2, 0.62], [-3.4, 2.38, 0.8, 0.20, 0.55], [3.4, 2.38, 0.8, 0.20, 0.55], [-3.4, 2.74, 0.8, 0.20, 0.36], [3.4, 2.74, 0.8, 0.20, 0.36], [-3.4, 3.10, 0.8, 0.20, 0.18], [3.4, 3.10, 0.8, 0.20, 0.18]], obstacles=[[-5.35, 0.9, 0.55, 0.45], [5.35, 0.9, 0.55, 0.45], [0, -2.05, 3.6, 0.18], [-4.2, -0.2, 0.30, 1.9], [4.2, -0.2, 0.30, 1.9], [-1.6, -0.6, 1.0, 0.5], [1.8, -0.5, 0.8, 0.3], [0, 2.22, 2.5, 0.06], [-4.45, 2.22, 0.2, 0.06], [4.45, 2.22, 0.2, 0.06]], ouvert=True)


def grande_roue():
    """La grande roue : pieds et quai ; la jante et les nacelles tournent a part."""
    HC = 7.9; ms = [B(7.4, 0.34, 5.2, 0, 0, 0.2, 0, H("#C9BEDC"), r=0.06), B(7.6, 0.07, 5.4, 0, 0.32, 0.2, 0, PIERRE, r=0.03), B(2.2, 0.18, 0.6, 0, 0, 3.10, 0, PIERRE, r=0.03)]
    for z in (-0.95, 0.95): ms += [Tu([(s * 3.1, 0.36, z * 1.5), (0, HC, z)], [0.20, 0.15], 1, seg=8, n=2) for s in (-1, 1)] + [Tu([(-1.75, 0.36 + (HC - 0.36) * 0.43, z * 1.28), (1.75, 0.36 + (HC - 0.36) * 0.43, z * 1.28)], 0.09, 1, seg=7, n=2)] + [Sp(0.09, 0.09, 0.09, s * 3.1 * (1 - k), 0.36 + (HC - 0.36) * k + 0.12, z * (1.5 - 0.5 * k) + np.sign(z) * 0.16, 0, H("#FFE08A"), 7, 5, glow=1.0) for s in (-1, 1) for k in np.linspace(0.12, 0.9, 7)]
    ms += [Tu([(0, HC, -1.25), (0, HC, 1.25)], 0.26, 0, GOLD, 14, n=2)] + pose([St(0.62, 0, 0, 0, 0, GOLD, 0.14, glow=1.0)], T(0, HC, 1.36))
    ms += [B(1.1, 1.9, 0.9, -4.7, 0, 1.6, 2, r=0.06, seg=2), *coiffe(melon(0.60, 0.50, 0.42, 0.6), 0.60, 0.50, T(-4.7, 1.92, 1.6)), B(0.72, 0.62, 0.04, -4.7, 0.98, 2.06, 0, H("#FFF3CF"), r=0.02, glow=0.8), B(0.90, 0.06, 0.26, -4.7, 0.92, 2.12, 0, WOOD_L, r=0.02)]
    for s in (-1, 1): ms += [Tu([(s * 3.6, 0.38, z), (s * 3.6, 1.20, z)], 0.035, 0, WHITE, 5, n=2) for z in (-2.2, -0.8, 0.7, 2.2)] + [Tu([(s * 3.6, 1.18, -2.2), (s * 3.6, 1.18, 2.2)], 0.035, 0, H("#C9485B"), 5, n=2)]
    return ms, dict(taille=[3.75, 2.7], lum=[[-4.7, 1.6, 2.5], [0, 1.6, 3.0], [0, HC, 2.2]], moyeu=[0, HC, 0], rayon=6.1, ouvert=True, planchers=[[0, 0.2, 3.7, 2.6, 0.38], [0, 3.10, 1.1, 0.30, 0.18]], obstacles=[[-3.1, 1.42, 0.24, 0.24], [3.1, 1.42, 0.24, 0.24], [-3.1, -1.42, 0.24, 0.24], [3.1, -1.42, 0.24, 0.24], [-4.7, 1.6, 0.58, 0.48], [-3.6, 0, 0.05, 2.3], [3.6, 0, 0.05, 2.3], [0, -2.5, 3.7, 0.06], [-2.45, 2.85, 1.3, 0.05], [2.45, 2.85, 1.3, 0.05]])


def jante():
    ms = []; R0 = 6.1; n = 10
    for z in (-0.62, 0.62):
        for q, rr, zc in ((R0, 0.10, 1), (R0 * 0.80, 0.055, 3)): a = np.linspace(0, 2 * PI, 61); P = np.stack([np.cos(a) * q, np.sin(a) * q, np.full(61, z)], 1); P[-1] = P[0]; ms.append(z2(sweep(P, rr, 6, color=WHITE, caps=False), zc))
        for k in range(n): a = k * 2 * PI / n; ms += [Tu([(0, 0, z * 1.4), (np.cos(a) * R0, np.sin(a) * R0, z)], 0.050, 0, WHITE, 5, n=2)] + [Tu([(np.cos(a) * R0, np.sin(a) * R0, z), (np.cos(a + PI / n) * R0 * 0.80, np.sin(a + PI / n) * R0 * 0.80, z), (np.cos(a + 2 * PI / n) * R0, np.sin(a + 2 * PI / n) * R0, z)], 0.032, 3, seg=4, n=None)]
        ms += [Sp(0.085, 0.085, 0.085, np.cos(a) * R0, np.sin(a) * R0, z + np.sign(z) * 0.13, 0, H(("#FFE08A", "#FF9EC0", "#A8E6FF")[i % 3]), 6, 4, glow=1.0) for i, a in enumerate(np.linspace(0, 2 * PI, 43)[:-1])]
    ms += [Tu([(np.cos(k * 2 * PI / n) * R0, np.sin(k * 2 * PI / n) * R0, -0.72), (np.cos(k * 2 * PI / n) * R0, np.sin(k * 2 * PI / n) * R0, 0.72)], 0.055, 0, GOLD, 6, n=2) for k in range(n)]
    return ms


def nacelle():
    """Une nacelle : un chapeau melon retourne, sous une ombrelle."""
    ms = [La([(0, -1.62), (0.30, -1.60), (0.50, -1.46), (0.58, -1.20), (0.60, -0.98), (0.74, -0.96), (0.76, -0.90), (0.60, -0.90), (0.54, -0.96), (0.50, -1.30), (0, -1.36)], 0, 0, 0, 1, seg=22), La([(0.585, 0), (0.62, 0.02), (0.62, 0.14), (0.59, 0.16)], 0, -1.16, 0, 3, seg=22)]
    ms += [Tu([(s * 0.60, -0.92, 0), (s * 0.55, -0.35, 0), (0, 0.0, 0)], 0.028, 0, GOLD, 5) for s in (-1, 1)] + [La([(0.80, -0.30), (0.82, -0.26), (0.42, -0.02), (0, 0.10)], 0, 0, 0, 3, seg=20), La([(0.80, -0.31), (0.42, -0.04), (0, 0.07)], 0, 0, 0, 0, CREAM, 20), Sp(0.07, 0.07, 0.07, 0, 0.13, 0, 0, GOLD, 8, 5), B(0.72, 0.05, 0.26, 0, -1.20, -0.26, 0, WOOD_L, r=0.02)]
    return ms


def nappe(r, y, c):
    """Surface d'eau : un peu plus claire au bord."""
    m = disc(r, 36, y, color=c); d = np.hypot(m.v[:, 0], m.v[:, 2]) / r; m.c[:, :3] = mixc(c, H("#D3F2FA"), d ** 3); return z2(m, 0, 0.30)


def fontaine_etoile():
    """La grande fontaine de la place."""
    p1, p2 = PIERRE, H("#DCD2DE"); eau = H("#8ED4EA"); ms = [La([(2.95, 0), (3.0, 0.10), (2.86, 0.16), (2.80, 0.48), (2.95, 0.58), (2.95, 0.68), (2.56, 0.68), (2.52, 0.40), (0, 0.40)], 0, 0, 0, 0, p1, 44), nappe(2.55, 0.56, eau), La([(0.62, 0.4), (0.50, 0.55), (0.30, 0.95), (0.28, 1.30), (0.42, 1.42)], 0, 0, 0, 0, p2, 20), La([(0.40, 1.40), (1.20, 1.62), (1.42, 1.80), (1.46, 1.90), (1.34, 1.90), (1.22, 1.78), (0, 1.74)], 0, 0, 0, 0, p1, 34), nappe(1.30, 1.83, eau)]
    ms += [La([(0.26, 1.72), (0.18, 1.95), (0.16, 2.30), (0.26, 2.42)], 0, 0, 0, 0, p2, 16), La([(0.24, 2.40), (0.62, 2.54), (0.74, 2.66), (0.66, 2.67), (0, 2.60)], 0, 0, 0, 0, p1, 24), nappe(0.62, 2.645, eau), La([(0.10, 2.6), (0.08, 3.0), (0, 3.02)], 0, 0, 0, 0, GOLD, 10), St(0.58, 0, 3.50, 0, 0, GOLD, 0.16, glow=0.8)]
    for k in range(5): a = k * 2 * PI / 5; ms += pose([St(0.22, 0, 0, 0, 0, GOLD, 0.05)], Ry(np.degrees(a)) @ T(0, 0.34, 2.86))
    for k in range(10): a = (k + 0.5) * 2 * PI / 10; ms += [Sp(0.10, 0.07, 0.10, np.sin(a) * 2.95, 0.70, np.cos(a) * 2.95, 0, H("#FFF6E0"), 8, 5, glow=0.8)]
    return ms, dict(taille=[2.95, 2.95], lum=[[0, 1.2, 2.2], [0, 3.6, 0.3]], ouvert=True, ronds=[[0, 0, 2.95]], jets=[[0, 3.05, 0]])


LISTE = dict(mille_tiroirs=mille_tiroirs, paillette=paillette, coiffeur=coiffeur, casserole=casserole, octave=octave, verriere=verriere, palais_jeux=palais_jeux, voisins=voisins, arene=arene, stade=stade, manoir=manoir, parcours=parcours, imm_melon=imm_melon, imm_canotier=imm_canotier, imm_pointu=imm_pointu, imm_haut=imm_haut, imm_beret=imm_beret, grande_tour=grande_tour, grand_port=grand_port, scene=scene, grande_roue=grande_roue, fontaine_etoile=fontaine_etoile)
IMM = [["#5E73D6", "#FFE9D2", "#F08A7A"], ["#D9584F", "#FFF3DC", "#4FA38B"], ["#4FA38B", "#FBE3E8", "#8F7EE6"], ["#8F7EE6", "#E3F0E2", "#E9A23C"], ["#E9A23C", "#E4EEF8", "#D9709A"], ["#D9709A", "#FFF6E0", "#5FA9C8"], ["#3E8E86", "#F6E4F2", "#E9806E"], ["#B5654A", "#E9F1F4", "#6E5FA8"]]
COULEURS_VILLE = dict(
    mille_tiroirs=[["#5A4A8E", "#FFF0DC", "#E9806E"]], paillette=[["#E9709F", "#FFF0F4", "#8F7EE6"]], coiffeur=[["#F28CB4", "#E6F3F7", "#5FB6D6"]], casserole=[["#D9584F", "#FFF1D6", "#3E8E86"]], octave=[["#D9584F", "#F3EDF8", "#5E73D6"]],
    verriere=[["#EBCB86", "#EAF4E2", "#6CB98A"]], palais_jeux=[["#6E5FC8", "#FFF3DE", "#FF8D78"]], voisins=[["#4FA3B8", "#FFF3E0", "#F08A7A"]], arene=[["#D9584F", "#FFF1DC", "#F2B84B"]], stade=[["#4F8FE0", "#FFF6E0", "#F2B84B"]], manoir=[["#4B3B8C", "#CFC6E6", "#E58A3C"]], parcours=[["#4FA8E0", "#FFF6E0", "#F0705E"]], imm_melon=IMM, imm_canotier=IMM, imm_pointu=IMM, imm_haut=IMM, imm_beret=IMM,
    grande_tour=[["#3F4C8C", "#FFF3DE", "#E9A23C"]], grand_port=[["#FBFBFF", "#E4F0F8", "#3F5E9E"], ["#FBFBFF", "#FFF0DA", "#C9485B"]], scene=[["#6E5FA8", "#FFE9C4", "#F08A7A"]], grande_roue=[["#F08A7A", "#FFF3DE", "#6CC9AD"]], fontaine_etoile=[["#FFFFFF", "#FFFFFF", "#FFFFFF"]])


def ombrer(m, pas, dist, force, sol):
    """Occlusion par sommet ; sur les grands murs, trop peu de sommets la feraient baver : un simple degrade suffit."""
    vertex_ao([m], pas, dist, force, ground=sol); y = m.v[:, 1]; haut_ = m.meta_h if hasattr(m, "meta_h") else None; k = m.mur if hasattr(m, "mur") else np.zeros(len(m.v), bool)
    if k.any(): H1 = y[k].max(); m.c[k, 3] = np.minimum(0.97, 0.70 + 0.30 * np.clip(y[k] / 1.4, 0, 1)) - 0.16 * np.clip((y[k] - (H1 - 0.5)) / 0.5, 0, 1)
    m.c[m.uv2[:, 1] > 0.4, 3] = 1.0; return m


def fusion(ms):
    ms = [q for q in ms if q is not None and len(q.f)]; m = merge(ms, "objet"); m.mur = np.concatenate([np.full(len(q.v), bool(getattr(q, "grand_mur", False))) for q in ms]); return m


def de_loin(fn):
    """La meme maison, vue de loin : fenetres plates, et plus rien de plus petit qu'un volet."""
    global LOIN
    LOIN = True; r0 = np.random.get_state()
    try: ms = [m for m in fn()[0] if m is not None and len(m.f)]
    finally: LOIN = False
    out = []
    for m in ms:
        d = np.linalg.norm(np.ptp(m.v, 0)); g = m.uv2[:, 1].max() > 0.4
        if d < (0.30 if g else 0.75): continue
        if len(m.f) > 60:
            import fast_simplification as fs
            k = np.unique(np.round(np.c_[m.v, m.c[:, :3], m.uv2], 3), axis=0); u, inv = np.unique(np.round(m.v, 4), axis=0, return_inverse=True); f = inv.reshape(-1)[m.f]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
            v, f = fs.simplify(u.astype(np.float32), f.astype(np.int32), target_count=max(24, int(len(f) * 0.22)), agg=6.0)
            if len(f) >= 4:
                q = Mesh(v, f); q.recompute_normals(); q.smooth_normals_by_position() if hasattr(q, "smooth_normals_by_position") else None
                from scipy.spatial import cKDTree
                i = cKDTree(m.v).query(q.v)[1]; q.c = m.c[i].copy(); q.uv2 = m.uv2[i].copy(); q.n = np.where(np.sum(q.n * m.n[i], 1, keepdims=True) < 0, m.n[i], q.n); q.mat = m.mat; q.grand_mur = getattr(m, "grand_mur", False); m = q
        out.append(m)
    return out


def main(only=None):
    chemin = os.path.join(ROOT, "data/batiments_points.json"); info = json.load(open(chemin)); tot = 0
    for k, fn in LISTE.items():
        if only and k not in only: continue
        ms, p = fn(); m = ombrer(fusion(ms), 16, 1.1, 0.80, 0.0); out = {k: m}; p["haut"] = round(float(m.v[:, 1].max()), 2); p["var"] = COULEURS_VILLE[k]; p["ville"] = True; o = p.pop("ombre", None); info[k] = p
        out[k + "_loin"] = ombrer(fusion(de_loin(fn)), 12, 1.1, 0.80, 0.0)
        if o: out[k + "_ombre"] = ombre(*o)
        if k == "grande_roue":
            for nom, f in (("jante", jante), ("nacelle", nacelle)): q = merge(f(), "objet"); vertex_ao([q], 12, 0.8, 0.5, ground=None); q.c[q.uv2[:, 1] > 0.4, 3] = 1; out[nom] = q
        st = save_static(os.path.join(ROOT, "assets/models/bat_%s.glb" % k), out); tot += st[k]; print(k, st, "haut", p["haut"], flush=True)
    if not only or "paquebot" in only:
        out = {}
        for nom, ms in (("paquebot", paquebot()[0]), ("passerelle", passerelle()), ("quai_ile", quai_ile()), ("socle_port", socle_port())): m = merge(ms, "objet"); vertex_ao([m], 16, 1.2, 0.75, ground=None); m.c[m.uv2[:, 1] > 0.4, 3] = 1; out[nom] = m
        out["paquebot_loin"] = ombrer(fusion(de_loin(paquebot)), 12, 1.2, 0.75, None); out["quai_ile_loin"] = ombrer(fusion(de_loin(lambda: (quai_ile(),))), 12, 1.2, 0.75, None)
        print("decor", save_static(os.path.join(ROOT, "assets/models/ville_decor.glb"), out))
    print(tot, "triangles"); json.dump(info, open(chemin, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:] or None)
