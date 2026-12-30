"""La Galerie des Merveilles : la boutique d'Opaline. Une couronne pour toit, des vitrines rondes, un tapis qui mene a la porte,
et dedans une grande salle claire, ses socles qui tournent, son lustre et son comptoir.

L'avant regarde +z. Sorties : assets/models/bat_galerie.glb, assets/models/galerie_salle.glb.   Usage : python3 tools/art/galerie.py [bat|salle]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, S, WOOD, WOOD_L, WOOD_D, CREAM, GOLD, PI  # noqa: E402,F401
from ouvrages import WHITE, VITRE  # noqa: E402

PRUNE = H("#4B3A78"); ROSE_ = H("#F2A0B8"); PERLE = H("#FFF4EC"); OR2 = H("#FFE08A"); CIEL_ = H("#9BD5F0"); MARBRE = H("#FBF1EA"); VERT_ = H("#5FA552")
GEMMES = ("#F0567A", "#4FC3E8", "#8F7EE6", "#5FD0A8", "#FFB23F", "#F58FD0")


def gemme(r, x, y, z, c, glow=0.65, M=None):
    """Une pierre taillee : table, couronne et culasse a facettes."""
    q = La([(0, -r * 1.05), (r, 0), (r * 0.62, r * 0.42), (0, r * 0.42)], 0, 0, 0, 0, H(c), 8, M=(T(x, y, z) @ (M if M is not None else np.eye(4)))); q.uv2[:, 1] = glow; return q


def couronne(rx, rz, h=1.05, n=10):
    """Le toit : un coussin de velours pris dans une couronne d'or, ses arches, ses perles et l'etoile tout en haut."""
    ms = [La([(0.90, -0.10), (1.055, -0.06), (1.10, 0.02), (1.10, 0.09), (1.03, 0.13), (0.90, 0.13)], 0, 0, 0, 0, GOLD, 44, rx=rx, rz=rz), ruban(rx * 1.03, rz * 1.03, 0.10, 0.34, 0, GOLD), ruban(rx * 1.05, rz * 1.05, 0.06, 0.07, 0, OR2), ruban(rx * 1.05, rz * 1.05, 0.40, 0.07, 0, OR2)]
    ms += [dome(rx * 0.98, rz * 0.98, 1.72, 0.30, n=9, seg=36, zone=1, e=2.7, f=0.035)]
    for i in range(2 * n):
        a = 2 * PI * i / (2 * n); x, z = np.sin(a) * rx * 1.085, np.cos(a) * rz * 1.085; ms.append(gemme(0.105 if i % 2 == 0 else 0.07, x, 0.275, z, GEMMES[(i // 2) % 6] if i % 2 == 0 else "#FFFFFF", 0.55, Ry(np.degrees(a)) @ Rx(90)))
    for i in range(n):                                                             # les fleurons : une pointe, une perle
        a = 2 * PI * (i + 0.5) / n; M = T(np.sin(a) * rx * 1.05, 0.44, np.cos(a) * rz * 1.05) @ Ry(np.degrees(a)) @ Rx(6)
        ms += incline([Ex([(-0.24, 0), (0.24, 0), (0.17, 0.20), (0.05, 0.30), (0, 0.62), (-0.05, 0.30), (-0.17, 0.20)], 0.07, 0, 0, 0, 0, GOLD, 0.02), Sp(0.092, 0.092, 0.092, 0, 0.69, 0, 0, PERLE, 14, 10), gemme(0.062, 0, 0.20, 0.055, GEMMES[(i + 2) % 6], 0.55, Rx(90))], M)
    for i in range(4):                                                             # les arches qui se rejoignent
        a = 2 * PI * i / 8 + PI / 8; P = [(np.sin(a) * rx * 1.02 * np.cos(t), 0.42 + 1.86 * np.sin(t) ** 0.85, np.cos(a) * rz * 1.02 * np.cos(t)) for t in np.linspace(0.0, PI, 25)[:13]]
        for s in (0, 1): Q = [(x * (-1) ** s, y, z * (-1) ** s) for x, y, z in P]; ms += [Tu(Q, 0.085, 0, GOLD, 9)] + [Sp(0.066, 0.066, 0.066, x * 1.02, y + 0.075, z * 1.02, 0, PERLE, 8, 6) for x, y, z in Q[2:-1:2]]
    ms += [Sp(0.30, 0.24, 0.30, 0, 2.36, 0, 0, GOLD, 20, 14), Sp(0.19, 0.19, 0.19, 0, 2.70, 0, 0, PERLE, 18, 12), La([(0.0, 0), (0.05, 0), (0.035, 0.16), (0, 0.16)], 0, 2.84, 0, 0, GOLD, 10)]
    e = St(0.29, 0, 3.14, 0, 0, OR2, 0.09); e.uv2[:, 1] = 0.9; return ms + [e]


def devanture(x, z, ry, w=1.05, h=1.28):
    """Une vitrine ronde : le cadre dore, la vitre, et trois merveilles dedans."""
    P = [(np.cos(a) * w * 0.5, 0.30 + h * 0.5 + np.sin(a) * h * 0.5) for a in np.linspace(0, 2 * PI, 41)]
    ms = [Tu([(a, y, 0.05) for a, y in P], 0.055, 0, GOLD, 9, caps=False), Ex([(a * 0.99, y) for a, y in P[:-1]], 0.03, 0, 0, 0, 0, H("#CDEBF7"), 0.0, glow=0.75), B(w * 0.92, 0.05, 0.30, 0, 0.36, 0.10, 0, WOOD_L, r=0.015), B(w * 1.12, 0.10, 0.36, 0, 0.20, 0.12, 0, CREAM, r=0.03)]
    ms += [La([(0, 0), (0.11, 0), (0.085, 0.05), (0.03, 0.08), (0.03, 0.16), (0.10, 0.20), (0, 0.20)], k * 0.27, 0.40, 0.12, 0, PERLE, 16) for k in (-1, 0, 1)]
    ms += [gemme(0.10, -0.27, 0.72, 0.12, "#4FC3E8", 0.6), gemme(0.085, 0.27, 0.71, 0.12, "#F58FD0", 0.6)]; e = St(0.12, 0, 0.75, 0.12, 0, OR2, 0.04); e.uv2[:, 1] = 0.7; return incline(ms + [e], T(x, 0, z) @ Ry(ry))


def galerie():
    rx, rz, h = 3.05, 2.45, 2.42; ms = murs(rx, rz, h, 2, sur=0.10) + socle(rx, rz, seed=41)
    # pilastres dores, corniche, et de grandes baies rondes sur les cotes
    for a in (-24, 24, -62, 62, -118, 118, -152, 152, 180):
        t = np.radians(a); q = (abs(np.sin(t)) ** 3 + abs(np.cos(t)) ** 3) ** (-1 / 3); x, z = np.sin(t) * rx * 1.015 * q, np.cos(t) * rz * 1.015 * q
        ms += incline([B(0.20, h - 0.16, 0.10, 0, 0.10, 0, 0, MARBRE, r=0.03), B(0.27, 0.12, 0.16, 0, h - 0.16, 0.01, 0, GOLD, r=0.02), B(0.27, 0.10, 0.16, 0, 0.12, 0.01, 0, GOLD, r=0.02)], T(x, 0, z) @ Ry(a))
    for a in (90, -90, 136, -136): ms += fenetre(a, rx, rz, 1.30, 0.40, False, seed=60 + int(a) % 7)
    ms += devanture(-1.72, rz * 0.965, -11) + devanture(1.72, rz * 0.965, 11)
    # la porte a deux battants, son arc d'or, et la marquise
    zf = rz + 0.03; P = [(np.cos(a) * 0.66, 1.42 + np.sin(a) * 0.62, zf + 0.05) for a in np.linspace(PI, 0, 21)]; ms += [Tu([(-0.66, 0.0, zf + 0.05)] + P + [(0.66, 0.0, zf + 0.05)], 0.085, 0, GOLD, 10)]
    ms += [Ex([(-0.60, 0)] + [(np.cos(a) * 0.60, 1.42 + np.sin(a) * 0.57) for a in np.linspace(PI, 0, 17)] + [(0.60, 0)], 0.10, 0, 0.02, zf, 3, None, 0.01), B(0.03, 1.94, 0.13, 0, 0.02, zf, 0, GOLD, r=0.008)]
    for s in (-1, 1): ms += [Ex([(np.cos(a) * 0.19 + s * 0.29, 1.24 + np.sin(a) * 0.40) for a in np.linspace(0, 2 * PI, 25)[:-1]], 0.12, 0, 0, zf, 0, H("#D4EEF8"), 0.0, glow=0.75), Tu([(np.cos(a) * 0.20 + s * 0.29, 1.24 + np.sin(a) * 0.41, zf + 0.07) for a in np.linspace(0, 2 * PI, 25)], 0.022, 0, GOLD, 7, caps=False), Sp(0.045, 0.045, 0.045, s * 0.08, 0.86, zf + 0.10, 0, OR2, 12, 9), B(0.40, 0.34, 0.13, s * 0.29, 0.16, zf, 0, GOLD, r=0.02), B(0.32, 0.26, 0.14, s * 0.29, 0.20, zf, 3, None, r=0.02)]
    ms += incline(marquise(1.9, 0, 0, d=0.72, n=7, z1=1, z2_=2, tomb=0.22), T(0, 2.18, rz + 0.02))
    # le tapis, les cordons de velours, les deux topiaires
    ms += [B(1.12, 0.035, 1.25, 0, 0.0, rz + 0.86, 1, None, r=0.015), B(1.24, 0.022, 1.36, 0, 0.0, rz + 0.86, 0, GOLD, r=0.01)]
    for s in (-1, 1):
        for z in (rz + 0.42, rz + 1.36): ms += [La([(0, 0), (0.12, 0), (0.10, 0.03), (0.028, 0.06), (0.024, 0.62), (0.05, 0.66), (0, 0.70)], s * 0.80, 0, z, 0, GOLD, 14), Sp(0.05, 0.05, 0.05, s * 0.80, 0.73, z, 0, OR2, 12, 9)]
        ms += [Tu([(s * 0.80, 0.62 - 0.16 * np.sin(t * PI), rz + 0.42 + 0.94 * t) for t in np.linspace(0, 1, 11)], 0.032, 1, None, 9)]
        ms += incline([La([(0, 0), (0.20, 0), (0.25, 0.30), (0.28, 0.32), (0.28, 0.38), (0, 0.36)], 0, 0, 0, 0, MARBRE, 20), Cy(0.03, 0.035, 0.40, 0, 0.34, 0, 0, WOOD, 8), Sp(0.29, 0.27, 0.29, 0, 0.90, 0, 0, VERT_, 18, 13), Sp(0.18, 0.17, 0.18, 0, 1.29, 0, 0, H("#6DB35C"), 16, 11)] + [Sp(0.040, 0.040, 0.040, np.sin(a) * 0.27 * np.cos(p), 0.90 + np.sin(p) * 0.25, np.cos(a) * 0.27 * np.cos(p), 0, H(c), 9, 7) for a, p, c in ((0.3, 0.2, "#F58FA8"), (1.6, -0.3, "#FFF4EC"), (2.9, 0.4, "#F58FA8"), (4.0, 0.0, "#FFF4EC"), (5.2, 0.5, "#F58FA8"))], T(s * 2.62, 0, rz + 0.62))
    ms += coiffe(couronne(rx * 1.0, rz * 1.0), rx, rz, T(0, h + 0.02, 0), y0=0.62, y1=2.0) + lanterne(1.02, 1.62, rz + 0.24) + lanterne(-1.02, 1.62, rz + 0.24)
    return ms, dict(taille=[rx + 0.14, rz + 0.14], lum=[[1.02, 1.62, rz + 0.34], [-1.02, 1.62, rz + 0.34], [0, 1.6, rz + 0.9]])


b.LISTE["galerie"] = galerie
b.COULEURS["galerie"] = [["#C73E6B", "#FFF3EC", "#7A55B8"], ["#5B6FD8", "#FFF6E8", "#C73E6B"], ["#2F9A8C", "#FFF4EE", "#E0679A"]]
b.OMBRES["galerie"] = (3.35, 2.75, 5.4, 2.4, 0.5)


# --- dedans ----------------------------------------------------------------------------------------------------------------------------

RX, FOND, AVANT = 6.6, -4.6, 4.3


def salle():
    """Murs creme et corniche doree, trois alcoves, un sol de marbre et sa grande etoile."""
    ms = [B(2 * RX + 0.4, 0.10, AVANT - FOND + 0.4, 0, -0.10, (AVANT + FOND) / 2, 0, MARBRE, r=0.0)]
    # le carrelage : un damier poudre, son filet d'or, et la rosace au milieu
    for i in range(-6, 7):
        for k in range(-4, 5):
            x0, x1 = max(-RX + 0.42, i * 1.02 - 0.51), min(RX - 0.42, i * 1.02 + 0.51); z0, z1 = max(FOND + 0.42, k * 1.02 - 0.66), min(AVANT - 0.20, k * 1.02 + 0.36)
            if (i + k) % 2 == 0 and x1 - x0 > 0.05 and z1 - z0 > 0.05: ms.append(B(x1 - x0, 0.006, z1 - z0, (x0 + x1) / 2, 0, (z0 + z1) / 2, 0, H("#F2D9E2"), r=0.0))
    for s in (-1, 1): ms.append(B(0.05, 0.009, AVANT - FOND - 0.62, s * (RX - 0.39), 0, (AVANT + FOND) / 2 + 0.11, 0, GOLD, r=0.0))
    ms += [B(2 * RX - 0.78, 0.009, 0.05, 0, 0, z, 0, GOLD, r=0.0) for z in (FOND + 0.39, AVANT - 0.17)]
    ms += [La([(0, 0), (1.62, 0), (1.62, 0.014), (0, 0.014)], 0, 0, 0, 0, H("#EBDDF6"), 48), La([(1.50, 0.014), (1.56, 0.014), (1.56, 0.022), (1.50, 0.022)], 0, 0, 0, 0, GOLD, 48), St(1.34, 0, 0, 0, 0, H("#F6CFA0"), 0.012, M=T(0, 0.018, 0) @ Rx(-90)), St(0.72, 0, 0, 0, 0, H("#FFF4EC"), 0.012, M=T(0, 0.026, 0) @ Rx(-90) @ Rz(36))]
    # les murs
    h = 3.5; ms += [B(2 * RX + 0.4, h, 0.20, 0, 0, FOND - 0.10, 2, None, r=0.0)] + [B(0.20, h, AVANT - FOND, s * (RX + 0.10), 0, (AVANT + FOND) / 2, 2, None, r=0.0) for s in (-1, 1)]
    ms += [B(2 * RX, 0.62, 0.05, 0, 0.0, FOND + 0.02, 0, H("#EAD7EE"), r=0.01), B(2 * RX, 0.06, 0.09, 0, 0.62, FOND + 0.03, 0, GOLD, r=0.02), B(2 * RX, 0.16, 0.16, 0, h - 0.16, FOND + 0.06, 0, GOLD, r=0.04), B(2 * RX, 0.10, 0.24, 0, h - 0.02, FOND + 0.10, 0, MARBRE, r=0.03)]
    for s in (-1, 1): ms += [B(0.05, 0.62, AVANT - FOND, s * (RX - 0.02), 0.0, (AVANT + FOND) / 2, 0, H("#EAD7EE"), r=0.01), B(0.09, 0.06, AVANT - FOND, s * (RX - 0.03), 0.62, (AVANT + FOND) / 2, 0, GOLD, r=0.02), B(0.16, 0.16, AVANT - FOND, s * (RX - 0.06), h - 0.16, (AVANT + FOND) / 2, 0, GOLD, r=0.04)]
    # les murs de cote : trois panneaux encadres d'or, et des appliques en coquillage entre eux
    for s in (-1, 1):
        for z in (-2.95, -0.25, 2.45):
            x = s * (RX - 0.012); ms += [B(0.03, 1.95, 1.86, x, 0.92, z, 0, H("#F6E8F2"), r=0.0)] + [B(0.05, 0.05, 1.96, x, y, z, 0, GOLD, r=0.012) for y in (0.90, 2.84)] + [B(0.05, 1.99, 0.05, x, 0.90, z + t, 0, GOLD, r=0.012) for t in (-0.955, 0.955)]
            ms += [St(0.17, 0, 0, 0, 0, OR2, 0.02, M=T(x - s * 0.02, 1.88, z) @ Ry(-90 * s)), St(0.07, 0, 0, 0, 0, OR2, 0.02, M=T(x - s * 0.02, 2.34, z) @ Ry(-90 * s)), St(0.07, 0, 0, 0, 0, OR2, 0.02, M=T(x - s * 0.02, 1.42, z) @ Ry(-90 * s))]
        for z in (-1.60, 1.10):
            x = s * (RX - 0.06); ms += [La([(0, 0), (0.05, 0.02), (0.12, 0.13), (0.15, 0.24), (0.13, 0.25), (0, 0.16)], x - s * 0.06, 1.62, z, 0, GOLD, 16), Sp(0.085, 0.12, 0.085, x - s * 0.06, 1.90, z, 0, H("#FFE9C0"), 14, 10, glow=1.0)]
    # les colonnes, et les rayons de lumiere sous la corniche
    for x in (-RX + 0.25, -2.25, 2.25, RX - 0.25): ms += [La([(0, 0), (0.24, 0), (0.24, 0.12), (0.17, 0.18), (0.155, 0.26), (0.145, h - 0.42), (0.17, h - 0.34), (0.25, h - 0.24), (0.25, h - 0.14), (0, h - 0.14)], x, 0, FOND + 0.22, 0, MARBRE, 20), La([(0.150, 0), (0.185, 0.02), (0.185, 0.07), (0.150, 0.09)], x, 0.24, FOND + 0.22, 0, GOLD, 20), La([(0.142, 0), (0.18, 0.02), (0.18, 0.07), (0.142, 0.09)], x, h - 0.50, FOND + 0.22, 0, GOLD, 20)]
    q = B(2 * RX - 0.6, 0.035, 0.05, 0, h - 0.24, FOND + 0.16, 0, H("#FFF0C4"), r=0.0, glow=1.0); ms.append(q)
    # les alcoves : a gauche les habits, a droite les compagnons, au milieu la grande arche du comptoir
    for x, w, hh, c in ((-4.32, 3.10, 2.62, "#F7C6D4"), (0.0, 3.60, 2.86, "#8A6FD0"), (4.32, 3.10, 2.62, "#BFE3EE")):
        P = [(np.cos(a) * w / 2, hh - w * 0.32 + np.sin(a) * w * 0.32) for a in np.linspace(PI, 0, 25)]; ms += [Ex([(-w / 2, 0)] + P + [(w / 2, 0)], 0.03, x, 0, FOND + 0.045, 0, H(c), 0.0), Tu([(x - w / 2, 0.0, FOND + 0.09)] + [(x + a, y, FOND + 0.09) for a, y in P] + [(x + w / 2, 0.0, FOND + 0.09)], 0.06, 0, GOLD, 9)]
        for k, a in enumerate(np.linspace(PI * 0.94, PI * 0.06, 13)): e = Sp(0.045, 0.045, 0.045, x + np.cos(a) * (w / 2 - 0.14), hh - w * 0.32 + np.sin(a) * (w * 0.32 - 0.14), FOND + 0.09, 0, H("#FFF0C4"), 10, 7, glow=1.0); ms.append(e)
    for k in range(9): a = 0.42 + k * (PI - 0.84) / 8; ms.append(St(0.05 + 0.03 * (k % 3 == 0), np.cos(a) * 1.10, 1.55 + np.sin(a) * 0.72, FOND + 0.07, 0, OR2, 0.02))
    return ms


def rideau(s=1):
    """Un grand rideau de velours et son embrasse."""
    V = []; n = 26; m = 12; hx = 2.7; g = np.linspace(0, 1, n)
    P = np.array([[[(u * 0.92 * (1 - 0.42 * np.exp(-((v - 0.42) / 0.20) ** 2))) , hx * v, 0.075 * np.sin(u * 30) * (0.5 + 0.5 * (1 - v)) + 0.03] for u in g] for v in np.linspace(0, 1, m)], np.float32); v = P.reshape(-1, 3); v[:, 0] *= s; I = []
    for i in range(m - 1):
        for k in range(n - 1): a = i * n + k; I += [(a, a + 1, a + n), (a + 1, a + n + 1, a + n)]
    I = np.array(I, np.uint32); I = np.concatenate([I, I[:, ::-1] + len(v)]); v = np.concatenate([v, v]); q = Sp(0.1, 0.1, 0.1, 0, 0, 0, 1, None, 6, 4); import copy; q = copy.deepcopy(q); q.v = v; q.f = I; q.c = np.ones((len(v), 4), np.float32); q.uv2 = np.zeros((len(v), 2), np.float32); q.uv2[:, 0] = 1
    if hasattr(q, "uv") and q.uv is not None: q.uv = np.zeros((len(v), 2), np.float32)
    q.recompute_normals(); return [q, B(0.62, 0.11, 0.20, s * 0.30, hx * 0.40, 0.03, 0, GOLD, r=0.03), Sp(0.06, 0.08, 0.06, s * 0.60, hx * 0.38, 0.08, 0, OR2, 10, 7)]


def comptoir():
    """Le comptoir en arc : marbre, velours, et une vitrine de gemmes sous la tablette."""
    ms = []; A = np.linspace(-0.62, 0.62, 13)
    for a in A: M = T(np.sin(a) * 2.55, 0, np.cos(a) * 2.55 - 2.55) @ Ry(np.degrees(a)); ms += incline([B(0.285, 0.94, 0.52, 0, 0.0, 0, 1, None, r=0.02), B(0.30, 0.10, 0.60, 0, 0.0, 0, 0, GOLD, r=0.02), B(0.30, 0.09, 0.68, 0, 0.94, 0, 0, MARBRE, r=0.03), B(0.30, 0.045, 0.62, 0, 0.89, 0, 0, GOLD, r=0.01), B(0.17, 0.46, 0.03, 0, 0.26, 0.262, 0, PERLE, r=0.02)], M)
    for k, a in enumerate(A[1::2]): M = T(np.sin(a) * 2.55, 0, np.cos(a) * 2.55 - 2.55) @ Ry(np.degrees(a)); ms += incline([gemme(0.070, 0, 0.49, 0.285, GEMMES[k % 6], 0.6, Rx(90))], M)
    # une petite caisse en coquillage et un bouquet
    ms += incline([La([(0, 0), (0.17, 0), (0.19, 0.05), (0.16, 0.17), (0, 0.20)], 0, 0, 0, 0, ROSE_, 20), B(0.22, 0.13, 0.03, 0, 0.12, 0.13, 0, H("#D4EEF8"), r=0.02, glow=0.8, M=Rx(-22)), Sp(0.03, 0.03, 0.03, 0, 0.215, 0, 0, OR2, 10, 7)], T(-0.98, 1.03, -0.20) @ Ry(-20))
    ms += incline([La([(0, 0), (0.07, 0), (0.09, 0.08), (0.055, 0.17), (0.07, 0.20), (0, 0.19)], 0, 0, 0, 0, CIEL_, 18)] + [m for k in range(7) for m in (Tu([(0, 0.16, 0), (np.sin(k * 0.9) * 0.10, 0.30 + 0.03 * (k % 3), np.cos(k * 0.9) * 0.09)], 0.008, 0, VERT_, 5, n=3), Sp(0.045, 0.040, 0.045, np.sin(k * 0.9) * 0.11, 0.33 + 0.03 * (k % 3), np.cos(k * 0.9) * 0.10, 0, H(("#F58FA8", "#FFF4EC", "#C9A2F5")[k % 3]), 10, 7))], T(1.02, 1.03, -0.22))
    return ms


def socle_():
    """Un socle rond ; son anneau s'allume."""
    return [La([(0, 0), (0.60, 0), (0.62, 0.05), (0.50, 0.10), (0.44, 0.16), (0.42, 0.44), (0.50, 0.50), (0.58, 0.53), (0.58, 0.60), (0, 0.60)], 0, 0, 0, 0, MARBRE, 34), La([(0.585, 0), (0.625, 0.012), (0.625, 0.038), (0.585, 0.05)], 0, 0.54, 0, 0, GOLD, 34), La([(0.425, 0), (0.462, 0.02), (0.462, 0.06), (0.425, 0.08)], 0, 0.26, 0, 0, GOLD, 30)]


