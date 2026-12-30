"""Ton garage : une grande porte ouverte, ses outils au mur, et une casquette de mecanicien en guise de toit, lunettes relevees.

Usage : python tools/art/remise.py          -> assets/models/bat_remise.glb et sa fiche dans data/batiments_points.json
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maisons_voisins as v  # noqa: E402
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, WOOD, WOOD_L, WOOD_D, CREAM, GOLD, PI  # noqa: E402,F401

RX, RZ, HH = 3.05, 2.35, 2.55
W, HT, FOND = 1.52, 1.98, 0.40       # demi-largeur et hauteur de la grande porte, fond de l'alcove
FER = H("#4A4766"); GOMME = H("#3A3550"); ACIER = H("#C9CBDA"); VITRE = H("#9ED8EE")


def percer(m):
    """Retire du mur ce qui boucherait la grande porte ; son cadre cache la decoupe."""
    d = (np.abs(m.v[:, 0]) < W) & (m.v[:, 1] < HT - 0.02) & (m.v[:, 2] > 0); m.f = m.f[~d[m.f].any(1)]; return m


def pneu(x, y, z, r=0.36, e=0.10): return La([(r * 0.45, -e * 0.7), (r * 0.84, -e), (r, -e * 0.4), (r, e * 0.4), (r * 0.84, e), (r * 0.45, e * 0.7), (r * 0.45, -e * 0.7)], x, y, z, 0, GOMME, 20)


def cle(x, y, z, s=1.0, a=0):
    """Une cle plate, accrochee au mur."""
    return incline([B(0.045, 0.30, 0.022, 0, -0.15, 0, 0, ACIER, r=0.006)] + [m for k in (1, -1) for m in incline([Tu([(-0.055, 0.075, 0), (-0.062, 0.02, 0), (0, -0.018, 0), (0.062, 0.02, 0), (0.055, 0.075, 0)], 0.020, 0, ACIER, 6)], T(0, 0.17 * k, 0) @ Rz(0 if k > 0 else 180))], T(x, y, z) @ Rz(a) @ np.diag([s, s, 1, 1]))


def bidon(x, y, z, c): return [Cy(0.085, 0.085, 0.17, x, y, z, 0, H(c), 14), Cy(0.089, 0.089, 0.015, x, y + 0.165, z, 0, ACIER, 14), Tu([(x - 0.085, y + 0.14, z), (x, y + 0.27, z), (x + 0.085, y + 0.14, z)], 0.007, 0, FER, 4, n=8)]


def alcove():
    p = RZ - FOND; zm = (RZ + FOND) / 2; ms = []
    n, k = 8, 5; dx, dz = 2 * W / n, (p + 0.10) / k
    for i in range(n):
        for j in range(k): ms.append(B(dx - 0.008, 0.05, dz - 0.008, -W + (i + 0.5) * dx, -0.012, FOND + (j + 0.5) * dz, 0, H("#F1EEF6") if (i + j) % 2 else H("#8FA6C8"), r=0.004, seg=1))
    mur = H("#DCE8F3")
    ms += [B(2 * W + 0.16, HT + 0.05, 0.08, 0, 0, FOND - 0.04, 0, mur, r=0.0, seg=1), B(2 * W, 0.06, p, 0, HT, zm, 0, H("#C7D5E6"), r=0.0, seg=1)] + [B(0.08, HT + 0.05, p, s * (W + 0.04), 0, zm, 0, mur, r=0.0, seg=1) for s in (-1, 1)]
    ms += [B(2 * W, 0.30, 0.03, 0, 0.03, FOND + 0.015, 3, None, r=0.004, seg=1)]
    # le panneau des outils, l'etagere et ses pots de peinture
    ms += [B(1.62, 0.78, 0.035, -0.45, 0.84, FOND + 0.02, 0, WOOD_L, r=0.012), B(1.68, 0.05, 0.05, -0.45, 1.61, FOND + 0.03, 0, WOOD, r=0.01), B(1.68, 0.05, 0.05, -0.45, 0.80, FOND + 0.03, 0, WOOD, r=0.01)]
    ms += cle(-1.08, 1.22, FOND + 0.06, 1.15, 12) + cle(-0.82, 1.24, FOND + 0.06, 0.95, -6) + cle(-0.60, 1.26, FOND + 0.06, 0.78, 8)
    ms += incline([Tu([(0, -0.24, 0), (0, 0.16, 0)], 0.024, 0, WOOD_D, 7, n=2), B(0.24, 0.10, 0.07, 0, 0.13, 0, 0, FER, r=0.02)], T(-0.28, 1.22, FOND + 0.08) @ Rz(-10))
    ms += incline([Ex([(-0.22, 0.06), (0.24, 0.06), (0.24, -0.02), (-0.22, -0.13)], 0.014, 0, 0, 0, 0, ACIER, 0.003), B(0.14, 0.17, 0.035, 0.29, -0.06, 0, 3, None, r=0.02)], T(0.06, 1.24, FOND + 0.07) @ Rz(72))
    ms += [B(0.92, 0.05, 0.24, 0.98, 1.06, FOND + 0.13, 0, WOOD, r=0.012), B(0.92, 0.05, 0.24, 0.98, 1.50, FOND + 0.13, 0, WOOD, r=0.012)]
    for i, c in enumerate(("#E8566A", "#FFD35C", "#5B9BE0")): ms += bidon(0.66 + i * 0.27, 1.11, FOND + 0.14, c)
    for i, c in enumerate(("#6CC9AD", "#F58FA8")): ms += bidon(0.72 + i * 0.27, 1.55, FOND + 0.14, c)
    ms += incline(v.roue(0.20), T(1.27, 1.76, FOND + 0.16)) + [pneu(1.18, 0.12, FOND + 0.42, 0.30, 0.09), pneu(1.18, 0.30, FOND + 0.42, 0.30, 0.09)]
    # la lampe, au milieu
    ms += [Tu([(0, HT, zm), (0, HT - 0.12, zm)], 0.010, 0, FER, 5, n=2), La([(0.05, 0.10), (0.20, 0), (0.19, -0.01), (0.04, 0.07)], 0, HT - 0.24, zm, 3, None, 18), Sp(0.085, 0.075, 0.085, 0, HT - 0.24, zm, 0, H("#FFE6A8"), 10, 7, glow=1.0)]
    return ms


def grande_porte():
    ms = []
    for s in (-1, 1): ms += [B(0.28, HT + 0.06, 0.34, s * (W + 0.13), 0, RZ - 0.02, 0, CREAM, r=0.03), B(0.30, 0.20, 0.36, s * (W + 0.13), 0, RZ - 0.02, 3, None, r=0.03), Sp(0.055, 0.055, 0.03, s * (W + 0.13), 1.30, RZ + 0.16, 0, H("#FF8D78") if s < 0 else H("#8CE0B8"), 10, 7, glow=1.0)]
    ms += [B(2 * W + 0.62, 0.26, 0.40, 0, HT - 0.01, RZ - 0.02, 0, CREAM, r=0.04)]
    for i in range(13): ms.append(B(0.115, 0.20, 0.02, -W + 0.02 + i * 0.25, HT + 0.02, RZ + 0.182, 3, None, r=0.004, seg=1))      # la frise a damier du linteau
    # le rideau, releve : ses dernieres lames et sa poignee
    ms += [B(2 * W - 0.02, 0.085, 0.035, 0, HT - 0.10 - k * 0.095, RZ - 0.16, 3, None, r=0.012) for k in range(3)] + [Tu([(-0.16, HT - 0.31, RZ - 0.13), (-0.16, HT - 0.345, RZ - 0.10), (0.16, HT - 0.345, RZ - 0.10), (0.16, HT - 0.31, RZ - 0.13)], 0.014, 0, GOLD, 6)]
    return ms


def casquette():
    """La casquette, ses coutures, son bouton, sa visiere en auvent, et les lunettes de conduite remontees dessus."""
    dh, y0, e = 1.40, 0.28, 2.6; rx, rz = RX * 1.12, RZ * 1.14
    hat = [dome(rx, rz, dh, y0, e=e, seg=46), La([(0.99, -0.18), (1.06, -0.14), (1.075, 0.22), (1.13, 0.31)], 0, 0, 0, 3, seg=44, rx=RX, rz=RZ * 1.02), Sp(0.15, 0.09, 0.15, 0, y0 + dh + 0.01, 0, 3, None, 12, 7)] + v.visiere(RX * 1.03, RZ * 1.05, 0.05, 1.02, 0.86, 0.30, 3)
    t = np.linspace(0.06, PI / 2 * 0.96, 15); k = 1.004
    for a in np.radians((0, 60, 120, 180, 240, 300)):
        r, h = np.cos(t) ** (2 / e) * k, np.sin(t) ** (2 / e); s = Tu([(np.sin(a) * rx * q, y0 + dh * p, np.cos(a) * rz * q) for q, p in zip(r, h)], 0.022, 1, None, 5, n=15); s.c[:, :3] *= 0.80; hat.append(s)
    # la sangle des lunettes fait le tour de la calotte
    y = 0.60; q = (1 - y ** e) ** (1 / e); a = np.linspace(0, 2 * PI, 49); P = np.stack([np.sin(a) * rx * q * 1.012, np.full(49, y0 + dh * y), np.cos(a) * rz * q * 1.012], 1); P[-1] = P[0]
    hat.append(z2(sweep(P, 1.0, 4, color=H("#7A4A34"), caps=False, section=[(-0.10, -0.03), (0.10, -0.03), (0.10, 0.03), (-0.10, 0.03)])))
    for s in (-1, 1):
        M = T(s * 0.44, y0 + dh * y + 0.02, rz * q * 1.022) @ Ry(s * 9) @ Rx(-34)
        hat += incline([incline([La([(0.27, -0.03), (0.36, -0.04), (0.385, 0.04), (0.34, 0.11), (0.28, 0.10), (0.27, -0.03)], 0, 0, 0, 0, GOLD, 26)], Rx(90))[0], Sp(0.285, 0.285, 0.075, 0, 0, 0.045, 0, H("#A9E4F7"), 20, 10, glow=0.55), incline([Ex([(-0.16, 0.02), (-0.09, 0.16), (-0.03, 0.17), (-0.11, 0.0)], 0.012, 0, 0, 0, 0, H("#FFFFFF"), 0.003, glow=0.6)], T(0.0, 0.03, 0.115))[0]], M)
    hat += [Tu([(-0.12, y0 + dh * y + 0.05, rz * q * 1.06), (0, y0 + dh * y + 0.10, rz * q * 1.07), (0.12, y0 + dh * y + 0.05, rz * q * 1.06)], 0.035, 0, GOLD, 7)]
    return hat


def pompe(x, z):
    """Une petite pompe a etincelles."""
    return incline([B(0.50, 0.08, 0.40, 0, 0, 0, 0, FER, r=0.02), B(0.42, 0.92, 0.32, 0, 0.07, 0, 3, None, r=0.07, seg=3), B(0.30, 0.24, 0.02, 0, 0.64, 0.160, 0, H("#FFF6E2"), r=0.02), St(0.075, 0, 0.76, 0.175, 0, GOLD, 0.02), Sp(0.13, 0.13, 0.13, 0, 1.12, 0, 0, H("#FFE6A8"), 14, 10, glow=1.0), Cy(0.10, 0.12, 0.05, 0, 0.98, 0, 0, FER, 14),
                    Tu([(0.21, 0.72, 0.02), (0.36, 0.62, 0.05), (0.38, 0.30, 0.08), (0.27, 0.22, 0.08), (0.25, 0.46, 0.06)], 0.022, 0, GOMME, 7, n=22), B(0.05, 0.15, 0.08, 0.245, 0.44, 0.06, 0, ACIER, r=0.015)], T(x, 0, z) @ Ry(-16))


def remise():
    prof = [(0.02, 0.30), (0.05, 0.86), (0.045, 1.45), (0.02, HT + 0.01), (0.0, HH * 0.90), (-0.05, HH), (-0.10, HH + 0.24), (-0.6, HH + 0.27)]
    w = wall_shell(RX, RZ, prof, seg=108, color=WHITE); w.c[:, :3] *= (0.90 + 0.10 * np.clip((w.v[:, 1] - 0.3) / 1.2, 0, 1))[:, None]
    ms = [z2(percer(w), 2)]
    s = b.socle(RX, RZ, 5, trou=W + 0.30); base = wall_shell(RX, RZ, [(0.06, -0.55), (0.06, 0.36), (0.0, 0.38)], seg=108, color=STONE_D); s[-1] = z2(percer(base)); ms += s
    ms += poutres(RX, RZ, HH, (66, -66, 118, -118, 152, -152, 180), WOOD, ceinture=False)
    for a in (-58, 58): ms += fenetre(a, RX, RZ, 1.28, 0.30, True, 5 if a < 0 else 6)
    ms += fenetre(90, RX, RZ, 1.28, 0.32, False) + fenetre(-90, RX, RZ, 1.28, 0.32, False)
    ms += alcove() + grande_porte() + coiffe(casquette(), RX, RZ, T(0, HH + 0.02, 0) @ Rz(3))
    for s_ in (-1, 1): ms += lanterne(s_ * (W + 0.13), 1.84, RZ + 0.44, 0.9)
    # devant : la dalle et ses bandes, les pneus, la pompe, la caisse a outils
    ms += [B(2 * W + 0.5, 0.045, 0.86, 0, -0.012, RZ + 0.56, 0, H("#DAD7E4"), r=0.02, seg=1)] + [incline([B(0.16, 0.012, 0.62, 0, 0, 0, 0, MIEL if i % 2 else WHITE, r=0.003, seg=1)], T(-W + 0.02 + i * 0.38, 0.034, RZ + 0.56) @ Ry(28))[0] for i in range(9)]
    ms += [pneu(-2.42, 0.10 + 0.19 * k, RZ + 0.34, 0.33 - 0.02 * (k == 2), 0.095) for k in range(3)] + pompe(2.45, RZ + 0.42)
    return ms, dict(taille=[RX + 0.12, RZ + 0.12], lum=[[0.0, 1.5, RZ + 0.75], [0.0, 1.45, 1.2]], place=[0.0, 1.30], ronds=[[-2.42, RZ + 0.34, 0.36], [2.45, RZ + 0.42, 0.30]])


MIEL = H("#FFC94D"); WHITE = np.ones(3); STONE_D = b.STONE_D; wall_shell = b.wall_shell
b.LISTE.clear(); b.LISTE["remise"] = remise
b.COULEURS["remise"] = [["#3E78B8", "#FFF3DE", "#F0704E"], ["#D9584F", "#F1F4FA", "#FFC94D"], ["#4FA38B", "#FFF6E2", "#7A66F2"], ["#4B4A66", "#FBEBD3", "#6CC9AD"]]
b.OMBRES["remise"] = (3.30, 2.60, 2.5, 1.5, 0.4)

if __name__ == "__main__":
    b.main(["remise"])
