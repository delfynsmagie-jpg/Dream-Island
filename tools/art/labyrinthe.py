"""Le labyrinthe de Belle-Etoile (0.26) : haies taillees, portes a deux, dalles, cles, arche d'entree et la cloche du coeur.

python3 tools/art/labyrinthe.py    -> assets/models/lieu_labyrinthe.glb
Zones : 1 le feuillage (il change avec la saison), 2 les fleurs, 3 le bois peint ; 0 garde sa couleur.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, OUT, WHITE, GOLD, H, finish, save_static, PI, arch_poly  # noqa: E402
from meshlib import Mesh, mixc  # noqa: E402
from meubles import z2  # noqa: E402

sin, cos = np.sin, np.cos
P = 2.3                                # d'un carrefour a l'autre (voir LieuLabyrinthe.PAS)
HAUT, EP = 1.12, 0.60
BOIS = H("#C98F5C"); BOIS_F = H("#8A5B3A"); BOIS_C = H("#E8C08F"); PIERRE = H("#E4DCCB"); PIERRE_F = H("#B9AE9C"); ROUGE = H("#E8566A"); BLEU = H("#5C8FE8"); CREME = H("#FFF6E2")


def bosse(x, y, z): return 0.5 * sin(x * 7.1 + y * 5.3) + 0.3 * sin(z * 11.0 + x * 4.3 + 1.7) + 0.35 * sin(y * 9.0 - x * 6.1 + 0.6)


def feuille(m, h=HAUT):
    """Le feuillage : blanc casse, sombre en bas et clair en haut ; la teinte vient de la saison."""
    b = bosse(m.v[:, 0], m.v[:, 1], m.v[:, 2]); k = np.clip(0.60 + 0.34 * m.v[:, 1] / h + 0.13 * b, 0.45, 1.0); m.c[:, :3] = k[:, None] * np.array([1.0, 1.0, 0.97]); return z2(m, 1)


def mur(L=P, h=HAUT, e=EP, nx=9, seed=0.0):
    """Une longueur de haie, le long de x, arrondie au sommet et un peu moutonneuse."""
    r = 0.20; prof = [(-e / 2, 0.0), (-e / 2 - 0.012, h * 0.34), (-e / 2, h - r)] + [(-e / 2 + r - r * cos(t), h - r + r * sin(t)) for t in (PI * 0.22, PI * 0.42)]
    prof = prof + [(0.0, h + 0.012)] + [(-a, b) for a, b in prof[::-1]]; n = len(prof); V, F_ = [], []
    for i in range(nx + 1):
        x = -L / 2 + L * i / nx
        for z, y in prof: V.append((x, y, z))
    V = np.array(V, float); b = bosse(V[:, 0] + seed, V[:, 1], V[:, 2]); up = np.clip(V[:, 1] / 0.25, 0, 1); V[:, 2] += np.sign(V[:, 2]) * 0.030 * b * up; V[:, 1] += 0.022 * b * (V[:, 1] > h * 0.8)
    for i in range(nx):
        for j in range(n - 1): a = i * n + j; F_ += [(a, a + 1, a + n + 1), (a, a + n + 1, a + n)]
    m = Mesh(V, np.array(F_)); m.recompute_normals()
    if np.mean(m.n[:, 1]) < 0: m.f = m.f[:, ::-1]; m.recompute_normals()
    return feuille(m)


def fleurs(g, n, L=P):
    """Quelques fleurs piquees dans la haie."""
    ms = []
    for k in range(n):
        x = g.uniform(-L / 2 + 0.25, L / 2 - 0.25); s = 1 if k % 2 == 0 else -1; y = g.uniform(0.42, HAUT - 0.16); z = s * (EP / 2 + 0.012); r = g.uniform(0.040, 0.058)
        if g.uniform() < 0.4: y, z = HAUT + 0.015, g.uniform(-0.14, 0.14)
        ms.append(Sp(r, r * 0.8, r, x, y, z, 2, None, 6, 4)); ms.append(Sp(r * 0.42, r * 0.42, r * 0.42, x, y + (r * 0.5 if abs(z) < 0.2 else 0.0), z + (0.0 if abs(z) < 0.2 else s * r * 0.75), 0, GOLD, 5, 3))
    return ms


def petites_feuilles(g, n, L=P, rond=0.0):
    """Des feuilles qui depassent, plus claires : la haie a l'air taillee, pas moulee."""
    V, F_, C_ = [], [], []
    for k in range(n):
        if rond: a = g.uniform(0, 2 * PI); t = g.uniform(-0.35, 1.35); c = np.array([sin(a) * cos(t) * rond, 0.62 + sin(t) * 0.68, cos(a) * cos(t) * rond]); no = np.array([sin(a) * cos(t), sin(t) * 0.7, cos(a) * cos(t)])
        elif g.uniform() < 0.42: c = np.array([g.uniform(-L / 2, L / 2), HAUT + 0.01, g.uniform(-EP / 2 + 0.06, EP / 2 - 0.06)]); no = np.array([g.uniform(-0.3, 0.3), 1.0, g.uniform(-0.3, 0.3)])
        else: s = 1 if g.uniform() < 0.5 else -1; c = np.array([g.uniform(-L / 2, L / 2), g.uniform(0.16, HAUT - 0.10), s * (EP / 2 + 0.012)]); no = np.array([g.uniform(-0.3, 0.3), 0.45, s])
        no = no / np.linalg.norm(no); u = np.cross(no, g.normal(size=3)); u /= np.linalg.norm(u); w = np.cross(no, u); l, e = g.uniform(0.085, 0.13), g.uniform(0.030, 0.045); b = len(V)
        V += [c - u * l * 0.5, c + w * e + no * 0.022, c + u * l * 0.5 + no * 0.05, c - w * e + no * 0.022]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3), (b, b + 2, b + 1), (b, b + 3, b + 2)]; q = g.uniform(0.62, 1.12); C_ += [[q, q, q * 0.92]] * 4
    m = Mesh(np.array(V, float), np.array(F_)); m.recompute_normals(); m.n[:] = np.where(np.abs(m.n) < 2, m.n, m.n); up = np.array(V, float); N_ = np.repeat(np.array([[0.0, 1.0, 0.0]]), len(V), 0); m.n = (N_ * 0.55 + np.sign(up[:, [2]]) * np.array([[0, 0, 0.45]])).astype(np.float32); m.c[:, :3] = np.clip(np.array(C_), 0, 1.0); return z2(m, 1)