def anneau(): return [La([(0.44, 0), (0.55, 0), (0.55, 0.016), (0.44, 0.016)], 0, 0, 0, 1, None, 40, glow=1.0)]


def estrade():
    """Une estrade basse pour les mannequins et les compagnons."""
    return [La([(0, 0), (1.30, 0), (1.32, 0.04), (1.30, 0.12), (1.22, 0.16), (0, 0.16)], 0, 0, 0, 0, MARBRE, 44, rz=0.72), La([(1.305, 0), (1.345, 0.012), (1.345, 0.035), (1.305, 0.05)], 0, 0.055, 0, 0, GOLD, 44, rz=0.72), La([(0, 0), (1.12, 0), (1.12, 0.02), (0, 0.025)], 0, 0.155, 0, 1, None, 44, rz=0.72)]


def lustre():
    """Un lustre de gouttes de cristal, trois etages de lumiere."""
    ms = [Cy(0.02, 0.02, 0.9, 0, 0.62, 0, 0, GOLD, 8), Sp(0.10, 0.10, 0.10, 0, 0.62, 0, 0, OR2, 14, 10)]
    for k, (R, y, n) in enumerate(((0.72, 0.18, 12), (0.48, 0.36, 9), (0.24, 0.52, 6))):
        ms += [Tu([(np.cos(a) * R, y, np.sin(a) * R) for a in np.linspace(0, 2 * PI, 33)], 0.022, 0, GOLD, 7, caps=False)] + [Tu([(np.cos(a) * R, y, np.sin(a) * R), (np.cos(a) * R * 0.5, y + 0.10, np.sin(a) * R * 0.5), (0, 0.66, 0)], 0.010, 0, GOLD, 5) for a in np.arange(3) * 2 * PI / 3 + k]
        for i in range(n):
            a = 2 * PI * i / n + k * 0.3; x, z = np.cos(a) * R, np.sin(a) * R; g = gemme(0.052, x, y - 0.12, z, "#FFF6E0", 1.0); ms += [g, Sp(0.030, 0.060, 0.030, x, y + 0.055, z, 0, H("#FFF0C4"), 9, 7, glow=1.0)]
    return ms + [gemme(0.10, 0, 0.02, 0, "#F7D6F0", 1.0)]


