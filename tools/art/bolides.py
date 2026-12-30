"""La voiture de course et la moto de course du Circuit Etincelle : les memes sur la piste, et chez soi quand on les a gagnees.

UV2.x = zone de couleur choisie : 1 carrosserie, 2 bandes, 3 accent. UV2.y = lumiere.
Sorties : assets/models/bolides.glb, et deux fiches dans data/vehicules.json. Les postures sont dans conduite.py.

Usage : python3 tools/art/bolides.py
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vehicules import *  # noqa: E402,F403
from vehicules import B, Cy, Sp, Tu, Ex, St, La, col, z2, inc, H, NOIR, GRIP, PNEU, INOX, PI  # noqa: E402

BLANC, NUIT, BRAISE, VERRE = H("#FFFFFF"), H("#2F2B47"), H("#FF7A4A"), H("#BFE8FF")
VOLANT = (0.082, 0.415, 0.150)                                                  # mains sur le volant : ecart, hauteur, avant
ASSISE = (0.205, -0.135)                                                        # fond du baquet : hauteur, avant
GUIDON_M = (0.142, 0.512, 0.196)                                                # poignees de la moto
SELLE_M = (0.400, -0.150)
CALE = (0.100, 0.205, -0.170)                                                   # cale-pieds
R_AUTO, R_MOTO = 0.180, 0.185
AXES_AUTO = [(0.455, 0.560), (0.455, -0.560)]                                   # ecart, avant
AXES_MOTO = [0.430, -0.410]


def f(*a): return np.array(a, F32)


def coque(d, lo, hi, pas, tri, zone, c=None):
    m = sdf_mesh(d, lo, hi, pas, tri, "objet", (1, 1, 1)); m.color(col(zone, c)); return z2(m, zone)


def dessus(d, x, z, y0=1.0, y1=0.0):
    """La hauteur du dessus d'une forme, a cet endroit."""
    ys = np.linspace(y0, y1, 400); P = np.stack([np.full(400, x), ys, np.full(400, z)], 1).astype(F32); v = d(P); k = np.argmax(v < 0); return ys[k] if (v < 0).any() else None


def bande(d, z0, z1, w0, w1, zone, c=None, n=22, x0=0.0, k=5, e=0.004):
    """Une bande peinte, posee sur la forme, du point z0 au point z1."""
    V = []; ok = []
    for z in np.linspace(z0, z1, n):
        w = w0 + (w1 - w0) * (z - z0) / (z1 - z0); r = [(x0 + w * u, dessus(d, x0 + w * u, z), z) for u in np.linspace(-1, 1, k)]
        if all(q[1] is not None for q in r): ok.append(z); V += [(x, y + e, zz) for x, y, zz in r]
    m = Mesh(np.array(V), grid_faces(len(ok), k)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.mat = "objet"; m.color(col(zone, c)); return z2(m, zone)


def pastille(r, M, c=BLANC, etoile=GOLD):
    """Un rond blanc et son etoile, a la place du numero."""
    return inc([Cy(r, r, 0.010, zone=0, c=c, seg=22, M=Rx(90) @ T(0, -0.005, 0), b=0.003), St(r * 0.66, 0, 0, 0.005, 0, etoile, 0.010)], M)


# ------------------------------------------------------------------------------------------------ la voiture
def carrosserie(p):
    nez = sd_capsule(p, (0, 0.215, 0.20), (0, 0.150, 0.865), 0.150, 0.066); corps = sd_box(p, (0, 0.225, -0.06), (0.215, 0.125, 0.40), 0.085); d = smin(nez, corps, 0.09)
    moteur = smin(sd_ellipsoid(p, (0, 0.300, -0.560), (0.185, 0.190, 0.330)), sd_ellipsoid(p, (0, 0.415, -0.500), (0.092, 0.118, 0.190)), 0.05); d = smin(d, moteur, 0.07)
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); d = smin(d, sd_box(q, (0.285, 0.185, -0.150), (0.115, 0.090, 0.270), 0.062), 0.035)
    return smax(d, -sd_ellipsoid(p, (0, 0.460, -0.090), (0.178, 0.255, 0.262)), 0.022)


