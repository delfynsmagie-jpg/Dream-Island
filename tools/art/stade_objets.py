"""Les prix du Stade, a echanger contre des points : le ballon geant, l'echarpe tendue, le banc de touche, le tableau des scores, la coupe, et le Colosse.
python3 tools/art/stade_objets.py   -> assets/models/meubles_stade.glb, data/meubles.json"""
import json, math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stade as sd  # noqa: E402
from nouveautes import *  # noqa: E402,F403
from nouveautes import H, B, Cy, Tu, St, Sp, Ex, T, Rx, Ry, Rz, S, finish, measure, semer, save_static, INK, METAL, GOLD, WHITE, OUT  # noqa: E402

V = [["#F0705E", "#4F8FE0", "#FFD166"], ["#4F8FE0", "#FFD166", "#F0705E"], ["#63B98D", "#FFF1D6", "#8F7EE6"], ["#8F7EE6", "#FFD166", "#63B98D"]]
PI = math.pi


def petit(ms, k, dy=0.0): return [m.transform(T(0, dy, 0) @ S(k, k, k)) for m in ms]


def ballon_geant(): return petit(sd.sphere_foot(0.62), 0.72, 0.446) + [Cy(0.20, 0.24, 0.05, zone=2, seg=26)]


def echarpe_stade():
    ms = [Cy(0.030, 0.036, 1.25, zone=0, c=H("#A87B55"), seg=12, M=T(x, 0, 0)) for x in (-0.60, 0.60)] + [Cy(0.13, 0.15, 0.045, zone=0, c=H("#8A5E3E"), seg=18, M=T(x, 0, 0)) for x in (-0.60, 0.60)] + [Sp(0.048, 0.048, 0.048, x, 1.28, 0, 3, None, 12, 9) for x in (-0.60, 0.60)]
    for k in range(9):
        x = -0.52 + k * 0.13; dy = -0.10 * (1 - (x / 0.55) ** 2); ms.append(B(0.131, 0.26, 0.030, x, 0.90 + dy, 0, 1 if k % 2 == 0 else 2, None, r=0.004))
    ms += [St(0.075, 0, 0.93, 0.022, 3, None, 0.012, glow=0.3)] + [B(0.020, 0.11, 0.020, s * (0.585 + 0.0), 0.78 + 0.035 * j, 0.02 * (j % 2), 1 + j % 2, None, r=0.004) for s in (-1, 1) for j in range(3)]; return ms


def banc_touche():
    ms = [B(1.60, 0.07, 0.42, 0, 0.36, 0.06, 1, None, r=0.03, seg=2), B(1.60, 0.36, 0.06, 0, 0.50, -0.17, 1, None, r=0.03, seg=2)] + [B(0.07, 0.36, 0.38, x, 0, 0.05, 0, METAL, r=0.015) for x in (-0.66, 0.66)]
    P = [(-0.34, 0.02), (-0.36, 0.90), (-0.28, 1.28), (0.02, 1.48), (0.36, 1.46)]; ms += [Tu([(s * 0.86, y, z) for z, y in P], 0.030, 0, WHITE, 9, n=22) for s in (-1, 1)]
    for a, b in zip(P[1:], P[2:]): z0, y0 = a; z1, y1 = b; L = math.hypot(z1 - z0, y1 - y0); ms.append(B(1.70, 0.018, L + 0.02, 0, 0, 0, 2, None, r=0.004, M=T(0, (y0 + y1) / 2, (z0 + z1) / 2) @ Rx(-math.degrees(math.atan2(y1 - y0, z1 - z0)))))
    return ms + [B(1.70, 0.80, 0.018, 0, 0.08, -0.36, 2, None, r=0.004)] + [Sp(0.085, 0.085, 0.085, 0.60, 0.515, 0.10, 0, WHITE, 16, 11), Cy(0.045, 0.045, 0.16, zone=3, seg=12, M=T(-0.60, 0.43, 0.08)), Cy(0.022, 0.030, 0.045, zone=0, c=WHITE, seg=10, M=T(-0.60, 0.59, 0.08))]