def miroir():
    P = [(np.cos(a) * 0.46, 1.10 + np.sin(a) * 0.78) for a in np.linspace(0, 2 * PI, 37)]
    ms = [Tu([(x, y, 0) for x, y in P], 0.052, 0, GOLD, 9, caps=False), Ex(P[:-1], 0.03, 0, 0, 0, 0, H("#A9C8E6"), 0.0), Ex([(-0.30, 0.62), (-0.12, 0.52), (0.24, 1.62), (0.06, 1.72)], 0.034, 0, 0, 0, 0, H("#D3E8F6"), 0.0), Ex([(-0.06, 0.46), (0.00, 0.43), (0.34, 1.46), (0.28, 1.50)], 0.034, 0, 0, 0, 0, H("#D3E8F6"), 0.0)]
    ms += [Tu([(s * 0.50, 1.10, 0), (s * 0.54, 0.6, 0), (s * 0.44, 0.10, 0.02), (s * 0.30, 0.03, 0.22)], 0.034, 0, GOLD, 8) for s in (-1, 1)] + [Tu([(s * 0.44, 0.10, 0.02), (s * 0.32, 0.03, -0.22)], 0.030, 0, GOLD, 8, n=3) for s in (-1, 1)] + [St(0.12, 0, 1.98, 0, 0, OR2, 0.05)]
    return ms


