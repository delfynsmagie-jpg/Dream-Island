"""La Pension des Chapeaux : c'est la qu'habitent les marchands de l'ile. Deux etages, une galerie, et leurs chapeaux empiles sur le toit.

Usage : python tools/art/pension.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403

PORTES = ("#E8566A", "#FFB23F", "#6CC9AD", "#5B9BE0", "#8F7EE6", "#F58FA8", "#8FB36A", "#F0803E", "#3BC9DB")      # une boite aux lettres par marchand


def boites(x, z, ry):
    """Le casier des lettres : neuf petites portes de couleur sous un toit de bois."""
    ms = [B(1.02, 0.10, 0.26, 0, 0.30, 0, 0, WOOD_D, r=0.02), B(1.02, 0.94, 0.20, 0, 0.40, -0.02, 0, WOOD_L, r=0.02), B(1.16, 0.07, 0.40, 0, 1.34, 0.03, 0, WOOD, r=0.02)]
    ms += [B(0.09, 0.36, 0.09, s * 0.42, 0, 0, 0, WOOD_D, r=0.02) for s in (-1, 1)]
    for k, c in enumerate(PORTES):
        x0, y0 = -0.32 + 0.32 * (k % 3), 0.46 + 0.29 * (k // 3); ms += [B(0.28, 0.24, 0.03, x0, y0, 0.09, 0, H(c), r=0.012), Sp(0.022, 0.022, 0.016, x0 + 0.09, y0 + 0.12, 0.112, 0, GOLD, 8, 5)]
    return incline(ms, T(x, 0, z) @ Ry(ry))


def pension():
    rx, rz, h = 3.10, 2.35, 2.30; r2x, r2z, h2 = 2.60, 1.92, 1.72
    ms = corps(rx, rz, h, fen=((-40, 21), (40, 22)), seed=17, sur=0.16) + lierre(rx, rz, h, 9, 46, (-66, 150))
    # la galerie du premier : un grand bord de chapeau, et sa rambarde
    gal = [bord(rx * 0.92, rz * 0.92, 0.72, 0.02, 0.15, 0.04, 6, 0.10), coiffe([La([(0.0, 0.0), (0.955, 0.02), (0.965, 0.08), (0.0, 0.09)], 0, 0, 0, 0, WOOD_L, seg=44, rx=rx, rz=rz)], rx, rz, T(0, 0, 0))[0]]
    n = 26
    for i in range(n):
        a = 2 * PI * i / n; ca, sa = np.cos(a), np.sin(a); q = (abs(sa) ** 3 + abs(ca) ** 3) ** (-1 / 3); gal.append(Cy(0.028, 0.028, 0.40, sa * rx * 0.99 * q, 0.08, ca * rz * 0.99 * q, 0, CREAM, 7))
    t = np.linspace(0, 2 * PI, 49); q = (np.abs(np.sin(t)) ** 3 + np.abs(np.cos(t)) ** 3) ** (-1 / 3); gal.append(Tu([(np.sin(a) * rx * 0.99 * k, 0.49, np.cos(a) * rz * 0.99 * k) for a, k in zip(t, q)], 0.042, 0, WOOD, 7, caps=False))
    ms += incline(gal, T(0, h, 0))
    # l'etage : une fenetre par chambre, le pot de fleurs au balcon
    up = murs(r2x, r2z, h2, 2, sur=0.10) + poutres(r2x, r2z, h2, (22, -22, 66, -66, 112, -112, 158, -158))
    for k, a in enumerate((-44, 0, 44, 90, -90, 136, -136, 180)): up += fenetre(a, r2x, r2z, 0.98, 0.30, a in (-44, 0, 44), seed=30 + k)
    ms += incline(up, T(0, h + 0.06, 0))
    # les chapeaux, du plus grand au plus petit : canotier, melon, bonnet a pompon
    y = h + h2 + 0.06; s = 1.0
    can = [bord(r2x * 0.96, r2z * 0.96, 0.78, 0.0, 0.12, 0.03, 5, 0.06), La([(0.98, 0.02), (0.96, 0.66), (0.90, 0.74), (0.0, 0.80)], 0, 0, 0, 1, seg=36, rx=r2x * 0.98, rz=r2z * 0.98), ruban(r2x * 0.975, r2z * 0.975, 0.08, 0.26, 3)]
    ms += coiffe(can, r2x, r2z, T(0.02, y, 0) @ Rz(3) @ Rx(2))
    mel = [dome(1.52, 1.34, 1.12, 0.04, e=2.6, seg=32, c=H("#6E5FC0")), La([(0.92, 0.02), (1.22, -0.05), (1.42, 0.03), (1.47, 0.15), (1.40, 0.18), (1.18, 0.07), (0.92, 0.10)], 0, 0, 0, 0, H("#6E5FC0"), seg=36, rx=1.52, rz=1.34), ruban(1.525, 1.345, 0.12, 0.20, 0, H("#FFD98A"))]
    ms += incline(mel, T(-0.22, y + 0.84, 0.02) @ Rz(-8) @ Rx(3))
    bon = [dome(0.98, 0.94, 0.86, 0.12, e=2.2, seg=26, c=H("#F0806A"), f=0.02), La([(0.98, -0.16), (1.18, -0.12), (1.22, 0.06), (1.16, 0.20), (1.0, 0.22)], 0, 0, 0, 0, CREAM, seg=28, rx=0.98, rz=0.94), Sp(0.21, 0.20, 0.21, 0.02, 1.10, 0, 0, CREAM, 11, 8)]
    ms += incline(bon, T(-0.08, y + 1.92, 0.04) @ Rz(9))
    # devant : la lanterne, le casier des lettres, un banc et deux pots
    ms += lanterne(0.92, 1.66, rz + 0.28) + boites(-1.72, rz + 0.40, 14)
    ms += incline([B(1.10, 0.06, 0.32, 0, 0.36, 0, 0, WOOD_L, r=0.02), B(1.10, 0.05, 0.30, 0, 0.62, -0.17, 0, WOOD_L, r=0.02, M=Rx(-78))] + [B(0.07, 0.36, 0.28, k * 0.44, 0, 0, 0, WOOD_D, r=0.02) for k in (-1, 1)], T(1.86, 0, rz + 0.34) @ Ry(-14))
    ms += incline(pot_fleuri("#FFD35C"), T(-0.98, 0, rz + 0.30)) + incline(pot_fleuri("#F58FA8", 0.15, 0.22), T(2.72, 0, rz + 0.02))
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.92, 1.66, rz + 0.34], [0, 1.6, rz + 1.0]])


b.LISTE.clear(); b.LISTE["pension"] = pension
b.COULEURS["pension"] = [["#F2CF86", "#FFF4E2", "#E8566A"], ["#E9C98E", "#EAF2F6", "#5B9BE0"], ["#EFD9A0", "#F6ECFA", "#6CC9AD"]]
b.OMBRES["pension"] = (3.40, 2.65, 4.6, 2.4, 0.5)

if __name__ == "__main__":
    b.main(["pension"])
