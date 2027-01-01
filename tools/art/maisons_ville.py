"""Les quatorze maisons de jeux de Belle-Etoile, vues de la rue. Meme atelier que les autres batiments de la ville (voir ville_batiments.py) :
chacune porte un chapeau qui dit ce que l'on y fait, et sa vitrine en montre un morceau.

python3 tools/art/maisons_ville.py [noms]      ecrit assets/models/bat_<nom>.glb et leurs fiches dans data/batiments_points.json
L'interieur est dans maisons.py.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ville_batiments as VIL  # noqa: E402
from ville_batiments import *  # noqa: E402,F403
from ville_batiments import B, Bo, Cy, Sp, Tu, Ex, St, La, col, z2, T, Rx, Ry, Rz, S, PI, H, GOLD, METAL, WHITE, CREAM, PIERRE, NOIR, FER, WOOD, WOOD_D, WOOD_L, arch_poly, round_poly, bord, ruban, dome, coiffe, corps_ville, vitrine, store, etages, lanterne, au_mur, pose, fen, melon, haut, canotier  # noqa: E402

NEIGE = H("#F4FAFF"); GLACE = H("#BFE6FA"); ROUGE = H("#E8505B"); ENCRE = H("#3A3560"); VERT = H("#7CC46C")


# ------------------------------------------------------------------------------------------------ petites pieces (vitrines, chapeaux, salles)
def quille(k=1.0):
    """Une quille, debout, haute de 0,38 k."""
    return [La([(0, 0), (0.052, 0), (0.058, 0.02), (0.064, 0.10), (0.056, 0.17), (0.030, 0.245), (0.024, 0.27), (0.033, 0.31), (0.033, 0.345), (0.018, 0.375), (0, 0.38)], 0, 0, 0, 0, WHITE, 18, M=S(k))] + [La([(0.0296, 0), (0.0312, 0.007), (0.0290, 0.014)], 0, 0, 0, 1, ROUGE if False else None, 18, M=S(k) @ T(0, y, 0)) for y in (0.246, 0.268)]


def boule_bowling(r=0.14, zone=3, c=None):
    ms = [Sp(r, r, r, 0, r, 0, zone, c, 22, 15)]
    return ms + [Sp(r * 0.13, r * 0.13, r * 0.06, x * r, r + y * r, r * 0.93, 0, ENCRE, 8, 5) for x, y in ((-0.12, 0.34), (0.16, 0.34), (0.03, 0.10))]


def toque(k=1.0, c=WHITE):
    ms = [La([(0, 0), (0.20, 0), (0.205, 0.02), (0.205, 0.16), (0.195, 0.18), (0, 0.18)], 0, 0, 0, 1, None, 26)]
    for a in np.linspace(0, 2 * PI, 9)[:-1]: ms.append(Sp(0.115, 0.12, 0.115, np.sin(a) * 0.165, 0.28, np.cos(a) * 0.165, 0, c, 14, 9))
    ms.append(Sp(0.20, 0.13, 0.20, 0, 0.34, 0, 0, c, 20, 11)); return pose(ms, S(k))


def tasse(k=1.0, zone=1):
    ms = [La([(0, 0), (0.16, 0), (0.17, 0.02), (0.21, 0.12), (0.235, 0.30), (0.222, 0.30), (0.20, 0.14), (0.15, 0.05), (0, 0.05)], 0, 0, 0, zone, None, 30), La([(0, 0.255), (0.215, 0.255), (0.215, 0.262), (0, 0.262)], 0, 0, 0, 0, H("#8A5A3C"), 24), La([(0.10, 0.262), (0.16, 0.268), (0.10, 0.274), (0.03, 0.270), (0, 0.270)], 0, 0, 0, 0, H("#F6E3C8"), 18)]
    return pose(ms + [Tu([(0.215, 0.24, 0), (0.33, 0.23, 0), (0.345, 0.14, 0), (0.26, 0.09, 0), (0.19, 0.10, 0)], 0.026, zone, None, 9, n=18)], S(k))


def appareil(k=1.0):
    """Un appareil photo a l'ancienne."""
    ms = [B(0.62, 0.40, 0.26, 0, 0, 0, 1, None, 0.05, 2), B(0.64, 0.11, 0.27, 0, 0.14, 0, 0, ENCRE, 0.03), B(0.22, 0.10, 0.20, 0, 0.39, 0, 1, None, 0.03, 2), Cy(0.045, 0.045, 0.04, 0.22, 0.40, 0, 0, GOLD, 12), Cy(0.05, 0.05, 0.03, -0.22, 0.40, 0, 0, METAL, 12)]
    for r0, r1, h, z, c, zo in ((0.165, 0.160, 0.05, 0.13, GOLD, 0), (0.145, 0.135, 0.10, 0.17, ENCRE, 0), (0.118, 0.118, 0.02, 0.26, H("#7FC6F2"), 0)): ms.append(Cy(r0, r1, h, 0, 0, 0, zo, c, 26, M=T(0, 0.20, z) @ Rx(90)))
    return pose(ms + [Sp(0.045, 0.045, 0.012, -0.04, 0.245, 0.283, 0, WHITE, 10, 6, glow=0.6), B(0.10, 0.06, 0.02, 0.22, 0.28, 0.13, 0, H("#FFF3C0"), 0.01, glow=0.8)], S(k))


def patin_glace(k=1.0, zone=1):
    """Un patin a glace, de profil, pointe vers +x."""
    p = [(-0.19, 0.13), (0.22, 0.13), (0.29, 0.17), (0.28, 0.24), (0.16, 0.30), (0.075, 0.37), (0.07, 0.56), (-0.19, 0.56), (-0.21, 0.40), (-0.22, 0.22)]
    ms = [Ex(p, 0.19, 0, 0, 0, zone, None, bevel=0.035), B(0.30, 0.08, 0.215, -0.06, 0.52, 0, 0, WHITE, 0.03), B(0.50, 0.035, 0.17, 0.02, 0.10, 0, 0, WOOD_D, 0.012), Ex([(-0.24, 0), (0.28, 0), (0.35, 0.03), (0.34, 0.055), (0.24, 0.045), (-0.25, 0.045)], 0.022, 0, 0, 0, 0, METAL, 0.004)] + [B(0.05, 0.07, 0.03, x, 0.04, 0, 0, METAL, 0.008) for x in (-0.14, 0.16)]
    for i in range(4): y = 0.32 + 0.055 * i; ms.append(Tu([(0.095 - 0.012 * i, y, 0.09), (0.125 - 0.014 * i, y + 0.012, 0), (0.095 - 0.012 * i, y, -0.09)], 0.011, 0, WHITE, 5))
    return pose(ms, S(k))


