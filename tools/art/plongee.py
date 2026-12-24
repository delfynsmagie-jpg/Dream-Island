"""Tresors de la plongee : algues, corail, huitre a perle, oursin, soupe d'algues. Sortie : assets/models/plongee.glb et fiches."""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import collection as C_  # noqa: E402
from collection import *  # noqa: E402,F403
from collection import finish, H, Sp, Tu, La, St, bol, leaf, G2, G3, ROOT, PI  # noqa: E402

cos, sin = np.cos, np.sin


def algue():
    return [Tu([(cos(a) * 0.02, 0, sin(a) * 0.02), (cos(a) * 0.05 + 0.02 * sin(i), 0.13, sin(a) * 0.05), (cos(a) * 0.08 - 0.03 * sin(i), 0.24 + 0.03 * (i % 3), sin(a) * 0.08), (cos(a) * 0.12, 0.33 + 0.04 * (i % 3), sin(a) * 0.10)], [0.020, 0.006], 0, H(("#3E8F62", "#5DAF6E", "#2F7F6A")[i % 3]), 6, n=11) for i, a in enumerate(np.arange(8) * 0.785)] + [Sp(0.016, 0.018, 0.016, cos(a) * 0.07, 0.19, sin(a) * 0.07, 0, H("#A9DB8A"), 7, 5) for a in (0.4, 2.4, 4.4)]


def corail():
    ms = [La([(0, 0), (0.10, 0), (0.075, 0.035), (0, 0.045)], 0, 0, 0, 0, H("#C9B6A8"), 14)]
    for a, h, r in ((0.2, 0.30, 0.03), (1.7, 0.24, 0.07), (2.9, 0.27, 0.06), (4.2, 0.22, 0.08), (5.4, 0.26, 0.07)):
        x, z = cos(a), sin(a); ms.append(Tu([(x * r * 0.3, 0.02, z * r * 0.3), (x * r, h * 0.55, z * r), (x * r * 1.8, h, z * r * 1.8)], [0.024, 0.014], 0, H("#FF7F6E"), 7, n=8))
        for s in (-1, 1): ms += [Tu([(x * r, h * 0.55, z * r), (x * r * 1.5 + s * 0.05 * -z, h * 0.80, z * r * 1.5 + s * 0.05 * x)], [0.015, 0.010], 0, H("#FF9A86"), 6, n=4), Sp(0.014, 0.014, 0.014, x * r * 1.5 + s * 0.05 * -z, h * 0.80, z * r * 1.5 + s * 0.05 * x, 0, H("#FFC4B4"), 7, 5)]
        ms.append(Sp(0.018, 0.018, 0.018, x * r * 1.8, h, z * r * 1.8, 0, H("#FFC4B4"), 8, 6))
    return ms


def perle_mer():
    low = [Sp(0.150, 0.045, 0.125, 0, 0.045, 0, 0, H("#8E86A8"), 20, 8), Sp(0.128, 0.020, 0.105, 0, 0.078, 0.004, 0, H("#F6E6F2"), 18, 6)]
    up = [Tu([(cos(a) * 0.02, 0.10, -0.10), (cos(a) * 0.11, 0.17 + 0.03 * sin(a), -0.115), (cos(a) * 0.145, 0.16 + 0.10 * sin(a), -0.12)], [0.030, 0.026], 0, H(("#A39BBD", "#8E86A8")[i % 2]), 6, n=6) for i, a in enumerate(np.linspace(0.05, PI - 0.05, 9))]
    return low + up + [Sp(0.042, 0.042, 0.042, 0, 0.120, 0.020, 0, H("#FFFDF8"), 16, 11, glow=0.25)]


def oursin():
    ms = [Sp(0.085, 0.070, 0.085, 0, 0.080, 0, 0, H("#6A4A8E"), 14, 9)]; n = 46
    for i in range(n):
        y = 1 - 1.75 * (i + 0.5) / n; r = np.sqrt(max(0, 1 - y * y)); a = i * 2.39996; d = np.array([cos(a) * r, y, sin(a) * r]); c = np.array([0, 0.080, 0])
        ms.append(Tu([tuple(c + d * 0.065), tuple(c + d * 0.148)], [0.0085, 0.002], 0, H(("#8F6BC0", "#7A57AA")[i % 2]), 5, n=2))
    return ms


def soupe_algues(): return bol("#4FA08F") + [La([(0, 0), (0.092, 0), (0, 0.004)], 0, 0.078, 0, 0, H("#A9CF9A"), 20)] + [leaf(0.060, 0.016, T(cos(a) * 0.02, 0.086, sin(a) * 0.02) @ Ry(np.degrees(a)) @ Rz(8), H("#2F7F6A"), 4) for a in np.arange(5) * 1.257] + [Sp(0.012, 0.010, 0.012, x, 0.088, z, 0, H("#FFF6E8"), 7, 5) for x, z in ((0.05, 0.03), (-0.04, 0.04), (0.0, -0.055))]


F = {
    "algue": (algue, "Algue", "f", "plage", 16, "Elle dansait très bien, juste avant.", {}), "oursin": (oursin, "Oursin", "m", "plage", 45, "Il n'aime pas les câlins, mais il apprécie l'intention.", {}),
    "corail": (corail, "Corail", "m", "plage", 75, "Une branche tombée toute seule, au fond de l'eau.", {}), "perle_mer": (perle_mer, "Huître à perle", "f", "plage", 220, "Elle gardait un secret tout rond.", {}),
    "soupe_algues": (soupe_algues, "Soupe d'algues", "f", "plat", 90, "Elle a le goût des vacances sous la pluie.", {"mangeable": True, "effet": ["patience", 240]}),
}
D = os.path.join(ROOT, "data")
O = json.load(open(os.path.join(D, "objets.json"))); R = json.load(open(os.path.join(D, "recettes.json")))
for k, (f, nom, g, t, v, d, x) in F.items(): O[k] = dict(nom=nom, type=t, valeur=v, mesh=k, glb="plongee", desc=d, genre=g, **x)
R["soupe_algues"] = {"mat": {"algue": 3}, "niv": 4, "n": 1, "lieu": "cuisine"}
print(save_static(os.path.join(ROOT, "assets/models/plongee.glb"), {k: finish(f[0]()) for k, f in F.items()}))
json.dump(O, open(os.path.join(D, "objets.json"), "w"), ensure_ascii=False, indent=1); json.dump(R, open(os.path.join(D, "recettes.json"), "w"), ensure_ascii=False, indent=1)
