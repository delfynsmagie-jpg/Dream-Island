"""Decorations des fetes de la vraie vie (Noel, Halloween, Paques) : assets/models/fetes.glb et data/fetes.json.

Elles ne vont ni dans le sac ni dans la partie : scripts/systemes/decorations.gd les pose le temps de la fete et les
retire ensuite. UV2.x = zone de couleur (1 A, 2 B, 3 C), UV2.y = lumiere. Les ailes de chauve-souris ont la matiere « aile ».
Usage : python tools/art/fetes.py
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, blossom, finish, v_  # noqa: E402
from avant_toits import meshes  # noqa: E402

H = hexc
PI = np.pi
R = np.random.default_rng(12)
SAPIN, SAPIN_L = H("#2E7A52"), H("#58A868")
ROUGE, OR, BLANC = H("#E0453F"), H("#F6C64B"), H("#FFFDF6")
BRUN = H("#7A5238")


def ring(r, n=24, y=0.0, z=None, a0=0.0):
    t = np.linspace(0, 2 * PI, n + 1) + a0; return [(np.cos(a) * r, y + (np.sin(a) * r if z is not None else 0), z if z is not None else np.sin(a) * r) for a in t]


def noeud(x, y, z, k=1.0, zone=0, c=ROUGE, tails=True, M=None):
    """Ruban noue : deux boucles, un coeur, deux pans."""
    ms = []
    for s in (1, -1):
        ms.append(Sp(0.075, 0.048, 0.026, s * 0.072, 0.014, 0, zone, c, 9, 5)); ms.append(Sp(0.040, 0.022, 0.028, s * 0.082, 0.014, 0.003, zone, None if c is None else c * 0.72, 7, 4))
        if tails: ms.append(Ex([(0, 0), (s * 0.030, -0.004), (s * 0.095, -0.135), (s * 0.062, -0.122), (s * 0.044, -0.146)][::s], 0.012, 0, 0, 0, zone, c, 0.003))
    ms.append(Sp(0.026, 0.028, 0.030, 0, 0.010, 0.006, zone, c, 7, 4))
    for m in ms:
        m.transform(S(k, k, k))
        if M is not None: m.transform(M)
        m.translate(x, y, z)
    return ms


def aiguilles(r, tube, n, dark, light, z0=0.0, stretch=1.0):
    """Couronne touffue : de petites feuilles pointues tout autour d'un anneau, tournees vers l'exterieur."""
    ms = [Tu(ring(r, 18, 0, z0), tube * 0.80, 0, dark * 0.8, 5)]
    for i in range(n):
        a = i * 2 * PI / n + R.uniform(-0.05, 0.05); b = R.uniform(-1.5, 1.5); k = R.uniform(0.85, 1.25) * stretch; c = mixc(dark, light, np.array([R.uniform()]))[0]
        m = ellipsoid((0.022, tube * 1.05 * k, 0.014), (0, tube * 0.8 * k, 0), 4, 3, color=c); m.transform(Rz(R.uniform(-38, 38)) @ Rx(np.degrees(b) * 0.52)); m.transform(T(np.cos(a) * r, np.sin(a) * r, z0) @ Rz(np.degrees(a) - 90 + R.uniform(-25, 25))); ms.append(z2(m))
    return ms


# --------------------------------------------------------------------------- communs
def ampoule():
    """Une ampoule de guirlande : elle prend la couleur de l'exemplaire (zone 1)."""
    return [La([(0, -0.105), (0.038, -0.066), (0.030, -0.022), (0, 0.0)], 0, 0, 0, 1, BLANC, 6, glow=1.0)]


def fanion():
    return [Ex([(-0.13, 0), (0.13, 0), (0, -0.27)][::-1], 0.012, 0, 0, 0, 1, None, 0.003), Ex([(-0.135, -0.012), (0.135, -0.012), (0.135, 0.018), (-0.135, 0.018)], 0.016, 0, 0, 0, 0, BLANC, 0.003)]


# --------------------------------------------------------------------------- Noel
def couronne_noel():
    ms = aiguilles(0.215, 0.062, 60, SAPIN, SAPIN_L)
    for i in range(7): a = PI * 0.5 + (i - 3) * 0.62 + PI; ms.append(Sp(0.027, 0.027, 0.027, np.cos(a) * 0.215 + R.uniform(-0.02, 0.02), np.sin(a) * 0.215, 0.066, 0, ROUGE if i % 2 else OR, 7, 4))
    return ms + noeud(0, 0.235, 0.075, 1.25)


def boule():
    return [Sp(0.085, 0.085, 0.085, 0, 0, 0, 1, None, 14, 10), Cy(0.024, 0.020, 0.030, 0, 0.076, 0, 0, OR, 8), Sp(0.022, 0.014, 0.010, -0.034, 0.040, 0.066, 0, BLANC, 7, 4)]


def etoile_sapin():
    return [St(0.27, 0, 0.18, 0, 0, OR, 0.10, glow=0.9), Cy(0.05, 0.03, 0.10, 0, -0.10, 0, 0, OR, 8)]


