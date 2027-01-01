"""Les jeux de la grande ville (0.26) : le soleil geant de « 1, 2, 3, soleil », les dalles et le de du grand quiz, la balance du concours de peche.

python3 tools/art/ville_jeux.py    -> assets/models/ville_jeux.glb
Le soleil a deux visages : cote soleil il regarde, cote lune il dort.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, OUT, WHITE, GOLD, H, finish, save_static, PI  # noqa: E402
from recre import soleil, lune, facette, SOLEIL, SOLEIL_C, LUNE, LUNE_C, CREME, BOIS, BOIS_C, BOIS_F, CORAIL_, MENTHE_, CIEL_, ROSE_  # noqa: E402
from fetes25 import coeur_pts  # noqa: E402
from meshlib import lathe, mixc  # noqa: E402
from meubles import z2  # noqa: E402

sin, cos = np.sin, np.cos
R, E = 1.25, 0.82                      # rayon de la tete, demi-epaisseur
NOIR = H("#3A2B4F"); INDIGO = H("#6A62DC"); INDIGO_C = H("#8F88F2"); ORANGE = H("#FF9F2E"); JAUNE = H("#FFC737"); JAUNE_C = H("#FFE07A")


def surf(x, y):
    """Hauteur de la joue a cet endroit du visage."""
    return E * np.sqrt(max(0.0, 1.0 - (x * x + y * y) / (R * R)))


def moitie(c, c2, s):
    """Un demi-ellipsoide, sa face vers +z (s = 1) ou -z (s = -1), plus clair au milieu."""
    prof = [(R * sin(t), E * cos(t)) for t in np.linspace(PI / 2, 0.0, 22)]
    m = lathe(prof, 56, color=c); r = np.hypot(m.v[:, 0], m.v[:, 2]) / R
    m.c[:, :3] = mixc(c2, c, np.clip(r * 1.15 - 0.15, 0, 1) ** 1.4)
    m.transform(Rx(90) if s > 0 else Rx(-90)); return z2(m, 0, 0.35 if s > 0 else 0.18)


def soleil_tete():
    ms = [moitie(JAUNE, JAUNE_C, 1), moitie(INDIGO, INDIGO_C, -1)]
    ms.append(Tu([(sin(a) * R * 1.004, cos(a) * R * 1.004, 0) for a in np.linspace(0, 2 * PI, 72)], 0.055, 0, CREME, 10))
    # le visage du jour : deux grands yeux ouverts, des joues, un sourire
    for s in (-1, 1):
        x, y = s * 0.40, 0.20; z = surf(x, y)
        ms += [Sp(0.215, 0.285, 0.12, x, y, z - 0.015, 0, WHITE, 26, 16), Sp(0.125, 0.185, 0.075, x - s * 0.025, y - 0.015, z + 0.075, 0, NOIR, 22, 14), Sp(0.045, 0.058, 0.03, x + 0.03, y + 0.075, z + 0.135, 0, WHITE, 12, 8), Sp(0.022, 0.028, 0.02, x - 0.055, y - 0.075, z + 0.132, 0, WHITE, 10, 6)]
        ms.append(Tu([(x - 0.19, y + 0.37, surf(x - 0.19, y + 0.37) + 0.02), (x, y + 0.445, surf(x, y + 0.445) + 0.03), (x + 0.19, y + 0.37, surf(x + 0.19, y + 0.37) + 0.02)], 0.036, 0, ORANGE, 9, n=12))
        xj, yj = s * 0.76, -0.17; ms.append(Sp(0.185, 0.125, 0.05, xj, yj, surf(xj, yj) - 0.005, 0, H("#FF8E7A"), 20, 10))
    b = [(0.34 * cos(t), -0.30 - 0.30 * sin(t)) for t in np.linspace(0, PI, 22)]; zb = surf(0, -0.38) - 0.045
    ms += [Ex([(x, y) for x, y in b][::-1], 0.10, 0, 0, zb, 0, H("#9C2F4C"), 0.02), Sp(0.17, 0.085, 0.045, 0, -0.52, zb + 0.045, 0, H("#FF7D8B"), 16, 8), Tu([(x * 1.05, y * 1.0 + 0.004, zb + 0.045 - 0.16 * x * x) for x, y in b], 0.030, 0, ORANGE, 8)]
    ms.append(Sp(0.075, 0.06, 0.05, 0, -0.07, surf(0, -0.07) + 0.015, 0, ORANGE, 14, 8))
    # le visage de la nuit : il dort, une etoile sur la joue
    for s in (-1, 1):
        x = s * 0.40; ms.append(Tu([(x + 0.20 * cos(t), 0.20 - 0.13 * sin(t), -surf(x + 0.20 * cos(t), 0.20 - 0.13 * sin(t)) - 0.018) for t in np.linspace(0.12, PI - 0.12, 12)], 0.036, 0, CREME, 8))
        for k in (-1, 0, 1): t = PI / 2 + k * 0.62; xa, ya = x + 0.20 * cos(t), 0.20 - 0.13 * sin(t); ms.append(Tu([(xa, ya, -surf(xa, ya) - 0.018), (xa + 0.05 * cos(t), ya - 0.075, -surf(xa + 0.05 * cos(t), ya - 0.075) - 0.022)], 0.020, 0, CREME, 6, n=3))
        xj, yj = s * 0.74, -0.16; ms.append(Sp(0.17, 0.11, 0.05, xj, yj, -surf(xj, yj) + 0.005, 0, H("#C9A2F5"), 18, 9))
    ms.append(Tu([(0.13 * cos(t), -0.36 - 0.075 * sin(t), -surf(0.13 * cos(t), -0.36 - 0.075 * sin(t)) - 0.018) for t in np.linspace(0, PI, 10)], 0.030, 0, CREME, 8))
    for x, y, r in ((-0.10, 0.80, 0.13), (0.42, 0.70, 0.075), (-0.55, 0.66, 0.06), (0.66, -0.62, 0.09), (-0.50, -0.72, 0.07)):
        z = -surf(x, y); n = np.array([x / R ** 2, y / R ** 2, z / E ** 2]); n /= np.linalg.norm(n); ry = np.degrees(np.arctan2(n[0], n[2])); rx = -np.degrees(np.arcsin(n[1]))
        ms.append(St(r, 0, 0, 0, 0, GOLD, 0.035, glow=0.7, M=T(x, y, z) @ Ry(ry) @ Rx(rx) @ T(0, 0, 0.012)))
    return ms


def soleil_rayons():
    """La couronne : quatorze rayons ronds du bout, un long, un court."""
    ms = []
    for k in range(14):
        a = 360.0 * k / 14; L, w, c = (0.60, 0.25, ORANGE) if k % 2 == 0 else (0.42, 0.21, JAUNE_C)
        p = [(-w, 0.0), (w, 0.0), (w * 0.62, L * 0.55), (w * 0.24, L * 0.93), (0, L), (-w * 0.24, L * 0.93), (-w * 0.62, L * 0.55)]
        ms.append(Ex(p, 0.17, 0, 0, 0, 0, c, 0.045, M=Rz(a) @ T(0, R + 0.03, 0), glow=0.45))
    return ms


def soleil_socle():
    """Deux marches rondes, un tapis de rayons, et le pied dore."""
    ms = [Cy(1.62, 1.56, 0.20, 0, 0, 0, 0, CREME, 48, b=0.03), Cy(1.24, 1.18, 0.20, 0, 0.20, 0, 0, CORAIL_, 44, b=0.03), Cy(0.98, 0.98, 0.012, 0, 0.40, 0, 0, SOLEIL_C, 40)]
    ms += [Tu([(sin(a) * 1.60, 0.10, cos(a) * 1.60) for a in np.linspace(0, 2 * PI, 60)], 0.035, 0, SOLEIL, 8), Tu([(sin(a) * 1.21, 0.36, cos(a) * 1.21) for a in np.linspace(0, 2 * PI, 52)], 0.028, 0, GOLD, 8)]
    ms.append(La([(0, 0), (0.46, 0), (0.42, 0.10), (0.20, 0.24), (0.155, 0.60), (0.21, 0.98), (0.34, 1.12), (0.30, 1.20), (0, 1.20)], 0, 0.40, 0, 0, GOLD, 30))
    for k in range(12): a = k * 2 * PI / 12; ms.append(St(0.085, sin(a) * 1.605, 0.10, cos(a) * 1.605, 0, WHITE, 0.03, M=Ry(np.degrees(a)), glow=0.3))
    for k in range(8): a = k * 2 * PI / 8 + 0.2; ms.append(Ex([(-0.09, 0.62), (0.09, 0.62), (0, 0.94)], 0.012, 0, 0.408, 0, 0, SOLEIL, 0.003, M=Ry(np.degrees(a)) @ Rx(-90)))
    return ms


# --------------------------------------------------------------------------- le grand quiz
def dalle(c, c2, emb):
    """Une grande dalle ronde ou l'on court se mettre : sa couleur et son signe."""
    ms = [Cy(2.10, 2.05, 0.055, 0, 0, 0, 0, c, 64, b=0.014), Cy(1.86, 1.86, 0.012, 0, 0.052, 0, 0, c2, 60, b=0.005)]
    ms += [Tu([(sin(a) * 1.96, 0.060, cos(a) * 1.96) for a in np.linspace(0, 2 * PI, 66)], 0.022, 0, CREME, 6)]
    return ms + emb