def haie_a(): return [mur(seed=0.0), petites_feuilles(np.random.default_rng(13), 16)] + fleurs(np.random.default_rng(3), 5)
def haie_b(): return [mur(seed=4.7), petites_feuilles(np.random.default_rng(14), 16)] + fleurs(np.random.default_rng(8), 4)


def boule():
    """Le buis rond d'un carrefour : il cache la jonction des haies."""
    m = ellipsoid((0.43, 0.68, 0.43), (0, 0.62, 0), 12, 9, "objet", (1, 1, 1)); b = bosse(m.v[:, 0] * 1.3, m.v[:, 1], m.v[:, 2] * 1.3); n = m.v - np.array([0, 0.62, 0]); m.v = (m.v + n * 0.045 * b[:, None]).astype(np.float32); m.recompute_normals(); return [feuille(m, 1.30), petites_feuilles(np.random.default_rng(15), 12, rond=0.44)]


# --------------------------------------------------------------------------- les portes
def porte_cadre():
    """Deux piliers, une arche de bois, et deux medaillons : ils s'allument quand on est sur les dalles. Passage de 1,50 m."""
    ms = []
    for s in (-1, 1): ms += [B(0.24, 1.72, 0.36, s * 0.86, 0, 0, 0, PIERRE, r=0.035, seg=2), B(0.32, 0.13, 0.44, s * 0.86, 1.70, 0, 0, PIERRE_F, r=0.03, seg=2), B(0.32, 0.12, 0.44, s * 0.86, 0, 0, 0, PIERRE_F, r=0.03, seg=2), Sp(0.13, 0.13, 0.13, s * 0.86, 1.93, 0, 0, GOLD, 16, 10)]
    arc = [(0.86 * cos(t), 1.78 + 0.42 * sin(t), 0.0) for t in np.linspace(0, PI, 22)]; ms.append(Tu(arc, 0.070, 3, None, 9))
    return ms


def porte_vantail():
    """Un battant de bois, charniere en x = 0, large de 0,74 : on le tourne pour ouvrir."""
    w, h = 0.74, 1.46; ms = [B(w - 0.02, 0.10, 0.075, w / 2, 0.10, 0, 3, None, r=0.018), B(w - 0.02, 0.10, 0.075, w / 2, 1.18, 0, 3, None, r=0.018)]
    for k in range(5): x = 0.085 + k * 0.143; ms.append(B(0.118, h - 0.10 + 0.035 * k, 0.050, x, 0.06, 0, 3, None, r=0.018, seg=2))
    return ms + [Sp(0.042, 0.042, 0.042, w - 0.10, 0.74, 0.05, 0, GOLD, 12, 8), Sp(0.042, 0.042, 0.042, w - 0.10, 0.74, -0.05, 0, GOLD, 12, 8)]


