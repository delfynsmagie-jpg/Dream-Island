"""Compagnons et betes de la ferme : petits animaux a quatre pattes (ou deux), un seul maillage et un squelette leger que le jeu
anime lui-meme (scripts/characters/bete.gd). Toutes les formes sont originales, sculptees par champs de distance.

UV2.x = zone de couleur : 1 pelage, 2 ventre et bout des pattes, 3 collier (ou crete, corne, aile). 0 = couleur fixe.
Os : Racine, Tete, Yeux, OreilleG/D, PatteAvG/D, PatteArG/D, Queue1, Queue2, AileG/D, Laine, Collier.

python3 tools/art/compagnons.py [noms]
Sorties : assets/models/bete_*.glb et data/betes_points.json (hauteurs utiles au jeu).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meshlib import *  # noqa: E402,F403

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "models")
H = hexc
NOIR, BLANC, ROSE = H("#2E2536"), H("#FFFFFF"), H("#F2A3B0")
P = lambda *a: np.asarray(a, F32)


def zone(m, z, glow=0.0):
    """Donne une zone de couleur a tout un maillage, ou sommet par sommet."""
    m.uv2 = np.zeros((len(m.v), 2), F32); m.uv2[:, 0] = z; m.uv2[:, 1] = glow; m.mat = "objet"; return m


def teinte(m, clair=0.05):
    """Un peu de vie : plus clair en haut, plus chaud en bas."""
    k = np.clip(0.5 + 0.5 * m.n[:, 1], 0, 1)[:, None]; m.c[:, :3] = np.clip((1 - clair * 1.5) + k * clair * 1.5 + 0 * m.c[:, :3], 0, 1); return m


LEGER = False                       # vrai pour les betes de la ferme : elles vont par groupes


def oeil(x, y, z, r, regard=(0.55, 0.0, 1.0), haut=1.18, iris=None):
    """Oeil rond et brillant : une bille sombre, et deux reflets."""
    out = []
    n = np.array(regard, float) * [np.sign(x) if x else 1, 1, 1]; n /= np.linalg.norm(n); R = frame_from(n); R4 = np.eye(4); R4[:3, :3] = R[:3, :3]
    def pose(e, dx, dy, dz):
        # repere : X a droite, Y dehors, Z en bas
        side = np.cross([0, 1.0, 0], n); side /= np.linalg.norm(side); up = np.cross(n, side); c = np.array([x, y, z]) + side * dx + up * dy + n * dz; e.v = (e.v + c).astype(F32); return e
    b = ellipsoid((r, r * haut, r * 0.62), (0, 0, 0), 9 if LEGER else 14, 6 if LEGER else 9, "objet", NOIR if iris is None else H(iris)); b.transform(T(0, 0, 0) @ _tourne(n)); out.append(zone(pose(b, 0, 0, 0), 0))
    if iris is not None:
        q = ellipsoid((r * 0.62, r * 0.80, r * 0.40), (0, 0, 0), 12, 8, "objet", NOIR); q.transform(_tourne(n)); out.append(zone(pose(q, 0, 0, r * 0.34), 0))
    s = 1 if x >= 0 else -1
    for dx, dy, k in ((-0.30 * s * s, 0.38, 0.30), (0.28, -0.34, 0.15)):
        w = ellipsoid((r * k, r * k, r * k * 0.5), (0, 0, 0), 6 if LEGER else 8, 3 if LEGER else 6, "objet", BLANC); w.transform(_tourne(n)); out.append(zone(pose(w, dx * r, dy * r, r * 0.60), 0, 0.35))
    for m in out: m.c[:, 3] = 1.0
    return out


def _tourne(n):
    """Amene +Z sur n, en gardant le haut en haut."""
    n = np.asarray(n, float); n = n / np.linalg.norm(n); side = np.cross([0, 1.0, 0], n); side /= np.linalg.norm(side); up = np.cross(n, side); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = side, up, n; return M


def bille(r, c, coul, z=0, seg=12, rings=8, glow=0.0):
    e = ellipsoid(r, c, min(seg, 9) if LEGER else seg, min(rings, 5) if LEGER else rings, "objet", coul); e.c[:, 3] = 1.0; return zone(e, z, glow)


def forme(fn, lo, hi, tris, z=1, h=0.0062, ao=0.05, autre=2):
    """« z » : une zone, ou une fonction (sommets, normales) -> distance signee, positive la ou la couleur change (zone « autre »).
    La zone varie alors en continu d'un sommet a l'autre : le contour suit la courbe au lieu des triangles."""
    m = sdf_mesh(fn, lo, hi, h, tris, "objet", (1, 1, 1), ao=ao); teinte(m); zone(m, 1)
    if callable(z): m.uv2[:, 0] = 1.5 + np.clip(z(m.v, m.n) * 22.0, -0.5, 0.5) * (autre - 1)
    else: m.uv2[:, 0] = z
    return m


def et(*a): return np.minimum.reduce(a)
def ou(*a): return np.maximum.reduce(a)


def oreille(base, tip, w, plat=2.4, genre="pointue", dedans=True, tris=260):
    """Une oreille : tube aplati, creuse et rose dedans."""
    base, tip = np.array(base, float), np.array(tip, float); ax = tip - base; L = np.linalg.norm(ax); ax /= L; side = np.cross(ax, [0, 0, 1.0]); side /= np.linalg.norm(side); fw = np.cross(side, ax); R = np.stack([side, ax, fw], 1).astype(F32)
    pr = {"pointue": ([-0.01, L * 0.35, L], [w * 0.95, w, 0.007]), "ronde": ([0, L * 0.5, L * 0.82], [w * 0.75, w, w * 0.82]), "longue": ([-0.01, L * 0.55, L * 0.95], [w * 0.62, w, w * 0.55]), "tombante": ([0, L * 0.55, L * 0.88], [w * 0.62, w, w * 0.92])}[genre]
    def fn(p):
        q = (p - P(*base)) @ R; d = sd_tube(q * P(1, 1, plat), [(0, y, 0) for y in pr[0]], pr[1], 8) / plat
        if not dedans: return d
        inn = sd_tube(q * P(1, 1, 1.5) - P(0, 0, w * 0.66), [(0, y * 0.90 + 0.004, 0) for y in pr[0]], [x * 0.60 for x in pr[1]], 8) / 1.5
        return smax(d, -inn, 0.006)
    m = sdf_mesh(fn, np.minimum(base, tip) - 0.05, np.maximum(base, tip) + 0.05, 0.0050, tris, "objet", (1, 1, 1), ao=0.02); teinte(m); q = (m.v - base) @ R
    zone(m, 1)
    if dedans: k = np.clip(0.5 + et((m.n @ fw.astype(F32) - 0.30) * w * 0.7, w * 0.66 - np.abs(q[:, 0]), L * 0.84 - q[:, 1]) * 45.0, 0, 1); m.uv2[:, 0] = 1 - k; m.c[:, :3] = m.c[:, :3] * (1 - k[:, None]) + np.asarray(ROSE[:3], F32) * k[:, None]
    return m


def collier(c, r, ry, tilt=0.0, medaille=True):
    """Collier et sa medaille en etoile. Toujours modele : le jeu le cache quand on n'en veut pas."""
    t = np.linspace(0, 2 * np.pi, 25); pts = [(c[0] + np.cos(a) * r, c[1] + np.sin(a) * r * tilt, c[2] + np.sin(a) * ry) for a in t]; ms = [zone(sweep(pts, 0.0095, 7, "objet", (1, 1, 1), caps=False), 3)]
    if medaille:
        a = np.linspace(0, 2 * np.pi, 11)[:-1] + np.pi / 2; k = np.where(np.arange(10) % 2 == 0, 0.0215, 0.0115); st = extrude([(np.cos(q) * w, np.sin(q) * w) for q, w in zip(a, k)], 0.008, "objet", H("#FFD35C"), 0.002); st.transform(T(c[0], c[1] + r * tilt - 0.020, c[2] + ry + 0.006) @ Rx(-12)); ms.append(zone(st, 0, 0.12))
    for m in ms: m.c[:, 3] = 1.0
    return ms