def chaise_musique(k=1.0, zone=1):
    """Une petite chaise a dossier rond et coussin de velours."""
    ms = [La([(0, 0), (0.205, 0), (0.215, 0.03), (0.205, 0.06), (0, 0.065)], 0, 0.42, 0, 0, GOLD, 26), La([(0, 0), (0.19, 0), (0.205, 0.035), (0.16, 0.075), (0, 0.085)], 0, 0.475, 0, zone, None, 26)]
    for x in (-1, 1):
        for z in (-1, 1): ms.append(Tu([(x * 0.135, 0.43, z * 0.135), (x * 0.155, 0.22, z * 0.155), (x * 0.185, 0.0, z * 0.185)], [0.022, 0.018, 0.015], 0, GOLD, 7))
    A = np.linspace(-0.25, PI + 0.25, 21); ms.append(Tu([(-0.155, 0.48, -0.155)] + [(-np.cos(a) * 0.195, 0.82 + np.sin(a) * 0.17, -0.20) for a in A] + [(0.155, 0.48, -0.155)], 0.022, 0, GOLD, 8, n=46)); ms.append(Sp(0.150, 0.150, 0.040, 0, 0.84, -0.195, zone, None, 18, 10))
    return pose(ms, S(k))


def note(k=1.0, zone=0, c=GOLD, glow=0.0):
    """Une double croche, debout dans le plan xy."""
    ms = [Sp(0.085, 0.065, 0.05, -0.14, 0.06, 0, zone, c, 14, 9, glow=glow), Sp(0.085, 0.065, 0.05, 0.16, 0.12, 0, zone, c, 14, 9, glow=glow), B(0.028, 0.42, 0.030, -0.068, 0.06, 0, zone, c, 0.008, glow=glow), B(0.028, 0.42, 0.030, 0.232, 0.12, 0, zone, c, 0.008, glow=glow)]
    for y in (0.46, 0.36): ms.append(Ex([(-0.082, y), (0.246, y + 0.06), (0.246, y + 0.125), (-0.082, y + 0.065)], 0.030, 0, 0, 0, zone, c, 0.004, glow=glow))
    return pose(ms, S(k))


def cadenas(k=1.0):
    ms = [B(0.44, 0.36, 0.20, 0, 0, 0, 0, GOLD, 0.05, 2), Tu([(-0.14, 0.32, 0), (-0.14, 0.50, 0), (-0.09, 0.60, 0), (0, 0.635, 0), (0.09, 0.60, 0), (0.14, 0.50, 0), (0.14, 0.32, 0)], 0.034, 0, METAL, 9, n=26), Cy(0.055, 0.055, 0.02, 0, 0, 0, 0, ENCRE, 16, M=T(0, 0.21, 0.095) @ Rx(90)), Ex([(-0.022, 0), (0.022, 0), (0.038, -0.12), (-0.038, -0.12)], 0.02, 0, 0.20, 0.105, 0, ENCRE, 0.002)]
    return pose(ms, S(k))


def point_question(k=1.0, c=GOLD, glow=0.0):
    A = np.linspace(-0.35, PI * 1.28, 24); P = [(-np.cos(a) * 0.20, 0.62 + np.sin(a) * 0.19, 0) for a in A] + [(0.03, 0.36, 0), (0.0, 0.25, 0)]
    return pose([Tu(P, 0.062, 0, c, 10, n=40, glow=glow), Sp(0.078, 0.078, 0.078, 0, 0.085, 0, 0, c, 14, 10, glow=glow)], S(k))


def chapeau_melon(k=1.0, zone=1):
    """Un petit chapeau melon a poser sur une tete ou un pied : rayon 0,26 k."""
    ms = [La([(0.0, 0.0), (0.24, 0.0), (0.275, 0.030), (0.255, 0.040), (0.185, 0.028), (0.180, 0.13), (0.150, 0.20), (0.09, 0.235), (0, 0.245)], 0, 0, 0, zone, None, 30), La([(0.183, 0.03), (0.190, 0.035), (0.188, 0.075), (0.180, 0.08)], 0, 0, 0, 3, None, 30)]
    return pose(ms, S(k))


def bonhomme(k=1.0):
    ms = [Sp(0.26, 0.24, 0.26, 0, 0.22, 0, 0, NEIGE, 20, 13), Sp(0.185, 0.175, 0.185, 0, 0.56, 0, 0, NEIGE, 18, 12), Sp(0.135, 0.13, 0.135, 0, 0.82, 0, 0, NEIGE, 18, 12)]
    ms += [Sp(0.017, 0.022, 0.014, s * 0.05, 0.86, 0.122, 0, ENCRE, 8, 6) for s in (-1, 1)] + [Cy(0.020, 0.003, 0.13, 0, 0, 0, 0, H("#FF9A4A"), 9, M=T(0, 0.82, 0.12) @ Rx(90))] + [Sp(0.018, 0.018, 0.012, 0, y, z, 0, ENCRE, 7, 5) for y, z in ((0.62, 0.178), (0.52, 0.182), (0.30, 0.245))]
    ms += [La([(0.105, 0), (0.150, 0.02), (0.150, 0.06), (0.105, 0.075)], 0, 0.68, 0, 1, None, 20), B(0.07, 0.19, 0.03, 0.10, 0.50, 0.155, 1, None, 0.012), La([(0, 0), (0.155, 0), (0.155, 0.018), (0.092, 0.022), (0.092, 0.15), (0, 0.155)], 0, 0.925, 0, 3, None, 18)]
    return pose(ms + [Tu([(s * 0.17, 0.60, 0), (s * 0.34, 0.74, 0.02), (s * 0.44, 0.80, 0.02)], 0.014, 0, WOOD_D, 5) for s in (-1, 1)], S(k))


def casque_chantier(k=1.0, zone=1, c=None):
    ms = [dome(0.25, 0.28, 0.20, 0.03, 9, 26, zone, c, 2.0), La([(1.0, 0.0), (1.16, 0.0), (1.17, 0.025), (1.0, 0.045)], 0, 0.0, 0, zone, c, 30, rx=0.25, rz=0.28), B(0.055, 0.03, 0.50, 0, 0.21, 0, zone, c, 0.012)]
    return pose(ms + [Sp(0.15, 0.022, 0.13, 0, 0.022, 0.27, zone, c, 18, 7)], S(k))


def drapeau_golf(k=1.0, zone=1):
    return pose([Cy(0.016, 0.013, 1.10, 0, 0, 0, 0, WHITE, 8), Ex([(0.0, 0.0), (0.42, -0.14), (0.0, -0.28)], 0.020, 0.012, 1.08, 0, zone, None, 0.004), Sp(0.026, 0.026, 0.026, 0, 1.11, 0, 0, GOLD, 9, 7)], S(k))


def mannequin(k=1.0, zone=1):
    ms = [La([(0, 0), (0.16, 0), (0.16, 0.02), (0.03, 0.04), (0.022, 0.42), (0, 0.42)], 0, 0, 0, 0, GOLD, 18), La([(0, 0.40), (0.15, 0.42), (0.165, 0.52), (0.115, 0.68), (0.150, 0.84), (0.145, 0.92), (0.06, 1.00), (0.045, 1.07), (0, 1.08)], 0, 0, 0, zone, None, 22, rz=0.72), La([(0.15, 0.40), (0.30, 0.16), (0.285, 0.15), (0.12, 0.42)], 0, 0, 0, zone, None, 26, rz=0.86), Sp(0.042, 0.042, 0.042, 0, 1.11, 0, 0, GOLD, 10, 7)]
    return pose(ms + [La([(0.118, 0), (0.128, 0.02), (0.118, 0.045)], 0, 0.66, 0, 3, None, 20, rz=0.74)], S(k))