def tableau_score():
    E = lambda x, y, w, h, c: B(w, h, 0.008, x, y, 0.062, 0, H(c), r=0.002, glow=0.9); ms = [B(1.20, 0.62, 0.10, 0, 0.72, 0, 1, None, r=0.03, seg=2), B(1.08, 0.50, 0.02, 0, 0.78, 0.05, 0, H("#241F4A"), r=0.01)] + [Cy(0.035, 0.040, 0.74, zone=0, c=METAL, seg=12, M=T(x, 0, 0)) for x in (-0.42, 0.42)] + [B(0.36, 0.045, 0.34, x, 0, 0, 0, METAL, r=0.015) for x in (-0.42, 0.42)]
    for x, d in ((-0.32, "3"), (0.32, "2")):
        seg = dict(a=(0, 0.17, 0.13, 0.028), b=(0.065, 0.095, 0.028, 0.13), c=(0.065, -0.055, 0.028, 0.13), d=(0, -0.13, 0.13, 0.028), e=(-0.065, -0.055, 0.028, 0.13), g=(0, 0.02, 0.13, 0.028)); on = "abcdg" if d == "3" else "abged"
        ms += [E(x + seg[s][0], 1.02 + seg[s][1] - 0.02, seg[s][2], seg[s][3], "#FFD84A") for s in on]
    return ms + [E(0, 1.06, 0.035, 0.035, "#FFFFFF"), E(0, 0.93, 0.035, 0.035, "#FFFFFF")] + [Sp(0.05, 0.05, 0.05, x, 1.38, 0, 3, None, 12, 8, glow=0.6) for x in (-0.45, -0.15, 0.15, 0.45)]


def coupe_stade():
    ms = [B(0.42, 0.12, 0.42, 0, 0, 0, 1, None, r=0.02, seg=2), B(0.32, 0.10, 0.32, 0, 0.12, 0, 0, H("#5A4038"), r=0.015), B(0.18, 0.055, 0.012, 0, 0.142, 0.158, 0, GOLD, r=0.003), Cy(0.055, 0.105, 0.12, zone=0, c=GOLD, seg=20, M=T(0, 0.22, 0)), Cy(0.040, 0.040, 0.12, zone=0, c=GOLD, seg=16, M=T(0, 0.33, 0)), Sp(0.060, 0.040, 0.060, 0, 0.42, 0, 0, GOLD, 16, 9)]
    ms += [Cy(0.215, 0.075, 0.26, zone=0, c=GOLD, seg=28, M=T(0, 0.44, 0)), Tu([(math.cos(a) * 0.215, 0.70, math.sin(a) * 0.215) for a in np.linspace(0, 2 * PI, 33)], 0.018, 0, GOLD, 8, n=33)] + [Tu([(s * 0.18, 0.66, 0), (s * 0.32, 0.67, 0), (s * 0.31, 0.53, 0), (s * 0.13, 0.49, 0)], 0.020, 0, GOLD, 8, n=16) for s in (-1, 1)] + [St(0.070, 0, 0.575, 0.165, 3, None, 0.02, glow=0.5)]
    return ms + petit(sd.sphere_foot(0.62), 0.26, 0.80)


def statue_colosse():
    c = petit(sd.colosse_corps(), 0.30, 0.16) + [m.transform(T(0, 0.16 + 3.02 * 0.30, 0.03) @ S(0.30, 0.30, 0.30)) for m in sd.colosse_tete()] + [m.transform(T(s * 1.10 * 0.30, 0.16 + 2.62 * 0.30, 0.015) @ Rz(s * 10) @ S(0.30, 0.30, 0.30) @ (Ry(0) if s > 0 else S(-1, 1, 1))) for s in (1, -1) for m in sd.colosse_bras()]
    for m in c[-len(sd.colosse_bras()):]: m.f = m.f[:, ::-1]                 # le bras en miroir : ses faces changent de sens
    return c + [Cy(0.46, 0.50, 0.15, zone=0, c=H("#C9C2D6"), seg=30), B(0.34, 0.07, 0.02, 0, 0.045, 0.475, 0, GOLD, r=0.004)]


