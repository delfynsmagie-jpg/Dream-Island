"""La visite des abysses en sous-marin : le petit sous-marin a deux places, les betes que l'on vient voir, les trois fosses, et trois souvenirs.

python3 tools/art/fosse.py [betes] [fonds] [objets]    assets/models/fosse.glb, fosse_1..3.glb, meubles_fosse.glb ; data/fosse.json, data/meubles.json
Les betes regardent vers +X. Alpha des sommets : ombre cuite. UV2.y : ce qui brille dans le noir.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import abysses as ab  # noqa: E402
from abysses import *  # noqa: E402,F403
from abysses import B, Cy, Sp, Tu, Ex, St, La, H, finish, mixc, PI, OUT, INK, Mesh, T, S, Rx, Ry, Rz, F32, sdf_mesh, sd_ellipsoid, sd_capsule, smin, smax, save_static, merge, grid_faces, smoothstep, z2, ruban, bruit, LUM, LUM_V, LUM_J, LUM_R, BLANC, DATA  # noqa: E402
from geants import nageoire, oeil, pastille, tourne, lisse  # noqa: E402

GLB = lambda n: os.path.join(OUT, n + ".glb")


def corps(T_, W, Y1, Y0, x0, L, teinte, n=46, k=31, ex=(0.88, 0.82), pas=1.15):
    """Un corps long, tete vers +X : demi-largeur, dessus et dessous le long de l'animal ; teinte(t, s) : t 0 au nez, s 1 sur le dos, -1 au ventre."""
    ts = np.linspace(0, 1, n) ** pas; f = lambda A: np.interp(ts, T_, A); w, h, b = f(W), f(Y1), f(Y0); x = x0 - L * ts
    for a in (w, h, b):
        for _ in range(3): a[1:-1] = a[1:-1] * 0.5 + (a[:-2] + a[2:]) * 0.25
    ang = np.linspace(0, 2 * PI, k); V, C = [], []
    for i in range(n):
        for a in ang:
            c, s = np.cos(a), np.sin(a); V.append((x[i], (h[i] if s > 0 else b[i]) * np.sign(s) * abs(s) ** ex[0], w[i] * np.sign(c) * abs(c) ** ex[1])); C.append(teinte(ts[i], s, x[i], V[-1][2]))
    m = Mesh(np.array(V), grid_faces(n, k), mat="objet"); m.recompute_normals(); ctr = np.stack([np.repeat(x, k), np.repeat((h - b) * 0.5, k), np.zeros(n * k)], 1)
    if np.mean(np.sum(m.n * (m.v - ctr), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); out = [tourne(m)]
    nez = Mesh(np.array([[x[0] + 0.02 * L, (h[0] - b[0]) * 0.5, 0.0]] + V[:k]), np.array([(0, 1 + j, 2 + j) for j in range(k - 1)]), mat="objet"); nez.recompute_normals()
    if nez.n[0][0] < 0: nez.f = nez.f[:, ::-1]; nez.n = -nez.n
    nez.c[:, :3] = teinte(0.0, 0.0, x[0], 0.0); return out + [z2(nez)], lambda t, a: np.array([x0 - L * t, (np.interp(t, T_, Y1) if np.sin(a) > 0 else np.interp(t, T_, Y0)) * np.sign(np.sin(a)) * abs(np.sin(a)) ** ex[0], np.interp(t, T_, W) * np.sign(np.cos(a)) * abs(np.cos(a)) ** ex[1]])


def peau(fn, lo, hi, h, tris, haut, bas, y0, y1, ao=0.22):
    """Une forme douce, claire dessous et foncee dessus (ou l'inverse)."""
    m = sdf_mesh(fn, lo, hi, h, tris, "objet", H("#ffffff"), ao=ao); k = np.clip((m.v[:, 1:2] - y0) / (y1 - y0), 0, 1); m.c[:, :3] = mixc(np.asarray(H(bas), float), np.asarray(H(haut), float), k * k * (3 - 2 * k)); return m


def pose(p, n, tour=0.0):
    """Une place sur la peau : +Y sort du corps."""
    n = np.asarray(n, float); n /= np.linalg.norm(n); u = np.cross([0, 1, 0] if abs(n[1]) < 0.9 else [1, 0, 0], n); u /= np.linalg.norm(u); w = np.cross(u, n); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = u, n, w, p; return M @ Ry(tour)


def tache(p, n, r, c, glow=1.0, e=0.010, k=16, bombe=0.05):
    """Une tache ronde posee sur la peau, a peine bombee."""
    M = pose(np.asarray(p, float), n); V = [(0, e + r * bombe, 0)] + [(np.cos(a) * r, e, np.sin(a) * r) for a in np.arange(k) * 2 * PI / k]; m = Mesh(np.array(V, float), np.array([(0, 1 + (i + 1) % k, 1 + i) for i in range(k)]), np.tile([0.0, 1.0, 0.0], (k + 1, 1)), mat="objet")
    m.c[:, :3] = H(c) if isinstance(c, str) else c; m = z2(m.transform(M)); m.uv2[:, 1] = glow; return m


pastille = tache


def gros_oeil(x, y, z, r, iris="#3B2E6E", blanc="#F7FBFF", vers=1.0, glow=0.35):
    """Un bel oeil rond, sur le cote : blanc, iris, pupille, deux reflets."""
    s = np.sign(z) or 1.0; o = [Sp(r, r, r * 0.55, x, y, z, 0, H(blanc), 18, 12, glow=glow), Sp(r * 0.72, r * 0.76, r * 0.30, x + r * 0.10 * vers, y, z + s * r * 0.40, 0, H(iris), 16, 10), Sp(r * 0.42, r * 0.48, r * 0.16, x + r * 0.13 * vers, y, z + s * r * 0.60, 0, H("#15122B"), 14, 9)]
    return o + [Sp(r * 0.17, r * 0.18, r * 0.08, x + r * 0.32 * vers, y + r * 0.26, z + s * r * 0.70, 0, BLANC, 9, 6, glow=1.0), Sp(r * 0.08, r * 0.08, r * 0.05, x - r * 0.06 * vers, y - r * 0.22, z + s * r * 0.74, 0, BLANC, 7, 5, glow=1.0)]


# ------------------------------------------------------------------------------------------------ le sous-marin
JAUNE, JAUNE_F, ORANGE, MENTHE, CREME_, CUIVRE = H("#FFC83D"), H("#F2A81F"), H("#FF8E4F"), H("#3FBFB0"), H("#FFF3D8"), H("#D98B4A")


def sousmarin():
    """Rond comme un jouet : une coque jaune, un pont creme, deux sieges cote a cote, un gros phare a l'avant."""
    fn = lambda p: smax(smin(sd_ellipsoid(p, (0, 0, 0), (1.72, 0.66, 0.98)), sd_ellipsoid(p, (-1.30, 0.10, 0), (0.85, 0.40, 0.46)), 0.20), -sd_ellipsoid(p, (0.22, 0.62, 0), (0.86, 0.52, 0.74)), 0.03)
    m = sdf_mesh(fn, (-2.3, -0.75, -1.1), (1.8, 0.75, 1.1), 0.045, 5200, "objet", JAUNE, ao=0.25); y = m.v[:, 1]; dedans = ((m.v[:, 0] - 0.22) / 0.885) ** 2 + ((y - 0.62) / 0.545) ** 2 + (m.v[:, 2] / 0.765) ** 2 < 1.0
    m.c[:, :3] = np.where((y < -0.20)[:, None], np.asarray(CREME_, float), np.asarray(JAUNE, float)); m.c[dedans, :3] = np.asarray(MENTHE, float) * 0.92; ms = [z2(m)]
    e = lambda t: (1.735 * np.cos(t), -0.20, 0.99 * np.sin(t) * np.sqrt(1 - (0.20 / 0.66) ** 2) / np.sqrt(1 - (0.20 / 0.66) ** 2 * 0))
    k = np.sqrt(1 - (0.20 / 0.66) ** 2); ms.append(Tu([(1.735 * k * np.cos(t), -0.20, 0.995 * k * np.sin(t)) for t in np.linspace(-2.35, 2.35, 46)], 0.034, 0, ORANGE, 8))
    bord_ = []
    for t in np.linspace(0, 2 * PI, 57):
        for q in np.linspace(0.45, 1.2, 160):
            x, z = 0.22 + 0.86 * np.cos(t) * q, 0.74 * np.sin(t) * q; y2 = 1 - (x / 1.72) ** 2 - (z / 0.98) ** 2; y = 0.66 * np.sqrt(max(y2, 0.0))
            if ((x - 0.22) / 0.86) ** 2 + ((y - 0.62) / 0.52) ** 2 + (z / 0.74) ** 2 > 1.0: break
        bord_.append((x, y + 0.012, z))
    ms.append(Tu(bord_, 0.062, 0, CUIVRE, 10))
    for s in (-1, 1):
        ms += [B(0.44, 0.10, 0.44, 0.06, 0.16, s * 0.33, 0, H("#F0705E"), 0.05), B(0.12, 0.46, 0.42, -0.20, 0.20, s * 0.33, 0, H("#F0705E"), 0.05, M=T(0, 0, 0))]
        zh = 0.98 * np.sqrt(1 - (0.86 / 1.72) ** 2 - (0.12 / 0.66) ** 2); P = pose((-0.86, 0.12, s * (zh - 0.02)), (-0.86 / 1.72 ** 2, 0.12 / 0.66 ** 2, s * zh / 0.98 ** 2))
        ms += [Cy(0.225, 0.215, 0.060, 0, 0, 0, 0, CUIVRE, 28, M=P), Cy(0.155, 0.150, 0.072, 0, 0, 0, 0, H("#BFEFFF"), 24, glow=0.55, M=P)] + [Sp(0.020, 0.012, 0.020, 0.187 * np.cos(a), 0.062, 0.187 * np.sin(a), 0, H("#8E5527"), 8, 5).transform(P) for a in np.linspace(0, 2 * PI, 9)[:-1]]
        pod = La([(0, -0.62), (0.13, -0.56), (0.19, -0.30), (0.19, 0.30), (0.13, 0.52), (0, 0.60)], 0, 0, 0, 0, ORANGE, 18).transform(T(-0.05, -0.52, s * 0.72) @ Rz(-90)); ms.append(pod)
        ms += [Tu([(0.30, -0.30, s * 0.62), (0.30, -0.46, s * 0.70)], 0.045, 0, CUIVRE, 8, n=4), Tu([(-0.42, -0.30, s * 0.62), (-0.42, -0.46, s * 0.70)], 0.045, 0, CUIVRE, 8, n=4)]
        ail = Ex([(0, 0), (0.52, 0.10), (0.44, 0.50), (0.12, 0.56)], 0.055, 0, 0, 0, 0, ORANGE, 0.02); ms.append(ail.transform(T(-2.02, 0.06, 0) @ Rx(s * 90) @ T(0, 0.10, 0)))
        ms += [Cy(0.150, 0.170, 0.16, 0, 0, 0, 0, CUIVRE, 22, M=T(1.38, 0.30, s * 0.40) @ Rz(-96) @ T(0, -0.02, 0)), Cy(0.135, 0.135, 0.02, 0, 0, 0, 0, H("#FFF6C8"), 20, glow=1.0, M=T(1.38, 0.30, s * 0.40) @ Rz(-96) @ T(0, 0.14, 0))]
    ms.append(Ex([(0, 0), (0.46, 0.02), (0.30, 0.60), (0.02, 0.66)], 0.06, 0, 0, 0, 0, ORANGE, 0.02).transform(T(-2.02, 0.30, 0)))
    ms.append(Ex([(0, 0), (0.44, 0.0), (0.26, -0.42), (0.04, -0.46)][::-1], 0.055, 0, 0, 0, 0, ORANGE, 0.02).transform(T(-2.0, -0.10, 0)))
    ms += [Cy(0.20, 0.13, 0.20, 0, 0, 0, 0, CUIVRE, 20, M=T(-2.10, 0.10, 0) @ Rz(90)), Tu([(2.22 * np.cos(a) * 0 - 2.32, 0.10 + 0.40 * np.sin(a), 0.40 * np.cos(a)) for a in np.linspace(0, 2 * PI, 33)], 0.032, 0, CUIVRE, 8)]
    ms += [Tu([(-2.30, 0.10 + 0.40 * np.sin(a), 0.40 * np.cos(a)), (-2.12, 0.10 + 0.16 * np.sin(a), 0.16 * np.cos(a))], 0.020, 0, CUIVRE, 7, n=4) for a in (PI / 4, 3 * PI / 4, 5 * PI / 4, 7 * PI / 4)]
    # le periscope, le tableau de bord, le volant, et un sourire a l'avant
    ms += [Tu([(-0.82, 0.42, 0), (-0.82, 1.18, 0), (-0.80, 1.30, 0), (-0.66, 1.34, 0)], 0.060, 0, CUIVRE, 10), Cy(0.085, 0.085, 0.05, 0, 0, 0, 0, H("#BFEFFF"), 16, glow=0.6, M=T(-0.68, 1.34, 0) @ Rz(-90))]
    ms += [B(0.20, 0.17, 1.02, 0.78, 0.30, 0, 0, CREME_, 0.05), Tu([(0.60, 0.46 + 0.10 * np.sin(a), -0.33 + 0.10 * np.cos(a)) for a in np.linspace(0, 2 * PI, 21)], 0.018, 0, H("#6A4A34"), 7)]
    ms += [Sp(0.026, 0.026, 0.026, 0.70, 0.475, z, 0, c, 8, 6, glow=0.9) for z, c in ((0.18, H("#FF7B6B")), (0.28, H("#FFD84A")), (0.38, H("#7BE08A")))]
    nez = lambda y, z: 1.72 * np.sqrt(max(0.0, 1 - (y / 0.66) ** 2 - (z / 0.98) ** 2)) + 0.004
    ms.append(Tu([(nez(0.10 - 0.13 * np.cos(q), 0.30 * np.sin(q)), 0.10 - 0.13 * np.cos(q), 0.30 * np.sin(q)) for q in np.linspace(-1.25, 1.25, 15)], 0.024, 0, H("#8A4A1E"), 7)); ms += [Sp(0.05, 0.075, 0.055, nez(0.20, z) - 0.02, 0.20, z, 0, H("#5A3416"), 12, 8) for z in (-0.17, 0.17)]
    return ms


def dome():
    """La bulle de verre, au-dessus des deux sieges."""
    R = 0.89; return [La([(R * np.cos(a), 0.76 * np.sin(a)) for a in np.linspace(0.0, PI / 2, 15)], 0, 0, 0, 0, H("#DDF6FF"), 34, rz=0.90)]


def helice():
    ms = [Sp(0.085, 0.085, 0.085, 0, 0, 0, 0, CUIVRE, 14, 10)]
    for k in range(4): ms.append(Sp(0.026, 0.150, 0.080, 0, 0.19, 0, 0, H("#F2B25C"), 12, 8).transform(Rx(k * 90) @ T(0, 0.19, 0) @ Ry(28) @ T(0, -0.19, 0)))
    return ms


# ------------------------------------------------------------------------------------------------ les betes
def nautile():
    n, k = 74, 26; tour = 2.15 * 2 * PI; V, C = [], []; a = np.linspace(0, tour, n); r = 0.055 * np.exp(0.185 * a); creme, brun = H("#FFF1DC"), H("#D9653B")
    for i in range(n):
        R_ = r[i] * 1.02; c = np.array([np.cos(a[i]), np.sin(a[i]), 0]) * r[i] * 0.72; u = np.array([np.cos(a[i]), np.sin(a[i]), 0])
        for q in np.linspace(0, 2 * PI, k):
            V.append(c + u * np.cos(q) * R_ * 0.62 + np.array([0, 0, 1]) * np.sin(q) * R_ * 0.60); z = np.clip(np.sin(a[i] * 5.2 + abs(np.sin(q)) * 1.1) * 3.0 + 0.4, 0, 1) * smoothstep(0.1, 0.5, 0.75 + 0.5 * np.cos(q)) * (1.0 - smoothstep(tour - 1.5, tour - 0.7, a[i])); C.append(np.asarray(creme) * (1 - z) + np.asarray(brun) * z)
    m = Mesh(np.array(V), grid_faces(n, k), mat="objet"); m.recompute_normals(); ctr = np.repeat(np.stack([np.cos(a) * r * 0.72, np.sin(a) * r * 0.72, 0 * a], 1), k, 0)
    if np.mean(np.sum(m.n * (m.v - ctr), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); ms = [tourne(m).transform(Rz(-52) @ S(1.25, 1.25, 1.25))]; f = a[-1]; q = np.radians(-52); at = (np.array([np.cos(f), np.sin(f)]) * r[-1] * 0.72 * 1.25); at = np.array([at[0] * np.cos(q) - at[1] * np.sin(q), at[0] * np.sin(q) + at[1] * np.cos(q)])
    x, y = at; ms += [Sp(0.30, 0.36, 0.34, x + 0.10, y + 0.06, 0, 0, H("#B5512F"), 20, 14), Sp(0.24, 0.27, 0.30, x + 0.20, y - 0.10, 0, 0, H("#FFE3CC"), 18, 12)]
    for s in (-1, 1): ms += gros_oeil(x + 0.27, y + 0.13, s * 0.285, 0.125, "#5A3A8A")
    for j in range(15): p = j * 2 * PI / 15; b = 0.10 + 0.07 * (j % 2); ms.append(Tu([(x + 0.34, y - 0.12 + 0.13 * np.sin(p), 0.15 * np.cos(p)), (x + 0.58, y - 0.16 + (0.13 + b) * np.sin(p), (0.15 + b) * np.cos(p)), (x + 0.82, y - 0.10 + (0.10 + b * 1.7) * np.sin(p), (0.12 + b * 1.5) * np.cos(p))], [0.034, 0.024, 0.008], 0, H("#FFC9A8"), 6, n=8, glow=0.25))
    return ms


def raie_lune():
    """Une grande cape bleu nuit, le ventre plein d'etoiles."""
    n, k = 49, 21; us = np.linspace(-1, 1, n); vs = np.linspace(0, 1, k); ms = []; F_ = lambda u: 0.95 - 1.55 * abs(u) ** 1.55 + 0.16 * np.exp(-(u / 0.16) ** 2); A_ = lambda u: -1.02 + 0.10 * np.cos(u * PI * 2) + (F_(1.0) + 0.90) * abs(u) ** 2.6
    for cote in (1, -1):
        V, C = [], []
        for u in us:
            a, b = F_(u), A_(u); b = min(b, a - 0.03); e = 0.30 * (1 - abs(u)) ** 1.15 + 0.012
            for v in vs:
                x = a + (b - a) * v; V.append((x, cote * e * (np.sin(PI * min(1.0, v * 1.0)) ** 0.62) + 0.10 * abs(u) ** 2, u * 2.25)); q = np.clip(0.45 + 0.6 * bruit(x * 6, u * 14, 4.0, 5), 0, 1)
                C.append(np.asarray(H("#2C3F8F")) * (1 - q) + np.asarray(H("#4C66C8")) * q if cote > 0 else np.asarray(H("#E9F3FF")) * (1 - 0.35 * abs(u) ** 2) + np.asarray(H("#7F9AE6")) * 0.35 * abs(u) ** 2)
        m = Mesh(np.array(V), grid_faces(n, k), mat="objet"); m.recompute_normals()
        if np.mean(m.n[:, 1]) * cote < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C); ms.append(z2(m))
    r = np.random.default_rng(4)
    for j in range(46):
        u = r.uniform(-0.86, 0.86); v = r.uniform(0.14, 0.86); a, b = F_(u), A_(u); e = 0.30 * (1 - abs(u)) ** 1.15 + 0.012; c = 1 if j % 3 else -1; y = c * e * np.sin(PI * v) ** 0.62 + 0.10 * abs(u) ** 2
        ms.append(pastille(np.array([a + (b - a) * v, y, u * 2.25]), np.array([0.0, c, 0.12 * u]), r.uniform(0.030, 0.075), "#A9F2FF" if j % 4 else "#FFE9A8", 1.0))
    for s in (-1, 1):
        ms.append(Tu([(0.92, 0.0, s * 0.30), (1.20, -0.03, s * 0.36), (1.40, -0.10, s * 0.29)], [0.085, 0.070, 0.028], 0, H("#3A50AA"), 9, n=9)); ms += gros_oeil(0.72, 0.06, s * 0.50, 0.080, "#1D2F6E")
        ms.append(pastille(np.array([0.30, 0.300, s * 0.36]), np.array([0, 1.0, 0.05 * s]), 0.20, "#7FA0F0", 0.25, 0.006, 24, 0.02))
    ms += [Tu([(-0.95, 0.02, 0), (-1.8, 0.08, 0.02), (-2.9, 0.02, -0.04)], [0.050, 0.026, 0.008], 0, H("#2C3F8F"), 7, n=12), Tu([(1.07, -0.045, 0.22 * np.sin(q)) for q in np.linspace(-1.2, 1.2, 11)], 0.016, 0, H("#22306E"), 6)]
    return ms


def meduse_reine():
    """Elle tient salon a deux cents metres de fond. La couronne est d'origine."""
    n = 40; R = 1.12; ms = [La([(0, 0.98), (0.40, 0.95), (0.78, 0.76), (1.02, 0.42), (R, 0.04), (1.06, -0.06), (0.96, 0.0), (0.82, 0.30), (0.42, 0.62), (0, 0.70)], 0, 0, 0, 0, H("#FF9AD0"), n, glow=0.45)]
    for m in ms: k = np.clip(m.v[:, 1:2] / 0.95, 0, 1); m.c[:, :3] = mixc(np.asarray(H("#C77BFF"), float), np.asarray(H("#FFC2E4"), float), k)
    for j in range(16): q = j * PI / 8; ms += [Sp(0.105, 0.080, 0.105, np.cos(q) * 1.07, -0.03, np.sin(q) * 1.07, 0, H("#FFE1F3"), 9, 7, glow=0.7), ruban([(np.cos(q) * 0.55, 0.915, np.sin(q) * 0.55), (np.cos(q) * 0.92, 0.62, np.sin(q) * 0.92), (np.cos(q) * 1.13, 0.10, np.sin(q) * 1.13)], 0.030, H("#FFFFFF"), H("#FFD9F0"), 0, 0.8, vers=(np.cos(q), 0.6, np.sin(q)))]
    ms += [Tu([(0.40 * np.cos(q), 0.985, 0.40 * np.sin(q)) for q in np.linspace(0, 2 * PI, 25)], 0.045, 0, H("#FFD84A"), 8, glow=0.55)]
    for j in range(7): q = j * 2 * PI / 7; ms += [La([(0.085, 0), (0, 0.27)], 0.40 * np.cos(q), 0.99, 0.40 * np.sin(q), 0, H("#FFD84A"), 7, glow=0.55), Sp(0.045, 0.045, 0.045, 0.40 * np.cos(q), 1.29, 0.40 * np.sin(q), 0, H("#FFF6C8"), 8, 6, glow=1.0)]
    for s in (-1, 1): ms += [Sp(0.085, 0.120, 0.05, s * 0.26, 0.50, 0.90, 0, H("#4A2470"), 14, 10), Sp(0.030, 0.036, 0.02, s * 0.26 + 0.025, 0.545, 0.945, 0, BLANC, 8, 6, glow=1.0), Sp(0.10, 0.045, 0.03, s * 0.44, 0.34, 0.925, 0, H("#FF7FB8"), 10, 7, glow=0.4)]
    ms.append(Tu([(0.10 * np.sin(q), 0.36 - 0.05 * np.cos(q), 0.985) for q in np.linspace(-1.2, 1.2, 9)], 0.018, 0, H("#4A2470"), 6)); ms = [m.transform(Ry(90)) for m in ms]
    for j in range(8): q = j * PI / 4 + 0.2; r = 0.40; ms.append(ruban([(np.cos(q) * r, 0.20, np.sin(q) * r), (np.cos(q + 0.5) * r * 1.2, -0.8, np.sin(q + 0.5) * r * 1.2), (np.cos(q + 0.1) * r * 0.9, -1.9, np.sin(q + 0.1) * r * 0.9), (np.cos(q + 0.7) * r * 0.8, -3.0, np.sin(q + 0.7) * r * 0.8)], 0.21, H("#FFB5DE"), H("#C77BFF"), 0, 0.5, vers=(np.cos(q), 0, np.sin(q))))
    for j in range(16): q = j * PI / 8 + 0.1; L = 2.6 + 1.1 * (j % 3) / 2; ms.append(Tu([(np.cos(q) * 0.98, 0.0, np.sin(q) * 0.98), (np.cos(q + 0.15) * 1.02, -L * 0.35, np.sin(q + 0.15) * 1.02), (np.cos(q - 0.1) * 0.90, -L * 0.7, np.sin(q - 0.1) * 0.90), (np.cos(q + 0.1) * 0.80, -L, np.sin(q + 0.1) * 0.80)], [0.022, 0.016, 0.012, 0.004], 0, H("#E3B5FF"), 5, n=13, glow=0.6))
    return ms


def tortue_luth():
    pe, cr = "#3E6F7E", "#BFE6DA"; fn = lambda p: smin(sd_ellipsoid(p, (0, 0, 0), (1.05, 0.40, 0.72)), sd_ellipsoid(p, (-0.92, -0.05, 0), (0.42, 0.14, 0.20)), 0.12)
    m = peau(fn, (-1.45, -0.5, -0.85), (1.2, 0.5, 0.85), 0.05, 2400, pe, cr, -0.22, 0.02); ms = [z2(m)]
    for z in (-0.44, -0.22, 0.0, 0.22, 0.44): ms.append(Tu([(1.0 * np.cos(a) * np.sqrt(max(0.05, 1 - (z / 0.74) ** 2)), 0.405 * np.sin(a) * np.sqrt(1 - (z / 0.74) ** 2) + 0.012, z * (0.55 + 0.45 * np.sin(a))) for a in np.linspace(0.30, PI - 0.18, 15)], 0.030, 0, H("#67A3A8"), 6))
    t = peau(lambda p: smin(sd_ellipsoid(p, (1.30, 0.10, 0), (0.30, 0.235, 0.225)), sd_capsule(p, (0.85, 0.02, 0), (1.20, 0.08, 0), 0.17), 0.10), (0.6, -0.25, -0.35), (1.7, 0.45, 0.35), 0.035, 900, pe, cr, -0.08, 0.12); ms.append(z2(t))
    for s in (-1, 1): ms += gros_oeil(1.40, 0.15, s * 0.195, 0.078, "#25323E"); ms.append(Tu([(1.585, 0.02, s * 0.03), (1.53, 0.005, s * 0.12), (1.43, 0.035, s * 0.205)], 0.013, 0, H("#264853"), 5))
    for s in (-1, 1):
        ms += nageoire([(0.72, -0.02, s * 0.55), (0.66, 0.0, s * 1.15), (0.20, 0.03, s * 1.75), (-0.35, 0.04, s * 2.05)], [(0.18, -0.02, s * 0.58), (0.10, 0.0, s * 1.02), (-0.18, 0.03, s * 1.50), (-0.35, 0.04, s * 2.05)], (0, 1, 0), 0.055, "#4C8290", "#2E5663")
        ms += nageoire([(-0.72, -0.05, s * 0.42), (-1.05, -0.06, s * 0.80), (-1.40, -0.07, s * 0.92)], [(-1.05, -0.05, s * 0.25), (-1.28, -0.06, s * 0.55), (-1.40, -0.07, s * 0.92)], (0, 1, 0), 0.040, "#4C8290", "#2E5663")
    r = np.random.default_rng(8)
    for _ in range(26): a, z = r.uniform(0.5, 2.6), r.uniform(-0.55, 0.55); k = np.sqrt(1 - (z / 0.76) ** 2); ms.append(pastille(np.array([1.03 * np.cos(a) * k, 0.40 * np.sin(a) * k, z * 0.95]), np.array([np.cos(a) * 0.4, 1.0, z * 0.6]), r.uniform(0.014, 0.030), "#D8FFF2", 0.7))
    return ms


def pieuvre_dumbo():
    """Deux nageoires comme des oreilles, une jupe a huit volants, et de grands yeux etonnes."""
    c1, c2 = "#FF9A8B", "#FFD9CB"; tete = lambda p: smin(sd_ellipsoid(p, (-0.05, 0.42, 0), (0.62, 0.66, 0.60)), sd_ellipsoid(p, (0, -0.05, 0), (0.66, 0.30, 0.64)), 0.18)
    ms = [z2(peau(tete, (-0.8, -0.5, -0.8), (0.75, 1.2, 0.8), 0.045, 1900, c1, c2, -0.30, 0.35))]; n, k = 73, 12; V, C = [], []
    for i in range(n):
        q = i / (n - 1) * 2 * PI; pli = 0.5 + 0.5 * np.cos(8 * q)
        for j in range(k): u = j / (k - 1); R = 0.52 + (0.42 + 0.34 * pli) * u ** 0.9; V.append((np.cos(q) * R, -0.02 - 0.62 * u ** 1.35 - 0.10 * pli * u + 0.10 * np.sin(u * PI), np.sin(q) * R)); w = u * (0.55 + 0.45 * pli); C.append(np.asarray(H(c1)) * (1 - w) + np.asarray(H("#FF6F7F")) * w)
    for c in (1, -1):
        m = Mesh(np.array(V) + np.array([0, 0.012 * c, 0]), grid_faces(n, k), mat="objet"); m.recompute_normals()
        if np.mean(m.n[:, 1]) * c < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C) if c > 0 else np.array(C) * 0.4 + np.asarray(H("#FFE9DF")) * 0.6; ms.append(z2(m))
    for j in range(8):
        q = j * PI / 4; d = np.array([np.cos(q), 0, np.sin(q)]); ms.append(Tu([tuple(d * r + np.array([0, y, 0])) for r, y in ((0.55, -0.06), (1.02, -0.42), (1.30, -0.78), (1.22, -1.05))], [0.085, 0.070, 0.050, 0.018], 0, H("#FF7F84"), 8, n=12))
        ms += [Sp(0.034, 0.026, 0.034, *(d * r + np.array([0, y, 0])), 0, H("#FFF1C8"), 8, 6, glow=1.0) for r, y in ((0.86, -0.36), (1.10, -0.62), (1.24, -0.86))]
    for s in (-1, 1):
        ms += nageoire([(0.22, 0.86, s * 0.46), (0.16, 1.10, s * 0.92), (-0.10, 1.22, s * 1.26)], [(-0.36, 0.74, s * 0.46), (-0.46, 0.92, s * 0.90), (-0.10, 1.22, s * 1.26)], (0, 0.9, -s * 0.4), 0.075, "#FFA99A", "#FF7F8B")
        ms += gros_oeil(0.36, 0.38, s * 0.46, 0.165, "#3A2A6A"); ms.append(Sp(0.05, 0.055, 0.09, 0.50, 0.17, s * 0.36, 0, H("#FF6F7F"), 10, 7, glow=0.2))
    ms.append(Tu([(0.605, 0.15 - 0.035 * np.cos(q), 0.10 * np.sin(q)) for q in np.linspace(-1.2, 1.2, 9)], 0.016, 0, H("#6A2A4A"), 6)); return ms


