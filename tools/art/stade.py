"""Le Stade de Belle-Etoile : la pelouse, les barrieres de mousse, les buts, les gradins, l'ecran, le ballon geant, et le Colosse du dimanche.
Et de quoi faire du meme terrain le Pre des champions, pour le concours des compagnons.      python3 tools/art/stade.py  -> assets/models/lieu_stade.glb"""
import math, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nouveautes import *  # noqa: E402,F403
from nouveautes import H, B, Cy, Tu, St, Sp, Ex, T, Rx, Ry, Rz, S, finish, semer, save_static, INK, METAL, GOLD, WHITE, OUT  # noqa: E402
from meshlib import vertex_ao, merge, sdf_mesh, sd_ellipsoid, sd_capsule, smin, frame_from, lathe, Mesh  # noqa: E402

PI = math.pi
FX, FZ = 10.5, 6.2                     # demi-longueur et demi-largeur du terrain ; les buts sont aux deux bouts, en x
BUT = 1.9                              # demi-largeur d'un but


def pelouse():
    ms = []; n = 12; w = 2 * (FX + 3.0) / n
    for k in range(n): ms.append(B(w, 0.02, 2 * (FZ + 1.4), -FX - 3.0 + w * (k + 0.5), -0.02, 0, 0, H("#7CCB6E" if k % 2 else "#6FBF63"), r=0.0))
    return ms


def lignes():
    L = WHITE; e = 0.10; y = 0.004; ms = [B(2 * FX, y, e, 0, 0, s * FZ, 0, L, r=0) for s in (-1, 1)] + [B(e, y, 2 * FZ, x, 0, 0, 0, L, r=0) for x in (-FX, 0, FX)]
    for i in range(40):
        a = i * 2 * PI / 40; q = B(0.32, y, e, 0, 0, 0, 0, L, r=0); q.transform(T(math.sin(a) * 1.9, 0, math.cos(a) * 1.9) @ Ry(math.degrees(a))); ms.append(q)
    for s in (-1, 1): ms += [B(e, y, 2 * 3.1, s * (FX - 2.6), 0, 0, 0, L, r=0)] + [B(2.6, y, e, s * (FX - 1.3), 0, z, 0, L, r=0) for z in (-3.1, 3.1)]
    return ms


def bords():
    """Des boudins de mousse tout autour, ouverts devant les buts : le ballon rebondit, et personne ne se fait mal."""
    ms = []; h = 0.52; zones = (1, 2)
    for z, haut in ((-FZ - 0.28, h), (FZ + 0.28, 0.34)):
        n = 10; w = 2 * (FX + 0.05) / n
        for k in range(n): ms.append(B(w - 0.03, haut, 0.34, -FX - 0.05 + w * (k + 0.5), 0, z, zones[k % 2], None, r=0.11, seg=3))
    for s in (-1, 1):
        for a, b, k in ((-FZ - 0.1, -BUT - 1.95, 0), (-BUT - 1.93, -BUT - 0.12, 1), (BUT + 0.12, BUT + 1.93, 1), (BUT + 1.95, FZ + 0.1, 0)): ms.append(B(0.34, h, b - a, s * (FX + 0.28), 0, (a + b) / 2, zones[k], None, r=0.11, seg=3))
        for z in (-FZ - 0.28, FZ + 0.28): ms.append(Cy(0.24, 0.24, 0.62, zone=3, seg=16, M=T(s * (FX + 0.28), 0, z)))
    return ms