def coffre_pieces():
    """Le coffre aux piecettes : une vague d'or qui en deborde."""
    ms = [B(1.20, 0.46, 0.72, 0, 0.06, 0, 1, None, r=0.05), B(1.28, 0.08, 0.80, 0, 0.0, 0, 0, GOLD, r=0.02), B(1.28, 0.08, 0.80, 0, 0.48, 0, 0, GOLD, r=0.02)] + [B(0.10, 0.50, 0.78, x, 0.04, 0, 0, GOLD, r=0.02) for x in (-0.46, 0.46)] + [gemme(0.085, 0, 0.30, 0.38, "#F0567A", 0.6, Rx(90))]
    ms += incline([Ex([(0.36 - 0.36 * np.cos(a), 0.30 * np.sin(a)) for a in np.linspace(0, PI, 15)], 1.20, 0, 0, 0, 1, None, 0.02, M=Ry(-90))], T(0, 0.56, -0.36) @ Rx(-62))
    rng = np.random.default_rng(6)
    for k in range(64):
        a, r = rng.random() * 2 * PI, np.sqrt(rng.random()); x, z = np.cos(a) * r * 0.54, np.sin(a) * r * 0.30; ms.append(La([(0, 0), (0.085, 0), (0.085, 0.022), (0.062, 0.022), (0.060, 0.016), (0, 0.016)], 0, 0, 0, 0, GOLD if k % 3 else OR2, 16, M=T(x, 0.52 + 0.20 * (1 - r) + 0.03 * rng.random(), z) @ Ry(rng.random() * 360) @ Rx(-18 + 36 * rng.random())))
    for x, z, ax in ((0.86, 0.30, 8), (0.72, 0.52, 80), (-0.80, 0.46, 12), (1.02, 0.02, 5)): ms.append(La([(0, 0), (0.085, 0), (0.085, 0.022), (0.062, 0.022), (0.060, 0.016), (0, 0.016)], 0, 0, 0, 0, OR2, 16, M=T(x, 0.02 if ax < 40 else 0.085, z) @ Rx(ax if ax > 40 else 0)))
    return ms


