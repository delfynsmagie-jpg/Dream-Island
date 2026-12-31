"""Lunettes, oreilles, casques de course et parure Comete : tout ce qui se porte sur la tete ou dans le dos, ajoute en 0.24.

Memes reperes que chapeaux.py (la tete est centree en y = 0.845 ; « dos_* » se place sur le buste).
Sortie : assets/models/avatar_bijoux.glb
Usage : python3 tools/art/bijoux.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import *  # noqa: E402,F403
from chapeaux import lathe, ring_at, star_on  # noqa: E402
import avatar as A  # noqa: E402

OUT = A.OUT
PI = np.pi
CX, CY = 0.088, 0.826                                   # le centre d'un verre
sin, cos = np.sin, np.cos


# --------------------------------------------------------------------------- petits outils
def lisse(P, n=5):
    """Courbe fermee qui passe par tous les points."""
    P = np.array(P, float); m = len(P); out = []
    for i in range(m):
        p0, p1, p2, p3 = P[i - 1], P[i], P[(i + 1) % m], P[(i + 2) % m]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    return np.array(out)


def zf(x, avance=0.0):
    """La ligne du visage, vue de dessus."""
    return 0.226 + avance - 0.9 * (np.abs(x) - 0.05).clip(0) ** 1.6


def pose_verre(P, s, cx=CX, cy=CY, avance=0.0):
    """Contour dessine pour l'oeil gauche du personnage (x > 0 : vers la tempe), mis a sa place."""
    x = (P[:, 0] + cx) * s; return np.stack([x, P[:, 1] + cy, zf(x, avance)], 1)


def monture(P, s, r=0.0058, col=MAIN, **k):
    Q = pose_verre(P, s, **k); return sweep(np.vstack([Q, Q[:1]]), r, 6, "cloth", col, caps=False)


def verre(P, s, col, recule=0.0012, bombe=0.006, **k):
    """Un verre plein, un peu bombe, des deux cotes."""
    Q = pose_verre(P, s, **k); c = Q.mean(0); n = len(Q); M = c + (Q - c) * 0.55
    M[:, 2] += bombe * 0.75; V = np.vstack([Q, M, [c + [0, 0, bombe]]]) - [0, 0, recule]; F = []
    for i in range(n): j = (i + 1) % n; F += [[i, j, n + j], [i, n + j, n + i], [n + i, n + j, 2 * n]]
    F = np.array(F); m = Mesh(V, F, mat="cloth"); m.recompute_normals()
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.translate(0, 0, -0.0015)
    for q in (m, d): q.color(col)
    return [m, d]


def reflet(s, dx=0.0, dy=0.0, k=1.0, col=LIGHT, avance=0.0, cx=CX, cy=CY):
    """Deux traits de lumiere poses sur le verre."""
    ms = []
    for x0, w, h in ((-0.018, 0.0085, 0.030), (0.000, 0.0040, 0.024)):
        P = np.array([(x0 - w - h * 0.35, -h * 0.5), (x0 + w - h * 0.35, -h * 0.5), (x0 + w + h * 0.35, h * 0.5), (x0 - w + h * 0.35, h * 0.5)]) * k + [dx, dy]
        x = P[:, 0] + cx * s; V = np.stack([x, P[:, 1] + cy + 0.008, zf(x, avance) + 0.0068], 1); m = Mesh(V, np.array([[0, 1, 2], [0, 2, 3]]), mat="cloth"); m.recompute_normals()
        if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(col); ms.append(m)
    return ms


def branches(r=0.0052, col=MAIN, x=0.142, y=0.834, z=None, bout=0.836):
    z = zf(x) if z is None else z
    return [sweep(bezier([(x * s, y, z), (0.216 * s, y + 0.004, 0.120), (0.238 * s, bout, 0.0)], 8), r, 5, "cloth", col) for s in (1, -1)]


def pont(r=0.0050, col=MAIN, x=0.036, y=0.834, haut=0.008):
    return [sweep(bezier([(-x, y, zf(x)), (0, y + haut, 0.234), (x, y, zf(x))], 7), r, 5, "cloth", col)]


def anneau(c, R, r, axe="x", col=MAIN, n=19, a0=0.0, a1=2 * PI, ry=0.0):
    """Un petit cercle, dans le plan perpendiculaire a l'axe donne, tourne de ry degres autour de la verticale."""
    a = np.linspace(a0, a1, n); P = {"x": np.stack([0 * a, cos(a), sin(a)], 1), "y": np.stack([sin(a), 0 * a, cos(a)], 1), "z": np.stack([sin(a), cos(a), 0 * a], 1)}[axe] * R
    q = np.radians(ry); M = np.array([[cos(q), 0, sin(q)], [0, 1, 0], [-sin(q), 0, cos(q)]]); return sweep(P @ M.T + np.asarray(c), r, 6, "cloth", col, caps=abs(a1 - a0 - 2 * PI) > 1e-3)


def plaque(P, ep, col, M, bev=0.0018):
    m = extrude(P, ep, "cloth", col, bev); m.transform(M); return m


def coeur(k, n=22): return [(k * 16 * sin(t) ** 3, k * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) for t in np.linspace(0, 2 * PI, n, endpoint=False)][::-1]


def lune(R, ep, col, M, w=0.40, bout=2.25, n=19):
    """Un croissant de lune : un arc dont l'epaisseur s'annule aux deux pointes. Le dos est du cote de x > 0."""
    t = np.linspace(-bout, bout, n); e = R * w * 0.5 * cos(t / bout * PI / 2).clip(0) ** 0.75 + 0.0004; q = R - e; m = sweep(np.stack([cos(t) * q, sin(t) * q, 0 * t], 1), e, 9, "cloth", col); m.v[:, 2] *= ep / (R * w); m.recompute_normals(); m.transform(M); return m


def lobe(s, dy=0.0, dz=0.0): return np.array([0.2375 * s, 0.783 + dy, 0.002 + dz])                 # la ou pend une boucle


# --------------------------------------------------------------------------- lunettes d'homme
def aviateur():
    P = lisse([(-0.046, 0.036), (0.000, 0.043), (0.050, 0.037), (0.063, 0.010), (0.050, -0.034), (0.016, -0.057), (-0.024, -0.052), (-0.047, -0.020)]); ms = []
    for s in (1, -1): ms += [monture(P, s, 0.0042)] + verre(P * 0.97, s, TRIM) + reflet(s)
    return ms + branches(0.0042, x=0.148, y=0.838) + pont(0.0040, y=0.866, haut=0.004) + pont(0.0040, y=0.842, haut=0.007)


def carrees():
    P = lisse([(-0.048, 0.040), (0.052, 0.042), (0.058, 0.034), (0.052, -0.036), (0.040, -0.044), (-0.036, -0.042), (-0.046, -0.034), (-0.052, 0.032)], 4); ms = []
    for s in (1, -1): ms += [monture(P, s, 0.0088), rbox(0.010, 0.012, 0.006, 0.002, 1, "cloth", TRIM, ((CX + 0.056) * s, CY + 0.026, zf(CX + 0.056) + 0.007))]
    return ms + branches(0.0076, x=0.146, y=0.850) + pont(0.0078, y=0.846, haut=0.004)


def soleil():
    """Monture epaisse et verres noirs."""
    P = lisse([(-0.050, 0.038), (0.054, 0.046), (0.062, 0.036), (0.046, -0.034), (0.030, -0.042), (-0.026, -0.040), (-0.042, -0.030)], 4); ms = []
    for s in (1, -1): ms += [monture(P, s, 0.0096)] + verre(P * 0.98, s, TRIM) + reflet(s)
    return ms + branches(0.0084, x=0.150, y=0.856) + pont(0.0084, y=0.850, haut=0.003)


def bande_visage(hauts, bas, avance=0.010, n=27, t1=0.80, col=MAIN):
    """Un ecran d'un seul tenant devant les yeux. hauts, bas : fonctions de u (0 au nez, 1 a la tempe)."""
    t = np.linspace(-t1, t1, n); V = []
    for k in np.linspace(0, 1, 6):
        o = avance + 0.010 * sin(k * PI)
        for a in t: u = abs(a) / t1; y = bas(u) + (hauts(u) - bas(u)) * k; V.append((sin(a) * (0.232 + o), y, cos(a) * (0.226 + o) - 0.004))
    m = Mesh(np.array(V), grid_faces(6, n), mat="cloth"); m.recompute_normals()
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.translate(0, 0, -0.002)
    for q in (m, d): q.color(col)
    return [m, d], [np.array([(sin(a) * (0.234 + avance), f(abs(a) / t1), cos(a) * (0.228 + avance) - 0.004) for a in t]) for f in (hauts, bas)]


