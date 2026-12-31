"""Volume de chaque batiment, tranche par tranche : la camera sait ainsi ou passer pour ne jamais se retrouver dedans.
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


def ensemble(*l):
    """Plusieurs modeles poses au meme endroit."""
    V, F, n = [], [], 0
    for v, f in l: V.append(v); F.append(f + n); n += len(v)
    return np.concatenate(V), np.concatenate(F)


def main():
    pts = json.load(open(os.path.join(ROOT, "data/batiments_points.json"))); out = {}; glb = lambda n: meshes(os.path.join(ROOT, "assets/models/%s.glb" % n))
    for b in pts:
        if b in ("tente", "chantier", "grande_roue", "fontaine_etoile") or "eau" in pts[b]: continue      # un quai est plat : rien a eviter
        m = glb("maison" if b == "maison" else "bat_" + b); out[b] = slices(*(ensemble(m["grotte"], m["grotte_roche"]) if b == "grotte" else m[b]))
        if pts[b].get("ouvert"): out[b] = [[0] * K if y * PAS < 2.1 else l for y, l in enumerate(out[b])]      # ouvert a tous les vents : seul son toit compte
    # l'aeroport est un grand quai plat : seuls son hall et sa tour montent, et ils sont a un bout (Batiments.HORS_MILIEU)
    V, F = glb("bat_aeroport")["aeroport"]; mid = V[F].mean(1); c = np.array([-4.9, 0.0, 0.85])
    out["aeroport"] = slices(V - c, F[(mid[:, 0] > -8.8) & (mid[:, 0] < -0.7) & (mid[:, 2] > -1.2) & (mid[:, 2] < 3.0) & (mid[:, 1] > 0.3)])
    # la maison du joueur, a chaque agrandissement ; et le paquebot a quai
    m, plus = glb("maison")["maison"], glb("maison_plus")
    for n in range(2, 20):
        if "plus%d" % n not in plus: break
        m = ensemble(m, plus["plus%d" % n]); out["maison_%d" % n] = slices(*m)
    out["paquebot"] = slices(*glb("ville_decor")["paquebot"]); out["cargo"] = slices(*glb("ouvrages")["cargo"])
    for k in ("volcan", "froid"): out["cime_" + k] = slices(*glb(k)["cime"])      # les deux montagnes du bout du monde
    for b, l in out.items(): print("%-16s %2d tranches, rayon %.2f au sol, %.2f au plus large" % (b, len(l), max(l[2]) / 100, max(map(max, l)) / 100))
    json.dump(out, open(os.path.join(ROOT, "data/volumes.json"), "w"), separators=(",", ":"))


if __name__ == "__main__": main()