def but():
    """Tourne vers -x : la ligne est en x = 0, le filet part vers +x."""
    d, h = 1.05, 1.95; ms = [Cy(0.075, 0.075, h, zone=0, c=WHITE, seg=14, M=T(0, 0, z)) for z in (-BUT, BUT)] + [Tu([(0, h, -BUT - 0.07), (0, h, BUT + 0.07)], 0.075, 0, WHITE, 12, n=2)]
    ms += [Tu([(0, h, z), (d * 0.55, h * 0.98, z), (d, 0.02, z)], 0.030, 0, H("#D8E0F0"), 7, n=9) for z in (-BUT, BUT)] + [Tu([(d, 0.03, -BUT), (d, 0.03, BUT)], 0.030, 0, H("#D8E0F0"), 7, n=2)]
    F_ = H("#F4F7FF"); prof = lambda t: (d * (0.55 * min(1, t * 2) + 0.45 * max(0, t * 2 - 1)), h * (0.98 if t < 0.5 else 0.98 * (1 - (t * 2 - 1))) + 0.02)
    for i in range(15): z = -BUT + 2 * BUT * i / 14; ms.append(Tu([(*prof(t), z) for t in np.linspace(0, 1, 9)], 0.0075, 0, F_, 4, n=9))
    for i in range(1, 9): x, y = prof(i / 9); ms.append(Tu([(x, y, -BUT), (x, y, BUT)], 0.0075, 0, F_, 4, n=2))
    for z in (-BUT, BUT): ms += [Tu([(0, h * k / 5, z), (min(d, d * (0.55 + 0.45 * (1 - k / 5))), h * k / 5, z)], 0.0075, 0, F_, 4, n=2) for k in range(1, 5)] + [Tu([(d * k / 5, 0.03, z), (d * k / 5, h * 0.97 * (1.0 if k < 3 else 1 - (k / 5 - 0.55) / 0.45), z)], 0.0075, 0, F_, 4, n=2) for k in range(1, 5)]
    return ms


