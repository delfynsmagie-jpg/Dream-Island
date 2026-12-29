"""Ce que l'on rapporte de la mer : verre poli et plume de macareux, huit objets a fabriquer avec, quatre que l'on ne fait que gagner.

python3 tools/art/mer_objets.py            tout refaire (modeles et fiches)
python3 tools/art/mer_objets.py fiches     noms, recettes et textes seulement
Sorties : assets/models/mer_sac.glb, assets/models/meubles_mer.glb, data/objets.json, data/meubles.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, mfinish, cfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, rnd  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static, ellipsoid, lathe  # noqa: E402
from meubles import col, z2, mixc, foliage, blossom, leaf, round_poly, arch_poly  # noqa: E402
from nouveautes import ring  # noqa: E402
import mer as M9  # noqa: E402

LAITON = H("#E2B050"); LAITON_F = H("#B9852F"); ENCRE = H("#3B3850"); CORDE = H("#E9D3A6"); FLOTTE = H("#CDBBA4"); FLOTTE_F = H("#A8957F"); BEC = H("#FF9A4A")
VERT, BLEU, CLAIR = H("#7FD0B8"), H("#74B9E8"), H("#E4F5F2")


# --------------------------------------------------------------------------- dans le sac
def galet(rx, ry, rz, x, y, z, c, M=None, zone=0, glow=0.0, seg=14):
    """Un morceau de verre use par la mer : jamais tout a fait rond."""
    m = ellipsoid((rx, ry, rz), (0, 0, 0), seg, 8, color=col(zone, c)); n = 1 + 0.06 * np.sin(m.v[:, 0] / rx * 2.1 + x * 40) + 0.05 * np.sin(m.v[:, 2] / rz * 2.7 + z * 30); m.v[:, 0] *= n; m.v[:, 2] *= n
    m.recompute_normals(); m.smooth_normals_by_position() if hasattr(m, "smooth_normals_by_position") else None
    if zone == 0: k = np.clip((m.v[:, 1] / ry + 0.3) * 0.5, 0, 1)[:, None]; m.c[:, :3] = np.clip(np.asarray(col(0, c), float)[:3] * (0.86 + 0.26 * k), 0, 1)
    if M is not None: m.transform(M)
    return z2(m.translate(x, y, z), zone, glow)


def verre_poli():
    return [galet(0.092, 0.030, 0.066, -0.045, 0.030, 0.012, VERT, Ry(24)), galet(0.070, 0.027, 0.056, 0.075, 0.027, 0.042, BLEU, Ry(-32)), galet(0.058, 0.024, 0.045, 0.030, 0.070, -0.008, CLAIR, Rz(10) @ Ry(50)), galet(0.036, 0.018, 0.030, -0.010, 0.018, 0.100, H("#F6C9A8"), Ry(12))]


def plume(L=0.34, w=0.052, c=ENCRE, c2=WHITE, zone=0):
    """Une plume courbe : le tuyau, et deux barbes qui s'effilent."""
    t = np.linspace(0, 1, 15); ligne = np.stack([L * (t - 0.5), 0.020 + 0.075 * np.sin(t * PI) * 0.9, 0.022 * np.sin(t * PI)], 1); ms = [Tu([tuple(p) for p in ligne], [0.0060, 0.0050, 0.0016], 0, H("#F6EBDD"), 6, n=16)]
    larg = w * np.interp(t, [0, 0.20, 0.30, 0.62, 0.90, 1], [0.0, 0.05, 0.80, 1.0, 0.55, 0.02])
    for s in (1, -1):
        V, C = [], []
        for i in range(15):
            p = ligne[i]; e = p + np.array([-0.030 * (larg[i] / w), -0.010 * (larg[i] / w), s * larg[i]]); k = np.clip((t[i] - 0.52) * 5, 0, 1); a = np.asarray(c, float) * (1 - k) + np.asarray(c2, float) * k; b = a * 0.90 if k < 0.5 else a * 0.97
            V += [tuple(p + [0, 0.001, 0]), tuple(e)]; C += [a, b]
        f = [q for i in range(14) for q in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))]; f = [q if s < 0 else q[::-1] for q in f]
        m = Mesh_(V + V, f + [tuple(k + len(V) for k in q[::-1]) for q in f]); m.recompute_normals(); m.c[:, :3] = np.array(C + C); ms.append(z2(m))
    return ms


def Mesh_(V, F):
    from meshlib import Mesh
    return Mesh(np.array(V, float), np.array(F))


def plume_macareux():
    a = plume(); b = plume(0.25, 0.040)
    return [m.transform(Ry(18)) for m in a] + [m.transform(T(0.015, 0.0, 0.085) @ Ry(-26)) for m in b]


# --------------------------------------------------------------------------- a fabriquer
def lampe_verre():
    """Une boule de verres polis, posee sur un anneau de bois flotte. Allumee, elle fait des reflets de lagon."""
    ms = [ring(0.150, 0.034, 0.036, 0, FLOTTE, 22, seg=9), ring(0.118, 0.022, 0.082, 0, FLOTTE_F, 20, seg=7)]; c = np.array([0, 0.292, 0]); n = 46
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n; r = np.sqrt(1 - y * y); a = i * 2.39996; d = np.array([cos(a) * r, y, sin(a) * r])
        if y < -0.86: continue
        up = d; x = np.cross([0, 1, 0], up); x = x / max(np.linalg.norm(x), 1e-6) if abs(y) < 0.98 else np.array([1.0, 0, 0]); z = np.cross(x, up); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = x, up, z; M = M @ Ry(i * 47)
        zone = (1, 2, 3, 1, 3)[i % 5]; q = galet(0.041 + 0.008 * (i % 3), 0.020, 0.034 + 0.005 * (i % 2), 0, 0, 0, None, M, zone, 0.55, 10); ms.append(q.translate(*(c + d * 0.180)))
    ms.append(Sp(0.160, 0.160, 0.160, *c, 0, H("#F5FFF9"), 22, 14, glow=0.9)); ms += [Tu([(-0.05, 0.482, 0.0), (0, 0.505, 0.01), (0.055, 0.488, 0.0)], 0.013, 0, FLOTTE, 7, n=7)]
    return ms