A_PLAT = T(0, 0.074, 0) @ Rx(-90)
def dalle_soleil(): return dalle(SOLEIL, SOLEIL_C, soleil(1.05, A_PLAT, SOLEIL, 0.016))
def dalle_lune(): return dalle(LUNE, LUNE_C, lune(1.02, A_PLAT, LUNE, 0.016))
def dalle_etoile(): return dalle(H("#3FB58C"), H("#A8E6CC"), [St(1.02, 0, 0, 0, 0, H("#3FB58C"), 0.016, M=A_PLAT)])
def dalle_coeur(): return dalle(H("#F0637F"), H("#FFBCC9"), [Ex(coeur_pts(0.95), 0.016, 0, 0, 0, 0, H("#F0637F"), 0.004, M=A_PLAT)])


def question(k, M, c=WHITE, r=0.055):
    """Un point d'interrogation bien rond."""
    p = [(-0.20, 0.17), (-0.17, 0.32), (0.0, 0.41), (0.18, 0.31), (0.17, 0.14), (0.04, 0.02), (0.0, -0.10), (0.0, -0.17)]
    ms = [Tu([(x * k, y * k, 0) for x, y in p], r * k, 0, c, 10, n=26, glow=0.3), Sp(r * 1.25 * k, r * 1.25 * k, r * 1.25 * k, 0, -0.34 * k, 0, 0, c, 14, 10, glow=0.3)]
    for m in ms: m.transform(M)
    return ms


