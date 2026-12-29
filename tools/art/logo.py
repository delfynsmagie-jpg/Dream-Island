"""Le logo du jeu, donne par le proprietaire (29 decembre) : remis au propre, puis decline partout.
Le dessin n'est pas touche. On enleve le noir autour, on redresse le cadre (il etait un peu ovale et en escalier), on efface une tache
dans le ciel, puis on fabrique les icones d'Android, de l'iPhone, de la page web et des magasins."""
import math
import os

import cv2
import numpy as np
from PIL import Image, ImageFilter

ICI = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(ICI, "..", "..")
OUT = os.path.join(ROOT, "assets", "identite")
SOURCE = os.path.join(ICI, "source", "logo_proprietaire.png")
N = 1440                               # angles mesures
CADRE = 0.949                          # bord interieur du cadre, en part du rayon


def lire(img, x, y):
    return cv2.remap(img, x.astype(np.float32), y.astype(np.float32), cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)


def lisse(r, ordres, tours=4):
    """Courbe reguliere qui passe au mieux par les mesures, sans se laisser tromper par quelques-unes."""
    t = np.arange(len(r)) * 2 * np.pi / len(r)
    A = np.c_[np.ones(len(r)), *[f(k * t) for k in range(1, ordres + 1) for f in (np.cos, np.sin)]]
    ok = np.isfinite(r)
    for _ in range(tours):
        s, *_x = np.linalg.lstsq(A[ok], r[ok], rcond=None); e = np.abs(A @ s - r); ok = np.isfinite(r) & (e < max(1.2, 2.5 * np.nanmedian(e[ok])))
    return A @ s, ok.mean()


def bords(a, c):
    """Rayon du bord exterieur et du bord interieur du cadre, angle par angle."""
    t = np.arange(N) * 2 * np.pi / N; rs = np.arange(660, 555, -0.25)
    x, y = c[0] + np.outer(np.cos(t), rs), c[1] + np.outer(np.sin(t), rs)
    p = cv2.remap(a, x.astype(np.float32), y.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0)).astype(float)
    lum = p.max(axis=2); dehors = np.full(N, np.nan); dedans = np.full(N, np.nan)
    for k in range(N):
        i = int(np.argmax(lum[k] > 125)); dehors[k] = rs[i]
        j0 = i + 40                    # dix pixels plus loin, on est dans le creme
        ref = np.median(p[k, j0:j0 + 24], axis=0)
        loin = np.abs(p[k, j0 + 24:j0 + 130] - ref).max(axis=1) > 62
        if loin.any(): dedans[k] = rs[j0 + 24 + int(np.argmax(loin))]
    return dehors, dedans


def ciel_net(a, c, Ri):
    """Efface la tache grise du ciel, contre le cadre : a sa place, le bleu qui l'entoure."""
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]; f = a.astype(float); r = np.hypot(x - c[0], y - c[1]); ri = np.interp((np.arctan2(y - c[1], x - c[0]) % (2 * np.pi)) / (2 * np.pi) * N, np.arange(N + 1), np.r_[Ri, Ri[0]])
    zone = np.zeros(a.shape[:2], np.uint8); cv2.fillPoly(zone, [np.array([(846, 56), (920, 56), (920, 105), (880, 102), (846, 91)])], 255); zone = (zone > 0) & (r < ri + 4)
    bleu = (f[:, :, 2] > 235) & (f[:, :, 0] < 75) & (r < ri - 6) & (abs(x - 880) < 110) & (y < 150) & ~zone
    A = lambda m: np.c_[np.ones(m.sum()), x[m] - 880, y[m] - 90, (x[m] - 880) ** 2, (y[m] - 90) ** 2]
    s, *_x = np.linalg.lstsq(A(bleu), f[bleu], rcond=None); f[zone] = A(zone) @ s
    doux = cv2.GaussianBlur(f, (0, 0), 1.4); bord = cv2.dilate(zone.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool) & (r < ri - 4) & ~cv2.erode(zone.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool); f[bord] = doux[bord]
    return f.clip(0, 255).round().astype(np.uint8)


