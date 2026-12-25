"""Ce qui brille et ce qui bouge dans la grotte : cristaux, champignons, eboulis, portes, prismes, nid et oeuf.

python3 tools/art/grotte_decor.py modeles     pieces separees (assets/models/grotte_decor.glb)
python3 tools/art/grotte_decor.py places      decor fixe de chaque salle (assets/models/grotte_salles.glb) et places (data/grotte.json)
Trois matieres : « lumineux » (cristaux et champignons, qui eclairent), « objet » (le reste), « roche » (meme pierre que les parois).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import grotte as G  # noqa: E402
from grotte import SALLES, Salle, bruit, vers  # noqa: E402
from meshlib import *  # noqa: E402,F403
from meshlib import F32, Mesh, T, S, Rx, Ry, Rz, ellipsoid, extrude, grid_faces, hexc, lathe, merge, mixc, rbox, save_static, sdf_mesh, sd_ellipsoid, sd_capsule, smin, smax, smoothstep, sweep, vertex_ao  # noqa: E402
import numpy as np  # noqa: E402

ROOT = G.ROOT; H = hexc; PI = np.pi
BLEU, ROSE, VIOLET, VERT, OR, TURQ = ("#3E7BE0", "#A6ECFF"), ("#D8559C", "#FFD0EA"), ("#7A4FD6", "#E2C8FF"), ("#2FA37E", "#B8FFDE"), ("#E08A2E", "#FFE9A8"), ("#1F9FB8", "#B0FFF4")


def lum(m, lueur, facette=0.0):
    """Matiere lumineuse : UV.x = facette (cristal), UV2.y = force de la lueur."""
    m.mat = "lumineux"; m.uv = np.zeros((len(m.v), 2), F32); m.uv[:, 0] = facette; m.uv2 = np.zeros((len(m.v), 2), F32); m.uv2[:, 1] = lueur; return m


def obj(m, c=None, zone=0, lueur=0.0):
    m.mat = "objet"; m.uv2 = np.zeros((len(m.v), 2), F32); m.uv2[:, 0] = zone; m.uv2[:, 1] = lueur
    if c is not None: m.color(H(c) if isinstance(c, str) else c)
    return m


# --------------------------------------------------------------------------- cristaux
def prisme(r, h, c, r_=None, base=0.62, taille=0.34, lueur=(0.16, 0.62)):
    """Un cristal a six pans, pointe taillee de biais, plus clair vers le haut."""
    r_ = r_ or np.random.default_rng(1); a0 = r_.uniform(0, 1); k = r_.uniform(0.86, 1.14, 6); a = a0 + np.arange(6) * PI / 3; y1 = h * (1 - taille)
    bas = np.stack([np.cos(a) * r * base * k, np.zeros(6), np.sin(a) * r * base * k], -1); mil = np.stack([np.cos(a) * r * k, np.full(6, h * 0.30), np.sin(a) * r * k], -1); haut = np.stack([np.cos(a) * r * k * 0.93, y1 + r_.uniform(-0.05, 0.05, 6) * h, np.sin(a) * r * k * 0.93], -1)
    p = np.array([r_.uniform(-0.25, 0.25) * r, h, r_.uniform(-0.25, 0.25) * r]); V, F, N, C, U = [], [], [], [], []; c0, c1 = H(c[0]), H(c[1])
    def face(q):
        n = np.cross(q[1] - q[0], q[2] - q[0]); n /= np.linalg.norm(n) + 1e-9; m_ = np.mean(q, 0)
        if n @ [m_[0], 0.0, m_[2]] < 0: n = -n; q = q[::-1]
        b = len(V)
        for v in q: t = np.clip(v[1] / h, 0, 1); V.append(v); N.append(n); C.append(c0 * (1 - t) + c1 * t); U.append(lueur[0] + (lueur[1] - lueur[0]) * t ** 1.4)
        F.extend([(b, b + i, b + i + 1) for i in range(1, len(q) - 1)])
    for i in range(6):
        j = (i + 1) % 6; face(np.array([bas[i], bas[j], mil[j], mil[i]])); face(np.array([mil[i], mil[j], haut[j], haut[i]])); face(np.array([haut[i], haut[j], p]))
    m = Mesh(np.array(V), np.array(F), np.array(N), None, np.array(C)); m = lum(m, np.array(U, F32), 1.0)
    # le bas du cristal disparait dans l'ombre de la roche
    m.c[:, 3] = np.clip(0.45 + m.v[:, 1] / (h * 0.4), 0, 1); return m


def touffe(n, r, h, c, graine, penche=26, etale=0.55):
    """Un bouquet de cristaux : un grand au milieu, les autres penches autour."""
    q = np.random.default_rng(graine); ms = [prisme(r, h, c, q).transform(Rx(q.uniform(-6, 6)) @ Rz(q.uniform(-6, 6)))]
    for i in range(n - 1):
        a = i * 2 * PI / (n - 1) + q.uniform(-0.4, 0.4); k = q.uniform(0.42, 0.80); d = r * etale * 2 * q.uniform(0.7, 1.25)
        m = prisme(r * q.uniform(0.55, 0.85), h * k, c, q); m.transform(T(np.cos(a) * d, -0.02, np.sin(a) * d) @ Ry(-np.degrees(a)) @ Rz(-q.uniform(penche * 0.5, penche * 1.3))); ms.append(m)
    return ms


# --------------------------------------------------------------------------- champignons
def champi(h, r, c, graine=1, pois="#F4FFF0", pied="#D9CCF0", lueur=0.55, seg=16, plat=0.62, courbe=0.12):
    """Champignon de lune : pied souple, chapeau en cloche, dessous qui luit."""
    q = np.random.default_rng(graine); a = q.uniform(0, 2 * PI); bx, bz = np.cos(a) * courbe * h, np.sin(a) * courbe * h; rp = 0.13 * r + 0.10 * h * 0.35
    p = sweep([(0, -0.03, 0), (bx * 0.35, h * 0.45, bz * 0.35), (bx, h, bz)], [rp * 1.25, rp * 0.85, rp * 0.80], 9 if seg > 12 else 6, color=H(pied), n=7 if seg > 12 else 5); ms = [lum(p, np.clip(0.10 + 0.22 * p.v[:, 1] / h, 0, 1))]
    prof = [(0, r * plat * 1.02), (r * 0.30, r * plat * 0.97), (r * 0.62, r * plat * 0.76), (r * 0.86, r * plat * 0.44), (r * 0.99, r * plat * 0.10), (r, -r * 0.02), (r * 0.92, -r * 0.07)]
    k = lathe(prof[::-1], seg, color=H(c[0])); t = np.clip(k.v[:, 1] / (r * plat), 0, 1); k.c[:, :3] = mixc(H(c[0]), H(c[1]), t ** 1.6 * 0.75); lum(k, lueur * (0.55 + 0.45 * t)); ms.append(k)
    d = lathe([(r * 0.92, -r * 0.07), (r * 0.5, r * 0.06), (0.001, r * 0.10)][::-1], seg, color=H(c[1])); d.f = d.f[:, ::-1]; d.n = -d.n
    if d.n[:, 1].mean() > 0: d.f = d.f[:, ::-1]; d.n = -d.n
    ms.append(lum(d, min(1.0, lueur * 1.5)))
    for i in range(5 + int(r * 14) if seg > 12 else 4):
        u = q.uniform(0.18, 0.80); b = q.uniform(0, 2 * PI); y = np.interp(u * r, [0, r * 0.30, r * 0.62, r * 0.86, r * 0.99], [r * plat * 1.02, r * plat * 0.97, r * plat * 0.76, r * plat * 0.44, r * plat * 0.10]); s = r * q.uniform(0.07, 0.14)
        e = ellipsoid((s, s * 0.42, s), (0, 0, 0), 8 if seg > 12 else 6, 5 if seg > 12 else 3, color=H(pois)); nrm = np.array([np.cos(b) * u * 0.9, 1 - u * 0.55, np.sin(b) * u * 0.9]); e.transform(T(np.cos(b) * u * r, y, np.sin(b) * u * r) @ frame_from(nrm / np.linalg.norm(nrm))); ms.append(lum(e, min(1.0, lueur * 1.35)))
    M = T(bx, h - r * 0.02, bz) @ Rx(np.degrees(np.sin(a) * courbe * 1.4)) @ Rz(-np.degrees(np.cos(a) * courbe * 1.4))
    for m in ms[1:]: m.transform(M)
    for m in ms: m.c[:, 3] = np.clip(0.55 + m.v[:, 1] / (0.25 * h + 0.05), 0, 1)
    return ms


def bouquet(n, h, r, c, graine, **k):
    k.setdefault("seg", 10)
    q = np.random.default_rng(graine); out = champi(h, r, c, graine, **k)
    for i in range(n - 1):
        a = i * 2 * PI / max(1, n - 1) + q.uniform(-0.5, 0.5); s = q.uniform(0.42, 0.78); d = r * q.uniform(0.75, 1.15)
        for m in champi(h * s, r * s, c, graine + 7 * i + 3, **k): out.append(m.translate(np.cos(a) * d, 0, np.sin(a) * d))
    return out


# --------------------------------------------------------------------------- pierres
def caillou(r, graine, plat=0.8, mat="roche", tris=260):
    """Un bloc arrondi, facettes douces."""
    q = np.random.default_rng(graine); e = q.uniform(0.82, 1.22, 3) * r * np.array([1, plat, 1])
    m = sdf_mesh(lambda p: (sd_ellipsoid(p, (0, 0, 0), e) + r * 0.17 * bruit(p.astype(np.float64) / r + 9, 1.1, graine, 2)).astype(F32), -e * 1.35, e * 1.35, h=r / 7, tris=tris, mat=mat, project=2)
    up = np.clip(m.n[:, 1], 0, 1); m.c = np.stack([0.5 * smoothstep(0.6, 0.95, up), 0.75 + 0 * up, 0 * up, 0.55 + 0.45 * np.clip(m.n[:, 1] * 0.5 + 0.7, 0, 1)], -1).astype(F32); m.uv2 = np.zeros((len(m.v), 2), F32); return m


def eboulis(etat):
    """Le passage bouche, de moins en moins : trois etats."""
    q = np.random.default_rng(5); places = [(-0.55, 0.30, 0.10, 0.46), (0.50, 0.33, 0.05, 0.50), (0.0, 0.26, 0.42, 0.36), (-0.30, 0.86, 0.0, 0.42), (0.34, 0.92, -0.05, 0.40), (0.02, 1.36, -0.05, 0.36), (-0.72, 0.72, -0.12, 0.30), (0.76, 0.80, -0.14, 0.30), (0.26, 0.16, 0.66, 0.20), (-0.44, 0.13, 0.62, 0.17)]
    garde = {3: range(10), 2: (0, 1, 2, 3, 4, 8, 9), 1: (0, 1, 2, 9)}[etat]; ms = []
    for i, (x, y, z, r) in enumerate(places):
        if i in garde: ms.append(caillou(r, 60 + i, 0.86).transform(T(x, y - (0.10 if etat < 3 else 0.0), z) @ Ry(q.uniform(0, 360))))
    return ms


def fissure():
    """Une plaque de roche fendue : de la lumiere passe par la fente."""
    m = caillou(0.95, 88, 1.0, tris=700); m.v[:, 2] *= 0.34; m.v[:, 1] = m.v[:, 1] * 0.95 + 0.80; m.recompute_normals(); ms = [m]
    for pts, r in (([(-0.10, 1.52, 0.31), (0.06, 1.20, 0.345), (-0.08, 0.92, 0.35), (0.12, 0.62, 0.34), (0.02, 0.30, 0.30)], 0.026), ([(0.06, 1.20, 0.345), (0.34, 1.06, 0.31)], 0.018), ([(-0.08, 0.92, 0.35), (-0.40, 0.76, 0.29)], 0.018), ([(0.12, 0.62, 0.34), (0.38, 0.44, 0.27)], 0.016)):
        ms.append(lum(sweep(pts, r, 5, color=H("#FFE3A0"), n=len(pts) * 3), 1.0))
    return ms


def rocher_rond():
    """La grosse boule qui ferme le raccourci : on la pousse de l'interieur."""
    m = sdf_mesh(lambda p: (np.linalg.norm(p, axis=-1) - 0.86 + 0.05 * bruit(p.astype(np.float64) + 4, 0.8, 71, 2)).astype(F32), (-1, -1, -1), (1, 1, 1), h=0.09, tris=900, project=2); m.c = np.tile(np.array([0, 0.85, 0, 0.95], F32), (len(m.v), 1)); m.uv2 = np.zeros((len(m.v), 2), F32); m.mat = "roche"
    # une spirale gravee, pour voir qu'elle roule
    t = np.linspace(0, 5.2 * PI, 60); rr = 0.05 + 0.030 * t; x, y = np.cos(t) * rr, np.sin(t) * rr; z = np.sqrt(np.clip(0.86 ** 2 - x * x - y * y, 0, 1)) - 0.006; ms = [m]
    for s in (1, -1): ms.append(lum(sweep(np.stack([x * s, y, z * s], -1), 0.020, 5, color=H("#9FD8FF"), n=70), 0.55))
    return ms


