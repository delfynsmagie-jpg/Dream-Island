"""La gare des nuages : le portail, le guichet et les nuages du hall, le quai suspendu dans le ciel, et le train ou l'on monte vraiment.

Usage : python3 tools/art/gare_ciel.py      -> assets/models/gare_ciel.glb
Le trace de la voie est calcule dans le jeu (scripts/world/train_nuages.gd) : ici, seulement les pieces.
"""
import os

import numpy as np

import nuages_decor as nd
from nuages_decor import *  # noqa: F401,F403
from nuages_decor import B, Cy, Sp, Tu, Ex, St, La, coton, etoile_plate, finish, merge, save_static, OUT, PERLE, NACRE, OR, OR2, PARME, AURORE, PECHE, AZUR, MENTHE2, ARC, ROSE, CYAN, MIEL, MENTHE, WHITE, INK, PI  # noqa: F401

CIEL_ = H("#BFE3FF"); LILA = H("#B7A6F2"); NUITB = H("#4B4A8E")
c_, s_ = np.cos, np.sin


# --------------------------------------------------------------------------- le quai suspendu
RX, RZ, DOS = 8.6, 4.3, -2.95


def bord(n=72, rx=RX, rz=RZ, dos=DOS):
    """Le tour du quai : un ovale coupe droit du cote de la voie."""
    a0 = np.arccos(dos / rz); return [(rx * s_(a), rz * c_(a)) for a in np.linspace(-a0, a0, n)]


def quai_ciel():
    P = bord(); ms = [Ex([(x, -z) for x, z in P], 0.26, 0, 0, 0, 0, PERLE, 0.03, M=T(0, -0.13, 0) @ Rx(-90))]
    tour = [(x, 0.02, z) for x, z in bord(90, RX - 0.06, RZ - 0.06, DOS + 0.05)]; ms.append(Tu(tour + tour[:1], 0.075, 0, OR, 8))
    fin = [(x, 0.012, z) for x, z in bord(80, RX - 0.55, RZ - 0.50, DOS + 0.75)]; ms.append(Tu(fin + fin[:1], 0.020, 0, OR2, 5))
    # la bande du bord de voie, et ses pastilles
    ms.append(B(12.4, 0.014, 0.26, 0, 0.0, DOS + 0.36, 0, H("#FFE39A"), 0.006))
    for k in range(31): ms.append(Cy(0.045, 0.040, 0.02, -6.0 + 0.4 * k, 0.010, DOS + 0.36, 0, OR2, 8, b=0.004))
    # au milieu, une grande etoile dans deux cercles d'or
    for R, r in ((1.95, 0.026), (2.18, 0.014)): ms.append(Tu([(R * c_(a), 0.012, 0.35 + R * s_(a)) for a in np.linspace(0, 2 * PI, 49)], r, 0, OR, 5))
    ms += [etoile_plate(1.72, 0, 0.004, 0.35, AURORE, 0.0, 0.012), etoile_plate(1.12, 0, 0.012, 0.35, H("#FFF1C4"), 0.0, 0.012), etoile_plate(0.62, 0, 0.020, 0.35, OR, 0.35, 0.012)]
    for k in range(10): a = 2 * PI * (k + 0.5) / 10; ms.append(etoile_plate(0.13, 2.06 * c_(a), 0.012, 0.35 + 2.06 * s_(a), [AURORE, PARME, AZUR, MENTHE2, PECHE][k % 5], 0.0, 0.012))
    r = np.random.default_rng(5); n = 0; pris = []
    while n < 34:
        x, z = r.uniform(-7.6, 7.6), r.uniform(-2.0, 3.5)
        if (x / 7.6) ** 2 + (z / 3.5) ** 2 > 0.9 or np.hypot(x, z - 0.35) < 2.6 or any(np.hypot(x - a, z - b) < 0.95 for a, b in pris): continue
        pris.append((x, z)); ms.append(etoile_plate(r.uniform(0.09, 0.17), x, 0.006, z, [NACRE, H("#FFE9B8"), H("#E4DAFF"), H("#D6ECFF")][n % 4], 0.0, 0.010)); n += 1
    return ms


