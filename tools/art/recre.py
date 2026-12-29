"""La recre de Belle-Etoile : le kiosque des jeux, les cachettes du parc, les fanions des deux equipes et le seau de peinture.

python3 tools/art/recre.py    -> assets/models/recre.glb
Deux equipes : les Soleils (jaune) et les Lunes (violet).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, OUT, WHITE, GOLD, H, finish, save_static, PI  # noqa: E402

BOIS = H("#C98F5C"); BOIS_F = H("#8A5B3A"); BOIS_C = H("#E8C08F"); KRAFT = H("#DDAE78"); KRAFT_C = H("#EFCB9C"); KRAFT_F = H("#B98552"); FER = H("#4A4470"); CREME = H("#FFF6E2")
SOLEIL = H("#FFB52E"); SOLEIL_C = H("#FFD873"); LUNE = H("#7B6CF0"); LUNE_C = H("#B9AEFB"); CORAIL_ = H("#FF8D78"); MENTHE_ = H("#6FCBAA"); CIEL_ = H("#7DB8F2"); ROSE_ = H("#FF9DBB"); ARDOISE = H("#3E4A6B")
sin, cos = np.sin, np.cos


def soleil(R, M, c=SOLEIL_C, e=0.02):
    """Un petit soleil a huit rayons."""
    ms = [Cy(R * 0.56, R * 0.56, e, 0, 0, 0, 0, c, 26, M=M @ Rx(90) @ T(0, -e / 2, 0), glow=0.4)]
    for k in range(8): a = k * 45; ms.append(Ex([(-R * 0.14, R * 0.66), (R * 0.14, R * 0.66), (0, R * 1.02)], e, 0, 0, 0, 0, c, 0.003, M=M @ Rz(a), glow=0.4))
    return ms


def lune(R, M, c=WHITE, e=0.02, r2=0.80, d=0.46):
    """Un vrai croissant : un disque moins un autre, decale. Faces, dos et tranche."""
    from meshlib import Mesh
    from meubles import z2
    x = (1 - r2 * r2 + d * d) / (2 * d); y = np.sqrt(1 - x * x); t0, t1 = np.arctan2(y, x), np.arctan2(y, x - d); n = 30; r = R * 0.94
    o = [(cos(t) * r, sin(t) * r) for t in np.linspace(t0, 2 * PI - t0, n + 1)]; i_ = [(d * r + cos(t) * r2 * r, sin(t) * r2 * r) for t in np.linspace(t1, 2 * PI - t1, n + 1)]; V, F_ = [], []
    for z in (e / 2, -e / 2): V += [(p[0], p[1], z) for p in o] + [(p[0], p[1], z) for p in i_]
    k = n + 1
    for q in range(n): F_ += [(q, q + 1, k + q + 1), (q, k + q + 1, k + q), (2 * k + q, 3 * k + q + 1, 2 * k + q + 1), (2 * k + q, 3 * k + q, 3 * k + q + 1)]
    st = len(V); V += V[:]                                       # la tranche a ses propres sommets : l'arete reste nette
    for q in range(n): F_ += [(st + q, st + 2 * k + q, st + 2 * k + q + 1), (st + q, st + 2 * k + q + 1, st + q + 1), (st + k + q, st + 3 * k + q + 1, st + 3 * k + q), (st + k + q, st + k + q + 1, st + 3 * k + q + 1)]
    m = Mesh(V, F_, None, c=c); m.transform(M @ Rz(-24) @ T(R * 0.14, 0, 0)); return [z2(m, 0, 0.4)]


# --------------------------------------------------------------------------- le kiosque
def casquette(y, R=1.22):
    """Une immense casquette de sport : huit quartiers, un bouton, une visiere vers l'avant."""
    ms = []; n = 8
    for k in range(n):
        a0, a1 = k * 2 * PI / n, (k + 1) * 2 * PI / n; V, F_ = [], []; nu, nv = 5, 8
        for j in range(nv + 1):
            t = j / nv * PI / 2 * 0.985
            for i in range(nu + 1):
                a = a0 + (a1 - a0) * i / nu; g = 1.0 - 0.030 * (2 * i / nu - 1) ** 6; r = R * cos(t) ** 0.86 * g; V.append((sin(a) * r, y + sin(t) * R * 0.74 * (0.985 + 0.015 * g), cos(a) * r))
        for j in range(nv):
            for i in range(nu): p = j * (nu + 1) + i; F_ += [(p, p + 1, p + nu + 2), (p, p + nu + 2, p + nu + 1)]
        ms.append(facette(V, F_, SOLEIL if k % 2 == 0 else LUNE))
    ms += [Tu([(sin(a) * R * 1.004, y + 0.012, cos(a) * R * 1.004) for a in np.linspace(0, 2 * PI, 60)], 0.030, 0, CREME, 8), Sp(0.085, 0.055, 0.085, 0, y + R * 0.74, 0, 0, CREME, 16, 10)]
    # la visiere
    W = []; F_ = []; n1, n2 = 24, 6
    for e in (0.022, -0.022):
        for j in range(n2 + 1):
            for i in range(n1 + 1):
                a = -1.02 + 2.04 * i / n1; k = j / n2; r = R * (0.985 + 0.66 * k * cos(a * 0.86) ** 0.8); W.append((sin(a) * r, y + 0.03 - 0.20 * k * k + 0.10 * (sin(a) ** 2) * -k + e, cos(a) * r))
    st = (n1 + 1) * (n2 + 1)
    for j in range(n2):
        for i in range(n1):
            p = j * (n1 + 1) + i; F_ += [(p, p + n1 + 1, p + n1 + 2), (p, p + n1 + 2, p + 1), (st + p, st + p + n1 + 2, st + p + n1 + 1), (st + p, st + p + 1, st + p + n1 + 2)]
    ms.append(facette(W, F_, CORAIL_))
    bord = [(sin(a) * R * (0.985 + 0.66 * cos(a * 0.86) ** 0.8), y + 0.03 - 0.20 - 0.10 * sin(a) ** 2, cos(a) * R * (0.985 + 0.66 * cos(a * 0.86) ** 0.8)) for a in np.linspace(-1.02, 1.02, 40)]
    ms.append(Tu(bord, 0.030, 0, CREME, 8))
    return ms


