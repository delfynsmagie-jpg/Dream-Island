"""La carte du Monde des Nuages, dans le style des autres cartes. Sortie : assets/textures/carte_nuages.png (120 m de cote, centre en 0, 3).

python3 tools/art/carte_nuages.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
P, K, EXT, CX, CZ = 860, 2, 120.0, 0.0, 3.0
c = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def main():
    L = json.load(open(os.path.join(ROOT, "data/iles/nuages.json"))); N = L["n"]; T = L["taille"]
    H = np.fromfile(os.path.join(ROOT, "data/iles/nuages_relief.bin"), "<f4").reshape(N, N); Z = np.fromfile(os.path.join(ROOT, "data/iles/nuages_zones.bin"), np.uint8).reshape(N, N)
    Q = P * K; xs = np.linspace(CX - EXT / 2, CX + EXT / 2, Q); zs = np.linspace(CZ - EXT / 2, CZ + EXT / 2, Q); gx, gz = np.meshgrid((xs + T / 2) / L["pas"], (zs + T / 2) / L["pas"])
    at = lambda m: map_coordinates(m.astype(np.float32), [gz, gx], order=1); soft = lambda m, s=2.2: np.clip((gaussian_filter(at(m), s) - 0.5) * 4 + 0.5, 0, 1)[..., None]
    # l'ilot oublie est un secret : la carte ne le montre pas ; l'eau du lac compte comme de la terre pour le contour, puis on la colore
    nid = L["lieux"]["nid"]; ax = np.linspace(-T / 2, T / 2, N); X_, Z_ = np.meshgrid(ax, ax); lac = L["bassin"]; secret = np.hypot(X_ - nid[0], Z_ - nid[1]) < 12.0
    land = np.clip((gaussian_filter(at(((Z != 4) & (H > -0.5) | (np.hypot(X_ - lac[0], Z_ - lac[1]) < lac[2])) & ~secret), 3.0) - 0.5) * 5 + 0.5, 0, 1)[..., None]
    d = distance_transform_edt(land[..., 0] < 0.5) / Q * EXT
    # le ciel : du parme vers l'azur, des nuees douces, quelques etoiles
    v = np.linspace(0, 1, Q)[:, None, None]; r = np.random.default_rng(5); n = sum(gaussian_filter(r.standard_normal((Q, Q)), s) * s * w for s, w in ((26, 0.5), (60, 0.9), (120, 1.3)))
    n = (n - n.min()) / (n.max() - n.min()); img = c("#a99af0") * (1 - v) + c("#8ec5f7") * v; m = np.clip((n - 0.52) * 3.4, 0, 1)[..., None]; img = img * (1 - m * 0.42) + c("#ffd9ec") * m * 0.42
    halo = np.exp(-np.clip(d, 0, 30) / 4.2)[..., None]; img = img * (1 - halo * 0.55) + c("#ffffff") * halo * 0.55
    # les moutons de coton autour des ilots
    im = Image.fromarray((img.clip(0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im); to = lambda x, z: ((x - CX + EXT / 2) / EXT * Q, (z - CZ + EXT / 2) / EXT * Q); u = Q / EXT
    for k, col, g in ((1.0, "#d9cff5", 0.35), (0.93, "#ffffff", 0.0)):
        for b in L["bord"]:
            if np.hypot(b[0] - nid[0], b[2] - nid[1]) < 12.0: continue
            x, y = to(b[0], b[2] + g); R = 1.9 * b[4] * u * k; dr.ellipse((x - R, y - R, x + R, y + R), fill=col)
    img = np.asarray(im, np.float32) / 255
    ground = np.broadcast_to(c("#c9f2dc"), img.shape).copy()
    for z, col in ((1, "#fbf4ff"), (2, "#ffe0a0"), (3, "#cdb4ee"), (5, "#fff6e0"), (4, "#8fd8f4")): m = soft(Z == z); ground = ground * (1 - m) + c(col) * m
    ring = np.hypot(*(np.meshgrid(xs - lac[0], zs - lac[1]))) ; m = np.clip((lac[2] - 0.5 - ring) * 4 + 0.5, 0, 1)[..., None]; ground = ground * (1 - m) + (c("#7fd0f2") + 0.10 * np.cos(ring * 2.2)[..., None]) * m
    sh = np.clip(1 + (at(H) - gaussian_filter(at(H), 14)) * 0.10, 0.90, 1.08)[..., None]; ground = np.clip(ground * sh, 0, 1); img = img * (1 - land) + ground * land
    ed = np.clip(1 - np.abs(land[..., 0] - 0.5) * 2, 0, 1)[..., None]; img = img * (1 - ed * 0.8) + c("#ffffff") * ed * 0.8
    im = Image.fromarray((img.clip(0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    ARC = ["#f28aa8", "#f7b27a", "#f9e08a", "#9fe0a8", "#8ac8f4", "#b49af0"]
    for p in L["ponts"]:
        a, b = np.array(to(*p["a"])), np.array(to(*p["b"])); t = (b - a) / np.hypot(*(b - a)); o = np.array([-t[1], t[0]]); w = p["l"] * u * 1.05
        if p["id"] == "cache": continue
        a, b = a - t * u * 0.8, b + t * u * 0.8; dr.polygon([tuple(a + o * (w + 3)), tuple(b + o * (w + 3)), tuple(b - o * (w + 3)), tuple(a - o * (w + 3))], fill="#ffffff")
        for i, col in enumerate(ARC): s0, s1 = -w + 2 * w * i / 6, -w + 2 * w * (i + 1) / 6; dr.polygon([tuple(a + o * s0), tuple(b + o * s0), tuple(b + o * s1), tuple(a + o * s1)], fill=col)
    for o in L["arbres"]:
        x, y = to(o["x"], o["z"]); R = 1.35 * u * o["s"]
        dr.ellipse((x - R, y - R + 5, x + R, y + R + 5), fill=(120, 90, 170, 60)); dr.ellipse((x - R, y - R, x + R, y + R), fill="#f7b7d6"); dr.ellipse((x - R * 0.62, y - R * 0.72, x + R * 0.34, y + R * 0.18), fill="#ffd9ec")
    for o in L["rochers"]:
        x, y = to(o["x"], o["z"]); R = 1.15 * u * o["s"]; dr.polygon([(x, y - R * 1.25), (x + R * 0.8, y), (x, y + R), (x - R * 0.8, y)], fill="#ffcf5c", outline="#ffffff"); dr.polygon([(x, y - R * 1.25), (x, y + R), (x - R * 0.8, y)], fill="#ffe59a")
    def soleil(k, R0):
        x, y = to(L["lieux"][k][0], L["lieux"][k][1]); R = R0 * u
        for i in range(12): a = i * np.pi / 6; dr.polygon([(x + np.cos(a - 0.17) * R, y + np.sin(a - 0.17) * R), (x + np.cos(a) * R * 1.55, y + np.sin(a) * R * 1.55), (x + np.cos(a + 0.17) * R, y + np.sin(a + 0.17) * R)], fill="#ffb84a")
        dr.ellipse((x - R, y - R, x + R, y + R), fill="#ffd968", outline="#ffffff", width=3)
    for k, R0 in (("coeur", 2.5), ("soleil_1", 1.35), ("soleil_2", 1.35), ("soleil_3", 1.35)): soleil(k, R0)
    q = L["lieux"]["quai"]; x0, y = to(q[0] - 60, q[1] + 5.4); x1, _ = to(q[0] + 60, 0); dr.rectangle((x0, y - 7, x1, y - 3), fill="#ffe08a"); dr.rectangle((x0, y + 3, x1, y + 7), fill="#ffe08a")
    x, y = x0, y
    while x < x1: dr.rectangle((x, y - 12, x + 5, y + 12), fill="#ffffff"); x += 24
    for _ in range(70):
        x, y = r.uniform(0, Q), r.uniform(0, Q)
        if d[int(min(Q - 1, y)), int(min(Q - 1, x))] > 5: R = r.uniform(2, 5); dr.ellipse((x - R, y - R, x + R, y + R), fill=(255, 255, 255, 170))
    im = im.resize((P, P), Image.LANCZOS).convert("RGB"); m = Image.new("L", (P * 2, P * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, P * 2 - 1, P * 2 - 1), 92, fill=255); im.putalpha(m.resize((P, P), Image.LANCZOS))
    im.save(os.path.join(ROOT, "assets/textures/carte_nuages.png")); print("carte_nuages.png", im.size)


if __name__ == "__main__":
    main()