def quai_coton():
    b = [(0, -1.75, 0.2, 7.6, 1.55, 3.3), (-3.6, -2.6, 0.2, 3.6, 1.5, 2.6), (3.8, -2.7, 0.0, 3.4, 1.6, 2.5), (0.4, -3.5, 0.1, 3.4, 1.5, 2.0), (-0.8, -4.7, 0, 1.7, 1.3, 1.2)]
    r = np.random.default_rng(12); A0 = np.arccos(-0.60)
    for k, a in enumerate(np.linspace(-A0, A0, 25)):
        q = r.uniform(0.92, 1.18); b.append(((RX + 0.62) * s_(a), -0.74 + 0.05 * (k % 2), (RZ + 0.62) * c_(a), 1.05 * q, 0.60 * q, 0.90 * q))
    return coton(b, 0.17, 3400, 0.42)


# --------------------------------------------------------------------------- le train (repere d'une voiture : la voie a y = 0, l'avant vers +x)
def roues(xs, r, z, c=OR):
    ms = []
    for x in xs:
        for s in (-1, 1):
            M = T(x, r, s * z) @ Rx(90); ms += [La([(0, -0.045), (r, -0.045), (r, 0.045), (r * 0.80, 0.055), (r * 0.76, 0.02), (r * 0.30, 0.02), (r * 0.26, 0.07), (0, 0.07)], 0, 0, 0, 0, c, 22, M=M if s > 0 else T(x, r, s * z) @ Rx(-90)),
                                               St(r * 0.62, x, r, s * (z + 0.035), 0, PERLE, 0.03)]
    return ms


def loco():
    w = PERLE; ms = roues((-1.02,), 0.36, 0.60) + roues((-0.22, 0.42, 1.02), 0.235, 0.58)
    ms += [B(3.05, 0.17, 1.02, 0.02, 0.40, 0, 0, PARME, 0.05), B(3.12, 0.05, 1.10, 0.02, 0.56, 0, 0, OR, 0.02)]
    # la chaudiere : un long nuage cercle d'or
    M = T(0.55, 1.05, 0) @ Rz(-90)
    ms.append(La([(0, -0.98), (0.34, -0.96), (0.47, -0.86), (0.50, -0.70), (0.50, 0.62), (0.46, 0.80), (0.33, 0.92), (0, 0.95)], 0, 0, 0, 0, NACRE, 30, M=M))
    for x in (-0.18, 0.42, 1.02): ms.append(Tu([(x, 1.05 + 0.51 * c_(a), 0.51 * s_(a)) for a in np.linspace(0, 2 * PI, 33)], 0.032, 0, OR, 6))
    # l'etoile-phare
    ms += [La([(0, 0), (0.30, 0), (0.33, 0.05), (0.30, 0.12), (0, 0.12)], 0, 0, 0, 0, OR, 26, M=T(1.42, 1.05, 0) @ Rz(-90)), St(0.27, 0, 0, 0, 0, H("#FFF1B8"), 0.10, M=T(1.60, 1.05, 0) @ Ry(90), glow=1.0)]
    # cheminee en corolle, cloche
    ms += [La([(0.15, 0), (0.13, 0.30), (0.17, 0.42), (0.28, 0.52), (0.30, 0.58), (0.24, 0.60), (0.16, 0.50), (0, 0.48)], 1.05, 1.48, 0, 0, LILA, 22), Tu([(1.05 + 0.29 * c_(a), 2.05, 0.29 * s_(a)) for a in np.linspace(0, 2 * PI, 25)], 0.026, 0, OR, 6)]
    ms += [Tu([(0.40, 1.52, -0.14), (0.40, 1.80, -0.14), (0.40, 1.80, 0.14), (0.40, 1.52, 0.14)], 0.024, 0, OR, 6), La([(0, 0.20), (0.05, 0.19), (0.08, 0.10), (0.13, 0.02), (0.13, 0), (0, 0)], 0.40, 1.55, 0, 0, OR, 14)]
    # la cabine
    ms += [B(0.98, 0.86, 1.16, -0.98, 0.60, 0, 0, w, 0.08, 2)] + [B(0.07, 0.86, 0.07, -0.98 + a * 0.44, 1.40, b * 0.53, 0, OR, 0.02) for a in (-1, 1) for b in (-1, 1)] + [B(1.14, 0.09, 1.32, -0.98, 2.22, 0, 0, OR, 0.04)]
    for s in (-1, 1): ms += [St(0.24, -0.98, 1.04, s * 0.585, 0, OR, 0.03, glow=0.4), Tu([(-0.98 + 0.33 * c_(a), 1.04 + 0.33 * s_(a), s * 0.585) for a in np.linspace(0, 2 * PI, 25)], 0.020, 0, OR2, 5)]
    # le chasse-nuages, tampon et bielles
    for k in range(5): ms.append(Tu([(1.52, 0.44, -0.40 + 0.20 * k), (1.74, 0.13, -0.30 + 0.15 * k)], 0.030, 0, OR, 6, n=2))
    ms.append(Tu([(1.75, 0.13, -0.36), (1.75, 0.13, 0.36)], 0.034, 0, OR2, 6, n=2))
    for s in (-1, 1): ms.append(Tu([(-1.02, 0.36, s * 0.69), (-0.22, 0.30, s * 0.69), (0.42, 0.24, s * 0.69)], 0.030, 0, OR2, 6))
    return ms


