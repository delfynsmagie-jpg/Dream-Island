"""Saint-Valentin, Carnaval, 14 Juillet, et le grand calendrier de l'Avent : les modeles s'ajoutent a ceux de fetes.py (assets/models/fetes.glb).

python3 tools/art/fetes.py             refait tout fetes.glb, y compris ceux d'ici
python3 tools/art/fetes25.py objets    les cadeaux de ces fetes, a garder toute l'annee : assets/models/meubles_fetes.glb, data/meubles.json
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fetes as F_  # noqa: E402
from fetes import *  # noqa: E402,F403
from fetes import B, Cy, Sp, Tu, Ex, St, La, H, PI, noeud, ring, fleurette, finish, mixc, S, T, Rx, Ry, Rz, merge, Mesh, z2, ROUGE, OR, BLANC, BRUN  # noqa: E402

ROSE, ROSE_C, CORAIL, FRAISE = H("#F58FAE"), H("#FFD3DF"), H("#FF8A7A"), H("#E8506B")
BLEU_F, ROUGE_F, NUIT = H("#3D6FD0"), H("#E5484D"), H("#2B3A78")
CARN = [H("#F4C430"), H("#8F5BD6"), H("#3FBF8A"), H("#F2622E"), H("#3FA3E8"), H("#F06AA8")]


def coeur_pts(k=1.0, n=40, y0=0.0):
    """Le contour d'un coeur, pointe en bas, haut de 1 environ."""
    t = np.linspace(0, 2 * PI, n, endpoint=False); x = 16 * np.sin(t) ** 3; y = 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t); return [(float(a) / 29.0 * k, float(b + 17) / 29.0 * k + y0) for a, b in zip(x, y)][::-1]


def coeur(k, e, zone=0, c=FRAISE, bev=0.02, glow=0.0, M=None):
    m = Ex(coeur_pts(k), e, 0, 0, 0, zone, c, bev, glow=glow)
    if M is not None: m.transform(M)
    return m


def coeur_rond(k, zone=0, c=FRAISE, ep=0.42, glow=0.0, n=34, r=13):
    """Un coeur gonfle, comme un ballon."""
    P = np.array(coeur_pts(1.0, n)); ctr = np.array([0.0, 0.56]); V, Fc = [], []
    for s in (1, -1):
        b = len(V)
        for j in range(r):
            u = j / (r - 1); q = ctr + (P - ctr) * np.sin(u * PI / 2); z = np.cos(u * PI / 2) * ep * 0.5; V += [(x * k, y * k, s * z * k) for x, y in q]
        for j in range(r - 1):
            for i in range(n): a, d = b + j * n + i, b + j * n + (i + 1) % n; Fc += [(a, a + n, d + n), (a, d + n, d)] if s > 0 else [(a, d + n, a + n), (a, d, d + n)]
    m = Mesh(np.array(V), np.array(Fc)); m.recompute_normals(); ce = np.array([0, 0.56 * k, 0])
    if np.mean(np.sum(m.n * (m.v - ce), 1)) < 0: m.f = m.f[:, ::-1]
    m.smooth_normals_by_position(); m.c[:, :3] = c if c is not None else 1.0; m = z2(m, zone, glow); return m


# ------------------------------------------------------------------------------------------------ Saint-Valentin
def rose_(x, y, z, r, c, M=None, riche=False):
    """Une rose vue de dessus : un bouton et des petales qui s'ouvrent. Legere : il y en a des centaines."""
    ms = [Sp(r * 0.40, r * 0.40, r * 0.40, 0, r * 0.16, 0, 0, c * 0.82, 5, 3)]
    for k in range(3 if riche else 2):
        n = 4 + k
        for j in range(n): a = j * 2 * PI / n + k * 0.6; q = r * (0.36 + 0.28 * k); m = Sp(r * (0.36 + 0.10 * k), r * (0.38 - 0.08 * k), r * 0.13, 0, 0, 0, 0, c * (0.90 + 0.09 * k), 5, 3); m.transform(T(np.cos(a) * q, r * (0.12 - 0.07 * k), np.sin(a) * q) @ Ry(90 - np.degrees(a)) @ Rx(16 + 20 * k)); ms.append(m)
    for m in ms:
        if M is not None: m.transform(M)
        m.translate(x, y, z)
    return ms