def de_question():
    """Le de geant du quiz : un point d'interrogation sur chaque face. Son centre est a l'origine."""
    a = 1.30; ms = []; C = (SOLEIL, LUNE, H("#3FB58C"), H("#F0637F"))
    ms.append(B(a, a, a, 0, -a / 2, 0, 0, CREME, 0.16, 4))
    for k in range(4):
        M = Ry(90 * k); ms.append(B(a * 0.80, a * 0.80, 0.03, 0, -a * 0.40, a / 2 - 0.004, 0, C[k], 0.012, M=None).transform(M)); ms += question(1.02, M @ T(0, -0.02, a / 2 + 0.035))
    for s in (1, -1): ms.append(St(0.40, 0, 0, 0, 0, GOLD, 0.05, M=Rx(-90 * s) @ T(0, 0, a / 2 + 0.01), glow=0.5))
    return ms


# --------------------------------------------------------------------------- le concours de peche
def balance():
    """La grande balance du concours : un cadran en forme de poisson, un plateau suspendu."""
    ms = [Cy(0.62, 0.56, 0.14, 0, 0, 0, 0, BOIS_F, 30, b=0.03), Cy(0.46, 0.42, 0.05, 0, 0.14, 0, 0, CIEL_, 28)]
    ms += [Tu([(-0.36, 0.16, -0.05), (-0.40, 1.30, -0.05), (-0.34, 2.02, -0.05)], 0.062, 0, BOIS, 12), Tu([(0.36, 0.16, -0.05), (0.40, 1.30, -0.05), (0.34, 2.02, -0.05)], 0.062, 0, BOIS, 12), Tu([(-0.52, 2.02, -0.05), (0.52, 2.02, -0.05)], 0.070, 0, BOIS_F, 12, n=2)]
    # le cadran-poisson
    P = [(0.46 * cos(t), 0.30 * sin(t)) for t in np.linspace(0, 2 * PI, 40, endpoint=False)]
    ms += [Ex(P, 0.14, 0, 2.42, -0.05, 0, CIEL_, 0.04), Ex([(-0.40, 0.0), (-0.76, 0.26), (-0.68, 0.0), (-0.76, -0.26)], 0.10, 0, 2.42, -0.05, 0, H("#5B9BE0"), 0.03), Ex([(-0.12, 0.26), (0.16, 0.27), (0.02, 0.48)], 0.08, 0, 2.42, -0.05, 0, H("#5B9BE0"), 0.03)]
    ms += [Cy(0.205, 0.205, 0.03, 0, 0, 0, 0, WHITE, 32, M=T(0.03, 2.42, 0.025) @ Rx(90)), Sp(0.045, 0.045, 0.03, 0.33, 2.49, 0.03, 0, NOIR, 12, 8), Sp(0.016, 0.016, 0.012, 0.342, 2.505, 0.056, 0, WHITE, 8, 6)]
    for k in range(9): a = np.radians(-120 + 30 * k); ms.append(B(0.012, 0.045, 0.012, 0, 0, 0, 0, NOIR, 0.003, M=T(0.03, 2.42, 0.060) @ Rz(np.degrees(-a)) @ T(0, 0.140, 0)))
    ms += [Tu([(0.03, 2.42, 0.066), (0.115, 2.53, 0.066)], 0.012, 0, CORAIL_, 6, n=2), Sp(0.024, 0.024, 0.014, 0.03, 2.42, 0.066, 0, CORAIL_, 10, 6)]
    # le plateau
    for a in (0, 120, 240): r = np.radians(a); ms.append(Tu([(0, 1.96, -0.05), (sin(r) * 0.27, 1.10, cos(r) * 0.27 - 0.05)], 0.012, 0, METAL, 6, n=2))
    ms.append(La([(0, 0), (0.22, 0), (0.33, 0.09), (0.30, 0.09), (0.20, 0.025), (0, 0.025)], 0, 1.03, -0.05, 0, GOLD, 32))
    return ms


