"""Le decor du Monde des Nuages : nuages en coton, petits soleils, Grand Soleil, gare, passerelles, arc-en-ciel, baleine.
Appele par nuages.py decor. Ecrit assets/models/nuages.glb."""
import json
import os

import numpy as np

from aventures import *  # noqa: F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, plat, tr, semer, rnd, OUT, DATA, INK, ROSE, CYAN, LILAS, MIEL, CORAIL, MENTHE, CIEL  # noqa: F401

PERLE = H("#FFF7EF"); NACRE = H("#FFE4EE"); OR = H("#FFD36B"); OR2 = H("#F2B44A"); PARME = H("#CBBBF7"); AURORE = H("#FFB7CF"); PECHE = H("#FFD2B0"); AZUR = H("#A9D8FF"); MENTHE2 = H("#B8F2DC")
ARC = [H(c) for c in ("#FF8FA8", "#FFB27A", "#FFE08A", "#A8EBB0", "#8FD8F5", "#A9B2FF", "#DDA6F5")]


# --------------------------------------------------------------------------- nuages : des boules fondues ensemble
def coton(boules, h, tris, k=0.28, plat_=None, mat="nuage", teinte=None):
    """boules = [(x, y, z, rx, ry, rz)] ; plat_ : hauteur d'un dessous aplati."""
    def fn(p):
        d = None
        for x, y, z, a, b, c in boules:
            e = sd_ellipsoid(p, (x, y, z), (a, b, c)); d = e if d is None else smin(d, e, k)
        return d if plat_ is None else smax(d, plat_ - p[:, 1], 0.18)
    A = np.array(boules); lo = (A[:, :3] - A[:, 3:]).min(0) - 0.15; hi = (A[:, :3] + A[:, 3:]).max(0) + 0.15
    m = sdf_mesh(fn, lo, hi, h, tris, mat, (1, 1, 1), ao=0.55 * float(np.median(A[:, 3])))
    if teinte is not None: m.c[:, :3] = teinte
    return m


def grappe(graine, L, l, haut, n):
    """Une grappe de boules : large en bas, bombee au milieu."""
    r = np.random.default_rng(graine); out = [(0, haut * 0.42, 0, L * 0.34, haut * 0.52, l * 0.42)]
    for i in range(n):
        a = i * 2.399 + r.uniform(-0.3, 0.3); q = np.sqrt((i + 0.6) / n); x, z = np.cos(a) * q * L * 0.40, np.sin(a) * q * l * 0.36; R_ = haut * r.uniform(0.24, 0.40) * (1.15 - 0.45 * q)
        out.append((x, haut * (0.20 + 0.42 * (1 - q) * r.uniform(0.7, 1.2)), z, R_ * 1.12, R_, R_ * 1.05))
    return out


def nuages():
    return {"nuage_1": coton(grappe(3, 4.8, 3.2, 1.9, 9), 0.10, 760), "nuage_2": coton(grappe(8, 3.2, 2.5, 1.55, 7), 0.08, 560), "nuage_3": coton(grappe(14, 7.4, 4.0, 2.7, 13), 0.15, 1000), "nuage_4": coton(grappe(21, 1.7, 1.5, 0.95, 5), 0.05, 320),
            "nuage_loin": coton(grappe(33, 9.0, 4.5, 3.2, 10), 0.24, 420)}


def coussin():
    """Le nuage qui fait rebondir : tout rond, une etoile brodee."""
    m = coton([(np.cos(a) * 1.02, 0.34, np.sin(a) * 1.02, 0.56, 0.36, 0.56) for a in np.linspace(0, 2 * PI, 10)[:-1]] + [(0, 0.40, 0, 1.15, 0.34, 1.15)], 0.055, 900, 0.22, 0.02, "nuage", AURORE); return [m], [z2(St(0.52, 0, 0, 0, 0, OR, 0.05, M=T(0, 0.735, 0) @ Rx(-90)), 0, 0.35)]


def marche():
    m = coton([(np.cos(a) * 0.52, 0.0, np.sin(a) * 0.40, 0.34, 0.20, 0.30) for a in np.linspace(0, 2 * PI, 8)[:-1]] + [(0, 0.02, 0, 0.66, 0.16, 0.52)], 0.035, 300, 0.14); return m


# --------------------------------------------------------------------------- soleils
def rayons(r0, n, l1, l2, w, e=0.10, c=OR, c2=OR2):
    """Une couronne de rayons, face a +z."""
    ms = []
    for k in range(n):
        a = 2 * PI * k / n; L = l1 if k % 2 == 0 else l2; P = [(-w, 0), (-w * 0.62, L * 0.62), (0, L), (w * 0.62, L * 0.62), (w, 0)]
        ms.append(Ex(P, e, 0, 0, 0, 0, c if k % 2 == 0 else c2, 0.018, M=Rz(np.degrees(a)) @ T(0, r0, 0), glow=0.9))
    return ms