def facette(V, F_, c):
    """Une surface libre, lissee, aux couleurs du jeu."""
    from meshlib import Mesh
    v = np.array(V, float); f = np.array(F_, int); n = np.zeros_like(v); t = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3): np.add.at(n, f[:, k], t)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    from meubles import z2
    return z2(Mesh(v, f, n, c=c), 0, 0.0)


def ballon(x, y, z, r, c, c2=CREME):
    return [Sp(r, r, r, x, y, z, 0, c, 20, 12), Tu([(x + sin(a) * r * 1.005, y, z + cos(a) * r * 1.005) for a in np.linspace(0, 2 * PI, 30)], r * 0.09, 0, c2, 6), Tu([(x, y + sin(a) * r * 1.005, z + cos(a) * r * 1.005) for a in np.linspace(0, 2 * PI, 30)], r * 0.09, 0, c2, 6)]


def kiosque():
    """Un comptoir rond coiffe d'une casquette : c'est la que l'on s'inscrit pour jouer."""
    ms = [Cy(1.24, 1.20, 0.10, 0, 0, 0, 0, BOIS_C, 40), Cy(1.06, 1.06, 0.012, 0, 0.10, 0, 0, BOIS, 40)]
    # le comptoir : un arc de lattes, plus large devant
    for k in range(15):
        a = np.radians(-84 + 12 * k); c = [CREME, SOLEIL_C, CREME, LUNE_C][k % 4]; ms.append(B(0.232, 0.72, 0.045, 0, 0, 0, 0, c, 0.012, M=T(sin(a) * 1.05, 0.10, cos(a) * 1.05) @ Ry(np.degrees(a))))
    arc = [np.radians(t) for t in np.linspace(-90, 90, 40)]
    ms += [Tu([(sin(a) * 1.07, 0.845, cos(a) * 1.07) for a in arc], 0.050, 0, BOIS_F, 10), Tu([(sin(a) * 1.02, 0.845, cos(a) * 1.02) for a in arc], 0.050, 0, BOIS, 10), Tu([(sin(a) * 1.075, 0.16, cos(a) * 1.075) for a in arc], 0.028, 0, BOIS_F, 8)]
    # les poteaux et le chapeau
    for a in (62, -62, 150, -150): r = np.radians(a); ms += [Cy(0.050, 0.044, 1.96, sin(r) * 1.02, 0.10, cos(r) * 1.02, 0, BOIS, 14), Sp(0.066, 0.045, 0.066, sin(r) * 1.02, 2.04, cos(r) * 1.02, 0, GOLD, 12, 8)]
    ms += casquette(2.06)
    ms += [St(0.235, 0, 2.06 + 0.44, 1.105, 0, GOLD, 0.05, glow=0.55).transform(T(0, 2.50, 1.105) @ Rx(-24) @ T(0, -2.50, -1.105))]
    # l'ardoise : un soleil contre une lune, sans un mot
    M = T(-1.62, 0.86, 0.62) @ Ry(16) @ Rx(-9)
    ms += [B(0.96, 0.70, 0.05, 0, -0.35, 0, 0, BOIS_F, 0.02, M=M), B(0.86, 0.60, 0.02, 0, -0.30, 0.024, 0, ARDOISE, 0.012, M=M)] + soleil(0.165, M @ T(-0.225, 0.06, 0.046)) + lune(0.175, M @ T(0.235, 0.06, 0.046), LUNE_C)
    ms += [B(0.024, 0.13, 0.012, 0, -0.065, 0.040, 0, CREME, 0.004, M=M @ T(0, -0.16, 0) @ Rz(s * 24) @ T(0, 0.065, 0)) for s in (1, -1)] + [St(0.055, 0, 0.31, 0.050, 0, GOLD, 0.02, M=None, glow=0.5).transform(M)]
    for s in (1, -1): ms += [Tu([(-1.62 + s * 0.40, 1.20, 0.56 - s * 0.11), (-1.62 + s * 0.46, 0.0, 0.76 - s * 0.13)], 0.024, 0, BOIS, 8), Tu([(-1.62 + s * 0.36, 1.18, 0.54 - s * 0.10), (-1.62 + s * 0.40, 0.0, 0.16 - s * 0.11)], 0.020, 0, BOIS_F, 7)]
    # les fanions qui courent sous la casquette
    for k in range(12):
        a = np.radians(-78 + k * 14.2); r = 1.17; c = [SOLEIL, LUNE, CORAIL_, MENTHE_][k % 4]
        if abs(np.degrees(a)) > 34: ms.append(Ex([(-0.075, 0), (0.075, 0), (0, -0.17)], 0.010, 0, 0, 0, 0, c, 0.003, M=T(sin(a) * r, 1.985, cos(a) * r) @ Ry(np.degrees(a))))
    # sur le comptoir : le sifflet et le panier de ballons
    ms += [Sp(0.062, 0.062, 0.046, -0.56, 0.955, 0.80, 0, GOLD, 16, 10), B(0.105, 0.040, 0.052, -0.485, 0.968, 0.80, 0, GOLD, 0.010), Tu([(-0.62, 0.96, 0.80), (-0.70, 0.915, 0.74), (-0.76, 0.905, 0.62)], 0.009, 0, CORAIL_, 6, n=12)]
    ms += [La([(0.0, 0), (0.27, 0), (0.345, 0.34), (0.315, 0.34), (0.245, 0.03), (0, 0.03)], 1.42, 0.0, 0.42, 0, BOIS_C, 26)] + [Tu([(1.42 + sin(a) * r, y, 0.42 + cos(a) * r) for a in np.linspace(0, 2 * PI, 36)], 0.018, 0, BOIS, 6) for r, y in ((0.290, 0.10), (0.318, 0.22), (0.345, 0.34))]
    return ms + ballon(1.32, 0.36, 0.50, 0.150, CORAIL_) + ballon(1.55, 0.37, 0.36, 0.145, CIEL_) + ballon(1.40, 0.50, 0.32, 0.130, SOLEIL)


