"""La parade du samedi (0.26) : quatre chars, ce qui les decore, et les barrieres du public.

python3 tools/art/parade.py    -> assets/models/parade.glb
L'avant est vers +Z. Zones : 1 la couleur du char, 2 sa couleur claire, 3 sa touche vive ; 0 garde sa couleur.
Le siege, l'avant, le dessus et les cotes de chaque char sont dans Char.FORMES.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, OUT, WHITE, GOLD, H, finish, save_static, PI, roue  # noqa: E402
from recre import facette, CREME, BOIS, BOIS_C, BOIS_F  # noqa: E402
from fetes25 import coeur_pts, coeur_rond  # noqa: E402
from fetes import noeud, fleurette  # noqa: E402

sin, cos = np.sin, np.cos
_Sp, _Cy, _Tu, _St, _B = Sp, Cy, Tu, St, B      # douze chars peuvent defiler ensemble : chaque rondeur prend moins de facettes


def Sp(rx, ry, rz, x=0, y=0, z=0, zone=2, c=None, seg=12, rings=8, glow=0.0):
    g = max(rx, ry, rz); k = 0.42 if g < 0.05 else 0.52 if g < 0.12 else 0.62; return _Sp(rx, ry, rz, x, y, z, zone, c, max(5, round(seg * k)), max(3, round(rings * k)), glow)


def B(w, h, d, x=0, y=0, z=0, zone=2, c=None, r=0.02, seg=1, glow=0.0, M=None): return _B(w, h, d, x, y, z, zone, c, r, min(seg, 2), glow, M)
def Cy(r0, r1, h, x=0, y=0, z=0, zone=2, c=None, seg=12, glow=0.0, M=None, b=0.012): return _Cy(r0, r1, h, x, y, z, zone, c, max(6, round(seg * 0.55)), glow, M, b)
def Tu(path, r, zone=2, c=None, seg=6, n=None, glow=0.0, caps=True): return _Tu(path, r, zone, c, max(4, round(seg * 0.62)), max(2, round((n or len(path)) * 0.55)) if (n or len(path)) > 4 else n, glow, caps)


NOIR = H("#3A2B4F"); GRIS = H("#C9D0DE"); PNEU = H("#4A4664"); ROSE_F = H("#FF7FA8"); CHOCO = H("#8A5440"); ROUGE = H("#F0564F"); VERT = H("#6FB35C")
VIVES = [H("#FF6F7D"), H("#FFC23D"), H("#5FC79B"), H("#5B9BE8"), H("#B283F0"), H("#FF9E5E")]


def essieu():
    """Deux roues et leur axe ; le centre est a l'origine, elles tournent autour de X."""
    ms = []
    for s in (-1, 1):
        M = T(s * 0.60, 0, 0) @ Rz(90) @ T(0, -0.07, 0); ms += [Cy(0.235, 0.235, 0.14, 0, 0, 0, 0, PNEU, 26, M=M, b=0.035), Cy(0.155, 0.155, 0.155, 0, 0, 0, 0, CREME, 22, M=T(s * 0.604, 0, 0) @ Rz(90) @ T(0, -0.078, 0), b=0.012)]
        for k in range(5): a = k * 72; ms.append(B(0.018, 0.105, 0.036, 0, 0, 0, 3, None, 0.006, M=T(s * 0.685, 0, 0) @ Rx(a) @ T(0, 0.018, 0)))
        ms.append(Sp(0.03, 0.045, 0.045, s * 0.688, 0, 0, 0, GOLD, 12, 8))
    return ms


def jupe(y0, h, w, l, zone=1, r=0.10):
    """Le bas d'un char : une caisse longue, arrondie, sans rien de pointu."""
    return B(w, h, l, 0, y0, 0, zone, None, r, 3)


