"""Les vehicules de La Tortue pressee : trottinette, velo, rollers et skateboard, a la taille de l'avatar.

UV2.x = zone de couleur choisie par le joueur : 1 cadre, 2 clair, 3 accent. UV2.y = lumiere la nuit.
Sorties : assets/models/vehicules.glb et data/vehicules.json (cotes utiles au jeu et aux postures).

Usage : python tools/art/vehicules.py
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, col, GOLD, METAL, PI  # noqa: E402

H = hexc
NOIR, GRIP, PNEU, INOX = H("#3A3550"), H("#4A4560"), H("#47425C"), H("#D5D3E0")
PLATEAU = 0.085                                                                 # hauteur du plateau de la trottinette
GUIDON = {"trottinette": (0.118, 0.528, 0.168), "velo": (0.142, 0.590, 0.150)}      # poignee : ecart, hauteur, avant
PEDALIER = (0.074, 0.165, -0.015, 0.060)                                            # ecart, hauteur, avant, manivelle
SELLE = (0.0, 0.400, -0.120)


def inc(ms, M):
    [m.transform(M) for m in ms]; return ms


def roue(r, e, zone=3, rayons=0, pneu=PNEU, flanc=None):
    """Roue d'axe X, centree sur l'origine."""
    a = np.linspace(0, 2 * PI, 25); ring = lambda q, w, z, c: Tu([(0, np.cos(t) * q, np.sin(t) * q) for t in a], w, z, c, 7, caps=False)
    ms = [ring(r - e, e, 0, pneu)]
    if rayons:
        ms += [ring(r - e * 2.2, e * 0.55, zone, None)]
        for k in range(rayons): t = k * PI / rayons * 2; s = 1 if k % 2 else -1; ms.append(Tu([(0.012 * s, 0, 0), (0, np.cos(t) * (r - e * 2), np.sin(t) * (r - e * 2))], 0.0034, 0, INOX, 4))
        ms += [Cy(0.016, 0.016, 0.050, zone=0, c=INOX, seg=9, M=Rz(90) @ T(0, -0.025, 0))]
    else:
        ms += [Cy(r - e * 1.2, r - e * 1.2, e * 1.5, zone=zone, seg=16, M=Rz(90) @ T(0, -e * 0.75, 0), b=0.004), Cy(r * 0.26, r * 0.26, e * 2.1, zone=0, c=INOX, seg=9, M=Rz(90) @ T(0, -e * 1.05, 0), b=0.003)]
        ms += [Sp(e * 0.18, r * 0.10, r * 0.10, e * 0.78 * s, np.cos(k * PI / 2.5) * r * 0.52, np.sin(k * PI / 2.5) * r * 0.52, 0, H("#FFFFFF"), 6, 4) for k in range(5) for s in (1, -1)]
    return ms


def sonnette(x, y, z):
    return [Sp(0.017, 0.013, 0.017, x, y, z, 0, GOLD, 10, 6), Sp(0.005, 0.005, 0.005, x, y + 0.013, z, 0, H("#FFF3C8"), 6, 4)]


def poignees(x, y, z, dx=0.034, back=0.0):
    """Deux poignees de caoutchouc et leurs rubans."""
    ms = []
    for s in (1, -1):
        ms += [Tu([((x - dx) * s, y, z), ((x + dx) * s, y, z - back)], 0.0155, 3, None, 8), Sp(0.017, 0.017, 0.017, (x + dx) * s, y, z - back, 3, None, 8, 6)]
        for k, c in enumerate(("#FFFFFF", "#FFD35C", "#F58FA8")): a = (k - 1) * 0.5; ms.append(Tu([((x + dx + 0.012) * s, y - 0.004, z - back), ((x + dx + 0.026) * s, y - 0.032, z - back + 0.012 * a), ((x + dx + 0.020) * s, y - 0.070, z - back + 0.030 * a)], [0.0040, 0.0040, 0.0018], 0, H(c), 5, n=6))
    return ms


def trottinette():
    """Trottinette a grosses roues : plateau de bois peint, phare rond, rubans au guidon."""
    y0 = PLATEAU; gx, gy, gz = GUIDON["trottinette"]; out = [(-0.054, -0.205), (0.054, -0.205), (0.062, -0.15), (0.062, 0.10), (0.045, 0.165), (-0.045, 0.165), (-0.062, 0.10), (-0.062, -0.15)]
    pl = Ex(out, 0.026, 0, 0, 0, 1, bevel=0.009); pl.transform(T(0, y0 - 0.015, -0.045) @ Rx(90)); gr = Ex([(x * 0.80, z * 0.86) for x, z in out], 0.006, 0, 0, 0, 0, GRIP, bevel=0.002); gr.transform(T(0, y0 - 0.0005, -0.045) @ Rx(90)); ms = [pl, gr]
    st = St(0.034, 0, 0, 0, 0, H("#FFE8A0"), 0.004); st.transform(T(0, y0 + 0.0028, -0.075) @ Rx(-90)); ms.append(st)
    ms += [Tu([(0, y0 - 0.018, 0.095), (0, y0 + 0.004, 0.160), (0, y0 + 0.082, 0.232)], [0.022, 0.020, 0.018], 1, None, 9, n=8), Tu([(0, y0 + 0.040, 0.240), (0, gy, gz)], 0.0135, 0, INOX, 9), Tu([(0, y0 + 0.050, 0.238), (0, y0 + 0.185, 0.215)], 0.021, 1, None, 9), Sp(0.0225, 0.0225, 0.0225, 0, y0 + 0.187, 0.2145, 3, None, 9, 6)]
    for s in (1, -1): ms += [Tu([(0.030 * s, 0.060, 0.262), (0.031 * s, 0.112, 0.252), (0.010 * s, y0 + 0.050, 0.238)], 0.0085, 1, None, 7, n=6), Tu([(0.028 * s, 0.060, -0.300), (0.032 * s, 0.072, -0.245), (0.030 * s, y0 - 0.016, -0.200)], 0.0085, 1, None, 7, n=6)]
    a = np.radians(np.linspace(-68, 64, 11)); ms.append(z2(sweep([(0, 0.060 + np.cos(t) * 0.076, -0.300 + np.sin(t) * 0.076) for t in a], 0.03, 6, color=col(3, None), section=[(-0.024, -0.003), (0.024, -0.003), (0.024, 0.003), (-0.024, 0.003)]), 3))
    ms += [Tu([(-gx - 0.02, gy, gz - 0.004), (0, gy + 0.004, gz + 0.004), (gx + 0.02, gy, gz - 0.004)], 0.0115, 0, INOX, 8, n=9), Sp(0.019, 0.019, 0.019, 0, gy + 0.003, gz + 0.003, 1, None, 9, 6)] + poignees(gx, gy, gz - 0.004) + sonnette(0.050, gy + 0.018, gz + 0.002)
    ms += [Cy(0.026, 0.030, 0.026, zone=1, seg=12, M=T(0, gy - 0.070, gz + 0.030) @ Rx(82)), Sp(0.025, 0.025, 0.012, 0, gy - 0.066, gz + 0.057, 0, H("#FFF3C8"), 12, 7, glow=1.0), Sp(0.011, 0.011, 0.007, 0, 0.128, -0.352, 0, H("#FF6B5E"), 8, 5, glow=0.8)]
    return ms, dict(roues=[[0.060, 0.262], [0.060, -0.300]], rayon=0.060)


def velo():
    """Velo de ville a cadre courbe, panier de fleurs et selle moelleuse."""
    r = 0.172; av, ar = 0.330, -0.330; gx, gy, gz = GUIDON["velo"]; px, py, pz, pm = PEDALIER; ms = []
    tete, bas = (0, 0.452, 0.232), (0, 0.372, 0.258)
    ms += [Tu([(0, 0.415, 0.243), (0, 0.300, 0.170), (0, 0.190, 0.075), (0, py, pz)], 0.0165, 1, None, 9, n=14), Tu([(0, 0.372, 0.256), (0, 0.245, 0.185), (0, 0.145, 0.085), (0, py - 0.006, pz)], 0.0115, 1, None, 8, n=14), Tu([(0, py, pz), (0, 0.290, -0.070), (0, SELLE[1] - 0.020, SELLE[2] + 0.004)], 0.0145, 1, None, 9, n=6), Tu([tete, bas], 0.0215, 1, None, 10), Sp(0.024, 0.012, 0.024, *tete, 3, None, 10, 5), Sp(0.027, 0.027, 0.027, 0, py, pz, 1, None, 10, 7)]
    for s in (1, -1): ms += [Tu([(0.012 * s, py, pz), (0.030 * s, py + 0.002, -0.170), (0.030 * s, r, ar)], 0.0080, 1, None, 7, n=7), Tu([(0.010 * s, 0.300, -0.074), (0.030 * s, 0.250, -0.200), (0.030 * s, r, ar)], 0.0075, 1, None, 7, n=7), Tu([(0.014 * s, 0.372, 0.258), (0.030 * s, 0.300, 0.285), (0.030 * s, r, av)], 0.0095, 1, None, 7, n=7), Sp(0.012, 0.012, 0.012, 0.031 * s, r, av, 0, INOX, 7, 5), Sp(0.012, 0.012, 0.012, 0.031 * s, r, ar, 0, INOX, 7, 5)]
    for z, a0, a1 in ((av, -30, 74), (ar, -84, 58)): a = np.radians(np.linspace(a0, a1, 15)); ms.append(z2(sweep([(0, r + np.cos(t) * 0.194, z + np.sin(t) * (0.194 if z > 0 else -0.194) * -1) for t in a], 0.03, 6, color=col(3, None), section=[(-0.025, -0.0035), (0.025, -0.0035), (0.018, 0.0045), (-0.018, 0.0045)]), 3))
    ms += [Tu([tete, (0, gy - 0.010, gz + 0.052)], 0.0125, 0, INOX, 9), Tu([(-gx - 0.012, gy, gz - 0.010), (-0.096, gy + 0.008, gz + 0.040), (0, gy - 0.012, gz + 0.058), (0.096, gy + 0.008, gz + 0.040), (gx + 0.012, gy, gz - 0.010)], 0.0105, 0, INOX, 8, n=17)] + poignees(gx, gy, gz - 0.002, 0.024, 0.012) + sonnette(0.062, gy + 0.016, gz + 0.050)
    se = sdf_mesh(lambda p: smin(sd_ellipsoid(p, (0, 0.006, -0.030), (0.066, 0.026, 0.058)), sd_ellipsoid(p, (0, 0.002, 0.052), (0.025, 0.020, 0.066)), 0.03), (-0.09, -0.04, -0.12), (0.09, 0.06, 0.14), 0.008, 460, "objet", (1, 1, 1)); se.color(col(3, None)); se.translate(*SELLE); ms.append(z2(se, 3)); ms += [Tu([(0.020 * s, SELLE[1] - 0.022, SELLE[2] - 0.040), (0.020 * s, SELLE[1] - 0.052, SELLE[2] - 0.030), (0, SELLE[1] - 0.054, SELLE[2] + 0.002)], 0.0055, 0, INOX, 6, n=5) for s in (1, -1)]
    # panier tresse et ses fleurs
    P = T(0, 0.440, 0.352); ms += inc([La([(0.064, 0), (0.070, 0.002), (0.088, 0.098), (0.094, 0.104), (0.086, 0.106), (0.076, 0.016), (0, 0.014)], 0, 0, 0, 0, H("#D9A866"), 18, rx=1.16, rz=0.82)], P)
    for k in range(3): a = np.linspace(0, 2 * PI, 19); q = 0.074 + 0.0062 * (k + 1) * 1.1; ms += inc([Tu([(np.cos(t) * q * 1.18, 0.022 + 0.031 * k, np.sin(t) * q * 0.84) for t in a], 0.0055, 0, H("#C08D4E"), 5, caps=False)], P)
    for x, z, c, s in ((-0.040, 0.012, "#FF8FA3", 0.020), (0.034, 0.020, "#FFFFFF", 0.019), (0.004, -0.018, "#FFD35C", 0.021), (0.052, -0.016, "#B9A5EE", 0.017), (-0.058, -0.022, "#FFFFFF", 0.016)):
        ms += inc([Sp(s * 0.62, s * 0.40, s * 0.62, np.cos(k * 1.2566) * s * 0.7, 0, np.sin(k * 1.2566) * s * 0.7, 0, H(c), 7, 4) for k in range(5)] + [Sp(s * 0.42, s * 0.42, s * 0.42, 0, 0.004, 0, 0, H("#F2B33D") if c != "#FFD35C" else H("#FFFFFF"), 7, 5)], P @ T(x, 0.112, z))
    ms += inc([Sp(0.020, 0.010, 0.014, x, 0.098, z, 0, H("#6FB36B"), 7, 4) for x, z in ((-0.012, 0.030), (0.062, 0.012), (-0.066, 0.006), (0.024, -0.036), (-0.030, -0.034))], P)
    ms += [Cy(0.022, 0.026, 0.024, zone=1, seg=12, M=T(0, 0.392, 0.292) @ Rx(86)), Sp(0.022, 0.022, 0.010, 0, 0.394, 0.317, 0, H("#FFF3C8"), 12, 7, glow=1.0), Sp(0.012, 0.012, 0.008, 0, 0.300, -0.483, 0, H("#FF6B5E"), 8, 5, glow=0.8)]
    ca = Ex([(np.cos(t) * 0.036 + (0.0 if np.cos(t) > 0 else -0.0), np.sin(t) * 0.036) for t in np.linspace(-PI / 2, PI / 2, 9)] + [(-0.250 + np.cos(t) * 0.022, np.sin(t) * 0.022) for t in np.linspace(PI / 2, PI * 1.5, 7)], 0.012, 0, 0, 0, 3, bevel=0.004); ca.transform(T(0.040, py, pz) @ Ry(-90)); ms.append(ca)
    return ms, dict(roues=[[r, av], [r, ar]], rayon=r)


def pedalier():
    px, py, pz, pm = PEDALIER; ms = [Cy(0.030, 0.030, 0.007, zone=0, c=INOX, seg=16, M=T(0.052, 0, 0) @ Rz(90) @ T(0, -0.0035, 0)), Tu([(-0.050, 0, 0), (0.052, 0, 0)], 0.009, 0, INOX, 8)]
    for s, d in ((1, 1), (-1, -1)): ms += [Tu([(0.050 * s, 0, 0), (0.056 * s, pm * d, 0)], 0.0075, 0, INOX, 7), Cy(0.0145, 0.0145, 0.050, zone=0, c=NOIR, seg=10, M=T((px + 0.008) * s, pm * d, 0) @ Rz(90) @ T(0, -0.025, 0), b=0.004)]
    return ms


def skateboard():
    """Planche aux bouts releves ; le dessous est peint, le dessus gratte."""
    n = 26; z = np.linspace(-0.285, 0.285, n); w = 0.074 * np.clip(1 - np.abs(z / 0.287) ** 7, 0.02, 1) ** 0.5; up = np.clip(np.abs(z) - 0.175, 0, 1) ** 1.5 * 1.35; y0 = 0.070; V, F, C, Z = [], [], [], []
    ms = []
    for zone, y1, k, c in ((1, 0.0, 1.0, None), (0, 0.0152, 0.955, GRIP)):
        pts = []; h = 0.0140 if zone else 0.0024; sec = [(-1, 0), (-0.94, -0.5), (0, -0.5), (0.94, -0.5), (1, 0), (0.94, 0.5), (0, 0.5), (-0.94, 0.5)]
        V = np.array([[sx * w[i] * k, y0 + y1 + up[i] + (sx * sx) * 0.0035 + sy * h, z[i] * (k if zone == 0 else 1)] for i in range(n) for sx, sy in sec]); m = len(sec); F = [(i * m + j, (i + 1) * m + j, (i + 1) * m + (j + 1) % m) for i in range(n - 1) for j in range(m)] + [(i * m + j, (i + 1) * m + (j + 1) % m, i * m + (j + 1) % m) for i in range(n - 1) for j in range(m)] + [(0, j, j + 1) for j in range(1, m - 1)] + [((n - 1) * m, (n - 1) * m + j + 1, (n - 1) * m + j) for j in range(1, m - 1)]
        q = Mesh(V, np.array(F)); q.recompute_normals(); c0 = q.v.mean(0)
        if np.einsum("ij,ij->i", q.n, q.v - c0).mean() < 0: q.f = q.f[:, ::-1]; q.n = -q.n
        q.color(col(zone, c)); ms.append(z2(q, zone))
    for x in (-0.045, 0.0, 0.045): ms.append(Tu([(x, y0 - 0.0085, -0.150), (x, y0 - 0.0085, 0.150)], 0.0046, 3, None, 5))
    st = St(0.040, 0, 0, 0, 0, H("#FFE8A0"), 0.003); st.transform(T(0, y0 + 0.0195, 0) @ Rx(-90)); ms.append(st)
    for s in (1, -1): ms += [B(0.052, 0.012, 0.066, 0, y0 - 0.022, 0.172 * s, 0, INOX, r=0.004), Tu([(-0.050, 0.0285, 0.172 * s), (0.050, 0.0285, 0.172 * s)], 0.0085, 0, INOX, 7), Sp(0.017, 0.013, 0.017, 0, 0.043, 0.166 * s, 3, None, 8, 6)]
    return ms, dict(roues=[[0.0285, 0.172], [0.0285, -0.172]], rayon=0.0285)


def essieu(x=0.054, r=0.0285, e=0.030):
    ms = []
    for s in (1, -1): ms += [Cy(r, r, e, zone=3, seg=14, M=T(x * s, 0, 0) @ Rz(90) @ T(0, -e / 2, 0), b=0.007), Cy(r * 0.42, r * 0.42, e + 0.004, zone=0, c=H("#FFFFFF"), seg=8, M=T(x * s, 0, 0) @ Rz(90) @ T(0, -(e + 0.004) / 2, 0), b=0.002)]
    return ms


def roller():
    """Un patin (pied gauche) : origine au sol sous la cheville, la semelle a 0,052 m."""
    y = 0.052; ms = []
    b = sdf_mesh(lambda p: smin(smin(sd_ellipsoid(p, (0.002, y + 0.030, 0.050), (0.041, 0.030, 0.058)), sd_ellipsoid(p, (0, y + 0.034, -0.020), (0.038, 0.034, 0.042)), 0.024), sd_capsule(p, (0, y + 0.040, -0.012), (0, y + 0.092, -0.014), 0.0385), 0.020), (-0.07, 0.03, -0.09), (0.07, 0.20, 0.14), 0.0075, 900, "objet", (1, 1, 1)); b.color(col(1, None)); ms.append(z2(b, 1))
    a = np.linspace(0, 2 * PI, 19); ms += [Tu([(np.cos(t) * 0.0405, y + 0.122, -0.014 + np.sin(t) * 0.0405) for t in a], 0.0095, 3, None, 7, caps=False)]
    for k in range(3): z = 0.034 - 0.016 * k; yy = y + 0.066 + 0.013 * k; ms.append(Tu([(-0.022, yy - 0.004, z), (0, yy + 0.003, z + 0.004), (0.022, yy - 0.004, z)], 0.0042, 0, H("#FFFFFF"), 5, n=5))
    for s in (1, -1): st = St(0.017, 0, 0, 0, 0, H("#FFE8A0"), 0.004); st.transform(T(0.0395 * s, y + 0.072, -0.016) @ Ry(90 * s)); ms.append(st)
    sole = Ex([(np.cos(t) * 0.040, 0.026 + np.sin(t) * 0.086) for t in np.linspace(0, 2 * PI, 20, endpoint=False)], 0.012, 0, 0, 0, 0, NOIR, bevel=0.004); sole.transform(T(0.001, y - 0.001, 0) @ Rx(90)); ms.append(sole)
    for z in (0.072, -0.032):
        ms += [B(0.030, 0.014, 0.026, 0, 0.028, z, 0, INOX, r=0.004), Tu([(-0.030, 0.0245, z), (0.030, 0.0245, z)], 0.0055, 0, INOX, 6)]
        for s in (1, -1): ms += [Cy(0.0245, 0.0245, 0.021, zone=3, seg=13, M=T(0.0305 * s, 0.0245, z) @ Rz(90) @ T(0, -0.0105, 0), b=0.005), Cy(0.010, 0.010, 0.024, zone=0, c=H("#FFFFFF"), seg=8, M=T(0.0305 * s, 0.0245, z) @ Rz(90) @ T(0, -0.012, 0), b=0.002)]
    ms.append(Sp(0.013, 0.015, 0.013, 0, 0.034, 0.112, 3, None, 9, 6)); return ms


NUAGE = 0.185                                                                   # hauteur a laquelle flotte le dessous du nuage


def nuage():
    """Le nuage que l'on chevauche, offert par le Grand Soleil : un creux pour les pieds, une etoile a la proue, un petit sillage."""
    import nuages_decor as N_
    y = NUAGE + 0.070; bo = [(0, y - 0.012, 0.010, 0.190, 0.070, 0.250), (0, y + 0.014, 0.262, 0.112, 0.082, 0.098), (0.088, y + 0.050, -0.236, 0.104, 0.098, 0.104), (-0.094, y + 0.058, -0.222, 0.100, 0.104, 0.102), (0.0, y + 0.092, -0.292, 0.096, 0.100, 0.092)]
    for i in range(10): a = i * 2 * PI / 10 + 0.25; bo.append((np.sin(a) * 0.182, y + 0.010 + 0.016 * np.sin(i * 2.4), np.cos(a) * 0.226, 0.082 + 0.018 * np.sin(i * 1.7), 0.078 + 0.012 * np.cos(i * 2.1), 0.086))
    m = N_.coton(bo, 0.0150, 1900, 0.020, None, "objet"); m.uv = np.zeros((len(m.v), 2), F32); t = np.clip((m.v[:, 1] - NUAGE) / 0.17, 0, 1); m.c[:, :3] = 0.70 + 0.30 * t[:, None]; ms = [z2(m, 1)]
    st = St(0.070, 0, 0, 0, 0, H("#FFD86B"), 0.016); st.transform(T(0, y + 0.062, 0.352) @ Rx(-10)); ms.append(st)
    for k, (x, yy, z, r_) in enumerate(((0.10, y - 0.020, -0.345, 0.040), (-0.06, y - 0.005, -0.395, 0.030), (0.03, y - 0.010, -0.450, 0.020))): ms.append(Sp(r_, r_ * 0.86, r_, x, yy, z, 1, None, 10, 7))
    for s in (1, -1): ms.append(St(0.030, 0.262 * s, y + 0.010, 0.060, 3, None, 0.010, M=Ry(90 * s)))
    return ms, dict(roues=[], rayon=0.03)