def propre(D=1200):
    """Le logo, rond, net, sur fond transparent : D pixels de diametre."""
    a = np.array(Image.open(SOURCE).convert("RGB"))
    c = np.array([626.5, 625.0]); Re, pe = lisse(bords(a, c)[0], 7); Ri, pi_ = lisse(bords(a, c)[1], 7)
    a = ciel_net(a, c, Ri)
    print("bord exterieur %.0f a %.0f px, interieur %.0f a %.0f px (mesures gardees : %d %%, %d %%)" % (Re.min(), Re.max(), Ri.min(), Ri.max(), pe * 100, pi_ * 100))
    k = 2; S = D * k; yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); u, v = (xx + 0.5) / (S / 2) - 1, (yy + 0.5) / (S / 2) - 1
    rho = np.hypot(u, v); th = np.arctan2(v, u) % (2 * np.pi); idx = th / (2 * np.pi) * N
    tour = lambda r: np.interp(idx, np.arange(N + 1), np.r_[r, r[0]])
    re, ri, rm = tour(Re), tour(Ri), float(Ri.mean()) / CADRE
    # le milieu ne bouge pas ; plus on approche du cadre, plus on suit sa vraie forme : elle devient un cercle
    w = np.clip((rho / CADRE - 0.62) / 0.38, 0, 1); w = w * w * (3 - 2 * w); dans = rho * rm * (1 - w) + rho / CADRE * ri * w
    r = np.where(rho <= CADRE, dans, ri + (np.minimum(rho, 1.0) - CADRE) / (1 - CADRE) * (re - ri))
    img = lire(a, c[0] + r * np.cos(th), c[1] + r * np.sin(th)).astype(np.float32)
    # le cadre : ses propres couleurs, lissees tout autour ; ni escalier, ni frange sombre
    t = (np.arange(720) + 0.5) * 2 * np.pi / 720; q = np.linspace(0, 1, 48); q_ = CADRE + (1 - CADRE) * (0.10 + 0.76 * q)
    P = np.stack([lire(img, (1 + np.cos(t) * x) * S / 2 - 0.5, (1 + np.sin(t) * x) * S / 2 - 0.5).reshape(720, -1, 3)[:, 0] for x in q_], axis=1)
    P = cv2.GaussianBlur(np.concatenate([P[-90:], P, P[:90]]), (0, 0), sigmaX=1.6, sigmaY=14)[90:-90]
    pol = np.clip((rho - CADRE) / (1 - CADRE), 0, 1) * 47; anneau = cv2.remap(np.concatenate([P, P[:2]]).astype(np.float32), pol.astype(np.float32), (th / (2 * np.pi) * 720 - 0.5).clip(0, 720).astype(np.float32), cv2.INTER_LINEAR)
    px = 1.0 / (S / 2); m = np.clip((rho - CADRE) / px + 0.5, 0, 1)[..., None]
    ombre = 1 - 0.20 * np.exp(-np.clip(CADRE - rho, 0, 1) / 0.010)[..., None]      # le cadre fait une petite ombre sur l'image
    img = np.clip(img, 0, 255) * ombre * (1 - m) + anneau * m
    alpha = np.clip((1 - rho) / px + 0.5, 0, 1) * 255
    im = Image.fromarray(np.dstack([img, alpha]).clip(0, 255).astype(np.uint8), "RGBA")
    return reduire(im, D)


def reduire(im, d):
    """Reduit sans que la couleur cachee du bord transparent ne deborde, puis reveille un peu les contours."""
    a = np.asarray(im).astype(np.float32); al = a[:, :, 3:] / 255; p = np.dstack([a[:, :, :3] * al, al * 255])
    p = cv2.resize(p, (d, d), interpolation=cv2.INTER_AREA); al = p[:, :, 3:] / 255
    rgb = np.where(al > 0.002, p[:, :, :3] / np.maximum(al, 0.002), 252)
    return Image.fromarray(np.dstack([rgb, p[:, :, 3]]).clip(0, 255).round().astype(np.uint8), "RGBA")


def petit(im, d):
    o = reduire(im, d)
    if d <= 432:
        f = o.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.8, percent=70, threshold=2)); f.putalpha(o.split()[3]); return f
    return o


def fond(S):
    """La couleur du cadre, a peine plus claire en haut : l'icone reste propre quelle que soit la forme que lui donne le telephone."""
    h, b = np.array([255, 243, 222]), np.array([246, 222, 186]); g = np.linspace(0, 1, S)[:, None, None]
    return Image.fromarray(np.broadcast_to(h * (1 - g) + b * g, (S, S, 3)).round().astype(np.uint8), "RGB")


