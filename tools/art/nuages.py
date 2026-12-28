"""Le Monde des Nuages : sept ilots au-dessus d'une mer de nuages, relies par des passerelles et un arc-en-ciel.

Meme grille que les autres iles (321 x 321, pas de 0,5 m) : tout le jeu y marche sans changement. La « mer », a la hauteur zero,
est le dessus des nuages.
    gare (sud)  -  place du Grand Soleil (centre)  -  Bois de Coton (ouest)  -  Lac de Lumiere (est)  -  Colline aux Etoiles (nord)
    ilot de l'Arc (nord-est, par l'arc-en-ciel)  -  ilot oublie (nord-ouest, par des marches que l'on ne voit que la nuit)

Usage : python3 tools/art/nuages.py [sol] [decor] [carte]
Sorties : data/iles/nuages*.{json,bin}, assets/models/ile_nuages_sol.glb, assets/models/nuages.glb, assets/textures/ile_nuages_*.png
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import island as I  # noqa: E402
from island import N, SIZE, STEP, X, Z, curve, ground_mesh, sample, save_textures, seg_field, ss, vnoise  # noqa: E402

ROOT = I.ROOT
SOL = 1.35                              # hauteur des ilots
HAUT = 5.4                              # dessus de la colline

# --------------------------------------------------------------------------- plan (metres ; x vers l'est, z vers le sud)
ILOTS = {
    "gare": [(0, 41, 9.0), (-7, 40, 6.5), (7, 40, 6.5)],
    "place": [(0, 11, 15.0), (-8, 6, 10.0), (9, 14, 9.5), (4, 3, 11.0)],
    "bois": [(-37, 13, 12.0), (-43, 4, 9.5), (-34, 23, 8.0), (-32, 6, 8.0)],
    "lac": [(36, 9, 13.0), (43, 2, 9.5), (35, 20, 8.5)],
    "colline": [(1, -31, 12.5), (-8, -34, 9.0), (11, -35, 8.5), (2, -23, 7.5)],
    "arc": [(38, -34, 7.0), (42, -31, 5.0)],
    "cache": [(-37, -36, 5.6)],
}
LAC = (37.0, 7.5, 6.4)                  # le lac de lumiere
NIVEAU = 1.06                           # son eau
CHEMINS = [
    ([(0, 46), (0, 38), (0.4, 32.8)], None),
    ([(0, 25), (0, 18), (0, 12)], None),
    ([(-4, 9), (-12, 9.5), (-21.5, 11.0)], None), ([(-25.5, 11.5), (-33, 12), (-38, 9), (-43, 4)], None), ([(-33, 12), (-33.5, 18), (-34, 24)], None),
    ([(5, 11), (12, 11.5), (21.5, 12.5)], None), ([(25.0, 13.0), (29, 14.5), (34, 18), (40, 17), (45, 11), (46, 3)], None),
    ([(0, 6), (-1, -1), (-1.5, -7.0)], None), ([(-1.0, -15.6), (0, -20), (4.5, -22.5), (9.5, -26), (8.6, -31), (3, -33)], [(0, SOL), (0.26, SOL + 0.05), (0.76, HAUT - 0.05), (1, HAUT)]),
    ([(3, -33), (-4, -35), (-10, -35)], None), ([(3, -33), (9, -35.5), (15.5, -36)], None),
]
PLATS = [(0, 11, 9.0, SOL), (0, 40, 6.5, SOL), (-34, 23, 4.0, SOL + 0.35), (-43, 4, 4.0, SOL + 0.2), (2, -35, 5.0, HAUT), (38, -33, 4.5, SOL + 1.4), (-37, -36, 3.0, SOL + 0.6)]
# passerelles : [nom, de, a, demi-largeur, hauteur de la bosse]
PONTS = [
    ("sud", (0.2, 32.6), (0, 25.2), 1.5, 0.35), ("ouest", (-17.6, 10.4), (-26.6, 11.6), 1.4, 0.55), ("est", (17.8, 12.2), (26.0, 13.2), 1.4, 0.50),
    ("nord", (-1.6, -7.4), (-0.9, -16.0), 1.5, 0.45), ("arc", (15.0, -36.0), (32.6, -34.6), 1.35, 3.6), ("cache", (-41.0, -5.4), (-38.6, -31.0), 0.85, 0.5),
]


# les endroits qui comptent : [x, z, rayon a garder libre]
LIEUX = {
    "quai": [0.0, 45.6, 4.0], "abri": [-5.4, 44.4, 3.0], "coeur": [0.0, 11.0, 3.6], "boutique": [-11.2, 1.2, 4.9], "stele": [8.6, 3.0, 1.7], "coussin": [12.6, 7.0, 2.0],
    "soleil_1": [-43.6, 3.2, 2.4], "soleil_2": [38.6, 6.4, 2.2], "soleil_3": [1.2, -37.4, 2.4], "aurore": [-34.2, 24.2, 2.2], "lyra": [45.6, 2.6, 2.2], "cendre": [38.8, -33.6, 2.2], "azur": [10.4, -34.4, 2.2],
    "nid": [-37.0, -36.4, 2.4], "telescope": [-9.6, -35.6, 1.4],
}
COEUR = (0.0, 11.0)


def cote():
    """Distance au bord, positive a l'interieur des ilots."""
    d = np.full(X.shape, -99.0); qui = np.zeros(X.shape, int); bruit = 1.15 * vnoise(901, 9) + 0.45 * vnoise(902, 3.6, 2)
    for k, blobs in enumerate(ILOTS.values()):
        f = np.full(X.shape, 99.0)
        for x, z, r in blobs:                                       # union arrondie
            g = np.hypot(X - x, Z - z) - r; h = np.clip(0.5 + 0.5 * (g - f) / 4.0, 0, 1); f = g * (1 - h) + f * h - 4.0 * h * (1 - h)
        e = -f + bruit * (0.55 if k in (0, 6) else 1.0); qui = np.where(e > d, k, qui); d = np.maximum(d, e)
    return d, qui