def sport():
    """Un ecran file, echancre au nez, et des branches de coureur."""
    haut = lambda u: 0.868 - 0.012 * u ** 2; bas = lambda u: 0.812 - 0.026 * sin(np.clip(u * 1.5, 0, 1) * PI) + 0.018 * u ** 3; ms, (h, b) = bande_visage(haut, bas, col=TRIM); ms += [sweep(h, 0.0072, 6, "cloth", MAIN), sweep(b, 0.0040, 5, "cloth", MAIN)]
    for s in (1, -1): ms.append(sweep(bezier([(0.172 * s, 0.850, 0.166), (0.228 * s, 0.850, 0.080), (0.242 * s, 0.836, -0.010)], 8), np.array([0.0115, 0.0080, 0.0050]), 6, "cloth", MAIN)); ms += reflet(s, 0.012 * s, 0.002, 0.9, avance=0.014)
    return ms


def monocle():
    a = np.linspace(0, 2 * PI, 28, endpoint=False); P = np.stack([cos(a), sin(a)], 1) * 0.058; b = np.array([0.150, 0.800, zf(0.150)]); ms = [monture(P, 1, 0.0070), monture(P * 1.16, 1, 0.0034, TRIM)]
    C = bezier([b, (0.186, 0.712, 0.160), (0.230, 0.712, 0.060), (0.238, 0.790, 0.000)], 13)
    for i, q in enumerate(C): ms.append(ellipsoid((0.0052,) * 3 if i % 2 else (0.0036,) * 3, q, 7, 5, "cloth", MAIN if i % 2 else TRIM))
    return ms + [ellipsoid((0.0085,) * 3, b, 8, 6, "cloth", MAIN)] + [q for q in reflet(1, 0.0, 0.0, 0.9)]


def vieux_pilote():
    """Deux gros verres ronds cercles de cuir, et une sangle."""
    a = np.linspace(0, 2 * PI, 24, endpoint=False); P = np.stack([cos(a) * 0.064, sin(a) * 0.058], 1); ms = []
    for s in (1, -1):
        ms += [monture(P * 1.10, s, 0.0150, MAIN, avance=0.002), monture(P * 0.98, s, 0.0072, TRIM, avance=0.014)] + verre(P * 0.96, s, LIGHT, avance=0.014) + reflet(s, avance=0.020, col=MAIN, k=0.0001)
        ms.append(sweep(bezier([(0.156 * s, 0.832, 0.190), (0.226 * s, 0.838, 0.100), (0.250 * s, 0.842, 0.000), (0.226 * s, 0.846, -0.110), (0.120 * s, 0.850, -0.206), (0, 0.852, -0.226)], 18), 1.0, 4, "cloth", MAIN, section=[(-0.0045, -0.016), (0.0045, -0.016), (0.0045, 0.016), (-0.0045, 0.016)]))
        ms.append(rbox(0.012, 0.040, 0.026, 0.004, 1, "cloth", TRIM, (0.246 * s, 0.840, 0.036)))
    return ms + pont(0.0085, TRIM, 0.030, 0.826, 0.004)


# --------------------------------------------------------------------------- lunettes de femme
def papillon():
    """Yeux de chat : la pointe remonte vers la tempe, trois brillants au bout."""
    P = lisse([(-0.046, 0.026), (-0.006, 0.036), (0.046, 0.054), (0.076, 0.070), (0.064, 0.026), (0.040, -0.024), (0.006, -0.040), (-0.032, -0.032), (-0.050, -0.004)]); ms = []
    for s in (1, -1):
        ms.append(monture(P, s, 0.0072))
        for x, y, r in ((0.062, 0.052, 0.0085), (0.050, 0.043, 0.0065), (0.040, 0.037, 0.0050)): X = CX + x; ms.append(ellipsoid((r, r, r * 0.8), (X * s, CY + y, zf(X) + 0.0066), 8, 6, "cloth", LIGHT))
    return ms + branches(0.0058, x=0.156, y=0.880, bout=0.842) + pont(0.0060, y=0.846, haut=0.006)


def grande_star():
    """De tres grands verres sombres, comme a la sortie d'un theatre."""
    P = lisse([(-0.056, 0.040), (0.000, 0.054), (0.058, 0.046), (0.074, 0.010), (0.060, -0.040), (0.010, -0.060), (-0.040, -0.052), (-0.062, -0.010)]); ms = []
    for s in (1, -1): ms += [monture(P, s, 0.0084, cx=0.093)] + verre(P * 0.98, s, TRIM, cx=0.093) + reflet(s, 0.004 * s, 0.004, 1.25, cx=0.093) + [star_on((0.093 + 0.066) * s, CY + 0.030, zf(0.159) + 0.008, 0.0125, 35 * s)]
    return ms + branches(0.0070, x=0.162, y=0.852) + pont(0.0066, y=0.842, x=0.030, haut=0.004)


def fleurs():
    """Six petales autour de chaque verre."""
    a = np.linspace(0, 2 * PI, 20, endpoint=False); P = np.stack([cos(a), sin(a)], 1) * 0.036; ms = []
    for s in (1, -1):
        for k in range(6):
            q = 2 * PI * k / 6 + PI / 6; x = (CX + 0.006 + cos(q) * 0.050) * s; e = ellipsoid((0.0290, 0.0225, 0.0072), (0, 0, 0), 11, 7, "cloth", MAIN); e.transform(T(x, CY + sin(q) * 0.050, zf(x) - 0.001) @ Rz(np.degrees(q) * s if s > 0 else 180 - np.degrees(q))); ms.append(e)
        ms += [monture(P, s, 0.0066, LIGHT, avance=0.006, cx=CX + 0.006)] + verre(P, s, TRIM, avance=0.007, cx=CX + 0.006) + reflet(s, k=0.72, avance=0.008, cx=CX + 0.006)
    return ms + branches(0.0050, x=0.166, y=0.834, z=0.190) + pont(0.0052, x=0.022, y=0.830, haut=0.004)


def perles():
    """Montures fines, et un rang de perles qui descend vers l'oreille."""
    P = lisse([(-0.046, 0.020), (0.000, 0.040), (0.046, 0.022), (0.052, -0.010), (0.026, -0.040), (-0.026, -0.040), (-0.052, -0.010)]); ms = []
    for s in (1, -1):
        ms.append(monture(P, s, 0.0046)); C = bezier([(0.150 * s, 0.826, 0.206), (0.186 * s, 0.722, 0.170), (0.232 * s, 0.714, 0.070), (0.238 * s, 0.808, -0.002)], 12)
        for i, q in enumerate(C): r = 0.0088 if i % 3 == 1 else 0.0062; ms.append(ellipsoid((r,) * 3, q, 7, 5, "cloth", LIGHT if i % 3 == 1 else TRIM))
    return ms + branches(0.0044, x=0.140, y=0.838) + pont(0.0042, y=0.840, haut=0.008)


def lunes():
    """Un croissant de lune tient chaque verre par en dessous."""
    a = np.linspace(0, 2 * PI, 24, endpoint=False); P = np.stack([cos(a), sin(a)], 1) * 0.047; ms = []
    for s in (1, -1):
        ms.append(monture(P, s, 0.0038, TRIM)); q = np.linspace(-0.62 * PI, 0.62 * PI, 21); C = np.stack([sin(q) * 0.054, -cos(q) * 0.054 - 0.002], 1); w = 0.0042 + 0.0125 * cos(q * 0.80).clip(0) ** 1.4; X = CX * s + C[:, 0]
        ms.append(sweep(np.stack([X, CY + C[:, 1], zf(X) + 0.004], 1), w, 7, "cloth", MAIN)); ms.append(star_on((CX + 0.054) * s, CY + 0.046, zf(0.142) + 0.004, 0.0165, 25 * s))
    return ms + branches(0.0046, x=0.140, y=0.846) + pont(0.0044, y=0.836, haut=0.008, x=0.040)


