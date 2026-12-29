"""Les deux grandes galeries du musee : la galerie des poissons (un bassin immense, deux vasques) et la serre aux insectes.

python3 tools/art/musee_salles.py        ecrit assets/models/musee.glb
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, semer, OUT, INK, ROSE, CYAN, MIEL, CORAIL, MENTHE, CIEL  # noqa: E402,F401
from defis import plat_rect, couronne, arc_plein, cercle  # noqa: E402

BOIS = H("#C99566"); BOIS_F = H("#8E6244"); CREME = H("#FFF4DF"); OR = H("#F2BE4E"); PIERRE = H("#D8D2E6"); PIERRE_F = H("#A79FC4"); SABLE = H("#F0DDB0"); VERT = H("#6DBB7A"); VERT_F = H("#4A9468"); BLANC = H("#FFFFFF"); NUIT_ = H("#2B3A74")
BL, BH, BP = 21.0, 4.3, 3.6          # le grand bassin : longueur, hauteur, profondeur


def porte_galerie():
    """La grande arche qui mene a une galerie : deux colonnes, un fronton, une nappe de couleur derriere."""
    ms = [Cy(0.20, 0.18, 2.35, s * 1.16, 0.12, 0, 0, CREME, 20, b=0.03) for s in (-1, 1)] + [B(0.56, 0.14, 0.56, s * 1.16, 0, 0, 0, PIERRE, 0.03) for s in (-1, 1)] + [B(0.52, 0.12, 0.52, s * 1.16, 2.46, 0, 0, PIERRE, 0.03) for s in (-1, 1)]
    ms += [B(2.96, 0.30, 0.44, 0, 2.58, 0, 1, None, 0.05), Ex([(-1.50, 0), (1.50, 0), (0, 0.62)], 0.34, 0, 2.88, 0, 0, CREME, 0.03), Ex([(-1.10, 0), (1.10, 0), (0, 0.44)], 0.38, 0, 2.94, 0, 1, None, 0.02)]
    q = [(-0.96, 0), (0.96, 0), (0.96, 1.62)] + [(np.cos(a) * 0.96, 1.62 + np.sin(a) * 0.86) for a in np.linspace(0, PI, 17)] + [(-0.96, 1.62)]
    return ms + [Ex(q, 0.05, 0, 0.02, -0.16, 3, None, 0.0, glow=0.35), B(2.02, 0.05, 0.62, 0, 0, 0.02, 0, PIERRE, 0.015)]


def dalle():
    """Deux metres de carrelage clair : quatre carreaux et un petit losange."""
    r = np.random.default_rng(4); ms = [z2(m, 2, 0.0) for m in (plat_rect(x, z, 0.975, 0.975, 0.0, tuple(np.array(WHITE) * r.uniform(0.93, 1.0))) for x in (-0.5, 0.5) for z in (-0.5, 0.5))]
    return ms + [Ex([(-0.17, 0), (0, -0.17), (0.17, 0), (0, 0.17)], 0.004, 0, 0, 0, 1, None, 0.001, M=T(0, 0.001, 0) @ Rx(-90))]


def bassin():
    """Le Grand Bassin, sans l'eau ni la vitre : socle, montants, corniche, fond peint, sable, rochers et coraux."""
    L, Ht, P = BL, BH, BP; g = np.random.default_rng(9); ms = [B(L + 0.5, 0.62, 0.42, 0, 0, P / 2, 0, PIERRE, 0.05), B(L + 0.7, 0.10, 0.60, 0, 0.60, P / 2, 0, CREME, 0.03), B(L + 0.6, 0.46, 0.50, 0, Ht, P / 2, 1, None, 0.06), B(L + 0.8, 0.10, 0.66, 0, Ht + 0.44, P / 2, 0, CREME, 0.03)]
    ms += [B(0.34, Ht + 0.2, 0.46, s * (L / 2 + 0.06), 0, P / 2, 0, PIERRE, 0.05) for s in (-1, 1)] + [B(0.13, Ht - 0.7, 0.20, x, 0.70, P / 2, 0, CREME, 0.03) for x in np.linspace(-L / 2, L / 2, 5)[1:-1]]
    # le fond : un degrade peint sur un mur courbe
    n, m_ = 41, 9; V = []
    for i in range(n):
        x = -L / 2 + L * i / (n - 1); z = -P / 2 - 0.25 * np.cos(np.pi * x / L)
        for j in range(m_): V.append((x, 0.5 + (Ht - 0.3) * j / (m_ - 1), z))
    f = Mesh(np.array(V), grid_faces(n, m_)); f.recompute_normals()
    if f.n[:, 2].mean() < 0: f.f = f.f[:, ::-1]; f.n = -f.n
    h = (f.v[:, 1] - 0.5) / (Ht - 0.3); f.c[:, :3] = mixc(H("#1E4E9C"), H("#5FC6EC"), np.clip(h, 0, 1) ** 1.1); f.mat = "objet"; ms.append(z2(f, 0, 0.45))
    # les cotes
    for s in (-1, 1): ms.append(B(0.10, Ht, P, s * (L / 2 + 0.02), 0.3, 0, 0, H("#2C66B4"), 0.0))
    # le sable, en dunes
    n, m_ = 61, 11; V = []
    for i in range(n):
        for j in range(m_):
            x = -L / 2 + L * i / (n - 1); z = -P / 2 - 0.2 + (P + 0.1) * j / (m_ - 1); V.append((x, 0.72 + 0.10 * np.sin(x * 1.1 + z) + 0.05 * np.sin(x * 2.7 - z * 2.0) + 0.22 * (1 - j / (m_ - 1)) ** 2, z))
    f = Mesh(np.array(V), grid_faces(n, m_)); f.recompute_normals()
    if f.n[:, 1].mean() < 0: f.f = f.f[:, ::-1]; f.n = -f.n
    f.c[:, :3] = mixc(SABLE, H("#CDB98E"), np.clip((0.9 - f.v[:, 1]) * 2, 0, 1)); f.mat = "objet"; ms.append(z2(f))
    for x, z, r in ((-8.6, -1.1, 0.72), (-7.7, -1.3, 0.46), (-3.2, -1.2, 0.62), (2.2, -1.35, 0.52), (4.9, -1.0, 0.80), (5.8, -1.3, 0.50), (9.2, -0.9, 0.62)):
        ms.append(Sp(r * 1.15, r * 0.80, r * 0.85, x, 0.80 + r * 0.30, z, 0, mixc(H("#7E8FBF"), H("#5D6FA6"), np.array([g.uniform()]))[0], 16, 10))
    return ms


