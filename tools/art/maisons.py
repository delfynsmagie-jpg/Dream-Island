"""L'interieur des maisons de jeux de Belle-Etoile (voir maisons_ville.py pour les facades, scripts/systemes/maisons.gd pour les jeux).

python3 tools/art/maisons.py [noms]      ecrit assets/models/maison_<nom>.glb et leurs fiches dans data/maisons.json
Une salle est une boite ouverte vers la camera : z negatif au fond, z positif vers nous. « fixes » : ce qui est pose tout seul ; le reste du fichier
est pour le jeu. La fiche dit aussi ou l'on ne passe pas, ou est l'accueil, et qui regarde.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maisons_ville as MV  # noqa: E402
from maisons_ville import *  # noqa: E402,F403
from maisons_ville import B, Bo, Cy, Sp, Tu, Ex, St, La, col, z2, T, Rx, Ry, Rz, S, PI, H, GOLD, METAL, WHITE, CREAM, WOOD, WOOD_D, WOOD_L, NEIGE, GLACE, ENCRE, VERT, arch_poly, round_poly, pose, mixc  # noqa: E402
from aventures import semer, rnd, finish  # noqa: E402
from defis import arc_plein  # noqa: E402

ICI = os.path.dirname(os.path.abspath(__file__)); RACINE = os.path.join(ICI, "..", "..")
OR = H("#F2BE4E"); CREME_ = H("#FFF4DF"); ROUGE_ = H("#D9485B"); BLEU_ = H("#4F8FE0"); NOIR_ = H("#2E2A48")
V3 = lambda *p: np.array(p, float)


# ------------------------------------------------------------------------------------------------ grandes surfaces
def quads(Q, mat="objet"):
    """[(quatre points, couleur, ombre aux quatre coins ou nombre)] -> une seule piece, faces tournees comme on les donne."""
    V, F_, C = [], [], []
    for p, c, o in Q:
        b = len(V); V += [tuple(x) for x in p]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3)]; o = [o] * 4 if np.isscalar(o) else list(o); C += [(*np.asarray(c, float)[:3], k) for k in o]
    m = Mesh(np.array(V, float), np.array(F_)); m.recompute_normals(); m.c[:] = np.array(C); m.mat = mat; return z2(m, 0)


def sol(x0, x1, z0, z1, motif="parquet", couleurs=("#D9A873", "#CF9B66", "#E2B583"), pas=0.5, graine=1, y=0.0, bords=1.3, ombre=0.30):
    """Un plancher, un damier ou une moquette. Il s'assombrit doucement au pied des murs (fond et cotes)."""
    r = np.random.default_rng(graine); cs = [H(c) if isinstance(c, str) else c for c in couleurs]; Q = []
    om = lambda x, z: 1.0 - ombre * max(0.0, 1.0 - min(x - x0, x1 - x, z - z0) / bords) ** 1.6
    def case(a, b, c, d, co): Q.append((((a, y, d), (b, y, d), (b, y, c), (a, y, c)), co, (om(a, d), om(b, d), om(b, c), om(a, c))))
    if motif == "parquet":
        w = pas * 0.5
        for i, x in enumerate(np.arange(x0, x1 - 1e-6, w)):
            z = z0 - r.uniform(0, 1.6)
            while z < z1:
                L = r.uniform(1.3, 2.2); a, b = max(z, z0), min(z + L, z1)
                if b > a + 0.02:
                    co = cs[int(r.integers(len(cs)))] * r.uniform(0.96, 1.03); n = max(1, int(np.ceil((b - a) / 1.1)))
                    for k in range(n): case(x + 0.006, min(x + w, x1) - 0.006, a + (b - a) * k / n, a + (b - a) * (k + 1) / n - (0.012 if k == n - 1 else 0), co)
                z += L
        Q.append((((x0, y - 0.006, z1), (x1, y - 0.006, z1), (x1, y - 0.006, z0), (x0, y - 0.006, z0)), cs[0] * 0.62, 1.0))
    else:
        for i, x in enumerate(np.arange(x0, x1 - 1e-6, pas)):
            for j, z in enumerate(np.arange(z0, z1 - 1e-6, pas)):
                co = cs[(i + j) % 2] if motif == "damier" else cs[int(r.integers(len(cs)))] * r.uniform(0.985, 1.015)
                case(x, min(x + pas, x1), z, min(z + pas, z1), co)
    return [quads(Q)]


def mur(a, b, h, papier="#F3D9C8", raie="#EFCFBB", bas="#A8744A", corniche="#FFF4DF", hbas=0.95, pas=0.5, trous=(), e=0.14, panneaux=True, zone=0):
    """Un mur de a=(x, z) vers b : papier a rayures, lambris, plinthe et corniche. On le voit depuis la gauche de la marche (l'interieur).
    trous : [(debut, fin, bas, haut)] le long du mur."""
    a, b = np.array(a, float), np.array(b, float); L = float(np.linalg.norm(b - a)); d = (b - a) / L; n_ = np.array([-d[1], d[0]]); P, R_, BA, CO = H(papier), H(raie), H(bas), H(corniche); Q = []
    pt = lambda s, y, o=0.0: (a[0] + d[0] * s + n_[0] * o, y, a[1] + d[1] * s + n_[1] * o)
    om = lambda s, y: (1.0 - 0.26 * max(0.0, 1.0 - min(s, L - s) / 1.2) ** 1.5) * (1.0 - 0.22 * max(0.0, 1.0 - y / 0.9) ** 1.4) * (1.0 - 0.18 * max(0.0, 1.0 - (h - y) / 0.6))
    xs = sorted(set(list(np.round(np.arange(0, L + 1e-6, pas), 4)) + [round(L, 4)] + [round(t[k], 4) for t in trous for k in (0, 1)])); ys = sorted(set([0.0, hbas * 0.5, hbas, h * 0.55, h * 0.8, h] + [round(t[k], 4) for t in trous for k in (2, 3)]))
    for i in range(len(xs) - 1):
        s0, s1 = xs[i], xs[i + 1]
        if s1 - s0 < 1e-3: continue
        for j in range(len(ys) - 1):
            y0, y1 = ys[j], ys[j + 1]; cx, cy = (s0 + s1) / 2, (y0 + y1) / 2
            if any(t[0] < cx < t[1] and t[2] < cy < t[3] for t in trous): continue
            Q.append(((pt(s1, y0), pt(s0, y0), pt(s0, y1), pt(s1, y1)), BA * 0.96 if cy < hbas else (P if int(round(s0 / pas)) % 2 else R_), (om(s1, y0), om(s0, y0), om(s0, y1), om(s1, y1))))
    m = quads(Q)
    c = pt(L / 2, 0, 0.05)
    if np.dot(m.n[0], (n_[0], 0, n_[1])) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    if zone: m.uv2[:, 0] = np.where(np.repeat([((q[0][0][1] + q[0][2][1]) / 2) > hbas for q in Q], 4), zone, 0)
    ms = [m]; ang = np.degrees(np.arctan2(-d[1], d[0])) + 180
    def barre(s0, s1, y, hh, dd, c_, r=0.012): ms.append(B(s1 - s0, hh, dd, 0, 0, 0, 0, c_, r, M=T(*pt((s0 + s1) / 2, y, dd / 2)) @ Ry(ang)))
    troncons = lambda y: [(u, v) for u, v in _hors([(t[0], t[1]) for t in trous if t[2] < y < t[3]], L)]
    for u, v in troncons(hbas): barre(u, v, hbas, 0.07, 0.09, BA * 1.10)
    for u, v in troncons(0.06): barre(u, v, 0.0, 0.14, 0.06, BA * 0.84)
    barre(0, L, h - 0.16, 0.16, 0.12, CO, 0.03); barre(0, L, h - 0.24, 0.05, 0.06, CO * 0.94, 0.01)
    if panneaux:
        k = max(1, int(round(L / 0.95)))
        for i in range(k):
            s = (i + 0.5) * L / k; w = L / k - 0.22
            if all(s + w / 2 < t[0] or s - w / 2 > t[1] or t[2] > hbas for t in trous): ms.append(B(w, hbas - 0.34, 0.03, 0, 0, 0, 0, BA * 1.06, 0.012, M=T(*pt(s, 0.20, 0.012)) @ Ry(ang)))
    return ms


