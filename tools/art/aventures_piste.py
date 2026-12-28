"""La Piste Etincelle : un circuit de rollers au coucher du soleil, sa place, ses gradins et son public.
Appele par aventures.py. Ecrit assets/models/piste.glb et data/piste.json (le trace est le meme pour l'image et pour la course).
"""
import json
import os

import numpy as np

from aventures import *  # noqa: F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, plat, patin, roue, tr, semer, rnd, DATA, OUT, DARK, INK, ROSE, CYAN, LILAS, MIEL, CORAIL, MENTHE, CIEL  # noqa: F401

PTS = [(0, -21), (12, -21.2), (23, -19), (31, -11.5), (32, -1), (25, 7), (15, 9), (7.5, 14), (-2, 20), (-14, 21), (-25, 16.5), (-31, 7), (-28, -2.5), (-29.5, -12), (-21, -19.5), (-10, -21)]
W = 3.6                                 # demi-largeur
PLACE = (0.0, -6.0, 9.6)                # la place, au milieu : x, z, rayon


def catmull(P, sub=40):
    P = np.array(P, float); n = len(P); out = []
    for i in range(n):
        a, b, c, d = P[(i - 1) % n], P[i], P[(i + 1) % n], P[(i + 2) % n]
        for t in np.arange(sub) / sub: out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def relief(x, z): return 1.9 * smoothstep(5.0, 18.0, z) * (0.62 + 0.38 * np.cos((x + 8) * 0.09)) + 0.95 * np.exp(-((x - 33) ** 2 / 60 + (z + 7) ** 2 / 70))


def trace():
    C = catmull(PTS); C2 = np.vstack([C, C[:1]]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C2, axis=0), axis=1))]); n = int(round(L[-1])); s = np.arange(n) * L[-1] / n
    P = np.stack([np.interp(s, L, C2[:, 0]), np.interp(s, L, C2[:, 1])], 1); y = relief(P[:, 0], P[:, 1])
    for _ in range(3): y = np.mean([np.roll(y, k) for k in range(-4, 5)], 0)
    t = np.roll(P, -1, 0) - np.roll(P, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True); return P, y, t, L[-1] / n


P_, Y_, T_, PAS = trace()
N_ = np.stack([-T_[:, 1], T_[:, 0]], 1)     # vers la droite du sens de la course (x, z)
LONG = PAS * len(P_)


def point(s, u, dy=0.0):
    k = (s / PAS) % len(P_); i = int(k); f = k - i; j = (i + 1) % len(P_); p = P_[i] * (1 - f) + P_[j] * f; n = N_[i] * (1 - f) + N_[j] * f; return np.array([p[0] + n[0] * u, Y_[i] * (1 - f) + Y_[j] * f + dy, p[1] + n[1] * u])


def cap(s):
    k = int(s / PAS) % len(P_); return float(np.degrees(np.arctan2(T_[k, 0], T_[k, 1])))


