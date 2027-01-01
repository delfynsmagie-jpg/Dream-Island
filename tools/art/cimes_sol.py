"""Le sol des deux iles du bout du monde : l'ile du Volcan et l'ile du Grand Froid. Meme grille et memes regles que les iles revees
(iles_reve.py) ; ce qui change, ce sont les terrasses, le lit de lave et le lac gele.

Usage : python3 tools/art/cimes_sol.py [volcan] [froid]
Sorties, pour chaque ile : data/iles/<id>*.json/.bin, assets/models/ile_<id>_sol.glb, assets/textures/ile_<id>_*.png, carte_<id>.png
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import island as I  # noqa: E402
import iles_reve as R  # noqa: E402
from island import N, SIZE, STEP, X, Z, curve, ground_mesh, sample, save_textures, seg_field, ss, vnoise  # noqa: E402
from iles_reve import Ile, scatter  # noqa: E402

ROOT = I.ROOT


class Cime(Ile):
    def terrasse(s, blobs, top, soft=2.2, marche=0.55):
        """Une terrasse posee sur la precedente : bords rocheux, dessus presque plat."""
        pl = np.minimum.reduce([np.hypot((X - x) / kx, Z - z) - r for x, z, r, kx in blobs]); pl = ndi.gaussian_filter(pl, soft) + 0.7 * vnoise(s.seed + int(top * 10), 7, 2); up = ss(0.9, -0.6, pl)
        pied = ss(2.8, 1.7, pl + 0.6 * vnoise(s.seed + 41 + int(top * 10), 6, 2)) * marche; s.H = s.H + pied * (1 - up) * ss(5, 10, s.d)
        s.H = s.H * (1 - up) + np.maximum(s.H, top + 0.16 * vnoise(s.seed + 5 + int(top), 12, 2)) * up; sea = ss(2.0, -2.0, s.d)
        s.H = s.H * (1 - sea) + np.minimum(s.H, np.interp(s.d, [-16, -8, -3, 0, 3], [-3.4, -2.3, -0.85, 0, 0.34])) * sea; s.pl = np.minimum(s.pl, pl)

    def rampe(s, pts, heights, large=2.1):
        """Un chemin qui monte : le sol s'y plie sur toute sa largeur."""
        c = curve(pts, 80); s.paths.append(c); dr, tr = seg_field(c); hr = np.interp(tr, [a for a, _ in heights], [b for _, b in heights]); w = ss(large + 1.7, large - 0.2, dr); s.H = s.H * (1 - w) + hr * w

    def lit(s, pts, w=1.35, creux=0.95):
        """Le lit de la lave : il suit la pente, plus bas que ses rives. Rend le trace, avec la hauteur du fond."""
        c = curve(pts, 140); dr, tr = seg_field(c); long_ = np.array([float(sample(ndi.gaussian_filter(s.H, 2.0), a, b)[0]) for a, b in c]); h = np.minimum.accumulate(ndi.gaussian_filter1d(long_, 3.0)); fond = np.maximum(h - creux, -0.9)
        hb = np.interp(tr, np.linspace(0, 1, len(c)), fond); k = ss(w + 0.55, w - 0.15, dr); s.H = s.H * (1 - k) + np.minimum(s.H, hb) * k; s.lave = [[round(float(a), 2), round(float(b), 2), round(float(q), 2)] for (a, b), q in zip(c, fond)]; s.d_lave = dr