def crabe_geant():
    c1, c2, c3 = H("#F07A3E"), H("#FFD0A0"), H("#C9502A"); m = peau(lambda p: smin(sd_ellipsoid(p, (0, 0, 0), (0.58, 0.40, 0.66)), sd_ellipsoid(p, (0.42, -0.02, 0), (0.28, 0.22, 0.36)), 0.12), (-0.75, -0.55, -0.85), (0.85, 0.55, 0.85), 0.045, 1500, "#F07A3E", "#FFD9B0", -0.30, 0.0); ms = [z2(m)]; r = np.random.default_rng(3)
    for _ in range(30): a, b = r.uniform(0.25, 1.35), r.uniform(0, 2 * PI); d = np.array([np.cos(b) * np.cos(a), np.sin(a), np.sin(b) * np.cos(a)]); ms.append(Sp(*(3 * [r.uniform(0.028, 0.055)]), *(d * np.array([0.58, 0.40, 0.66])), 0, c2, 7, 5, glow=0.25))
    for s in (-1, 1):
        for j in range(4):
            a = np.radians(-52 + 34 * j); d = np.array([np.sin(-a) * 0.9 + 0.05, 0, s * np.cos(a)]); p0 = d * 0.52 + np.array([0, -0.06, 0]); p1 = d * 1.35 + np.array([0, 0.62, 0]); p2 = d * 2.15 + np.array([0, -0.10, 0]); p3 = d * 2.50 + np.array([0, -1.30, 0])
            ms += [Tu([tuple(p0), tuple(p1)], [0.095, 0.075], 0, c1, 9, n=5), Tu([tuple(p1), tuple(p2)], [0.075, 0.058], 0, c1, 9, n=5), Tu([tuple(p2), tuple(p3)], [0.056, 0.016], 0, c3, 8, n=6)] + [Sp(0.100 - 0.018 * q, 0.100 - 0.018 * q, 0.100 - 0.018 * q, *p, 0, c2, 10, 8) for q, p in enumerate((p1, p2))]
        ms += [Tu([(0.50, -0.04, s * 0.30), (1.05, 0.10, s * 0.62), (1.42, -0.05, s * 0.40)], [0.095, 0.080, 0.075], 0, c1, 9, n=10), Sp(0.25, 0.16, 0.13, 1.60, -0.05, s * 0.34, 0, c1, 14, 10)]
        ms += [Tu([(1.70, 0.02, s * 0.36), (1.92, 0.06, s * 0.30), (2.05, 0.0, s * 0.20)], [0.075, 0.055, 0.016], 0, c3, 8, n=8), Tu([(1.70, -0.12, s * 0.32), (1.88, -0.13, s * 0.22), (2.02, -0.05, s * 0.18)], [0.065, 0.045, 0.014], 0, c3, 8, n=8)]
        ms += [Tu([(0.52, 0.16, s * 0.18), (0.62, 0.36, s * 0.22)], 0.036, 0, c1, 7, n=4)] + gros_oeil(0.64, 0.44, s * 0.23, 0.095, "#2A2140")
    ms.append(Tu([(0.70, -0.06 - 0.03 * np.cos(q), 0.12 * np.sin(q)) for q in np.linspace(-1.2, 1.2, 9)], 0.016, 0, H("#7A2E18"), 6)); return ms


