"""La vraie forme de ce qui est pose au fond de la mer, colonne par colonne : le plongeur passe par-dessus, par-dessous et tout autour, et
n'est arrete que par ce qu'il touche. Ecrit data/abysses_solides.json : { modele : {x0, z0, n, m, c : [[bas, haut, bas, haut...], ...]} },
une colonne tous les 25 cm, hauteurs en centimetres depuis l'origine du modele. Usage : python tools/art/abysses_solides.py"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from avant_toits import ROOT, meshes

PAS = 0.25
MODELES = {"abysses": ["rocher_1", "rocher_2", "rocher_3", "rocher_noir", "arche_roche", "cheminee", "cotes", "temple_facade", "porte_ronde", "hippocampe", "colonne", "colonne_cassee", "huitre", "corail_cerveau"], "mer": ["epave"], "temple": ["coffre"]}


def rayons(V, F, X, Z):
    """Pour chaque point (x, z), les surfaces traversees par la verticale : [(hauteur, entre ou sort), ...]."""
    T = V[F]; out = [[] for _ in X]
    a, b, c = T[:, 0], T[:, 1], T[:, 2]; n = np.cross(b - a, c - a); aire = n[:, 1]
    for t in np.nonzero(np.abs(aire) > 1e-9)[0]:
        P = T[t]; ok = np.nonzero((X >= P[:, 0].min()) & (X <= P[:, 0].max()) & (Z >= P[:, 2].min()) & (Z <= P[:, 2].max()))[0]
        if not len(ok): continue
        x, z = X[ok], Z[ok]; d = (P[1, 2] - P[2, 2]) * (P[0, 0] - P[2, 0]) + (P[2, 0] - P[1, 0]) * (P[0, 2] - P[2, 2])
        u = ((P[1, 2] - P[2, 2]) * (x - P[2, 0]) + (P[2, 0] - P[1, 0]) * (z - P[2, 2])) / d; v = ((P[2, 2] - P[0, 2]) * (x - P[2, 0]) + (P[0, 0] - P[2, 0]) * (z - P[2, 2])) / d; w = 1 - u - v
        for k, y in zip(ok[(u >= 0) & (v >= 0) & (w >= 0)], (u * P[0, 1] + v * P[1, 1] + w * P[2, 1])[(u >= 0) & (v >= 0) & (w >= 0)]): out[k].append((float(y), 1 if aire[t] < 0 else -1))
    return out


def pleins(h):
    """Les intervalles de matiere le long d'une verticale. Une surface tournee vers le bas : on entre ; vers le haut : on sort."""
    if not h: return []
    h = sorted(h); dedans = 0; debut = None; l = []
    if h[0][1] < 0: dedans = 1; debut = h[0][0] - 0.30                       # pose au sol, sans dessous : plein jusqu'en bas
    for y, s in h:
        if s > 0:
            if dedans <= 0: debut = y
            dedans = max(dedans, 0) + 1
        else:
            dedans -= 1
            if dedans <= 0 and debut is not None: l.append([debut, y]); debut = None; dedans = 0
    return l


def colonnes(V, F):
    lo, hi = V.min(0), V.max(0); x0, z0 = np.floor(lo[0] / PAS), np.floor(lo[2] / PAS); n, m = int(np.ceil(hi[0] / PAS) - x0), int(np.ceil(hi[2] / PAS) - z0)
    I, J = np.meshgrid(np.arange(n), np.arange(m), indexing="ij"); l = [[] for _ in range(n * m)]
    for dx, dz in ((0, 0), (-0.3, -0.3), (0.3, -0.3), (-0.3, 0.3), (0.3, 0.3)):
        X, Z = (x0 + I.ravel() + 0.5 + dx) * PAS + 1.7e-4, (z0 + J.ravel() + 0.5 + dz) * PAS + 2.3e-4
        for k, h in enumerate(rayons(V, F, X, Z)): l[k] += pleins(h)
    out = []
    for q in l:
        q.sort(); f = []
        for a, b in q:
            if b - a < 0.015: continue
            if f and a <= f[-1][1] + 0.30: f[-1][1] = max(f[-1][1], b)        # un trou ou l'on ne passerait pas n'en est pas un
            else: f.append([a, b])
        out.append([int(round(v * 100)) for p in f for v in p])
    return dict(x0=float(x0), z0=float(z0), n=n, m=m, c=out)


def main():
    out = {}
    for f, noms in MODELES.items():
        g = meshes(os.path.join(ROOT, "assets/models/%s.glb" % f))
        for n in noms:
            out[n] = colonnes(*g[n]); d = out[n]; p = [c for c in d["c"] if c]; print("%-16s %3d x %3d colonnes, %4d pleines, de %.2f a %.2f m, au plus %d etages" % (n, d["n"], d["m"], len(p), min(c[0] for c in p) / 100, max(c[-1] for c in p) / 100, max(len(c) // 2 for c in p)))
    json.dump(out, open(os.path.join(ROOT, "data/abysses_solides.json"), "w"), separators=(",", ":"))


if __name__ == "__main__": main()