def loco_coton():
    b = [(-0.98, 2.42, 0, 0.72, 0.30, 0.74), (-1.28, 2.62, 0.1, 0.40, 0.28, 0.42), (-0.70, 2.66, -0.05, 0.46, 0.30, 0.46), (-1.0, 2.86, 0.05, 0.30, 0.22, 0.30)]
    for x in np.linspace(-1.35, 1.25, 7):
        for s in (-1, 1): b.append((x, 0.55, s * 0.56, 0.33, 0.17, 0.20))
    b += [(1.02, 1.46, 0, 0.32, 0.12, 0.34), (0.10, 1.50, 0, 0.30, 0.12, 0.30)]
    return coton(b, 0.055, 1500, 0.12)


def wagon():
    """Une nacelle ouverte : on y entre du cote du quai (+z), entre x = -0.42 et 0.42."""
    ms = roues((-0.92, 0.92), 0.235, 0.60)
    ms += [B(2.86, 0.14, 1.02, 0, 0.36, 0, 0, PARME, 0.05), B(2.84, 0.07, 1.46, 0, 0.50, 0, 0, H("#FFE9F0"), 0.025), B(2.90, 0.045, 1.52, 0, 0.475, 0, 0, OR, 0.018)]
    for k in range(4): ms.append(etoile_plate(0.13, -0.93 + 0.62 * k, 0.572, 0.05 * (-1) ** k, [OR, AURORE, AZUR, OR][k], 0.0, 0.008))
    flanc = lambda x0, x1, z: Ex([(x0, 0.52), (x1, 0.52), (x1, 0.98), (x1 - 0.03, 1.02), (x0 + 0.03, 1.02), (x0, 0.98)], 0.07, 0, 0, z, 0, NACRE, 0.02)
    ms += [flanc(-1.40, 1.40, -0.72), flanc(-1.40, -0.43, 0.72), flanc(0.43, 1.40, 0.72)]
    for x0, x1, z in ((-1.42, 1.42, -0.72), (-1.42, -0.43, 0.72), (0.43, 1.42, 0.72)): ms.append(Tu([(x0, 1.04, z), (x1, 1.04, z)], 0.045, 0, OR, 8, n=2))
    for s in (-1, 1):
        q = np.linspace(0, PI, 15); d = [(-0.74, 0.52), (0.74, 0.52), (0.74, 1.04)] + [(0.74 * c_(a), 1.04 + 0.42 * s_(a)) for a in q[1:-1]] + [(-0.74, 1.04)]
        ms.append(Ex(d, 0.07, 0, 0, 0, 0, NACRE, 0.02, M=T(s * 1.40, 0, 0) @ Ry(90))); ms.append(Tu([(s * 1.40, 1.04 + 0.44 * s_(a), 0.76 * c_(a)) for a in q], 0.042, 0, OR, 7)); ms.append(St(0.17, 0, 0, 0, 0, OR, 0.035, M=T(s * 1.45, 1.14, 0) @ Ry(90), glow=0.4))
        # deux crosses et leur lampion, au-dessus des bouts
        ms.append(Tu([(s * 1.40, 1.44, 0), (s * 1.40, 1.98, 0), (s * 1.30, 2.18, 0), (s * 1.10, 2.20, 0), (s * 1.02, 2.06, 0)], 0.030, 0, OR, 7)); ms.append(St(0.13, 0, 0, 0, 0, H("#FFF1B8"), 0.09, M=T(s * 1.02, 1.93, 0), glow=1.0))
        # les banquettes, face a face
        ms += [B(0.50, 0.30, 1.22, s * 1.08, 0.57, 0, 0, LILA, 0.05), B(0.54, 0.13, 1.26, s * 1.07, 0.86, 0, 0, AURORE, 0.06, 2), B(0.12, 0.42, 1.22, s * 1.30, 0.94, 0, 0, AURORE, 0.055, 2)]
    for x, z in ((-0.43, 0.72), (0.43, 0.72)): ms += [Cy(0.040, 0.034, 0.60, x, 0.50, z, 0, OR, 10), Sp(0.065, 0.065, 0.065, x, 1.13, z, 0, MIEL, 12, 8, glow=0.7)]
    # le marchepied
    ms += [B(0.80, 0.05, 0.26, 0, 0.44, 0.90, 0, H("#FFE39A"), 0.02)]
    return ms