def paquet(w, h, d, kind):
    ms = [B(w, h, d, 0, 0, 0, 1, None, 0.014, 2), B(w * 1.06, h * 0.22, d * 1.06, 0, h * 0.80, 0, 1, None, 0.012, 2)]
    if kind == 0: ms += [B(w * 0.16, h * 1.035, d * 1.075, 0, 0, 0, 2, None, 0.004), B(w * 1.075, h * 1.035, d * 0.16, 0, 0, 0, 2, None, 0.004)]
    elif kind == 1: ms += [B(w * 1.075, h * 1.035, d * 0.18, 0, 0, 0, 2, None, 0.004)]
    else:
        ms += [B(w * 0.18, h * 1.035, d * 1.075, 0, 0, 0, 2, None, 0.004)]
        for x in (-0.28, 0.28):
            for y in (0.25, 0.55): ms.append(St(0.045, x * w, y * h, d * 0.505, 0, BLANC, 0.012))
    return ms + noeud(0, h * 1.05, 0, 1.15 * max(w, d) / 0.42, 2, None, False, Rx(-62))


def sucre():
    """Sucre d'orge geant : les rayures tournent autour du baton."""
    P = [(0, 0, 0), (0, 0.45, 0), (0, 0.82, 0)] + [(0.15 - np.cos(a) * 0.15, 0.82 + np.sin(a) * 0.15, 0) for a in np.linspace(0.3, PI * 1.02, 9)] + [(0.30, 0.76, 0)]; m = sweep(P, 0.050, 14, color=BLANC, n=54)
    Q = np.array(P); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; ax = np.array([Q[np.argmin(np.linalg.norm(Q - v, axis=1))] for v in m.v]); t = np.interp(np.argmin(np.linalg.norm(Q[None] - m.v[:, None], axis=2), 1), range(len(Q)), L); t = np.where(m.v[:, 1] < 0.80, np.where(m.v[:, 0] < 0.10, m.v[:, 1], t), t); a = np.arctan2(m.v[:, 2], np.where(m.v[:, 1] < 0.80, m.v[:, 0] - np.round(m.v[:, 0] / 0.30) * 0.30, m.v[:, 0] - ax[:, 0]))
    s = np.sin(t * 26 + a) > 0.05; m.c[s, :3] = ROUGE
    return [z2(m)] + noeud(0, 0.60, 0.055, 1.15, 0, H("#3FA66A"))


def renne():
    """Petit renne de bois, une couronne de houx autour du cou et le nez allume."""
    b, l = H("#B07A4C"), H("#D9A872"); ms = [Sp(0.30, 0.20, 0.17, 0, 0.62, 0, 0, b, 16, 10), Sp(0.10, 0.16, 0.10, 0.27, 0.82, 0, 0, b, 12, 8), Sp(0.15, 0.115, 0.105, 0.37, 0.98, 0, 0, b, 14, 9), Sp(0.082, 0.064, 0.070, 0.49, 0.95, 0, 0, l, 11, 7), Sp(0.036, 0.034, 0.036, 0.565, 0.968, 0, 0, H("#FF4B3E"), 10, 7, glow=1.0), Sp(0.055, 0.045, 0.045, -0.31, 0.72, 0, 0, BLANC, 9, 6)]
    for x in (0.17, -0.17):
        for s in (1, -1): ms += [Tu([(x, 0.52, s * 0.095), (x + 0.012, 0.25, s * 0.105), (x, 0.0, s * 0.105)], [0.046, 0.030], 0, b * 0.92, 8, n=6), Cy(0.036, 0.034, 0.05, x, 0, s * 0.105, 0, H("#5A3C2A"), 8)]
    for s in (1, -1):
        ms += [Sp(0.016, 0.020, 0.012, 0.455, 1.025, s * 0.066, 0, H("#241B22"), 7, 5), Sp(0.030, 0.052, 0.018, 0.30, 1.06, s * 0.115, 0, l, 8, 5), Tu([(0.33, 1.06, s * 0.045), (0.29, 1.20, s * 0.115), (0.33, 1.34, s * 0.165)], [0.020, 0.012], 0, H("#8A6242"), 6, n=9), Tu([(0.295, 1.185, s * 0.108), (0.38, 1.26, s * 0.120)], [0.013, 0.009], 0, H("#8A6242"), 6, n=3), Tu([(0.305, 1.26, s * 0.142), (0.24, 1.34, s * 0.175)], [0.012, 0.008], 0, H("#8A6242"), 6, n=3)]
    w = aiguilles(0.150, 0.050, 30, SAPIN, SAPIN_L); q = merge(w, "objet"); q.transform(T(0.25, 0.75, 0) @ Rz(-26) @ Ry(90)); ms.append(q); ms += noeud(0.40, 0.66, 0, 0.95, M=Ry(90)); ms += [Tu([(0.02, 0.80, z) for z in (0.0,)] + [(0.02, 0.62, 0.19)], 0.001, 0, b, 3, n=2)]
    ms.append(B(0.20, 0.022, 0.37, -0.02, 0.775, 0, 0, ROUGE, 0.008)); return ms