def medaillon():
    """Le temoin d'une dalle : un rond de pierre et son etoile, qui s'allume."""
    return [Cy(0.17, 0.17, 0.05, 0, 0, 0, 0, PIERRE_F, 26, M=Rx(90) @ T(0, -0.025, 0)), St(0.135, 0, 0, 0, 1, None, 0.075, glow=0.9)]


def dalle():
    """La dalle sur laquelle on se met a deux : elle s'enfonce sous le pied."""
    return [Cy(0.58, 0.54, 0.10, 0, 0, 0, 0, PIERRE, 36, b=0.025), St(0.36, 0, 0, 0, 1, None, 0.022, M=T(0, 0.103, 0) @ Rx(-90), glow=0.55), Tu([(sin(a) * 0.49, 0.098, cos(a) * 0.49) for a in np.linspace(0, 2 * PI, 34)], 0.018, 0, PIERRE_F, 6)]


def socle_dalle(): return [Cy(0.70, 0.70, 0.022, 0, 0, 0, 0, PIERRE_F, 36, b=0.008)]


def cle():
    """Une grande cle doree, en forme de feuille."""
    ms = [Tu([(0.15 * cos(t), 0.62 + 0.15 * sin(t), 0) for t in np.linspace(0, 2 * PI, 30)], 0.034, 0, GOLD, 9, glow=0.35), Cy(0.030, 0.030, 0.44, 0, 0.05, 0, 0, GOLD, 12, glow=0.35)]
    return ms + [B(0.15, 0.06, 0.045, 0.085, 0.07, 0, 0, GOLD, r=0.012, glow=0.35), B(0.11, 0.06, 0.045, 0.065, 0.19, 0, 0, GOLD, r=0.012, glow=0.35), Sp(0.05, 0.05, 0.035, 0, 0.62, 0, 1, None, 12, 8, glow=0.6)]


def serrure():
    """Le gros cadenas d'une porte a cle."""
    ms = [B(0.38, 0.32, 0.13, 0, -0.16, 0, 0, GOLD, r=0.05, seg=3), Tu([(0.11 * cos(t), 0.14 + 0.13 * sin(t), 0) for t in np.linspace(0, PI, 16)], 0.030, 0, H("#D9DEE8"), 9)]
    return ms + [Cy(0.045, 0.045, 0.02, 0, 0, 0, 0, INK, 14, M=T(0, 0.02, 0.066) @ Rx(90) @ T(0, -0.01, 0)), B(0.028, 0.10, 0.02, 0, -0.09, 0.066, 0, INK, r=0.004)]


# --------------------------------------------------------------------------- l'entree et le coeur
def arche():
    """La grande arche de verdure, avec son fronton : on passe dessous pour entrer. Passage de 2 m."""
    ms = []
    for s in (-1, 1):
        for k in range(4): m = ellipsoid((0.46, 0.44, 0.46), (s * 1.42, 0.40 + 0.56 * k, 0), 14, 9, "objet", (1, 1, 1)); ms.append(feuille(m, 2.6))
    for t in np.linspace(0.16, PI - 0.16, 9): m = ellipsoid((0.44, 0.40, 0.42), (1.42 * cos(t), 2.18 + 0.86 * sin(t), 0), 14, 9, "objet", (1, 1, 1)); ms.append(feuille(m, 3.2))
    g = np.random.default_rng(2)
    for k in range(26):
        t = g.uniform(-0.55, PI + 0.55); x, y = (1.42 * cos(t), 2.18 + 0.86 * sin(t)) if 0 < t < PI else (np.sign(cos(t)) * 1.42, 2.18 - 2.6 * (abs(t - PI / 2) - PI / 2))
        a = g.uniform(0, 2 * PI); s = 1 if k % 2 == 0 else -1; r = g.uniform(0.055, 0.080); dx, dy = 0.34 * cos(a), 0.30 * sin(a); ms += [Sp(r, r, r * 0.8, x + dx, max(0.25, y + dy), s * 0.37, 2, None, 8, 5), Sp(r * 0.4, r * 0.4, r * 0.4, x + dx, max(0.25, y + dy), s * (0.37 + r * 0.7), 0, GOLD, 6, 4)]
    # le fronton : une planche en banderole, et la cle au-dessus
    ms += [Ex([(-1.30, -0.20), (1.30, -0.20), (1.42, 0.0), (1.30, 0.20), (-1.30, 0.20), (-1.42, 0.0)], 0.07, 0, 2.62, 0.50, 0, BOIS_C, 0.018), Ex([(-1.22, -0.145), (1.22, -0.145), (1.31, 0.0), (1.22, 0.145), (-1.22, 0.145), (-1.31, 0.0)], 0.02, 0, 2.62, 0.545, 0, CREME, 0.006)]
    for s in (-1, 1): ms.append(Tu([(s * 1.05, 2.62, 0.46), (s * 1.10, 2.58, 0.10)], 0.030, 0, BOIS_F, 7, n=2))
    return ms


