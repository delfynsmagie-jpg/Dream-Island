"""Les trois coupes du Concours des Iles : une vraie coupe, et une petite ile dedans, avec son palmier et sa maison.
python3 tools/art/expo_objets.py   -> assets/models/meubles_expo.glb, data/meubles.json"""
import json, math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nouveautes import *  # noqa: E402,F403
from nouveautes import H, B, Cy, Tu, Sp, T, Rx, Ry, Rz, S, finish, measure, semer, save_static, OUT  # noqa: E402

PI = math.pi


def coupe_ile(metal, fonce):
    m, d = H(metal), H(fonce)
    ms = [B(0.36, 0.10, 0.36, 0, 0, 0, 1, None, r=0.02, seg=2), B(0.28, 0.05, 0.28, 0, 0.10, 0, 0, d, r=0.012), B(0.17, 0.050, 0.012, 0, 0.022, 0.182, 0, m, r=0.003)]
    ms += [Cy(0.070, 0.045, 0.05, zone=0, c=m, seg=24, M=T(0, 0.15, 0)), Cy(0.024, 0.024, 0.10, zone=0, c=m, seg=16, M=T(0, 0.19, 0)), Sp(0.045, 0.030, 0.045, 0, 0.245, 0, 0, d, 18, 12), Cy(0.060, 0.030, 0.05, zone=0, c=m, seg=24, M=T(0, 0.27, 0))]
    # la vasque : trois anneaux qui s'ouvrent, et un bord bien rond
    for r0, r1, y, h in ((0.075, 0.165, 0.31, 0.06), (0.165, 0.210, 0.37, 0.07), (0.210, 0.222, 0.44, 0.05)):
        ms.append(Cy(r0, r1, h, zone=0, c=m, seg=36, M=T(0, y, 0)))
    ring = [(math.cos(a) * 0.222, 0.49, math.sin(a) * 0.222) for a in np.linspace(0, 2 * PI, 41)]
    ms.append(Tu(ring, 0.014, 0, d, 8, n=41))
    for s in (-1, 1):
        ms.append(Tu([(s * 0.205, 0.47, 0), (s * 0.315, 0.455, 0), (s * 0.325, 0.37, 0), (s * 0.235, 0.32, 0), (s * 0.150, 0.345, 0)], 0.014, 0, m, 9, n=22))
    # la mer, le sable, l'herbe
    ms += [Cy(0.208, 0.208, 0.012, zone=0, c=H("#5FC4DE"), seg=36, M=T(0, 0.482, 0)), Sp(0.158, 0.042, 0.140, 0, 0.482, 0, 0, H("#FFE3A6"), 26, 14), Sp(0.118, 0.052, 0.102, -0.006, 0.494, -0.004, 0, H("#8FD07A"), 24, 14)]
    # le palmier
    tr = [(0.045, 0.530, -0.012), (0.056, 0.585, -0.016), (0.050, 0.645, -0.012)]
    ms.append(Tu(tr, 0.0085, 0, H("#A9764C"), 9, n=10))
    for k in range(7):
        a = k * 2 * PI / 7 + 0.2; c, s = math.cos(a), math.sin(a)
        ms.append(Tu([(0.050, 0.648, -0.012), (0.050 + c * 0.040, 0.664, -0.012 + s * 0.040), (0.050 + c * 0.082, 0.632, -0.012 + s * 0.082)], 0.0085, 0, H("#4FA868" if k % 2 else "#62BE78"), 7, n=9))
    ms += [Sp(0.010, 0.010, 0.010, 0.050 + dx, 0.640, -0.012 + dz, 0, H("#8A5638"), 10, 7) for dx, dz in ((0.012, 0.008), (-0.010, 0.010))]
    # la petite maison
    P = T(-0.044, 0.528, 0.030) @ Ry(24)
    ms += [q.transform(P) for q in (B(0.066, 0.046, 0.054, 0, 0, 0, 0, H("#FFF6E4"), r=0.006), B(0.014, 0.028, 0.004, 0.012, 0, 0.028, 0, H("#7D5A44"), r=0.002), B(0.014, 0.013, 0.004, -0.014, 0.018, 0.028, 0, H("#8FD8F0"), r=0.002, glow=0.35))]
    for s in (-1, 1):
        ms.append(B(0.080, 0.010, 0.046, 0, 0, 0, 2, None, r=0.004).transform(P @ T(0, 0.054, s * 0.016) @ Rx(s * 38)))
    ms.append(Sp(0.0075, 0.0075, 0.0075, 0.012, 0.551, 0.078, 0, H("#F0705E"), 9, 6)); ms.append(Sp(0.0065, 0.0065, 0.0065, -0.006, 0.546, 0.084, 0, H("#FFFFFF"), 9, 6))
    return ms


V = [["#7A4E3A", "#F0705E", "#FFFFFF"], ["#4F6FB8", "#FFD166", "#FFFFFF"], ["#3F7F68", "#F0955A", "#FFFFFF"]]
MEUBLES = {
    "coupe_ile_or": (lambda: coupe_ile("#F6BE3A", "#D9952A"), "Coupe d'or des îles", V, "La plus belle île de la semaine. Il y en a une toute petite dedans, au cas où."),
    "coupe_ile_argent": (lambda: coupe_ile("#C9D2E0", "#93A0B8"), "Coupe d'argent des îles", V, "Deuxième du concours. L'île dedans a demandé un recomptage."),
    "coupe_ile_bronze": (lambda: coupe_ile("#D6935A", "#A9683A"), "Coupe de bronze des îles", V, "Troisième du concours, et première du troisième rang."),
}
if __name__ == "__main__":
    p = os.path.join(OUT, "..", "..", "data", "meubles.json"); base = json.load(open(p, encoding="utf-8")); F_, pose = base["objets"], {}
    for k, (fn, nom, var, desc) in MEUBLES.items():
        semer(k); m = finish(fn()); pose[k] = m; t, h = measure(m)
        F_[k] = dict(nom=nom, genre="f", cat="deco", lieu="partout", style="", glb="expo", taille=[max(0.12, x) for x in t], h=h, prix=0, niv=8, recette={}, desc=desc, var=var, exclu=True, petit=True)
    print(save_static(os.path.join(OUT, "meubles_expo.glb"), pose)); json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(F_), "meubles")