def coelacanthe():
    """On le croyait disparu depuis soixante-six millions d'annees. Il n'etait pas au courant."""
    a, b, v = np.asarray(H("#2E4F9E")), np.asarray(H("#22386F")), np.asarray(H("#7FA6E0")); te = lambda t, s, x, z: (a if s > 0.2 else a * (1 - lisse(0.2, -0.7, s)) + v * lisse(0.2, -0.7, s)) * (0.92 + 0.10 * np.sin(x * 21) * np.sin(z * 24))
    ms, pt = corps([0, .05, .14, .30, .48, .66, .80, .92, 1], [.13, .24, .32, .36, .34, .27, .19, .12, .05], [.16, .30, .42, .52, .50, .40, .31, .24, .10], [.14, .27, .38, .44, .42, .34, .27, .22, .10], 1.35, 2.5, te); r = np.random.default_rng(5)
    for _ in range(38): t, q = r.uniform(0.18, 0.92), r.uniform(-0.6, 2.4); p = pt(t, q); e = 0.02; n_ = np.cross(pt(t, q + e) - p, pt(t + e, q) - p); n_ = n_ if np.dot(n_, [0, np.sin(q), np.cos(q)]) > 0 else -n_; ms.append(pastille(p, n_, r.uniform(0.028, 0.060), "#DDEBFF", 0.35))
    c1, c2 = "#3A5DB0", "#223A78"
    ms += nageoire([(0.10, 0.48, 0), (0.02, 0.86, 0), (-0.18, 0.98, 0)], [(-0.34, 0.48, 0), (-0.42, 0.74, 0), (-0.18, 0.98, 0)], (0, 0, 1), 0.030, c1, c2)
    for y, s in ((0.36, 1), (-0.32, -1)): ms.append(Tu([(-0.62, y * 0.85, 0), (-0.80, y + 0.16 * s, 0)], [0.10, 0.08], 0, H("#3A5DB0"), 9, n=5)); ms += nageoire([(-0.72, y + 0.10 * s, 0), (-0.86, y + 0.42 * s, 0), (-1.08, y + 0.50 * s, 0)], [(-0.88, y + 0.06 * s, 0), (-1.08, y + 0.26 * s, 0), (-1.08, y + 0.50 * s, 0)], (0, 0, 1), 0.030, c1, c2)
    ms += nageoire([(-0.95, 0.20, 0), (-1.25, 0.52, 0), (-1.62, 0.44, 0)], [(-1.12, 0.02, 0), (-1.45, 0.10, 0), (-1.62, 0.44, 0)], (0, 0, 1), 0.028, c1, c2) + nageoire([(-0.95, -0.18, 0), (-1.25, -0.48, 0), (-1.62, -0.42, 0)], [(-1.12, -0.02, 0), (-1.45, -0.10, 0), (-1.62, -0.42, 0)], (0, 0, 1), 0.028, c1, c2) + nageoire([(-1.10, 0.07, 0), (-1.55, 0.10, 0), (-1.84, 0.02, 0)], [(-1.10, -0.07, 0), (-1.55, -0.09, 0), (-1.84, 0.02, 0)], (0, 0, 1), 0.026, c1, c2)
    for s in (-1, 1):
        for x, y, L in ((0.55, -0.20, 1.0), (-0.12, -0.36, 0.8)): ms.append(Tu([(x, y, s * 0.28), (x - 0.10, y - 0.16, s * (0.28 + 0.20 * L))], [0.095 * L, 0.075 * L], 0, H("#3A5DB0"), 9, n=5)); ms += nageoire([(x - 0.02, y - 0.12, s * (0.40 + 0.06 * L)), (x - 0.16, y - 0.40 * L, s * (0.42 + 0.34 * L)), (x - 0.46, y - 0.48 * L, s * (0.42 + 0.36 * L))], [(x - 0.18, y - 0.16, s * (0.36 + 0.05 * L)), (x - 0.40, y - 0.28 * L, s * (0.38 + 0.18 * L)), (x - 0.46, y - 0.48 * L, s * (0.42 + 0.36 * L))], (0.2, 0.4, s * 0.8), 0.030, c1, c2)
        ms += gros_oeil(1.02, 0.14, s * 0.275, 0.105, "#C98A2E"); ms.append(Tu([(1.40, -0.05, 0.0), (1.30, -0.09, s * 0.14), (1.05, -0.06, s * 0.285)], 0.016, 0, H("#152450"), 5))
    return ms


