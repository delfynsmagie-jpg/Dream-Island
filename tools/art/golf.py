"""Les douze trous du Mini-Golf Fou : le gazon, les bordures, l'eau, le sable, les bosses et tout ce qui bouge.

python3 tools/art/golf.py      ecrit assets/models/golf_trous.glb et data/golf.json (les memes murs servent au dessin et a la balle)
Il faut shapely et mapbox_earcut. Mesures en metres, depuis le milieu du trou ; z positif vers nous.
"""
import json
import os
import sys

import mapbox_earcut
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maisons import *  # noqa: E402,F403
from maisons import B, Cy, Sp, Tu, Ex, St, La, T, Rx, Ry, Rz, S, PI, H, METAL, WHITE, WOOD, WOOD_D, WOOD_L, ENCRE, OR, CREME_, ROUGE_, BLEU_, NOIR_, pose, mixc, Mesh, z2, save_static, merge, finish, semer, plante  # noqa: E402
from maisons_salles import _vers_haut, palmier, champignon, fanions  # noqa: E402

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
Y = 0.12                                                                     # hauteur du gazon
sin, cos = np.sin, np.cos
R = lambda x0, x1, z0, z1, r=0.0: box(min(x0, x1) + r, min(z0, z1) + r, max(x0, x1) - r, max(z0, z1) - r).buffer(r, 10) if r else box(min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1))
C = lambda x, z, r: Point(x, z).buffer(r, 20)


def vers(p, tol=0.012): return [[round(float(a), 3), round(float(b), 3)] for a, b in list(p.simplify(tol).coords)[:-1]]


# ------------------------------------------------------------------------------------------------ les trous
def trous():
    L = []
    def trou(nom, sol, depart, coupes, par, **k): L.append(dict(nom=nom, sol=sol, depart=depart, coupes=coupes, par=par, **k))
    trou("Le Petit Pont", R(-5.0, 5.0, -1.7, 1.7, 0.35), [-4.2, 0.7], [[4.1, -0.7], [4.1, 0.7], [3.4, 0.0]], 2, eau=[R(-1.3, 1.3, -1.7, -0.42), R(-1.3, 1.3, 0.42, 1.7)], decor="pont")
    trou("Le Canard", unary_union([R(-5.0, -2.5, -2.8, 2.8), R(-5.0, 5.0, -2.8, -0.3)]).buffer(-0.25).buffer(0.25), [-3.75, 2.1], [[4.1, -1.6], [4.1, -2.2], [4.1, -0.9]], 3, mobiles=[dict(t="canard", a=[0.9, -2.35], b=[0.9, -0.75], r=0.34, p=4.2)], eau=[R(0.45, 1.35, -2.8, -2.45)], decor="canard")
    trou("Le Moulin", R(-5.2, 5.2, -1.9, 1.9, 0.35), [-4.4, 0.0], [[4.3, 0.9], [4.3, -0.9], [3.5, 0.0]], 3, murs=[R(0.2, 1.5, -1.9, -0.40), R(0.2, 1.5, 0.40, 1.9)], mobiles=[dict(t="pales", a=[0.02, -0.40], b=[0.02, 0.40], n=4, p=6.4, part=0.34)], decor="moulin")
    trou("Le Serpent", unary_union([R(-5.2, 5.2, 1.3, 3.0), R(3.5, 5.2, -0.85, 3.0), R(-5.2, 5.2, -0.85, 0.85), R(-5.2, -3.5, -3.0, 0.85), R(-5.2, 5.2, -3.0, -1.3)]).buffer(-0.2).buffer(0.2), [-4.5, 2.15], [[4.4, -2.15], [3.6, -2.15], [4.5, -1.75]], 4, plots=[[0.0, 2.15, 0.20], [0.9, 0.0, 0.20], [-1.2, 0.0, 0.20], [0.6, -2.15, 0.20]], decor="serpent")
    trou("La Colline", R(-5.2, 5.2, -2.3, 2.3, 0.6), [-4.4, 0.0], [[4.1, 0.0], [4.1, 1.3], [4.1, -1.3]], 3, bosses=[[0.2, 0.0, 1.75, 0.42, "dome"]], decor="colline")
    trou("Le Grand Tuyau", unary_union([R(-5.2, -0.9, -2.4, 2.4, 0.3), R(1.3, 5.2, -2.4, 2.4, 0.3)]), [-4.5, -1.3], [[4.2, 1.5], [4.2, 0.0], [2.4, 1.6]], 2, tuyaux=[[-1.25, 1.35, 1.75, -1.55, 1.0, 0.0]], decor="tuyau")
    trou("Les Champignons", R(-5.2, 5.2, -2.6, 2.6, 0.7), [-4.4, 0.0], [[4.2, 0.0], [4.0, 1.7], [4.0, -1.7]], 3, plots=[[-2.2, 1.1, 0.36], [-2.2, -1.1, 0.36], [-0.5, 0.0, 0.40], [1.0, 1.5, 0.34], [1.0, -1.5, 0.34], [2.5, 0.6, 0.32], [2.5, -0.9, 0.32]], decor="champignons")
    trou("La Plage", unary_union([C(-3.6, 1.0, 1.7), C(3.7, -1.0, 1.6), R(-3.6, 3.7, -1.5, 1.5), C(-0.8, -1.2, 1.3), C(1.0, 1.2, 1.3)]).buffer(-0.3).buffer(0.3), [-4.3, 1.3], [[4.2, -1.2], [3.6, -0.1], [3.6, -2.0]], 3, sable=[C(-1.6, 0.9, 0.62).union(C(-1.1, 0.5, 0.50)), C(2.1, 0.5, 0.60)], eau=[C(0.1, -0.7, 0.62).union(C(0.7, -0.4, 0.55))], decor="plage")
    trou("Le Château", R(-5.2, 5.2, -2.2, 2.2, 0.3), [-4.4, 0.0], [[4.2, 1.2], [4.2, -1.2], [3.4, 0.0]], 3, murs=[R(0.8, 1.5, -2.2, -0.52), R(0.8, 1.5, 0.52, 2.2), C(-1.9, 1.15, 0.26), C(-1.9, -1.15, 0.26)], mobiles=[dict(t="herse", a=[1.0, -0.52], b=[1.0, 0.52], p=4.0, part=0.48)], decor="chateau")
    trou("Le Pendule", R(-5.2, 5.2, -1.8, 1.8, 0.3), [-4.4, 0.0], [[4.3, 0.0], [4.3, 1.1], [4.3, -1.1]], 3, mobiles=[dict(t="pendule", a=[0.3, -1.35], b=[0.3, 1.35], r=0.36, p=3.4)], murs=[R(2.3, 2.55, -0.55, 0.55)], decor="pendule")
    trou("L'Escargot", unary_union([R(-5.2, 5.2, 1.5, 3.0), R(3.6, 5.2, -3.0, 3.0), R(-3.4, 5.2, -3.0, -1.5), R(-3.4, -1.9, -3.0, 0.75), R(-3.4, 2.5, -0.75, 0.75)]).buffer(-0.35).buffer(0.35), [-4.5, 2.25], [[1.8, 0.0], [1.0, 0.25], [1.0, -0.25]], 4, decor="escargot")
    trou("Le Volcan", R(-5.2, 5.2, -2.6, 2.6, 0.6), [-4.4, 0.0], [[2.3, 0.0], [2.3, 0.0], [2.3, 0.0]], 4, bosses=[[2.3, 0.0, 1.9, 0.62, "volcan"]], decor="volcan")
    return L