def volcan():
    s = Cime("volcan", 640, 37.5, ((2, 2.2, 0.3), (3, 1.9, 1.3), (5, 1.3, -0.7)), -7.0)
    s.terrasse([(-1, -15, 16.5, 1.25), (15, -11, 8.5, 1.0), (-17, -9, 7.5, 1.0)], 3.4); s.terrasse([(0, -22, 11.5, 1.35), (9, -18, 6.5, 1.0)], 6.8)
    s.pond(-21.5, 8.5, 3.6, 0.92)                                                     # la source chaude
    s.path([(-7, 34), (-7.4, 27), (-5.5, 19), (-6.5, 12)])
    s.rampe([(-6.5, 12), (-12.5, 9.5), (-18.0, 3.6), (-18.6, -2.8), (-13.5, -6.4), (-7.0, -7.2)], [(0, 1.2), (0.22, 1.25), (0.72, 3.5), (1, 3.5)])
    s.path([(-7.0, -7.2), (-1.9, -7.6), (4.5, -7.8), (10.5, -8.6)])
    s.rampe([(10.5, -8.6), (16.8, -9.0), (18.6, -13.4), (14.4, -17.2), (7.5, -16.2), (1.2, -14.9)], [(0, 3.5), (0.16, 3.5), (0.66, 6.85), (1, 6.9)])
    s.path([(-5.5, 19), (2.5, 16.5), (10.5, 13.0), (13.0, 9.4), (13.4, 1.4), (19.0, -2.6), (26.5, -4.8)]); s.path([(-6.5, 12), (-13, 14.5), (-18.8, 14.0)])
    s.level(-6.2, 15, 2.0, 4.2, 1.2); s.level(1.0, -15.1, 2.6, 4.6, 6.9); s.level(-19.5, 14.6, 1.8, 3.4, 1.2); s.level(27.0, -5.0, 2.0, 3.8, 1.35); s.level(-20.5, -10.0, 1.8, 3.4, 3.5)
    s.lit([(-7.5, -19.0), (-7.2, -14.6), (-3.2, -9.6), (-0.4, -5.6), (1.6, -1.2), (6.0, 3.0), (13.0, 5.2), (21.0, 5.6), (29.0, 8.2), (40.0, 11.0)], 1.62, 1.22)
    g = s.finish()
    L = dict(nom="L'île du Volcan", saison="ete", climat="chaud", portee=58, depart=[-7, 26], ponton=dict(x=-7.0, z=34), secret=[25.0, 15.5, 235], stele=[-9.2, 19.6, 0], bassin=[-21.5, 8.5, 3.6], niveau_bassin=0.92,
             porte=[1.0, -16.0], cime=[1.0, -27.0], braseros=[[27.0, -5.0], [-20.5, -10.0], [4.5, 21.5]], maison=[-19.5, 14.6], lave=s.lave, ponts=[[-1.95, -7.6, 90, 3.55], [13.25, 5.25, 0, 1.25]])
    return s, g, L, dict(trees=[(["palmier"], 9, R.sandy, 2.4, 0.9, 1.15)], rocks_n=44, bushes_n=0, beds=[], mush_n=0, shore_n=26, drops_n=34)


def froid():
    s = Cime("froid", 750, 37.5, ((2, 2.3, -0.5), (3, 2.0, 0.6), (4, 1.4, 2.0)), 6.0)
    s.terrasse([(1, -15, 16.0, 1.3), (-16, -10, 8.5, 1.0), (17, -9, 7.0, 1.0)], 3.6); s.terrasse([(0, -23, 11.5, 1.45), (-9, -18, 6.5, 1.0)], 7.2)
    s.pond(-4.5, 10.5, 6.4, 0.86)                                                     # le lac gele
    s.path([(6, 34), (6.6, 27), (6.8, 20), (6.2, 13)])
    s.rampe([(6.2, 13), (12.0, 9.6), (18.0, 4.6), (19.0, -2.2), (13.6, -6.6), (7.0, -7.4)], [(0, 1.2), (0.22, 1.25), (0.72, 3.7), (1, 3.7)])
    s.path([(7.0, -7.4), (0.5, -7.2), (-6.0, -7.8), (-11.0, -8.6)])
    s.rampe([(-11.0, -8.6), (-17.2, -9.2), (-19.0, -13.6), (-14.6, -17.4), (-7.6, -16.4), (-1.2, -15.0)], [(0, 3.7), (0.16, 3.7), (0.66, 7.25), (1, 7.3)])
    s.path([(6.8, 20), (15.0, 17.5), (21.5, 15.0)]); s.path([(6.8, 20), (0.5, 21.5), (-9.5, 21.0), (-18.0, 17.0), (-22.0, 9.5)]); s.path([(13.6, -6.6), (19.5, -8.8), (24.0, -8.6)])
    s.level(6.6, 20, 2.0, 4.0, 1.2); s.level(-1.0, -14.0, 3.7, 5.3, 7.3); s.level(21.5, 15.0, 2.0, 3.8, 1.2); s.level(-22.2, 9.2, 1.8, 3.4, 1.25); s.level(24.0, -8.6, 1.8, 3.4, 3.7)
    g = s.finish()
    L = dict(nom="L'île du Grand Froid", saison="hiver", climat="froid", portee=58, depart=[6, 26], ponton=dict(x=6.0, z=34), secret=[-25.5, -2.0, 90], stele=[9.6, 21.8, 0], bassin=[-4.5, 10.5, 6.4], niveau_bassin=0.86,
             porte=[-1.0, -16.2], cime=[-1.0, -28.0], blocs=[[-22.2, 9.2], [24.0, -8.6], [-3.6, 24.0]], maison=[21.5, 15.0])
    return s, g, L, dict(trees=[(["sapin"], 30, R.low, 1.8, 0.85, 1.3), (["sapin"], 16, lambda v, x, z: v("H", x, z) > 3.2 and v("d", x, z) > 4 and np.hypot(x + 1, z + 28) > 15.5, 1.8, 0.8, 1.15)], rocks_n=42, bushes_n=0, beds=[], mush_n=0, shore_n=24, drops_n=36)