def piecette(x, y, z, M=None, c=None):
    """Une piecette d'or, son bord et son creux."""
    return La([(0, 0), (0.085, 0), (0.085, 0.022), (0.062, 0.022), (0.060, 0.016), (0, 0.016)], 0, 0, 0, 0, GOLD if c is None else c, 16, M=T(x, y, z) @ (M if M is not None else np.eye(4)))


def tas():
    """Un tas de piecettes : des piles bancales, et celles qui ont roule."""
    rng = np.random.default_rng(11); ms = []
    for x, z, n in ((0, 0, 8), (0.17, 0.05, 5), (-0.16, 0.07, 6), (0.03, 0.18, 4), (-0.06, -0.17, 5), (0.20, -0.13, 3), (-0.24, -0.09, 2), (0.14, 0.23, 2)):
        for k in range(n): ms.append(piecette(x + rng.uniform(-0.014, 0.014), 0.0225 * k, z + rng.uniform(-0.014, 0.014), c=GOLD if (k + n) % 3 else OR2))
    for x, z, ax, az in ((0.36, 0.10, 6, 0), (-0.36, 0.13, 4, 8), (0.02, 0.36, 74, 0), (0.33, -0.20, 5, -6), (-0.20, 0.30, 7, 0)): ms.append(piecette(x, 0.004 if ax < 40 else 0.080, z, Rx(ax) @ Rz(az), OR2))
    return ms