def murs_mer():
    """Les murs de la galerie : bleu profond, une frise de vagues, des hublots."""
    ms = []
    for s in (-1, 1):
        x = s * 10.95; ms += [B(0.20, 4.70, 11.4, x, 0, 2.3, 0, H("#33559E"), 0.0), B(0.28, 0.70, 11.4, x, 0, 2.3, 1, None, 0.03), B(0.34, 0.09, 11.4, x, 0.70, 2.3, 0, CREME, 0.02), B(0.34, 0.20, 11.4, x, 4.60, 2.3, 0, CREME, 0.04)]
        for z in (-1.6, 1.4, 4.4): ms += [Tu([(x - s * 0.12, 2.40 + np.sin(a) * 0.62, z + np.cos(a) * 0.62) for a in np.linspace(0, 2 * PI, 33)], 0.085, 0, OR, 9), Cy(0.60, 0.60, 0.05, 0, 0, 0, 0, H("#9FE3FF"), 34, M=T(x - s * 0.10, 2.40, z) @ Rz(90 * s), glow=0.65)]
        ms.append(Tu([(x - s * 0.12, 1.30 + 0.10 * np.sin(t * 2.6), t) for t in np.linspace(-3.3, 7.9, 90)], 0.045, 0, H("#7FC4F2"), 6))
    return ms


def corail(c, k):
    """Un corail en branches."""
    g = np.random.default_rng(k); ms = []
    def pousse(p, d, l, r, n):
        q = p + d * l; ms.append(Tu([tuple(p), tuple((p + q) / 2 + g.normal(0, 0.02, 3)), tuple(q)], [r, r * 0.86, r * 0.74], 0, c, 7, n=6)); ms.append(Sp(r * 0.80, r * 0.80, r * 0.80, *q, 0, mixc(c, WHITE, 0.25), 8, 6))
        if n:
            for s in (-1, 1): e = d + np.array([s * g.uniform(0.45, 0.8), g.uniform(-0.05, 0.25), g.uniform(-0.35, 0.35)]); pousse(q, e / np.linalg.norm(e), l * g.uniform(0.66, 0.84), r * 0.74, n - 1)
    pousse(np.zeros(3), np.array([0.0, 1.0, 0.0]), 0.34, 0.075, 3); return ms