def creuser(g, L):
    """Le vrai lit de la lave, une fois l'ile lissee et tout pose : elle coule un peu sous ses rives, passe sous les ponts, et tombe la ou le sol
    tombe, meme si elle prend la falaise de biais. Sans cela le sol la recouvrait au pied des marches. Rend le trace, avec la hauteur du fond."""
    H0 = g["H"]; P = np.array([[a, b] for a, b, _ in L["lave"]]); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); nx = np.stack([-T[:, 1], T[:, 0]], 1)
    large = np.array([[float(sample(H0, *(p + q * c))[0]) for c in (-2.35, -2.0, 2.0, 2.35)] for p, q in zip(P, nx)])
    ici = np.array([float(sample(H0, *p)[0]) for p in P]); s = np.minimum(large.min(1) - 0.30, ici + 0.58)          # le dessus de la lave
    for x, z, yaw, h in L["ponts"]:
        u = np.array([np.sin(np.radians(yaw)), np.cos(np.radians(yaw))]); d = P - [x, z]; s = np.where((np.abs(d @ [u[1], -u[0]]) < 2.1) & (np.abs(d @ u) < 3.4), np.minimum(s, h - 0.42), s)
    s = np.minimum.accumulate(s); s = np.minimum(s, np.minimum.accumulate(ndi.gaussian_filter1d(s, 1.2))); fin = np.array([q for _, _, q in L["lave"]]) + 0.58; s = np.where(fin < 0.5, np.minimum(s, fin), s); fond = s - 0.58
    dr, tr = seg_field(P); long_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); hb = np.interp(tr, long_ / long_[-1], fond); k = ss(2.22, 1.50, dr); bol = hb + 0.16 * np.clip(dr / 1.5, 0, 1) ** 2
    H = H0 * (1 - k) + np.minimum(H0, bol) * k; g["H"] = H; gy, gx = np.gradient(H, STEP); g["slope"] = np.hypot(gx, gy); mien = np.abs(H - H0) > 0.01
    g["rock"] = np.where(mien, np.maximum(g["rock"], (g["slope"] - 0.9) * 2.4), g["rock"]); g["zones"] = np.where(mien & (g["rock"] > 0) & (g["zones"] != 4), 3, g["zones"]).astype(np.uint8)
    return [[round(float(a), 2), round(float(b), 2), round(float(q), 2)] for (a, b), q in zip(P, fond)]


def garder(L, clairs):
    """Rien ne pousse devant les portes, sur la lave ou sous la montagne."""
    for k in ("arbres", "rochers", "buissons", "fleurs", "champignons"): L[k] = [q for q in L[k] if all(np.hypot(q["x"] - a, q["z"] - b) > r for a, b, r in clairs)]
    for k in ("rivage", "trouvailles"): L[k] = [q for q in L[k] if all(np.hypot(q[0] - a, q[1] - b) > r for a, b, r in clairs)]