def _hors(trous, L):
    """Ce qui reste d'une longueur quand on enleve des trous."""
    out, x = [], 0.0
    for u, v in sorted(trous):
        if u > x + 0.02: out.append((x, u))
        x = max(x, v)
    if x < L - 0.02: out.append((x, L))
    return out


def salle(rx, rz, h, devant, **k):
    """Le fond et les deux cotes."""
    return mur((-rx, devant), (-rx, -rz), h, **k) + mur((-rx, -rz), (rx, -rz), h, **k) + mur((rx, -rz), (rx, devant), h, **k)


def fenetre(x, y, z, yaw=0.0, w=1.3, h=1.7, ciel=("#8CC4F4", "#FFE3C0"), cadre="#FFF4DF", nuit=False):
    """Une fenetre en arche : le ciel de la ville derriere, des croisillons devant."""
    c = H(cadre); ms = [Ex(arch_poly(w + 0.24, h + 0.16), 0.07, 0, -0.08, 0.0, 0, c, 0.0), Ex(arch_poly(w, h), 0.03, 0, 0, 0.045, 0, H(ciel[0]), 0.0, glow=0.55)]
    ms += [Sp(w * 0.20, 0.11, 0.012, sx * w * 0.20, h * sy, 0.072, 0, WHITE, 12, 5, glow=0.5) for sx, sy in ((-0.8, 0.62), (-0.2, 0.66), (1.0, 0.44))] + [Sp(w * 0.10, w * 0.10, 0.012, w * 0.22, h * 0.74, 0.070, 0, H("#FFF0B8"), 14, 6, glow=0.9)]
    toits = [(-w / 2 + 0.01, 0.0), (-w / 2 + 0.01, h * 0.20), (-w * 0.34, h * 0.30), (-w * 0.20, h * 0.18), (-w * 0.06, h * 0.18), (w * 0.02, h * 0.34), (w * 0.12, h * 0.20), (w * 0.30, h * 0.26), (w / 2 - 0.01, h * 0.15), (w / 2 - 0.01, 0.0)]
    ms += [Ex(toits, 0.012, 0, 0, 0.066, 0, H("#7D74B8"), 0.0, glow=0.25), B(0.035, h - 0.05, 0.03, 0, 0, 0.085, 0, c, 0.004), B(w - 0.03, 0.035, 0.03, 0, h * 0.50, 0.085, 0, c, 0.004), B(w + 0.34, 0.07, 0.20, 0, -0.12, 0.06, 0, c, 0.02)]
    return pose(ms, T(x, y, z) @ Ry(yaw))


def rideau(x, y0, y1, z, w, yaw=0.0, zone=1, c=None, cote=1, plis=7):
    """Un pan de rideau tire sur le cote, retenu par une embrasse d'or."""
    ms = []
    for k in range(plis):
        s = -w / 2 + (k + 0.5) * w / plis; serre = 0.52; ym = y0 + (y1 - y0) * 0.38; xr = lambda q: s * q + cote * (1 - q) * w * 0.34
        ms.append(Tu([(s, y1, 0), (xr(0.90), (y1 + ym) / 2 + 0.2, 0.02), (xr(serre), ym, 0.05), (xr(0.66), y0 + 0.3, 0.03), (xr(0.74), y0 + 0.02, 0.02)], [w / plis * 0.60, w / plis * 0.56, w / plis * 0.36, w / plis * 0.46, w / plis * 0.52], zone, c, 7, n=14))
    ms.append(Tu([(cote * w * 0.34 * 0.48 - w * 0.34, y0 + (y1 - y0) * 0.38, 0.10), (cote * w * 0.34 * 0.48, y0 + (y1 - y0) * 0.36, 0.17), (cote * w * 0.34 * 0.48 + w * 0.34, y0 + (y1 - y0) * 0.38, 0.10)], 0.035, 0, OR, 7, n=9)); return pose(ms, T(x, 0, z) @ Ry(yaw))


def tapis_rond(r, y=0.012, couleurs=("#C9485B", "#F2D58E", "#8C2F4A"), x=0.0, z=0.0, etoile=True, n=64):
    """Un grand tapis rond, avec son lisere et une etoile au milieu."""
    a = np.linspace(0, 2 * PI, n + 1); Q = []; anneau = lambda r0, r1, c, yy: [Q.append((((x + np.cos(a[k]) * r0, yy, z + np.sin(a[k]) * r0), (x + np.cos(a[k + 1]) * r0, yy, z + np.sin(a[k + 1]) * r0), (x + np.cos(a[k + 1]) * r1, yy, z + np.sin(a[k + 1]) * r1), (x + np.cos(a[k]) * r1, yy, z + np.sin(a[k]) * r1)), c, 1.0)) for k in range(n)]
    A, B_, C_ = [H(c) for c in couleurs]; anneau(0.0, r * 0.84, A, y); anneau(r * 0.84, r * 0.90, B_, y); anneau(r * 0.90, r, C_, y)
    if etoile:
        for R0, r0, m, c, yy, ro in ((r * 0.62, r * 0.27, 8, B_, y + 0.004, 0.0), (r * 0.44, r * 0.20, 8, C_, y + 0.008, PI / 8)):
            q = ro - PI / 2 + np.arange(2 * m) * PI / m; rad = np.where(np.arange(2 * m) % 2 == 0, R0, r0); P = np.stack([x + np.cos(q) * rad, z + np.sin(q) * rad], 1)
            for k in range(2 * m): e = P[(k + 1) % (2 * m)]; Q.append((((x, yy, z), (P[k][0], yy, P[k][1]), (e[0], yy, e[1]), (x, yy, z)), c * (1.0 if k % 2 else 0.92), 1.0))
    m = quads(Q)
    f = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]])[:, 1] < 0; m.f[f] = m.f[f][:, ::-1]; m.n[:] = (0, 1, 0); return [m]


def applique(x, y, z, yaw, c="#FFE6B0"):
    return pose([Sp(0.07, 0.09, 0.04, 0, 0, 0.02, 0, OR, 10, 7), Tu([(0, -0.02, 0.04), (0, -0.06, 0.14), (0, 0.02, 0.18)], 0.016, 0, OR, 6, n=8), La([(0.03, 0), (0.10, 0.03), (0.12, 0.12), (0.09, 0.20), (0.05, 0.20), (0.0, 0.12)], 0, 0.02, 0.18, 0, H(c), 14, glow=1.0)], T(x, y, z) @ Ry(yaw))


def cadre(x, y, z, yaw, w, h, fond, dessin, c=OR):
    """Un tableau : dessin est une liste de pieces plates, a z proche de 0,03."""
    return pose([B(w, h, 0.05, 0, -h / 2, 0.0, 0, c, 0.018), B(w - 0.10, h - 0.10, 0.03, 0, -h / 2 + 0.05, 0.018, 0, H(fond), 0.004)] + dessin, T(x, y, z) @ Ry(yaw))


def plante(x, z, k=1.0, pot="#D98A70", zone=0):
    r = np.random.default_rng(int(abs(x * 31 + z * 17) * 10) + 3); ms = [La([(0, 0), (0.17, 0), (0.21, 0.28), (0.235, 0.30), (0.235, 0.35), (0.19, 0.35), (0.18, 0.31), (0, 0.31)], 0, 0, 0, zone, H(pot), 18)]
    for i in range(11): a = i * 2.4; L = r.uniform(0.42, 0.62); ms.append(leaf(L, L * 0.24, T(0, 0.32, 0) @ Ry(np.degrees(a)) @ Rz(r.uniform(28, 74)) @ Rx(-90 + r.uniform(-12, 12)), mixc(H("#4E9A5A"), H("#8CCB72"), np.array([r.uniform()]))[0], 0))
    return pose(ms, T(x, 0, z) @ S(k))


