"""Cartes illustrees de l'ile et de la mer. Le logo et les icones sont dans logo.py, a partir de l'image du proprietaire."""
import json
import math
import os

import cairocffi as cairo
import numpy as np
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "assets", "identite")
os.makedirs(OUT, exist_ok=True)


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def surf(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    return s, cairo.Context(s)


def to_pil(s):
    a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(s.get_height(), s.get_width(), 4).astype(np.float32)
    al = a[..., 3:4]
    col = np.where(al > 0, a[..., :3] / np.maximum(al, 1) * 255, 0)[..., ::-1]
    return Image.fromarray(np.concatenate([col, al], -1).clip(0, 255).astype(np.uint8), "RGBA")


def star(c, x, y, r, rot=0.0, k=0.5):
    c.new_sub_path()
    for i in range(10):
        a = -math.pi / 2 + rot + i * math.pi / 5
        q = r if i % 2 == 0 else r * k
        (c.move_to if i == 0 else c.line_to)(x + math.cos(a) * q, y + math.sin(a) * q)
    c.close_path()


def soft_star(c, x, y, r, col, rot=0.0, line=None):
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    if line:
        star(c, x, y, r, rot)
        c.set_source_rgb(*line[0])
        c.set_line_width(r * 0.34 + line[1] * 2)
        c.stroke()
    star(c, x, y, r, rot)
    c.set_source_rgb(*col)
    c.set_line_width(r * 0.34)
    c.stroke_preserve()
    c.fill()


# --------------------------------------------------------------------------- lettres du logo
class Letters:
    def __init__(self, path):
        self.f = TTFont(path)
        self.gs = self.f.getGlyphSet()
        self.cmap = self.f.getBestCmap()
        self.upm = self.f["head"].unitsPerEm

    def width(self, ch, size):
        return self.gs[self.cmap[ord(ch)]].width * size / self.upm

    def path(self, c, ch, x, y, size, rot=0.0):
        pen = DecomposingRecordingPen(self.gs)
        self.gs[self.cmap[ord(ch)]].draw(pen)
        c.save()
        w = self.width(ch, size)
        c.translate(x + w / 2, y - size * 0.33)
        c.rotate(rot)
        c.translate(-w / 2, size * 0.33)
        k = size / self.upm
        c.scale(k, -k)
        cur = (0, 0)
        for op, a in pen.value:
            if op == "moveTo":
                c.move_to(*a[0]); cur = a[0]
            elif op == "lineTo":
                c.line_to(*a[0]); cur = a[0]
            elif op == "curveTo":
                c.curve_to(*a[0], *a[1], *a[2]); cur = a[2]
            elif op == "qCurveTo":
                pts = list(a)
                for i in range(len(pts) - 1):
                    q = pts[i]
                    e = pts[-1] if i == len(pts) - 2 else ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2)
                    c1 = (cur[0] + 2 / 3 * (q[0] - cur[0]), cur[1] + 2 / 3 * (q[1] - cur[1]))
                    c2 = (e[0] + 2 / 3 * (q[0] - e[0]), e[1] + 2 / 3 * (q[1] - e[1]))
                    c.curve_to(*c1, *c2, *e); cur = e
            else:
                c.close_path()
        c.restore()


