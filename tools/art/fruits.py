"""Ou accrocher ce que porte un arbre pour qu'on le voie en jouant ? On rejoue la camera du jeu (memes angles, memes distances,
memes bords d'ecran), le joueur a cote de l'arbre ou de passage, sur l'arbre de pres ET sur sa version lointaine ; on garde les
places qui se completent le mieux. Resultat : data/arbres_points.json.

« fruits » : trois places (deux pour certains) ; « branche » : pied et direction d'une branche morte qui depasse, du cote
ou le premier fruit ne se voit pas ;
« ronde » : rayon et hauteur du petit tour que fait une poussiere d'etoile, la nuit.
"""
import itertools
import json
import os

import numpy as np
import bpy  # noqa: F401
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
GLB = os.path.join(HERE, "..", "..", "assets", "models", "arbres.glb")
OUT = os.path.join(HERE, "..", "..", "data", "arbres_points.json")
CENTRE = {"pommier": 2.35, "cerisier": 2.45, "sapin": 2.0, "palmier": 2.75}
RAYON = {"pommier": 0.17, "cerisier": 0.17, "sapin": 0.17, "palmier": 0.19}
COMBIEN = {"pommier": 3, "cerisier": 2, "sapin": 2, "palmier": 2}
PENTES = {"pommier": (-0.40, -0.28, -0.16, -0.04, 0.08, 0.2), "cerisier": (-0.30, -0.2, -0.1, 0.0, 0.1, 0.2), "sapin": (-0.55, -0.35, -0.15, 0.05, 0.25)}
FOV = np.radians(42.0)


def views():
    """Oeil et axe du regard : zoom habituel surtout, joueur au pied de l'arbre ou a trois metres."""
    out = []
    for (dist, pitch, w) in ((7.6, 0.42, 3), (5.4, 0.34, 1), (10.5, 0.52, 1)):
        for yaw in np.arange(12) * np.pi / 6:
            back = np.array([np.sin(yaw) * np.cos(pitch), np.sin(pitch), np.cos(yaw) * np.cos(pitch)])
            for r, n in ((1.2, 4), (3.2, 6)):
                for k in range(n):
                    a = yaw + (k + 0.5) * 2 * np.pi / n; who = np.array([np.sin(a) * r, 0.78, np.cos(a) * r]); eye = who + back * dist
                    # arbre entre la camera et le joueur, ou colle a la camera : le jeu l'efface
                    c = np.array([0, 2.45, 0.0]); to = who - eye; t = np.clip((c - eye) @ to / (to @ to), 0, 1); d = np.linalg.norm(c - (eye + to * t))
                    if r > 2.8 and (d < 2.3 or np.linalg.norm(c - eye) < 4.95): continue
                    out.append((eye, -back, yaw, w))
    return out


VUES = views(); POIDS = np.array([v[3] for v in VUES], float); POIDS /= POIDS.sum()


def in_frame(eye, axis, p):
    w = p - eye; w = w / np.linalg.norm(w); up = np.array([0, 1, 0.0]) - axis * axis[1]; up /= np.linalg.norm(up)
    return -FOV / 2 < np.arctan2(w @ up, w @ axis) < FOV / 2 * 0.80          # le haut de l'ecran porte les boutons


def seen(bvh, pts, r):
    """Part visible (0 a 1) d'une boule ou d'une suite de points, pour chaque vue."""
    out = np.zeros(len(VUES))
    for i, (eye, axis, _y, _w) in enumerate(VUES):
        n = 0; T_ = pts
        if r > 0:
            c = pts[0]; d = c - eye; d /= np.linalg.norm(d); s = np.cross(d, [0, 1, 0]); s /= np.linalg.norm(s); u = np.cross(s, d)
            T_ = [c - d * r * 0.6] + [c + (s * np.cos(t) + u * np.sin(t)) * r * 0.72 - d * r * 0.6 for t in np.arange(5) * 2 * np.pi / 5]
        for t in T_:
            w = t - eye; l = np.linalg.norm(w); n += in_frame(eye, axis, t) and bvh.ray_cast(Vector(eye), Vector(w / l), l - 0.02)[0] is None
        out[i] = n / len(T_)
    return out