CRATERE = 0.36


def haut(b, r):
    """La hauteur d'une bosse a cette distance de son milieu (la meme formule dans le jeu)."""
    rr, h = b[2], b[3]
    if r >= rr: return 0.0
    if b[4] == "dome": return h * 0.5 * (1 + cos(PI * r / rr))
    return h * (1 - (r - CRATERE) / (rr - CRATERE)) if r > CRATERE else h - 0.20 * (1 - r / CRATERE)


# ------------------------------------------------------------------------------------------------ du polygone au dessin
def faces(poly, y, couleur, creux=None):
    """Triangule un polygone (trous compris). couleur(x, z) -> (r, v, b, ombre)."""
    out = []
    for p in (poly.geoms if hasattr(poly, "geoms") else [poly]):
        if p.is_empty or not isinstance(p, Polygon) or p.area < 1e-5: continue
        anneaux = [np.array(p.exterior.coords)[:-1]] + [np.array(i.coords)[:-1] for i in p.interiors]; V = np.vstack(anneaux); fin = np.cumsum([len(a) for a in anneaux]).astype(np.uint32); F_ = mapbox_earcut.triangulate_float64(V, fin).reshape(-1, 3)
        m = Mesh(np.array([(a, y if creux is None else creux(a, b), b) for a, b in V]), F_.astype(int)); m.recompute_normals(); m.c[:] = [couleur(a, b) for a, b in V]; m.mat = "objet"; z2(m); out.append(_vers_haut(m))
    return out


def gazon(libre, bords):
    """Des bandes tondues dans un sens puis dans l'autre ; l'herbe fonce un peu au pied des bordures."""
    ms = []; x0, z0, x1, z1 = libre.bounds; G0, G1 = H("#7CCB6B"), H("#6FBF60"); ligne = unary_union([LineString(list(b.coords)) for b in bords])
    for i, x in enumerate(np.arange(x0, x1, 0.45)):
        g = [G0, G1][i % 2]
        for z in np.arange(z0, z1, 0.45):
            c = box(x, z, min(x + 0.45, x1), min(z + 0.45, z1)).intersection(libre)
            if not c.is_empty: ms += faces(c, Y, lambda a, b, g=g: (*g, 1.0 - 0.24 * max(0.0, 1.0 - ligne.distance(Point(a, b)) / 0.34)))
    return [merge(ms, "objet")]


