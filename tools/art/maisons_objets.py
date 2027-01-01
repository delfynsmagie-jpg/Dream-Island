"""Ce que l'on gagne dans les maisons de jeux de Belle-Etoile : on le paie en points gagnes sur place, jamais en argent. Et la cle d'or de la ville.

python3 tools/art/maisons_objets.py            tout refaire (modeles et fiches)
python3 tools/art/maisons_objets.py fiches     noms et textes seulement
Sorties : assets/models/meubles_maisons.glb, data/meubles.json
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import mfinish, measure, semer_, ROOT  # noqa: E402
import maisons as MA  # noqa: E402
from maisons import *  # noqa: E402,F403
from maisons import B, Bo, Cy, Sp, Tu, Ex, St, La, pose, T, S, Rx, Ry, Rz, H, PI, OR, NOIR_, CREME_, WHITE, GOLD, METAL, WOOD, WOOD_D, WOOD_L, NEIGE, ENCRE, VERT, quille, boule_bowling, toque, tasse, patin_glace, chaise_musique, note, cadenas, point_question, chapeau_melon, bonhomme, casque_chantier, drapeau_golf, mannequin, boule_facettes, sapin, piano_droit, plante, mixc  # noqa: E402
from meshlib import save_static  # noqa: E402

socle_or = lambda r=0.24, h=0.10: [La([(0, 0), (r, 0), (r, h * 0.3), (r * 0.82, h * 0.55), (r * 0.82, h), (0, h)], 0, 0, 0, 0, OR, 28)]


# --- le bowling
def lampe_quille(): return [La([(0, 0), (0.17, 0), (0.17, 0.03), (0.10, 0.05), (0, 0.05)], 0, 0, 0, 0, WOOD_D, 24)] + pose(quille(2.2), T(0, 0.045, 0)) + [La([(0.10, 0), (0.25, 0), (0.17, 0.24), (0.10, 0.25), (0.15, 0.20), (0.22, 0.02)], 0, 0.80, 0, 3, None, 28, glow=0.9), Cy(0.014, 0.014, 0.12, 0, 0.84, 0, 0, OR, 8)]
def boule_trophee(): return [B(0.44, 0.08, 0.44, 0, 0, 0, 0, WOOD_D, 0.02), B(0.34, 0.12, 0.34, 0, 0.08, 0, 0, WOOD, 0.02), B(0.20, 0.07, 0.012, 0, 0.105, 0.172, 0, OR, 0.004), La([(0.09, 0), (0.14, 0), (0.12, 0.06), (0.09, 0.07)], 0, 0.20, 0, 0, OR, 24)] + pose(boule_bowling(0.19, 1), T(0, 0.235, 0)) + [St(0.07, 0, 0.45, 0.19, 0, OR, 0.016)]
def mini_bowling():
    ms = [B(0.62, 0.30, 2.00, 0, 0, 0, 0, WOOD_D, 0.03), B(0.44, 0.03, 1.92, 0, 0.29, 0, 0, H("#F0C98E"), 0.004)] + [B(0.07, 0.05, 1.98, s * 0.285, 0.30, 0, 1, None, 0.015) for s in (-1, 1)] + [B(0.62, 0.56, 0.08, 0, 0.30, -0.97, 1, None, 0.03), St(0.12, 0, 0.72, -0.925, 0, OR, 0.02)]
    for r in range(4):
        for c in range(r + 1): ms += pose(quille(0.62), T((c - r * 0.5) * 0.105, 0.318, -0.52 - r * 0.09))
    return ms + pose(boule_bowling(0.075, 3), T(0.03, 0.318, 0.70)) + [B(0.05, 0.016, 0.16, 0, 0.32, 0.1, 0, H("#D9584F"), 0.003)]


# --- la boule a neige
def bonhomme_poche(): return pose(bonhomme(0.86), T(0, 0, 0)) + [La([(0, 0), (0.34, 0), (0.30, 0.05), (0, 0.07)], 0, 0, 0, 0, NEIGE, 24)]
def globe_neige():
    R = 0.34; ms = [La([(0, 0), (0.33, 0), (0.36, 0.05), (0.32, 0.11), (0.28, 0.13), (0.28, 0.19), (0.31, 0.22), (0.28, 0.24), (0, 0.24)], 0, 0, 0, 0, OR, 34), La([(0.283, 0.135), (0.292, 0.16), (0.283, 0.185)], 0, 0, 0, 1, None, 34), La([(0, 0), (0.30, 0.01), (0.24, 0.06), (0, 0.08)], 0, 0.235, 0, 0, NEIGE, 26)]
    ms += pose(bonhomme(0.38), T(-0.08, 0.30, 0.06)) + pose(sapin(0.24), T(0.12, 0.29, -0.04))
    for q in np.linspace(0, 2 * PI, 9)[:-1]: ms.append(Tu([(np.sin(q) * R * np.sin(t), 0.24 + R * 0.86 - R * np.cos(t) * 0.98, np.cos(q) * R * np.sin(t)) for t in np.linspace(0.55, PI - 0.05, 13)], 0.008, 0, H("#DDF1FF"), 5, glow=0.35))
    return ms + [Tu([(np.sin(q) * R, 0.24 + R * 0.86, np.cos(q) * R) for q in np.linspace(0, 2 * PI, 33)], 0.007, 0, H("#DDF1FF"), 5, glow=0.35), Sp(0.05, 0.03, 0.05, 0, 0.24 + R * 1.86, 0, 0, OR, 12, 8)] + [Sp(0.014, 0.014, 0.014, *p, 0, WHITE, 6, 5, glow=0.4) for p in ((-0.18, 0.62, 0.1), (0.15, 0.70, 0.1), (0.02, 0.78, -0.1), (0.2, 0.5, 0.12), (-0.05, 0.66, 0.2))]
def igloo_neige():
    ms = []; R = 0.98
    for i in range(5):
        t0, t1 = i * PI / 2 / 5, (i + 1) * PI / 2 / 5; n = max(5, int(round(14 * np.cos((t0 + t1) / 2))))
        for k in range(n):
            a = 2 * PI * (k + 0.5 * (i % 2)) / n; tm = (t0 + t1) / 2
            if i < 3 and np.cos(a) > 0.86 - 0.05 * i: continue
            ms.append(B(2 * PI * R * np.cos(tm) / n - 0.03, R * (t1 - t0) - 0.02, 0.16, 0, 0, 0, 0, mixc(NEIGE, H("#CFE6F8"), np.array([((k * 7 + i * 3) % 5) / 5]))[0], 0.05, 2, M=T(0, 0, 0)).transform(T(np.sin(a) * R * np.cos(tm), R * np.sin(tm) * 0.96, np.cos(a) * R * np.cos(tm)) @ Ry(np.degrees(a)) @ Rx(-np.degrees(tm)) @ T(0, -R * (t1 - t0) / 2, 0)))
    for k in range(7): a = PI * k / 6; ms.append(B(0.20, 0.17, 0.34, 0, 0, 0, 0, mixc(NEIGE, H("#CFE6F8"), np.array([k % 2 * 0.7]))[0], 0.05, 2).transform(T(-np.cos(a) * 0.43, np.sin(a) * 0.56 + 0.02, 1.04) @ Rz(90 - np.degrees(a))))
    return ms + [Sp(0.34, 0.03, 0.22, 0, 0.0, 1.25, 0, NEIGE, 14, 5), Cy(0.36, 0.36, 0.02, 0, 0.01, 0.1, 1, None, 26)] + pose([Cy(0.018, 0.014, 0.62, 0, 0, 0, 0, WOOD, 7), Ex([(0, 0), (0.30, -0.09), (0, -0.19)], 0.014, 0.012, 0.60, 0, 1, None, 0.002)], T(0.0, 0.93, 0))


# --- la piste de danse
def boule_facettes_(): return [Cy(0.22, 0.24, 0.05, 0, 0, 0, 0, NOIR_, 24), Cy(0.022, 0.022, 1.42, -0.17, 0.04, 0, 0, METAL, 10), Tu([(-0.17, 1.44, 0), (-0.10, 1.52, 0), (0.10, 1.52, 0), (0.10, 1.40, 0)], 0.018, 0, METAL, 7, n=12)] + pose(boule_facettes(0.24, 0.8), T(0.10, 1.15, 0))
def dalle_disco():
    ms = [B(1.50, 0.05, 1.50, 0, 0, 0, 0, NOIR_, 0.02)]; cs = [H("#FF7FB0"), H("#FFD35C"), H("#5FD3F0"), H("#B69CF5"), H("#7FF0B8")]
    return ms + [B(0.34, 0.03, 0.34, -0.54 + 0.36 * i, 0.045, -0.54 + 0.36 * j, 0, cs[(i * 2 + j * 3) % 5], 0.02, glow=1.0 if (i + j) % 2 == 0 else 0.45) for i in range(4) for j in range(4)]


# --- la cuisine
def planche_legumes():
    ms = [B(0.62, 0.05, 0.40, 0, 0, 0, 0, WOOD_L, 0.03, 2), La([(0.02, 0), (0.035, 0), (0.035, 0.02), (0.02, 0.02)], 0.25, 0.04, -0.13, 0, WOOD_D, 14)]
    ms += [Sp(0.075, 0.065, 0.075, -0.18, 0.105, 0.05, 0, H("#E8505B"), 16, 11), St(0.045, -0.18, 0.165, 0.05, 0, H("#4E9A50"), 0.012, M=Rx(-90))] + [La([(0, 0), (0.060, 0), (0.060, 0.012), (0, 0.012)], x, 0.052 + 0.006 * k, 0.07 - 0.02 * k, 0, H("#F0705E"), 16) for k, x in enumerate((-0.02, 0.04, 0.10))]
    ms += pose([La([(0, 0), (0.035, 0.02), (0.030, 0.12), (0.012, 0.20), (0, 0.21)], 0, 0, 0, 0, H("#F2963C"), 12)] + [Tu([(0, 0, 0), (s * 0.03, -0.07, 0.01 * s)], 0.007, 0, H("#5FAE57"), 5, n=3) for s in (-1, 0, 1)], T(0.16, 0.085, -0.10) @ Rz(78) @ T(0, -0.1, 0))
    return ms + pose([B(0.28, 0.005, 0.055, 0.02, 0, 0, 0, METAL, 0.002), B(0.13, 0.022, 0.032, -0.18, -0.008, 0, 1, None, 0.008)], T(0.0, 0.065, 0.155) @ Ry(8))
def marmite_cuivre():
    CU = H("#D9814E"); ms = [La([(0, 0), (0.24, 0), (0.34, 0.06), (0.37, 0.20), (0.35, 0.36), (0.33, 0.39), (0.36, 0.41), (0.35, 0.43), (0.30, 0.41), (0.31, 0.34), (0.32, 0.20), (0.26, 0.08), (0, 0.06)], 0, 0.13, 0, 0, CU, 34), La([(0, 0), (0.30, 0), (0.30, 0.01), (0, 0.02)], 0, 0.42, 0, 1, None, 28)]
    ms += [Tu([(np.cos(a) * 0.10, 0.44, np.sin(a) * 0.10) for a in np.linspace(0, 2 * PI, 3)], 0.01, 0, WHITE, 4) if False else Sp(0.05, 0.02, 0.05, x, 0.44, z, 0, c, 10, 6) for x, z, c in ((-0.10, 0.06, H("#F2963C")), (0.09, 0.10, H("#7CC46C")), (0.02, -0.11, H("#FFF0C8")), (0.15, -0.05, H("#F2963C")))]
    return ms + [Tu([(s * 0.36, 0.44, -0.06), (s * 0.46, 0.45, 0), (s * 0.36, 0.44, 0.06)], 0.022, 0, CU * 0.9, 8, n=9) for s in (-1, 1)] + [Tu([(np.cos(a) * 0.20, 0.17, np.sin(a) * 0.20), (np.cos(a) * 0.27, 0, np.sin(a) * 0.27)], 0.026, 0, NOIR_, 7, n=2) for a in np.radians((90, 210, 330))] + [Tu([(0.06, 0.40, 0.02), (0.20, 0.86, 0.06)], 0.018, 0, WOOD, 7, n=2)]
def fourneau_chef():
    ms = [B(1.20, 0.86, 0.66, 0, 0.06, 0, 1, None, 0.04, 2), B(1.28, 0.06, 0.72, 0, 0.90, 0, 0, H("#3E3A5A"), 0.02)] + [B(0.48, 0.42, 0.04, s * 0.29, 0.18, 0.33, 0, CREME_, 0.03) for s in (-1, 1)] + [B(0.32, 0.20, 0.03, s * 0.29, 0.30, 0.345, 0, H("#FFC46B"), 0.02, glow=0.7) for s in (-1, 1)] + [Tu([(s * 0.29 - 0.15, 0.66, 0.37), (s * 0.29 + 0.15, 0.66, 0.37)], 0.016, 0, OR, 7, n=2) for s in (-1, 1)]
    ms += [Cy(0.035, 0.03, 0.03, 0, 0, 0, 0, OR, 12, M=T(-0.42 + 0.21 * k, 0.80, 0.33) @ Rx(90)) for k in range(5)] + [La([(0.06, 0), (0.15, 0), (0.15, 0.02), (0.06, 0.02)], x, 0.96, z, 0, NOIR_, 20) for x in (-0.33, 0.33) for z in (-0.14, 0.15)] + [B(1.20, 0.52, 0.05, 0, 0.94, -0.33, 1, None, 0.03), B(1.24, 0.05, 0.20, 0, 1.44, -0.26, 0, CREME_, 0.02)]
    return ms + pose(marmite_cuivre(), T(-0.33, 0.88, 0.0) @ S(0.62)) + pose(toque(0.52), T(0.36, 1.49, -0.26)) + [B(0.10, 0.06, 0.10, sx * 0.52, 0, sz * 0.25, 0, OR, 0.015) for sx in (-1, 1) for sz in (-1, 1)]


# --- la patinoire
def palet_geant(): return [La([(0, 0), (0.38, 0), (0.42, 0.04), (0.42, 0.26), (0.38, 0.32), (0, 0.34)], 0, 0, 0, 1, None, 38), La([(0.421, 0.10), (0.436, 0.15), (0.421, 0.20)], 0, 0, 0, 3, None, 38), La([(0.28, 0.335), (0.31, 0.345), (0.28, 0.350)], 0, 0, 0, 2, None, 32), St(0.20, 0, 0.345, 0, 2, None, 0.014, M=Rx(-90))]
def sapin_givre(): return [La([(0, 0), (0.22, 0), (0.26, 0.20), (0.24, 0.24), (0, 0.22)], 0, 0, 0, 1, None, 24)] + pose(sapin(0.92), T(0, 0.16, 0)) + [Sp(0.042, 0.042, 0.042, np.cos(a) * r, y, np.sin(a) * r, 0, c, 10, 7, glow=0.6) for a, r, y, c in ((0.4, 0.46, 0.50, H("#9EEAFF")), (2.3, 0.44, 0.52, H("#FF9EC8")), (4.3, 0.45, 0.50, H("#FFE08A")), (1.3, 0.36, 0.92, H("#FFE08A")), (3.4, 0.35, 0.94, H("#9EEAFF")), (5.4, 0.36, 0.92, H("#FF9EC8")), (0.2, 0.22, 1.32, H("#FF9EC8")), (2.9, 0.22, 1.32, H("#FFE08A")))]
def coupe_glace():
    G = H("#CFEAFA"); ms = [B(0.42, 0.10, 0.42, 0, 0, 0, 0, H("#4F6FA8"), 0.02), B(0.32, 0.08, 0.32, 0, 0.10, 0, 0, H("#6F8FC8"), 0.02), La([(0, 0), (0.12, 0), (0.11, 0.03), (0.035, 0.07), (0.035, 0.18), (0.12, 0.26), (0.22, 0.44), (0.235, 0.62), (0.215, 0.62), (0.19, 0.46), (0.09, 0.30), (0, 0.28)], 0, 0.18, 0, 0, G, 30, glow=0.25)]
    return ms + [Tu([(s * 0.21, 0.74, 0), (s * 0.34, 0.72, 0), (s * 0.33, 0.56, 0), (s * 0.17, 0.48, 0)], 0.020, 0, G, 8, n=14, glow=0.25) for s in (-1, 1)] + pose(patin_glace(0.42), T(-0.02, 0.80, 0)) + [B(0.20, 0.06, 0.012, 0, 0.11, 0.165, 0, OR, 0.004), St(0.06, 0, 0.60, 0.21, 0, OR, 0.016)]


# --- les chaises musicales
def chaise_doree(): return chaise_musique(1.05)
def pianola(): return pose(piano_droit(), S(0.94))
def trone_musique():
    ms = [B(0.86, 0.12, 0.74, 0, 0, 0.02, 0, WOOD_D, 0.03), B(0.78, 0.28, 0.66, 0, 0.12, 0, 0, OR, 0.05, 2), B(0.66, 0.12, 0.58, 0, 0.38, 0.03, 1, None, 0.05, 3), B(0.74, 1.02, 0.12, 0, 0.36, -0.29, 0, OR, 0.05, 2), B(0.58, 0.82, 0.06, 0, 0.48, -0.23, 1, None, 0.05, 3)]
    for s in (-1, 1): ms += [B(0.10, 0.10, 0.60, s * 0.38, 0.62, 0.0, 0, OR, 0.04, 2), B(0.09, 0.26, 0.09, s * 0.38, 0.38, 0.22, 0, OR, 0.03), Sp(0.07, 0.07, 0.07, s * 0.38, 0.69, 0.30, 0, OR, 12, 9), Sp(0.055, 0.075, 0.055, s * 0.33, 1.43, -0.29, 1, None, 12, 9)]
    return ms + pose(note(0.95, 0, OR, 0.2), T(-0.04, 1.36, -0.29)) + pose(note(0.42, 0, OR), T(-0.02, 0.82, -0.19))


# --- le golf
def drapeau_golf_(): return [La([(0, 0), (0.62, 0), (0.56, 0.03), (0.30, 0.045), (0, 0.05)], 0, 0, 0, 0, VERT, 34, rz=0.82), La([(0, 0), (0.085, 0), (0.085, 0.004), (0, 0.004)], 0.10, 0.048, 0, 0, ENCRE, 20)] + pose(drapeau_golf(1.25), T(0.10, 0.045, 0)) + [Sp(0.052, 0.052, 0.052, -0.26, 0.088, 0.16, 0, WHITE, 14, 10)]
def nain_golfeur():
    P = H("#F6C9A2"); ms = [Sp(0.19, 0.20, 0.16, 0, 0.27, 0, 1, None, 20, 13), Sp(0.145, 0.14, 0.135, 0, 0.55, 0.01, 0, P, 20, 13), Cy(0.155, 0.008, 0.34, 0, 0.61, -0.01, 3, None, 22), Sp(0.045, 0.04, 0.045, 0, 0.545, 0.145, 0, P, 11, 8), Sp(0.15, 0.17, 0.10, 0, 0.44, 0.075, 0, WHITE, 18, 11), La([(0.172, 0.25), (0.198, 0.265), (0.172, 0.285)], 0, 0, 0, 0, WOOD_D, 24, rz=0.86)]
    ms += [Sp(0.015, 0.02, 0.012, s * 0.052, 0.585, 0.128, 0, ENCRE, 8, 6) for s in (-1, 1)] + [Sp(0.075, 0.055, 0.105, s * 0.085, 0.05, 0.03, 0, WOOD_D, 14, 9) for s in (-1, 1)] + [Cy(0.065, 0.06, 0.16, s * 0.08, 0.06, 0, 0, H("#4F6FA8"), 12) for s in (-1, 1)] + [Tu([(s * 0.17, 0.36, 0.02), (s * 0.22, 0.28, 0.10), (0.06, 0.26, 0.19)], 0.042, 1, None, 9, n=8) for s in (-1, 1)]
    return ms + [Tu([(0.05, 0.34, 0.20), (0.20, 0.04, 0.30)], 0.013, 0, METAL, 7, n=2), B(0.10, 0.045, 0.04, 0.235, 0.0, 0.30, 0, METAL, 0.01), Sp(0.036, 0.036, 0.036, 0.36, 0.036, 0.31, 0, WHITE, 11, 8)]
def moulin_golf():
    ms = [La([(0, 0), (0.58, 0), (0.54, 0.05), (0, 0.06)], 0, 0, 0, 0, VERT, 34), La([(0, 0), (0.40, 0), (0.38, 0.10), (0.27, 1.05), (0, 1.05)], 0, 0.05, 0, 2, None, 26), Cy(0.35, 0.02, 0.42, 0, 1.08, 0, 1, None, 26), Ex(arch_poly(0.26, 0.34), 0.06, 0, 0.055, 0.355, 0, ENCRE, 0.0), Sp(0.06, 0.06, 0.06, 0, 0.98, 0.34, 0, OR, 11, 8)] + [Ex(arch_poly(0.13, 0.18), 0.04, 0, 0.60, 0.30, 0, H("#BFE8F4"), 0.0, glow=0.6)]
    for k in range(4): ms += pose([B(0.05, 0.66, 0.03, 0, 0.03, 0, 0, WOOD, 0.006), B(0.21, 0.50, 0.018, 0.085, 0.18, 0.006, 3 if k % 2 else 0, None if k % 2 else WHITE, 0.006)], T(0, 0.98, 0.37) @ Rz(20 + 90 * k))
    return ms + [Sp(0.05, 0.05, 0.05, -0.34, 0.10, 0.34, 0, WHITE, 14, 10)]


# --- le podium
def projecteur_mode(): return [Tu([(np.cos(a) * 0.02, 1.0, np.sin(a) * 0.02), (np.cos(a) * 0.32, 0.0, np.sin(a) * 0.32)], 0.018, 0, METAL, 7, n=2) for a in np.radians((90, 210, 330))] + [Cy(0.020, 0.020, 0.42, 0, 0.98, 0, 0, METAL, 8)] + pose([La([(0, 0), (0.12, 0), (0.13, 0.05), (0.15, 0.30), (0.12, 0.31), (0, 0.24)], 0, 0, 0, 1, None, 24), La([(0, 0.20), (0.135, 0.285), (0, 0.290)], 0, 0, 0, 0, H("#FFF0B8"), 20, glow=1.0)] + [Ex([(-0.10, 0), (0.10, 0), (0.13, 0.13), (-0.13, 0.13)], 0.008, 0, 0, 0, 0, NOIR_, 0.001, M=T(0, 0.30, 0) @ Ry(90 * k) @ T(0, 0, 0.13) @ Rx(22)) for k in range(4)], T(0, 1.42, -0.06) @ Rx(66))
def mannequin_salon(): return pose(mannequin(1.28), T(0, 0, 0)) + [La([(0, 0), (0.24, 0), (0.24, 0.006), (0.16, 0.012), (0.14, 0.07), (0.15, 0.09), (0, 0.10)], 0, 1.42, 0, 3, None, 26, M=Rz(-8)), Sp(0.05, 0.03, 0.03, 0.14, 1.46, 0.07, 0, WHITE, 10, 7)]
def podium_maison():
    ms = [B(1.90, 0.18, 1.00, 0, 0, 0, 0, NOIR_, 0.03), B(1.92, 0.05, 1.02, 0, 0.17, 0, 1, None, 0.02), B(1.66, 0.012, 0.60, 0, 0.215, 0.05, 3, None, 0.004)] + [Sp(0.035, 0.035, 0.035, -0.90 + 0.15 * k, 0.12, 0.51, 0, H("#FFE9A8"), 9, 7, glow=1.0) for k in range(13)]
    return ms + [Cy(0.030, 0.030, 1.62, s * 0.88, 0.20, -0.42, 0, OR, 9) for s in (-1, 1)] + [B(1.86, 0.34, 0.06, 0, 1.68, -0.42, 1, None, 0.03), St(0.13, 0, 1.85, -0.38, 0, OR, 0.02, glow=0.6)] + [St(0.07, s * 0.5, 1.85, -0.38, 0, OR, 0.016, glow=0.6) for s in (-1, 1)] + [Tu([(-0.88 + 0.20 * k, 1.68, -0.43), (-0.88 + 0.20 * k + 0.02, 0.9, -0.42), (-0.88 + 0.20 * k, 0.22, -0.43)], 0.085, 3, None, 7, n=6) for k in range(9)]


# --- le salon des chapeaux
def porte_chapeaux(): return [La([(0, 0), (0.24, 0), (0.24, 0.03), (0.06, 0.06), (0.03, 0.10), (0.03, 1.62), (0, 1.62)], 0, 0, 0, 0, WOOD_D, 22), Sp(0.055, 0.055, 0.055, 0, 1.66, 0, 0, OR, 12, 9)] + [m for k, (a, z) in enumerate(((20, 1), (140, 3), (260, 2))) for m in pose([Tu([(0.02, 1.34, 0), (0.16, 1.40, 0), (0.24, 1.50, 0)], 0.018, 0, WOOD_D, 7, n=9)] + pose([m for m in chapeau_melon(0.66, z)], T(0.25, 1.47, 0) @ Rz(-10)), Ry(a) @ T(0, -0.12 * k, 0))]
def loupe_geante(): return [B(0.46, 0.06, 0.34, 0, 0, 0, 0, WOOD_D, 0.02), B(0.10, 0.28, 0.10, 0, 0.05, 0, 0, WOOD, 0.02)] + pose([Tu([(np.cos(a) * 0.36, np.sin(a) * 0.36, 0) for a in np.linspace(0, 2 * PI, 37)], 0.045, 0, OR, 10), La([(0, 0), (0.335, 0), (0.335, 0.012), (0, 0.030)], 0, 0, 0, 0, H("#CFEFFF"), 32, M=Rx(90), glow=0.30), Tu([(0, -0.40, 0), (0, -0.80, 0)], [0.050, 0.065], 1, None, 10, n=3)], T(0, 1.06, 0) @ Rz(-14))
def bureau_inspectrice():
    ms = [B(1.36, 0.06, 0.70, 0, 0.72, 0, 0, WOOD_D, 0.02), B(1.16, 0.012, 0.50, 0, 0.78, 0, 1, None, 0.004)] + [B(0.40, 0.68, 0.62, s * 0.44, 0.04, 0, 0, WOOD, 0.02) for s in (-1, 1)] + [B(0.34, 0.18, 0.02, s * 0.44, 0.09 + 0.21 * k, 0.315, 0, WOOD_L, 0.01) for s in (-1, 1) for k in range(3)] + [Sp(0.018, 0.018, 0.018, s * 0.44, 0.18 + 0.21 * k, 0.335, 0, OR, 8, 6) for s in (-1, 1) for k in range(3)]
    ms += pose(chapeau_melon(0.62, 3), T(0.38, 0.79, 0.02)) + [B(0.34, 0.006, 0.24, -0.14, 0.794, 0.08, 0, CREME_, 0.002), B(0.30, 0.006, 0.22, -0.08, 0.800, 0.03, 0, H("#FFE9B8"), 0.002, M=None)] + [B(0.20, 0.004, 0.012, -0.14, 0.806, 0.0 + 0.04 * k, 0, ENCRE, 0.001) for k in range(3)]
    return ms + [La([(0, 0), (0.09, 0), (0.09, 0.02), (0.015, 0.04), (0.015, 0.28), (0, 0.28)], -0.48, 0.78, -0.12, 0, OR, 16), La([(0.05, 0), (0.15, 0), (0.09, 0.12), (0.05, 0.12)], -0.48, 1.02, -0.12, 0, H("#4FA36B"), 22, glow=0.8)]


# --- la chambre close
def sablier_geant():
    ms = [Cy(0.26, 0.26, 0.06, 0, y, 0, 0, WOOD_D, 28, b=0.015) for y in (0.0, 0.98)] + [Cy(0.020, 0.020, 0.94, np.cos(a) * 0.21, 0.05, np.sin(a) * 0.21, 0, OR, 9) for a in np.radians((30, 150, 270))]
    return ms + [La([(0, 0.06), (0.15, 0.06), (0.165, 0.20), (0.10, 0.42), (0.018, 0.52), (0.10, 0.62), (0.165, 0.84), (0.15, 0.98), (0, 0.98)], 0, 0, 0, 0, H("#DDF3FC"), 26, glow=0.12), La([(0, 0.065), (0.148, 0.065), (0.12, 0.16), (0, 0.26)], 0, 0.0, 0, 1, None, 24, M=S(1.10, 1.0, 1.10)), La([(0.019, 0.54), (0.11, 0.66), (0.12, 0.72), (0, 0.70)], 0, 0, 0, 1, None, 24, M=S(1.06, 1.0, 1.06))]
def bibliotheque_mystere():
    r = np.random.default_rng(9); ms = [B(1.30, 1.96, 0.06, 0, 0, -0.17, 0, WOOD_D, 0.01)] + [B(0.07, 2.0, 0.40, s * 0.645, 0, 0, 0, WOOD, 0.015) for s in (-1, 1)] + [B(1.24, 0.05, 0.38, 0, y, 0, 0, WOOD, 0.01) for y in (0.02, 0.50, 0.98, 1.46, 1.94)]; cs = [H(c) for c in ("#C9485B", "#4F6FA8", "#4FA38B", "#E9A23C", "#8F7EE6", "#F6E3C8", "#B5654A")]
    for y in (0.07, 0.55, 1.03, 1.51):
        x = -0.58
        while x < 0.50: w = r.uniform(0.045, 0.085); hh = r.uniform(0.28, 0.38); ms.append(B(w, hh, 0.24, x + w / 2, y, 0.03, 0, cs[int(r.integers(7))], 0.006)); x += w + 0.004; x += 0.16 if r.random() < 0.08 else 0
    return ms + pose([B(0.07, 0.34, 0.24, 0, 0, 0, 0, OR, 0.008)], T(0.12, 1.03, 0.10) @ Rx(18)) + pose(cadenas(0.42), T(0.36, 1.58, 0.14)) + [Sp(0.07, 0.07, 0.07, -0.44, 2.07, 0.02, 1, None, 16, 11), Cy(0.05, 0.05, 0.03, -0.44, 1.98, 0.02, 0, OR, 14)]
def coffre_enigme():
    ms = [B(0.82, 0.36, 0.54, 0, 0, 0, 1, None, 0.03), La([(0, 0), (0.27, 0), (0.27, 0.82), (0, 0.82)], 0, 0, 0, 1, None, 28, M=T(-0.41, 0.36, 0) @ Rz(-90))] + [B(0.07, 0.38, 0.58, x, 0, 0, 0, OR, 0.012) for x in (-0.33, 0.33)] + [Tu([(x, 0.36 + np.sin(a) * 0.282, -np.cos(a) * 0.282) for a in np.linspace(0, PI, 15)], 0.034, 0, OR, 6) for x in (-0.33, 0.33)] + [B(0.86, 0.06, 0.58, 0, 0.33, 0, 0, OR, 0.015)]
    return ms + [Cy(0.045, 0.045, 0.03, 0, 0, 0, 0, c, 14, M=T(-0.15 + 0.10 * k, 0.20, 0.275) @ Rx(90), glow=0.5) for k, c in enumerate((H("#F0705E"), H("#FFD35C"), H("#5FD3F0"), H("#B69CF5")))] + pose(point_question(0.30, OR, 0.3), T(0, 0.40, 0.28) @ Rx(-16))


# --- le cafe des jeux
def tasse_geante(): return [La([(0, 0), (0.40, 0), (0.54, 0.05), (0.52, 0.07), (0.38, 0.045), (0, 0.045)], 0, 0, 0, 2, None, 36), La([(0.525, 0.050), (0.545, 0.060), (0.525, 0.072)], 0, 0, 0, 0, OR, 36)] + pose(tasse(1.75), T(0, 0.04, 0)) + [Tu([(0.40, 0.085, 0.24), (0.10, 0.075, 0.42)], 0.014, 0, METAL, 7, n=2), Sp(0.055, 0.016, 0.036, 0.44, 0.085, 0.21, 0, METAL, 12, 7)] + [St(0.10, 0, 0.32, 0.395, 0, OR, 0.02, M=Rx(-14))]
def table_damier():
    ms = [La([(0, 0), (0.25, 0), (0.25, 0.03), (0.06, 0.06), (0.045, 0.60), (0.12, 0.66), (0, 0.66)], 0, 0, 0, 0, WOOD_D, 24), B(0.86, 0.05, 0.86, 0, 0.66, 0, 0, WOOD, 0.02), B(0.70, 0.01, 0.70, 0, 0.71, 0, 0, CREME_, 0.003)] + [B(0.082, 0.006, 0.082, -0.301 + 0.086 * i, 0.717, -0.301 + 0.086 * j, 1, None, 0.001) for i in range(8) for j in range(8) if (i + j) % 2]
    for i, j, z in ((1, 0, 0), (3, 0, 0), (5, 0, 0), (2, 1, 0), (6, 1, 0), (3, 2, 0), (0, 7, 3), (4, 7, 3), (6, 7, 3), (1, 6, 3), (5, 6, 3), (2, 5, 3)): ms.append(Cy(0.032, 0.032, 0.016, -0.301 + 0.086 * i, 0.722, -0.301 + 0.086 * j, z, None if z else WHITE, 16))
    return ms
def comptoir_cafe():
    ms = [B(1.60, 0.94, 0.56, 0, 0, 0, 1, None, 0.04, 2), B(1.72, 0.07, 0.68, 0, 0.94, 0, 0, WOOD, 0.025)] + [B(0.34, 0.58, 0.03, -0.57 + 0.38 * k, 0.18, 0.285, 0, CREME_, 0.02) for k in range(4)] + [B(1.62, 0.08, 0.58, 0, 0, 0, 0, WOOD_D, 0.015)]
    ms += [B(0.42, 0.34, 0.34, -0.44, 1.01, -0.05, 0, METAL, 0.05, 2), B(0.44, 0.07, 0.36, -0.44, 1.33, -0.05, 3, None, 0.02), Cy(0.025, 0.02, 0.08, -0.44, 1.14, 0.14, 0, NOIR_, 9), Cy(0.03, 0.03, 0.03, -0.44, 1.38, -0.05, 0, OR, 10)] + pose(tasse(0.28), T(-0.44, 1.01, 0.18)) + pose(tasse(0.28, 3), T(-0.14, 1.01, 0.10))
    return ms + [La([(0, 0), (0.17, 0), (0.17, 0.014), (0, 0.02)], 0.42, 1.01, 0.02, 0, WHITE, 24), La([(0, 0), (0.13, 0), (0.13, 0.07), (0, 0.08)], 0.42, 1.03, 0.02, 0, H("#8A5A3C"), 22), La([(0, 0), (0.132, 0), (0.12, 0.02), (0, 0.025)], 0.42, 1.10, 0.02, 0, H("#FFF0E0"), 22), Sp(0.022, 0.022, 0.022, 0.42, 1.14, 0.02, 0, H("#E8505B"), 9, 7)] + [La([(0.155, 0.0), (0.16, 0.06), (0.10, 0.16), (0.02, 0.19), (0, 0.19)], 0.42, 1.03, 0.02, 0, H("#DDF3FC"), 24, glow=0.15) if False else Sp(0.018, 0.018, 0.018, 0.42, 1.165, 0.02, 0, H("#4E9A50"), 7, 5)]


# --- le chantier
def brouette_fleurie():
    ms = [Ex([(-0.34, 0.20), (0.30, 0.20), (0.44, 0.50), (-0.44, 0.50)], 0.44, 0, 0, 0, 1, None, 0.02), B(0.80, 0.02, 0.38, 0.0, 0.47, 0, 0, H("#7A5138"), 0.01)] + [Tu([(0.58, 0.16, s * 0.20), (0.0, 0.26, s * 0.22), (-0.86, 0.50, s * 0.24)], 0.022, 0, WOOD, 7, n=12) for s in (-1, 1)] + [Tu([(-0.30, 0.34, s * 0.20), (-0.34, 0.0, s * 0.22)], 0.020, 0, METAL, 6, n=2) for s in (-1, 1)]
    ms += [La([(0.10, -0.04), (0.16, -0.04), (0.17, 0), (0.16, 0.04), (0.10, 0.04)], 0, 0, 0, 0, NOIR_, 26, M=T(0.56, 0.17, 0) @ Rx(90)), Cy(0.10, 0.10, 0.05, 0, 0, 0, 3, None, 18, M=T(0.56, 0.17, -0.025) @ Rx(90))]; r = np.random.default_rng(4)
    for k in range(15): x, z = r.uniform(-0.34, 0.34), r.uniform(-0.15, 0.15); c = [H("#FF9EC8"), H("#FFD35C"), WHITE, H("#B69CF5"), H("#F0705E")][k % 5]; y = 0.50 + r.uniform(0.06, 0.16); ms += [Sp(0.07, 0.05, 0.07, x, y - 0.05, z, 0, mixc(H("#4E9A50"), H("#8CCB62"), np.array([r.uniform()]))[0], 8, 5), Sp(0.045, 0.032, 0.045, x, y, z, 0, c, 9, 6), Sp(0.016, 0.014, 0.016, x, y + 0.03, z, 0, H("#FFE08A"), 6, 4)]
    return ms
def panneau_chantier():
    ms = [B(0.06, 0.90, 0.05, s * 0.26, 0, 0, 0, WOOD, 0.012) for s in (-1, 1)] + pose([Ex([(-0.48, 0), (0.48, 0), (0, 0.84)], 0.05, 0, 0, 0, 3, None, 0.02), Ex([(-0.37, 0.06), (0.37, 0.06), (0, 0.72)], 0.03, 0, 0, 0.03, 1, None, 0.006)], T(0, 0.72, 0.03)) + pose(casque_chantier(0.74, 3), T(0, 0.88, 0.085) @ Rx(90) @ T(0, -0.02, -0.12) if False else T(0, 0.86, 0.06) @ S(1, 1, 0.35))
    return ms + [B(0.74, 0.16, 0.03, 0, 0.44, 0.04, 0, CREME_, 0.01), B(0.56, 0.02, 0.006, 0, 0.53, 0.058, 0, ENCRE, 0.002), B(0.40, 0.02, 0.006, 0, 0.49, 0.058, 0, ENCRE, 0.002)]
def grue_jouet():
    ms = [B(0.62, 0.10, 0.62, 0, 0, 0, 0, NOIR_, 0.02)] + [B(0.035, 1.50, 0.035, sx * 0.10, 0.10, sz * 0.10, 1, None, 0.006) for sx in (-1, 1) for sz in (-1, 1)]
    for k in range(6): y = 0.16 + 0.24 * k; ms += [Tu([(-0.10, y, s * 0.10), (0.10, y + 0.22, s * 0.10)], 0.011, 1, None, 4, n=2) for s in (-1, 1)] + [Tu([(s * 0.10, y, -0.10), (s * 0.10, y + 0.22, 0.10)], 0.011, 1, None, 4, n=2) for s in (-1, 1)]
    ms += [B(0.26, 0.24, 0.26, 0, 1.52, 0, 3, None, 0.03), B(0.18, 0.12, 0.01, 0, 1.60, 0.132, 0, H("#9ED8EE"), 0.004, glow=0.7)] + [B(1.50, 0.03, 0.03, -0.45, 1.80 + dy, dz, 1, None, 0.005) for dy, dz in ((0, -0.06), (0, 0.06), (0.11, 0))] + [Tu([(-1.18 + 0.15 * k, 1.815, 0.06), (-1.105 + 0.15 * k, 1.92, 0), (-1.03 + 0.15 * k, 1.815, -0.06)], 0.009, 1, None, 4, n=5) for k in range(10)]
    return ms + [B(0.18, 0.16, 0.16, 0.30, 1.66, 0, 0, METAL, 0.02), Tu([(-0.95, 1.80, 0), (-0.95, 1.06, 0)], 0.008, 0, ENCRE, 4, n=2), B(0.16, 0.14, 0.16, -0.95, 0.90, 0, 0, WOOD_L, 0.02)] + [B(0.18, 0.03, 0.18, -0.95, 0.955, 0, 0, WOOD_D, 0.006)]


def moulure(w, h, e=0.075, p=0.05, c=1):
    """Un cadre mouluré, avec son passe-partout ; la fenêtre du milieu attend la photo."""
    ms = [B(w, e, p, 0, s * (h - e) / 2 - e / 2, p / 2, c, None, 0.014) for s in (-1, 1)] + [B(e, h, p, s * (w - e) / 2, -h / 2, p / 2, c, None, 0.014) for s in (-1, 1)]
    ms += [B(w - 2 * e + 0.02, 0.014, p * 1.25, 0, s * (h / 2 - e) - 0.007, p * 0.62, 0, OR, 0.004) for s in (-1, 1)] + [B(0.014, h - 2 * e + 0.02, p * 1.25, s * (w / 2 - e), -h / 2 + e - 0.01, p * 0.62, 0, OR, 0.004) for s in (-1, 1)]
    return ms + [B(w - 2 * e, h - 2 * e, 0.016, 0, -h / 2 + e, 0.016, 2, None, 0.0)] + [St(0.042, sx * (w - e) / 2, sy * (h - e) / 2, p + 0.002, 0, OR, 0.010) for sx in (-1, 1) for sy in (-1, 1)]


def cadre_photo(): return moulure(1.10, 0.70)
def cadre_pied():
    """Un chevalet de bois, et la photo en grand."""
    ms = [Tu([(s * 0.30, 0.0, 0.16), (s * 0.05, 1.50, -0.06)], [0.026, 0.020], 0, WOOD, 8, n=2) for s in (-1, 1)] + [Tu([(0, 0.0, -0.42), (0, 1.46, -0.07)], [0.026, 0.020], 0, WOOD_D, 8, n=2), B(0.74, 0.045, 0.10, 0, 0.56, 0.105, 0, WOOD, 0.012), B(0.44, 0.04, 0.035, 0, 0.30, 0.125, 0, WOOD_D, 0.01), Sp(0.045, 0.045, 0.045, 0, 1.53, -0.065, 0, OR, 12, 9)]
    return ms + pose(moulure(1.14, 0.74), T(0, 0.975, 0.055) @ Rx(-8))


def paillasson_dore():
    """Le paillasson du concierge : une etoile, une bordure d'or."""
    return [B(1.10, 0.030, 0.66, 0, 0, 0, 1, None, 0.010), B(1.00, 0.010, 0.56, 0, 0.028, 0, 0, OR, 0.003), B(0.95, 0.010, 0.51, 0, 0.032, 0, 1, None, 0.003), St(0.15, 0, 0, 0, 0, OR, 0.008, M=T(0, 0.043, 0) @ Rx(-90))] + [St(0.055, 0, 0, 0, 0, OR, 0.006, M=T(s * 0.32, 0.043, 0) @ Rx(-90)) for s in (-1, 1)]