# --------------------------------------------------------------------------- les chars
def cabriolet():
    ms = [jupe(0.20, 0.36, 1.18, 2.62, 1, 0.14), B(1.02, 0.24, 1.00, 0, 0.50, 0.74, 1, None, 0.11, 3), B(1.06, 0.20, 0.62, 0, 0.50, -0.96, 1, None, 0.09, 3)]
    for s in (-1, 1):
        for z in (0.82, -0.82): m = ellipsoid((0.20, 0.25, 0.40), (s * 0.55, 0.36, z), 18, 10, "objet", (1, 1, 1)); ms.append(z2(m, 2))
        ms += [B(0.10, 0.07, 1.06, s * 0.60, 0.25, 0, 0, GRIS, 0.03, 2), Sp(0.135, 0.135, 0.10, s * 0.36, 0.64, 1.22, 0, GRIS, 20, 12), Sp(0.112, 0.112, 0.07, s * 0.36, 0.64, 1.275, 0, H("#FFF3C4"), 20, 12, glow=0.7), Sp(0.055, 0.055, 0.04, s * 0.46, 0.50, -1.30, 0, ROUGE, 12, 8, glow=0.5)]
    ms += [Tu([(-0.52, 0.34, 1.34), (0, 0.33, 1.40), (0.52, 0.34, 1.34)], 0.045, 0, GRIS, 10, n=12), Tu([(-0.50, 0.33, -1.34), (0, 0.32, -1.38), (0.50, 0.33, -1.34)], 0.042, 0, GRIS, 10, n=12)]
    ms += [B(0.030, 0.19, 0.03, -0.15 + 0.06 * k, 0.45, 1.315, 0, GRIS, 0.008) for k in range(6)] + [St(0.10, 0, 0.72, 1.20, 3, None, 0.05, glow=0.4)]
    ms += [B(1.00, 0.15, 0.46, 0, 0.50, -0.30, 3, None, 0.06, 3), B(1.00, 0.44, 0.15, 0, 0.56, -0.60, 3, None, 0.07, 3)] + [Tu([(x, 0.645, -0.10), (x, 0.66, -0.30), (x, 0.99, -0.52)], 0.010, 0, CREME, 5, n=8) for x in (-0.25, 0, 0.25)]
    ms += [Tu([(-0.50, 0.70, 0.26), (-0.47, 1.02, 0.14), (0, 1.06, 0.12), (0.47, 1.02, 0.14), (0.50, 0.70, 0.26)], 0.024, 0, GRIS, 8, n=26), Tu([(0.0 + 0.135 * cos(t), 0.86 + 0.11 * sin(t), 0.06 - 0.08 * sin(t)) for t in np.linspace(0, 2 * PI, 22)], 0.018, 0, NOIR, 7)]
    return ms


def gateau():
    ms = [jupe(0.20, 0.20, 1.22, 2.56, 2, 0.09), Cy(0.60, 0.60, 0.04, 0, 0.40, -0.25, 0, CREME, 40)]
    ms += [Cy(0.57, 0.57, 0.40, 0, 0.42, -0.25, 1, None, 44, b=0.05), Cy(0.41, 0.41, 0.32, 0, 0.82, -0.25, 2, None, 38, b=0.045)]
    for R, y, n, d in ((0.57, 0.80, 12, 0.13), (0.41, 1.12, 9, 0.11)):                    # le glacage coule
        pts = [(sin(a) * (R + 0.012), y - d * (0.5 + 0.5 * sin(a * n)) * (0.75 + 0.25 * sin(a * 3 + 1)), -0.25 + cos(a) * (R + 0.012)) for a in np.linspace(0, 2 * PI, n * 9 + 1)]; ms += [Tu(pts, 0.048, 0, CREME, 8), Cy(R + 0.018, R + 0.018, 0.05, 0, y, -0.25, 0, CREME, 40, b=0.02)]
    for k in range(8): a = k * 2 * PI / 8 + 0.39; x, z = sin(a) * 0.50, -0.25 + cos(a) * 0.50; ms += [Sp(0.075, 0.055, 0.075, x, 0.865, z, 0, CREME, 12, 7), Sp(0.045, 0.045, 0.045, x, 0.925, z, 0, ROUGE, 12, 8)]
    for k in range(14): a = k * 2.399; R = 0.575; ms.append(Sp(0.026, 0.026, 0.014, sin(a) * R, 0.50 + 0.16 * ((k * 7) % 5) / 5, -0.25 + cos(a) * R, 3, None, 8, 6))
    # devant, trois bougies et une part de gateau ; derriere, des sucettes
    for s in (-1, 0, 1): ms += [Cy(0.045, 0.045, 0.30, s * 0.34, 0.40, 1.02, 3 if s else 0, None if s else ROSE_F, 14), Sp(0.030, 0.052, 0.030, s * 0.34, 0.755, 1.02, 0, H("#FFD166"), 10, 8, glow=1.0)]
    for s in (-1, 1):
        ms += [Cy(0.022, 0.022, 0.60, s * 0.42, 0.40, -1.06, 0, WHITE, 10), Cy(0.16, 0.16, 0.06, 0, 0, 0, 3, None, 26, M=T(s * 0.42, 1.10, -1.03) @ Rx(90) @ T(0, -0.03, 0))]
        ms.append(Tu([(s * 0.42 + cos(t) * 0.135 * (1 - t / 14), 1.10 + sin(t) * 0.135 * (1 - t / 14), -0.99) for t in np.linspace(0, 13, 44)], 0.013, 0, WHITE, 5))
    return ms