def boule_facettes(r=0.5, glow=0.35):
    """Une boule a facettes : des rangs de petits miroirs."""
    ms = [Sp(r * 0.97, r * 0.97, r * 0.97, 0, 0, 0, 0, H("#8C86B8"), 20, 13)]; rang = np.random.default_rng(3); V, F_, C, U = [], [], [], []; n = 11
    for i in range(1, n):
        t = PI * i / n; m = max(5, int(round(np.sin(t) * 22))); cs = [WHITE, H("#D9E6FF"), H("#F7D9F2"), H("#CFF3FF"), H("#FFF0C0")]
        for j in range(m):
            a = 2 * PI * (j + 0.5 * (i % 2)) / m; w = PI * np.sin(t) * r / m * 0.86; h = PI * r / n * 0.43; N = np.array([np.sin(t) * np.sin(a), np.cos(t), np.sin(t) * np.cos(a)]); X = np.array([np.cos(a), 0, -np.sin(a)]); Y = np.cross(N, X); P = N * r; b = len(V)
            V += [P - X * w - Y * h, P + X * w - Y * h, P + X * w + Y * h, P - X * w + Y * h]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3)]; c = cs[int(rang.integers(5))]; C += [c] * 4; U += [glow * (0.4 + 0.6 * rang.random())] * 4
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals(); flip = np.sum(m.n * m.v, 1).mean() < 0
    if flip: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); m.mat = "objet"; z2(m, 0, 0.0); m.uv2[:, 1] = np.array(U); return ms + [m]


# ------------------------------------------------------------------------------------------------ les maisons
def _bas(rx, rz, h, bandes, seed, objets, rayures=5, z1=1, z3=3, larg=1.05):
    """Ce qu'elles ont toutes : deux vitrines, un store, deux lanternes."""
    ms = corps_ville(rx, rz, h, bandes, seed)
    for k, x in enumerate((-1, 1)): ms += pose(vitrine(larg, 1.40, objets=(objets[k % len(objets)](),)), au_mur(rx, rz, 0.72, x * (rx - 1.07)))
    return ms + store(1.75, 2.32, rz + 0.02, 0.70, rayures, z1, z3) + lanterne(-1.05, 1.36, rz + 0.30) + lanterne(1.05, 1.36, rz + 0.30)


def _fiche(rx, rz, h, ht, top): return dict(taille=[rx + 0.14, rz + 0.16], lum=[[-1.05, 1.36, rz + 0.30], [1.05, 1.36, rz + 0.30]], ombre=(rx, rz, h, ht, top))


def m_bowling():
    """Le Bowling des Nuages : une quille haute comme un etage, et sa boule."""
    rx, rz, h = 2.80, 2.30, 5.2; v = lambda: pose(quille(2.0), T(-0.22, 0.02, 0.10)) + pose(quille(2.0), T(0.06, 0.02, 0.08)) + pose(boule_bowling(0.17), T(0.33, 0.02, 0.12))
    ms = _bas(rx, rz, h, (2.45, 5.1), 61, (v,)) + etages(rx, rz, (2.95,), (-1.60, 0.0, 1.60), 1.10, bacs=((0, 1),), seed=101)
    hat = [bord(rx * 0.98, rz * 0.98, 0.46, 0.0, 0.14, 0.0, 3, -0.06), La([(1.0, 0), (0.98, 0.34), (0.90, 0.46), (0, 0.50)], 0, 0, 0, 3, seg=38, rx=rx * 0.90, rz=rz * 0.90)]
    hat += pose(quille(9.6), T(-0.55, 0.40, -0.15) @ Rz(5)) + pose(boule_bowling(1.02, 1), T(1.28, 0.30, 0.35)) + pose(quille(6.6), T(-1.62, 0.34, 0.40) @ Rz(16))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.4); return ms, _fiche(rx, rz, h, 2.6, 0.4)


def m_appartements():
    """Les Hauts-de-Forme : la plus haute maison de la rue, un balcon par etage, et une cle geante dans le ruban."""
    rx, rz, h = 2.55, 2.15, 10.2; cle = lambda: [Tu([(np.cos(a) * 0.15, 0.95 + np.sin(a) * 0.15, 0.10) for a in np.linspace(0, 2 * PI, 21)], 0.040, 0, GOLD, 8), B(0.06, 0.62, 0.06, 0, 0.20, 0.10, 0, GOLD, 0.015), B(0.17, 0.06, 0.06, 0.10, 0.22, 0.10, 0, GOLD, 0.012), B(0.13, 0.06, 0.06, 0.08, 0.36, 0.10, 0, GOLD, 0.012)]
    ms = _bas(rx, rz, h, (2.45, 4.40, 6.35, 8.30, 10.1), 63, (cle,), 7, 1, 3, 0.90)
    ms += etages(rx, rz, (2.76, 4.71, 6.66, 8.61), (-1.36, 0, 1.36), balcons=((0, 0), (0, 2), (1, 1), (2, 0), (2, 2), (3, 1)), bacs=((0, 1), (1, 0), (1, 2), (2, 1), (3, 0), (3, 2)), seed=103, w=0.56)
    hat = haut(rx, rz, 2.3); k = [Tu([(np.cos(a) * 0.34, 0.95 + np.sin(a) * 0.34, 0) for a in np.linspace(0, 2 * PI, 27)], 0.085, 0, GOLD, 9), B(0.15, 1.30, 0.13, 0, -0.66, 0, 0, GOLD, 0.03), B(0.40, 0.14, 0.13, 0.22, -0.62, 0, 0, GOLD, 0.03), B(0.30, 0.14, 0.13, 0.18, -0.34, 0, 0, GOLD, 0.03)]
    hat += pose(k, T(0.35, 1.05, rz * 0.90) @ Rx(-6) @ Rz(-24) @ S(0.92)); ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-2), 0.4, 1.4); return ms, _fiche(rx, rz, h, 2.3, 0.85)


