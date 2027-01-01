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


PIECES = dict(soleil_tete=soleil_tete, soleil_rayons=soleil_rayons, soleil_socle=soleil_socle, dalle_soleil=dalle_soleil, dalle_lune=dalle_lune, dalle_etoile=dalle_etoile, dalle_coeur=dalle_coeur, de_question=de_question, balance=balance)

if __name__ == "__main__":
    F_ = {k: finish(f()) for k, f in PIECES.items()}
    print("ville_jeux", save_static(os.path.join(OUT, "ville_jeux.glb"), F_), {k: len(m.f) for k, m in F_.items()})