def bateau():
    V, F_ = [], []; nz, nx = 22, 10; L, W, Hh = 1.42, 0.62, 0.50
    for i in range(nz + 1):
        t = -1 + 2 * i / nz; w = W * (1 - max(0, t) ** 2.4) ** 0.62 * (1 - max(0, -t) ** 5 * 0.35); y1 = 0.68 + 0.16 * max(0, t) ** 2 + 0.07 * max(0, -t) ** 2
        for j in range(nx + 1): a = -PI / 2 + PI * j / nx; V.append((sin(a) * w, y1 - Hh * cos(a) ** 0.55, t * L))
    for i in range(nz):
        for j in range(nx): a = i * (nx + 1) + j; F_ += [(a, a + 1, a + nx + 2), (a, a + nx + 2, a + nx + 1)]
    m = facette(V, F_, WHITE)
    if np.mean(m.n[:, 1]) > 0: m.f = m.f[:, ::-1]; m.n = -m.n
    ms = [z2(m, 1)]; bord = [(s * W * (1 - max(0, t) ** 2.4) ** 0.62 * (1 - max(0, -t) ** 5 * 0.35), 0.68 + 0.16 * max(0, t) ** 2 + 0.07 * max(0, -t) ** 2, t * L) for s, ts in ((1, np.linspace(-1, 1, 24)), (-1, np.linspace(1, -1, 24))) for t in ts]
    ms += [Tu(bord + [bord[0]], 0.042, 2, None, 8, n=110), B(0.98, 0.04, 2.16, 0, 0.56, -0.22, 0, BOIS_C, 0.01), B(0.66, 0.04, 0.60, 0, 0.58, 0.88, 0, BOIS_C, 0.01), B(0.86, 0.12, 0.30, 0, 0.60, -0.28, 0, BOIS, 0.03, 2)]
    for k in range(6): ms.append(B(0.90, 0.006, 0.014, 0, 0.60, -1.10 + 0.34 * k, 0, BOIS_F, 0.002))
    ms += [Cy(0.045, 0.034, 1.62, 0, 0.58, -0.86, 0, BOIS, 14), Sp(0.06, 0.06, 0.06, 0, 2.24, -0.86, 0, GOLD, 14, 9), Cy(0.026, 0.026, 1.12, 0, 0, 0, 0, BOIS, 10, M=T(-0.56, 1.98, -0.84) @ Rz(-90)), Cy(0.026, 0.026, 1.20, 0, 0, 0, 0, BOIS, 10, M=T(-0.60, 1.12, -0.84) @ Rz(-90))]
    S_, G_ = [], []; nu, nv = 10, 8                                        # la voile gonflee, a rayures
    for z_ in range(5):
        V, F_ = [], []
        for j in range(nv + 1):
            for i in range(3): u = (z_ + i / 2) / 5; v = j / nv; V.append((-0.54 + 1.08 * u, 1.14 + 0.82 * v, -0.80 + 0.24 * sin(PI * u) * sin(PI * v) ** 0.8))
        for j in range(nv):
            for i in range(2): a = j * 3 + i; F_ += [(a, a + 1, a + 4), (a, a + 4, a + 3)]
        n = len(V); V2 = V + [(x, y, z - 0.008) for x, y, z in V]; F2 = F_ + [(n + a, n + c, n + b) for a, b, c in F_]; ms.append(z2(facette(V2, F2, WHITE), 3 if z_ % 2 == 0 else 2))
    ms += [Tu([(0.0 + 0.17 * cos(t), 0.94 + 0.17 * sin(t), 0.34) for t in np.linspace(0, 2 * PI, 26)], 0.022, 0, BOIS_F, 7), Cy(0.03, 0.03, 0.34, 0, 0.60, 0.34, 0, BOIS_F, 10), Sp(0.04, 0.04, 0.04, 0, 0.94, 0.34, 0, GOLD, 12, 8)] + [Tu([(0.20 * cos(k * PI / 3 + 0.3) * -1, 0.94 + 0.20 * sin(k * PI / 3 + 0.3) * -1, 0.34), (0.20 * cos(k * PI / 3 + 0.3), 0.94 + 0.20 * sin(k * PI / 3 + 0.3), 0.34)], 0.011, 0, BOIS_F, 5, n=2) for k in range(3)]
    for s in (-1, 1): ms += [Tu([(s * (0.665 + 0.0 * cos(t)), 0.44 + 0.135 * sin(t), 0.10 + 0.135 * cos(t)) for t in np.linspace(0, 2 * PI, 24)], 0.040, 3, None, 8), Sp(0.10, 0.10, 0.03, s * 0.30, 0.60, 1.20, 0, WHITE, 14, 9), Sp(0.05, 0.055, 0.02, s * 0.30, 0.60, 1.232, 0, NOIR, 10, 7)]
    return ms


