"""Chapeaux et capes des compagnons.   python3 tools/art/atifer.py
Mesure chaque bete (assets/models/bete_*.glb) : ou se pose un chapeau, et comment tombe une cape sur son dos -> data/atifer.json
Modele les chapeaux -> assets/models/atifer.glb ; peint les capes -> assets/textures/capes/*.png"""
import json, math, os, struct, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meshlib import *  # noqa: E402,F403
from galerie_betes import H, bille, zone, teinte, pointe, ruban_, ROOT  # noqa: E402

M = os.path.join(ROOT, "assets", "models")


def lire(p):
    b = open(p, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; g = json.loads(b[20:20 + n]); bin_ = b[20 + n + 8:]
    def acc(i):
        a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]; T_ = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); st = v.get("byteStride", 0); sz = np.dtype(T_).itemsize * k
        if st and st != sz: return np.stack([np.frombuffer(bin_, T_, k, o + j * st) for j in range(a["count"])])
        return np.frombuffer(bin_, T_, a["count"] * k, o).reshape(a["count"], k)
    return g, acc


def mesure(p):
    g, acc = lire(p); sk = g["skins"][0]; noms = [g["nodes"][j].get("name") for j in sk["joints"]]; V, B = [], []
    for me in g["meshes"]:
        for pr in me["primitives"]:
            a = pr["attributes"]; V.append(acc(a["POSITION"])); J = acc(a["JOINTS_0"]); W = acc(a["WEIGHTS_0"]).astype(float); B.append(J[np.arange(len(J)), W.argmax(1)])
    V = np.concatenate(V); B = np.concatenate(B); idx = {n: i for i, n in enumerate(noms)}; out = {}
    inv = acc(sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1); pos = {n: np.linalg.inv(inv[i])[:3, 3] for n, i in idx.items()}
    if "Tete" not in idx: return None
    T_ = V[B == idx["Tete"]]; z0 = np.mean([pos[n][2] for n in ("OreilleG", "OreilleD") if n in pos]) if "OreilleG" in pos else T_[T_[:, 1].argmax()][2]
    L = T_[(np.abs(T_[:, 0]) < 0.016) & (np.abs(T_[:, 2] - z0 - 0.006) < 0.030)]
    if len(L) < 4: L = T_[np.abs(T_[:, 2] - z0) < 0.05]
    # le haut du crane, sans la corne, la huppe ni la frange : la hauteur que depassent un vingtieme des points
    y = float(np.percentile(L[:, 1], 88)); ring = T_[np.abs(T_[:, 1] - (y - 0.030)) < 0.014]; w = float(np.percentile(np.abs(ring[:, 0]), 92)) if len(ring) else 0.06
    t = pos["Tete"]; out["tete"] = [round(float(v), 4) for v in (0 - t[0], y - t[1], z0 + 0.004 - t[2])]; out["l"] = round(w, 4)
    # le dos : du collier a la croupe, la hauteur et la largeur de six tranches
    if "Racine" in idx and "Collier" in idx and "Queue1" in idx and pos["Racine"][1] > 0.05:
        r = pos["Racine"]; R_ = V[(B == idx["Racine"]) | (B == idx.get("Laine", -1))]; dos = []
        if len(R_) < 40: return out
        za, zb = pos["Collier"][2] - 0.012, R_[:, 2].min() + 0.012
        for z in np.linspace(za, zb, 6):
            S = R_[np.abs(R_[:, 2] - z) < 0.016]
            if len(S) < 6: dos.append(None); continue
            c = S[(np.abs(S[:, 0]) < 0.034) & (S[:, 1] > (S[:, 1].min() + S[:, 1].max()) / 2)]; haut = float(np.percentile(c[:, 1], 86)) if len(c) else float(S[:, 1].max()); mi = S[np.abs(S[:, 1] - (haut - 0.050)) < 0.022]; dos.append([round(float(z - r[2]), 4), round(haut - float(r[1]), 4), round(float(np.percentile(np.abs(mi[:, 0]), 90)) if len(mi) else 0.05, 4)])
        dos = [q for q in dos if q is not None]
        if len(dos) >= 4:
            q = np.array(dos); y = q[:, 1]; q[1:-1, 1] = (y[:-2] + 2 * y[1:-1] + y[2:]) / 4; w = q[:, 2]; q[1:-1, 2] = np.maximum(w[1:-1], (w[:-2] + w[2:]) / 2); out["dos"] = [[round(float(v), 4) for v in r_] for r_ in q]
    return out