def wagon_coton():
    b = []
    for x in np.linspace(-1.35, 1.35, 8):
        for s in (-1, 1):
            if s > 0 and abs(x) < 0.45: continue
            b.append((x, 0.50, s * 0.74, 0.30, 0.17 + 0.03 * (abs(x) > 1), 0.19))
    for s in (-1, 1): b += [(s * 1.50, 0.55, z, 0.20, 0.20, 0.28) for z in (-0.45, 0.0, 0.45)]
    return coton(b, 0.050, 1100, 0.11)


def portillon():
    """La petite porte du wagon : charniere a l'origine, vers +x."""
    ms = [Tu([(0.05, 0.10, 0), (0.05, 0.46, 0), (0.74, 0.46, 0), (0.74, 0.10, 0), (0.05, 0.10, 0)], 0.028, 0, OR, 7), St(0.15, 0.395, 0.27, 0, 0, OR, 0.03, glow=0.4)]
    for x in (0.18, 0.61): ms.append(Tu([(x, 0.10, 0), (x, 0.46, 0)], 0.018, 0, OR2, 6, n=2))
    return ms


def attelage(): return [Tu([(-0.36, 0.44, 0), (0.36, 0.44, 0)], 0.042, 0, OR2, 7, n=2), Sp(0.10, 0.10, 0.10, 0, 0.44, 0, 0, OR, 12, 8)]


# --------------------------------------------------------------------------- le portail, l'horloge, le tableau
def arc_(R, y0, a0, a1, n, z=0.0): return [(R * c_(a), y0 + R * s_(a), z) for a in np.linspace(a0, a1, n)]


def portail_ciel():
    ms = [La([(0, 0), (1.72, 0), (1.72, 0.05), (1.62, 0.10), (0, 0.10)], 0, 0, 0, 0, PERLE, 44, rz=0.50), Tu([(1.66 * c_(a), 0.075, 0.83 * s_(a)) for a in np.linspace(0, 2 * PI, 61)], 0.022, 0, OR, 5)]
    ms.append(Tu([(-1.18, 0.10, 0), (-1.18, 0.8, 0)] + arc_(1.18, 1.30, PI, 0, 27) + [(1.18, 0.8, 0), (1.18, 0.10, 0)], 0.055, 0, OR, 9))
    ms += [St(0.36, 0, 2.98, 0.14, 0, OR, 0.12, glow=0.9)]
    for k, a in enumerate(np.linspace(0.32, PI - 0.32, 9)):
        if abs(a - PI / 2) > 0.2: ms.append(Sp(0.062, 0.062, 0.062, 1.50 * c_(a), 1.32 + 1.50 * s_(a), 0.40, 0, [ROSE, MIEL, CYAN, MENTHE][k % 4], 12, 8, glow=1.0))
    for s in (-1, 1): ms.append(St(0.16, s * 1.52, 0.72, 0.42, 0, OR, 0.05, glow=0.5))
    return ms


def portail_coton():
    r = np.random.default_rng(31); b = []
    for k, a in enumerate(np.linspace(-0.42, PI + 0.42, 15)):
        q = r.uniform(0.92, 1.12) * (1.18 if k % 2 == 0 else 0.95); b.append((1.52 * c_(a), max(0.34, 1.32 + 1.52 * s_(a)), 0, 0.38 * q, 0.36 * q, 0.34 * q))
    for s in (-1, 1): b += [(s * 1.58, 0.26, 0.08, 0.50, 0.32, 0.44), (s * 1.60, 0.72, 0, 0.34, 0.34, 0.32), (s * 2.02, 0.17, 0.05, 0.30, 0.20, 0.28)]
    return coton(b, 0.055, 1700, 0.14)