def escargot():
    ms = []; m = ellipsoid((0.44, 0.27, 1.30), (0, 0.36, 0.06), 24, 12, "objet", (1, 1, 1)); m.v[:, 1] = np.maximum(m.v[:, 1], 0.17); ms.append(z2(m, 2))
    m = ellipsoid((0.33, 0.50, 0.32), (0, 0.74, 1.10), 22, 14, "objet", (1, 1, 1)); ms.append(z2(m, 2))
    for s in (-1, 1):
        ms += [Tu([(s * 0.13, 1.08, 1.12), (s * 0.18, 1.34, 1.16), (s * 0.20, 1.52, 1.20)], 0.042, 2, None, 10, n=8), Sp(0.13, 0.14, 0.12, s * 0.205, 1.60, 1.22, 0, WHITE, 18, 12), Sp(0.066, 0.080, 0.05, s * 0.200, 1.60, 1.315, 0, NOIR, 14, 9), Sp(0.022, 0.026, 0.02, s * 0.200 + 0.02, 1.635, 1.358, 0, WHITE, 8, 6), Sp(0.075, 0.05, 0.03, s * 0.19, 0.72, 1.385, 0, ROSE_F, 12, 8)]
    ms.append(Tu([(0.12 * cos(t), 0.72 - 0.07 * sin(t), 1.408 + 0.012 * sin(t)) for t in np.linspace(0, PI, 12)], 0.018, 0, CHOCO, 7))
    # la coquille : une grosse spirale dressee
    ms += [Sp(0.45, 0.74, 0.74, 0, 1.02, -0.52, 1, None, 30, 18)]
    for s in (-1, 1):
        q = [(s * (0.435 * np.sqrt(max(0.02, 1 - (r / 0.74) ** 2)) + 0.022), 1.02 + r * sin(t), -0.52 + r * cos(t)) for t, r in ((u, 0.70 * (1 - u / 17.5)) for u in np.linspace(0, 16.2, 96))]; ms += [Tu(q, 0.040, 3, None, 8, n=96), Sp(0.05, 0.085, 0.085, s * 0.46, 1.02, -0.52, 3, None, 14, 9)]
    ms += [B(0.58, 0.13, 0.50, 0, 0.60, 0.44, 3, None, 0.06, 3), Tu([(-0.20, 0.96, 0.84), (0, 0.90, 0.80), (0.20, 0.96, 0.84)], 0.020, 0, CHOCO, 7, n=10)]
    for s in (-1, 1): ms.append(Tu([(s * 0.20, 0.96, 0.84), (s * 0.27, 0.86, 1.06)], 0.016, 0, CHOCO, 6, n=3))
    return ms + [St(0.085, 0, 0.60, 0.70, 0, GOLD, 0.03, glow=0.4)]


# --------------------------------------------------------------------------- devant
def couronne():
    ms = [Tu([(0.30 * cos(t), 0.30 * sin(t), 0) for t in np.linspace(0, 2 * PI, 40)], 0.050, 0, VERT, 8)]
    for k in range(11): a = k * 2 * PI / 11; ms += fleurette(0.30 * cos(a), 0.30 * sin(a), 0.055, 0.085, VIVES[k % 6]) if False else [Sp(0.040, 0.040, 0.022, 0.30 * cos(a) + 0.050 * cos(b), 0.30 * sin(a) + 0.050 * sin(b), 0.060, 0, VIVES[k % 6], 8, 5) for b in np.linspace(0, 2 * PI, 6)[:-1]] + [Sp(0.030, 0.030, 0.026, 0.30 * cos(a), 0.30 * sin(a), 0.076, 0, GOLD, 8, 6)]
    return ms