class Bete:
    """Rassemble les morceaux, leurs os, et ecrit le fichier."""

    def __init__(self, nom, os_, infos):
        self.nom, self.rig, self.infos, self.ms = nom, Rig(os_), infos, []

    def dur(self, os_, *ms):
        for m in ms:
            for x in (m if isinstance(m, list) else [m]): self.ms.append(skin_rigid(x, self.rig, os_))
        return self

    def souple(self, m, segs, power=4.0):
        self.ms.append(skin(m, self.rig, segs, power)); return self

    def ecrire(self):
        j = [np.concatenate([m.j for m in self.ms])]; w = [np.concatenate([m.w for m in self.ms])]; one = merge([m.copy() for m in self.ms], "objet"); one.j, one.w = j[0], w[0]
        g = GLB(); sk, base = g.skeleton(self.rig); g.node("corps", g.mesh("corps", [one]), skin=sk); g.save(os.path.join(OUT, "bete_%s.glb" % self.nom)); print("  %-10s %5d triangles, %d os" % (self.nom, one.tris(), len(self.rig.names)))
        lo, hi = one.v.min(0), one.v.max(0); self.infos.update(h=round(float(hi[1]), 3), long=round(float(hi[2] - lo[2]), 3)); return self.infos


def quatre(nom, hb, body, head, hr, lx, lz, lr, lh, infos, tail=((0, 0.20, -0.13), (0, 0.27, -0.19)), oeils=None, extra=()):
    """Squelette d'une bete a quatre pattes. hb : hauteur du corps ; head : centre de la tete ; lh : haut des pattes."""
    o = [("Racine", None, (0, hb, 0)), ("Tete", "Racine", (0, head[1] - hr * 0.55, head[2] - hr * 0.45)), ("Yeux", "Tete", oeils or (0, head[1], head[2] + hr * 0.7)),
         ("PatteAvG", "Racine", (lx, lh, lz)), ("PatteAvD", "Racine", (-lx, lh, lz)), ("PatteArG", "Racine", (lx, lh, -lz)), ("PatteArD", "Racine", (-lx, lh, -lz)),
         ("Queue1", "Racine", tail[0]), ("Queue2", "Queue1", tail[1]), ("Collier", "Racine", (0, hb + 0.05, lz * 0.7))] + list(extra)
    return Bete(nom, o, infos)