def calmar_geant():
    """Onze metres de politesse. Il a de tres grands yeux parce que le journal est ecrit tout petit."""
    c1, c2 = np.asarray(H("#E2553F")), np.asarray(H("#FFB59A")); te = lambda t, s, x, z: (c1 * (1 - lisse(0.1, -0.8, s)) + c2 * lisse(0.1, -0.8, s)) * (0.93 + 0.09 * np.sin(x * 9 + 2 * np.sin(z * 7)))
    ms, pt = corps([0, .05, .16, .34, .55, .78, .92, 1], [.42, .52, .62, .66, .60, .40, .20, .03], [.40, .50, .60, .64, .58, .38, .19, .03], [.38, .48, .56, .60, .54, .36, .18, .03], -0.10, 3.7, te)
    for s in (-1, 1): ms += nageoire([(-2.05, 0.10, s * 0.42), (-2.60, 0.14, s * 1.32), (-3.55, 0.10, s * 1.00)], [(-3.45, 0.06, s * 0.16), (-3.62, 0.08, s * 0.50), (-3.55, 0.10, s * 1.00)], (0, 1, 0), 0.075, "#F0705E", "#B93A34", n=13)
    tete = peau(lambda p: smin(sd_ellipsoid(p, (0.30, -0.02, 0), (0.62, 0.44, 0.52)), sd_ellipsoid(p, (0.85, -0.04, 0), (0.30, 0.34, 0.38)), 0.12), (-0.5, -0.6, -0.7), (1.3, 0.6, 0.7), 0.05, 1200, "#E2553F", "#FFB59A", -0.35, 0.05); ms.append(z2(tete)); r = np.random.default_rng(12)
    for s in (-1, 1): ms += gros_oeil(0.34, 0.06, s * 0.46, 0.265, "#E8A93A", glow=0.5)
    for _ in range(34): t, q = r.uniform(0.08, 0.86), r.uniform(-0.9, 4.0); p = pt(t, q); ms.append(pastille(p, np.array([0, np.sin(q), np.cos(q)]) + 1e-3, r.uniform(0.025, 0.055), "#FFE08A" if _ % 3 else "#9AF0FF", 1.0))
    for j in range(8):
        q = (j + 0.5) * PI / 4; d = np.array([0, np.sin(q), np.cos(q)]); P = [np.array([0.98, 0, 0]) + d * 0.20, np.array([1.75, -0.05, 0]) + d * 0.42, np.array([2.65, 0.05 * np.sin(j * 2.0), 0]) + d * 0.56, np.array([3.45, 0.20 * np.sin(j * 1.7), 0]) + d * (0.50 + 0.22 * np.cos(j * 2.3))]
        ms.append(Tu([tuple(p) for p in P], [0.115, 0.090, 0.055, 0.012], 0, H("#E8604A"), 9, n=18)); ms += [Sp(0.034, 0.034, 0.034, *(P[1] * (1 - u) + P[2] * u - d * 0.085), 0, H("#FFE3D3"), 7, 5, glow=0.3) for u in (0.0, 0.33, 0.66, 1.0)]
    for s in (-1, 1): ms += [Tu([(1.0, -0.10, s * 0.20), (2.6, -0.45, s * 0.75), (4.3, -0.15, s * 1.05), (5.4, 0.25, s * 0.80)], [0.060, 0.045, 0.038, 0.050], 0, H("#F07A62"), 8, n=22), Sp(0.30, 0.085, 0.15, 5.62, 0.33, s * 0.74, 0, H("#FF9A82"), 12, 8), *[Sp(0.030, 0.030, 0.030, 5.45 + 0.12 * j, 0.42, s * 0.74, 0, H("#9AF0FF"), 7, 5, glow=1.0) for j in range(4)]]
    return ms


