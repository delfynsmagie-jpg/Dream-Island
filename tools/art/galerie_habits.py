"""Les habits de la Galerie des Merveilles : chapeaux, ailes et sacs (rigides), plus les pieces cousues au corps (voir avatar.py).

python3 tools/art/galerie_habits.py     -> assets/models/avatar_galerie.glb
Les pieces cousues (tunique royale, robe en petales, bottines etoilees) sortent avec avatar.py, dans avatar_body.glb.
"""
import os

import numpy as np

from meshlib import *  # noqa: F401,F403
from avatar import *  # noqa: F401,F403
import avatar as A
from chapeaux import lathe, ring_at, star_on, bandeau

OUT = A.OUT
sin, cos, PI = np.sin, np.cos, np.pi


def miroir_x(ms):
    """La meme chose, de l'autre cote."""
    out = []
    for m in ms:
        q = Mesh(m.v * np.array([-1, 1, 1], m.v.dtype), m.f[:, ::-1].copy(), uv=None if m.uv is None else m.uv.copy(), mat=m.mat); q.n = m.n * np.array([-1, 1, 1], m.n.dtype); q.c = m.c.copy(); out.append(q)
    return out


def eclat_(p0, p1, r, col=MAIN, n=6):
    """Un cristal pointu, de p0 vers p1."""
    p0, p1 = np.array(p0, float), np.array(p1, float); return sweep(np.array([p0, p0 + (p1 - p0) * 0.08, p0 + (p1 - p0) * 0.62, p1]), np.array([r * 0.70, r * 0.86, r, 0.0008]), n, "cloth", col)


def feuille_(P, ep, col, M, bev=0.003):
    f = extrude(P, ep, "cloth", col, bev); f.transform(M); return f


# --- chapeaux ---------------------------------------------------------------------------------------------------------------------------------

def couronne_galaxie():
    """Un anneau de nuit, deux orbites penchees, et des planetes qui y tiennent toutes seules."""
    ms = [ring_at(0.214, 0.992, 0.008, 0.013, MAIN), ring_at(0.217, 1.008, 0.004, 0.003, TRIM), ring_at(0.217, 0.976, 0.004, 0.003, TRIM)]; a = np.linspace(0, 2 * PI, 41)
    for R, tilt, y, r in ((0.215, 0.34, 1.13, 0.0048), (0.165, -0.42, 1.175, 0.0042)):
        P = np.stack([sin(a) * R, y + sin(a) * tilt * R, cos(a) * R * 0.96 - 0.01], 1); ms.append(sweep(P, r, 5, "cloth", TRIM, caps=False))
    for a0, R, tilt, y, r, c in ((0.9, 0.215, 0.34, 1.13, 0.036, LIGHT), (3.6, 0.215, 0.34, 1.13, 0.024, TRIM), (2.4, 0.165, -0.42, 1.175, 0.028, MAIN), (5.3, 0.165, -0.42, 1.175, 0.020, LIGHT)):
        x, yy, z = sin(a0) * R, y + sin(a0) * tilt * R, cos(a0) * R * 0.96 - 0.01; ms.append(ellipsoid((r, r, r), (x, yy, z), 14, 10, "cloth", c))
        if r > 0.030: b = np.linspace(0, 2 * PI, 21); ms.append(sweep(np.stack([x + sin(b) * r * 1.7, yy + sin(b) * r * 0.5, z + cos(b) * r * 1.7], 1), 0.0042, 4, "cloth", TRIM, caps=False))
    return ms + [star_on(0, 1.018, 0.206, 0.040, 0, LIGHT), star_on(0.0, 1.235, -0.01, 0.048, 0, LIGHT)] + [star_on(sin(q) * 0.214, 1.0, cos(q) * 0.205 - 0.004, 0.017, np.degrees(q), TRIM) for q in (0.75, -0.75, 1.5, -1.5)]