def grand_coeur():
    """La grande arche en coeur, couverte de roses, avec un banc dessous pour deux."""
    P = np.array(coeur_pts(2.6, 36, 0.02)); ms = [Tu([(x, y, 0) for x, y in P] + [(P[0][0], P[0][1], 0)], 0.075, 0, H("#6FAE68"), 9)]; r = np.random.default_rng(3); cs = [FRAISE, ROSE, H("#FFF1F4"), CORAIL, H("#D93A5E")]
    for j, (x, y) in enumerate(P):
        if y < 0.42: continue
        a = r.uniform(0, 2 * PI); k = r.uniform(0.155, 0.215); ms += rose_(x + r.uniform(-0.05, 0.05), y + r.uniform(-0.04, 0.04), r.uniform(0.02, 0.10), k, cs[j % 5], Rx(74) @ Ry(np.degrees(a)))
        if j % 3 == 0: ms += rose_(x, y, -0.07, k * 0.9, cs[(j + 2) % 5], Rx(-80) @ Ry(np.degrees(a)))
        for q in range(2): m = ellipsoid((0.030, 0.085, 0.012), (0, 0.07, 0), 5, 3, color=H("#5FA85A") if q else H("#8CCB6E")); m.transform(T(x, y, 0) @ Rz(r.uniform(-180, 180)) @ Rx(r.uniform(-50, 50))); ms.append(z2(m))
    ms += [B(1.12, 0.07, 0.38, 0, 0.36, 0.30, 0, H("#FFF1F4"), 0.03, 2), *[B(0.08, 0.36, 0.34, x, 0, 0.30, 0, ROSE, 0.02) for x in (-0.46, 0.46)], coeur(0.24, 0.05, 0, FRAISE, 0.012, 0, T(0, 0.10, 0.44))]
    for s in (-1, 1): ms += [Cy(0.20, 0.26, 0.34, s * 1.16, 0, 0.02, 0, H("#FFF1F4"), 20), Tu(ring(0.255, 22, 0.31), 0.026, 0, ROSE, 7)[0:0] if False else Tu([(s * 1.16 + np.cos(q) * 0.255, 0.31, 0.02 + np.sin(q) * 0.255) for q in np.linspace(0, 2 * PI, 23)], 0.026, 0, ROSE, 7)]; ms += [q for j in range(7) for q in rose_(s * 1.16 + 0.15 * np.cos(j * 0.9), 0.37 + 0.04 * (j % 2), 0.02 + 0.15 * np.sin(j * 0.9), 0.10, cs[(j + (s > 0)) % 5])]
    ms = [m for m in ms if isinstance(m, Mesh)]; return ms + [m.transform(T(0, 2.60, 0.10)) for m in noeud(0, 0, 0, 2.2, 0, FRAISE)]


def couronne_valentin():
    P = coeur_pts(0.52, 30, -0.27); ms = [Tu([(x, y, 0.0) for x, y in P] + [(P[0][0], P[0][1], 0.0)], 0.030, 0, H("#7FBF6E"), 6)]; cs = [FRAISE, ROSE, H("#FFF1F4")]
    for j, (x, y) in enumerate(P[::2]): ms += rose_(x, y, 0.035, 0.058, cs[j % 3], Rx(86) @ Ry(j * 50))
    for j, (x, y) in enumerate(P[1::2]): m = ellipsoid((0.018, 0.050, 0.008), (0, 0.045, 0), 4, 3, color=H("#5FA85A")); m.transform(T(x, y, 0.02) @ Rz(j * 63)); ms.append(z2(m))
    return ms + noeud(0, -0.25, 0.055, 1.0, 0, FRAISE)


def ballon_coeur():
    """Un ballon en coeur, au bout de son ruban, avec un petit poids en forme de cadeau."""
    ms = [coeur_rond(0.52, 1, None, 0.50).transform(T(0, 0.92, 0) @ Rz(6)), Sp(0.024, 0.030, 0.024, -0.045, 0.925, 0, 1, None, 8, 6), Tu([(-0.045, 0.92, 0), (0.03, 0.66, 0.02), (-0.03, 0.40, -0.01), (0, 0.16, 0)], 0.007, 0, BLANC, 5, n=14), B(0.17, 0.13, 0.17, 0, 0, 0, 2, None, 0.012, 2), B(0.18, 0.135, 0.035, 0, 0, 0, 3, None, 0.004), B(0.035, 0.135, 0.18, 0, 0, 0, 3, None, 0.004)]
    return ms + [Sp(0.055, 0.090, 0.018, 0.14, 1.32, 0.150, 0, BLANC, 9, 6, glow=0.4)]


def bouquet_roses():
    ms = [La([(0.028, 0), (0.05, 0.02), (0.20, 0.34), (0.175, 0.36), (0.03, 0.10), (0, 0.10)], 0, 0, 0, 1, None, 18)]; r = np.random.default_rng(6); cs = [FRAISE, H("#D93A5E"), ROSE, H("#FFF1F4")]
    for j in range(9): a = j * 2.4; q = 0.045 + 0.105 * np.sqrt(j / 9.0) * 1.2; ms += rose_(np.cos(a) * q, 0.40 + 0.05 * (1 - q / 0.16), np.sin(a) * q, 0.070, cs[j % 4], Rx(np.sin(a) * 26) @ Rz(-np.cos(a) * 26))
    for j in range(10): a = j * 0.63; m = ellipsoid((0.026, 0.075, 0.010), (0, 0.06, 0), 5, 3, color=H("#6FB765")); m.transform(T(np.cos(a) * 0.15, 0.33, np.sin(a) * 0.15) @ Ry(90 - np.degrees(a)) @ Rx(38)); ms.append(z2(m))
    return [m.transform(Rx(8)) for m in ms] + noeud(0, 0.115, 0.085, 0.95, 2, None)


def enveloppe():
    """Une lettre plantee dans l'herbe, cachetee d'un coeur."""
    ms = [B(0.52, 0.36, 0.030, 0, 0.12, 0, 1, None, 0.008), Ex([(-0.255, 0.475), (0.255, 0.475), (0, 0.27)][::-1], 0.012, 0, 0, 0.018, 0, BLANC, 0.004), coeur(0.13, 0.024, 0, FRAISE, 0.006, 0, T(0, 0.235, 0.032)), Tu([(0, -0.02, -0.01), (0, 0.20, -0.02)], 0.016, 0, BRUN, 6, n=3)]
    ms += [Tu([(s * 0.25, 0.13, 0.017), (0, 0.29, 0.017)], 0.004, 0, H("#E9B8C6"), 4, n=2) for s in (-1, 1)]; return [m.transform(Rx(-10) @ Rz(5)) for m in ms]