def ruban(us, dy, uvs=True):
    n = len(P_); V, UV = [], []
    for i in range(n + 1):
        for u in us: p = point(i * PAS, u, dy); V.append(p); UV.append((u / W, i * PAS))
    f = grid_faces(n + 1, len(us)); m = Mesh(np.array(V), f, uv=np.array(UV)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m


def bordures():
    ms = []; n = len(P_)
    for s_ in (-1, 1):
        # un boudin a rayures, en morceaux de 1,2 m, et un fil de neon par-dessus
        k = max(1, int(round(1.2 / PAS))); prof = [(0, 0), (0.05, 0.13), (0.16, 0.19), (0.30, 0.16), (0.37, 0.0)]; V, C, F_ = [], [], []
        for a in range(0, n, k):
            b = min(a + k, n); c = [WHITE, ROSE if s_ > 0 else CYAN][(a // k) % 2]; base = len(V)
            for i in range(a, b + 1):
                for o, h in prof: V.append(point(i * PAS, s_ * (W + o), h - 0.02)); C.append(c)
            q = grid_faces(b - a + 1, len(prof)) + base; F_ += q.tolist()
        m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C); m.mat = "objet"; ms.append(z2(m))
        ms.append(Tu([tuple(point(i * PAS, s_ * (W + 0.20), 0.245)) for i in range(0, n + 1, 2)][:-1] + [tuple(point(0, s_ * (W + 0.20), 0.245))], 0.040, 0, CYAN if s_ < 0 else ROSE, 5, glow=1.0))
    return ms


def proche(x, z):
    d = (P_[None, :, 0] - x[:, None]) ** 2 + (P_[None, :, 1] - z[:, None]) ** 2; i = d.argmin(1); return np.sqrt(d[np.arange(len(x)), i]), i


def sol():
    X, Z = np.meshgrid(np.arange(-66, 66.1, 1.6), np.arange(-58, 56.1, 1.6), indexing="ij"); x, z = X.ravel(), Z.ravel(); d, i = proche(x, z); h = relief(x, z)
    loin = np.hypot(x / 66, z / 57); h = h + 3.4 * smoothstep(0.62, 1.0, loin) * (0.55 + 0.45 * np.sin(x * 0.11 + 1.0) * np.cos(z * 0.09))
    k = smoothstep(W + 0.4, W + 7.0, d); y = (Y_[i] - 0.05) * (1 - k) + h * k; rp = np.hypot(x - PLACE[0], z - PLACE[1]); q = smoothstep(PLACE[2] + 4.0, PLACE[2] + 1.0, rp); y = y * (1 - q) - 0.05 * q; y[d < W + 0.5] = Y_[i][d < W + 0.5] - 0.09
    m = Mesh(np.stack([x, y, z], 1), grid_faces(*X.shape)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    bande = 0.5 + 0.5 * np.sign(np.sin((x * 0.72 + z * 0.70) * 0.98)); g = mixc(H("#7CCBA6"), H("#93D8AF"), bande); g = mixc(g, H("#B7E3B0"), 0.5 * np.exp(-((d - W - 0.8) / 0.9) ** 2)); g = mixc(g, H("#8E86D6"), smoothstep(0.45, 0.95, loin) * 0.92); m.c[:, :3] = g; m.mat = "objet"; return z2(m)


def horizon():
    """Trois rangs de collines qui s'eloignent, de plus en plus roses."""
    ms = []
    for r, h0, a, c0, c1, ph in ((74, 7.0, 3.2, "#7F74CC", "#9A83D6", 0.0), (92, 12.5, 5.0, "#A183D2", "#C795DA", 1.7), (112, 19.0, 7.0, "#CB93D3", "#EFA9CB", 3.1)):
        n = 72; V, C = [], []
        for i in range(n + 1):
            t = i / n * 2 * PI; h = h0 * 0.55 + a * (0.55 + 0.45 * np.sin(t * 5 + ph)) * (0.7 + 0.3 * np.sin(t * 11 + ph * 2)); 
            for y, c in ((-6, c0), (h * 0.5, c0), (h, c1)): V.append((np.sin(t) * r, y, np.cos(t) * r)); C.append(H(c))
        m = Mesh(np.array(V), grid_faces(n + 1, 3)); m.recompute_normals(); m.c[:, :3] = np.array(C); m.mat = "fond"; e = m.copy(); e.f = e.f[:, ::-1]; e.n = -e.n; ms += [m if np.dot(m.n[n], m.v[n]) < 0 else e]
    return ms


def place():
    """Le sol de la place : des anneaux de dalles et une etoile au milieu."""
    x0, z0, R = PLACE; ms = []
    for r0, r1, a, b, n in ((8.7, 9.6, "#FFF4E6", "#FFE3C9", 48), (6.4, 8.7, "#F7D3DE", "#F2C4D6", 40), (6.0, 6.4, "#FFF4E6", "#FFF4E6", 40), (3.0, 6.0, "#E4D6F6", "#D9C8F2", 32), (2.6, 3.0, "#FFF4E6", "#FFF4E6", 32), (0.0, 2.6, "#F9DFA6", "#F6D590", 20)):
        for k in range(n):
            t = np.linspace(k, k + 1, 3) / n * 2 * PI; e = 0.012 if n < 48 else 0.006; V = [(np.sin(q) * r, 0, np.cos(q) * r) for r in (r0, r1) for q in t]; m = Mesh(np.array(V), grid_faces(2, 3)); m.n[:] = (0, 1, 0); q_ = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]])[:, 1] < 0; m.f[q_] = m.f[q_][:, ::-1]; m.c[:, :3] = H(a if k % 2 else b); m.mat = "objet"; ms.append(z2(m))
    ms.append(Tu([(np.sin(t) * R, 0.0, np.cos(t) * R) for t in np.linspace(0, 2 * PI, 61)], 0.14, 0, WHITE, 7))
    ms.append(Ex([(np.cos(a) * r, np.sin(a) * r) for a, r in ((PI / 2 + k * PI / 5, 1.9 if k % 2 == 0 else 0.95) for k in range(10))], 0.02, 0, 0, 0, 0, CORAIL, 0.004, M=Rx(-90)))
    return tr(ms, T(x0, 0.0, z0))