def but_ile(k=0.74):
    """Un vrai but, a la taille d'un jardin : l'ouverture devant, le filet derriere."""
    return [m.transform(T(0, 0, 0.525 * k) @ Ry(90) @ S(k, k, k)) for m in sd.but()] + [B(0.20, 0.05, 0.20, s * sd.BUT * k, 0, 0.525 * k, 1, None, r=0.015) for s in (-1, 1)] + [Sp(0.060, 0.060, 0.060, s * sd.BUT * k, 1.95 * k + 0.05, 0.525 * k, 3, None, 12, 9) for s in (-1, 1)]


def ballon_or(r=0.27):
    """Le ballon des cinquante victoires : tout en or, avec une etoile sur chaque pastille."""
    ms = sd.sphere_foot(r)
    for m in ms:
        z = m.uv2[:, 0].copy(); m.uv2[:, 0] = 0; c = np.asarray(m.c)
        for k, t in ((0, "#FFC93C"), (1, "#F2A51E"), (2, "#FFE9A6"), (3, "#F2A51E")): c[z == k, :3] = np.clip(H(t)[:3] * (1.0 if k else c[z == k, :3] / max(1e-6, float(c[z == k, :3].max())) if (z == k).any() else 1.0), 0, 1)
        m.c = c
    return ms


def cocarde(metal):
    """Une cocarde plissee, avec sa patte au milieu et ses deux rubans, sur un petit chevalet."""
    P = T(0, 0.30, 0.02) @ Rx(-12); ms = []
    for k in range(20):
        a = k * 18; ms.append(B(0.050, 0.075, 0.020, 0, 0.098, 0.004 * (k % 2), 1 if k % 2 == 0 else 2, None, r=0.004).transform(P @ Rz(a)))
    for k in range(16):
        a = (k + 0.5) * 22.5; ms.append(B(0.040, 0.045, 0.018, 0, 0.072, 0.016, 2 if k % 2 == 0 else 1, None, r=0.004).transform(P @ Rz(a)))
    ms += [Cy(0.082, 0.078, 0.030, zone=0, c=H(metal), seg=28).transform(P @ T(0, 0, 0.012) @ Rx(90)), Cy(0.066, 0.064, 0.010, zone=0, c=H("#FFF6E0"), seg=24).transform(P @ T(0, 0, 0.040) @ Rx(90))]
    ms += [Sp(0.024, 0.019, 0.008, 0, -0.012, 0.050, 0, H(metal), 14, 9).transform(P)] + [Sp(0.0095, 0.012, 0.007, x, y, 0.050, 0, H(metal), 10, 7).transform(P) for x, y in ((-0.030, 0.012), (-0.011, 0.028), (0.011, 0.028), (0.030, 0.012))]
    for s_ in (-1, 1):
        ms += [B(0.052, 0.17, 0.010, 0, -0.17, -0.006, 1, None, r=0.003).transform(P @ T(s_ * 0.030, -0.03, 0) @ Rz(s_ * 14)), B(0.018, 0.165, 0.004, 0, -0.168, 0.001, 2, None, r=0.001).transform(P @ T(s_ * 0.030, -0.03, 0) @ Rz(s_ * 14))]
    wood = H("#A87B55")
    return ms + [B(0.24, 0.022, 0.15, 0, 0, 0, 0, wood, r=0.008), Tu([(-0.085, 0.02, 0.05), (0, 0.42, -0.055)], 0.008, 0, wood, 8, n=6), Tu([(0.085, 0.02, 0.05), (0, 0.42, -0.055)], 0.008, 0, wood, 8, n=6), Tu([(0, 0.02, -0.065), (0, 0.42, -0.055)], 0.008, 0, wood, 8, n=6), B(0.20, 0.018, 0.022, 0, 0.055, 0.048, 0, wood, r=0.005)]