# --------------------------------------------------------------------------- lunettes pour tous
def cinema():
    """Les lunettes de carton du cinema : un verre rouge, un verre bleu."""
    P = np.array([(-0.044, 0.032), (0.050, 0.032), (0.050, -0.034), (-0.030, -0.034), (-0.044, -0.018)]); Q = lisse(P, 4) * 0.0 + 0.0 if False else P; ms = []
    haut = lambda u: 0.878 + 0.004 * u; bas = lambda u: 0.806 - 0.032 * np.clip(u * 5.0, 0, 1) + 0.006 * u; ec, (h, b) = bande_visage(haut, bas, 0.004, 31, 0.72); ms += ec + [sweep(h, 0.0040, 5, "cloth", MAIN), sweep(b, 0.0040, 5, "cloth", MAIN)]
    for s, c in ((1, TRIM), (-1, LIGHT)):
        V = []
        for y in (-0.028, 0.0, 0.028):
            for x in np.linspace(-0.042, 0.044, 7): A_ = np.arcsin(np.clip((CX + x) / 0.250, -1, 1)); V.append((sin(A_) * 0.252 * s, CY + y, cos(A_) * 0.246 - 0.0005))
        m = Mesh(np.array(V), grid_faces(3, 7), mat="cloth"); m.recompute_normals()
        if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(c); ms.append(m)
        ms.append(sweep(bezier([(0.158 * s, 0.852, 0.176), (0.226 * s, 0.850, 0.090), (0.242 * s, 0.838, -0.006)], 8), 1.0, 4, "cloth", MAIN, section=[(-0.0028, -0.013), (0.0028, -0.013), (0.0028, 0.013), (-0.0028, 0.013)]))
    return ms


def lecture():
    """Des demi-lunes posees au bout du nez : on regarde les gens par-dessus."""
    P = lisse([(-0.046, 0.010), (0.000, 0.012), (0.046, 0.010), (0.044, -0.012), (0.022, -0.030), (-0.022, -0.030), (-0.044, -0.012)]); ms = []
    for s in (1, -1): ms.append(monture(P, s, 0.0046, cy=0.794, avance=0.010, cx=0.076)); ms.append(sweep(bezier([(0.122 * s, 0.804, 0.222), (0.206 * s, 0.822, 0.120), (0.238 * s, 0.836, 0.000)], 8), 0.0042, 5, "cloth", MAIN))
    return ms + [sweep(bezier([(-0.030, 0.804, 0.238), (0, 0.812, 0.243), (0.030, 0.804, 0.238)], 7), 0.0042, 5, "cloth", MAIN)]


# --------------------------------------------------------------------------- oreilles d'homme
def anneau_oreille(): return [anneau(lobe(1, -0.012), 0.0190, 0.0046, "x", ry=-28), ellipsoid((0.0060,) * 3, lobe(1, 0.006), 8, 6, "cloth", TRIM)]


def clous():
    ms = []
    for s in (1, -1): m = rbox(0.010, 0.019, 0.019, 0.004, 1, "cloth", MAIN); m.transform(T(*lobe(s, 0.002, 0.003)) @ Rx(45)); q = rbox(0.013, 0.010, 0.010, 0.003, 1, "cloth", LIGHT); q.transform(T(*lobe(s, 0.002, 0.003)) @ Rx(45)); ms += [m, q]
    return ms


def croc():
    """Une dent de loup d'un cote, un petit anneau de l'autre."""
    L = lobe(1); ms = [anneau(L + [0, -0.004, 0], 0.0095, 0.0032, "x", TRIM, ry=-20), anneau(lobe(-1, -0.006), 0.0125, 0.0036, "x", TRIM, ry=28), ellipsoid((0.0085, 0.0065, 0.0085), L + [0, -0.018, 0], 8, 6, "cloth", TRIM)]
    return ms + [sweep(bezier([L + [0, -0.018, 0], L + [0.003, -0.040, 0.003], L + [0.001, -0.062, 0.014]], 7), np.array([0.0092, 0.0078, 0.0012]), 8, "cloth", MAIN)]


def eclairs():
    P = [(0.004, 0.030), (-0.013, -0.004), (-0.002, -0.004), (-0.007, -0.030), (0.013, 0.006), (0.002, 0.006), (0.012, 0.030)]; ms = []
    for s in (1, -1): L = lobe(s); ms += [ellipsoid((0.0058,) * 3, L, 8, 6, "cloth", TRIM), sweep(np.array([L, L + [0.001 * s, -0.012, 0.001]]), 0.0022, 5, "cloth", TRIM), plaque([(x * 1.05, y * 1.05) for x, y in P], 0.0072, MAIN, T(*(L + [0.002 * s, -0.040, 0.002])) @ Ry(62 * s))]
    return ms


def crayon():
    """Le crayon des bricoleurs, coince au-dessus de l'oreille."""
    a = np.array([0.252, 0.852, -0.092]); b = np.array([0.238, 0.880, 0.118]); u = (b - a) / np.linalg.norm(b - a); ms = [sweep(np.array([a, b]), 0.0098, 6, "cloth", MAIN), sweep(np.array([b, b + u * 0.024]), np.array([0.0096, 0.0030]), 6, "cloth", LIGHT), sweep(np.array([b + u * 0.022, b + u * 0.032]), np.array([0.0034, 0.0008]), 6, "cloth", DARK)]
    return ms + [sweep(np.array([a - u * 0.010, a]), 0.0108, 6, "cloth", LIGHT), sweep(np.array([a - u * 0.028, a - u * 0.010]), np.array([0.0088, 0.0104]), 8, "cloth", TRIM)]


def chaine_oreille():
    """Deux anneaux relies par une chainette."""
    L = lobe(1, -0.004); H = np.array([0.243, 0.852, -0.012]); ms = [anneau(L, 0.0120, 0.0038, "x", ry=-24), anneau(H, 0.0100, 0.0036, "x", ry=-24)]
    for i, q in enumerate(bezier([H + [0.004, -0.008, 0], H + [0.022, -0.052, 0.012], L + [0.016, -0.004, 0.010], L + [0.003, -0.012, 0.004]], 12)): ms.append(ellipsoid((0.0038,) * 3, q, 6, 5, "cloth", TRIM if i % 2 else MAIN))
    return ms + [anneau(lobe(-1, -0.004), 0.0120, 0.0038, "x", ry=24)]


def ancres():
    ms = []
    for s in (1, -1):
        L = lobe(s); c = L + [0.002 * s, -0.034, 0.002]; M = T(*c) @ Ry(60 * s); q = np.linspace(-1.25, 1.25, 11); arc = sweep(np.stack([sin(q) * 0.017, -cos(q) * 0.017 + 0.001, 0 * q], 1), np.array([0.0016, 0.0044, 0.0016]), 6, "cloth", MAIN); tige = sweep(np.array([(0, 0.020, 0), (0, -0.016, 0)]), 0.0036, 6, "cloth", MAIN); bar = sweep(np.array([(-0.011, 0.011, 0), (0.011, 0.011, 0)]), 0.0032, 6, "cloth", TRIM)
        for m in (arc, tige, bar): m.transform(M); ms.append(m)
        ms += [anneau(L + [0.001 * s, -0.008, 0.001], 0.0072, 0.0026, "x", TRIM, 13, ry=-24 * s), ellipsoid((0.0052,) * 3, L, 7, 5, "cloth", TRIM)]
    return ms


# --------------------------------------------------------------------------- oreilles de femme
def b_perles():
    ms = []
    for s in (1, -1): L = lobe(s); ms += [ellipsoid((0.0068,) * 3, L, 8, 6, "cloth", TRIM), sweep(np.array([L, L + [0, -0.022, 0.001]]), 0.0022, 5, "cloth", TRIM), ellipsoid((0.0072, 0.0050, 0.0072), L + [0.001 * s, -0.022, 0.001], 8, 5, "cloth", TRIM), ellipsoid((0.0165, 0.0180, 0.0165), L + [0.002 * s, -0.041, 0.002], 14, 10, "cloth", MAIN), ellipsoid((0.0048, 0.0060, 0.0030), L + [0.006 * s, -0.035, 0.0165], 7, 5, "cloth", LIGHT)]
    return ms


def creoles():
    ms = []
    for s in (1, -1): c = lobe(s, -0.040); ms += [anneau(c, 0.0380, 0.0054, "x", MAIN, 27, ry=-38 * s), ellipsoid((0.0060,) * 3, lobe(s), 7, 5, "cloth", TRIM)] + [ellipsoid((0.0062,) * 3, c + np.array([sin(np.radians(-38 * s)) * sin(q) * 0.038, -cos(q) * 0.038, cos(np.radians(-38 * s)) * sin(q) * 0.038]), 7, 5, "cloth", LIGHT) for q in (-0.7, 0.0, 0.7)]
    return ms