def relief():
    d, qui = cote()
    H = np.interp(d, [-14, -5, -2.0, -0.7, 0.25, 1.6, 4.0], [-4.0, -3.4, -2.6, -1.5, 0.62, 1.20, SOL]) + ss(3, 8, d) * (0.16 * vnoise(903, 13, 2) + 0.05 * vnoise(904, 5, 2))
    # petites bosses rondes du bois, comme des coussins
    for x, z, h, r in [(-40, 15, 1.1, 4.2), (-47, 9, 0.9, 3.4), (-30, 19, 0.6, 3.0), (-38, 25, 0.7, 3.2), (43, 18, 0.7, 3.4), (30, 4, 0.6, 3.0), (-9, 1, 0.5, 3.2), (11, 19, 0.5, 3.0)]:
        H = H + h * np.exp(-((X - x) ** 2 + (Z - z) ** 2) / (r * r)) * ss(1.5, 5, d)
    # la colline : un plateau sur le nord de l'ilot, bords en gros bourrelets
    pl = np.minimum.reduce([np.hypot(X - x, Z - z) - r for x, z, r in [(1, -35, 9.5), (-8, -36, 6.2), (11, -37, 5.8), (6, -30.5, 5.5)]]); pl = ndi.gaussian_filter(pl, 1.6) + 0.5 * vnoise(905, 6, 2)
    up = ss(0.9, -0.6, pl); H = H * (1 - up) + np.maximum(H, HAUT + 0.10 * vnoise(906, 9, 2)) * up
    # l'ilot de l'arc et l'ilot oublie sont un peu plus hauts
    for k, dh in ((5, 1.4), (6, 0.6)): H = H + np.where(qui == k, dh * ss(0.2, 3.0, d), 0)
    ch = []
    for pts, hs in CHEMINS:
        c = curve(pts, 60); ch.append(c)
        if hs:
            dr, tr = seg_field(c); hr = np.interp(tr, [a for a, _ in hs], [b for _, b in hs]); w = ss(3.6, 1.7, dr) * ss(0.04, 0.16, tr); H = H * (1 - w) + hr * w
    for x, z, r, h in PLATS: w = ss(r + 2.2, r, np.hypot(X - x, Z - z)); H = H * (1 - w) + h * w
    # le lac
    x, z, r = LAC; dp = np.hypot((X - x) / 1.12, Z - z) - r + 0.55 * vnoise(907, 5, 2); lit = NIVEAU - 0.24 - 0.62 * ss(0.0, -1.8, dp); rive = ss(1.7, 0.0, dp)
    H = np.where(dp < 0, np.minimum(H, lit), H * (1 - rive) + np.minimum(H, NIVEAU + 0.09 + 0.34 * np.clip(dp, 0, 1.7) / 1.7) * rive)
    # au milieu du lac, un petit ilot pour le soleil endormi
    k = np.hypot(X - 38.6, Z - 6.4); w = ss(2.6, 1.5, k); H = H * (1 - w) + (NIVEAU + 0.34) * w; dp = np.where(k < 2.0, 2.0 - k + 0.1, dp)
    H = ndi.gaussian_filter(H, 0.8)
    return H, d, dp, pl, ch, qui