# --------------------------------------------------------------------------- portes et mecanismes
PIERRE, PIERRE_C, PIERRE_S = "#8A80A6", "#B0A6C8", "#5C5278"


def croissant(ro, ri, dx, ep, c="#CFE6FF", n=30):
    """Un croissant de lune en relief, ouvert vers la droite."""
    V, F = [], []
    for i in range(n + 1):
        t = -1 + 2 * i / n; a, b = PI + t * (PI - 0.62), PI + t * (PI - 0.95); o = np.array([np.cos(a) * ro, np.sin(a) * ro]); q = np.array([dx + np.cos(b) * ri, np.sin(b) * ri]); m = (o + q) / 2
        for p, z in ((o, 0.0), (o * 0.985 + m * 0.015, ep * 0.7), (m, ep), (q * 0.985 + m * 0.015, ep * 0.7), (q, 0.0)): V.append((p[0], p[1], z))
    for i in range(n):
        for k in range(4): a, b = i * 5 + k, (i + 1) * 5 + k; F += [(a, a + 1, b + 1), (a, b + 1, b)]
    m = Mesh(np.array(V), np.array(F), None, None, np.tile(H(c), (len(V), 1)))
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m


def porte_lune():
    """Une meule de pierre ornee d'un croissant : elle roule sur le cote quand la lumiere touche sa lentille."""
    ms = [obj(lathe([(0, -0.14), (0.90, -0.14), (0.98, -0.07), (0.98, 0.07), (0.90, 0.14), (0, 0.14)], 40, color=H(PIERRE)).transform(Rx(90)), PIERRE), obj(lathe([(0.80, 0.13), (0.86, 0.17), (0.92, 0.13)], 40, color=H(PIERRE_C)).transform(Rx(90)), PIERRE_C)]
    ms += [lum(croissant(0.60, 0.46, 0.20, 0.05).translate(0, 0, 0.15), 0.42)]
    for i in range(8): t = i * PI / 4 + 0.39; ms.append(obj(ellipsoid((0.045, 0.045, 0.03), (np.cos(t) * 0.72, np.sin(t) * 0.72, 0.145), 8, 5), PIERRE_S))
    for i in range(5): t = i * 1.2566 + 0.3; ms.append(lum(ellipsoid((0.030, 0.030, 0.02), (0.30 + np.cos(t) * 0.16, np.sin(t) * 0.16, 0.155), 7, 4, color=H("#FFF3C0")), 0.8))
    return [m.translate(0, 0.98, 0) for m in ms]