# ------------------------------------------------------------------------------------------------ decor
def boule(x, y, z, r, c, c2, seg=12, rings=8):
    m = ellipsoid((r, r * 0.92, r), (0, 0, 0), seg, rings, "objet", (1, 1, 1)); n = m.v / (np.linalg.norm(m.v, axis=1, keepdims=True) + 1e-9); m.c[:, :3] = mixc(H(c), H(c2), np.clip(0.45 + 0.5 * n[:, 1] + 0.15 * np.sin(n[:, 0] * 9 + x) * np.sin(n[:, 2] * 8 + z), 0, 1)); return z2(m.translate(x, y, z))


FEUILLES = [("#E07FA6", "#FFC2D6"), ("#E39A6E", "#FFD9A6"), ("#9A83D8", "#D3C2FA"), ("#5FB79A", "#B4EBC4")]


def arbre(k):
    c, c2 = FEUILLES[k % 4]; h = rnd(1.5, 2.3); ms = [Cy(0.15, 0.09, h, 0, 0, 0, 0, H("#8A5E6E"), 8)]
    for i in range(3 + k % 2): a = i * 2.2 + k; ms.append(boule(cos(a) * 0.55, h + 0.35 + 0.36 * i, sin(a) * 0.55, 0.92 - 0.14 * i, c, c2))
    return tr(ms, S(rnd(0.85, 1.25)))


def sucette(k):
    c = [ROSE, CYAN, MIEL, LILAS][k % 4]; ms = [Cy(0.055, 0.055, 2.5, 0, 0, 0, 0, WHITE, 8), Cy(0.52, 0.52, 0.16, 0, 0, 0, 0, c, 22, M=T(0, 2.9, 0) @ Rx(90) @ T(0, -0.08, 0), b=0.04)]
    for s in (-1, 1): ms.append(Tu([(cos(a) * r, 2.9 + sin(a) * r, s * 0.085) for a, r in zip(np.linspace(0, 5 * PI, 40), np.linspace(0.06, 0.45, 40))], 0.028, 0, WHITE, 4))
    return ms


def pylone(k):
    c = [ROSE, CYAN, MIEL][k % 3]; ms = [La([(0, 0), (0.24, 0), (0.24, 0.08), (0.10, 0.20), (0, 0.20)], 0, 0, 0, 0, WHITE, 12), Cy(0.055, 0.045, 3.2, 0, 0.1, 0, 0, H("#5B4F92"), 8)]
    ms += [Tu([(cos(a) * 0.40, 3.62 + sin(a) * 0.40, 0) for a in np.linspace(0, 2 * PI, 25)], 0.045, 0, c, 6, glow=1.0), St(0.24, 0, 3.62, 0, 0, H("#FFF3C4"), 0.06, glow=1.0)]
    return ms


def tribune():
    ms = []
    for i in range(4): ms.append(B(7.4, 0.46, 0.92, 0, 0.0 + 0.46 * i, -0.92 * i, 0, [H("#6E5FB0"), H("#8472C8")][i % 2], 0.03)); ms.append(B(7.4, 0.06, 0.40, 0, 0.46 * (i + 1), -0.92 * i - 0.14, 0, [ROSE, CIEL, MIEL, MENTHE][i], 0.02))
    for x in (-3.65, 0, 3.65): ms += [Cy(0.07, 0.07, 4.2, x, 0, -3.15, 0, WHITE, 8), Cy(0.05, 0.05, 0.9, x, 3.7, 0, 0, WHITE, 6, M=None)]
    n = 12
    for k in range(n):
        x0 = -3.9 + 7.8 * k / n; P = np.array([[(x0 + 7.8 / n * i, 4.62 - 0.42 * (j / 4) ** 1.7, -3.35 + 3.9 * j / 4) for j in range(5)] for i in range(2)]).reshape(-1, 3); m = Mesh(P, grid_faces(2, 5)); m.recompute_normals(); c = WHITE if k % 2 else CORAIL
        for s in (1, -1): q = m.copy(); q.v = q.v - [0, 0.02 * (s < 0), 0]; up = q.n[:, 1].mean() > 0; q.f = q.f if (up == (s > 0)) else q.f[:, ::-1]; q.n = np.tile([0, float(s), 0.1], (len(q.v), 1)); q.c[:, :3] = c; q.mat = "objet"; ms.append(z2(q))
        ms.append(Sp(0.32, 0.16, 0.03, x0 + 0.325, 4.16, 0.56, 0, c, 10, 5))
    ms.append(B(7.8, 0.10, 0.10, 0, 3.72, -0.02, 0, WHITE, 0.03)); return ms


