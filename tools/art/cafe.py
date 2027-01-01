"""Les plateaux et les pièces du Café des Jeux (dames, quatre à la suite, memory) -> assets/ui/cafe/*.png
Tout est dessiné quatre fois trop grand, puis réduit : les bords sont nets."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ICI = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(ICI, "..", "..", "assets", "ui", "cafe")
K = 4


def C(h, a=255): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)
def mel(a, b, t): return tuple(int(round(x * (1 - t) + y * t)) for x, y in zip(a, b))


def toile(w, h): im = Image.new("RGBA", (w * K, h * K), (0, 0, 0, 0)); return im, ImageDraw.Draw(im)
def fini(im, nom): w, h = im.size; im.resize((w // K, h // K), Image.LANCZOS).save(os.path.join(OUT, nom + ".png"), optimize=True); print(nom, w // K, h // K)
def rond(d, x, y, r, c): d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=c)
def pave(d, x, y, w, h, r, c): d.rounded_rectangle([x * K, y * K, (x + w) * K, (y + h) * K], r * K, fill=c)


def ombre(im, dy, flou, a):
    """Une ombre douce sous ce qui est dessiné."""
    al = im.split()[3].filter(ImageFilter.GaussianBlur(flou * K)); o = Image.new("RGBA", im.size, (38, 30, 66, 0)); o.putalpha(al.point(lambda v: int(v * a))); f = Image.new("RGBA", im.size, (0, 0, 0, 0)); f.paste(o, (0, int(dy * K))); f.alpha_composite(im); return f


def degrade(w, h, a, b):
    t = np.linspace(0, 1, h * K)[:, None, None]; g = np.array(a)[None, None] * (1 - t) + np.array(b)[None, None] * t; return Image.fromarray(np.broadcast_to(g, (h * K, w * K, 4)).astype(np.uint8), "RGBA")


def coller(im, src, masque): im.paste(Image.alpha_composite(im, src), (0, 0), masque); return im


def etoile(d, x, y, R, r, c, n=5, a0=-90):
    P = [];
    for k in range(n * 2): a = np.radians(a0 + 180 * k / n); q = R if k % 2 == 0 else r; P.append(((x + np.cos(a) * q) * K, (y + np.sin(a) * q) * K))
    d.polygon(P, fill=c)


def jeton(nom, c, motif):
    """Un jeton rond, creusé au milieu, avec son dessin."""
    S = 168; im, d = toile(S, S); m = S / 2; c0 = C(c)
    rond(d, m, m + 4, 78, mel(c0, C("#2a2140"), 0.34)); rond(d, m, m - 2, 78, mel(c0, C("#ffffff"), 0.10)); rond(d, m, m - 2, 70, c0); rond(d, m, m - 1, 57, mel(c0, C("#2a2140"), 0.20)); rond(d, m, m + 1, 55, mel(c0, C("#ffffff"), 0.10))
    for k in range(20):
        a = 2 * np.pi * k / 20; rond(d, m + np.cos(a) * 64, m - 2 + np.sin(a) * 64, 3.6, mel(c0, C("#ffffff"), 0.42))
    if motif == "etoile": etoile(d, m, m + 2, 36, 16, mel(c0, C("#2a2140"), 0.16)); etoile(d, m, m, 34, 15, mel(c0, C("#ffffff"), 0.62))
    else:
        for dy, t in ((2, None), (0, 0.62)):
            e = mel(c0, C("#2a2140"), 0.16) if t is None else mel(c0, C("#ffffff"), t)
            for k in range(5): a = -np.pi / 2 + 2 * np.pi * k / 5; rond(d, m + np.cos(a) * 20, m + dy + np.sin(a) * 20, 14.5, e)
            rond(d, m, m + dy, 9 if t else 8, mel(c0, C("#2a2140"), 0.10))
    fini(im, nom)


def grille():
    """Le devant de « quatre à la suite » : sept colonnes, six rangées, des trous."""
    P = 84; M = 26; W, H = 7 * P + 2 * M, 6 * P + 2 * M; im, d = toile(W, H + 34)
    pave(d, 0, 8, W, H, 34, C("#2f6f66")); pave(d, 0, 0, W, H, 34, C("#4fa38b"))
    for s in (30, W - 110): pave(d, s, H - 6, 80, 36, 12, C("#2f6f66")); pave(d, s, H - 12, 80, 36, 12, C("#45937d"))
    pave(d, 0, 0, W, H, 34, C("#4fa38b")); pave(d, 8, 7, W - 16, H - 16, 28, C("#5cb29a")); pave(d, 12, 12, W - 24, H - 24, 25, C("#4fa38b"))
    for x in range(7):
        for y in range(6): cx, cy = M + P * (x + 0.5), M + P * (y + 0.5); rond(d, cx, cy + 2.5, 38, C("#79c7b0")); rond(d, cx, cy - 1, 38, C("#3a8271"))
    for x in range(8):
        for y in range(7):
            cx, cy = M + P * x, M + P * y
            if 0 < x < 7 and 0 < y < 6: etoile(d, cx, cy, 7, 3, C("#8fd6c0"), 4, 0)
    a = np.array(im); h = Image.new("L", im.size, 0); e = ImageDraw.Draw(h)
    for x in range(7):
        for y in range(6): cx, cy = M + P * (x + 0.5), M + P * (y + 0.5); e.ellipse([(cx - 35) * K, (cy - 35) * K, (cx + 35) * K, (cy + 35) * K], fill=255)
    a[..., 3] = np.minimum(a[..., 3], 255 - np.array(h)); fini(Image.fromarray(a, "RGBA"), "quatre")


def damier():
    """Un damier de bois : huit sur huit, un cadre, des coins de laiton."""
    P = 70; M = 24; W = 8 * P + 2 * M; im, d = toile(W, W + 10); r = np.random.default_rng(5)
    pave(d, 0, 10, W, W, 26, C("#6b4630")); pave(d, 0, 0, W, W, 26, C("#a8653e")); pave(d, 5, 5, W - 10, W - 10, 22, C("#bd7a4e")); pave(d, 11, 11, W - 22, W - 22, 17, C("#a8653e")); d.rectangle([(M - 4) * K, (M - 4) * K, (W - M + 4) * K, (W - M + 4) * K], fill=C("#7a4a30"))
    for x in range(8):
        for y in range(8):
            fonce = (x + y) % 2 == 1; c = C("#4f8f7e" if fonce else "#fbeacb"); c = mel(c, C("#2a2140"), float(r.uniform(0, 0.05))); x0, y0 = M + x * P, M + y * P
            d.rectangle([x0 * K, y0 * K, (x0 + P) * K - 1, (y0 + P) * K - 1], fill=c)
            for k in range(3):
                yy = y0 + P * (k + float(r.uniform(0.2, 0.8))) / 3; d.line([x0 * K + 4, yy * K, (x0 + P) * K - 4, (yy + float(r.uniform(-2, 2))) * K], fill=mel(c, C("#2a2140"), 0.06), width=int(1.2 * K))
    for x in (0, 1):
        for y in (0, 1): cx, cy = 13 + x * (W - 26), 13 + y * (W - 26); rond(d, cx, cy + 1.5, 6.5, C("#8a5a2c")); rond(d, cx, cy, 6.5, C("#f2c45a")); rond(d, cx - 1.5, cy - 1.5, 2.4, C("#fff0c0"))
    fini(im, "damier")


def pion(nom, c, dame):
    """Un pion de bois verni, deux crans ; la dame porte une couronne."""
    S = 132; im, d = toile(S, S + 12); m = S / 2; c0 = C(c); som = mel(c0, C("#2a2140"), 0.42); cl = mel(c0, C("#ffffff"), 0.30)
    for k in range(2 if dame else 1):
        y = m + 8 - 11 * k; rond(d, m, y + 9, 54, som); rond(d, m, y, 54, mel(c0, C("#2a2140"), 0.12)); rond(d, m, y - 1, 51, c0)
    rond(d, m, y - 1, 40, mel(c0, C("#2a2140"), 0.18)); rond(d, m, y + 1, 38.5, mel(c0, C("#ffffff"), 0.08)); rond(d, m, y, 27, mel(c0, C("#2a2140"), 0.14)); rond(d, m, y + 1.2, 25.5, c0)
    d.arc([(m - 47) * K, (y - 48) * K, (m + 47) * K, (y + 46) * K], 200, 290, fill=cl, width=int(3.6 * K))
    if dame:
        o = C("#ffd35c"); b = C("#b9771e")
        for dy, e in ((2.5, b), (0, o)):
            P = [(-25, 13), (25, 13), (29, -12), (14, 0), (0, -20), (-14, 0), (-29, -12)]; d.polygon([((m + x) * K, (y + yy + dy) * K) for x, yy in P], fill=e)
            for x, yy in ((-29, -14), (0, -22), (29, -14)): rond(d, m + x, y + yy + dy, 4.6, e)
        rond(d, m, y + 5, 3.4, C("#f0705e")); rond(d, m - 13, y + 6.5, 2.6, C("#6fc7f0")); rond(d, m + 13, y + 6.5, 2.6, C("#6fc7f0"))
    fini(ombre(im, 3, 3, 0.35), nom)


def cartes():
    """Le dos et le devant des cartes du memory."""
    W, H = 150, 150; r = 24
    im, d = toile(W, H); pave(d, 5, 8, W - 10, H - 12, r, C("#4b3b8c")); pave(d, 5, 3, W - 10, H - 12, r, C("#8f7ce8")); pave(d, 12, 10, W - 24, H - 26, r - 6, C("#7b68d8")); m = W / 2; n = H / 2 - 3
    for x in range(-2, 3):
        for y in range(-2, 3):
            if (x + y) % 2 == 0 and (x or y): etoile(d, m + x * 22, n + y * 22, 6, 2.6, C("#9d8cf0"), 4, 0)
    rond(d, m, n, 27, C("#ffe08a")); rond(d, m, n, 23, C("#6a57c8")); etoile(d, m, n + 1, 18, 8, C("#ffe08a")); fini(im, "dos")
    im, d = toile(W, H); pave(d, 5, 8, W - 10, H - 12, r, C("#d9b58e")); pave(d, 5, 3, W - 10, H - 12, r, C("#fffaf0")); pave(d, 12, 10, W - 24, H - 26, r - 6, C("#fff1dc")); fini(im, "face")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); grille(); damier(); cartes(); jeton("jeton_0", "#f0705e", "etoile"); jeton("jeton_1", "#ffc94d", "fleur")
    for k, c in enumerate(("#f5e6cf", "#7a4536")): pion("pion_%d" % k, c, False); pion("dame_%d" % k, c, True)