def lentille():
    """Le cristal qui commande la porte, dans son anneau de pierre."""
    ms = [obj(lathe([(0.20, -0.06), (0.28, -0.06), (0.30, 0), (0.28, 0.06), (0.20, 0.06)], 24, color=H(PIERRE_C)).transform(Rx(90)).translate(0, 1.18, 0), PIERRE_C), lum(ellipsoid((0.20, 0.20, 0.09), (0, 1.18, 0), 16, 9, color=H("#CFE6FF")), 0.35, 1.0)]
    return ms + [obj(lathe([(0.24, 0), (0.24, 0.10), (0.13, 0.20), (0.10, 0.60), (0.12, 0.88), (0, 0.90)], 12, color=H(PIERRE)), PIERRE)]


def socle_prisme():
    ms = [obj(lathe([(0.34, 0), (0.36, 0.06), (0.30, 0.14), (0.20, 0.18), (0.17, 0.62), (0.25, 0.74), (0.27, 0.80), (0, 0.80)], 18, color=H(PIERRE)), PIERRE)]
    for i in range(8): a = i * PI / 4; ms.append(lum(ellipsoid((0.022, 0.012, 0.022), (np.cos(a) * 0.235, 0.805, np.sin(a) * 0.235), 6, 4, color=H("#A8C6FF")), 0.7))
    return ms