def horloge_ciel():
    ms = [La([(0.34, 0), (0.34, 0.08), (0.24, 0.15), (0.12, 0.26), (0.085, 0.42), (0.075, 1.95), (0.12, 2.06), (0, 2.10)], 0, 0, 0, 0, PERLE, 22), Tu([(c_(t * 11) * 0.098, 0.40 + 1.5 * t, s_(t * 11) * 0.098) for t in np.linspace(0, 1, 50)], 0.018, 0, OR, 5)]
    ms += [La([(0, -0.09), (0.50, -0.09), (0.56, -0.04), (0.56, 0.04), (0.50, 0.09), (0, 0.09)], 0, 0, 0, 0, OR, 36, M=T(0, 2.52, 0) @ Rx(90))]
    for s in (-1, 1):
        ms.append(La([(0, 0), (0.47, 0), (0.47, 0.012), (0, 0.012)], 0, 0, 0, 0, H("#FFFDF6"), 36, M=T(0, 2.52, s * 0.088) @ Rx(90 * s), glow=0.55))
        for k in range(12): a = k * PI / 6; R = 0.385; ms.append(Sp(0.030 if k % 3 else 0.044, 0.030 if k % 3 else 0.044, 0.012, R * s_(a), 2.52 + R * c_(a), s * 0.104, 0, OR2 if k % 3 else H("#E58AA8"), 9, 6))
    return ms


def horloge_coton(): return coton([(-0.30, 3.06, 0, 0.30, 0.20, 0.24), (0.05, 3.18, 0, 0.36, 0.27, 0.28), (0.36, 3.05, 0, 0.26, 0.18, 0.22), (0.0, 0.06, 0, 0.46, 0.13, 0.46)], 0.045, 420, 0.12)


def aiguille(l, w): return [Ex([(-w, -0.05), (w, -0.05), (w * 0.8, l * 0.70), (0, l), (-w * 0.8, l * 0.70)], 0.014, 0, 0, 0, 0, NUITB, 0.004), Cy(w * 1.5, w * 1.5, 0.03, 0, 0, 0, 0, OR, 12, M=Rx(90) @ T(0, -0.012, 0), b=0.004)]


def tableau_ciel():
    """Le tableau des departs : le texte est ecrit par le jeu."""
    ms = [B(2.30, 1.36, 0.10, 0, 1.12, 0, 0, NUITB, 0.05, 2)] + [Tu([(-1.17, 1.13, 0.0), (-1.17, 2.47, 0.0), (1.17, 2.47, 0.0), (1.17, 1.13, 0.0), (-1.17, 1.13, 0.0)], 0.055, 0, OR, 8)]
    for s in (-1, 1): ms += [La([(0.22, 0), (0.22, 0.07), (0.10, 0.14), (0.055, 0.24), (0.05, 1.14), (0, 1.14)], s * 0.90, 0, 0, 0, PERLE, 16), St(0.13, s * 1.17, 2.47, 0.06, 0, OR, 0.05, glow=0.7)]
    ms.append(B(1.94, 0.012, 0.012, 0, 2.115, 0.056, 0, OR, 0.004)); return ms


def tableau_coton(): return coton([(-0.72, 2.62, 0, 0.42, 0.24, 0.26), (-0.18, 2.78, 0, 0.50, 0.34, 0.30), (0.42, 2.72, 0, 0.46, 0.30, 0.28), (0.88, 2.58, 0, 0.32, 0.20, 0.24)], 0.05, 520, 0.14)