def corail_a(): return corail(H("#FF7F8E"), 1)
def corail_b(): return corail(H("#FFB04D"), 5)


def eponge():
    """Un bouquet d'eponges en tuyaux."""
    ms = []; c = H("#A884EE")
    for x, z, h, r in ((0, 0, 0.72, 0.13), (0.24, 0.05, 0.52, 0.11), (-0.22, 0.08, 0.58, 0.12), (0.06, 0.22, 0.38, 0.10)): ms.append(La([(0, 0), (r * 0.8, 0), (r, h * 0.7), (r * 1.15, h), (r * 0.72, h), (r * 0.62, h * 0.6), (0, h * 0.5)], x, 0, z, 0, c, 16))
    return ms


def algue():
    """Une longue algue : cinq rubans. Le jeu la balance."""
    ms = []; g = np.random.default_rng(3)
    for k in range(5):
        x, z = g.uniform(-0.18, 0.18), g.uniform(-0.12, 0.12); h = g.uniform(1.3, 2.3); P = [(x + 0.10 * np.sin(t * 5 + k), h * t, z + 0.05 * np.cos(t * 4 + k)) for t in np.linspace(0, 1, 12)]
        ms.append(Tu(P, [0.055 * (1 - t) ** 0.4 + 0.004 for t in np.linspace(0, 1, 12)], 0, mixc(H("#3E9C7C"), H("#7BD48E"), np.array([g.uniform()]))[0], 6))
    return ms


def epave():
    """Un petit bateau qui a decide de rester la."""
    ms = []; C1, C2 = H("#8A5A3E"), H("#A9744E")
    for k in range(6):
        y = 0.12 * k; w = 0.55 + 0.32 * np.sin((k + 1) / 7 * PI / 2); l = 1.05 + 0.10 * k
        for s in (-1, 1): ms.append(Tu([(-l, y + 0.14, 0), (-l * 0.55, y, s * w * 0.8), (0, y, s * w), (l * 0.6, y, s * w * 0.72), (l * 1.08, y + 0.20, 0)], 0.062, 0, C1 if k % 2 else C2, 7, n=16))
    return ms + [Cy(0.07, 0.055, 1.35, 0.1, 0.35, 0, 0, C1, 10, M=Rz(9)), Tu([(-0.42, 1.25, 0), (0.24, 1.33, 0)], 0.03, 0, C2, 7), Ex([(-0.46, 0), (0.24, 0.05), (0.10, -0.55), (-0.30, -0.50)], 0.02, 0.0, 1.22, 0.02, 0, CREME, 0.004), Sp(0.07, 0.07, 0.07, 0.72, 0.62, 0.34, 0, OR, 10, 8)]


def vasque():
    """Un bassin rond, a hauteur d'yeux d'enfant : on regarde par-dessus."""
    ms = [La([(2.02, 0.10), (2.02, 0.92), (2.10, 1.00), (2.36, 1.00), (2.44, 0.92), (2.36, 0.80), (2.30, 0.20), (2.42, 0.0), (0, 0.0)], 0, 0, 0, 0, PIERRE, 56), Tu(cercle(2.33, 0.52, 57), 0.055, 1, None, 7)]
    c = Cy(2.04, 2.04, 0.03, 0, 0.14, 0, 0, H("#8FC6D8"), 48); ms.append(c); g = np.random.default_rng(6)
    for _ in range(34): a, r = g.uniform(0, 2 * PI), g.uniform(0.2, 1.9); s = g.uniform(0.07, 0.17); ms.append(Sp(s * 1.2, s * 0.55, s, np.cos(a) * r, 0.18, np.sin(a) * r, 0, mixc(H("#B9A98C"), H("#8D9AA8"), np.array([g.uniform()]))[0], 9, 6))
    return ms