MEUBLES = {
    "cocarde_or": (lambda: cocarde("#F2B630"), "Cocarde d'or", "f", "deco", "partout", [["#4F8FE0", "#FFF1D6", "#FFD166"], ["#D9453F", "#FFF1D6", "#FFD166"], ["#63B98D", "#FFF1D6", "#FFD166"], ["#8F7EE6", "#FFF1D6", "#FFD166"]], "Premier prix du concours. Ton compagnon passe devant très lentement, exprès.", dict(petit=True)),
    "cocarde_argent": (lambda: cocarde("#B9C3D3"), "Cocarde d'argent", "f", "deco", "partout", [["#D9453F", "#FFF1D6", "#B9C3D3"], ["#4F8FE0", "#FFF1D6", "#B9C3D3"], ["#63B98D", "#FFF1D6", "#B9C3D3"], ["#8F7EE6", "#FFF1D6", "#B9C3D3"]], "Deuxième prix du concours. Le jury a longtemps hésité, puis il a pris un goûter.", dict(petit=True)),
    "cocarde_bronze": (lambda: cocarde("#CF8A50"), "Cocarde de bronze", "f", "deco", "partout", [["#63B98D", "#FFF1D6", "#CF8A50"], ["#4F8FE0", "#FFF1D6", "#CF8A50"], ["#D9453F", "#FFF1D6", "#CF8A50"], ["#8F7EE6", "#FFF1D6", "#CF8A50"]], "Troisième prix du concours. La plus jolie des trois, selon celui qui la porte.", dict(petit=True)),
    "echarpe_stade": (echarpe_stade, "Écharpe de supporter", "f", "deco", "partout", V, "À tendre très haut les soirs de match. Et les autres soirs aussi.", dict()),
    "ballon_geant": (ballon_geant, "Ballon géant", "m", "jeux", "partout", V, "Il ne passe pas la porte. On l'a gonflé dedans.", dict(rond=True, rayon=0.42)),
    "banc_touche": (banc_touche, "Banc de touche", "m", "mobilier", "dehors", V, "La meilleure place pour donner des conseils que personne n'a demandés.", dict(assise=[[-0.36, 0.08, 0, 0.18], [0.30, 0.08, 0, 0.18]])),
    "tableau_score": (tableau_score, "Tableau des scores", "m", "deco", "partout", V, "Trois à deux. Il est coincé, mais c'était un beau match.", dict(lum=[0, 1.0, 0.2, 0.8, 3.2, "#ffd84a"])),
    "but_ile": (but_ile, "But de foot", "m", "jeux", "dehors", V, "Il attend un ballon. N'importe lequel, mais il a une préférence pour l'or.", dict(piliers=[[x * 1.406, 0.39] for x in (-1, 1)] + [[x * 1.406, 0.0] for x in (-1, 1)] + [[round(-1.406 + 0.2812 * i, 3), -0.37] for i in range(11)])),
    "coupe_stade": (coupe_stade, "Coupe du Stade", "f", "deco", "partout", V, "Elle contient deux litres de limonade. C'est écrit dessous.", dict(petit=True)),
    "statue_colosse": (statue_colosse, "Petit Colosse", "m", "deco", "partout", [["#7A66C2", "#FFB35C", "#FFD84A"], ["#D9453F", "#FFF1D6", "#FFD166"], ["#4F8FE0", "#FFD166", "#F0705E"]], "Pour ceux qui l'ont fait tomber. Celui-ci ne tape pas du poing.", dict(rond=True, rayon=0.46)),
}
if __name__ == "__main__":
    p = os.path.join(OUT, "..", "..", "data", "meubles.json"); base = json.load(open(p, encoding="utf-8")); F_, pose = base["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        semer(k); m = finish(fn()); pose[k] = m; t, h = measure(m); d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="stade", taille=[max(0.12, x) for x in t], h=h, prix=0, niv=15, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F_[k] = d
    print(save_static(os.path.join(OUT, "ballon_or.glb"), {"ballon_or": finish(ballon_or())}))
    print(save_static(os.path.join(OUT, "meubles_stade.glb"), pose)); json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(F_), "meubles")