def cachalot():
    """Dix metres, une tete comme une armoire, et un tout petit sourire dessous."""
    a, b, c = np.asarray(H("#5B6E97")), np.asarray(H("#46587F")), np.asarray(H("#A9BBDA")); te = lambda t, s, x, z: (a * (1 - lisse(-0.15, -0.75, s)) + c * lisse(-0.15, -0.75, s)) * (0.94 + 0.10 * np.sin(x * 5 + np.sin(z * 9) * 2) * (t > 0.36) * (s > -0.2))
    ms, pt = corps([0, .02, .06, .16, .30, .44, .58, .72, .86, .95, 1], [.62, .80, .92, 1.02, 1.08, 1.12, 1.02, .76, .42, .22, .14], [.78, .98, 1.10, 1.16, 1.16, 1.14, 1.0, .74, .44, .26, .18], [.46, .62, .74, .84, .98, 1.02, .92, .68, .40, .24, .16], 4.8, 8.9, te, n=54, ex=(0.70, 0.66))
    ms.append(Tu([(4.05, -0.72, 0), (3.0, -0.93, 0), (1.55, -0.92, 0)], [0.13, 0.22, 0.34], 0, H("#C5D3EA"), 12, n=14)); ms += [La([(0.045, 0), (0, 0.16)], 3.95 - 0.27 * j, -0.70 - 0.055 * j, s * (0.09 + 0.02 * j), 0, BLANC, 6) for j in range(7) for s in (-1, 1)]
    for s in (-1, 1):
        ms += nageoire([(1.55, -0.62, s * 0.86), (1.25, -0.98, s * 1.55), (0.62, -1.25, s * 1.90)], [(0.72, -0.62, s * 0.88), (0.45, -0.95, s * 1.40), (0.62, -1.25, s * 1.90)], (0, 0.85, s * 0.5), 0.10, "#5B6E97", "#3E4F75")
        ms += nageoire([(-3.55, 0.03, s * 0.10), (-4.05, 0.06, s * 1.05), (-4.75, 0.08, s * 1.75)], [(-4.25, 0.03, s * 0.02), (-4.45, 0.05, s * 0.80), (-4.75, 0.08, s * 1.75)], (0, 1, 0), 0.085, "#52658D", "#3A4A6E", n=13)
        ms += gros_oeil(2.05, -0.28, s * 1.045, 0.120, "#22305A"); ms.append(Tu([(1.90, -0.12, s * 1.07), (2.05, -0.09, s * 1.075), (2.20, -0.13, s * 1.07)], 0.020, 0, H("#3E4F75"), 5)); ms.append(Tu([(4.30, -0.60, s * 0.42), (3.2, -0.72, s * 0.62), (2.2, -0.66, s * 0.84), (1.85, -0.52, s * 0.95)], 0.026, 0, H("#33436A"), 6))
        for j in range(5): ms.append(Tu([tuple(pt(0.10 + 0.055 * j, 0.95 if s > 0 else PI - 0.95) * 1.004), tuple(pt(0.13 + 0.055 * j, 0.62 if s > 0 else PI - 0.62) * 1.004)], 0.016, 0, H("#C9D6EE"), 5, n=4))
    ms += [Tu([(-0.6 - 0.36 * j, 0.98 - 0.105 * j, 0), (-0.72 - 0.36 * j, 1.12 - 0.105 * j, 0), (-0.86 - 0.36 * j, 0.96 - 0.105 * j, 0)], [0.10, 0.075, 0.05], 0, H("#46587F"), 7, n=6) for j in range(5)]; r = np.random.default_rng(21)
    for _ in range(26): t, q = r.uniform(0.34, 0.90), r.uniform(-0.1, 3.2); p = pt(t, q); ms.append(pastille(p, np.array([0, np.sin(q) + 0.05, np.cos(q)]), r.uniform(0.020, 0.050), "#CFE6FF", 0.55))
    return ms


