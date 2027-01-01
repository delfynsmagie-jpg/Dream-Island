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


SALLES = dict(chaises=r_chaises)


def main(only=None):
    chemin = os.path.join(RACINE, "data", "maisons.json"); fiches = json.load(open(chemin)) if os.path.exists(chemin) else {}
    for n, f in SALLES.items():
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