def prisme_tete():
    """Le miroir de cristal : une lame triangulaire dont la pointe montre ou part la lumiere (+z)."""
    P = [(0.0, 0.30), (0.20, -0.14), (-0.20, -0.14)]; m = extrude([(x, y) for x, y in P], 0.62, color=H("#9FD0FF"), bevel=0.03); m.transform(Rx(90)); m.v[:, 1] -= m.v[:, 1].min(); m = m.flat(); t = np.clip(m.v[:, 1] / 0.62, 0, 1); m.c[:, :3] = mixc(H("#5E8FE8"), H("#E6F6FF"), t); ms = [lum(m, 0.30 + 0.25 * t, 1.0)]
    ms += [obj(lathe([(0.23, 0), (0.23, 0.035), (0, 0.035)], 18, color=H("#E8B04A")).translate(0, -0.03, 0), "#E8B04A"), obj(extrude([(0, 0.40), (0.07, 0.27), (-0.07, 0.27)], 0.03, color=H("#E8B04A"), bevel=0.006).transform(Rx(90)).translate(0, 0.01, 0), "#E8B04A")]
    return ms


def conque():
    """L'Echo : une vieille ammonite dans la roche, qui repete les chansons."""
    t = np.linspace(0.6, 6.4 * PI, 150); k = np.exp(0.115 * t); r = 0.028 * k; ms = []
    w = sweep(np.stack([np.cos(t) * r, np.sin(t) * r, 0.05 * np.cos(t * 0)], -1), list(0.014 * k + 0.004), 10, color=H("#C9B8DE"), n=170); m = obj(w); d = np.hypot(m.v[:, 0], m.v[:, 1]); m.c[:, :3] = mixc(H("#8F7FB8"), H("#E9DDF6"), smoothstep(0.0, 0.42, d)); ms.append(m)
    for i in range(34): u = np.interp(i, [0, 33], [2.2 * PI, 6.35 * PI]); q = np.exp(0.115 * u); x, y = np.cos(u) * 0.028 * q, np.sin(u) * 0.028 * q; e = ellipsoid((0.0035 * q, 0.0165 * q, 0.0165 * q), (0, 0, 0), 6, 6, color=H("#F1E8FA")); e.transform(T(x, y, 0.05) @ Rz(np.degrees(u) + 90)); ms.append(obj(e))
    ms.append(lum(ellipsoid((0.10, 0.10, 0.05), (np.cos(t[-1]) * r[-1], np.sin(t[-1]) * r[-1], 0.06), 10, 6, color=H("#BDF6FF")), 0.8))
    for m in ms: m.transform(T(0, 0.98, 0.10) @ S(1.55))
    return ms + [caillou(0.62, 44, 1.15).transform(T(0, 0.55, -0.22) @ S(1.25, 1.25, 0.62)), caillou(0.34, 45, 0.7).transform(T(-0.50, 0.14, 0.02)), caillou(0.30, 46, 0.7).transform(T(0.52, 0.12, 0.04))]


def rideau():
    """Des racines tombees devant le passage secret."""
    q = np.random.default_rng(12); ms = []
    for i in range(17):
        x = -0.95 + i * 0.119; z = q.uniform(-0.07, 0.09); L = q.uniform(1.35, 2.0); c = mixc(H("#6B5A86"), H("#8E7BA8"), np.array([q.uniform(0, 1)]))[0]; ms.append(obj(sweep([(x, 2.05, z - 0.10), (x + q.uniform(-0.05, 0.05), 2.05 - L * 0.5, z + 0.05), (x + q.uniform(-0.09, 0.09), 2.05 - L, z)], [0.040, 0.030, 0.012], 6, color=c, n=8), c))
        if i % 3 == 1: ms.append(lum(ellipsoid((0.035, 0.045, 0.035), (x + 0.02, 2.05 - L * q.uniform(0.5, 0.95), z + 0.05), 8, 6, color=H("#B8FFDE")), 0.9))
    return ms


# --------------------------------------------------------------------------- le nid
def oeuf(casse=0):
    """L'oeuf d'etoile : bleu nuit, taches dorees, tout chaud."""
    pr = [(0, 0), (0.150, 0.025), (0.232, 0.115), (0.250, 0.215), (0.222, 0.345), (0.150, 0.455), (0.066, 0.512), (0, 0.522)]; m = lathe([(r, y) for r, y in pr], 26, color=H("#3E4AA8")); t = m.v[:, 1] / 0.522; m.c[:, :3] = mixc(H("#33348C"), H("#8E9BF2"), t); ms = [lum(m, 0.16 + 0.12 * t)]; q = np.random.default_rng(9)
    for i in range(22):
        a = i * 2.39996; y = 0.05 + 0.43 * (i + 0.5) / 22; r = np.interp(y, [p[1] for p in pr], [p[0] for p in pr]); s = q.uniform(0.014, 0.032); d = np.interp(y, [0, 0.12, 0.26, 0.522], [-0.9, -0.35, 0.25, 1.4]); n = np.array([np.cos(a), d, np.sin(a)]); e = ellipsoid((s, s * 0.32, s), (0, 0, 0), 8, 4, color=H("#FFE08A")); e.transform(T(np.cos(a) * r, y, np.sin(a) * r) @ frame_from(n / np.linalg.norm(n))); ms.append(lum(e, 0.85))
    return ms