def traineau():
    c = H("#C8403C"); ms = [B(0.86, 0.10, 0.50, 0, 0.26, 0, 0, c, 0.03, 2), B(0.08, 0.40, 0.50, -0.42, 0.30, 0, 0, c, 0.03, 2, M=Rz(12)), Ex([(-0.44, 0.0), (0.36, 0.0), (0.47, 0.16), (0.42, 0.22), (0.20, 0.10), (-0.30, 0.12), (-0.46, 0.30)], 0.035, 0, 0.32, 0.245, 0, c * 0.92, 0.01), Ex([(-0.44, 0.0), (0.36, 0.0), (0.47, 0.16), (0.42, 0.22), (0.20, 0.10), (-0.30, 0.12), (-0.46, 0.30)], 0.035, 0, 0.32, -0.245, 0, c * 0.92, 0.01)]
    for s in (1, -1): ms += [Tu([(-0.52, 0.03, s * 0.20), (0.0, 0.025, s * 0.20), (0.44, 0.030, s * 0.20), (0.60, 0.12, s * 0.20), (0.56, 0.25, s * 0.20), (0.47, 0.24, s * 0.20)], 0.022, 0, OR, 8, n=22)] + [Tu([(x, 0.03, s * 0.20), (x, 0.28, s * 0.19)], 0.018, 0, OR, 6, n=2) for x in (-0.30, 0.24)]
    for (w, h, d, x, z, r, a, b) in ((0.30, 0.26, 0.30, -0.20, 0.03, 12, "#3F8F6A", "#F6C64B"), (0.26, 0.18, 0.24, 0.12, -0.06, -16, "#F2E3C4", "#E0453F"), (0.20, 0.16, 0.18, 0.12, 0.12, 24, "#6FA8E0", "#FFFDF6"), (0.20, 0.17, 0.18, -0.12, -0.01, 30, "#F09AB0", "#FFFDF6")):
        y = 0.36 if (a != "#F09AB0") else 0.63; p = [B(w, h, d, 0, 0, 0, 0, H(a), 0.012, 2), B(w * 0.17, h * 1.03, d * 1.05, 0, 0, 0, 0, H(b), 0.004), B(w * 1.05, h * 1.03, d * 0.17, 0, 0, 0, 0, H(b), 0.004)] + noeud(0, h * 1.05, 0, w / 0.40, 0, H(b), False, Rx(-62)); q = merge(p, "objet"); q.transform(T(x, y, z) @ Ry(r)); ms.append(q)
    return ms


# --------------------------------------------------------------------------- Halloween
ORANGE, VERT, NOIR, VIOLET = H("#F08A3C"), H("#6E9C4E"), H("#3A3048"), H("#7A55B8")


def potiron(rx, h, ribs=11, c=ORANGE, face=0, lit=1.0):
    """Potiron cotele. face : 0 sans visage, 1 rieur, 2 etonne, 3 malicieux."""
    m = lathe([(0, 0.0), (rx * 0.55, h * 0.02), (rx * 0.93, h * 0.28), (rx, h * 0.55), (rx * 0.78, h * 0.90), (rx * 0.30, h), (0, h * 0.93)], ribs * 6, color=c); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = 1 - 0.085 * np.abs(np.cos(a * ribs / 2)) ** 7; m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); m.smooth_normals_by_position(); m.c[:, :3] *= (0.90 + 0.10 * k)[:, None]
    ms = [z2(m), Tu([(0, h * 0.92, 0), (rx * 0.05, h * 1.12, 0), (rx * 0.26, h * 1.24, rx * 0.04)], [rx * 0.13, rx * 0.075], 0, VERT, 8, n=8)]
    if not face: return ms
    f = H("#FFD25A"); r = rx * 0.955; pose = lambda x, y, poly, tilt=0.0: Ex(poly, rx * 0.16, 0, 0, 0, 0, f, 0, glow=lit, M=T(x * rx, y * h, np.sqrt(max(0.05, r * r - (x * rx) ** 2)) * np.interp(y, [0.2, 0.55, 0.9], [0.90, 1.0, 0.80]) - rx * 0.10) @ Ry(np.degrees(np.arcsin(np.clip(x * rx / r, -0.95, 0.95)))) @ Rx(-6) @ Rz(tilt))
    k = rx
    if face == 1: ms += [pose(s * 0.36, 0.56, [(-0.17 * k, 0), (0.17 * k, 0), (0, 0.26 * k)]) for s in (1, -1)]
    elif face == 2: ms += [pose(s * 0.36, 0.58, [(np.cos(t) * 0.14 * k, 0.12 * k + np.sin(t) * 0.17 * k) for t in np.linspace(0, 2 * PI, 13)[:-1]]) for s in (1, -1)]
    else: ms += [pose(s * 0.36, 0.60, [(-0.18 * k, 0.0), (0.18 * k, 0.0), (s * -0.16 * k, 0.20 * k)], 0) for s in (1, -1)]
    ms.append(pose(0, 0.46, [(-0.06 * k, 0), (0.06 * k, 0), (0, 0.10 * k)]))
    if face == 2: ms.append(pose(0, 0.20, [(np.cos(t) * 0.15 * k, 0.10 * k + np.sin(t) * 0.12 * k) for t in np.linspace(0, 2 * PI, 13)[:-1]]))
    else:
        xs = np.linspace(-0.52, 0.52, 9)
        for i in range(8):
            x0, x1 = xs[i], xs[i + 1]; y = lambda x: 0.16 + 0.17 * (x / 0.52) ** 2; gap = 0.045 if i in (2, 5) else 0.115; xm = (x0 + x1) / 2; ms.append(pose(xm, y(xm), [(-0.075 * k, 0), (0.075 * k, 0), (0.075 * k, gap * k * 1.1), (-0.075 * k, gap * k * 1.1)], np.degrees(np.arctan(0.34 * xm / 0.27)) * 0.7))
    return ms


