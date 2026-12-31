"""Ton garage : une grande porte ouverte, ses outils au mur, et une casquette de mecanicien en guise de toit, lunettes relevees.
Et ce qu'il y a dedans : les plateaux lumineux ou sont ranges les vehicules, l'etabli, la servante a tiroirs, l'enseigne au neon.

Usage : python tools/art/remise.py [bati|pieces]
  bati   -> assets/models/bat_remise.glb et sa fiche dans data/batiments_points.json
  pieces -> assets/models/remise.glb, et leurs dimensions dans data/props.json
"""
import json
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



# ------------------------------------------------------------------------------------------------ dedans
def plateau(plein=True):
    """Un plateau rond, un metre de rayon : on le met a la taille du vehicule. Son bord s'allume quand la place est prise."""
    q = np.linspace(0, 2 * PI, 49); neon = H("#FFD98A") if plein else H("#8C86B8")
    ms = [La([(0, 0), (0.99, 0), (1.02, 0.035), (1.01, 0.085), (0.96, 0.10), (0.92, 0.10), (0.90, 0.085), (0, 0.085)], 0, 0, 0, 0, H("#4C4A72") if plein else H("#6B688C"), 44)]
    ms += [Tu([(np.sin(a) * 0.935, 0.103, np.cos(a) * 0.935) for a in q], 0.018, 0, neon, 6, caps=False, glow=1.0 if plein else 0.45)]
    c = H("#6F6DA6") if plein else H("#7D7AA0")
    ms += [incline([Ex([(np.sin(k * PI / 5) * (0.62 if k % 2 == 0 else 0.27), np.cos(k * PI / 5) * (0.62 if k % 2 == 0 else 0.27)) for k in range(10)][::-1], 0.010, 0, 0, 0, 0, c, 0.002)], T(0, 0.088, 0) @ Rx(-90))[0]]
    return ms


def etabli_meca():
    """Deux metres de plan de travail : l'etau, la caisse a outils, la burette, et une lampe a bras."""
    ms = [B(2.0, 0.10, 0.74, 0, 0.80, 0, 0, WOOD_L, r=0.025), B(1.86, 0.10, 0.64, 0, 0.70, 0, 0, H("#D9584F"), r=0.02), B(1.80, 0.05, 0.58, 0, 0.22, 0, 0, WOOD, r=0.015)]
    ms += [B(0.09, 0.72, 0.09, sx * 0.88, 0, sz * 0.27, 0, H("#D9584F"), r=0.02) for sx in (-1, 1) for sz in (-1, 1)] + [B(0.40, 0.09, 0.02, x, 0.705, 0.325, 0, CREAM, r=0.01) for x in (-0.55, 0.0, 0.55)] + [Sp(0.022, 0.022, 0.022, x, 0.75, 0.345, 0, GOLD, 8, 6) for x in (-0.55, 0.0, 0.55)]
    ms += [B(0.20, 0.06, 0.24, -0.72, 0.90, 0.12, 0, FER, r=0.02), B(0.16, 0.13, 0.08, -0.72, 0.96, 0.04, 0, ACIER, r=0.02), B(0.16, 0.13, 0.08, -0.72, 0.96, 0.20, 0, ACIER, r=0.02), Tu([(-0.72, 1.00, 0.20), (-0.72, 1.00, 0.42)], 0.020, 0, ACIER, 8, n=2), Tu([(-0.82, 1.00, 0.40), (-0.62, 1.00, 0.40)], 0.012, 0, ACIER, 6, n=2)]      # l'etau
    ms += [B(0.50, 0.21, 0.26, 0.10, 0.90, -0.08, 0, H("#5B9BE0"), r=0.03), B(0.52, 0.05, 0.28, 0.10, 1.09, -0.08, 0, H("#3E78B8"), r=0.02), Tu([(-0.05, 1.13, -0.08), (-0.03, 1.21, -0.08), (0.23, 1.21, -0.08), (0.25, 1.13, -0.08)], 0.014, 0, FER, 6), St(0.05, 0.10, 0.995, 0.055, 0, GOLD, 0.012)]
    ms += [La([(0, 0), (0.085, 0), (0.09, 0.05), (0.03, 0.15), (0, 0.15)], 0.62, 0.90, 0.16, 0, GOLD, 16), Tu([(0.62, 1.03, 0.16), (0.70, 1.12, 0.18), (0.80, 1.10, 0.20)], [0.012, 0.006], 0, GOLD, 6), Tu([(0.55, 0.95, 0.16), (0.50, 1.00, 0.16), (0.56, 1.04, 0.16)], 0.009, 0, GOLD, 5)]
    ms += [Cy(0.10, 0.11, 0.03, 0.80, 0.90, -0.22, 0, FER, 14), Tu([(0.80, 0.92, -0.22), (0.92, 1.32, -0.24), (0.60, 1.62, -0.12)], 0.018, 0, FER, 7), La([(0.03, 0.10), (0.16, 0), (0.15, -0.01), (0.025, 0.07)], 0.55, 1.50, -0.09, 0, H("#D9584F"), 16), Sp(0.07, 0.06, 0.07, 0.55, 1.50, -0.09, 0, H("#FFE6A8"), 10, 7, glow=1.0)]
    for i, c in enumerate(("#FFD35C", "#6CC9AD", "#F58FA8", "#8CC4F4")): ms += bidon(-0.60 + i * 0.36, 0.27, 0.02, c)
    return ms


