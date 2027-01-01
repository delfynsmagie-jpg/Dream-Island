"""Genere l'ile de depart : relief, sols, riviere, chemins, zones et position de chaque element.

Sorties :
  data/ile.json                    disposition (arbres, rochers, fleurs, lieux) : c'est la sauvegarde "neuve" d'une ile
  data/ile_relief.bin              hauteurs float32 (321 x 321, pas de 0,5 m)
  data/ile_zones.bin               octets de zone (321 x 321) : 0 herbe, 1 sable, 2 chemin, 3 roche, 4 eau, 5 berge
  data/ile_eau.bin                 niveau de l'eau douce, float32 (-100 = sec) ; le jeu en tire surfaces et cascades
  data/ile_courant.bin             courant, deux octets signes par point (x, z)
  data/ile_cote.bin                distance au rivage en decimetres : le joueur ne remodele pas la cote
  assets/models/ile_sol.glb        maillage du sol decoupe en dalles de 32 m
  assets/textures/ile_sols.png     champs de transition sable / chemin / roche / nuance d'herbe
  assets/textures/ile_eau.png      profondeur et distance a la cote
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403

ROOT = os.environ.get("ILE_ROOT", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SIZE, STEP = 160.0, 0.5
N = int(SIZE / STEP) + 1
ax = np.linspace(-SIZE / 2, SIZE / 2, N)
X, Z = np.meshgrid(ax, ax)            # X[ligne z, colonne x]
rng = np.random.default_rng(20261221)


def vnoise(seed, scale, octaves=3):
    """Bruit doux repetable, entre -1 et 1."""
    r = np.random.default_rng(seed); out = np.zeros((N, N)); amp = 1.0; tot = 0.0
    for o in range(octaves):
        s = scale / 2 ** o; n = int(SIZE / s) + 4
        g = r.uniform(-1, 1, (n, n))
        u = (X + SIZE / 2) / s; v = (Z + SIZE / 2) / s
        out += amp * ndi.map_coordinates(g, [v, u], order=3, mode="nearest"); tot += amp; amp *= 0.5
    return out / tot


def seg_field(pts, X=X, Z=Z):
    """Distance a une ligne brisee, et abscisse 0..1 le long de celle-ci."""
    P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    best = np.full(X.shape, 1e9); tt = np.zeros(X.shape)
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]; ab = b - a
        t = np.clip(((X - a[0]) * ab[0] + (Z - a[1]) * ab[1]) / (ab @ ab), 0, 1)
        d = np.hypot(X - a[0] - ab[0] * t, Z - a[1] - ab[1] * t)
        m = d < best; best = np.where(m, d, best); tt = np.where(m, (L[i] + t * (L[i + 1] - L[i])) / L[-1], tt)
    return best, tt


def curve(pts, n=60):
    return bezier([(p[0], 0, p[1]) for p in pts], n)[:, [0, 2]]


ss = smoothstep

# --------------------------------------------------------------------------- lieux
HOUSE = dict(x=-13.0, z=-4.0, rot=22.0)
CAMP = dict(x=19.5, z=3.0)
DOCK = dict(x=-9.0, z=35.5)
BRIDGE = dict(x=8.4, z=0.6, rot=4.0)
LOOKOUT = dict(x=-19.0, z=-33.0)
RIVER = curve([(4.6, -10.5), (8.4, -5.5), (8.6, 1.0), (5.2, 8.0), (0.6, 14.0), (2.2, 22.0), (0.6, 30.0), (-1.2, 38.0), (-1.6, 48.0)], 140)
UPPER = curve([(-3.5, -31.5), (-2.0, -26.5), (2.4, -22.0), (3.6, -17.0)], 40)
POND = (4.4, -11.6)
SPRING = (-3.8, -32.2)
MARE = (54.0, 15.5)                    # etang de la plaine de l'est
BUTTE = (-57.0, 13.0)                  # petite butte de la plaine de l'ouest
PLACES = [(44.0, 6.0, 4.4), (-44.0, 8.0, 3.8)]
AVANT = (74, 26, 38, 132)                 # nombre d'arbres, buissons, rochers et fleurs avant l'agrandissement (version 0.4)
AVANT2 = (126, 44, 58)                    # nombre d'arbres, buissons et rochers avant l'abondance (version 0.8.0)
PATHS = [curve(p, 50) for p in (
    [(-11.2, 0.6), (-8.0, 2.6), (-2.0, 1.6), (4.0, 0.8), (8.4, 0.6), (13.0, 1.0), (17.0, 2.4)],
    [(-9.0, 2.2), (-9.6, 9.0), (-11.6, 17.0), (-10.4, 26.0), (-9.0, 36.0)],
    [(-13.4, 1.4), (-20.0, 1.0), (-26.0, -5.0), (-28.5, -13.0), (-27.0, -21.0), (-22.5, -27.5), (-19.0, -31.5)],
    [(18.0, 3.0), (25.0, 5.2), (33.0, 5.4), (44.0, 6.0)],
    [(44.0, 6.0), (51.0, 3.6), (58.0, 3.0), (65.0, 4.6)],
    [(-21.0, 0.8), (-28.0, 5.0), (-36.0, 7.6), (-44.0, 8.0)],
    [(-44.0, 8.0), (-48.0, 9.0), (-52.0, 12.0), (-56.0, 14.0)],
    [(-44.0, 8.0), (-45.0, 15.0), (-49.0, 21.0), (-50.0, 27.0)],
)]


def build():
    # --- cote
    th = np.arctan2(Z, X); R = np.hypot(X, Z * 1.06)
    coast = 43.5 + 3.2 * np.sin(th * 2 + 0.6) + 2.4 * np.sin(th * 3 - 1.1) + 1.8 * np.sin(th * 5 + 2.0) + 2.2 * vnoise(3, 18)
    d = coast - R                                   # metres vers l'interieur
    # deux grandes plaines, a l'est et a l'ouest : de la place pour les magasins et les maisons
    smax_ = lambda a, b, k: (lambda h: b * (1 - h) + a * h + k * h * (1 - h))(np.clip(0.5 + 0.5 * (a - b) / k, 0, 1))
    for cx, cz, r, sd in ((44.0, 6.0, 30.0, 61), (-44.0, 7.0, 29.0, 62)):
        ta = np.arctan2(Z - cz, X - cx)
        d = smax_(d, r + 1.2 * np.sin(ta * 3 + sd) + 0.8 * np.sin(ta * 5 - sd) + 1.0 * vnoise(sd, 15) - np.hypot(X - cx, (Z - cz) * 1.10), 7.0)
    # anse sableuse au sud (ponton) et a l'est (vue du camp)
    d = d - 5.0 * np.exp(-(((X + 6) / 11) ** 2 + ((Z - 45) / 7) ** 2))
    beach = np.interp(d, [-16, -8, -3, 0, 3.0, 6.5, 10.5, 14], [-3.4, -2.3, -0.85, 0.0, 0.34, 0.72, 1.12, 1.22])
    H = beach + ss(8, 16, d) * (0.26 * vnoise(11, 22, 2) + 0.10 * vnoise(12, 7, 2))
    # --- plateau au nord
    pl = np.minimum.reduce([np.hypot(X + 17, Z + 28) - 13.5, np.hypot(X + 2, Z + 31) - 13.0, np.hypot(X - 13, Z + 29) - 11.5, np.hypot(X - 23, Z + 24) - 7.0])
    pl = ndi.gaussian_filter(pl, 3) + 0.9 * vnoise(21, 9, 2)
    up = ss(1.25, -0.55, pl)
    # deux marches rocheuses sur le bord, plus vivant qu'une falaise droite
    step2 = ss(3.4, 2.0, pl + 0.8 * vnoise(22, 6, 2)) * 0.62
    top = 5.05 + 0.30 * vnoise(23, 16, 2)
    H = np.where(True, H + step2 * (1 - up) * ss(6, 11, d), H)
    H = H * (1 - up) + np.maximum(H, top) * up
    # falaise nord tombant dans la mer : le plateau garde sa hauteur pres de la cote
    sea = ss(2.0, -2.0, d)
    H = H * (1 - sea) + np.minimum(H, beach) * sea
    # --- rampe vers le plateau
    ramp = PATHS[2]; dr, tr = seg_field(ramp)
    hr = np.interp(tr, [0, 0.44, 0.80, 1.0], [1.2, 1.3, 5.0, 5.05])
    w = ss(4.2, 1.9, dr) * ss(0.36, 0.46, tr)
    H = H * (1 - w) + hr * w
    # --- petite butte a l'ouest, avec sa rampe
    bt = np.hypot(X - BUTTE[0], (Z - BUTTE[1]) * 1.1) - 6.4 + 0.7 * vnoise(24, 6, 2); ub_ = ss(0.62, -0.42, bt); H = H * (1 - ub_) + (3.15 + 0.10 * vnoise(25, 9, 2)) * ub_
    dr, tr = seg_field(PATHS[6]); w = ss(3.0, 1.35, dr) * ss(0.20, 0.30, tr); H = H * (1 - w) + np.interp(tr, [0, 0.24, 0.72, 1.0], [1.24, 1.24, 3.12, 3.15]) * w
    w = ss(9.5, 6.0, np.hypot(X - MARE[0], Z - MARE[1])); H = H * (1 - w) + 1.25 * w
    for cx, cz, r in PLACES: w = ss(r + 5.5, r + 1.0, np.hypot(X - cx, Z - cz)); H = H * (1 - w) + 1.25 * w
    # --- replats : maison, camp, clairieres
    for (cx, cz, r0, r1, h) in ((HOUSE["x"], HOUSE["z"], 6.0, 9.5, 1.28), (CAMP["x"], CAMP["z"], 5.0, 8.0, 1.24), (LOOKOUT["x"], LOOKOUT["z"], 3.5, 6.0, 5.15), (BRIDGE["x"] - 4.2, BRIDGE["z"], 1.6, 3.6, 1.26), (BRIDGE["x"] + 4.2, BRIDGE["z"], 1.6, 3.6, 1.26)):
        w = ss(r1, r0, np.hypot(X - cx, Z - cz)); H = H * (1 - w) + h * w
    # --- eau douce : bassin, riviere, source
    dp = np.hypot((X - POND[0]) / 1.12, Z - POND[1]) - 4.9 + 0.5 * vnoise(31, 5, 2)
    drv, trv = seg_field(RIVER)
    width = np.interp(trv, [0, 0.1, 0.55, 0.8, 1], [1.5, 1.35, 1.45, 2.1, 3.6]) + 0.16 * vnoise(32, 4, 2)
    level = np.interp(trv, [0, 0.08, 0.60, 0.74, 1.0], [0.78, 0.78, 0.62, 0.02, 0.0])
    rv = drv - width
    dm = np.hypot((X - MARE[0]) / 1.15, Z - MARE[1]) - 3.7 + 0.5 * vnoise(34, 5, 2)
    smin_ = lambda a, b, k: (lambda h: b * (1 - h) + a * h - k * h * (1 - h))(np.clip(0.5 + 0.5 * (b - a) / k, 0, 1))
    # levre de la cascade : la ou le ruisseau du plateau atteint le bord ; le bassin s'avance jusqu'au pied
    kl = max(i for i in range(len(UPPER)) if sample(pl, *UPPER[i])[0] < -0.10); LIP = UPPER[kl]; dv = UPPER[kl] - UPPER[kl - 3]; dv = dv / np.linalg.norm(dv)
    al = (X - LIP[0]) * dv[0] + (Z - LIP[1]) * dv[1]; la = np.abs((X - LIP[0]) * -dv[1] + (Z - LIP[1]) * dv[0]); FOOT = LIP + dv * 2.3
    dq = np.hypot(X - FOOT[0], Z - FOOT[1]) - 2.1 + 0.25 * vnoise(35, 3, 2)
    fresh = np.minimum(smin_(smin_(dp, dq, 2.2), rv, 1.8), dm)
    lvl = np.where(dm < 6, 0.80, np.where(np.minimum(dp, dq) < rv, 0.78, level))
    bed = lvl - 0.22 - 0.42 * ss(0.0, -1.5, fresh)
    bank = ss(1.5, 0.0, fresh) * np.where(dq < 3, ss(0.5, 1.5, pl), 1.0)
    H = np.where(fresh < 0, np.minimum(H, bed), H * (1 - bank) + np.minimum(H, lvl + 0.10 + 0.35 * np.clip(fresh, 0, 1.5) / 1.5 * 1.2) * bank)
    du, tu = seg_field(UPPER); ds = np.hypot(X - SPRING[0], Z - SPRING[1]) - 3.0 + 0.4 * vnoise(33, 4, 2)
    upf = np.minimum(du - 1.05, ds); lu = 4.88
    ub = ss(1.2, 0.0, upf); inup = pl < 0.4
    H = np.where(inup & (upf < 0), np.minimum(H, lu - 0.20 - 0.35 * ss(0, -1.2, upf)), np.where(inup, H * (1 - ub) + np.minimum(H, lu + 0.10 + 0.4 * np.clip(upf, 0, 1.2)) * ub, H))
    # epaules de roche de part et d'autre de la levre, lit bien creuse, puis une chute franche
    w = ss(-3.4, -1.8, al) * ss(0.40, -0.05, al) * ss(3.1, 2.2, la) * ss(0.95, 1.45, la); H = H * (1 - w) + np.maximum(H, 5.16) * w
    w = ss(-2.6, -1.4, al) * ss(0.30, 0.05, al) * ss(1.45, 0.95, la); H = H * (1 - w) + np.minimum(H, 4.46) * w
    w = ss(0.02, 0.20, al) * ss(2.4, 1.5, la) * (al < 3.2); H = np.minimum(H, H * (1 - w) + np.maximum(4.7 - 3.9 * al, 0.2) * w)
    H = ndi.gaussian_filter(H, 0.9)
    water = (fresh < 0) | (inup & (upf < 0)) | (H < -0.02)
    # --- champs de sol (0,5 = frontiere, variation de 1 par 2 m)
    pd = np.minimum.reduce([seg_field(p)[0] for p in PATHS]) - 0.72
    pd = np.minimum(pd, np.hypot(X - CAMP["x"], Z - CAMP["z"]) - 3.1)
    pd = np.minimum(pd, np.hypot((X + 11.9) / 1.35, Z - 0.35) - 1.35)      # petite cour devant la maison
    pd = np.minimum(pd, np.hypot(X - LOOKOUT["x"], Z - LOOKOUT["z"]) - 2.2)
    for cx, cz, r in PLACES: pd = np.minimum(pd, np.hypot(X - cx, Z - cz) - r)
    pd = np.where(np.abs(X - BRIDGE["x"]) < 2.3, np.where(np.abs(Z - BRIDGE["z"]) < 1.6, 1.0, pd), pd)
    gy, gx = np.gradient(H, STEP); slope = np.hypot(gx, gy)
    sand = 7.6 - d + 1.4 * vnoise(41, 8, 2)
    sand = np.where(H > 2.4, -3, sand)
    sand = np.maximum(sand, np.where(inup, -3, (0.34 - np.clip(fresh, 0, 2)) * 1.6 - 0.1))   # liseret de galets au bord de l'eau douce
    sand = np.where(inup, np.maximum(sand, (0.22 - np.clip(upf, 0, 2)) * 1.6 - 0.1), sand)      # lit de sable et de galets
    rock = (slope - 1.02) * 2.4
    enc = lambda f: np.clip(0.5 + f / 4.0, 0, 1)
    tone = 0.5 + 0.5 * (0.6 * vnoise(51, 14, 2) + 0.4 * vnoise(52, 5, 2))
    zones = np.zeros((N, N), np.uint8)
    zones[sand > 0] = 1; zones[pd < 0] = 2; zones[rock > 0] = 3; zones[(fresh < 0.7) & (fresh >= 0)] = 5; zones[water] = 4
    # --- niveau et courant de l'eau douce, point par point
    eau = np.full((N, N), -100.0); m = (fresh < 0.02) & (H < lvl - 0.03); eau[m] = lvl[m]; m2 = inup & (upf < 0.10) & (H < lu - 0.03) & (H > lu - 0.80) & (al < 0.16); eau[m2] = lu
    eau[(eau > -50) & (eau < 0.015)] = -100.0                                    # l'embouchure appartient a la mer
    def along(pts, f, width, speed):
        P = np.asarray(pts); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); k = np.clip((f[1] * (len(P) - 1)).round().astype(int), 0, len(P) - 1)
        v = speed * np.clip(1 - (f[0] / (width + 0.35)) ** 2, 0.12, 1); return T[k, 0] * v, T[k, 1] * v
    fx, fz = along(RIVER, (drv, trv), width, 0.95); ux, uz = along(UPPER, (du, tu), np.full_like(du, 1.2), 0.95)
    # bassin : l'eau s'ecarte du pied de la cascade puis file vers la riviere
    foot = FOOT - dv * 0.6; ax_, az_ = X - foot[0], Z - foot[1]; rr = np.hypot(ax_, az_) + 1e-6; out_ = np.exp(-rr / 3.0) * 0.8
    qx, qz = RIVER[6][0] - X, RIVER[6][1] - Z; rq = np.hypot(qx, qz) + 1e-6; pull = 0.30 * np.exp(-rq / 6.0) + 0.05
    px, pz = ax_ / rr * out_ + qx / rq * pull, az_ / rr * out_ + qz / rq * pull; inb = ss(1.2, -1.2, dp) * ss(1.8, -0.6, dp - rv + 1.0)
    cx_, cz_ = fx * (1 - inb) + px * inb, fz * (1 - inb) + pz * inb
    cx_, cz_ = np.where(dm < 3, 0, cx_), np.where(dm < 3, 0, cz_)
    calm = ss(0.6, -1.4, ds); cx_, cz_ = np.where(eau > 2, ux * (1 - calm), cx_), np.where(eau > 2, uz * (1 - calm), cz_)
    courant = np.stack([ndi.gaussian_filter(cx_, 1.2), ndi.gaussian_filter(cz_, 1.2)], -1)
    return dict(H=H, d=d, pl=pl, fresh=fresh, upf=np.where(inup, upf, 9), pd=pd, sand=sand, rock=rock, slope=slope, zones=zones, enc=enc, tone=tone, water=water, lvl=lvl, eau=eau, courant=courant, foot=foot, dv=dv)


# --------------------------------------------------------------------------- l'agrandissement de la 0.25
PLAINES = [(-46.5, -21.5, 26.0, 19.5, 81), (46.5, -22.5, 26.5, 19.5, 82)]      # deux plaines au nord : centre, demi-axes, graine du contour
CHENAUX = [(-61.0, -57.0, 24.6), (61.0, -58.0, 24.4), (3.0, -68.0, 26.0)]      # les ilots d'en face : la cote s'arrete a cette distance, les bateaux passent
INTACT = 6.8                              # a cette distance de l'ancien rivage, plus rien ne bouge : c'est la que commence ce que le joueur a pu remodeler


def grandir(g):
    """Deux plaines de plus, au nord-ouest et au nord-est, gagnees sur la mer. Tout ce qui etait a plus de sept metres de l'ancien rivage
    garde sa hauteur au bit pres : les falaises, les chemins, les maisons et les retouches des parties commencees restent exactement en place."""
    H0, d0 = g["H"], g["d"]; d = d0.copy(); smax_ = lambda a, b, k: (lambda h: b * (1 - h) + a * h + k * h * (1 - h))(np.clip(0.5 + 0.5 * (a - b) / k, 0, 1))
    for cx, cz, rx, rz, sd in PLAINES:
        a = np.arctan2((Z - cz) / rz, (X - cx) / rx); q = np.hypot((X - cx) / rx, (Z - cz) / rz); m = (rx + rz) / 2
        lobe = (1 - q) * m * (0.62 + 0.38 * np.clip(q, 0, 1)) + 0.9 * np.sin(a * 3 + sd) + 0.6 * np.sin(a * 5 - sd) + 0.9 * vnoise(sd, 14)
        for ix, iz, r in CHENAUX: lobe = -smax_(-lobe, r - np.hypot(X - ix, Z - iz), 5.0)
        d = np.where(lobe > d - 9, smax_(lobe, d, 7.0), d)
    d = np.maximum(d, d0); neuf = d > d0 + 0.02
    w = ss(INTACT, INTACT - 3.2, d0) * neuf                                          # 0 : comme avant ; 1 : tout neuf
    beach = np.interp(d, [-16, -8, -3, 0, 3.0, 6.5, 10.5, 14], [-3.4, -2.3, -0.85, 0.0, 0.34, 0.72, 1.12, 1.22])
    plaine = beach + ss(8, 16, d) * (0.20 * vnoise(83, 20, 2) + 0.07 * vnoise(84, 7, 2))
    H = H0 * (1 - w) + np.maximum(H0, plaine) * w
    lisse = ndi.gaussian_filter(H, 1.1); H = np.where(w > 0, H * (1 - w) + np.where(H0 > plaine + 0.35, H, lisse) * w, H0)
    gy, gx = np.gradient(H, STEP); slope = np.where(neuf, np.hypot(gx, gy), g["slope"])
    # le sol : l'ancienne plage devient de l'herbe, la nouvelle fait le tour
    sable = 6.3 - d + 1.3 * vnoise(41, 8, 2) - 4.5 * ss(8.0, 3.0, g["pl"]) * ss(1.6, 4.2, d); sable = np.where(H > 2.4, -3, sable)      # au pied des falaises, l'herbe
    v = ss(0.0, 1.4, d - d0) * (g["fresh"] > 2.5) * (g["upf"] > 2.5); sand = np.where(neuf, g["sand"] * (1 - v) + np.minimum(g["sand"], sable) * v, g["sand"]); sand = np.where((d0 < 1.0) & neuf, sable, sand)
    roche = (slope - 1.02) * 2.4; rock = np.where(w > 0.5, roche, g["rock"])
    zones = g["zones"].copy(); ici = neuf & (g["zones"] != 2) & (g["zones"] != 5) & (g["fresh"] > 0.7) & (g["upf"] > 0.7)
    z_ = np.zeros_like(zones); z_[sand > 0] = 1; z_[rock > 0] = 3; z_[H < -0.02] = 4; zones[ici] = z_[ici]
    water = np.where(ici, H < -0.02, g["water"]); fixe = ~(w > 0); assert (H[fixe] == H0[fixe]).all() and (d0[w > 0] < INTACT).all()
    out = dict(g); out.update(H=H, d=d, sand=sand, rock=rock, slope=slope, zones=zones, water=water, neuf=neuf, d0=d0); return out


# --------------------------------------------------------------------------- l'agrandissement de la 0.27
CADRE = 224.0                             # le nouveau cadre : 64 points de plus de chaque cote ; le milieu de la carte n'a pas bouge
AJOUT = [(-33.0, -46.0, 47.0, 27.5, 91), (37.0, -47.0, 46.0, 27.0, 92), (67.0, -8.0, 27.0, 37.0, 93), (-67.0, -6.0, 27.0, 35.0, 94)]      # la prairie du nord, en deux morceaux, puis une bande a l'est et une a l'ouest
LARGES = [(-66.0, -93.0, 24.0), (66.0, -94.0, 24.0), (2.0, -98.5, 24.5), (-57.0, 62.0, 25.0), (58.0, 61.0, 25.0)]                     # les ilots : la cote s'arrete a cette distance, les bateaux passent
LAC = (-31.0, -57.5, 7.6, 5.4)           # le lac du nord : centre, demi-axes


def cadrer(g, size=CADRE):
    """La meme ile, au milieu d'une mer plus large. Chaque point garde sa place dans le monde et sa hauteur au bit pres ; les fonctions de ce
    fichier travaillent ensuite sur le nouveau cadre."""
    global SIZE, N, ax, X, Z
    bord = SIZE / 2; n1 = int(size / STEP) + 1; k = (n1 - N) // 2; SIZE, N = size, n1; ax = np.linspace(-SIZE / 2, SIZE / 2, N); X, Z = np.meshgrid(ax, ax)
    loin = np.hypot(np.maximum(np.abs(X) - bord, 0), np.maximum(np.abs(Z) - bord, 0)); P = lambda F: np.pad(F, k, mode="edge"); hors = loin > 0
    d = P(g["d"]) - loin; beach = np.interp(d, [-16, -8, -3, 0], [-3.4, -2.3, -0.85, 0.0]); H = np.where(hors, np.minimum(P(g["H"]), beach), P(g["H"])); assert H[hors].max() < -1.0
    gy, gx = np.gradient(H, STEP); out = dict(g)
    out.update(H=H, d=d, pl=P(g["pl"]) + loin, fresh=P(g["fresh"]) + loin, upf=P(g["upf"]) + loin, pd=P(g["pd"]) + loin, sand=P(g["sand"]) + loin, rock=np.where(hors, -3.0, P(g["rock"])), slope=np.where(hors, np.hypot(gx, gy), P(g["slope"])),
               zones=np.where(hors, 4, P(g["zones"])).astype(np.uint8), tone=P(g["tone"]), water=P(g["water"]) | hors, eau=np.where(hors, -100.0, P(g["eau"])), lvl=P(g["lvl"]), courant=np.pad(g["courant"], ((k, k), (k, k), (0, 0))), neuf=np.zeros_like(hors), d0=d.copy())
    return out


def etendre(g):
    """Une grande prairie au nord, derriere la falaise, et une bande de terre de plus a l'est et a l'ouest. La regle est la meme que dans la 0.25 :
    au-dela de sept metres de l'ancien rivage, rien ne bouge."""
    H0, d0 = g["H"], g["d"]; d = d0.copy(); smax_ = lambda a, b, k: (lambda h: b * (1 - h) + a * h + k * h * (1 - h))(np.clip(0.5 + 0.5 * (a - b) / k, 0, 1))
    for cx, cz, rx, rz, sd in AJOUT:
        a = np.arctan2((Z - cz) / rz, (X - cx) / rx); q = np.hypot((X - cx) / rx, (Z - cz) / rz); m = (rx + rz) / 2
        lobe = (1 - q) * m * (0.62 + 0.38 * np.clip(q, 0, 1)) + 1.3 * np.sin(a * 3 + sd) + 0.9 * np.sin(a * 5 - sd) + 0.7 * np.sin(a * 8 + 2 * sd) + 1.1 * vnoise(sd, 14)
        for ix, iz, r in LARGES: lobe = -smax_(-lobe, r - np.hypot(X - ix, Z - iz), 5.0)
        lobe = lobe - 34.0 * ss(-6.0, 26.0, Z)                                  # la cote sud, avec ses ports, garde exactement sa ligne
        d = np.where(lobe > d - 9, smax_(lobe, d, 7.0), d)
    d = np.maximum(d, d0); neuf = d > d0 + 0.02; w = ss(INTACT, INTACT - 3.2, d0) * neuf
    beach = np.interp(d, [-16, -8, -3, 0, 3.0, 6.5, 10.5, 14], [-3.4, -2.3, -0.85, 0.0, 0.34, 0.72, 1.12, 1.22])
    plaine = beach + ss(8, 16, d) * (0.20 * vnoise(95, 22, 2) + 0.07 * vnoise(96, 7, 2)); H = H0 * (1 - w) + np.maximum(H0, plaine) * w
    lisse = ndi.gaussian_filter(H, 1.1); H = np.where(w > 0, H * (1 - w) + np.where(H0 > plaine + 0.35, H, lisse) * w, H0)
    # le lac du nord : des bords doux, une plage de galets, pas de courant
    lx, lz, la, lb = LAC; dm = (np.hypot((X - lx) / la, (Z - lz) / lb) - 1) * (la + lb) / 2 * 0.94 + 0.8 * vnoise(97, 6, 2); pres = dm < 4.0; assert (w[pres] > 0.999).all(), "le lac touche l'ancienne ile"
    bw = ss(3.2, 0.4, dm); H = H * (1 - bw) + np.minimum(H, 0.90 + 0.35 * np.clip(dm, 0, 1.5) / 1.5 * 1.2) * bw; H = np.where(dm < 0, np.minimum(H, 0.80 - 0.22 - 0.46 * ss(0.0, -1.8, dm)), H); H = np.where(pres, ndi.gaussian_filter(H, 0.9), H)
    fresh = np.minimum(g["fresh"], dm); eau = np.where((dm < 0.02) & (H < 0.77), 0.80, g["eau"])
    gy, gx = np.gradient(H, STEP); slope = np.where(neuf, np.hypot(gx, gy), g["slope"])
    sable = 6.3 - d + 1.3 * vnoise(98, 8, 2) - 4.5 * ss(8.0, 3.0, g["pl"]) * ss(1.6, 4.2, d); sable = np.where(H > 2.4, -3, sable); sable = np.where(pres, np.maximum(sable, (0.34 - np.clip(dm, 0, 2)) * 1.6 - 0.1), sable)
    v = ss(0.0, 1.4, d - d0) * (g["fresh"] > 2.5) * (g["upf"] > 2.5); sand = np.where(neuf, g["sand"] * (1 - v) + np.minimum(g["sand"], sable) * v, g["sand"]); sand = np.where((d0 < 1.0) & neuf, sable, sand)
    roche = (slope - 1.02) * 2.4; rock = np.where(w > 0.5, roche, g["rock"]); tone = np.where(d0 < 4, 0.5 + 0.5 * (0.6 * vnoise(51, 14, 2) + 0.4 * vnoise(52, 5, 2)), g["tone"]); f_ = ss(4, 8, d0); tone = tone * (1 - f_) + g["tone"] * f_
    zones = g["zones"].copy(); ici = neuf & (g["zones"] != 2) & (g["zones"] != 5) & (g["fresh"] > 0.7) & (g["upf"] > 0.7)
    z_ = np.zeros_like(zones); z_[sand > 0] = 1; z_[rock > 0] = 3; z_[(dm < 0.7) & (dm >= 0)] = 5; z_[(H < -0.02) | (dm < 0)] = 4; zones[ici] = z_[ici]
    water = np.where(ici, (H < -0.02) | (dm < 0), g["water"]); fixe = ~(w > 0); assert (H[fixe] == H0[fixe]).all() and (d0[w > 0] < INTACT).all()
    terre = lambda F: (F > 0).sum() * STEP * STEP; print("terre : %.0f m2 avant, %.0f m2 maintenant" % (terre(d0), terre(d)))
    out = dict(g); out.update(H=H, d=d, sand=sand, rock=rock, slope=slope, zones=zones, water=water, neuf=neuf, d0=d0, fresh=fresh, eau=eau, tone=tone, lac=dm); return out