# --------------------------------------------------------------------------- les cachettes
def buisson():
    """Un gros buisson fleuri, creux au milieu."""
    g = np.random.default_rng(5); ms = []; V = [H("#4E9E5B"), H("#62B268"), H("#77C274"), H("#8FD083")]
    for k in range(9): a = k * 2 * PI / 9; ms.append(Sp(0.34, 0.33, 0.34, sin(a) * 0.40, 0.30 + 0.05 * (k % 2), cos(a) * 0.40, 0, V[k % 2], 12, 8))
    for k in range(6): a = k * 2 * PI / 6 + 0.4; ms.append(Sp(0.34, 0.32, 0.34, sin(a) * 0.25, 0.66 + 0.04 * (k % 2), cos(a) * 0.25, 0, V[1 + k % 2], 12, 8))
    ms += [Sp(0.35, 0.29, 0.35, 0.02, 0.92, 0.0, 0, V[3], 14, 9)]
    for k in range(11):
        a = k * 2.399; t = g.uniform(0.15, 1.15); R = 0.70 * cos(t * 0.72); x, y, z = sin(a) * R, 0.26 + 0.86 * sin(t), cos(a) * R; c = [WHITE, ROSE_, SOLEIL_C][k % 3]
        ms += [Sp(0.036, 0.018, 0.036, x + sin(b) * 0.036, y + 0.01, z + cos(b) * 0.036, 0, c, 6, 4) for b in np.linspace(0, 2 * PI, 6)[:-1]] + [Sp(0.020, 0.020, 0.020, x, y + 0.026, z, 0, GOLD, 6, 4)]
    return ms


