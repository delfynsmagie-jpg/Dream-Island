"""Texture de falaise dessinee par programme : pierres empilees, facettes, joints creux et mousse. Se repete sans raccord.

Sortie : assets/textures/roche.png  (R = clair ou sombre, G = joint, B = mousse, A = relief)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
N = 512
rng = np.random.default_rng(77)
yy, xx = np.meshgrid((np.arange(N) + 0.5) / N, (np.arange(N) + 0.5) / N, indexing="ij")
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def noise(cells, seed, octaves=4):
    """Bruit doux qui boucle sur les bords."""
    r = np.random.default_rng(seed); out = np.zeros((N, N)); amp = 1.0; tot = 0.0
    for _ in range(octaves):
        g = r.uniform(-1, 1, (cells, cells)); u, v = xx * cells, yy * cells
        out += amp * ndi.map_coordinates(g, [v - 0.5, u - 0.5], order=3, mode="grid-wrap"); tot += amp; amp *= 0.5; cells *= 2
    return out / tot


def voronoi(cols, rows, jitter, seed, sx=1.0, sy=1.0, warp=0.0):
    """Cellules en rangees decalees : numero, distance au centre et distance au bord (en fraction de cellule)."""
    r = np.random.default_rng(seed); P = []
    for j in range(rows):
        for i in range(cols):
            P.append(((i + 0.5 * (j % 2) + 0.5 + r.uniform(-jitter, jitter)) / cols, (j + 0.5 + r.uniform(-jitter, jitter) * 0.8) / rows))
    P = np.array(P); u = xx + warp * noise(6, seed + 1); v = yy + warp * noise(6, seed + 2)
    d1 = np.full((N, N), 9.0); d2 = d1.copy(); who = np.zeros((N, N), int); dx1 = np.zeros((N, N)); dy1 = np.zeros((N, N))
    for k, (px, py) in enumerate(P):
        dx = (u - px + 0.5) % 1.0 - 0.5; dy = (v - py + 0.5) % 1.0 - 0.5; d = np.hypot(dx * cols * sx, dy * rows * sy)
        m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); who = np.where(m, k, who); dx1 = np.where(m, dx * cols, dx1); dy1 = np.where(m, dy * rows, dy1); d1 = np.where(m, d, d1)
    return who, d1, d2 - d1, dx1, dy1, r


def main(out):
    who, d, edge, dx, dy, r = voronoi(4, 6, 0.40, 14, 0.74, 1.0, 0.034)
    n = who.max() + 1; tone = r.uniform(0.0, 1.0, n)[who]; tilt = r.uniform(-1, 1, (n, 2))[who]
    w2, _, e2, dx2, dy2, r2 = voronoi(10, 9, 0.46, 21, 1.0, 1.0, 0.022)          # facettes taillees dans chaque pierre
    k2 = w2.max() + 1; f_h = r2.uniform(-1, 1, k2)[w2]; f_t = r2.uniform(-1, 1, (k2, 2))[w2]
    grain = noise(20, 3, 5); large = noise(3, 9, 3)
    wide = 0.20 + 0.10 * noise(5, 61, 2)
    bump = ss(0.0, 1.0, np.clip(edge / wide, 0, 1)) ** 0.7
    H = 0.46 * bump + 0.24 * tone * bump + bump * (0.13 * (tilt[..., 0] * dx + tilt[..., 1] * dy) + 0.045 * f_h + 0.060 * (f_t[..., 0] * dx2 + f_t[..., 1] * dy2)) + 0.020 * grain
    blur = lambda a, q: ndi.gaussian_filter(a, q, mode="wrap")
    H = blur(H, 1.0); gx = ndi.sobel(H, axis=1, mode="wrap") / 8 * N / 9.0; gy = ndi.sobel(H, axis=0, mode="wrap") / 8 * N / 9.0
    nz = 1 / np.sqrt(1 + gx * gx + gy * gy); L = np.array([-0.30, -0.72, 0.62]); L /= np.linalg.norm(L)
    lit = (-gx * L[0] - gy * L[1] + L[2]) * nz                                       # lumiere venue d'en haut
    ao = np.clip((blur(H, 9) - H) * 3.4, 0, 1)
    clair = 0.50 + 0.62 * (lit - L[2]) + 0.17 * (tone - 0.5) + 0.05 * grain + 0.09 * large
    creux = np.clip(0.90 * (1 - ss(0.0, 0.32, bump)) + 0.55 * ao, 0, 1)
    top = blur(np.clip(gy * 1.1, 0, 1), 2.0)
    moss = ss(0.50, 0.86, 0.46 * top + 0.62 * (0.5 + 0.9 * noise(5, 44, 4)) + 0.10 * large) * (1 - creux * 0.35)
    im = np.stack([np.clip(clair, 0, 1), creux, np.clip(moss, 0, 1), np.clip(H, 0, 1)], -1)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(out)
    os.makedirs("/tmp/roche", exist_ok=True)
    a, b = np.array([0.36, 0.33, 0.46]), np.array([0.86, 0.80, 0.82]); v = (im[..., :1] * (b - a) + a) * (1 - 0.46 * im[..., 1:2]); v = v * (1 - 0.8 * im[..., 2:3]) + np.array([0.44, 0.66, 0.36]) * (0.55 + 0.6 * im[..., :1]) * 0.8 * im[..., 2:3]
    Image.fromarray((np.clip(np.tile(v, (2, 2, 1)), 0, 1) * 255).astype(np.uint8)).save("/tmp/roche/apercu.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "assets/textures/roche.png"))
