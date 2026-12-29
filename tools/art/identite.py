"""Identite visuelle : logo du titre, icones de l'application (Android), carte illustree de l'ile."""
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


def game_name():
    """Le nom du jeu n'est ecrit qu'a un endroit : project.godot."""
    import re
    return re.search(r'config/name="([^"]+)"', open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()).group(1)


def logo():
    W, H = 1700, 760
    s, c = surf(W, H)
    L = Letters(os.path.join(ROOT, "assets/fonts/Fredoka-SemiBold.ttf"))
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    night, cream = rgb("#3b3167"), rgb("#fff6e4")
    w = game_name().split(" "); k = max(1, len(w) // 2); words = [" ".join(w[:k]), " ".join(w[k:])]      # deux lignes, coupees au milieu
    span = lambda text, size: sum(L.width(ch, size) for ch in text) - size * 0.02 * max(0, len(text) - 1)
    size_b = min(300, 300 * 1440 / max(1, span(words[1], 300))) if words[1] else 0
    size_a = min(300, 300 * 980 / span(words[0], 300))
    base_a, base_b = 292, 292 + 26 + size_b * 0.86
    glyphs = []
    for row, (text, size, base, shift) in enumerate(((words[0], size_a, base_a, 6), (words[1], size_b, base_b, 0))):
        x = (W - span(text, size)) / 2 + shift; n = len(text)
        for i, ch in enumerate(text):
            t = (i - (n - 1) / 2) / max(1, (n - 1) / 2)
            bow = -20 * (1 - t * t) if row == 0 else 0                                       # la premiere ligne fait une petite arche
            glyphs.append((ch, x, base + bow + (6 if i % 2 else -5), size, 0.055 * t * (1 - row * 0.4) + (0.022 if i % 2 else -0.022), row))
            x += L.width(ch, size) - size * 0.02
    for width, col, dy in ((64, night, 14), (64, night, 0), (34, cream, 0)):
        for ch, x, y, size, rot, row in glyphs:
            c.new_path(); L.path(c, ch, x, y + dy, size, rot); c.set_source_rgb(*col); c.set_line_width(width); c.stroke()
    for ch, x, y, size, rot, row in glyphs:
        c.new_path(); L.path(c, ch, x, y, size, rot)
        g = cairo.LinearGradient(0, y - size * 0.75, 0, y + size * 0.05)
        for k, h in enumerate(("#ffd28a", "#ff9d86", "#e97fa6") if row == 0 else ("#d9f59c", "#74d391", "#2f9f9c")): g.add_color_stop_rgb(k / 2, *rgb(h))
        c.set_source(g); c.fill()
        c.save(); c.new_path(); L.path(c, ch, x, y, size, rot); c.clip()                     # reflet
        g = cairo.LinearGradient(0, y - size * 0.72, 0, y - size * 0.36); g.add_color_stop_rgba(0, 1, 1, 1, 0.50); g.add_color_stop_rgba(1, 1, 1, 1, 0.0)
        c.set_source(g); c.paint(); c.restore()
    half = span(words[0], size_a) / 2; xl, xr = W / 2 - half, W / 2 + half
    # croissant de lune a gauche, etoile a droite de la premiere ligne
    mx, my, mr = xl - 118, 214, 92; d, r2 = 48, 72                                           # disque retire : decalage et rayon
    x0 = (d * d + mr * mr - r2 * r2) / (2 * d); y0 = math.sqrt(mr * mr - x0 * x0)
    t1 = math.atan2(y0, x0); t2 = math.atan2(y0, x0 - d)
    c.save(); c.translate(mx, my); c.rotate(-0.42)
    for w, col in ((46, night), (22, cream), (6, rgb("#ffe7a6"))):
        c.new_path(); c.arc(0, 0, mr, t1, 2 * math.pi - t1); c.arc_negative(d, 0, r2, 2 * math.pi - t2, t2); c.close_path()
        c.set_source_rgb(*col); c.set_line_width(w); c.stroke_preserve(); c.fill()
    c.restore()
    sx, sy = xr + 104, 196
    soft_star(c, sx, sy, 58, rgb("#ffd866"), 0.22, (night, 22)); soft_star(c, sx, sy, 58, rgb("#ffd866"), 0.22, (cream, 9)); soft_star(c, sx, sy, 58, rgb("#ffd866"), 0.22)
    for x, y, r, a in ((sx + 118, sy + 62, 18, 0.3), (sx + 92, sy - 74, 14, 0.1), (mx - 128, my + 66, 16, 0.5)):
        soft_star(c, x, y, r, cream, a, (night, 9))
    im = to_pil(s)
    # ombre douce
    a = im.split()[3].filter(ImageFilter.GaussianBlur(14))
    sh = Image.new("RGBA", im.size, (40, 28, 84, 0)); sh.putalpha(a.point(lambda v: int(v * 0.35)))
    base = Image.new("RGBA", im.size, (0, 0, 0, 0)); base.alpha_composite(sh, (0, 10)); base.alpha_composite(im)
    b = base.getbbox(); base = base.crop(b)
    base.save(os.path.join(OUT, "logo.png"))
    return base


# --------------------------------------------------------------------------- icone de l'application
def scene(c, S, k=1.0):
    """Ile endormie : maison-bonnet, pommier, mer, lune. Dessin original, centre sur (S/2, S/2)."""
    c.save()
    c.translate(S / 2, S / 2)
    c.scale(S / 432 * k, S / 432 * k)
    night = rgb("#3b3167")
    c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    # sable et herbe
    c.save(); c.translate(0, 78); c.scale(1, 0.36); c.arc(0, 0, 132, 0, 2 * math.pi); c.restore(); c.set_source_rgb(*rgb("#ffe6b8")); c.fill()
    c.new_path(); c.move_to(-112, 74); c.curve_to(-104, 26, -46, 30, -20, 24); c.curve_to(30, 12, 104, 26, 114, 74); c.curve_to(70, 100, -70, 100, -112, 74); c.close_path()
    g = cairo.LinearGradient(0, 20, 0, 100); g.add_color_stop_rgb(0, *rgb("#a6dd7c")); g.add_color_stop_rgb(1, *rgb("#5fb173")); c.set_source(g); c.fill()
    # maison : corps creme, bonnet bleu, etoile
    c.new_path(); c.move_to(-62, 48); c.line_to(-58, 4); c.curve_to(-54, -12, 34, -12, 38, 4); c.line_to(42, 48); c.curve_to(30, 60, -50, 60, -62, 48); c.close_path()
    g = cairo.LinearGradient(-60, 0, 44, 0); g.add_color_stop_rgb(0, *rgb("#fff6e2")); g.add_color_stop_rgb(1, *rgb("#f2d9bd")); c.set_source(g); c.fill()
    c.new_path(); c.move_to(-26, 56); c.line_to(-26, 28); c.curve_to(-26, 8, 6, 8, 6, 28); c.line_to(6, 56); c.close_path(); c.set_source_rgb(*rgb("#4a9c95")); c.fill()
    c.arc(24, 24, 9.5, 0, 2 * math.pi); c.set_source_rgb(*rgb("#ffd978")); c.fill()
    c.new_path(); c.move_to(-76, 2); c.curve_to(-70, -58, -28, -104, 24, -112); c.curve_to(62, -118, 92, -96, 96, -62); c.curve_to(80, -84, 58, -84, 50, -66); c.curve_to(44, -44, 50, -20, 56, 2); c.curve_to(20, 14, -44, 14, -76, 2); c.close_path()
    g = cairo.LinearGradient(-60, -100, 60, 10); g.add_color_stop_rgb(0, *rgb("#7f97f2")); g.add_color_stop_rgb(1, *rgb("#4f5fc9")); c.set_source(g); c.fill()
    c.new_path(); c.move_to(-74, 4); c.curve_to(-44, 16, 22, 16, 54, 4); c.set_source_rgb(*rgb("#fffaf0")); c.set_line_width(19); c.stroke()
    for x, y, r, a in ((-30, -38, 8.5, 0.2), (14, -72, 7.5, -0.2), (18, -26, 6.5, 0.4), (-8, -70, 0, 0)):
        if r: soft_star(c, x, y, r, rgb("#ffe08a"), a)
    soft_star(c, 97, -46, 17, rgb("#ffd866"), 0.2)
    # pommier
    c.set_source_rgb(*rgb("#9a6a4c")); c.set_line_width(11); c.move_to(84, 62); c.line_to(84, 34); c.stroke()
    for x, y, r, h in ((84, 14, 27, "#58ad72"), (72, 24, 20, "#58ad72"), (98, 25, 20, "#4f9f6c"), (80, 6, 18, "#8bd07a")):
        c.arc(x, y, r, 0, 2 * math.pi); c.set_source_rgb(*rgb(h)); c.fill()
    for x, y in ((74, 26), (97, 14), (88, 34)): c.arc(x, y, 5.4, 0, 2 * math.pi); c.set_source_rgb(*rgb("#ff7568")); c.fill()
    # fleurs
    for x, y, h in ((-88, 62, "#ff9ccb"), (-74, 72, "#fff2b0"), (22, 72, "#ff9ccb"), (48, 66, "#ffffff"), (-44, 74, "#c9a2f5")):
        for q in range(5):
            a = q * 2 * math.pi / 5; c.arc(x + math.cos(a) * 4.6, y + math.sin(a) * 4.6, 3.7, 0, 2 * math.pi); c.set_source_rgb(*rgb(h)); c.fill()
        c.arc(x, y, 2.9, 0, 2 * math.pi); c.set_source_rgb(*rgb("#ffc64d")); c.fill()
    c.restore()


def sky(c, S):
    g = cairo.LinearGradient(0, 0, 0, S)
    for t, h in ((0, "#5c63c9"), (0.38, "#a187dd"), (0.66, "#ffb0a0"), (1, "#ffd9a0")):
        g.add_color_stop_rgb(t, *rgb(h))
    c.set_source(g); c.paint()
    q = cairo.RadialGradient(S * 0.5, S * 0.60, S * 0.05, S * 0.5, S * 0.60, S * 0.45)
    q.add_color_stop_rgba(0, 1, 0.95, 0.80, 0.75); q.add_color_stop_rgba(1, 1, 0.95, 0.80, 0); c.set_source(q); c.paint()
    # mer
    c.rectangle(0, S * 0.66, S, S * 0.34)
    g = cairo.LinearGradient(0, S * 0.66, 0, S); g.add_color_stop_rgb(0, *rgb("#7fd3e2")); g.add_color_stop_rgb(1, *rgb("#4a93d6")); c.set_source(g); c.fill()
    for x, y, w in ((0.20, 0.79, 0.09), (0.72, 0.83, 0.12), (0.42, 0.90, 0.10)):
        c.set_source_rgba(1, 1, 1, 0.55); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_width(S * 0.008); c.move_to(S * x, S * y); c.line_to(S * (x + w), S * y); c.stroke()
    for x, y, r in ((0.22, 0.24, 0.016), (0.33, 0.15, 0.010), (0.80, 0.20, 0.013), (0.68, 0.12, 0.009), (0.13, 0.42, 0.010), (0.87, 0.40, 0.010)):
        soft_star(c, S * x, S * y, S * r, (1, 1, 1), x * 3)


def icons():
    for name, S, k in (("icone_fond", 432, None), ("icone_avant", 432, 0.92), ("icone_mono", 432, 0.92)):
        s, c = surf(S, S)
        if name == "icone_fond": sky(c, S)
        else: scene(c, S, k)
        im = to_pil(s)
        if name == "icone_mono":
            a = im.split()[3]; im = Image.new("RGBA", im.size, (255, 255, 255, 0)); im.putalpha(a)
        im.save(os.path.join(OUT, name + ".png"))
    S = 512
    s, c = surf(S, S); sky(c, S); scene(c, S, 1.12); im = to_pil(s)
    m = Image.new("L", (S * 2, S * 2), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(m).rounded_rectangle((0, 0, S * 2 - 1, S * 2 - 1), 230, fill=255); m = m.resize((S, S), Image.LANCZOS)
    full = im.copy(); full.convert("RGB").save(os.path.join(OUT, "icone_magasin.png"))
    im.putalpha(m); im.save(os.path.join(OUT, "icone.png")); im.resize((192, 192), Image.LANCZOS).save(os.path.join(OUT, "icone_192.png"))


# --------------------------------------------------------------------------- carte illustree
def island_map(marine=False):
    """La carte de l'ile ; « marine » : la meme, vue de plus haut, avec le large, les cinq ilots et les bouees."""
    d = json.load(open(os.path.join(ROOT, "data/ile.json"))); n = d["n"]; size = d["taille"]
    H = np.fromfile(os.path.join(ROOT, "data/ile_relief.bin"), np.float32).reshape(n, n)
    Z = np.fromfile(os.path.join(ROOT, "data/ile_zones.bin"), np.uint8).reshape(n, n)
    x0, x1, z0, z1 = (-78.0, 78.0, -47.0, 53.0) if not marine else (-106.0, 106.0, -94.0, 94.0); S = 8.0 if not marine else 5.0                                         # etendue de la carte (metres) et pixels par metre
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
    x, y = to(88.0, 78.0); rond(x, y, 44, "#ffffff", 0.22)
    for k in range(8):
        L_ = 40 if k % 2 == 0 else 23; w = 8 if k % 2 == 0 else 5.5; q.save(); q.translate(x, y); q.rotate(k * PI / 4)
        for s_, c in ((-1, "#ffffff"), (1, "#5fa9cf" if k else "#f27c6b")): q.move_to(0, -L_); q.line_to(s_ * w, -w); q.line_to(0, 0); q.close_path(); q.set_source_rgb(*rgb(c)); q.fill()
        q.restore()
    rond(x, y, 4, "#fff6e6"); q.select_font_face("Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); q.set_font_size(17); e = tuple(q.text_extents("N")); q.move_to(x - e[2] / 2 - e[0], y - 47); q.set_source_rgb(1, 1, 1); q.show_text("N")
    # des vaguelettes, loin de tout
    g = np.random.default_rng(7); q.set_line_width(3.0); q.set_line_cap(cairo.LINE_CAP_ROUND); P_ = []
    plein = [(I[k]["x"], I[k]["z"], 15) for k in I] + [(b[0], b[1], 8) for b in M["bouees"]] + [(88, 78, 17)]
    for _ in range(900):
        a, b = g.uniform(-101, 101), g.uniform(-89, 89)
        if (a / 82) ** 2 + (b / 56) ** 2 < 1.0 or any(math.hypot(a - p[0], b - p[1]) < p[2] for p in plein) or any(math.hypot(a - p[0], b - p[1]) < 15 for p in P_): continue
        P_.append((a, b)); vx, vy = to(a, b); q.move_to(vx - 11, vy); q.curve_to(vx - 7, vy - 7, vx - 4, vy - 7, vx, vy); q.curve_to(vx + 4, vy - 7, vx + 7, vy - 7, vx + 11, vy); q.set_source_rgba(1, 1, 1, 0.42); q.stroke()


if __name__ == "__main__":
    import sys
    if "carte" in sys.argv: island_map(); sys.exit()
    if "mer" in sys.argv: island_map(True); sys.exit()
    logo(); icons(); island_map(); island_map(True); print("identite ok")