def carillon_verre():
    """Un bois flotte plante droit, un autre en travers, et des larmes de verre au bout de leurs fils."""
    ms = [Sp(0.20, 0.10, 0.18, 0, 0.055, 0, 0, STONE, 14, 8), Sp(0.13, 0.075, 0.12, 0.15, 0.045, 0.07, 0, STONE_D, 11, 7), Sp(0.10, 0.06, 0.10, -0.14, 0.040, 0.08, 0, H("#D7D1E0"), 10, 6)]
    ms += [Tu([(-0.02, 0.05, -0.02), (0.03, 0.50, 0.01), (-0.02, 0.95, 0.0), (0.02, 1.32, 0.0)], [0.052, 0.046, 0.036, 0.024], 0, FLOTTE, 10, n=18), Tu([(-0.46, 1.10, 0.03), (-0.18, 1.18, 0.02), (0.16, 1.17, 0.0), (0.47, 1.24, -0.02)], [0.016, 0.030, 0.030, 0.014], 0, FLOTTE_F, 9, n=16)]
    for a in np.linspace(0, 2 * PI * 2.5, 2): pass
    ms += [Tu([(0.045 * cos(a) + 0.005, 1.165 + 0.0035 * a, 0.045 * sin(a)) for a in np.linspace(0, 5 * PI, 40)], 0.009, 0, CORDE, 5)]
    y_ = lambda x: np.interp(x, [-0.46, -0.18, 0.16, 0.47], [1.10, 1.18, 1.17, 1.24])
    for k, x in enumerate((-0.40, -0.28, -0.16, 0.13, 0.25, 0.37)):
        L = (0.30, 0.44, 0.34, 0.42, 0.52, 0.36)[k]; z = 0.035 - 0.05 * (x + 0.46) / 0.9 + 0.01; y1 = y_(x) - 0.015; ms.append(Tu([(x, y1, z), (x, y1 - L, z)], 0.0042, 0, CORDE, 5, n=2))
        for j, q in enumerate((0.42, 0.72, 1.0)): zone = (1, 3, 2)[(k + j) % 3]; r = 0.034 + 0.008 * j; ms.append(galet(r, r * 1.28, r * 0.62, x, y1 - L * q, z, None, Ry(20 * k + 35 * j), zone, 0.12, 12))
    return ms


def hublot():
    """Un vrai hublot : huit boulons, et la mer derriere."""
    ms = [ring(0.245, 0.040, 0, 2, None, 40, Rx(90), 10).translate(0, 0, 0.035), Ex(round_poly(0.232, 0.232, 40), 0.014, 0, 0, 0.012, 0, H("#BFE8F7"), 0.002)]
    y0 = -0.030; mer = [(cos(a) * 0.226, sin(a) * 0.226) for a in np.linspace(PI + 0.13, 2 * PI - 0.13, 24)]; vague = [(x, y0 + 0.012 * np.sin(x * 46)) for x in np.linspace(0.222, -0.222, 25)]
    ms.append(Ex(mer + vague, 0.012, 0, 0, 0.022, 1, None, 0.001)); mer2 = [(cos(a) * 0.224, sin(a) * 0.224) for a in np.linspace(PI + 0.55, 2 * PI - 0.55, 20)]; v2 = [(x, -0.112 + 0.010 * np.sin(x * 52 + 1)) for x in np.linspace(0.190, -0.190, 23)]
    ms.append(Ex(mer2 + v2, 0.012, 0, 0, 0.026, 0, H("#2F6FA8"), 0.001)); ms.append(Ex(round_poly(0.045, 0.045), 0.006, 0.095, 0.110, 0.024, 0, H("#FFD98A"), 0.001))
    # un poisson, une bulle, une voile au loin
    ms += [Ex([(0.060, 0), (0.030, 0.026), (-0.020, 0.024), (-0.050, 0.0), (-0.082, 0.028), (-0.074, 0), (-0.082, -0.028), (-0.050, 0.0), (-0.020, -0.022), (0.030, -0.024)][::1], 0.008, 0.02, -0.090, 0.036, 3, None, 0.002), Sp(0.0065, 0.0065, 0.004, 0.052, -0.084, 0.042, 0, ENCRE, 7, 5)]
    ms += [Ex(round_poly(r, r, 12), 0.006, x, y, 0.036, 0, WHITE, 0.001) for r, x, y in ((0.010, 0.105, -0.062), (0.007, 0.120, -0.040))] + [Ex([(-0.004, 0), (0.044, 0), (-0.004, 0.066)], 0.006, -0.105, -0.004, 0.024, 0, WHITE, 0.001), Ex([(-0.040, 0), (0.046, 0), (0.030, -0.016), (-0.026, -0.016)], 0.006, -0.105, -0.008, 0.025, 0, WOOD_D, 0.001)]
    for k in range(8): a = k * PI / 4 + PI / 8; ms.append(Sp(0.017, 0.017, 0.011, cos(a) * 0.245, sin(a) * 0.245, 0.074, 0, LAITON_F, 9, 6))
    ms += [B(0.075, 0.055, 0.045, 0.300, -0.0275, 0.030, 2, None, 0.012), Cy(0.013, 0.013, 0.085, 0.292, -0.042, 0.062, 0, LAITON_F, 8)]                # la charniere
    ms += [Tu([(-0.268, 0.0, 0.055), (-0.325, 0.0, 0.075), (-0.340, 0.0, 0.110)], 0.013, 0, LAITON_F, 8, n=7), Sp(0.022, 0.022, 0.022, -0.342, 0, 0.115, 3, None, 10, 7)]
    ms.append(Ex([(-0.150, 0.128), (-0.128, 0.150), (-0.020, 0.060), (-0.042, 0.038)], 0.003, 0, 0, 0.041, 0, H("#EAF9FF"), 0.0))                      # un reflet
    return ms