def corps_quatre(b, hb, r, lx, lz, lr, lh, cou, tris=1500, pied=0.0, ventre=0.0, pattes=0.055, fluff=None, k=0.045, toute=None):
    """Tronc, cou et pattes d'un seul tenant. « ventre » : a partir de quelle pente le dessous change de couleur."""
    b.infos.update(hb=round(hb, 3), ry=round(r[1], 3))

    def fn(p):
        d = sd_ellipsoid(p, (0, hb, 0), r)
        if cou: d = smin(d, sd_capsule(p, (0, hb + r[1] * 0.2, r[2] * 0.55), cou[0], cou[1], cou[2]), 0.05)
        for sx in (1, -1):
            for sz in (1, -1):
                q = sd_capsule(p, (lx * sx, lh, lz * sz), (lx * sx * 1.04, lr * 0.92, lz * sz + 0.004), lr * 1.12, lr); d = smin(d, q, k); d = smin(d, sd_ellipsoid(p, (lx * sx * 1.05, lr * 0.62, lz * sz + lr * 0.42 + pied), (lr * 1.10, lr * 0.66, lr * 1.35)), 0.012)
        if fluff: d = d - fluff(p)
        return smax(d, -(p[:, 1] - F32(0.001)), 0.006)
    def z(v, n):
        x, y, q = np.abs(v[:, 0]), v[:, 1], v[:, 2]; dessous = et((-0.42 + ventre - n[:, 1]) * 0.06, y - lh * 0.75, r[0] * 0.80 - x); pied_ = pattes + 0.004 * np.sin(np.arctan2(q - np.sign(q) * lz, x - lx) * 3) - y
        plastron = et(q - r[2] * 0.42, r[0] * 0.64 * (0.55 + 0.45 * np.clip((y - lh) / (hb + r[1] - lh), 0, 1)) - x, (n[:, 2] - 0.10) * 0.05, y - lh * 0.86) if ventre > -0.5 else np.full(len(v), -1.0); return ou(dessous, pied_ if pattes else np.full(len(v), -1.0), plastron)
    e = 0.05; m = forme(fn, (-r[0] - e, 0, -r[2] - e), (r[0] + e, hb + r[1] + 0.12, r[2] + 0.10), tris, toute or z)
    seg = {"Racine": ((0, hb, -r[2] * 0.6), (0, hb, r[2] * 0.6), r[1] * 1.0)}
    for n, sx, sz in (("PatteAvG", 1, 1), ("PatteAvD", -1, 1), ("PatteArG", 1, -1), ("PatteArD", -1, -1)): seg[n] = ((lx * sx, lh - 0.012, lz * sz), (lx * sx, 0, lz * sz), lr * 0.62)
    b.souple(m, seg, 5.0); return b


def queue(b, pts, rr, tris=260, z=1, bout=None):
    def fn(p): return sd_tube(p, pts, rr, 14)
    a = np.array(pts); m = forme(fn, a.min(0) - 0.05, a.max(0) + 0.05, tris, 1 if bout is None else (lambda v, n: bout - np.linalg.norm(v - np.array(pts[-1]), axis=1)), 0.0052, 0.02)
    q1, q2 = b.rig.pos[b.rig.idx["Queue1"]], b.rig.pos[b.rig.idx["Queue2"]]; b.souple(m, {"Queue1": (q1, q2, 0.03), "Queue2": (q2, np.array(pts[-1]), 0.03)}, 3.0); return b


# ------------------------------------------------------------------------------------------------ compagnons
def chiot():
    c, hr = (0, 0.315, 0.135), 0.105; b = quatre("chiot", 0.175, None, c, hr, 0.050, 0.080, 0.028, 0.115, dict(genre="m"), ((0, 0.205, -0.118), (0, 0.262, -0.158)), (0, 0.325, 0.215), [("OreilleG", "Tete", (0.078, 0.378, 0.130)), ("OreilleD", "Tete", (-0.078, 0.378, 0.130))])
    corps_quatre(b, 0.175, (0.082, 0.078, 0.128), 0.050, 0.080, 0.028, 0.115, ((0, 0.255, 0.105), 0.062, 0.058))
    def tete(p):
        d = sd_ellipsoid(p, c, (0.108, 0.098, 0.100)); d = smin(d, sd_ellipsoid(p, (0, 0.284, 0.222), (0.054, 0.040, 0.046)), 0.040)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.040 * s, 0.278, 0.180), (0.048, 0.036, 0.046)), 0.03)
        return d
    m = forme(tete, (-0.14, 0.19, 0.01), (0.14, 0.44, 0.29), 1050, lambda v, n: ou(0.062 - np.linalg.norm((v - [0, 0.280, 0.226]) * [0.92, 1.0, 0.8], axis=1), et(0.012 + (v[:, 1] - 0.30) * 0.10 - np.abs(v[:, 0]), v[:, 2] - 0.14), 0.232 - v[:, 1]))
    b.dur("Tete", m, bille((0.0185, 0.0135, 0.012), (0, 0.306, 0.266), NOIR), bille((0.012, 0.0135, 0.006), (0, 0.262, 0.252), H("#F0788C")))
    b.dur("Yeux", *[oeil(0.050 * s, 0.329, 0.218, 0.0190, (0.40, 0.04, 1)) for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.076 * s, 0.386, 0.128), (0.142 * s, 0.268, 0.142), 0.046, 2.8, "tombante", False, 300))
    queue(b, [(0, 0.200, -0.110), (0, 0.238, -0.146), (0, 0.292, -0.158)], [0.022, 0.021, 0.012], bout=0.042); return b.dur("Collier", collier((0, 0.232, 0.096), 0.066, 0.064, -0.30))


def chaton():
    c, hr = (0, 0.300, 0.120), 0.100; b = quatre("chaton", 0.165, None, c, hr, 0.043, 0.078, 0.0235, 0.110, dict(genre="m"), ((0, 0.185, -0.112), (0, 0.270, -0.170)), (0, 0.306, 0.196), [("OreilleG", "Tete", (0.058, 0.372, 0.115)), ("OreilleD", "Tete", (-0.058, 0.372, 0.115))])
    corps_quatre(b, 0.165, (0.070, 0.068, 0.122), 0.043, 0.078, 0.0235, 0.110, ((0, 0.240, 0.094), 0.052, 0.050), pattes=0.045)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.108, 0.090, 0.092))
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.024 * s, 0.268, 0.196), (0.032, 0.025, 0.028)), 0.022); d = smin(d, sd_ellipsoid(p, (0.070 * s, 0.276, 0.128), (0.044, 0.038, 0.048)), 0.03)
        return d
    m = forme(tete, (-0.14, 0.18, 0.0), (0.14, 0.41, 0.26), 1000, lambda v, n: ou(0.050 - np.linalg.norm((v - [0, 0.262, 0.204]) * [0.80, 1.25, 0.8], axis=1), 0.222 - v[:, 1])); ms = [m, bille((0.0115, 0.0085, 0.008), (0, 0.283, 0.222), H("#E98094"))]
    for s in (1, -1):
        for dy, l in ((0.004, 0.066), (-0.007, 0.062)): w = sweep([(0.034 * s, 0.271 + dy, 0.211), (0.066 * s, 0.273 + dy * 2.2, 0.212), (0.060 * s + l * s * 0.72, 0.268 + dy * 4.0, 0.196)], 0.0012, 4, "objet", BLANC, caps=False); w.c[:, 3] = 1; ms.append(zone(w, 0, 0.1))
        for k in range(2): r = sweep([(0.012 * s * (1 + k * 1.6), 0.388 - 0.008 * k, 0.118), (0.013 * s * (1 + k * 1.7), 0.375 - 0.008 * k, 0.172)], [0.0062, 0.0036], 6, "objet", (0.70, 0.68, 0.72)); r.c[:, 3] = 1; ms.append(zone(r, 1))
    b.dur("Tete", *ms); b.dur("Yeux", *[oeil(0.047 * s, 0.311, 0.198, 0.0205, (0.36, 0.02, 1), 1.22, "#7FBF6A") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.057 * s, 0.360, 0.112), (0.088 * s, 0.446, 0.104), 0.034, 2.2, "pointue", True, 260))
    queue(b, [(0, 0.182, -0.104), (0, 0.206, -0.165), (0, 0.282, -0.182), (0, 0.352, -0.160)], [0.017, 0.0165, 0.016, 0.0125], 300, bout=0.050); return b.dur("Collier", collier((0, 0.216, 0.086), 0.056, 0.054, -0.28))


