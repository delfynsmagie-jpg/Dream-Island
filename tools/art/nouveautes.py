"""Nouveautes : les objets ajoutes apres coup. Ils ont leurs propres fichiers, les modeles plus anciens ne changent donc pas."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models")


def pomme_de_pin():
    """Posee sur sa queue, pointe en haut ; accrochee a l'arbre, le jeu la retourne."""
    ms = [lathe([(0.0, 0.0), (0.020, 0.004), (0.040, 0.030), (0.046, 0.070), (0.034, 0.120), (0.012, 0.158), (0.0, 0.165)], 9, "objet", hexc("#6E4630"))]
    for i in range(7):
        t = i / 6; y = 0.018 + 0.125 * t; r = 0.050 * (1 - 0.72 * t ** 1.5) + 0.006 * np.sin(np.pi * t); n = 8 if t < 0.75 else 5
        for k in range(n):
            a = (k + 0.5 * (i % 2)) * 2 * np.pi / n; s = 0.024 * (1 - 0.45 * t)
            e = ellipsoid((s * 1.1, 0.0085, s * 0.95), (0, 0, 0), 5, 3, "objet", hexc("#9C6A44")); f = np.clip((e.v[:, 0] / s + 1) / 2, 0, 1); e.c[:, :3] = mixc(hexc("#8A5A3A"), hexc("#DDA873"), f)
            ms.append(e.transform(T(np.cos(a) * r, y, -np.sin(a) * r) @ Ry(np.degrees(a)) @ Rz(38 - 20 * t)))
    m = merge(ms, "objet"); vertex_ao([m], 20, 0.08, 0.8); return m


if __name__ == "__main__":
    print("nouveautes", save_static(os.path.join(OUT, "nouveautes.glb"), {"pomme_de_pin": pomme_de_pin()}))