def voiture():
    d = carrosserie; ms = [coque(d, (-0.44, 0.03, -0.92), (0.44, 0.58, 0.96), 0.0150, 2300, 1)]
    ms += [bande(d, 0.205, 0.905, 0.062, 0.030, 2), bande(d, -0.840, -0.660, 0.030, 0.055, 2, n=8)]
    # le fond, le baquet
    ms += [B(0.66, 0.030, 1.24, 0, 0.066, -0.130, 0, NUIT, 0.012), Sp(0.150, 0.060, 0.190, 0, 0.190, -0.080, 0, NOIR, 14, 7), B(0.250, 0.215, 0.055, 0, 0.205, -0.285, 3, None, 0.026, 2, M=None)]
    # les ailerons
    ms += [B(1.02, 0.024, 0.205, 0, 0.062, 0.850, 1, None, 0.010), B(0.86, 0.018, 0.085, 0, 0.108, 0.768, 3, None, 0.008)]
    ms += [B(0.90, 0.026, 0.205, 0, 0.660, -0.840, 1, None, 0.012), B(0.90, 0.020, 0.088, 0, 0.706, -0.925, 2, None, 0.009)]
    for s in (1, -1):
        ms += [B(0.024, 0.115, 0.245, 0.510 * s, 0.040, 0.842, 3, None, 0.010), B(0.026, 0.205, 0.270, 0.450 * s, 0.560, -0.860, 3, None, 0.011), Tu([(0.075 * s, 0.440, -0.700), (0.085 * s, 0.560, -0.790), (0.085 * s, 0.665, -0.830)], [0.018, 0.015, 0.015], 0, NUIT, 6, n=4)]
        ms += pastille(0.078, T(0.402 * s, 0.190, -0.150) @ Ry(90 * s))
        # l'entree d'air, l'echappement, le retroviseur, les phares
        ms += [Sp(0.072, 0.058, 0.020, 0.292 * s, 0.190, 0.112, 0, NUIT, 12, 7), Tu([(0.080 * s, 0.250, -0.780), (0.088 * s, 0.258, -0.900), (0.090 * s, 0.272, -0.955)], [0.030, 0.034, 0.040], 0, INOX, 8, n=4), Sp(0.026, 0.026, 0.012, 0.090 * s, 0.273, -0.955, 0, BRAISE, 9, 5, glow=0.9)]
        ms += [Tu([(0.190 * s, 0.330, 0.130), (0.268 * s, 0.392, 0.150)], 0.008, 0, INOX, 5), Sp(0.040, 0.026, 0.020, 0.280 * s, 0.402, 0.148, 1, None, 10, 6), Sp(0.031, 0.019, 0.008, 0.280 * s, 0.402, 0.133, 0, VERRE, 9, 5)]
        ms += [Sp(0.040, 0.034, 0.030, 0.105 * s, 0.215, 0.528, 0, INOX, 12, 7), Sp(0.031, 0.026, 0.020, 0.112 * s, 0.216, 0.546, 0, H("#FFF3C8"), 11, 7, glow=1.0), Sp(0.034, 0.016, 0.010, 0.450 * s, 0.700, -0.998, 0, H("#FF5F56"), 9, 5, glow=0.9)]
        # les bras de suspension
        for x, z in AXES_AUTO:
            y = 0.175; b = 0.135 if z > 0 else 0.180
            for dz in (-0.085, 0.085): ms.append(Tu([(b * s, y + 0.045, z + dz), ((x - 0.055) * s, y + 0.012, z)], 0.0105, 0, NUIT, 6))
            ms.append(Tu([(b * s, y - 0.040, z), ((x - 0.055) * s, y - 0.030, z)], 0.0105, 0, NUIT, 6))
    # le pare-brise, le volant
    a = np.linspace(-1.05, 1.05, 15); V = [(np.sin(t) * (0.168 - 0.030 * k), 0.352 + 0.085 * k * (0.55 + 0.45 * np.cos(t)), 0.020 + np.cos(t) * (0.150 - 0.045 * k)) for k in (0, 1) for t in a]
    for s in (1, -1):
        m = Mesh(np.array(V), grid_faces(2, 15)); m.recompute_normals(); 
        if (np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1).mean() > 0) != (s > 0): m.f = m.f[:, ::-1]; m.n = -m.n
        m.mat = "objet"; m.color(VERRE); ms.append(z2(m))
    x, y, z = VOLANT; M = T(0, y, z) @ Rx(-28); t = np.linspace(0, 2 * PI, 17); ms += inc([Tu([(np.sin(q) * x, np.cos(q) * x * 0.86, 0) for q in t], 0.0120, 3, None, 5, caps=False), Tu([(-x, 0, 0), (x, 0, 0)], 0.0085, 0, NUIT, 6), Sp(0.030, 0.026, 0.016, 0, 0, 0, 0, NUIT, 11, 7), St(0.019, 0, 0, -0.016, 0, GOLD, 0.006)], M); ms.append(Tu([(0, y, z + 0.006), (0, y - 0.050, z + 0.095)], 0.013, 0, NUIT, 7))
    # une etoile sur le capot moteur
    st = St(0.052, 0, 0, 0, 0, GOLD, 0.010); st.transform(T(0, dessus(d, 0, -0.600) + 0.004, -0.600) @ Rx(-90 + 14)); ms.append(st)
    return ms