def m_neige():
    """La Boule a Neige : un globe pose sur son socle d'or, avec un bonhomme, un sapin, et la neige qui ne tombe que dedans."""
    rx, rz, h = 2.80, 2.30, 4.5; v = lambda: pose(bonhomme(0.92), T(-0.18, 0.02, 0.10) @ S(1, 1, 0.55)) + [Sp(0.10, 0.10, 0.08, x, 0.10, 0.12, 0, NEIGE, 12, 8) for x in (0.22, 0.38)] + [Sp(0.10, 0.10, 0.08, 0.30, 0.25, 0.12, 0, NEIGE, 12, 8)]
    ms = _bas(rx, rz, h, (2.45, 4.4), 65, (v,)) + etages(rx, rz, (2.78,), (-1.60, 0.0, 1.60), 1.0, seed=105)
    for a in np.linspace(-70, 70, 13): ms += pose([Sp(0.30, 0.13, 0.17, 0, 0, 0.02, 0, NEIGE, 10, 6)], au_mur(rx, rz, 4.50, a=a))      # la neige deborde du toit
    hat = [La([(1.0, 0.0), (1.06, 0.06), (1.03, 0.20), (0.92, 0.30), (0.90, 0.46), (0.96, 0.52), (0.90, 0.60), (0, 0.60)], 0, 0, 0, 0, GOLD, 40, rx=rx * 0.98, rz=rz * 0.98), ruban(rx * 0.91, rz * 0.91, 0.26, 0.20, 3)]
    R = 2.25; hat += [La([(0, 0), (1.9, 0.02), (1.72, 0.20), (1.0, 0.34), (0, 0.42)], 0, 0.62, 0, 0, NEIGE, 30)]
    for q in np.linspace(0, 2 * PI, 9)[:-1]: hat.append(Tu([(np.sin(q) * R * np.sin(t), 0.62 + R * 0.92 - R * 0.98 * np.cos(t) + 0.08, np.cos(q) * R * np.sin(t)) for t in np.linspace(0.62, PI - 0.05, 15)], 0.035, 0, H("#DDF1FF"), 5, glow=0.25))      # les reflets du verre
    hat += [Tu([(np.sin(q) * R * 0.998, 0.62 + R * 0.92 + 0.08, np.cos(q) * R * 0.998) for q in np.linspace(0, 2 * PI, 45)], 0.028, 0, H("#DDF1FF"), 5, glow=0.25), Sp(0.20, 0.13, 0.20, 0, 0.62 + R * 1.92, 0, 1, None, 14, 9), St(0.30, 0, 0.62 + R * 1.92 + 0.36, 0, 0, GOLD, 0.08, glow=0.6)]
    hat += pose(bonhomme(1.75), T(-0.45, 0.98, 0.50))
    for y, r_ in ((0.0, 0.62), (0.42, 0.48), (0.80, 0.33)): hat += [Cy(r_, 0.05, 0.62, 0.85, 1.24 + y, -0.20, 0, mixc(H("#4E9A70"), H("#8CCBA0"), np.array([y]))[0], 12), Sp(r_ * 0.72, 0.07, r_ * 0.72, 0.85, 1.42 + y, -0.20, 0, NEIGE, 12, 5)]
    hat += [Cy(0.10, 0.10, 0.34, 0.85, 0.92, -0.20, 0, WOOD_D, 9)] + [Sp(0.055, 0.055, 0.055, *p, 0, WHITE, 7, 5, glow=0.3) for p in ((-1.2, 2.6, 0.9), (1.3, 2.9, 0.7), (0.2, 3.6, 0.9), (-0.7, 3.5, -0.4), (1.2, 2.0, 1.3), (-1.5, 1.9, 0.4), (0.5, 4.2, 0.2), (-0.2, 2.5, 1.6))]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.4); return ms, _fiche(rx, rz, h, 3.2, 0.5)


def m_danse():
    """La Piste aux Lampions : une boule a facettes plus large que le toit."""
    rx, rz, h = 2.70, 2.25, 6.8; v = lambda: pose(boule_facettes(0.26, 0.6), T(0, 0.92, 0.10)) + [Tu([(0, 1.16, 0.10), (0, 1.38, 0.10)], 0.012, 0, GOLD, 5)] + pose(note(0.62, 3, None), T(-0.28, 0.05, 0.10)) + pose(note(0.62, 1, None), T(0.28, 0.12, 0.10))
    ms = _bas(rx, rz, h, (2.45, 4.60, 6.7), 67, (v,)) + etages(rx, rz, (2.85, 4.95), (-1.50, 0, 1.50), balcons=((0, 0), (0, 2), (1, 1)), seed=107)
    for k, a in enumerate(np.linspace(-72, 72, 19)): ms += pose([Sp(0.075, 0.095, 0.075, 0, -0.10 - 0.06 * np.sin(k * PI / 2) ** 2, 0.16, 0, [H("#FF8FB1"), H("#7FE0F5"), H("#FFE08A"), H("#B69CF5")][k % 4], 9, 7, glow=1.0)], au_mur(rx, rz, 4.60, a=a))      # une guirlande d'ampoules
    hat = [bord(rx * 0.98, rz * 0.98, 0.42, 0.0, 0.14, 0.0, 2, -0.08), La([(1.0, 0), (0.97, 0.45), (0.60, 0.72), (0.34, 0.80), (0, 0.80)], 0, 0, 0, 1, seg=36, rx=rx * 0.90, rz=rz * 0.90), ruban(rx * 0.90, rz * 0.90, 0.08, 0.26, 3)]
    hat += pose(boule_facettes(1.72, 0.45), T(0, 2.35, 0)) + [La([(0.55, 0), (0.62, 0.06), (0.50, 0.16)], 0, 0.72, 0, 0, GOLD, 24)]
    hat += pose(note(2.1, 3, None), T(-1.95, 0.30, 0.85) @ Ry(18) @ Rz(8)) + pose(note(1.7, 0, GOLD), T(1.95, 0.25, 0.80) @ Ry(-20) @ Rz(-10))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.4); return ms, _fiche(rx, rz, h, 3.0, 0.5)