def palmier_palace():
    """Un palmier d'hotel, dans son grand pot dore."""
    ms = [La([(0, 0), (0.17, 0), (0.19, 0.03), (0.27, 0.40), (0.30, 0.43), (0.30, 0.47), (0.25, 0.47), (0.24, 0.42), (0, 0.42)], 0, 0, 0, 0, OR, 30), La([(0.215, 0.12), (0.232, 0.15), (0.226, 0.20)], 0, 0, 0, 1, None, 30), Sp(0.23, 0.05, 0.23, 0, 0.42, 0, 0, H("#6B4A34"), 18, 7)]
    for k, (dx, dz, h, t) in enumerate(((0.0, 0.0, 1.55, 0), (-0.10, 0.06, 1.15, 40), (0.11, 0.03, 1.28, 80))):
        ms += [Tu([(dx * 0.5, 0.42, dz * 0.5), (dx, 0.42 + (h - 0.42) * 0.6, dz), (dx * 1.4, h, dz * 1.4)], [0.030, 0.020], 0, H("#8FB36A"), 7, n=8)]
        for j in range(7):
            a = np.radians(t + 360 * j / 7); c, s = np.cos(a), np.sin(a); L = 0.52 - 0.05 * k; x0, z0 = dx * 1.4, dz * 1.4
            P = [(x0 + c * L * u, h + 0.20 * np.sin(u * 2.3) - 0.24 * u * u, z0 + s * L * u) for u in np.linspace(0, 1, 7)]
            ms += [Tu(P, [0.016, 0.062, 0.075, 0.060, 0.035, 0.004], 0, H("#4FA85A") * (0.92 + 0.08 * (j % 2)), 6, n=12)]
    return ms