def roue_large(r, e, zone=3, pneu=PNEU, crans=False, seg=24):
    """Un gros pneu au flanc plus clair, et sa jante a cinq branches ; axe X. Des crans : un pneu pour la terre."""
    prof = [(r * 0.62, -e * 0.42), (r * 0.80, -e * 0.50), (r * 0.86, -e * 0.485), (r * 0.94, -e * 0.44), (r, -e * 0.27), (r, e * 0.27), (r * 0.94, e * 0.44), (r * 0.86, e * 0.485), (r * 0.80, e * 0.50), (r * 0.62, e * 0.42)]; m = lathe(prof, seg, color=pneu)
    q = np.hypot(m.v[:, 0], m.v[:, 2]); m.c[(q > r * 0.79) & (q < r * 0.87), :3] = H("#6F698A")
    if crans: t = np.round((np.arctan2(m.v[:, 0], m.v[:, 2]) / (2 * PI)) * seg).astype(int); g = (q > r * 0.90) & (t % 2 == 0); m.v[g, 0] *= 0.945; m.v[g, 2] *= 0.945; m.recompute_normals()
    if np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1)[np.abs(m.v[:, 1]) < e * 0.3].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.transform(Rz(90)); ms = [z2(m)]
    for s in (1, -1):
        V = np.array([(e * 0.33 * s, np.cos(t) * r * k, np.sin(t) * r * k) for k in (0.0, 0.64) for t in np.linspace(0, 2 * PI, 19)]); d = Mesh(V, grid_faces(2, 19)); d.n[:] = (s, 0, 0); a = np.cross(d.v[d.f[:, 1]] - d.v[d.f[:, 0]], d.v[d.f[:, 2]] - d.v[d.f[:, 0]])[:, 0] * s < 0; d.f[a] = d.f[a][:, ::-1]; d.mat = "objet"; d.color(H("#5B5574")); ms.append(z2(d))
        ms.append(Tu([(e * 0.40 * s, np.cos(t) * r * 0.63, np.sin(t) * r * 0.63) for t in np.linspace(0, 2 * PI, 19)], r * 0.050, zone, None, 4, caps=False))
        for k in range(5): t = k * 2 * PI / 5; ms.append(Tu([(e * 0.40 * s, np.cos(t) * r * 0.10, np.sin(t) * r * 0.10), (e * 0.38 * s, np.cos(t) * r * 0.60, np.sin(t) * r * 0.60)], [r * 0.095, r * 0.062], 0, INOX, 4, caps=False))
        ms.append(Sp(0.012, r * 0.16, r * 0.16, e * 0.41 * s, 0, 0, zone, None, 8, 5))
    return ms


# ------------------------------------------------------------------------------------------------ la moto
def carenage(p):
    res = sd_ellipsoid(p, (0, 0.400, 0.075), (0.092, 0.098, 0.175)); tete = smin(sd_capsule(p, (0, 0.430, 0.215), (0, 0.352, 0.372), 0.088, 0.050), sd_ellipsoid(p, (0, 0.330, 0.235), (0.098, 0.130, 0.130)), 0.05)
    ventre = sd_box(p, (0, 0.215, 0.045), (0.072, 0.075, 0.190), 0.052); queue = sd_capsule(p, (0, 0.372, -0.140), (0, 0.462, -0.455), 0.070, 0.028)
    return smin(smin(smin(res, tete, 0.05), ventre, 0.055), queue, 0.045)