def grosse_citrouille():
    ms = potiron(0.92, 1.30, 13, ORANGE, 1); hat = La([(0.78, 0), (0.80, 0.02), (0.62, 0.05), (0.44, 0.06), (0.36, 0.34), (0.24, 0.62), (0.10, 0.92), (0, 1.02)], 0, 0, 0, 0, NOIR, 26); k = np.clip(hat.v[:, 1] / 1.02, 0, 1) ** 2; hat.v[:, 0] += k * 0.26; hat.v[:, 2] += np.sin(np.arctan2(hat.v[:, 0], hat.v[:, 2]) * 3) * 0.02
    band = La([(0.455, 0.06), (0.465, 0.07), (0.425, 0.20), (0.40, 0.20)], 0, 0, 0, 0, VIOLET, 26); g = [hat, band, B(0.20, 0.16, 0.05, 0, 0.065, 0.43, 0, OR, 0.02), B(0.12, 0.085, 0.06, 0, 0.10, 0.435, 0, NOIR, 0.01)]
    for m in g: m.transform(T(-0.06, 1.265, 0) @ Rz(7))
    return ms + g


def petite_citrouille(face): return lambda: potiron(0.25, 0.34, 9, ORANGE if face != 2 else H("#F2B25A"), face)


def toile():
    """Toile d'araignee a accrocher dans l'angle d'un mur (plan x, y ; coin en haut a gauche)."""
    c = H("#EDEAF6"); ms = []; n = 6; A = np.linspace(0, -PI / 2, n); L = 0.62
    for a in A: ms.append(Tu([(0, 0, 0), (np.cos(a) * L, np.sin(a) * L, 0)], 0.0052, 0, c, 4, n=2))
    for r in (0.16, 0.28, 0.40, 0.52):
        for i in range(n - 1): a, b = A[i], A[i + 1]; m = (a + b) / 2; ms.append(Tu([(np.cos(a) * r, np.sin(a) * r, 0), (np.cos(m) * r * 0.86, np.sin(m) * r * 0.86, 0), (np.cos(b) * r, np.sin(b) * r, 0)], 0.0042, 0, c, 4, n=5))
    ms += [Tu([(0.30, -0.10, 0.01), (0.30, -0.46, 0.02)], 0.003, 0, c, 4, n=2), Sp(0.040, 0.046, 0.036, 0.30, -0.50, 0.02, 0, NOIR, 10, 7), Sp(0.026, 0.024, 0.024, 0.30, -0.455, 0.03, 0, NOIR, 8, 6)]
    for s in (1, -1):
        ms.append(Sp(0.009, 0.010, 0.007, 0.30 + s * 0.013, -0.452, 0.052, 0, BLANC, 6, 5))
        for k in range(4): ms.append(Tu([(0.30 + s * 0.030, -0.485 - k * 0.010, 0.02), (0.30 + s * 0.085, -0.455 - k * 0.030, 0.03), (0.30 + s * 0.100, -0.515 - k * 0.028, 0.02)], [0.0055, 0.003], 0, NOIR, 4, n=6))
    return ms


def fantome():
    """Un drap qui flotte, tres poli."""
    P = [(0, 0.86), (0.13, 0.83), (0.215, 0.70), (0.235, 0.52), (0.25, 0.32), (0.30, 0.12), (0.33, 0.02)]; m = lathe(P[::-1], 36, color=BLANC); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = np.clip(1 - m.v[:, 1] / 0.5, 0, 1); m.v[:, 1] += np.sin(a * 6) * 0.055 * k; q = 1 + 0.10 * np.sin(a * 6 + 0.6) * k; m.v[:, 0] *= q; m.v[:, 2] *= q; m.recompute_normals(); d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.v *= 0.985; ms = [z2(m, 0, 0.30), z2(d, 0, 0.12)]
    for s in (1, -1): ms += [Sp(0.032, 0.050, 0.020, s * 0.075, 0.665, 0.195, 0, H("#2B2438"), 10, 7), Sp(0.010, 0.013, 0.008, s * 0.066, 0.685, 0.214, 0, BLANC, 6, 5), Sp(0.030, 0.016, 0.012, s * 0.130, 0.595, 0.190, 0, H("#F7A8B8"), 8, 5), Sp(0.052, 0.095, 0.050, s * 0.245, 0.48, 0.06, 0, BLANC, 10, 7, glow=0.30)]
    return ms + [Sp(0.026, 0.032, 0.014, 0, 0.590, 0.220, 0, H("#2B2438"), 9, 6)]


def chauve_souris():
    ms = [Sp(0.060, 0.070, 0.055, 0, 0, 0, 0, H("#4A3D63"), 11, 8), Sp(0.052, 0.048, 0.046, 0, 0.082, 0.016, 0, H("#544672"), 11, 8)]
    for s in (1, -1):
        ms += [Ex([(-0.020, 0), (0.020, 0), (s * 0.008, 0.062)], 0.012, s * 0.030, 0.112, 0.006, 0, H("#544672"), 0.003), Sp(0.012, 0.015, 0.009, s * 0.020, 0.090, 0.056, 0, H("#FFE58A"), 7, 5, glow=0.8), Sp(0.006, 0.008, 0.005, s * 0.020, 0.090, 0.064, 0, H("#241B2E"), 6, 4)]
        P = np.array([(0.03, 0.035), (0.12, 0.105), (0.25, 0.095), (0.36, 0.030), (0.30, -0.015), (0.265, 0.018), (0.20, -0.045), (0.155, 0.005), (0.09, -0.050), (0.03, -0.035)]) * [s, 1]; P = P if s > 0 else P[::-1]; c = P.mean(0); n = len(P); V = np.concatenate([[c], P]); F = [[0, i + 1, (i + 1) % n + 1] for i in range(n)]
        m = Mesh(np.c_[V[:, 0], np.zeros(len(V)), -V[:, 1]], np.array(F), mat="objet"); m.n[:] = (0, 1, 0); m.c[:, :3] = H("#5C4A80"); m.c[0, :3] = H("#7A63A6"); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.v[:, 1] -= 0.001; w = merge([m, b]); w.c[:, 3] = 1.0; w.uv2 = np.tile([float(s), 0.10], (len(w.v), 1)).astype(F32); w.mat = "aile"; ms.append(w)
    return ms