def construire():
    H, d, dp, pl, ch, qui = relief(); water = (dp < 0) | (H < -0.02)
    pd = np.minimum.reduce([seg_field(c)[0] for c in ch]) - 0.92
    pd = np.minimum(pd, np.abs(np.hypot(X, Z - 11.0) - 6.9) - 1.0)                       # l'anneau de la place
    pd = np.minimum(pd, np.hypot(X, Z - 40.6) - 4.3)
    pd = np.where((H < 0.8) | (dp < 0.4), 3.0, pd)
    gy, gx = np.gradient(H, STEP); slope = np.hypot(gx, gy)
    # « sable » = nuage nu, tout blanc : le tour des ilots et de grandes taches ; ailleurs, un pre d'aurore
    nu = np.maximum(3.6 - d + 1.5 * vnoise(911, 7, 2), (vnoise(912, 10, 2) - 0.16) * 6.0); nu = np.maximum(nu, (0.9 - np.clip(dp, 0, 3)) * 1.4); nu = np.maximum(nu, np.where((pl > -1.2) & (pl < 2.4) & (qui == 4), 1.4, -9))
    nu = np.where(np.hypot(X, Z - 11.0) < 6.2, -2.0, nu)
    rock = (slope - 1.05) * 2.4; enc = lambda f: np.clip(0.5 + f / 4.0, 0, 1); tone = 0.5 + 0.5 * (0.6 * vnoise(913, 12, 2) + 0.4 * vnoise(914, 5, 2))
    zones = np.zeros((N, N), np.uint8); zones[nu > 0] = 1; zones[pd < 0] = 2; zones[rock > 0] = 3; zones[(dp < 0.7) & (dp >= 0)] = 5; zones[water] = 4
    eau = np.full((N, N), -100.0); m = (dp < 0.02) & (np.hypot(X - LAC[0], Z - LAC[1]) < 11) & (H < NIVEAU - 0.03); eau[m] = NIVEAU
    return dict(H=H, d=d, pl=pl, fresh=dp, pd=pd, sand=nu, rock=rock, slope=slope, zones=zones, enc=enc, tone=tone, eau=eau, courant=np.zeros((N, N, 2)), qui=qui), ch


def h_at(g, x, z): return float(sample(g["H"], x, z)[0])