def nenuphar():
    ms = [Ex([(0, 0)] + [(np.cos(a) * 0.27, np.sin(a) * 0.27) for a in np.linspace(0.28, 2 * PI - 0.28, 22)], 0.014, 0, 0, 0, 0, VERT, 0.004, M=Rx(-90))]
    for k in range(7): a = k * 2 * PI / 7; ms.append(Sp(0.045, 0.028, 0.082, np.sin(a) * 0.065, 0.055, np.cos(a) * 0.065, 0, H("#FFC2D9"), 9, 6).transform(T(0, 0, 0)))
    return ms + [Sp(0.036, 0.034, 0.036, 0, 0.075, 0, 0, OR, 9, 7)]


def pupitre():
    """Le pupitre ou l'on lit la liste des pieces exposees."""
    ms = [Cy(0.24, 0.20, 0.06, 0, 0, 0, 0, PIERRE, 22), Cy(0.055, 0.05, 0.86, 0, 0.05, 0, 0, BOIS, 14)]
    return ms + [B(0.72, 0.05, 0.50, 0, 0, 0, 0, BOIS, 0.02).transform(T(0, 0.96, 0.02) @ Rx(28)), B(0.62, 0.02, 0.41, 0, 0.05, 0, 0, CREME, 0.008).transform(T(0, 0.96, 0.02) @ Rx(28))] + [B(0.44 - 0.10 * (k % 2), 0.006, 0.025, -0.03, 0.072, -0.12 + 0.075 * k, 1, None, 0.002).transform(T(0, 0.96, 0.02) @ Rx(28)) for k in range(4)]


# ------------------------------------------------------------------------------------------------ la serre
def serre():
    """La verriere : douze arceaux blancs, des carreaux, une haie tout autour. Ouverte du cote de la camera."""
    ms = []; W, D = 13.2, 8.2
    for x in np.linspace(-W, W, 9): ms.append(Tu([(x, 0.4, -D), (x, 3.4, -D), (x, 4.6, -D + 0.9), (x, 5.3, -D + 2.8)], 0.075, 0, BLANC, 8, n=22))
    for y in (1.55, 2.75, 3.9): ms.append(Tu([(-W, y, -D + (0.0 if y < 3.4 else 0.28)), (W, y, -D + (0.0 if y < 3.4 else 0.28))], 0.045, 0, BLANC, 6))
    for s in (-1, 1):
        for z in np.linspace(-D, 4.0, 5): ms.append(Tu([(s * W, 0.4, z), (s * W, 3.0, z), (s * (W - 0.7), 4.2, z)], 0.07, 0, BLANC, 8, n=16))
        for y in (1.55, 2.75): ms.append(Tu([(s * W, y, -D), (s * W, y, 4.0)], 0.045, 0, BLANC, 6))
        ms.append(B(0.50, 0.46, 12.4, s * W, 0, -D + 6.1, 0, PIERRE, 0.05))
    return ms + [B(2 * W + 0.6, 0.46, 0.50, 0, 0, -D, 0, PIERRE, 0.05), B(2 * W + 0.8, 0.09, 0.62, 0, 0.45, -D, 0, CREME, 0.03)]


def haie():
    """Un bout de haie fleurie, deux metres."""
    g = np.random.default_rng(12); ms = []
    for _ in range(15): ms.append(Sp(g.uniform(0.26, 0.40), g.uniform(0.24, 0.36), g.uniform(0.24, 0.34), g.uniform(-0.95, 0.95), g.uniform(0.28, 0.98), g.uniform(-0.16, 0.16), 0, mixc(VERT_F, VERT, np.array([g.uniform()]))[0], 9, 5))
    for _ in range(7): x, y = g.uniform(-0.95, 0.95), g.uniform(0.35, 1.18); ms.append(Sp(0.062, 0.062, 0.045, x, y, 0.43, 0, [ROSE, WHITE, MIEL][g.integers(0, 3)], 6, 4))
    return ms