# --------------------------------------------------------------------------- le marche des joueurs
def etal():
    """L'etal d'un joueur : six casiers en pente, un auvent a rayures, une enseigne a son nom, une tirelire. Devant : +Z. Large de 2,10 m."""
    ms = [B(1.96, 0.60, 0.66, 0, 0.0, -0.06, 1, None, 0.05, 2), B(2.06, 0.06, 0.78, 0, 0.60, -0.04, 0, BOIS_C, 0.02, 2)]
    for k in range(9): ms.append(B(0.020, 0.56, 0.012, -0.84 + 0.21 * k, 0.02, 0.275, 0, CREME, 0))
    for k in range(6):                                                        # les casiers
        x = -0.645 + 0.645 * (k % 3); z = 0.14 if k < 3 else -0.22; y = 0.68 if k < 3 else 0.82; M = T(x, y, z) @ Rx(20)
        ms += [B(0.60, 0.035, 0.33, 0, -0.02, 0, 0, BOIS, 0, M=M)] + [B(0.60, 0.10, 0.025, 0, 0, s_ * 0.155, 0, BOIS_C, 0, M=M) for s_ in (-1, 1)] + [B(0.025, 0.10, 0.33, s_ * 0.29, 0, 0, 0, BOIS_C, 0, M=M) for s_ in (-1, 1)]
    ms.append(B(1.90, 0.20, 0.26, 0, 0.64, -0.26, 0, BOIS_F, 0.02))
    for s_ in (-1, 1): ms += [Cy(0.040, 0.040, 2.02, s_ * 0.99, 0.0, 0.28, 0, WHITE, 12), Cy(0.040, 0.040, 2.16, s_ * 0.99, 0.0, -0.40, 0, WHITE, 12)]
    n = 8
    for k in range(n):                                                        # l'auvent
        x0, x1 = -1.12 + 2.24 * k / n, -1.12 + 2.24 * (k + 1) / n; V, F_ = [], []
        for j in range(8): t = j / 7; z = -0.58 + 1.22 * t; y = 2.30 - 0.34 * t ** 1.5; V += [(x0, y, z), ((x0 + x1) / 2, y + 0.012, z), (x1, y, z)]
        V += [(x0, 1.84, 0.665), ((x0 + x1) / 2, 1.765, 0.668), (x1, 1.84, 0.665)]
        for j in range(8):
            for i in range(2): a = j * 3 + i; F_ += [(a, a + 3, a + 4), (a, a + 4, a + 1)]
        for inv in (0, 1): ms.append(z2(facette([(x, y - 0.012 * inv, z) for x, y, z in V], [(a, c, b) for a, b, c in F_] if inv else F_, WHITE), 1 if k % 2 == 0 else 2))
    # l'enseigne, et la tirelire
    ms += [B(1.30, 0.30, 0.05, 0, 2.30, 0.10, 0, BOIS_F, 0.03, 2), B(1.20, 0.22, 0.02, 0, 2.34, 0.130, 0, CREME, 0.015)] + [Cy(0.018, 0.018, 0.20, s_ * 0.50, 2.18, 0.08, 0, BOIS_F, 8) for s_ in (-1, 1)]
    ms += [Sp(0.085, 0.075, 0.10, 0.88, 0.745, 0.18, 0, ROSE_, 16, 10), Sp(0.034, 0.030, 0.02, 0.88, 0.745, 0.282, 0, H("#FF7FA8"), 10, 7), B(0.040, 0.010, 0.014, 0.88, 0.816, 0.17, 0, NOIR, 0.003)] + [Cy(0.018, 0.018, 0.05, 0.88 + a * 0.045, 0.66, 0.18 + b * 0.05, 0, ROSE_, 7) for a in (-1, 1) for b in (-1, 1)]
    return ms