def fan(genre):
    """Un spectateur tout rond : corps, tete, oreilles, bras leves. Zone 1 : pelage, zone 2 : echarpe."""
    ms = [Sp(0.17, 0.20, 0.15, 0, 0.20, 0, 1, None, 8, 5), Sp(0.19, 0.17, 0.17, 0, 0.50, 0.01, 1, None, 9, 6), z2(lathe([(0.10, 0.325), (0.155, 0.335), (0.150, 0.385), (0.10, 0.395)], 8, "objet", M_.v_()), 2)]
    for s in (-1, 1):
        ms += [plat(0.040, 0.062, T(s * 0.072, 0.520, 0.186) @ Ry(s * 20), INK), plat(0.050, 0.030, T(s * 0.118, 0.468, 0.162) @ Ry(s * 34), ROSE), Tu([(s * 0.13, 0.27, 0.02), (s * 0.23, 0.38, 0.05), (s * 0.24, 0.52, 0.06)], 0.040, 1, None, 4)]
        if genre == "lapin": ms.append(Sp(0.045, 0.15, 0.030, s * 0.085, 0.76, -0.01, 1, None, 6, 4))
        elif genre == "chat": ms.append(z2(lathe([(0.075, 0), (0.045, 0.06), (0.001, 0.13)], 5, "objet", M_.v_()).transform(T(s * 0.115, 0.61, 0) @ Rz(-s * 18)), 1))
        else: ms.append(Sp(0.062, 0.062, 0.035, s * 0.135, 0.645, -0.01, 1, None, 6, 4))
    ms.append(plat(0.034, 0.024, T(0, 0.484, 0.194), INK)); return ms


def accueil():
    """Le comptoir des inscriptions : un store raye, un registre, un grand patin d'enseigne."""
    ms = [B(2.7, 0.92, 0.62, 0, 0, 0.0, 1, None, 0.06, 2), B(2.9, 0.09, 0.80, 0, 0.90, 0.02, 0, WHITE, 0.03)]
    for k in range(6): ms.append(St(0.115, -1.05 + 0.42 * k, 0.48, 0.325, 0, GOLD if k % 2 else WHITE, 0.02))
    for s in (-1, 1): ms += [Cy(0.055, 0.055, 2.55, s * 1.36, 0, -0.42, 0, WHITE, 10), Cy(0.055, 0.055, 2.25, s * 1.36, 0, 0.42, 0, WHITE, 10)]
    ms += store_raye(3.0, 1.5, 2.62, 2.28, 0.72); ms += tr(patin(1.05), T(-0.05, 2.62, 0.10))
    ms += [B(0.44, 0.03, 0.32, -0.55, 0.99, 0.05, 0, H("#8A5E6E"), 0.01), B(0.40, 0.03, 0.28, -0.55, 1.015, 0.05, 0, WHITE, 0.008), Tu([(-0.28, 1.02, 0.08), (-0.20, 1.24, 0.02)], 0.012, 0, CORAIL, 6), Sp(0.10, 0.10, 0.10, 0.60, 1.05, 0.05, 0, MIEL, 12, 8), Cy(0.13, 0.13, 0.03, 0.60, 0.985, 0.05, 0, METAL, 14)]
    for k in range(3): ms += tr(coupe([GOLD, METAL, H("#D08A5C")][k]), T(1.02 + 0.0 * k, 0.99, -0.16 + 0.17 * k) @ S(0.42 - 0.05 * k))
    return ms


def coupe(c): return [Cy(0.20, 0.16, 0.10, 0, 0, 0, 0, DARK, 12), La([(0, 0), (0.05, 0), (0.04, 0.18), (0.20, 0.34), (0.23, 0.56), (0.19, 0.56), (0, 0.40)], 0, 0.10, 0, 0, c, 14)] + [Tu([(s * 0.20, 0.60, 0), (s * 0.34, 0.56, 0), (s * 0.30, 0.44, 0), (s * 0.16, 0.42, 0)], 0.022, 0, c, 5) for s in (-1, 1)]