def filet_mural():
    """Un filet a la retraite, drape sur deux clous : il ne garde plus que des etoiles et des coquillages."""
    w, h = 1.06, 0.56; ms = []
    def P(u, v):
        """u de 0 a 1 de gauche a droite, v de 0 (en haut) a 1 (en bas) : la corde du haut fait un ventre, le bas aussi."""
        haut = -0.155 * np.sin(PI * u); bas = -h + 0.10 * abs(np.cos(PI * u * 1.0)) - 0.03 * np.sin(PI * u * 3); y = haut + (bas - haut) * v; return ((u - 0.5) * (w - 0.10 * v * abs(u - 0.5) * 2), y, 0.022 + 0.030 * np.sin(PI * v) * np.sin(PI * u))
    n = 11
    for k in range(-6, n + 1):
        for s in (1, -1):
            pts = []
            for q in np.linspace(0, 1, 9):
                u = (k + q * 6) / n; u = u if s > 0 else 1 - u
                if 0 <= u <= 1: pts.append(P(u, q))
            if len(pts) > 1: ms.append(Tu(pts, 0.0045, 2, None, 4, n=len(pts) * 2))
    ms += [Tu([P(u, 0) for u in np.linspace(0, 1, 15)], 0.013, 2, None, 7, n=24), Tu([P(u, 1) for u in np.linspace(0, 1, 15)], 0.009, 2, None, 6, n=24), Tu([P(0, v) for v in np.linspace(0, 1, 7)], 0.008, 2, None, 6, n=9), Tu([P(1, v) for v in np.linspace(0, 1, 7)], 0.008, 2, None, 6, n=9)]
    for s in (0, 1):                                                                     # les deux clous, et la corde qui pend
        x, y, z = P(s, 0); d = 1 if s else -1; ms += [Cy(0.020, 0.020, 0.030, 0, 0, 0, 0, LAITON_F, 12, M=T(x, y + 0.006, 0.0) @ Rx(90)), Sp(0.024, 0.024, 0.012, x, y + 0.006, 0.036, 0, LAITON, 12, 6), Tu([(x, y, 0.028), (x + d * 0.022, y - 0.08, 0.026), (x + d * 0.012, y - 0.17, 0.022)], 0.009, 2, None, 6, n=7), Sp(0.014, 0.020, 0.014, x + d * 0.012, y - 0.18, 0.022, 2, None, 8, 5)]
    for u, c in ((0.18, 1), (0.34, 3), (0.50, 1), (0.66, 3), (0.82, 1)): x, y, z = P(u, 0); ms.append(Sp(0.034, 0.026, 0.026, x, y, z + 0.006, c, None, 14, 9))     # les flotteurs
    for u, v, r, c in ((0.27, 0.62, 0.075, "#FF9A7A"), (0.74, 0.46, 0.060, "#F6C15A")):
        x, y, z = P(u, v); ms.append(St(r, x, y, z + 0.016, 0, H(c), 0.020, M=Rz(18 + 60 * u))); ms += [Sp(0.006, 0.006, 0.004, x + cos(a) * r * 0.42, y + sin(a) * r * 0.42, z + 0.030, 0, WHITE, 6, 4) for a in np.linspace(0.3, 2 * PI + 0.3, 6)[:-1]]
    x, y, z = P(0.52, 0.72)                                                              # un coquillage en eventail
    for k in range(7): a = np.radians(-54 + 18 * k); ms.append(Tu([(x, y - 0.035, z + 0.012), (x + sin(a) * 0.045, y - 0.035 + cos(a) * 0.048, z + 0.026), (x + sin(a) * 0.075, y - 0.035 + cos(a) * 0.080, z + 0.014)], [0.007, 0.014, 0.009], 0, H(("#FFC9D2", "#FFE3E0")[k % 2]), 7, n=6))
    x, y, z = P(0.86, 0.74); ms.append(galet(0.040, 0.050, 0.020, x, y, z + 0.010, None, None, 3, 0.15, 12))
    return ms


def pouf_macareux():
    """Un macareux tout rond sur lequel on s'assoit. Il ne dit rien, mais il n'en pense pas moins."""
    from meshlib import smoothstep as ss
    R = 0.285; m = ellipsoid((R, 0.200, R * 0.96), (0, 0.205, 0), 30, 18, color=ENCRE); top = m.v[:, 1] > 0.33; m.v[top, 1] = 0.33 + (m.v[top, 1] - 0.33) * 0.35
    front = ss(0.02, 0.09, m.v[:, 2] - 0.55 * np.abs(m.v[:, 0]) + 0.02) * ss(0.40, 0.33, m.v[:, 1]); m.recompute_normals(); m.c[:, :3] = mixc(ENCRE, H("#FBFAF5"), front[:, None]); ms = [z2(m)]
    ms += [Cy(0.190, 0.175, 0.030, 0, 0.330, -0.005, 1, None, 32, b=0.013)]                                                                             # le coussin
    a = np.linspace(0, 2 * PI, 25); ms.append(Tu([(cos(t) * 0.188, 0.345, sin(t) * 0.188 - 0.005) for t in a], 0.010, 3, None, 6, caps=False))
    for s in (1, -1):
        ms += [Sp(0.052, 0.052, 0.020, s * 0.105, 0.268, 0.222, 0, H("#FBFAF5"), 14, 9), Sp(0.022, 0.026, 0.012, s * 0.100, 0.270, 0.243, 0, H("#1d1b28"), 10, 7), Sp(0.007, 0.007, 0.005, s * 0.100 + 0.007, 0.280, 0.253, 0, WHITE, 6, 4), Sp(0.026, 0.013, 0.010, s * 0.140, 0.222, 0.215, 0, H("#F58270"), 9, 5)]
        w = Sp(0.026, 0.105, 0.140, 0, 0, 0, 0, H("#2E2B42"), 14, 9); w.transform(T(s * 0.268, 0.165, -0.035) @ Rz(s * 14) @ Rx(-24)); ms.append(w)
        for k in (-1, 0, 1): ms.append(Tu([(s * 0.095, 0.030, 0.120), (s * 0.098, 0.026, 0.215), (s * 0.100 + 0.045 * k, 0.014, 0.300)], [0.026, 0.026, 0.013], 0, BEC, 8, n=7))
    Mb = T(0, 0.232, 0.262) @ Ry(-90)
    ms += [Ex([(-0.01, -0.050), (0.080, -0.020), (0.088, 0.0), (0.055, 0.040), (-0.01, 0.050)], 0.046, 0, 0, 0, 0, BEC, 0.012, M=Mb), Ex([(-0.014, -0.051), (0.022, -0.042), (0.022, 0.048), (-0.014, 0.052)], 0.050, 0, 0, 0, 0, H("#5F78A8"), 0.010, M=Mb), Ex([(0.022, -0.043), (0.030, -0.040), (0.030, 0.046), (0.022, 0.049)], 0.052, 0, 0, 0, 0, H("#FFE08A"), 0.004, M=Mb)]
    ms.append(Sp(0.075, 0.030, 0.080, 0, 0.115, -0.285, 0, H("#2E2B42"), 12, 7)); return ms