def visage(r, dort):
    ms = []
    for s in (-1, 1):
        if dort: ms.append(Tu([(s * r * 0.36 + np.cos(q) * r * 0.15, r * 0.10 - np.sin(q) * r * 0.09, r * 0.93 - 0.02 * abs(np.cos(q))) for q in np.linspace(0.15, PI - 0.15, 9)], r * 0.035, 0, H("#8A4A3A"), 6))
        else: ms += [Sp(r * 0.10, r * 0.145, r * 0.06, s * r * 0.35, r * 0.13, r * 0.915, 0, H("#6A3426"), 14, 10), Sp(r * 0.035, r * 0.045, r * 0.03, s * r * 0.35 + r * 0.03, r * 0.19, r * 0.975, 0, WHITE, 8, 6)]
        ms.append(Sp(r * 0.13, r * 0.085, r * 0.05, s * r * 0.58, -r * 0.10, r * 0.80, 0, H("#FF9A7A"), 12, 8, glow=0.3))
    if dort: ms.append(Sp(r * 0.055, r * 0.045, r * 0.04, 0, -r * 0.16, r * 0.975, 0, H("#8A4A3A"), 10, 7))
    else: ms.append(Tu([(np.cos(q) * r * 0.20, -r * 0.08 - np.sin(q) * r * 0.16, r * (0.97 - 0.02 * abs(np.cos(q)))) for q in np.linspace(0.1, PI - 0.1, 11)], r * 0.036, 0, H("#8A4A3A"), 6))
    return ms


def soleils():
    r = 0.62; boule = lambda c: Sp(r, r, r, 0, 0, 0, 0, c, 30, 20, glow=1.0)
    bonnet = [z2(lathe([(0.60, 0.0), (0.56, 0.16), (0.36, 0.46), (0.16, 0.70), (0.02, 0.84)], 20, "objet", PARME).transform(T(-0.02, 0.26, -0.05) @ Rz(12) @ Rx(-8))), Tu([(np.cos(q) * 0.60, 0.27 + 0.02 * np.sin(q), np.sin(q) * 0.60 - 0.05) for q in np.linspace(0, 2 * PI, 25)], 0.055, 0, WHITE, 7), Sp(0.10, 0.10, 0.10, -0.24, 1.06, -0.16, 0, WHITE, 12, 8)]
    return {"soleil_dort": [boule(H("#FFD9A0"))] + visage(r, True) + bonnet, "soleil_rit": [boule(H("#FFD35E"))] + visage(r, False), "rayons": rayons(0.76, 16, 0.34, 0.22, 0.095)}


def grand_soleil():
    """Au milieu de la place : une vasque de nacre, de la mousse de nuage, et le coeur des nuages qui flotte au-dessus."""
    v = [La([(0, 0), (3.05, 0), (3.10, 0.10), (3.05, 0.22), (2.72, 0.24), (2.70, 0.40), (2.52, 0.44), (0, 0.44)], 0, 0, 0, 0, PERLE, 56), La([(3.02, 0.20), (3.09, 0.24), (3.02, 0.28)], 0, 0, 0, 0, OR, 56),
         La([(1.95, 0.42), (2.34, 0.44), (2.42, 0.86), (2.30, 0.92), (2.16, 0.86), (2.02, 0.60), (1.95, 0.56)], 0, 0, 0, 0, NACRE, 48), La([(2.28, 0.88), (2.40, 0.92), (2.28, 0.97), (2.16, 0.92)], 0, 0, 0, 0, OR, 48)]
    for k in range(12): a = k * PI / 6; v.append(St(0.17, 0, 0, 0, 0, OR, 0.05, M=T(np.sin(a) * 2.415, 0.66, np.cos(a) * 2.415) @ Ry(np.degrees(a)), glow=0.6))
    for k in range(8): a = k * PI / 4 + PI / 8; v.append(Ex([(np.cos(q) * r_, np.sin(q) * r_) for q, r_ in ((PI / 2 + i * PI / 5, 0.20 if i % 2 == 0 else 0.10) for i in range(10))], 0.02, 0, 0, 0, 0, OR, 0.004, M=T(np.sin(a) * 2.88, 0.235, np.cos(a) * 2.88) @ Rx(-90), glow=0.5))
    mousse = coton([(np.cos(a) * 1.30, 0.80, np.sin(a) * 1.30, 0.62, 0.34, 0.62) for a in np.linspace(0, 2 * PI, 9)[:-1]] + [(np.cos(a) * 0.62, 1.05, np.sin(a) * 0.62, 0.52, 0.42, 0.52) for a in np.linspace(0.3, 2 * PI + 0.3, 6)[:-1]] + [(0, 1.0, 0, 0.9, 0.55, 0.9)], 0.06, 900, 0.24)
    c = [Sp(1.12, 1.12, 1.12, 0, 0, 0, 0, H("#FFD35E"), 40, 26, glow=1.0)]; orb = [Tu([(np.cos(q) * 2.15, 0, np.sin(q) * 2.15) for q in np.linspace(0, 2 * PI, 65)], 0.045, 0, OR, 7, glow=0.5)]
    for k, (a, r_, col_) in enumerate(((0.4, 0.17, AURORE), (2.5, 0.13, AZUR), (4.4, 0.20, MENTHE2))): orb.append(Sp(r_, r_, r_, np.cos(a) * 2.15, 0, np.sin(a) * 2.15, 0, col_, 16, 10, glow=0.8))
    return {"vasque": v, "mousse": mousse, "coeur": c, "coeur_dort": visage(1.12, True), "coeur_rit": visage(1.12, False), "couronne": rayons(1.36, 24, 0.62, 0.38, 0.13, 0.12), "orbite": orb}