def lustre_pied():
    """Le lustre du hall, sur pied : six bougies qui ne fondent jamais."""
    ms = [La([(0, 0), (0.24, 0), (0.24, 0.025), (0.10, 0.05), (0.035, 0.10), (0.028, 0.16), (0, 0.16)], 0, 0, 0, 0, OR, 28), Cy(0.022, 0.022, 1.30, 0, 0.14, 0, 0, OR, 12)] + [Sp(0.045, 0.045, 0.045, 0, y, 0, 0, OR, 12, 9) for y in (0.55, 1.00)] + [La([(0, 0), (0.06, 0.02), (0.10, 0.09), (0.05, 0.14), (0, 0.15)], 0, 1.40, 0, 1, None, 18), Sp(0.04, 0.05, 0.04, 0, 1.60, 0, 0, OR, 12, 9)]
    for k in range(6):
        a = 2 * PI * k / 6; c, s = np.cos(a), np.sin(a)
        ms += [Tu([(c * 0.05, 1.46, s * 0.05), (c * 0.20, 1.36, s * 0.20), (c * 0.33, 1.44, s * 0.33), (c * 0.33, 1.52, s * 0.33)], 0.013, 0, OR, 7, n=12), La([(0, 0), (0.05, 0), (0.055, 0.02), (0.02, 0.02)], c * 0.33, 1.52, s * 0.33, 0, OR, 14), Cy(0.022, 0.022, 0.11, c * 0.33, 1.54, s * 0.33, 0, CREME_, 9), Sp(0.020, 0.042, 0.020, c * 0.33, 1.69, s * 0.33, 0, H("#FFE08A"), 9, 7, glow=1.0), Sp(0.018, 0.034, 0.018, c * 0.33, 1.335, s * 0.33, 2, None, 8, 6, glow=0.5)]
    return ms