def crete_phenix():
    """Une huppe de plumes de feu, tirees vers l'arriere, et deux boucles de braise."""
    ms = [ring_at(0.214, 0.992, 0.008, 0.012, TRIM), ellipsoid((0.024, 0.030, 0.014), (0, 1.000, 0.212), 12, 9, "cloth", LIGHT)]
    for k in range(7):
        t = k / 6; h = 0.27 - 0.10 * abs(t - 0.35); w = 0.036 - 0.010 * abs(t - 0.4); P = [(-w * 0.5, 0), (w * 0.5, 0), (w, h * 0.42), (w * 0.55, h * 0.78), (0, h), (-w * 0.55, h * 0.78), (-w, h * 0.42)]
        for s, c, e in ((1.0, MAIN, 0.012), (0.66, TRIM, 0.018), (0.34, LIGHT, 0.023)): ms.append(feuille_([(x * s, y * s) for x, y in P], e, c, T(0, 1.030 + 0.045 * sin(t * PI), 0.150 - 0.255 * t) @ Ry(90) @ Rz(-14 + 62 * t)))
    cote = []
    for k, (a, h) in enumerate(((0.95, 0.12), (1.35, 0.15), (1.75, 0.13))):
        w = 0.024; P = [(-w * 0.5, 0), (w * 0.5, 0), (w, h * 0.42), (0, h), (-w, h * 0.42)]; M = T(sin(a) * 0.214, 0.998, cos(a) * 0.205 - 0.004) @ Ry(np.degrees(a)) @ Rx(26 + 6 * k) @ Rz(-18)
        cote += [feuille_(P, 0.010, MAIN, M), feuille_([(x * 0.6, y * 0.62) for x, y in P], 0.015, TRIM, M)]
    return ms + cote + miroir_x(cote)


def couronne_cristal():
    """Des aiguilles de glace, hautes devant et derriere, et un flocon au front."""
    ms = [ring_at(0.214, 0.992, 0.008, 0.012, TRIM)]; rng = np.random.default_rng(5)
    for k in range(17):
        a = 2 * PI * k / 17; h = 0.085 + 0.085 * abs(cos(a * 0.5 + PI / 2)) ** 0.5 * (1 if k % 2 == 0 else 0.55) + 0.05 * (cos(a) ** 8) * (k % 2 == 0); x, z = sin(a) * 0.212, cos(a) * 0.203 - 0.004; lean = 1.10 + 0.10 * rng.random()
        ms.append(eclat_((x, 0.985, z), (x * lean, 0.998 + h, z * lean), 0.013 + 0.005 * (k % 2 == 0), MAIN if k % 3 else LIGHT))
    for q in np.arange(6) * PI / 3: ms.append(sweep(np.array([(0, 1.055, 0.222), (sin(q) * 0.034, 1.055 + cos(q) * 0.034, 0.224)]), 0.0042, 5, "cloth", LIGHT)); ms.append(ellipsoid((0.008, 0.008, 0.006), (sin(q) * 0.036, 1.055 + cos(q) * 0.036, 0.224), 8, 6, "cloth", LIGHT))
    return ms + [ellipsoid((0.012, 0.012, 0.009), (0, 1.055, 0.226), 10, 7, "cloth", TRIM)]