VAR = {
    "bateau": [["#F27C6B", "#FFF6E6", "#FFD35C"], ["#4FA3CE", "#FFF6E6", "#FF9F7A"], ["#6CC29A", "#FFF6E6", "#F7A5C4"], ["#9484EA", "#FFFFFF", "#FFE08A"], ["#F2B33D", "#FFFFFF", "#5E8FD6"], ["#3E4C78", "#FFF3DE", "#F2849A"]],
    "nuage": [["#FFFFFF", "#FFFFFF", "#FFD36B"], ["#FFD3E4", "#FFFFFF", "#C3AEF5"], ["#CFE4FF", "#FFFFFF", "#FFE08A"], ["#E2D6FF", "#FFFFFF", "#FF9FC2"], ["#FFE9BF", "#FFFFFF", "#F2A65A"], ["#5A5F9E", "#FFFFFF", "#FFE9A8"]],
    "trottinette": [["#F2726F", "#FFF3DE", "#FFD35C"], ["#4FA8C9", "#FFF3DE", "#FFB35C"], ["#8F7EE6", "#FFFFFF", "#F7A5C4"], ["#63B98D", "#FFF3DE", "#FFE08A"], ["#3E4C78", "#FFFFFF", "#8CC4F4"], ["#F7A5C4", "#FFFFFF", "#B9A5EE"]],
    "velo": [["#7FC4B4", "#FFF3DE", "#C98A5A"], ["#F2849A", "#FFFFFF", "#8A5B45"], ["#F2B33D", "#FFF3DE", "#6B5B8C"], ["#5E8FD6", "#FFFFFF", "#D98C4F"], ["#B9A5EE", "#FFFFFF", "#F58FA8"], ["#4A4560", "#FFF3DE", "#E5705A"]],
    "roller": [["#FFFFFF", "#FFF3DE", "#F2849A"], ["#8F7EE6", "#FFFFFF", "#FFD35C"], ["#6CC9E0", "#FFFFFF", "#F7A5C4"], ["#F2726F", "#FFFFFF", "#FFE08A"], ["#63B98D", "#FFFFFF", "#FFB35C"], ["#3E3A56", "#FFFFFF", "#7FE0C8"]],
    "skateboard": [["#F2A33D", "#FFF3DE", "#5FB3C9"], ["#8F7EE6", "#FFFFFF", "#F7E08A"], ["#63B98D", "#FFF3DE", "#F2849A"], ["#F2726F", "#FFFFFF", "#FFE8A0"], ["#5E8FD6", "#FFFFFF", "#FFB35C"], ["#3E3A56", "#FFFFFF", "#F2849A"]],
}
FICHES = {
    "skateboard": dict(nom="Skateboard", article="le", prix=500, niv=4, v=5.4, acc=5.0, frein=2.6, tour=3.4, h=0.0856, desc="Une planche, quatre roues, et beaucoup de confiance."),
    "roller": dict(nom="Rollers", article="les", prix=650, niv=5, v=5.7, acc=4.4, frein=2.4, tour=3.8, h=0.052, desc="Une paire. Le deuxième n'est pas en option."),
    "trottinette": dict(nom="Trottinette", article="la", prix=900, niv=6, v=6.2, acc=4.6, frein=3.0, tour=3.0, h=0.0885, desc="Elle tient debout toute seule. Toi aussi, normalement."),
    "velo": dict(nom="Vélo", article="le", prix=1400, niv=8, v=7.4, acc=4.0, frein=3.2, tour=2.5, h=0.0, desc="Panier fleuri compris. Les fleurs changent d'avis au printemps."),
    # celui-ci ne va que sur l'eau : c'est Neree qui le vend, au port (modele : tools/art/mer.py)
    "bateau": dict(nom="Petit bateau", article="le", prix=6000, mat=dict(bois=40, fibre=20, minerai=8), niv=14, exclu=True, mer=True, fichier="mer", v=6.6, acc=2.5, frein=1.5, tour=1.55, h=-0.10, siege=-0.62, roues=[], rayon=0.03,
                   desc="Il tient bien la mer, à condition que la mer soit d'accord."),
    # celui-ci ne se vend pas : c'est le cadeau de la toute derniere fete
    "nuage": dict(nom="Nuage", article="le", prix=0, niv=18, exclu=True, v=7.0, acc=4.2, frein=2.4, tour=3.4, h=round(NUAGE + 0.124, 3), desc="Il connaît le chemin. Il ne te le dira pas, il préfère flâner."),
}