def lapin():
    c, hr = (0, 0.238, 0.082), 0.086; b = quatre("lapin", 0.112, None, c, hr, 0.040, 0.060, 0.0225, 0.075, dict(genre="m", bond=1), ((0, 0.120, -0.110), (0, 0.134, -0.130)), (0, 0.244, 0.146), [("OreilleG", "Tete", (0.032, 0.308, 0.070)), ("OreilleD", "Tete", (-0.032, 0.308, 0.070))])
    corps_quatre(b, 0.112, (0.084, 0.086, 0.112), 0.040, 0.060, 0.0225, 0.075, ((0, 0.180, 0.066), 0.056, 0.052), 1300, pattes=0.034, k=0.05)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.090, 0.082, 0.082))
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.022 * s, 0.212, 0.148), (0.030, 0.024, 0.026)), 0.022); d = smin(d, sd_ellipsoid(p, (0.058 * s, 0.214, 0.092), (0.040, 0.036, 0.044)), 0.03)
        return d
    m = forme(tete, (-0.12, 0.13, -0.02), (0.12, 0.34, 0.20), 950, lambda v, n: ou(0.046 - np.linalg.norm((v - [0, 0.208, 0.158]) * [0.85, 1.25, 0.8], axis=1), 0.170 - v[:, 1])); dents = rbox(0.017, 0.016, 0.006, 0.003, 1, "objet", BLANC, (0, 0.190, 0.170)); dents.c[:, 3] = 1
    b.dur("Tete", m, bille((0.010, 0.0075, 0.007), (0, 0.227, 0.173), H("#E98094")), zone(dents, 0)); b.dur("Yeux", *[oeil(0.052 * s, 0.248, 0.142, 0.0175, (0.62, 0.02, 1), 1.24) for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.030 * s, 0.302, 0.066), (0.052 * s, 0.452, 0.040), 0.030, 2.3, "longue", True, 340))
    b.dur("Queue1", forme(lambda p: sd_ellipsoid(p, (0, 0.126, -0.124), (0.034, 0.034, 0.030)) - F32(0.004) * np.sin(p[:, 0] * 160) * np.sin(p[:, 1] * 160), (-0.05, 0.07, -0.17), (0.05, 0.18, -0.08), 160, 2)); return b.dur("Collier", collier((0, 0.160, 0.058), 0.074, 0.072, -0.20))