def chapeau_bocal():
    """Un bocal renverse n'aurait pas tenu. Celui-ci est a l'endroit, et le poisson est d'accord."""
    ms = [lathe([(0.150, 0.985), (0.205, 0.990), (0.212, 1.004), (0.150, 1.016)], 34, None, "cloth", TRIM), lathe([(0.0, 1.012), (0.118, 1.014), (0.150, 1.030), (0.140, 1.044), (0.0, 1.050)], 30, None, "cloth", LIGHT)]
    ms += [lathe([(0.114, 1.296), (0.130, 1.300), (0.130, 1.312), (0.112, 1.314)], 30, None, "cloth", LIGHT)]
    ms += [ellipsoid((0.030, 0.026, 0.046), (0.020, 1.165, 0.030), 16, 12, "cloth", MAIN), feuille_([(0, 0), (0.030, 0.030), (0.036, 0.0), (0.030, -0.030)], 0.008, MAIN, T(0.020, 1.165, -0.012) @ Ry(90)), feuille_([(-0.014, 0), (0.016, 0), (-0.006, 0.024)], 0.006, TRIM, T(0.020, 1.186, 0.030) @ Ry(90))]
    ms += [ellipsoid((0.006, 0.007, 0.004), (0.020 + s * 0.022, 1.172, 0.060), 8, 6, "cloth", (0, 0, 1)) for s in (1, -1)]
    for k, (x, z, h) in enumerate(((-0.075, 0.020, 0.12), (-0.060, -0.030, 0.16), (0.080, -0.020, 0.10))): ms.append(sweep(bezier([(x, 1.045, z), (x + 0.012, 1.045 + h * 0.5, z), (x - 0.006, 1.045 + h, z + 0.008)], 8), np.linspace(0.008, 0.002, 8), 6, "cloth", (0, 0, 1)))
    return ms + [ellipsoid((0.020, 0.012, 0.018), (x, 1.052, z), 9, 6, "cloth", c) for x, z, c in ((0.045, 0.055, TRIM), (-0.040, 0.060, MAIN), (0.060, -0.055, LIGHT), (-0.02, -0.07, TRIM))]


def canotier_ruban():
    """Le canotier d'Opaline : un ruban large, et son noeud sur le cote."""
    ms = [lathe([(0.150, 0.985), (0.315, 0.975), (0.322, 0.984), (0.315, 0.994), (0.205, 1.004), (0.196, 1.105), (0.184, 1.118), (0.0, 1.122)], 40, None, "cloth", MAIN), lathe([(0.205, 1.006), (0.213, 1.008), (0.206, 1.062), (0.198, 1.064)], 40, None, "cloth", TRIM)]
    M = T(0.196, 1.034, 0.060) @ Ry(70); ms += [m.transform(M) or m for m in (ellipsoid((0.046, 0.030, 0.014), (0.040, 0.006, 0), 12, 8, "cloth", TRIM), ellipsoid((0.046, 0.030, 0.014), (-0.040, 0.006, 0), 12, 8, "cloth", TRIM), ellipsoid((0.016, 0.018, 0.016), (0, 0.004, 0.004), 10, 7, "cloth", LIGHT))]
    ms += [feuille_([(-0.014, 0), (0.014, 0), (0.024, -0.105), (0.0, -0.088), (-0.024, -0.105)], 0.006, TRIM, M @ T(x, 0, -0.004) @ Rz(r)) for x, r in ((0.014, 14), (-0.014, -14))]
    return ms


# --- dans le dos ----------------------------------------------------------------------------------------------------------------------------------

def _aile_papillon(P, dz, taches):
    """Une aile pleine, son bord sombre et ses taches de lumiere ; elle s'etend vers +x."""
    ctr = np.array([0.34 * max(x for x, y in P), np.mean([y for x, y in P])]); Q = bezier([(x, y, 0) for x, y in P + P[:1]], 48); ms = [extrude([(x, y) for x, y, _ in Q[:-1]], 0.006, "cloth", MAIN, 0.002), sweep(np.array(Q), 0.0085, 6, "cloth", TRIM, caps=False)]
    for k in (0.30, 0.55, 0.80): q = Q[int(k * 47)]; ms.append(sweep(np.array([(0.004, 0.0, 0.004), ((q[0] + ctr[0]) * 0.5, (q[1] + ctr[1]) * 0.5, 0.005), (q[0] * 0.98, q[1] * 0.98, 0.004)]), 0.0042, 5, "cloth", TRIM, n=8))
    for x, y, r in taches: ms += [ellipsoid((r, r, 0.006), (x, y, 0.003), 14, 6, "cloth", LIGHT), ellipsoid((r * 0.45, r * 0.45, 0.009), (x, y, 0.003), 10, 6, "cloth", TRIM)]
    [m.transform(T(0, 0, dz)) for m in ms]; return ms