def moto():
    d = carenage; ms = [coque(d, (-0.16, 0.09, -0.52), (0.16, 0.56, 0.46), 0.0105, 1700, 1)]; av, ar = AXES_MOTO; r = R_MOTO
    ms += [bande(d, -0.020, 0.170, 0.026, 0.030, 2, n=10), bande(d, -0.450, -0.330, 0.012, 0.024, 2, n=7)]
    ms += [Sp(0.080, 0.026, 0.118, 0, 0.405, -0.165, 0, NOIR, 13, 7), Sp(0.055, 0.020, 0.058, 0, 0.452, -0.330, 0, NOIR, 11, 6)]
    # le moteur : un cylindre a ailettes, un carter
    ms += [Cy(0.078, 0.078, 0.200, zone=0, c=H("#5B5574"), seg=16, M=T(0, 0.205, -0.075) @ Rz(90) @ T(0, -0.100, 0), b=0.014)]
    for s in (1, -1): ms += [Cy(0.050, 0.050, 0.014, zone=3, seg=14, M=T(0.100 * s, 0.205, -0.075) @ Rz(-90 * s), b=0.004), St(0.026, 0.115 * s, 0.205, -0.075, 0, BLANC, 0.006, M=Ry(90 * s))]
    for k in range(4): ms.append(B(0.176, 0.010, 0.105, 0, 0.268 + 0.018 * k, -0.055, 0, INOX, 0.004))
    # la fourche, le bras arriere
    for s in (1, -1):
        ms += [Tu([(0.058 * s, 0.470, 0.232), (0.064 * s, 0.318, 0.338)], 0.0155, 0, INOX, 8), Tu([(0.064 * s, 0.335, 0.326), (0.070 * s, r, av)], 0.0195, 3, None, 8), Sp(0.022, 0.022, 0.022, 0.072 * s, r, av, 0, INOX, 9, 6)]
        ms += [Tu([(0.066 * s, 0.215, -0.120), (0.080 * s, 0.220, -0.260), (0.078 * s, r, ar)], [0.024, 0.020, 0.016], 0, H("#5B5574"), 8, n=7), Sp(0.022, 0.022, 0.022, 0.082 * s, r, ar, 0, INOX, 9, 6)]
        ms += [Tu([(CALE[0] * 0.62 * s, CALE[1], CALE[2]), ((CALE[0] + 0.034) * s, CALE[1], CALE[2])], 0.0125, 0, NUIT, 7)]
        ms += pastille(0.052, T(0.090 * s, 0.345, 0.232) @ Ry(80 * s) @ Rx(-6)); ms += [Sp(0.013, 0.013, 0.010, 0.046 * s, 0.474, -0.470, 0, H("#FFB35C"), 8, 5, glow=0.8)]
    # les garde-boue
    for z, a0, a1, w in ((av, -58, 46, 0.050), (ar, -20, 62, 0.056)):
        a = np.radians(np.linspace(a0, a1, 13)); ms.append(z2(sweep([(0, r + np.cos(t) * (r + 0.022), z - np.sin(t) * (r + 0.022)) for t in a[::2]], 0.03, 6, color=col(1, None), section=[(-w, -0.006), (-w * 0.6, 0.006), (w * 0.6, 0.006), (w, -0.006)]), 1))
    # le guidon, la bulle, le phare, le feu
    x, y, z = GUIDON_M; ms += [Tu([(-x - 0.030, y, z - 0.022), (-0.070, y + 0.004, z + 0.026), (0, y - 0.004, z + 0.034), (0.070, y + 0.004, z + 0.026), (x + 0.030, y, z - 0.022)], 0.0115, 0, INOX, 6, n=11)]
    for s in (1, -1): ms += [Tu([((x - 0.030) * s, y, z - 0.004), ((x + 0.036) * s, y, z - 0.024)], 0.0170, 0, NOIR, 9), Sp(0.019, 0.019, 0.019, (x + 0.037) * s, y, z - 0.024, 3, None, 9, 6), Tu([((x - 0.012) * s, y + 0.004, z + 0.022), ((x + 0.030) * s, y - 0.004, z + 0.010)], 0.0050, 0, INOX, 5), Tu([(0.100 * s, y + 0.008, z + 0.010), (0.128 * s, y + 0.070, z + 0.014)], 0.0055, 0, INOX, 5), Sp(0.026, 0.018, 0.010, 0.134 * s, y + 0.082, z + 0.012, 1, None, 9, 6)]
    V = []; a = np.linspace(-1.0, 1.0, 11)
    for k in range(4): u = k / 3; V += [(np.sin(t) * (0.082 - 0.030 * u), 0.468 + 0.110 * u * (0.60 + 0.40 * np.cos(t)), 0.245 + np.cos(t) * 0.060 - 0.075 * u) for t in a]
    for s in (1, -1):
        m = Mesh(np.array(V), grid_faces(4, 11)); m.recompute_normals()
        if (m.n[:, 2].mean() > 0) != (s > 0): m.f = m.f[:, ::-1]; m.n = -m.n
        m.mat = "objet"; m.color(VERRE); ms.append(z2(m))
    ms += [Sp(0.050, 0.036, 0.024, 0, 0.392, 0.392, 0, INOX, 13, 7), Sp(0.040, 0.028, 0.018, 0, 0.392, 0.405, 0, H("#FFF3C8"), 12, 7, glow=1.0), Sp(0.026, 0.014, 0.010, 0, 0.462, -0.484, 0, H("#FF5F56"), 9, 5, glow=0.9)]
    # l'echappement, du cote droit
    ms += [Tu([(-0.055, 0.175, 0.060), (-0.092, 0.150, -0.060), (-0.110, 0.205, -0.230)], 0.020, 0, INOX, 7, n=6), Tu([(-0.110, 0.200, -0.215), (-0.122, 0.262, -0.330), (-0.126, 0.330, -0.470)], [0.026, 0.036, 0.034], 0, H("#D5D3E0"), 9, n=5), Tu([(-0.1262, 0.328, -0.466), (-0.127, 0.345, -0.500)], [0.036, 0.030], 3, None, 11), Sp(0.022, 0.022, 0.010, -0.1272, 0.347, -0.502, 0, BRAISE, 9, 5, glow=0.8)]
    return ms


