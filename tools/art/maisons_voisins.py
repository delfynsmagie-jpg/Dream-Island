"""Maisons des villageois (une par personnage, chacune sous son chapeau) et magasin de vehicules.

Usage : python tools/art/maisons_voisins.py [noms]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403

RX, RZ, HM = 1.98, 1.68, 2.02


def dessous(rx, rz, r0, r1, y0, y1, zone=1, k=0.84):
    """Dessous d'un bord de chapeau, un peu plus sombre."""
    m = La([(r0, y0), ((r0 + r1) / 2, (y0 + y1) / 2 - 0.02), (r1, y1)], 0, 0, 0, zone, seg=34, rx=rx, rz=rz); m.c[:, :3] *= k; return m


def visiere(rx, rz, y, prof=0.95, w=0.95, tombe=0.30, zone=3):
    """Visiere de casquette, au-dessus de la porte."""
    n, r = 17, 7; V = []
    for i in range(r):
        t = i / (r - 1)
        for j in range(n):
            a = (j / (n - 1) * 2 - 1) * w; e = np.cos(a / w * PI / 2) ** 0.5; V.append((np.sin(a) * (rx + prof * t * e * 0.55), y - tombe * t * t - 0.10 * (a / w) ** 2, np.cos(a) * rz + prof * t * e))
    m = Mesh(V, grid_faces(r, n)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(zone, None)); d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.v = d.v - np.array([0, 0.05, 0], d.v.dtype); d.c[:, :3] *= 0.8; return [z2(m, zone), z2(d, zone)]


def fleurette(x, y, z, c, s=0.12, ry=0):
    ms = [Sp(s * 0.55, s * 0.55, s * 0.22, np.cos(k * 1.2566) * s * 0.75, np.sin(k * 1.2566) * s * 0.75, 0, 0, H(c), 8, 5) for k in range(5)] + [Sp(s * 0.42, s * 0.42, s * 0.30, 0, 0, s * 0.10, 0, H("#FFD35C"), 8, 5)]
    return incline(ms, T(x, y, z) @ Ry(ry))