def socle_fleur():
    """Le pot ou se pose un insecte : bord dore, un coussin de mousse, quelques fleurs. Il y en a quarante : peu de triangles."""
    ms = [La([(0, 0), (0.30, 0), (0.27, 0.10), (0.38, 0.52), (0.42, 0.58), (0.35, 0.60), (0, 0.55)], 0, 0, 0, 1, None, 16), La([(0.385, 0.535), (0.425, 0.545), (0.43, 0.575), (0.39, 0.585)], 0, 0, 0, 0, OR, 16), Sp(0.34, 0.10, 0.34, 0, 0.58, 0, 0, VERT, 14, 6)]
    for k in range(7): a = k * 2 * PI / 7 + 0.15 * (k % 3); ms.append(Sp(0.052, 0.042, 0.052, np.sin(a) * 0.31, 0.625, np.cos(a) * 0.31, 0, [ROSE, WHITE, MIEL, H("#A9C8FF")][k % 4], 6, 4))
    return ms


def arbre_serre():
    """L'arbre du milieu : un tronc large, trois etages de feuilles, des fleurs."""
    g = np.random.default_rng(2); ms = [Tu([(0, 0, 0), (0.10, 0.9, 0.05), (-0.08, 1.8, 0), (0.05, 2.6, 0.02)], [0.42, 0.30, 0.25, 0.18], 0, BOIS_F, 13, n=16)] + [Tu([(0, 0.35, 0), (np.sin(a) * 0.45, 0.10, np.cos(a) * 0.45), (np.sin(a) * 0.75, -0.04, np.cos(a) * 0.75)], [0.16, 0.12, 0.05], 0, BOIS_F, 8, n=10) for a in (0.3, 1.6, 2.9, 4.2, 5.4)]
    for a, y in ((0.7, 1.7), (3.6, 1.9), (5.2, 1.5)): ms.append(Tu([(0, y, 0), (np.sin(a) * 0.55, y + 0.35, np.cos(a) * 0.55), (np.sin(a) * 1.0, y + 0.75, np.cos(a) * 1.0)], [0.13, 0.10, 0.06], 0, BOIS_F, 8, n=10))
    for _ in range(26): a, r, y = g.uniform(0, 2 * PI), g.uniform(0.2, 1.35), g.uniform(2.3, 3.7); r *= 1.15 - 0.28 * (y - 2.3); s = g.uniform(0.42, 0.66); ms.append(Sp(s, s * 0.74, s, np.sin(a) * r, y, np.cos(a) * r, 0, mixc(VERT_F, H("#8FD08A"), np.array([g.uniform(0, 1) * 0.6 + 0.4 * (y - 2.3) / 1.4]))[0], 13, 9))
    for _ in range(26): a, y = g.uniform(0, 2 * PI), g.uniform(2.3, 3.8); r = 1.72 - 0.30 * (y - 2.3); ms.append(Sp(0.075, 0.065, 0.075, np.sin(a) * r, y, np.cos(a) * r, 0, [ROSE, WHITE][g.integers(0, 2)], 8, 6))
    return ms


def fossile_socle():
    """Le grand socle carre des fossiles."""
    return [B(0.92, 0.10, 0.92, 0, 0, 0, 0, PIERRE_F, 0.03), B(0.80, 0.48, 0.80, 0, 0.09, 0, 0, PIERRE, 0.03), B(0.92, 0.08, 0.92, 0, 0.56, 0, 0, CREME, 0.03), Ex([(-0.20, -0.06), (0.20, -0.06), (0.20, 0.06), (-0.20, 0.06)], 0.02, 0, 0.34, 0.41, 0, OR, 0.006)]


PIECES = dict(porte_galerie=porte_galerie, dalle=dalle, bassin=bassin, murs_mer=murs_mer, corail_a=corail_a, corail_b=corail_b, eponge=eponge, algue=algue, epave=epave, vasque=vasque, nenuphar=nenuphar, pupitre=pupitre, serre=serre, haie=haie, socle_fleur=socle_fleur, arbre_serre=arbre_serre, fossile_socle=fossile_socle)
NUS = ("dalle", "bassin", "murs_mer")


def main():
    semer(21); ms = {}
    for n, f in PIECES.items(): l = [m for m in f() if m is not None]; ms[n] = merge(l, "objet") if n in NUS else finish(l)
    st = save_static(os.path.join(OUT, "musee.glb"), ms); print("musee", sum(st.values()), "triangles", st)


if __name__ == "__main__":
    main()