def banquette(w, zone=1, c=None, dos=True):
    """Une banquette rembourree, assise a 0,42."""
    n = max(1, int(round(w / 0.55))); ms = [B(w, 0.16, 0.50, 0, 0.06, 0, 0, WOOD_D, 0.02)] + [B(w / n - 0.03, 0.22, 0.52, -w / 2 + (i + 0.5) * w / n, 0.22, 0.01, zone, c, 0.07, 2) for i in range(n)] + [B(0.07, 0.08, 0.07, sx * (w / 2 - 0.08), 0, sz * 0.18, 0, OR, 0.01) for sx in (-1, 1) for sz in (-1, 1)]
    return ms + ([B(w / n - 0.03, 0.46, 0.13, -w / 2 + (i + 0.5) * w / n, 0.42, -0.24, zone, c, 0.06, 2) for i in range(n)] + [B(w + 0.06, 0.06, 0.10, 0, 0.88, -0.25, 0, OR, 0.02)] if dos else [])


def gradin(x0, x1, z, rangs=2, zone=1, c=None, yaw=0.0, M=None):
    """Des bancs en escalier pour le public, face a +z. Rend (pieces, places)."""
    ms, pl = [], []; w = x1 - x0
    for r in range(rangs):
        y = 0.30 + 0.42 * r; zz = z - 0.86 * r; ms += [B(w, y, 0.86, (x0 + x1) / 2, 0, zz, 0, WOOD_D if r % 2 else WOOD, 0.015), B(w - 0.10, 0.09, 0.42, (x0 + x1) / 2, y, zz - 0.12, zone, c, 0.03)]
        n = int(w / 0.82); pl += [(x0 + (k + 0.5) * w / n, y + 0.09, zz - 0.10) for k in range(n)]
    return ms, pl


# ------------------------------------------------------------------------------------------------ 7. les chaises musicales
def piano_droit():
    ms = [B(1.46, 1.16, 0.46, 0, 0, 0, 0, H("#6B3F2E"), 0.03), B(1.54, 0.07, 0.54, 0, 1.16, 0, 0, H("#7F4C36"), 0.02), B(1.40, 0.10, 0.34, 0, 0.66, 0.34, 0, H("#7F4C36"), 0.02), B(1.30, 0.34, 0.02, 0, 0.78, 0.235, 1, None, 0.01), B(0.10, 0.66, 0.10, -0.62, 0, 0.42, 0, H("#6B3F2E"), 0.02), B(0.10, 0.66, 0.10, 0.62, 0, 0.42, 0, H("#6B3F2E"), 0.02)]
    ms += [B(0.052, 0.025, 0.20, -0.60 + 0.0545 * k, 0.76, 0.39, 0, WHITE, 0.004) for k in range(23)] + [B(0.030, 0.03, 0.12, -0.573 + 0.0545 * k, 0.775, 0.35, 0, NOIR_, 0.004) for k in range(22) if k % 7 not in (2, 6)]
    ms += [B(0.50, 0.30, 0.02, 0, 0.86, 0.26, 0, CREME_, 0.006, M=None)] + [B(0.40, 0.012, 0.004, 0, 0.92 + 0.05 * k, 0.273, 0, NOIR_, 0.001) for k in range(4)] + pose(note(0.34), T(-0.10, 0.92, 0.275) @ S(1, 1, 0.3)) + [St(0.09, x, 0.94, 0.25, 0, OR, 0.02) for x in (-0.46, 0.46)]
    return ms + [Cy(0.045, 0.045, 0.20, x, 1.23, 0.05, 0, CREME_, 10) for x in (-0.55, 0.55)] + [Sp(0.03, 0.055, 0.03, x, 1.49, 0.05, 0, H("#FFD98A"), 8, 6, glow=1.0) for x in (-0.55, 0.55)] + [La([(0, 0), (0.09, 0), (0.09, 0.02), (0, 0.03)], x, 1.225, 0.05, 0, OR, 14) for x in (-0.55, 0.55)]


def r_chaises():
    rx, rz, h, dv = 7.6, 7.4, 4.2, 7.6; K = dict(papier="#8C3A52", raie="#9A4560", bas="#5E3328", corniche="#F2D08A")
    fixe = sol(-rx, rx, -rz, dv, "parquet", ("#C98F5E", "#BC8252", "#D69C6B"), 0.5, 3) + tapis_rond(4.9, 0.012, ("#5B3A86", "#F2D58E", "#3E2766"), 0, -0.9)
    murs = salle(rx, rz, h, dv, **K)
    for x in (-5.3, 5.3): murs += fenetre(x, 1.35, -rz + 0.03, 0, 1.3, 1.9) + rideau(x - 0.86, 0.06, 3.55, -rz + 0.22, 0.62, 0, 1, None, -1) + rideau(x + 0.86, 0.06, 3.55, -rz + 0.22, 0.62, 0, 1, None, 1) + [Cy(0.035, 0.035, 2.6, 0, 0, 0, 0, OR, 9, M=T(x + 1.3, 3.58, -rz + 0.22) @ Rz(90))]
    # la petite scene du Maestro
    deco = [La([(0, 0), (2.5, 0), (2.56, 0.05), (2.5, 0.34), (2.42, 0.38), (0, 0.38)], 0, 0, -rz + 0.10, 0, H("#7A4A34"), 48), La([(2.505, 0.10), (2.53, 0.12), (2.505, 0.30)], 0, 0, -rz + 0.10, 0, OR, 48)] + pose(piano_droit(), T(0.0, 0.38, -rz + 0.95) @ S(1.12))
    deco += rideau(-2.35, 0.38, 3.75, -rz + 0.36, 1.5, 0, 1, None, -1, 11) + rideau(2.35, 0.38, 3.75, -rz + 0.36, 1.5, 0, 1, None, 1, 11)
    for k in range(7): x = -2.7 + 0.9 * k; deco.append(Tu([(x - 0.45, 3.86, -rz + 0.42), (x, 3.42, -rz + 0.50), (x + 0.45, 3.86, -rz + 0.42)], [0.10, 0.20, 0.10], 1, None, 8, n=10))
    deco += [B(6.4, 0.16, 0.24, 0, 3.84, -rz + 0.40, 0, OR, 0.04)] + pose(note(1.5), T(0, 2.45, -rz + 0.14)) + pose(note(0.9), T(-0.95, 2.25, -rz + 0.14) @ Rz(10)) + pose(note(0.9), T(0.90, 2.30, -rz + 0.14) @ Rz(-12))
    places = []
    for s in (-1, 1):
        g, pl = gradin(-4.6, 2.2, 0, 2, 3); M = T(s * (rx - 1.35), 0, 0) @ Ry(-90 * s); deco += pose(g, M)
        for p in pl: q = M @ np.array([*p, 1.0]); places.append([round(float(q[0]), 2), round(float(q[1]), 2), round(float(q[2]), 2), -90 * s])
        deco += applique(s * (rx - 0.02), 2.6, 3.4, -90 * s) + applique(s * (rx - 0.02), 2.9, -1.2, -90 * s) + plante(s * 6.7, 4.4, 1.25, "#F2D08A") + applique(s * 3.6, 2.5, -rz + 0.02, 0)
    lustre = [Cy(0.02, 0.02, 1.2, 0, 0.35, 0, 0, OR, 6), La([(0, 0.30), (0.10, 0.26), (0.20, 0.10), (0.10, -0.06), (0, -0.10)], 0, 0.1, 0, 0, OR, 18)] + [Tu([(0, 0.18, 0), (np.cos(a) * 0.55, -0.02, np.sin(a) * 0.55), (np.cos(a) * 0.95, 0.20, np.sin(a) * 0.95)], 0.028, 0, OR, 6, n=10) for a in np.linspace(0, 2 * PI, 9)[:-1]] + [Sp(0.06, 0.10, 0.06, np.cos(a) * 0.95, 0.34, np.sin(a) * 0.95, 0, H("#FFE9B8"), 9, 7, glow=1.0) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    return dict(salle=("nu", fixe + murs), decor=deco, chaise=chaise_musique(1.0), lustre=lustre), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.4, 0.46], porte=[0, 5.9], sortie=[0, 7.0], comptoir=[-5.4, 4.9, 38], etagere=[5.6, 4.9, -40], fixes=[["salle", False], ["decor", True]], tourne=[["lustre", 0, 4.6, -0.9, 0.02]],
        humeur=dict(ciel="#FFE9D6", sol="#B9826A", bord="#FFD9A8", soleil="#FFEFD0", force=0.94, fond="#3A1F38"), boites=[[0, -rz + 0.5, 2.5, 1.15], [-(rx - 1.6), -1.2, 1.0, 3.5], [rx - 1.6, -1.2, 1.0, 3.5]], ronds=[[-6.7, 4.4, 0.35], [6.7, 4.4, 0.35]], public=places,
        lumieres=[[0, 3.6, -0.9, "#FFE3B0", 1.1, 9.0], [-5.6, 2.8, 3.0, "#FFD9A0", 0.8, 6.0], [5.6, 2.8, 3.0, "#FFD9A0", 0.8, 6.0], [0, 2.8, -5.4, "#FFC9D8", 0.9, 5.5]])


