"""Bord du toit et porte de chaque batiment, lus dans son modele : c'est la que les fetes accrochent leurs guirlandes.
Ecrit data/avant_toits.json : { batiment : {"toit": [[x, y, z], ...] (tour complet), "porte": [x, y, z, nx, nz]} }.
Usage : python tools/art/avant_toits.py"""
import glob
import json
import os
import struct

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
N = 72


def meshes(path):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]
    out = {}
    kinds = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    size = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); t = np.dtype(kinds[a["componentType"]]); c = size[a["type"]]; st = v.get("byteStride", t.itemsize * c)
        if st == t.itemsize * c: return np.frombuffer(bin_, t, a["count"] * c, o).reshape(-1, c)
        return np.stack([np.frombuffer(bin_, t, c, o + k * st) for k in range(a["count"])])
    for m in j["meshes"]:
        V, F, base = [], [], 0
        for p in m["primitives"]:
            v = acc(p["attributes"]["POSITION"]).astype(float); f = acc(p["indices"]).reshape(-1, 3).astype(int); V.append(v); F.append(f + base); base += len(v)
        out[m["name"]] = (np.concatenate(V), np.concatenate(F))
    return out


def smooth(a, k):
    return np.array([np.median(np.take(a, range(i - k, i + k + 1), mode="wrap")) for i in range(len(a))])


def eave(V, F, tall):
    """Contour le plus large au-dessus des portes : dans chaque direction, le point du modele le plus eloigne du centre."""
    lo, hi = 1.75, min(max(2.6, tall * 0.62), 3.9)
    P = V[F].reshape(-1, 3, 3)                       # on seme des points sur les faces : un grand triangle n'a pas de sommet partout
    W = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1], [.5, .5, 0], [0, .5, .5], [.5, 0, .5], [1 / 3, 1 / 3, 1 / 3], [.75, .25, 0], [.25, .75, 0], [0, .75, .25], [0, .25, .75], [.75, 0, .25], [.25, 0, .75]])
    Q = np.einsum("wk,tkc->twc", W, P).reshape(-1, 3); Q = Q[(Q[:, 1] > lo) & (Q[:, 1] < hi)]
    if len(Q) < 60: return []
    a = np.arctan2(Q[:, 2], Q[:, 0]); r = np.hypot(Q[:, 0], Q[:, 2]); b = ((a + np.pi) / (2 * np.pi) * N).astype(int) % N
    R, Y = np.full(N, np.nan), np.full(N, np.nan)
    for k in range(N):
        s = b == k
        if s.any(): i = np.argmax(np.where(s, r, -1)); R[k], Y[k] = r[i], Q[i, 1]
    ok = ~np.isnan(R)
    if ok.sum() < N * 0.6: return []
    x = np.arange(N); R = np.interp(x, x[ok], R[ok], period=N); Y = np.interp(x, x[ok], Y[ok], period=N)
    # une enseigne ou un auvent depasse d'un seul cote : on garde la ligne du toit
    m = smooth(R, 5); R = np.clip(R, m * 0.94, m * 1.06); R = (np.roll(R, 1) + R * 2 + np.roll(R, -1)) / 4; y = smooth(Y, 6); Y = np.clip(Y, y - 0.12, y + 0.12); Y = (np.roll(Y, 1) + Y * 2 + np.roll(Y, -1)) / 4
    t = (x + 0.5) / N * 2 * np.pi - np.pi
    return [[round(float((R[k] + 0.05) * np.cos(t[k])), 3), round(float(Y[k] - 0.05), 3), round(float((R[k] + 0.05) * np.sin(t[k])), 3)] for k in range(N)]


def door(V, F, x, z, y=1.62):
    """Le mur devant lequel on se tient : un rayon part du seuil vers le batiment."""
    T = V[F]; best = None
    for dy in (0.0, -0.25, 0.2):
        o = np.array([x, y + dy, z + 0.6]); d = np.array([0, 0, -1.0]); e1, e2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; p = np.cross(d, e2); det = np.einsum("ij,ij->i", e1, p); ok = np.abs(det) > 1e-9; inv = np.where(ok, 1 / np.where(ok, det, 1), 0); s = o - T[:, 0]; u = np.einsum("ij,ij->i", s, p) * inv; q = np.cross(s, e1); v = (q @ d) * inv; t = np.einsum("ij,ij->i", e2, q) * inv; hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0) & (t < 3.0)
        if hit.any():
            k = np.argmin(np.where(hit, t, 9)); n = np.cross(e1[k], e2[k]); n /= np.linalg.norm(n); n = n if n[2] > 0 else -n; c = [x, y + dy, float(o[2] - t[k]), float(n[0]), float(n[2])]
            if best is None or c[2] < best[2] - 0.5: best = c
            break
    return [round(float(a), 3) for a in best] if best else []


def main():
    pts = json.load(open(os.path.join(ROOT, "data/batiments_points.json"))); out = {}
    for b in pts:
        if b in ("tente", "chantier", "grotte", "grande_roue", "fontaine_etoile", "scene"): continue
        path = os.path.join(ROOT, "assets/models/%s.glb" % ("maison" if b == "maison" else "bat_" + b))
        V, F = meshes(path)[b]; s = pts[b].get("seuil", [0.0, pts[b]["taille"][1] + 0.95]); r = {"toit": eave(V, F, pts[b]["haut"])}
        d = door(V, F, s[0], s[1]) if not pts[b].get("ouvert") else []
        if d: r["porte"] = d
        out[b] = r; R = [np.hypot(p[0], p[2]) for p in r["toit"]] or [0]; Y = [p[1] for p in r["toit"]] or [0]; print("%-16s toit %.2f a %.2f, hauteur %.2f a %.2f, porte %s" % (b, min(R), max(R), min(Y), max(Y), d))
    json.dump(out, open(os.path.join(ROOT, "data/avant_toits.json"), "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