def m_cuisine():
    """La Cuisine en Folie : une toque gonflee, une louche et un fouet plantes dedans."""
    rx, rz, h = 2.70, 2.25, 6.2; v = lambda: pose(toque(1.35), T(-0.20, 0.46, 0.10) @ S(1, 1, 0.5)) + [La([(0, 0), (0.20, 0), (0.23, 0.05), (0.23, 0.22), (0.21, 0.22), (0.20, 0.06), (0, 0.05)], -0.20, 0.06, 0.12, 0, METAL, 22, rz=0.5), Tu([(0.28, 0.08, 0.12), (0.30, 0.62, 0.12)], 0.022, 0, WOOD, 7), Sp(0.075, 0.11, 0.05, 0.30, 0.72, 0.12, 0, WOOD_L, 12, 8)]
    ms = _bas(rx, rz, h, (2.45, 4.35, 6.1), 69, (v,)) + etages(rx, rz, (2.76, 4.62), (-1.50, 0, 1.50), bacs=((0, 0), (0, 2), (1, 1)), balcons=((1, 0), (1, 2)), seed=109)
    hat = [La([(1.0, 0), (1.03, 0.05), (1.01, 0.95), (0.96, 1.02), (0, 1.02)], 0, 0, 0, 0, WHITE, 40, rx=rx * 0.92, rz=rz * 0.92), ruban(rx * 0.935, rz * 0.935, 0.16, 0.34, 1)]
    for a in np.linspace(0, 2 * PI, 25)[:-1]: hat.append(Bo(0.03, 0.44, 0.03, np.sin(a) * rx * 0.935, 0.53, np.cos(a) * rz * 0.935, 0, H("#E3E6F2"), dos=True))      # les plis
    for k, a in enumerate(np.linspace(0, 2 * PI, 10)[:-1]): hat.append(Sp(1.02, 0.98 + 0.10 * (k % 2), 0.95, np.sin(a) * rx * 0.66, 1.66, np.cos(a) * rz * 0.66, 0, WHITE, 20, 13))
    hat.append(Sp(rx * 0.80, 1.05, rz * 0.80, 0, 2.05, 0, 0, WHITE, 26, 14))
    hat += pose([Tu([(0, 0, 0), (0.05, 1.7, 0)], 0.085, 0, WOOD, 8), La([(0, 0), (0.30, 0.03), (0.40, 0.20), (0.41, 0.36), (0.37, 0.36), (0.35, 0.20), (0.24, 0.08), (0, 0.06)], 0.05, 1.64, 0.22, 0, METAL, 20)], T(0.95, 2.40, 0.35) @ Rz(-22)) + pose([Tu([(0, 0, 0), (0, 0.95, 0)], 0.075, 0, WOOD_D, 8)] + [Tu([(0, 0.92, 0), (np.cos(q) * 0.26, 1.35, np.sin(q) * 0.26), (0, 1.90, 0)], 0.018, 0, METAL, 5, n=12) for q in np.linspace(0, 2 * PI, 7)[:-1]], T(-0.95, 2.30, 0.20) @ Rz(20))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-3), 0.4, 1.4); return ms, _fiche(rx, rz, h, 2.9, 0.6)


def m_patinoire():
    """La Patinoire : un bonnet de laine et son pompon, et un patin sur le cote."""
    rx, rz, h = 2.85, 2.35, 4.7; v = lambda: pose(patin_glace(1.25), T(-0.06, 0.08, 0.10) @ Ry(-8)) + [St(0.10, x, y, 0.09, 0, WHITE, 0.02, glow=0.4) for x, y in ((-0.34, 1.02), (0.30, 1.10), (0.38, 0.78))]
    ms = _bas(rx, rz, h, (2.45, 4.6), 71, (v,)) + etages(rx, rz, (2.85,), (-1.60, 0, 1.60), 1.0, balcons=((0, 1),), seed=111)
    hat = [Tu([(np.sin(a) * rx * 1.00, 0.28, np.cos(a) * rz * 1.00) for a in np.linspace(0, 2 * PI, 49)], 0.34, 0, WHITE, 10)]
    for k, a in enumerate(np.linspace(0, 2 * PI, 41)[:-1]): hat.append(Tu([(np.sin(a) * (rx + 0.30), 0.02, np.cos(a) * (rz + 0.30)), (np.sin(a) * (rx + 0.36), 0.28, np.cos(a) * (rz + 0.36)), (np.sin(a) * (rx + 0.28), 0.56, np.cos(a) * (rz + 0.28))], 0.055, 0, H("#E6EEF8"), 5, n=6))      # les cotes du revers
    for k, (y, r_, zc, c) in enumerate(((0.50, 0.985, 1, None), (1.05, 0.90, 0, WHITE), (1.45, 0.78, 3, None), (1.85, 0.60, 1, None), (2.15, 0.38, 0, WHITE))):
        y1, r1 = [(1.05, 0.90), (1.45, 0.78), (1.85, 0.60), (2.15, 0.38), (2.32, 0.02)][k]; hat.append(La([(r_, y), ((r_ + r1) / 2 + 0.035, (y + y1) / 2), (r1, y1)], 0, 0, 0, zc, c, 40, rx=rx, rz=rz))
    for a in np.linspace(0, 2 * PI, 27)[:-1]: hat.append(Sp(0.075, 0.075, 0.05, np.sin(a) * rx * 0.87, 1.24, np.cos(a) * rz * 0.87, 1, None, 7, 5))
    rg = np.random.default_rng(4); hat += [Sp(0.34, 0.34, 0.34, *(np.array([np.sin(t) * np.cos(p), np.cos(t), np.sin(t) * np.sin(p)]) * 0.32 + [0, 2.66, 0]), 0, WHITE, 9, 7) for t, p in zip(np.arccos(rg.uniform(-1, 1, 16)), rg.uniform(0, 2 * PI, 16))]
    hat += pose(patin_glace(2.5, 3), T(1.95, 0.55, 0.9) @ Ry(-32) @ Rz(-12)); ms += coiffe(hat, rx, rz, T(0, h + 0.02, 0), 0.4, 1.3); return ms, _fiche(rx, rz, h, 2.5, 0.4)