# --------------------------------------------------------------------------- carte illustree
def island_map(marine=False):
    """La carte de l'ile ; « marine » : la meme, vue de plus haut, avec le large, les cinq ilots et les bouees."""
    d = json.load(open(os.path.join(ROOT, "data/ile.json"))); n = d["n"]; size = d["taille"]
    H = np.fromfile(os.path.join(ROOT, "data/ile_relief.bin"), np.float32).reshape(n, n)
    Z = np.fromfile(os.path.join(ROOT, "data/ile_zones.bin"), np.uint8).reshape(n, n)
    x0, x1, z0, z1 = (-98.0, 98.0, -79.0, 53.0) if not marine else (-128.0, 128.0, -116.0, 98.0); S = 6.4 if not marine else 4.2                                         # etendue de la carte (metres) et pixels par metre
    P, Q = int((x1 - x0) * S), int((z1 - z0) * S); ii = lambda a, b, k: (np.linspace(a, b, k) + size / 2) / size * (n - 1); X, Y = np.meshgrid(ii(x0, x1, P), ii(z0, z1, Q))
    from scipy.ndimage import map_coordinates
    h = map_coordinates(H, [Y, X], order=1, mode="nearest"); u = S / 8.0                                                   # u : ce qui se compte en pixels suit l'echelle
    def soft(mask, s=1.0):
        return np.clip((gaussian_filter(map_coordinates(mask.astype(np.float32), [Y, X], order=1, mode="nearest"), 2.4 * s * u) - 0.5) * 5 + 0.5, 0, 1)[..., None]
    land = np.clip((gaussian_filter(h, 2.0 * u) + 0.02) * 9 + 0.5, 0, 1)[..., None]
    c = lambda x: np.array(rgb(x), np.float32)
    dist = distance_transform_edt(land[..., 0] < 0.5) / S
    ring = 0.5 + 0.5 * np.cos(np.clip(dist, 0, 9) * 1.9); ring = (ring > 0.86) * np.clip(1 - dist / 8, 0, 1)
    sea = c("#8fd3e6") * (1 - np.clip(dist / 16, 0, 1))[..., None] + c("#6fbfe0") * np.clip(dist / 16, 0, 1)[..., None]
    sea = sea * (1 - gaussian_filter(ring, 1.0)[..., None] * 0.55) + gaussian_filter(ring, 1.0)[..., None] * 0.55
    img = sea
    ground = np.broadcast_to(c("#ffe9bf"), img.shape).copy()
    g = soft((Z == 0) | (Z == 2) | (Z == 3))
    hs = gaussian_filter(h, 3)
    level = np.clip(hs / 9.5, 0, 1)[..., None]
    green = c("#a9da83") * (1 - level) + c("#7cc27e") * level
    ground = ground * (1 - g) + green * g
    gy, gx = np.gradient(gaussian_filter(h, 2.2)); sh = np.clip((-gx - gy) * 1.6, -0.35, 0.30)[..., None]
    rock = soft(Z == 3); ground = ground * (1 - rock) + c("#b9aed0") * rock
    path = soft(Z == 2, 1.2); ground = ground * (1 - path) + c("#f4dcae") * path
    ground = ground * (1 + sh * 0.55)
    img = img * (1 - land) + ground * land
    from scipy.ndimage import label
    lab, _ = label((Z == 4) | (H < 0.0)); dry_sea = distance_transform_edt(H < 0.0) * d["pas"]
    r_ = np.hypot(*(np.mgrid[0:n, 0:n] * d["pas"] - size / 2)); coast = gaussian_filter(np.where(H < 0.0, 1.0, 0.0), 6)
    W = np.fromfile(os.path.join(ROOT, "data/ile_eau.bin"), np.float32).reshape(n, n); fresh = soft(W > -50, 0.9); img = img * (1 - fresh) + c("#7cc9e4") * fresh
    edge = np.clip(1 - np.abs(land[..., 0] - 0.5) * 2.0, 0, 1)[..., None]; img = img * (1 - edge * 0.55) + c("#fffaf0") * edge * 0.55
    a = np.concatenate([img[..., ::-1].clip(0, 1) * 255, np.full((Q, P, 1), 255.0)], -1).astype(np.uint8)
    s = cairo.ImageSurface.create_for_data(bytearray(a.tobytes()), cairo.FORMAT_ARGB32, P, Q)
    q = cairo.Context(s); to = lambda x, z: ((x - x0) * S, (z - z0) * S)
    q.set_line_cap(cairo.LINE_CAP_ROUND); q.set_line_join(cairo.LINE_JOIN_ROUND)
    for t in sorted([t for t in d["arbres"] if t["t"] != "-"], key=lambda t: t["z"]):
        x, y = to(t["x"], t["z"]); r = 13 * t["s"] * u
        q.arc(x + 2 * u, y + 4 * u, r, 0, 2 * math.pi); q.set_source_rgba(0.2, 0.25, 0.4, 0.16); q.fill()
        col = {"pommier": ("#5cae72", "#8ed07c"), "cerisier": ("#f39ab8", "#ffc4d6"), "sapin": ("#3f8a70", "#5fae88"), "palmier": ("#7fbf5e", "#b4df80")}[t["t"]]
        q.arc(x, y, r, 0, 2 * math.pi); q.set_source_rgb(*rgb(col[0])); q.fill(); q.arc(x - r * 0.2, y - r * 0.28, r * 0.66, 0, 2 * math.pi); q.set_source_rgb(*rgb(col[1])); q.fill()
    for f in [f for f in d["fleurs"] if f["t"] != "-"]:
        x, y = to(f["x"], f["z"]); q.arc(x, y, 2.6 * u, 0, 2 * math.pi); q.set_source_rgb(*rgb({"tulipe": "#ff7f86", "cosmos": "#ffb1d3", "jacinthe": "#9a92f2", "marguerite": "#ffffff"}[f["t"]])); q.fill()
    for r_ in [r_ for r_ in d["rochers"] if r_["t"] != "-"]:
        x, y = to(r_["x"], r_["z"]); q.arc(x, y, 4.6 * r_["s"] * u, 0, 2 * math.pi); q.set_source_rgb(*rgb("#b4acc6")); q.fill()
    b = d["pont"]; x, y = to(b["x"], b["z"]); q.save(); q.translate(x, y); q.rotate(-math.radians(b["rot"])); q.scale(u, u); q.rectangle(-30, -8, 60, 16); q.set_source_rgb(*rgb("#c98f63")); q.fill()
    for i in range(-3, 4): q.move_to(i * 8.4, -8); q.line_to(i * 8.4, 8); q.set_source_rgb(*rgb("#a8734d")); q.set_line_width(1.6); q.stroke()
    q.restore()
    pz = d["ponton"]; zz = 22.0; hh = lambda x, z: H[int(round((z + size / 2) / d["pas"])), int(round((x + size / 2) / d["pas"]))]
    while hh(pz["x"], zz) > 0.56 and zz < 44: zz += 0.25
    x, y = to(pz["x"], zz - 0.8); q.rectangle(x - 9 * u, y, 18 * u, 11 * S); q.set_source_rgb(*rgb("#c98f63")); q.fill()
    # le grand quai et son paquebot, la maison du premier port (mesures de scripts/world/places.gd)
    def bois(x0_, z0_, w, h):
        x, y = to(x0_, z0_); q.rectangle(x + 2 * u, y + 4 * u, w * S, h * S); q.set_source_rgba(0.2, 0.25, 0.4, 0.16); q.fill(); q.rectangle(x, y, w * S, h * S); q.set_source_rgb(*rgb("#c98f63")); q.fill()
        for i in range(1, int(w / 1.05)): q.move_to(x + i * 8.4 * u, y); q.line_to(x + i * 8.4 * u, y + h * S)
        q.set_source_rgb(*rgb("#a8734d")); q.set_line_width(1.6 * u); q.stroke()
    bois(-27.0, 26.7, 6.8, 2.6); bois(-35.3, 29.1, 15.6, 9.4); bois(-8.2, 29.4, 5.5, 6.3)
    x, y = to(-28.5, 42.55)
    def coque(k, c):
        q.save(); q.translate(x, y); q.scale(S * k, S * k); q.move_to(-11.6, -2.2); q.curve_to(-6, -2.8, 2, -2.8, 6, -2.5); q.curve_to(9, -2.1, 11.6, -0.9, 12.4, 0); q.curve_to(11.6, 0.9, 9, 2.1, 6, 2.5); q.curve_to(2, 2.8, -6, 2.8, -11.6, 2.2); q.close_path(); q.restore(); q.set_source_rgb(*rgb(c)); q.fill()
    q.save(); q.translate(3 * u, 5 * u); coque(1.0, "#5fb0d4"); q.restore(); coque(1.0, "#4b5f8f"); coque(0.88, "#fff6e6")
    def pont(a, b, w, h, c, r=6 * u): px, py = x + a * S, y + b * S; q.new_sub_path(); q.arc(px + w * S - r, py + r, r, -math.pi / 2, 0); q.arc(px + w * S - r, py + h * S - r, r, 0, math.pi / 2); q.arc(px + r, py + h * S - r, r, math.pi / 2, math.pi); q.arc(px + r, py + r, r, math.pi, 1.5 * math.pi); q.close_path(); q.set_source_rgb(*rgb(c)); q.fill()
    pont(-7.4, -1.5, 11.6, 3.0, "#e8cfa8"); pont(-5.6, -1.1, 8.2, 2.2, "#ffffff"); q.arc(x - 1.6 * S, y, 0.85 * S, 0, 2 * math.pi); q.set_source_rgb(*rgb("#e05a4e")); q.fill(); q.arc(x - 1.6 * S, y, 0.45 * S, 0, 2 * math.pi); q.set_source_rgb(*rgb("#4b3f72")); q.fill()
    if marine: _au_large(q, to, S)
    q.set_source_rgb(1, 1, 1)
    im = to_pil(s).convert("RGB")
    from PIL import ImageDraw
    m = Image.new("L", (P * 2, Q * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, P * 2 - 1, Q * 2 - 1), 92, fill=255)
    im.putalpha(m.resize((P, Q), Image.LANCZOS))
    im.save(os.path.join(ROOT, "assets/textures/carte%s.png" % ("_mer" if marine else "")))
    return im