def portique():
    """L'entree du marche, en travers de la rue : deux mats, une banderole. Passage de 5,2 m."""
    ms = []
    for s_ in (-1, 1): ms += [Cy(0.17, 0.15, 0.20, s_ * 2.85, 0, 0, 0, CREME, 22), Cy(0.070, 0.055, 4.72, s_ * 2.85, 0.16, 0, 0, BOIS_C, 14), Sp(0.11, 0.11, 0.11, s_ * 2.85, 4.96, 0, 0, GOLD, 16, 10)]
    V, F_ = [], []; n = 26
    for i in range(n + 1): t = i / n; x = -2.80 + 5.60 * t; y = 4.62 - 0.36 * sin(PI * t); V += [(x, y, 0.0), (x, y - 0.52, 0.0)]
    for i in range(n): a = 2 * i; F_ += [(a, a + 1, a + 3), (a, a + 3, a + 2)]
    for inv in (0, 1): ms.append(z2(facette([(x, y, z + (0.008 if not inv else -0.008)) for x, y, z in V], [(a, c, b) for a, b, c in F_] if inv else F_, WHITE), 1))
    for k in range(17):
        t = (k + 0.5) / 17; x = -2.80 + 5.60 * t; y = 4.10 - 0.36 * sin(PI * t); ms.append(Ex([(-0.13, 0), (0.13, 0), (0, -0.24)], 0.012, 0, 0, 0, 0, [SOLEIL, MENTHE_, CORAIL_, CIEL_][k % 4], 0.003, M=T(x, y, 0)))
    for s_ in (-1, 1):
        for k in range(5): a = k * 72; ms.append(Sp(0.075, 0.075, 0.05, s_ * 2.85 + 0.10 * cos(np.radians(a)), 4.56 + 0.10 * sin(np.radians(a)), 0.07, 0, ROSE_ if s_ > 0 else SOLEIL_C, 9, 6))
    return ms


# --------------------------------------------------------------------------- le grand panneau de la ville
ECRAN = (3.52, 2.00, 1.52)              # largeur, hauteur, milieu de l'ecran (l'image est posee par le jeu, voir EcranVille)


def arrondi(w, h, r, n=7):
    """Un rectangle aux coins ronds, centre en 0."""
    p = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(n + 1): a = np.radians(a0 + 90 * k / n); p.append((cx + r * cos(a), cy + r * sin(a)))
    return p