def m_cafe():
    """Le Cafe des Jeux : une tasse fumante, un pion noir et un pion blanc sur la soucoupe."""
    rx, rz, h = 2.80, 2.30, 4.75
    def v():
        ms = [B(0.84, 0.03, 0.10, 0, 0.30, 0.10, 0, WOOD, 0.01)] + pose(tasse(0.95), T(-0.18, 0.33, 0.10) @ S(1, 1, 0.5))
        for k in range(4): ms.append(Cy(0.10, 0.10, 0.055, 0.25, 0.33 + 0.06 * k, 0.10, 0, WHITE if k % 2 else ENCRE, 16, M=S(1, 1, 0.5)))
        return ms + [Bo(0.10, 0.10, 0.02, -0.40 + 0.10 * (i % 8) + 0.05, 0.06 + 0.10 * (i // 8), 0.07, 0, WHITE if (i + i // 8) % 2 else ENCRE) for i in range(16)]
    ms = _bas(rx, rz, h, (2.45, 4.65), 73, (v,)) + etages(rx, rz, (2.82,), (-1.60, 0, 1.60), 1.0, bacs=((0, 0), (0, 2)), balcons=((0, 1),), seed=113) + VIL.lierre_mur(rx, rz, 4.0, 11, -72)
    hat = [La([(0, 0), (0.70, 0), (1.05, 0.10), (1.22, 0.30), (1.19, 0.33), (1.0, 0.17), (0.66, 0.09), (0, 0.09)], 0, 0, 0, 2, None, 44, rx=rx, rz=rz), La([(1.19, 0.30), (1.225, 0.325), (1.19, 0.345)], 0, 0, 0, 0, GOLD, 44, rx=rx, rz=rz)]
    hat += pose(tasse(6.4), T(-0.15, 0.10, 0)) + [St(0.42, -0.15, 1.25, 1.44, 0, GOLD, 0.10, M=Rx(-12), glow=0.3)]
    for s, z, zo in ((-1, 0.6, 0), (0.2, -0.3, 0), (0.9, 0.3, 0)): hat.append(Tu([(s * 0.6 - 0.15 + np.sin(t * 5 + s) * 0.14, 1.95 + t * 1.5, z * 0.5) for t in np.linspace(0, 1, 14)], np.interp(np.linspace(0, 1, 14), [0, 0.3, 1], [0.05, 0.12, 0.02]), 0, WHITE, 7, glow=0.15))      # la vapeur
    for k in range(3): hat.append(Cy(0.50, 0.50, 0.24, 2.05, 0.30 + 0.25 * k, 1.05, 0, ENCRE if k % 2 == 0 else WHITE, 26, b=0.05))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.4); return ms, _fiche(rx, rz, h, 2.2, 0.5)


def m_photo():
    """Le Studio Photo : un appareil a l'ancienne, et son flash pret a partir."""
    rx, rz, h = 2.70, 2.25, 6.4
    def cadre(x, y, w, hh, c, zone=0): return [B(w, hh, 0.05, x, y, 0.09, 0, GOLD, 0.015), B(w - 0.08, hh - 0.08, 0.04, x, y + 0.04, 0.11, zone, c, 0.01), Sp(w * 0.16, w * 0.18, 0.02, x, y + hh * 0.55, 0.132, 0, H("#FFE3C2"), 10, 7), Sp(w * 0.26, w * 0.14, 0.02, x, y + hh * 0.22, 0.130, 1, None, 10, 6)]
    v = lambda: cadre(-0.24, 0.62, 0.42, 0.52, H("#BFE6FA")) + cadre(0.25, 0.74, 0.36, 0.40, H("#FFD9E4")) + cadre(0.22, 0.14, 0.46, 0.46, H("#D8F2C8")) + pose(appareil(0.62), T(-0.26, 0.08, 0.12))
    ms = _bas(rx, rz, h, (2.45, 4.45, 6.3), 75, (v,)) + etages(rx, rz, (2.78, 4.74), (-1.50, 0, 1.50), balcons=((1, 0), (1, 2)), bacs=((0, 1),), seed=115)
    hat = [bord(rx * 0.98, rz * 0.98, 0.40, 0.0, 0.14, 0.0, 3, -0.06), La([(1.0, 0), (0.98, 0.30), (0.90, 0.40), (0, 0.42)], 0, 0, 0, 3, seg=36, rx=rx * 0.90, rz=rz * 0.90)] + pose(appareil(5.0), T(0, 0.40, -0.10))
    hat += [La([(0, 0), (0.16, 0), (0.16, 0.5), (0, 0.5)], 1.05, 2.30, -0.10, 0, METAL, 14), La([(0, 0.05), (0.24, 0.02), (0.56, 0.24), (0.60, 0.30), (0.54, 0.30), (0.20, 0.10), (0, 0.10)], 0, 0, 0, 0, METAL, 26, M=T(1.05, 3.00, 0.02) @ Rx(68)), Sp(0.17, 0.17, 0.17, 1.05, 3.02, 0.20, 0, H("#FFF3C0"), 14, 10, glow=1.0)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(2), 0.4, 1.4); return ms, _fiche(rx, rz, h, 2.5, 0.5)


def m_golf():
    """Le Mini-Golf Fou : une colline d'herbe en guise de toit, un moulin et un drapeau."""
    rx, rz, h = 2.85, 2.35, 5.0; v = lambda: [Sp(0.48, 0.20, 0.10, 0, 0.02, 0.10, 0, VERT, 18, 9)] + pose(drapeau_golf(0.95), T(0.10, 0.16, 0.10) @ S(1, 1, 0.6)) + [Sp(0.065, 0.065, 0.06, -0.24, 0.26, 0.15, 0, WHITE, 12, 8)]
    ms = _bas(rx, rz, h, (2.45, 4.9), 77, (v,)) + etages(rx, rz, (2.90,), (-1.60, 0, 1.60), 1.05, bacs=((0, 0), (0, 1), (0, 2)), seed=117)
    r = np.random.default_rng(6); hat = [dome(rx * 1.03, rz * 1.03, 1.25, 0.02, 11, 40, 0, VERT, 2.4, 0.03), Tu([(np.sin(a) * rx * 1.02, 0.03, np.cos(a) * rz * 1.02) for a in np.linspace(0, 2 * PI, 49)], 0.17, 0, H("#5FA858"), 8)]
    for k in range(26): a, q = r.uniform(0, 2 * PI), r.uniform(0.55, 0.96); y = 1.25 * (1 - q ** 2.4) ** (1 / 2.4); hat.append(Sp(0.15, 0.08, 0.15, np.sin(a) * rx * q, y + 0.03, np.cos(a) * rz * q, 0, mixc(H("#5FA858"), H("#A5DB84"), np.array([r.uniform()]))[0], 8, 5))
    hat += [La([(0, 0), (0.34, 0), (0.34, 0.03), (0.24, 0.035), (0.22, -0.02), (0, -0.02)], 0.95, 1.10, 0.75, 0, ENCRE, 22)] + pose(drapeau_golf(2.1), T(0.95, 1.08, 0.75)) + [Sp(0.34, 0.34, 0.34, 1.85, 0.72, 1.35, 0, WHITE, 20, 14)]
    hat += [La([(0, 0), (0.62, 0), (0.60, 0.15), (0.46, 1.35), (0, 1.35)], -0.85, 1.05, -0.05, 2, None, 22), Cy(0.58, 0.03, 0.62, -0.85, 2.38, -0.05, 1, None, 22), Ex(arch_poly(0.34, 0.52), 0.06, -0.85, 1.14, 0.53, 0, WOOD_D, 0.01), Sp(0.09, 0.09, 0.09, -0.85, 2.18, 0.56, 0, GOLD, 10, 8)]
    for k in range(4): hat += pose([B(0.09, 1.05, 0.05, 0, 0.05, 0, 0, WOOD, 0.01), B(0.34, 0.80, 0.03, 0.14, 0.30, 0.01, 3 if k % 2 else 0, None if k % 2 else WHITE, 0.01)], T(-0.85, 2.18, 0.60) @ Rz(22 + 90 * k))
    ms += coiffe(hat, rx, rz, T(0, h + 0.04, 0), 0.4, 1.3); return ms, _fiche(rx, rz, h, 1.9, 0.6)


def m_mode():
    """Le Podium : une capeline a noeud geant, une plume, et des projecteurs."""
    rx, rz, h = 2.70, 2.25, 6.6; v = lambda: pose(mannequin(1.10), T(-0.20, 0.03, 0.10) @ S(1, 1, 0.5)) + pose(mannequin(0.95, 3), T(0.27, 0.03, 0.10) @ S(1, 1, 0.5))
    ms = _bas(rx, rz, h, (2.45, 4.50, 6.5), 79, (v,), 7) + etages(rx, rz, (2.80, 4.84), (-1.50, 0, 1.50), balcons=((0, 1), (1, 0), (1, 2)), bacs=((0, 0), (0, 2), (1, 1)), seed=119)
    hat = [bord(rx * 0.95, rz * 0.95, 1.10, 0.0, 0.12, 0.16, 1, -0.10), dome(rx * 0.74, rz * 0.74, 1.15, 0.05, e=2.6), ruban(rx * 0.755, rz * 0.755, 0.10, 0.40, 3)]
    for s in (-1, 1): hat += pose([Sp(0.62, 0.42, 0.20, 0.55, 0.06, 0, 3, None, 20, 12), Sp(0.34, 0.20, 0.12, 0.58, 0.06, 0.12, 0, H("#FFFFFF"), 14, 8), Ex([(0.05, 0), (0.55, -0.95), (0.28, -0.92), (0.16, -1.08), (-0.02, -0.05)], 0.07, 0, 0, 0.02, 3, None, 0.02)], T(0.15, 0.42, rz * 0.80) @ (Ry(180) if s < 0 else np.eye(4)) @ Rz(8))
    hat += [Sp(0.20, 0.22, 0.20, 0.15, 0.44, rz * 0.90, 3, None, 14, 9)]; P = [(-1.2, 0.5, 0.2), (-1.7, 1.5, 0.1), (-1.5, 2.5, 0.0), (-0.7, 3.0, 0.0)]; hat.append(Tu(P, [0.06, 0.05, 0.04, 0.02], 0, WHITE, 6, n=20))
    for t in np.linspace(0.12, 1.0, 20):
        i = min(2, int(t * 3)); q = t * 3 - i; a, b = np.array(P[i]), np.array(P[i + 1]); p = a + (b - a) * q; L = 0.62 * np.sin(PI * min(1, t * 0.92 + 0.08)) + 0.10
        for s in (-1, 1): hat.append(leaf(L, L * 0.20, T(*p) @ Rz(-62 + 105 * t) @ Ry(s * 62) @ Rx(-20), mixc(H("#FFB8D0"), WHITE, np.array([t]))[0], 0))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-4), 0.5, 1.5); return ms, _fiche(rx, rz, h, 1.9, 0.5)