def ailes_papillon():
    haut = _aile_papillon([(0.0, 0.0), (0.09, 0.15), (0.24, 0.29), (0.40, 0.32), (0.45, 0.22), (0.38, 0.09), (0.20, -0.01)], 0.0, [(0.33, 0.225, 0.036), (0.235, 0.150, 0.022), (0.38, 0.145, 0.018)])
    bas = _aile_papillon([(0.0, 0.0), (0.18, -0.005), (0.32, -0.08), (0.33, -0.20), (0.24, -0.29), (0.13, -0.26), (0.05, -0.12)], -0.012, [(0.235, -0.165, 0.032), (0.145, -0.115, 0.018), (0.215, -0.245, 0.013)])
    d = haut + bas; [m.transform(T(0.020, 0.480, -0.122) @ Ry(20)) for m in d]
    return d + miroir_x(d) + [ellipsoid((0.020, 0.070, 0.020), (0, 0.475, -0.120), 12, 10, "cloth", TRIM), star_on(0, 0.500, -0.142, 0.024, 180)]


def ailes_phenix():
    """Trois rangs de flammes, du rouge au jaune."""
    ms = []
    for rang, (n, L0, L1, w, dz, col) in enumerate(((8, 0.50, 0.25, 0.050, 0.0, MAIN), (7, 0.34, 0.17, 0.042, -0.014, TRIM), (5, 0.20, 0.11, 0.034, -0.027, LIGHT))):
        for k in range(n):
            t = k / (n - 1); a = np.radians(72 - 108 * t); L = L0 + (L1 - L0) * t; o = np.array([0.050 + 0.155 * (1 - t) ** 1.2 * (1 if rang == 0 else 0.8), 0.500 + 0.105 * sin((1 - t) * 1.9), -0.172 + dz - 0.0015 * k])
            P = [(0, -w * 0.36), (L * 0.35, -w * 0.62), (L * 0.70, -w * 0.30), (L * 0.98, w * 0.40), (L * 0.80, w * 0.38), (L * 0.55, w * 0.62), (L * 0.20, w * 0.52), (0, w * 0.36)]
            ms.append(feuille_(P, 0.010, col, T(*o) @ Ry(-16) @ Rz(np.degrees(a))))
    ms.append(sweep(np.array([(0.030, 0.480, -0.150), (0.085, 0.560, -0.180), (0.180, 0.640, -0.190), (0.260, 0.640, -0.200)]), np.array([0.026, 0.026, 0.022, 0.010]), 7, "cloth", TRIM))
    # la traine : trois longues plumes
    tr = []
    for x, L, a in ((0.0, 0.40, 0), (0.045, 0.34, 9)):
        q = [sweep(np.array([(x, 0.420, -0.160), (x * 1.6, 0.300, -0.225), (x * 2.2, 0.420 - L, -0.250)]), np.array([0.010, 0.012, 0.006]), 6, "cloth", MAIN, n=10), ellipsoid((0.030, 0.046, 0.010), (x * 2.2, 0.410 - L, -0.252), 14, 9, "cloth", TRIM), ellipsoid((0.015, 0.024, 0.013), (x * 2.2, 0.408 - L, -0.252), 10, 7, "cloth", LIGHT)]; tr += q + (miroir_x(q) if x else [])
    return ms + miroir_x(ms) + tr


def ailes_cristal():
    """Des eclats de glace en eventail ; aucun ne touche les autres."""
    ms = []
    for k in range(7):
        t = k / 6; a = np.radians(74 - 112 * t); L = 0.42 - 0.20 * t - 0.05 * (k % 2); o = np.array([0.070 + 0.050 * sin(t * PI), 0.520 - 0.075 * t, -0.165]); u = np.array([cos(a) * 0.95, sin(a), -0.26 * cos(a)])
        ms += [eclat_(o + u * 0.030, o + u * L, 0.024 - 0.007 * t, MAIN if k % 2 == 0 else TRIM), eclat_(o + u * (0.05 + L * 0.30) + np.array([0, 0.012, -0.022]), o + u * (L * 0.72) + np.array([0.016, 0.034, -0.030]), 0.011, LIGHT)]
    return ms + miroir_x(ms) + [eclat_((0, 0.400, -0.145), (0, 0.560, -0.160), 0.026, LIGHT), ellipsoid((0.018, 0.018, 0.012), (0, 0.480, -0.180), 10, 7, "cloth", TRIM)]