def servante():
    ms = [B(0.70, 0.82, 0.48, 0, 0.12, 0, 0, H("#D9584F"), r=0.03), B(0.74, 0.05, 0.52, 0, 0.93, 0, 0, FER, r=0.02)]
    for k, h in enumerate((0.13, 0.13, 0.18, 0.22)): y = 0.72 - (0, 0.16, 0.37, 0.62)[k] + 0.02; ms += [B(0.62, h, 0.02, 0, y, 0.245, 0, H("#F3837A"), r=0.01), Tu([(-0.18, y + h - 0.035, 0.262), (0.18, y + h - 0.035, 0.262)], 0.014, 0, CREAM, 6, n=2)]
    ms += [incline([La([(0, -0.02), (0.055, -0.02), (0.06, 0), (0.055, 0.02), (0, 0.02)], 0, 0, 0, 0, FER, 14)], T(sx * 0.28, 0.06, sz * 0.17) @ Rz(90))[0] for sx in (-1, 1) for sz in (-1, 1)]
    return ms + incline(cle(0, 0, 0, 1.1, 0), T(-0.10, 1.00, 0.05) @ Rx(-90) @ Rz(70)) + incline(cle(0, 0, 0, 0.8, 0), T(0.12, 1.00, -0.06) @ Rx(-90) @ Rz(40)) + bidon(0.24, 0.98, 0.10, "#FFD35C")


def neon_roue():
    """L'enseigne : une roue, une etoile dedans, et deux ailes. Rien que de la lumiere."""
    q = np.linspace(0, 2 * PI, 41); ms = [Tu([(np.sin(a) * r, np.cos(a) * r, 0) for a in q], e, 0, H(c), 7, caps=False, glow=1.0) for r, e, c in ((0.62, 0.030, "#FF8D78"), (0.50, 0.016, "#FFE08A"))]
    P = [(np.sin(k * PI / 5) * (0.36 if k % 2 == 0 else 0.16), np.cos(k * PI / 5) * (0.36 if k % 2 == 0 else 0.16), 0) for k in range(11)]; ms += [Tu([P[k], P[k + 1]], 0.020, 0, H("#FFE08A"), 6, n=2, glow=1.0) for k in range(10)]
    for s in (-1, 1): ms += [Tu([(s * 0.72, 0.22 - k * 0.20, 0), (s * (1.10 - k * 0.10), 0.40 - k * 0.19, 0), (s * (1.62 - k * 0.24), 0.42 - k * 0.24, 0)], 0.024, 0, H("#8CE0F0"), 6, glow=1.0) for k in range(3)]
    ms += [Cy(0.02, 0.02, 0.06, x, y, -0.05, 0, FER, 6) for x, y in ((0, 0.62), (0, -0.62), (-1.2, 0.3), (1.2, 0.3))]
    return ms


def ratelier():
    """Des pneus de rechange, debout dans leur ratelier."""
    ms = [Tu([(-0.75, y, z), (0.75, y, z)], 0.028, 0, H("#5B9BE0"), 8, n=2) for y, z in ((0.18, -0.16), (0.18, 0.16), (0.62, -0.20))] + [Tu([(s * 0.75, 0, -0.24), (s * 0.75, 0.66, -0.20)], 0.030, 0, H("#5B9BE0"), 8, n=2) for s in (-1, 1)] + [Tu([(s * 0.75, 0, 0.22), (s * 0.75, 0.20, 0.16), (s * 0.75, 0.20, -0.18)], 0.028, 0, H("#5B9BE0"), 8) for s in (-1, 1)]
    for k in range(5): ms += incline([pneu(0, 0, 0, 0.34, 0.085)], T(-0.54 + k * 0.27, 0.44, 0) @ Rz(90))
    return ms


PIECES = {"plateau": (plateau, None), "plateau_vide": (lambda: plateau(False), None),
          "etabli_meca": (etabli_meca, dict(taille=[2.0, 0.74], h=1.65)), "servante": (servante, dict(taille=[0.74, 0.52], h=1.0)), "neon_roue": (neon_roue, dict(taille=[3.2, 0.1], h=1.3, mur=True)), "ratelier": (ratelier, dict(taille=[1.6, 0.60], h=0.80))}


def pieces():
    out = {}; p = os.path.join(ROOT, "data/props.json"); d = json.load(open(p, encoding="utf-8"))
    for k, (f, fiche) in PIECES.items():
        m = merge(f(), "objet"); vertex_ao([m], 20, 0.7, 0.55, ground=None if k == "neon_roue" else 0.0); g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1; m.uv2[:, 0] = 0; out[k] = m
        if fiche: d["objets"][k] = dict(fiche, glb="remise", piece=k)
    print("remise.glb", save_static(os.path.join(ROOT, "assets/models/remise.glb"), out)); json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["bati", "pieces"]
    if "bati" in quoi: b.main(["remise"])
    if "pieces" in quoi: pieces()