def save_water(g, stem="data/ile"):
    if stem == "data/ile": (np.clip(g["d"], 0, 25.5) * 10).round().astype(np.uint8).tofile(os.path.join(ROOT, stem + "_cote.bin"))
    g["eau"].astype("<f4").tofile(os.path.join(ROOT, stem + "_eau.bin")); (np.clip(g["courant"], -1, 1) * 127).round().astype(np.int8).tofile(os.path.join(ROOT, stem + "_courant.bin"))


def sample(F, x, z):
    u = (np.asarray(x) + SIZE / 2) / STEP; v = (np.asarray(z) + SIZE / 2) / STEP
    return ndi.map_coordinates(F, [np.atleast_1d(v), np.atleast_1d(u)], order=1, mode="nearest")


def save_textures(g, sols="ile_sols", eau="ile_eau"):
    px = int(round(SIZE * 4)); up = lambda F: ndi.zoom(F, (px / N, px / N), order=1)
    tex = np.stack([up(g["enc"](g["sand"])), up(g["enc"](-g["pd"])), up(g["enc"](g["rock"])), up(g["tone"])], -1)
    Image.fromarray((np.clip(tex, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(ROOT, "assets/textures/%s.png" % sols))
    # eau de mer : R = profondeur (0..3 m), G = distance a la cote (0..8 m)
    depth = np.clip(-g["H"], 0, 3) / 3
    inside = g["H"] < 0
    dist = ndi.distance_transform_edt(inside) * STEP
    w = np.stack([up(depth), up(np.clip(dist, 0, 8) / 8), up(np.clip(dist, 0, 30) / 30)], -1)
    Image.fromarray((np.clip(w, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(ROOT, "assets/textures/%s.png" % eau))


def dalles(g, target=36000, big=5):
    """Le sol, decoupe en dalles de 32 m : {nom: maillage}."""
    import fast_simplification
    H, d = g["H"], g["d"]
    keep = d > -15
    idx = np.arange(N * N).reshape(N, N)
    a, b, c, e = idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]
    k = keep[:-1, :-1] & keep[:-1, 1:] & keep[1:, 1:] & keep[1:, :-1]
    F = np.concatenate([np.stack([a[k], e[k], c[k]], 1), np.stack([a[k], c[k], b[k]], 1)])
    V = np.stack([X.ravel(), H.ravel(), Z.ravel()], 1).astype(F32)
    used = np.unique(F); remap = np.full(N * N, -1); remap[used] = np.arange(len(used))
    V, F = V[used], remap[F]
    v, f = fast_simplification.simplify(V, F.astype(np.int32), target_count=target, agg=3.0)
    v = np.asarray(v, F32); f = np.asarray(f)
    v[:, 1] = sample(H, v[:, 0], v[:, 2])
    gy, gx = np.gradient(ndi.gaussian_filter(H, 0.8), STEP)
    n = np.stack([-sample(gx, v[:, 0], v[:, 2]), np.ones(len(v)), -sample(gy, v[:, 0], v[:, 2])], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    # occlusion large : creux plus sombres
    big = ndi.gaussian_filter(H, big); occ = np.clip(1 - np.clip(sample(big, v[:, 0], v[:, 2]) - v[:, 1], 0, 1.2) * 0.42, 0.45, 1)
    uv = np.stack([v[:, 0] / SIZE + 0.5, v[:, 2] / SIZE + 0.5], 1)
    fc = v[f].mean(1); cell = np.floor((fc[:, [0, 2]] + SIZE / 2) / 32).astype(int); out = {}
    for key in np.unique(cell, axis=0):
        m = (cell == key).all(1); ff = f[m]; u, inv = np.unique(ff, return_inverse=True)
        col = np.ones((len(u), 4), F32); col[:, 3] = occ[u]
        out["dalle_%d_%d" % tuple(key)] = Mesh(v[u], inv.reshape(-1, 3), n[u], uv[u], col, "sol")
    return out


def ground_mesh(g, name="ile_sol", target=36000):
    out = dalles(g, target); st = save_static(os.path.join(ROOT, "assets/models/%s.glb" % name), out)
    print("sol :", sum(st.values()), "triangles,", len(st), "dalles")


def scatter(g, waterfall):
    """Garde la disposition d'origine (ile_base.json) la ou elle tient encore, puis peuple les nouvelles plaines.
    Un element retire garde sa place dans la liste (t = « - ») : les parties deja commencees restent d'accord avec l'ile."""
    base = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ile_base.json"))); placed = []; gone = {"t": "-"}

    def free(x, z, r):
        return all((x - a) ** 2 + (z - b) ** 2 > (r + c) ** 2 for a, b, c in placed)

    def val(k, x, z): return float(sample(g[k], x, z)[0])

    def ok_ground(x, z, path=1.2, water=1.6, slope=0.45):
        return val("slope", x, z) < slope and val("pd", x, z) > path and val("fresh", x, z) > water and val("upf", x, z) > water * 0.7
    for x, z, r in [(HOUSE["x"], HOUSE["z"], 5.6), (CAMP["x"], CAMP["z"], 5.2), (LOOKOUT["x"], LOOKOUT["z"], 3.4), (DOCK["x"], DOCK["z"], 3.0), (BRIDGE["x"], BRIDGE["z"], 4.0), (MARE[0], MARE[1], 5.4)] + [(x, z, r + 1.2) for x, z, r in PLACES]:
        placed.append((x, z, r))
    trees = []
    for t in base["arbres"]:
        x, z = t["x"], t["z"]; dry = val("H", x, z) > 0.35 and val("slope", x, z) < 0.8 and val("pd", x, z) > 0.45 and val("fresh", x, z) > 0.9 and val("upf", x, z) > 0.6 and all(np.hypot(x - a, z - b) > r for a, b, r in PLACES)
        good = dry and (val("sand", x, z) > 0.3) == (t["t"] == "palmier"); trees.append(t if good else gone)
        if good: placed.append((x, z, 1.6))

    def tree(kind, x, z, s=1.0, r=1.55):
        placed.append((x, z, r)); trees.append(dict(t=kind, x=round(x, 2), z=round(z, 2), r=round(float(rng.uniform(0, 360)), 0), s=round(float(s), 2)))

    def zone(kinds, n, cx, cz, rx, rz, gap, cond=lambda x, z: True, smin_=0.86, smax_=1.14, tries=1400, **kw):
        c = 0
        for _ in range(tries):
            if c >= n: break
            a = rng.uniform(0, 2 * np.pi); q = np.sqrt(rng.uniform()); x, z = cx + np.cos(a) * rx * q, cz + np.sin(a) * rz * q
            if not cond(x, z) or not ok_ground(x, z, **kw) or not free(x, z, gap): continue
            tree(kinds[int(rng.integers(len(kinds)))], x, z, rng.uniform(smin_, smax_), gap); c += 1
        return c
    low = lambda x, z: 0.95 < val("H", x, z) < 2.0 and val("sand", x, z) < -1.0
    high = lambda x, z: val("H", x, z) > 4.6 and val("d", x, z) > 4
    new = lambda x, z: abs(x) > 33 and z > -20
    rim = lambda x, z: low(x, z) and new(x, z) and 8.8 < val("d", x, z) < 13.5          # lisiere : le coeur des plaines reste libre
    zone(["cerisier", "pommier", "pommier", "sapin"], 17, 48, 6, 26, 26, 2.1, rim)
    zone(["sapin", "pommier", "cerisier"], 15, -48, 8, 24, 24, 2.1, rim)
    zone(["cerisier"], 5, 36, 14, 5, 5, 2.2, low); zone(["pommier"], 4, -37, 17, 5, 5, 2.2, low); zone(["sapin"], 2, -57, 15, 4, 4, 1.8, lambda x, z: 2.8 < val("H", x, z) < 3.6)
    beach = lambda x, z: 0.45 < val("H", x, z) < 1.05 and val("sand", x, z) > 0.8 and z > -16
    zone(["palmier"], 15, 0, 6, 72, 46, 3.6, lambda x, z: beach(x, z) and abs(x) > 24, 0.9, 1.15, 9000)
    # rochers
    rocks = []; fx, fz = waterfall[0], waterfall[2]
    for i, (dx, dz) in enumerate(((-2.35, 0.9), (2.7, 1.1), (-3.0, 2.6), (3.4, 2.9))): base["rochers"][i - 4].update(x=round(fx + dx, 2), z=round(fz + dz, 2))      # ils encadrent la cascade
    for t in base["rochers"]:
        x, z = t["x"], t["z"]; shore_ = np.hypot(x, z * 1.06) > 37 and z > -20 and val("H", x, z) > 0.9; ok = not shore_ and val("pd", x, z) > 0.7 and val("fresh", x, z) > 0.3; rocks.append(t if ok else gone)
        if ok: placed.append((x, z, 0.75 * t["s"]))
    c = 0
    for _ in range(6000):
        if c >= 20: break
        x, z = rng.uniform(-70, 70), rng.uniform(-30, 46); hh = val("H", x, z); dd = val("d", x, z)
        if not new(x, z) or not (-0.6 < hh < 0.25 and -4 < dd < 1.0 or low(x, z) and rng.uniform() < 0.03) or not free(x, z, 0.8) or val("fresh", x, z) < 1.2 or val("pd", x, z) < 1.4: continue
        s = rng.uniform(0.6, 1.4) if hh < 0.5 else rng.uniform(0.5, 0.9); c += 1
        rocks.append(dict(t="rocher%d" % rng.integers(1, 4), x=round(float(x), 2), z=round(float(z), 2), r=round(float(rng.uniform(0, 360))), s=round(float(s), 2))); placed.append((x, z, 0.75 * s))
    # buissons
    bushes = []
    for t in base["buissons"]:
        ok = val("pd", t["x"], t["z"]) > 0.5 and val("fresh", t["x"], t["z"]) > 0.6 and val("sand", t["x"], t["z"]) < 0; bushes.append(t if ok else gone)
        if ok: placed.append((t["x"], t["z"], 0.9))
    c = 0
    for _ in range(5000):
        if c >= 18: break
        x, z = rng.uniform(-68, 68), rng.uniform(-18, 32)
        if not new(x, z) or not low(x, z) or not ok_ground(x, z, 0.9, 1.0) or not free(x, z, 0.95) or min(np.hypot(x - a, z - b) for a, b, _r in PLACES) < 11: continue
        c += 1; bushes.append(dict(t=["buisson", "buisson_fleuri", "buisson_baies"][int(rng.integers(3))], x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(rng.uniform(0.85, 1.2)), 2))); placed.append((x, z, 0.9))
    # fleurs a cueillir : massifs
    kinds = ["tulipe", "cosmos", "jacinthe", "marguerite"]
    flowers = [f if val("pd", f["x"], f["z"]) > 0.25 and val("fresh", f["x"], f["z"]) > 0.5 and val("sand", f["x"], f["z"]) < -0.2 else gone for f in base["fleurs"]]
    for bx, bz, r, k in ((38.0, -3.0, 1.9, "tulipe"), (48.0, 11.5, 1.8, "marguerite"), (61.0, 9.0, 1.8, "jacinthe"), (47.0, 18.0, 2.0, "cosmos"), (-37.5, 1.5, 1.9, "cosmos"), (-50.5, 2.5, 2.0, "marguerite"), (-41.0, 21.0, 1.9, "tulipe"), (-55.5, 17.5, 1.7, "jacinthe")):
        c = 0
        for _ in range(200):
            if c >= int(4 + r * 3): break
            a = rng.uniform(0, 2 * np.pi); q = np.sqrt(rng.uniform()) * r; x, z = bx + np.cos(a) * q, bz + np.sin(a) * q
            if not ok_ground(x, z, 0.35, 0.7, 0.5) or val("sand", x, z) > -0.4 or any(f["t"] != "-" and (x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.42 ** 2 for f in flowers) or not free(x, z, 0.1): continue
            kk = k if rng.uniform() < 0.86 else kinds[int(rng.integers(4))]
            flowers.append(dict(t=kk, c=int(rng.integers(4)), x=round(float(x), 2), z=round(float(z), 2))); c += 1
    # champignons
    mush = list(base["champignons"]); firs = [t for t in trees if t["t"] == "sapin" and abs(t["x"]) > 33]
    for t in firs[:6]:
        for _ in range(20):
            a = rng.uniform(0, 2 * np.pi); x, z = t["x"] + np.cos(a) * 1.0, t["z"] + np.sin(a) * 1.0
            if ok_ground(x, z, 0.5, 0.8): mush.append(dict(x=round(float(x), 2), z=round(float(z), 2))); break
    # points d'apparition sur la plage (coquillages, etoiles de mer, bois flotte) : tout le tour de l'ile
    shore = []
    for _ in range(26000):
        if len(shore) >= 84: break
        x, z = rng.uniform(-74, 74), rng.uniform(-40, 52)
        if not (0.05 < val("H", x, z) < 0.55 and val("sand", x, z) > 1.2 and val("slope", x, z) < 0.35) or val("fresh", x, z) < 0.8 or not free(x, z, 0.45): continue
        if any((x - s[0]) ** 2 + (z - s[1]) ** 2 < 9 for s in shore): continue
        shore.append([round(float(x), 2), round(float(z), 2)])
    # branches et cailloux dans l'herbe
    drops = [d for d in base["trouvailles"] if ok_ground(d[0], d[1], 0.4, 0.9)]
    for _ in range(12000):
        if len(drops) >= 62: break
        x, z = rng.uniform(-66, 66), rng.uniform(-38, 34)
        if not (low(x, z) or high(x, z)) or not ok_ground(x, z, 0.4, 0.9) or not free(x, z, 0.35): continue
        if any((x - s[0]) ** 2 + (z - s[1]) ** 2 < 14 for s in drops): continue
        drops.append([round(float(x), 2), round(float(z), 2)])
    return trees, rocks, bushes, flowers, mush, shore, drops


def enrich(g, data):
    """Abondance (0.8.1) : plus d'arbres, de rochers, de buissons, et beaucoup plus d'endroits ou trouver branches et cailloux.
    Tout s'ajoute a la fin des listes, avec son propre hasard : rien de ce qui existait ne bouge. Les nouveaux venus se serrent
    contre les bois et les falaises deja la ; les clairieres restent libres pour batir."""
    r_ = np.random.default_rng(20261224)
    val = lambda k, x, z: float(sample(g[k], x, z)[0])
    trees, rocks, bushes = data["arbres"], data["rochers"], data["buissons"]
    live = lambda l: [t for t in l if t["t"] != "-"]
    placed = [(t["x"], t["z"], 1.5) for t in live(trees)] + [(t["x"], t["z"], 0.75 * t["s"]) for t in live(rocks)] + [(t["x"], t["z"], 0.9) for t in live(bushes)]
    placed += [(f["x"], f["z"], 0.45) for f in live(data["fleurs"])] + [(m["x"], m["z"], 0.4) for m in data["champignons"]]
    placed += [(HOUSE["x"], HOUSE["z"], 7.0), (CAMP["x"], CAMP["z"], 6.0), (LOOKOUT["x"], LOOKOUT["z"], 4.0), (DOCK["x"], DOCK["z"], 4.0), (BRIDGE["x"], BRIDGE["z"], 4.5), (MARE[0], MARE[1], 6.0), (SPRING[0], SPRING[1], 2.5)] + [(x, z, r + 2.0) for x, z, r in PLACES]
    free = lambda x, z, r: all((x - a) ** 2 + (z - b) ** 2 > (r + c) ** 2 for a, b, c in placed)
    dry = lambda x, z, path, water: val("slope", x, z) < 0.42 and val("pd", x, z) > path and val("fresh", x, z) > water and val("upf", x, z) > water * 0.7
    low = lambda x, z: 0.95 < val("H", x, z) < 2.0 and val("sand", x, z) < -0.6
    high = lambda x, z: val("H", x, z) > 4.6 and val("d", x, z) > 4
    heart = lambda x, z: abs(x) > 33 and val("d", x, z) > 13.0                         # coeur des plaines : on y batit
    spot = lambda: (float(r_.uniform(-68, 68)), float(r_.uniform(-40, 36)))
    wood = [(t["x"], t["z"]) for t in live(trees) if t["t"] != "palmier"]
    by_wood = lambda x, z, a, b: a < min(np.hypot(x - i, z - j) for i, j in wood) < b
    n = 0
    for _ in range(20000):                                  # arbres : les bois s'epaississent
        if n >= 22: break
        x, z = spot()
        if not (low(x, z) or high(x, z)) or heart(x, z) or not dry(x, z, 1.7, 1.9) or not free(x, z, 0.9) or not by_wood(x, z, 2.4, 4.4): continue
        k = "sapin" if high(x, z) and r_.uniform() < 0.6 else ["sapin", "sapin", "pommier", "cerisier"][int(r_.integers(4))]
        trees.append(dict(t=k, x=round(x, 2), z=round(z, 2), r=round(float(r_.uniform(0, 360)), 0), s=round(float(r_.uniform(0.88, 1.12)), 2))); placed.append((x, z, 1.5)); wood.append((x, z)); n += 1
    n = 0; stones = [(t["x"], t["z"]) for t in live(rocks)]
    for _ in range(30000):                                  # rochers a casser, sur la terre ferme, jamais loin l'un de l'autre
        if n >= 22: break
        x, z = spot(); near = np.hypot(x - HOUSE["x"], z - HOUSE["z"]) < 20
        if not (low(x, z) or high(x, z)) or heart(x, z) or not dry(x, z, 1.5, 1.4) or not free(x, z, 0.75) or not by_wood(x, z, 1.6, 4.6): continue
        if n < 5 and not near or min(np.hypot(x - i, z - j) for i, j in stones) < 4.0: continue
        s = round(float(r_.uniform(0.62, 1.0)), 2); rocks.append(dict(t="rocher%d" % r_.integers(1, 4), x=round(x, 2), z=round(z, 2), r=int(r_.integers(360)), s=s)); placed.append((x, z, 0.75 * s)); stones.append((x, z)); n += 1
    n = 0
    for _ in range(20000):
        if n >= 14: break
        x, z = spot()
        if not (low(x, z) or high(x, z)) or heart(x, z) or not dry(x, z, 1.0, 1.1) or not free(x, z, 0.7) or not by_wood(x, z, 1.7, 5.0): continue
        bushes.append(dict(t=["buisson", "buisson_fleuri", "buisson_baies"][int(r_.integers(3))], x=round(x, 2), z=round(z, 2), r=int(r_.integers(360)), s=round(float(r_.uniform(0.85, 1.15)), 2))); placed.append((x, z, 0.9)); n += 1
    # trouvailles : au pied des rochers et des arbres d'abord, puis partout dans l'herbe
    drops = data["trouvailles"]
    ok = lambda x, z: (low(x, z) or high(x, z)) and dry(x, z, 0.4, 0.9) and all((x - s_[0]) ** 2 + (z - s_[1]) ** 2 > 3.2 for s_ in drops)
    body = [(t["x"], t["z"], 0.42) for t in live(trees)] + [(t["x"], t["z"], 0.62 * t["s"]) for t in live(rocks)] + [(t["x"], t["z"], 0.62) for t in live(bushes)] + [(HOUSE["x"], HOUSE["z"], 4.6), (CAMP["x"], CAMP["z"], 4.0), (LOOKOUT["x"], LOOKOUT["z"], 2.6)]
    clear = lambda x, z: all((x - a) ** 2 + (z - b) ** 2 > (0.30 + c) ** 2 for a, b, c in body)
    for src, want, lo, hi in ((stones, 46, 0.95, 1.7), (wood, 60, 0.95, 1.9)):
        got = 0
        for _ in range(9000):
            if got >= want: break
            i, j = src[int(r_.integers(len(src)))]; a = r_.uniform(0, 2 * np.pi); q = r_.uniform(lo, hi); x, z = float(i + np.cos(a) * q), float(j + np.sin(a) * q)
            if ok(x, z) and clear(x, z): drops.append([round(x, 2), round(z, 2)]); got += 1
    for _ in range(9000):
        if len(drops) >= 200: break
        x, z = spot()
        if ok(x, z) and clear(x, z): drops.append([round(x, 2), round(z, 2)])
    data["avant2"] = dict(arbres=AVANT2[0], buissons=AVANT2[1], rochers=AVANT2[2])
    return data


def peupler(g, data):
    """Les plaines du nord (0.25) : quelques arbres en lisiere, des palmiers sur la nouvelle plage, des rochers, des buissons, des fleurs la ou passait
    l'ancien rivage. Tout s'ajoute a la fin des listes : ce qui existait garde son numero et sa place. Le milieu reste libre, on est venu pour batir."""
    r_ = np.random.default_rng(20261231); val = lambda k, x, z: float(sample(g[k], x, z)[0]); live = lambda l: [t for t in l if t["t"] != "-"]
    trees, rocks, bushes, flowers = (data[k] for k in ("arbres", "rochers", "buissons", "fleurs")); data["avant3"] = {k: len(data[k]) for k in ("arbres", "rochers", "buissons", "fleurs")}
    placed = [(t["x"], t["z"], 1.6) for t in live(trees)] + [(t["x"], t["z"], 0.8 * t["s"]) for t in live(rocks)] + [(t["x"], t["z"], 0.9) for t in live(bushes)] + [(f["x"], f["z"], 0.4) for f in live(flowers)]
    free = lambda x, z, r: all((x - i) ** 2 + (z - j) ** 2 > (r + c) ** 2 for i, j, c in placed); ici = lambda x, z: val("d", x, z) - val("d0", x, z) > 1.0 and val("d0", x, z) < INTACT and z < -6
    herbe = lambda x, z: val("sand", x, z) < -0.8 and val("H", x, z) > 0.55 and val("slope", x, z) < 0.40; plage = lambda x, z: val("sand", x, z) > 0.7 and 0.30 < val("H", x, z) < 0.80 and val("slope", x, z) < 0.35
    spot = lambda: (float(r_.uniform(-73, 73)), float(r_.uniform(-44, -7)))
    def seme(n, cond, r, fait):
        c = 0
        for _ in range(40000):
            if c >= n: break
            x, z = spot()
            if not ici(x, z) or not cond(x, z) or not free(x, z, r): continue
            fait(round(x, 2), round(z, 2)); placed.append((x, z, r)); c += 1
        assert c == n, "pas assez de place"
    lisiere = lambda x, z: herbe(x, z) and val("d", x, z) < 10.6; falaise = lambda x, z: herbe(x, z) and 2.2 < val("pl", x, z) < 5.0
    arbre = lambda k: (lambda x, z: trees.append(dict(t=k[int(r_.integers(len(k)))], x=x, z=z, r=round(float(r_.uniform(0, 360)), 0), s=round(float(r_.uniform(0.88, 1.12)), 2))))
    seme(9, lisiere, 2.4, arbre(["cerisier", "pommier", "pommier", "sapin"])); seme(4, falaise, 2.2, arbre(["sapin"])); seme(6, plage, 3.4, arbre(["palmier"]))
    pierre = lambda lo, hi: (lambda x, z: rocks.append(dict(t="rocher%d" % r_.integers(1, 4), x=x, z=z, r=int(r_.integers(360)), s=round(float(r_.uniform(lo, hi)), 2))))
    seme(5, lisiere, 1.3, pierre(0.62, 0.95)); seme(6, lambda x, z: -0.55 < val("H", x, z) < 0.15, 1.2, pierre(0.7, 1.4))
    seme(8, lisiere, 1.3, lambda x, z: bushes.append(dict(t=["buisson", "buisson_fleuri", "buisson_baies"][int(r_.integers(3))], x=x, z=z, r=int(r_.integers(360)), s=round(float(r_.uniform(0.85, 1.15)), 2))))
    # des massifs le long de l'ancien rivage : on se souvient ou etait la mer
    for bx, bz, k in ((-51.0, -16.5, "jacinthe"), (-38.5, -22.0, "cosmos"), (44.0, -20.0, "marguerite"), (57.0, -18.5, "tulipe")):
        c = 0
        for _ in range(400):
            if c >= 9: break
            q, w = np.sqrt(r_.uniform()) * 1.9, r_.uniform(0, 2 * np.pi); x, z = bx + np.cos(w) * q, bz + np.sin(w) * q
            if not herbe(x, z) or any(f["t"] != "-" and (x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.44 ** 2 for f in flowers) or not free(x, z, 0.1): continue
            flowers.append(dict(t=k if r_.uniform() < 0.86 else ["tulipe", "cosmos", "jacinthe", "marguerite"][int(r_.integers(4))], c=int(r_.integers(4)), x=round(float(x), 2), z=round(float(z), 2))); c += 1
        assert c == 9
    # les coquillages suivent la mer : ceux qui se retrouvent dans l'herbe gagnent la nouvelle plage, sans changer de numero
    shore, neuve = data["rivage"], lambda x, z: 0.05 < val("H", x, z) < 0.55 and val("sand", x, z) > 1.0 and val("slope", x, z) < 0.35 and val("fresh", x, z) > 0.8
    def echoue():
        for _ in range(60000):
            x, z = spot()
            if ici(x, z) and neuve(x, z) and free(x, z, 0.45) and all((x - s_[0]) ** 2 + (z - s_[1]) ** 2 > 9 for s_ in shore): return [round(x, 2), round(z, 2)]
        raise AssertionError("plage pleine")
    n = 0
    for i, (x, z) in enumerate(shore):
        if not neuve(x, z) and val("d", x, z) - val("d0", x, z) > 0.5: shore[i] = echoue(); n += 1
    for _ in range(12): shore.append(echoue())
    drops = data["trouvailles"]; m = 0
    for _ in range(40000):
        if m >= 18: break
        x, z = spot()
        if not ici(x, z) or not herbe(x, z) or not free(x, z, 0.35) or any((x - s_[0]) ** 2 + (z - s_[1]) ** 2 < 12 for s_ in drops): continue
        drops.append([round(x, 2), round(z, 2)]); m += 1
    print("plaines du nord :", {k: len(data[k]) - v for k, v in data["avant3"].items()}, "| coquillages deplaces", n, "| trouvailles", m); return data


def peupler_large(g, data):
    """Les terres de la 0.27 : des bosquets en lisiere et au pied de la falaise, des saules autour du lac, des palmiers sur la nouvelle plage, des
    massifs la ou passait l'ancien rivage. Tout s'ajoute a la fin des listes. Le milieu de la prairie reste libre : on est venu pour batir."""
    r_ = np.random.default_rng(20270101); val = lambda k, x, z: float(sample(g[k], x, z)[0]); live = lambda l: [t for t in l if t["t"] != "-"]
    trees, rocks, bushes, flowers = (data[k] for k in ("arbres", "rochers", "buissons", "fleurs")); data["avant4"] = {k: len(data[k]) for k in ("arbres", "rochers", "buissons", "fleurs")}
    placed = [(t["x"], t["z"], 1.6) for t in live(trees)] + [(t["x"], t["z"], 0.8 * t["s"]) for t in live(rocks)] + [(t["x"], t["z"], 0.9) for t in live(bushes)] + [(f["x"], f["z"], 0.4) for f in live(flowers)]
    free = lambda x, z, r: all((x - i) ** 2 + (z - j) ** 2 > (r + c) ** 2 for i, j, c in placed); ici = lambda x, z: val("d", x, z) - val("d0", x, z) > 1.0 and val("d0", x, z) < INTACT and val("lac", x, z) > 1.3
    herbe = lambda x, z: val("sand", x, z) < -0.8 and val("H", x, z) > 0.55 and val("slope", x, z) < 0.40; plage = lambda x, z: val("sand", x, z) > 0.7 and 0.30 < val("H", x, z) < 0.80 and val("slope", x, z) < 0.35
    spot = lambda: (float(r_.uniform(-93, 93)), float(r_.uniform(-76, 40)))
    def seme(n, cond, r, fait):
        c = 0
        for _ in range(90000):
            if c >= n: break
            x, z = spot()
            if not ici(x, z) or not cond(x, z) or not free(x, z, r): continue
            fait(round(x, 2), round(z, 2)); placed.append((x, z, r)); c += 1
        assert c == n, "pas assez de place : %d sur %d" % (c, n)
    lisiere = lambda x, z: herbe(x, z) and val("d", x, z) < 11.0; falaise = lambda x, z: herbe(x, z) and 2.2 < val("pl", x, z) < 6.5; lac = lambda x, z: herbe(x, z) and 2.2 < val("lac", x, z) < 5.4
    bois = lambda cx, cz, rx, rz: (lambda x, z: herbe(x, z) and ((x - cx) / rx) ** 2 + ((z - cz) / rz) ** 2 < 1)
    arbre = lambda k: (lambda x, z: trees.append(dict(t=k[int(r_.integers(len(k)))], x=x, z=z, r=round(float(r_.uniform(0, 360)), 0), s=round(float(r_.uniform(0.88, 1.14)), 2))))
    seme(16, lisiere, 2.4, arbre(["cerisier", "pommier", "pommier", "sapin"])); seme(7, falaise, 2.1, arbre(["sapin"])); seme(5, lac, 2.1, arbre(["cerisier", "cerisier", "pommier"])); seme(13, plage, 3.6, arbre(["palmier"]))
    seme(9, bois(50.0, -60.0, 11.0, 6.5), 2.0, arbre(["sapin", "sapin", "sapin", "pommier"])); seme(8, bois(-60.0, -52.0, 8.0, 7.0), 2.0, arbre(["cerisier", "cerisier", "pommier"])); seme(5, bois(82.0, -13.0, 6.5, 13.0), 2.1, arbre(["pommier", "sapin"])); seme(5, bois(-82.0, -11.0, 6.5, 13.0), 2.1, arbre(["sapin", "cerisier"]))
    pierre = lambda lo, hi: (lambda x, z: rocks.append(dict(t="rocher%d" % r_.integers(1, 4), x=x, z=z, r=int(r_.integers(360)), s=round(float(r_.uniform(lo, hi)), 2))))
    seme(9, lisiere, 1.3, pierre(0.62, 0.98)); seme(5, falaise, 1.2, pierre(0.7, 1.0)); seme(12, lambda x, z: -0.55 < val("H", x, z) < 0.15, 1.2, pierre(0.7, 1.4))
    buisson = lambda x, z: bushes.append(dict(t=["buisson", "buisson_fleuri", "buisson_baies"][int(r_.integers(3))], x=x, z=z, r=int(r_.integers(360)), s=round(float(r_.uniform(0.85, 1.18)), 2)))
    seme(14, lisiere, 1.3, buisson); seme(4, lac, 1.2, buisson); seme(4, falaise, 1.2, buisson)
    for bx, bz, k in ((-46.0, -40.0, "cosmos"), (-20.0, -52.5, "marguerite"), (8.0, -52.0, "jacinthe"), (30.0, -45.0, "tulipe"), (58.0, -42.5, "marguerite"), (76.0, -16.0, "cosmos"), (-77.0, -17.0, "tulipe"), (-41.5, -63.5, "jacinthe")):
        c = 0
        for _ in range(600):
            if c >= 10: break
            q, w = np.sqrt(r_.uniform()) * 2.0, r_.uniform(0, 2 * np.pi); x, z = bx + np.cos(w) * q, bz + np.sin(w) * q
            if not herbe(x, z) or any(f["t"] != "-" and (x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.44 ** 2 for f in flowers) or not free(x, z, 0.1): continue
            flowers.append(dict(t=k if r_.uniform() < 0.86 else ["tulipe", "cosmos", "jacinthe", "marguerite"][int(r_.integers(4))], c=int(r_.integers(4)), x=round(float(x), 2), z=round(float(z), 2))); c += 1
        assert c >= 6, (bx, bz, c)
    shore, neuve = data["rivage"], lambda x, z: 0.05 < val("H", x, z) < 0.55 and val("sand", x, z) > 1.0 and val("slope", x, z) < 0.35 and val("fresh", x, z) > 0.8
    def echoue():
        for _ in range(90000):
            x, z = spot()
            if ici(x, z) and neuve(x, z) and free(x, z, 0.45) and all((x - s_[0]) ** 2 + (z - s_[1]) ** 2 > 9 for s_ in shore): return [round(x, 2), round(z, 2)]
        raise AssertionError("plage pleine")
    n = 0
    for i, (x, z) in enumerate(shore):
        if not neuve(x, z) and val("d", x, z) - val("d0", x, z) > 0.5: shore[i] = echoue(); n += 1
    for _ in range(26): shore.append(echoue())
    drops = data["trouvailles"]; m = 0
    for _ in range(90000):
        if m >= 46: break
        x, z = spot()
        if not ici(x, z) or not herbe(x, z) or not free(x, z, 0.35) or any((x - s_[0]) ** 2 + (z - s_[1]) ** 2 < 14 for s_ in drops): continue
        drops.append([round(x, 2), round(z, 2)]); m += 1
    print("terres de la 0.27 :", {k: len(data[k]) - v for k, v in data["avant4"].items()}, "| coquillages deplaces", n, "| trouvailles", m); return data


def main():
    g = build()
    foot, fdir = [float(g["foot"][0]), 0.8, float(g["foot"][1])], [float(g["dv"][0]), float(g["dv"][1])]
    trees, rocks, bushes, flowers, mush, shore, drops = scatter(g, foot)          # sur le relief d'avant : les numeros des parties commencees n'en bougent pas
    data = dict(version=1, taille=SIZE, pas=STEP, n=N, maison=HOUSE, camp=CAMP, ponton=DOCK, pont=BRIDGE, belvedere=LOOKOUT, cascade=dict(pied=foot, dir=fdir), bassin=list(POND), mare=list(MARE), butte=list(BUTTE), places=[list(q) for q in PLACES], avant=dict(arbres=AVANT[0], buissons=AVANT[1], rochers=AVANT[2], fleurs=AVANT[3]), depart=[-9.6, 4.2],
                arbres=trees, rochers=rocks, buissons=bushes, fleurs=flowers, champignons=mush, rivage=shore, trouvailles=drops, chemins=[[[round(float(a), 2), round(float(b), 2)] for a, b in p[::3]] for p in PATHS])
    assert (len(trees), len(bushes), len(rocks)) == AVANT2, "l'ile d'avant l'abondance a change : les parties commencees ne la reconnaitraient plus"
    enrich(g, data); data["rochers"][1].update(x=38.15, z=27.7)                   # ce rocher-la a ete decale a la main (0.8.1)
    g25 = grandir(g); peupler(g25, data); G = etendre(cadrer(g25)); peupler_large(G, data); data.update(taille=SIZE, n=N, lac=list(LAC))
    json.dump(data, open(os.path.join(ROOT, "data/ile.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    from collections import Counter
    print("arbres", Counter(t["t"] for t in trees), "| rochers", len(rocks), "| buissons", len(bushes), "| fleurs", len(flowers), "| champignons", len(mush), "| rivage", len(shore), "| trouvailles", len(drops))
    # apercu vu du ciel
    H = G["H"]; img = np.zeros((N, N, 3)); z = G["zones"]
    pal = {0: (0.52, 0.76, 0.42), 1: (0.96, 0.87, 0.66), 2: (0.80, 0.66, 0.48), 3: (0.62, 0.58, 0.60), 4: (0.36, 0.70, 0.86), 5: (0.88, 0.82, 0.70)}
    for k, c in pal.items(): img[z == k] = c
    sh = np.clip(1 + (np.gradient(H, axis=1) + np.gradient(H, axis=0)) * 0.55, 0.45, 1.35); img = np.clip(img * sh[..., None] * (0.9 + 0.03 * H[..., None].clip(-3, 6)), 0, 1)
    im = Image.fromarray((img * 255).astype(np.uint8)).resize((960, 960), Image.BILINEAR)
    from PIL import ImageDraw
    dr = ImageDraw.Draw(im); q = lambda x, z_: ((x / SIZE + 0.5) * 960, (z_ / SIZE + 0.5) * 960)
    col = {"pommier": "#2f8a3d", "cerisier": "#f08bb0", "sapin": "#1d5e50", "palmier": "#7bbf3a"}
    for t in trees:
        if t["t"] == "-": continue
        x, y = q(t["x"], t["z"]); dr.ellipse([x - 7, y - 7, x + 7, y + 7], fill=col[t["t"]])
    for t in [t for t in rocks if t["t"] != "-"]: x, y = q(t["x"], t["z"]); dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill="#777788")
    for t in [t for t in bushes if t["t"] != "-"]: x, y = q(t["x"], t["z"]); dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill="#59a14f")
    for t in [t for t in flowers if t["t"] != "-"]: x, y = q(t["x"], t["z"]); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#ff5fa2")
    for t in shore: x, y = q(*t); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#ffffff")
    for t in drops: x, y = q(*t); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#6b4a2f")
    for l, c in ((HOUSE, "#c0392b"), (CAMP, "#e67e22"), (DOCK, "#8e5b2f"), (LOOKOUT, "#8e44ad"), (BRIDGE, "#8e5b2f")):
        x, y = q(l["x"], l["z"]); dr.rectangle([x - 9, y - 9, x + 9, y + 9], outline=c, width=4)
    im.save("/tmp/ile.png")
    import mer; mer.relief()                                                      # les ilots du large (0.18)


if __name__ == "__main__":
    main()