def grand_noeud():
    ms = [Sp(0.085, 0.10, 0.08, 0, 0, 0.02, 3, None, 16, 10)]
    for s in (-1, 1):
        ms += [Ex([(0, -0.04), (s * 0.16, 0.16), (s * 0.36, 0.20), (s * 0.40, 0.0), (s * 0.36, -0.20), (s * 0.16, -0.16), (0, 0.04)][::s], 0.10, 0, 0, 0, 3, None, 0.035), Ex([(s * 0.02, -0.02), (s * 0.12, -0.42), (s * 0.20, -0.34), (s * 0.28, -0.40), (s * 0.10, 0.0)][::s], 0.04, 0, 0, -0.03, 3, None, 0.012)]
    return ms


def gros_yeux():
    ms = []
    for s in (-1, 1): ms += [Sp(0.21, 0.24, 0.13, s * 0.22, 0.14, 0, 0, WHITE, 24, 15), Sp(0.10, 0.13, 0.06, s * 0.19, 0.12, 0.105, 0, NOIR, 18, 12), Sp(0.035, 0.042, 0.022, s * 0.19 + 0.035, 0.175, 0.160, 0, WHITE, 10, 7), Tu([(s * 0.06, 0.42, 0.05), (s * 0.24, 0.47, 0.05), (s * 0.40, 0.40, 0.03)], 0.030, 0, CHOCO, 8, n=10)]
    return ms


def coeur_avant():
    m = coeur_rond(0.62, 0, H("#F0506E"), 0.46, glow=0.35); m.transform(T(0, -0.30, 0)); return [m] + [St(0.06, s * 0.36, 0.16 + 0.12 * k, 0.0, 0, GOLD, 0.03, glow=0.6) for s, k in ((-1, 0), (1, 1))]


def trompettes():
    ms = []
    for s in (-1, 1): ms += [La([(0.0, 0), (0.022, 0), (0.026, 0.30), (0.055, 0.42), (0.15, 0.52), (0.135, 0.52), (0.04, 0.42), (0.0, 0.40)], 0, 0, 0, 0, GOLD, 24, M=T(s * 0.16, 0.0, 0.0) @ Ry(s * 16) @ Rx(68), glow=0.15), Sp(0.05, 0.05, 0.05, s * 0.155, -0.005, -0.02, 3, None, 12, 8)]
    return ms + [B(0.44, 0.05, 0.08, 0, -0.03, 0, 0, BOIS_F, 0.02, 2)]


# --------------------------------------------------------------------------- au-dessus (pose sur le char, au milieu de l'arriere)
def ballon(x, y, z, r, c, zone=0): return [Sp(r, r * 1.14, r, x, y, z, zone, c, 16, 11, glow=0.08), Cy(r * 0.16, r * 0.04, r * 0.16, x, y - r * 1.24, z, zone, c, 8)]


def arche_ballons():
    ms = []
    for k in range(15):
        t = PI * k / 14; r = 0.165 if k % 2 == 0 else 0.135; ms += ballon(0.84 * cos(t), 0.20 + 1.66 * sin(t) ** 0.72, 0, r, [None, None, None][k % 3], [1, 2, 3][k % 3])
    for k in range(14): t = PI * (k + 0.5) / 14; s = 1 if k % 2 == 0 else -1; ms += [Sp(0.085, 0.095, 0.085, 0.84 * cos(t), 0.20 + 1.66 * sin(t) ** 0.72, s * 0.11, 0, VIVES[k % 6], 12, 8)]
    return ms


def grappe_ballons():
    ms = []; P = [(0, 2.02, 0), (-0.27, 1.90, 0.06), (0.28, 1.92, -0.04), (-0.13, 1.72, 0.20), (0.15, 1.70, 0.22), (-0.16, 2.22, -0.10), (0.17, 2.24, -0.06), (0.0, 1.78, -0.24), (-0.38, 2.14, -0.08), (0.40, 2.16, 0.06)]
    for k, p in enumerate(P): ms += ballon(*p, 0.185, VIVES[k % 6]) + [Tu([(p[0], p[1] - 0.25, p[2]), (p[0] * 0.35, 1.05, p[2] * 0.35), (0, 0.10, 0)], 0.006, 0, CREME, 4, n=7)]
    return ms + [Cy(0.07, 0.05, 0.14, 0, 0, 0, 3, None, 14)]


