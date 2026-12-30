"""Homme et femme : les vetements d'homme, les barbes, et les deux coupes de toute la garde-robe.

Chaque habit existe en deux coupes, sur le meme squelette : droite et large d'epaules pour un homme, cintree a la taille pour une femme.
Un habit reserve a l'un (« pour » dans data/wardrobe.json) n'existe que dans sa coupe.

Sorties :
  assets/models/avatar_h.glb, avatar_f.glb   corps et habits deformables, une fois par coupe (squelette DreamRig, sans animation)
  assets/models/avatar_homme.glb             chapeaux et barbes (repere de la tete)
  data/couvertures.json                      ce que les nouveaux habits couvrent
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import *  # noqa: E402,F403
from avatar import _pp  # noqa: E402
from chapeaux import lathe, ring_at  # noqa: E402
import avatar as A  # noqa: E402  (apres : avatar.py appelle deja A l'angle des bras)

ICI = os.path.dirname(__file__)
OUT = A.OUT
DATA = os.path.join(ICI, "..", "..", "data")


# --------------------------------------------------------------------------- petits outils
def sleeve(p, s, r0, r1, r2, dist):
    return smax(arm(p, s, r0, r1, r2, 1.0), cut_arm(p, s, dist), 0.006)


def neck_hole(p, d, r=0.054, y=0.60):
    return smax(d, -sd_capsule(p, (0, y - 0.02, 0.004), (0, y + 0.10, 0.004), r), 0.010)


def front(fn, x, y):
    """Ou se trouve le devant du vetement (z), a cette hauteur."""
    z = np.linspace(0.17, 0.0, 341)
    d = fn(np.stack([np.full_like(z, x), np.full_like(z, y), z], 1).astype(F32))
    k = np.argmax(d <= 0)
    return float(z[k]) if (d <= 0).any() else 0.085


def bande(fn, pts, w, mask, up=0.0025, t=0.0022, radii=1.0):
    """Une bande de tissu cousue sur le devant : elle suit la surface. pts : (x, y) de haut en bas."""
    P = np.array([(x, y, front(fn, x, y) + up) for x, y in pts])
    m = sweep(P, radii, 4, "cloth", mask, section=[(-t, -w), (t, -w), (t, w), (-t, w)])
    return skin(m, RIG, {**SEG_TORSO, **A.HEM}, 4.5)


def poche(p, x, y, z, w, h):
    return sd_box(p, (x, y, z), (w, h, 0.006), 0.005)


# --------------------------------------------------------------------------- hauts
def hauts():
    G = {}

    # chemisette : manches courtes, col ouvert, poche, pans arrondis
    def chemise(p):
        d = smin(torso(p, 0.0105, 0.345, 0.520), flare(p, 0.45, 0.262, 0.101, 0.121), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0485, 0.0510, 0.0510, 0.094), 0.022)
        hem = F32(0.264) + F32(0.024) * np.clip(np.abs(p[:, 0]) / F32(0.115), 0, 1) ** 2
        d = smax(d, hem - p[:, 1], 0.007)
        d = smin(d, poche(p, 0.046, 0.468, 0.0835, 0.0205, 0.0215), 0.003)
        return neck_hole(p, d, 0.054)
    col = []
    for s in (1, -1):
        c = extrude([(0.006 * s, -0.004), (0.050 * s, -0.012), (0.066 * s, 0.022), (0.020 * s, 0.030)][::s], 0.011, "cloth", TRIM, 0.0025)
        c.transform(T(0, 0.560, 0.070) @ Rx(-30)); skin(c, RIG, SEG_TORSO, 4); col.append(c)
    G["chemise"] = [A.garment(chemise, 1700, segs=A.SEG_TOP), A.ring(0.585, 0.055, 0.053, 0.0085, TRIM, 0.003, tilt=-0.008),
                    bande(chemise, [(0.0, y) for y in np.linspace(0.545, 0.275, 8)], 0.0095, MAIN, 0.0022),
                    A.cuff(1, 0.092, 0.0490, 0.0055), A.cuff(-1, 0.092, 0.0490, 0.0055),
                    bande(chemise, [(0.028, 0.488), (0.046, 0.488), (0.064, 0.486)], 0.0035, TRIM, 0.004)] + col + \
                   [A.button(0, y, front(chemise, 0, y) + 0.005, 0.0062, LIGHT) for y in (0.520, 0.470, 0.420, 0.370, 0.320)]

    # blouson : court, resserre en bas et aux poignets, fermeture eclair
    def blouson(p):
        d = smin(torso(p, 0.0205, 0.352, 0.522), torso(p, 0.0245, 0.372, 0.455, 0.094, 0.090), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0545, 0.0520, 0.0490, 0.182), 0.028)
        d = smax(d, -(p[:, 1] - F32(0.304)), 0.018)
        return neck_hole(p, d, 0.057)
    zip_ = bande(blouson, [(0.0, y) for y in np.linspace(0.572, 0.318, 9)], 0.0052, LIGHT, 0.0018)
    welt = [bande(blouson, [(0.050 * s, 0.398), (0.058 * s, 0.375), (0.066 * s, 0.350)], 0.0042, TRIM, 0.0022, 0.0030) for s in (1, -1)]
    G["blouson"] = [A.garment(blouson, 2100, segs=A.SEG_TOP), A.ring(0.306, 0.1140, 0.0965, 0.0150, TRIM, segs=A.SEG_TOP), A.cuff(1, 0.182, 0.0395, 0.0125), A.cuff(-1, 0.182, 0.0395, 0.0125),
                    A.ring(0.588, 0.0600, 0.0575, 0.0135, TRIM, 0.002, tilt=-0.010), A.ring(0.602, 0.0605, 0.0580, 0.0105, TRIM, 0.001, tilt=-0.012), zip_] + welt

    # veste : ouverte en V sur une chemise et une cravate, revers, pochette
    def dessous(p):
        d = smin(torso(p, 0.006, 0.345, 0.520), flare(p, 0.44, 0.300, 0.096, 0.112), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0455, 0.0405, 0.0385, 0.197), 0.022)
        d = smax(d, -(p[:, 1] - F32(0.300)), 0.008)
        return neck_hole(p, d, 0.052)

    def veste_pleine(p):
        d = smin(torso(p, 0.0180, 0.345, 0.522), flare(p, 0.46, 0.252, 0.107, 0.131), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0520, 0.0475, 0.0455, 0.184), 0.026)
        d = smax(d, -(p[:, 1] - F32(0.252)), 0.010)
        return neck_hole(p, d, 0.055)

    def veste(p):
        d = veste_pleine(p)
        v = np.abs(p[:, 0]) - np.maximum(F32(0.0), (p[:, 1] - F32(0.415)) * F32(0.42))
        w = np.abs(p[:, 0]) - np.maximum(F32(0.0), (F32(0.340) - p[:, 1]) * F32(0.34))
        o = np.minimum(v, w)
        return smax(d, np.where(p[:, 2] > 0, -o * F32(0.9), F32(-1.0)).astype(F32), 0.005)
    revers = []
    for s in (1, -1):
        ys = np.linspace(0.424, 0.566, 8)
        pts = [(((y - 0.415) * 0.42 + 0.0135) * s, y) for y in ys]
        revers.append(bande(veste_pleine, pts, 0.0145, TRIM, 0.0035, 0.0028, [0.30, 0.72, 0.95, 1.10, 1.22, 1.30, 1.10, 0.80]))
    cr = [bande(dessous, [(0.0, y) for y in np.linspace(0.540, 0.425, 7)], 0.0145, DARK, 0.0050, 0.0040, [0.62, 0.66, 0.74, 0.84, 0.94, 1.04, 1.10]),
          skin(ellipsoid((0.0145, 0.0125, 0.0095), (0, 0.551, front(dessous, 0, 0.545) + 0.005), 10, 7, "cloth", DARK), RIG, SEG_TORSO, 4)]
    cols = []
    for s in (1, -1):
        c = extrude([(0.004 * s, 0.0), (0.040 * s, 0.006), (0.046 * s, 0.032), (0.012 * s, 0.028)][::s], 0.009, "cloth", LIGHT, 0.002)
        c.transform(T(0, 0.556, 0.066) @ Rx(-24)); skin(c, RIG, SEG_TORSO, 4); cols.append(c)
    poch = extrude([(-0.017, -0.006), (0.017, -0.004), (0.012, 0.010), (0.003, 0.004), (-0.006, 0.013)], 0.006, "cloth", LIGHT, 0.0015)
    poch.transform(T(0.052, 0.470, front(veste_pleine, 0.052, 0.470) + 0.002) @ Ry(24) @ Rx(-6)); skin(poch, RIG, SEG_TORSO, 4)
    rabats = [bande(veste_pleine, [(0.046 * s, 0.338), (0.064 * s, 0.336), (0.082 * s, 0.333)], 0.0060, TRIM, 0.0018) for s in (1, -1)]
    G["veste"] = [A.garment(dessous, 1000, mask=LIGHT, segs=A.SEG_TOP), A.garment(veste, 2000, segs={**A.SEG_TOP, "LeftUpperLeg": (HIP, KN, 0.026), "RightUpperLeg": (mx(HIP), mx(KN), 0.026)})] + \
                 revers + cr + cols + [poch] + rabats + [A.button(0.004, y, front(veste_pleine, 0, y) + 0.004, 0.0072, TRIM) for y in (0.398, 0.352)]
    return G


# --------------------------------------------------------------------------- bas
def bas():
    G = {}

    def legs(p, g0, g1, y_end):
        d = smax(torso(p, 0.0035, 0.340, 0.40, 0.092, 0.088), p[:, 1] - F32(0.415), 0.006)
        for s in (1, -1):
            f = (lambda q: q) if s > 0 else mx
            l = sd_capsule(p, f(HIP + np.array([0.0, 0.006, 0])), f(KN), 0.054 + g0, 0.0425 + g0)
            l = smin(l, sd_capsule(p, f(KN), f(AN), 0.0425 + g0, 0.036 + g1), 0.014)
            d = smin(d, smax(l, F32(y_end) - p[:, 1], 0.006), 0.012)
        return smax(d, -sd_box(p, (0, 0.13, 0), (0.0035, 0.135, 0.2), 0.0), 0.010)

    def poches(p, d, y, h, out):
        for s in (1, -1):
            d = smin(d, sd_box(p, (out * s, y, -0.002), (0.0085, h, 0.024), 0.006), 0.003)
            d = smin(d, sd_box(p, ((out + 0.0035) * s, y + h * 0.72, -0.002), (0.0085, h * 0.26, 0.0255), 0.004), 0.002)
        return d
    G["bermuda"] = [A.garment(lambda p: legs(p, 0.0140, 0.0170, 0.170), 1500, segs=A.SEG_BOT, legs=True)] + [A.leg_ring(s, 0.176, 0.0585, 0.0062) for s in (1, -1)] + \
                   [A.ring(0.402, 0.0965, 0.0820, 0.0068, TRIM)]
    G["cargo"] = [A.garment(lambda p: poches(p, legs(p, 0.0105, 0.0160, 0.060), 0.214, 0.029, 0.1115), 2100, segs=A.SEG_BOT, legs=True)] + [A.leg_ring(s, 0.069, 0.0490, 0.0078) for s in (1, -1)] + \
                 [A.ring(0.402, 0.0965, 0.0820, 0.0068, TRIM)]
    return G


# --------------------------------------------------------------------------- souliers
def souliers():
    F = np.array([0.064, 0.030, 0.022])

    def foot(p, g=0.0):
        d = sd_ellipsoid(p, F + np.array([0, 0.004, 0.006]), (0.042 + g, 0.036 + g, 0.066 + g))
        return smin(d, sd_ellipsoid(p, (0.064, 0.036, -0.022), (0.038 + g, 0.040 + g, 0.036 + g)), 0.03)

    def dessus(p):
        d = smin(foot(p, 0.0030), sd_ellipsoid(p, (0.064, 0.030, 0.062), (0.030, 0.026, 0.040)), 0.02)
        d = smax(d, p[:, 1] - F32(0.074), 0.006)
        d = smax(d, -sd_ellipsoid(p, (0.063, 0.092, -0.016), (0.034, 0.036, 0.042)), 0.006)
        return smax(d, F32(0.012) - p[:, 1], 0.006)

    def semelle(p):
        q = p * _pp((1, 0, 1)) + _pp((0, 0.030, 0))
        d = np.maximum(smin(foot(q, 0.0045), sd_ellipsoid(q, (0.064, 0.030, 0.062), (0.033, 0.03, 0.043)), 0.02), np.abs(p[:, 1] - F32(0.0075)) - F32(0.0075))
        talon = sd_box(p, (0.064, 0.008, -0.030), (0.034, 0.010, 0.024), 0.006)
        return smin(d, talon, 0.004)
    ms = []
    for s in (1, -1):
        bone = "LeftFoot" if s > 0 else "RightFoot"; legb = "LeftLowerLeg" if s > 0 else "RightLowerLeg"
        f = _pp((s, 1, 1))
        lo, hi = (-0.13 if s < 0 else 0.0, -0.012, -0.075), (0.0 if s < 0 else 0.13, 0.12, 0.13)
        u = sdf_mesh(lambda p: dessus(p * f), lo, hi, 0.0055, 520, "cloth", MAIN, ao=0.03)
        ms.append(skin(u, RIG, {bone: ((0.064 * s, 0.03, -0.03), (0.064 * s, 0.03, 0.08), 0.05), legb: ((0.062 * s, 0.11, 0), (0.060 * s, 0.185, 0), 0.040)}, 6))
        ms.append(skin_rigid(sdf_mesh(lambda p: semelle(p * f), lo, hi, 0.0055, 340, "cloth", LIGHT, ao=0.02), RIG, bone))
        for y, z in ((0.0685, 0.044), (0.0730, 0.031)):
            ms.append(skin_rigid(sweep([(0.064 * s - 0.014, y - 0.002, z), (0.064 * s, y + 0.003, z + 0.002), (0.064 * s + 0.014, y - 0.002, z)], 0.0038, 5, "cloth", TRIM, n=5), RIG, bone))
        a = np.linspace(-1.05, 1.05, 11)                      # la couture du bout
        ms.append(skin_rigid(sweep(np.stack([0.064 * s + np.sin(a) * 0.036, 0.058 - 0.026 * np.abs(a / 1.05) ** 2.2, 0.058 + np.cos(a) * 0.012], 1), 0.0030, 5, "cloth", TRIM), RIG, bone))
    for m in ms:
        m.uv = m.v[:, [0, 2]].copy()
    return ms


# --------------------------------------------------------------------------- autour du cou
def cou():
    G = {}
    surface = lambda p: smin(torso(p, 0.0120, 0.345, 0.520), flare(p, 0.45, 0.288, 0.102, 0.122), 0.03)
    tour = lambda: A.ring(0.587, 0.0575, 0.0555, 0.0062, MAIN, 0.003, tilt=-0.010)
    G["cravate"] = [tour(), bande(surface, [(0.0, y) for y in np.linspace(0.545, 0.352, 9)], 0.0165, MAIN, 0.0050, 0.0042, [0.50, 0.56, 0.66, 0.78, 0.90, 1.02, 1.14, 1.10, 0.35]),
                    skin(ellipsoid((0.0155, 0.0135, 0.0110), (0, 0.556, front(surface, 0, 0.552) + 0.007), 10, 7, "cloth", TRIM), RIG, SEG_TORSO, 4)]
    z = front(surface, 0, 0.556) + 0.007
    bow = []
    for s in (1, -1):
        w = sdf_mesh(lambda p: smax(sd_ellipsoid(p, (0.030 * s, 0, 0), (0.031, 0.0225, 0.0125)), -sd_ellipsoid(p, (0.044 * s, 0.0, 0.014), (0.016, 0.009, 0.009)), 0.005), (-0.07, -0.03, -0.02), (0.07, 0.03, 0.02), 0.003, 320, "cloth", MAIN)
        w.transform(T(0, 0.559, z) @ Ry(14 * s)); bow.append(skin(w, RIG, SEG_TORSO, 4))
    G["papillon"] = [tour()] + bow + [skin(ellipsoid((0.0100, 0.0120, 0.0105), (0, 0.559, z + 0.002), 9, 6, "cloth", TRIM), RIG, SEG_TORSO, 4)]
    for ms in G.values():
        for m in ms:
            m.uv = m.v[:, [0, 1]].astype(F32)            # en metres, comme les autres tissus : le motif garde sa taille
    return G


# --------------------------------------------------------------------------- chapeaux
def feutre():
    def cr(p):
        d = smax(sd_ellipsoid(p, (0, 0.985, -0.008), (0.206, 0.190, 0.200)), p[:, 1] - F32(1.140), 0.030)
        d = smax(d, -(p[:, 1] - F32(0.948)), 0.010)
        d = smax(d, -sd_ellipsoid(p, (0, 1.172, -0.012), (0.052, 0.058, 0.150)), 0.030)
        for s in (1, -1):
            d = smax(d, -sd_ellipsoid(p, (0.118 * s, 1.130, 0.150), (0.048, 0.060, 0.050)), 0.026)
        return d
    m = sdf_mesh(cr, (-0.24, 0.93, -0.24), (0.24, 1.17, 0.23), 0.0085, 1100, "cloth", MAIN)
    wave = lambda an, r: (0.030 * np.sin(an) ** 2 - 0.012 * np.cos(an)) * max(0.0, (r - 0.2) / 0.12)
    brim = lathe([(0.188, 0.958), (0.240, 0.952), (0.290, 0.946), (0.318, 0.950), (0.322, 0.944), (0.290, 0.937), (0.240, 0.940), (0.184, 0.946)], 44, wave)
    noeud = [ellipsoid((0.010, 0.017, 0.020), (0.207, 0.978, 0.020), 8, 6, "cloth", TRIM)]
    return [m, brim, ring_at(0.2045, 0.976, 0.0050, 0.021)] + noeud


def gavroche():
    def d(p):
        an = np.arctan2(p[:, 0], p[:, 2] + F32(0.012))
        return smax(sd_ellipsoid(p, (0, 0.992, -0.014), (0.264, 0.112, 0.258)) - F32(0.0022) * np.cos(an * 8).astype(F32), -(p[:, 1] - F32(0.950) - np.clip(-p[:, 2], 0, 1) * F32(-0.10)), 0.016)
    m = sdf_mesh(d, (-0.29, 0.90, -0.30), (0.29, 1.12, 0.27), 0.009, 1500, "cloth", MAIN)
    th = np.linspace(-1.0, 1.0, 15); rows = []
    for e, dy in ((0.0, 0.0), (0.050, -0.006), (0.094, -0.024), (0.099, -0.034), (0.050, -0.018), (0.0, -0.012)):
        rows.append(np.stack([np.sin(th) * (0.236 + e * 0.30), 0.960 + dy - 0.022 * th ** 2, np.cos(th) * 0.214 + 0.004 + e * np.cos(th * 0.9)], 1))
    br = Mesh(np.concatenate(rows), grid_faces(len(rows), 15), mat="cloth"); br.smooth_normals_by_position(); br.color(MAIN)
    if br.n[15 + 7][1] < 0:
        br.f = br.f[:, ::-1]; br.n = -br.n
    a = np.linspace(0, 2 * np.pi, 33)
    rim = sweep(np.stack([np.sin(a) * 0.232, 0.951 + np.cos(a) * 0.010, np.cos(a) * 0.216 - 0.001], 1), 0.0125, 7, "cloth", TRIM, caps=False)
    return [m, br, rim, ellipsoid((0.017, 0.010, 0.017), (0, 1.106, -0.014), 10, 6, "cloth", TRIM)]


# --------------------------------------------------------------------------- barbes
def _poil(fn, lo, hi, tris, h=0.0065):
    """La barbe se teint comme les cheveux : rouge = racine vers pointe, vert = nuance, bleu = meche."""
    m = sdf_mesh(fn, lo, hi, h, tris, "hair", (0.6, 0.5, 0.0), ao=0.03)
    y = m.v[:, 1]
    m.c[:, 0] = np.clip((y - y.min()) / max(1e-6, y.max() - y.min()), 0, 1) * 0.75 + 0.25
    m.c[:, 1] = 0.5 + 0.28 * np.sin(m.v[:, 0] * 95.0) * np.cos(m.v[:, 1] * 60.0)
    m.c[:, 2] = 0.65
    m.uv = np.stack([np.arctan2(m.v[:, 0], m.v[:, 2]) * 3.2 % 1.0, 1.0 - (y - y.min()) / max(1e-6, y.max() - y.min())], 1).astype(F32)
    return m


def barbes():
    BOUCHE = (0.0, 0.7205, 0.200)

    def moustache(p, k=1.0, fin=(0.060, 0.734, 0.196), r1=0.0045):
        d = None
        for s in (1, -1):
            t = sd_tube(p, [(0.003 * s, 0.7520, 0.2115), (0.026 * s, 0.7520, 0.2110), (0.045 * s, 0.7440, 0.2040), (fin[0] * s, fin[1], fin[2])], [0.0095 * k, 0.0130 * k, 0.0100 * k, r1], 10)
            d = t if d is None else smin(d, t, 0.006)
        return d

    def collier(p, epais, menton, haut=0.0):
        """Des favoris au menton, avec la place de la bouche."""
        an = np.degrees(np.arctan2(np.abs(p[:, 0]), p[:, 2]))
        top = np.interp(an, [0, 12, 26, 44, 66, 82, 96], [0.7480, 0.7440, 0.7220, 0.7180, 0.7500, 0.8060, 0.8500]).astype(F32) + F32(haut)
        bas_ = np.clip((F32(0.735) - p[:, 1]) / F32(0.09), 0, 1) * np.clip((p[:, 2] + F32(0.02)) / F32(0.16), 0, 1)
        d = head_sdf(p, 0.0) - (F32(epais) + F32(menton) * bas_)
        d = smax(d, p[:, 1] - top, 0.010)
        d = smax(d, (an - 91.0).astype(F32) * F32(0.0032), 0.008)
        d = smax(d, F32(0.638) - p[:, 1], 0.012) if menton < 0.03 else d
        return smax(d, -sd_ellipsoid(p, BOUCHE, (0.043, 0.0170, 0.070)), 0.006)
    lo, hi = (-0.26, 0.58, -0.06), (0.26, 0.88, 0.27)
    G = {}
    G["moustache"] = _poil(lambda p: moustache(p), (-0.09, 0.70, 0.15), (0.09, 0.79, 0.24), 420, 0.0035)

    def guidon(p):
        d = moustache(p, 1.0, (0.060, 0.738, 0.198), 0.0065)
        for s in (1, -1):
            d = smin(d, sd_tube(p, [(0.058 * s, 0.7380, 0.1985), (0.076 * s, 0.7420, 0.1920), (0.086 * s, 0.7560, 0.1860), (0.080 * s, 0.7680, 0.1870)], [0.0066, 0.0058, 0.0048, 0.0028], 10), 0.004)
        return d
    G["guidon"] = _poil(guidon, (-0.11, 0.70, 0.14), (0.11, 0.80, 0.24), 520, 0.0035)

    def bouc(p):
        d = moustache(p, 0.85)
        m = head_sdf(p, 0.0) - F32(0.016)
        m = smax(m, sd_ellipsoid(p, (0, 0.668, 0.170), (0.044, 0.040, 0.070)), 0.010)
        m = smin(m, sd_ellipsoid(p, (0, 0.660, 0.182), (0.027, 0.034, 0.024)), 0.014)
        d = np.minimum(d, m)
        for s in (1, -1):
            d = smin(d, sd_tube(p, [(0.052 * s, 0.7360, 0.1990), (0.054 * s, 0.7100, 0.1930), (0.036 * s, 0.6860, 0.1880)], [0.0052, 0.0052, 0.0080], 8), 0.008)
        return smax(d, -sd_ellipsoid(p, BOUCHE, (0.042, 0.0150, 0.070)), 0.004)
    G["bouc"] = _poil(bouc, (-0.10, 0.60, 0.08), (0.10, 0.79, 0.24), 700, 0.0040)
    G["courte"] = _poil(lambda p: smin(collier(p, 0.0085, 0.010), moustache(p, 0.80), 0.008), lo, hi, 1500)
    G["longue"] = _poil(lambda p: smin(smin(collier(p, 0.0130, 0.034), sd_ellipsoid(p, (0, 0.655, 0.165), (0.082, 0.062, 0.050)), 0.030), moustache(p, 1.12), 0.010), lo, hi, 1700)

    def ouverte(fn):
        return lambda p: smax(fn(p), -sd_ellipsoid(p, BOUCHE, (0.042, 0.0160, 0.090)), 0.005)
    G["longue"] = _poil(ouverte(lambda p: smin(smin(collier(p, 0.0130, 0.034), sd_ellipsoid(p, (0, 0.655, 0.160), (0.084, 0.060, 0.050)), 0.030), moustache(p, 1.12), 0.010)), lo, hi, 1700)
    return G


# --------------------------------------------------------------------------- les deux coupes
## hauteur -> largeur et profondeur du buste ; decalage des epaules ; grosseur des bras et des jambes
COUPE = {
    "h": {"y": [0.18, 0.26, 0.330, 0.400, 0.470, 0.530, 0.570, 0.605, 0.640], "x": [1.000, 0.985, 0.975, 1.020, 1.120, 1.155, 1.110, 1.02, 1.0], "z": [1.0, 1.0, 0.985, 1.000, 1.045, 1.055, 1.040, 1.01, 1.0],
          "epaule": 0.0120, "bras": 1.10, "jambe": 1.035},
    "f": {"y": [0.18, 0.26, 0.330, 0.400, 0.440, 0.490, 0.540, 0.575, 0.605, 0.640], "x": [1.045, 1.065, 1.055, 0.890, 0.825, 0.875, 0.895, 0.920, 0.98, 1.0], "z": [1.030, 1.040, 1.020, 0.925, 0.900, 0.955, 0.950, 0.960, 0.99, 1.0],
          "epaule": -0.0085, "bras": 0.885, "jambe": 0.950},
}


def _courbe(xs, ys):
    """Une courbe douce par ces points, et sa pente."""
    t = np.linspace(xs[0], xs[-1], 601); v = np.interp(t, xs, ys)
    k = np.hanning(41); k /= k.sum()
    v = np.convolve(np.pad(v, 20, mode="edge"), k, mode="valid")
    dv = np.gradient(v, t)
    return (lambda y: np.interp(y, t, v)), (lambda y: np.interp(y, t, dv, left=0, right=0))


def tailler(m, coupe):
    """Donne a ce morceau la coupe d'un homme ou d'une femme. Le squelette et les gestes ne changent pas."""
    C = COUPE[coupe]
    fx, gx = _courbe(C["y"], C["x"]); fz, gz = _courbe(C["y"], C["z"])
    names = np.array(RIG.names)
    v = m.v.astype(float); n = m.n.astype(float)
    par_os = lambda *mots: sum((m.w[:, k] * np.isin(m.j[:, k], [i for i, q in enumerate(names) if any(w in q for w in mots)])) for k in range(m.j.shape[1]))
    bras, jambe = par_os("Arm", "Hand"), par_os("Leg")
    pied = par_os("Foot"); tete = par_os("Head")
    x, y, z = v.T
    sx, sz, dx, dz = fx(y), fz(y), gx(y), gz(y)
    t = np.stack([x * sx, y, z * sz], 1)
    nt = np.stack([n[:, 0] / sx, n[:, 1] - n[:, 0] * x * dx / sx - n[:, 2] * z * dz / sz, n[:, 2] / sz], 1)
    s = np.where(x >= 0, 1.0, -1.0)
    # le bras : autour de son axe, et decale avec l'epaule
    o = SH[None] * np.stack([s, np.ones_like(s), np.ones_like(s)], 1); d = ARM[None] * np.stack([s, np.ones_like(s), np.ones_like(s)], 1)
    q = o + d * np.clip(((v - o) * d).sum(1), -0.02, 0.30)[:, None]
    main = np.clip((((v - o) * d).sum(1) - 0.175) / 0.04, 0, 1)                      # les mains gardent presque leur taille
    k = C["bras"] + (1.0 + (C["bras"] - 1.0) * 0.35 - C["bras"]) * main
    b = q + (v - q) * k[:, None]; b[:, 0] += C["epaule"] * s
    # la jambe : autour de son axe, tant que l'on en est pres (une jupe ne suit que ses hanches)
    h = np.stack([HIP[0] * s + (AN[0] - HIP[0]) * s * np.clip((HIP[1] - y) / (HIP[1] - AN[1]), 0, 1), y, np.zeros_like(y)], 1)
    r = v - h; pres = 1.0 - np.clip((np.linalg.norm(r, axis=1) - 0.066) / 0.03, 0, 1)
    l = h + r * C["jambe"]
    wj = jambe * pres
    fixe = np.clip(pied + tete, 0, 1)
    out = t * (1 - bras - wj)[:, None] + b * bras[:, None] + l * wj[:, None]
    out = out * (1 - fixe)[:, None] + v * fixe[:, None]
    no = nt * (1 - bras - wj)[:, None] + n * (bras + wj)[:, None]; no = no * (1 - fixe)[:, None] + n * fixe[:, None]
    c = m.copy(); c.v = out.astype(F32); c.n = (no / np.maximum(np.linalg.norm(no, axis=1), 1e-9)[:, None]).astype(F32)
    c.j, c.w = m.j, m.w
    if m.uv2 is not None:
        c.uv2 = m.uv2
    return c


def main():
    neuf = {**{"top_" + k: v for k, v in hauts().items()}, **{"bottom_" + k: v for k, v in bas().items()}, "shoes_souliers": souliers(), **{"acc_" + k: v for k, v in cou().items()}, **{"top_" + k: v for k, v in __import__("tenues").hauts().items()}}
    tout = {"body": A.body_skin(), **{"top_" + k: v for k, v in A.tops().items()}, **{"bottom_" + k: v for k, v in A.bottoms().items()},
            **{"shoes_" + k: v for k, v in A.shoes().items()}, **{"acc_" + k: v for k, v in A.worn_accessories().items()}, **neuf}
    for name, ms in tout.items():
        if name.startswith("bottom_"):
            for m in ms[1:]:
                m.uv = np.stack([m.uv[:, 0], m.v[:, 1]], 1).astype(F32)          # l'ourlet aussi connait sa hauteur : il rentre dans les bottes
    pour = {}
    for it in json.load(open(os.path.join(DATA, "wardrobe.json"), encoding="utf-8"))["items"]:
        pour.setdefault(it["mesh"], set()).update({it["pour"]} if "pour" in it else {"h", "f"})
    p = os.path.join(DATA, "couvertures.json"); cover = json.load(open(p))
    for c in "hf":
        g = GLB(); sk, _ = g.skeleton(RIG); n = 0
        for name, ms in tout.items():
            if name != "body" and c not in pour.get(name, {"h"} if name in neuf else {"h", "f"}):
                continue
            ms = A.join(ms); n += sum(m.tris() for m in ms)
            g.node(name, g.mesh(name, [tailler(m, c) for m in ms]), skin=sk)
            if name in neuf:
                cover[name] = A.coverage(ms)
        g.save(os.path.join(OUT, "avatar_%s.glb" % c))
        print("coupe", c, len(g.j["meshes"]), "pieces", n, "triangles")
    cover["bottom_bermuda"][1] = min(cover["bottom_bermuda"][1], 0.60)
    json.dump(cover, open(p, "w"), indent=1)
    print({k: cover[k] for k in neuf})
    off = -np.array([0, 0.625, 0]); g = GLB()
    for k, ms in {"hat_feutre": feutre(), "hat_gavroche": gavroche(), **{"barbe_" + k: v for k, v in barbes().items()}}.items():
        ms = A.join(ms)
        for m in ms:
            m.translate(*off)
        g.node(k, g.mesh(k, ms)); print(k, sum(m.tris() for m in ms))
    g.save(os.path.join(OUT, "avatar_homme.glb"))


if __name__ == "__main__":
    main()