def store_raye(w, d, haut, bas, z1, n=10, zone=1):
    ms = []
    for k in range(n):
        x0 = -w / 2 + w * k / n; P = np.array([[(x0 + w / n * i, haut + (bas - haut) * (j / 4) ** 1.4, z1 - d + d * j / 4) for j in range(5)] for i in range(2)]).reshape(-1, 3); m = Mesh(P, grid_faces(2, 5)); m.recompute_normals(); z_ = zone if k % 2 else 0; c = M_.v_() if k % 2 else WHITE
        for s in (1, -1): q = m.copy(); q.v = q.v - [0, 0.025 * (s < 0), 0]; up = q.n[:, 1].mean() > 0; q.f = q.f if (up == (s > 0)) else q.f[:, ::-1]; q.n = np.tile([0, float(s), 0.25], (len(q.v), 1)); q.c[:, :3] = c; q.mat = "objet"; ms.append(z2(q, z_))
        ms.append(Sp(w / n * 0.5, 0.11, 0.022, x0 + w / n / 2, bas - 0.03, z1 + 0.005, z_, None if z_ else WHITE, 10, 5))
    return ms


def casque(c, c2=WHITE):
    m = ellipsoid((0.17, 0.15, 0.20), (0, 0, 0), 14, 9, "objet", (1, 1, 1)); m.v[:, 1] = np.maximum(m.v[:, 1], -0.03); m.recompute_normals(); m.c[:, :3] = c; ms = [z2(m)]
    for s in (-1, 0, 1): ms.append(Sp(0.018, 0.012, 0.13, s * 0.065, 0.135 - 0.02 * abs(s), 0.0, 0, c2, 6, 5))
    return ms + [B(0.26, 0.02, 0.10, 0, -0.03, 0.19, 0, c2, 0.008)]


def echoppe():
    """La boutique des patineurs : casques et patins sur les etageres, une guirlande, une grande roue en enseigne."""
    ms = [B(3.4, 0.14, 1.9, 0, 0, -0.35, 0, H("#D9C8F2"), 0.03), B(3.3, 2.5, 0.12, 0, 0.1, -1.18, 2, None, 0.03), B(2.7, 0.86, 0.52, 0, 0.1, 0.30, 1, None, 0.05, 2), B(2.9, 0.08, 0.66, 0, 0.94, 0.32, 0, WHITE, 0.03)]
    for s in (-1, 1): ms += [B(0.12, 2.5, 1.0, s * 1.60, 0.1, -0.72, 2, None, 0.03), Cy(0.055, 0.055, 2.35, s * 1.60, 0.1, 0.52, 0, WHITE, 10)]
    for i, y in enumerate((1.22, 1.78)):
        ms.append(B(2.9, 0.05, 0.36, 0, y, -0.95, 0, WHITE, 0.012))
        for k in range(4):
            x = -1.05 + 0.70 * k
            if (i + k) % 2: ms += tr(casque([ROSE, CYAN, MIEL, LILAS][k]), T(x, y + 0.09, -0.93))
            else: ms += tr(patin(0.52, False), T(x - 0.03, y + 0.05, -0.90))
    ms += store_raye(3.6, 1.5, 2.78, 2.42, 0.80, 12)
    ms += roue(0.44, 0.16, 0, 3.05, 0.10, MIEL, 3); ms += [St(0.20, 0, 3.05, 0.20, 0, WHITE, 0.03), St(0.20, 0, 3.05, 0.0, 0, WHITE, 0.03)]
    ms += tr(casque(CORAIL), T(-0.85, 1.05, 0.34)); ms += tr(patin(0.46, True), T(0.80, 0.99, 0.34)); ms += [B(0.34, 0.20, 0.24, 0.05, 0.98, 0.28, 0, METAL, 0.03), B(0.26, 0.10, 0.02, 0.05, 1.06, 0.41, 0, MENTHE, 0.008)]
    return ms


def podium():
    ms = []
    for x, h, c, n in ((0, 0.62, GOLD, 1), (-0.98, 0.42, H("#C9D3E6"), 2), (0.98, 0.28, H("#D9996A"), 3)):
        ms += [B(0.96, h, 0.96, x, 0, 0, 0, WHITE, 0.03), B(0.98, 0.07, 0.98, x, h - 0.03, 0, 0, c, 0.02)]
        for k in range(n): ms.append(St(0.085, x + (k - (n - 1) / 2) * 0.20, h * 0.48, 0.485, 0, c, 0.015))
    return ms