def coeur_buis():
    v = H("#5FAE5E"); m = coeur_rond(0.95, 0, v, 0.55, n=40, r=15); m.v = m.v + m.n * (0.022 * np.sin(m.v[:, :1] * 41) * np.sin(m.v[:, 1:2] * 37 + 1) * np.sin(m.v[:, 2:3] * 43)); k = np.clip(m.v[:, 1:2] / 0.95, 0, 1); m.c[:, :3] = mixc(H("#4C9650"), H("#94D47F"), k); m.translate(0, 0.26, 0)
    r = np.random.default_rng(9); ms = [m, Tu([(0, 0, 0), (0, 0.34, 0)], 0.05, 0, BRUN, 8, n=3), Cy(0.17, 0.22, 0.20, 0, 0, 0, 1, None, 20), Tu([(np.cos(q) * 0.215, 0.18, np.sin(q) * 0.215) for q in np.linspace(0, 2 * PI, 21)], 0.020, 2, None, 6)]
    for _ in range(16):
        i = r.integers(0, len(m.v)); p, n = m.v[i], m.n[i]
        if p[1] > 0.45: q = merge(fleurette(0, 0, 0, 0.055, ROSE_C if _ % 2 else BLANC), "objet"); u = np.cross([0, 1, 0], n); u = u / max(np.linalg.norm(u), 1e-6); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = u, n, np.cross(u, n), p; ms.append(q.transform(M))
    return ms


def petit_coeur(): return [coeur_rond(0.155, 1, None, 0.40, 0.55, n=14, r=4).transform(T(0, -0.17, 0))]


# ------------------------------------------------------------------------------------------------ Carnaval
def plume(x, y, z, L, c, rot, w=0.075):
    n = 9; P = [(0, L * j / (n - 1), 0.05 * np.sin(j / (n - 1) * 2.2)) for j in range(n)]; ms = [Tu(P, 0.010, 0, BLANC, 5)]
    for s in (-1, 1): ms.append(Ex([(0, 0.02), (s * w * 0.8, L * 0.30), (s * w, L * 0.62), (s * w * 0.55, L * 0.90), (0, L * 1.02)][::-s], 0.014, 0, 0, 0, 0, c, 0.004))
    for m in ms: m.transform(T(x, y, z) @ Rz(rot))
    return ms


def masque_forme(k, c1, c2, c3, ep=0.12):
    """Un loup de carnaval : deux yeux en amande, un nez, des paillettes et des plumes."""
    top = [(-0.50, 0.10), (-0.46, 0.24), (-0.30, 0.30), (-0.12, 0.25), (0, 0.20), (0.12, 0.25), (0.30, 0.30), (0.46, 0.24), (0.50, 0.10)]; bas = [(0.44, -0.06), (0.30, -0.15), (0.14, -0.10), (0.05, -0.06), (0, -0.16), (-0.05, -0.06), (-0.14, -0.10), (-0.30, -0.15), (-0.44, -0.06)]
    ms = [Ex(top[::-1] + bas[::-1], ep, 0, 0, 0, 0, c1, 0.03)]
    for s in (-1, 1): ms += [Sp(0.125, 0.070, 0.04, s * 0.235, 0.075, ep * 0.5, 0, c2, 18, 10), Sp(0.098, 0.050, 0.04, s * 0.235, 0.072, ep * 0.5 + 0.012, 0, H("#1F1838"), 16, 9), Sp(0.026, 0.026, 0.02, s * 0.235 + 0.03, 0.090, ep * 0.5 + 0.045, 0, BLANC, 8, 6, glow=0.6)]
    ms += [Sp(0.020, 0.020, 0.012, x, y, ep * 0.5 + 0.006, 0, c3, 7, 5, glow=0.35) for x, y in ((-0.42, 0.12), (-0.38, 0.215), (-0.25, 0.245), (-0.11, 0.195), (0, 0.13), (0.11, 0.195), (0.25, 0.245), (0.38, 0.215), (0.42, 0.12), (-0.34, -0.085), (0.34, -0.085))] + [St(0.055, 0, 0.215, ep * 0.5 + 0.02, 0, c3, 0.03, glow=0.4)]
    return [m.transform(S(k, k, k)) for m in ms]


def grand_masque():
    """Le grand masque de la place, sur son estrade ronde, avec une gerbe de plumes et deux tambours."""
    ms = [Cy(1.05, 1.12, 0.24, 0, 0, 0, 0, H("#8F5BD6"), 40), Cy(0.96, 1.0, 0.07, 0, 0.24, 0, 0, H("#FFE8A8"), 40)]
    for j in range(16): a = j * PI / 8; ms.append(Ex([(-0.19, 0), (0.19, 0), (0, -0.17)][::-1], 0.02, 0, 0, 0, 0, CARN[j % 6], 0.004).transform(T(np.sin(a) * 1.10, 0.235, np.cos(a) * 1.10) @ Ry(np.degrees(a))))
    ms += [Tu([(0, 0.28, -0.05), (0, 1.35, -0.05)], 0.06, 0, H("#E0A93A"), 10, n=4)]; ms += [m.transform(T(0, 1.42, 0)) for m in masque_forme(1.75, H("#F4C430"), BLANC, H("#F06AA8"), 0.10)]
    for j in range(9): u = (j - 4) / 4.0; ms += [m.transform(T(0, 1.72, -0.06)) for m in plume(u * 0.72, 0.10 - abs(u) * 0.10, 0, 0.95 - 0.28 * abs(u), CARN[j % 6], -u * 46, 0.12)]
    ms.append(Tu([(0.36 * np.sin(q), 1.10 - 0.20 * np.cos(q), 0.03) for q in np.linspace(-1.1, 1.1, 15)], 0.055, 0, ROUGE, 9))
    for s in (-1, 1): ms += [m.transform(T(s * 0.66, 0.30, 0.42) @ S(1.0, 1.0, 1.0)) for m in tambour()]
    return ms


