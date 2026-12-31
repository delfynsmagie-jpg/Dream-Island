"""Peintures de visage : une image par motif, posee sur le visage dans le meme repere que les yeux (metres : x vers la gauche du personnage, y depuis
la base de la tete). Yeux : (+-0.090, 0.196), 0.0335 x 0.044 ; nez : (0, 0.150) ; bouche : y 0.098 ; joues : (+-0.134, 0.132) ; front jusqu'a 0.34.
python3 tools/art/fards.py [noms]      ecrit assets/textures/fards/<nom>.png"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "fards")
N, SS = 512, 3
W = N * SS
C = lambda h, a=255: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (a,)
X = lambda x, y: ((x / 0.44 + 0.5) * W, (1 - y / 0.44) * W)
S = lambda d: d / 0.44 * W


class T:
    """Une toile transparente, en metres."""
    def __init__(s): s.im = Image.new("RGBA", (W, W), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im)
    def poly(s, pts, c, both=False):
        for k in ((1, -1) if both else (1,)): s.d.polygon([X(x * k, y) for x, y in pts], fill=C(c) if isinstance(c, str) else c)
    def oval(s, x, y, rx, ry, c, rot=0.0, both=False): s.poly([(x + rx * math.cos(t) * math.cos(rot) - ry * math.sin(t) * math.sin(rot), y + rx * math.cos(t) * math.sin(rot) + ry * math.sin(t) * math.cos(rot)) for t in [k * math.tau / 72 for k in range(72)]], c, both)
    def line(s, pts, r, c, both=False, thin=False):
        """Un trait de pinceau : rond au bout, et fin a l'arrivee si l'on veut."""
        q = curve(pts); n = len(q)
        for i, (x, y) in enumerate(q):
            k = i / (n - 1); rr = r * (math.sin(math.pi * min(1, 0.12 + k * 0.88)) ** 0.7 if thin else 1.0); s.oval(x, y, max(rr, 0.0006), max(rr, 0.0006), c, both=both)
    def star(s, x, y, R, c, n=5, k=0.46, rot=math.pi / 2, both=False): s.poly([(x + (R if i % 2 == 0 else R * k) * math.cos(rot + i * math.pi / n), y + (R if i % 2 == 0 else R * k) * math.sin(rot + i * math.pi / n)) for i in range(2 * n)], c, both)
    def heart(s, x, y, R, c, both=False, rot=0.0):
        p = []
        for i in range(80):
            t = i * math.tau / 80; a, b = 0.062 * 16 * math.sin(t) ** 3, 0.062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)); p.append((x + R * (a * math.cos(rot) - b * math.sin(rot)), y + R * (a * math.sin(rot) + b * math.cos(rot))))
        s.poly(p, c, both)
    def soft(s, x, y, rx, ry, c, blur=0.012, both=False, rot=0.0):
        """Un nuage de fard, bien fondu."""
        t = T(); t.im.paste(C(c, 0), (0, 0, W, W)); t.oval(x, y, rx, ry, c, rot, both); s.im.alpha_composite(t.im.filter(ImageFilter.GaussianBlur(S(blur)))); s.d = ImageDraw.Draw(s.im)
    def save(s, n):
        im = s.im.resize((N, N), Image.LANCZOS)
        # la couleur deborde sous la transparence : pas de lisere sombre quand la carte graphique rapetisse l'image
        rgb = im.convert("RGBA"); bg = rgb
        for r in (3, 9, 27):
            b = rgb.filter(ImageFilter.GaussianBlur(r)); px = Image.new("RGBA", im.size); px = Image.composite(bg, b, bg.split()[3].point(lambda v: 255 if v > 200 else 0)); bg = px
        r, g, b, _ = Image.composite(im, bg, im.split()[3].point(lambda v: 255 if v > 8 else 0)).split(); Image.merge("RGBA", (r, g, b, im.split()[3])).save(os.path.join(OUT, n + ".png"), optimize=True)


def curve(p, m=26):
    """Une courbe souple qui passe par tous les points."""
    if len(p) == 2: return [(p[0][0] + (p[1][0] - p[0][0]) * k / m, p[0][1] + (p[1][1] - p[0][1]) * k / m) for k in range(m + 1)]
    q = [p[0]] + list(p) + [p[-1]]; out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for k in range(m):
            t = k / m; out.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out + [p[-1]]


def mask(t, c, top=0.258, low=0.150, side=0.168, dip=0.012, tip=0.03):
    """Un masque de fete autour des yeux, qui remonte en pointe."""
    r = curve([(0.0, top - dip), (0.045, top + 0.004), (0.105, top + 0.006), (side, top + tip), (side - 0.004, 0.205), (0.142, low + 0.010), (0.095, low - 0.004), (0.045, low + 0.008), (0.0, low + 0.022)]); t.poly(r + [(-x, y) for x, y in reversed(r)], c)


def tigre():
    t = T(); t.soft(0, 0.215, 0.185, 0.115, "#ff9a34", 0.014); t.soft(0, 0.105, 0.105, 0.052, "#fff4e2", 0.010); t.oval(0.090, 0.200, 0.052, 0.060, "#fff4e2", both=True)
    for p in [[(0.030, 0.292), (0.020, 0.318), (0.026, 0.345)], [(0.064, 0.286), (0.070, 0.312), (0.090, 0.334)], [(0.178, 0.226), (0.158, 0.214), (0.144, 0.208)], [(0.186, 0.190), (0.164, 0.180), (0.148, 0.176)], [(0.180, 0.152), (0.158, 0.150), (0.140, 0.152)], [(0.166, 0.118), (0.146, 0.122), (0.130, 0.130)]]: t.line(p, 0.0088, "#3a2620", True, True)
    t.line([(0, 0.262), (0, 0.300), (0, 0.342)], 0.0088, "#3a2620", False, True); t.oval(0, 0.152, 0.020, 0.013, "#e8687a"); t.line([(0, 0.142), (0, 0.120)], 0.0026, "#3a2620")
    for y in (0.118, 0.106): t.oval(0.040, y, 0.0036, 0.0036, "#3a2620", both=True); t.oval(0.054, y + 0.003, 0.0032, 0.0032, "#3a2620", both=True)
    return t


def chat():
    t = T(); t.soft(0, 0.112, 0.082, 0.044, "#fffaf4", 0.010); t.soft(0.090, 0.206, 0.052, 0.056, "#c9b5f2", 0.010, both=True); t.oval(0, 0.151, 0.017, 0.012, "#ff7f9d"); t.line([(0, 0.142), (0, 0.122)], 0.0026, "#5a3a5e")
    for a, b in [((0.066, 0.124), (0.166, 0.146)), ((0.068, 0.112), (0.172, 0.114)), ((0.064, 0.100), (0.160, 0.082))]: t.line([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.004), b], 0.0036, "#5a3a5e", True, True)
    for x, y in ((0.034, 0.116), (0.044, 0.104), (0.032, 0.104)): t.oval(x, y, 0.0030, 0.0030, "#5a3a5e", both=True)
    for p in [[(0, 0.268), (0, 0.300), (0, 0.330)], [(0.030, 0.272), (0.038, 0.300), (0.042, 0.322)]]: t.line(p, 0.0075, "#8f6fd8", True, True)
    return t


def papillon():
    t = T()
    haut = [(0.016, 0.176), (0.040, 0.238), (0.088, 0.288), (0.150, 0.306), (0.186, 0.272), (0.182, 0.222), (0.146, 0.186), (0.090, 0.166), (0.040, 0.160)]; bas = [(0.016, 0.164), (0.060, 0.160), (0.118, 0.156), (0.158, 0.130), (0.152, 0.092), (0.116, 0.080), (0.076, 0.104), (0.036, 0.142)]
    for f, k, c in ((haut, 1.0, "#4a2f86"), (bas, 1.0, "#4a2f86"), (haut, 0.88, "#7b5be0"), (bas, 0.86, "#e85fa8"), (haut, 0.70, "#58b8f2"), (bas, 0.66, "#ff9fc4")):
        cx = sum(x for x, _ in f) / len(f); cy = sum(y for _, y in f) / len(f); t.poly(curve([(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in f] + [(cx + (f[0][0] - cx) * k, cy + (f[0][1] - cy) * k)]), c, True)
    for x, y, r in ((0.160, 0.280, 0.0075), (0.172, 0.256, 0.0058), (0.140, 0.292, 0.0055), (0.138, 0.104, 0.0060), (0.122, 0.092, 0.0045)): t.oval(x, y, r, r, "#ffffff", both=True)
    t.oval(0, 0.178, 0.0085, 0.044, "#3a2560"); t.line([(0.002, 0.220), (0.014, 0.262), (0.034, 0.286)], 0.0030, "#3a2560", True); t.oval(0.036, 0.288, 0.0062, 0.0062, "#ffd34f", both=True); return t


def pirate():
    t = T(); t.line([(-0.200, 0.278), (-0.120, 0.232), (-0.090, 0.206)], 0.0056, "#2c2434"); t.line([(-0.050, 0.236), (0.040, 0.280), (0.200, 0.320)], 0.0056, "#2c2434"); t.oval(-0.090, 0.200, 0.050, 0.058, "#2c2434")
    m = [(0.000, 0.122), (0.026, 0.132), (0.058, 0.126), (0.088, 0.118), (0.112, 0.136), (0.104, 0.112), (0.078, 0.102), (0.044, 0.110), (0.016, 0.114)]; t.poly(curve(m + [m[0]]), "#3a2a2a", True)
    t.line([(0.118, 0.172), (0.146, 0.140)], 0.0030, "#b8574f"); [t.line([(0.118 + 0.010 * k + 0.002, 0.160 - 0.011 * k + 0.004), (0.128 + 0.010 * k, 0.166 - 0.011 * k + 0.004)], 0.0020, "#b8574f") for k in range(3)]
    for x, y in ((0.0, 0.052), (0.016, 0.056), (-0.016, 0.056), (0.030, 0.062), (-0.030, 0.062), (0.008, 0.042), (-0.008, 0.042)): t.oval(x, y, 0.0034, 0.0040, "#3a2a2a")
    t.oval(0.060, 0.312, 0.015, 0.014, "#ffffff"); t.oval(0.060, 0.300, 0.010, 0.007, "#ffffff"); [t.oval(0.060 + k * 0.006, 0.312, 0.0034, 0.0040, "#2c2434") for k in (-1, 1)]; return t


def panda():
    t = T(); t.soft(0, 0.180, 0.180, 0.165, "#fffdf8", 0.012); t.oval(0.096, 0.194, 0.050, 0.064, "#3a3644", -0.42, True); t.oval(0, 0.150, 0.022, 0.014, "#3a3644"); t.oval(-0.006, 0.154, 0.006, 0.003, "#8d8899"); t.soft(0.140, 0.122, 0.022, 0.014, "#ffb3c0", 0.007, both=True); return t


def arcenciel():
    t = T()
    for k, c in enumerate(("#f2545b", "#ff9f43", "#ffd93d", "#5fd08a", "#4fb3f2", "#8f6fe0")): t.line([(-0.168, 0.128 + 0.0 * k), (-0.092, 0.168 - k * 0.0095 + 0.006), (0.0, 0.186 - k * 0.0095), (0.092, 0.168 - k * 0.0095 + 0.006), (0.168, 0.128)], 0.0056, c)
    for x, y, r in ((0.146, 0.122, 0.019), (0.166, 0.128, 0.016), (0.156, 0.140, 0.017), (0.132, 0.130, 0.013)): t.oval(x, y, r, r * 0.86, "#ffffff", both=True)
    for x, y, r in ((0.052, 0.292, 0.012), (-0.020, 0.310, 0.009), (-0.070, 0.286, 0.011)): t.star(x, y, r, "#ffd34f")
    return t


def etoiles():
    t = T(); t.soft(0.092, 0.206, 0.062, 0.062, "#5a55c8", 0.016, both=True); t.soft(0, 0.290, 0.110, 0.034, "#3f3a9a", 0.018)
    t.oval(0, 0.300, 0.025, 0.025, "#ffe27a"); m = T(); m.oval(0.011, 0.305, 0.022, 0.022, "#3f3a9a"); t.im.alpha_composite(m.im); t.d = ImageDraw.Draw(t.im)
    for x, y, r in ((0.150, 0.150, 0.016), (0.166, 0.180, 0.010), (0.128, 0.136, 0.009), (0.058, 0.306, 0.012), (0.092, 0.290, 0.009), (0.160, 0.262, 0.010)): t.star(x, y, r, "#ffe27a", both=True)
    for x, y in ((0.144, 0.172), (0.112, 0.146), (0.172, 0.232), (0.036, 0.284), (0.118, 0.276)): t.oval(x, y, 0.0028, 0.0028, "#ffffff", both=True)
    return t


def fleurs():
    t = T(); t.line([(-0.150, 0.262), (-0.080, 0.302), (0.0, 0.316), (0.080, 0.302), (0.150, 0.262)], 0.0034, "#4f9a5c"); t.line([(0.156, 0.150), (0.140, 0.132), (0.112, 0.118)], 0.0030, "#4f9a5c", True)
    def fleur(x, y, r, c, coeur="#ffd34f"):
        for k in range(5): a = k * math.tau / 5 + 0.3; t.oval(x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a), r * 0.50, r * 0.42, c, a)
        t.oval(x, y, r * 0.34, r * 0.34, coeur)
    for x, y, a in ((-0.110, 0.292, 0.7), (-0.042, 0.316, 0.3), (0.046, 0.316, -0.3), (0.112, 0.291, -0.7), (0.128, 0.118, 0.9), (-0.128, 0.118, -0.9)): t.oval(x, y, 0.013, 0.0055, "#6cc07a", a)
    fleur(0, 0.314, 0.030, "#ff8fb0"); fleur(0.076, 0.302, 0.022, "#ffffff"); fleur(-0.076, 0.302, 0.022, "#ffffff"); fleur(0.142, 0.268, 0.021, "#c79bf2"); fleur(-0.142, 0.268, 0.021, "#c79bf2")
    fleur(0.150, 0.142, 0.022, "#ff8fb0"); fleur(-0.150, 0.142, 0.022, "#ff8fb0"); fleur(0.118, 0.120, 0.013, "#ffffff"); fleur(-0.118, 0.120, 0.013, "#ffffff"); return t


def heros():
    t = T(); mask(t, "#8c1f2c", 0.268, 0.140, 0.182, 0.016, 0.046); mask(t, "#e8423f", 0.260, 0.149, 0.170, 0.014, 0.040); t.star(0, 0.310, 0.030, "#8c5a10"); t.star(0, 0.310, 0.025, "#ffd34f")
    for y in (0.140, 0.124): t.line([(0.128, y), (0.168, y + 0.008)], 0.0042, "#ffd34f", True, True)
    return t


def dragon():
    t = T(); t.soft(0, 0.300, 0.130, 0.040, "#2fae8e", 0.012); t.soft(0.158, 0.170, 0.034, 0.090, "#2fae8e", 0.012, both=True)
    for r in range(3):
        for k in range(-4 + r, 5 - r):
            x = k * 0.030 + (0.015 if r % 2 else 0); y = 0.276 + r * 0.024
            if abs(x) < 0.125: t.oval(x, y, 0.0165, 0.0150, "#1d7f6a"); t.oval(x, y + 0.0022, 0.0140, 0.0120, ("#5fe0b8", "#46cfa6", "#38bd96")[r])
    for r in range(5):
        for k in range(2): x = 0.150 + k * 0.022 - r * 0.003; y = 0.232 - r * 0.028 - k * 0.013; t.oval(x, y, 0.0150, 0.0150, "#1d7f6a", both=True); t.oval(x, y + 0.002, 0.0125, 0.0122, "#5fe0b8" if (r + k) % 2 else "#46cfa6", both=True)
    t.line([(0.014, 0.236), (0.050, 0.262), (0.110, 0.264), (0.156, 0.290)], 0.0052, "#ffce4a", True, True); t.oval(0.009, 0.150, 0.0045, 0.0032, "#1d7f6a", 0.5, True); t.poly([(0.046, 0.098), (0.058, 0.098), (0.052, 0.080)], "#ffffff", True); return t


def licorne():
    t = T(); t.soft(0.092, 0.210, 0.060, 0.058, "#ffb3dc", 0.014, both=True); t.soft(0.140, 0.130, 0.036, 0.024, "#b8e4ff", 0.012, both=True)
    t.poly([(-0.022, 0.262), (0.022, 0.262), (0.004, 0.352), (-0.004, 0.352)], "#c98a1e"); t.poly([(-0.018, 0.265), (0.018, 0.265), (0.002, 0.346), (-0.002, 0.346)], "#ffd86a")
    for k in range(4): y = 0.274 + k * 0.018; w = 0.018 - k * 0.0038; t.line([(-w, y), (0, y + 0.004), (w, y + 0.010)], 0.0021, "#c98a1e")
    for k, c in enumerate(("#ff9fd0", "#b79bf5", "#8fd6ff")): t.line([(0.028 + k * 0.006, 0.270), (0.062 + k * 0.010, 0.302 - k * 0.006), (0.112 + k * 0.008, 0.300 - k * 0.012), (0.158 + k * 0.004, 0.268 - k * 0.014)], 0.0072, c, True, True)
    for x, y, r in ((0.150, 0.146, 0.011), (0.128, 0.126, 0.008), (0.166, 0.122, 0.007)): t.star(x, y, r, "#ffffff", both=True)
    return t


def arlequin():
    t = T(); mask(t, "#2f2a55", 0.272, 0.138, 0.184, 0.014, 0.044); mask(t, "#fff6e6", 0.264, 0.147, 0.172, 0.012, 0.038); m = T(); mask(m, "#ffffff", 0.264, 0.147, 0.172, 0.012, 0.038); d = T(); col = ("#f2545b", "#ffd34f", "#4fb3f2", "#5fd08a", "#a06fe0")
    for i in range(-7, 8):
        for j in range(12):
            if (i + j) % 2 == 0: x, y = i * 0.026, 0.120 + j * 0.018; d.poly([(x, y + 0.018), (x + 0.026, y), (x, y - 0.018), (x - 0.026, y)], col[(i * 2 + j) % 5])
    t.im.paste(d.im, (0, 0), Image.composite(m.im.split()[3], Image.new("L", (W, W), 0), d.im.split()[3])); t.d = ImageDraw.Draw(t.im)
    t.oval(0.150, 0.120, 0.0075, 0.0075, "#ffd34f", both=True); t.poly([(0.150, 0.112), (0.157, 0.098), (0.150, 0.084), (0.143, 0.098)], "#f2545b", True); return t


def tricolore():
    t = T()
    for s in (1, -1):
        for k, c in enumerate(("#2f55c4", "#ffffff", "#e8423f")): x = s * 0.146 + (k - 1) * 0.021; t.poly([(x - 0.0108, 0.144), (x + 0.0108, 0.146), (x + 0.0108, 0.094), (x - 0.0108, 0.092)], c)
    for k, (x, y) in enumerate(((-0.066, 0.296), (0.0, 0.312), (0.066, 0.296))): t.star(x, y, 0.020, "#8c5a10"); t.star(x, y, 0.0165, ("#2f55c4", "#ffffff", "#e8423f")[k])
    return t


def coeurs():
    t = T(); t.heart(0.142, 0.138, 0.030, "#c2264e", True, -0.18); t.heart(0.142, 0.139, 0.024, "#ff5f86", True, -0.18); t.oval(0.134, 0.147, 0.005, 0.0035, "#ffd0dc", 0.6, True); t.heart(0.110, 0.112, 0.012, "#ff9fb8", True, 0.2); t.heart(0.168, 0.168, 0.010, "#ff9fb8", True, -0.3)
    t.heart(0, 0.304, 0.026, "#c2264e"); t.heart(0, 0.305, 0.0205, "#ff5f86"); t.heart(0.048, 0.300, 0.012, "#ff9fb8", True, -0.25); t.heart(0.082, 0.288, 0.009, "#ffffff", True, -0.35); return t


def flocon(t, x, y, R, c, r=0.0024):
    for k in range(6):
        a = k * math.pi / 3 + math.pi / 6; e = (x + R * math.cos(a), y + R * math.sin(a)); t.line([(x, y), e], r, c)
        for u in (0.52, 0.78):
            for s in (1, -1): b = (x + R * u * math.cos(a), y + R * u * math.sin(a)); t.line([b, (b[0] + R * 0.26 * math.cos(a + s * 0.95), b[1] + R * 0.26 * math.sin(a + s * 0.95))], r * 0.85, c)


def givre():
    t = T(); t.soft(0.096, 0.210, 0.068, 0.064, "#8fd8ff", 0.016, both=True); t.soft(0, 0.306, 0.100, 0.030, "#c9efff", 0.016); flocon(t, 0, 0.306, 0.031, "#ffffff", 0.0032); flocon(t, 0.148, 0.140, 0.025, "#ffffff", 0.0028); flocon(t, -0.148, 0.140, 0.025, "#ffffff", 0.0028)
    for p in [[(0.036, 0.262), (0.092, 0.282), (0.150, 0.270), (0.164, 0.244), (0.148, 0.234)], [(0.120, 0.120), (0.106, 0.104), (0.116, 0.092)]]: t.line(p, 0.0034, "#4fb3f2", True, True)
    for x, y in ((0.060, 0.306), (0.090, 0.296), (0.118, 0.158), (0.170, 0.170)): t.oval(x, y, 0.0034, 0.0034, "#ffffff", both=True)
    return t


def braise():
    t = T()
    for c, k, dy in (("#c22a1e", 1.0, 0.0), ("#ff7a2a", 0.76, -0.006), ("#ffd34f", 0.48, -0.010)):
        for x, h, w in ((0.172, 0.150, 0.026), (0.138, 0.098, 0.026), (0.104, 0.068, 0.024), (0.068, 0.044, 0.022), (0.030, 0.030, 0.022)):
            y0 = 0.052 + (x / 0.172) ** 2 * 0.050 + dy; hh = h * k; t.poly(curve([(x - w * k, y0), (x - w * 0.62 * k, y0 + hh * 0.42), (x + w * 0.16 * k, y0 + hh), (x + w * 0.36 * k, y0 + hh * 0.52), (x + w * k, y0 + hh * 0.20), (x + w * 0.9 * k, y0 - 0.012), (x - w * k, y0)]), c, True)
    for x, y, r in ((0.050, 0.292, 0.0055), (0.084, 0.306, 0.0040), (0.112, 0.284, 0.0050), (0.020, 0.314, 0.0040)): t.oval(x, y, r, r, "#ff9a34", both=True)
    return t


def citrouille():
    t = T(); t.soft(0, 0.178, 0.182, 0.150, "#ff9433", 0.012); [t.line([(x, 0.312), (x * 1.28, 0.180), (x, 0.050)], 0.0036, "#d96a14", True) for x in (0.050, 0.118)]
    t.poly([(0.040, 0.166), (0.142, 0.166), (0.098, 0.262)], "#2c2030", True); t.poly([(-0.018, 0.140), (0.018, 0.140), (0, 0.170)], "#2c2030"); b = curve([(0.104, 0.122), (0.060, 0.094), (0.0, 0.084)]); t.poly(b + [(-x, y) for x, y in reversed(b)] + [(-x, y - 0.030 + abs(x) * 0.14) for x, y in b] + [(x, y - 0.030 + abs(x) * 0.14) for x, y in reversed(b)], "#2c2030")
    t.line([(0, 0.312), (0.004, 0.334), (0.022, 0.346)], 0.0105, "#5a8f3c"); return t


TOUT = dict(tigre=tigre, chat=chat, papillon=papillon, pirate=pirate, panda=panda, arcenciel=arcenciel, etoiles=etoiles, fleurs=fleurs, heros=heros, dragon=dragon, licorne=licorne, arlequin=arlequin, tricolore=tricolore, coeurs=coeurs, givre=givre, braise=braise, citrouille=citrouille)
def vignette(n):
    """Une petite tete qui sourit, avec la peinture : c'est elle qu'on voit chez Boreal."""
    k = T(); k.poly(curve([(0, 0.360), (0.110, 0.338), (0.186, 0.262), (0.196, 0.178), (0.160, 0.086), (0.084, 0.026), (0, 0.012), (-0.084, 0.026), (-0.160, 0.086), (-0.196, 0.178), (-0.186, 0.262), (-0.110, 0.338), (0, 0.360)]), "#f7cba8"); peau = k.im.split()[3]
    f = Image.open(os.path.join(OUT, n + ".png")).resize((W, W), Image.LANCZOS); k.im.alpha_composite(Image.composite(f, Image.new("RGBA", f.size), peau)); k.d = ImageDraw.Draw(k.im)
    for s in (1, -1):
        x = s * 0.090; k.oval(x, 0.196, 0.0345, 0.0455, "#2c1f33"); k.oval(x, 0.195, 0.0300, 0.0400, "#ffffff"); k.oval(x, 0.193, 0.0255, 0.0350, "#4f7fc0"); k.oval(x, 0.196, 0.0140, 0.0190, "#1c1626"); k.star(x - 0.009, 0.211, 0.0115, "#ffffff", 4, 0.42); k.oval(x + 0.011, 0.177, 0.0050, 0.0050, "#ffffff"); k.line([(x - 0.036, 0.206), (x, 0.246), (x + 0.036, 0.206)], 0.0042, "#2c1f33")
    k.line([(-0.026, 0.104), (0, 0.090), (0.026, 0.104)], 0.0032, "#8e3b3f"); o = os.path.join(OUT, "..", "..", "icons", "tenue"); k.im.crop((int(W * 0.02), int(W * 0.14), int(W * 0.98), W)).resize((192, 172), Image.LANCZOS).save(os.path.join(o, "fard_" + n + ".png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[1:] or TOUT: TOUT[n]().save(n); vignette(n); print(n, end=" ", flush=True)
    print()
