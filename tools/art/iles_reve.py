"""Les iles revees, a visiter en barque : palmes (ete), givre (hiver), feuilles (automne).

Meme grille que l'ile principale (321 x 321, pas de 0,5 m) : tout le jeu y marche sans changement.
Sorties, pour chaque ile : data/iles/<id>.json, <id>_relief.bin, <id>_zones.bin, assets/models/ile_<id>_sol.glb,
ile_<id>_eau.glb, assets/textures/ile_<id>_sols.png, ile_<id>_eau.png, carte_<id>.png.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(__file__))
import island as I  # noqa: E402
from island import N, SIZE, STEP, X, Z, curve, ground_mesh, sample, save_textures, seg_field, ss, vnoise  # noqa: E402
from meshlib import *  # noqa: E402,F403

ROOT = I.ROOT


class Ile:
    def __init__(s, id_, seed, rad, lobes, dock_x):
        s.id, s.seed, s.dock_x = id_, seed, dock_x
        th = np.arctan2(Z, X); R = np.hypot(X, Z * 1.04)
        coast = rad + sum(a * np.sin(th * k + f) for k, a, f in lobes) + 1.7 * vnoise(seed, 14)
        s.d = coast - R
        s.H = np.interp(s.d, [-16, -8, -3, 0, 3.0, 6.0, 9.0, 12], [-3.4, -2.3, -0.85, 0.0, 0.34, 0.72, 1.10, 1.20]) + ss(7, 13, s.d) * (0.30 * vnoise(seed + 1, 15, 2) + 0.10 * vnoise(seed + 2, 6, 2))
        s.pl = np.full(X.shape, 99.0); s.paths = []; s.fresh = np.full(X.shape, 9.0); s.pools = []; s.flat = []

    def plateau(s, blobs, top, soft=2.6):
        """Haut plateau aux bords rocheux ; blobs = [(x, z, rayon)]."""
        pl = np.minimum.reduce([np.hypot(X - x, Z - z) - r for x, z, r in blobs]); pl = ndi.gaussian_filter(pl, soft) + 0.8 * vnoise(s.seed + 3, 8, 2)
        up = ss(1.2, -0.5, pl); step = ss(3.2, 1.9, pl + 0.7 * vnoise(s.seed + 4, 6, 2)) * 0.55
        s.H = s.H + step * (1 - up) * ss(5, 10, s.d); s.H = s.H * (1 - up) + np.maximum(s.H, top + 0.25 * vnoise(s.seed + 5, 12, 2)) * up
        sea = ss(2.0, -2.0, s.d); s.H = s.H * (1 - sea) + np.minimum(s.H, np.interp(s.d, [-16, -8, -3, 0, 3], [-3.4, -2.3, -0.85, 0, 0.34])) * sea
        s.pl = np.minimum(s.pl, pl)

    def hill(s, x, z, h, r):
        s.H = s.H + h * np.exp(-(((X - x) ** 2 + (Z - z) ** 2) / (r * r))) * ss(3, 9, s.d)

    def path(s, pts, heights=None):
        """Chemin de terre ; heights = [(abscisse 0..1, hauteur)] pour une rampe."""
        c = curve(pts, 60); s.paths.append(c)
        if heights:
            dr, tr = seg_field(c); hr = np.interp(tr, [a for a, _ in heights], [b for _, b in heights])
            w = ss(3.9, 1.8, dr) * ss(heights[1][0] - 0.10, heights[1][0], tr); s.H = s.H * (1 - w) + hr * w

    def level(s, x, z, r0, r1, h):
        w = ss(r1, r0, np.hypot(X - x, Z - z)); s.H = s.H * (1 - w) + h * w; s.flat.append((x, z, r0))

    def pond(s, x, z, r, y=0.78):
        dp = np.hypot((X - x) / 1.1, Z - z) - r + 0.45 * vnoise(s.seed + 7, 5, 2); bed = y - 0.22 - 0.46 * ss(0.0, -1.5, dp); bank = ss(1.5, 0.0, dp)
        s.H = np.where(dp < 0, np.minimum(s.H, bed), s.H * (1 - bank) + np.minimum(s.H, y + 0.10 + 0.42 * np.clip(dp, 0, 1.5) / 1.5) * bank); s.fresh = np.minimum(s.fresh, dp); s.pools.append((x, z, r, y))

    def lagoon(s, x, z, r, mouth):
        """Lagon au niveau de la mer, relie au large par une passe."""
        dl = np.hypot((X - x) / 1.12, Z - z) - r + 0.5 * vnoise(s.seed + 8, 6, 2); dm = seg_field([(x, z), mouth])[0] - 2.3 + 0.4 * vnoise(s.seed + 9, 5, 2)
        q = np.minimum(dl, dm); s.H = np.where(q < 4.2, np.minimum(s.H, np.interp(q, [-5, -2.2, 0, 1.6, 4.2], [-1.35, -0.75, -0.02, 0.36, 1.1])), s.H); s.d = np.minimum(s.d, q + 0.0 * s.d); s.lag = (x, z, r)

    def finish(s):
        s.H = ndi.gaussian_filter(s.H, 0.9); H = s.H; water = (s.fresh < 0) | (H < -0.02)
        pd = np.minimum.reduce([seg_field(p)[0] for p in s.paths]) - 0.66 if s.paths else np.full(X.shape, 9.0)
        for x, z, r in s.flat: pd = np.minimum(pd, np.hypot(X - x, Z - z) - r * 0.55)
        gy, gx = np.gradient(H, STEP); slope = np.hypot(gx, gy)
        sand = np.where(H > 2.4, -3, 6.6 - s.d + 1.2 * vnoise(s.seed + 11, 8, 2)); sand = np.maximum(sand, (0.34 - np.clip(s.fresh, 0, 2)) * 1.6 - 0.1)
        pd = np.where(H < 0.5, 3.0, pd)
        rock = (slope - 1.02) * 2.4; enc = lambda f: np.clip(0.5 + f / 4.0, 0, 1); tone = 0.5 + 0.5 * (0.6 * vnoise(s.seed + 12, 12, 2) + 0.4 * vnoise(s.seed + 13, 5, 2))
        zones = np.zeros((N, N), np.uint8); zones[sand > 0] = 1; zones[pd < 0] = 2; zones[rock > 0] = 3; zones[(s.fresh < 0.7) & (s.fresh >= 0)] = 5; zones[water] = 4
        eau = np.full((N, N), -100.0)
        for x, z, r, y in s.pools: m = (s.fresh < 0.02) & (np.hypot(X - x, Z - z) < r * 1.8) & (H < y - 0.03); eau[m] = y
        return dict(H=H, d=s.d, pl=s.pl, fresh=s.fresh, pd=pd, sand=sand, rock=rock, slope=slope, zones=zones, enc=enc, tone=tone, eau=eau, courant=np.zeros((N, N, 2)))


def scatter(g, L, rng, trees, rocks_n, bushes_n, beds, mush_n, shore_n, drops_n):
    """Memes regles que l'ile principale : chaque chose a sa place, rien ne se touche."""
    placed = []; val = lambda k, x, z: float(sample(g[k], x, z)[0]); free = lambda x, z, r: all((x - a) ** 2 + (z - b) ** 2 > (r + c) ** 2 for a, b, c in placed)
    ok = lambda x, z, path=1.0, water=1.4, slope=0.45: val("slope", x, z) < slope and val("pd", x, z) > path and val("fresh", x, z) > water
    for k, r in (("depart", 3.0), ("secret", 1.9), ("stele", 2.2)): placed.append((L[k][0], L[k][1], r))
    placed.append((L["ponton"]["x"], L["ponton"]["z"], 3.0)); spot = lambda e=27: rng.uniform(-e, e, 2); out = dict(arbres=[], rochers=[], buissons=[], fleurs=[], champignons=[], rivage=[], trouvailles=[])
    for kinds, n, cond, gap, s0, s1 in trees:
        c = 0
        for _ in range(9000):
            if c >= n: break
            x, z = spot()
            if not cond(val, x, z) or not ok(x, z) or not free(x, z, gap): continue
            placed.append((x, z, gap)); out["arbres"].append(dict(t=kinds[int(rng.integers(len(kinds)))], x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(rng.uniform(s0, s1)), 2))); c += 1
    for _ in range(9000):
        if len(out["rochers"]) >= rocks_n: break
        x, z = spot(30); h, d = val("H", x, z), val("d", x, z); edge = -0.5 < h < 0.2 and -3 < d < 1; inland = h > 0.95 and d > 6 and rng.uniform() < 0.5
        if not (edge and rng.uniform() < 0.35 or inland) or val("fresh", x, z) < 1.2 or val("pd", x, z) < 1.3 or val("slope", x, z) > 0.6 or not free(x, z, 0.9): continue
        s = rng.uniform(0.7, 1.35); out["rochers"].append(dict(t="rocher%d" % rng.integers(1, 4), x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(s), 2))); placed.append((x, z, 0.75 * s))
    for _ in range(9000):
        if len(out["buissons"]) >= bushes_n: break
        x, z = spot()
        if val("H", x, z) < 0.95 or val("sand", x, z) > -0.4 or not ok(x, z, 0.9, 1.0) or not free(x, z, 0.95): continue
        out["buissons"].append(dict(t=["buisson", "buisson_fleuri", "buisson_baies"][int(rng.integers(3))], x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(rng.uniform(0.85, 1.2)), 2))); placed.append((x, z, 0.9))
    for kind, n, cols in beds:
        bx, bz = 0, 0
        for _ in range(4000):
            bx, bz = spot(22)
            if val("H", bx, bz) > 0.95 and val("sand", bx, bz) < -0.8 and ok(bx, bz, 1.0, 1.0) and free(bx, bz, 1.0): break
        c = 0
        for _ in range(400):
            if c >= n: break
            a = rng.uniform(0, 2 * np.pi); q = np.sqrt(rng.uniform()) * 1.9; x, z = bx + np.cos(a) * q, bz + np.sin(a) * q
            if val("sand", x, z) > -0.3 or not ok(x, z, 0.35, 0.7, 0.55) or any((x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.18 for f in out["fleurs"]) or not free(x, z, 0.1): continue
            out["fleurs"].append(dict(t=kind, c=int(cols[int(rng.integers(len(cols)))]), x=round(float(x), 2), z=round(float(z), 2))); c += 1
    def points(n, gap, test, key, wrap):
        for _ in range(20000):
            if len(out[key]) >= n: break
            x, z = spot(31)
            if not test(x, z) or not free(x, z, 0.4): continue
            pts = [(q["x"], q["z"]) if isinstance(q, dict) else q for q in out[key]]
            if any((x - a) ** 2 + (z - b) ** 2 < gap * gap for a, b in pts): continue
            out[key].append(wrap(round(float(x), 2), round(float(z), 2)))
    points(mush_n, 2.4, lambda x, z: val("H", x, z) > 0.95 and val("sand", x, z) < -0.5 and ok(x, z, 0.5, 0.8), "champignons", lambda x, z: dict(x=x, z=z))
    points(shore_n, 2.2, lambda x, z: 0.05 < val("H", x, z) < 0.55 and val("sand", x, z) > 1.0 and val("slope", x, z) < 0.35 and val("fresh", x, z) > 0.8, "rivage", lambda x, z: [x, z])
    points(drops_n, 2.8, lambda x, z: val("H", x, z) > 0.95 and ok(x, z, 0.4, 0.9), "trouvailles", lambda x, z: [x, z])
    return out


low = lambda v, x, z: 0.95 < v("H", x, z) < 2.6 and v("sand", x, z) < -0.7
high = lambda v, x, z: v("H", x, z) > 3.4 and v("d", x, z) > 3
sandy = lambda v, x, z: 0.45 < v("H", x, z) < 1.05 and v("sand", x, z) > 0.5


def palmes():
    s = Ile("palmes", 310, 28.0, ((2, 2.6, 0.5), (3, 2.0, -0.9), (5, 1.2, 1.1)), -8.0)
    s.plateau([(-9, -12, 6.5), (-3, -15, 5.0)], 4.6); s.lagoon(8.5, 2.5, 6.6, (33, 10))
    s.path([(-8, 26), (-8.6, 18), (-11, 10), (-12, 3), (-6, -2), (-2, -5)]); s.path([(-12, 3), (-19, -1), (-20, -8), (-17, -13), (-12, -14)], [(0, 1.2), (0.36, 1.3), (0.82, 4.55), (1, 4.6)])
    s.level(-12, 3, 1.8, 3.6, 1.2); s.level(-6.5, -15.5, 1.6, 3.2, 4.65); g = s.finish()
    L = dict(nom="L'île aux Palmes", saison="ete", depart=[-8, 20.5], ponton=dict(x=-8.0, z=26), secret=[17.5, -9.5, 235], stele=[-6.5, -15.5, 0], lagon=[8.5, 2.5, 6.6])
    return s, g, L, dict(trees=[(["palmier"], 26, sandy, 2.4, 0.9, 1.2), (["palmier", "palmier", "oranger", "citronnier"], 16, low, 1.9, 0.9, 1.12), (["palmier", "pecher"], 6, high, 1.9, 0.85, 1.0)], rocks_n=16, bushes_n=14, beds=[("cosmos", 9, (4, 5, 6)), ("tulipe", 8, (4, 5)), ("marguerite", 9, (4, 5)), ("cosmos", 7, (0, 2, 5))], mush_n=4, shore_n=40, drops_n=18)


def givre():
    s = Ile("givre", 420, 27.0, ((2, 2.2, -0.4), (3, 2.4, 0.7), (4, 1.4, 2.1)), 5.0)
    s.plateau([(2, -14, 7.0), (-7, -13, 6.0), (10, -10, 4.5)], 5.2); s.pond(-6.5, 5.5, 4.4)
    s.path([(5, 26), (5.4, 18), (4, 11), (8, 5), (15, 2), (18, -4), (15, -9), (10, -11)], [(0, 1.1), (0.52, 1.25), (0.90, 5.15), (1, 5.2)]); s.path([(4, 11), (-1, 10), (-6, 12), (-13, 9)])
    s.level(4, 11, 1.8, 3.4, 1.22); s.level(-4.5, -15, 1.6, 3.0, 5.25); g = s.finish()
    L = dict(nom="L'île de Givre", saison="hiver", depart=[5, 20.0], ponton=dict(x=5.0, z=26), secret=[-17.5, -3.5, 90], stele=[-4.5, -15.0, 0], bassin=[-6.5, 5.5, 4.4], niveau_bassin=0.78)
    return s, g, L, dict(trees=[(["sapin"], 24, low, 1.7, 0.85, 1.25), (["sapin"], 13, high, 1.7, 0.8, 1.15)], rocks_n=30, bushes_n=8, beds=[("jacinthe", 9, (4, 5, 6)), ("jacinthe", 8, (0, 4)), ("jacinthe", 8, (5, 6))], mush_n=5, shore_n=30, drops_n=22)


def feuilles():
    s = Ile("feuilles", 530, 29.0, ((2, 2.0, 1.4), (3, 1.6, 0.2), (5, 1.6, -0.6)), -3.0)
    s.hill(-11, -8, 2.6, 8.0); s.hill(11, -11, 3.0, 7.0); s.hill(13, 8, 1.8, 6.0); s.pond(-1.0, -4.0, 3.9); s.pond(-14.5, 9.5, 2.6)
    s.path([(-3, 27), (-3.4, 19), (-5, 11), (-8, 3), (-9, -7), (-3, -13), (5, -14), (11, -11)]); s.path([(-5, 11), (3, 8), (10, 4), (14, -3), (11, -11)]); s.path([(3, 8), (9, 13), (15, 12)])
    s.level(-5, 11, 1.7, 3.4, 1.25); g = s.finish()
    h = float(sample(g["H"], 11.0, -13.6)[0])
    L = dict(nom="L'île des Mille Feuilles", saison="automne", depart=[-3, 21.0], ponton=dict(x=-3.0, z=27), secret=[20.0, 3.0, 270], stele=[11.0, -13.8, 0], bassin=[-1.0, -4.0, 3.9], niveau_bassin=0.78, etang=[-14.5, 9.5, 2.6])
    return s, g, L, dict(trees=[(["cerisier", "pommier", "poirier", "pommier"], 40, lambda v, x, z: 0.95 < v("H", x, z) < 5 and v("sand", x, z) < -0.7, 1.7, 0.85, 1.18), (["sapin"], 9, low, 1.7, 0.85, 1.1)], rocks_n=16, bushes_n=18, beds=[("marguerite", 9, (4, 5, 6)), ("cosmos", 9, (4, 6)), ("marguerite", 8, (0, 5))], mush_n=22, shore_n=26, drops_n=26)


def island_card(id_, L, g):
    """Carte illustree : meme dessin que celle de l'ile principale, avec les couleurs de la saison."""
    import identite as D
    from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
    pal = {"ete": ("#b7dd7e", "#8cc874"), "hiver": ("#eef4fb", "#d5e2f2"), "automne": ("#e6b95f", "#d98f4c")}[L["saison"]]; tr = {"ete": ("#5cae72", "#8ed07c"), "hiver": ("#5f93a3", "#a9cfd8"), "automne": ("#d9713a", "#f2a04e")}[L["saison"]]
    ext, P, n = 72.0, 760, N; k0 = (SIZE - ext) / 2 / SIZE * (n - 1); k1 = (SIZE + ext) / 2 / SIZE * (n - 1); ii = np.linspace(k0, k1, P); XX, YY = np.meshgrid(ii, ii); H, Zo = g["H"], g["zones"]; c = lambda x: np.array(D.rgb(x), np.float32)
    h = map_coordinates(H, [YY, XX], order=1); soft = lambda m, s=1.0: np.clip((gaussian_filter(map_coordinates(m.astype(np.float32), [YY, XX], order=1), 2.6 * s) - 0.5) * 5 + 0.5, 0, 1)[..., None]
    land = np.clip((gaussian_filter(h, 2.0) + 0.02) * 9 + 0.5, 0, 1)[..., None]; dist = distance_transform_edt(land[..., 0] < 0.5) / P * ext; ring = 0.5 + 0.5 * np.cos(np.clip(dist, 0, 9) * 1.9); ring = gaussian_filter((ring > 0.86) * np.clip(1 - dist / 8, 0, 1), 1.0)[..., None]
    t = np.clip(dist / 16, 0, 1)[..., None]; sea = c("#8fd3e6") * (1 - t) + c("#6fbfe0") * t; img = sea * (1 - ring * 0.55) + ring * 0.55; ground = np.broadcast_to(c("#ffe9bf") if L["saison"] != "hiver" else c("#f3ead8"), img.shape).copy()
    gr = soft((Zo == 0) | (Zo == 2) | (Zo == 3)); lv = np.clip(gaussian_filter(h, 3) / 6.5, 0, 1)[..., None]; ground = ground * (1 - gr) + (c(pal[0]) * (1 - lv) + c(pal[1]) * lv) * gr; gy, gx = np.gradient(gaussian_filter(h, 2.2)); sh = np.clip((-gx - gy) * 1.6, -0.35, 0.30)[..., None]
    rk = soft(Zo == 3); ground = ground * (1 - rk) + c("#b9aed0") * rk; pa = soft(Zo == 2, 1.2); ground = ground * (1 - pa) + c("#f4dcae") * pa; ground = ground * (1 + sh * 0.55); img = img * (1 - land) + ground * land; fr = soft((g["fresh"] < 0), 0.9); img = img * (1 - fr) + c("#7cc9e4") * fr; ed = np.clip(1 - np.abs(land[..., 0] - 0.5) * 2, 0, 1)[..., None]; img = img * (1 - ed * 0.55) + c("#fffaf0") * ed * 0.55
    a = np.concatenate([img[..., ::-1].clip(0, 1) * 255, np.full((P, P, 1), 255.0)], -1).astype(np.uint8); s = D.cairo.ImageSurface.create_for_data(bytearray(a.tobytes()), D.cairo.FORMAT_ARGB32, P, P); q = D.cairo.Context(s); to = lambda x, z: ((x + ext / 2) / ext * P, (z + ext / 2) / ext * P)
    for t in sorted(L["arbres"], key=lambda t: t["z"]):
        x, y = to(t["x"], t["z"]); r = 15 * t["s"]; q.arc(x + 2, y + 4, r, 0, 7); q.set_source_rgba(0.2, 0.25, 0.4, 0.16); q.fill(); col = ("#3f8a70", "#8fc4b4") if t["t"] == "sapin" else (("#7fbf5e", "#b4df80") if t["t"] == "palmier" else tr)
        q.arc(x, y, r, 0, 7); q.set_source_rgb(*D.rgb(col[0])); q.fill(); q.arc(x - r * 0.2, y - r * 0.28, r * 0.66, 0, 7); q.set_source_rgb(*D.rgb(col[1])); q.fill()
    for r_ in L["rochers"]: x, y = to(r_["x"], r_["z"]); q.arc(x, y, 6 * r_["s"], 0, 7); q.set_source_rgb(*D.rgb("#b4acc6")); q.fill()
    x, y = to(L["ponton"]["x"], L["ponton"]["z"] - 0.8); q.rectangle(x - 11, y, 22, 11 / ext * P); q.set_source_rgb(*D.rgb("#c98f63")); q.fill(); im = D.to_pil(s).convert("RGB")
    from PIL import ImageDraw
    m = Image.new("L", (P * 2, P * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, P * 2 - 1, P * 2 - 1), 92, fill=255); im.putalpha(m.resize((P, P), Image.LANCZOS)); im.save(os.path.join(ROOT, "assets/textures/carte_%s.png" % id_))


def main():
    os.makedirs(os.path.join(ROOT, "data/iles"), exist_ok=True); shots = []
    for fn in (palmes, givre, feuilles):
        s, g, L, sc = fn(); rng = np.random.default_rng(s.seed); z = 10.0
        while float(sample(g["H"], L["ponton"]["x"], z)[0]) > 0.56 and z < 44: z += 0.25
        L["ponton"]["z"] = round(z, 2); L["depart"][1] = round(z - 2.4, 2)
        L.update(scatter(g, L, rng, **sc)); L.update(id=s.id, taille=SIZE, pas=STEP, n=N, chemins=[[[round(float(a), 2), round(float(b), 2)] for a, b in p[::3]] for p in s.paths])
        g["H"].astype("<f4").tofile(os.path.join(ROOT, "data/iles/%s_relief.bin" % s.id)); g["zones"].tofile(os.path.join(ROOT, "data/iles/%s_zones.bin" % s.id)); json.dump(L, open(os.path.join(ROOT, "data/iles/%s.json" % s.id), "w"), ensure_ascii=False, separators=(",", ":"))
        save_textures(g, "ile_%s_sols" % s.id, "ile_%s_eau" % s.id); ground_mesh(g, "ile_%s_sol" % s.id, 14000)
        I.save_water(g, "data/iles/%s" % s.id)
        island_card(s.id, L, g); print(s.id, {k: len(L[k]) for k in ("arbres", "rochers", "buissons", "fleurs", "champignons", "rivage", "trouvailles")}, "secret h=%.2f" % sample(g["H"], *L["secret"][:2])[0], "stele h=%.2f" % sample(g["H"], *L["stele"][:2])[0], "ponton", L["ponton"], "depart h=%.2f" % sample(g["H"], *L["depart"])[0])
        shots.append(Image.open(os.path.join(ROOT, "assets/textures/carte_%s.png" % s.id)).convert("RGB"))
    W = Image.new("RGB", (760 * 3, 760)); [W.paste(im, (760 * k, 0)) for k, im in enumerate(shots)]; W.save("/tmp/iles.png")


if __name__ == "__main__":
    main()