def b_lunes():
    ms = []
    for s in (1, -1):
        L = lobe(s); m = lune(0.0225, 0.0100, MAIN, T(*(L + [0.002 * s, -0.036, 0.002])) @ Ry(58 * s) @ Rz(20), 0.46); ms += [ellipsoid((0.0060,) * 3, L, 7, 5, "cloth", TRIM), sweep(np.array([L, L + [0.001 * s, -0.018, 0.001]]), 0.0022, 5, "cloth", TRIM), m, sweep(np.array([L + [0.002 * s, -0.050, 0.004], L + [0.002 * s, -0.066, 0.004]]), 0.0018, 4, "cloth", TRIM)]
        st = A.star_mesh(0.0125, 0.0062, 0.0080, color=LIGHT); st.transform(T(*(L + [0.002 * s, -0.075, 0.004])) @ Ry(58 * s)); ms.append(st)
    return ms


def fleur_(M, R, col, coeur_=LIGHT, n=5, ep=0.30):
    ms = []
    for k in range(n):
        e = ellipsoid((R * 0.52, R * 0.40, R * ep * 0.55), (R * 0.56, 0, 0), 10, 6, "cloth", col); e.transform(M @ Rz(360.0 * k / n + 90) @ Ry(-16)); ms.append(e)
    c = ellipsoid((R * 0.27, R * 0.27, R * 0.22), (0, 0, R * 0.10), 9, 6, "cloth", coeur_); c.transform(M); return ms + [c]


def b_fleurs():
    ms = []
    for s in (1, -1): L = lobe(s); ms += fleur_(T(*(L + [0.006 * s, -0.010, 0.006])) @ Ry(62 * s), 0.0260, MAIN) + [sweep(np.array([L + [0.003 * s, -0.028, 0.004], L + [0.003 * s, -0.046, 0.004]]), 0.0020, 5, "cloth", TRIM), ellipsoid((0.0074, 0.0105, 0.0074), L + [0.003 * s, -0.053, 0.004], 9, 6, "cloth", TRIM)]
    return ms


def cerises():
    ms = []
    for s in (1, -1):
        L = lobe(s); ms.append(ellipsoid((0.0052,) * 3, L, 7, 5, "cloth", DARK))
        for dz, dy in ((0.014, -0.044), (-0.013, -0.052)): p = L + [0.004 * s, dy, dz]; ms += [sweep(bezier([L, L + [0.006 * s, -0.018, dz * 0.4], p + [0, 0.010, 0]], 7), 0.0021, 5, "cloth", DARK), ellipsoid((0.0130, 0.0125, 0.0130), p, 12, 8, "cloth", MAIN), ellipsoid((0.0030, 0.0040, 0.0030), p + [0.0095 * s, 0.0040, 0.0060], 6, 5, "cloth", LIGHT)]
        ms.append(plaque([(0, 0), (0.010, -0.006), (0.022, -0.004), (0.028, 0.003), (0.018, 0.009), (0.007, 0.007)], 0.0034, DARK, T(*(L + [0.004 * s, -0.004, 0.0])) @ Ry(-70 if s > 0 else -110) @ Rz(-14), 0.001))
    return ms


def b_papillons():
    ms = []
    for s in (1, -1):
        M = T(*(lobe(s) + [0.006 * s, -0.012, 0.006])) @ Ry(58 * s)
        for q in (1, -1):
            for P, c, d in (([(0, 0.002), (0.010, 0.020), (0.024, 0.025), (0.030, 0.014), (0.020, 0.002)], MAIN, 0.0), ([(0, 0), (0.019, -0.001), (0.023, -0.012), (0.013, -0.021), (0.003, -0.012)], TRIM, 0.001)):
                R_ = [(x * q, y) for x, y in P]; R_ = R_ if q < 0 else R_[::-1]; ms.append(plaque(R_, 0.0040, c, M @ Ry(20 * q) @ T(0, 0, d), 0.001))
        ms.append(Mesh.copy(ellipsoid((0.0034, 0.0150, 0.0040), (0, 0, 0.003), 7, 6, "cloth", LIGHT))); ms[-1].transform(M)
    return ms


def b_coeurs():
    ms = []
    for s in (1, -1): L = lobe(s); ms += [ellipsoid((0.0060,) * 3, L, 7, 5, "cloth", TRIM), sweep(np.array([L, L + [0.0015 * s, -0.032, 0.002]]), 0.0022, 5, "cloth", TRIM), plaque(coeur(0.00118), 0.0125, MAIN, T(*(L + [0.002 * s, -0.036, 0.002])) @ Ry(60 * s), 0.0040), ellipsoid((0.0036, 0.0044, 0.0020), L + [0.0075 * s, -0.031, 0.010], 6, 5, "cloth", LIGHT)]
    return ms


def fleur_oreille():
    """Une grande fleur glissee au-dessus de l'oreille, avec deux feuilles."""
    M = T(0.222, 0.906, 0.112) @ Ry(48) @ Rx(-8); ms = fleur_(M, 0.074, MAIN, LIGHT, 5, 0.34)
    for k in range(5): e = ellipsoid((0.0052, 0.0052, 0.0040), (0.0165 * cos(k * 1.256), 0.0165 * sin(k * 1.256), 0.017), 6, 5, "cloth", TRIM); e.transform(M); ms.append(e)
    for r, d in ((205, 0), (150, 0)): ms.append(plaque([(0, 0), (0.022, -0.013), (0.052, -0.013), (0.074, 0.002), (0.052, 0.016), (0.020, 0.013)], 0.0065, DARK, M @ T(0, 0, -0.010) @ Rz(r) @ T(0.028, 0, 0), 0.002))
    return ms


# --------------------------------------------------------------------------- oreilles pour tous
def _touffe(c, R, col, seed=3, n=17):
    """Une boule de fourrure : une petite sphere, et des boucles tout autour."""
    r = np.random.default_rng(seed); ms = [ellipsoid(np.array(R) * 0.86, c, 12, 8, "cloth", col)]; g = PI * (3 - 5 ** 0.5)
    for k in range(n): y = 1 - 2 * (k + 0.5) / n; h = (1 - y * y) ** 0.5; d = np.array([y, h * cos(g * k), h * sin(g * k)]); q = r.uniform(0.34, 0.46); ms.append(ellipsoid(np.array(R) * q * [1.15, 1, 1], np.asarray(c) + d * np.array(R) * 0.74, 7, 5, "cloth", col))
    return ms


def cache_oreilles():
    """Deux pompons de laine et un arceau qui passe derriere la nuque."""
    ms = []
    for s in (1, -1): ms += _touffe((0.262 * s, 0.824, -0.004), (0.034, 0.060, 0.060), MAIN, 5 + s) + [star_on(0.306 * s, 0.824, -0.002, 0.024, 90 * s, LIGHT)]
    q = np.linspace(PI / 2 + 0.16, 3 * PI / 2 - 0.16, 25); return ms + [sweep(np.stack([sin(q) * 0.262, 0.812 - 0.020 * np.abs(cos(q)), cos(q) * 0.250 - 0.004], 1), 0.0095, 7, "cloth", TRIM)]


def oreilles_elfe():
    """De longues oreilles pointues : elles prennent la couleur de la peau (« peau » dans la garde-robe)."""
    ms = []
    for s in (1, -1):
        def d(p, s=s):
            e = sd_tube(p * np.array([1, 1, 0.82], F32), [(0.214 * s, 0.806, -0.004), (0.262 * s, 0.846, -0.020), (0.322 * s, 0.898, -0.046), (0.374 * s, 0.944, -0.070)], [0.036, 0.040, 0.025, 0.006], 14); return smax(e, -sd_tube(p, [(0.252 * s, 0.826, 0.026), (0.292 * s, 0.866, 0.008), (0.338 * s, 0.910, -0.022)], [0.020, 0.019, 0.007], 9), 0.008)
        x0, x1 = sorted((0.17 * s, 0.40 * s)); ms.append(sdf_mesh(d, (x0, 0.74, -0.12), (x1, 0.98, 0.07), 0.0062, 620, "cloth", MAIN, ao=0.03)); ms.append(ellipsoid((0.0066,) * 3, (0.300 * s, 0.862, 0.014), 8, 6, "cloth", TRIM)); ms.append(anneau((0.268 * s, 0.796, 0.010), 0.0110, 0.0032, "x", TRIM, 15, ry=-34 * s))
    return ms


def ecouteurs():
    ms = []
    for s in (1, -1): c = np.array([0.247 * s, 0.822, 0.012]); ms += [ellipsoid((0.0135, 0.0150, 0.0150), c, 11, 8, "cloth", MAIN), sweep(np.array([c + [0.004 * s, -0.004, 0.006], c + [0.003 * s, -0.040, 0.018]]), np.array([0.0072, 0.0056]), 8, "cloth", MAIN), ellipsoid((0.0040, 0.0060, 0.0060), c + [0.0115 * s, 0.002, 0.002], 7, 5, "cloth", TRIM), ellipsoid((0.0060,) * 3, c + [0.003 * s, -0.041, 0.018], 7, 5, "cloth", LIGHT)]
    return ms