def dragonnet():
    c, hr = (0, 0.330, 0.128), 0.100; b = quatre("dragonnet", 0.172, None, c, hr, 0.050, 0.074, 0.027, 0.108, dict(genre="m", vole=1), ((0, 0.160, -0.112), (0, 0.170, -0.205)), (0, 0.340, 0.202), [("OreilleG", "Tete", (0.054, 0.398, 0.092)), ("OreilleD", "Tete", (-0.054, 0.398, 0.092)), ("AileG", "Racine", (0.048, 0.236, -0.018)), ("AileD", "Racine", (-0.048, 0.236, -0.018))])
    corps_quatre(b, 0.172, (0.082, 0.082, 0.118), 0.050, 0.074, 0.027, 0.108, ((0, 0.262, 0.096), 0.060, 0.052), pattes=0.0, ventre=0.10)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.100, 0.090, 0.094)); d = smin(d, sd_ellipsoid(p, (0, 0.300, 0.210), (0.060, 0.042, 0.050)), 0.045)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.022 * s, 0.322, 0.246), (0.012, 0.010, 0.012)), 0.010); d = smin(d, sd_ellipsoid(p, (0.072 * s, 0.302, 0.120), (0.036, 0.034, 0.044)), 0.03)
        return d
    m = forme(tete, (-0.13, 0.21, 0.0), (0.13, 0.44, 0.29), 1050, lambda v, n: 0.283 + 0.10 * np.maximum(0, v[:, 2] - 0.20) - v[:, 1]); ms = [m]
    for s in (1, -1): ms += [bille((0.0042, 0.0050, 0.0040), (0.022 * s, 0.325, 0.2565), H("#5A4660"), seg=8, rings=5)]
    b.dur("Tete", *ms); b.dur("Yeux", *[oeil(0.052 * s, 0.343, 0.202, 0.0205, (0.44, 0.03, 1), 1.20, "#F0A848") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")):       # deux petites cornes torsadees, et une collerette
        cn = sweep([(0.050 * s, 0.392, 0.088), (0.066 * s, 0.436, 0.066), (0.060 * s, 0.474, 0.034)], [0.0155, 0.0115, 0.0030], 9, "objet", H("#FFF0D0"), n=10); cn.c[:, 3] = 1; nag = oreille((0.082 * s, 0.340, 0.082), (0.150 * s, 0.372, 0.040), 0.030, 3.2, "pointue", False, 160); nag.uv2[:, 0] = 3; b.dur(n, zone(cn, 0), nag)
    for k, (y, z, h) in enumerate(((0.422, 0.110, 0.026), (0.404, 0.066, 0.030), (0.300, 0.040, 0.026), (0.262, -0.010, 0.030), (0.252, -0.058, 0.028), (0.226, -0.102, 0.022))):       # crete d'ecailles rondes
        e = forme(lambda p, y=y, z=z, h=h: sd_ellipsoid(p, (0, y, z), (0.008, h, 0.019)), (-0.02, y - 0.05, z - 0.04), (0.02, y + 0.05, z + 0.04), 70, 3, 0.0045, 0.0); b.dur("Tete" if k < 2 else "Racine", e)
    for s, n in ((1, "AileG"), (-1, "AileD")):
        o = np.array([0.044 * s, 0.234, -0.018]); pts = [(0, 0), (0.060, 0.088), (0.150, 0.112), (0.176, 0.036), (0.128, 0.030), (0.108, -0.014), (0.066, 0.006), (0.036, -0.022)]; w = extrude([(x, y) for x, y in pts], 0.007, "objet", (1, 1, 1), 0.002); M = T(*o) @ Ry(0 if s > 0 else 180) @ Ry(18 * 1); w.transform(M); teinte(w); w.c[:, 3] = 1; b.dur(n, zone(w, 3))
        for q in ((0.150, 0.112), (0.128, 0.030), (0.066, 0.006)): t = sweep([(0.002, 0.004, 0), (q[0] * 0.55, q[1] * 0.62 + 0.024, 0), (q[0], q[1], 0)], [0.0075, 0.0055, 0.0035], 6, "objet", (1, 1, 1), n=7); t.transform(M); t.c[:, 3] = 1; b.dur(n, zone(t, 1))
    queue(b, [(0, 0.158, -0.104), (0, 0.126, -0.165), (0, 0.138, -0.225), (0, 0.190, -0.258)], [0.034, 0.024, 0.017, 0.010], 320); pl = extrude([(0, -0.010), (0.024, 0.012), (0.014, 0.044), (0, 0.030), (-0.014, 0.044), (-0.024, 0.012)], 0.010, "objet", (1, 1, 1), 0.003); pl.transform(T(0, 0.196, -0.262) @ Rx(-20)); teinte(pl); pl.c[:, 3] = 1
    b.dur("Queue2", zone(pl, 3)); return b.dur("Collier", collier((0, 0.244, 0.090), 0.062, 0.058, -0.30))


def nuageon():
    """Un petit nuage tombe du lit : quatre pattes courtes, une toison en boules, et la tete dans les etoiles."""
    c, hr = (0, 0.262, 0.118), 0.088; b = quatre("nuageon", 0.168, None, c, hr, 0.046, 0.062, 0.022, 0.095, dict(genre="m", leger=1), ((0, 0.176, -0.130), (0, 0.186, -0.160)), (0, 0.268, 0.186), [("OreilleG", "Tete", (0.076, 0.280, 0.110)), ("OreilleD", "Tete", (-0.076, 0.280, 0.110))])
    corps_quatre(b, 0.160, (0.076, 0.070, 0.100), 0.046, 0.062, 0.022, 0.095, ((0, 0.222, 0.086), 0.050, 0.046), 1000, pattes=0.0, ventre=-0.9)
    rng = np.random.default_rng(7); boules = [((0, 0.190, -0.010), (0.098, 0.082, 0.112))] + [((0.086 * np.cos(a) * np.cos(e), 0.184 + 0.070 * np.sin(e), -0.012 + 0.108 * np.sin(a) * np.cos(e)), (q, q, q)) for a, e, q in [(i * 2 * np.pi / 8 + 0.2, 0.12, 0.046 + 0.008 * rng.random()) for i in range(8)] + [(i * 2 * np.pi / 5, 0.85, 0.046 + 0.006 * rng.random()) for i in range(5)]]
    def laine(p):
        d = np.full(len(p), 9.0, F32)
        for q, r in boules: d = smin(d, sd_ellipsoid(p, q, r), 0.018)
        return smax(d, -(p[:, 1] - F32(0.118)), 0.02)
    b.dur("Racine", forme(laine, (-0.16, 0.09, -0.19), (0.16, 0.33, 0.16), 1100, 2, 0.0068, 0.05))
    def tete(p):
        d = sd_ellipsoid(p, c, (0.080, 0.080, 0.078)); return smin(d, sd_ellipsoid(p, (0, 0.236, 0.182), (0.044, 0.034, 0.030)), 0.03)
    b.dur("Tete", forme(tete, (-0.11, 0.16, 0.02), (0.11, 0.36, 0.24), 750, 1), bille((0.012, 0.008, 0.007), (0, 0.254, 0.2105), H("#8A6F96")))
    def houppe(p):
        d = np.full(len(p), 9.0, F32)
        for q, r in (((0, 0.342, 0.108), 0.040), ((0.036, 0.330, 0.096), 0.030), ((-0.036, 0.330, 0.096), 0.030), ((0, 0.330, 0.074), 0.034), ((0.012, 0.362, 0.104), 0.022)): d = smin(d, sd_ellipsoid(p, q, (r, r, r)), 0.012)
        return d
    b.dur("Tete", forme(houppe, (-0.09, 0.27, 0.02), (0.09, 0.41, 0.17), 420, 2)); b.dur("Yeux", *[oeil(0.040 * s, 0.271, 0.186, 0.0170, (0.36, 0.03, 1), 1.2) for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.072 * s, 0.284, 0.108), (0.134 * s, 0.262, 0.100), 0.024, 2.2, "ronde", True, 200))
    for s in (1, -1): b.dur("Tete", bille((0.013, 0.008, 0.005), (0.058 * s, 0.243, 0.180), H("#FFB6C4"), seg=9, rings=6))
    b.dur("Queue1", forme(lambda p: smin(sd_ellipsoid(p, (0, 0.182, -0.142), (0.034, 0.032, 0.032)), sd_ellipsoid(p, (0, 0.202, -0.158), (0.022, 0.022, 0.022)), 0.012), (-0.05, 0.13, -0.20), (0.05, 0.24, -0.09), 200, 2)); return b.dur("Collier", collier((0, 0.206, 0.088), 0.060, 0.056, -0.22))


def baleineau():
    """Le petit de la baleine du ciel. Il nage dans l'air, a hauteur d'epaule : des nageoires, une queue, et des etoiles sur le dos."""
    y0 = 0.400; o = [("Racine", None, (0, y0, 0)), ("Tete", "Racine", (0, y0, 0.050)), ("Yeux", "Tete", (0, y0 + 0.004, 0.150)), ("AileG", "Racine", (0.080, y0 - 0.036, 0.052)), ("AileD", "Racine", (-0.080, y0 - 0.036, 0.052)), ("Queue1", "Racine", (0, y0 + 0.006, -0.120)), ("Queue2", "Queue1", (0, y0 + 0.036, -0.232)), ("Collier", "Racine", (0, y0, 0.012))]
    b = Bete("baleineau", o, dict(genre="m", nage=1, hb=y0, ry=0.104))
    def corps(p):
        q = p.copy(); q[:, 0] = np.abs(q[:, 0]); d = sd_ellipsoid(p, (0, y0, 0.010), (0.112, 0.103, 0.170)); d = smin(d, sd_ellipsoid(p, (0, y0 + 0.004, 0.090), (0.112, 0.101, 0.110)), 0.045)
        d = smin(d, sd_tube(p, [(0, y0, -0.100), (0, y0 + 0.018, -0.195), (0, y0 + 0.044, -0.278)], [0.064, 0.033, 0.0165], 8), 0.045); return smin(d, sd_ellipsoid(q, (0.050, y0 + 0.052, -0.300), (0.066, 0.0125, 0.032)), 0.016)
    ventre = lambda v, n: et((y0 - 0.026 + 0.004 * np.sin(v[:, 2] * 46) + 0.10 * np.maximum(0, v[:, 2] - 0.06)) - v[:, 1], v[:, 2] + 0.215)
    b.souple(forme(corps, (-0.15, 0.26, -0.36), (0.15, 0.53, 0.23), 1500, ventre), {"Racine": ((0, y0, -0.060), (0, y0, 0.060), 0.100), "Tete": ((0, y0, 0.125), (0, y0, 0.190), 0.085), "Queue1": ((0, y0 + 0.010, -0.140), (0, y0 + 0.030, -0.215), 0.040), "Queue2": ((0, y0 + 0.042, -0.262), (0, y0 + 0.052, -0.320), 0.045)}, 4.0)
    for s, n in ((1, "AileG"), (-1, "AileD")):
        def aile(p, s=s): return sd_tube(p * P(1, 1.9, 1), [(0.078 * s, (y0 - 0.034) * 1.9, 0.056), (0.150 * s, (y0 - 0.058) * 1.9, 0.026), (0.202 * s, (y0 - 0.060) * 1.9, -0.024)], [0.034, 0.031, 0.013], 8) / 1.9
        b.dur(n, forme(aile, (min(0.05 * s, 0.24 * s), 0.28, -0.07), (max(0.05 * s, 0.24 * s), 0.43, 0.12), 230, 1, 0.0050, 0.03))
    ms = []
    for s in (1, -1):
        ms += [bille((0.0060, 0.0100, 0.0160), (0.101 * s, y0 - 0.031, 0.122), H("#FFB3C4"), seg=9, rings=6)]
    def levre(q):                                                                          # la bouche suit la vraie peau
        c0 = np.array([0, y0 + 0.004, 0.090]); u = np.array([np.sin(q) * 0.95, -0.40 + 0.17 * abs(np.sin(q)) ** 3, np.cos(q)]); u /= np.linalg.norm(u); r_ = np.linspace(0.06, 0.16, 400); return tuple(c0 + u * (np.interp(0.0, corps((c0 + u * r_[:, None]).astype(F32)), r_) + 0.0012))
    w = sweep([levre(q) for q in np.radians(np.linspace(-64, 64, 17))], 0.0026, 5, "objet", H("#5A62B8"), n=30); w.c[:, 3] = 1; ms.append(zone(w, 0))
    b.dur("Tete", *ms); b.dur("Yeux", *[oeil(0.099 * s, y0 + 0.008, 0.136, 0.0205, (0.92, 0.04, 0.60), 1.18) for s in (1, -1)])
    a = np.linspace(0, 2 * np.pi, 11)[:-1] + np.pi / 2                                    # les etoiles du dos, comme sa mere
    for x, z, e in ((0.0, 0.110, 0.0190), (0.050, 0.062, 0.0140), (-0.046, 0.040, 0.0165), (0.018, 0.000, 0.0150), (-0.034, -0.052, 0.0125), (0.036, -0.070, 0.0135), (0.0, -0.112, 0.0115)):
        k = np.where(np.arange(10) % 2 == 0, e, e * 0.5); q = extrude([(np.cos(t) * w, np.sin(t) * w) for t, w in zip(a, k)], 0.005, "objet", H("#FFF0A8"), 0.0012); r = np.array([x / 0.112, 0, (z - 0.02) / 0.180]); h = np.sqrt(max(0.05, 1 - r[0] ** 2 - r[2] ** 2)); n = np.array([r[0] / 0.112, h / 0.103, r[2] / 0.180]); n /= np.linalg.norm(n)
        hy = 0.103 * h if z > -0.09 else 0.058; q.transform(T(x, y0 + hy + 0.0035, z) @ frame_from(n) @ Rx(-90)); q.c[:, 3] = 1; b.dur("Tete" if z > 0.09 else "Racine", zone(q, 0, 0.8))
    return b.dur("Collier", collier((0, y0 - 0.001, 0.010), 0.1145, 0.0, -0.93))


# ------------------------------------------------------------------------------------------------ ferme
def mouton():
    """La toison est un os a part : elle pousse, puis tombe d'un coup de ciseaux."""
    c, hr = (0, 0.440, 0.215), 0.110; b = quatre("mouton", 0.300, None, c, hr, 0.078, 0.110, 0.030, 0.200, dict(genre="m", laine=1), ((0, 0.330, -0.190), (0, 0.330, -0.225)), (0, 0.452, 0.298), [("OreilleG", "Tete", (0.090, 0.470, 0.190)), ("OreilleD", "Tete", (-0.090, 0.470, 0.190)), ("Laine", "Racine", (0, 0.300, 0))])
    corps_quatre(b, 0.292, (0.112, 0.104, 0.165), 0.078, 0.110, 0.030, 0.200, ((0, 0.390, 0.160), 0.068, 0.060), 900, pattes=0.0, toute=2)
    rng = np.random.default_rng(3); boules = [((0, 0.330, -0.010), (0.148, 0.128, 0.188))] + [((0.132 * np.cos(a) * np.cos(e), 0.322 + 0.108 * np.sin(e), -0.014 + 0.176 * np.sin(a) * np.cos(e)), 0.062 + 0.012 * rng.random()) for a, e in [(i * 2 * np.pi / 10 + 0.3, 0.05) for i in range(10)] + [(i * 2 * np.pi / 8, 0.62) for i in range(8)] + [(i * 2 * np.pi / 4 + 0.4, 1.15) for i in range(4)] + [(i * 2 * np.pi / 8 + 0.2, -0.45) for i in range(8)]]
    def laine(p):
        d = sd_ellipsoid(p, *boules[0])
        for q, r in boules[1:]: d = smin(d, sd_ellipsoid(p, q, (r, r, r)), 0.020)
        return d
    b.dur("Laine", forme(laine, (-0.24, 0.16, -0.28), (0.24, 0.52, 0.25), 1250, 1, 0.0100, 0.08))
    def tete(p):
        d = sd_ellipsoid(p, c, (0.092, 0.098, 0.096)); return smin(d, sd_ellipsoid(p, (0, 0.408, 0.292), (0.058, 0.052, 0.050)), 0.045)
    b.dur("Tete", forme(tete, (-0.13, 0.31, 0.09), (0.13, 0.56, 0.36), 480, 2), bille((0.016, 0.0095, 0.009), (0, 0.428, 0.3405), H("#7A5A66")))
    def houppe(p):
        d = np.full(len(p), 9.0, F32)
        for q, r in (((0, 0.540, 0.196), 0.058), ((0.052, 0.522, 0.182), 0.044), ((-0.052, 0.522, 0.182), 0.044), ((0, 0.520, 0.146), 0.050), ((0, 0.528, 0.240), 0.038)): d = smin(d, sd_ellipsoid(p, q, (r, r, r)), 0.014)
        return d
    b.dur("Tete", forme(houppe, (-0.12, 0.44, 0.07), (0.12, 0.62, 0.30), 420, 1, 0.0075)); b.dur("Yeux", *[oeil(0.052 * s, 0.456, 0.296, 0.0195, (0.42, 0.02, 1), 1.2) for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): e = oreille((0.086 * s, 0.474, 0.186), (0.176 * s, 0.440, 0.176), 0.030, 2.4, "ronde", True, 200); e.uv2[e.uv2[:, 0] == 1, 0] = 2; b.dur(n, e)
    b.dur("Queue1", forme(lambda p: sd_ellipsoid(p, (0, 0.336, -0.214), (0.040, 0.044, 0.040)), (-0.07, 0.26, -0.28), (0.07, 0.40, -0.14), 160, 1, 0.0070)); return b


def poule():
    c = (0, 0.300, 0.080); o = [("Racine", None, (0, 0.150, 0)), ("Tete", "Racine", (0, 0.235, 0.060)), ("Yeux", "Tete", (0, 0.305, 0.115)), ("PatteAvG", "Racine", (0.040, 0.090, 0.004)), ("PatteAvD", "Racine", (-0.040, 0.090, 0.004)), ("Queue1", "Racine", (0, 0.190, -0.100)), ("Queue2", "Queue1", (0, 0.230, -0.140)), ("AileG", "Racine", (0.084, 0.190, 0.020)), ("AileD", "Racine", (-0.084, 0.190, 0.020))]; b = Bete("poule", o, dict(genre="f", deux=1))
    def corps(p):
        d = sd_ellipsoid(p, (0, 0.158, -0.010), (0.098, 0.090, 0.122)); d = smin(d, sd_capsule(p, (0, 0.200, 0.050), (0, 0.262, 0.074), 0.062, 0.046), 0.05); return smin(d, sd_ellipsoid(p, (0, 0.205, -0.112), (0.044, 0.050, 0.060)), 0.05)
    b.souple(forme(corps, (-0.13, 0.05, -0.20), (0.13, 0.32, 0.15), 620, lambda v, n: ou(0.092 - np.linalg.norm(v - [0, 0.120, 0.075], axis=1), (-0.55 - n[:, 1]) * 0.06)), {"Racine": ((0, 0.150, -0.08), (0, 0.170, 0.03), 0.09), "Tete": ((0, 0.250, 0.068), (0, 0.300, 0.078), 0.030)}, 4.0)
    m = forme(lambda p: sd_ellipsoid(p, c, (0.058, 0.056, 0.058)), (-0.08, 0.22, 0.0), (0.08, 0.38, 0.16), 260, 1); bec = lathe([(0.0, 0.0), (0.0165, 0.0), (0.011, 0.018), (0.0, 0.034)], 10, "objet", H("#F5A83C")); bec.transform(T(0, 0.291, 0.128) @ Rx(80)); bec.c[:, 3] = 1; ms = [m, zone(bec, 0)]
    for y, z, r in ((0.360, 0.104, 0.017), (0.370, 0.080, 0.021), (0.362, 0.055, 0.017)): ms.append(zone(bille((0.0085, r, r * 0.92), (0, y, z), (1, 1, 1)), 3))
    for s in (1, -1): ms.append(zone(bille((0.0085, 0.0155, 0.0085), (0.011 * s, 0.262, 0.132), (1, 1, 1), seg=9, rings=6), 3)); ms.append(bille((0.0105, 0.0070, 0.0040), (0.041 * s, 0.288, 0.115), H("#FFB0BE"), seg=8, rings=5))
    b.dur("Tete", *ms); b.dur("Yeux", *[oeil(0.034 * s, 0.308, 0.121, 0.0122, (0.62, 0.02, 1), 1.18) for s in (1, -1)])
    for s, n in ((1, "PatteAvG"), (-1, "PatteAvD")):
        leg = [sweep([(0.040 * s, 0.094, 0.004), (0.041 * s, 0.012, 0.006)], 0.0072, 7, "objet", H("#F5A83C"))] + [sweep([(0.041 * s, 0.010, 0.004), (0.041 * s + dx, 0.006, 0.004 + dz)], [0.0072, 0.0052], 6, "objet", H("#F5A83C")) for dx, dz in ((0, 0.040), (0.022, 0.030), (-0.022, 0.030), (0, -0.020))]
        for q in leg: q.c[:, 3] = 0.92; zone(q, 0)
        b.dur(n, leg)
    for s, n in ((1, "AileG"), (-1, "AileD")):
        def aile(p, s=s): return smin(sd_ellipsoid(p, (0.093 * s, 0.176, -0.004), (0.020, 0.046, 0.062)), sd_ellipsoid(p, (0.092 * s, 0.158, -0.062), (0.014, 0.026, 0.034)), 0.02)
        b.dur(n, forme(aile, (min(0.06 * s, 0.13 * s), 0.10, -0.13), (max(0.06 * s, 0.13 * s), 0.25, 0.09), 110, 1, 0.0058, 0.02))
    for a, l in ((0, 0.115), (24, 0.100), (-24, 0.100), (46, 0.078), (-46, 0.078)):
        r = np.radians(a); tip = np.array([np.sin(r) * l * 0.55, 0.190 + np.cos(r) * l, -0.120 - 0.055 * np.cos(r)]); f = forme(lambda p, tip=tip: sd_tube(p * P(1, 1, 1), [(0, 0.192, -0.105), tuple((np.array([0, 0.192, -0.105]) + tip) / 2 + [0, 0, -0.012]), tuple(tip)], [0.016, 0.019, 0.013], 7), (-0.10, 0.15, -0.22), (0.10, 0.33, -0.07), 64, 1 if a else 2, 0.0068, 0.0); b.dur("Queue1", f)
    return b


def poussin():
    o = [("Racine", None, (0, 0.070, 0)), ("Tete", "Racine", (0, 0.105, 0.020)), ("Yeux", "Tete", (0, 0.142, 0.064)), ("PatteAvG", "Racine", (0.022, 0.036, 0)), ("PatteAvD", "Racine", (-0.022, 0.036, 0)), ("AileG", "Racine", (0.050, 0.080, 0)), ("AileD", "Racine", (-0.050, 0.080, 0))]; b = Bete("poussin", o, dict(genre="m", deux=1))
    b.dur("Racine", forme(lambda p: sd_ellipsoid(p, (0, 0.074, -0.004), (0.054, 0.050, 0.060)), (-0.08, 0.01, -0.09), (0.08, 0.14, 0.08), 200, 1)); bec = lathe([(0.0, 0.0), (0.0105, 0.0), (0.006, 0.011), (0.0, 0.019)], 8, "objet", H("#F5A83C")); bec.transform(T(0, 0.134, 0.068) @ Rx(84)); bec.c[:, 3] = 1
    b.dur("Tete", forme(lambda p: sd_ellipsoid(p, (0, 0.142, 0.022), (0.047, 0.045, 0.046)), (-0.07, 0.08, -0.05), (0.07, 0.21, 0.10), 200, 1), zone(bec, 0), zone(bille((0.006, 0.014, 0.006), (0, 0.190, 0.016), (1, 1, 1), seg=7, rings=5), 1)); b.dur("Yeux", *[oeil(0.026 * s, 0.146, 0.057, 0.0098, (0.55, 0.02, 1), 1.15) for s in (1, -1)])
    for s, n in ((1, "PatteAvG"), (-1, "PatteAvD")): q = sweep([(0.022 * s, 0.036, 0), (0.022 * s, 0.005, 0.002), (0.022 * s, 0.004, 0.022)], 0.0050, 6, "objet", H("#F5A83C")); q.c[:, 3] = 0.95; b.dur(n, zone(q, 0))
    for s, n in ((1, "AileG"), (-1, "AileD")): b.dur(n, zone(bille((0.012, 0.022, 0.030), (0.052 * s, 0.078, -0.006), (1, 1, 1)), 1))
    return b


FERME = ("poule", "poussin", "mouton")
BETES = {"chiot": chiot, "chaton": chaton, "lapin": lapin, "dragonnet": dragonnet, "nuageon": nuageon, "baleineau": baleineau, "poule": poule, "poussin": poussin, "mouton": mouton}


def main(only=()):
    p = os.path.join(ROOT, "data", "betes_points.json"); pts = json.load(open(p)) if os.path.exists(p) else {}
    for n, fn in BETES.items():
        if only and n not in only: continue
        global LEGER
        LEGER = n in FERME; pts[n] = fn().ecrire()
    json.dump({n: pts[n] for n in BETES if n in pts}, open(p, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:])