def main(noms):
    for fn in (volcan, froid):
        if noms and fn.__name__ not in noms: continue
        s, g, L, sc = fn(); rng = np.random.default_rng(s.seed); z = 14.0
        while float(sample(g["H"], L["ponton"]["x"], z)[0]) > 0.56 and z < 50: z += 0.25
        L["ponton"]["z"] = round(z, 2); L["depart"][1] = round(z - 2.4, 2); big = lambda e=27: rng.uniform(-e * 1.32, e * 1.32, 2)
        L.update(scatter(g, L, rng, **sc) if False else semer(g, L, rng, big, **sc)); L.update(id=s.id, taille=SIZE, pas=STEP, n=N, chemins=[[[round(float(a), 2), round(float(b), 2)] for a, b in p[::3]] for p in s.paths])
        if "lave" in L:                                                                  # la lave suit le vrai fond, une fois tout lisse
            f = np.array([float(sample(g["H"], a, b)[0]) for a, b, _ in L["lave"]]); f = np.maximum(np.minimum.accumulate(f + 0.05), f - 0.10); L["lave"] = [[a, b, round(float(q), 2)] for (a, b, _), q in zip(L["lave"], f)]
        clairs = [(L["cime"][0], L["cime"][1], 14.6), (L["porte"][0], L["porte"][1] + 2.5, 3.2), (L["maison"][0], L["maison"][1], 3.6)] + [(a, b, 2.4) for a, b in L.get("braseros", L.get("blocs", []))] + [(a, b, 1.9) for a, b, _ in L.get("lave", [])[::4]]
        if s.id == "froid": clairs += [(-4.5, 10.5, 7.2), (L["porte"][0], L["porte"][1] + 3.1, 4.4)]      # le lac, et le parvis gele devant la porte
        garder(L, clairs)
        if "lave" in L: L["lave"] = creuser(g, L)
        g["H"].astype("<f4").tofile(os.path.join(ROOT, "data/iles/%s_relief.bin" % s.id)); g["zones"].tofile(os.path.join(ROOT, "data/iles/%s_zones.bin" % s.id)); json.dump(L, open(os.path.join(ROOT, "data/iles/%s.json" % s.id), "w"), ensure_ascii=False, separators=(",", ":"))
        save_textures(g, "ile_%s_sols" % s.id, "ile_%s_eau" % s.id); ground_mesh(g, "ile_%s_sol" % s.id, 17000); I.save_water(g, "data/iles/%s" % s.id); carte(s.id, L, g)
        print(s.id, {k: len(L[k]) for k in ("arbres", "rochers", "rivage", "trouvailles")}, "ponton", L["ponton"], "depart h=%.2f" % sample(g["H"], *L["depart"])[0], "porte h=%.2f" % sample(g["H"], L["porte"][0], L["porte"][1] + 2)[0], "secret h=%.2f" % sample(g["H"], *L["secret"][:2])[0], "stele h=%.2f" % sample(g["H"], *L["stele"][:2])[0],
              "maison h=%.2f" % sample(g["H"], *L["maison"])[0], "reperes", [round(float(sample(g["H"], a, b)[0]), 2) for a, b in L.get("braseros", L.get("blocs", []))])