# --------------------------------------------------------------------------- casques de course
def _coque(R, bas, face, col=MAIN, tris=1500, menton=None):
    """Un casque : une boule creuse, ouverte devant et en dessous."""
    C = np.array([0, 0.868, -0.006]); R = np.array(R)

    def d(p):
        o = smax(sd_ellipsoid(p, C, R), -sd_ellipsoid(p, C - [0, 0.004, 0], R - 0.024), 0.008); o = smax(o, bas(p), 0.012)
        return smax(o, -face(p), 0.014)
    return sdf_mesh(d, tuple(C - R - 0.03), tuple(C + R + 0.03), 0.0100, tris, "cloth", col, ao=0.03)


def casque_bolide():
    """Casque de pilote : bandes, visiere relevee au-dessus des yeux, et deux prises d'air."""
    face = lambda p: sd_box(p, (0, 0.786, 0.235), (0.158, 0.124, 0.170), 0.085); bas = lambda p: F32(0.742) - p[:, 1]
    ms = [_coque((0.272, 0.262, 0.262), bas, face)]; C = np.array([0, 0.868, -0.006]); R = np.array([0.276, 0.266, 0.266])
    for x0, w, c in ((0.0, 0.030, TRIM), (0.052, 0.0095, LIGHT), (-0.052, 0.0095, LIGHT)):
        a = np.radians(np.linspace(26, 196, 27)); k = np.sqrt(1 - (x0 / R[0]) ** 2); ms.append(sweep(np.stack([np.full(27, x0), C[1] + sin(a) * R[1] * k, C[2] + cos(a) * R[2] * k], 1), 1.0, 4, "cloth", c, section=[(-0.0025, -w), (0.0035, -w), (0.0035, w), (-0.0025, w)]))
    # la visiere, relevee
    t = np.linspace(-0.86, 0.86, 21); V = []
    for f, o in ((0.40, 0.020), (0.56, 0.034), (0.74, 0.030), (0.88, 0.014)):
        for a in t: V.append((sin(a) * cos(f) * (R[0] + o), C[1] + sin(f) * (R[1] + o), C[2] + cos(a) * cos(f) * (R[2] + o)))
    m = Mesh(np.array(V), grid_faces(4, 21), mat="cloth"); m.recompute_normals()
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.translate(0, -0.002, -0.004); m.color(DARK); d.color(DARK); ms += [m, d]
    for f, o in ((0.40, 0.020), (0.88, 0.014)): ms.append(sweep(np.array([(sin(a) * cos(f) * (R[0] + o), C[1] + sin(f) * (R[1] + o), C[2] + cos(a) * cos(f) * (R[2] + o)) for a in t]), 0.0062, 6, "cloth", TRIM))
    for s in (1, -1): ms += [ellipsoid((0.012, 0.030, 0.030), (0.277 * s, 0.892, 0.030), 12, 8, "cloth", LIGHT), ellipsoid((0.008, 0.016, 0.016), (0.287 * s, 0.892, 0.030), 10, 6, "cloth", TRIM)]
    # le tour du bas
    q = np.radians(np.linspace(52, 308, 33)); ms.append(sweep(np.stack([sin(q) * 0.246, np.full(33, 0.746), cos(q) * 0.236 - 0.006], 1), 0.0115, 7, "cloth", TRIM)); return ms


def casque_moto():
    """Casque de cross : une casquette relevee, une mentonniere, une crete d'ailettes."""
    face = lambda p: smin(sd_box(p, (0, 0.812, 0.235), (0.168, 0.082, 0.170), 0.060), sd_box(p, (0, 0.72, 0.10), (0.150, 0.060, 0.120), 0.050), 0.02); bas = lambda p: F32(0.700) - p[:, 1] - F32(0.10) * np.clip(p[:, 2] * -1, 0, 1)
    ms = [_coque((0.270, 0.260, 0.262), bas, face, tris=1500)]
    # mentonniere
    a = np.linspace(-1.08, 1.08, 21); P = np.stack([sin(a) * 0.250, 0.700 - 0.020 * cos(a), cos(a) * 0.292 - 0.020], 1); ms.append(sweep(P, 1.0, 6, "cloth", MAIN, section=[(-0.014, -0.022), (0.010, -0.030), (0.020, -0.004), (0.012, 0.028), (-0.012, 0.026), (-0.018, 0.0)]))
    for x in (-0.066, -0.033, 0.0, 0.033, 0.066): ms.append(rbox(0.012, 0.028, 0.010, 0.003, 1, "cloth", DARK, (x, 0.682, 0.276 - abs(x) * 0.40)))
    # casquette
    t = np.linspace(-0.62, 0.62, 15); V = []
    for face_ in (0, 1):
        for u in np.linspace(0, 1, 6): r = 0.262 + 0.130 * u; V += [(sin(q) * r * (1 - 0.18 * u), 1.020 + 0.040 * u - 0.030 * (q / 0.62) ** 2 - 0.012 * face_, cos(q) * r * 0.94 - 0.050) for q in t]
    for k in (0, 1):
        m = Mesh(np.array(V[k * 90:(k + 1) * 90]), grid_faces(6, 15), mat="cloth"); m.recompute_normals()
        if (m.n[:, 1].mean() < 0) != (k == 1): m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(TRIM if k == 0 else MAIN); ms.append(m)
    ms.append(sweep(np.array(V[75:90]), 0.0070, 6, "cloth", LIGHT))
    for s in (1, -1):
        ms.append(plaque([(-0.090, -0.020), (0.050, -0.030), (0.092, 0.010), (0.020, 0.024), (-0.060, 0.036)], 0.0080, TRIM, T(0.268 * s, 0.892, 0.004) @ Ry(90 * s) @ (np.eye(4) if s > 0 else np.eye(4)), 0.002)); ms.append(ellipsoid((0.010, 0.018, 0.018), (0.276 * s, 0.892, 0.018), 10, 6, "cloth", LIGHT))
    for k in range(5): f = np.radians(70 + 24 * k); ms.append(plaque([(-0.020, 0), (0.020, 0), (0.006, 0.040), (-0.016, 0.034)], 0.012, LIGHT if k % 2 else TRIM, T(0, 0.868 + sin(f) * 0.256, -0.006 + cos(f) * 0.258) @ Rx(90 - np.degrees(f)) @ Ry(90), 0.002))
    return ms


# --------------------------------------------------------------------------- la parure Comete (la Galerie des Merveilles)
def comete_yeux_f():
    """Des ailes de lumiere au coin des yeux."""
    P = lisse([(-0.048, 0.030), (-0.004, 0.042), (0.050, 0.050), (0.070, 0.034), (0.056, -0.026), (0.014, -0.046), (-0.034, -0.038), (-0.054, -0.006)]); ms = []
    for s in (1, -1):
        ms += [monture(P, s, 0.0062, TRIM)] + verre(P * 0.98, s, MAIN) + reflet(s, 0.004 * s, 0.002, 1.05)
        for k, (L, r) in enumerate(((0.092, 40), (0.072, 18), (0.052, -4))): m = extrude([(0, -0.007), (L * 0.55, -0.011), (L, 0.002), (L * 0.55, 0.009), (0, 0.007)], 0.0060, "cloth", LIGHT if k % 2 == 0 else TRIM, 0.002); m.transform(T(0.150 * s, 0.862 - 0.013 * k, 0.196) @ Ry(38 if s > 0 else 142) @ Rz(r)); ms.append(m)
        ms.append(star_on(0.150 * s, 0.862, 0.212, 0.0185, 32 * s))
    return ms + branches(0.0054, TRIM, x=0.150, y=0.850) + pont(0.0056, TRIM, y=0.846, x=0.034, haut=0.005)