def chaudron():
    ms = [La([(0, 0.10), (0.20, 0.12), (0.34, 0.26), (0.36, 0.42), (0.29, 0.58), (0.33, 0.62), (0.33, 0.67), (0.28, 0.67), (0.26, 0.60), (0, 0.58)], 0, 0, 0, 0, H("#453B55"), 24), La([(0.265, 0), (0.14, 0.018), (0, 0.022)], 0, 0.585, 0, 0, H("#A6E85A"), 22, glow=0.8)]
    for a in (0.5, 2.6, 4.7): ms.append(Tu([(np.cos(a) * 0.20, 0.18, np.sin(a) * 0.20), (np.cos(a) * 0.27, 0.0, np.sin(a) * 0.27)], [0.045, 0.030], 0, H("#3A3048"), 7, n=3))
    for (x, y, z, r) in ((0.08, 0.63, 0.05, 0.062), (-0.10, 0.625, 0.08, 0.044), (-0.02, 0.63, -0.10, 0.052), (0.15, 0.62, -0.08, 0.032), (0.05, 0.74, 0.02, 0.026), (-0.07, 0.80, 0.02, 0.018)): ms.append(Sp(r, r, r, x, y, z, 0, H("#C6F58A"), 11, 8, glow=0.8))
    ms += [Tu([(-0.10, 0.60, -0.02), (-0.36, 1.00, -0.14)], 0.020, 0, BRUN, 7, n=2)]; return ms + [Tu([(s * 0.33, 0.50, 0), (s * 0.44, 0.46, 0.0), (s * 0.44, 0.34, 0.0), (s * 0.35, 0.32, 0)], 0.018, 0, H("#6B5F80"), 6, n=9) for s in (1, -1)]


def bougies():
    ms = []
    for (x, z, h, r) in ((0, 0, 0.34, 0.060), (0.13, 0.05, 0.22, 0.054), (-0.10, 0.09, 0.16, 0.058)):
        ms += [Cy(r, r * 0.94, h, x, 0, z, 0, H("#F6EBD2"), 12), Sp(r * 1.05, 0.020, r * 1.05, x, h - 0.004, z, 0, H("#FFF7E4"), 12, 4), Sp(0.016, 0.050, 0.016, x + r * 0.9, h - 0.05, z, 0, H("#FFF7E4"), 6, 5), La([(0, 0), (0.020, 0.024), (0.016, 0.052), (0, 0.098)], x, h + 0.020, z, 0, H("#FFC04A"), 9, glow=1.0), Tu([(x, h, z), (x, h + 0.028, z)], 0.004, 0, NOIR, 4, n=2)]
    return ms


def couronne_halloween():
    ms = []
    for i in range(3): ms.append(Tu([(np.cos(t) * (0.215 + 0.018 * np.sin(t * 5 + i * 2)), np.sin(t) * (0.215 + 0.018 * np.sin(t * 5 + i * 2)), 0.020 * np.cos(t * 5 + i * 2)) for t in np.linspace(0, 2 * PI, 25)], 0.017, 0, H("#6B4A38") * (0.9 + 0.12 * i), 4))
    for i in range(14): a = R.uniform(0, 2 * PI); s = R.uniform(0.07, 0.12); r = 0.225; ms.append(Tu([(np.cos(a) * r, np.sin(a) * r, 0.02), (np.cos(a + 0.18) * (r + s * 0.7), np.sin(a + 0.18) * (r + s * 0.7), 0.045)], [0.011, 0.003], 0, H("#7A5642"), 4, n=2))
    for (a, k) in ((3.6, 0.42), (4.4, 0.60), (5.3, 0.46)): q = merge([Sp(0.17, 0.115, 0.17, 0, 0.10, 0, 0, ORANGE, 10, 6), Tu([(0, 0.20, 0), (0.03, 0.27, 0)], 0.022, 0, VERT, 5, n=2)], "objet"); q.transform(S(k, k, k)); q.transform(T(np.cos(a) * 0.215, np.sin(a) * 0.215 - 0.04, 0.075)); ms.append(q)
    for i in range(9): a = R.uniform(0, 2 * PI); c = (H("#E8763A"), H("#C9483A"), H("#E8B23C"))[i % 3]; m = ellipsoid((0.044, 0.008, 0.026), (0, 0, 0), 5, 3, color=c); m.transform(T(np.cos(a) * 0.215, np.sin(a) * 0.215, 0.045) @ Rz(R.uniform(0, 360)) @ Rx(R.uniform(50, 110))); ms.append(z2(m))
    return ms + noeud(0, 0.235, 0.060, 1.15, 0, VIOLET)


# --------------------------------------------------------------------------- Paques
PASTEL = [H(c) for c in ("#F7A8C0", "#8CCBF0", "#FBE08A", "#A8DDA0", "#C9B2F2", "#FFC79A")]


def fleurette(x, y, z, r, c, M=None):
    """Fleur legere, cinq petales : la meme que blossom(), pour les lots nombreux."""
    ms = [Sp(r * 0.34, r * 0.16, r * 0.34, 0, r * 0.12, 0, 0, H("#FFD35C"), 6, 3)]
    for i in range(5): a = i * 2 * PI / 5; m = ellipsoid((r * 0.36, r * 0.10, r * 0.30), (r * 0.60, r * 0.05, 0), 6, 3, color=c); m.transform(Ry(np.degrees(a))); ms.append(z2(m))
    for m in ms:
        if M is not None: m.transform(M)
        m.translate(x, y, z)
    return ms