def couronne_carnaval():
    ms = [m.transform(T(0, -0.02, 0.02)) for m in masque_forme(0.62, H("#8F5BD6"), H("#F4C430"), H("#FFE8A8"), 0.07)]
    for j in range(5): u = (j - 2) / 2.0; ms += [m.transform(T(0, 0.12, -0.01)) for m in plume(u * 0.20, 0.0, 0, 0.30 - 0.05 * abs(u), CARN[(j * 2) % 6], -u * 40, 0.045)]
    for s in (-1, 1):
        for j in range(3): ms.append(Tu([(s * 0.28, 0.0, 0), (s * (0.31 + 0.02 * j), -0.15, 0.03), (s * (0.26 + 0.05 * j), -0.30 - 0.04 * j, 0.0)], 0.012, 0, CARN[j + (3 if s > 0 else 0)], 5, n=12))
    return ms


def ballons():
    ms = [B(0.18, 0.13, 0.18, 0, 0, 0, 2, None, 0.012, 2)]
    for j, (x, y, z, zn, c) in enumerate(((-0.17, 1.15, 0.02, 1, None), (0.16, 1.26, -0.05, 2, None), (0.02, 1.42, 0.07, 3, None))): ms += [Sp(0.175, 0.205, 0.175, x, y, z, zn, c, 18, 13), La([(0.026, 0), (0.008, 0.03)], x, y - 0.225, z, zn, c, 7), Sp(0.030, 0.055, 0.012, x + 0.075, y + 0.075, z + 0.135, 0, BLANC, 8, 6, glow=0.4), Tu([(x, y - 0.22, z), (x * 0.5 + 0.03, 0.62, z * 0.5), (0, 0.13, 0)], 0.006, 0, BLANC, 5, n=12)]
    return ms


def confettis():
    r = np.random.default_rng(14); ms = []
    for j in range(46): a, q = r.uniform(0, 2 * PI), 0.52 * np.sqrt(r.uniform()); m = Cy(0.026, 0.026, 0.006, 0, 0, 0, 0, CARN[j % 6], 7) if j % 3 else B(0.055, 0.006, 0.026, 0, 0, 0, 0, CARN[j % 6], 0.001); m.transform(T(np.cos(a) * q, 0.022 + r.uniform(0, 0.012), np.sin(a) * q) @ Ry(r.uniform(0, 360)) @ Rx(r.uniform(-14, 14))); ms.append(m)
    for j in range(3): x, z = r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25); ms.append(Tu([(x + 0.075 * np.cos(q) + q * 0.022, 0.085 + 0.055 * np.sin(q), z + 0.02 * q) for q in np.linspace(0, 5 * PI, 40)], 0.010, 0, CARN[j * 2], 4))
    return ms


def tambour():
    ms = [Cy(0.24, 0.24, 0.30, 0, 0.03, 0, 1, None, 28), Cy(0.225, 0.225, 0.012, 0, 0.330, 0, 0, H("#FFF6E0"), 28)] + [Tu([(np.cos(q) * 0.245, y, np.sin(q) * 0.245) for q in np.linspace(0, 2 * PI, 29)], 0.022, 0, OR, 7) for y in (0.05, 0.325)]
    for j in range(12): a, b = j * PI / 6, (j + 1) * PI / 6; ms.append(Tu([(np.cos(a) * 0.250, 0.06, np.sin(a) * 0.250), (np.cos(b) * 0.250, 0.315, np.sin(b) * 0.250)] if j % 2 else [(np.cos(a) * 0.250, 0.315, np.sin(a) * 0.250), (np.cos(b) * 0.250, 0.06, np.sin(b) * 0.250)], 0.008, 0, BLANC, 5, n=2))
    for s in (-1, 1): ms += [Tu([(s * 0.03, 0.350, 0.12), (s * 0.13, 0.362, -0.14)], 0.012, 0, BRUN, 6, n=2), Sp(0.024, 0.024, 0.024, s * 0.03, 0.354, 0.13, 0, H("#FFE3B0"), 8, 6)]
    return ms


def beignets():
    """Une pyramide de beignets, sur une assiette. Le sucre tombe a cote, c'est prevu."""
    ms = [La([(0, 0.0), (0.12, 0.0), (0.27, 0.05), (0.28, 0.065), (0.12, 0.028), (0, 0.028)], 0, 0.0, 0, 1, None, 28)]; r = np.random.default_rng(5); P = [(0.13 * np.cos(a), 0.085, 0.13 * np.sin(a)) for a in np.arange(6) * PI / 3] + [(0.0, 0.085, 0)] + [(0.075 * np.cos(a), 0.185, 0.075 * np.sin(a)) for a in np.arange(3) * 2 * PI / 3 + 0.5] + [(0, 0.285, 0)]
    for x, y, z in P: ms += [Sp(0.080, 0.062, 0.080, x, y, z, 0, H("#D9924A"), 13, 9), Sp(0.066, 0.040, 0.066, x, y + 0.026, z, 0, H("#F1BE7C"), 12, 7)] + [Sp(0.008, 0.005, 0.008, x + r.uniform(-0.045, 0.045), y + 0.062, z + r.uniform(-0.045, 0.045), 0, BLANC, 5, 4) for _ in range(5)]
    return ms


