"""La grande cage de minuit : sa plateforme, ses barreaux, le vaisseau, la machine a echanger, et les ombres.
Appele par aventures.py. Ecrit assets/models/cage.glb."""
import os

import numpy as np

from aventures import *  # noqa: F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, plat, tr, semer, rnd, OUT, DARK, INK, ROSE, CYAN, LILAS, MIEL, CORAIL, MENTHE, CIEL, patin  # noqa: F401

R = 13.0                                 # rayon de la plateforme
NUIT = H("#2B2458"); VIOLET = H("#4A3D8F"); ACIER = H("#8E9AD6"); CLAIR = H("#D9DEFF")


def sol_cage():
    """Des dalles hexagonales, un cercle de lumiere, une etoile au centre."""
    ms = [La([(0, -0.55), (R + 0.2, -0.55), (R + 0.75, -0.25), (R + 0.75, 0.0), (R + 0.45, 0.10), (R + 0.30, 0.0), (0, 0.0)], 0, 0, 0, 0, H("#6A5CBE"), 72)]
    a = 1.02; h = a * np.sqrt(3) / 2
    for i in range(-16, 17):
        for j in range(-18, 19):
            x = i * a * 1.5 * 0.5774 * 1.72; z = (j + 0.5 * (i % 2)) * h * 2 * 0.5774 * 1.72
            if np.hypot(x, z) > R - 0.62: continue
            r = a * 0.655; t = np.hypot(x, z) / R; c = mixc(H("#D6CEFF"), H("#A79AE6"), np.array([t]))[0] * (0.93 + 0.14 * rnd()); V = [(x, 0.028, z)] + [(x + np.cos(k * PI / 3) * r, 0.028, z + np.sin(k * PI / 3) * r) for k in range(6)] + [(x + np.cos(k * PI / 3) * (r + 0.035), 0.004, z + np.sin(k * PI / 3) * (r + 0.035)) for k in range(6)]
            F_ = [(0, 1 + (k + 1) % 6, 1 + k) for k in range(6)] + [t_ for k in range(6) for t_ in ((1 + k, 1 + (k + 1) % 6, 7 + k), (1 + (k + 1) % 6, 7 + (k + 1) % 6, 7 + k))]
            m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
            if m.n[0, 1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.n[:7] = (0, 1, 0); m.c[:, :3] = np.clip(c, 0, 1); m.mat = "objet"; ms.append(z2(m))
    for r_, c in ((R - 0.28, CYAN), (4.4, H("#FFF3FF"))): ms.append(Tu([(np.sin(q) * r_, 0.035, np.cos(q) * r_) for q in np.linspace(0, 2 * PI, 73)], 0.045, 0, c, 5, glow=1.0))
    ms.append(z2(Ex([(np.cos(q) * r_, np.sin(q) * r_) for q, r_ in ((PI / 2 + k * PI / 5, 2.1 if k % 2 == 0 else 1.0) for k in range(10))], 0.03, 0, 0, 0, 0, MIEL, 0.006, M=T(0, 0.03, 0) @ Rx(-90)), 0, 0.55)); return ms


def barreau():
    """Un barreau, du bord jusqu'en haut ; le jeu en pose vingt-quatre en cercle."""
    P = [((R + 0.35) * np.cos(t) ** 0.62, 0.05 + 10.6 * np.sin(t) ** 0.92, 0.0) for t in np.linspace(0, PI / 2 * 0.93, 22)]
    ms = [Tu(P, 0.105, 0, ACIER, 7), La([(0, 0), (0.34, 0), (0.34, 0.16), (0.20, 0.34), (0, 0.34)], R + 0.35, -0.02, 0, 0, VIOLET, 10)]
    for k in (5, 10, 15): x, y, z = P[k]; ms.append(Sp(0.17, 0.17, 0.17, x, y, z, 0, CYAN if k % 2 else ROSE, 10, 7, glow=1.0))
    return ms


def anneaux():
    """Les cercles qui tiennent les barreaux ; ouverts vers la camera, comme une maison de poupee."""
    ms = []; q0 = np.arcsin(5.0 / (R + 0.35)); Q = np.linspace(PI - q0, 2 * PI + q0, 47)
    for t, r_ in ((0.62, 0.075), (1.10, 0.075)): x = (R + 0.35) * np.cos(t) ** 0.62; ms.append(Tu([(x * np.cos(q), 0.05 + 10.6 * np.sin(t) ** 0.92, x * np.sin(q)) for q in Q], r_, 0, ACIER, 6))
    t = PI / 2 * 0.93; x = (R + 0.35) * np.cos(t) ** 0.62; ms.append(Tu([(x * np.cos(q), 0.05 + 10.6 * np.sin(t) ** 0.92, x * np.sin(q)) for q in np.linspace(0, 2 * PI, 41)], 0.22, 0, VIOLET, 8)); ms.append(Tu([(x * 0.94 * np.cos(q), -0.12 + 10.6 * np.sin(t) ** 0.92, x * 0.94 * np.sin(q)) for q in np.linspace(0, 2 * PI, 41)], 0.07, 0, MIEL, 6, glow=1.0)); return ms


def vaisseau():
    """Une soucoupe toute ronde, un dome de verre, des hublots et trois pieds rentres."""
    ms = [La([(0, -1.05), (1.35, -1.02), (2.6, -0.72), (4.2, -0.16), (4.62, 0.10), (4.55, 0.26), (3.6, 0.62), (2.3, 1.05), (0, 1.12)], 0, 0, 0, 0, H("#C9CEF2"), 48), La([(4.50, 0.02), (4.78, 0.08), (4.78, 0.22), (4.48, 0.30)], 0, 0, 0, 0, H("#7A6AD0"), 48), La([(2.18, 1.02), (2.30, 1.18), (2.10, 1.22), (0, 1.22)], 0, 0, 0, 0, H("#7A6AD0"), 36), La([(0, 0), (1.18, 0), (1.45, -0.10), (1.20, -0.16), (0, -0.16)], 0, -1.02, 0, 0, MIEL, 32, glow=0.9)]
    for k in range(16): a = k * PI / 8; ms.append(Sp(0.22, 0.16, 0.22, np.cos(a) * 3.72, 0.60, np.sin(a) * 3.72, 0, [CYAN, ROSE, MIEL, MENTHE][k % 4], 12, 8, glow=1.0))
    for k in range(12): a = k * PI / 6 + 0.26; ms.append(Sp(0.17, 0.10, 0.17, np.cos(a) * 3.2, -0.56, np.sin(a) * 3.2, 0, [H("#FFF3C4"), CYAN][k % 2], 10, 6, glow=1.0))
    ms.append(Tu([(0, 2.75, 0), (0, 3.55, 0)], 0.045, 0, H("#7A6AD0"), 6)); ms.append(Sp(0.17, 0.17, 0.17, 0, 3.62, 0, 0, ROSE, 12, 8, glow=1.0)); return ms


def bulle():
    m = ellipsoid((2.05, 1.62, 2.05), (0, 1.15, 0), 32, 16, "objet", H("#BFF3FF")); m.v[:, 1] = np.maximum(m.v[:, 1], 1.15); m.recompute_normals(); return [z2(m)]


def machine():
    """La machine a echanger : une grosse tirelire-planete avec son entonnoir a etoiles."""
    ms = [La([(0, 0), (0.95, 0), (0.95, 0.12), (0.72, 0.24), (0.66, 0.62), (0, 0.62)], 0, 0, 0, 0, VIOLET, 28), Sp(0.80, 0.74, 0.80, 0, 1.26, 0, 0, H("#FF9EC0"), 26, 18), Tu([(np.cos(q) * 1.18, 1.20 - np.sin(q) * 0.42, np.sin(q) * 1.10) for q in np.linspace(0, 2 * PI, 41)], 0.075, 0, MIEL, 8)]
    ms += [La([(0.10, 0), (0.14, 0.02), (0.42, 0.40), (0.46, 0.40), (0.46, 0.46), (0.40, 0.46), (0.10, 0.06)], 0, 1.96, 0, 0, CLAIR, 22), B(0.62, 0.34, 0.10, 0, 1.12, 0.72, 0, INK, 0.05), B(0.50, 0.05, 0.03, 0, 1.36, 0.775, 0, CYAN, 0.01, glow=1.0), Cy(0.16, 0.16, 0.05, 0, 0, 0, 0, MIEL, 18, M=T(0, 0.42, 0.68) @ Rx(90)), St(0.10, 0, 0.42, 0.745, 0, WHITE, 0.02), B(0.46, 0.10, 0.26, 0, 0.10, 0.80, 0, INK, 0.04)]
    for s in (-1, 1): ms += [Sp(0.10, 0.12, 0.05, s * 0.24, 1.56, 0.70, 0, WHITE, 12, 8), Sp(0.055, 0.070, 0.03, s * 0.24, 1.55, 0.745, 0, INK, 10, 7)]
    ms.append(Tu([(-0.12, 1.02, 0.785), (0, 0.985, 0.795), (0.12, 1.02, 0.785)], 0.018, 0, WHITE, 5)); return ms


def baguette():
    """Le lance-etoiles : une baguette courte, une etoile dans une bague."""
    ms = [Cy(0.020, 0.024, 0.30, 0, 0, 0, 0, H("#7A5FD0"), 10), Sp(0.030, 0.030, 0.030, 0, 0.0, 0, 0, MIEL, 10, 7), Tu([(np.cos(q) * 0.082, 0.385 + np.sin(q) * 0.082, 0) for q in np.linspace(0, 2 * PI, 25)], 0.013, 0, MIEL, 6), St(0.062, 0, 0.385, 0, 0, H("#FFF3C4"), 0.028, glow=1.0)]
    for y in (0.08, 0.16): ms.append(Cy(0.027, 0.027, 0.016, 0, y, 0, 0, CYAN, 10))
    return ms


# ------------------------------------------------------------------------------------------------ les ombres
OMBRE = H("#3B2F78"); OMBRE2 = H("#6F55C8"); LUEUR = H("#B892FF")


def peau(m, haut=1.0, base=OMBRE, clair=OMBRE2):
    y = m.v[:, 1] / haut; m.c[:, :3] = mixc(base, clair, np.clip(y * 0.9 + 0.12 * np.sin(m.v[:, 0] * 14) * np.sin(m.v[:, 2] * 13), 0, 1) ** 1.3); m.mat = "ombre"; m.uv2 = np.c_[np.zeros(len(m.v)), np.clip((1 - m.c[:, 3]) * 0, 0, 1)]; return m


def oeil(x, y, z, r, c=MIEL, ry=1.25, colere=0.0):
    """Un oeil lumineux et sa pupille ; colere : la paupiere s'incline."""
    s = 1 if x > 0 else -1; ms = [Sp(r, r * ry, r * 0.45, x, y, z, 0, c, 14, 9, glow=1.0), Sp(r * 0.40, r * ry * 0.52, r * 0.25, x * 0.97, y - r * 0.05, z + r * 0.36, 0, INK, 10, 6), Sp(r * 0.16, r * 0.18, r * 0.1, x * 0.97 + r * 0.16, y + r * 0.34, z + r * 0.56, 0, WHITE, 7, 5, glow=1.0)]
    if colere: ms.append(B(r * 2.3, r * 0.75, r * 0.7, 0, 0, 0, 0, OMBRE, r * 0.2, M=T(x, y + r * ry * 0.92, z + r * 0.12) @ Rz(s * colere)))
    return ms


def goutte():
    """Petite ombre ronde, deux cornes, une goutte sur la tete."""
    fn = lambda p: smin(smin(sd_ellipsoid(p, (0, 0.36, 0), (0.34, 0.33, 0.31)), sd_tube(p, [(0, 0.55, 0), (0.02, 0.78, -0.02), (0.10, 0.92, -0.06)], [0.17, 0.08, 0.018], 8), 0.10), np.minimum.reduce([sd_ellipsoid(p, (s * 0.17, 0.06, 0.05), (0.12, 0.07, 0.15)) for s in (-1, 1)] + [sd_tube(p, [(s * 0.29, 0.36, 0.04), (s * 0.43, 0.30, 0.12)], [0.075, 0.055], 4) for s in (-1, 1)]), 0.06)
    m = peau(sdf_mesh(fn, (-0.52, 0, -0.36), (0.52, 0.98, 0.36), 0.022, 1000, "ombre", OMBRE, ao=0.08), 0.95); return [m] + oeil(0.125, 0.42, 0.275, 0.072) + oeil(-0.125, 0.42, 0.275, 0.072) + [Tu([(-0.07, 0.275, 0.300), (0, 0.255, 0.310), (0.07, 0.275, 0.300)], 0.014, 0, MIEL, 5, glow=1.0)]


def chauve():
    """Corps de l'ombre volante ; les ailes battent a part."""
    fn = lambda p: smin(sd_ellipsoid(p, (0, 0, 0), (0.25, 0.24, 0.23)), np.minimum.reduce([sd_tube(p, [(s * 0.12, 0.17, 0), (s * 0.19, 0.33, -0.02), (s * 0.23, 0.46, -0.03)], [0.085, 0.055, 0.010], 6) for s in (-1, 1)] + [sd_tube(p, [(s * 0.08, -0.20, 0.04), (s * 0.09, -0.32, 0.08)], [0.045, 0.030], 3) for s in (-1, 1)]), 0.05)
    m = sdf_mesh(fn, (-0.32, -0.38, -0.27), (0.32, 0.50, 0.27), 0.018, 800, "ombre", OMBRE, ao=0.06); m.v[:, 1] += 0.4; peau(m, 0.9, OMBRE, H("#8A5FD8")); m.v[:, 1] -= 0.4
    return [m] + oeil(0.095, 0.045, 0.195, 0.062, CYAN) + oeil(-0.095, 0.045, 0.195, 0.062, CYAN) + [plat(0.035, 0.050, T(s * 0.045, -0.085, 0.225) @ Rx(-12), WHITE) for s in (-1, 1)]


def aile():
    """Aile droite, attache a l'origine, vers +x."""
    P = [(0, 0.05), (0.18, 0.24), (0.42, 0.30), (0.66, 0.20), (0.58, 0.05), (0.62, -0.10), (0.44, -0.04), (0.36, -0.20), (0.22, -0.07), (0.08, -0.12)]; m = Ex(P, 0.022, 0, 0, 0, 0, H("#7A55D0"), 0.004); m.c[:, :3] = mixc(OMBRE, H("#9A6FE8"), np.clip(m.v[:, 0] / 0.66, 0, 1)); m.mat = "ombre"
    return [m] + [Tu([(0, 0.03, 0), (0.24, 0.16, 0.006), (x, y, 0.006)], 0.016, 0, OMBRE, 5) for x, y in ((0.62, 0.19), (0.58, -0.07), (0.35, -0.16))]


def dodue():
    """Le gros dodu : un ventre, deux petits pieds, une dent qui depasse."""
    fn = lambda p: smin(smin(sd_ellipsoid(p, (0, 0.66, 0), (0.68, 0.64, 0.60)), sd_ellipsoid(p, (0, 1.20, 0.02), (0.44, 0.38, 0.40)), 0.22), np.minimum.reduce([sd_ellipsoid(p, (s * 0.30, 0.09, 0.12), (0.22, 0.11, 0.27)) for s in (-1, 1)] + [sd_tube(p, [(s * 0.58, 0.86, 0.05), (s * 0.84, 0.66, 0.18), (s * 0.82, 0.46, 0.34)], [0.17, 0.14, 0.13], 6) for s in (-1, 1)] + [sd_tube(p, [(s * 0.26, 1.44, 0), (s * 0.36, 1.66, -0.02), (s * 0.31, 1.82, -0.02)], [0.12, 0.075, 0.016], 6) for s in (-1, 1)]), 0.10)
    m = peau(sdf_mesh(fn, (-1.0, 0, -0.66), (1.0, 1.88, 0.68), 0.038, 1500, "ombre", OMBRE, ao=0.16), 1.8, H("#33286A"), H("#6A4FC0")); v = Sp(0.40, 0.40, 0.10, 0, 0.62, 0.535, 0, H("#8E78E0"), 18, 10)
    return [m, v] + oeil(0.165, 1.27, 0.355, 0.092, H("#FF9A6E"), 1.1, 16) + oeil(-0.165, 1.27, 0.355, 0.092, H("#FF9A6E"), 1.1, 16) + [Tu([(-0.18, 1.03, 0.375), (0, 0.995, 0.410), (0.18, 1.03, 0.375)], 0.020, 0, INK, 6)] + [z2(lathe([(0.036, 0), (0.022, 0.05), (0.001, 0.10)], 8, "objet", WHITE).transform(T(s * 0.10, 1.01, 0.400))) for s in (-1, 1)]


def piquante():
    """L'oursin de nuit : une boule de pointes qui roule."""
    m = ellipsoid((0.30, 0.30, 0.30), (0, 0, 0), 16, 11, "ombre", OMBRE); m.uv2 = np.zeros((len(m.v), 2)); ms = [m]; g = PI * (3 - 5 ** 0.5)
    for k in range(26):
        y = 1 - 2 * (k + 0.5) / 26; r = np.sqrt(1 - y * y); d = np.array([np.cos(g * k) * r, y, np.sin(g * k) * r])
        if d[2] > 0.72 and abs(d[1]) < 0.55: continue
        c = lathe([(0.085, 0), (0.045, 0.13), (0.001, 0.27)], 6, "objet", (1, 1, 1)); c.c[:, :3] = mixc(OMBRE2, H("#FF8FC8"), np.clip(c.v[:, 1] / 0.27, 0, 1) ** 1.5); ms.append(z2(c.transform(T(*(d * 0.25)) @ frame_from(d)), 0, 0.0))
    return ms + oeil(0.105, 0.05, 0.265, 0.068, H("#FF8FC8"), 1.0, 18) + oeil(-0.105, 0.05, 0.265, 0.068, H("#FF8FC8"), 1.0, 18)


def roi():
    """Le Roi des Ombres : une cape, une couronne et de gros sourcils."""
    fn = lambda p: smin(smin(sd_ellipsoid(p, (0, 1.02, 0), (0.92, 0.95, 0.80)), sd_ellipsoid(p, (0, 2.02, 0.04), (0.66, 0.56, 0.58)), 0.32), np.minimum.reduce([sd_tube(p, [(s * 0.80, 1.45, 0.05), (s * 1.24, 1.20, 0.25), (s * 1.30, 0.86, 0.52)], [0.24, 0.20, 0.22], 7) for s in (-1, 1)] + [sd_ellipsoid(p, (s * 0.42, 0.13, 0.20), (0.32, 0.16, 0.40)) for s in (-1, 1)]), 0.14)
    m = peau(sdf_mesh(fn, (-1.55, 0, -0.9), (1.55, 2.65, 0.95), 0.055, 2200, "ombre", OMBRE, ao=0.24), 2.6, H("#2A1F5C"), H("#6B45B8")); ms = [m]
    # la cape : une nappe dans le dos
    V = [];
    for i in range(13):
        a = np.radians(-112 + 224 * i / 12)
        for j in range(7): t = j / 6; r_ = 0.72 + 0.62 * t ** 1.3 + 0.05 * np.sin(i * 2.1) * t; V.append((np.sin(a) * r_ * 1.05, 1.98 - 1.90 * t, -np.cos(a) * r_ * 0.98))
    k = Mesh(np.array(V), grid_faces(13, 7)); k.recompute_normals()
    if np.mean(np.sum(k.n * (k.v - [0, 1, 0]), 1)) < 0: k.f = k.f[:, ::-1]; k.n = -k.n
    k.c[:, :3] = mixc(H("#C2407A"), H("#7A1F5C"), np.clip(1 - k.v[:, 1] / 2, 0, 1)); q = k.copy(); q.f = q.f[:, ::-1]; q.n = -q.n; q.v = q.v * [0.985, 1, 0.985]; q.c[:, :3] = H("#F2A03C") * 0.9; k.mat = q.mat = "objet"; ms += [z2(k), z2(q)]
    ms.append(Tu([(np.sin(np.radians(a)) * 0.76, 1.98, -np.cos(np.radians(a)) * 0.71) for a in np.linspace(-118, 118, 25)], 0.10, 0, CREAM, 8))
    c = [La([(0.44, 0), (0.50, 0.0), (0.52, 0.16), (0.46, 0.16)], 0, 2.46, 0.02, 0, GOLD, 28)]
    for n in range(8): a = n * PI / 4; c += [z2(lathe([(0.105, 0), (0.05, 0.16), (0.001, 0.30)], 8, "objet", GOLD).transform(T(np.sin(a) * 0.48, 2.60, np.cos(a) * 0.48 + 0.02))), Sp(0.045, 0.045, 0.045, np.sin(a) * 0.48, 2.92, np.cos(a) * 0.48 + 0.02, 0, [ROSE, CYAN][n % 2], 9, 6, glow=1.0)]
    ms += c + oeil(0.25, 2.10, 0.545, 0.135, H("#FFD45E"), 1.05, 20) + oeil(-0.25, 2.10, 0.545, 0.135, H("#FFD45E"), 1.05, 20)
    ms += [Tu([(-0.30, 1.74, 0.60), (-0.10, 1.66, 0.665), (0.10, 1.66, 0.665), (0.30, 1.74, 0.60)], 0.030, 0, INK, 6)] + [z2(lathe([(0.055, 0), (0.035, 0.07), (0.001, 0.15)], 8, "objet", WHITE).transform(T(s * 0.17, 1.69, 0.645))) for s in (-1, 1)]; return ms


def boule_ombre(): m = z2(ellipsoid((0.17, 0.17, 0.17), (0, 0, 0), 14, 10, "ombre", H("#5A3FB0")), 0, 0.35); m.mat = "ombre"; return [m]


def colonne():
    """Le puits de lumiere, sur l'ile : UV.x autour, UV.y de bas en haut."""
    n, h = 28, 26.0; V, U = [], []
    for i in range(n + 1):
        a = i / n * 2 * PI
        for j in range(9): t = j / 8; r = 1.35 + 0.55 * t; V.append((np.sin(a) * r, h * t, np.cos(a) * r)); U.append((i / n, t))
    m = Mesh(np.array(V), grid_faces(n + 1, 9), uv=np.array(U)); m.recompute_normals(); m.mat = "lumiere"; return m


def faire_cage():
    semer(77); ms = {}
    for nom, f in (("sol", sol_cage), ("barreau", barreau), ("anneaux", anneaux), ("vaisseau", vaisseau), ("bulle", bulle), ("machine", machine), ("baguette", baguette)): ms[nom] = finish(f()) if nom not in ("bulle", "sol") else merge(f(), "objet")
    for nom, f in (("goutte", goutte), ("chauve", chauve), ("aile", aile), ("dodue", dodue), ("piquante", piquante), ("roi", roi), ("boule_ombre", boule_ombre)):
        l = f(); a = [m for m in l if m.mat == "ombre"]; b = [m for m in l if m.mat != "ombre"]; g = [merge(a, "ombre")]
        if b: g.append(merge(b, "objet"))
        ms[nom] = g
    ms["colonne"] = colonne(); print("cage", save_static(os.path.join(OUT, "cage.glb"), ms))
