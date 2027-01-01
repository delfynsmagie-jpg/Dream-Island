#!/usr/bin/env python3
"""Les deux images de la lave, sans raccord : plaques de croute et leur relief.

assets/textures/lave.png        R : distance a la fissure la plus proche (0 dans le feu, 1 au milieu d'une plaque) ; V : teinte de la plaque ;
                                B : nuages de chaleur ; A : petites craquelures et filaments.
assets/textures/lave_relief.png normales de la croute (x, y) et hauteur, pour que le soleil accroche les plaques.
python3 tools/art/lave.py"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

N = 512
ICI = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures")
rng = np.random.default_rng(12)


def bruit(f, octaves=5, perte=0.55):
    """Bruit doux qui se repete sans raccord."""
    o = np.zeros((N, N)); a = 1.0; s = 0.0
    for k in range(octaves):
        g = rng.random((f, f)); g = np.pad(g, 2, mode="wrap"); y, x = np.mgrid[0:N, 0:N] * f / N + 2.0
        o += a * ndimage.map_coordinates(g, [y, x], order=3, mode="nearest"); s += a; a *= perte; f *= 2
    o /= s
    return (o - o.min()) / (o.max() - o.min())


def cellules(n, dx, dy, jeu=0.42):
    """Voronoi sans raccord : ecart entre les deux plaques les plus proches, et numero de la plaque."""
    c = np.stack(np.meshgrid(np.arange(n), np.arange(n), indexing="ij"), -1).reshape(-1, 2).astype(float); c[:, 1] += 0.5 * (c[:, 0] % 2)
    p = ((c + 0.5 + rng.uniform(-jeu, jeu, c.shape)) / n) % 1.0
    t = cKDTree(np.concatenate([p + np.array([i, j]) for i in (-1, 0, 1) for j in (-1, 0, 1)]))
    y, x = np.mgrid[0:N, 0:N] / N
    d, i = t.query(np.stack([(y + dy), (x + dx)], -1).reshape(-1, 2), k=2)
    return ((d[:, 1] - d[:, 0]) * n).reshape(N, N), (i[:, 0] % len(p)).reshape(N, N)


def main():
    a, b, c = bruit(4), bruit(5), bruit(7)
    # les plaques se deforment : rien n'est droit dans une croute de lave
    tordu = lambda k: ((a - 0.5) * k, (b - 0.5) * k)
    grand, qui = cellules(7, *tordu(0.16)); petit, _ = cellules(17, *tordu(0.10)); fin = bruit(24, 4)
    R = np.clip(grand / 0.62, 0, 1); R = R * (0.90 + 0.10 * np.clip(petit / 0.4, 0, 1))
    V = rng.random(qui.max() + 1)[qui]; V = ndimage.gaussian_filter(V, 1.2, mode="wrap")
    B = np.clip(0.62 * c + 0.38 * a, 0, 1); B = (B - B.min()) / (B.max() - B.min())
    A = np.clip(petit / 0.55, 0, 1) * (0.72 + 0.28 * fin)
    im = np.stack([R, V, B, A], -1)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(ICI, "lave.png"), optimize=True)
    # relief : plaques bombees et penchees, cordes de lave figee, grain de roche
    penche = (np.sin(2 * np.pi * (a * 2.2 + b)) * 0.5 + 0.5)
    corde = np.sin((c * 9.0 + a * 5.0) * 2 * np.pi) * 0.5 + 0.5
    H = np.clip(R / 0.30, 0, 1) ** 0.6 * (0.52 + 0.30 * V + 0.12 * penche) + 0.07 * corde * np.clip(R * 2, 0, 1) + 0.10 * (fin - 0.5) + 0.06 * np.clip(petit / 0.3, 0, 1)
    H = ndimage.gaussian_filter(H, 0.8, mode="wrap"); H = (H - H.min()) / (H.max() - H.min())
    gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * N * 0.5; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * N * 0.5
    k = 0.055; n = np.stack([-gx * k, -gy * k, np.ones_like(H)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    im = np.stack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, H], -1)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(ICI, "lave_relief.png"), optimize=True)
    print("lave.png, lave_relief.png")


if __name__ == "__main__":
    main()