def toit(kind):
    rx, rz = RX, RZ
    if kind == "bonnet":                                                       # bonnet de laine a pompon
        hat = [dome(rx * 1.16, rz * 1.18, 1.62, 0.18, e=2.2, f=0.030, seg=48), La([(0.98, -0.20), (1.20, -0.18), (1.25, 0.02), (1.20, 0.26), (1.02, 0.28)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)] + [Sp(0.30, 0.29, 0.30, 0.02, 1.96, 0, 3, None, 14, 10)] + [Sp(0.13, 0.13, 0.13, 0.02 + np.cos(k * 2.4) * 0.22 * np.sin(k * 0.55 + 0.4), 1.96 + np.cos(k * 0.55 + 0.4) * 0.22, np.sin(k * 2.4) * 0.22 * np.sin(k * 0.55 + 0.4), 3, None, 7, 5) for k in range(14)]
        return hat, T(0.08, HM, 0) @ Rz(-5)
    if kind == "champignon":                                                   # chapeau de champignon a pois
        hat = [dome(rx * 1.42, rz * 1.46, 1.34, 0.12, e=2.3, seg=40), dessous(rx, rz, 0.96, 1.43, 0.02, 0.13, 0, 1.0)]
        for x, z, s in ((0.0, 0.62, 0.34), (-0.62, 0.35, 0.26), (0.60, 0.30, 0.28), (0.18, -0.10, 0.30), (-0.40, -0.45, 0.30), (0.62, -0.40, 0.24), (-0.86, -0.10, 0.20), (0.88, -0.02, 0.18), (-0.30, 0.84, 0.18), (0.40, 0.80, 0.20)):
            r = np.hypot(x, z); y = 0.12 + 1.34 * max(0.0, 1 - r ** 2.3) ** (1 / 2.3); hat.append(Sp(s, 0.075, s * 0.96, x * rx * 1.42, y - 0.005, z * rz * 1.46, 0, CREAM, 14, 7))
        return hat, T(-0.05, HM + 0.02, 0) @ Rz(4)
    if kind == "nuage":                                                        # un nuage pose sur les murs
        r = np.random.default_rng(4); hat = [dome(rx * 1.10, rz * 1.12, 0.95, 0.10, e=2.4, seg=32)]
        for i in range(30):
            a = i * 2.39996; k = np.sqrt((i + 0.5) / 30) * 1.02; s = r.uniform(0.46, 0.66) * (1.12 - 0.35 * k); hat.append(Sp(s, s * 0.78, s * 0.95, np.sin(a) * rx * k, 0.18 + 1.02 * (1 - k ** 2.2), np.cos(a) * rz * k, 1, None, 13, 9))
        return hat, T(0, HM + 0.02, 0)
    if kind == "melon":                                                        # chapeau melon et sa plume
        hat = [dome(rx * 1.02, rz * 1.04, 1.36, 0.08, e=2.7, seg=36), La([(0.94, 0.02), (1.20, -0.06), (1.40, 0.02), (1.46, 0.16), (1.40, 0.20), (1.20, 0.08), (0.94, 0.12)], 0, 0, 0, 1, seg=40, rx=rx, rz=rz * 1.02), ruban(rx * 1.02, rz * 1.04, 0.12, 0.30, 3)]
        hat += incline([Ex([(0, 0), (0.10, 0.22), (0.12, 0.55), (0.04, 0.86), (-0.06, 0.92), (-0.12, 0.60), (-0.10, 0.25)], 0.03, 0, 0, 0, 3, bevel=0.01)], T(rx * 0.99, 0.30, 0.45) @ Ry(70) @ Rz(-20))
        return hat, T(-0.06, HM + 0.02, 0) @ Rz(5)
    if kind == "casquette":                                                    # casquette de marin d'eau douce
        hat = [dome(rx * 1.12, rz * 1.14, 0.86, 0.26, e=2.8, seg=36), La([(0.99, -0.16), (1.05, -0.12), (1.06, 0.22), (1.13, 0.30)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02), Sp(0.11, 0.07, 0.11, 0, 1.13, 0, 3, None, 10, 6)] + visiere(rx * 1.02, rz * 1.04, 0.02, 0.92, 0.92, 0.26)
        hat += incline([La([(0, -0.03), (0.17, -0.03), (0.17, 0.03), (0, 0.03)], 0, 0, 0, 0, GOLD, 16)], T(0, 0.10, rz * 1.09) @ Rx(90))
        return hat, T(0.05, HM + 0.04, 0) @ Rz(-4)
    if kind == "feuille":                                                      # grandes feuilles qui se chevauchent
        hat = [dome(rx * 1.04, rz * 1.06, 0.92, 0.10, e=2.0, seg=32)]
        for row, (n, r0, y0, tilt, s) in enumerate(((13, 0.92, 0.18, 24, 1.05), (10, 0.62, 0.62, 34, 0.98), (7, 0.30, 0.98, 48, 0.86))):
            for i in range(n):
                a = (i + 0.5 * (row % 2)) / n * 2 * PI; pts = [(0, 0.10 * s), (0.24 * s, -0.12 * s), (0.33 * s, -0.48 * s), (0.18 * s, -0.86 * s), (0, -1.05 * s), (-0.18 * s, -0.86 * s), (-0.33 * s, -0.48 * s), (-0.24 * s, -0.12 * s)]
                lf = Ex(pts, 0.05, 0, 0, 0, 1 if (i + row) % 3 else 3, bevel=0.015); lf.c[:, :3] *= 0.90 + 0.05 * (i % 3); lf.transform(T(np.sin(a) * rx * r0, y0 + 0.16, np.cos(a) * rz * r0) @ Ry(np.degrees(a)) @ Rx(-tilt)); hat.append(lf)
        hat += [Tu([(0, 1.10, 0), (0.02, 1.34, 0.02), (0.14, 1.52, 0.02)], [0.07, 0.045], 0, H("#7A9A5A"), seg=8, n=6), Sp(0.10, 0.12, 0.10, 0.18, 1.50, 0.03, 0, H("#E9A23C"), 9, 7)]
        return hat, T(0, HM + 0.02, 0)
    if kind == "haut_de_forme":                                                # haut-de-forme de grande dame
        hat = [La([(0.90, 0.02), (0.86, 0.60), (0.90, 1.20), (0.96, 1.62), (0.92, 1.72), (0.0, 1.76)], 0, 0, 0, 1, seg=40, rx=rx, rz=rz * 1.02), La([(0.86, 0.10), (1.16, 0.04), (1.40, 0.14), (1.48, 0.30), (1.42, 0.32), (1.18, 0.14), (0.88, 0.20)], 0, 0, 0, 1, seg=40, rx=rx, rz=rz * 1.02), ruban(rx * 0.885, rz * 0.90, 0.18, 0.36, 3)]
        hat += fleurette(rx * 0.66, 0.44, rz * 0.78, "#FFFFFF", 0.26, 40) + fleurette(rx * 0.86, 0.36, rz * 0.48, "#FFE3EC", 0.20, 62)
        return hat, T(0.05, HM, 0) @ Rz(-5)
    if kind == "casque_lune":                                                  # bonnet de nuit et croissant de lune
        hat = [dome(rx * 1.14, rz * 1.16, 1.30, 0.16, e=2.2, seg=40), La([(0.98, -0.16), (1.17, -0.12), (1.20, 0.06), (1.15, 0.22), (1.0, 0.24)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)]
        for a, y, s in ((-0.5, 0.62, 0.10), (0.35, 0.86, 0.13), (0.95, 0.55, 0.09), (-1.2, 0.80, 0.11), (2.0, 0.70, 0.12), (3.1, 0.62, 0.10), (-2.3, 0.90, 0.10)):
            k = (1 - ((y - 0.16) / 1.30) ** 2.2) ** (1 / 2.2); st = Ex([(np.sin(i * PI / 5) * (s if i % 2 == 0 else s * 0.45), np.cos(i * PI / 5) * (s if i % 2 == 0 else s * 0.45)) for i in range(10)], 0.03, 0, 0, 0, 0, H("#FFE8A0"), bevel=0.004); st.c[:, :3] = H("#FFE8A0"); st.uv2[:, 1] = 0.8; st.transform(T(np.sin(a) * rx * 1.15 * k, y, np.cos(a) * rz * 1.17 * k) @ Ry(np.degrees(a)) @ Rx(-38)); hat.append(st)
        q = np.linspace(-2.2, 2.2, 15); P = [(np.cos(t) * 0.44, np.sin(t) * 0.44) for t in q] + [(np.cos(t) * 0.36 + 0.17, np.sin(t) * 0.36) for t in q[::-1]]; m = Ex(P, 0.12, 0, 0, 0, 0, H("#FFE8A0"), bevel=0.02); m.uv2[:, 1] = 0.6; m.transform(T(0, 1.82, 0) @ Ry(0) @ Rz(160)); hat.append(m); hat.append(Tu([(0, 1.40, 0), (0, 1.52, 0)], 0.05, 3, None, 8, n=2))
        return hat, T(-0.04, HM, 0) @ Rz(4)
    if kind == "beret":                                                        # beret de peintre, une tache de couleur dessus
        hat = [dome(rx * 1.34, rz * 1.38, 0.80, 0.24, e=2.9, seg=44), dessous(rx, rz, 0.92, 1.35, 0.00, 0.25, 1, 0.82), La([(0.98, -0.18), (1.05, -0.14), (1.06, 0.06), (0.99, 0.10)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02), Tu([(0, 1.00, 0), (0.03, 1.18, 0), (0.12, 1.32, 0.02)], [0.085, 0.055], 1, None, 8, n=6)]
        for x, z, r, c in ((0.62, 0.55, 0.30, "#FFD43B"), (0.95, 0.30, 0.17, "#3BC9DB"), (0.30, 0.86, 0.15, "#F06595")):
            q = np.hypot(x / 1.34, z / 1.38); hat.append(Sp(r, 0.045, r * 0.9, x * rx, 0.24 + 0.80 * max(0.0, 1 - q ** 2.9) ** (1 / 2.9) + 0.004, z * rz, 0, H(c), 14, 6))
        return hat, T(0.10, HM + 0.02, 0) @ Rz(-9)
    if kind == "explorateur":                                                  # casquette de detective, deux visieres et un noeud
        hat = [dome(rx * 1.10, rz * 1.12, 1.18, 0.12, e=2.4, seg=42), ruban(rx * 1.08, rz * 1.10, 0.06, 0.22, 3)] + visiere(rx * 1.04, rz * 1.06, 0.06, 0.86, 0.86, 0.24, 1)
        dos = visiere(rx * 1.04, rz * 1.06, 0.06, 0.70, 0.86, 0.20, 1); hat += incline(dos, Ry(180))
        for s_ in (1, -1): hat += [Sp(0.30, 0.17, 0.10, s_ * 0.27, 1.40, 0, 3, None, 12, 8), Sp(0.30, 0.11, 0.62, s_ * rx * 1.02, 0.62, 0, 3, None, 12, 8)]
        hat.append(Sp(0.11, 0.11, 0.12, 0, 1.38, 0, 3, None, 9, 7)); return hat, T(-0.04, HM + 0.02, 0) @ Rz(4)
    if kind == "coquille":                                                     # une coquille et sa perle
        a = np.linspace(0, 2 * PI, 61); V_ = []
        for t in np.linspace(0, PI / 2 * 0.985, 11):
            r, k = np.cos(t) ** (2 / 1.9), np.sin(t) ** (2 / 1.9); rr = r * (1 + 0.075 * np.cos(a * 15) * (1 - k * 0.7)); V_.append(np.stack([np.sin(a) * rx * 1.30 * rr, np.full(61, 0.10 + 1.42 * k) + 0.10 * np.cos(a * 15) * (1 - k) ** 2, np.cos(a) * rz * 1.33 * rr], 1))
        m = Mesh(np.concatenate(V_), grid_faces(11, 61)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(col(1, None)); q = (np.cos(np.arctan2(m.v[:, 0] / rx, m.v[:, 2] / rz) * 15) + 1) / 2; m.c[:, :3] *= (0.84 + 0.16 * q)[:, None]
        hat = [z2(m, 1), dessous(rx, rz, 0.92, 1.28, 0.00, 0.10, 1, 0.80), Sp(0.27, 0.27, 0.27, 0, 1.68, 0, 0, H("#FFF6FA"), 16, 11), La([(0.0, 1.44), (0.34, 1.46), (0.38, 1.54), (0.24, 1.60), (0.0, 1.58)], 0, 0, 0, 3, seg=20)]
        return hat, T(0, HM + 0.02, 0) @ Rz(-3)
    if kind == "bandeau":                                                      # casque de planche a roulettes, bande et aerations
        hat = [dome(rx * 1.12, rz * 1.14, 1.34, 0.14, e=2.7, seg=44), La([(0.98, -0.16), (1.12, -0.12), (1.16, 0.04), (1.11, 0.20), (1.0, 0.22)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)]
        for x0 in (-0.62, 0.0, 0.62):
            for zz in (-1, 0, 1): hat.append(Sp(0.115, 0.035, 0.24, x0, 0.14 + 1.34 * max(0, 1 - (abs(x0) / (rx * 1.12)) ** 2.7 - (abs(zz) * 0.62 / (rz * 1.14)) ** 2.7) ** (1 / 2.7) + 0.004, zz * 0.62, 0, H("#33344A"), 12, 6))
        hat += incline([Ex([(-0.10, -0.30), (0.14, 0.05), (0.02, 0.05), (0.12, 0.32), (-0.16, -0.04), (-0.03, -0.04)], 0.05, 0, 0, 0, 0, H("#FFE38A"), bevel=0.008)], T(0, 0.62, rz * 1.115) @ Rx(-14))
        return hat, T(0.05, HM, 0) @ Rz(-4)
    if kind == "nuit":                                                         # bonnet a grandes oreilles, semé d'etoiles
        hat = [dome(rx * 1.12, rz * 1.14, 1.26, 0.14, e=2.2, seg=42), La([(0.98, -0.16), (1.13, -0.12), (1.17, 0.04), (1.12, 0.20), (1.0, 0.22)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)]
        for s_ in (1, -1):
            for q, zone, k, dz in (([(-0.46, 0), (0.46, 0), (0.30, 0.62), (0.10, 1.18), (0.0, 1.30), (-0.16, 0.90), (-0.38, 0.42)], 1, 1.0, 0), ([(-0.28, 0.10), (0.28, 0.10), (0.17, 0.60), (0.03, 0.98), (-0.12, 0.72), (-0.24, 0.38)], 3, 1.0, 0.09)):
                e = Ex([(x * s_, y) for x, y in (q if s_ > 0 else q[::-1])], 0.20 if zone == 1 else 0.06, 0, 0, dz, zone, bevel=0.05 if zone == 1 else 0.015); e.transform(T(s_ * rx * 0.62, 0.86, 0.10) @ Rz(-20 * s_) @ Ry(14 * s_)); hat.append(e)
        for a, y, s_ in ((-0.35, 0.66, 0.11), (0.42, 0.52, 0.09), (0.05, 0.98, 0.10), (-1.3, 0.70, 0.11), (1.35, 0.66, 0.10), (2.5, 0.72, 0.11), (-2.5, 0.60, 0.10)):
            k = max(0.05, 1 - ((y - 0.14) / 1.26) ** 2.2) ** (1 / 2.2); st = Ex([(np.sin(i * PI / 5) * (s_ if i % 2 == 0 else s_ * 0.45), np.cos(i * PI / 5) * (s_ if i % 2 == 0 else s_ * 0.45)) for i in range(10)], 0.03, 0, 0, 0, 0, H("#FFE8A0"), bevel=0.004); st.c[:, :3] = H("#FFE8A0"); st.uv2[:, 1] = 0.8; st.transform(T(np.sin(a) * rx * 1.13 * k, y, np.cos(a) * rz * 1.15 * k) @ Ry(np.degrees(a)) @ Rx(-38)); hat.append(st)
        return hat, T(0, HM, 0) @ Rz(3)
    if kind == "flamme":                                                       # une toque de flammes
        hat = [dome(rx * 1.10, rz * 1.12, 0.80, 0.10, e=2.4, seg=36), La([(0.98, -0.16), (1.12, -0.12), (1.16, 0.06), (1.10, 0.22), (1.0, 0.24)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)]
        r = np.random.default_rng(6)
        for n, k, y0, h_, q in ((11, 0.88, 0.22, 0.86, 0.34), (7, 0.52, 0.50, 1.15, 0.36), (3, 0.16, 0.66, 1.45, 0.36)):
            for i in range(n):
                a = (i + 0.35 * (n % 3)) / n * 2 * PI; h1 = h_ * r.uniform(0.85, 1.12); c0 = np.array([np.sin(a) * rx * k, y0, np.cos(a) * rz * k]); u = np.array([np.cos(a), 0, -np.sin(a)]) * r.uniform(-0.10, 0.10)
                hat.append(Tu([tuple(c0), tuple(c0 * [0.92, 1, 0.92] + [0, h1 * 0.45, 0] + u), tuple(c0 * [0.62, 1, 0.62] + [0, h1, 0] - u * 1.6)], [q, q * 0.72, 0.03], 1 if (i + n) % 2 else 3, None, 9, n=9))
        return hat, T(0, HM + 0.02, 0) @ Rz(-3)
    # paille : grand chapeau d'ete fleuri
    hat = [dome(rx * 0.98, rz * 1.00, 1.05, 0.10, e=2.5, seg=36), bord(rx * 0.94, rz * 0.96, 0.95, 0.08, 0.12, 0.055, 5, 0.20), ruban(rx * 0.985, rz * 1.005, 0.16, 0.28, 3)]
    hat += sum([fleurette(np.sin(a) * rx * 1.03, 0.32, np.cos(a) * rz * 1.05, c, 0.17, np.degrees(a)) for a, c in ((0.35, "#FFFFFF"), (0.62, "#FFB3CB"), (0.92, "#FFFFFF"))], [])
    return hat, T(0.05, HM + 0.02, 0) @ Rz(-4)


def chez(kind, seed):
    """Petite maison ronde : meme construction que les batiments, plus etroite."""
    def fn():
        ms = corps(RX, RZ, HM, fen=((-42, seed), (42, seed + 1)), cote=False, degs=(26, -26, 70, -70, 125, -125, 180), seed=seed, sur=0.24) + fenetre(-90, RX, RZ, 1.18, 0.30, False)
        hat, M = toit(kind); ms += coiffe(hat, RX, RZ, M) if kind not in ("nuage",) else incline(hat, M); ms += lanterne(0.86, 1.62, RZ + 0.26, 0.9)
        r = np.random.default_rng(seed)
        ms += incline(pot_fleuri(["#F58FA8", "#FFD35C", "#8F7EE6", "#FF9E7A"][seed % 4]), T(-1.30, 0, RZ + 0.36)) + incline(pot_fleuri(["#FFFFFF", "#8CC4F4", "#F7A5B8", "#FFD35C"][seed % 4], 0.14, 0.20), T(-1.66, 0, RZ + 0.10) @ Ry(r.uniform(0, 90)))
        return ms, dict(taille=[RX + 0.12, RZ + 0.12], lum=[[0.86, 1.62, RZ + 0.30]])
    return fn


def roue(r=0.42, c="#3A3550"):
    ms = [sweep(np.stack([np.sin(np.linspace(0, 2 * PI, 29)) * r, np.cos(np.linspace(0, 2 * PI, 29)) * r, np.zeros(29)], 1), 0.055, 8, color=H(c), caps=False)] + [Tu([(0, 0, 0), (np.sin(k * PI / 4) * r, np.cos(k * PI / 4) * r, 0)], 0.010, 0, H("#D9D6E2"), 5, n=2) for k in range(8)] + [Sp(0.07, 0.07, 0.06, 0, 0, 0, 0, H("#D9D6E2"), 9, 6)]
    return [m if m.uv2 is not None and len(m.uv2) == len(m.v) else z2(m) for m in ms]


def garage():
    """La Tortue pressee : casque de course en guise de toit, ligne d'arrivee et vitrine de roues."""
    rx, rz, h = 2.75, 2.10, 2.25; ms = corps(rx, rz, h, fen=((-36, 3), (36, 4)), sur=0.26)
    hat = [dome(rx * 1.12, rz * 1.15, 1.62, 0.16, e=2.5, seg=44), La([(0.98, -0.18), (1.13, -0.14), (1.17, 0.04), (1.12, 0.22), (1.0, 0.24)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02)]
    for x0 in (-0.30, 0.30):                                                    # deux bandes de course
        t = np.linspace(-1.36, 1.36, 21); k = 1.018; P = np.stack([np.full(21, x0), 0.16 + 1.62 * np.cos(t) ** (2 / 2.5) * k, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** (2 / 2.5) * rz * 1.15 * k], 1); hat.append(z2(sweep(P, 1.0, 4, color=col(3, None), caps=True, section=[(-0.13, -0.02), (0.13, -0.02), (0.13, 0.03), (-0.13, 0.03)]), 3))
    hat += visiere(rx * 1.04, rz * 1.08, 0.06, 0.80, 0.78, 0.22, 3); ms += coiffe(hat, rx, rz, T(0, h + 0.02, 0) @ Rz(-3))
    ms += enseigne(rx * 0.86, 1.95, rz * 0.72, lambda: [m.transform(Rz(0)) or m for m in roue(0.17, "#3A3550")])
    for i in range(12):                                                         # tapis a damier devant la porte
        for j in range(3): ms.append(B(0.14, 0.02, 0.14, -0.77 + i * 0.14, 0.012, rz + 0.34 + j * 0.14, 0, H("#FFFFFF") if (i + j) % 2 else H("#3A3550"), r=0.003))
    ms += [Tu([(-2.35, 0, rz + 0.42), (-2.35, 0.52, rz + 0.42), (-1.35, 0.52, rz + 0.42), (-1.35, 0, rz + 0.42)], 0.030, 0, H("#D9D6E2"), 7, n=16)] + incline(roue(0.36), T(-2.10, 0.40, rz + 0.44) @ Ry(78)) + incline(roue(0.36), T(-1.62, 0.40, rz + 0.44) @ Ry(78)) + incline(roue(0.30, "#E8683C"), T(rx * 0.72, 0.36, rz + 0.30) @ Rx(-14) @ Ry(12))
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30], [0, 1.6, rz + 1.0]])


V = {"caramel": ("bonnet", 3), "praline": ("champignon", 5), "nimbus": ("nuage", 6), "sorbier": ("melon", 7), "colvert": ("casquette", 8), "eucalypte": ("feuille", 9), "truffe": ("haut_de_forme", 10), "sirius": ("casque_lune", 11), "biscotte": ("paille", 12),
     "zephyr": ("beret", 13), "pepin": ("explorateur", 14), "ondine": ("coquille", 15), "safran": ("bandeau", 16), "bergamote": ("nuit", 17), "braise": ("flamme", 18)}
C = {
    "caramel": [["#E8803C", "#FFF1D6", "#FFFFFF"], ["#4C8FC4", "#FFF6E8", "#FFD35C"], ["#D9584F", "#FBEBD3", "#FFF1D6"]],
    "praline": [["#E5708A", "#FFF6EE", "#C9B8EE"], ["#8F7EE6", "#FFF3F6", "#FFD35C"], ["#6CC9AD", "#FFF6E8", "#F58FA8"]],
    "nimbus": [["#FFFFFF", "#E3EAFB", "#8FA3E8"], ["#FFE9F1", "#FFF6F8", "#C9A3D8"], ["#E6F2FF", "#FFF9EC", "#7FB7D8"]],
    "sorbier": [["#8C5A46", "#F4E6CC", "#E7A24E"], ["#5E5470", "#F6EBDD", "#C8553D"], ["#5E7F4E", "#F3EBD4", "#E9B44C"]],
    "colvert": [["#FBFBFF", "#D9ECE4", "#2F6F8F"], ["#F6E3B0", "#EAF3E2", "#3F9A7A"], ["#DCE6F4", "#FFF3DE", "#3E5C94"]],
    "eucalypte": [["#8FC08A", "#F1F4EA", "#6FA878"], ["#A9C6A0", "#EAF1F6", "#7FB7A6"], ["#C8B65A", "#F6F1DC", "#9DAE4A"]],
    "truffe": [["#7C5FC4", "#FBE4EE", "#F2A3C4"], ["#C75B8A", "#FFF3F0", "#FFD35C"], ["#3F3560", "#F6E9F6", "#E68AB0"]],
    "sirius": [["#39426B", "#DDE4F4", "#8FB7E8"], ["#4A3F6B", "#EDE8F6", "#C9B8EE"], ["#2F5A6B", "#E4EFF2", "#9FD6D8"]],
    "biscotte": [["#EBCB86", "#FFF6E2", "#E8806A"], ["#F0D9A0", "#EAF3E2", "#7FA7D8"], ["#DDB56A", "#FCE9DC", "#8FB36A"]],
    "zephyr": [["#3E4560", "#F4F1FA", "#7A66F2"], ["#7A66F2", "#FFF6E8", "#FFD43B"], ["#F06595", "#F1F4FF", "#3BC9DB"]],
    "pepin": [["#B98452", "#FFF0C4", "#7A4E30"], ["#D9A23E", "#FFF8E6", "#8A5A3A"], ["#6F8F6A", "#FFF1D0", "#C9803E"]],
    "ondine": [["#FF9FBE", "#FFF1F6", "#A94FD0"], ["#8FA6F2", "#FFF0F8", "#F0559A"], ["#C9A3F0", "#FFF6F0", "#FF8FB1"]],
    "safran": [["#F0803E", "#FFF3E0", "#2F3A5C"], ["#2F3A5C", "#FFEFD9", "#FFB24A"], ["#E8553E", "#F4F6FB", "#FFFFFF"]],
    "bergamote": [["#4B3F88", "#EFE6FA", "#C27AE0"], ["#2F2A5C", "#F6E9F6", "#F3B3D2"], ["#7A55C8", "#F1EEFB", "#FFD0E8"]],
    "braise": [["#F0503E", "#FFF0D6", "#FFB84A"], ["#F2703E", "#FFE9DC", "#FFE45C"], ["#C23B7A", "#FFF3E0", "#FF9A3C"]],
    "garage": [["#E8683C", "#FFF3DE", "#FFFFFF"], ["#3F7FC4", "#F2F6FB", "#FFD35C"], ["#4FA38B", "#FFF6E2", "#FFF0A8"]],
}
b.LISTE.clear(); b.LISTE.update({"chez_" + k: chez(*v) for k, v in V.items()}); b.LISTE["garage"] = garage
b.COULEURS.update({("chez_" + k if k in V else k): c for k, c in C.items()})
b.OMBRES.update({"chez_" + k: (2.2, 1.9, 2.0, 1.4, 0.5) for k in V}); b.OMBRES["garage"] = (3.05, 2.4, 2.25, 1.7, 0.4)

if __name__ == "__main__":
    b.main(sys.argv[1:] or list(b.LISTE))