# --------------------------------------------------------------------------- la gare d'en haut
def etoile_plate(R, x, y, z, c=OR, glow=0.4, e=0.02): return Ex([(np.cos(q) * r_, np.sin(q) * r_) for q, r_ in ((PI / 2 + i * PI / 5, R if i % 2 == 0 else R * 0.52) for i in range(10))], e, 0, 0, 0, 0, c, 0.004, M=T(x, y, z) @ Rx(-90), glow=glow)


def quai():
    """Un long quai de nacre, une bordure d'or, des etoiles dans le sol."""
    ms = [B(14.0, 0.30, 3.6, 0, -0.18, 0, 0, PERLE, 0.10, 2), B(14.1, 0.07, 0.30, 0, 0.09, 1.62, 0, OR, 0.025), B(14.1, 0.07, 0.12, 0, 0.09, -1.72, 0, NACRE, 0.02)]
    for k in range(7): ms.append(etoile_plate(0.30, -6 + 2 * k, 0.115, 0.55 * (-1) ** k * 0.4, OR if k % 2 == 0 else AURORE))
    return ms


def rail():
    """Quatre metres de voie : deux filets de lumiere poses sur des coussins de nuage."""
    return [Tu([(-2.0, 0.10, s * 0.42), (2.0, 0.10, s * 0.42)], 0.045, 0, H("#FFF0B8"), 7, n=2, glow=1.0) for s in (-1, 1)] + [B(0.30, 0.07, 1.30, -1.5 + k, 0.0, 0, 0, PARME, 0.03) for k in range(4)]


def abri():
    """L'abri du quai : quatre colonnes torsadees et un toit en nuage."""
    ms = []
    for x in (-2.1, 2.1):
        for z in (-0.95, 0.95):
            ms += [La([(0.20, 0), (0.20, 0.10), (0.12, 0.18), (0.09, 0.4), (0.085, 2.3), (0.13, 2.45), (0.17, 2.55), (0, 2.55)], x, 0, z, 0, PERLE, 14), Tu([(x + np.cos(t * 9) * 0.105, 0.25 + 2.1 * t, z + np.sin(t * 9) * 0.105) for t in np.linspace(0, 1, 40)], 0.020, 0, OR, 5)]
    ms += [B(4.7, 0.12, 2.4, 0, 2.52, 0, 0, NACRE, 0.05), B(4.8, 0.06, 2.5, 0, 2.50, 0, 0, OR, 0.02)]
    ms += [B(1.9, 0.10, 0.46, 0, 0.42, -0.62, 0, PARME, 0.04), B(1.9, 0.50, 0.08, 0, 0.56, -0.86, 0, PARME, 0.04)] + [Tu([(s * 0.8, 0.44, -0.44), (s * 0.84, 0.0, -0.40)], 0.035, 0, OR, 6) for s in (-1, 1)] + [Tu([(s * 0.8, 0.44, -0.80), (s * 0.84, 0.0, -0.84)], 0.035, 0, OR, 6) for s in (-1, 1)]
    ms += [St(0.40, 0, 2.62, 1.26, 0, OR, 0.08, glow=0.8)] + [Tu([(s * 2.0, 2.50, 1.2), (s * 1.3, 2.22, 1.24), (s * 0.5, 2.36, 1.26), (0, 2.46, 1.26)], 0.022, 0, OR, 5) for s in (-1, 1)] + [Sp(0.07, 0.07, 0.07, x, y, 1.25, 0, c, 9, 6, glow=1.0) for x, y, c in ((-1.62, 2.30, ROSE), (-1.0, 2.20, MIEL), (1.0, 2.20, CYAN), (1.62, 2.30, MENTHE))]
    toit = coton([(-1.7, 2.95, 0, 1.15, 0.52, 1.35), (1.7, 2.95, 0, 1.15, 0.52, 1.35), (0, 3.15, 0, 1.45, 0.78, 1.45), (-0.9, 3.35, 0.3, 0.85, 0.62, 0.9), (0.95, 3.3, -0.2, 0.85, 0.58, 0.9), (0.1, 3.72, 0, 0.75, 0.55, 0.75)], 0.075, 900, 0.26, 2.62)
    return ms, toit