def trees():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=GLB); out = {}
    for o in bpy.data.objects:
        if o.type == "MESH":
            v = [tuple(o.matrix_world @ w.co) for w in o.data.vertices]; out[o.name] = BVHTree.FromPolygons([(x, z, -y) for x, y, z in v], [tuple(p.vertices) for p in o.data.polygons])
    return out


def rounded(v):
    return [round(float(x), 3) for x in v]


def main():
    T = trees(); res = {}; print(len(VUES), "vues")
    for kind, y in CENTRE.items():
        near, far = T[kind], T[kind + "_loin"]; C = np.array([0, y, 0.0]); r = RAYON[kind]; cand = []
        for a in np.arange(24) * 2 * np.pi / 24:
            if kind == "palmier":      # sous les palmes, contre le tronc (son axe : voir nature.py, tree_palm)
                for h in (2.30, 2.42, 2.54): cand.append((a, np.array([0.42 + (h - 1.9) / 1.05 * 0.5 + np.sin(a) * 0.30, h, 0.03 + np.cos(a) * 0.30])))
                continue
            for e in PENTES[kind]:
                d = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)]); hits = []
                for b in (near, far): h = b.ray_cast(Vector(C + d * 4), Vector(-d), 4); hits.append(4 - h[3] if h[0] is not None else 0.0)
                # tenu par le feuillage de pres, encore visible sur le modele de loin
                if min(hits) > 0.3 and hits[1] - hits[0] < r * 1.8: cand.append((a, C + d * (max(hits[0], hits[1] - r * 0.9) + r * 0.30)))
        S = [(a, c, seen(near, [c], r), seen(far, [c], r)) for a, c in cand]; keep = sorted(S, key=lambda s: -((s[2] + s[3]) @ POIDS))[:80]; best = (-1, None)
        for combo in itertools.combinations(keep, COMBIEN[kind]):
            if any(abs((x[0] - z[0] + np.pi) % (2 * np.pi) - np.pi) < (1.5 if len(combo) == 3 else 2.2) for x, z in itertools.combinations(combo, 2)): continue
            n = sum(x[2] for x in combo); f = sum(x[3] for x in combo); s = np.minimum(n, 1) @ POIDS + np.minimum(f, 1) @ POIDS + 0.2 * ((n + f) @ POIDS)
            if s > best[0]: best = (s, combo, n, f)
        s, combo, n, f = best; up = []
        for a in np.arange(24) * 2 * np.pi / 24:
            for h in (-0.25, 0.0, 0.25, 0.5, 0.75):
                C2 = C + [0, h, 0]; d = np.array([np.sin(a), 0.0, np.cos(a)]); hit = near.ray_cast(Vector(C2 + d * 4), Vector(-d), 4)
                if hit[0] is None: continue
                for lift in (0.25, 0.8):
                    g = np.array(hit[0]) - d * 0.12; dd = d + [0, lift, 0]; dd /= np.linalg.norm(dd); pts = [g + dd * t for t in np.linspace(0.22, 0.66, 5)]; q1 = seen(near, pts, 0); q2 = seen(far, pts, 0); up.append(((np.minimum(q1 + combo[0][2], 1) + np.minimum(q2 + combo[0][3], 1)) @ POIDS / 2 + 0.3 * (q1 + q2) @ POIDS, g, dd, (q1 + q2) @ POIDS / 2))
        b = max(up, key=lambda x: x[0]) if up else (0, C, np.array([1, 0, 0.0]), 0)
        res[kind] = {"fruits": [rounded(c[1]) for c in combo], "branche": [rounded(b[1]), rounded(b[2])], "ronde": {"cerisier": [2.05, 2.05], "sapin": [1.30, 1.75]}.get(kind, [1.8, 2.0])}
        print("%s : au moins un fruit bien visible dans %.0f %% des vues (de loin %.0f %%), %.2f fruits a la fois ; branche %.0f %%" % (kind, 100 * (n >= 0.5) @ POIDS, 100 * (f >= 0.5) @ POIDS, n @ POIDS, 100 * b[3]), json.dumps(res[kind]))
    json.dump(res, open(OUT, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