def chapeaux():
    m = {}; O = "objet"
    def dur(*p):
        for q in p: q.c[:, 3] = 1
        return merge([zone(q, 0) for q in p])
    m["beret"] = dur(lathe([(0, 0.030), (0.040, 0.028), (0.066, 0.014), (0.062, 0.0), (0.044, -0.004), (0, -0.004)], 24, O, H("#D9584F")), bille((0.0055, 0.011, 0.0055), (0, 0.036, 0), H("#B23F3A"), 0, 7, 5))
    m["beret"].transform(T(0.010, 0, 0) @ Rz(-13)); t = np.linspace(0, 2 * math.pi, 41)
    m["paille"] = dur(lathe([(0, 0.052), (0.030, 0.050), (0.043, 0.036), (0.047, 0.004), (0.086, -0.004), (0.090, -0.009), (0.046, -0.004), (0, -0.004)], 28, O, H("#F2D27A")), sweep([(0.0465 * math.cos(a), 0.011, 0.0465 * math.sin(a)) for a in t], 0.0055, 6, O, H("#D9584F"), caps=False), *[sweep([(r * math.cos(a), h, r * math.sin(a)) for a in t], 0.0016, 4, O, H("#D9B25A"), caps=False) for r, h in ((0.060, 0.0005), (0.074, -0.002), (0.0455, 0.030))])
    cone = lathe([(0, 0.112), (0.006, 0.106), (0.045, 0.0), (0.042, -0.004), (0, -0.004)], 24, O, H("#8F7EE6")); m["fete"] = dur(cone, *[bille((0.0062,) * 3, (0.045 * (1 - h / 0.112) * math.cos(a) * 1.02, h, 0.045 * (1 - h / 0.112) * math.sin(a) * 1.02), H(c), 0, 8, 6) for h, a, c in ((0.018, 0.4, "#FFD35C"), (0.022, 2.4, "#F2849A"), (0.018, 4.4, "#7FE0C8"), (0.046, 1.4, "#7FE0C8"), (0.050, 3.4, "#FFD35C"), (0.046, 5.4, "#F2849A"), (0.072, 0.6, "#F2849A"), (0.074, 2.9, "#7FE0C8"))], bille((0.013,) * 3, (0, 0.116, 0), H("#FFD35C"), 0, 10, 8))
    m["bonnet"] = dur(lathe([(0, 0.062), (0.026, 0.056), (0.046, 0.034), (0.053, 0.010), (0, 0.006)], 26, O, H("#5B9BE0")), lathe([(0.050, 0.018), (0.060, 0.013), (0.060, -0.001), (0.050, -0.006), (0.040, 0.004)], 26, O, H("#FFFFFF")), bille((0.0185, 0.0175, 0.0185), (0, 0.072, 0), H("#FFFFFF"), 0, 12, 9))
    fl = []
    for k in range(9):
        a = k * 2 * math.pi / 9; p = np.array([0.054 * math.cos(a), 0.004, 0.054 * math.sin(a)]); c = ("#FF9FB4", "#FFFFFF", "#FFD35C")[k % 3]; n = np.array([math.cos(a), 0.7, math.sin(a)]); n /= np.linalg.norm(n); F = frame_from(n)
        for j in range(5): b = j * 2 * math.pi / 5; q = bille((0.0072, 0.0030, 0.0072), (0.0090 * math.cos(b), 0, 0.0090 * math.sin(b)), H(c), 0, 8, 5); q.transform(T(*p) @ F); fl.append(q)
        q = bille((0.0052, 0.0044, 0.0052), (0, 0.002, 0), H("#F2A33D" if c != "#FFD35C" else "#D9584F"), 0, 7, 5); q.transform(T(*p) @ F); fl.append(q)
    m["fleurs"] = dur(sweep([(0.052 * math.cos(a), 0.0, 0.052 * math.sin(a)) for a in t], 0.0060, 6, O, H("#5EA75F"), caps=False), *fl)
    ou = H("#FFC94D"); w = 0.046; m["couronne"] = dur(lathe([(w, 0.0), (w + 0.004, 0.002), (w + 0.004, 0.020), (w, 0.022), (w - 0.004, 0.012)], 30, O, ou), *[pointe((w * math.cos(a), 0.016, w * math.sin(a)), (w * 1.13 * math.cos(a), 0.050, w * 1.13 * math.sin(a)), 0.0125, 0, 7, ou) for a in np.arange(7) * 2 * math.pi / 7], *[bille((0.0062,) * 3, (w * 1.14 * math.cos(a), 0.053, w * 1.14 * math.sin(a)), H("#FFF1C0"), 0, 8, 6) for a in np.arange(7) * 2 * math.pi / 7], *[bille((0.0055, 0.0055, 0.0055), ((w + 0.004) * math.cos(a), 0.011, (w + 0.004) * math.sin(a)), H(c), 0, 8, 6, 0.25) for a, c in ((math.pi / 2, "#E0475A"), (math.pi / 2 + 1.05, "#5B9BE0"), (math.pi / 2 - 1.05, "#63B98D"), (math.pi / 2 + 2.1, "#8F7EE6"), (math.pi / 2 - 2.1, "#8F7EE6"))])
    m["haut"] = dur(lathe([(0, 0.082), (0.038, 0.082), (0.043, 0.078), (0.038, 0.030), (0.040, 0.004), (0.066, 0.002), (0.071, -0.003), (0.040, -0.005), (0, -0.005)], 28, O, H("#3E3A56")), sweep([(0.0405 * math.cos(a), 0.012, 0.0405 * math.sin(a)) for a in t], 0.0062, 6, O, H("#D9584F"), caps=False))
    m["explorateur"] = dur(lathe([(0, 0.046), (0.026, 0.044), (0.046, 0.028), (0.052, 0.004), (0.078, -0.010), (0.076, -0.014), (0.050, -0.002), (0, -0.002)], 28, O, H("#E3CFA0")), sweep([(0.0525 * math.cos(a), 0.008, 0.0525 * math.sin(a)) for a in t], 0.0045, 6, O, H("#8A5E3E"), caps=False), bille((0.0075, 0.005, 0.0075), (0, 0.047, 0), H("#D9C08A"), 0, 9, 6))
    return m