def bourse():
    """Une bourse de velours, son cordon d'or, et ce qui deborde."""
    rng = np.random.default_rng(5)
    ms = [La([(0, 0), (0.17, 0.0), (0.27, 0.07), (0.29, 0.18), (0.23, 0.31), (0.125, 0.40), (0.115, 0.43), (0.17, 0.50), (0.215, 0.55), (0.190, 0.55), (0.10, 0.46), (0, 0.44)], 0, 0, 0, 1, None, 26), La([(0.112, 0), (0.142, 0.012), (0.142, 0.034), (0.112, 0.046)], 0, 0.394, 0, 0, GOLD, 26)]
    ms += [Tu([(0.02 * s, 0.415, 0.13), (0.09 * s, 0.36, 0.23), (0.10 * s, 0.25, 0.285)], 0.013, 0, GOLD, 7) for s in (-1, 1)] + [Sp(0.028, 0.034, 0.028, 0.10 * s, 0.235, 0.288, 0, OR2, 9, 7) for s in (-1, 1)] + [St(0.085, 0, 0, 0, 0, OR2, 0.02, M=T(0, 0.185, 0.284) @ Rx(-6))]
    for k in range(11): a = k * 2.4; r = 0.10 * np.sqrt(rng.random()); ms.append(piecette(np.cos(a) * r, 0.49 + 0.012 * (k % 5), np.sin(a) * r, Rx(rng.uniform(-28, 28)) @ Rz(rng.uniform(-28, 28)), OR2 if k % 3 == 0 else GOLD))
    for x, z, ax in ((0.33, 0.16, 6), (-0.31, 0.20, 5), (0.20, 0.33, 8)): ms.append(piecette(x, 0.004, z, Rx(ax), OR2))
    return ms