def lampion():
    """Une crosse d'or, une etoile qui eclaire."""
    P = [(0, 0, 0), (0.0, 0.8, 0), (0.02, 1.6, 0), (0.08, 2.1, 0), (0.26, 2.38, 0), (0.50, 2.36, 0), (0.60, 2.16, 0)]
    ms = [Tu(P, 0.042, 0, OR, 8), La([(0.19, 0), (0.20, 0.06), (0.10, 0.14), (0.05, 0.22), (0, 0.22)], 0, 0, 0, 0, PERLE, 14), Tu([(0.60, 2.17, 0), (0.60, 2.02, 0)], 0.012, 0, OR2, 5)]
    ms.append(St(0.27, 0, 0, 0, 0, H("#FFE9A8"), 0.17, M=T(0.60, 1.77, 0), glow=1.0)); return ms


def portique():
    """L'entree d'une passerelle : deux crosses qui se rejoignent, une etoile au milieu, une guirlande."""
    ms = []
    for s in (-1, 1):
        ms += [Tu([(s * 1.75, 0, 0), (s * 1.80, 1.2, 0), (s * 1.70, 2.3, 0), (s * 1.25, 3.05, 0), (s * 0.62, 3.30, 0), (s * 0.22, 3.12, 0), (s * 0.20, 2.86, 0), (s * 0.40, 2.78, 0)], 0.075, 0, OR, 9), La([(0.30, 0), (0.30, 0.10), (0.16, 0.22), (0.10, 0.34), (0, 0.34)], s * 1.75, 0, 0, 0, PERLE, 16)]
        ms += [Sp(0.085, 0.085, 0.085, s * x, y, 0.02, 0, c, 10, 7, glow=1.0) for x, y, c in ((1.52, 2.42, ROSE), (1.22, 2.28, MIEL), (0.88, 2.26, CYAN), (0.55, 2.36, MENTHE))]; ms.append(Tu([(s * 1.68, 2.55, 0), (s * 1.22, 2.33, 0), (s * 0.80, 2.31, 0), (s * 0.40, 2.50, 0)], 0.016, 0, PERLE, 5))
    ms.append(St(0.42, 0, 3.55, 0, 0, OR, 0.13, glow=0.9)); return ms


# --------------------------------------------------------------------------- passerelles
def arche_h(t, ya, yb, h): return ya + (yb - ya) * t + h * 4 * t * (1 - t)