def girouette_macareux():
    """Quatre bras, quatre lettres, et un macareux de tole qui prend le vent tres au serieux."""
    ms = [Cy(0.20, 0.17, 0.07, 0, 0, 0, 0, STONE, 18, b=0.02), Cy(0.034, 0.026, 1.42, 0, 0.06, 0, 2, None, 12), Sp(0.050, 0.050, 0.050, 0, 1.02, 0, 0, LAITON, 14, 9), Sp(0.036, 0.036, 0.036, 0, 1.30, 0, 0, LAITON, 12, 8)]
    ms += [Tu([(-0.30, 1.02, 0), (0.30, 1.02, 0)], 0.014, 2, None, 7, n=2), Tu([(0, 1.02, -0.30), (0, 1.02, 0.30)], 0.014, 2, None, 7, n=2)]
    t = 0.016; lettres = {"N": [((-1, -1), (-1, 1)), ((-1, 1), (1, -1)), ((1, -1), (1, 1))], "E": [((-0.8, -1), (-0.8, 1)), ((-0.8, 1), (0.8, 1)), ((-0.8, 0), (0.5, 0)), ((-0.8, -1), (0.8, -1))], "S": [((0.8, 1), (-0.7, 1)), ((-0.7, 1), (-0.7, 0.05)), ((-0.7, 0.05), (0.8, -0.05)), ((0.8, -0.05), (0.8, -1)), ((0.8, -1), (-0.8, -1))], "O": [((-0.8, -1), (-0.8, 1)), ((-0.8, 1), (0.8, 1)), ((0.8, 1), (0.8, -1)), ((0.8, -1), (-0.8, -1))]}
    for l, (x, z) in (("N", (0, -0.365)), ("S", (0, 0.365)), ("E", (0.365, 0)), ("O", (-0.365, 0))):
        for a, b in lettres[l]: ms.append(Tu([(x + a[0] * 0.040, 1.02 + a[1] * 0.055, z), (x + b[0] * 0.040, 1.02 + b[1] * 0.055, z)], t * 0.75, 0, LAITON, 6, n=2))
    # la fleche et son passager
    y = 1.50; ms += [Tu([(-0.40, y, 0), (0.40, y, 0)], 0.014, 0, LAITON, 7, n=2), Ex([(0, -0.058), (0.115, 0), (0, 0.058)], 0.022, 0.38, y, 0, 0, LAITON, 0.004), Ex([(-0.13, 0.070), (0.0, 0.028), (0.0, -0.028), (-0.13, -0.070), (-0.085, 0)], 0.022, -0.36, y, 0, 0, LAITON, 0.004)]
    corps = [(-0.125, 0.020), (-0.060, 0.000), (0.035, 0.000), (0.085, 0.055), (0.098, 0.130), (0.090, 0.190), (0.100, 0.230), (0.075, 0.285), (0.020, 0.300), (-0.030, 0.272), (-0.045, 0.215), (-0.085, 0.130), (-0.180, 0.055)]
    ms += [Ex(corps, 0.030, 0, y + 0.035, 0, 0, ENCRE, 0.006), Ex([(0.028, 0.012), (0.074, 0.058), (0.086, 0.128), (0.076, 0.176), (0.030, 0.150), (0.004, 0.080)], 0.038, 0, y + 0.035, 0, 0, H("#FBFAF5"), 0.004), Ex(round_poly(0.040, 0.044, 18), 0.038, 0.044, y + 0.035 + 0.240, 0, 0, H("#FBFAF5"), 0.004)]
    ms += [Ex([(0.082, 0.205), (0.170, 0.226), (0.160, 0.250), (0.086, 0.276)], 0.040, 0, y + 0.035, 0, 1, None, 0.006), Ex([(-0.120, 0.050), (0.000, 0.055), (0.012, 0.140), (-0.030, 0.185), (-0.070, 0.135)], 0.044, 0, y + 0.035, 0, 0, H("#2E2B42"), 0.006)]
    ms += [Sp(0.009, 0.010, 0.0235, 0.052, y + 0.035 + 0.246, 0, 0, H("#1d1b28"), 8, 6), Tu([(-0.02, y + 0.012, 0), (-0.02, y + 0.045, 0)], 0.010, 0, BEC, 6, n=2), Tu([(0.03, y + 0.012, 0), (0.03, y + 0.045, 0)], 0.010, 0, BEC, 6, n=2)]
    return ms


def tapis_vagues():
    """Quatre rangs de vagues, une ecume, et du sable au bord."""
    w, d = 1.90, 1.34; ms = [B(w, 0.018, d, 0, 0, 0, 1, None, 0.05, 3)]; ms[0].v[:, 1] = np.clip(ms[0].v[:, 1], 0, 0.018)
    X = np.linspace(-w / 2 + 0.05, w / 2 - 0.05, 60); y = 0.0185
    def bande(z0, z1, a0, a1, f0, f1, zone, c, h):
        haut = [(x, z0 + a0 * abs(np.sin(x * f0 + 0.6))) for x in X]; bas = [(x, z1 + a1 * abs(np.sin(x * f1 + 1.4))) for x in X[::-1]]
        return Ex([(x, -z) for x, z in haut] + [(x, -z) for x, z in bas], 0.004, 0, 0, 0, zone, c, 0.0, M=T(0, h, 0) @ Rx(-90))
    ms.append(bande(-d / 2 + 0.045, -0.36, 0.0, 0.10, 1, 6.6, 2, None, y)); ms.append(bande(-0.365, -0.330, 0.10, 0.10, 6.6, 6.6, 0, WHITE, y + 0.0012))
    ms.append(bande(-0.02, 0.030, 0.10, 0.10, 6.6, 6.6, 0, WHITE, y + 0.0012)); ms.append(bande(0.27, d / 2 - 0.045, 0.10, 0.0, 6.6, 1, 3, None, y)); ms.append(bande(0.250, 0.300, 0.10, 0.10, 6.6, 6.6, 0, WHITE, y + 0.0014))
    for x, z, r in ((-0.62, 0.52, 0.060), (0.38, 0.555, 0.048)): ms.append(St(r, 0, 0, 0, 0, H("#FF9A7A"), 0.010, M=T(x, y + 0.003, z) @ Rx(-90) @ Rz(20 * r * 100)))
    for x, z in ((-0.20, 0.56), (0.70, 0.50), (-0.80, 0.58), (0.10, 0.50)): ms.append(Sp(0.026, 0.006, 0.020, x, y + 0.002, z, 0, WHITE, 10, 5))
    return ms