def oeuf_forme(k=1.0, seg=26):
    y = np.linspace(0, 1, 11); r = np.sqrt(np.maximum(0, y * (1 - y))) * (1.0 + 0.24 * (1 - 2 * y)) * 0.72; return lathe([(max(float(a) * k, 0.0), float(b) * k) for a, b in zip(r, y)], seg, color=BLANC)


def rayon_oeuf(y):
    y = np.clip(y, 0, 1); return np.sqrt(np.maximum(0, y * (1 - y))) * (1.0 + 0.24 * (1 - 2 * y)) * 0.72


def bande(k, lo, hi, zone, c=BLANC, seg=36, sub=4, dy=0.0):
    """Une bande peinte de la coquille, entre deux bords qui peuvent onduler : ses bords sont ceux du maillage, donc bien nets."""
    a = np.linspace(0, 2 * PI, seg + 1); L = np.clip(np.broadcast_to(lo(a) if callable(lo) else lo, a.shape), 0, 1); U = np.clip(np.broadcast_to(hi(a) if callable(hi) else hi, a.shape), 0, 1); V, N = [], []
    for t in np.linspace(0, 1, sub + 1):
        y = L * (1 - t) + U * t; r = rayon_oeuf(y); e = 0.004; dr = (rayon_oeuf(y + e) - rayon_oeuf(y - e)) / (np.clip(y + e, 0, 1) - np.clip(y - e, 0, 1)); n = np.stack([np.sin(a), -dr, np.cos(a)], 1); n /= np.linalg.norm(n, axis=1)[:, None]; V.append(np.stack([np.sin(a) * r * k, y * k + dy, np.cos(a) * r * k], 1)); N.append(n)
    m = Mesh(np.concatenate(V), grid_faces(sub + 1, seg + 1), mat="objet"); m.n = np.concatenate(N).astype(F32); m.c[:, :3] = c; f = m.f; g = np.cross(m.v[f[:, 1]] - m.v[f[:, 0]], m.v[f[:, 2]] - m.v[f[:, 0]]); ok = np.linalg.norm(g, axis=1) > 1e-10; m.f = f[ok]
    if np.sum(g[ok] * m.n[m.f[:, 0]]) < 0: m.f = m.f[:, ::-1]
    return z2(m, zone)


def coquille(k, bords, zones, cs=None, seg=36, dy=0.0):
    """Coquille entiere : une bande entre chaque paire de bords."""
    b = [0.0] + list(bords) + [1.0]; return [bande(k, b[i], b[i + 1], zones[i], BLANC if cs is None else cs[i], seg, 5 if not (callable(b[i]) and callable(b[i + 1])) else 3, dy) for i in range(len(zones))]


def oeuf(motif, k=0.30):
    """Oeuf peint : zones 1, 2 et 3 pour que chaque exemplaire ait ses couleurs."""
    w = lambda y, h, n: (lambda a: y + h * np.sin(a * n))
    if motif == 0: return coquille(k, [0.18, 0.25, w(0.40, 0.045, 7), w(0.57, 0.045, 7), 0.72, 0.79], [1, 3, 1, 2, 1, 3, 1], seg=42)
    if motif == 1:
        ms = coquille(k, [0.5], [1, 1], seg=26)
        for j, (yy, n) in enumerate(((0.22, 7), (0.46, 8), (0.70, 6))):
            for i in range(n): t = (i + 0.5 * j) * 2 * PI / n; r = rayon_oeuf(yy) * k; ms.append(Sp(k * 0.060, k * 0.060, k * 0.016, 0, 0, 0, 2 if (i + j) % 2 else 3, None, 10, 5)); ms[-1].transform(T(np.sin(t) * r, yy * k, np.cos(t) * r) @ Ry(np.degrees(t)) @ Rx(-(yy - 0.42) * 70))
        return ms
    if motif == 2:
        h = 0.135; ms = []
        for j in range(-1, 9): ms.append(bande(k, lambda a, j=j: (j + a / (2 * PI) * 2) * h, lambda a, j=j: (j + 1 + a / (2 * PI) * 2) * h, 1 if j % 2 else 2, seg=30, sub=2))
        return [m for m in ms if len(m.f)]
    ms = coquille(k, [0.32, 0.36, 0.64, 0.68], [1, 3, 2, 3, 1], seg=26)
    for i in range(6): t = i * PI / 3; r = rayon_oeuf(0.5) * k; q = St(k * 0.11, 0, 0, 0, 3, None, k * 0.03); q.transform(T(np.sin(t) * r, 0.5 * k, np.cos(t) * r) @ Ry(np.degrees(t))); ms.append(q)
    return ms