def passerelle(p, arc=False):
    """Du bord d'un ilot a l'autre, dans le repere du monde ramene au point de depart."""
    a, b = np.array(p["a"]), np.array(p["b"]); L = np.linalg.norm(b - a); u = (b - a) / L; n = np.array([-u[1], u[0]]); w = p["l"]; ms = []; ya, yb, h = p["ya"], p["yb"], p["h"]
    at = lambda t, o, dy=0.0: (u[0] * L * t + n[0] * o, arche_h(t, ya, yb, h) + dy, u[1] * L * t + n[1] * o)
    T_ = np.linspace(0, 1, max(12, int(L / 0.55)))
    if arc:
        K = len(ARC); W = w * 2 / K
        for i, c in enumerate(ARC):
            o0, o1 = -w + W * i, -w + W * (i + 1); V, F = [], []
            for t in T_: V += [at(t, o0, 0.0), at(t, o1, 0.0), at(t, o0, -0.16), at(t, o1, -0.16)]
            for j in range(len(T_) - 1):
                q = 4 * j; F += [(q, q + 1, q + 5), (q, q + 5, q + 4), (q + 2, q + 6, q + 7), (q + 2, q + 7, q + 3)]
                if i == 0: F += [(q, q + 4, q + 6), (q, q + 6, q + 2)]
                if i == K - 1: F += [(q + 1, q + 3, q + 7), (q + 1, q + 7, q + 5)]
            m = Mesh(np.array(V, float), np.array(F)); m.recompute_normals()
            if m.n[0, 1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.c[:, :3] = c; m.mat = "arc"; m.uv = np.array([(t * L, i / K + k % 2 / K) for t in T_ for k in range(4)], F32); ms.append(m)
        return ms
    r = np.random.default_rng(len(p["id"]) * 7); N_ = int(L / 0.42)
    for j in range(N_):
        t = (j + 0.5) / N_; x, y, z = at(t, 0.0, -0.05); pente = np.degrees(np.arctan2(arche_h(t + 0.01, ya, yb, h) - arche_h(t - 0.01, ya, yb, h), 0.02 * L)); c = mixc(PERLE, [NACRE, PARME, MENTHE2, PECHE][j % 4], np.array([0.35 + 0.35 * r.uniform()]))[0]
        ms.append(B(0.36, 0.07, w * 2 * (0.97 + 0.05 * r.uniform()), 0, 0, 0, 0, c, 0.025, M=T(x, y, z) @ Ry(-np.degrees(np.arctan2(u[1], u[0]))) @ Rz(pente)))
    for s in (-1, 1):
        ms.append(Tu([at(t, s * w * 0.86, -0.10) for t in T_], 0.07, 0, OR, 7)); K = max(2, int(L / 2.2)); P = []
        for j in range(K + 1):
            t = j / K; x, y, z = at(t, s * w * 1.02); ms += [Tu([(x, y - 0.06, z), (x, y + 0.78, z)], 0.045, 0, PERLE, 8), Sp(0.085, 0.085, 0.085, x, y + 0.86, z, 0, [MIEL, ROSE, CYAN, MENTHE][j % 4], 10, 7, glow=1.0)]; P.append(t)
        for t0, t1 in zip(P[:-1], P[1:]): ms.append(Tu([at(t0 + (t1 - t0) * q, s * w * 1.02, 0.70 - 0.17 * 4 * q * (1 - q)) for q in np.linspace(0, 1, 7)], 0.022, 0, OR, 5))
    return ms


def arc_en_ciel(R=26.0, w=4.6):
    """Le grand arc, dans le ciel. UV.x le long, UV.y en travers."""
    n = 49; V, U = [], []
    for i in range(n):
        a = PI * i / (n - 1)
        for j in range(8): r_ = R - w * j / 7; V.append((-np.cos(a) * r_, np.sin(a) * r_, 0)); U.append((i / (n - 1), j / 7))
    m = Mesh(np.array(V), grid_faces(n, 8), uv=np.array(U)); m.recompute_normals(); m.mat = "arc"; return m


# --------------------------------------------------------------------------- vegetation
def cotonnier(graine=5, loin=False):
    """L'arbre a coton : un tronc de nacre qui s'enroule, des boules pastel, des houppes qui pendent."""
    r = np.random.default_rng(graine); P = [(0, -0.1, 0), (0.05, 0.45, 0.02), (-0.06, 0.95, -0.03), (0.06, 1.45, 0.03), (0.0, 1.95, 0)]
    tronc = [Tu(P, [0.24, 0.17, 0.135, 0.12, 0.10], 0, H("#E9DDF8"), 6 if loin else 9)]
    if not loin:
        tronc += [Tu([(np.cos(t * 11) * (0.22 - 0.09 * t) + 0.03 * np.sin(t * 6), 0.10 + 1.5 * t, np.sin(t * 11) * (0.22 - 0.09 * t)) for t in np.linspace(0, 1, 34)], 0.022, 0, OR, 5)] + [Tu([(0, 1.35, 0), (s * 0.35, 1.70, 0.1 * s), (s * 0.62, 1.98, 0.14 * s)], [0.07, 0.055, 0.035], 0, H("#E9DDF8"), 7) for s in (-1, 1)]
    boules = [(0, 2.45, 0, 0.86, 0.70, 0.86), (0.74, 2.10, 0.20, 0.56, 0.48, 0.54), (-0.72, 2.16, 0.12, 0.58, 0.50, 0.56), (0.10, 2.05, 0.66, 0.54, 0.46, 0.50), (-0.12, 2.12, -0.68, 0.54, 0.46, 0.50), (0.30, 3.02, 0.10, 0.52, 0.46, 0.52), (-0.36, 2.92, -0.10, 0.46, 0.42, 0.46)]
    cime = coton(boules, 0.14 if loin else 0.075, 260 if loin else 900, 0.17, None, "coton")
    y = np.clip((cime.v[:, 1] - 1.6) / 1.9, 0, 1); cime.c[:, :3] = mixc(H("#F2B9DA"), H("#FFF0F4"), y); houppes = []
    if not loin:
        for k in range(7): a = k * 2.4; q = 0.62 + 0.24 * (k % 3) / 2; houppes += [Sp(0.105, 0.115, 0.105, np.cos(a) * q, 1.62 + 0.10 * (k % 2), np.sin(a) * q, 0, WHITE, 9, 7), Tu([(np.cos(a) * q, 1.72 + 0.10 * (k % 2), np.sin(a) * q), (np.cos(a) * q * 0.95, 1.95, np.sin(a) * q * 0.95)], 0.012, 0, OR2, 4)]
    return tronc + houppes, cime


def fleur_etoile():
    ms = [Tu([(0, 0, 0), (0.02, 0.14, 0), (0.0, 0.28, 0)], 0.010, 0, H("#8FD9BE"), 4)]
    for k in range(5): a = k * 2 * PI / 5; m = ellipsoid((0.062, 0.012, 0.030), (0.058, 0, 0), 6, 3, "objet", WHITE); m.transform(T(0, 0.285, 0) @ Ry(np.degrees(a)) @ Rz(24)); m.c[:, :3] = mixc(H("#FFF6D8"), WHITE, np.clip((np.hypot(m.v[:, 0], m.v[:, 2]) - 0.02) / 0.09, 0, 1)); ms.append(z2(m, 1, 0.8))
    ms.append(Sp(0.026, 0.022, 0.026, 0, 0.292, 0, 0, OR, 7, 5, glow=1.0)); return ms


def nenuphar():
    a = np.linspace(0.22, 2 * PI - 0.22, 30); P = [(0, 0)] + [(np.cos(q), np.sin(q)) for q in a]; V = [(x * 1.12, 0.05 + 0.05 * np.hypot(x, z) ** 6, z * 1.12) for x, z in P]; F_ = [(0, i + 1, i) for i in range(1, len(P) - 1)]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
    if m.n[0, 1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    q = np.hypot(m.v[:, 0], m.v[:, 2]) / 1.12; m.c[:, :3] = mixc(H("#8FE6C8"), H("#D8FFF0"), q ** 2); m.mat = "objet"; ms = [z2(m), Tu([(np.cos(t) * 1.13, 0.10, np.sin(t) * 1.13) for t in a], 0.030, 0, OR, 5, glow=0.6)]
    for i in range(8): b = i * PI / 4; k = ellipsoid((0.17, 0.035, 0.075), (0.15, 0, 0), 8, 5, "objet", AURORE); k.transform(T(-0.42, 0.10, 0.30) @ Ry(np.degrees(b)) @ Rz(38)); ms.append(z2(k, 0, 0.3))
    ms.append(Sp(0.075, 0.06, 0.075, -0.42, 0.17, 0.30, 0, OR, 9, 6, glow=1.0)); return ms


def cristal_soleil():
    """Un bouquet de cristaux d'or : on y trouve des eclats de soleil."""
    r = np.random.default_rng(4); ms = [La([(0, 0), (0.62, 0), (0.55, 0.14), (0.30, 0.24), (0, 0.26)], 0, 0, 0, 0, PARME, 9, rz=0.85)]
    for k in range(8):
        a = k * 2.4; q = 0.10 + 0.32 * (k / 8) ** 0.5; L = 0.86 - 0.055 * k + 0.1 * r.uniform(); w = 0.125 - 0.007 * k; M = T(np.cos(a) * q, 0.10, np.sin(a) * q * 0.85) @ Rz(-np.cos(a) * 26 * q / 0.3) @ Rx(np.sin(a) * 26 * q / 0.3)
        m = lathe([(w * 0.72, 0), (w, L * 0.20), (w * 0.94, L * 0.72), (0.001, L)], 6, "objet", (1, 1, 1), smooth=False); m.c[:, :3] = mixc(H("#FF9E5E"), H("#FFF1B8"), np.clip(m.v[:, 1] / L, 0, 1)); ms.append(z2(m.transform(M), 0, 0.75))
    return ms


# --------------------------------------------------------------------------- dans le ciel
def ilot(graine, r_, arbre=True):
    """Un ilot qui flotte au loin : un dessous de coton, un pre, un arbre ou une petite maison."""
    bas = coton([(0, -0.35 * r_, 0, r_ * 0.95, r_ * 0.42, r_ * 0.95), (0, -0.95 * r_, 0, r_ * 0.62, r_ * 0.55, r_ * 0.62), (0.1 * r_, -1.55 * r_, 0, r_ * 0.32, r_ * 0.5, r_ * 0.32)] + [(np.cos(a) * r_ * 0.72, -0.18 * r_, np.sin(a) * r_ * 0.72, r_ * 0.38, r_ * 0.26, r_ * 0.38) for a in np.linspace(0, 2 * PI, 8)[:-1]], r_ * 0.075, 560, 0.2 * r_)
    ms = [La([(0, 0.10 * r_), (r_ * 0.55, 0.09 * r_), (r_ * 0.86, 0.02 * r_), (r_ * 0.90, -0.08 * r_)], 0, 0, 0, 0, H("#BFF0DC"), 18)]; cimes = [bas]
    if arbre:
        t, c = cotonnier(graine, True); k = r_ * 0.36
        for m in t + [c]: m.transform(T(-0.18 * r_, 0.08 * r_, 0) @ S(k))
        ms += t; c.mat = "nuage"; cimes.append(c)
    else:
        ms += [Cy(0.26 * r_, 0.24 * r_, 0.42 * r_, 0, 0.08 * r_, 0, 0, PERLE, 14), La([(0.36 * r_, 0), (0.22 * r_, 0.22 * r_), (0.06 * r_, 0.52 * r_), (0, 0.62 * r_)], 0, 0.48 * r_, 0, 0, AURORE, 16), St(0.10 * r_, 0, 1.18 * r_, 0, 0, OR, 0.03 * r_, glow=0.9), B(0.12 * r_, 0.22 * r_, 0.03 * r_, 0, 0.09 * r_, 0.25 * r_, 0, OR2, 0.02 * r_), Sp(0.05 * r_, 0.06 * r_, 0.02 * r_, 0.13 * r_, 0.32 * r_, 0.235 * r_, 0, MIEL, 9, 6, glow=1.0)]
    return ms, cimes


def chute(h=9.0, w=1.0):
    """Une cascade de lumiere : ruban courbe, UV.y de haut en bas."""
    n = 22; V, U = [], []
    for i in range(n):
        t = i / (n - 1); z = 0.55 * min(t * 6, 1) ** 0.6; y = -h * max(0.0, t * 1.04 - 0.04); ww = w * (0.8 + 0.5 * t)
        for j in range(5): q = j / 4 - 0.5; V.append((q * ww, y, z + 0.10 * np.cos(q * PI))); U.append((j / 4, t))
    m = Mesh(np.array(V), grid_faces(n, 5), uv=np.array(U)); m.recompute_normals(); m.mat = "lumiere"; return m


# --------------------------------------------------------------------------- la grande baleine et son petit
def baleine(k=1.0, petit=False):
    """Une baleine du ciel, tete vers +z. Le grand modele porte un jardin sur le dos ; le petit a de plus gros yeux."""
    ventre = -0.16 if petit else -0.10
    def fn(p):
        q = p.copy(); q[:, 0] = np.abs(q[:, 0]); corps = sd_ellipsoid(p, (0, 0.02, 0.18), (0.56, 0.50, 0.86) if petit else (0.60, 0.52, 1.15)); tete = sd_ellipsoid(p, (0, 0.04, 0.55 if petit else 0.85), (0.52, 0.47, 0.50) if petit else (0.55, 0.47, 0.62))
        d = smin(corps, tete, 0.20); fin = 1.55 if petit else 2.15; queue = sd_tube(p, [(0, 0.02, -0.55), (0, 0.10, -1.0 if petit else -1.35), (0, 0.22, -fin)], [0.33, 0.17, 0.075], 8); d = smin(d, queue, 0.22)
        nag = sd_ellipsoid(q @ np.array([[np.cos(0.5), 0, np.sin(0.5)], [0, 1, 0], [-np.sin(0.5), 0, np.cos(0.5)]]), (0.24, 0.24, -fin - 0.06), (0.36, 0.055, 0.17)); d = smin(d, sd_ellipsoid(q, (0.26, 0.25, -fin - 0.10), (0.33, 0.055, 0.155)), 0.08)
        ail = sd_tube(q, [(0.42, -0.14, 0.42), (0.72, -0.26, 0.24), (0.92, -0.30, 0.0)], [0.12, 0.085, 0.03], 7); return smin(d, ail, 0.07)
    m = sdf_mesh(fn, (-1.1, -0.65, -2.6), (1.1, 0.65, 1.6), 0.030, 1500 if petit else 3400, "baleine", (1, 1, 1), ao=0.22)
    y = m.v[:, 1]; z = m.v[:, 2]; dos = H("#7FA8F5") if petit else H("#6E8FE8"); flanc = H("#B7C9FF"); blanc = H("#FFF6F2"); t = np.clip((y - ventre + 0.03 * np.sin(z * 9)) / 0.12, 0, 1); c = mixc(blanc, flanc, t); c = mixc(c, np.tile(dos, (len(y), 1)), np.clip((y - 0.05) / 0.30, 0, 1)[:, None])
    sillon = (np.sin(m.v[:, 0] * 46) > 0.55) & (y < ventre - 0.03) & (z > -0.2); c[sillon] = c[sillon] * [0.86, 0.84, 0.95]; m.c[:, :3] = c; ms = [m]; o = []
    ex, ey, ez, er = (0.415, 0.02, 0.80, 0.085) if petit else (0.50, 0.00, 1.10, 0.060)
    for s in (-1, 1):
        o += [Sp(er * 0.62, er * 1.12, er, s * ex, ey, ez, 0, H("#2C2A52"), 14, 10), Sp(er * 0.30, er * 0.36, er * 0.30, s * (ex + er * 0.42), ey + er * 0.42, ez + er * 0.25, 0, WHITE, 8, 6), Sp(er * 0.5, er * 0.62, er * 0.95, s * (ex - 0.015), ey - er * 1.55, ez - er * 0.5, 0, H("#FFB3C4"), 10, 7, glow=0.2)]
        o.append(Tu([(s * (ex + 0.02), ey - er * 1.3, ez + er * 1.5), (s * 0.30, ey - er * 2.0, ez + (0.17 if petit else 0.27)), (0, ey - er * 2.2, ez + (0.245 if petit else 0.37))], 0.012, 0, H("#5A62B8"), 5))
    r = np.random.default_rng(6)
    for i in range(22 if petit else 46):                                        # des etoiles sur le dos
        for _ in range(60):
            j = r.integers(len(m.v))
            if m.n[j, 1] > 0.25 and y[j] > 0.14 and z[j] > -1.6: break
        q = m.v[j] + m.n[j] * 0.006; e = r.uniform(0.014, 0.034) * (1.25 if petit else 0.9); a = Ex([(np.cos(b) * r_, np.sin(b) * r_) for b, r_ in ((PI / 2 + i_ * PI / 5, e if i_ % 2 == 0 else e * 0.5) for i_ in range(10))], 0.006, 0, 0, 0, 0, H("#FFF3B8"), 0.001, glow=1.0); o.append(a.transform(T(*q) @ frame_from(m.n[j]) @ Rx(-90)))
    if not petit:
        jar = [La([(0, 0.05), (0.30, 0.03), (0.36, -0.06)], 0, 0.50, 0.10, 0, H("#BFF0DC"), 16, rz=1.5)]; t_, c_ = cotonnier(5, True)
        for q in t_ + [c_]: q.transform(T(-0.10, 0.53, -0.12) @ S(0.17))
        c_.mat = "baleine"; jar += t_ + [Cy(0.085, 0.08, 0.13, 0.08, 0.53, 0.26, 0, PERLE, 10), La([(0.125, 0), (0.07, 0.09), (0, 0.22)], 0.08, 0.655, 0.26, 0, AURORE, 12), Sp(0.02, 0.024, 0.012, 0.08, 0.60, 0.345, 0, MIEL, 7, 5, glow=1.0)]
        ms.append(c_); o += jar
    for q in ms + o: q.transform(S(k))
    return ms, o


def nid():
    ms = [Tu([(np.cos(q) * (0.62 + 0.03 * np.sin(q * 7 + i)), 0.10 + 0.075 * i + 0.02 * np.sin(q * 5 + i * 2), np.sin(q) * (0.62 + 0.03 * np.cos(q * 6 + i))) for q in np.linspace(0, 2 * PI, 41)], 0.085, 0, [PARME, NACRE, AZUR][i], 7) for i in range(3)]
    for k in range(9): a = k * 2 * PI / 9; ms.append(St(0.075, 0, 0, 0, 0, OR, 0.03, M=T(np.cos(a) * 0.71, 0.20, np.sin(a) * 0.71) @ Ry(90 - np.degrees(a)), glow=1.0))
    return ms, coton([(np.cos(a) * 0.30, 0.10, np.sin(a) * 0.30, 0.26, 0.15, 0.26) for a in np.linspace(0, 2 * PI, 7)[:-1]] + [(0, 0.10, 0, 0.32, 0.14, 0.32)], 0.03, 340, 0.1, 0.0)


def bulle_perle(): return [z2(ellipsoid((0.5, 0.5, 0.5), (0, 0, 0), 20, 14, "bulle", WHITE))]


def faire():
    semer(91); L = json.load(open(os.path.join(DATA, "iles/nuages.json"))); ms = {}
    fin = lambda l: finish(l); double = lambda a, b: [fin(a)] + (b if isinstance(b, list) else [b])
    ms.update(nuages()); c, e = coussin(); ms["coussin"] = c + [fin(e)]; ms["marche"] = marche()
    for k, l in soleils().items(): ms[k] = finish(l, wall=True)
    for k, l in grand_soleil().items(): ms[k] = l if k == "mousse" else finish(l, wall=k != "vasque")
    ms["quai"] = finish(quai(), wall=True); ms["rail"] = fin(rail()); a, t = abri(); ms["abri"] = double(a, t); ms["lampion"] = fin(lampion()); ms["portique"] = fin(portique())
    for p in L["ponts"]:
        if p["id"] == "cache": continue
        m = passerelle(p, p["id"] == "arc"); ms["pont_" + p["id"]] = m if p["id"] == "arc" else finish(m, wall=True)
    ms["pont_arc"] = merge(ms["pont_arc"], "arc"); ms["arc"] = arc_en_ciel()
    t, c = cotonnier(); ms["cotonnier"] = double(t, c); t, c = cotonnier(5, True); ms["cotonnier_loin"] = double(t, c)
    ms["fleur_etoile"] = merge(fleur_etoile(), "objet"); ms["nenuphar"] = fin(nenuphar()); ms["cristal"] = fin(cristal_soleil())
    for k, (g, r_, ar) in enumerate(((5, 2.2, True), (9, 1.7, False), (12, 1.3, True))): a, b = ilot(g, r_, ar); ms["ilot_%d" % (k + 1)] = [finish(a, wall=True), merge(b, "nuage")]
    ms["chute"] = chute()
    for nom, k, p in (("baleine", 4.2, False), ("baleineau", 0.36, True)): a, b = baleine(k, p); b_ = finish(b, wall=True); b_.mat = "baleine_objet"; ms[nom] = [merge(a, "baleine"), b_]
    a, b = nid(); ms["nid"] = double(a, b); ms["perle"] = bulle_perle()
    st = save_static(os.path.join(OUT, "nuages.glb"), ms); print("nuages", st, "total", sum(st.values()))