def _au_large(q, to, S):
    """Ce que l'on ne voit que sur la carte marine : le decor des ilots, les huit bouees et leur route, une rose des vents, des vaguelettes."""
    M = json.load(open(os.path.join(ROOT, "data/mer.json"))); PI = math.pi
    def rond(x, y, r, c, a=1.0): q.arc(x, y, r, 0, 2 * PI); q.set_source_rgba(*rgb(c), a); q.fill()
    # la route des bouees : un pointille, d'une cloche a l'autre
    B_ = [to(*b) for b in M["bouees"]]; n = len(B_); q.set_dash([2.0, 11.0]); q.set_line_width(4.0); q.move_to(*B_[0])
    for i in range(n):                                                                                # une courbe douce qui passe par chacune
        p0, p1, p2, p3 = B_[(i - 1) % n], B_[i], B_[(i + 1) % n], B_[(i + 2) % n]; q.curve_to(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6, p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, *p2)
    q.set_source_rgba(1, 1, 1, 0.62); q.stroke(); q.set_dash([])
    for x, y in B_: rond(x + 1.5, y + 3, 10, "#335577", 0.18); rond(x, y, 10, "#ffffff"); rond(x, y, 7.4, "#f27c6b"); rond(x, y, 3.0, "#fff6e6")
    I = M["ilots"]; at = lambda k, dx, dz: to(I[k]["x"] + dx, I[k]["z"] + dz)
    for dx, dz, _, t in I["palmiers"]["palmiers"]:
        x, y = at("palmiers", dx, dz); rond(x + 1.5, y + 3, 9 * t, "#335577", 0.18); rond(x, y, 9 * t, "#7fbf5e"); rond(x - 2, y - 2.5, 6 * t, "#b4df80")
    x, y = at("phare", -0.4, -0.7); rond(x + 2, y + 4, 11, "#335577", 0.2); rond(x, y, 11, "#ffffff"); rond(x, y, 7.6, "#e8604f"); rond(x, y, 3.8, "#ffe08a")
    x, y = at("tortue", 0, 0); q.save(); q.translate(x, y); q.scale(1.0, 1.12); rond(0, 0, 33, "#6fa872"); rond(0, 0, 27, "#8fc58a"); q.restore()
    for a in range(6): rond(x + math.cos(a * PI / 3 + 0.5) * 16, y + math.sin(a * PI / 3 + 0.5) * 18, 6.4, "#6fa872")
    rond(x, y, 7, "#6fa872"); x, y = at("tortue", *I["tortue"]["tete"]); rond(x, y, 9, "#8fc58a")
    x, y = at("epave", 0.2, -0.3); q.save(); q.translate(x, y); q.rotate(-math.radians(14)); q.scale(S, S); q.move_to(-3.0, -0.9); q.curve_to(-1, -1.2, 1.6, -1.1, 3.1, 0); q.curve_to(1.6, 1.1, -1, 1.2, -3.0, 0.9); q.close_path(); q.set_source_rgb(*rgb("#8a5a44")); q.fill(); q.rectangle(-1.9, -0.55, 3.2, 1.1); q.set_source_rgb(*rgb("#5c4634")); q.fill(); q.restore()
    for dx, dz in I["macareux"]["nids"]: x, y = at("macareux", dx, dz); rond(x, y, 3.4, "#ffffff"); rond(x + 0.6, y, 1.9, "#3b3850")
    # la rose des vents, en bas a droite
    x, y = to(110.0, 82.0); rond(x, y, 44, "#ffffff", 0.22)
    for k in range(8):
        L_ = 40 if k % 2 == 0 else 23; w = 8 if k % 2 == 0 else 5.5; q.save(); q.translate(x, y); q.rotate(k * PI / 4)
        for s_, c in ((-1, "#ffffff"), (1, "#5fa9cf" if k else "#f27c6b")): q.move_to(0, -L_); q.line_to(s_ * w, -w); q.line_to(0, 0); q.close_path(); q.set_source_rgb(*rgb(c)); q.fill()
        q.restore()
    rond(x, y, 4, "#fff6e6"); q.select_font_face("Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); q.set_font_size(17); e = tuple(q.text_extents("N")); q.move_to(x - e[2] / 2 - e[0], y - 47); q.set_source_rgb(1, 1, 1); q.show_text("N")
    # des vaguelettes, loin de tout
    g = np.random.default_rng(7); q.set_line_width(3.0); q.set_line_cap(cairo.LINE_CAP_ROUND); P_ = []
    plein = [(I[k]["x"], I[k]["z"], 15) for k in I] + [(b[0], b[1], 8) for b in M["bouees"]] + [(110, 82, 17)]
    for _ in range(900):
        a, b = g.uniform(-123, 123), g.uniform(-111, 93)
        if (a / 100) ** 2 + ((b + 14) / 68) ** 2 < 1.0 or any(math.hypot(a - p[0], b - p[1]) < p[2] for p in plein) or any(math.hypot(a - p[0], b - p[1]) < 15 for p in P_): continue
        P_.append((a, b)); vx, vy = to(a, b); q.move_to(vx - 11, vy); q.curve_to(vx - 7, vy - 7, vx - 4, vy - 7, vx, vy); q.curve_to(vx + 4, vy - 7, vx + 7, vy - 7, vx + 11, vy); q.set_source_rgba(1, 1, 1, 0.42); q.stroke()


if __name__ == "__main__":
    import sys
    if "carte" in sys.argv: island_map(); sys.exit()
    if "mer" in sys.argv: island_map(True); sys.exit()
    import logo; logo.tout(); island_map(); island_map(True); print("identite ok")