def cloche_coeur():
    """Au coeur du labyrinthe : un petit portique blanc, des rosiers, et sa cloche d'or. On la sonne, et c'est gagne."""
    ms = [Cy(0.98, 0.94, 0.09, 0, 0, 0, 0, PIERRE, 44, b=0.02), Cy(0.80, 0.80, 0.012, 0, 0.088, 0, 2, None, 40)]
    for s in (-1, 1): ms += [Cy(0.065, 0.055, 1.62, s * 0.62, 0.09, 0, 0, WHITE, 16), Cy(0.10, 0.09, 0.09, s * 0.62, 0.09, 0, 0, CREME, 16)]
    ms.append(Tu([(0.62 * cos(t), 1.70 + 0.40 * sin(t), 0) for t in np.linspace(0, PI, 24)], 0.058, 0, WHITE, 10)); ms.append(St(0.17, 0, 2.27, 0, 0, GOLD, 0.06, glow=0.6))
    g = np.random.default_rng(6)
    for k in range(16):
        t = g.uniform(0, PI); x, y = 0.62 * cos(t), 1.70 + 0.40 * sin(t); s = 1 if k % 2 == 0 else -1; r = g.uniform(0.045, 0.065); ms += [Sp(r, r, r, x, y, s * 0.065, 2, None, 8, 5)]
        if k % 3 == 0: ms.append(Sp(0.075, 0.03, 0.045, x + 0.05, y + 0.02, s * 0.05, 1, None, 8, 4))
    return ms


def cloche():
    """La cloche seule, pendue a l'origine : elle se balance."""
    prof = [(0.0, 0.0), (0.06, -0.005), (0.10, -0.04), (0.125, -0.14), (0.15, -0.25), (0.215, -0.335), (0.225, -0.365), (0.185, -0.362), (0.0, -0.33)]
    return [La([(a, b) for a, b in prof[::-1]], 0, 0, 0, 0, GOLD, 30, glow=0.25), Sp(0.045, 0.05, 0.045, 0, -0.385, 0, 0, H("#B98A2E"), 12, 8), Tu([(0.05 * cos(t), 0.03 + 0.05 * sin(t), 0) for t in np.linspace(0, 2 * PI, 18)], 0.014, 0, GOLD, 7), Tu([(0, -0.43, 0), (0.01, -0.70, 0.01)], 0.012, 0, ROUGE, 6, n=3), Sp(0.03, 0.04, 0.03, 0.01, -0.72, 0.01, 0, ROUGE, 8, 6)]


def brouette():
    """La brouette du jardinier, pleine de fleurs."""
    ms = [Ex([(-0.42, 0.0), (0.34, 0.0), (0.50, 0.30), (-0.52, 0.30)], 0.56, 0, 0.26, 0, 3, None, 0.03), B(0.90, 0.06, 0.46, -0.01, 0.55, 0, 0, H("#7A5638"), r=0.02)] + roue(0.17, 0.08, 0.58, 0.17, 0, H("#4A4470"), 0, GOLD, 18)
    for s in (-1, 1): ms += [Tu([(0.60, 0.17, s * 0.10), (-0.10, 0.24, s * 0.24), (-0.95, 0.44, s * 0.27)], 0.026, 0, BOIS, 7), Tu([(-0.36, 0.28, s * 0.22), (-0.40, 0.0, s * 0.24)], 0.024, 0, BOIS_F, 7, n=2)]
    g = np.random.default_rng(4)
    for k in range(13): x, z = g.uniform(-0.38, 0.36), g.uniform(-0.17, 0.17); ms += [Sp(0.085, 0.07, 0.085, x, 0.66 + 0.05 * (k % 3), z, 2 if k % 3 else 1, None, 8, 6)]
    return ms


PIECES = dict(haie_a=haie_a, haie_b=haie_b, boule=boule, porte_cadre=porte_cadre, porte_vantail=porte_vantail, medaillon=medaillon, dalle=dalle, socle_dalle=socle_dalle, cle=cle, serrure=serrure, arche=arche, cloche_coeur=cloche_coeur, cloche=cloche, brouette=brouette)

if __name__ == "__main__":
    F_ = {k: finish(f()) for k, f in PIECES.items()}
    print("lieu_labyrinthe", save_static(os.path.join(OUT, "lieu_labyrinthe.glb"), F_))