def briques(anneau, dehors=True, haut_=0.15, e=0.13):
    """La bordure : des briques rouges et blanches, l'une apres l'autre, juste hors du gazon."""
    l = LineString(list(anneau.coords)); n = max(4, int(round(l.length / 0.42))); n += n % 2; ms = []; plein = Polygon(anneau)
    for k in range(n):
        a, b = l.interpolate(k / n, normalized=True), l.interpolate((k + 1) / n, normalized=True); d = np.array([b.x - a.x, b.y - a.y]); w = np.linalg.norm(d)
        if w < 0.02: continue
        nx, nz = -d[1] / w, d[0] / w; mx, mz = (a.x + b.x) / 2, (a.y + b.y) / 2
        if plein.contains(Point(mx + nx * 0.03, mz + nz * 0.03)) == dehors: nx, nz = -nx, -nz
        ms.append(B(w + 0.035, haut_, e, 0, 0, 0, 0, CREME_ if k % 2 else H("#E8664F"), 0.0, 1, M=T(mx + nx * e / 2, Y - 0.02, mz + nz * e / 2) @ Ry(np.degrees(np.arctan2(-d[1], d[0])))))
    return ms


def jupe(poly, y0=0.0):
    """Le flanc de terre sous le gazon."""
    ms = []
    for p in (poly.geoms if hasattr(poly, "geoms") else [poly]):
        for an in [p.exterior] + list(p.interiors):
            P = np.array(an.coords); V, F_ = [], []
            for k in range(len(P) - 1): b = len(V); V += [(P[k][0], y0, P[k][1]), (P[k + 1][0], y0, P[k + 1][1]), (P[k + 1][0], Y, P[k + 1][1]), (P[k][0], Y, P[k][1])]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
            m = Mesh(np.array(V, float), np.array(F_)); m.recompute_normals(); mid = m.v[m.f].mean(1); n = m.n[m.f[:, 0]]
            for i in range(0, len(m.f), 2):
                q = Point(mid[i][0] + n[i][0] * 0.02, mid[i][2] + n[i][2] * 0.02)
                if p.contains(q): m.f[i], m.f[i + 1] = m.f[i][::-1].copy(), m.f[i + 1][::-1].copy(); m.n[m.f[i]] *= -1; m.n[m.f[i + 1][1]] *= -1 if False else 1
            m.recompute_normals(); m.color(H("#9A6B4A")); m.mat = "objet"; ms.append(z2(m))
    return ms


def eau_(poly):
    ligne = unary_union([LineString(list(g.exterior.coords)) for g in (poly.geoms if hasattr(poly, "geoms") else [poly])]); E0, E1 = H("#4FA8E0"), H("#9ADBF5")
    f = lambda a, b: (*(E0 + (E1 - E0) * max(0.0, 1.0 - ligne.distance(Point(a, b)) / 0.28)), 1.0)
    ms = []; x0, z0, x1, z1 = poly.bounds
    for x in np.arange(x0, x1, 0.22):
        for z in np.arange(z0, z1, 0.22): ms += faces(box(x, z, x + 0.22, z + 0.22).intersection(poly), Y - 0.035, f)
    for m in ms: m.uv2[:, 1] = 0.35
    r = np.random.default_rng(int(abs(x0 * 100)))
    rides = [Tu([(x + cos(a) * k, Y - 0.028, z + sin(a) * k * 0.7) for a in np.linspace(0, 2 * PI, 15)], 0.006, 0, WHITE, 4, n=15, glow=0.5) for x, z, k in ((r.uniform(x0, x1), r.uniform(z0, z1), r.uniform(0.05, 0.11)) for _ in range(9)) if poly.buffer(-0.14).contains(Point(x, z))]
    return [merge(ms, "objet")] + rides