# ------------------------------------------------------------------------------------------------ 14 Juillet
def cocarde3(k, ep=0.03):
    return [Cy(0.50 * k, 0.50 * k, ep, 0, 0, 0, 0, ROUGE_F, 34, M=Rx(90)), Cy(0.35 * k, 0.35 * k, ep * 1.25, 0, 0, 0, 0, BLANC, 30, M=Rx(90)), Cy(0.19 * k, 0.19 * k, ep * 1.5, 0, 0, 0, 0, BLEU_F, 26, M=Rx(90))]


def lampion(x, y, z, r, zone=1, c=None, glow=0.7, kk=0.9):
    ms = [La([(r * 0.30, -r * kk), (r * 0.72, -r * 0.62), (r, 0), (r * 0.72, r * 0.62), (r * 0.30, r * kk)], x, y, z, zone, c, 13, glow=glow)] + [Cy(r * 0.34, r * 0.34, r * 0.14, x, y + q, z, 0, H("#3A3048"), 12) for q in (-r * kk - r * 0.12, r * kk - r * 0.02)]
    return ms + [Tu([(x + np.cos(a) * rr_, y + q, z + np.sin(a) * rr_) for a in np.linspace(0, 2 * PI, 14)], r * 0.028, 0, BLANC, 3) for q, rr_ in ((-r * 0.42, r * 0.86), (0, r * 1.005), (r * 0.42, r * 0.86))]


def grand_bal():
    """Le mat du bal : une piste ronde, un mat enrubanne, trois couronnes de lampions et une cocarde."""
    ms = [Cy(1.10, 1.16, 0.12, 0, 0, 0, 0, H("#E7C08A"), 40), Tu([(np.cos(q) * 1.12, 0.11, np.sin(q) * 1.12) for q in np.linspace(0, 2 * PI, 49)], 0.040, 0, BLANC, 7)]
    ms += [B(0.012, 0.006, 2.0 * np.sqrt(max(0.0, 1.05 ** 2 - x * x)), x, 0.119, 0, 0, H("#B98A54"), 0.001) for x in np.linspace(-0.9, 0.9, 9)]; ms.append(Tu([(0, 0.1, 0), (0, 3.35, 0)], 0.055, 0, BLANC, 12, n=4))
    for j in range(3): ms.append(Tu([(np.cos(q * 1.0 + j * 2 * PI / 3) * 0.064, 0.15 + 3.1 * q / (9 * PI), np.sin(q * 1.0 + j * 2 * PI / 3) * 0.064) for q in np.linspace(0, 9 * PI, 110)], 0.020, 0, (BLEU_F, BLANC, ROUGE_F)[j], 5))
    for y, R_, n in ((3.05, 0.42, 6), (2.45, 0.78, 9)):
        ms.append(Tu([(np.cos(q) * R_, y, np.sin(q) * R_) for q in np.linspace(0, 2 * PI, 41)], 0.018, 0, H("#6A4A34"), 6)); ms += [Tu([(np.cos(q) * R_, y, np.sin(q) * R_), (0, y + 0.22, 0)], 0.010, 0, H("#6A4A34"), 5, n=3) for q in np.arange(4) * PI / 2]
        for j in range(n): q = j * 2 * PI / n; ms.append(Tu([(np.cos(q) * R_, y, np.sin(q) * R_), (np.cos(q) * R_, y - 0.13, np.sin(q) * R_)], 0.006, 0, BLANC, 4, n=2)); ms += lampion(np.cos(q) * R_, y - 0.30, np.sin(q) * R_, 0.135, 0, (BLEU_F, H("#FFF6E8"), ROUGE_F)[j % 3], 0.85)
    ms += [m.transform(T(0, 3.52, 0.0)) for m in cocarde3(0.52, 0.06)] + [m.transform(T(0, 1.55, 0.085)) for m in cocarde3(0.42, 0.03)]
    for s in (-1, 1): ms += [Ex([(0, 0), (s * 0.055, 0), (s * 0.085, -0.34), (s * 0.045, -0.30), (0.0, -0.34)][::s], 0.012, 0, 0, 0, 0, (BLEU_F if s < 0 else ROUGE_F), 0.003).transform(T(s * 0.02, 1.42, 0.085) @ Rz(s * 12))]
    return ms


def couronne_juillet():
    ms = [m.transform(T(0, 0.04, 0.03)) for m in cocarde3(0.42, 0.030)]
    for j in range(22): a = j * 2 * PI / 22; ms.append(Ex([(-0.030, 0), (0.030, 0), (0.024, 0.062), (-0.024, 0.062)], 0.014, 0, 0, 0, 0, (BLEU_F, BLANC, ROUGE_F)[j % 3], 0.003).transform(T(np.cos(a) * 0.205, 0.04 + np.sin(a) * 0.205, 0.012) @ Rz(np.degrees(a) - 90)))
    for s, c in ((-1, BLEU_F), (0, BLANC), (1, ROUGE_F)): ms.append(Ex([(-0.032, 0), (0.032, 0), (0.036, -0.27), (0, -0.23), (-0.036, -0.27)][::-1], 0.012, 0, 0, 0, 0, c, 0.003).transform(T(s * 0.045, -0.13, 0.012) @ Rz(s * 14)))
    return ms


def lampion_pied(): return [Cy(0.10, 0.13, 0.05, 0, 0, 0, 0, H("#6A4A34"), 16), Tu([(0, 0.04, 0), (0, 0.98, 0), (0.05, 1.10, 0), (0.17, 1.12, 0), (0.21, 1.06, 0)], 0.018, 0, H("#6A4A34"), 7, n=16), Tu([(0.21, 1.06, 0), (0.21, 0.99, 0)], 0.006, 0, BLANC, 4, n=2)] + lampion(0.21, 0.80, 0, 0.165, 1, None, 0.85)