def voiture_place2():
    """La place du passager : un petit baquet sur le capot du moteur, et deux poignees. On ne la monte que s'il y a quelqu'un."""
    ms = [B(0.250, 0.060, 0.250, 0, 0.490, -0.500, 0, NOIR, 0.026, 3), B(0.235, 0.260, 0.055, 0, 0.520, -0.645, 3, None, 0.026, 3, M=None), B(0.170, 0.070, 0.062, 0, 0.700, -0.643, 0, NOIR, 0.024, 2)]
    for s in (1, -1): ms += [Tu([(0.120 * s, 0.440, -0.420), (0.176 * s, 0.560, -0.400), (0.178 * s, 0.640, -0.440), (0.168 * s, 0.600, -0.560), (0.125 * s, 0.500, -0.620)], 0.0125, 0, INOX, 8, n=14), Tu([(0.176 * s, 0.585, -0.402), (0.179 * s, 0.638, -0.436)], 0.0175, 0, NOIR, 8, n=3), Tu([(0.085 * s, 0.470, -0.640), (0.090 * s, 0.440, -0.700)], 0.014, 0, NUIT, 6)]
    return ms


ECART = 0.285                                                                    # du milieu du tandem a chaque cycliste


def selle_velo(z):
    m = sdf_mesh(lambda p: smin(sd_ellipsoid(p, (0, 0.006, -0.030), (0.066, 0.026, 0.058)), sd_ellipsoid(p, (0, 0.002, 0.052), (0.025, 0.020, 0.066)), 0.03), (-0.09, -0.04, -0.12), (0.09, 0.06, 0.14), 0.008, 460, "objet", (1, 1, 1)); m.color(col(3, None)); m.translate(0, SELLE[1] - 0.006, SELLE[2] + z); return z2(m, 3)


