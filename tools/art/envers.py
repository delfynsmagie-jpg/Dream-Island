#!/usr/bin/env python3
"""Ferme les modèles que l'on voyait à travers, de dos : chaque surface visible par l'envers reçoit une seconde face, de la même couleur.

Une surface n'a qu'une face : de dos, elle ne se dessine pas. tools/dev/envers.gd + envers.py trouvent ces modèles ; celui-ci les corrige, dans
le fichier .glb, sans toucher au reste. À relancer après avoir refait un modèle de la liste (data/envers.json).

python3 tools/art/envers.py                 corrige les modèles de la liste
python3 tools/art/envers.py fichier/modele  corrige ceux-là, et les ajoute à la liste"""
import json, os, struct, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LISTE = os.path.join(ROOT, "tools/art/envers.json")
T = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
VUES = [(a, e) for e in (8, 38) for a in range(0, 360, 30)] + [(30, 68), (120, 68), (210, 68), (300, 68)]
PX = 190


def ouvrir(p):
    b = open(p, "rb").read(); assert b[:4] == b"glTF"; n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n]); o = 20 + n
    return j, bytearray(b[o + 8:o + 8 + struct.unpack("<I", b[o:o + 4])[0]])


def lire(j, d, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = T[a["componentType"]]; n = N[a["type"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0); pas = v.get("byteStride", 0); nat = np.dtype(t).itemsize * n
    if pas and pas != nat:
        r = np.stack([np.frombuffer(d, t, n, o + k * pas) for k in range(a["count"])])
    else:
        r = np.frombuffer(d, t, a["count"] * n, o).reshape(-1, n)
    return r.copy()


def ecrire(p, j, blocs):
    """blocs : accessor -> tableau. Tout est rangé bout à bout."""
    d = bytearray(); vues = []; cibles = {}
    for m in j["meshes"]:
        for q in m["primitives"]:
            cibles[q["indices"]] = 34963
            for a in q["attributes"].values(): cibles[a] = 34962
    for i, a in enumerate(j["accessors"]):
        x = blocs[i]
        while len(d) % 4: d.append(0)
        v = {"buffer": 0, "byteOffset": len(d), "byteLength": x.nbytes}
        if i in cibles: v["target"] = cibles[i]
        if i in cibles and cibles[i] == 34962 and x.itemsize * x.shape[1] % 4: raise SystemExit("attribut non aligné")
        vues.append(v); d += x.tobytes(); a["bufferView"] = i; a["byteOffset"] = 0; a["count"] = len(x)
        if "min" in a: a["min"] = [float(f) for f in x.min(0)]; a["max"] = [float(f) for f in x.max(0)]
    while len(d) % 4: d.append(0)
    j["bufferViews"] = vues; j["buffers"] = [{"byteLength": len(d)}]
    s = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode(); s += b" " * (-len(s) % 4)
    open(p, "wb").write(b"glTF" + struct.pack("<II", 2, 12 + 8 + len(s) + 8 + len(d)) + struct.pack("<I", len(s)) + b"JSON" + s + struct.pack("<I", len(d)) + b"BIN\0" + bytes(d))


def vus_de_dos(P, F):
    """Nombre de points où chaque triangle se voit par l'envers, tous angles confondus."""
    c = (P.min(0) + P.max(0)) / 2; r = np.linalg.norm(P.max(0) - P.min(0)) / 2 or 1e-6; Q = (P - c) / r * (PX / 2 - 2); n = np.zeros(len(F), np.int64)
    for a, e in VUES:
        a, e = np.radians(-a), np.radians(e); Y = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); X = np.array([[1, 0, 0], [0, np.cos(e), -np.sin(e)], [0, np.sin(e), np.cos(e)]])
        S = Q @ (X @ Y).T; A, B, C = S[F[:, 0]], S[F[:, 1]], S[F[:, 2]]
        aire = (B[:, 0] - A[:, 0]) * (C[:, 1] - A[:, 1]) - (B[:, 1] - A[:, 1]) * (C[:, 0] - A[:, 0])      # > 0 : on le voit de face
        Z = np.full((PX, PX), -1e9); I = np.full((PX, PX), -1, np.int64)
        for k in np.nonzero(np.abs(aire) > 1e-3)[0]:
            p, q, s = A[k], B[k], C[k]; x0, x1 = max(-PX // 2, int(np.floor(min(p[0], q[0], s[0])))), min(PX // 2 - 1, int(np.ceil(max(p[0], q[0], s[0])))); y0, y1 = max(-PX // 2, int(np.floor(min(p[1], q[1], s[1])))), min(PX // 2 - 1, int(np.ceil(max(p[1], q[1], s[1]))))
            if x1 < x0 or y1 < y0: continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            u = ((q[0] - gx) * (s[1] - gy) - (q[1] - gy) * (s[0] - gx)) / aire[k]; v = ((s[0] - gx) * (p[1] - gy) - (s[1] - gy) * (p[0] - gx)) / aire[k]; w = 1 - u - v
            ok = (u >= 0) & (v >= 0) & (w >= 0)
            if not ok.any(): continue
            z = u * p[2] + v * q[2] + w * s[2] - (0.0 if aire[k] > 0 else 0.35)      # dos à dos, l'endroit gagne
            zone = (slice(y0 + PX // 2, y1 + 1 + PX // 2), slice(x0 + PX // 2, x1 + 1 + PX // 2)); m = ok & (z > Z[zone])
            Z[zone] = np.where(m, z, Z[zone]); I[zone] = np.where(m, k, I[zone])
        vu = I[I >= 0]; vu = vu[aire[vu] < 0]; np.add.at(n, vu, 1)
    return n


def morceaux(F, n):
    """Étiquette de chaque triangle : ceux qui se tiennent par un sommet font un même morceau lisse."""
    par = np.arange(n)
    def racine(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for a, b, c in F:
        ra = racine(a); par[racine(b)] = ra; par[racine(c)] = ra
    return np.array([racine(t[0]) for t in F])


def fermer(fichier, modeles, dit=True):
    p = os.path.join(ROOT, "assets/models", fichier + ".glb"); j, d = ouvrir(p); blocs = [lire(j, d, i) for i in range(len(j["accessors"]))]; change = False
    for m in j["meshes"]:
        court = m.get("name", "")
        noms = {court} | {n.get("name", "") for n in j["nodes"] if "mesh" in n and j["meshes"][n["mesh"]] is m}
        if modeles and not noms & set(modeles): continue
        if m.get("extras", {}).get("envers"): continue
        for q in m["primitives"]:
            P = blocs[q["attributes"]["POSITION"]].astype(float); F = blocs[q["indices"]].reshape(-1, 3).astype(np.int64)
            vu = vus_de_dos(P, F)
            if vu.sum() < 20: continue
            lab = morceaux(F, len(P)); ou = {}
            for l, x in zip(lab, vu): ou[l] = ou.get(l, 0) + int(x)
            pris = np.array([ou[l] >= 6 for l in lab]) & ((vu > 0) | np.array([(lab == l).sum() <= 400 for l in lab]))
            if not pris.any(): continue
            G = F[pris]; s = np.unique(G); neuf = {int(a): len(P) + k for k, a in enumerate(s)}
            for nom, a in list(q["attributes"].items()):
                x = blocs[a]; y = x[s].copy()
                if nom == "NORMAL": y = (-y.astype(np.float32)).astype(y.dtype) if y.dtype.kind == "f" else np.where(y == np.iinfo(y.dtype).min, np.iinfo(y.dtype).max, -y).astype(y.dtype)
                if nom == "TANGENT": y[:, 3] = -y[:, 3]
                blocs[a] = np.concatenate([x, y])
            H = np.vectorize(neuf.get)(G)[:, ::-1]; tout = np.concatenate([F, H]).reshape(-1, 1)
            if tout.max() > 65535 or blocs[q["indices"]].dtype == np.uint32: tout = tout.astype(np.uint32); j["accessors"][q["indices"]]["componentType"] = 5125
            else: tout = tout.astype(blocs[q["indices"]].dtype)
            blocs[q["indices"]] = tout; change = True
            if dit: print("%-44s %5d triangles, %4d de plus" % (fichier + "/" + court, len(F), len(G)))
        m.setdefault("extras", {})["envers"] = 1
    if change: ecrire(p, j, blocs)
    return change


if __name__ == "__main__":
    liste = json.load(open(LISTE)) if os.path.exists(LISTE) else []
    veut = sys.argv[1:] or liste
    par = {}
    for x in veut:
        f, _, m = x.partition("/"); par.setdefault(f, []).append(m) if m else par.setdefault(f, [])
    for f, l in par.items(): fermer(f, l)
    json.dump(sorted(set(liste) | set(veut)), open(LISTE, "w"), indent=0)