def rose_vents():
    """Une rose des vents en mosaique, a poser dans l'herbe ou sur une place : seize pointes, et le nord en verre poli."""
    y = 0.030; ms = [Cy(0.98, 1.00, y, 0, 0, 0, 0, H("#E9E1D2"), 64, b=0.010), ring(0.900, 0.016, y, 2, None, 64, seg=6), ring(0.610, 0.011, y, 2, None, 56, seg=6)]
    def pointe(a, L, w, h, z1, c1, z2_, c2):
        """Une branche, moitie claire, moitie foncee, comme sur les vieilles cartes."""
        out = []
        for s, z, c in ((1, z1, c1), (-1, z2_, c2)):
            pts = [(0, 0), (s * w, w * 0.95), (0, L)]; pts = pts if s < 0 else pts[::-1]; out.append(Ex(pts, h, 0, 0, 0, z, c, 0.0, M=Ry(-a) @ T(0, y + h / 2, 0) @ Rx(-90)))
        return out
    for k in range(8): ms += pointe(k * 45 + 22.5, 0.60, 0.060, 0.007, 0, H("#D8CDB8"), 0, H("#C3B69E"))
    for k in range(4): ms += pointe(k * 90 + 45, 0.74, 0.115, 0.011, 2, None, 0, WHITE)
    for k in range(4): ms += pointe(k * 90, 0.90, 0.150, 0.016, 1, None, 0, WHITE)
    ms += [Cy(0.085, 0.085, 0.022, 0, y, 0, 2, None, 28, b=0.006), St(0.052, 0, y + 0.026, 0, 0, GOLD, 0.010, M=Rx(-90))]
    g = np.random.default_rng(3)                                                          # des eclats de verre dans le joint, tout autour
    for k in range(44): a = k / 44 * 2 * PI; ms.append(galet(0.024 + g.uniform(0, 0.008), 0.009, 0.018, sin(a) * 0.945, y + 0.002, cos(a) * 0.945, None, Ry(np.degrees(a) + g.uniform(-30, 30)), (1, 3, 1)[k % 3], 0.0, 9))
    # le nord : une pointe de verre et une petite vague
    ms += [galet(0.045, 0.014, 0.060, 0, y + 0.012, -0.780, None, None, 3, 0.25, 14)]
    return ms


def teinte(m, zone):
    m.c[:, :3] = np.asarray(col(zone, None), float)[:3]; return z2(m, zone, 0.0)


# --------------------------------------------------------------------------- que l'on ne fait que gagner
def veilleuse_phare():
    """Le vieux phare en tout petit, pour la table de nuit."""
    r = lambda y: 0.092 - 0.036 * (y / 0.30) ** 0.85; ys = np.linspace(0, 0.30, 5); ms = [La([(0, 0), (0.135, 0), (0.140, 0.018), (0.118, 0.036), (0, 0.036)], 0, 0, 0, 0, STONE, 24)]
    for i in range(4): a, b = ys[i], ys[i + 1]; ms.append(La([(r(a), a), (r((a + b) / 2), (a + b) / 2), (r(b), b)], 0, 0.034, 0, 1 if i % 2 == 0 else 0, None if i % 2 == 0 else WHITE, 26))
    ms += [Cy(0.082, 0.086, 0.016, 0, 0.334, 0, 2, None, 26, b=0.005), ring(0.080, 0.0045, 0.388, 2, None, 26, seg=6)] + [Tu([(cos(a) * 0.080, 0.348, sin(a) * 0.080), (cos(a) * 0.080, 0.388, sin(a) * 0.080)], 0.0035, 2, None, 5, n=2) for a in np.linspace(0, 2 * PI, 11)[:-1]]
    ms += [Cy(0.046, 0.046, 0.070, 0, 0.350, 0, 0, H("#FFF1BE"), 18, glow=1.0), La([(0.060, 0), (0.056, 0.010), (0.030, 0.042), (0.008, 0.056), (0, 0.058)], 0, 0.418, 0, 3, None, 22), Sp(0.011, 0.015, 0.011, 0, 0.482, 0, 0, GOLD, 9, 6)] + [Tu([(cos(a) * 0.049, 0.350, sin(a) * 0.049), (cos(a) * 0.049, 0.420, sin(a) * 0.049)], 0.0034, 2, None, 5, n=2) for a in np.linspace(0, 2 * PI, 7)[:-1]]
    ms += [Ex(arch_poly(0.045, 0.080), 0.012, 0, 0.040, 0.090, 0, WOOD_D, 0.003, M=Rx(-4)), Sp(0.0045, 0.0045, 0.0045, 0.012, 0.075, 0.099, 0, GOLD, 6, 4)] + [Ex(round_poly(0.014, 0.014, 14), 0.010, 0, y, r(y - 0.034) + 0.001, 0, H("#BFE6F2"), 0.002) for y in (0.175, 0.285)]
    for x, z, q in ((0.105, 0.065, 0.026), (-0.110, 0.045, 0.030), (0.02, 0.122, 0.020), (-0.05, -0.118, 0.028)): ms.append(Sp(q, q * 0.75, q, x, 0.036, z, 0, STONE_D, 9, 6))
    return ms