def sourire():
    """Dans le noir : deux yeux immenses et un sourire. C'est tout."""
    ms = []; E = H("#FFE9A0")
    for s in (-1, 1): ms += [Sp(0.05, 0.62, 0.46, 0, 0.70, s * 0.95, 0, E, 26, 18, glow=1.0), Sp(0.05, 0.36, 0.20, 0.035, 0.62, s * 0.88, 0, H("#1A1330"), 18, 12), Sp(0.03, 0.10, 0.075, 0.075, 0.84, s * 0.82, 0, BLANC, 10, 7, glow=1.0)]
    q = np.linspace(-1.15, 1.15, 25); ms.append(Tu([(0.02, -0.28 - 0.62 * np.cos(a), 1.30 * np.sin(a)) for a in q], [0.05 + 0.13 * np.cos(a) ** 0.6 for a in q], 0, E, 9, glow=1.0))
    ms += [B(0.06, 0.24, 0.035, 0.20, -0.41 - 0.62 * np.cos(a), 1.30 * np.sin(a), 0, H("#1A1330"), 0.005) for a in np.linspace(-0.85, 0.85, 9)]; return ms


def petit_malin():
    """Celui qui tenait la pancarte : gros comme un melon, tres fier de lui."""
    m = peau(lambda p: smin(sd_ellipsoid(p, (0, 0, 0), (0.30, 0.27, 0.23)), sd_ellipsoid(p, (-0.30, 0.0, 0), (0.14, 0.09, 0.06)), 0.06), (-0.5, -0.35, -0.3), (0.36, 0.35, 0.3), 0.025, 700, "#6B59B8", "#C7B8FF", -0.18, 0.06); ms = [z2(m)]
    for s in (-1, 1): ms += gros_oeil(0.15, 0.07, s * 0.165, 0.085, "#3A2A6A"); ms += nageoire([(0.02, -0.05, s * 0.21), (-0.08, -0.06, s * 0.38), (-0.20, -0.08, s * 0.40)], [(-0.12, -0.05, s * 0.19), (-0.18, -0.06, s * 0.28), (-0.20, -0.08, s * 0.40)], (0, 1, 0), 0.02, "#8F7EE6", "#5A48A8")
    ms += nageoire([(-0.38, 0.04, 0), (-0.50, 0.18, 0), (-0.62, 0.17, 0)], [(-0.38, -0.04, 0), (-0.50, -0.15, 0), (-0.62, 0.17, 0)], (0, 0, 1), 0.02, "#8F7EE6", "#5A48A8") + [Tu([(0.08, 0.25, 0), (0.18, 0.46, 0), (0.34, 0.50, 0)], [0.016, 0.012, 0.010], 0, H("#5A48A8"), 6, n=9), Sp(0.055, 0.055, 0.055, 0.37, 0.49, 0, 0, LUM_J, 12, 9, glow=1.0), Tu([(0.285, -0.05 - 0.03 * np.cos(a), 0.09 * np.sin(a)) for a in np.linspace(-1.2, 1.2, 9)], 0.011, 0, H("#2A1E58"), 5)]; return ms


# ------------------------------------------------------------------------------------------------ ce qui pousse et ce qui traine
def vers_tubes(graine=3, n=13):
    r = np.random.default_rng(graine); ms = [Sp(0.62, 0.20, 0.55, 0, -0.06, 0, 0, H("#4A4468"), 14, 9)]
    for _ in range(n):
        x, z = r.uniform(-0.42, 0.42), r.uniform(-0.36, 0.36); h = r.uniform(0.75, 1.75); a, b = x * 0.45 + r.uniform(-0.10, 0.10), z * 0.45 + r.uniform(-0.10, 0.10); ms += [Tu([(x, -0.05, z), (x + a * 0.5, h * 0.55, z + b * 0.5), (x + a, h, z + b)], [0.060, 0.056, 0.064], 0, H("#F2EBDD"), 8, n=8)]
        ms += [La([(0.030, 0), (0.105, 0.10), (0.090, 0.26), (0, 0.36)], x + a, h - 0.02, z + b, 0, H("#FF5A6E"), 9, glow=0.55)]
    return ms


def ancre():
    f, r = H("#6E7FA6"), H("#C98A5A"); ms = [Tu([(0, 0.1, 0), (0, 3.1, 0)], 0.16, 0, f, 10, n=5), Tu([(-1.0, 2.55, 0), (1.0, 2.55, 0)], 0.10, 0, r, 9, n=5), Tu([(0.30 * np.sin(q), 3.36 - 0.30 * np.cos(q), 0) for q in np.linspace(0, 2 * PI, 23)], 0.075, 0, f, 8), Tu([(1.35 * np.sin(q), 1.35 - 1.28 * np.cos(q), 0) for q in np.linspace(-1.25, 1.25, 21)], 0.15, 0, f, 10)]
    for s in (-1, 1): ms.append(Ex([(-0.34, -0.06), (0.34, -0.06), (0, 0.52)], 0.16, 0, 0, 0, 0, f, 0.03).transform(T(s * 1.34, 0.98, 0) @ Rz(-s * 18)))
    return ms + [Sp(0.20, 0.10, 0.16, 0.10, 0.10, 0.18, 0, H("#7FD0B8"), 9, 6), Sp(0.13, 0.08, 0.12, -0.60, 0.28, 0.14, 0, H("#FF9ACB"), 9, 6)]


def amphore():
    c = H("#D98B5E"); ms = [La([(0, 0), (0.10, 0.02), (0.34, 0.42), (0.38, 0.70), (0.24, 1.00), (0.115, 1.14), (0.105, 1.34), (0.17, 1.42), (0.12, 1.42), (0.07, 1.30)], 0, 0, 0, 0, c, 20), Tu([(0.372 * np.cos(q), 0.62, 0.372 * np.sin(q)) for q in np.linspace(0, 2 * PI, 25)], 0.022, 0, H("#7A4A3A"), 6)]
    for s in (-1, 1): ms.append(Tu([(s * 0.12, 1.30, 0), (s * 0.36, 1.26, 0), (s * 0.33, 0.92, 0)], 0.035, 0, c, 7, n=9))
    return [m.transform(T(0, 0.22, 0) @ Rz(62)) for m in ms]


BETES = {"sousmarin": sousmarin, "sousmarin_dome": dome, "sousmarin_helice": helice, "nautile": nautile, "raie_lune": raie_lune, "meduse_reine": meduse_reine, "tortue_luth": tortue_luth, "pieuvre_dumbo": pieuvre_dumbo, "crabe_geant": crabe_geant,
         "coelacanthe": coelacanthe, "calmar_geant": calmar_geant, "cachalot": cachalot, "sourire": sourire, "petit_malin": petit_malin, "vers_tubes": vers_tubes, "ancre": ancre, "amphore": amphore}


# ------------------------------------------------------------------------------------------------ les trois fosses
LONG = 190.0
FOSSES = [
    dict(graine=11, amp=(5.5, 27.0, 2.2, 11.0), haut=[(20, 1.5), (0, 0.0), (-40, -5.0), (-70, -8.0), (-110, -15.0), (-150, -19.0), (-210, -24.0)], larg=[(20, 11), (-20, 13), (-48, 10.5), (-80, 14.5), (-112, 11), (-150, 15), (-210, 12)],
         roc=("#3E5C94", "#5F83BC"), sab=("#7FA9C4", "#BFD9E0"), mousse="#4FA39A", veine="#6FF0E6", force=0.35),
    dict(graine=29, amp=(6.5, 31.0, 1.6, 9.0), haut=[(20, 1.0), (0, 0.0), (-36, -3.5), (-64, -9.0), (-100, -12.0), (-140, -18.0), (-210, -21.0)], larg=[(20, 11), (-30, 15), (-62, 11), (-96, 13.5), (-128, 12), (-160, 14.5), (-210, 12)],
         roc=("#2F4A63", "#4C7488"), sab=("#5F8F92", "#9CC4B4"), mousse="#3F7F63", veine="#FFB35C", force=0.30),
    dict(graine=53, amp=(6.0, 24.0, 2.6, 12.5), haut=[(20, 2.0), (0, 0.0), (-30, -7.0), (-60, -10.0), (-96, -19.0), (-138, -23.0), (-210, -30.0)], larg=[(20, 11), (-26, 12), (-60, 14.5), (-98, 11), (-140, 15.5), (-172, 12), (-210, 12)],
         roc=("#211F48", "#3B3670"), sab=("#3A3F78", "#5D66A8"), mousse="#3A2F6A", veine="#8FE8FF", force=0.80),
]