def bosse_(b):
    """Une bosse de gazon, ou le volcan."""
    x, z, rr, h, f = b; prof = [(r, haut(b, r)) for r in np.concatenate([np.linspace(0.0, CRATERE, 5), np.linspace(CRATERE, rr, 13)[1:]] if f == "volcan" else [np.linspace(0, rr, 16)])]; n = 44; V, F_, Co = [], [], []
    for i, (r, y) in enumerate(prof):
        for k in range(n):
            a = 2 * PI * k / n; V.append((x + cos(a) * r, Y + 0.004 + y, z + sin(a) * r)); g = [H("#7CCB6B"), H("#6FBF60")][(k // 4) % 2]; t = y / h
            if f == "volcan": g = mixc(g, H("#8A5A48"), np.array([np.clip(t * 2.2 - 0.35, 0, 1)]))[0] if r > CRATERE * 0.98 else H("#5E3A3A"); g = H("#FF8A3D") if abs(r - CRATERE) < 0.02 else g
            Co.append((*g, 1.0 - 0.10 * (1 - t) if f != "volcan" else 1.0))
    for i in range(len(prof) - 1):
        for k in range(n): p, q, u, v = i * n + k, i * n + (k + 1) % n, (i + 1) * n + k, (i + 1) * n + (k + 1) % n; F_ += [(p, q, v), (p, v, u)]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:] = np.array(Co); m.mat = "objet"; ms = [z2(m)]
    if f == "volcan":
        for a in (0.5, 2.3, 4.4): ms.append(Tu([(x + cos(a + 0.10 * sin(k * 1.7)) * r, Y + 0.012 + haut(b, r), z + sin(a + 0.10 * sin(k * 1.7)) * r) for k, r in enumerate(np.linspace(CRATERE, rr * 0.86, 9))], list(np.linspace(0.055, 0.012, 9)), 0, H("#FFA04A"), 6, n=9, glow=1.0))
    return ms


# ------------------------------------------------------------------------------------------------ les decors (hors du jeu de la balle)
def d_pont():
    ms = [B(0.20, 0.05, 0.84, -1.32 + 0.24 * k, Y - 0.015, 0, 0, WOOD_L if k % 2 else WOOD, 0.01) for k in range(12)]
    for s in (-1, 1): ms += [Cy(0.035, 0.035, 0.42, x, Y, s * 0.50, 0, WOOD_D, 8) for x in (-1.3, -0.45, 0.45, 1.3)] + [Tu([(-1.3, Y + 0.38, s * 0.50), (-0.45, Y + 0.44, s * 0.50), (0.45, Y + 0.44, s * 0.50), (1.3, Y + 0.38, s * 0.50)], 0.022, 0, CREME_, 7, n=13)]
    for x, z in ((-0.7, 1.15), (0.6, -1.2), (0.75, 1.05)): ms += [La([(0, 0), (0.15, 0), (0.16, 0.012), (0, 0.014)], x, Y - 0.03, z, 0, H("#5FAE5E"), 16)] + ([Sp(0.05, 0.035, 0.05, x, Y + 0.01, z, 0, H("#FF9EC8"), 9, 6), Sp(0.022, 0.022, 0.022, x, Y + 0.04, z, 0, H("#FFE08A"), 7, 5)] if x > 0.5 else [])
    return ms


def nuage_(x, y, z, k=1.0): return [Sp(0.24 * k * s, 0.16 * k * s, 0.16 * k * s, x + dx * k, y + dy * k, z, 0, WHITE, 13, 8) for dx, dy, s in ((-0.24, 0, 0.8), (0, 0.08, 1.1), (0.25, 0, 0.85))]


def d_moulin():
    """Le corps du moulin, a cheval sur le passage."""
    ms = []
    for s in (-1, 1): ms += [B(1.24, 1.05, 1.42, 0.85, Y, s * 1.16, 0, H("#F6EAD6"), 0.05, 2), B(1.30, 0.14, 1.48, 0.85, Y, s * 1.16, 0, H("#C98F6A"), 0.03)]
    ms += [La([(0.0, 0), (0.98, 0), (0.80, 1.25), (0.84, 1.32), (0, 1.32)], 0.85, Y + 0.92, 0, 0, H("#F6EAD6"), 26), La([(0.98, 0), (1.04, 0.03), (0.98, 0.10)], 0.85, Y + 0.92, 0, 1, None, 26), La([(0, 0), (0.98, 0.0), (0.90, 0.10), (0.10, 1.05), (0, 1.08)], 0.85, Y + 2.22, 0, 3, None, 26), Sp(0.07, 0.07, 0.07, 0.85, Y + 3.34, 0, 0, OR, 10, 8), Tu([(0.16, Y + 1.62, 0), (-0.18, Y + 1.62, 0)], 0.055, 0, WOOD_D, 9, n=2)]
    for s in (-1, 1): ms += [Ex([(cos(t) * 0.16, sin(t) * 0.16) for t in np.linspace(0, 2 * PI, 19)[:-1]], 0.05, 0, 0, 0, 0, H("#9ADBF5"), 0.0, M=T(0.85 - 0.0, Y + 1.72, s * 0.86) , glow=0.4)]
    return ms + [Ex([(-0.46, 0), (0.46, 0), (0.46, 0.34)] + [(cos(t) * 0.46, 0.34 + sin(t) * 0.40) for t in np.linspace(0, PI, 13)][1:], 0.06, 0, 0, 0, 0, H("#C98F6A"), 0.0, M=T(0.17, Y, 0) @ Ry(90)), Ex([(-0.38, 0), (0.38, 0), (0.38, 0.32)] + [(cos(t) * 0.38, 0.32 + sin(t) * 0.33) for t in np.linspace(0, PI, 13)][1:], 0.07, 0, 0, 0, 0, H("#4A3540"), 0.0, M=T(0.165, Y, 0) @ Ry(90))]


def pales():
    """Les ailes : elles tournent autour de x."""
    ms = [Sp(0.06, 0.11, 0.11, 0, 0, 0, 0, OR, 14, 10)]
    for k in range(4): ms += pose([B(0.05, 1.42, 0.06, 0, 0.05, 0, 0, WOOD_D, 0.012), B(0.02, 0.98, 0.32, 0.0, 0.42, 0.18, 0, WHITE if k % 2 else H("#F0705E"), 0.01)] + [B(0.03, 0.02, 0.34, 0, 0.44 + 0.24 * j, 0.18, 0, WOOD, 0.0) for j in range(5)], Rx(90 * k))
    return ms


def canard():
    """Il nage vers +z."""
    return [Sp(0.24, 0.20, 0.32, 0, 0.17, 0, 0, H("#FFD94D"), 20, 13), Sp(0.10, 0.10, 0.16, 0, 0.30, -0.26, 0, H("#FFD94D"), 12, 8), Sp(0.165, 0.16, 0.165, 0, 0.44, 0.15, 0, H("#FFE06A"), 18, 12), Ex([(-0.07, 0), (0.07, 0), (0.045, 0.10), (-0.045, 0.10)], 0.035, 0, 0, 0, 0, H("#FF9A3D"), 0.01, M=T(0, 0.42, 0.29) @ Rx(90))] + [Sp(0.030, 0.036, 0.02, s * 0.075, 0.49, 0.285, 0, ENCRE, 9, 7) for s in (-1, 1)] + [Sp(0.06, 0.10, 0.17, s * 0.22, 0.20, -0.02, 0, H("#FFC93A"), 12, 8) for s in (-1, 1)] + [La([(0, 0), (0.15, 0), (0.15, 0.012), (0.085, 0.016), (0.085, 0.10), (0, 0.11)], 0, 0.575, 0.13, 1, None, 18, M=Rx(-8))]


def d_serpent():
    ms = []
    for x, z in ((0.0, 2.15), (0.9, 0.0), (-1.2, 0.0), (0.6, -2.15)): ms += [La([(0, 0), (0.19, 0), (0.20, 0.03), (0.17, 0.20), (0.19, 0.24), (0.15, 0.28), (0, 0.29)], x, Y, z, 1, None, 22), La([(0.185, 0.09), (0.205, 0.12), (0.18, 0.15)], x, Y, z, 0, WHITE, 22), St(0.09, x, Y + 0.292, z, 0, OR, 0.012, M=None)]
    # le serpent lui-meme, couche dans l'herbe a cote
    P = [(5.75, 0.10, 2.6), (5.55, 0.12, 1.7), (5.95, 0.12, 0.8), (5.55, 0.12, -0.1), (5.95, 0.12, -1.0), (5.7, 0.16, -1.8), (5.55, 0.42, -2.2)]; ms += [Tu(P, [0.05, 0.12, 0.15, 0.15, 0.15, 0.14, 0.12], 0, H("#6FC78C"), 10, n=44)] + [Sp(0.17, 0.14, 0.21, 5.48, 0.50, -2.28, 0, H("#6FC78C"), 16, 11)] + [Sp(0.035, 0.045, 0.03, 5.48 + dx, 0.58, -2.13, 0, ENCRE, 9, 7) for dx in (-0.07, 0.07)] + [Tu([(5.48, 0.47, -2.08), (5.46, 0.45, -1.96), (5.42, 0.47, -1.90)], 0.010, 0, ROUGE_, 5, n=5)]
    return ms


def d_colline():
    return nuage_(-1.9, 1.5, -3.0, 1.1) + nuage_(2.2, 1.8, -3.1, 0.9) + [m for x, z, c in ((-2.9, -2.75, "#FF9EC8"), (-2.6, -2.85, "#FFE08A"), (2.9, -2.75, "#9EC8FF"), (3.2, -2.85, "#FF9EC8"), (0.4, -2.8, "#FFE08A")) for m in fleur_(x, z, c)]


def fleur_(x, z, c, k=1.0): return [Cy(0.014, 0.012, 0.26 * k, x, 0, z, 0, H("#4E9A5A"), 6)] + [Sp(0.055 * k, 0.022 * k, 0.055 * k, x + cos(a) * 0.065 * k, 0.28 * k, z + sin(a) * 0.065 * k, 0, H(c), 9, 6) for a in np.linspace(0, 2 * PI, 6)[:-1]] + [Sp(0.040 * k, 0.03 * k, 0.040 * k, x, 0.29 * k, z, 0, H("#FFE08A"), 8, 6)]


def d_tuyau():
    V = H("#5FBF7A"); ms = []
    P = [(-1.02, Y + 0.20, 1.35), (-0.55, Y + 0.22, 1.35), (-0.15, Y + 0.50, 1.10), (0.10, Y + 0.85, 0.50), (0.20, Y + 0.95, -0.20), (0.35, Y + 0.80, -0.95), (0.75, Y + 0.42, -1.45), (1.20, Y + 0.22, -1.55), (1.52, Y + 0.20, -1.55)]; ms.append(Tu(P, 0.22, 0, V, 16, n=46))
    for x, z, s in ((-1.02, 1.35, 1), (1.52, -1.55, -1)): ms += [La([(0.15, 0), (0.28, 0), (0.29, 0.03), (0.29, 0.14), (0.27, 0.17), (0.15, 0.17)], 0, 0, 0, 0, V * 1.12, 26, M=T(x + s * 0.06, Y + 0.20, z) @ Rz(90 * s)), Cy(0.20, 0.20, 0.01, 0, 0, 0, 0, NOIR_, 22, M=T(x - s * 0.112, Y + 0.20, z) @ Rz(90 * s))]
    return ms + [B(0.12, Y + 0.72, 0.12, 0.15, 0, 0.1, 0, WOOD_D, 0.02)]


def d_champignons():
    ms = []
    for k, (x, z, r) in enumerate([[-2.2, 1.1, 0.36], [-2.2, -1.1, 0.36], [-0.5, 0.0, 0.40], [1.0, 1.5, 0.34], [1.0, -1.5, 0.34], [2.5, 0.6, 0.32], [2.5, -0.9, 0.32]]):
        c = [H("#E8503F"), H("#F2A04B"), H("#B98AE0"), H("#5FA9E0")][k % 4]; q = r / 0.36; ms += [La([(0, 0), (0.17, 0), (0.15, 0.10), (0.16, 0.22), (0, 0.22)], x, Y, z, 0, CREME_, 16, M=S(q)), La([(0.10, 0.0), (0.36, 0.0), (0.37, 0.05), (0.28, 0.19), (0.12, 0.27), (0, 0.28)], x, Y + 0.18 * q, z, 0, c, 26, M=S(q))] + [Sp(0.055 * q, 0.03 * q, 0.055 * q, x + cos(a) * 0.235 * q, Y + (0.18 + 0.205) * q, z + sin(a) * 0.235 * q, 0, WHITE, 10, 6) for a in np.linspace(0.3, 0.3 + 2 * PI, 6)[:-1]] + [Sp(0.06 * q, 0.025 * q, 0.06 * q, x, Y + 0.455 * q, z, 0, WHITE, 10, 6)]
    return ms


def d_plage():
    return pose(palmier(-1.0, 0.95, 0.0), T(-3.6, 0, -2.2)) + pose(palmier(1.0, 1.05, 0.0), T(2.4, 0, 2.55)) + [Sp(0.22, 0.22, 0.22, -2.4, 0.22, 2.5, 0, WHITE, 16, 11), Sp(0.224, 0.224, 0.075, -2.4, 0.22, 2.5, 0, ROUGE_, 16, 9), Sp(0.075, 0.224, 0.224, -2.4, 0.22, 2.5, 0, BLEU_, 16, 9)] + [St(0.17, 4.9, 0.05, 1.4, 0, H("#FF9A6A"), 0.05, M=Rx(-82)), La([(0, 0), (0.20, 0), (0.17, 0.17), (0, 0.19)], -5.2, 0, -1.6, 0, H("#E8C488"), 14), La([(0, 0), (0.11, 0), (0.09, 0.12), (0, 0.13)], -5.2, 0.17, -1.6, 0, H("#E8C488"), 12)]


def d_chateau():
    P = H("#D9D2E6"); ms = []
    for s in (-1, 1):
        ms += [B(0.62, 0.72, 1.62, 1.15, Y, s * 1.36, 0, P, 0.03)] + [B(0.66, 0.14, 0.20, 1.15, Y + 0.72, s * (0.72 + 0.37 * k), 0, P * 1.05, 0.02) for k in range(5)] + [B(0.02, 0.10, 0.22, 0.835, Y + 0.14 + 0.20 * (k // 3), s * (0.80 + 0.42 * (k % 3) + 0.2 * (k // 3 % 2)), 0, P * 0.90, 0.0) for k in range(9)]
        ms += [Cy(0.40, 0.37, 1.35, 1.15, Y, s * 2.30, 0, P, 22), La([(0.37, 0), (0.45, 0.04), (0.45, 0.16), (0.37, 0.18)], 1.15, Y + 1.30, s * 2.30, 0, P * 1.06, 22), La([(0, 0), (0.50, 0), (0.06, 0.78), (0, 0.80)], 1.15, Y + 1.48, s * 2.30, 1 if s < 0 else 3, None, 22), Sp(0.05, 0.05, 0.05, 1.15, Y + 2.30, s * 2.30, 0, OR, 9, 7)]
        ms += [La([(0, 0), (0.25, 0), (0.26, 0.05), (0.22, 0.36), (0.27, 0.40), (0.27, 0.46), (0, 0.46)], -1.9, Y, s * 1.15, 0, P, 20), Cy(0.012, 0.012, 0.62, -1.9, Y + 0.46, s * 1.15, 0, WOOD_D, 6), Ex([(0, 0), (0.30, -0.10), (0, -0.20)], 0.014, -1.9, Y + 1.06, s * 1.15, 1 if s < 0 else 3, None, 0.0)]
    ms += [Ex([(-0.62, 0), (-0.52, 0), (-0.52, 0.42)] + [(-cos(t) * 0.52, 0.42 + sin(t) * 0.36) for t in np.linspace(0, PI, 13)][1:] + [(0.52, 0), (0.62, 0), (0.62, 1.05), (-0.62, 1.05)], 0.66, 0, 0, 0, 0, P, 0.0, M=T(1.15, Y, 0) @ Ry(90)) if False else B(0.64, 0.36, 1.10, 1.15, Y + 0.72, 0, 0, P, 0.03)] + [B(0.68, 0.14, 0.20, 1.15, Y + 1.08, -0.37 + 0.37 * k, 0, P * 1.05, 0.02) for k in range(3)] + [St(0.15, 0, 0, 0, 0, OR, 0.03, M=T(0.82, Y + 0.90, 0) @ Ry(-90))]
    return ms


def herse():
    """La grille du chateau : elle monte et redescend."""
    F = H("#5A5470"); return [B(0.05, 0.62, 0.05, 0, 0.02, -0.44 + 0.176 * k, 0, F, 0.008) for k in range(6)] + [B(0.045, 0.05, 1.0, 0, y, 0, 0, F, 0.008) for y in (0.14, 0.34, 0.54)] + [Cy(0.030, 0.002, 0.06, -0.0, 0, 0, 0, F, 6, M=T(0, 0.02, -0.44 + 0.176 * k) @ Rx(180)) for k in range(6)]


def d_pendule():
    """Le portique d'ou pend le balancier."""
    ms = [B(0.16, 2.5, 0.16, 0.3, 0, s * 2.05, 0, WOOD_D, 0.03) for s in (-1, 1)] + [B(0.26, 0.20, 4.5, 0.3, 2.42, 0, 0, WOOD, 0.04), B(0.34, 0.07, 4.6, 0.3, 2.60, 0, 0, WOOD_D, 0.02)] + [Cy(0.42, 0.42, 0.12, 0, 0, 0, 0, OR, 30, M=T(0.15, 2.55, 0) @ Rz(90)), Cy(0.35, 0.35, 0.03, 0, 0, 0, 0, CREME_, 30, M=T(0.02 + 0.01, 2.55, 0) @ Rz(90), glow=0.4)] + [B(0.02, 0.05, 0.02, -0.01, 2.53 + sin(a) * 0.28, cos(a) * 0.28, 0, NOIR_, 0.0) for a in np.linspace(0, 2 * PI, 13)[:-1]]
    ms += [B(0.02, 0.24, 0.03, 0, 0, 0, 0, NOIR_, 0.0, M=T(-0.015, 2.55, 0) @ Rx(40)), B(0.02, 0.17, 0.03, 0, 0, 0, 0, NOIR_, 0.0, M=T(-0.015, 2.55, 0) @ Rx(-60)), B(0.25, 0.20, 1.10, 2.425, Y, 0, 0, H("#E8664F"), 0.05, 2), B(0.27, 0.05, 1.12, 2.425, Y + 0.20, 0, 0, CREME_, 0.02)]
    return ms


def pendule():
    """Le balancier : il tourne autour de x, accroche en haut (longueur 2,05)."""
    return [Cy(0.025, 0.025, 1.85, 0, -1.90, 0, 0, OR, 8), Sp(0.13, 0.33, 0.33, 0, -2.06, 0, 0, OR, 24, 15), Sp(0.14, 0.20, 0.20, 0, -2.06, 0, 1, None, 20, 12)]


def d_escargot():
    """Un gros escargot dort au milieu de sa spirale."""
    ms = []; c = [H("#F2A04B"), H("#D9784B")]; A = np.linspace(0, 4.6 * PI, 70); P = [(5.9 + 0, 0.52 + sin(a) * 0.44 * (1 - a / (5.4 * PI)), -0.2 + cos(a) * 0.44 * (1 - a / (5.4 * PI))) for a in A]
    ms += [Tu(P, list(np.linspace(0.17, 0.05, 70)), 0, c[0], 9, n=70), Sp(0.20, 0.44, 0.44, 5.9, 0.52, -0.2, 0, c[1], 20, 13)] + [Tu([(5.9, 0.10, -1.0), (5.9, 0.12, 0.3), (5.9, 0.26, 0.75), (5.9, 0.50, 0.92)], [0.05, 0.15, 0.14, 0.12], 0, H("#F6DDB8"), 11, n=24), Sp(0.15, 0.14, 0.16, 5.9, 0.56, 0.95, 0, H("#F6DDB8"), 15, 10)]
    for s in (-1, 1): ms += [Tu([(5.9 + s * 0.06, 0.66, 0.98), (5.9 + s * 0.12, 0.86, 1.06)], 0.018, 0, H("#F6DDB8"), 6, n=3), Sp(0.045, 0.045, 0.045, 5.9 + s * 0.12, 0.88, 1.06, 0, ENCRE, 9, 7)]
    return ms + [m for x, z, c_ in ((-4.2, 0.4, "#FF9EC8"), (-4.6, -0.6, "#FFE08A"), (-4.1, -1.7, "#9EC8FF"), (-4.7, -2.3, "#FF9EC8")) for m in fleur_(x, z, c_, 1.2)]


def d_volcan():
    return [m for x, z, k in ((-0.6, -3.0, 1.0), (-1.1, -3.1, 0.7), (4.7, 3.0, 0.9)) for m in [Sp(0.34 * k, 0.26 * k, 0.30 * k, x, 0.12 * k, z, 0, H("#7A6268"), 9, 7), Sp(0.20 * k, 0.17 * k, 0.20 * k, x + 0.28 * k, 0.08 * k, z + 0.08, 0, H("#8C7278"), 8, 6)]] + palmier_(-3.4, -3.05) + palmier_(5.0, -2.9)
def palmier_(x, z): return pose(palmier(-1.0 if x < 0 else 1.0, 0.95, 0.0), T(x - (-1.0 if x < 0 else 1.0), 0, z))


DECORS = dict(pont=d_pont, canard=lambda: [m for x, z, c in ((-1.9, 0.4, "#FF9EC8"), (-1.5, 0.9, "#FFE08A"), (3.6, 0.3, "#9EC8FF"), (4.1, 0.6, "#FF9EC8")) for m in fleur_(x, z, c, 1.2)], moulin=d_moulin, serpent=d_serpent, colline=d_colline, tuyau=d_tuyau, champignons=d_champignons, plage=d_plage, chateau=d_chateau, pendule=d_pendule, escargot=d_escargot, volcan=d_volcan)


def main():
    out, fiches = {}, []
    for i, t in enumerate(trous()):
        semer(i + 3); murs = unary_union(t.get("murs", [])) if t.get("murs") else Polygon(); eau = (unary_union(t["eau"]).intersection(t["sol"]) if t.get("eau") else Polygon()); sable = unary_union(t["sable"]).intersection(t["sol"]) if t.get("sable") else Polygon()
        libre = t["sol"].difference(murs); bosses = unary_union([C(b[0], b[1], b[2] * 0.99) for b in t.get("bosses", [])]) if t.get("bosses") else Polygon(); morceaux = list(libre.geoms) if hasattr(libre, "geoms") else [libre]
        dehors = [p.exterior for p in morceaux]; dedans = [q for p in morceaux for q in p.interiors]; vert = libre.difference(eau).difference(sable).difference(bosses)
        plat = gazon(vert, dehors + dedans)
        if not eau.is_empty: plat += eau_(eau) + [Tu([(x, Y - 0.004, z) for x, z in np.array(g.exterior.coords)], 0.030, 0, H("#E9DCC4"), 6, n=len(g.exterior.coords)) for g in (eau.geoms if hasattr(eau, "geoms") else [eau])]
        if not sable.is_empty: plat += [merge(faces(sable, Y + 0.002, lambda a, b: (*(H("#F2DDA4") * (0.97 + 0.03 * sin(a * 31 + b * 17))), 1.0)), "objet")] + [Sp(0.016, 0.006, 0.016, a, Y + 0.004, b, 0, H("#D9BE80"), 6, 4) for a, b in ((rnd_(sable)) for _ in range(40))]
        for b in t.get("bosses", []): plat += bosse_(b)
        plat += jupe(libre)
        bord = [m for a in dehors for m in briques(a, True)] + [m for a in dedans for m in briques(a, False)]
        x, z = t["depart"]; bord += [La([(0, 0), (0.20, 0), (0.20, 0.006), (0, 0.008)], x, Y + 0.002, z, 0, WHITE, 26), La([(0, 0), (0.155, 0), (0.155, 0.009), (0, 0.010)], x, Y + 0.002, z, 1, None, 26)]
        out["plat_%d" % i] = merge([m for m in plat if len(m.f)], "objet"); out["plat_%d" % i].c[out["plat_%d" % i].uv2[:, 1] > 0.4, 3] = 1.0; out["trou_%d" % i] = finish(bord + DECORS[t["decor"]]())
        # tout ce dont la balle a besoin : des segments, des ronds, des surfaces
        seg = []
        for a in dehors + dedans: P = vers(LineString(list(a.coords)) if False else a); seg += [[*P[k], *P[(k + 1) % len(P)]] for k in range(len(P))]
        polys = lambda g: [vers(q.exterior) for q in (g.geoms if hasattr(g, "geoms") else [g]) if not q.is_empty]
        fiches.append(dict(nom=t["nom"], par=t["par"], depart=t["depart"], coupes=t["coupes"], sol=[dict(bord=vers(p.exterior), vides=[vers(q) for q in p.interiors]) for p in morceaux], murs=seg, eau=polys(eau), sable=polys(sable), plots=t.get("plots", []), bosses=t.get("bosses", []), mobiles=t.get("mobiles", []), tuyaux=t.get("tuyaux", [])))
        # le depart et l'arrivee sont sur le gazon
        for p in [t["depart"]] + t["coupes"]: assert libre.buffer(-0.20).contains(Point(p)) and not eau.contains(Point(p)), (t["nom"], p)
    trou_ = [Cy(0.125, 0.125, 0.006, 0, 0, 0, 0, NOIR_, 26), La([(0.118, 0.0), (0.145, 0.004), (0.150, 0.009), (0.120, 0.010)], 0, 0, 0, 0, WHITE, 26)]
    drap = [Cy(0.014, 0.011, 1.30, 0, 0, 0, 0, WHITE, 8), Ex([(0.0, 0.0), (0.46, -0.15), (0.0, -0.31)], 0.018, 0.010, 1.27, 0, 1, None, 0.004), Sp(0.026, 0.026, 0.026, 0, 1.31, 0, 0, OR, 9, 7)]
    fleche = [Ex([(-0.030, 0.16), (0.030, 0.16), (0.030, 0.80), (0.105, 0.80), (0, 1.0), (-0.105, 0.80), (-0.030, 0.80)], 0.012, 0, 0, 0, 1, None, 0.0, M=Rx(-90), glow=1.0)]
    out.update(coupe=merge(trou_, "objet"), drapeau=finish(drap), balle=finish([Sp(0.07, 0.07, 0.07, 0, 0, 0, 1, None, 18, 12)]), fleche=merge(fleche, "objet"), pales=finish(pales()), canard=finish(canard()), herse=finish(herse()), pendule=finish(pendule()))
    st = save_static(os.path.join(RACINE, "assets", "models", "golf_trous.glb"), out); print(sum(st.values()), "triangles,", len(fiches), "trous", {k: v for k, v in st.items() if k.startswith("trou") or k.startswith("plat")})
    json.dump({"cratere": CRATERE, "sol": Y, "trous": fiches}, open(os.path.join(RACINE, "data", "golf.json"), "w"), ensure_ascii=False, separators=(",", ":"))


_g = np.random.default_rng(2)
def rnd_(p):
    x0, z0, x1, z1 = p.bounds
    while True:
        a, b = _g.uniform(x0, x1), _g.uniform(z0, z1)
        if p.contains(Point(a, b)): return a, b


if __name__ == "__main__":
    main()