# ------------------------------------------------------------------------------------------------ 4. la piste de danse
def platine():
    """La table du DJ : deux platines, une console, une facade qui brille."""
    ms = [B(3.0, 1.00, 0.80, 0, 0, 0, 0, H("#2C2450"), 0.05), B(3.16, 0.09, 0.96, 0, 1.0, 0, 0, H("#453A78"), 0.03)]
    for k in range(9): hh = 0.30 + 0.34 * abs(np.sin(k * 1.3 + 0.5)); ms.append(B(0.20, hh, 0.03, -1.28 + 0.32 * k, 0.14, 0.41, 0, [H("#FF7FB0"), H("#7BE0F5"), H("#FFE08A")][k % 3], 0.02, glow=1.0))
    for s in (-1, 1): ms += [Cy(0.34, 0.34, 0.05, s * 0.88, 1.09, 0, 0, H("#1E1838"), 30), Cy(0.30, 0.30, 0.02, s * 0.88, 1.14, 0, 0, NOIR_, 30), Cy(0.10, 0.10, 0.025, s * 0.88, 1.145, 0, 1 if s < 0 else 3, None, 20), Tu([(s * 0.88 + 0.30, 1.16, -0.26), (s * 0.88 + 0.26, 1.24, -0.10), (s * 0.88 + 0.12, 1.19, 0.10)], 0.016, 0, METAL, 6)]
    ms += [B(0.62, 0.07, 0.56, 0, 1.09, 0, 0, H("#6B5DB0"), 0.02)] + [B(0.03, 0.04, 0.16, -0.20 + 0.10 * k, 1.16, 0.10, 0, WHITE, 0.006) for k in range(5)] + [Cy(0.028, 0.024, 0.04, -0.20 + 0.10 * k, 1.16, -0.12, 0, [H("#FF7FB0"), H("#7BE0F5"), H("#FFE08A"), H("#8FF0B0"), H("#C9A2FF")][k], 9, glow=0.8) for k in range(5)]
    return ms


def enceinte(k=1.0):
    ms = [B(0.92, 1.70, 0.72, 0, 0, 0, 0, H("#2C2450"), 0.06), B(0.80, 1.56, 0.03, 0, 0.07, 0.36, 0, H("#3A3068"), 0.02)]
    for y, r in ((0.46, 0.31), (1.10, 0.24), (1.46, 0.10)): ms += [La([(r, 0), (r + 0.045, 0.02), (r + 0.045, 0.06), (r, 0.07)], 0, 0, 0, 1 if y < 1.3 else 3, None, 28, M=T(0, y, 0.36) @ Rx(90)), La([(0, 0.0), (r * 0.35, 0.02), (r, 0.05)], 0, 0, 0, 0, H("#1A1530"), 24, M=T(0, y, 0.36) @ Rx(90)), Sp(r * 0.32, r * 0.32, 0.05, 0, y, 0.385, 0, H("#5A4C98"), 14, 8)]
    return pose(ms, S(k))


def neon_trait(P, c, r=0.035): return [Tu(P, r, 0, H(c), 7, glow=1.0)]


def r_danse():
    rx, rz, h, dv = 7.8, 7.2, 4.6, 7.4
    fixe = sol(-rx, rx, -rz, dv, "damier", ("#3A2F66", "#443878"), 0.65, 5, ombre=0.45) + salle(rx, rz, h, dv, papier="#3B2E73", raie="#43357F", bas="#2A2156", corniche="#FF7FB0", panneaux=False)
    deco = [B(10.5, 0.05, 7.5, 0, 0.0, -0.9, 0, H("#1E1838"), 0.02)]
    for s in (-1, 1): deco += neon_trait([(-5.25, 0.07, -0.9 + s * 3.75), (5.25, 0.07, -0.9 + s * 3.75)], "#FF7FB0", 0.03) + neon_trait([(s * 5.25, 0.07, -4.65), (s * 5.25, 0.07, 2.85)], "#7BE0F5", 0.03)
    # le fond : la scene du DJ
    deco += [B(5.4, 0.40, 1.9, 0, 0, -rz + 1.0, 0, H("#4A3D86"), 0.05), B(5.5, 0.06, 0.05, 0, 0.30, -rz + 1.96, 0, H("#FFE08A"), 0.01, glow=1.0)] + pose(platine(), T(0, 0.40, -rz + 1.05)) + pose(enceinte(1.25), T(-3.75, 0, -rz + 0.75) @ Ry(16)) + pose(enceinte(1.25), T(3.75, 0, -rz + 0.75) @ Ry(-16))
    for k, (r, c) in enumerate(((1.55, "#FF7FB0"), (1.25, "#FFE08A"), (0.95, "#7BE0F5"))): deco += neon_trait([(np.cos(a) * r, 2.75 + np.sin(a) * r * 0.92, -rz + 0.10) for a in np.linspace(-0.30, PI + 0.30, 33)], c, 0.045)
    deco += pose(note(1.5, 0, H("#FFFFFF"), 1.0), T(0, 2.45, -rz + 0.10))
    for s in (-1, 1):
        for k in range(4): z = -5.6 + 2.5 * k; deco += neon_trait([(s * (rx - 0.06), 1.2, z), (s * (rx - 0.06), 2.5, z + 0.9), (s * (rx - 0.06), 1.7, z + 1.1), (s * (rx - 0.06), 3.1, z + 2.0)], ("#7BE0F5", "#FF7FB0", "#FFE08A", "#B69CF5")[k], 0.035)
        deco += pose(banquette(2.6, 1), T(s * (rx - 0.45), 0, -1.6) @ Ry(-90 * s)) + pose(banquette(2.0, 3), T(s * (rx - 0.45), 0, 1.4) @ Ry(-90 * s)) + [Cy(0.30, 0.30, 0.04, s * (rx - 1.35), 0.44, 0.10, 0, H("#FFF6FF"), 22), Cy(0.05, 0.05, 0.44, s * (rx - 1.35), 0, 0.10, 0, METAL, 10), Cy(0.22, 0.22, 0.03, s * (rx - 1.35), 0, 0.10, 0, METAL, 18)] + [Cy(0.055, 0.075, 0.17, s * (rx - 1.35) + dx, 0.48, 0.10 + dz, 0, H(c), 12, glow=0.4) for dx, dz, c in ((-0.10, 0.05, "#FF9EC8"), (0.09, -0.06, "#9EEAFF"))]
        deco += [B(0.16, 0.16, 0.30, s * 2.6, 4.32, -2.4, 0, NOIR_, 0.03), La([(0.09, 0), (0.15, 0.16), (0.13, 0.17), (0, 0.10)], 0, 0, 0, 0, H("#FFF0B8"), 16, M=T(s * 2.6, 4.30, -2.3) @ Rx(140), glow=0.9), B(0.16, 0.16, 0.30, s * 5.0, 4.32, -2.4, 0, NOIR_, 0.03), La([(0.09, 0), (0.15, 0.16), (0.13, 0.17), (0, 0.10)], 0, 0, 0, 0, H("#FFB8D8"), 16, M=T(s * 5.0, 4.30, -2.3) @ Rx(140), glow=0.9)]
    deco += [Cy(0.05, 0.05, 2 * rx - 0.4, 0, 0, 0, 0, METAL, 10, M=T(rx - 0.2, 4.45, -2.45) @ Rz(90))]
    for s in (-1, 1): deco += [St(0.34, s * 5.7, 3.1, -rz + 0.08, 0, H("#FFE08A"), 0.05, glow=1.0), St(0.20, s * 6.5, 2.4, -rz + 0.08, 0, H("#FF9EC8"), 0.04, glow=1.0), St(0.22, s * 5.1, 2.3, -rz + 0.08, 0, H("#9EEAFF"), 0.04, glow=1.0)]
    d = [B(0.94, 0.06, 0.94, 0, 0, 0, 0, WHITE, 0.03)]
    return dict(salle=("nu", fixe), decor=deco, dalle=("nu", d), facettes=boule_facettes(0.72, 0.9) + [Cy(0.02, 0.02, 1.3, 0, 0.70, 0, 0, METAL, 6)]), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.2, 0.46], porte=[0, 5.6], sortie=[0, 6.8], comptoir=[-5.6, 4.9, 38], etagere=[5.7, 4.8, -40], fixes=[["salle", False], ["decor", True]], tourne=[["facettes", 0, 3.75, -0.9, 0.08]],
        humeur=dict(ciel="#8F7BD8", sol="#5A3F9A", bord="#FF9ED0", soleil="#D9C8FF", force=0.66, fond="#1A1438"), boites=[[0, -rz + 1.0, 2.7, 1.0], [-3.75, -rz + 0.75, 0.7, 0.6], [3.75, -rz + 0.75, 0.7, 0.6]] + [[s * (rx - 0.5), -0.2, 0.45, 2.9] for s in (-1, 1)], ronds=[[s * (rx - 1.35), 0.10, 0.32] for s in (-1, 1)],
        lumieres=[[0, 3.4, -0.9, "#FFB8E0", 1.5, 9.0], [-4.6, 2.6, -3.6, "#7BE0F5", 1.3, 6.5], [4.6, 2.6, -3.6, "#FF7FB0", 1.3, 6.5], [-5.4, 2.6, 4.4, "#FFE0A0", 1.1, 5.5], [5.4, 2.6, 4.4, "#FFE0A0", 1.1, 5.5], [0, 2.2, -5.6, "#FFE08A", 1.0, 4.5]])