def fauteuil():
    """Une bergere de velours, pour ceux qui attendent."""
    ms = [B(0.92, 0.20, 0.78, 0, 0.26, 0.02, 1, None, r=0.08), B(0.96, 0.10, 0.82, 0, 0.18, 0.02, 0, GOLD, r=0.03)] + [La([(0, 0), (0.035, 0), (0.055, 0.12), (0.03, 0.20), (0, 0.20)], x, 0, z, 0, GOLD, 10) for x in (-0.38, 0.38) for z in (-0.28, 0.34)]
    ms += incline([Ex([(-0.44, 0), (0.44, 0), (0.47, 0.42), (0.34, 0.66), (0.0, 0.76), (-0.34, 0.66), (-0.47, 0.42)], 0.16, 0, 0, 0, 1, None, 0.06)] + [Sp(0.028, 0.028, 0.020, x, y, 0.085, 0, OR2, 9, 6) for x, y in ((-0.20, 0.26), (0.20, 0.26), (0, 0.42), (-0.20, 0.54), (0.20, 0.54), (0, 0.16))], T(0, 0.40, -0.32) @ Rx(-10))
    for s in (-1, 1): ms += [Sp(0.10, 0.10, 0.36, s * 0.46, 0.56, 0.04, 1, None, 14, 10), B(0.13, 0.26, 0.62, s * 0.46, 0.30, 0.02, 1, None, r=0.05), Sp(0.045, 0.045, 0.045, s * 0.46, 0.56, 0.40, 0, OR2, 10, 7)]
    return ms