def comete_yeux_h():
    """Un ecran d'un seul trait de lumiere, et deux ailerons."""
    haut = lambda u: 0.872 + 0.010 * u ** 2; bas = lambda u: 0.822 - 0.020 * sin(np.clip(u * 1.4, 0, 1) * PI) + 0.022 * u ** 2; ms, (h, b) = bande_visage(haut, bas, 0.012, 31, 0.92); ms += [sweep(h, 0.0076, 6, "cloth", TRIM), sweep(b, 0.0044, 5, "cloth", TRIM)]
    t = np.linspace(-0.80, 0.80, 25); ms.append(sweep(np.stack([sin(t) * 0.258, 0.848 + 0.006 * (t / 0.8) ** 2, cos(t) * 0.252 - 0.004], 1), np.array([0.0012, 0.0052, 0.0060, 0.0052, 0.0012]), 6, "cloth", LIGHT))
    for s in (1, -1):
        ms.append(sweep(bezier([(0.192 * s, 0.858, 0.150), (0.238 * s, 0.856, 0.070), (0.246 * s, 0.838, -0.010)], 8), np.array([0.0120, 0.0090, 0.0052]), 6, "cloth", TRIM))
        for k, (L, r) in enumerate(((0.100, 24), (0.070, 6))): m = extrude([(0, -0.010), (L * 0.5, -0.012), (L, 0.004), (L * 0.45, 0.012), (0, 0.010)], 0.0070, "cloth", LIGHT if k == 0 else TRIM, 0.002); m.transform(T(0.236 * s, 0.866 - 0.018 * k, 0.070) @ Ry(78 if s > 0 else 102) @ Rz(r)); ms.append(m)
    return ms


def comete_oreilles_f():
    """Une etoile, puis trois rubans de lumiere qui descendent."""
    ms = []
    for s in (1, -1):
        L = lobe(s); st = A.star_mesh(0.0205, 0.0100, 0.0120, color=LIGHT); st.transform(T(*(L + [0.006 * s, -0.006, 0.006])) @ Ry(56 * s)); ms.append(st)
        for k, (dz, H, c) in enumerate(((0.012, 0.115, MAIN), (-0.002, 0.150, TRIM), (-0.015, 0.098, MAIN))):
            u = np.linspace(0, 1, 9); P = np.stack([L[0] + (0.003 + 0.010 * sin(u * 4.4 + k)) * s, L[1] - 0.020 - u * H, L[2] + dz * (1 + 0.6 * u) + 0.007 * sin(u * 5.0 + k * 1.4)], 1); ms.append(sweep(P, 0.0062 * (1 - u) ** 0.8 + 0.0010, 6, "cloth", c)); e = A.star_mesh(0.0095, 0.0046, 0.0060, color=LIGHT); e.transform(T(*P[-1]) @ Ry(56 * s)); ms.append(e)
        ms.append(anneau(L + [0.002 * s, -0.012, 0.002], 0.0225, 0.0030, "x", TRIM, 21, ry=-34 * s))
    return ms


def comete_oreilles_h():
    """Une bague d'oreille, une petite planete et son anneau."""
    ms = []
    for s in (1, -1):
        ms += [anneau((0.2435 * s, 0.836, -0.006), 0.0215, 0.0048, "z", TRIM, 19, 0.2, 2 * PI - 0.9), anneau((0.2465 * s, 0.812, -0.004), 0.0185, 0.0040, "z", LIGHT, 17, 0.2, 2 * PI - 0.9)]
        L = lobe(s); c = L + [0.004 * s, -0.036, 0.004]; ms += [ellipsoid((0.0056,) * 3, L, 7, 5, "cloth", TRIM), sweep(np.array([L, c]), 0.0024, 5, "cloth", TRIM), ellipsoid((0.0145,) * 3, c, 14, 10, "cloth", MAIN)]; r = anneau((0, 0, 0), 0.0245, 0.0030, "y", LIGHT, 23); r.transform(T(*c) @ Rz(24 * s) @ Rx(14)); ms.append(r)
    return ms


def _sangles(col=TRIM, y0=0.530, bas=0.410):
    return [sweep(bezier([(0.046 * s, y0, -0.112), (0.066 * s, 0.600, -0.030), (0.070 * s, 0.574, 0.064), (0.075 * s, 0.482, 0.094), (0.093 * s, 0.402, 0.050), (0.050 * s, bas, -0.118)], 18), 1.0, 4, "cloth", col, section=[(-0.0115, -0.005), (0.0115, -0.005), (0.0115, 0.005), (-0.0115, 0.005)]) for s in (1, -1)]


def comete_sac_f():
    """Un sac en etoile, matelasse, avec un croissant en fermoir et trois rubans de comete."""
    P = []
    for k in range(10): a = PI / 2 + k * PI / 5; r = 0.142 if k % 2 == 0 else 0.082; P.append((cos(a) * r, sin(a) * r))
    Q = lisse(P, 5); m = extrude([tuple(q) for q in Q], 0.074, "cloth", MAIN, 0.022); m.transform(T(0, 0.470, -0.156)); ms = [m]
    for z in (-0.186, -0.156, -0.126): R_ = np.array([(x * (1.012 if z == -0.156 else 0.93), y * (1.012 if z == -0.156 else 0.93) + 0.470, z) for x, y in np.vstack([Q, Q[:1]])]); ms.append(sweep(R_, 0.0070 if z == -0.156 else 0.0036, 6, "cloth", TRIM, caps=False))
    ms.append(lune(0.044, 0.018, LIGHT, T(0.004, 0.470, -0.196) @ Ry(180) @ Rz(205), 0.44)); ms.append(star_on(-0.022, 0.482, -0.200, 0.0185, 180))
    for k, (x, H) in enumerate(((-0.052, 0.21), (0.0, 0.27), (0.052, 0.21))):
        u = np.linspace(0, 1, 11); w = 0.020 * (1 - u * 0.75); C = np.stack([x * (1 + 0.45 * u) + 0.012 * sin(u * 5 + k), 0.392 - (0 if k == 1 else -0.010) - u * H, -0.150 - 0.055 * sin(u * 2.6)], 1); ms.append(sweep(C, 1 - u * 0.72, 4, "cloth", (TRIM, MAIN, TRIM)[k], section=[(-0.0030, -0.020), (0.0030, -0.020), (0.0030, 0.020), (-0.0030, 0.020)])); ms.append(star_on(*C[-1], 0.0155, 180))
    return ms + _sangles()


def comete_sac_h():
    """Un sac de voyageur du ciel : une coque, deux tubes de lumiere, un coeur d'etoile."""
    ms = [sdf_mesh(lambda p: smin(sd_box(p, (0, 0.468, -0.146), (0.088, 0.104, 0.040), 0.034), sd_box(p, (0, 0.430, -0.192), (0.062, 0.040, 0.014), 0.013), 0.012), (-0.13, 0.33, -0.25), (0.13, 0.62, -0.06), 0.0070, 1000, "cloth", MAIN, ao=0.03)]
    for s in (1, -1):
        ms.append(sweep(np.array([(0.116 * s, 0.372, -0.156), (0.116 * s, 0.566, -0.156)]), 0.0235, 12, "cloth", LIGHT)); ms += [lathe([(0.001, 0.0), (0.020, 0.002), (0.029, 0.010), (0.030, 0.026), (0.024, 0.032)], 12, scale_z=1.0, cz=0.0, col=TRIM) for _ in range(1)]; ms[-1].translate(0.116 * s, 0.350, -0.156)
        c = lathe([(0.024, 0.0), (0.030, 0.006), (0.029, 0.022), (0.018, 0.040), (0.001, 0.052)], 12, scale_z=1.0, cz=0.0, col=TRIM); c.translate(0.116 * s, 0.558, -0.156); ms.append(c)
        ms.append(plaque([(0, 0.000), (0.074, -0.030), (0.086, 0.014), (0.030, 0.052), (0, 0.060)] if s > 0 else [(0, 0.060), (-0.030, 0.052), (-0.086, 0.014), (-0.074, -0.030), (0, 0.000)], 0.012, TRIM, T(0.138 * s, 0.420, -0.160), 0.003))
    a = np.linspace(0, 2 * PI, 25); ms.append(sweep(np.stack([sin(a) * 0.046, 0.500 + cos(a) * 0.046, np.full(25, -0.190)], 1), 0.0080, 7, "cloth", TRIM, caps=False)); ms.append(star_on(0, 0.500, -0.194, 0.038, 180)); ms.append(sweep(bezier([(-0.062, 0.572, -0.150), (0, 0.612, -0.156), (0.062, 0.572, -0.150)], 9), 0.0085, 7, "cloth", TRIM)); ms.append(rbox(0.086, 0.010, 0.010, 0.004, 1, "cloth", LIGHT, (0, 0.434, -0.208))); return ms + _sangles()