# ------------------------------------------------------------------------------------------------ 8. le bowling
PISTE_L = 1.06; PISTE_E = 1.56                                                # largeur d'une piste ; ecart entre deux pistes
def r_bowling():
    rx, rz, h, dv = 7.4, 11.4, 4.2, 8.6; z0, z1 = -10.2, 2.4
    fixe = sol(-rx, rx, z1, dv, "parquet", ("#C98F5E", "#BC8252", "#D69C6B"), 0.5, 3) + salle(rx, rz, h, dv, papier="#3E4F9E", raie="#4659AE", bas="#F0705E", corniche="#FFE3A0", hbas=0.7)
    Q = []; om = lambda z: 1.0 - 0.35 * max(0.0, (-8.6 - z) / 1.6)
    Q.append((((-rx, -0.09, z1), (rx, -0.09, z1), (rx, -0.09, -rz), (-rx, -0.09, -rz)), H("#3A3560"), 1.0))
    for k in range(6):
        x = (k - 2.5) * PISTE_E; w = PISTE_L / 2
        for i in range(8):
            a, b = x - w + PISTE_L * i / 8, x - w + PISTE_L * (i + 1) / 8
            for z in np.arange(z0, z1 - 0.01, 0.9): zz = min(z + 0.9, z1); Q.append((((a + 0.003, 0.0, zz), (b - 0.003, 0.0, zz), (b - 0.003, 0.0, z), (a + 0.003, 0.0, z)), H("#F0C98E") * (0.94 + 0.06 * ((i * 7 + k) % 3) / 2), (om(zz), om(zz), om(z), om(z))))
        for i in range(-2, 3): zt = -1.7 - 0.28 * abs(i) + 0.0; xt = x + i * 0.20; Q.append((((xt - 0.045, 0.006, zt + 0.16), (xt + 0.045, 0.006, zt + 0.16), (xt, 0.006, zt - 0.10), (xt, 0.006, zt - 0.10)), H("#D9584F"), 1.0))      # les fleches
        Q.append((((x - w, 0.005, z1 - 0.02), (x + w, 0.005, z1 - 0.02), (x + w, 0.005, z1 - 0.10), (x - w, 0.005, z1 - 0.10)), NOIR_, 1.0))      # la ligne de faute
    fixe.append(quads(Q)); deco = []
    for k in range(6):                                                       # les rigoles
        for s in (-1, 1):
            x = (k - 2.5) * PISTE_E + s * (PISTE_L / 2 + 0.115); A = np.linspace(PI, 2 * PI, 7); V = [(x + np.cos(a) * 0.115, 0.0 + np.sin(a) * 0.085, z) for z in (z1, z0) for a in A]; m = Mesh(np.array(V), grid_faces(2, 7)); m.recompute_normals()
            if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(H("#8A86B4")); m.mat = "objet"; fixe.append(z2(m))
    for k in range(7): x = (k - 3) * PISTE_E; deco += [B(0.20, 0.10, z1 - z0, x, 0, (z0 + z1) / 2, 0, H("#6B5DB0"), 0.03)]
    for k in range(6):                                                       # la fosse aux quilles et son masque
        x = (k - 2.5) * PISTE_E; deco += [B(0.20, 1.25, 1.5, x - PISTE_E / 2, 0, z0 + 0.0, 0, H("#4659AE"), 0.02)] + ([B(0.20, 1.25, 1.5, x + PISTE_E / 2, 0, z0, 0, H("#4659AE"), 0.02)] if k == 5 else []) + [B(PISTE_E - 0.2, 1.2, 0.05, x, 0, z0 - 0.72, 0, H("#1E1838"), 0.01)]
    deco += [B(2 * rx - 0.1, 1.75, 0.16, 0, 1.15, z0 + 0.78, 1, None, 0.05), B(2 * rx - 0.1, 0.07, 0.20, 0, 1.12, z0 + 0.78, 0, H("#FFE08A"), 0.02, glow=0.9), B(2 * rx - 0.1, 0.07, 0.20, 0, 2.86, z0 + 0.78, 0, H("#FFE08A"), 0.02, glow=0.9)]
    for k in range(6): x = (k - 2.5) * PISTE_E; deco += pose(quille(2.7), T(x - 0.20, 1.45, z0 + 0.90) @ Rz(12) @ S(1, 1, 0.35)) + pose(boule_bowling(0.24, 0, [H("#5B6FE0"), H("#63C7A0"), H("#FFC94D"), H("#E9709F"), H("#8F7EE6"), H("#4FA8E0")][k]), T(x + 0.24, 1.42, z0 + 0.92) @ S(1, 1, 0.4))
    for k in range(24): deco.append(Sp(0.055, 0.055, 0.04, -7.0 + k * 0.61, 2.72, z0 + 0.88, 0, [H("#FFE08A"), H("#FF9EC8"), H("#9EEAFF")][k % 3], 8, 6, glow=1.0))
    # l'accueil : retour des boules, banquettes
    for s in (-1, 1):
        for k in range(3): deco += applique(s * (rx - 0.02), 2.5, -7.5 + 4.6 * k, -90 * s, "#FFE0A8")
        deco += pose(banquette(3.0, 3), T(s * (rx - 0.45), 0, 3.9) @ Ry(-90 * s)) + plante(s * 6.7, 6.5, 1.2, "#5B6FE0")
    r = [B(0.52, 0.36, 2.3, 0, 0, 0, 0, H("#5B6FE0"), 0.10, 2), B(0.34, 0.08, 2.1, 0, 0.34, 0, 0, NOIR_, 0.03)] + [m for k, c in enumerate(("#F0705E", "#63C7A0", "#FFC94D", "#E9709F", "#8F7EE6", "#4FA8E0")) for m in pose(boule_bowling(0.155, 0, H(c)), T(0, 0.36, -0.80 + 0.32 * k) @ Ry(40 * k))]
    for k in range(3): deco += pose([m for m in [q for q in r]] if False else _copie(r), T((k - 1) * 2 * PISTE_E, 0, 3.75))
    return dict(salle=("nu", fixe), decor=deco, quille=quille(1.34), boule=boule_bowling(0.17, 1), balai=[B(PISTE_L + 0.1, 0.34, 0.05, 0, 0, 0, 1, None, 0.02), B(PISTE_L + 0.1, 0.05, 0.07, 0, 0.32, 0, 0, OR, 0.01)], fleche=[Ex([(-0.05, 0), (0.05, 0), (0.05, 0.75), (0.15, 0.75), (0, 1.0), (-0.15, 0.75), (-0.05, 0.75)], 0.02, 0, 0, 0, 0, H("#FFE08A"), 0.0, M=Rx(-90), glow=1.0)]), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.0, 0.42], porte=[0, 6.4], sortie=[0, 8.0], comptoir=[-5.2, 6.2, 40], etagere=[5.3, 6.1, -42], fixes=[["salle", False], ["decor", True]], piste=[PISTE_L, PISTE_E, z0, z1],
        humeur=dict(ciel="#DCE4FF", sol="#A88A9A", bord="#FFD0A8", soleil="#FFF0DC", force=0.90, fond="#1F1A3E"), boites=[[0, -4.2, rx, 6.5]] + [[(k - 1) * 2 * PISTE_E, 3.75, 0.32, 1.2] for k in range(3)] + [[s * (rx - 0.45), 3.9, 0.5, 1.6] for s in (-1, 1)], ronds=[[-6.7, 6.5, 0.34], [6.7, 6.5, 0.34]],
        lumieres=[[-3.6, 3.2, 4.6, "#FFE3B0", 1.0, 7.5], [3.6, 3.2, 4.6, "#FFE3B0", 1.0, 7.5], [-3.6, 2.6, -8.6, "#FFF0D0", 1.3, 6.0], [3.6, 2.6, -8.6, "#FFF0D0", 1.3, 6.0], [0, 3.0, -2.4, "#C8D4FF", 0.8, 8.0]])