def semer(g, L, rng, spot, trees, rocks_n, bushes_n, beds, mush_n, shore_n, drops_n):
    """Comme « scatter », sur une ile plus grande, et sans toucher a la roche des terrasses."""
    placed = []; val = lambda k, x, z: float(sample(g[k], x, z)[0]); free = lambda x, z, r: all((x - a) ** 2 + (z - b) ** 2 > (r + c) ** 2 for a, b, c in placed)
    ok = lambda x, z, path=1.0, water=1.4, slope=0.45: val("slope", x, z) < slope and val("pd", x, z) > path and val("fresh", x, z) > water
    for k, r in (("depart", 3.0), ("secret", 1.9), ("stele", 2.2)): placed.append((L[k][0], L[k][1], r))
    placed.append((L["ponton"]["x"], L["ponton"]["z"], 3.0)); out = dict(arbres=[], rochers=[], buissons=[], fleurs=[], champignons=[], rivage=[], trouvailles=[])
    for kinds, n, cond, gap, s0, s1 in trees:
        c = 0
        for _ in range(14000):
            if c >= n: break
            x, z = spot()
            if not cond(val, x, z) or not ok(x, z) or not free(x, z, gap): continue
            placed.append((x, z, gap)); out["arbres"].append(dict(t=kinds[int(rng.integers(len(kinds)))], x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(rng.uniform(s0, s1)), 2))); c += 1
    for _ in range(16000):
        if len(out["rochers"]) >= rocks_n: break
        x, z = spot()
        if val("H", x, z) < 0.95 or val("d", x, z) < 4 or val("fresh", x, z) < 1.2 or val("pd", x, z) < 1.2 or val("slope", x, z) > 0.55 or not free(x, z, 1.0): continue
        s = rng.uniform(0.75, 1.35); out["rochers"].append(dict(t="rocher%d" % rng.integers(1, 4), x=round(float(x), 2), z=round(float(z), 2), r=int(rng.integers(360)), s=round(float(s), 2))); placed.append((x, z, 0.8 * s))
    def points(n, gap, test, key):
        for _ in range(26000):
            if len(out[key]) >= n: break
            x, z = spot(31)
            if not test(x, z) or not free(x, z, 0.4) or any((x - a) ** 2 + (z - b) ** 2 < gap * gap for a, b in out[key]): continue
            out[key].append([round(float(x), 2), round(float(z), 2)])
    points(shore_n, 2.4, lambda x, z: 0.05 < val("H", x, z) < 0.55 and val("sand", x, z) > 1.0 and val("slope", x, z) < 0.35 and val("fresh", x, z) > 0.8, "rivage")
    points(drops_n, 3.0, lambda x, z: val("H", x, z) > 0.95 and ok(x, z, 0.4, 0.9), "trouvailles")
    return out