def panneau_ville():
    """A l'entree de la ville : un grand ecran entre deux mats, des ampoules tout autour, une etoile au sommet, des fleurs au pied. Large de 4,2 m. Devant : +Z."""
    L, Ht, Y = ECRAN; ms = []
    # le socle de pierre et ses deux jardinieres, basses : la camera regarde d'en haut, elles ne doivent pas cacher le bas de l'ecran
    ms += [B(4.16, 0.10, 0.92, 0, 0, 0.06, 0, np.array(CREME) * 0.93, 0.04, 2), B(3.90, 0.08, 0.50, 0, 0.09, -0.02, 0, CREME, 0.03, 2)]
    for s_ in (-1, 1):
        ms += [Cy(0.15, 0.13, 0.18, s_ * 1.95, 0.09, 0, 0, GOLD, 22), Cy(0.088, 0.078, 2.62, s_ * 1.95, 0.22, 0, 0, INDIGO, 18), Cy(0.112, 0.112, 0.07, s_ * 1.95, 0.46, 0, 0, GOLD, 18), Cy(0.112, 0.112, 0.07, s_ * 1.95, 2.62, 0, 0, GOLD, 18), Sp(0.155, 0.155, 0.155, s_ * 1.95, 2.97, 0, 0, GOLD, 20, 13)]
        ms += [B(1.00, 0.13, 0.26, s_ * 1.10, 0.09, 0.34, 0, BOIS_C, 0.03, 2), B(1.04, 0.035, 0.30, s_ * 1.10, 0.205, 0.34, 0, BOIS, 0.012)]
        for k in range(9):                                                    # des fleurs bien rondes, serrees
            x = s_ * 1.10 + (k - 4) * 0.108; z = 0.34 + (0.060 if k % 2 else -0.060); y = 0.305 + 0.030 * ((k * 7) % 3); c = [CORAIL_, SOLEIL, WHITE, ROSE_][k % 4]
            ms += [Sp(0.085, 0.065, 0.085, x, 0.250, z, 0, H("#63B06A") if k % 3 else H("#7CC46C"), 8, 5), Sp(0.066, 0.052, 0.066, x, y, z + 0.02, 0, c, 8, 5), Sp(0.026, 0.022, 0.026, x, y + 0.045, z + 0.035, 0, SOLEIL_C if c is not SOLEIL else CORAIL_, 6, 4)]
    # le cadre : indigo derriere, creme devant, l'ecran en creux
    ms += [Ex(arrondi(L + 0.50, Ht + 0.50, 0.26), 0.20, 0, Y, -0.10, 0, INDIGO, 0.035), Ex(arrondi(L + 0.34, Ht + 0.34, 0.19), 0.05, 0, Y, 0.095, 0, CREME, 0.015), B(L + 0.03, Ht + 0.03, 0.012, 0, Y - Ht / 2 - 0.015, 0.146, 0, NOIR, 0.004)]
    P = arrondi(L + 0.19, Ht + 0.19, 0.10, 3); tour = []                      # les ampoules, a egale distance
    for a_, b_ in zip(P, P[1:] + P[:1]): tour.append((np.array(a_), np.array(b_), float(np.hypot(b_[0] - a_[0], b_[1] - a_[1]))))
    total = sum(t[2] for t in tour); n = 42
    for k in range(n):
        d = total * k / n
        for a_, b_, l_ in tour:
            if d <= l_ or l_ == 0: break
            d -= l_
        q = a_ + (b_ - a_) * (d / max(l_, 1e-6)); ms.append(Sp(0.036, 0.036, 0.028, q[0], Y + q[1], 0.150, 0, [H("#FFE9A8"), H("#FFC9D6"), H("#C4ECFF")][k % 3], 7, 4, glow=1.0))
    # le fronton : une vague creme, l'etoile de la ville, deux petites
    w = [(x, 0.30 * (cos(PI * x / 1.75) * 0.5 + 0.5) ** 1.3 + 0.07) for x in np.linspace(-1.75, 1.75, 29)]
    ms += [Ex([(-1.75, 0), (1.75, 0)] + w[::-1], 0.15, 0, Y + Ht / 2 + 0.235, -0.075, 0, CREME, 0.025), Tu([(x, Y + Ht / 2 + 0.235 + y, 0) for x, y in w], 0.040, 0, GOLD, 9)]
    for z_, ry in ((0.10, 0), (-0.10, 180)):
        ms += [St(0.40, 0, 0, 0, 0, GOLD, 0.10, glow=0.55, M=T(0, Y + Ht / 2 + 0.58, z_) @ Ry(ry)), St(0.15, 0, 0, 0, 0, GOLD, 0.05, glow=0.45, M=T(-0.78, Y + Ht / 2 + 0.34, z_ * 0.95) @ Ry(ry) @ Rz(14)), St(0.15, 0, 0, 0, 0, GOLD, 0.05, glow=0.45, M=T(0.78, Y + Ht / 2 + 0.34, z_ * 0.95) @ Ry(ry) @ Rz(-14))]
    # de dos : des lattes, et la grande etoile peinte ; on passe souvent derriere
    for k in range(8): ms.append(B(0.455, Ht + 0.20, 0.022, -1.645 + 0.47 * k, Y - Ht / 2 - 0.10, -0.248, 0, mixc(INDIGO_C, INDIGO, np.array([(k % 3) * 0.28]))[0], 0.008))
    ms += [St(0.72, 0, 0, 0, 0, SOLEIL_C, 0.03, M=T(0, Y - 0.04, -0.268) @ Ry(180))]
    for x, y, r_ in ((-1.15, 0.55, 0.16), (1.20, 0.42, 0.20), (-1.25, -0.52, 0.19), (1.10, -0.60, 0.14), (-0.62, 0.74, 0.09), (0.66, -0.78, 0.10)): ms.append(St(r_, 0, 0, 0, 0, WHITE, 0.02, M=T(x, Y + y, -0.264) @ Ry(180) @ Rz(x * 30)))
    return ms