def _copie(ms):
    import copy
    return copy.deepcopy(ms)


# ------------------------------------------------------------------------------------------------ 2. la boule a neige
def sapin(k=1.0, neige=True):
    ms = [Cy(0.10, 0.08, 0.34, 0, 0, 0, 0, WOOD_D, 9)]
    for i, (y, r, hh) in enumerate(((0.26, 0.66, 0.66), (0.66, 0.52, 0.58), (1.04, 0.36, 0.52))): ms.append(Cy(r, 0.04, hh, 0, y, 0, 0, mixc(H("#3E8A66"), H("#7FC79A"), np.array([i / 2]))[0], 14)); ms.append(La([(r * 0.98, 0.02), (r * 1.02, 0.05), (r * 0.60, hh * 0.46), (r * 0.50, hh * 0.46)], 0, y, 0, 0, NEIGE, 14)) if neige else None
    return pose(ms + [St(0.13, 0, 1.68, 0, 0, OR, 0.04, glow=0.7)], S(k))


def mur_neige():
    """Un mur de blocs de neige, large de 1,5 m."""
    r = np.random.default_rng(8); ms = []
    for j in range(3):
        n = 4 if j % 2 == 0 else 3
        for i in range(n): w = 1.5 / 4; x = (-0.75 + (i + 0.5) * w) if j % 2 == 0 else (-0.75 + (i + 1.0) * w); ms.append(B(w - 0.02, 0.27, 0.40, x + r.uniform(-0.01, 0.01), 0.265 * j, r.uniform(-0.02, 0.02), 0, mixc(NEIGE, H("#D6EBFA"), np.array([r.uniform()]))[0], 0.07, 2))
    return ms + [Sp(0.16, 0.10, 0.18, x, 0.03, 0.10, 0, NEIGE, 10, 6) for x in (-0.66, 0.1, 0.62)]