def etoile_geante():
    ms = [Cy(0.045, 0.036, 1.45, 0, 0, 0, 0, WHITE, 14), St(0.56, 0, 1.86, 0, 0, GOLD, 0.16, glow=0.55)]
    for s in (-1, 1): ms += [Sp(0.045, 0.060, 0.03, s * 0.12, 1.90, 0.095, 0, NOIR, 10, 8), Sp(0.05, 0.03, 0.02, s * 0.22, 1.80, 0.090, 0, ROSE_F, 10, 6)]
    ms.append(Tu([(0.09 * cos(t), 1.80 - 0.05 * sin(t), 0.098) for t in np.linspace(0, PI, 10)], 0.014, 0, NOIR, 6))
    for k in range(4): a = k * PI / 2 + 0.5; ms.append(Tu([(0, 1.30, 0), (sin(a) * 0.30, 1.02, cos(a) * 0.30), (sin(a + 0.3) * 0.62, 0.34, cos(a + 0.3) * 0.62)], 0.018, [1, 2, 3, 1][k], None, 6, n=12))
    return ms


def parasol():
    ms = [Cy(0.040, 0.034, 1.72, 0, 0, 0, 0, WHITE, 14), Sp(0.055, 0.075, 0.055, 0, 2.10, 0, 0, GOLD, 14, 9)]; n = 10
    for k in range(n):
        V, F_ = [], []; nu, nv = 4, 7
        for j in range(nv + 1):
            t = j / nv
            for i in range(nu + 1): a = (k + i / nu) * 2 * PI / n; r = 0.95 * sin(t * PI / 2); V.append((sin(a) * r, 2.06 - 0.52 * (1 - cos(t * PI / 2)) - 0.05 * sin(PI * i / nu) * t, cos(a) * r))
        for j in range(nv):
            for i in range(nu): p = j * (nu + 1) + i; F_ += [(p, p + nu + 1, p + nu + 2), (p, p + nu + 2, p + 1)]
        m = facette(V, F_, WHITE); ms.append(z2(m, 1 if k % 2 == 0 else 2)); m2 = facette([(x, y - 0.012, z) for x, y, z in V], [(a, c, b) for a, b, c in F_], WHITE); ms.append(z2(m2, 1 if k % 2 == 0 else 2)); a = (k + 0.5) * 2 * PI / n; ms.append(Sp(0.032, 0.040, 0.032, sin(a) * 0.95, 1.47, cos(a) * 0.95, 3, None, 8, 6))
    return ms


def arc_ciel():
    ms = []; C = [H("#FF6B6B"), H("#FFA94D"), H("#FFD93D"), H("#6BCB77"), H("#4D96FF"), H("#9B6DFF")]
    for k, c in enumerate(C): r = 0.90 - k * 0.082; ms.append(Tu([(r * cos(t), 0.46 + 1.42 * r / 0.9 * sin(t), 0) for t in np.linspace(0, PI, 36)], 0.047, 0, c, 8, glow=0.12))
    for s in (-1, 1): ms += [Sp(0.20, 0.16, 0.18, s * 0.70 + dx, 0.38 + dy, dz, 0, WHITE, 14, 9) for dx, dy, dz in ((0, 0, 0), (-0.17, -0.05, 0.05), (0.17, -0.04, 0.03), (0.02, 0.10, 0.02), (0.05, -0.06, 0.13))]
    return ms