def capes():
    import cairocffi as cairo
    N = 256; d = os.path.join(ROOT, "assets", "textures", "capes"); os.makedirs(d, exist_ok=True); h = lambda c: tuple(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5))
    def etoile(c, x, y, R, col, n=5, r=0.45):
        c.set_source_rgb(*h(col)); c.new_path(); [c.line_to(x + (R if k % 2 == 0 else R * r) * math.cos(-math.pi / 2 + k * math.pi / n), y + (R if k % 2 == 0 else R * r) * math.sin(-math.pi / 2 + k * math.pi / n)) for k in range(2 * n)]; c.close_path(); c.set_line_width(R * 0.22); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke_preserve(); c.fill()
    def page(nom, fond, f, bord=None):
        s = cairo.ImageSurface(cairo.FORMAT_RGB24, N, N); c = cairo.Context(s); c.set_source_rgb(*h(fond)); c.paint(); f(c)
        if bord: c.set_source_rgb(*h(bord)); c.rectangle(0, N - 22, N, 22); c.rectangle(0, 0, 13, N); c.rectangle(N - 13, 0, 13, N); c.fill()
        s.write_to_png(os.path.join(d, nom + ".png"))
    page("heros", "#D9453F", lambda c: (c.set_source_rgb(*h("#FFD35C")), c.arc(128, 142, 52, 0, 7), c.fill(), etoile(c, 128, 142, 32, "#D9453F")), "#FFD35C")
    rng = np.random.default_rng(3); ps = [(34, 40, 10), (96, 30, 7), (160, 46, 12), (222, 34, 8), (62, 92, 8), (128, 86, 13), (194, 98, 8), (30, 140, 11), (98, 146, 8), (164, 150, 10), (226, 146, 12), (60, 196, 12), (130, 204, 9), (196, 200, 11)]
    page("etoiles", "#2E3A78", lambda c: [etoile(c, x, y, r, "#FFE27A" if i % 3 else "#FFFFFF") for i, (x, y, r) in enumerate(ps)], "#8F9BE6")
    page("arc", "#FFFFFF", lambda c: [(c.set_source_rgb(*h(q)), c.rectangle(0, k * N / 7, N, N / 7 + 1), c.fill()) for k, q in enumerate(("#F2726F", "#FFB35C", "#FFE27A", "#7FD08A", "#6CC9E0", "#6F8FE6", "#B58CE6"))])
    def feuille(c):
        c.set_line_width(5); c.set_source_rgb(*h("#4F8F4C")); c.move_to(128, 0); c.line_to(128, N); c.stroke()
        for k in range(6): y = 26 + k * 40; [(c.move_to(128, y + 26), c.line_to(128 + s * 118, y - 14), c.stroke()) for s in (1, -1)]
    page("feuille", "#7CC26E", feuille, "#5EA75F")
    def laine(c):
        for k in range(8): c.set_source_rgb(*h(("#F7E3C2", "#D9584F", "#F7E3C2", "#3E8E6E")[k % 4])); c.rectangle(0, k * 32, N, 32); c.fill()
        c.set_source_rgba(0, 0, 0, 0.07); [(c.rectangle(x, 0, 4, N), c.fill()) for x in range(0, N, 12)]
    page("laine", "#F7E3C2", laine)
    page("roi", "#7A3E9E", lambda c: ([etoile(c, x, y, 9, "#FFD35C", 4, 0.40) for y in range(28, 220, 44) for x in range(34 + (22 if (y // 44) % 2 else 0), 240, 44)], c.set_source_rgb(*h("#FFFFFF")), c.rectangle(0, 214, N, 42), c.fill(), [(c.set_source_rgb(*h("#3E3A56")), c.rectangle(x, 226 + (x // 26 % 2) * 10, 5, 11), c.fill()) for x in range(12, N, 26)]))


if __name__ == "__main__":
    out = {}
    for f in sorted(os.listdir(M)):
        if f.startswith("bete_") and f.endswith(".glb"):
            q = mesure(os.path.join(M, f)); out[f[5:-4]] = q if q else {}
    json.dump(out, open(os.path.join(ROOT, "data", "atifer.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    c = chapeaux(); save_static(os.path.join(M, "atifer.glb"), c); print({k: len(v.f) for k, v in c.items()}); capes(); print(len(out), "betes ;", sum("dos" in v for v in out.values()), "peuvent porter une cape")