def depart():
    """Le portique du depart, 9,6 m de large : deux tours, un damier, une horloge et cinq feux (a part)."""
    ms = []; L = W + 1.05
    for s in (-1, 1):
        for dx in (-0.22, 0.22):
            for dz in (-0.22, 0.22): ms.append(Cy(0.05, 0.05, 4.8, s * L + dx, 0, dz, 0, WHITE, 6))
        for k in range(8): y = 0.3 + 0.58 * k; ms += [Tu([(s * L - 0.22, y, 0.22), (s * L + 0.22, y + 0.5, 0.22)], 0.022, 0, H("#C9BDF0"), 4), Tu([(s * L - 0.22, y, -0.22), (s * L + 0.22, y + 0.5, -0.22)], 0.022, 0, H("#C9BDF0"), 4)]
        ms += [B(0.80, 0.26, 0.80, s * L, 0, 0, 0, H("#5B4F92"), 0.05), St(0.42, s * L, 5.2, 0, 0, MIEL, 0.14, glow=0.6)]
    ms.append(B(2 * L + 0.6, 0.98, 0.24, 0, 4.02, 0, 0, H("#5B4F92"), 0.05))
    for s in (-1, 1):
        R_ = np.eye(4) if s > 0 else Ry(180)
        for i in range(22):
            for j in range(4):
                if 6 <= i <= 15: continue
                ms.append(plat(0.40, 0.21, R_ @ T(-4.20 + 0.40 * i, 4.20 + 0.21 * j, 0.125), WHITE if (i + j) % 2 else INK))
        ms += [St(0.26, x, 4.52, s * 0.14, 0, c, 0.03) for x, c in ((-1.35, ROSE), (1.35, CYAN))]
        ms.append(Tu([(-4.6, 4.98, s * 0.10), (4.6, 4.98, s * 0.10)], 0.035, 0, MIEL, 5, glow=1.0)); ms.append(Tu([(-4.6, 4.02, s * 0.10), (4.6, 4.02, s * 0.10)], 0.035, 0, ROSE, 5, glow=1.0))
        ms.append(B(2.2, 0.60, 0.02, 0, 4.22, s * 0.125, 0, INK, 0.03))
    return ms


def feu(): return [Sp(0.15, 0.15, 0.10, 0, 0, 0, 1, None, 14, 9, glow=1.0)]


def rampe():
    """Un tremplin de trois metres, avec ses fleches."""
    w, l, h = 2.6, 2.9, 0.62; t = np.linspace(0, 1, 9); y = h * t ** 1.7; V = np.array([[(x, y[k], -l / 2 + l * t[k]) for k in range(9)] for x in (-w / 2, w / 2)]).reshape(-1, 3); top = Mesh(V, grid_faces(2, 9)); top.recompute_normals()
    if top.n[:, 1].mean() < 0: top.f = top.f[:, ::-1]; top.n = -top.n
    top.c[:, :3] = H("#7A5FD0"); top.mat = "objet"; ms = [z2(top)]
    for s in (-1, 1): ms.append(Tu([(s * w / 2, y[k] + 0.02, -l / 2 + l * t[k]) for k in range(9)], 0.055, 0, CYAN if s < 0 else ROSE, 6, glow=1.0))
    ms.append(B(w, h, 0.05, 0, 0, l / 2 - 0.03, 0, H("#5B4F92"), 0.01))
    for s in (-1, 1):
        Vc = np.array([(s * w / 2, 0, -l / 2 + l * q) for q in t] + [(s * w / 2, y[k], -l / 2 + l * t[k]) for k in range(9)]); m = Mesh(Vc, grid_faces(2, 9)); m.recompute_normals(); 
        if m.n[:, 0].mean() * s < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = H("#5B4F92"); m.mat = "objet"; ms.append(z2(m))
    for q in (0.30, 0.55, 0.80):
        k = np.interp(q, t, y) + 0.03; a = np.degrees(np.arctan(h * 1.7 * q ** 0.7 / l))
        for s in (-1, 1): ms.append(z2(B(0.95, 0.02, 0.20, 0, 0, 0, 0, MIEL, 0.006, glow=0.8).transform(T(0, k, -l / 2 + l * q) @ Rx(-a) @ T(s * 0.36, 0, -0.17) @ Ry(s * 28)), 0, 0.8))
    return ms