if __name__ == "__main__":
    R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); out = {}; F = {k: dict(v) for k, v in FICHES.items()}
    for k, fn in (("trottinette", trottinette), ("velo", velo), ("skateboard", skateboard), ("nuage", nuage)): ms, p = fn(); out[k] = merge(ms, "objet"); F[k].update(p)
    out["trottinette_roue"] = merge(roue(0.060, 0.016), "objet"); out["velo_roue"] = merge(roue(0.172, 0.0175, 0, 10, flanc=True), "objet"); out["velo_pedalier"] = merge(pedalier(), "objet"); out["skateboard_roue"] = merge(essieu(), "objet"); out["roller"] = merge(roller(), "objet")
    for k, m in out.items(): vertex_ao([m], 20, 0.30, 0.62 if "roue" not in k else 0.35, ground=0.0 if k in ("trottinette", "velo", "skateboard", "roller") else None); m.c[m.uv2[:, 1] > 0.4, 3] = 1.0
    F["velo"]["pedalier"] = [PEDALIER[1], PEDALIER[2]]
    for k in F: F[k]["var"] = VAR[k]
    st = save_static(os.path.join(R, "assets", "models", "vehicules.glb"), out); print(st, sum(st.values()), "triangles")
    json.dump(F, open(os.path.join(R, "data", "vehicules.json"), "w"), ensure_ascii=False, indent=1)