def carre(im, S, part):
    f = fond(S).convert("RGBA"); d = round(S * part); f.alpha_composite(petit(im, d), ((S - d) // 2, (S - d) // 2)); return f.convert("RGB")


def silhouette(S=432):
    """Icone d'une seule couleur (Android 13) : la petite maison du logo, ses feuilles, et la planche du titre."""
    k = 4; s = S * k; a = np.zeros((s, s), np.uint8); u = lambda pts: [np.array([((x * 0.60 + 0.5) * s, (y * 0.60 + 0.5) * s) for x, y in pts]).round().astype(np.int32)]
    def rond(x, y, r, v): cv2.circle(a, (round((x * 0.60 + 0.5) * s), round((y * 0.60 + 0.5) * s)), round(r * 0.60 * s), v, -1, cv2.LINE_AA)
    def trait(pts, e, v):
        for p, q in zip(pts, pts[1:]): cv2.line(a, tuple(u([p])[0][0].tolist()), tuple(u([q])[0][0].tolist()), v, round(e * 0.60 * s), cv2.LINE_AA)
    def feuille(x, y, ang, L):
        n = 24; b = [(L * i / n, 0.23 * L * math.sin(math.pi * (i / n) ** 0.85)) for i in range(n + 1)]; b += [(p, -q) for p, q in reversed(b)]
        cv2.fillPoly(a, u([(x + p * math.cos(ang) - q * math.sin(ang), y + p * math.sin(ang) + q * math.cos(ang)) for p, q in b]), 255, cv2.LINE_AA)
        trait([(x + 0.12 * L * math.cos(ang), y + 0.12 * L * math.sin(ang)), (x + 0.72 * L * math.cos(ang), y + 0.72 * L * math.sin(ang))], 0.020, 0)
    cv2.fillPoly(a, u([(-0.27, -0.13), (0.27, -0.13), (0.27, 0.20), (-0.27, 0.20)]), 255, cv2.LINE_AA)
    trait([(-0.37, -0.10), (0.0, -0.42), (0.37, -0.10)], 0.150, 0); trait([(-0.37, -0.115), (0.0, -0.435), (0.37, -0.115)], 0.105, 255)
    cv2.fillPoly(a, u([(-0.255, -0.12), (0.0, -0.335), (0.255, -0.12)]), 255, cv2.LINE_AA)
    cv2.fillPoly(a, u([(-0.10, -0.10), (0.10, -0.10), (0.10, 0.10), (-0.10, 0.10)]), 0, cv2.LINE_AA)
    trait([(0, -0.10), (0, 0.10)], 0.030, 255); trait([(-0.10, 0.0), (0.10, 0.0)], 0.030, 255)
    feuille(-0.26, 0.17, math.radians(207), 0.24); feuille(0.26, 0.17, math.radians(-27), 0.24)
    trait([(-0.30, 0.325), (-0.15, 0.305), (0, 0.300), (0.15, 0.305), (0.30, 0.325)], 0.180, 0); trait([(-0.29, 0.335), (-0.15, 0.315), (0, 0.31), (0.15, 0.315), (0.29, 0.335)], 0.125, 255)
    im = Image.new("RGBA", (s, s), (255, 255, 255, 0)); im.putalpha(Image.fromarray(a)); a_ = im.split()[3].resize((S, S), Image.LANCZOS)
    o = Image.new("RGBA", (S, S), (255, 255, 255, 0)); o.putalpha(a_); return o


def banniere(photo):
    """Banniere du magasin, 1024 x 500 : le logo a gauche, sur une photo prise par tools/dev/boutique.tscn (seules=9)."""
    f = Image.open(photo).convert("RGB"); w, h = f.size; k = max(1024 / w, 500 / h); f = f.resize((round(w * k), round(h * k)), Image.LANCZOS); f = f.crop(((f.size[0] - 1024) // 2, (f.size[1] - 500) // 2, (f.size[0] + 1024) // 2, (f.size[1] + 500) // 2)).convert("RGBA")
    d = 436; l = petit(propre(), d); m = Image.new("L", f.size, 0); m.paste(l.split()[3], (36, 40)); m = m.filter(ImageFilter.GaussianBlur(11)).point(lambda v: round(v * 0.45))
    f.alpha_composite(Image.merge("RGBA", (*(Image.new("L", f.size, k_) for k_ in (38, 28, 74)), m))); f.alpha_composite(l, (36, 30)); f.convert("RGB").save(os.path.join(ROOT, "docs", "boutique", "banniere_1024x500.png"), optimize=True)


def tout():
    im = propre(); g = lambda i, *p, **k: i.save(os.path.join(ROOT, *p), optimize=True, **k)
    # dans le jeu, il se detache du paysage par une ombre douce
    o = Image.new("RGBA", (1100, 1100), (0, 0, 0, 0)); m = Image.new("L", o.size, 0); m.paste(petit(im, 1024).split()[3], (38, 50)); m = m.filter(ImageFilter.GaussianBlur(15)).point(lambda v: round(v * 0.42))
    o = Image.merge("RGBA", (*(Image.new("L", o.size, k) for k in (38, 28, 74)), m)); o.alpha_composite(petit(im, 1024), (38, 30)); g(o, "assets", "identite", "logo.png")
    # Android : l'image visible fait les deux tiers du dessin ; le cadre touche tout juste le bord du rond
    av = Image.new("RGBA", (432, 432), (252, 236, 210, 0)); d = 284; av.alpha_composite(petit(im, d), ((432 - d) // 2, (432 - d) // 2)); g(av, "assets", "identite", "icone_avant.png")
    g(fond(432), "assets", "identite", "icone_fond.png"); g(silhouette(), "assets", "identite", "icone_mono.png")
    g(petit(im, 192), "assets", "identite", "icone_192.png"); g(petit(im, 512), "assets", "identite", "icone.png")
    # magasins et iPhone : des carres pleins, dont l'appareil arrondit lui-meme les coins
    g(carre(im, 512, 0.94), "assets", "identite", "icone_magasin.png"); g(carre(im, 512, 0.94), "docs", "boutique", "icone_512.png")
    g(carre(im, 1024, 0.94), "outils_ios", "icone_1024.png"); g(carre(im, 180, 0.95), "outils_web", "icone_180.png"); g(petit(im, 560), "outils_web", "logo.png")


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1: banniere(sys.argv[1])
    else: tout()