def cle_ville():
    """La cle d'or de Belle-Etoile, sur son coussin. Elle est plus grande que la serrure."""
    ms = [La([(0, 0), (0.34, 0), (0.34, 0.05), (0.24, 0.10), (0.20, 0.44), (0.28, 0.52), (0.32, 0.56), (0, 0.56)], 0, 0, 0, 0, H("#4B3B8C"), 32), La([(0.325, 0.535), (0.345, 0.555), (0.325, 0.575)], 0, 0, 0, 0, OR, 32), Sp(0.33, 0.085, 0.33, 0, 0.60, 0, 1, None, 30, 11)] + [Sp(0.045, 0.045, 0.045, np.cos(a) * 0.30, 0.59, np.sin(a) * 0.30, 0, OR, 10, 7) for a in np.radians((45, 135, 225, 315))]
    k = [Tu([(np.cos(a) * 0.19, 0.70 + np.sin(a) * 0.19, 0) for a in np.linspace(0, 2 * PI, 33)], 0.045, 0, OR, 10), B(0.085, 0.86, 0.075, 0, -0.34, 0, 0, OR, 0.02), B(0.24, 0.085, 0.075, 0.13, -0.32, 0, 0, OR, 0.02), B(0.18, 0.085, 0.075, 0.10, -0.14, 0, 0, OR, 0.02), St(0.13, 0, 0.70, 0, 0, H("#FFF1B8"), 0.05, glow=0.8), B(0.15, 0.05, 0.11, 0, 0.46, 0, 0, OR, 0.015)]
    return ms + pose(k, T(0, 1.02, 0) @ Rz(-12)) + [Tu([(0, 0.62, 0), (0.02, 0.74, 0)], 0.03, 0, OR, 7, n=2)]


