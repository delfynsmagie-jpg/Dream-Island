"""Les petits metiers : deux fleurs de plus pour les bouquets de La Verriere, teintees a partir des vignettes du jeu.

python3 tools/art/metiers_icones.py    -> assets/icons/metiers/*.png
"""
import colorsys
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets/icons/objets"); OUT = os.path.join(ROOT, "assets/icons/metiers")


def teinter(nom, sortie, teinte, sat=1.0, val=1.0):
    """Change la couleur des petales seulement : le vert des feuilles et le coeur jaune restent."""
    im = np.asarray(Image.open(os.path.join(SRC, nom + ".png")).convert("RGBA")).astype(float) / 255.0; h = np.zeros(im.shape[:2]); s = h.copy(); v = h.copy()
    mx, mn = im[..., :3].max(-1), im[..., :3].min(-1); d = mx - mn; v = mx; s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]; dd = np.maximum(d, 1e-6)
    h = np.where(mx == r, ((g - b) / dd) % 6, np.where(mx == g, (b - r) / dd + 2, (r - g) / dd + 4)) / 6.0
    petale = (s > 0.10) & ((h > 0.86) | (h < 0.055)); H = np.where(petale, teinte, h); S = np.where(petale, np.clip(s * sat, 0, 1), s); V = np.where(petale, np.clip(v * val, 0, 1), v)
    i = np.floor(H * 6).astype(int) % 6; f = H * 6 - np.floor(H * 6); p, q, t = V * (1 - S), V * (1 - f * S), V * (1 - (1 - f) * S)
    out = np.stack([np.choose(i, [V, q, p, p, t, V]), np.choose(i, [t, V, V, q, p, p]), np.choose(i, [p, p, t, V, V, q]), im[..., 3]], -1)
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, sortie + ".png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); teinter("tulipe", "tulipe_or", 0.125, 1.05, 1.06); teinter("cosmos", "cosmos_ciel", 0.565, 1.15, 0.98); print("fleurs teintees")