def tandem():
    """Un velo pour deux : deux selles, deux guidons, deux pedaliers, et le panier fleuri devant."""
    from vehicules import velo, GUIDON as G_, PEDALIER as PD
    v, _ = velo(); E = ECART; ms = []
    for m in v:                                                                 # l'avant et l'arriere du velo de ville, ecartes ; le milieu est neuf
        z0, z1 = m.v[:, 2].min(), m.v[:, 2].max()
        if z0 > 0.085: m.translate(0, 0, E); ms.append(m)
        elif z1 < -0.155: m.translate(0, 0, -E); ms.append(m)
    px, py, pz, pm = PD; gx, gy, gz = G_["velo"]; r = 0.172; av, ar = 0.330 + E, -0.330 - E; b1, b2 = (0, py, pz + E), (0, py, pz - E); t1, t2 = (0, 0.345, -0.092 + E), (0, 0.345, -0.092 - E)
    ms += [Tu([(0, 0.462, 0.228 + E), (0, 0.360, 0.262 + E)], 0.0215, 1, None, 10), Tu([(0, 0.425, 0.236 + E), (0, 0.390, 0.05 + E), t1], 0.0165, 1, None, 9, n=9), Tu([t1, (0, 0.318, -0.10), t2], 0.0155, 1, None, 9, n=9), Tu([(0, 0.372, 0.254 + E), (0, 0.245, 0.150 + E), b1], 0.0165, 1, None, 9, n=9), Tu([b1, (0, py - 0.012, pz), b2], 0.0165, 1, None, 9, n=9), Tu([(0, 0.375, 0.250 + E), (0, 0.262, 0.0), b2], 0.0125, 1, None, 8, n=14)]
    for z, b in ((E, b1), (-E, b2)):
        ms += [Tu([(0, py, pz + z), (0, 0.345, -0.092 + z)], 0.0160, 1, None, 9), Tu([(0, 0.335, -0.090 + z), (0, SELLE[1] - 0.012, SELLE[2] + z + 0.012)], 0.0115, 0, INOX, 8), selle_velo(z), Cy(0.034, 0.034, 0.050, zone=1, seg=14, M=T(0, py, pz + z) @ Rz(90) @ T(0, -0.025, 0))]
        ms.append(Tu([(0.052 + 0.004 * cos_, py + 0.040 * sin_, pz + z + 0.040 * cos_) for cos_, sin_ in [(np.cos(q), np.sin(q)) for q in np.linspace(0, 2 * PI, 19)]], 0.0050, 0, INOX, 5, caps=False))
    # le guidon de derriere tient au tube de la premiere selle
    zg = gz - E; ms += [Tu([(0, 0.352, -0.090 + E), (0, 0.430, -0.150 + E), (0, gy - 0.015, zg + 0.050)], 0.0125, 0, INOX, 8, n=9), Tu([(-gx - 0.012, gy, zg - 0.010), (-0.096, gy + 0.008, zg + 0.040), (0, gy - 0.012, zg + 0.058), (0.096, gy + 0.008, zg + 0.040), (gx + 0.012, gy, zg - 0.010)], 0.0095, 0, INOX, 8, n=17)]
    for s in (1, -1): ms += [Tu([((gx - 0.034) * s, gy + 0.001, zg + 0.004), ((gx + 0.030) * s, gy, zg - 0.016)], 0.0150, 0, H("#8A5B45"), 9), Tu([(0.012 * s, py, pz - E), (0.034 * s, py + 0.004, -0.190 - E), (0.034 * s, r, ar)], 0.0085, 1, None, 7, n=7), Tu([(0.012 * s, 0.318, -0.094 - E), (0.034 * s, 0.250, -0.215 - E), (0.034 * s, r, ar)], 0.0080, 1, None, 7, n=7)]
    # le carter de chaine, d'un pedalier a l'autre puis jusqu'a la roue
    for z0, z1 in ((pz + E, pz - E), (pz - E, ar)):
        for y in (0.030, -0.030): ms.append(Tu([(0.060, py + y, z0), (0.060, (py if z1 > -0.5 else r) + y * (1.0 if z1 > -0.5 else 0.55), z1)], 0.0042, 0, NOIR, 5))
    ms += [Sp(0.018, 0.018, 0.018, -0.062, gy + 0.020, gz + 0.034 + E, 0, GOLD, 10, 7)]
    return ms