def grand_oeuf():
    """L'oeuf geant de la place, sur son nid de fleurs."""
    k = 2.05; w = lambda y, h, n: (lambda a: y + h * np.sin(a * n)); P = PASTEL; ms = coquille(k, [0.14, w(0.21, 0.016, 12), w(0.30, 0.016, 12), 0.385, 0.41, 0.59, 0.615, w(0.70, 0.016, 10), w(0.79, 0.016, 10), 0.86], [0] * 11, [P[0], P[2], P[0], P[2], BLANC, P[4], BLANC, P[3], P[1], P[3], P[1]], 60, 0.07); rr = lambda yy: rayon_oeuf(yy) * k
    for i in range(10): t = i * 2 * PI / 10; q = merge(fleurette(0, 0, 0, 0.125, BLANC if i % 2 else P[2], Rx(90)), "objet"); q.transform(T(np.sin(t) * (rr(0.5) + 0.01), 0.5 * k + 0.07, np.cos(t) * (rr(0.5) + 0.01)) @ Ry(np.degrees(t))); ms.append(q)
    for yy, n, c in ((0.345, 16, 5), (0.655, 14, 0)):
        for i in range(n): t = i * 2 * PI / n; r = rr(yy); ms.append(Sp(0.042, 0.042, 0.020, 0, 0, 0, 0, P[c], 9, 5)); ms[-1].transform(T(np.sin(t) * r, yy * k + 0.07, np.cos(t) * r) @ Ry(np.degrees(t)) @ Rx(-(yy - 0.42) * 70))
    ms.append(La([(0.30, 0), (0.62, 0.0), (0.82, 0.10), (0.80, 0.24), (0.64, 0.30), (0.50, 0.22), (0.30, 0.18)], 0, 0, 0, 0, H("#C99A5E"), 30))
    for i in range(30): t = R.uniform(0, 2 * PI); r = R.uniform(0.62, 0.86); ms.append(Tu([(np.cos(t) * r, R.uniform(0.05, 0.28), np.sin(t) * r), (np.cos(t + 0.5) * r * R.uniform(0.94, 1.12), R.uniform(0.05, 0.30), np.sin(t + 0.5) * r)], 0.013, 0, H("#E3BE7E") * R.uniform(0.82, 1.08), 4, n=3))
    for i in range(12): t = i * PI / 6 + 0.2; ms += fleurette(np.cos(t) * 0.88, 0.22 + 0.05 * (i % 2), np.sin(t) * 0.88, 0.095, P[i % 6], Rx(50 * np.sin(t)) @ Rz(-50 * np.cos(t)))
    return ms


def panier():
    ms = [La([(0, 0.0), (0.20, 0.0), (0.27, 0.16), (0.30, 0.22), (0.27, 0.23), (0.23, 0.15), (0.18, 0.05), (0, 0.05)], 0, 0, 0, 0, H("#D9A862"), 22), Tu([(np.cos(a) * 0.27, 0.21 + np.sin(a) * 0.36, 0) for a in np.linspace(0, PI, 17)], 0.019, 0, H("#C08C4C"), 7)] + [Tu(ring(r, 26, y), 0.013, 0, H("#C08C4C"), 5) for r, y in ((0.225, 0.055), (0.262, 0.125), (0.298, 0.215))]
    for i, (x, z, c, t) in enumerate(((-0.12, 0.07, 0, 14), (0.11, 0.09, 1, -18), (0.0, -0.11, 2, 0), (0.0, 0.03, 4, 8), (-0.13, -0.09, 3, 24), (0.14, -0.08, 5, -22))):
        m = oeuf_forme(0.215, 12); m.c[:, :3] = PASTEL[c]; y = m.v[:, 1] / 0.215; m.c[np.abs(y - 0.5) < 0.10, :3] = BLANC; m.transform(T(x, 0.14 + 0.05 * (i == 3), z) @ Rz(t)); ms.append(z2(m))
    return ms + noeud(0, 0.50, 0.03, 1.1, 0, PASTEL[0])


def lapin():
    """Lapin taille dans un buis, un ruban autour du cou."""
    g, l = H("#5FAE5E"), H("#8FD07C"); ms = [Sp(0.27, 0.27, 0.27, 0, 0.27, -0.03, 0, g, 18, 12), Sp(0.18, 0.19, 0.17, 0, 0.52, 0.03, 0, mixc(g, l, np.array([0.3]))[0], 16, 10), Sp(0.165, 0.155, 0.155, 0, 0.76, 0.06, 0, mixc(g, l, np.array([0.5]))[0], 16, 10), Sp(0.080, 0.080, 0.070, 0, 0.27, -0.30, 0, BLANC, 11, 8)]
    for s in (1, -1): ms += [Tu([(s * 0.060, 0.86, 0.03), (s * 0.105, 1.02, 0.01), (s * 0.095, 1.20, 0.0)], [0.045, 0.054, 0.018], 0, mixc(g, l, np.array([0.6]))[0], 9, n=10), Sp(0.022, 0.082, 0.010, s * 0.102, 1.03, 0.055, 0, PASTEL[0], 9, 6), Sp(0.105, 0.070, 0.135, s * 0.155, 0.07, 0.13, 0, g, 12, 8), Sp(0.055, 0.052, 0.060, s * 0.10, 0.42, 0.20, 0, l, 10, 7), Sp(0.020, 0.025, 0.012, s * 0.062, 0.79, 0.205, 0, H("#2B2438"), 8, 6)]
    ms += [Sp(0.024, 0.018, 0.016, 0, 0.735, 0.220, 0, PASTEL[0], 8, 6)]; m = merge(ms, "objet"); return [m] + noeud(0, 0.615, 0.215, 1.35, 0, PASTEL[4])