def tapis():
    ms = [B(1.30, 0.016, 3.0, 0, 0, 0, 1, None, r=0.0), B(1.10, 0.020, 2.84, 0, 0, 0, 0, GOLD, r=0.0), B(1.04, 0.024, 2.78, 0, 0, 0, 1, None, r=0.0)]
    return ms


def panneau_rayon():
    """La petite plaque doree posee devant chaque rayon."""
    return [Cy(0.016, 0.016, 0.80, 0, 0, 0, 0, GOLD, 8), La([(0, 0), (0.15, 0), (0.13, 0.02), (0, 0.03)], 0, 0, 0, 0, GOLD, 18), B(0.86, 0.30, 0.05, 0, 0.74, 0, 0, PRUNE, r=0.05), Tu([(x, y, 0.0) for x, y in ((-0.43, 0.74), (0.43, 0.74), (0.43, 1.04), (-0.43, 1.04), (-0.43, 0.74))], 0.020, 0, GOLD, 6, n=40)]


def main(what):
    if "bat" in what: b.main(["galerie"])
    if "salle" in what:
        out = {}
        for k, f, sol in (("salle", salle, None), ("rideau_g", lambda: rideau(1), None), ("rideau_d", lambda: rideau(-1), None), ("comptoir", comptoir, 0.0), ("socle", socle_, 0.0), ("anneau", anneau, None), ("estrade", estrade, 0.0), ("lustre", lustre, None), ("miroir", miroir, 0.0), ("coffre_pieces", coffre_pieces, 0.0), ("tas", tas, 0.0), ("bourse", bourse, 0.0), ("fauteuil", fauteuil, 0.0), ("tapis", tapis, None), ("plaque", panneau_rayon, 0.0)):
            m = merge(f(), "objet"); 
            if k not in ("anneau", "tapis"): vertex_ao([m], 20, 0.8, 0.75, ground=sol)
            g = m.uv2[:, 1] > 0.3; m.c[g, 3] = 1; out[k] = m
        print("galerie_salle.glb", save_static(os.path.join(ROOT, "assets/models/galerie_salle.glb"), out))


if __name__ == "__main__":
    main(sys.argv[1:] or ["bat", "salle"])