V = [["#F0705E", "#FFF6E2", "#5B6FE0"], ["#F2B84B", "#FFF6E2", "#8F7EE6"], ["#4FA38B", "#FFF6E2", "#FF9DBB"], ["#4B3B8C", "#F0EAFF", "#FFD45E"]]
G = [["#4FA8E0", "#FFFFFF", "#F0705E"], ["#8F7EE6", "#FFFFFF", "#7FE0C8"], ["#F28CB4", "#FFFFFF", "#4F6FC8"]]
C_ = [["#B5714A", "#FFF8EC", "#F2C46A"], ["#4B3B8C", "#FFF8EC", "#F2C46A"], ["#F7F1E6", "#FFFDF8", "#F2C46A"], ["#E9709F", "#FFF6F8", "#F2C46A"], ["#4FA38B", "#FFFCF2", "#F2C46A"]]
#  id: (forme, nom, genre, categorie, lieu, couleurs, description, champs en plus)
MEUBLES = {
    "lampe_quille": (lampe_quille, "Lampe quille", "f", "lumiere", "partout", V, "Elle éclaire debout. Ne lance rien dessus, elle est susceptible.", dict(rond=True, rayon=0.25, lum=[0, 0.95, 0, 1.0, 3.6, "#ffe0a8"])),
    "boule_trophee": (boule_trophee, "Boule de champion", "f", "deco", "partout", V, "Trois trous, et aucun doigt ne veut plus y entrer depuis la photo.", dict()),
    "mini_bowling": (mini_bowling, "Bowling de salon", "m", "deco", "partout", V, "Une piste à la taille du tapis. Les voisins du dessous comptent les abats.", dict()),
    "bonhomme_poche": (bonhomme_poche, "Bonhomme de poche", "m", "deco", "partout", V, "Il ne fond pas. Il a signé un papier.", dict(rond=True, rayon=0.34)),
    "globe_neige": (globe_neige, "Boule à neige", "f", "deco", "partout", V, "Secoue-la : le petit bonhomme râle, puis il rit.", dict(rond=True, rayon=0.37)),
    "igloo_neige": (igloo_neige, "Petit igloo de neige", "m", "deco", "partout", V, "Une chambre d'amis pour les amis qui ont trop chaud.", dict(rond=True, rayon=1.05)),
    "boule_disco": (boule_facettes_, "Boule du samedi soir", "f", "lumiere", "partout", V, "Deux cents petits miroirs, et pas un seul pour se coiffer.", dict(rond=True, rayon=0.34, lum=[0.10, 1.15, 0, 1.0, 4.2, "#f0d0ff"])),
    "dalle_disco": (dalle_disco, "Dalle disco", "f", "tapis", "partout", V, "Elle s'allume toute seule. Tes pieds aussi.", dict(plat=True)),
    "planche_legumes": (planche_legumes, "Planche du chef", "f", "deco", "partout", V, "Les légumes sont faux. Le couteau aussi. L'envie de manger est vraie.", dict(petit=True)),
    "marmite_cuivre": (marmite_cuivre, "Marmite en cuivre", "f", "deco", "partout", V, "Elle a servi à deux équipes en même temps. Elle n'en parle jamais.", dict(rond=True, rayon=0.44)),
    "fourneau_chef": (fourneau_chef, "Fourneau du chef", "m", "deco", "partout", V, "Il crie un peu quand il chauffe. Il tient ça de Marmite.", dict()),
    "palet_geant": (palet_geant, "Palet-pouf", "m", "assise", "partout", G, "On s'assoit, et l'on a toujours l'impression de glisser.", dict(rond=True, rayon=0.44, assise=[[0, 0, 0, 0.34]])),
    "sapin_givre": (sapin_givre, "Sapin givré", "m", "lumiere", "partout", G, "Il garde sa neige toute l'année. Il dit que c'est un choix.", dict(rond=True, rayon=0.62, lum=[0, 1.0, 0, 0.8, 3.4, "#d8f0ff"])),
    "coupe_glace": (coupe_glace, "Coupe de glace", "f", "deco", "partout", G, "À ne pas confondre avec l'autre coupe de glace. Celle-ci ne se mange pas.", dict()),
    "chaise_doree": (chaise_doree, "Chaise dorée", "f", "assise", "partout", V, "Celle qui manque toujours. Maintenant, elle est à toi.", dict(rond=True, rayon=0.25, assise=[[0, 0, 0, 0.56]])),
    "pianola": (pianola, "Piano du Maestro", "m", "deco", "partout", V, "Il s'arrête parfois au milieu d'un morceau. Cours t'asseoir, on ne sait jamais.", dict()),
    "trone_musique": (trone_musique, "Trône des chaises musicales", "m", "assise", "partout", V, "Une seule place, et personne pour te la prendre.", dict(assise=[[0, 0.04, 0, 0.50]])),
    "drapeau_golf": (drapeau_golf_, "Trou de golf", "m", "deco", "partout", V, "Un trou, un drapeau, et la balle qui fait exprès de s'arrêter au bord.", dict(rond=True, rayon=0.60)),
    "nain_golfeur": (nain_golfeur, "Nain golfeur", "m", "deco", "partout", V, "Il vise depuis des années. Ne le déconcentre pas.", dict()),
    "moulin_golf": (moulin_golf, "Petit moulin de golf", "m", "deco", "partout", V, "Il arrête neuf balles sur dix. La dixième raconte tout aux autres.", dict(rond=True, rayon=0.60)),
    "projecteur_mode": (projecteur_mode, "Projecteur de mode", "m", "lumiere", "partout", V, "Il suit la personne la mieux habillée. Parfois, il hésite.", dict(rond=True, rayon=0.34, lum=[0, 1.5, 0.25, 1.1, 4.2, "#fff0c0"])),
    "mannequin_salon": (mannequin_salon, "Mannequin de salon", "m", "deco", "partout", V, "Il ne bouge jamais et tout lui va. C'est agaçant.", dict(rond=True, rayon=0.38)),
    "podium_maison": (podium_maison, "Podium à la maison", "m", "deco", "partout", V, "Pour traverser le salon comme il se doit.", dict(rideau=False) if False else dict()),
    "porte_chapeaux": (porte_chapeaux, "Porte-chapeaux", "m", "deco", "partout", V, "Trois chapeaux. Recompte-les de temps en temps.", dict(rond=True, rayon=0.40)),
    "loupe_geante": (loupe_geante, "Loupe géante", "f", "deco", "partout", V, "Avec elle, une fourmi a l'air d'avoir des choses à cacher.", dict()),
    "bureau_inspectrice": (bureau_inspectrice, "Bureau de l'inspectrice", "m", "table", "partout", V, "Six tiroirs. Le septième est secret, alors on dit six.", dict()),
    "sablier_geant": (sablier_geant, "Sablier géant", "m", "deco", "partout", V, "Il mesure exactement le temps qu'il faut pour se demander combien de temps il mesure.", dict(rond=True, rayon=0.28)),
    "bibliotheque_mystere": (bibliotheque_mystere, "Bibliothèque du mystère", "f", "deco", "partout", V, "Tire le livre doré. Il ne se passe rien. Du moins, c'est ce qu'elle veut te faire croire.", dict()),
    "coffre_enigme": (coffre_enigme, "Coffre aux énigmes", "m", "deco", "partout", V, "Quatre boutons, mille combinaisons, et à l'intérieur une petite feuille : « Bravo ».", dict()),
    "tasse_geante": (tasse_geante, "Tasse géante", "f", "deco", "partout", V, "Pour les très grosses faims de chocolat. Ou les bains de pieds.", dict(rond=True, rayon=0.58)),
    "table_damier": (table_damier, "Table à damier", "f", "table", "partout", V, "Une partie est commencée. C'est à toi de jouer.", dict()),
    "comptoir_cafe": (comptoir_cafe, "Comptoir du café", "m", "table", "partout", V, "Il y a toujours quelqu'un qui s'y accoude pour raconter quelque chose.", dict()),
    "brouette_fleurie": (brouette_fleurie, "Brouette fleurie", "f", "deco", "partout", V, "Elle a porté des pierres toute sa vie. Elle a bien mérité des fleurs.", dict()),
    "panneau_chantier": (panneau_chantier, "Panneau de chantier", "m", "deco", "partout", [["#FFC23D", "#FFF6E2", "#F08A3C"], ["#FFC23D", "#FFF6E2", "#4F6FA8"]], "« Attention, travaux. » Personne n'a dit lesquels.", dict()),
    "grue_jouet": (grue_jouet, "Petite grue", "f", "deco", "partout", [["#FFC23D", "#FFF6E2", "#F08A3C"], ["#F0705E", "#FFF6E2", "#4F6FA8"], ["#4FA38B", "#FFF6E2", "#FFC23D"]], "Elle soulève une seule caisse, mais avec beaucoup de sérieux.", dict()),
    "paillasson_dore": (paillasson_dore, "Paillasson doré", "m", "tapis", "partout", [["#8E2F4A", "#FFF6E2", "#FFD45E"], ["#3F4C8C", "#FFF6E2", "#FFD45E"], ["#2F7F6E", "#FFF6E2", "#FFD45E"], ["#4A3A5E", "#FFF6E2", "#FFD45E"]], "Offert par Monsieur Paillasson. Il refuse de dire si c'est un portrait.", dict(plat=True)),
    "palmier_palace": (palmier_palace, "Palmier de palace", "m", "nature", "partout", [["#8E2F4A", "#FFF6E2", "#FFD45E"], ["#3F4C8C", "#FFF6E2", "#FFD45E"], ["#FFF6E2", "#FFF6E2", "#FFD45E"]], "Il a grandi dans un hall d'hôtel. Il s'attend à ce qu'on porte ses valises.", dict(rond=True, rayon=0.32)),
    "lustre_pied": (lustre_pied, "Lustre sur pied", "m", "lumiere", "partout", [["#8E2F4A", "#FFF6E2", "#FF9DBB"], ["#3F4C8C", "#FFF6E2", "#9EEAFF"], ["#2F7F6E", "#FFF6E2", "#FFE08A"]], "Un lustre qui a eu le vertige. Il éclaire bien mieux depuis qu'il est descendu.", dict(rond=True, rayon=0.30, lum=[0, 1.60, 0, 1.25, 4.6, "#ffe0a8"])),
    "cadre_photo": (cadre_photo, "Cadre à photo", "m", "mur", "mur", C_, "Il garde la photo que tu choisis. Touche-le pour en changer.", dict(action="photo", photo=dict(o=[0, 0, 0.026], t=[0.90, 0.506]))),
    "cadre_pied": (cadre_pied, "Photo sur chevalet", "f", "deco", "partout", C_, "Ta plus belle photo, en grand. Touche-la pour en changer.", dict(action="photo", photo=dict(o=[0, 0.979, 0.0805], t=[0.94, 0.529], inc=-8))),
    "cle_ville": (cle_ville, "Clé d'or de Belle-Étoile", "f", "deco", "partout", [["#8F7EE6", "#FFF6E2", "#FFD45E"]], "Quatorze tampons, une clé. Elle n'ouvre aucune porte : elles sont déjà toutes ouvertes pour toi.", dict(rond=True, rayon=0.36)),
}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); meubles = json.load(open(os.path.join(D, "meubles.json"))); F, pose_ = meubles["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        assert F.get(k, {}).get("glb", "maisons") == "maisons", k + " : ce nom est deja pris par un autre objet"
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="maisons")
        if modeles: semer_(k); m = mfinish([q for q in fn() if q is not None and len(q.f)]); pose_[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=15, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F[k] = d
    if modeles: st = save_static(os.path.join(ROOT, "assets/models/meubles_maisons.glb"), pose_); print("meubles_maisons", sum(st.values()), st)
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(MEUBLES), "objets a gagner")


if __name__ == "__main__":
    main(sys.argv[1:])