def carte(id_, L, g):
    """La carte illustree : cendre et lave d'un cote, neige et glace de l'autre."""
    import identite as D
    from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
    chaud = L["climat"] == "chaud"; pal = ("#8a7682", "#5d4c5c") if chaud else ("#f3f8ff", "#cfe0f4"); ext, P, n = 92.0, 760, N; k0 = (SIZE - ext) / 2 / SIZE * (n - 1); k1 = (SIZE + ext) / 2 / SIZE * (n - 1); ii = np.linspace(k0, k1, P); XX, YY = np.meshgrid(ii, ii); H, Zo = g["H"], g["zones"]; c = lambda x: np.array(D.rgb(x), np.float32)
    h = map_coordinates(H, [YY, XX], order=1); soft = lambda m, s=1.0: np.clip((gaussian_filter(map_coordinates(m.astype(np.float32), [YY, XX], order=1), 2.4 * s) - 0.5) * 5 + 0.5, 0, 1)[..., None]
    land = np.clip((gaussian_filter(h, 2.0) + 0.02) * 9 + 0.5, 0, 1)[..., None]; dist = distance_transform_edt(land[..., 0] < 0.5) / P * ext; ring = 0.5 + 0.5 * np.cos(np.clip(dist, 0, 9) * 1.9); ring = gaussian_filter((ring > 0.86) * np.clip(1 - dist / 8, 0, 1), 1.0)[..., None]
    t = np.clip(dist / 16, 0, 1)[..., None]; sea = c("#8fd3e6" if chaud else "#a9d6ee") * (1 - t) + c("#6fbfe0" if chaud else "#7fb4dd") * t; img = sea * (1 - ring * 0.55) + ring * 0.55; ground = np.broadcast_to(c("#4b4252" if chaud else "#e3ecf6"), img.shape).copy()
    gr = soft((Zo == 0) | (Zo == 2) | (Zo == 3)); lv = np.clip(gaussian_filter(h, 3) / 8.0, 0, 1)[..., None]; ground = ground * (1 - gr) + (c(pal[0]) * (1 - lv) + c(pal[1]) * lv) * gr; gy, gx = np.gradient(gaussian_filter(h, 2.2)); sh = np.clip((-gx - gy) * 1.5, -0.35, 0.30)[..., None]
    rk = soft(Zo == 3); ground = ground * (1 - rk) + c("#3a3040" if chaud else "#9fb6d8") * rk; pa = soft(Zo == 2, 1.2); ground = ground * (1 - pa) + c("#c98a62" if chaud else "#ffffff") * pa; ground = ground * (1 + sh * 0.55); img = img * (1 - land) + ground * land; fr = soft((g["fresh"] < 0), 0.9); img = img * (1 - fr) + c("#7fd8d8" if chaud else "#a8e3f7") * fr
    ed = np.clip(1 - np.abs(land[..., 0] - 0.5) * 2, 0, 1)[..., None]; img = img * (1 - ed * 0.55) + c("#fffaf0") * ed * 0.55; a = np.concatenate([img[..., ::-1].clip(0, 1) * 255, np.full((P, P, 1), 255.0)], -1).astype(np.uint8); s = D.cairo.ImageSurface.create_for_data(bytearray(a.tobytes()), D.cairo.FORMAT_ARGB32, P, P); q = D.cairo.Context(s); to = lambda x, z: ((x + ext / 2) / ext * P, (z + ext / 2) / ext * P); u = P / ext
    if chaud:
        q.set_line_cap(1); q.set_line_join(1)
        for w_, col in ((3.4, "#ff7a2e"), (1.7, "#ffd35c")):
            for i, (x, z, _) in enumerate(L["lave"]): (q.move_to if i == 0 else q.line_to)(*to(x, z))
            q.set_line_width(w_ * u * 0.8); q.set_source_rgb(*D.rgb(col)); q.stroke()
    x, y = to(*L["cime"]); r0 = 13.0 * u                                              # la cime, vue d'en haut : des anneaux, puis le cratere ou la neige
    for k, col in enumerate(("#4a3b49", "#5c4656", "#74515a", "#93594f") if chaud else ("#b9cee8", "#cfe0f3", "#e6f0fb", "#ffffff")):
        r = r0 * (1 - 0.2 * k); [(q.move_to if j == 0 else q.line_to)(x + np.cos(b) * r * (1 + 0.07 * np.sin(b * 7 + k)), y + np.sin(b) * r * (1 + 0.07 * np.sin(b * 7 + k))) for j, b in enumerate(np.linspace(0, 2 * np.pi, 60))]; q.close_path(); q.set_source_rgb(*D.rgb(col)); q.fill()
    if chaud: q.arc(x, y, r0 * 0.32, 0, 7); q.set_source_rgb(*D.rgb("#ff7a2e")); q.fill(); q.arc(x, y, r0 * 0.18, 0, 7); q.set_source_rgb(*D.rgb("#ffe08a")); q.fill()
    for t_ in sorted(L["arbres"], key=lambda t_: t_["z"]):
        x, y = to(t_["x"], t_["z"]); r = 1.45 * u * t_["s"]; col = ("#3f8a70", "#dcecf4") if t_["t"] == "sapin" else ("#6fae5e", "#a4d480"); q.arc(x + 2, y + 3, r, 0, 7); q.set_source_rgba(0.2, 0.25, 0.4, 0.16); q.fill(); q.arc(x, y, r, 0, 7); q.set_source_rgb(*D.rgb(col[0])); q.fill(); q.arc(x - r * 0.2, y - r * 0.28, r * 0.66, 0, 7); q.set_source_rgb(*D.rgb(col[1])); q.fill()
    for r_ in L["rochers"]: x, y = to(r_["x"], r_["z"]); q.arc(x, y, 0.62 * u * r_["s"], 0, 7); q.set_source_rgb(*D.rgb("#2f2636" if chaud else "#8fb4de")); q.fill()
    x, y = to(L["ponton"]["x"], L["ponton"]["z"] - 0.8); q.rectangle(x - 1.0 * u, y, 2.0 * u, 11 * u); q.set_source_rgb(*D.rgb("#c98f63")); q.fill(); im = D.to_pil(s).convert("RGB")
    from PIL import ImageDraw
    m = Image.new("L", (P * 2, P * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, P * 2 - 1, P * 2 - 1), 92, fill=255); im.putalpha(m.resize((P, P), Image.LANCZOS)); im.save(os.path.join(ROOT, "assets/textures/carte_%s.png" % id_))


if __name__ == "__main__":
    main(sys.argv[1:])