def nid():
    """Un cercle de pierres chaudes, garni de plumes et d'eclats d'etoile."""
    q = np.random.default_rng(31); ms = []
    for i in range(11): a = i * 2 * PI / 11; ms.append(caillou(q.uniform(0.20, 0.28), 100 + i, 0.75, tris=150).transform(T(np.cos(a) * 0.72, 0.10, np.sin(a) * 0.66) @ Ry(q.uniform(0, 360))))
    ms.append(lum(lathe([(0.66, 0.02), (0.45, 0.075), (0.0, 0.10)][::-1], 24, color=H("#FF9A4A")), 0.55))
    for i in range(40):
        a, r, t = q.uniform(0, 2 * PI), q.uniform(0.10, 0.58), q.uniform(0, PI); L = q.uniform(0.14, 0.24); x, z = np.cos(a) * r, np.sin(a) * r; c = ["#E8D8C0", "#C9B49A", "#F3E8D6", "#D7C6E6"][i % 4]; ms.append(obj(sweep([(x - np.cos(t) * L / 2, 0.09 + q.uniform(0, 0.05), z - np.sin(t) * L / 2), (x, 0.12 + q.uniform(0, 0.05), z), (x + np.cos(t) * L / 2, 0.10 + q.uniform(0, 0.05), z + np.sin(t) * L / 2)], [0.004, 0.020, 0.004], 5, color=H(c), n=5), c))
    return ms


# --------------------------------------------------------------------------- pierres plates, chute, lampe
def dalle(r, graine):
    m = caillou(r, graine, 0.26, tris=220); m.v[:, 1] = np.minimum(m.v[:, 1], r * 0.10); m.recompute_normals(); m.c[:, 1] = 0.15; return m


def cascade():
    """Le rideau d'eau, deux nappes legerement courbees (UV : x en travers, y vers le bas)."""
    ms = []
    for w, z, h in ((1.75, 0.0, 3.3), (1.15, 0.13, 3.1)):
        nu, nv = 9, 14; V, U = [], []
        for j in range(nv):
            v = j / (nv - 1); y = h * (1 - v); av = 0.42 * v ** 2
            for i in range(nu): u = i / (nu - 1) - 0.5; V.append((u * w * (1 + 0.12 * v), y, z + av - 0.35 * (u * 2) ** 2 * 0.3)); U.append((i / (nu - 1), v * h / 3.0))
        m = Mesh(V, grid_faces(nv, nu), uv=U); m.recompute_normals()
        if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.mat = "eau"; m.uv2 = np.zeros((len(m.v), 2), F32); ms.append(m)
    return ms


def lanterne():
    """La lampe d'explorateur : cage de laiton, un cristal a l'interieur, une anse."""
    L = "#E0A94A"; ms = [obj(lathe([(0, 0), (0.062, 0), (0.066, 0.010), (0.058, 0.022), (0, 0.022)], 16, color=H(L)), L), obj(lathe([(0.058, 0.128), (0.066, 0.140), (0.040, 0.170), (0.014, 0.180), (0, 0.180)][::-1], 16, color=H(L)), L)]
    ms += [obj(sweep([(np.cos(a) * 0.056, 0.02, np.sin(a) * 0.056), (np.cos(a) * 0.056, 0.13, np.sin(a) * 0.056)], 0.0045, 5, color=H(L), n=2), L) for a in np.arange(6) * PI / 3]
    a = np.linspace(0, PI, 12); ms.append(obj(sweep(np.stack([np.cos(a) * 0.042, 0.172 + np.sin(a) * 0.058, 0 * a], -1), 0.0055, 6, color=H("#8A5A2E"), n=16), "#8A5A2E"))
    return ms + [m.translate(0, 0.022, 0) for m in touffe(4, 0.017, 0.088, ("#FFC65A", "#FFF6D0"), 3, 16, 0.5)]


def fini(ms):
    """Fusionne par matiere et calcule les creux des objets opaques."""
    by = {}
    for m in ms: by.setdefault(m.mat, []).append(m)
    out = [merge(v, k) for k, v in by.items()]; o = [m for m in out if m.mat == "objet"]
    if o: vertex_ao(o, 14, 0.4, 0.7)
    return out


MODELES = {
    "cristal_1": lambda: touffe(5, 0.085, 0.42, ("#FFFFFF", "#FFFFFF"), 11), "cristal_2": lambda: touffe(6, 0.075, 0.34, ("#FFFFFF", "#FFFFFF"), 12, 34), "cristal_3": lambda: touffe(4, 0.105, 0.50, ("#FFFFFF", "#FFFFFF"), 13, 20),
    "champi_1": lambda: bouquet(3, 0.24, 0.115, TURQ, 21), "champi_2": lambda: bouquet(4, 0.20, 0.100, VERT, 22), "champi_3": lambda: bouquet(2, 0.30, 0.130, ROSE, 23),
    "cloche": lambda: champi(0.62, 0.44, ("#FFFFFF", "#FFFFFF"), 24, lueur=0.30, seg=24, plat=0.72, courbe=0.0),
    "eboulis_3": lambda: eboulis(3), "eboulis_2": lambda: eboulis(2), "eboulis_1": lambda: eboulis(1), "fissure": fissure, "rocher_rond": rocher_rond,
    "porte_lune": porte_lune, "lentille": lentille, "prisme_socle": socle_prisme, "prisme_tete": prisme_tete, "conque": conque, "rideau": rideau, "oeuf": oeuf, "nid": nid, "cascade": cascade, "lanterne": lanterne,
}