class Fosse:
    def __init__(s, d): s.d = d; s.g = d["graine"]
    def lit(s, z, cle, n=9): a = sorted(s.d[cle]); X, Y = [q[0] for q in a], [q[1] for q in a]; return sum(np.interp(np.asarray(z, float) + q, X, Y) for q in np.linspace(-9, 9, n)) / n
    def cx(s, z): z = np.asarray(z, float); a, p, b, q = s.d["amp"]; return (a * np.sin(z / p + s.g) - a * np.sin(s.g) * 0 + b * np.sin(z / q)) * smoothstep(6, -24, z)
    def u(s, x, z): return np.abs(np.asarray(x) - s.cx(z)) / s.lit(z, "larg")
    def h(s, x, z):
        x, z = np.asarray(x, float), np.asarray(z, float); u = s.u(x, z); g = s.g
        b = (bruit(x, z, 9.0, g) - 0.5) * 2.0 + (bruit(x, z, 3.6, g + 1) - 0.5) * 0.7
        m = smoothstep(0.72, 1.22, u) * (11.0 + 7.0 * bruit(x, z, 7.0, g + 2)) + smoothstep(1.15, 1.75, u) * 11.0
        return s.lit(z, "haut") + b * smoothstep(1.4, 0.6, u) + m * (0.86 + 0.28 * bruit(x, z, 3.0, g + 3))
    def mesh(s, za, zb):
        nx, nz = 47, int(round((za - zb) / 1.35)) + 1; e = 0.4; gx, gz = np.meshgrid(np.linspace(-1, 1, nx), np.linspace(zb, za, nz), indexing="ij"); x = s.cx(gz) + np.sign(gx) * abs(gx) ** 1.15 * 26.0; y = s.h(x, gz)
        m = Mesh(np.stack([x.ravel(), y.ravel(), gz.ravel()], 1), grid_faces(nx, nz)); X, Z = x.ravel(), gz.ravel(); n = np.stack([s.h(X - e, Z) - s.h(X + e, Z), np.full_like(X, 2 * e), s.h(X, Z - e) - s.h(X, Z + e)], 1); m.n = (n / np.linalg.norm(n, axis=1, keepdims=True)).astype(F32)
        a = m.v[m.f]; k = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
        if k[:, 1].mean() < 0: m.f = m.f[:, ::-1]
        t = smoothstep(0.55, 0.86, m.n[:, 1])[:, None]; w = bruit(X, Z, 2.3, s.g + 7)[:, None]; v = lambda c: np.asarray(H(c), float); r0, r1 = map(v, s.d["roc"]); s0, s1 = map(v, s.d["sab"])
        bandes = 0.5 + 0.5 * np.sin(m.v[:, 1:2] * 1.5 + 3.0 * bruit(X, Z, 6.0, s.g + 9)[:, None]); co = mixc(r0, r1, np.clip(0.65 * w + 0.35 * bandes, 0, 1)) * (1 - t) + mixc(s0, s1, np.clip(w * 1.25, 0, 1)) * t
        mo = smoothstep(0.55, 0.80, bruit(X, Z, 5.5, s.g + 11))[:, None]; co = mixc(co, v(s.d["mousse"]), mo * 0.6); m.c[:, :3] = np.clip(co, 0, 1); m.c[:, 3] = np.clip(0.60 + 0.40 * t[:, 0] + 0.12 * (w[:, 0] - 0.5), 0.3, 1)
        ve = np.abs(bruit(X, Z, 4.6, s.g + 13) - 0.5); g_ = np.clip(1 - ve / 0.030, 0, 1) * smoothstep(0.92, 0.55, m.n[:, 1]) * s.d["force"]; m.uv2 = np.stack([np.zeros(len(X)), g_], 1).astype(F32); q = g_ > 0.08; m.c[q, :3] = mixc(m.c[q, :3], v(s.d["veine"]), np.clip(g_[q, None] * 1.5, 0, 1)); m.uv = m.v[:, [0, 2]].copy(); m.mat = "objet"; return m
    def libre(s, x, z, pente=1.0): e = 0.6; return np.hypot(s.h(x + e, z) - s.h(x - e, z), s.h(x, z + e) - s.h(x, z - e)) / (2 * e) < pente
    def semis(s, graine, n, a, b, ecart, dans=0.80, dehors=0.0, evite=(), taille=(0.75, 1.35)):
        r = np.random.default_rng(graine + s.g); out = []
        for _ in range(n * 50):
            if len(out) >= n: break
            z = r.uniform(b, a); L = float(s.lit(z, "larg")); x = float(s.cx(z)) + r.uniform(-1, 1) * L * dans; u = float(s.u(x, z))
            if u < dehors or not bool(s.libre(x, z)) or any(np.hypot(x - p[0], z - p[1]) < ecart for p in out) or any(np.hypot(x - p[0], z - p[1]) < p[2] for p in evite): continue
            out.append([round(x, 2), round(z, 2), round(float(r.uniform(0, 360)), 0), round(float(r.uniform(*taille)), 2)])
        return out
    def sur(s, dx, z, up=0.0): x = float(s.cx(z)) + dx; return [round(x, 2), round(float(s.h(x, z)) + up, 2), round(z, 2)]


def fonds():
    plan = []
    for k, d in enumerate(FOSSES):
        f = Fosse(d); T_ = (18, -34, -84, -134, -206); out = {"sol_%d" % (j + 1): f.mesh(T_[j], T_[j + 1]) for j in range(4)}; r = save_static(GLB("fosse_%d" % (k + 1)), out); zs = np.arange(0, -LONG - 4.01, -2.0)
        axe = [[round(float(f.cx(z)), 2), round(float(f.lit(z, "haut")), 2), round(float(f.lit(z, "larg")), 2)] for z in zs]; xs = np.arange(-28, 28.1, 2.0); zg = np.arange(12, -206.1, -2.0); grille = [[int(round(float(f.h(x, z)) * 10)) for x in xs] for z in zg]
        o = dict(axe=axe, h=grille, plantes={}, roches={}, decor=[])
        S_ = lambda g, n, a, b, e, **q: f.semis(g, n, a, b, e, **q)
        if k == 0:
            o["plantes"] = {"varech_2": S_(1, 24, 8, -70, 2.6, dehors=0.5), "corail_cerf": S_(2, 30, 6, -110, 2.4, dehors=0.25), "corail_eventail": S_(3, 26, 6, -150, 2.6, dehors=0.3), "corail_tubes": S_(4, 24, 0, -170, 2.6, dehors=0.25), "corail_cerveau": S_(5, 16, 6, -90, 3.0, dehors=0.2), "anemone": S_(6, 34, 0, -196, 2.4), "touffe": S_(7, 60, 8, -120, 1.8), "lanternes": S_(8, 20, -60, -196, 4.0, dehors=0.35)}
            o["roches"] = {"rocher_1": S_(9, 16, 4, -196, 6.0, dehors=0.45), "rocher_2": S_(10, 9, -10, -190, 9.0, dehors=0.6), "rocher_3": S_(11, 22, 4, -196, 4.0, dehors=0.3)}
            o["decor"] = [["abysses", "arche_roche", *f.sur(0, -44, -0.5), 0.0, 1.9], ["abysses", "cotes", *f.sur(7.0, -104, -0.2), 0.5, 1.2], ["abysses", "arche_roche", *f.sur(-1.0, -146, -0.6), 0.3, 2.1]]
        elif k == 1:
            o["plantes"] = {"varech": S_(1, 34, 6, -90, 2.4, dehors=0.42), "varech_2": S_(2, 26, 4, -130, 2.8, dehors=0.5), "touffe": S_(3, 60, 8, -190, 1.8), "corail_tubes": S_(4, 18, -20, -190, 3.2, dehors=0.3), "anemone": S_(5, 26, -10, -190, 2.8), "lanternes_v": S_(6, 26, -70, -196, 3.8, dehors=0.3)}
            o["roches"] = {"rocher_1": S_(9, 14, 4, -196, 6.0, dehors=0.5), "rocher_3": S_(11, 22, 4, -196, 4.0, dehors=0.35), "rocher_noir": S_(12, 10, -60, -196, 6.0, dehors=0.5)}
            o["decor"] = [["mer", "epave", *f.sur(-6.0, -36, -0.5), 0.5, 2.0], ["fosse", "ancre", *f.sur(5.6, -22, -0.5), -0.4, 1.3], ["mer", "epave", *f.sur(7.2, -92, -0.7), -0.9, 1.7], ["mer", "epave", *f.sur(-6.5, -160, -0.9), 2.4, 2.3], ["fosse", "ancre", *f.sur(-7.0, -112, -0.4), 0.6, 1.1], ["abysses", "colonne", *f.sur(6.0, -138, -0.3), 0.0, 1.2], ["abysses", "colonne_cassee", *f.sur(8.0, -142, -0.3), 0.8, 1.2], ["abysses", "colonne", *f.sur(-8.0, -140, -0.3), 0.0, 1.1]]
            r_ = np.random.default_rng(5); o["decor"] += [["fosse", "amphore", *f.sur(float(r_.uniform(-6, 6)), z, -0.05), float(round(r_.uniform(0, 6), 2)), 1.0] for z in (-30, -40, -42, -88, -97, -134, -145, -154, -166, -168)]
        else:
            o["plantes"] = {"lanternes": S_(1, 34, 0, -196, 3.4, dehors=0.25), "lanternes_v": S_(2, 28, -20, -196, 3.6, dehors=0.3), "anemone": S_(3, 18, -10, -196, 3.6)}
            o["roches"] = {"rocher_noir": S_(9, 22, 4, -196, 5.0, dehors=0.4), "rocher_2": S_(10, 9, -10, -190, 9.0, dehors=0.6), "rocher_1": S_(11, 10, -10, -196, 6.0, dehors=0.5)}
            o["decor"] = [["abysses", "cheminee", *f.sur(dx, z, -0.1), 0.0, q] for dx, z, q in ((-5.5, -24, 1.3), (6.0, -48, 1.6), (-6.5, -78, 1.5), (5.0, -112, 1.4), (7.0, -116, 1.9), (-6.0, -150, 1.6), (6.0, -178, 1.5))] + [["fosse", "vers_tubes", *f.sur(dx, z, -0.05), float(round(z * 0.7 % 6, 2)), q] for dx, z, q in ((-4.2, -26, 1.2), (-6.8, -22, 1.4), (4.6, -50, 1.3), (7.4, -46, 1.2), (-5.2, -80, 1.3), (-8.0, -76, 1.5), (3.8, -110, 1.2), (6.2, -119, 1.4), (-4.6, -152, 1.5), (4.8, -180, 1.4))] + [["abysses", "cotes", *f.sur(-6.0, -128, -0.3), 0.9, 1.7], ["abysses", "arche_roche", *f.sur(0.5, -66, -0.6), 0.1, 2.2]]
        plan.append(o); print("fosse_%d" % (k + 1), sum(int(v) for v in r.values()), {a: len(b) for a, b in {**o["plantes"], **o["roches"]}.items()})
    json.dump(dict(long=LONG, pas=2.0, x0=-28.0, z0=12.0, fosses=plan), open(os.path.join(DATA, "fosse.json"), "w"), separators=(",", ":"))