def m_chaises():
    """Les Chaises Musicales : une chaise doree grande comme la maison, et des notes qui s'echappent."""
    rx, rz, h = 2.80, 2.30, 4.75; v = lambda: pose(chaise_musique(1.02), T(-0.16, 0.03, 0.10) @ S(1, 1, 0.45)) + pose(note(0.55, 3, None), T(0.28, 0.62, 0.10)) + pose(note(0.42), T(0.26, 0.16, 0.10))
    ms = _bas(rx, rz, h, (2.45, 4.65), 81, (v,)) + etages(rx, rz, (2.82,), (-1.60, 0, 1.60), 1.0, bacs=((0, 1),), balcons=((0, 0), (0, 2)), seed=121)
    hat = [bord(rx * 0.98, rz * 0.98, 0.40, 0.0, 0.14, 0.0, 2, -0.06), La([(1.0, 0), (0.98, 0.26), (0.88, 0.36), (0, 0.38)], 0, 0, 0, 3, seg=38, rx=rx * 0.90, rz=rz * 0.90)] + pose(chaise_musique(4.1), T(0, 0.34, 0.35) @ Ry(-16))
    hat += pose(note(2.3, 3, None), T(-1.85, 1.5, 0.5) @ Ry(14) @ Rz(12)) + pose(note(1.7, 1, None), T(1.75, 2.3, 0.3) @ Ry(-14) @ Rz(-10)) + [Tu([(s * 1.8, 0.2, 0.4), (s * 1.95, 0.9, 0.45), (s * 1.8, 1.6 if s < 0 else 2.4, 0.45)], 0.025, 0, GOLD, 5, n=12) for s in (-1, 1)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.4); return ms, _fiche(rx, rz, h, 2.8, 0.4)


def m_mystere():
    """La Chambre Close : un chapeau pointu ferme par un cadenas, et une serrure a la place de la lune."""
    rx, rz, h = 2.65, 2.25, 6.4; v = lambda: pose(cadenas(0.95), T(-0.16, 0.10, 0.10)) + pose(point_question(0.62), T(0.28, 0.45, 0.10)) + [Tu([(0.12, 0.10, 0.12), (0.42, 0.16, 0.12)], 0.016, 0, GOLD, 6), B(0.05, 0.05, 0.02, 0.40, 0.10, 0.12, 0, GOLD, 0.006)]
    ms = _bas(rx, rz, h, (2.45, 4.45, 6.3), 83, (v,), 5) + etages(rx, rz, (2.78, 4.74), (-1.46, 0, 1.46), balcons=((1, 1),), seed=123) + VIL.lierre_mur(rx, rz, 5.2, 9, 70)
    HT = 3.7; hat = [bord(rx * 0.98, rz * 0.98, 0.50, 0.0, 0.14, 0.05, 2, -0.10), La([(1.0, 0), (0.80, 0.55), (0.44, 1.75), (0.16, 2.9), (0.05, HT), (0, HT)], 0, 0.02, 0, 1, seg=36, rx=rx * 0.97, rz=rz * 0.97), ruban(rx * 0.93, rz * 0.93, 0.14, 0.40, 3)]
    for y, q in ((1.05, 0.625), (1.75, 0.435)): hat.append(La([(1.0, 0), (1.035, 0.035), (1.0, 0.07)], 0, y, 0, 0, GOLD, 34, rx=rx * 0.97 * q, rz=rz * 0.97 * q))
    hat += pose(cadenas(1.75), T(0, 0.30, rz * 0.86) @ Rx(-16)) + [Sp(0.16, 0.16, 0.16, 0, HT + 0.10, 0, 0, GOLD, 12, 8)] + pose(point_question(1.05, GOLD, 0.35), T(0, HT + 0.18, 0)) + [St(0.13, np.sin(a) * rx * 0.97 * q + 0.0, y, np.cos(a) * rz * 0.97 * q, 0, H("#FFE9A8"), 0.05, M=Ry(np.degrees(a)) @ Rx(-26), glow=0.6) for a, y, q in ((0.9, 1.30, 0.58), (-1.0, 1.42, 0.55), (0.5, 2.25, 0.33), (-0.45, 2.55, 0.27), (2.2, 1.5, 0.53), (-2.3, 1.2, 0.62))]
    ms += coiffe(hat, rx, rz, T(0, h + 0.03, 0) @ Rz(3), 0.4, 1.4); return ms, _fiche(rx, rz, h, 3.6, 0.05)


