"""Les petites formes qui volent autour des merveilles : assets/textures/eclats.png, seize cases de 128 pixels (4 x 4).

R : la forme pleine, G : son coeur plus clair, B : son halo, A : 1. La couleur vient du jeu (voir shaders/eclat.gdshaderinc).
Cases : 0 point, 1 etoile, 2 eclat a quatre branches, 3 bulle, 4 petale, 5 note, 6 flocon, 7 braise, 8 coeur, 9 plume, 10 feuille, 11 anneau, 12 papillon, 13 cristal, 14 luciole, 15 double note.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N, S = 128, 4
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "eclats.png")


def toile(): im = Image.new("L", (N * S, N * S), 0); return im, ImageDraw.Draw(im)


def pts(P): return [((0.5 + x) * N * S, (0.5 - y) * N * S) for x, y in P]


def case(k):
    f, d = toile(); g, e = toile(); C = lambda x, y, r: [(0.5 + x - r) * N * S, (0.5 - y - r) * N * S, (0.5 + x + r) * N * S, (0.5 - y + r) * N * S]
    if k == 0: d.ellipse(C(0, 0, 0.20), 255); e.ellipse(C(0, 0, 0.11), 255)
    elif k == 1:
        P = [(np.sin(i * np.pi / 5) * (0.34 if i % 2 == 0 else 0.155), np.cos(i * np.pi / 5) * (0.34 if i % 2 == 0 else 0.155)) for i in range(10)]; d.polygon(pts(P), 255); e.polygon(pts([(x * 0.55, y * 0.55) for x, y in P]), 255)
    elif k == 2:
        P = [(np.sin(i * np.pi / 4) * (0.42 if i % 2 == 0 else 0.055), np.cos(i * np.pi / 4) * (0.42 if i % 2 == 0 else 0.055)) for i in range(8)]; d.polygon(pts(P), 255); e.polygon(pts([(x * 0.5, y * 0.5) for x, y in P]), 255); e.ellipse(C(0, 0, 0.05), 255)
    elif k in (3, 11):
        w = 0.030 if k == 3 else 0.045; d.ellipse(C(0, 0, 0.34), 255); d.ellipse(C(0, 0, 0.34 - w), 40 if k == 3 else 0); d.ellipse(C(-0.13, 0.14, 0.055), 255) if k == 3 else None; e.ellipse(C(-0.13, 0.14, 0.045), 255) if k == 3 else None
    elif k == 4: d.polygon(pts([(0, -0.34), (0.15, -0.16), (0.20, 0.08), (0.10, 0.28), (0, 0.22), (-0.10, 0.28), (-0.20, 0.08), (-0.15, -0.16)]), 255); e.polygon(pts([(0, -0.24), (0.07, 0.02), (0, 0.12), (-0.07, 0.02)]), 255)
    elif k in (5, 15):
        if k == 5: d.ellipse(C(-0.09, -0.21, 0.105), 255); d.rectangle([(0.5 - 0.020) * N * S, (0.5 - 0.31) * N * S, (0.5 + 0.018) * N * S, (0.5 + 0.21) * N * S], 255); d.polygon(pts([(0.018, 0.31), (0.018, 0.16), (0.20, 0.02), (0.16, 0.16)]), 255)
        else: d.ellipse(C(-0.20, -0.21, 0.085), 255); d.ellipse(C(0.14, -0.16, 0.085), 255); d.polygon(pts([(-0.155, -0.2), (-0.12, -0.2), (-0.12, 0.27), (-0.155, 0.27)]), 255); d.polygon(pts([(0.185, -0.15), (0.22, -0.15), (0.22, 0.32), (0.185, 0.32)]), 255); d.polygon(pts([(-0.155, 0.27), (0.22, 0.33), (0.22, 0.22), (-0.155, 0.16)]), 255)
    elif k == 6:
        for i in range(6):
            a = i * np.pi / 3; u = np.array([np.sin(a), np.cos(a)]); v = np.array([u[1], -u[0]]); d.line(pts([(0, 0), tuple(u * 0.36)]), 255, int(0.036 * N * S)); [d.line(pts([tuple(u * r), tuple(u * (r + 0.08) + s * v * 0.09)]), 255, int(0.028 * N * S)) for r in (0.16, 0.25) for s in (-1, 1)]
        e.ellipse(C(0, 0, 0.07), 255)
    elif k == 7: d.polygon(pts([(0, 0.36), (0.09, 0.12), (0.15, -0.08), (0.10, -0.26), (0, -0.33), (-0.11, -0.25), (-0.14, -0.06), (-0.05, 0.06)]), 255); e.polygon(pts([(0.01, 0.06), (0.06, -0.12), (0.03, -0.24), (-0.05, -0.22), (-0.06, -0.08)]), 255)
    elif k == 8: P = [(0.019 * 16 * np.sin(t) ** 3, 0.019 * (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t))) for t in np.linspace(0, 2 * np.pi, 60)]; d.polygon(pts(P), 255); e.ellipse(C(-0.12, 0.10, 0.06), 255)
    elif k == 9: d.polygon(pts([(-0.02, -0.38), (0.12, -0.12), (0.15, 0.12), (0.06, 0.36), (-0.08, 0.20), (-0.12, -0.06)]), 255); e.line(pts([(-0.02, -0.38), (0.04, 0.28)]), 255, int(0.022 * N * S))
    elif k == 10: d.polygon(pts([(0, -0.36), (0.16, -0.10), (0.15, 0.12), (0, 0.36), (-0.15, 0.12), (-0.16, -0.10)]), 255); e.line(pts([(0, -0.36), (0, 0.28)]), 255, int(0.020 * N * S))
    elif k == 12:
        for s in (-1, 1): d.polygon(pts([(0, 0.02), (s * 0.12, 0.26), (s * 0.32, 0.30), (s * 0.34, 0.10), (s * 0.16, 0.0)]), 255); d.polygon(pts([(0, 0.0), (s * 0.20, -0.04), (s * 0.24, -0.22), (s * 0.10, -0.28), (0, -0.10)]), 255); e.ellipse(C(s * 0.24, 0.18, 0.045), 255)
        d.ellipse([(0.5 - 0.022) * N * S, (0.5 - 0.17) * N * S, (0.5 + 0.022) * N * S, (0.5 + 0.17) * N * S], 255)
    elif k == 13: d.polygon(pts([(0, 0.40), (0.13, 0.12), (0.10, -0.26), (0, -0.38), (-0.10, -0.26), (-0.13, 0.12)]), 255); e.polygon(pts([(0, 0.32), (0.03, 0.08), (0.0, -0.28), (-0.08, -0.20), (-0.08, 0.10)]), 255)
    elif k == 14: d.ellipse(C(0, 0, 0.10), 255); e.ellipse(C(0, 0, 0.07), 255)
    f = f.resize((N, N), Image.LANCZOS); g = g.resize((N, N), Image.LANCZOS); y, x = np.mgrid[0:N, 0:N]; r = np.hypot((x + 0.5) / N - 0.5, (y + 0.5) / N - 0.5)
    h = np.array(f.filter(ImageFilter.GaussianBlur(9 if k != 14 else 5)), float) / 255; fond = np.clip(1 - r / 0.49, 0, 1) ** (2.2 if k != 14 else 1.5); halo = np.clip(np.maximum(h * 0.8, fond * (0.55 if k not in (3, 11) else 0.22)) * np.clip((0.5 - r) / 0.06, 0, 1), 0, 1)
    return np.dstack([np.array(f), np.array(g), (halo * 255).astype(np.uint8), np.full((N, N), 255, np.uint8)])


W = np.zeros((4 * N, 4 * N, 4), np.uint8)
for k in range(16): W[k // 4 * N:(k // 4 + 1) * N, k % 4 * N:(k % 4 + 1) * N] = case(k)
Image.fromarray(W, "RGBA").save(OUT); print("eclats.png", W.shape)

# un nuage de gris qui se raccorde a lui-meme : bruit filtre dans l'espace des frequences
rng = np.random.default_rng(21); n = 256; fy, fx = np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n), indexing="ij"); f_ = np.hypot(fx, fy); f_[0, 0] = 1
b = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * f_ ** -1.55 * (f_ < 0.16)).real; b = (b - b.min()) / (b.max() - b.min()); b = np.clip((b - 0.5) * 1.35 + 0.5, 0, 1)
Image.fromarray((b * 255).astype(np.uint8), "L").save(os.path.join(os.path.dirname(OUT), "bruit.png")); print("bruit.png")