def ballons_heure():
    """Une gerbe de ballons devant la maison de l'heure ; le plus gros porte « x2 » : tout y compte double. Haut de 2,5 m. Devant : +Z."""
    ms = [St(0.24, 0, 0.05, 0, 0, GOLD, 0.09, M=Rx(-90)), Sp(0.10, 0.10, 0.10, 0, 0.13, 0, 0, CREME, 14, 9)]
    for x, y, z, r, c in ((0.0, 1.62, 0.20, 0.34, CORAIL_), (-0.36, 1.90, -0.02, 0.25, SOLEIL), (0.37, 1.94, -0.04, 0.26, CIEL_), (-0.14, 2.28, -0.10, 0.25, MENTHE_), (0.22, 2.36, 0.06, 0.21, WHITE)):
        ms += [Sp(r * 0.94, r * 1.10, r * 0.94, x, y, z, 0, c, 22, 15), Sp(r * 0.13, r * 0.17, r * 0.05, x - r * 0.36, y + r * 0.50, z + r * 0.74, 0, mixc(c, WHITE, np.array([0.75]))[0], 9, 6), La([(0, 0), (r * 0.17, 0), (r * 0.05, r * 0.15), (0, r * 0.16)], x, y - r * 1.21, z, 0, np.array(c) * 0.9, 10)]
        ms.append(Tu([(0, 0.18, 0), (x * 0.45, y * 0.52, z * 0.4 + 0.02), (x, y - r * 1.20, z)], 0.007, 0, np.array(CREME) * 0.92, 4, n=9))
    # « x2 », en relief sur le ballon de devant
    X, Y_, Zf = 0.0, 1.64, 0.20; f = lambda x, y: Zf + 0.34 * 0.94 * np.sqrt(max(0.0, 1 - (x / 0.32) ** 2 - ((y - 1.62) / 0.374) ** 2)) + 0.004
    for s_ in (-1, 1): ms.append(Tu([(-0.115 + t * 0.055, Y_ - 0.02 + s_ * t * 0.055, f(-0.115 + t * 0.055, Y_ - 0.02 + s_ * t * 0.055)) for t in np.linspace(-1, 1, 5)], 0.021, 0, WHITE, 7))
    d = [(0.075 + 0.066 * cos(a), Y_ + 0.045 + 0.066 * sin(a)) for a in np.linspace(PI * 0.94, -PI * 0.20, 11)] + [(0.09, Y_ - 0.055), (0.015, Y_ - 0.115)]; e = [(0.015, Y_ - 0.115), (0.08, Y_ - 0.117), (0.147, Y_ - 0.115)]
    return ms + [Tu([(x, y, f(x, y)) for x, y in q], 0.022, 0, WHITE, 7) for q in (d, e)]


PIECES = dict(panneau_ville=panneau_ville, ballons_heure=ballons_heure, etal=etal, portique=portique, soleil_tete=soleil_tete, soleil_rayons=soleil_rayons, soleil_socle=soleil_socle, dalle_soleil=dalle_soleil, dalle_lune=dalle_lune, dalle_etoile=dalle_etoile, dalle_coeur=dalle_coeur, de_question=de_question, balance=balance)

if __name__ == "__main__":
    F_ = {k: finish(f()) for k, f in PIECES.items()}
    print("ville_jeux", save_static(os.path.join(OUT, "ville_jeux.glb"), F_), {k: len(m.f) for k, m in F_.items()})