def gradins():
    """Au fond et sur les cotes : trois marches, des coussins de couleur, une toile a rayures au-dessus."""
    ms = []; z0 = -FZ - 1.15
    for r in range(3): ms.append(B(2 * FX + 5.0, 0.55, 1.18, 0, 0.18 + 0.50 * r - 0.0, z0 - 0.6 - 1.05 * r, 0, H("#EFE4D2" if r % 2 == 0 else "#E2D3C0"), r=0.03)); ms.append(B(2 * FX + 5.0, 0.18 + 0.50 * r, 1.10, 0, 0, z0 - 0.6 - 1.05 * r, 0, H("#CDBBA8"), r=0.0))
    for r in range(3):
        for k in range(24): ms.append(B(0.86, 0.09, 0.52, -FX - 1.45 + k * 1.02, 0.73 + 0.50 * r, z0 - 0.52 - 1.05 * r, (1, 2, 3)[(k // 4 + r) % 3], None, r=0.035, seg=2))
    zf = z0 - 3.65; ms.append(B(2 * FX + 5.4, 3.7, 0.30, 0, 0, zf, 0, H("#D9C6EA"), r=0.04))
    for k in range(9): x = -FX - 2.2 + k * (2 * FX + 4.4) / 8; ms.append(Cy(0.075, 0.085, 4.35, zone=0, c=H("#F4F0FA"), seg=12, M=T(x, 0, zf + 0.30)))
    n = 24; w = (2 * FX + 5.6) / n
    for k in range(n):
        x = -FX - 2.8 + w * (k + 0.5); ms.append(Ex([(0, 0), (3.5, -0.62), (3.5, -0.56), (0, 0.07)], w - 0.002, 1 if k % 2 else 0, 0, 0, 0, None if k % 2 else WHITE, 0.0, M=T(x, 4.42, zf + 0.12) @ Ry(-90)))
        ms.append(Cy(w * 0.5, w * 0.5, 0.05, zone=1 if k % 2 else 0, c=None if k % 2 else WHITE, seg=16, M=T(x, 3.80, zf + 3.62) @ Rx(90)))
    return ms


def ecran():
    return [B(4.9, 2.5, 0.26, 0, 0, 0, 1, None, r=0.10, seg=3), B(4.5, 2.1, 0.05, 0, 0.20, 0.13, 0, H("#241F4A"), r=0.02)] + [Cy(0.10, 0.12, 2.0, zone=0, c=H("#F4F0FA"), seg=12, M=T(x, -2.0, -0.02)) for x in (-1.6, 1.6)] + [Sp(0.16, 0.16, 0.16, x, 2.62, 0, 3, None, 14, 10, glow=0.7) for x in (-2.2, -1.1, 0, 1.1, 2.2)]


def mat():
    ms = [Cy(0.24, 0.30, 0.30, zone=0, c=H("#CDBBD8"), seg=16), Cy(0.085, 0.115, 6.2, zone=0, c=H("#F4F0FA"), seg=14), B(1.35, 0.92, 0.16, 0, 5.85, 0.10, 1, None, r=0.06, seg=2, M=T(0, 0, 0))]
    return ms + [Cy(0.17, 0.17, 0.05, zone=0, c=H("#FFF3C8"), seg=18, glow=1.0, M=T(x, y, 0.19) @ Rx(90)) for x in (-0.42, 0, 0.42) for y in (6.10, 6.50)]


def fanions():
    """Quatre metres de fanions, a repeter."""
    ms = [Tu([(x, 0.18 * (x / 2) ** 2, 0) for x in np.linspace(-2, 2, 13)], 0.012, 0, WHITE, 5, n=13)]
    for k in range(9): x = -1.78 + k * 0.445; ms.append(Ex([(-0.15, 0), (0.15, 0), (0, -0.34)], 0.012, (1, 2, 3)[k % 3], 0, 0, 0, None, 0.002, M=T(x, 0.18 * (x / 2) ** 2, 0)))
    return ms


def pastille(n, r, a, zone, cotes=5, k=1.006):
    """Un polygone pose sur la boule, et courbe comme elle."""
    F_ = frame_from(n)[:3, :3]; V, F3 = [n * r * k], []; anneaux, m = 6, cotes * 7
    for i in range(1, anneaux + 1):
        for j in range(m):
            t = 2 * PI * j / m; q = (t % (2 * PI / cotes)) - PI / cotes; R = a * i / anneaux * math.cos(PI / cotes) / math.cos(q); d = F_ @ np.array([math.cos(t) * R, 1.0, math.sin(t) * R]); V.append(d / np.linalg.norm(d) * r * k)
    for j in range(m): F3.append((0, 1 + (j + 1) % m, 1 + j))
    for i in range(anneaux - 1):
        for j in range(m): A, B_, C_, D_ = 1 + i * m + j, 1 + i * m + (j + 1) % m, 1 + (i + 1) * m + j, 1 + (i + 1) * m + (j + 1) % m; F3 += [(A, B_, C_), (B_, D_, C_)]
    q = Mesh(np.array(V), np.array(F3)); q.recompute_normals()
    if (q.n * np.array(V)).sum(1).mean() < 0: q.f = q.f[:, ::-1]; q.n = -q.n
    q.mat = "objet"; q.uv = np.zeros((len(V), 2)); q.c = np.ones((len(V), 4)); q.uv2 = np.zeros((len(V), 2)); q.uv2[:, 0] = zone; return q


def sphere_foot(r):
    """Un ballon : douze pastilles de couleur sur une boule blanche, et de grandes coutures."""
    g = (1 + 5 ** 0.5) / 2; V = [np.array(v, float) / np.linalg.norm(v) for v in [(0, s, t * g) for s in (-1, 1) for t in (-1, 1)] + [(s, t * g, 0) for s in (-1, 1) for t in (-1, 1)] + [(s * g, 0, t) for s in (-1, 1) for t in (-1, 1)]]
    ms = [Sp(r, r, r, 0, 0, 0, 0, WHITE, 36, 24)] + [pastille(n, r, 0.40, 1 + i % 3) for i, n in enumerate(V)]
    for i in range(12):
        for j in range(i):
            if abs(np.linalg.norm(V[i] - V[j]) - 1.0514) < 0.01: a, b = V[i], V[j]; P = [a * (1 - t) + b * t for t in np.linspace(0.34, 0.66, 7)]; ms.append(Tu([tuple(p / np.linalg.norm(p) * r * 1.0) for p in P], 0.010 * r / 0.62, 0, H("#AAB4D0"), 5, n=7))
    return ms


def ballon(): return sphere_foot(0.62)


# --- le Colosse du dimanche : un geant fait de tout ce qui traine dans les vestiaires ---------------------------------------------------------------
def colosse_corps():
    """Deux ballons lestes pour les pieds, un gros ventre raye, un maillot trop petit. Debout, il fait quatre metres."""
    prof = [(0.0, 0.62), (0.52, 0.66), (0.86, 0.86), (1.04, 1.18), (1.10, 1.52), (1.09, 1.72), (1.05, 2.02), (0.99, 2.28), (0.90, 2.62), (0.74, 2.94), (0.46, 3.16), (0.0, 3.24)]
    r_ = lambda y: float(np.interp(y, [q[1] for q in prof], [q[0] for q in prof])); ms = []
    fin = [(r_(y) if 0.62 < y < 3.24 else 0.0, y) for y in np.concatenate([[0.62], np.linspace(0.66, 3.2, 40), [3.24]])]; lisse = lambda P: [(sum(P[max(0, min(len(P) - 1, i + d))][0] * w for d, w in ((-2, 1), (-1, 2), (0, 3), (1, 2), (2, 1))) / 9 if 0 < i < len(P) - 1 else P[i][0], P[i][1]) for i in range(len(P))]
    fin = lisse(lisse(fin)); coupe = lambda a, b: [q for q in fin if a - 1e-6 <= q[1] <= b + 1e-6]
    for a, b, z, c in ((0.0, 1.45, 1, None), (1.45, 1.75, 0, WHITE), (1.75, 2.05, 1, None), (2.05, 2.35, 0, WHITE), (2.35, 4.0, 1, None)):
        P = coupe(a, b); ys = [q[1] for q in fin]; ext = lambda y: (float(np.interp(y, ys, [q[0] for q in fin])), y); P = ([ext(a)] if a > 0.7 else []) + P + ([ext(b)] if b < 3.2 else []); m = lathe(P, 40, "objet", (1, 1, 1) if c is None else tuple(np.asarray(c)[:3]), rx=1.0, rz=0.80); m.uv2 = np.zeros((len(m.v), 2)); m.uv2[:, 0] = z; ms.append(m)
    ms += [Cy(0.34, 0.40, 0.75, zone=0, c=H("#6E6488"), seg=18, M=T(s * 0.52, 0.32, 0)) for s in (-1, 1)] + [Sp(0.56, 0.36, 0.74, s * 0.56, 0.30, 0.16, 3, None, 24, 14) for s in (-1, 1)] + [Tu([(s * 0.56 + x, 0.30 + 0.36 * math.sqrt(max(0, 1 - (x / 0.56) ** 2 - 0.36)), 0.16 + 0.74 * 0.6) for x in np.linspace(-0.40, 0.40, 9)], 0.035, 0, WHITE, 6, n=9) for s in (-1, 1)]
    return ms + [St(0.44, 0, 2.62, 0.735, 3, None, 0.10, glow=0.9)]


def colosse_tete():
    """Un seau de balles renverse, deux yeux ronds, des sourcils de rateau, et une couronne de quilles."""
    ms = [Cy(0.62, 0.50, 0.78, zone=2, seg=26, M=T(0, 0.05, 0)), Cy(0.68, 0.68, 0.11, zone=0, c=WHITE, seg=26, M=T(0, 0.78, 0)), Sp(0.50, 0.26, 0.44, 0, 0.05, 0.04, 2, None, 22, 12)]
    for s in (-1, 1): ms += [Sp(0.17, 0.19, 0.10, s * 0.22, 0.50, 0.50, 0, WHITE, 18, 12), Sp(0.082, 0.095, 0.05, s * 0.205, 0.49, 0.592, 0, INK, 14, 9), Sp(0.026, 0.030, 0.02, s * 0.18, 0.53, 0.636, 0, WHITE, 8, 6), B(0.36, 0.085, 0.09, s * 0.23, 0.70, 0.55, 0, H("#5A4038"), r=0.03, M=T(s * 0.23, 0.70, 0.55) @ Rz(-s * 17) @ T(-s * 0.23, -0.70, -0.55))]
    ms += [Tu([(x, 0.20 + 0.05 * math.cos(x * 9), 0.575 - 0.30 * abs(x) ** 1.8) for x in np.linspace(-0.24, 0.24, 11)], 0.034, 0, INK, 7, n=11)] + [B(0.09, 0.085, 0.05, x, 0.155, 0.575, 0, WHITE, r=0.015) for x in (-0.10, 0.08)]
    for k in range(7):
        a = k * 2 * PI / 7; x, z = math.sin(a) * 0.56, math.cos(a) * 0.56; ms += [Cy(0.070, 0.085, 0.24, zone=0, c=WHITE, seg=12, M=T(x, 0.86, z)), Cy(0.045, 0.060, 0.07, zone=3, seg=12, M=T(x, 1.10, z)), Sp(0.062, 0.070, 0.062, x, 1.23, z, 0, WHITE, 12, 8)]
    return ms


def colosse_bras():
    """Un bras gauche, l'epaule a l'origine, qui pend : des pneus empiles, et un gant de mousse au bout."""
    ms = [Sp(0.40, 0.40, 0.40, 0, 0, 0, 1, None, 20, 14)]
    for k in range(5):
        y = -0.42 - 0.235 * k; r = 0.315 - 0.012 * k; ms.append(Tu([(math.cos(a) * r * 0.62 + 0.05 * k, y, math.sin(a) * r * 0.62) for a in np.linspace(0, 2 * PI, 21)], 0.135, 0, H("#4A4468" if k % 2 else "#5E5680"), 9, n=21))
    return ms + [Sp(0.50, 0.46, 0.46, 0.30, -1.86, 0.06, 3, None, 24, 16), Sp(0.20, 0.24, 0.20, -0.08, -1.74, 0.36, 3, None, 16, 11), Tu([(math.cos(a) * 0.36 + 0.25, -1.50, math.sin(a) * 0.34) for a in np.linspace(0, 2 * PI, 25)], 0.085, 0, WHITE, 8, n=25)]


# --- le Pre des champions -------------------------------------------------------------------------------------------------------------------------------
def haie(): return [Cy(0.040, 0.040, 0.52, zone=0, c=WHITE, seg=10, M=T(x, 0, 0)) for x in (-0.62, 0.62)] + [Sp(0.065, 0.065, 0.065, x, 0.56, 0, 3, None, 12, 8) for x in (-0.62, 0.62)] + [B(1.24, 0.085, 0.045, 0, 0.36, 0, 1, None, r=0.018)] + [B(0.19, 0.088, 0.048, x, 0.359, 0, 0, WHITE, r=0.018) for x in (-0.42, 0, 0.42)] + [B(0.24, 0.045, 0.40, x, 0, 0, 0, H("#8A5E3E"), r=0.015) for x in (-0.62, 0.62)]


def table_jury():
    ms = [B(3.2, 0.09, 0.86, 0, 0.80, 0, 0, H("#A87B55"), r=0.03)] + [B(3.2, 0.78, 0.05, 0, 0.03, 0.40, 1, None, r=0.02)] + [B(0.09, 0.80, 0.09, x, 0, z, 0, H("#8A5E3E"), r=0.02) for x in (-1.48, 1.48) for z in (-0.34, 0.34)]
    for k in range(9): ms.append(Cy(0.18, 0.18, 0.055, zone=2 if k % 2 else 0, c=None if k % 2 else WHITE, seg=16, M=T(-1.42 + k * 0.355, 0.80, 0.41) @ Rx(90)))
    return ms + [St(0.20, 0, 0.42, 0.44, 3, None, 0.05, glow=0.4)] + [Cy(0.055, 0.042, 0.13, zone=3, seg=12, M=T(x, 0.885, 0.05)) for x in (-1.0, 0.05, 1.05)] + [B(0.30, 0.012, 0.22, x, 0.888, -0.05, 0, WHITE, r=0.003) for x in (-0.55, 0.50)]


def podium(): return [B(1.10, h, 0.95, x, 0, 0, z, None, r=0.05, seg=2) for x, h, z in ((0, 0.62, 3), (-1.12, 0.42, 1), (1.12, 0.28, 2))] + [B(0.94, 0.03, 0.80, x, h, 0, 0, WHITE, r=0.01) for x, h in ((0, 0.60), (-1.12, 0.40), (1.12, 0.26))]


def plot(): return [B(0.34, 0.035, 0.34, 0, 0, 0, 0, INK, r=0.02), Cy(0.045, 0.135, 0.44, zone=1, seg=18, M=T(0, 0.03, 0)), Cy(0.083, 0.105, 0.095, zone=0, c=WHITE, seg=18, M=T(0, 0.18, 0))]


def tapis_grace(): return [Cy(2.05, 2.05, 0.035, zone=1, seg=48), Cy(1.86, 1.86, 0.012, zone=0, c=WHITE, seg=48, M=T(0, 0.035, 0)), Cy(1.72, 1.72, 0.012, zone=2, seg=48, M=T(0, 0.042, 0)), St(1.05, 0, 0, 0, 3, None, 0.02).transform(T(0, 0.056, 0) @ Rx(-90))]


PIECES = dict(pelouse=pelouse, lignes=lignes, bords=bords, but=but, gradins=gradins, ecran=ecran, mat=mat, fanions=fanions, ballon=ballon, colosse_corps=colosse_corps, colosse_tete=colosse_tete, colosse_bras=colosse_bras, haie=haie, table_jury=table_jury, podium=podium, plot=plot, tapis_grace=tapis_grace)
if __name__ == "__main__":
    out = {}
    for n, fn in PIECES.items():
        semer(n); m = finish(fn(), wall=True); out[n] = m
    st = save_static(os.path.join(OUT, "lieu_stade.glb"), out); print(st, sum(st.values()))