def tonneau():
    prof = [(0.0, 0), (0.36, 0), (0.42, 0.18), (0.455, 0.46), (0.42, 0.76), (0.365, 0.94), (0.335, 0.94), (0.335, 0.88), (0.0, 0.88)]
    ms = [La(prof, 0, 0, 0, 0, BOIS, 30)] + [Tu([(sin(a) * r, y, cos(a) * r) for a in np.linspace(0, 2 * PI, 44)], 0.026, 0, FER, 7) for r, y in ((0.402, 0.13), (0.457, 0.40), (0.452, 0.54), (0.388, 0.85))]
    for k in range(14): a = k * 2 * PI / 14; ms.append(Tu([(sin(a) * 0.364, 0.02, cos(a) * 0.364), (sin(a) * 0.424, 0.18, cos(a) * 0.424), (sin(a) * 0.459, 0.46, cos(a) * 0.459), (sin(a) * 0.424, 0.76, cos(a) * 0.424), (sin(a) * 0.37, 0.93, cos(a) * 0.37)], 0.006, 0, BOIS_F, 5, n=10))
    M = T(0.05, 0.985, 0.03) @ Rz(-6) @ Rx(5); ms += [Cy(0.385, 0.385, 0.045, 0, 0, 0, 0, BOIS_C, 32, M=M), B(0.62, 0.030, 0.085, 0, 0.045, 0, 0, BOIS_F, 0.010, M=M), Sp(0.045, 0.035, 0.045, 0, 0, 0, 0, FER, 12, 8).transform(M @ T(0, 0.090, 0))]
    return ms + [St(0.115, 0, 0.47, 0.462, 0, GOLD, 0.022, glow=0.5)]


def carton():
    """Un grand carton de demenagement, rabats ouverts."""
    w, h = 0.92, 0.80; ms = [B(w, h, w, 0, 0, 0, 0, KRAFT, 0.015), B(w - 0.07, 0.012, w - 0.07, 0, h, 0, 0, KRAFT_F, 0.004)]
    for k, a in enumerate((0, 90, 180, 270)):
        t = [34, 26, 40, 30][k]; ms.append(B(w * 0.98, 0.022, 0.40, 0, 0, 0.20, 0, KRAFT_C if k % 2 else KRAFT, 0.008, M=Ry(a) @ T(0, h + 0.004, w / 2 - 0.012) @ Rx(t)))
    ms += [B(0.13, h * 1.004, w * 1.012, 0, 0, 0, 0, KRAFT_C, 0.004), B(w * 1.012, h * 1.004, 0.13, 0, 0, 0, 0, KRAFT_C, 0.004)]
    ms += [St(0.13, 0.24, 0.42, w / 2 + 0.008, 0, CORAIL_, 0.012), St(0.075, -0.27, 0.56, w / 2 + 0.008, 0, CIEL_, 0.012)] + soleil(0.10, T(-0.24, 0.27, w / 2 + 0.012), SOLEIL, 0.012)
    return ms