def drapeaux():
    ms = [Cy(0.13, 0.10, 0.22, 0, 0, 0, 1, None, 20), Tu([(np.cos(q) * 0.132, 0.215, np.sin(q) * 0.132) for q in np.linspace(0, 2 * PI, 21)], 0.016, 0, BLANC, 6)]
    for j in range(5):
        a = j * 2 * PI / 5 + 0.3; t = 17 + 5 * (j % 2); M = T(0, 0.10, 0) @ Ry(np.degrees(a)) @ Rz(-t); ms += [m.transform(M) for m in [Tu([(0, 0, 0), (0, 0.66 + 0.05 * (j % 3), 0)], 0.009, 0, H("#B98A54"), 5, n=2), Sp(0.017, 0.017, 0.017, 0, 0.67 + 0.05 * (j % 3), 0, 0, OR, 7, 5)]]
        for q, c in enumerate((BLEU_F, BLANC, ROUGE_F)): ms.append(B(0.076, 0.15, 0.010, 0.046 + 0.076 * q, 0.48 + 0.05 * (j % 3), 0.008 * np.sin(q * 1.7), 0, c, 0.002).transform(M))
    return ms


def fusees():
    """La caisse du grand feu d'artifice : quatre fusees, et une meche qui n'est pas allumee."""
    ms = [B(0.62, 0.24, 0.34, 0, 0, 0, 0, H("#C08C54"), 0.014, 2), B(0.64, 0.035, 0.36, 0, 0.215, 0, 0, H("#9C6B3A"), 0.008), St(0.075, 0, 0.115, 0.180, 0, OR, 0.016)]
    for j, (x, z, h, c) in enumerate(((-0.20, 0.04, 0.60, ROUGE_F), (-0.06, -0.06, 0.74, BLEU_F), (0.09, 0.05, 0.66, H("#F6C64B")), (0.21, -0.05, 0.56, ROUGE_F))): ms += [Tu([(x, 0.2, z), (x, h - 0.05, z)], 0.010, 0, H("#D9B27A"), 5, n=2), Cy(0.048, 0.048, 0.22, x, h - 0.12, z, 0, c, 14), Cy(0.050, 0.050, 0.035, x, h - 0.05, z, 0, BLANC, 14), La([(0.062, 0), (0, 0.12)], x, h + 0.10, z, 0, H("#F6C64B") if j % 2 else BLANC, 12)]
    return ms + [Tu([(0.31, 0.10, 0.10), (0.42, 0.06, 0.16), (0.46, 0.02, 0.26), (0.56, 0.02, 0.30)], 0.010, 0, BLANC, 5, n=14)]