def maquette_bateau():
    """La Belle-Aurore, avant la tempete : deux mats, sept voiles, un socle de bois verni."""
    ms = [B(0.46, 0.026, 0.15, 0, 0, 0, 2, None, 0.010, 2)] + [Ex([(-0.040, 0), (0.040, 0), (0.030, 0.050), (0.052, 0.092), (-0.052, 0.092), (-0.030, 0.050)], 0.016, x, 0.024, 0, 2, None, 0.003, M=Ry(90)) for x in (-0.115, 0.115)]
    ms.append(B(0.115, 0.012, 0.004, 0, 0.007, 0.076, 0, LAITON, 0.001)); n, k = 23, 9; T_ = np.linspace(-1, 1, n); V = []
    for t in T_:
        w = 0.056 * np.sqrt(max(1 - abs(t) ** (2.6 if t > 0 else 5.0), 0)) + 0.002; h = 0.158 + 0.034 * max(t, 0) ** 2 + 0.040 * max(-t, 0) ** 2.4; b = 0.066 + 0.050 * max(t, 0) ** 3 + 0.020 * max(-t, 0) ** 3
        for j in range(k): a = j / (k - 1) * 2 - 1; q = abs(a); V.append((t * 0.205, b + (h - b) * q ** 1.7, np.sign(a) * w * min(1, 1.15 * q ** 0.55)))
    m = M9.Mesh(np.array(V), M9.grid_faces(n, k)); m.recompute_normals()
    if m.n[k // 2 + k * (n // 2)][1] > 0: m.f = m.f[:, ::-1]; m.n = -m.n
    y = m.v[:, 1]; m.c[:, :3] = mixc(np.asarray(H("#7A4A34"), float), np.asarray(H("#C98F5C"), float), np.clip((y - 0.105) * 90, 0, 1)[:, None]); ms.append(z2(m))
    pont = [(t * 0.198, s * (0.052 * np.sqrt(max(1 - abs(t) ** (2.6 if t > 0 else 5.0), 0)))) for s, seq in ((1, np.linspace(-0.99, 0.97, 16)), (-1, np.linspace(0.97, -0.99, 16))) for t in seq]
    ms += [Ex([(x, -z) for x, z in pont], 0.008, 0, 0, 0, 0, WOOD_L, 0.0, M=T(0, 0.146, 0) @ Rx(-90)), B(0.070, 0.030, 0.062, -0.150, 0.152, 0, 0, H("#7A4A34"), 0.004)]
    ms += [Tu([(0.185, 0.178, 0), (0.285, 0.222, 0)], [0.0060, 0.0028], 0, WOOD_D, 6, n=3)]
    for x, h, vs in ((0.065, 0.300, ((0.170, 0.095, 0.150), (0.275, 0.075, 0.122), (0.360, 0.055, 0.094))), (-0.075, 0.260, ((0.170, 0.085, 0.135), (0.265, 0.070, 0.108)))):
        ms.append(Cy(0.0060, 0.0040, h, x, 0.150, 0, 0, WOOD_D, 7, b=0.0))
        for y0, hv, wv in vs:
            nx, ny = 7, 5; P = [(x + 0.010 + 0.026 * np.sin(PI * i / (nx - 1)) * np.sin(PI * (0.25 + 0.6 * j / (ny - 1))), y0 + 0.012 + hv * j / (ny - 1), (i / (nx - 1) - 0.5) * (wv - 0.020 * j / (ny - 1))) for i in range(nx) for j in range(ny)]
            m = M9.Mesh(np.array(P), M9.grid_faces(nx, ny)); m.recompute_normals(); m.c[:, :3] = np.asarray(H("#FFF8EA"), float)[:3]; m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; ms += [z2(m), z2(m2), Tu([(x + 0.006, y0 + 0.013 + hv, -wv * 0.44), (x + 0.006, y0 + 0.013 + hv, wv * 0.44)], 0.0034, 0, WOOD_D, 5, n=2)]
        ms += [Ex([(0, -0.012), (-0.050, 0), (0, 0.012)], 0.003, x - 0.003, 0.150 + h - 0.012, 0, 1, None, 0.0)]
    for a, b in (((0.280, 0.220), (0.066, 0.425)), ((0.066, 0.445), (-0.074, 0.405)), ((-0.074, 0.400), (-0.200, 0.200))): ms.append(Tu([(a[0], a[1], 0), (b[0], b[1], 0)], 0.0016, 0, H("#6B5A50"), 4, n=2))
    foc = [(0.262, 0.222), (0.095, 0.205), (0.078, 0.392)]; ms += [Ex(foc, 0.003, 0, 0, 0.004, 0, H("#FFF8EA"), 0.0)]
    return ms


def tabouret_tortue():
    """Mamie Ecaille en tout petit : une carapace confortable, quatre pattes, un sourire patient."""
    from meshlib import smoothstep as ss
    ms = []; m = ellipsoid((0.255, 0.190, 0.275), (0, 0.115, 0), 36, 18, color=WHITE); m.v[:, 1] = np.maximum(m.v[:, 1], 0.075)
    m.recompute_normals(); m.c[:, :3] = np.asarray(col(1, None), float)[:3]; ms.append(z2(m, 1))
    ec = np.asarray(col(1, None), float)[:3] * 0.80
    for n, dy, r0, d0 in ((8, 0.42, 0.058, 0.0), (11, 0.02, 0.050, 0.3)):                 # deux rangs d'ecailles
        for i in range(n):
            t = i / n * 2 * PI + d0; h = 0.52 if dy > 0.2 else 0.12; w = np.sqrt(1 - h * h); q = np.array([0.255 * w * cos(t), 0.190 * h, 0.275 * w * sin(t)]); u = np.array([cos(t) * w / 0.255, h / 0.190, sin(t) * w / 0.275]); u /= np.linalg.norm(u); x = np.cross([0, 1, 0], u); x /= np.linalg.norm(x); z = np.cross(x, u); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = x, u, z
            e = Ex(round_poly(r0, r0 * 0.92, 6), 0.012, 0, 0, 0, 1, None, 0.004, M=M @ Rx(-90)); e.c[:, :3] = ec; e.translate(*(q + [0, 0.115, 0])); ms.append(e)
    ms += [Cy(0.262, 0.250, 0.040, 0, 0.066, 0.0, 2, None, 40, b=0.018)]; ms[-1].v[:, 2] *= 1.08
    ms += [Cy(0.150, 0.140, 0.026, 0, 0.292, 0, 3, None, 30, b=0.012), Sp(0.016, 0.008, 0.016, 0, 0.318, 0, 2, None, 10, 5)]                              # le coussin
    P_ = H("#8FC58A"); PF = H("#6FA872")
    for sx, sz, ang in ((1, 1, 28), (-1, 1, -28), (1, -1, -28), (-1, -1, 28)):
        f = Sp(0.062, 0.050, 0.100, 0, 0, 0, 0, P_, 14, 9); f.transform(T(sx * 0.205, 0.048, sz * 0.205) @ Ry(ang + (0 if sz > 0 else 180))); ms.append(f)
        for k in (-1, 0, 1): t = Sp(0.012, 0.009, 0.013, 0, 0, 0, 0, H("#F4F0D8"), 7, 5); t.transform(T(sx * 0.205, 0.020, sz * 0.205) @ Ry(ang + (0 if sz > 0 else 180)) @ T(0.030 * k, 0, 0.094)); ms.append(t)
    ms += [Tu([(0, 0.095, 0.225), (0, 0.125, 0.300), (0, 0.165, 0.345)], [0.052, 0.048], 0, P_, 12, n=8), Sp(0.074, 0.066, 0.076, 0, 0.198, 0.372, 0, P_, 18, 12), Tu([(0, 0.080, -0.275), (0.012, 0.062, -0.345)], [0.028, 0.008], 0, P_, 8, n=4)]
    for s in (1, -1):
        ms += [Tu([(s * 0.050 + 0.017 * cos(t), 0.212 + 0.012 * sin(t), 0.430 - 0.010 * abs(cos(t))) for t in np.linspace(PI * 1.05, PI * 1.95, 9)], 0.0048, 0, H("#3E5A44"), 6), Sp(0.014, 0.008, 0.007, s * 0.062, 0.184, 0.424, 0, H("#F2A48F"), 8, 5)]
        ms.append(Tu([(s * 0.075, 0.235, 0.418), (s * 0.048, 0.243, 0.434), (s * 0.026, 0.238, 0.440)], 0.0042, 0, PF, 5, n=6))
    ms.append(Tu([(-0.026, 0.176, 0.440), (0, 0.169, 0.447), (0.026, 0.176, 0.440)], 0.0042, 0, H("#3E5A44"), 6, n=9))
    ms += blossom(0.045, 0.262, 0.350, 0.030, H("#FFB7C9"), Rx(18) @ Rz(-22)); return ms


def cloche_bord():
    """La cloche du bord : on la touche en passant, elle repond."""
    ms = [B(0.50, 0.045, 0.24, 0, 0, 0, 2, None, 0.016, 2)]
    for s in (1, -1): ms += [Tu([(s * 0.205, 0.04, 0), (s * 0.190, 0.36, 0), (s * 0.170, 0.62, 0)], [0.026, 0.022], 2, None, 10, n=7), Tu([(s * 0.205, 0.05, -0.085), (s * 0.197, 0.21, 0)], 0.013, 2, None, 7, n=2), Tu([(s * 0.205, 0.05, 0.085), (s * 0.197, 0.21, 0)], 0.013, 2, None, 7, n=2), Sp(0.030, 0.030, 0.030, s * 0.168, 0.650, 0, 3, None, 12, 8)]
    ms += [Tu([(-0.172, 0.610, 0), (0, 0.640, 0), (0.172, 0.610, 0)], 0.024, 2, None, 10, n=12), Tu([(0.030 * cos(a), 0.592 + 0.030 * sin(a), 0) for a in np.linspace(0, 2 * PI, 13)], 0.008, 0, LAITON_F, 6, caps=False)]
    ms.append(La([(0, 0.0), (0.030, -0.004), (0.050, -0.022), (0.062, -0.070), (0.072, -0.130), (0.092, -0.180), (0.118, -0.208), (0.118, -0.220), (0.104, -0.220), (0.080, -0.185), (0.060, -0.130), (0.050, -0.070), (0, -0.050)][::-1], 0, 0.562, 0, 0, LAITON, 30))
    ms += [ring(0.078, 0.0055, 0.418, 0, LAITON_F, 28, seg=6), ring(0.110, 0.0060, 0.352, 0, LAITON_F, 30, seg=6), Sp(0.024, 0.024, 0.024, 0, 0.335, 0, 0, LAITON_F, 12, 8), Tu([(0, 0.32, 0), (0.006, 0.24, 0.01), (-0.004, 0.17, 0.004), (0.004, 0.115, 0.008)], 0.0095, 0, CORDE, 7, n=12), Sp(0.017, 0.022, 0.017, 0.004, 0.105, 0.008, 0, CORDE, 9, 6)] + [Tu([(0.004 + 0.010 * cos(a), 0.09, 0.008 + 0.010 * sin(a)), (0.004 + 0.018 * cos(a), 0.052, 0.008 + 0.018 * sin(a))], 0.0035, 0, CORDE, 4, n=2) for a in np.linspace(0, 2 * PI, 7)[:-1]]
    ms.append(St(0.022, 0, 0.485, 0.066, 1, None, 0.006, M=Rx(-6))); return ms


# --------------------------------------------------------------------------- fiches
SAC = {
    "verre_poli": (verre_poli, "Verre poli", "m", "plage", 45, "Une bouteille a fait naufrage. La mer a mis vingt ans à la pardonner.", {}),
    "plume_macareux": (plume_macareux, "Plume de macareux", "f", "matiere", 38, "Légère, imperméable, et donnée de bon cœur contre un poisson.", {}),
}
VM = [["#74B9E8", "#7FD0B8", "#F7F3E6"], ["#7FD0B8", "#F6C9A8", "#74B9E8"], ["#F6A9B8", "#C9B5F2", "#FFF3DE"], ["#FFD98A", "#8FD0E8", "#FFFFFF"]]
VB = [["#4F9FD0", "#C98F5C", "#FFB04A"], ["#3FA58F", "#8A5A44", "#FFD45E"], ["#5E74C9", "#E6C9A0", "#FF8D78"], ["#D9705E", "#5C4634", "#8FD0E8"]]
#  id: (forme, nom, genre, categorie, lieu, prix, recette, couleurs, description, champs en plus)
MEUBLES = {
    "lampe_verre": (lampe_verre, "Lampe de verre poli", "f", "lumiere", "partout", 420, {"verre_poli": 5, "bois_flotte": 2}, VM, "Allumée, elle met un peu de lagon sur les murs.", dict(rond=True, rayon=0.18, petit=True, lum=[0, 0.34, 0, 1.0, 4.0, "#d8f6ff"])),
    "carillon_verre": (carillon_verre, "Carillon de verre", "m", "deco", "dehors", 460, {"verre_poli": 4, "bois_flotte": 3, "fibre": 2}, VM, "Le vent en joue sans avoir pris de leçons.", dict(rond=True, rayon=0.24)),
    "hublot": (hublot, "Hublot du capitaine", "m", "mur", "mur", 380, {"verre_poli": 3, "minerai": 3}, [["#4F9FD0", "#E2B050", "#FF9A5A"], ["#3FA58F", "#C9CEDA", "#FFD45E"], ["#5E74C9", "#D98A5E", "#FF9DBB"]], "Chez toi aussi, il y a une mer derrière le mur.", dict()),
    "filet_mural": (filet_mural, "Filet aux étoiles", "m", "mur", "mur", 300, {"fibre": 6, "coquillage_eventail": 2, "verre_poli": 1}, [["#FF8D78", "#E9D3A6", "#7FD0B8"], ["#4F9FD0", "#F3E6CC", "#74B9E8"], ["#FFD45E", "#C9B48A", "#F6A9B8"]], "Il n'attrape plus que la poussière et les compliments.", dict()),
    "pouf_macareux": (pouf_macareux, "Pouf macareux", "m", "assise", "partout", 480, {"plume_macareux": 6, "fibre": 4}, [["#FF8D78", "#FFF6E2", "#FFD45E"], ["#74B9E8", "#FFF6E2", "#FFFFFF"], ["#7FD0B8", "#FFF6E2", "#FFF3DE"], ["#C9B5F2", "#FFF6E2", "#FFD45E"]], "Il a l'air sérieux. C'est parce qu'il est très confortable.", dict(rond=True, rayon=0.28, assise=[[0, 0, 0, 0.095]])),
    "girouette_macareux": (girouette_macareux, "Girouette du macareux", "f", "deco", "dehors", 440, {"plume_macareux": 3, "bois": 4, "minerai": 2}, [["#FF9A4A", "#5C6684", "#FFFFFF"], ["#D9506A", "#F7F3E6", "#FFFFFF"], ["#FFD45E", "#6B4A3A", "#FFFFFF"]], "Elle indique le vent, et parfois l'heure du goûter.", dict(rond=True, rayon=0.20)),
    "tapis_vagues": (tapis_vagues, "Tapis des vagues", "m", "tapis", "dedans", 300, {"fibre": 8, "algue": 3, "coquillage_eventail": 2}, [["#5FB0DC", "#2F78B4", "#F3DDB4"], ["#5FC4B4", "#2F8F8C", "#F7E7C6"], ["#8E9BE6", "#5560B8", "#F6D9E0"]], "Marcher dessus ne mouille pas les pieds. On a vérifié.", dict(plat=True)),
    "rose_vents": (rose_vents, "Rose des vents", "f", "deco", "dehors", 520, {"verre_poli": 6, "caillou": 6, "argile": 2}, [["#4F9FD0", "#5C6684", "#7FD0B8"], ["#D9506A", "#5C4634", "#FFD98A"], ["#3FA58F", "#47407E", "#F6A9B8"]], "On sait enfin où est le nord. Reste à savoir où l'on va.", dict(rond=True, rayon=1.0, plat=True)),
    "veilleuse_phare": (veilleuse_phare, "Veilleuse du phare", "f", "lumiere", "partout", 0, {}, [["#E8604F", "#5B4A78", "#E8604F"], ["#4F9FD0", "#47407E", "#4F9FD0"], ["#3FA58F", "#5C4634", "#3FA58F"]], "Même endormi, on sait où est la maison.", dict(rond=True, rayon=0.14, petit=True, exclu=True, lum=[0, 0.40, 0, 0.9, 3.4, "#ffe9b0"])),
    "maquette_bateau": (maquette_bateau, "La Belle-Aurore", "f", "deco", "partout", 0, {}, [["#D9506A", "#8A5A44", "#FFFFFF"], ["#4F9FD0", "#5C4634", "#FFFFFF"], ["#F2B33D", "#C98F5C", "#FFFFFF"]], "Tout y est, jusqu'au petit retard de son capitaine.", dict(petit=True, exclu=True)),
    "tabouret_tortue": (tabouret_tortue, "Tabouret-tortue", "m", "assise", "partout", 0, {}, [["#6FA872", "#E6D3A0", "#FFB7A0"], ["#5FA8A0", "#F0DDB4", "#FFD98A"], ["#A58F6B", "#F3E3C0", "#F6A9B8"]], "Pour s'asseoir, il faut demander. Elle répond toujours oui, mais lentement.", dict(rond=True, rayon=0.29, exclu=True, assise=[[0, 0, 0, 0.05]])),
    "cloche_bord": (cloche_bord, "Cloche de bord", "f", "deco", "partout", 0, {}, [["#D9506A", "#B5794B", "#E2B050"], ["#4F9FD0", "#7A5644", "#E2B050"], ["#3FA58F", "#E6C9A0", "#E2B050"]], "Deux coups pour dire « on part », trois pour dire « on est rentrés ».", dict(exclu=True)),
}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); lire = lambda n: json.load(open(os.path.join(D, n + ".json"))); meubles, objets = lire("meubles"), lire("objets"); F, pose, sac = meubles["objets"], {}, {}
    for k, (fn, nom, gen, typ, val, desc, ex) in SAC.items():
        if modeles: semer_(k); sac[k] = cfinish(fn())
        objets[k] = dict(nom=nom, type=typ, valeur=val, mesh=k, glb="mer_sac", desc=desc, genre=gen, **ex)
    for k, (fn, nom, gen, cat, lieu, prix, rec, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="mer")
        if modeles: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=14, recette=rec, desc=desc, var=var); d.update(ex); F[k] = d
    if modeles:
        print("mer_sac", save_static(os.path.join(ROOT, "assets/models/mer_sac.glb"), sac)); print("meubles_mer", save_static(os.path.join(ROOT, "assets/models/meubles_mer.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); J_.ecrire(os.path.join(D, "objets.json"), objets); print({k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