# ------------------------------------------------------------------------------------------------ les souvenirs
def hublot_mural():
    """Un vrai hublot, avec un vrai petit poisson peint derriere la vitre."""
    M = T(0, 0, 0.03) @ Rx(90); ms = [Cy(0.375, 0.365, 0.055, zone=1, seg=40, M=M), Cy(0.285, 0.285, 0.062, zone=0, c=H("#2C6FA8"), seg=36, M=M), Tu([(0.290 * np.cos(a), 0.290 * np.sin(a), 0.092) for a in np.linspace(0, 2 * PI, 41)], 0.030, 1, None, 9)]
    ms += [Cy(0.026, 0.026, 0.020, zone=2, seg=10, M=T(0.335 * np.cos(a), 0.335 * np.sin(a), 0.082) @ Rx(90)) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    ms += [Sp(0.105, 0.070, 0.014, 0.02, 0.01, 0.094, 0, H("#FFC83D"), 18, 10, glow=0.35), Ex([(0, 0), (-0.075, 0.055), (-0.062, 0), (-0.075, -0.055)], 0.012, -0.075, 0.01, 0.090, 0, H("#FF8E4F"), 0.003, glow=0.35), Sp(0.015, 0.018, 0.006, 0.075, 0.030, 0.108, 0, INK, 8, 6)]
    ms += [Sp(r, r, 0.006, x, y, 0.094, 0, H("#CFF3FF"), 9, 6, glow=0.7) for r, x, y in ((0.018, 0.155, 0.060), (0.012, 0.170, 0.110), (0.009, 0.150, 0.150))]
    ms += [Tu([(x, -0.245, 0.092), (x + 0.02, -0.17, 0.092), (x - 0.01, -0.10 + 0.03 * (j % 2), 0.092)], [0.014, 0.011, 0.004], 0, H("#4FBF8F"), 6, n=9) for j, x in enumerate((-0.13, -0.09, 0.10, 0.14))]
    return ms + [Tu([(0.215 * np.cos(a), 0.215 * np.sin(a), 0.098) for a in np.linspace(1.75, 2.55, 9)], 0.010, 0, BLANC, 6, glow=0.8)]


def zoner_sub(ms):
    """La maquette prend les couleurs du meuble : la coque en teinte a, les pieces en teinte b."""
    out = []
    for m in ms:
        c = m.c[:, :3]; j = np.all(abs(c - np.asarray(JAUNE, float)) < 0.02, 1); o = np.all(abs(c - np.asarray(ORANGE, float)) < 0.02, 1); m.uv2[j, 0] = 1; m.uv2[o, 0] = 2; m.c[j | o, :3] = 1.0; out.append(m)
    return out


def maquette_sousmarin():
    k = 0.185; M = T(0, 0.36, 0) @ Ry(0) @ S(k, k, k); ms = [m.transform(M) for m in zoner_sub(sousmarin())] + [m.transform(T(0.22 * k, 0.36 + 0.52 * k, 0) @ S(k, k, k)) for m in dome()] + [m.transform(T(-2.24 * k, 0.36 + 0.10 * k, 0) @ S(k, k, k)) for m in helice()]
    w = H("#8A5E3E"); return ms + [B(0.62, 0.050, 0.26, 0, 0, 0, 0, w, 0.015), B(0.22, 0.045, 0.012, 0, 0.004, 0.128, 0, H("#FFD166"), 0.003)] + [Tu([(x, 0.04, 0), (x, 0.24, 0)], 0.016, 0, H("#D9A441"), 9, n=4) for x in (-0.15, 0.13)]


def lampe_calmar():
    """Un calmar debout sur ses bras, qui eclaire la piece et qui surveille un peu."""
    ms = [La([(0, 0.92), (0.05, 0.88), (0.115, 0.74), (0.150, 0.58), (0.150, 0.44), (0.110, 0.36), (0, 0.34)], 0, 0, 0, 1, None, 28, glow=0.75), Sp(0.120, 0.075, 0.115, 0, 0.335, 0, 1, None, 20, 12, glow=0.30)]
    for s in (-1, 1):
        ms += nageoire([(s * 0.06, 0.88, 0), (s * 0.20, 0.82, 0), (s * 0.235, 0.74, 0)], [(s * 0.115, 0.70, 0), (s * 0.18, 0.70, 0), (s * 0.235, 0.74, 0)], (0, 0, 1), 0.018, "#FFFFFF", "#FFFFFF"); ms += [Sp(0.036, 0.040, 0.020, s * 0.055, 0.340, 0.100, 0, BLANC, 14, 10, glow=0.6), Sp(0.020, 0.025, 0.010, s * 0.055 + 0.003, 0.338, 0.119, 0, INK, 10, 7), Sp(0.007, 0.008, 0.004, s * 0.055 + 0.010, 0.348, 0.128, 0, BLANC, 6, 5, glow=1.0)]
    for m in ms[2:]: pass
    for j in range(8): q = (j + 0.5) * PI / 4; c, s = np.cos(q), np.sin(q); ms.append(Tu([(c * 0.07, 0.29, s * 0.07), (c * 0.13, 0.16, s * 0.13), (c * 0.20, 0.035, s * 0.20), (c * 0.275, 0.028, s * 0.275), (c * 0.30, 0.075, s * 0.30)], [0.030, 0.027, 0.022, 0.015, 0.007], 2, None, 9, n=20)); ms += [Sp(0.009, 0.009, 0.009, c * r, y, s * r, 0, H("#FFF1C8"), 6, 5, glow=0.8) for r, y in ((0.155, 0.150), (0.195, 0.075))]
    return ms


V3 = [["#F2C14E", "#D98B4A", "#8E5527"], ["#C9D3E6", "#8FA3C9", "#5B6E97"], ["#E8876B", "#C9553F", "#7A2E2A"], ["#8FD0B8", "#4FA39A", "#2E6A66"]]
VM = [["#FFC83D", "#FF8E4F", "#3FBFB0"], ["#F0705E", "#FFF1D6", "#4F8FE0"], ["#4F8FE0", "#FFD166", "#F0705E"], ["#8F7EE6", "#FFD9A0", "#63B98D"]]
VC = [["#FF9A82", "#E2553F", "#FFF1D6"], ["#9AC4FF", "#4F7FD0", "#FFF1D6"], ["#E3B5FF", "#9A6FD8", "#FFF1D6"], ["#A9F0D0", "#3FA98A", "#FFF1D6"]]
OBJETS = {
    "hublot_mural": (hublot_mural, "Hublot du grand fond", "m", "deco", "mur", V3, "La mer est derrière. Enfin, le mur est derrière. Mais on y croit très fort.", dict()),
    "maquette_sousmarin": (maquette_sousmarin, "Maquette du sous-marin", "f", "deco", "partout", VM, "Elle fait « blop » quand personne ne regarde.", dict(petit=True)),
    "lampe_calmar": (lampe_calmar, "Lampe calmar", "f", "lumiere", "partout", VC, "Huit bras, et pas un seul pour aller changer l'ampoule.", dict(lum=[0, 0.62, 0, 1.1, 4.2, "#ffc9a8"], rond=True, rayon=0.30)),
}


def objets():
    from nouveautes import semer, measure
    from meubles import finish as fin_
    p = os.path.join(DATA, "meubles.json"); base = json.load(open(p, encoding="utf-8")); F_, pose_ = base["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in OBJETS.items():
        semer(k); m = fin_(fn(), wall=True) if lieu == "mur" else fin_(fn()); pose_[k] = m; t, h = measure(m); d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="fosse", taille=[max(0.12, x) for x in t], h=h, prix=0, niv=13, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F_[k] = d
    print(save_static(GLB("meubles_fosse"), pose_)); json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(F_), "meubles")


def main(quoi=()):
    if not quoi or "betes" in quoi:
        out = {}
        for k, f in BETES.items(): m = merge(f(), "objet") if k in ("sousmarin_dome", "sourire") else finish(f(), ground=None) if False else merge(f(), "objet"); out[k] = m
        r = save_static(GLB("fosse"), out); print("fosse", {k: int(v) for k, v in r.items()}, sum(r.values()))

    if not quoi or "fonds" in quoi: fonds()
    if not quoi or "objets" in quoi: objets()


if __name__ == "__main__":
    main(sys.argv[1:])