VAR_B = {
    "voiture": [["#F2564E", "#FFFFFF", "#FFD35C"], ["#3F8FE0", "#FFFFFF", "#FFB35C"], ["#FFC23D", "#3E3A56", "#F2726F"], ["#4DB98A", "#FFF6E6", "#FFE08A"], ["#8F6FEA", "#FFFFFF", "#FF9FC2"], ["#3B3858", "#F2C24E", "#F2564E"]],
    "tandem": [["#F2849A", "#FFFFFF", "#8A5B45"], ["#7FC4B4", "#FFF3DE", "#C98A5A"], ["#F2B33D", "#FFF3DE", "#6B5B8C"], ["#5E8FD6", "#FFFFFF", "#D98C4F"], ["#B9A5EE", "#FFFFFF", "#F58FA8"], ["#4A4560", "#FFF3DE", "#E5705A"]],
    "moto": [["#F2564E", "#FFFFFF", "#FFD35C"], ["#3F8FE0", "#FFFFFF", "#FFB35C"], ["#FF9A3D", "#3E3A56", "#FFE08A"], ["#4DB98A", "#FFF6E6", "#F7A5C4"], ["#FF86B4", "#FFFFFF", "#8F6FEA"], ["#3B3858", "#F2C24E", "#6FE3F0"]],
}
FICHES_B = {
    "tandem": dict(nom="Tandem", article="le", prix=4200, niv=11, fichier="bolides", v=7.8, acc=3.4, frein=3.0, tour=1.95, h=0.0, large=0.24, rayon=0.172, roues=[[0.172, 0.330 + ECART], [0.172, -0.330 - ECART]], pedalier=[0.165, -0.015 + ECART], pedalier2=[0.165, -0.015 - ECART],
                   place=[0, 0, ECART], place2=[0, 0, -ECART, "velo"], desc="Un vélo pour deux. Celui de derrière jure qu'il pédale."),
    "voiture": dict(nom="Voiture de course", article="la", prix=0, niv=1, exclu=True, gagne=True, fichier="bolides", v=9.6, acc=3.6, frein=3.4, tour=1.75, h=0.0, large=0.36, rayon=R_AUTO, roues=[[R_AUTO, z, x * s] for x, z in AXES_AUTO for s in (1, -1)],
                    place2=[0, 0.290, -0.500, "sit"], desc="Cent victoires, et elle est à toi. Elle ne connaît que deux allures : vite, et très vite."),
    "moto": dict(nom="Moto de course", article="la", prix=0, niv=1, exclu=True, gagne=True, fichier="bolides", v=10.2, acc=4.2, frein=3.6, tour=2.15, h=0.0, large=0.26, rayon=R_MOTO, roues=[[R_MOTO, z] for z in AXES_MOTO],
                 place2=[0, 0.040, -0.235, "moto_arret"], desc="Cent victoires, et elle est à toi. Elle penche dans les virages, et elle adore ça."),
}

if __name__ == "__main__":
    R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); from vehicules import roue as vr_, pedalier as pd_
    out = {"tandem": merge(tandem(), "objet"), "tandem_roue": merge(vr_(0.172, 0.0175, 0, 10, flanc=True), "objet"), "tandem_pedalier": merge(pd_(), "objet"), "voiture_place2": merge(voiture_place2(), "objet"), "voiture": merge(voiture(), "objet"), "voiture_roue": merge(roue_large(R_AUTO, 0.170), "objet"), "moto": merge(moto(), "objet"), "moto_roue": merge(roue_large(R_MOTO, 0.096, crans=True, seg=28), "objet")}
    for k, m in out.items(): vertex_ao([m], 22, 0.34, 0.60 if "roue" not in k else 0.35, ground=0.0 if "roue" not in k else None); m.c[m.uv2[:, 1] > 0.4, 3] = 1.0
    st = save_static(os.path.join(R, "assets", "models", "bolides.glb"), out); print(st, sum(st.values()), "triangles")
    p = os.path.join(R, "data", "vehicules.json"); D = json.load(open(p))
    for k, v in FICHES_B.items(): D[k] = {**v, "var": VAR_B[k]}
    json.dump(D, open(p, "w"), ensure_ascii=False, indent=1); print(list(D))