def cone(): return [B(0.42, 0.05, 0.42, 0, 0, 0, 0, INK, 0.015), La([(0, 0.04), (0.155, 0.04), (0.125, 0.18), (0.095, 0.32), (0.040, 0.58), (0, 0.60)], 0, 0, 0, 0, CORAIL, 14), La([(0.128, 0.175), (0.136, 0.18), (0.107, 0.31), (0.099, 0.31)], 0, 0, 0, 0, WHITE, 14)]


def etoile_bonus(): return [St(0.30, 0, 0, 0, 0, H("#FFE27A"), 0.13, glow=0.9)]


def montgolfiere():
    ms = []; n = 12
    for k in range(n):
        t = np.linspace(k, k + 1, 3) / n * 2 * PI; v = np.linspace(0, 1, 10); R = 2.1 * np.sin(np.clip(v, 0, 1) ** 0.72 * PI) ** 0.75; R[0] = 0.55; R[-1] = 0; Y = 0 + 4.6 * v; V = np.array([[(np.sin(q) * r, y, np.cos(q) * r) for r, y in zip(R, Y)] for q in t]).reshape(-1, 3); m = Mesh(V, grid_faces(3, 10)); m.recompute_normals()
        if np.mean(np.sum(m.n * (m.v - [0, 2.3, 0]), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = WHITE if k % 2 else M_.v_(); m.mat = "objet"; ms.append(z2(m, 0 if k % 2 else 1))
    ms += [Tu([(np.sin(a) * 0.5, -0.02, np.cos(a) * 0.5) for a in np.linspace(0, 2 * PI, 17)], 0.05, 2, None, 5), La([(0, 0), (0.36, 0), (0.42, 0.50), (0.36, 0.50), (0, 0.08)], 0, -1.62, 0, 0, H("#B07A4E"), 12)]
    for a in (0.8, 2.4, 3.9, 5.5): ms.append(Tu([(np.sin(a) * 0.50, 0, np.cos(a) * 0.50), (np.sin(a) * 0.38, -1.12, np.cos(a) * 0.38)], 0.014, 0, DARK, 4))
    return ms


def haie(x0, z0, a0, a1, R):
    ms = []; n = int((a1 - a0) * R / 0.75)
    for k in range(n + 1): a = a0 + (a1 - a0) * k / n; ms.append(boule(x0 + np.sin(a) * R, 0.30, z0 + np.cos(a) * R, 0.46, *FEUILLES[3], 9, 6))
    return ms


def faire_piste():
    semer(51); ms = {}; J = {}
    ms["sol"] = sol(); ms["horizon"] = horizon(); ms["piste"] = ruban(np.linspace(-W, W, 9), 0.0); ms["piste"].mat = "piste"; b = bordures(); ms["bordures"] = merge(b, "objet"); ms["place"] = merge(place(), "objet")
    # le decor fixe, fondu en quatre quartiers
    Q = {}; pose = lambda m_, x, z, a=0.0, y=None: Q.setdefault(("o" if x < 0 else "e") + ("n" if z < -4 else "s"), []).extend(tr(m_, T(x, haut(x, z) if y is None else y, z) @ Ry(a)))
    d_, i_ = None, None

    def haut(x, z):
        d, i = proche(np.array([float(x)]), np.array([float(z)])); k = smoothstep(W + 0.4, W + 7.0, d)[0]; loin = np.hypot(x / 66, z / 57); h = relief(x, z) + 3.4 * smoothstep(0.62, 1.0, loin) * (0.55 + 0.45 * np.sin(x * 0.11 + 1.0) * np.cos(z * 0.09)); return float((Y_[i[0]] - 0.05) * (1 - k) + h * k)
    for k in range(3): pose(tribune(), -9.0 + 9.0 * k, -26.6, 0.0)
    fans = []
    for k in range(3):
        for i in range(4):
            for j in range(9):
                if rnd() < 0.86: fans.append([round(-9.0 + 9.0 * k - 3.2 + 0.80 * j + rnd(-0.12, 0.12), 2), round(haut(-9.0 + 9.0 * k, -26.6) + 0.46 * (i + 1) + 0.05, 2), round(-26.6 - 0.92 * i - 0.05, 2), int(rnd(0, 3)), int(rnd(0, 6)), round(rnd(), 2)])
    n = 0
    for k in range(400):
        if n >= 34: break
        x, z = rnd(-52, 52), rnd(-44, 44); d, _ = proche(np.array([x]), np.array([z]))
        if d[0] < W + 2.6 or np.hypot(x - PLACE[0], z - PLACE[1]) < PLACE[2] + 2.6 or (abs(x) < 15 and -34 < z < -23) or any(np.hypot(x - a, z - b_) < 4.6 for a, b_ in Q.get("arbres_", [])): continue
        Q.setdefault("arbres_", []).append((x, z)); pose(arbre(n), x, z, rnd(0, 360)); n += 1
    Q.pop("arbres_")
    for k in range(int(LONG / 13.5)): s = 6.5 + 13.5 * k; p = point(s, (W + 1.5) * (1 if k % 2 else -1)); pose(pylone(k), p[0], p[2], cap(s) , haut(p[0], p[2]) - 0.02) if not (abs(p[0]) < 14 and p[2] < -23) else None
    for k, (x, z) in enumerate(((-15.5, -9), (15.5, -8), (-14, 4), (14.5, 1.5), (-20, 8), (3, 9.5), (22, -8), (-8, 11))): pose(sucette(k), x, z, rnd(-30, 30))
    x0, z0, R = PLACE
    for a0, a1 in ((0.50, 1.35), (1.75, 2.62), (3.66, 4.53), (4.93, 5.78)): [Q.setdefault("os" if np.sin((a0 + a1) / 2) < 0 else "es", []).append(m) for m in haie(x0, z0, a0, a1, R + 0.75)]
    for k in range(260):                                                      # petites fleurs dans l'herbe
        x, z = rnd(-34, 34), rnd(-26, 25); d, _ = proche(np.array([x]), np.array([z]))
        if d[0] < W + 0.8 or np.hypot(x - x0, z - z0) < R + 0.6: continue
        c = [ROSE, WHITE, MIEL, H("#C9B2FF")][k % 4]; y = haut(x, z) + 0.10
        for a in (0, 60, 120): Q.setdefault(("o" if x < 0 else "e") + ("n" if z < -4 else "s"), []).append(plat(0.24, 0.09, T(x, y, z) @ Ry(a) @ Rx(-62), c, True))
    for k, v in Q.items(): ms["decor_" + k] = merge(v, "objet"); vertex_ao([ms["decor_" + k]], 8, 1.0, 0.5, ground=None)
    for nom, f in (("accueil", accueil), ("echoppe", echoppe), ("podium", podium), ("depart", depart), ("rampe", rampe), ("cone", cone), ("etoile_bonus", etoile_bonus), ("montgolfiere", montgolfiere), ("feu", feu)): ms[nom] = finish(f())
    for g in ("ours", "lapin", "chat"): ms["fan_" + g] = finish(fan(g))
    J = dict(pas=PAS, long=LONG, large=W, centre=[[round(float(p[0]), 3), round(float(y), 3), round(float(p[1]), 3)] for p, y in zip(P_, Y_)], place=list(PLACE), fans=fans,
             elans=[[round(LONG * f, 1), u] for f, u in ((0.135, 1.6), (0.262, -1.7), (0.405, 1.5), (0.560, -1.4), (0.700, 1.8), (0.875, 0.0))], rampes=[[round(LONG * f, 1), u] for f, u in ((0.335, -0.9), (0.79, 0.9))],
             plots=[[round(LONG * f, 1), u] for f, u in ((0.205, -2.2), (0.215, 0.4), (0.225, 2.6), (0.470, 2.2), (0.480, -0.3), (0.490, -2.5), (0.640, -2.4), (0.650, 0.8), (0.945, -2.2), (0.953, 2.2))],
             etoiles=[[round(LONG * f, 1), u] for f, u in ((0.07, -2.0), (0.085, -2.0), (0.10, -2.0), (0.17, 2.4), (0.24, 1.4), (0.30, 2.2), (0.315, 2.2), (0.38, -2.4), (0.44, 0.0), (0.455, 0.0), (0.52, 2.4), (0.59, 1.8), (0.605, 1.8), (0.62, 1.8), (0.68, -2.3), (0.75, -2.3), (0.765, -2.3), (0.84, 2.5), (0.91, 0.0), (0.925, 0.0))])
    print("piste", save_static(os.path.join(OUT, "piste.glb"), ms), "longueur", round(LONG, 1)); json.dump(J, open(os.path.join(DATA, "piste.json"), "w"), separators=(",", ":"))
