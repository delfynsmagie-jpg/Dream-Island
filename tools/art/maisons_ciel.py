"""Le magasin des nuages et les maisons de ceux d'en haut, quand ils acceptent de descendre vivre sur l'ile.

Usage : python tools/art/maisons_ciel.py [noms]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
import maisons_voisins as mv  # noqa: E402
from maisons_voisins import *  # noqa: E402,F403
from maisons_voisins import dessous, visiere, RX, RZ, HM  # noqa: E402
import nuages_decor as N_  # noqa: E402

_toit = mv.toit
ARC, OR = N_.ARC, N_.OR


def nue(boules, h, tris, zone=1, k=0.22):
    """Un nuage dans la matiere des batiments."""
    m = N_.coton(boules, h, tris, k, None, "objet"); n = len(m.v); m.uv = np.zeros((n, 2), np.float32); m.uv2 = np.zeros((n, 2), np.float32); m.uv2[:, 0] = zone; y = m.v[:, 1]; t = np.clip((y - y.min()) / (y.max() - y.min()), 0, 1); m.c[:, :3] = mixc(H("#D9CCF2"), WHITE, 0.25 + 0.75 * t); return m


def etoile(R, x, y, z, ry=0, c=OR, e=0.05, glow=0.8): return St(R, 0, 0, 0, 0, c, e, M=T(x, y, z) @ Ry(ry), glow=glow)


def toit_ciel(kind):
    rx, rz = RX, RZ
    if kind == "hennin":                                                       # un hennin de conte, son ruban et son voile
        prof = [(1.06, -0.12), (1.12, 0.04), (0.99, 0.34), (0.74, 0.92), (0.50, 1.56), (0.27, 2.22), (0.08, 2.78), (0.0, 2.90)]; fin = [(float(np.interp(y, [p[1] for p in prof], [p[0] for p in prof])), float(y)) for y in np.concatenate([[-0.12, 0.04], np.linspace(0.22, 2.78, 21), [2.90]])]; hat = [La(fin, 0, 0, 0, 1, seg=36, rx=rx, rz=rz * 1.02), La([(0.98, -0.18), (1.13, -0.14), (1.18, 0.02), (1.13, 0.18), (1.02, 0.20)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)]
        t = np.linspace(0.05, 0.97, 60); r = np.interp(0.10 + t * 2.62, [p[1] for p in prof], [p[0] for p in prof]) + 0.018; a = t * 2 * PI * 3.1; hat.append(Tu(np.stack([np.sin(a) * r * rx, 0.10 + t * 2.62, np.cos(a) * r * rz * 1.02], 1), np.linspace(0.085, 0.035, 60), 0, OR, 7, n=110))
        P = np.array(bezier([(0, 2.80, 0), (-0.75, 2.50, -0.30), (-1.75, 1.60, -0.75), (-2.05, 0.35, -1.05)], 14))
        for s in (1, -1):
            V_ = [tuple(p + np.array([0, 0, 1]) * d * (0.10 + 0.55 * i / 13) + np.array([0.02 * s, 0.05 * np.sin(i * 1.1 + d * 2), 0])) for i, p in enumerate(P) for d in (-1, -0.33, 0.33, 1)]; m = Mesh(V_, grid_faces(14, 4)); m.recompute_normals()
            if (m.n[:, 0].mean() * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(col(3, None)); hat.append(z2(m, 3))
        hat.append(etoile(0.26, 0, 3.02, 0, 0, OR, 0.09)); return hat, T(0.04, HM + 0.02, 0) @ Rz(-4)
    if kind == "turban":                                                       # un turban de nuit, une pierre d'etoile, et la longue-vue qui depasse
        hat = [dome(rx * 1.02, rz * 1.04, 1.30, 0.30, e=2.2, seg=40)]
        for i, (y, k, q) in enumerate(((0.10, 1.10, 0.30), (0.52, 1.03, 0.27), (0.90, 0.86, 0.24))): a = np.linspace(0, 2 * PI, 49); hat.append(Tu(np.stack([np.sin(a) * rx * k * 0.94, y + 0.10 * np.sin(a * 2 + i * 1.7), np.cos(a) * rz * k * 0.94], 1), q, 1 if i % 2 == 0 else 3, None, 9, n=48, caps=False))
        hat += [Sp(0.24, 0.28, 0.13, 0, 0.74, rz * 1.12, 0, H("#BFE6FF"), 14, 10, glow=0.8), La([(0.27, -0.03), (0.33, 0), (0.27, 0.03)], 0, 0.74, rz * 1.10, 0, OR, 20, M=Rx(90))]
        for a, y, s in ((-0.75, 1.20, 0.11), (0.62, 1.34, 0.13), (1.6, 1.16, 0.10), (-1.9, 1.24, 0.12), (2.8, 1.30, 0.11)):
            k = max(0.05, 1 - ((y - 0.30) / 1.30) ** 2.2) ** (1 / 2.2); hat.append(St(s, 0, 0, 0, 0, H("#FFE8A0"), 0.03, M=T(np.sin(a) * rx * 1.05 * k, y, np.cos(a) * rz * 1.07 * k) @ Ry(np.degrees(a)) @ Rx(-38), glow=0.9))
        hat += incline([Cy(0.16, 0.19, 0.95, 0, 0, 0, 0, H("#C9B8EE"), 14), Cy(0.13, 0.15, 0.50, 0, -0.42, 0, 0, OR, 14), La([(0, 0), (0.15, 0), (0, 0.02)], 0, 0.945, 0, 0, H("#BFE6FF"), 16, glow=0.6)], T(0.22, 1.52, 0.05) @ Rz(-32) @ Rx(18)); return hat, T(-0.04, HM + 0.02, 0) @ Rz(3)
    if kind == "diademe":                                                      # une couronne d'or, et des plumes de feu derriere
        a = np.linspace(0, 2 * PI, 61); hat = [dome(rx * 1.02, rz * 1.04, 0.95, 0.10, e=2.4, seg=36)]
        for s in (1, -1):
            V_ = [(np.sin(q) * rx * (1.12 + 0.02 * s), -0.06 if j == 0 else 0.42 + 0.34 * abs(np.cos(q * 4.5)) ** 0.7, np.cos(q) * rz * (1.14 + 0.02 * s)) for j in (0, 1) for q in a]; m = Mesh(V_, grid_faces(2, 61)); m.recompute_normals()
            if (np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1).mean() * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(np.array(OR)); hat.append(z2(m, 0))
        hat += [Sp(0.09, 0.09, 0.09, np.sin(q) * rx * 1.14, 0.80, np.cos(q) * rz * 1.16, 0, H("#FFF3C0"), 9, 7, glow=0.7) for q in np.arange(9) * 2 * PI / 9] + [Sp(0.15, 0.18, 0.08, 0, 0.24, rz * 1.17, 3, None, 12, 9)]
        for i, q in enumerate(np.linspace(-1.05, 1.05, 7)):
            L = 1.95 - 0.55 * abs(q); c = [H("#FF8A4C"), H("#FFB84A"), H("#FF6A6A")][i % 3]; P = [(0, 0), (0.16, L * 0.30), (0.25, L * 0.62), (0.15, L * 0.90), (0, L), (-0.15, L * 0.90), (-0.25, L * 0.62), (-0.16, L * 0.30)]
            hat += incline([Ex(P, 0.06, 0, 0, 0, 0, c, 0.02), Sp(0.11, 0.15, 0.05, 0, L * 0.72, 0.03, 0, H("#FFF0B0"), 10, 8, glow=0.6)], T(np.sin(q) * 0.75, 0.80, -0.55 - 0.25 * np.cos(q)) @ Rz(-np.degrees(q) * 0.75) @ Rx(-14))
        return hat, T(0, HM + 0.04, 0) @ Rz(-3)
    if kind == "nuees":                                                        # un gros nuage, deux cornes, et un petit arc-en-ciel
        r = np.random.default_rng(5); bo = [(0, 0.62, 0, rx * 0.95, 0.72, rz * 0.95)]
        for i in range(15): q = i * 2.399; k = np.sqrt((i + 0.6) / 15); s = r.uniform(0.44, 0.60) * (1.12 - 0.30 * k); bo.append((np.sin(q) * rx * 0.98 * k, 0.28 + 1.0 * (1 - k ** 2.0), np.cos(q) * rz * 1.0 * k, s * 1.12, s * 0.86, s * 1.05))
        hat = [dome(rx * 0.98, rz * 1.00, 0.55, 0.02, e=2.4, seg=30), nue(bo, 0.085, 1900, 1, 0.26)]
        for s in (1, -1): hat.append(Tu([(s * 0.62, 1.05, 0.10), (s * 0.86, 1.62, 0.02), (s * 1.28, 2.02, -0.18), (s * 1.62, 2.02, -0.42)], [0.21, 0.18, 0.12, 0.03], 3, None, 10, n=18)); hat.append(Tu([(s * 0.92, 1.70, -0.01), (s * 0.98, 2.02, 0.06), (s * 0.92, 2.24, 0.16)], [0.10, 0.07, 0.02], 3, None, 8, n=8))
        for i, q in enumerate((0.66, 0.57, 0.48, 0.39)): hat.append(Tu([(np.cos(a) * q, 1.38 + np.sin(a) * q * 1.12, 0.05) for a in np.linspace(PI, 0, 13)], 0.052, 0, ARC[i * 2], 7, n=18, glow=0.15))
        return hat, T(0, HM + 0.02, 0)
    return _toit(kind)


mv.toit = toit_ciel


def etoffes():
    """Les Etoffes du Ciel : un gros nuage coiffe la boutique ; des rouleaux de tissu en depassent et font l'auvent."""
    rx, rz, h = 2.62, 2.12, 2.36; ms = corps(rx, rz, h, fen=((-37, 5), (37, 6)), sur=0.22, seed=8); r = np.random.default_rng(3); bo = [(0, 0.70, 0, rx * 0.95, 0.80, rz * 0.95)]
    for i in range(18): q = i * 2.399; k = np.sqrt((i + 0.6) / 18); s = r.uniform(0.54, 0.74) * (1.12 - 0.28 * k); bo.append((np.sin(q) * rx * 1.00 * k, 0.30 + 1.25 * (1 - k ** 2.0), np.cos(q) * rz * 1.02 * k, s * 1.15, s * 0.86, s * 1.05))
    hat = [dome(rx * 0.98, rz * 1.00, 0.60, 0.02, e=2.4, seg=30), nue(bo, 0.105, 2300, 1, 0.30)]
    # trois rouleaux de tissu plantes dans le nuage, et leur bande qui descend
    for x, y, c, L, t in ((-0.95, 1.50, ARC[0], 1.25, 14), (0.05, 1.95, ARC[4], 1.45, -4), (1.02, 1.45, ARC[2], 1.20, -18)):
        g = [Cy(0.20, 0.20, L, 0, -L / 2, 0, 0, c, 16), Cy(0.07, 0.07, L + 0.34, 0, -L / 2 - 0.17, 0, 0, OR, 10)]; hat += incline(g, T(x, y, 0.35) @ Rz(90 + t))
        P = np.array(bezier([(x, y + 0.20, 0.40), (x * 1.03, y + 0.34, 1.75), (x * 1.08, y - 0.30, rz * 1.42), (x * 1.10, 0.02, rz * 1.40)], 14)); w = L * 0.40
        for s in (1, -1):
            m = Mesh([tuple(p + np.array([d * w, 0.03 * np.sin(i * 0.9 + d), 0.012 * s])) for i, p in enumerate(P) for d in (-1, 0, 1)], grid_faces(14, 3)); m.recompute_normals()
            if (m.n[:, 2].mean() * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(np.array(c) * (1.0 if s > 0 else 0.82)); hat.append(z2(m, 0))
    hat.append(etoile(0.34, 0.0, 2.36, 0.20, 0, OR, 0.10)); ms += incline(hat, T(0, h + 0.02, 0))
    ms += enseigne(rx * 0.84, 1.95, rz * 0.74, lambda: [St(0.17, 0, 0, 0, 0, OR, 0.03, glow=0.5)]) + lanterne(-0.92, 1.66, rz + 0.26, 0.9) + lanterne(0.92, 1.66, rz + 0.26, 0.9)
    for x, z, y in ((-1.95, rz + 0.30, 0.30), (-1.45, rz + 0.52, 0.18), (1.80, rz + 0.40, 0.26)): ms.append(nue([(x + np.cos(q) * 0.18, y * 0.55, z + np.sin(q) * 0.14, 0.19, y * 0.55, 0.17) for q in np.arange(5) * 2 * PI / 5] + [(x, y * 0.8, z, 0.20, y * 0.62, 0.18)], 0.045, 150, 1, 0.08))
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.92, 1.62, rz + 0.30], [-0.92, 1.62, rz + 0.30], [0, 1.6, rz + 1.0]])