def r_neige():
    R = 9.4; rx, rz, h, dv = 13.0, 13.8, 8.0, 13.0; rg = np.random.default_rng(12)
    bosse = lambda x, z: 0.0
    V, F_, C = [], [], []; n = 72; rs = [0.0, 1.2, 2.6, 4.0, 5.4, 6.8, 8.0, 8.8, R]
    for i, r in enumerate(rs):
        for k in range(n): a = 2 * PI * k / n; V.append((np.sin(a) * r, 0.0, np.cos(a) * r)); w = 0.5 + 0.5 * np.sin(a * 5 + r * 1.3) * np.cos(a * 3 - r); C.append((*mixc(NEIGE, H("#DCEEFB"), np.array([0.25 + 0.55 * w]))[0], 1.0 - 0.22 * max(0, (r - 7.6) / 1.8)))
    for i in range(len(rs) - 1):
        for k in range(n): a, b, c, d = i * n + k, i * n + (k + 1) % n, (i + 1) * n + k, (i + 1) * n + (k + 1) % n; F_ += [(a, c, d), (a, d, b)]
    m = Mesh(np.array(V, float), np.array(F_)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]
    m.n[:] = (0, 1, 0); m.c[:] = np.array(C); m.mat = "objet"; sol_ = [z2(m)]
    # le socle d'or, le quai d'accueil devant
    sol_ += sol(-6.2, 6.2, 9.2, dv + 1.0, "parquet", ("#B98A5E", "#AC7D52", "#C6986C"), 0.5, 9, ombre=0.0)
    ring_ = [La([(R - 0.05, 0.0), (R + 0.10, 0.10), (R + 0.42, 0.14), (R + 0.52, 0.02), (R + 0.52, -0.5)], 0, 0, 0, 0, OR, 96)]
    deco = list(ring_)
    for q in np.linspace(0, 2 * PI, 25)[:-1]:                                # les reflets du verre : de fins arceaux, au fond seulement. Devant ou au-dessus, ils passaient entre la camera et les joueurs
        if np.cos(q) > -0.20: continue
        deco.append(Tu([(np.sin(q) * (R + 0.28) * np.sin(t), (R + 0.2) * 0.86 * np.cos(t) + 0.10, np.cos(q) * (R + 0.28) * np.sin(t)) for t in np.linspace(0.80, PI / 2, 14)], 0.036, 0, H("#DDF1FF"), 5, glow=0.35))
    for y, k in ((2.6, 0.95), (4.9, 0.79)): deco.append(Tu([(np.sin(q) * (R + 0.28) * k, y, np.cos(q) * (R + 0.28) * k) for q in np.linspace(1.80, 2 * PI - 1.80, 41)], 0.026, 0, H("#DDF1FF"), 5, glow=0.3))
    obst = []                                                                # ce qui abrite : un bonhomme geant, des sapins, des congeres
    deco += pose(bonhomme(2.7), T(0, 0, -0.2)); obst.append([0, -0.2, 0.78])
    for x, z, k in ((-4.2, -4.6, 1.35), (4.2, -4.6, 1.35), (-4.4, 4.0, 1.2), (4.4, 4.0, 1.2), (-7.6, -2.6, 1.5), (7.6, -2.6, 1.5), (0, -7.4, 1.7), (-1.6, -8.2, 1.2), (1.7, -8.3, 1.25)): deco += pose(sapin(k), T(x, 0, z) @ Ry(x * 30)); obst.append([x, z, 0.50 * k])
    for x, z, r in ((-2.9, 0.4, 0.72), (2.9, 0.4, 0.72), (-1.2, 4.9, 0.6), (1.2, 4.9, 0.6), (-1.6, -4.0, 0.66), (1.6, -4.0, 0.66), (-6.2, 1.9, 0.6), (6.2, 1.9, 0.6)):
        for k in range(4): a = k * 1.9; deco.append(Sp(r * 0.62, r * (0.52 + 0.10 * (k % 2)), r * 0.60, x + np.cos(a) * r * 0.45, r * 0.18, z + np.sin(a) * r * 0.45, 0, NEIGE, 16, 10))
        obst.append([x, z, r])
    for s, z_ in ((-1, 1), (1, 3)):                                          # les deux camps
        deco += [La([(0, 0), (1.25, 0), (1.25, 0.03), (1.12, 0.05), (0, 0.05)], s * 6.9, 0, 0.0, z_, None, 36), La([(1.16, 0.04), (1.28, 0.06), (1.16, 0.09)], s * 6.9, 0, 0.0, 0, WHITE, 36)] + [Cy(0.045, 0.035, 2.5, s * 8.3, 0, -0.9, 0, WHITE, 9), Ex([(0, 0), (0.95, -0.26), (0, -0.55)], 0.03, s * 8.3 + 0.03 if s < 0 else s * 8.3 - 0.98, 2.42, -0.9, z_, None, 0.004, M=None if s < 0 else T(0.95, 0, 0) @ S(-1, 1, 1) if False else None), Sp(0.07, 0.07, 0.07, s * 8.3, 2.54, -0.9, 0, OR, 10, 8)]; obst.append([s * 8.3, -0.9, 0.2])
    for k in range(40): a = rg.uniform(0.9, 2 * PI - 0.9); r = rg.uniform(7.2, 9.0); deco.append(Sp(rg.uniform(0.2, 0.42), rg.uniform(0.07, 0.15), rg.uniform(0.2, 0.42), np.sin(a) * r, 0.0, np.cos(a) * r, 0, NEIGE, 9, 5))
    boule = [Sp(0.15, 0.15, 0.15, 0, 0, 0, 0, NEIGE, 12, 8)]
    sac = [La([(0, 0), (0.30, 0), (0.36, 0.10), (0.30, 0.26), (0.20, 0.30), (0, 0.30)], 0, 0, 0, 0, H("#B98A5E"), 18)] + [Sp(0.11, 0.11, 0.11, x, 0.34 + y, z, 0, NEIGE, 10, 7) for x, y, z in ((0, 0.06, 0), (0.13, 0, 0.05), (-0.12, 0, 0.06), (0.02, 0, -0.13))]
    deco += pose(_copie(sac), T(-4.4, 0, 10.3)) + pose(_copie(sac), T(4.5, 0, 10.2)) + pose(sapin(1.0), T(-5.7, 0, 9.9)) + pose(sapin(1.0), T(5.8, 0, 9.8))
    return dict(salle=("nu", sol_), decor=deco, mur_neige=mur_neige(), bonhomme=bonhomme(1.25), boule=boule), dict(
        dim=[rx, rz, h, dv], vue=[8.4, 0.44], porte=[0, 11.2], sortie=[0, 12.4], comptoir=[-3.4, 11.4, 34], etagere=[3.7, 11.3, -36], fixes=[["salle", False], ["decor", True]], rond=[R - 0.25],
        humeur=dict(ciel="#F0F8FF", sol="#C8E2F4", bord="#FFFFFF", soleil="#FFF8EA", force=1.00, fond="#9CCDF2"), ciel=dict(zenith="#6FB0E8", horizon="#E4F4FF", lueur="#FFF2DC", nuage_clair="#FFFFFF", nuage_ombre="#C9DEF2", couverture=0.55), ronds=obst + [[-5.7, 9.9, 0.45], [5.8, 9.8, 0.45]], anneau=[R + 2.55, 2.5, 0.70], boites=[[-6.9, 11.8, 0.6, 2.6], [6.9, 11.8, 0.6, 2.6]],
        lumieres=[[-3.0, 2.8, 10.8, "#FFE3B0", 0.9, 5.5], [3.0, 2.8, 10.8, "#FFE3B0", 0.9, 5.5]])