def feuilles():
    """Un tas de feuilles bien ratisse, un rateau pose a cote."""
    g = np.random.default_rng(11); C = [H("#E9843C"), H("#F2A93F"), H("#D4633A"), H("#F6C655"), H("#B9523A")]
    ms = [Sp(0.74, 0.40, 0.74, 0, 0.16, 0, 0, C[0], 26, 12), Sp(0.52, 0.42, 0.52, 0.04, 0.40, -0.02, 0, C[1], 22, 12), Sp(0.28, 0.26, 0.28, -0.03, 0.70, 0.02, 0, C[3], 18, 10)]
    f = [(0, -0.11), (0.055, -0.03), (0.075, 0.045), (0.03, 0.045), (0, 0.115), (-0.03, 0.045), (-0.075, 0.045), (-0.055, -0.03)]
    for k in range(64):
        a = g.uniform(0, 2 * PI); t = g.uniform(0.0, 1.0) ** 0.8; y = 0.05 + 0.88 * t; R = 0.80 * (1 - t) ** 0.62 + 0.03
        ms.append(Ex(f, 0.010, 0, 0, 0, 0, C[k % 5], 0.002, M=T(sin(a) * R, y, cos(a) * R) @ Ry(np.degrees(a)) @ Rx(-g.uniform(18, 66)) @ Rz(g.uniform(0, 360))))
    return ms


def tente():
    """Un petit tipi raye, une etoile en haut des piquets."""
    ms = []; n = 6; R, Hh = 0.72, 1.24
    for k in range(n):
        a0, a1 = k * 2 * PI / n + PI / n, (k + 1) * 2 * PI / n + PI / n; c = [CREME, CORAIL_][k % 2]; top_ = 0.075; V, F_ = [], []; nv = 6
        for j in range(nv + 1): t = j / nv; r = R * (1 - t) + top_ * t; g = 1 - 0.05 * sin(t * PI); V += [(sin(a0) * r * g, Hh * t, cos(a0) * r * g), (sin((a0 + a1) / 2) * r * g * 0.90, Hh * t, cos((a0 + a1) / 2) * r * g * 0.90), (sin(a1) * r * g, Hh * t, cos(a1) * r * g)]
        for j in range(nv):
            for i in range(2): p = j * 3 + i; F_ += [(p, p + 1, p + 4), (p, p + 4, p + 3)]
        ms.append(facette(V, F_, c)); ms.append(Tu([(sin(a0) * R * 1.01, 0, cos(a0) * R * 1.01), (sin(a0) * 0.06, Hh, cos(a0) * 0.06), (-sin(a0) * 0.10, Hh + 0.24, -cos(a0) * 0.10)], 0.018, 0, BOIS, 7))
    ms += [Ex([(-0.24, 0), (0.24, 0), (0.0, 0.74)], 0.020, 0, 0, 0, 0, H("#5B4A78"), 0.004, M=T(0, 0.015, 0.645) @ Rx(-25.5)), Tu([(-0.25, 0.01, 0.665), (0, 0.76, 0.312), (0.25, 0.01, 0.665)], 0.022, 0, SOLEIL_C, 7, n=16)]
    return ms + [St(0.10, 0, Hh + 0.30, 0, 0, GOLD, 0.03, glow=0.6)]


# --------------------------------------------------------------------------- les equipes
def fanion(c, c2, emb):
    """Un fanion pointu sur sa hampe ; il se porte a l'epaule. Hauteur 1,55 m."""
    ms = [Cy(0.022, 0.020, 1.52, 0, 0, 0, 0, BOIS_C, 12), Sp(0.042, 0.042, 0.042, 0, 1.55, 0, 0, GOLD, 14, 10)]
    V, F_ = [], []; nx, ny = 14, 6; W = 0.86; A = 0.52
    for s in (0.007, -0.007):
        for i in range(nx + 1):
            t = i / nx; hh = A * (1 - t * 0.80); z = 0.055 * sin(t * 5.4) * t ** 0.6
            for j in range(ny + 1): V.append((0.02 + W * t, 1.46 - A / 2 + hh * (0.5 - j / ny), z + s))
    st = (nx + 1) * (ny + 1)
    for i in range(nx):
        for j in range(ny): p = i * (ny + 1) + j; q = p + ny + 1; F_ += [(p, p + 1, q + 1), (p, q + 1, q), (st + p, st + q + 1, st + p + 1), (st + p, st + q, st + q + 1)]
    ms.append(facette(V, F_, c))
    for y, hh in ((1.46, 1), (1.46 - A, -1)): ms.append(Tu([(0.02 + W * t, 1.46 - A / 2 + hh * A * (1 - t * 0.80) / 2, 0.055 * sin(t * 5.4) * t ** 0.6) for t in np.linspace(0, 1, 16)], 0.013, 0, c2, 6))
    for s in (0.034, -0.030):
        M = T(0.24, 1.46 - A / 2, 0.018 + s) @ (Ry(0) if s > 0 else Ry(180)); ms += emb(0.125, M)
    return ms