V2 = {"aurore": ("hennin", 21), "lyra": ("turban", 22), "cendre": ("diademe", 23), "azur": ("nuees", 24)}
C2 = {
    "aurore": [["#F9B8D4", "#FFF6FA", "#CBB6F5"], ["#C9B6F7", "#FFF9F0", "#FFC6DC"], ["#BFE6F7", "#FFF6FB", "#F7B6D0"]],
    "lyra": [["#3B3A7E", "#E4E2FA", "#6D66C8"], ["#2E4A7C", "#E6EEFA", "#5C8FD0"], ["#5A2F6E", "#F3E6F6", "#A763B8"]],
    "cendre": [["#F2694C", "#FFF1DC", "#FF9A5C"], ["#C8405A", "#FFF0E6", "#FFB057"], ["#8E3B6A", "#FFF1E8", "#F27A5C"]],
    "azur": [["#FFFFFF", "#DDEEFC", "#5FA8E8"], ["#EAF3FF", "#FFF9EC", "#58C2C8"], ["#FFF1F6", "#E6ECFF", "#8E86E8"]],
    "etoffes": [["#FFFFFF", "#FFF1F4", "#C9B6F7"]],
}
mv.b.LISTE.clear(); b.LISTE.update({"chez_" + k: mv.chez(*v) for k, v in V2.items()}); b.LISTE["etoffes"] = etoffes
b.COULEURS.update({("chez_" + k if k in V2 else k): c for k, c in C2.items()})
b.OMBRES.update({"chez_" + k: (2.2, 1.9, 2.0, 1.4, 0.5) for k in V2}); b.OMBRES["etoffes"] = (2.95, 2.45, 2.36, 1.9, 0.4)

if __name__ == "__main__":
    b.main(sys.argv[1:] or list(b.LISTE))