def disposition(g, ch):
    """Ou se trouve chaque chose. Rien ne se touche ; les endroits qui comptent restent degages."""
    r = np.random.default_rng(915); pris = []; val = lambda k, x, z: float(sample(g[k], x, z)[0]); libre = lambda x, z, q: all((x - a) ** 2 + (z - b) ** 2 > (q + c) ** 2 for a, b, c in pris)
    for l in LIEUX.values(): pris.append((l[0], l[1], l[2]))
    for _, a, b, w, _h in PONTS:
        for t in np.linspace(-0.15, 1.15, 14): pris.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, w + 0.5))
    pris += [(0, 11, 9.5), (0, 41, 8.0)]
    out = dict(arbres=[], rochers=[], buissons=[], fleurs=[], champignons=[], rivage=[], trouvailles=[])
    ok = lambda x, z, path=1.0, eau=1.2, pente=0.45, bord=1.6: val("slope", x, z) < pente and val("pd", x, z) > path and val("fresh", x, z) > eau and val("d", x, z) > bord
    def semer(cle, kinds, n, cond, gap, s0, s1):
        c = 0
        for _ in range(9000):
            if c >= n: break
            x, z = r.uniform(-54, 54, 2)
            if not cond(x, z) or not ok(x, z) or not libre(x, z, gap): continue
            pris.append((x, z, gap)); out[cle].append(dict(t=kinds[int(r.integers(len(kinds)))], x=round(float(x), 2), z=round(float(z), 2), r=int(r.integers(360)), s=round(float(r.uniform(s0, s1)), 2))); c += 1
    sur = lambda *k: (lambda x, z: int(round(val("qui", x, z))) in k)
    semer("arbres", ["cotonnier"], 24, sur(2), 1.75, 0.86, 1.2); semer("arbres", ["cotonnier"], 9, sur(1), 1.9, 0.86, 1.1); semer("arbres", ["cotonnier"], 5, sur(3), 1.9, 0.86, 1.1); semer("arbres", ["cotonnier"], 6, sur(4), 1.8, 0.8, 1.05)
    semer("arbres", ["cotonnier"], 3, sur(0), 1.7, 0.8, 1.0)
    semer("rochers", ["rocher1", "rocher2", "rocher3"], 6, sur(5), 0.95, 0.85, 1.2); semer("rochers", ["rocher1", "rocher2", "rocher3"], 6, sur(4), 0.95, 0.8, 1.15); semer("rochers", ["rocher1", "rocher2", "rocher3"], 5, sur(2, 3), 0.95, 0.75, 1.1)
    semer("buissons", ["buisson_fleuri"], 10, sur(1, 2, 3), 0.95, 0.85, 1.1)
    for kind, n, cols, k in (("tulipe", 10, (0, 3, 5), 1), ("jacinthe", 12, (4, 5, 6), 2), ("jacinthe", 9, (4, 6), 3), ("tulipe", 9, (0, 5), 2), ("jacinthe", 9, (0, 4), 4), ("tulipe", 8, (3, 5), 1)):
        for _ in range(4000):
            bx, bz = r.uniform(-50, 50, 2)
            if int(round(val("qui", bx, bz))) == k and val("sand", bx, bz) < -0.6 and ok(bx, bz, 1.0, 1.0) and libre(bx, bz, 1.2): break
        c = 0
        for _ in range(500):
            if c >= n: break
            a = r.uniform(0, 2 * np.pi); q = np.sqrt(r.uniform()) * 2.0; x, z = bx + np.cos(a) * q, bz + np.sin(a) * q
            if not ok(x, z, 0.35, 0.7, 0.55) or any((x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.18 for f in out["fleurs"]) or not libre(x, z, 0.1): continue
            out["fleurs"].append(dict(t=kind, c=int(cols[int(r.integers(len(cols)))]), x=round(float(x), 2), z=round(float(z), 2))); c += 1
    def points(n, gap, test, key):
        for _ in range(20000):
            if len(out[key]) >= n: break
            x, z = r.uniform(-54, 54, 2)
            if not test(x, z) or not libre(x, z, 0.4) or any((x - a) ** 2 + (z - b) ** 2 < gap * gap for a, b in out[key]): continue
            out[key].append([round(float(x), 2), round(float(z), 2)])
    points(26, 3.6, lambda x, z: ok(x, z, 0.4, 0.8, 0.4, 1.2) and int(round(val("qui", x, z))) != 6, "trouvailles")
    return out


def decor_pose(g, ch):
    """Nuages du bord, lampions, fleurs-etoiles, ilots et nuages du ciel : [x, y, z, angle, taille, sorte]."""
    r = np.random.default_rng(921); H, d = g["H"], g["d"]; val = lambda k, x, z: float(sample(g[k], x, z)[0]); loin = lambda l, x, z, q: all((x - a[0]) ** 2 + (z - a[1]) ** 2 > q * q for a in l)
    routes = [(p[1], p[2], p[3]) for p in PONTS]
    def sur_pont(x, z, m):
        for a, b, w in routes:
            q = seg_field([a, b], np.array([x]), np.array([z]))[0][0]
            if q < w + m: return True
        return False
    # --- le bord : de gros moutons cote mer, de petits cote terre
    k = np.argwhere(np.abs(d + 0.9) < 0.45); r.shuffle(k); bord = []
    for j, i in k:
        x, z = X[j, i], Z[j, i]
        if sur_pont(x, z, 1.9) or (abs(x) < 9.5 and 43 < z): continue
        if not loin([(b[0], b[2]) for b in bord], x, z, 2.35): continue
        sud = 1.0 if val("d", x, z - 1.5) > val("d", x, z + 1.5) else 0.0                       # cote camera : plus bas, pour ne rien cacher
        v = int(r.choice([1, 2, 2, 4])); bord.append([x, -0.62 - 0.30 * sud + r.uniform(-0.1, 0.1), z, r.uniform(0, 360), r.uniform(0.80, 1.15) * (1.35 if v == 4 else 1.0), v])
    k = np.argwhere((d > -4.6) & (d < -2.4)); r.shuffle(k); large = []
    for j, i in k:
        x, z = X[j, i], Z[j, i]
        if sur_pont(x, z, 2.6) or (abs(x) < 12 and 42 < z) or not loin([(b[0], b[2]) for b in large], x, z, 5.4): continue
        large.append([x, -1.05 + r.uniform(-0.15, 0.1), z, r.uniform(0, 360), r.uniform(0.85, 1.25), int(r.choice([1, 3, 2]))])
    # --- lampions le long des chemins
    lamp = []
    for c in ch:
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; cote_ = 1
        for t in np.arange(2.4, s[-1] - 1.0, 5.6):
            i = min(np.searchsorted(s, t), len(c) - 2); p, u = c[i], c[i + 1] - c[i]; u = u / np.hypot(*u); n = np.array([-u[1], u[0]]) * cote_; x, z = p + n * 1.75; cote_ = -cote_
            if val("d", x, z) < 1.2 or val("fresh", x, z) < 0.9 or val("slope", x, z) > 0.5 or not loin(lamp, x, z, 3.6) or np.hypot(x - 0, z - 11) < 4.6 or any(np.hypot(x - l[0], z - l[1]) < l[2] * 0.75 for l in LIEUX.values()): continue
            lamp.append([x, z, np.degrees(np.arctan2(n[0], n[1])) + 90])
    for a in np.arange(8) * np.pi / 4 + np.pi / 8: lamp.append([np.sin(a) * 9.1, 11 + np.cos(a) * 9.1, np.degrees(a) + 90])
    # --- fleurs-etoiles : en nappes dans les pres
    fleurs = []
    for _ in range(60000):
        if len(fleurs) >= 420: break
        x, z = r.uniform(-54, 54, 2)
        if val("sand", x, z) > -0.35 or val("d", x, z) < 1.5 or val("pd", x, z) < 0.25 or val("fresh", x, z) < 0.8 or val("slope", x, z) > 0.5 or vnoise_at(x, z) < 0.10 or not loin(fleurs, x, z, 0.42) or any(np.hypot(x - l[0], z - l[1]) < l[2] * 0.6 for l in LIEUX.values()): continue
        fleurs.append([x, z, r.uniform(0, 360), r.uniform(0.75, 1.3), int(r.integers(4))])
    # --- le ciel : ilots flottants et bancs de nuages, loin autour
    ciel = [[-24, 4.6, 34, 20, 1.0, 11], [27, 5.6, 33, 200, 1.0, 12], [-20, 7.2, -14, 60, 0.9, 13], [21, 8.4, -13, 300, 0.95, 12], [-60, 6.0, 26, 90, 1.35, 11], [62, 7.4, 26, 10, 1.3, 12], [-58, 9.0, -22, 140, 1.4, 12], [60, 9.6, -16, 250, 1.4, 11],
            [-20, 10.5, -58, 30, 1.7, 11], [24, 12.0, -60, 120, 1.7, 12], [0, 16.0, -66, 80, 1.9, 11], [-46, 13.0, -58, 200, 1.6, 13], [52, 14.0, -58, 320, 1.7, 13]]
    for q in range(46):
        a = q * 2.399; R = r.uniform(62, 104); ciel.append([np.cos(a) * R, r.uniform(-1.6, 1.4) if q % 3 else r.uniform(6, 22), np.sin(a) * R * 0.95, r.uniform(0, 360), r.uniform(1.0, 2.3), 5])
    rond_ = lambda l: [[round(float(v), 2) if not isinstance(v, int) else v for v in p] for p in l]
    return dict(bord=rond_(bord), large=rond_(large), lampions=rond_(lamp), etoiles=rond_(fleurs), ciel=rond_(ciel))


_VN = None
def vnoise_at(x, z):
    global _VN
    if _VN is None: _VN = vnoise(931, 8, 2)
    return float(sample(_VN, x, z)[0])


def ancrer(g):
    """Les passerelles partent la ou le sol est ferme : on avance chaque bout jusqu'a 1,3 m a l'interieur du bord."""
    out = []
    for n, a, b, w, h in PONTS:
        a, b = np.array(a, float), np.array(b, float); u = (b - a) / np.linalg.norm(b - a); bouts = []
        for p, s in ((a, -1), (b, 1)):
            q = p - u * s * -6.0 * -1; q = p + u * s * -5.0                              # on part du vide, on va vers la terre
            for _ in range(120):
                if float(sample(g["d"], q[0], q[1])[0]) > 1.3: break
                q = q + u * s * 0.12
            bouts.append(q)
        out.append((n, tuple(np.round(bouts[0], 2)), tuple(np.round(bouts[1], 2)), w, h))
    return out


def sol():
    global PONTS
    g, ch = construire(); PONTS = ancrer(g); L = dict(nom="Le Monde des Nuages", saison="printemps", depart=[0.0, 43.0], ponton=dict(x=0.0, z=60.0), secret=[-37.0, -36.0, 0], stele=[2.0, -36.0, 0], bassin=[LAC[0], LAC[1], LAC[2]], niveau_bassin=NIVEAU)
    L.update(disposition(g, ch)); L.update(id="nuages", taille=SIZE, pas=STEP, n=N, portee=62, chemins=[[[round(float(a), 2), round(float(b), 2)] for a, b in p[::3]] for p in ch])
    L["lieux"] = LIEUX; L.update(decor_pose(g, ch))
    # l'arc-en-ciel part du haut de la colline, la ou mene le chemin : le sol ferme le plus proche du vide est un rebord en contrebas, d'ou l'on ne remonte pas
    PONTS = [(n, (14.7, -36.0), b, w, 2.6) if n == "arc" else (n, a, b, w, h) for n, a, b, w, h in PONTS]
    L["ponts"] = [dict(id=n, a=list(a), b=list(b), l=w, h=h, ya=round(h_at(g, *a), 3), yb=round(h_at(g, *b), 3)) for n, a, b, w, h in PONTS]
    os.makedirs(os.path.join(ROOT, "data/iles"), exist_ok=True); g["H"].astype("<f4").tofile(os.path.join(ROOT, "data/iles/nuages_relief.bin")); g["zones"].tofile(os.path.join(ROOT, "data/iles/nuages_zones.bin"))
    json.dump(L, open(os.path.join(ROOT, "data/iles/nuages.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    save_textures(g, "ile_nuages_sols", "ile_nuages_eau"); ground_mesh(g, "ile_nuages_sol", 22000); I.save_water(g, "data/iles/nuages"); print({k: len(L[k]) for k in ("arbres", "rochers", "buissons", "fleurs", "trouvailles", "bord", "large", "lampions", "etoiles", "ciel")}, [(p["id"], p["ya"], p["yb"]) for p in L["ponts"]])
    apercu(g, L)


def matiere():
    """Texture du sol, qui se repete : R = boules de coton, G = paves (creux au bord), B = numero du pave, A = grain doux."""
    n = 512; r = np.random.default_rng(77); u = (np.arange(n) + 0.5) / n; U, V = np.meshgrid(u, u)
    def per(a, b): d = np.abs(a - b); return np.minimum(d, 1 - d)
    h = np.zeros((n, n))
    for _ in range(150):
        x, y = r.uniform(0, 1, 2); q = r.uniform(0.045, 0.105); d2 = per(U, x) ** 2 + per(V, y) ** 2; h = np.maximum(h, np.sqrt(np.clip(1 - d2 / (q * q), 0, 1)) * (0.55 + 0.45 * q / 0.105))
    for _ in range(3): h = ndi.gaussian_filter(h, 3.0, mode="wrap")
    # paves : semis regularise, puis distance au bord de chaque cellule
    P = r.uniform(0, 1, (64, 2)); g = np.stack([U.ravel(), V.ravel()], 1)[::37]
    for _ in range(14):
        D = np.stack([per(g[:, 0], p[0]) ** 2 + per(g[:, 1], p[1]) ** 2 for p in P], 1); k = D.argmin(1)
        for i in range(len(P)):
            m = g[k == i]
            if len(m): P[i] = (P[i] + ((m - P[i] + 0.5) % 1 - 0.5).mean(0)) % 1
    D = np.stack([np.sqrt(per(U, p[0]) ** 2 + per(V, p[1]) ** 2) for p in P], 0); o = np.sort(D, 0); idn = D.argmin(0); bord = (o[1] - o[0]) * 8; pave = np.clip((bord - 0.055) / 0.16, 0, 1) ** 0.7; pave = ndi.gaussian_filter(pave, 1.2, mode="wrap")
    num = r.permutation(len(P))[idn] / (len(P) - 1.0)
    grain = np.zeros((n, n))
    for k, w in ((40, 1.0), (18, 0.6), (7, 0.35)): q = ndi.gaussian_filter(r.standard_normal((n, n)), k / 2, mode="wrap"); grain += w * q / q.std()
    grain = np.clip(0.5 + grain * 0.16, 0, 1); im = np.stack([h / h.max(), pave, num, grain], -1)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(ROOT, "assets/textures/nuages_sol.png"))


def apercu(g, L):
    """Une vue de dessus, pour verifier le plan."""
    import cv2
    H = g["H"]; im = np.zeros((N, N, 3), np.float32); z = g["zones"]; col = {0: (170, 235, 205), 1: (250, 244, 255), 2: (250, 214, 130), 3: (190, 160, 230), 4: (120, 190, 250), 5: (230, 220, 250)}
    for k, c in col.items(): im[z == k] = c
    gy, gx = np.gradient(H, STEP); im *= np.clip(1 - 0.35 * (gx + gy), 0.55, 1.25)[..., None]; im = cv2.resize(im, (1284, 1284), interpolation=cv2.INTER_LINEAR); q = lambda x, z: (int((x + 80) / 160 * 1284), int((z + 80) / 160 * 1284))
    for t in L["arbres"]: cv2.circle(im, q(t["x"], t["z"]), 11, (255, 150, 190), -1)
    for t in L["rochers"]: cv2.circle(im, q(t["x"], t["z"]), 6, (255, 200, 60), -1)
    for t in L["fleurs"]: cv2.circle(im, q(t["x"], t["z"]), 2, (230, 60, 140), -1)
    for a, b in L["trouvailles"]: cv2.circle(im, q(a, b), 3, (60, 60, 200), -1)
    for b in L["bord"]: cv2.circle(im, q(b[0], b[2]), 9, (255, 255, 255), 2)
    for b in L["lampions"]: cv2.circle(im, q(b[0], b[1]), 5, (255, 160, 0), -1)
    for a, b, c in L["lieux"].values(): cv2.circle(im, q(a, b), int(c * 8), (200, 40, 90), 2)
    for p in L["ponts"]: cv2.line(im, q(*p["a"]), q(*p["b"]), (200, 120, 255), int(p["l"] * 14))
    cv2.imwrite("/tmp/nuages_plan.png", np.clip(im[150:1100, 150:1140], 0, 255).astype(np.uint8)[..., ::-1])


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["sol"]
    if "sol" in quoi: sol()
    if "matiere" in quoi: matiere()
    if "decor" in quoi:
        import nuages_decor
        nuages_decor.faire()