def modeles():
    from grotte_objets import dalle_fresque
    out = {k: fini(f()) for k, f in MODELES.items()}; out["fresque"] = dalle_fresque(); p = os.path.join(ROOT, "assets/models/grotte_decor.glb"); print(save_static(p, out)); print(os.path.getsize(p) // 1024, "Ko")


if __name__ == "__main__":
    if sys.argv[1] == "modeles": modeles()


# --------------------------------------------------------------------------- chaque salle : ce qui y pousse, ce qui y brille
CIEL, LILAS, CORAIL, MIEL = ("#4F9BE8", "#D2F1FF"), ("#8E6BE0", "#EAD8FF"), ("#E8683E", "#FFD9A0"), ("#E0A63A", "#FFF2BE")
FICHES = {
    # ch : champignons geants (angle, retrait, hauteur, rayon, couleur) ; cr : grands cristaux (angle, retrait, nombre, rayon, hauteur, couleur)
    "seuil": dict(nom="Le vestibule", teintes=dict(pierre_a="#C2AFC4", pierre_b="#84719C", joint="#4B4068", terre="#C3A9A6", mousse="#79AD84", veine="#FFE6A8"), veines=0.25, jour=0.55,
                  ch=[(118, 0.5, 0.95, 0.42, VERT), (236, 0.55, 0.75, 0.34, TURQ)], cr=[(196, 0.35, 5, 0.13, 0.95, CIEL)], cristaux=3, champis=4, bleus=("#4F9BE8", "#D2F1FF"), mur=(8, CIEL), petits=(5, VERT)),
    "galerie": dict(nom="La galerie des champignons", teintes=dict(pierre_a="#8AA6B4", pierre_b="#4B6382", joint="#2A3557", terre="#7E93A0", mousse="#5CC59C", veine="#8CFFD8"), veines=0.45, jour=0.0,
                    ch=[(148, 0.7, 2.10, 1.02, TURQ), (131, 0.5, 1.35, 0.62, VERT), (232, 0.7, 1.75, 0.86, VERT), (246, 0.4, 1.10, 0.52, TURQ), (108, 0.5, 1.55, 0.74, ROSE), (208, 0.5, 1.25, 0.60, ROSE), (76, 0.6, 0.95, 0.50, VERT), (288, 0.6, 0.90, 0.46, TURQ)], cr=[(220, 0.3, 4, 0.12, 0.80, TURQ)], cristaux=2, champis=8, bleus=TURQ, mur=(6, TURQ), petits=(14, VERT)),
    "lac": dict(nom="Le lac miroir", teintes=dict(pierre_a="#7E9CC6", pierre_b="#40578F", joint="#222E5C", terre="#7F94B8", mousse="#4FB0B0", veine="#7FE8FF"), veines=0.70, jour=0.0,
                ch=[(97, 0.6, 1.15, 0.56, TURQ), (300, 0.6, 0.85, 0.44, VIOLET)], cr=[(143, 0.4, 6, 0.20, 1.60, CIEL), (222, 0.4, 5, 0.17, 1.30, TURQ), (118, 0.35, 4, 0.13, 0.95, LILAS), (250, 0.35, 4, 0.12, 0.85, CIEL)], cristaux=5, champis=5, bleus=CIEL, mur=(14, CIEL), petits=(7, TURQ)),
    "cristaux": dict(nom="La salle des cristaux", teintes=dict(pierre_a="#A98FD0", pierre_b="#5F4A9A", joint="#33265F", terre="#9A86B8", mousse="#7C8FD0", veine="#E2A8FF"), veines=0.95, jour=0.0,
                     ch=[(64, 0.6, 0.80, 0.42, ROSE)], cr=[(204, 0.4, 7, 0.26, 2.20, LILAS), (150, 0.4, 6, 0.22, 1.85, ROSE), (128, 0.4, 5, 0.18, 1.45, CIEL), (232, 0.4, 5, 0.17, 1.30, ROSE), (112, 0.35, 4, 0.14, 1.05, LILAS), (300, 0.6, 4, 0.12, 0.70, CIEL)], cristaux=7, champis=3, bleus=LILAS, mur=(20, LILAS), petits=(3, ROSE)),
    "nid": dict(nom="Le nid", teintes=dict(pierre_a="#D6A08C", pierre_b="#8E5468", joint="#4A2A4A", terre="#C79A84", mousse="#C9A45E", veine="#FFB45A"), veines=1.25, jour=0.0,
                ch=[(128, 0.5, 1.10, 0.52, OR), (236, 0.5, 0.90, 0.44, OR)], cr=[(160, 0.35, 6, 0.19, 1.55, CORAIL), (202, 0.35, 5, 0.17, 1.30, MIEL), (110, 0.35, 4, 0.13, 0.90, CORAIL)], cristaux=3, champis=3, bleus=CORAIL, mur=(12, CORAIL), petits=(5, OR)),
    "secret_flair": dict(nom="La cachette", teintes=dict(pierre_a="#C6B28E", pierre_b="#8A6F5E", joint="#4E3A40", terre="#C2A584", mousse="#8FB36A", veine="#FFE08A"), veines=0.6, jour=0.0, ch=[(206, 0.35, 0.80, 0.38, OR)], cr=[(150, 0.3, 5, 0.12, 0.80, MIEL)], cristaux=1, champis=1, bleus=MIEL, mur=(5, MIEL), petits=(3, OR)),
    "secret_echo": dict(nom="La chambre de l'écho", teintes=dict(pierre_a="#8FB8A6", pierre_b="#4E7A78", joint="#29444F", terre="#86A898", mousse="#62C98E", veine="#A8FFD0"), veines=0.8, jour=0.0, ch=[(204, 0.35, 0.95, 0.46, VERT), (120, 0.35, 0.70, 0.36, TURQ)], cr=[(160, 0.3, 4, 0.11, 0.70, TURQ)], cristaux=1, champis=2, bleus=TURQ, mur=(5, TURQ), petits=(5, VERT)),
    "secret_cascade": dict(nom="L'envers de la cascade", teintes=dict(pierre_a="#8FB0D8", pierre_b="#4C68A4", joint="#28356A", terre="#8AA2C6", mousse="#58B8B8", veine="#A0F0FF"), veines=0.8, jour=0.0, ch=[(210, 0.35, 0.75, 0.38, TURQ)], cr=[(156, 0.3, 5, 0.13, 0.90, CIEL), (120, 0.3, 4, 0.10, 0.60, LILAS)], cristaux=1, champis=1, bleus=CIEL, mur=(6, CIEL), petits=(3, TURQ)),
}
CLOCHES = [(-3.1, -2.1, 1.18), (-1.75, -2.85, 1.0), (-0.55, -1.75, 0.84), (0.75, -2.55, 0.70), (1.75, -1.45, 0.58)]      # la gamme, de la plus grave a la plus aigue
PRISMES = [(-5.0, 1.9), (-3.4, -3.0), (4.0, -1.9)]


def f1(v): return np.array([float(v)])


def bord(s, a, retrait):
    """Point du sol pres de la paroi, dans une direction donnee."""
    ux, uz = vers(a); t = 0.4
    while t < 14 and float(s.plan(f1(ux * t), f1(uz * t))[0]) < -retrait: t += 0.05
    return ux * t, uz * t


def a_part(x, z, prises, r): return all(np.hypot(x - a, z - b) > r + c for a, b, c in prises)


def atteint(d, seuil=0.30):
    """Cases ou l'on peut marcher depuis l'entree de la salle : tache la plus grande de la carte des obstacles."""
    from scipy import ndimage as ndi
    lab, n = ndi.label(d > seuil); return lab == (1 + int(np.argmax(ndi.sum(d > seuil, lab, range(1, n + 1)))))


def une_salle(nom):
    s = Salle(nom); F = FICHES[nom]; q = np.random.default_rng(s.g + 500); ms = []; lampes = []; sol = lambda x, z: float(s.sol(f1(x), f1(z))[0])
    prises = [(v[0], v[1], 1.15 if k else 2.0) for k, v in s.d["sorties"].items()] + [(a, b, c * 0.55) for a, b, c in s.d.get("garde", [])] + [(a, b, 0.55) for a, b in s.d.get("gue", [])]
    def pose(m, x, z, y=None, yaw=0.0, k=1.0): return [e.transform(T(x, sol(x, z) - 0.03 if y is None else y, z) @ Ry(yaw) @ S(k)) for e in m]
    def lampe(x, y, z, c, e, r): lampes.append([round(x, 2), round(y, 2), round(z, 2), c, round(e, 2), round(r, 1)])
    for i, (a, ret, h, r, c) in enumerate(F["ch"]):
        x, z = bord(s, a, ret); ms += pose(champi(h, r, c, 300 + i + s.g, lueur=0.60, seg=20, courbe=0.10), x, z); s.decor.append((x, z, 0.10 + 0.13 * h)); prises.append((x, z, 0.45)); d = np.hypot(x, z) + 1e-6; lampe(x - x / d * 0.55, h * 0.62, z - z / d * 0.55, c[1], 0.75 + 0.42 * h, 2.6 + 1.5 * h)
    for i, (a, ret, n, r, h, c) in enumerate(F["cr"]):
        x, z = bord(s, a, ret); ms += pose(touffe(n, r, h, c, 400 + i + s.g, 30, 0.72), x, z); s.decor.append((x, z, r * 1.9)); prises.append((x, z, r * 2.0 + 0.2)); d = np.hypot(x, z) + 1e-6; lampe(x - x / d * 0.6, h * 0.55, z - z / d * 0.6, c[1], 0.8 + 0.5 * h, 2.6 + 1.6 * h)
    # petits cristaux accroches aux parois
    n, c = F["mur"]; k = 0
    for _ in range(900):
        if k >= n: break
        a, y = q.uniform(62, 298), q.uniform(0.7, 2.3); ux, uz = vers(a); t = 0.5; p = lambda u: np.array([[ux * u, y, uz * u]])
        while t < 14 and float(s.paroi(p(t))[0]) > 0.02: t += 0.04
        x, z = ux * t, uz * t
        if any(np.hypot(x - v[0], z - v[1]) < 1.25 for v in s.d["sorties"].values()) or float(s.haut(f1(x), f1(z))[0]) < y + 0.7: continue
        e = 0.04; g = np.array([float(s.paroi(np.array([[x + dx, y + dy, z + dz]]))[0]) - float(s.paroi(np.array([[x - dx, y - dy, z - dz]]))[0]) for dx, dy, dz in ((e, 0, 0), (0, e, 0), (0, 0, e))]); g = g / (np.linalg.norm(g) + 1e-9); g[1] += 0.45; g /= np.linalg.norm(g); k += 1; r = q.uniform(0.035, 0.075)
        for m in touffe(3, r, r * q.uniform(4.0, 6.0), c, 700 + k + s.g, 34, 0.6): ms.append(m.transform(T(x - g[0] * 0.03, y - g[1] * 0.03, z - g[2] * 0.03) @ frame_from(g)))
    # petits champignons de decor et cailloux
    n, c = F["petits"]; k = 0
    for _ in range(2000):
        if k >= n: break
        x, z = q.uniform(-s.x1, s.x1), q.uniform(s.z0, s.av); p = float(s.plan(f1(x), f1(z))[0]); l = float(s.lac(f1(x), f1(z))[0])
        if not (-0.55 < p < -0.12) or l < 0.25 or not a_part(x, z, prises, 0.12): continue
        h = q.uniform(0.10, 0.24); ms += pose(champi(h, h * 0.55, c, 800 + k + s.g, lueur=0.55, seg=8), x, z); prises.append((x, z, 0.12)); k += 1
    k = 0
    for _ in range(2000):
        if k >= (10 if nom.startswith("secret") else 26): break
        x, z = q.uniform(-s.x1, s.x1), q.uniform(s.z0, s.av); p = float(s.plan(f1(x), f1(z))[0]); l = float(s.lac(f1(x), f1(z))[0])
        if not (-2.0 < p < -0.10) or l < 0.2: continue
        ms += pose([caillou(q.uniform(0.05, 0.14), 900 + k + s.g, 0.6, tris=44)], x, z, yaw=q.uniform(0, 360)); k += 1
    if "gue" in s.d:
        for i, (x, z) in enumerate(s.d["gue"]): ms.append(dalle(0.52, 950 + i).transform(T(x, -0.05, z) @ Ry(i * 47)))
    points = {}
    if nom == "galerie": points = {"conque": [2.95, -4.25, -18], "cloches": [list(c) for c in CLOCHES]}; s.decor += [(2.95, -4.45, 0.62)] + [(x, z, 0.20 * k) for x, z, k in CLOCHES]
    if nom == "cristaux": points = {"prismes": [list(p) for p in PRISMES], "lentille": [1.75, -5.0]}; s.decor += [(x, z, 0.34) for x, z in PRISMES] + [(1.75, -5.0, 0.24)]
    if nom == "nid": points = {"nid": [0.0, -2.4]}; s.decor += [(0.0, -2.4, 0.92)]
    if nom == "seuil": points = {"fresque": [0.0, -3.45]}; s.decor += [(0.0, -3.62, 1.05), (-0.75, -3.62, 0.30), (0.75, -3.62, 0.30)]
    if nom == "lac": points = {"cascade": [0.4, -5.85], "larme": [1.75, -1.45]}
    if nom.startswith("secret"): x, z = bord(s, 180, 0.62); points = {"coffre": [round(x, 2), round(z, 2)]}; s.decor += [(x, z, 0.42)]
    nx, nz, d, h = s.cartes(); ok = atteint(d); dossier = os.path.join(ROOT, "data/grotte"); os.makedirs(dossier, exist_ok=True)
    np.clip(d * 40 + 60, 0, 255).round().astype(np.uint8).tofile(os.path.join(dossier, nom + "_murs.bin")); np.round(h * 1000).astype("<i2").tofile(os.path.join(dossier, nom + "_sol.bin"))
    def libre(x, z, r):
        i, j = int(round((x + s.x1) / G.PAS)), int(round((z - s.z0) / G.PAS)); k = int(np.ceil(r / G.PAS)); return ok[max(0, j - k):j + k + 1, max(0, i - k):i + k + 1].any()
    # ce qui se recolte : au pied des parois, toujours a portee de main
    recolte = {"cristaux": [], "champis": []}
    for genre, combien, (p0, p1), r in (("cristaux", F["cristaux"], (-1.05, -0.45), 0.42), ("champis", F["champis"], (-1.45, -0.35), 0.34)):
        for _ in range(6000):
            if len(recolte[genre]) >= combien: break
            x, z = q.uniform(-s.x1, s.x1), q.uniform(s.z0, s.av - 0.5); p = float(s.plan(f1(x), f1(z))[0]); l = float(s.lac(f1(x), f1(z))[0]); i, j = int(round((x + s.x1) / G.PAS)), int(round((z - s.z0) / G.PAS))
            if not (p0 < p < p1) or l < 0.55 or d[j, i] < 0.16 or not libre(x, z, 0.70) or not a_part(x, z, prises, r + 0.12): continue
            recolte[genre].append([round(float(x), 2), round(float(z), 2), int(q.integers(1, 4)), int(q.integers(0, 360))]); prises.append((x, z, r))
        if len(recolte[genre]) < combien: print("   manque", genre, nom, len(recolte[genre]), "sur", combien)
    out = dict(nom=F["nom"], teintes=F["teintes"], veines=F["veines"], jour=F["jour"], couleurs=list(F["bleus"]), nx=nx, nz=nz, x0=round(float(-s.x1), 3), z0=round(float(s.z0), 3), avant=round(float(s.av), 2), haut=s.d["haut"], sorties={k: [round(float(c), 2) for c in v] for k, v in s.d["sorties"].items()}, lumieres=lampes, points=points, **recolte)
    return ms, out


def places():
    models, data = {}, {}
    for nom in SALLES: ms, data[nom] = une_salle(nom); models["decor_" + nom] = fini(ms); print(nom, sum(m.tris() for m in models["decor_" + nom]), "triangles,", len(data[nom]["lumieres"]), "lampes,", len(data[nom]["cristaux"]), "cristaux,", len(data[nom]["champis"]), "champignons")
    p = os.path.join(ROOT, "assets/models/grotte_salles.glb"); save_static(p, models); print(os.path.getsize(p) // 1024, "Ko")
    json.dump({"pas": G.PAS, "salles": data}, open(os.path.join(ROOT, "data/grotte.json"), "w"), ensure_ascii=False, separators=(",", ":"))


if __name__ == "__main__" and sys.argv[1] in ("places", "tout"): places()