def fanion_soleil(): return fanion(SOLEIL, CREME, lambda r, M: soleil(r, M, CREME, 0.012))
def fanion_lune(): return fanion(LUNE, LUNE_C, lambda r, M: lune(r, M, CREME, 0.012))


def camp(c, c2, emb):
    """Le camp d'une equipe : un cercle pose au sol, son embleme au milieu."""
    ms = [Cy(1.24, 1.22, 0.030, 0, 0, 0, 0, c, 52, b=0.010), Cy(1.06, 1.06, 0.010, 0, 0.028, 0, 0, c2, 48, b=0.004)] + [m for m in emb(0.62, T(0, 0.046, 0) @ Rx(-90))]
    return ms + [Cy(0.062, 0.050, 0.10, 0, 0.03, -0.80, 0, BOIS_F, 14)]


def camp_soleil(): return camp(SOLEIL, SOLEIL_C, lambda r, M: soleil(r, M, SOLEIL, 0.014))
def camp_lune(): return camp(LUNE, LUNE_C, lambda r, M: lune(r, M, LUNE, 0.014))


def seau():
    """Un seau de peinture arc-en-ciel : qui le renverse colore tout autour."""
    ms = [La([(0, 0), (0.19, 0), (0.265, 0.36), (0.235, 0.36), (0.175, 0.03), (0, 0.03)], 0, 0, 0, 0, H("#F3F4FB"), 30), Cy(0.232, 0.232, 0.03, 0, 0.29, 0, 0, CORAIL_, 28, glow=0.3), Tu([(sin(a) * 0.262, 0.355, cos(a) * 0.262) for a in np.linspace(0, 2 * PI, 36)], 0.018, 0, FER, 7)]
    ms += [Tu([(-0.262, 0.33, 0), (-0.22, 0.56, 0), (0, 0.66, 0), (0.22, 0.56, 0), (0.262, 0.33, 0)], 0.012, 0, FER, 7, n=20), St(0.10, 0, 0.17, 0.222, 0, GOLD, 0.02, glow=0.5).transform(T(0, 0.17, 0.222) @ Rx(11) @ T(0, -0.17, -0.222))]
    for k, c in enumerate((SOLEIL, MENTHE_, CIEL_, LUNE)): a = np.radians(-60 + 40 * k); ms += [Tu([(sin(a) * 0.25, 0.36, cos(a) * 0.25), (sin(a) * 0.272, 0.34, cos(a) * 0.272), (sin(a) * (0.262 - 0.03), 0.20 + 0.03 * (k % 2), cos(a) * (0.262 - 0.03))], 0.030, 0, c, 8, n=10, glow=0.2)]
    ms += [Cy(0.018, 0.015, 0.42, 0, 0, 0, 0, BOIS_C, 10, M=T(0.06, 0.30, -0.06) @ Rz(-24) @ Rx(-14)), B(0.10, 0.12, 0.035, 0, 0.40, 0, 0, FER, 0.01, M=T(0.06, 0.30, -0.06) @ Rz(-24) @ Rx(-14)), B(0.095, 0.10, 0.030, 0, 0.51, 0, 0, SOLEIL, 0.012, M=T(0.06, 0.30, -0.06) @ Rz(-24) @ Rx(-14))]
    return ms


if __name__ == "__main__":
    M_ = {"kiosque": kiosque(), "buisson": buisson(), "tonneau": tonneau(), "carton": carton(), "feuilles": feuilles(), "tente": tente(), "fanion_soleil": fanion_soleil(), "fanion_lune": fanion_lune(), "camp_soleil": camp_soleil(), "camp_lune": camp_lune(), "seau": seau()}
    F_ = {k: finish(v) for k, v in M_.items()}
    print("recre", save_static(os.path.join(OUT, "recre.glb"), F_), {k: len(m.f) for k, m in F_.items()})