def cape_etoiles():
    """Une cape a haut col, longue, semee d'etoiles ; elle flotte un peu."""
    n, r = 27, 14; ms = []
    for face in (1, -1):
        V, U = [], []
        for i in range(r):
            t = i / (r - 1); y = 0.596 - 0.470 * t; R_ = 0.120 + 0.150 * t ** 0.9; w = 1.36 + 0.16 * t
            for j in range(n): q = (j / (n - 1) * 2 - 1) * w; pli = 1 + 0.070 * t * cos(q * 6.0); V.append((sin(q) * (R_ + 0.014) * pli, y - 0.030 * t * cos(q * 2.0) + 0.010 * t * cos(q * 6), -cos(q) * (R_ - 0.004) * pli - 0.030 - 0.055 * t - 0.003 * (face < 0))); U.append((q * 0.16, t * 0.47))
        m = Mesh(np.array(V), grid_faces(r, n), uv=np.array(U), mat="cloth"); m.recompute_normals()
        if (m.n[:, 2].mean() < 0) != (face > 0): m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(MAIN if face > 0 else TRIM); ms.append(m)
        if face > 0: bord_ = np.array(V[-n:]); ms.append(sweep(bord_, 0.0065, 6, "cloth", LIGHT))
    a = np.linspace(-1.5, 1.5, 21)
    for h, R, c in ((0.0, 0.128, LIGHT),): ms.append(sweep(np.stack([sin(a) * R, 0.602 + 0.010 * cos(a), -cos(a) * 0.112 - 0.028], 1), 0.013, 7, "cloth", c))
    V = [(sin(q) * (0.126 + 0.040 * k), 0.604 + (0.075 + 0.045 * cos(q)) * k, -cos(q) * (0.112 + 0.045 * k) - 0.028) for k in (0.0, 0.5, 1.0) for q in a]
    for s in (1, -1): m = Mesh(np.array(V) + np.array([0, 0, 0.003 * s]), grid_faces(3, 21), uv=np.zeros((63, 2)), mat="cloth"); m.recompute_normals(); (m.n[:, 2].mean() > 0) != (s > 0) and (setattr(m, "f", m.f[:, ::-1]), setattr(m, "n", -m.n)); m.color(TRIM if s > 0 else MAIN); ms.append(m)
    ms.append(sweep(np.array(V[-21:]), 0.0062, 6, "cloth", LIGHT)); ms += [star_on(s * 0.104, 0.590, 0.050, 0.026, s * 40, LIGHT) for s in (1, -1)]
    return ms + [star_on(sin(q) * (0.120 + 0.150 * t + 0.022), 0.596 - 0.47 * t, -cos(q) * (0.120 + 0.150 * t + 0.020) - 0.034 - 0.055 * t, 0.017 + 0.007 * (k % 2), 180 - np.degrees(q), LIGHT) for k, (q, t) in enumerate(((0.0, 0.30), (0.55, 0.52), (-0.50, 0.62), (0.10, 0.76), (-0.95, 0.40), (0.95, 0.78)))]


def sac_coeur():
    """Un petit sac en coeur, matelasse, avec son fermoir."""
    P = []
    for t in np.linspace(0, 2 * PI, 41)[:-1]: P.append((0.0062 * 16 * sin(t) ** 3, 0.0062 * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))))
    ms = [feuille_(P, 0.070, MAIN, T(0, 0.462, -0.150), 0.020), sweep(np.array([(x * 1.01, y * 1.01 + 0.462, -0.150) for x, y in P + P[:1]]), 0.0065, 6, "cloth", TRIM, caps=False), ellipsoid((0.016, 0.016, 0.010), (0, 0.470, -0.188), 12, 8, "cloth", LIGHT)]
    for s in (1, -1): ms.append(sweep(bezier([(0.046 * s, 0.530, -0.112), (0.066 * s, 0.600, -0.030), (0.070 * s, 0.574, 0.064), (0.075 * s, 0.482, 0.094), (0.093 * s, 0.402, 0.050), (0.050 * s, 0.410, -0.118)], 18), 1.0, 4, "cloth", TRIM, section=[(-0.0115, -0.005), (0.0115, -0.005), (0.0115, 0.005), (-0.0115, 0.005)]))
    return ms