def drapeaux():
    ms = []
    for s in (-1, 1):
        ms += [Cy(0.026, 0.020, 2.05, 0, 0, 0, 0, WHITE, 10, M=T(s * 0.42, 0, 0) @ Rz(-s * 9)), Sp(0.05, 0.05, 0.05, s * 0.74, 2.05, 0, 0, GOLD, 12, 8)]; V, F_ = [], []; nx, ny = 10, 4
        for e in (0.006, -0.006):
            for i in range(nx + 1):
                t = i / nx
                for j in range(ny + 1): V.append((s * (0.73 - 0.05 * j / ny * 1.0) - s * t * 0.66, 1.98 - 0.42 * j / ny - 0.10 * t, 0.07 * sin(t * 6.5) * t ** 0.5 + e))
        st = (nx + 1) * (ny + 1)
        for i in range(nx):
            for j in range(ny): p = i * (ny + 1) + j; q = p + ny + 1; F_ += [(p, p + 1, q + 1), (p, q + 1, q), (st + p, st + q + 1, st + p + 1), (st + p, st + q, st + q + 1)]
        ms += [z2(facette(V, F_, WHITE), 1 if s < 0 else 3), St(0.11, s * 0.40, 1.70, 0.075, 0, WHITE, 0.02), St(0.11, s * 0.40, 1.70, -0.075, 0, WHITE, 0.02)]
    return ms


# --------------------------------------------------------------------------- sur les cotes (un seul cote, le long de Z, pose en x = 0 ; l'autre est le meme, retourne)
def _pente(t, n=3): return -0.13 * abs(sin(t * n * PI))


def fanions():
    ms = [Tu([(0, _pente(t), -1.22 + 2.44 * t) for t in np.linspace(0, 1, 40)], 0.012, 0, CREME, 6)]
    for k in range(13): t = (k + 0.5) / 13; ms.append(Ex([(-0.075, 0), (0.075, 0), (0, -0.19)], 0.012, 0, 0, 0, 0, VIVES[k % 6], 0.003, M=T(0.006, _pente(t), -1.22 + 2.44 * t) @ Ry(90)))
    return ms


def fleurs():
    ms = [Tu([(0, _pente(t), -1.22 + 2.44 * t) for t in np.linspace(0, 1, 40)], 0.045, 0, VERT, 7)]
    for k in range(13):
        t = (k + 0.5) / 13; y, z = _pente(t), -1.22 + 2.44 * t; c = VIVES[(k * 5) % 6]; ms += [Sp(0.020, 0.036, 0.036, 0.045, y + 0.045 * sin(b), z + 0.045 * cos(b), 0, c, 7, 5) for b in np.linspace(0, 2 * PI, 6)[:-1]] + [Sp(0.022, 0.026, 0.026, 0.060, y, z, 0, GOLD, 7, 5)]
    return ms


def lampions():
    ms = [Tu([(0, _pente(t), -1.22 + 2.44 * t) for t in np.linspace(0, 1, 40)], 0.010, 0, NOIR, 5)]
    for k in range(9): t = (k + 0.5) / 9; y, z = _pente(t) - 0.10, -1.22 + 2.44 * t; ms += [Sp(0.072, 0.085, 0.072, 0.01, y, z, 0, VIVES[k % 6], 12, 8, glow=0.95), Cy(0.032, 0.032, 0.018, 0.01, y + 0.078, z, 0, GOLD, 10), Cy(0.032, 0.032, 0.018, 0.01, y - 0.094, z, 0, GOLD, 10)]
    return ms


def rubans():
    ms = []
    for k in range(3):
        V, F_ = [], []; n = 12; z0 = -1.22 + k * 0.8133
        for i in range(n + 1): t = i / n; d = sin(t * PI); V += [(0.0, 0.05, z0 + 0.8133 * t), (0.05 * d, -0.05 - 0.10 * d, z0 + 0.8133 * t), (0.02 * d, -0.07 - 0.23 * d, z0 + 0.8133 * t)]
        for i in range(n):
            for j in range(2): a = i * 3 + j; F_ += [(a, a + 3, a + 4), (a, a + 4, a + 1)]
        for inv in (0, 1): ms.append(z2(facette([(x - 0.006 * inv, y, z) for x, y, z in V], [(a, c, b) for a, b, c in F_] if inv else F_, WHITE), 3 if k % 2 == 0 else 2))
    return ms + [Sp(0.05, 0.065, 0.065, 0.02, 0.02, -1.22 + k * 0.8133, 0, GOLD, 12, 8) for k in range(4)]


def etoiles():
    ms = [Tu([(0, _pente(t), -1.22 + 2.44 * t) for t in np.linspace(0, 1, 40)], 0.010, 0, GOLD, 5)]
    for k in range(9): t = (k + 0.5) / 9; ms.append(St(0.10 if k % 2 == 0 else 0.075, 0, 0, 0, 0, GOLD if k % 2 == 0 else WHITE, 0.035, M=T(0.012, _pente(t) - 0.07, -1.22 + 2.44 * t) @ Ry(90) @ Rz(k * 17), glow=0.7))
    return ms