def couronne_paques():
    ms = [Tu(ring(0.215, 18, 0, 0.0), 0.032, 0, H("#7FBF6E"), 5)]
    for i in range(26): a = i * 2 * PI / 26; m = ellipsoid((0.022, 0.055, 0.008), (0, 0.05, 0), 4, 3, color=mixc(H("#5FA85A"), H("#A4DB86"), np.array([R.uniform()]))[0]); m.transform(T(np.cos(a) * 0.215, np.sin(a) * 0.215, 0.015) @ Rz(np.degrees(a) - 90 + R.uniform(-60, 60)) @ Rx(R.uniform(15, 50))); ms.append(z2(m))
    for i in range(11): a = i * 2 * PI / 11 + 0.15; ms += fleurette(np.cos(a) * 0.215, np.sin(a) * 0.215, 0.050, 0.060, PASTEL[i % 6], Rx(90))
    for a, c in ((4.35, 1), (4.75, 2), (5.15, 0)): m = oeuf_forme(0.125, 9); m.c[:, :3] = PASTEL[c]; m.translate(np.cos(a) * 0.215, np.sin(a) * 0.215 - 0.05, 0.065); ms.append(z2(m))
    return ms + noeud(0, 0.235, 0.060, 1.15, 0, PASTEL[4])


def moulinet():
    ms = [Tu([(0, 0, 0), (0, 0.62, 0)], 0.016, 0, BLANC, 7, n=2), Sp(0.026, 0.026, 0.030, 0, 0.62, 0.040, 0, OR, 9, 6)]
    for i in range(4): q = Ex([(0, 0), (0.17, 0.02), (0.13, 0.13), (0.02, 0.15)], 0.010, 0, 0, 0, 1 if i % 2 else 2, None, 0.003); q.transform(T(0, 0.62, 0.022) @ Rz(i * 90) @ Rx(-14)); ms.append(q)
    return ms


MODELES = {
    "ampoule": ampoule, "fanion": fanion,
    "couronne_noel": couronne_noel, "boule": boule, "etoile_sapin": etoile_sapin, "paquet_a": lambda: paquet(0.42, 0.34, 0.42, 0), "paquet_b": lambda: paquet(0.52, 0.22, 0.34, 1), "paquet_c": lambda: paquet(0.30, 0.44, 0.30, 2), "sucre": sucre, "renne": renne, "traineau": traineau, "noeud": lambda: noeud(0, 0, 0, 1.5, 1, None),
    "grosse_citrouille": grosse_citrouille, "citrouille_a": petite_citrouille(1), "citrouille_b": petite_citrouille(2), "citrouille_c": petite_citrouille(3), "toile": toile, "fantome": fantome, "chauve_souris": chauve_souris, "chaudron": chaudron, "bougies": bougies, "couronne_halloween": couronne_halloween,
    "oeuf_a": lambda: oeuf(0), "oeuf_b": lambda: oeuf(1), "oeuf_c": lambda: oeuf(2), "oeuf_d": lambda: oeuf(3), "grand_oeuf": grand_oeuf, "panier_oeufs": panier, "lapin_buis": lapin, "couronne_paques": couronne_paques, "moulinet": moulinet,
}
MUR = ("couronne_noel", "couronne_halloween", "couronne_paques", "toile", "ampoule", "fanion", "boule", "etoile_sapin", "chauve_souris", "noeud", "fantome")


def sapin_points():
    """Ou accrocher les boules et la guirlande du sapin : a la surface de son feuillage."""
    V, F = meshes(os.path.join(ROOT, "assets/models/arbres.glb"))["sapin"]; P = V[F]; W = np.random.default_rng(3).dirichlet((1, 1, 1), 14); Q = np.einsum("wk,tkc->twc", W, P).reshape(-1, 3); top = float(V[:, 1].max()); r = np.hypot(Q[:, 0], Q[:, 2]); a = np.arctan2(Q[:, 2], Q[:, 0])

    def out(t, y, da=0.30, dy=0.10):
        d = np.abs((a - t + PI) % (2 * PI) - PI); k = (d < da) & (np.abs(Q[:, 1] - y) < dy); return float(np.percentile(r[k], 96)) if k.sum() > 6 else 0.0
    low = float(np.percentile(Q[r > 0.5 * r.max()][:, 1], 3)); balls, turn = [], []
    for i in range(46):
        y = low + (top * 0.93 - low) * (i + 0.5) / 46; t = i * 2.39996; q = out(t, y)
        if q > 0.08: balls.append([round(np.cos(t) * q, 3), round(y - 0.05, 3), round(np.sin(t) * q, 3)])
    n = 170
    for i in range(n):
        u = i / (n - 1); y = low + 0.05 + (top * 0.95 - low) * u; t = u * 7.2 * 2 * PI; q = out(t, y, 0.35, 0.12)
        if q > 0.04: turn.append([round(np.cos(t) * q, 3), round(y, 3), round(np.sin(t) * q, 3)])
    print("sapin : haut %.2f, bas du feuillage %.2f, rayon %.2f, %d boules, %d ampoules" % (top, low, float(r.max()), len(balls), len(turn))); return {"haut": round(top, 3), "rayon": round(float(np.percentile(r, 99)), 3), "boules": balls, "guirlande": turn}


def main():
    import fetes25 as plus                                          # Saint-Valentin, Carnaval, 14 Juillet, Avent
    parts, dims = {}, {}
    for k, fn in {**MODELES, **plus.PLUS}.items():
        ms = fn(); wings = [m for m in ms if m.mat == "aile"]; body = finish([m for m in ms if m.mat != "aile"], wall=k in MUR or k in plus.MUR_PLUS); size, h = measure(body); parts[k] = [body] + ([merge(wings, "aile")] if wings else []); dims[k] = size + [h]
    r = save_static(os.path.join(ROOT, "assets/models/fetes.glb"), parts); print(r, sum(r.values())); json.dump({"tailles": dims, "sapin": sapin_points()}, open(os.path.join(ROOT, "data/fetes.json"), "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