# --- pieces cousues au corps : appelees par avatar.py -------------------------------------------------------------------------------------------------

def hauts(outils):
    """« outils » : ce qui se construit a l'interieur de avatar.tops()."""
    sleeve, neck_hole, seg_dress, garment, ring_, cuff, button = outils; RIG = A.RIG; G = {}
    # la tunique royale : epaules rondes, taille marquee, pans qui tombent aux genoux
    def royal(p):
        d = torso(p, 0.012, 0.36, 0.522, r0=0.088)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0500, 0.0460, 0.0560, 1, 0.188), 0.024); d = smin(d, smax(sd_ellipsoid(p, SH * np.array([s, 1, 1]) + np.array([0.020 * s, -0.004, 0]), (0.060, 0.052, 0.058)), cut_arm(p, s, 0.070), 0.008), 0.012)
        an = np.arctan2(p[:, 0], p[:, 2] / 0.90); rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / 0.90) ** 2); t = np.clip((0.425 - p[:, 1]) / 0.235, 0, 1); R = 0.090 + 0.078 * t ** 0.8 + 0.006 * t * np.cos(an * 8)
        bas = 0.200 + 0.060 * np.exp(-(an / 0.42) ** 2) - 0.022 * np.cos(an * 4) * t
        d = smin(d, np.maximum((rad - R) * 0.80, np.maximum(p[:, 1] - F32(0.432), bas - p[:, 1])).astype(F32), 0.012)
        return neck_hole(p, d, 0.054, 0.598)
    seg = {**seg_dress}; ms = [garment(royal, 2700, segs=seg, power=3.2), ring_(0.424, 0.0965, 0.084, 0.0125, TRIM), ring_(0.594, 0.066, 0.062, 0.0100, LIGHT, 0.0, tilt=-0.008), cuff(1, 0.184, 0.0510, 0.0085, TRIM), cuff(-1, 0.184, 0.0510, 0.0085, TRIM)]
    st = A.star_mesh(0.030, 0.015, 0.018, color=LIGHT); st.transform(T(0, 0.424, 0.090)); ms.append(skin(st, RIG, SEG_TORSO, 4))
    # le plastron et ses boutons, les galons des epaules
    pl = extrude([(-0.034, -0.060), (0.034, -0.060), (0.048, 0.060), (0.0, 0.078), (-0.048, 0.060)], 0.010, "cloth", TRIM, 0.003); pl.transform(T(0, 0.505, 0.0935) @ Rx(-7)); ms.append(skin(pl, RIG, SEG_TORSO, 4)); ms += [button(s * 0.020, y, z, 0.0062, LIGHT) for s in (1, -1) for y, z in ((0.540, 0.0935), (0.505, 0.0995), (0.470, 0.1030))]
    for s in (1, -1):
        a = np.linspace(-1.2, 1.2, 9); e = sweep(np.stack([s * (0.086 + 0.036 * cos(a)), np.full(9, 0.548) - 0.010 * np.abs(a), sin(a) * 0.050], 1), 0.0068, 6, "cloth", LIGHT); ms.append(skin(e, RIG, SEG_TOP, 4))
    G["royal"] = ms
    # la robe en petales : corolle a trois rangs
    def corolle(p):
        d = torso(p, 0.006, 0.40, 0.518, r0=0.086)
        for s in (1, -1): d = smin(d, smax(sd_ellipsoid(p, SH * np.array([s, 1, 1]) + np.array([0.022 * s, -0.012, 0]), (0.052, 0.046, 0.052)), cut_arm(p, s, 0.058), 0.008), 0.014)
        an = np.arctan2(p[:, 0], p[:, 2] / 0.92); rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / 0.92) ** 2); t = np.clip((0.435 - p[:, 1]) / 0.20, 0, 1); d = smin(d, np.maximum((rad - 0.086 - 0.074 * t ** 0.85) * 0.80, np.maximum(p[:, 1] - F32(0.440), F32(0.248) - p[:, 1])).astype(F32), 0.012)
        return neck_hole(p, d, 0.056, 0.592)
    ms = [garment(corolle, 1900, segs=seg_dress, power=3.0), ring_(0.432, 0.0905, 0.079, 0.0095, LIGHT)]
    for rang, (n, y, R, L, w, inc, c) in enumerate(((9, 0.392, 0.106, 0.215, 0.060, 30, MAIN), (9, 0.412, 0.098, 0.165, 0.056, 38, TRIM), (7, 0.430, 0.090, 0.105, 0.048, 46, LIGHT))):
        for k in range(n):
            a = 2 * PI * (k + 0.5 * (rang % 2)) / n; P = [(-w * 0.35, 0), (w * 0.35, 0), (w * 0.85, -L * 0.45), (w * 0.62, -L * 0.84), (0, -L), (-w * 0.62, -L * 0.84), (-w * 0.85, -L * 0.45)]
            f = extrude(P, 0.008, "cloth", c, 0.003); f.v[:, 2] += -0.35 * (f.v[:, 0] ** 2) / w + 0.020 * (f.v[:, 1] / L) ** 2; f.recompute_normals(); f.transform(T(sin(a) * R, y, cos(a) * R * 0.90) @ Ry(np.degrees(a)) @ Rx(-inc)); ms.append(skin(f, RIG, seg_dress, 3.0))
    G["petales"] = ms
    return G