# --------------------------------------------------------------------------- diademes et dos des tenues de legende
def laurier():
    """Deux branches de laurier qui se rejoignent sur le front, et des baies d'or : la couronne d'Aubin, pour un homme."""
    a = np.linspace(0, 2 * PI, 33); ms = [sweep(np.stack([sin(a) * 0.227, 0.982 + cos(a) * 0.012, cos(a) * 0.206 - 0.002], 1), 0.0080, 6, "cloth", DARK, caps=False)]
    feuille = [(0, 0), (0.014, -0.017), (0.040, -0.0225), (0.066, -0.012), (0.082, 0.0), (0.066, 0.012), (0.040, 0.0225), (0.014, 0.017)]
    for s in (1, -1):
        for k in range(11):
            t = np.radians(172 - 15.4 * k) * s; c = np.array([sin(t) * 0.234, 0.987 + cos(t) * 0.012, cos(t) * 0.213 - 0.002])
            for h in (1, -1):
                r = (180 - 27 * h) if s > 0 else 27 * h
                ms.append(plaque(feuille, 0.0085, MAIN if (k + (h > 0)) % 2 else TRIM, T(*c) @ Ry(np.degrees(t)) @ Rz(r) @ Ry(-16) @ T(0.002, 0, 0.004 + 0.003 * (h > 0)), 0.0026))
            if k % 3 == 1: ms.append(ellipsoid((0.0125,) * 3, c * [1.07, 1, 1.07], 9, 6, "cloth", LIGHT))
    return ms + [ellipsoid((0.0150,) * 3, (0, 1.000, 0.222), 10, 7, "cloth", LIGHT)]


def diademe_galaxie():
    """Un croissant de lune dresse sur le front, et une roue d'etoiles qui tourne derriere la tete."""
    ms = [ring_at(0.214, 0.990, 0.006, 0.0085, TRIM)]; m = lune(0.068, 0.022, LIGHT, T(0, 1.074, 0.206) @ Rx(-8) @ Rz(-90), 0.42, 2.35); ms += [m, star_on(0, 1.082, 0.204, 0.0310, 0, TRIM)]
    for a in (0.42, 0.80, 1.18):
        for s in (1, -1): x, z = sin(a * s) * 0.216, cos(a) * 0.207 - 0.004; h = 0.052 - 0.014 * a; ms += [sweep(np.array([(x, 0.996, z), (x * 1.03, 0.996 + h, z * 1.03)]), np.array([0.0062, 0.0040]), 6, "cloth", TRIM), star_on(x * 1.04, 1.006 + h, z * 1.04, 0.0205 - 0.004 * a, np.degrees(a * s), LIGHT)]
    a = np.linspace(-2.05, 2.05, 49); C = np.array([0, 0.930, -0.235]); ms.append(sweep(np.stack([C[0] + sin(a) * 0.330, C[1] + cos(a) * 0.330, np.full(49, C[2])], 1), 0.0088, 6, "cloth", TRIM)); ms.append(sweep(np.stack([C[0] + sin(a) * 0.300, C[1] + cos(a) * 0.300, np.full(49, C[2])], 1), 0.0034, 5, "cloth", LIGHT))
    for k, q in enumerate(np.linspace(-1.95, 1.95, 13)):
        u = np.array([sin(q), cos(q), 0]); L = 0.105 if k % 2 == 0 else 0.060; ms.append(sweep(np.array([C + u * 0.334, C + u * (0.334 + L)]), np.array([0.0105, 0.0010]), 6, "cloth", MAIN if k % 2 else LIGHT))
        if k % 2 == 0: ms.append(star_on(*(C + u * 0.332 + [0, 0, 0.006]), 0.0360 if k != 6 else 0.0500, 0, LIGHT))
        else: ms.append(ellipsoid((0.0165,) * 3, C + u * 0.332, 9, 6, "cloth", MAIN))
    return ms


def _plume(P0, u, haut, L, w, col, ep=0.0095):
    """Une plume de feu, de P0 vers u ; haut : le cote que l'on voit."""
    u = np.asarray(u, float) / np.linalg.norm(u); n = np.asarray(haut, float); n = n - u * (n @ u); n /= np.linalg.norm(n); x = np.cross(u, n); M = np.eye(4); M[:3, 0] = x; M[:3, 1] = u; M[:3, 2] = n; M[:3, 3] = P0
    m = extrude([(-w * 0.30, 0), (w * 0.30, 0), (w * 0.85, L * 0.34), (w * 0.60, L * 0.66), (w * 0.86, L * 0.72), (w * 0.10, L), (-w * 0.55, L * 0.72), (-w * 0.80, L * 0.36)], ep, "cloth", col, 0.0026); m.transform(M); return m


def diademe_phenix():
    """Un bandeau d'or, un coeur de braise, et deux ailes de feu ouvertes sur les tempes."""
    ms = [ring_at(0.214, 0.990, 0.006, 0.0095, TRIM), ellipsoid((0.021, 0.027, 0.013), (0, 1.000, 0.214), 12, 9, "cloth", LIGHT), ellipsoid((0.011, 0.015, 0.010), (0, 1.000, 0.224), 10, 7, "cloth", MAIN)]
    for k, r in enumerate((-46, -23, 0, 23, 46)): ms.append(_plume((sin(np.radians(r)) * 0.030, 1.012, 0.210), (sin(np.radians(r)), cos(np.radians(r)), -0.10), (0, 0, 1), 0.105 - 0.018 * abs(k - 2), 0.017, MAIN if k % 2 == 0 else TRIM))
    for s in (1, -1):
        for k in range(6): r = np.radians(74 - 17 * k); L = 0.255 - 0.026 * k; ms.append(_plume((0.244 * s, 0.965 - 0.010 * k, 0.062 - 0.006 * k), (cos(r) * 0.80 * s + 0.10 * s, sin(r), -0.50 * cos(r) - 0.12), (s, 0, 0.55), L, 0.034 - 0.002 * k, MAIN, 0.010))
        for k in range(4): r = np.radians(66 - 19 * k); ms.append(_plume((0.254 * s, 0.958 - 0.010 * k, 0.070 - 0.006 * k), (cos(r) * 0.80 * s + 0.10 * s, sin(r), -0.50 * cos(r) - 0.11), (s, 0, 0.55), 0.150 - 0.020 * k, 0.024, TRIM, 0.009))
        for k in range(3): r = np.radians(56 - 22 * k); ms.append(_plume((0.262 * s, 0.952 - 0.010 * k, 0.078), (cos(r) * 0.80 * s + 0.10 * s, sin(r), -0.50 * cos(r) - 0.10), (s, 0, 0.55), 0.082 - 0.010 * k, 0.017, LIGHT, 0.008))
        ms.append(ellipsoid((0.014, 0.020, 0.020), (0.250 * s, 0.940, 0.082), 10, 7, "cloth", LIGHT))
    return ms


def diademe_cristal():
    """Une haute couronne de givre, un grand flocon au milieu, des pendants aux tempes."""
    from tenues import eclat
    ms = [ring_at(0.214, 0.990, 0.006, 0.0085, TRIM)]
    for k in range(-6, 7):
        a = np.radians(k * 13.5); x, z = sin(a) * 0.213, cos(a) * 0.204 - 0.004; h = 0.205 - 0.024 * abs(k) - (0.046 if k % 2 else 0); lean = 1.05 + 0.012 * abs(k); ms.append(eclat((x, 0.985, z), (x * lean, 0.995 + h, z * lean - 0.012), 0.0150 if k % 2 == 0 else 0.0110, MAIN if k % 2 == 0 else LIGHT))
    c = np.array([0, 1.052, 0.226])
    for q in np.arange(6) * PI / 3:
        u = np.array([sin(q), cos(q), 0]); ms.append(sweep(np.array([c, c + u * 0.044]), 0.0046, 5, "cloth", LIGHT))
        for w in (0.85, -0.85): v = np.array([sin(q + w), cos(q + w), 0]); ms.append(sweep(np.array([c + u * 0.026, c + u * 0.026 + v * 0.016]), 0.0034, 4, "cloth", LIGHT))
    ms.append(eclat(c + [0, -0.014, 0.004], c + [0, 0.014, 0.004], 0.0110, TRIM))
    for s in (1, -1):
        for k, (a, L) in enumerate(((1.05, 0.085), (1.28, 0.120), (1.51, 0.078))): x, z = sin(a) * 0.221 * s, cos(a) * 0.212 - 0.004; ms += [sweep(np.array([(x, 0.984, z), (x * 1.01, 0.984 - L * 0.55, z)]), 0.0024, 4, "cloth", TRIM), eclat((x * 1.01, 0.984 - L * 0.50, z), (x * 1.02, 0.984 - L, z), 0.0085, LIGHT if k == 1 else MAIN)]
    return ms