def m_chapeau():
    """Le Club des Detectives : un melon, une loupe, et la question que tout le monde se pose."""
    rx, rz, h = 2.70, 2.25, 6.6; loupe = lambda k: pose([Tu([(np.cos(a) * 0.17, np.sin(a) * 0.17, 0) for a in np.linspace(0, 2 * PI, 25)], 0.026, 0, GOLD, 8), La([(0, 0), (0.155, 0), (0.155, 0.012), (0, 0.022)], 0, 0, 0, 0, H("#CFEFFF"), 24, M=Rx(90), glow=0.35), Tu([(0.13, -0.13, 0), (0.36, -0.36, 0)], [0.030, 0.038], 0, WOOD_D, 8, n=2)], S(k))
    v = lambda: pose(chapeau_melon(1.05), T(-0.16, 0.34, 0.10) @ S(1, 1, 0.5)) + [La([(0, 0), (0.10, 0), (0.10, 0.02), (0.025, 0.04), (0.02, 0.30), (0, 0.30)], -0.16, 0.04, 0.10, 0, GOLD, 14, rz=0.6)] + pose(loupe(0.85), T(0.24, 0.82, 0.12)) + pose(point_question(0.45), T(0.26, 0.06, 0.10))
    ms = _bas(rx, rz, h, (2.45, 4.50, 6.5), 85, (v,)) + etages(rx, rz, (2.80, 4.82), (-1.5, 0, 1.5), balcons=((0, 1), (1, 0), (1, 2)), bacs=((0, 0), (0, 2)), seed=125) + cheminee_(1.55, h + 0.55, -0.9)
    hat = melon(rx, rz, 1.55) + pose(point_question(2.0, GOLD, 0.25), T(0.0, 1.50, 0) @ Rz(-6)) + pose(loupe(3.0), T(-1.35, 1.55, 1.05) @ Ry(-12) @ Rz(-96))
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-3), 0.3, 1.3); return ms, _fiche(rx, rz, h, 1.6, 0.5)


def cheminee_(x, y, z): return VIL.cheminee(x, y, z)


def m_chantier():
    """Le Grand Chantier : un casque jaune, une grue qui depasse, et des planches en vitrine."""
    rx, rz, h = 2.70, 2.25, 5.6; v = lambda: pose(casque_chantier(1.15), T(-0.16, 0.34, 0.10) @ S(1, 1, 0.5)) + [Bo(0.20, 0.09, 0.10, -0.28 + 0.21 * (i % 3) + 0.05 * (i // 3), 0.06 + 0.10 * (i // 3), 0.11, 0, H("#D98A6A") if (i + i // 3) % 2 else H("#C9744F")) for i in range(6)] + [Tu([(0.30, 0.10, 0.12), (0.34, 0.66, 0.12)], 0.022, 0, WOOD, 6), B(0.20, 0.10, 0.08, 0.34, 0.64, 0.12, 0, METAL, 0.015)]
    ms = _bas(rx, rz, h, (2.45, 5.5), 87, (v,), 7, 1, 3) + etages(rx, rz, (3.10,), (-1.50, 0, 1.50), 1.25, balcons=((0, 1),), seed=127)
    hat = [dome(rx * 0.96, rz * 0.96, 1.75, 0.10, 11, 40, 1, None, 2.1), La([(1.0, 0.0), (1.14, 0.02), (1.15, 0.12), (1.0, 0.20)], 0, 0, 0, 1, None, 44, rx=rx * 0.96, rz=rz * 0.96), Sp(rx * 0.62, 0.10, 0.90, 0, 0.08, rz * 0.96, 1, None, 26, 8)]
    for s in (-1, 0, 1): hat.append(Tu([(s * rx * 0.30 * (0.6 + 0.4 * np.sin(t)), 0.14 + 1.77 * np.sin(t) ** 0.95, rz * 0.965 * np.cos(t)) for t in np.linspace(0.12, PI - 0.12, 20)], 0.13, 1, None, 7))
    hat += [St(0.40, 0, 0.95, rz * 0.92, 0, WHITE, 0.08, M=Rx(-24), glow=0.2)]; X, Z = 1.25, -1.10      # la grue
    for dx in (-0.22, 0.22):
        for dz in (-0.22, 0.22): hat.append(Bo(0.07, 4.6, 0.07, X + dx, 0.4, Z + dz, 3, None, dos=True))
    for k in range(7):
        y = 0.6 + 0.62 * k
        for dz in (-0.22, 0.22): hat.append(Tu([(X - 0.22, y, Z + dz), (X + 0.22, y + 0.60, Z + dz)], 0.026, 3, None, 4, n=2)); hat.append(Bo(0.44, 0.05, 0.05, X, y, Z + dz, 3, None, dos=True))
    for dy, dz in ((0.0, -0.18), (0.0, 0.18), (0.34, 0.0)): hat.append(Bo(5.2, 0.07, 0.07, X - 1.5, 4.95 + dy, Z + dz, 3, None, dos=True))
    for k in range(12): x = X - 4.0 + 0.44 * k; hat.append(Tu([(x, 4.98, Z + 0.18), (x + 0.22, 5.30, Z), (x + 0.44, 4.98, Z + 0.18)], 0.024, 3, None, 4, n=5))
    hat += [B(0.70, 0.60, 0.60, X, 4.35, Z, 0, WHITE, 0.05), B(0.50, 0.30, 0.02, X, 4.52, Z + 0.305, 0, H("#9ED8EE"), 0.01, glow=0.8), B(0.60, 0.50, 0.50, X + 1.0, 4.55, Z, 0, H("#8A86A6"), 0.04), Tu([(X - 3.2, 4.95, Z), (X - 3.2, 3.35, Z)], 0.018, 0, ENCRE, 4, n=2), Tu([(X - 3.2, 3.38, Z), (X - 3.10, 3.24, Z), (X - 3.2, 3.14, Z), (X - 3.32, 3.20, Z)], 0.035, 0, METAL, 6, n=10)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0), 0.4, 1.4); return ms, _fiche(rx, rz, h, 1.8, 0.4)


MAISONS = dict(bowling=m_bowling, hauts_forme=m_appartements, boule_neige=m_neige, piste_danse=m_danse, cuisine_folle=m_cuisine, patinoire=m_patinoire, cafe_jeux=m_cafe, studio_photo=m_photo, minigolf=m_golf, podium_mode=m_mode, chaises=m_chaises, mystere=m_mystere, chapeau_vole=m_chapeau, grand_chantier=m_chantier)
COULEURS = dict(bowling=[["#F0705E", "#FFF3DC", "#5B6FE0"]], hauts_forme=[["#3F4C8C", "#FFEFDC", "#D9709A"]], boule_neige=[["#F0705E", "#E6F1FA", "#5FA9E0"]], piste_danse=[["#7B5CE0", "#F3E9FF", "#FF7FB0"]], cuisine_folle=[["#E8664F", "#FFF6E2", "#F2B84B"]], patinoire=[["#4FA8E0", "#F2F8FF", "#F0705E"]],
                cafe_jeux=[["#4FA38B", "#FFF1DC", "#C97B4E"]], studio_photo=[["#E9709F", "#FFF6EC", "#4F6FC8"]], minigolf=[["#F0705E", "#FFF8E2", "#F2B84B"]], podium_mode=[["#F7E3EC", "#FFF4F6", "#D9468A"]], chaises=[["#C9485B", "#FFF3DE", "#8F7EE6"]], mystere=[["#4B3B8C", "#E6E0F4", "#E9A23C"]],
                chapeau_vole=[["#5A4636", "#F6EAD6", "#B5483E"]], grand_chantier=[["#FFC23D", "#F1F0F6", "#F08A3C"]])


if __name__ == "__main__":
    VIL.LISTE = {k: f for k, f in MAISONS.items()}; VIL.COULEURS_VILLE.update(COULEURS); VIL.main(sys.argv[1:] or list(MAISONS))