def bottines(pair, botte, sole):
    """Des bottines a talon d'etoile, une petite aile sur chaque cheville."""
    def extra(s):
        a = np.linspace(0, 2 * PI, 15); out = [sweep(np.stack([0.061 * s + sin(a) * 0.0550, np.full(15, 0.148), -0.002 + cos(a) * 0.0550], 1), 0.0074, 6, "cloth", TRIM, caps=False)]
        st = A.star_mesh(0.024, 0.012, 0.014, color=LIGHT); st.transform(T(0.063 * s, 0.112, 0.050) @ Rx(-10)); out.append(st)
        for k, (L, r) in enumerate(((0.070, 40), (0.056, 14), (0.042, -10))): f = extrude([(0, -0.009), (L * 0.6, -0.012), (L, 0.004), (L * 0.55, 0.012), (0, 0.009)], 0.006, "cloth", LIGHT, 0.002); f.transform(T((0.063 + 0.052) * s, 0.105 - 0.010 * k, -0.012) @ Ry(90 - 14 * s) @ Rz(r)); out.append(f)
        return out
    return pair(botte, sole, 620, up=MAIN, sole=LIGHT, extra=extra)


RIGIDES = {"hat_couronne_galaxie": couronne_galaxie, "hat_crete_phenix": crete_phenix, "hat_couronne_cristal": couronne_cristal, "hat_bocal": chapeau_bocal, "hat_canotier_ruban": canotier_ruban,
           "dos_ailes_papillon": ailes_papillon, "dos_ailes_phenix": ailes_phenix, "dos_ailes_cristal": ailes_cristal, "dos_cape_etoiles": cape_etoiles, "dos_sac_coeur": sac_coeur}


def main():
    g = GLB(); stats = {}; off = -np.array([0, 0.625, 0])
    for k, fn in RIGIDES.items():
        ms = join(fn())
        for m in ms:
            if not k.startswith("dos_"): m.translate(*off)
        stats[k] = sum(m.tris() for m in ms); g.node(k, g.mesh(k, ms))
    g.save(os.path.join(OUT, "avatar_galerie.glb")); print(stats)


if __name__ == "__main__":
    main()