# --------------------------------------------------------------------------- le hall
def guichet_ciel():
    """Le guichet : un comptoir de nacre pose sur un nuage, deux colonnes d'or, un fronton a l'etoile."""
    ms = [B(1.86, 0.80, 0.50, 0, 0.10, 0, 0, NACRE, 0.08, 2), B(2.02, 0.07, 0.68, 0, 0.90, 0, 0, PERLE, 0.03), B(2.06, 0.035, 0.72, 0, 0.885, 0, 0, OR, 0.015)]
    for k in range(5): ms.append(St(0.10, -0.68 + 0.34 * k, 0.52, 0.262, 0, [OR, AURORE, OR, AZUR, OR][k], 0.02, glow=0.3))
    for s in (-1, 1): ms += [Cy(0.045, 0.040, 1.30, s * 0.92, 0.94, -0.10, 0, OR, 12), Tu([(s * 0.92 + 0.055 * c_(t * 10), 0.98 + 1.2 * t, -0.10 + 0.055 * s_(t * 10)) for t in np.linspace(0, 1, 40)], 0.014, 0, PERLE, 5)]
    ms += [B(2.08, 0.34, 0.12, 0, 2.18, -0.10, 0, PARME, 0.05, 2), B(2.14, 0.05, 0.17, 0, 2.15, -0.10, 0, OR, 0.02), St(0.24, 0, 2.60, -0.02, 0, OR, 0.08, glow=0.8)]
    # clochette, billets, encrier d'etoiles
    ms += [La([(0.095, 0), (0.095, 0.015), (0.075, 0.03), (0.06, 0.07), (0, 0.085)], 0.62, 0.97, 0.12, 0, OR, 16), Sp(0.018, 0.018, 0.018, 0.62, 1.065, 0.12, 0, OR2, 8, 6)]
    for k in range(3): ms.append(B(0.20, 0.008, 0.11, -0.48 + 0.05 * k, 0.970 + 0.009 * k, 0.10 + 0.03 * k, 0, [AURORE, AZUR, H("#FFE9A8")][k], 0.003, M=Ry(12 * k - 10)))
    return ms


def guichet_coton(): return coton([(x, 0.13 + 0.03 * (k % 2), 0.20, 0.30, 0.20, 0.26) for k, x in enumerate(np.linspace(-0.98, 0.98, 7))] + [(x, 2.56, -0.12, 0.36, 0.20, 0.24) for x in (-0.78, 0.78)] + [(x, 2.66, -0.14, 0.34, 0.24, 0.24) for x in (-0.38, 0.38)], 0.050, 1000, 0.12)


def suspendus():
    """Les nuages accroches au plafond du hall, leurs fils et leurs etoiles."""
    r = np.random.default_rng(8); ms, b = [], []
    for x, y, z, k in ((-3.75, 2.42, -1.15, 0.80), (-2.05, 2.66, -2.35, 0.95), (3.65, 2.46, -1.25, 0.85), (2.05, 2.72, -2.35, 0.95), (-4.0, 2.7, 0.7, 0.65), (4.0, 2.66, 0.8, 0.65)):
        b += [(x - 0.26 * k, y, z, 0.25 * k, 0.17 * k, 0.20 * k), (x + 0.02, y + 0.09 * k, z, 0.32 * k, 0.25 * k, 0.24 * k), (x + 0.30 * k, y - 0.01, z, 0.24 * k, 0.16 * k, 0.19 * k)]
        ms.append(Tu([(x, y + 0.2, z), (x, 3.9, z)], 0.008, 0, OR, 4, n=2))
        for q in (-0.22, 0.05, 0.27):
            l = r.uniform(0.22, 0.46); ms += [Tu([(x + q * k, y - 0.10, z), (x + q * k, y - 0.10 - l, z)], 0.006, 0, OR, 4, n=2), St(0.062, x + q * k, y - 0.15 - l, z, 0, [OR, H("#FFD0DE"), H("#BFE3FF")][int(q * 9) % 3], 0.02, glow=0.8)]
    return ms, coton(b, 0.05, 1500, 0.09)


def faire():
    ms = {}; fin = lambda l: finish(l, wall=True); duo = lambda a, b: [fin(a), b]
    ms["quai"] = duo(quai_ciel(), quai_coton()); ms["loco"] = duo(loco(), loco_coton()); ms["wagon"] = duo(wagon(), wagon_coton()); ms["portillon"] = fin(portillon()); ms["attelage"] = fin(attelage())
    ms["portail"] = duo(portail_ciel(), portail_coton()); ms["horloge"] = duo(horloge_ciel(), horloge_coton()); ms["aiguille_h"] = fin(aiguille(0.24, 0.026)); ms["aiguille_m"] = fin(aiguille(0.35, 0.020))
    ms["tableau"] = duo(tableau_ciel(), tableau_coton()); ms["guichet"] = duo(guichet_ciel(), guichet_coton()); a, b = suspendus(); ms["suspendus"] = duo(a, b)
    st = save_static(os.path.join(OUT, "gare_ciel.glb"), ms); print("gare_ciel", st, "total", sum(st.values()))


if __name__ == "__main__":
    faire()