def table_fete():
    ms = [Cy(0.36, 0.36, 0.035, 0, 0.55, 0, 0, BLANC, 28), Tu([(0, 0, 0), (0, 0.55, 0)], 0.035, 0, H("#6A4A34"), 9, n=3), Cy(0.17, 0.20, 0.04, 0, 0, 0, 0, H("#6A4A34"), 18)]; n, k = 57, 5; V, C = [], []
    for i in range(n):
        q = i / (n - 1) * 2 * PI
        for j in range(k): u = j / (k - 1); r = 0.375 + 0.045 * u + 0.022 * u * np.sin(q * 9); V.append((np.cos(q) * r, 0.592 - 0.20 * u, np.sin(q) * r)); C.append(ROUGE_F if (int(q / (2 * PI) * 28 + 1e-6) + j) % 2 else BLANC)
    m = Mesh(np.array(V), F_.grid_faces(n, k) if hasattr(F_, "grid_faces") else grid_faces_(n, k)); m.recompute_normals()
    if np.mean(np.sum(m.n * (m.v * np.array([1, 0, 1])), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); ms.append(z2(m)); ms.append(Cy(0.374, 0.374, 0.010, 0, 0.588, 0, 0, H("#FFF1EC"), 28))
    mel = Sp(0.135, 0.105, 0.105, -0.13, 0.685, -0.06, 0, H("#4FA35A"), 18, 12); ms.append(mel)
    for j, (x, z, a) in enumerate(((0.10, 0.10, 20), (0.17, -0.08, 70), (-0.05, 0.18, -30))): ms += [Ex([(-0.10, 0), (0.10, 0), (0, 0.13)], 0.030, 0, 0, 0, 0, H("#F2566A"), 0.004).transform(T(x, 0.625, z) @ Ry(a) @ Rx(-70)), Tu([(-0.10, 0, 0), (0.10, 0, 0)], 0.018, 0, H("#4FA35A"), 6, n=2).transform(T(x, 0.625, z) @ Ry(a) @ Rx(-70))]
    return ms


def grid_faces_(n, k):
    from meshlib import grid_faces
    return grid_faces(n, k)


# ------------------------------------------------------------------------------------------------ l'Avent
def calendrier_avent():
    """Une petite maison de bois a vingt-quatre portes, sous un toit de neige. Les portes sont posees a part, par le jeu."""
    b1, b2 = H("#B9733F"), H("#8E5430"); ms = [B(1.72, 1.36, 0.26, 0, 0.16, 0, 0, b1, 0.02), Ex([(-0.95, 1.50), (0.95, 1.50), (0, 2.16)], 0.28, 0, 0, 0, 0, b1, 0.012), B(1.86, 0.16, 0.34, 0, 0, 0, 0, b2, 0.02)]
    for s in (-1, 1):
        L = np.hypot(1.08, 0.75); a = np.degrees(np.arctan2(0.75, 1.08)); ms += [B(L, 0.075, 0.46, 0, 0, 0, 0, H("#C9443E"), 0.02).transform(T(s * 0.53, 1.80, 0) @ Rz(-s * a)), B(L * 1.01, 0.080, 0.48, 0, 0.062, 0, 0, BLANC, 0.035, 2).transform(T(s * 0.53, 1.80, 0) @ Rz(-s * a))]
        ms += [Sp(0.055, 0.075 + 0.05 * (j % 3), 0.05, s * (0.14 + 0.16 * j), 2.05 - 0.111 * j - 0.03, 0.235, 0, H("#EAF6FF"), 8, 6) for j in range(6)]
        ms += [Tu([(s * 0.88, 0.16, 0.10), (s * 0.88, 1.50, 0.10)], 0.050, 0, b2, 9, n=3), Sp(0.14, 0.055, 0.12, s * 0.70, 0.165, 0.18, 0, BLANC, 12, 7)]
    ms += [St(0.17, 0, 1.86, 0.17, 0, OR, 0.05, glow=0.7), B(0.30, 0.40, 0.24, -0.52, 1.94, -0.02, 0, H("#A4583A"), 0.015), B(0.35, 0.075, 0.29, -0.52, 2.32, -0.02, 0, BLANC, 0.03, 2)] + noeud(0, 1.55, 0.175, 1.7, 0, ROUGE)
    for j in range(13): x = -0.80 + 1.60 * j / 12; ms.append(Sp(0.034, 0.042, 0.034, x, 1.475 - 0.03 * np.sin(j * PI / 2) ** 2, 0.155, 0, (ROUGE, OR, H("#5ED07A"), H("#5AA8FF"))[j % 4], 8, 6, glow=0.95))
    return ms


def porte_avent():
    """Une petite porte, charniere a gauche : zone 1 pour sa couleur."""
    return [B(0.235, 0.255, 0.022, 0.1175, 0, 0.011, 1, None, 0.006), B(0.185, 0.205, 0.008, 0.1175, 0.025, 0.024, 2, None, 0.004), Sp(0.014, 0.014, 0.014, 0.200, 0.128, 0.032, 0, OR, 7, 5, glow=0.4)]


def case_avent():
    """Ce que l'on voit derriere une porte ouverte : le noir du bois, et une petite etoile."""
    return [B(0.222, 0.242, 0.006, 0.1175, 0.006, 0.004, 0, H("#4A2C20"), 0.002), St(0.052, 0.1175, 0.128, 0.012, 0, OR, 0.010, glow=0.8)]


PLUS = {
    "couronne_valentin": couronne_valentin, "grand_coeur": grand_coeur, "ballon_coeur": ballon_coeur, "bouquet_roses": bouquet_roses, "enveloppe": enveloppe, "coeur_buis": coeur_buis, "petit_coeur": petit_coeur,
    "couronne_carnaval": couronne_carnaval, "grand_masque": grand_masque, "ballons": ballons, "confettis": confettis, "tambour": tambour, "beignets": beignets,
    "couronne_juillet": couronne_juillet, "grand_bal": grand_bal, "lampion_pied": lampion_pied, "drapeaux": drapeaux, "fusees": fusees, "table_fete": table_fete, "calendrier_avent": calendrier_avent, "porte_avent": porte_avent, "case_avent": case_avent,
}
MUR_PLUS = ("couronne_valentin", "couronne_carnaval", "couronne_juillet", "petit_coeur", "porte_avent", "case_avent")


# ------------------------------------------------------------------------------------------------ les cadeaux
def lampe_coeur(): return [Cy(0.13, 0.15, 0.035, zone=2, seg=24), Tu([(0, 0.03, 0), (0, 0.13, 0)], 0.022, 2, None, 9, n=3), coeur_rond(0.36, 1, None, 0.52, 0.80).transform(T(0, 0.12, 0))] + noeud(0, 0.135, 0.06, 0.8, 2, None)


def masque_mural():
    ms = [m.transform(T(0, 0.06, 0.05)) for m in masque_forme(0.78, H("#FFFFFF"), H("#F4C430"), H("#FFE8A8"), 0.08)]; ms[0].uv2[:, 0] = 1; ms[0].c[:, :3] = 1.0
    for j in range(7): u = (j - 3) / 3.0; q = plume(u * 0.27, 0.0, 0, 0.42 - 0.08 * abs(u), H("#FFFFFF"), -u * 44, 0.055); ms += [m.transform(T(0, 0.24, 0.035)) for m in q]; [setattr(m, "uv2", np.stack([np.full(len(m.v), 2.0 if j % 2 else 3.0), m.uv2[:, 1]], 1).astype(np.float32)) for m in q[1:]]
    return ms


def lampion_bal(): return [Cy(0.12, 0.15, 0.05, zone=3, seg=20), Tu([(0, 0.04, 0), (0, 1.12, 0), (0.05, 1.24, 0), (0.18, 1.27, 0), (0.24, 1.20, 0)], 0.020, 3, None, 8, n=18), Tu([(0.24, 1.20, 0), (0.24, 1.12, 0)], 0.006, 0, BLANC, 4, n=2)] + lampion(0.24, 0.92, 0, 0.185, 1, None, 0.85) + [Tu([(0.24 + 0.022 * np.cos(q * 1.3 + j * 2.1), 0.70 - 0.14 * q / PI * 0.5, 0.022 * np.sin(q * 1.3 + j * 2.1)) for q in np.linspace(0, PI, 9)], 0.009, 2, None, 5) for j in range(3)]


def boule_neige():
    """La boule a neige du vingt-quatre decembre : toute l'ile tient dedans."""
    ms = [La([(0.20, 0), (0.235, 0.02), (0.215, 0.10), (0.17, 0.13), (0, 0.13)], 0, 0, 0, 1, None, 30), Tu([(np.cos(q) * 0.222, 0.055, np.sin(q) * 0.222) for q in np.linspace(0, 2 * PI, 33)], 0.012, 0, OR, 7), B(0.16, 0.045, 0.012, 0, 0.032, 0.226, 0, OR, 0.004)]
    ms += [Sp(0.155, 0.045, 0.155, 0, 0.135, 0, 0, BLANC, 22, 9)]
    for x, z, h in ((-0.075, -0.045, 0.16), (0.095, -0.05, 0.12), (0.02, -0.095, 0.13)): ms += [La([(0.052 * h / 0.16, 0), (0.030 * h / 0.16, h * 0.42), (0.040 * h / 0.16, h * 0.42), (0.018 * h / 0.16, h * 0.74), (0.026 * h / 0.16, h * 0.74), (0, h)], x, 0.155, z, 0, H("#3E8A5A"), 9), Sp(0.012, 0.014, 0.012, x, 0.155 + h, z, 0, BLANC, 6, 5)]
    ms += [B(0.075, 0.055, 0.065, 0.005, 0.155, 0.035, 0, H("#E9C9A0"), 0.005), Ex([(-0.052, 0.0), (0.052, 0.0), (0, 0.050)], 0.080, 0.005, 0.208, 0.035, 0, H("#D9534A"), 0.004), Ex([(-0.054, 0.006), (0.054, 0.006), (0, 0.058)], 0.070, 0.005, 0.210, 0.035, 0, BLANC, 0.004), B(0.018, 0.030, 0.004, 0.005, 0.156, 0.069, 0, H("#8A5230"), 0.001), B(0.014, 0.014, 0.004, 0.029, 0.176, 0.069, 0, H("#FFE28A"), 0.001, glow=1.0)]
    return ms + [Sp(0.0065, 0.0065, 0.0065, x, y, z, 0, BLANC, 5, 4, glow=0.6) for x, y, z in [(0.135 * np.sin(j * 2.4) * (0.35 + 0.6 * ((j * 0.618) % 1)), 0.22 + 0.17 * ((j * 0.37) % 1), 0.135 * np.cos(j * 2.4) * (0.35 + 0.6 * ((j * 0.618) % 1))) for j in range(26)]]


OBJ = {
    "lampe_coeur": (lampe_coeur, "Lampe cœur", "f", "lumiere", "partout", [["#FF7F9E", "#FFF1F4", "#FFD166"], ["#FF8A5C", "#FFF1D6", "#FFD166"], ["#B98CFF", "#FFF1FF", "#FFD166"], ["#5FC7E8", "#F1FBFF", "#FFD166"]], "Elle s'allume toute seule quand on pense à quelqu'un. Ou quand on touche le bouton.", dict(petit=True, lum=[0, 0.34, 0, 0.9, 3.6, "#ffb0c4"])),
    "masque_mural": (masque_mural, "Masque de carnaval", "m", "deco", "mur", [["#8F5BD6", "#F4C430", "#3FBF8A"], ["#3FBF8A", "#F06AA8", "#F4C430"], ["#E0453F", "#F4C430", "#3FA3E8"], ["#2B3A78", "#C9D3E6", "#F4C430"]], "Personne ne te reconnaîtra. Sauf ta mère, le facteur, et tout le village.", dict()),
    "lampion_bal": (lampion_bal, "Lampion du bal", "m", "lumiere", "partout", [["#E5484D", "#3D6FD0", "#6A4A34"], ["#3D6FD0", "#E5484D", "#6A4A34"], ["#FFF1D6", "#E5484D", "#6A4A34"], ["#F6C64B", "#E5484D", "#6A4A34"]], "Il a vu danser tout le village. Il ne dira pas qui a marché sur les pieds de qui.", dict(lum=[0.24, 0.92, 0, 1.0, 4.2, "#ffd9a8"])),
    "boule_neige": (boule_neige, "Boule à neige de l'île", "f", "deco", "partout", [["#C9443E", "#F6C64B", "#FFFFFF"], ["#3E8A5A", "#F6C64B", "#FFFFFF"], ["#3D6FD0", "#F6C64B", "#FFFFFF"], ["#8A5230", "#F6C64B", "#FFFFFF"]], "Toute l'île tient dedans. Si tu la secoues, ne t'étonne pas s'il neige.", dict(petit=True, magie=[["bocal", 0, 0.275, 0, 0.185, "#EAF8FF", "#FFFFFF"]])),
}


def objets():
    from nouveautes import semer, measure
    from meshlib import save_static
    from meubles import finish as fin_
    p = os.path.join(F_.ROOT if hasattr(F_, "ROOT") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."), "data", "meubles.json"); base = json.load(open(p, encoding="utf-8")); Q, pose_ = base["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in OBJ.items():
        semer(k); m = fin_(fn(), wall=True) if lieu == "mur" else fin_(fn()); pose_[k] = m; t, h = measure(m); d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="fetes", taille=[max(0.12, x) for x in t], h=h, prix=0, niv=1, recette={}, desc=desc, var=var, exclu=True); d.update(ex); Q[k] = d
    print(save_static(os.path.join(os.path.dirname(p), "..", "assets", "models", "meubles_fetes.glb"), pose_)); json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(Q), "meubles")


if __name__ == "__main__" and "objets" in sys.argv:
    objets()
