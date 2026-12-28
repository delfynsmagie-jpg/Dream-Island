"""Volume de chaque batiment, tranche par tranche : le jeu sait ainsi s'il cache vraiment le personnage.
Ecrit data/volumes.json : { batiment : [[rayons], ...] } ; une tranche tous les 30 cm depuis le sol, 16 rayons en centimetres
(direction k : angle k / 16 de tour, x = cos, z = sin). Usage : python tools/art/volumes.py"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from avant_toits import ROOT, meshes

PAS, K = 0.30, 16


def slices(V, F):
    T = V[F]; a, b, c = T[:, 0], T[:, 1], T[:, 2]
    size = np.maximum(np.linalg.norm(b - a, axis=1), np.maximum(np.linalg.norm(c - a, axis=1), np.linalg.norm(c - b, axis=1)))
    pts = [V[np.unique(F)]]
    for n, (lo, hi) in {1: (0, 0.2), 4: (0.2, 0.6), 9: (0.6, 1.4), 22: (1.4, 99)}.items():      # grands triangles : assez de points pour ne pas laisser de trou
        t = (size > lo) & (size <= hi)
        for i in range(n + 1):
            for j in range(n + 1 - i):
                u, v = i / n, j / n
                pts.append(a[t] * (1 - u - v) + b[t] * u + c[t] * v)
    P = np.concatenate(pts); P = P[P[:, 1] > 0.02]
    top = int(np.ceil(P[:, 1].max() / PAS)); out = []
    ang = (np.arctan2(P[:, 2], P[:, 0]) / (2 * np.pi) * K + 0.5).astype(int) % K; r = np.hypot(P[:, 0], P[:, 2]); layer = np.minimum((P[:, 1] / PAS).astype(int), top - 1)
    for y in range(top):
        row = []
        for k in range(K):
            s = r[(layer == y) & (ang == k)]
            row.append(int(round(np.percentile(s, 97) * 100)) if len(s) > 2 else 0)
        # une tranche creuse dans une direction (mur lisse) : on prend ses voisines
        for k in range(K):
            if row[k] == 0: row[k] = min(row[k - 1], row[(k + 1) % K])
        out.append(row)
    return out


def main():
    pts = json.load(open(os.path.join(ROOT, "data/batiments_points.json"))); out = {}
    for b in pts:
        if b in ("tente", "chantier", "grotte", "grande_roue", "fontaine_etoile", "scene") or pts[b].get("ouvert"): continue
        path = os.path.join(ROOT, "assets/models/%s.glb" % ("maison" if b == "maison" else "bat_" + b))
        V, F = meshes(path)[b]; out[b] = slices(V, F)
        print("%-16s %2d tranches, rayon %.2f au sol, %.2f au plus large" % (b, len(out[b]), max(out[b][2]) / 100, max(map(max, out[b])) / 100))
    json.dump(out, open(os.path.join(ROOT, "data/volumes.json"), "w"), separators=(",", ":"))


if __name__ == "__main__": main()