# --------------------------------------------------------------------------- le public
def barriere():
    """Trois poteaux dores et leur corde de velours."""
    ms = []
    for k in range(3): x = -1.3 + 1.3 * k; ms += [Cy(0.15, 0.13, 0.05, x, 0, 0, 0, GOLD, 20), Cy(0.030, 0.026, 0.74, x, 0.05, 0, 0, GOLD, 12), Sp(0.055, 0.055, 0.055, x, 0.82, 0, 0, GOLD, 14, 9)]
    for k in range(2): x = -1.3 + 1.3 * k; ms.append(Tu([(x + 1.3 * t, 0.72 - 0.20 * sin(PI * t), 0) for t in np.linspace(0, 1, 14)], 0.032, 0, H("#D9455F"), 8))
    return ms


def stand():
    """L'atelier de la parade : un grand ballon, des pots de peinture, un auvent a rayures."""
    ms = [B(2.3, 0.10, 1.5, 0, 0, 0, 0, BOIS_C, 0.03), B(1.9, 0.78, 0.50, 0, 0.10, 0.42, 1, None, 0.05, 2), B(2.02, 0.07, 0.62, 0, 0.88, 0.42, 0, BOIS, 0.025, 2)]
    for s in (-1, 1):
        for z in (0.62, -0.62): ms.append(Cy(0.045, 0.045, 2.05, s * 1.02, 0.10, z, 0, WHITE, 12))
    n = 8
    for k in range(n):
        V, F_ = [], []; x0, x1 = -1.22 + 2.44 * k / n, -1.22 + 2.44 * (k + 1) / n
        for j in range(9): t = j / 8; z = -0.84 + 1.72 * t; y = 2.40 - 0.42 * abs(2 * t - 1) ** 1.7; V += [(x0, y, z), ((x0 + x1) / 2, y + 0.015, z), (x1, y, z)]
        V += [(x0, 1.86, 0.90), ((x0 + x1) / 2, 1.78, 0.90), (x1, 1.86, 0.90)]
        for j in range(9):
            for i in range(2): a = j * 3 + i; F_ += [(a, a + 3, a + 4), (a, a + 4, a + 1)]
        m = facette(V, F_, WHITE); ms.append(z2(m, 1 if k % 2 == 0 else 2)); ms.append(z2(facette([(x, y - 0.012, z) for x, y, z in V], [(a, c, b) for a, b, c in F_], WHITE), 1 if k % 2 == 0 else 2))
    for k, c in enumerate(VIVES[:4]): x = -0.66 + 0.30 * k; ms += [Cy(0.085, 0.085, 0.15, x, 0.95, 0.42, 0, WHITE, 18), Cy(0.072, 0.072, 0.012, x, 1.095, 0.42, 0, c, 18, glow=0.2)]
    ms += ballon(0.62, 1.30, 0.42, 0.14, VIVES[0]) + ballon(0.86, 1.22, 0.40, 0.11, VIVES[3]) + [Tu([(0.62, 1.12, 0.42), (0.70, 0.95, 0.42)], 0.006, 0, CREME, 4, n=3), Tu([(0.86, 1.08, 0.40), (0.72, 0.95, 0.42)], 0.006, 0, CREME, 4, n=3)]
    return ms + [St(0.20, 0, 0.50, 0.68, 0, GOLD, 0.05, glow=0.4)]


PIECES = dict(essieu=essieu, cabriolet=cabriolet, gateau=gateau, bateau=bateau, escargot=escargot, couronne=couronne, grand_noeud=grand_noeud, gros_yeux=gros_yeux, coeur_avant=coeur_avant, trompettes=trompettes, arche_ballons=arche_ballons, grappe_ballons=grappe_ballons,
              etoile_geante=etoile_geante, parasol=parasol, arc_ciel=arc_ciel, drapeaux=drapeaux, fanions=fanions, fleurs=fleurs, lampions=lampions, rubans=rubans, etoiles=etoiles, barriere=barriere, stand=stand)

if __name__ == "__main__":
    F_ = {k: finish(f()) for k, f in PIECES.items()}
    print("parade", save_static(os.path.join(OUT, "parade.glb"), F_))