# ------------------------------------------------------------------------------------------------ 10. la patinoire (le terrain du stade, en glace)
def r_patinoire():
    import stade as ST
    FX, FZ, CZ = ST.FX, ST.FZ, -4.6; r = np.random.default_rng(21); Q = []
    for x in np.arange(-FX - 0.2, FX + 0.19, 1.0):
        for z in np.arange(-FZ - 0.2, FZ + 0.19, 1.0):
            a, b, c, d = x, min(x + 1.0, FX + 0.2), z, min(z + 1.0, FZ + 0.2); k = lambda u, v: 0.5 + 0.5 * np.sin(u * 0.9 + v * 0.7) * np.cos(v * 1.1 - u * 0.4); co = mixc(H("#DDF1FC"), H("#F6FCFF"), np.array([k(x, z)]))[0]
            Q.append((((a, 0, d), (b, 0, d), (b, 0, c), (a, 0, c)), co, [1.0 - 0.16 * max(0, abs(u) / (FX + 0.2) - 0.86) / 0.14 - 0.14 * max(0, abs(v) / (FZ + 0.2) - 0.80) / 0.20 for u, v in ((a, d), (b, d), (b, c), (a, c))]))
    glace = [quads(Q)]
    for k in range(46):                                                      # les traces des lames
        x, z = r.uniform(-FX + 1, FX - 1), r.uniform(-FZ + 0.8, FZ - 0.8); a = r.uniform(0, 2 * PI); L = r.uniform(0.8, 2.4); c_ = r.uniform(-0.8, 0.8); P = [(np.clip(x + np.cos(a + c_ * t) * L * t, -FX, FX), 0.003, np.clip(z + np.sin(a + c_ * t) * L * t, -FZ, FZ)) for t in np.linspace(0, 1, 9)]; glace.append(Tu(P, 0.008, 0, H("#C3E2F5"), 4, n=9))
    e, y = 0.10, 0.006; R_, B_ = H("#E0574E"), H("#4F8FE0"); ligne = [B(e * 1.6, y, 2 * FZ, 0, 0, 0, 0, R_, r=0)] + [B(e * 1.6, y, 2 * FZ, s * 4.4, 0, 0, 0, B_, r=0) for s in (-1, 1)] + [B(e * 0.7, y, 2 * FZ, s * (FX - 0.9), 0, 0, 0, R_, r=0) for s in (-1, 1)]
    for cx, cz, rr, c in ((0, 0, 1.7, B_), (-7.4, -3.3, 1.15, R_), (-7.4, 3.3, 1.15, R_), (7.4, -3.3, 1.15, R_), (7.4, 3.3, 1.15, R_)): ligne += [Tu([(cx + np.cos(a) * rr, y * 0.6, cz + np.sin(a) * rr) for a in np.linspace(0, 2 * PI, 41)], 0.042, 0, c, 4, n=41), La([(0, 0), (0.16, 0), (0.16, 0.008), (0, 0.008)], cx, 0, cz, 0, c, 18)]
    for s in (-1, 1):
        F3 = [(s * (FX - 0.9), y * 0.7, 0)] + [(s * (FX - 0.9 - np.cos(a) * 1.5), y * 0.7, np.sin(a) * 1.9) for a in np.linspace(-PI / 2, PI / 2, 17)]; m = Mesh(np.array(F3), np.array([(0, k, k + 1) if s > 0 else (0, k + 1, k) for k in range(1, 17)])); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(H("#BFE0F8")); m.mat = "objet"; ligne.append(z2(m))
    # les balustrades : des planches blanches, un lisere bleu et une main courante rouge ; devant, une ouverture au milieu
    bord_ = []; hh = 0.62
    def pan(x0, x1, z, haut): w = x1 - x0; bord_.extend([B(w, haut, 0.16, (x0 + x1) / 2, 0, z, 0, WHITE, 0.03), B(w, 0.10, 0.18, (x0 + x1) / 2, 0.04, z, 1, None, 0.02), B(w + 0.02, 0.07, 0.24, (x0 + x1) / 2, haut, z, 3, None, 0.025)])
    for k in range(8): w = 2 * (FX + 0.1) / 8; pan(-FX - 0.1 + k * w + 0.01, -FX - 0.1 + (k + 1) * w - 0.01, -FZ - 0.28, hh + 0.14)
    for s in (-1, 1):
        for k in range(3): a, b = 1.35, FX + 0.1; w = (b - a) / 3; x0 = a + k * w; pan(min(s * (x0 + 0.01), s * (x0 + w - 0.01)), max(s * (x0 + 0.01), s * (x0 + w - 0.01)), FZ + 0.28, 0.40)
        for z0, z1 in ((-FZ - 0.1, -ST.BUT - 0.12), (ST.BUT + 0.12, FZ + 0.1)): L = z1 - z0; x = s * (FX + 0.28); bord_ += [B(0.16, hh, L, x, 0, (z0 + z1) / 2, 0, WHITE, 0.03), B(0.18, 0.10, L, x, 0.04, (z0 + z1) / 2, 1, None, 0.02), B(0.24, 0.07, L + 0.02, x, hh, (z0 + z1) / 2, 3, None, 0.025)]
        bord_ += [Cy(0.10, 0.10, 0.86, s * 1.28, 0, FZ + 0.28, 3, None, 14), Sp(0.13, 0.13, 0.13, s * 1.28, 0.94, FZ + 0.28, 0, OR, 12, 9)]
    # un but de palet : bas, rouge, un filet blanc
    h_, d = 1.25, 0.95; BU = ST.BUT; RG = H("#E0574E"); but_ = [Cy(0.07, 0.07, h_, 0, 0, z, 0, RG, 12) for z in (-BU, BU)] + [Tu([(0, h_, -BU - 0.06), (0, h_, BU + 0.06)], 0.07, 0, RG, 10, n=2), Tu([(0, 0.05, -BU), (d, 0.05, -BU * 0.84), (d, 0.05, BU * 0.84), (0, 0.05, BU)], 0.045, 0, RG, 8, n=24)] + [Tu([(0, h_, z), (d * 0.62, h_ * 0.94, z * 0.90), (d, 0.05, z * 0.84)], 0.035, 0, RG, 7, n=9) for z in (-BU, BU)]
    for k in range(13): z = -BU + 2 * BU * k / 12; but_.append(Tu([(0, h_, z), (d * 0.62, h_ * 0.94, z * 0.90), (d, 0.05, z * 0.84)], 0.008, 0, WHITE, 4, n=9))
    for t in np.linspace(0.12, 0.95, 7): x, yy, q = (d * t * 1.0, h_ * (0.97 - 0.10 * t) if t < 0.6 else h_ * (0.97 - 0.10 * t) * (1 - (t - 0.6) / 0.4 * 0.9), 1 - 0.16 * t); but_.append(Tu([(x, yy, -BU * q), (x, yy, BU * q)], 0.008, 0, WHITE, 4, n=2))
    # le hall
    hall = sol(-17.5, 17.5, -19.5, 9.4, "parquet", ("#9C7A5E", "#8F6F55", "#A88667"), 0.6, 8, y=-0.02, ombre=0.25) + mur((-17.0, 9.2), (-17.0, -19.0), 8.6, papier="#E9DCCB", raie="#DFD0BC", bas="#6F8FB4", corniche="#8A5E42", hbas=1.3, pas=0.7) + mur((-17.0, -19.0), (17.0, -19.0), 8.6, papier="#E9DCCB", raie="#DFD0BC", bas="#6F8FB4", corniche="#8A5E42", hbas=1.3, pas=0.7) + mur((17.0, -19.0), (17.0, 9.2), 8.6, papier="#E9DCCB", raie="#DFD0BC", bas="#6F8FB4", corniche="#8A5E42", hbas=1.3, pas=0.7)
    deco = []
    for x in (-13.5, 13.5): deco += fenetre(x, 2.0, -18.95, 0, 2.2, 4.6, cadre="#8A5E42")
    for s in (-1, 1):
        for z in (-14.0, -8.5, -3.0, 2.5): deco += fenetre(s * 16.95, 2.0, z, -90 * s, 1.9, 4.2, cadre="#8A5E42")
        for z in (-16.6, -11.2, -5.7, -0.2, 5.3): deco += [B(0.42, 8.4, 0.42, s * 16.8, 0, z, 0, H("#8A5E42"), 0.04), B(0.62, 0.40, 0.62, s * 16.8, 0, z, 0, H("#6F4A34"), 0.05)]
        deco += pose(sapin(1.7), T(s * 15.2, 0, 6.6)) + pose(sapin(1.2), T(s * 14.0, 0, 7.6)) + pose(bonhomme(1.3), T(s * 15.3, 0, 3.4) @ Ry(-50 * s)) + pose(banquette(2.6, 1), T(s * 11.6, 0, 7.4) @ Ry(180)) + pose(banquette(2.6, 1), T(s * 15.9, 0, 0.2) @ Ry(-90 * s))
    for z in (-16.0, -9.5, -3.0, 3.5):                                       # les fermes du toit, et des guirlandes
        deco += [B(34.0, 0.46, 0.42, 0, 8.2, z, 0, H("#8A5E42"), 0.04)] + [Tu([(s * 16.8, 6.4, z), (s * 13.6, 8.2, z)], 0.17, 0, H("#7A5138"), 7, n=2) for s in (-1, 1)]
    for z, c in ((-12.8, 0), (-6.3, 2), (0.3, 4)):
        P = [(x, 7.9 - 0.9 * (1 - ((x % 8.5) / 4.25 - 1) ** 2), z) for x in np.linspace(-17, 17, 65)]; deco.append(Tu(P, 0.018, 0, ENCRE, 4, n=65)); deco += [Sp(0.10, 0.13, 0.10, P[k][0], P[k][1] - 0.13, z, 0, [H("#FFE08A"), H("#FF9EC8"), H("#9EEAFF"), H("#B8F0C0")][(k // 3 + c) % 4], 9, 7, glow=1.0) for k in range(1, 64, 3)]
    for k, x in enumerate((-8.0, -4.0, 0.0, 4.0, 8.0)): deco += [St(0.62, x, 7.0, -18.88, 0, [H("#9EEAFF"), WHITE][k % 2], 0.06, glow=0.7)]
    palet_ = [La([(0, 0), (0.33, 0), (0.36, 0.03), (0.36, 0.13), (0.33, 0.16), (0, 0.16)], 0, 0, 0, 0, NOIR_, 34), La([(0.361, 0.05), (0.372, 0.08), (0.361, 0.11)], 0, 0, 0, 3, None, 34), St(0.20, 0, 0.165, 0, 0, OR, 0.012, M=Rx(-90)), La([(0.24, 0.16), (0.27, 0.168), (0.24, 0.172)], 0, 0, 0, 1, None, 30)]
    return dict(pelouse=("nu", glace), lignes=("nu", ligne), bords=bord_, but=but_, hall=("nu", hall), decor=deco, palet=palet_), dict(libre=True)


SALLES = dict(chaises=r_chaises, piste_danse=r_danse, bowling=r_bowling, boule_neige=r_neige, patinoire=r_patinoire)


def main(only=None):
    chemin = os.path.join(RACINE, "data", "maisons.json"); fiches = json.load(open(chemin)) if os.path.exists(chemin) else {}
    import maisons_salles
    for n, f in {**SALLES, **maisons_salles.SALLES}.items():
        if only and n not in only: continue
        semer(len(n) + 7); pieces, fiche = f(); out = {}
        for k, ms in pieces.items():
            nu = isinstance(ms, tuple); l = [m for m in (ms[1] if nu else ms) if m is not None and len(m.f)]
            out[k] = merge(l, "objet") if nu else finish(l)
            if nu: out[k].c[out[k].uv2[:, 1] > 0.4, 3] = 1.0
        fiches[n] = fiche; st = save_static(os.path.join(RACINE, "assets", "models", "maison_%s.glb" % n), out); print(n, sum(st.values()), "triangles", st, flush=True)
    json.dump({k: fiches[k] for k in sorted(fiches)}, open(chemin, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:] or None)