def dos_galaxie():
    """La cape des etoiles, et derriere les epaules un grand anneau ou tournent quatre planetes."""
    from galerie_habits import cape_etoiles
    ms = cape_etoiles(); a = np.linspace(0, 2 * PI, 57); c = np.array([0, 0.640, -0.235]); w = np.radians(20); X, Y = np.array([cos(w), sin(w), 0]), np.array([-sin(w) * 0.42, cos(w) * 0.42, 0.30])
    P = lambda q, R: c + X * R * sin(q) + Y * R * cos(q)
    ms.append(sweep(np.array([P(q, 0.330) for q in a]), 0.0060, 6, "cloth", TRIM, caps=False)); ms.append(sweep(np.array([P(q, 0.295) for q in a]), 0.0032, 5, "cloth", LIGHT, caps=False))
    for q, r, k in ((1.45, 0.034, LIGHT), (4.55, 0.040, MAIN), (0.55, 0.018, TRIM), (5.55, 0.022, TRIM)):
        o = P(q, 0.330); ms.append(ellipsoid((r,) * 3, o, 14, 10, "cloth", k))
        if r > 0.033: b = np.linspace(0, 2 * PI, 23); ms.append(sweep(np.stack([o[0] + sin(b) * r * 1.65, o[1] + sin(b) * r * 0.55, o[2] + cos(b) * r * 1.55], 1), 0.0044, 5, "cloth", TRIM, caps=False))
    return ms


def dos_phenix():
    """Les ailes du phenix, plus grandes, avec un rang de plumes en plus et une traine de cinq plumes."""
    from galerie_habits import ailes_phenix, feuille_, miroir_x
    ms = ailes_phenix(); piv = np.array([0, 0.500, -0.150])
    for m in ms: m.v = ((m.v - piv) * [1.16, 1.16, 1.05] + piv).astype(m.v.dtype)
    r4 = []
    for k in range(9): t = k / 8; a = np.radians(80 - 112 * t); L = 0.64 - 0.30 * t; o = np.array([0.060 + 0.180 * (1 - t) ** 1.2, 0.505 + 0.120 * sin((1 - t) * 1.9), -0.196 - 0.0015 * k]); w = 0.040; P = [(L * 0.45, -w * 0.62), (L * 0.80, -w * 0.30), (L, w * 0.30), (L * 0.84, w * 0.34), (L * 0.62, w * 0.62), (L * 0.45, w * 0.50)]; r4.append(feuille_(P, 0.009, TRIM if k % 2 else LIGHT, T(*o) @ Ry(-16) @ Rz(np.degrees(a))))
    tr = []
    for x, L in ((0.085, 0.300),): q = [sweep(np.array([(x * 0.6, 0.430, -0.160), (x * 1.7, 0.330, -0.225), (x * 2.5, 0.430 - L, -0.245)]), np.array([0.009, 0.011, 0.005]), 6, "cloth", TRIM, n=10), ellipsoid((0.026, 0.042, 0.010), (x * 2.5, 0.420 - L, -0.247), 13, 8, "cloth", MAIN), ellipsoid((0.013, 0.021, 0.013), (x * 2.5, 0.418 - L, -0.247), 9, 6, "cloth", LIGHT)]; tr += q + miroir_x(q)
    return ms + r4 + miroir_x(r4) + tr


def dos_cristal():
    """Deux rangs d'eclats, plus longs, et une rosace de givre au milieu du dos."""
    from galerie_habits import miroir_x
    from tenues import eclat
    ms = []
    for k in range(8):
        t = k / 7; a = np.radians(80 - 124 * t); L = 0.54 - 0.27 * t - 0.055 * (k % 2); o = np.array([0.066 + 0.055 * sin(t * PI), 0.530 - 0.085 * t, -0.170]); u = np.array([cos(a) * 0.95, sin(a), -0.24 * cos(a)]); ms.append(eclat(o + u * 0.030, o + u * L, 0.0265 - 0.0085 * t, MAIN if k % 2 == 0 else TRIM)); ms.append(eclat(o + u * (0.05 + L * 0.28) + np.array([0, 0.014, -0.026]), o + u * (L * 0.70) + np.array([0.018, 0.038, -0.034]), 0.0125, LIGHT))
    for k in range(5): t = k / 4; a = np.radians(66 - 96 * t); u = np.array([cos(a) * 0.9, sin(a), -0.55]); o = np.array([0.040, 0.505 - 0.05 * t, -0.182]); ms.append(eclat(o, o + u * (0.19 - 0.05 * t), 0.0150, LIGHT if k % 2 else TRIM))
    r = [eclat(np.array([0, 0.490, -0.186]) + np.array([sin(q), cos(q), 0]) * 0.010, np.array([0, 0.490, -0.194]) + np.array([sin(q), cos(q), 0]) * (0.078 if k % 2 == 0 else 0.050), 0.0120, MAIN if k % 2 == 0 else LIGHT) for k, q in enumerate(np.arange(12) * PI / 6)]
    return ms + miroir_x(ms) + r + [ellipsoid((0.020, 0.020, 0.014), (0, 0.490, -0.196), 12, 8, "cloth", TRIM)]


PIECES = {
    "acc_lunettes_aviateur": aviateur, "acc_lunettes_carrees": carrees, "acc_lunettes_soleil": soleil, "acc_lunettes_sport": sport, "acc_monocle": monocle, "acc_lunettes_pilote": vieux_pilote,
    "acc_lunettes_papillon": papillon, "acc_lunettes_star": grande_star, "acc_lunettes_fleurs": fleurs, "acc_lunettes_perles": perles, "acc_lunettes_lunes": lunes, "acc_lunettes_cinema": cinema, "acc_lunettes_lecture": lecture,
    "acc_oreille_anneau": anneau_oreille, "acc_oreille_clous": clous, "acc_oreille_croc": croc, "acc_oreille_eclairs": eclairs, "acc_oreille_crayon": crayon, "acc_oreille_chaine": chaine_oreille, "acc_oreille_ancres": ancres,
    "acc_boucles_perles": b_perles, "acc_boucles_creoles": creoles, "acc_boucles_lunes": b_lunes, "acc_boucles_fleurs": b_fleurs, "acc_boucles_cerises": cerises, "acc_boucles_papillons": b_papillons, "acc_boucles_coeurs": b_coeurs, "acc_fleur_oreille": fleur_oreille,
    "acc_cache_oreilles": cache_oreilles, "acc_oreilles_elfe": oreilles_elfe, "acc_ecouteurs": ecouteurs, "hat_casque_bolide": casque_bolide, "hat_casque_moto": casque_moto,
    "acc_comete_yeux_f": comete_yeux_f, "acc_comete_yeux_h": comete_yeux_h, "acc_comete_oreilles_f": comete_oreilles_f, "acc_comete_oreilles_h": comete_oreilles_h, "dos_comete_f": comete_sac_f, "dos_comete_h": comete_sac_h,
    "hat_laurier": laurier, "hat_diademe_galaxie": diademe_galaxie, "hat_diademe_phenix": diademe_phenix, "hat_diademe_cristal": diademe_cristal, "dos_galaxie": dos_galaxie, "dos_phenix": dos_phenix, "dos_cristal": dos_cristal,
}


def grossir(m, k):
    """Sur un telephone, une boucle a sa taille reelle ne se voit pas : on l'agrandit autour du lobe, vers l'exterieur."""
    for s in (1, -1):
        q = m.v[:, 0] * s > 0; c = lobe(s).astype(m.v.dtype); m.v[q] = c + (m.v[q] - c) * k + np.array([0.004 * s, 0, 0], m.v.dtype)
    return m


GRANDES = {"acc_oreille_anneau": 1.55, "acc_oreille_clous": 1.6, "acc_oreille_croc": 1.5, "acc_oreille_eclairs": 1.45, "acc_oreille_chaine": 1.35, "acc_oreille_ancres": 1.5, "acc_boucles_perles": 1.4, "acc_boucles_creoles": 1.3,
           "acc_boucles_lunes": 1.4, "acc_boucles_fleurs": 1.4, "acc_boucles_cerises": 1.4, "acc_boucles_papillons": 1.5, "acc_boucles_coeurs": 1.5, "acc_comete_oreilles_f": 1.25, "acc_comete_oreilles_h": 1.35}


def main():
    g = GLB(); stats = {}; off = -np.array([0, 0.625, 0])
    for k, fn in PIECES.items():
        ms = join(fn())
        if k in GRANDES: ms = [grossir(m, GRANDES[k]) for m in ms]
        for m in ms:
            if not k.startswith("dos_"): m.translate(*off)
        stats[k] = sum(m.tris() for m in ms); g.node(k, g.mesh(k, ms))
    g.save(os.path.join(OUT, "avatar_bijoux.glb")); print({k: int(v) for k, v in stats.items()}, "total", int(sum(stats.values())))


if __name__ == "__main__":
    main()
