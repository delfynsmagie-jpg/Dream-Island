"""Aventures : le panneau des fetes, le portail des rollers, la Piste Etincelle, la grande cage de minuit et ses ombres.

python3 tools/art/aventures.py            tout refaire
python3 tools/art/aventures.py poses      le panneau et le portail (assets/models/meubles_aventures.glb, fiches de data/meubles.json)
python3 tools/art/aventures.py piste      le circuit (assets/models/piste.glb, data/piste.json)
python3 tools/art/aventures.py cage       la cage, le vaisseau, les ombres (assets/models/cage.glb)
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
import meubles as M_  # noqa: E402
from meubles import B, Cy, Sp, Tu, Ex, St, La, finish, measure, col, z2, PI, F, V1, V2, VJ  # noqa: E402
from meubles import WOOD, WOOD_D, WOOD_L, STONE, STONE_D, WHITE, CREAM, GOLD, METAL, LEAF, arch_poly, round_poly  # noqa: E402

ICI = os.path.dirname(__file__)
OUT = os.path.join(ICI, "..", "..", "assets", "models")
DATA = os.path.join(ICI, "..", "..", "data")
H = hexc
cos, sin = np.cos, np.sin
DARK = H("#3E3A5A"); INK = H("#2C2748"); ROSE = H("#FF7FA8"); CYAN = H("#6FE3F0"); LILAS = H("#B69CF5"); MIEL = H("#FFC45E"); CORAIL = H("#FF8D78"); MENTHE = H("#7FD9B4"); CIEL = H("#8CC4F4")


def rnd(a=0.0, b=1.0): return M_.R_.uniform(a, b)
def semer(n): M_.R_ = np.random.default_rng(n)
def tr(ms, M):
    for m in ms: m.transform(M)
    return ms


def plat(w, h, M, c, deux=False):
    """Rectangle plat, dresse face a +z (et vu de dos si deux)."""
    v = [(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)]; m = Mesh(np.array(v + (v if deux else []), float), np.array([(0, 1, 2), (0, 2, 3)] + ([(4, 6, 5), (4, 7, 6)] if deux else []))); m.recompute_normals(); m.c[:, :3] = c; m.mat = "objet"; return z2(m.transform(M))


def roue(r, e, x, y, z, c=WHITE, zone=0, c2=None, seg=14):
    """Petite roue dressee, essieu selon z."""
    M = T(x, y, z) @ Rx(90) @ T(0, -e / 2, 0)
    return [Cy(r, r, e, 0, 0, 0, zone, c, seg, M=M, b=r * 0.25), Cy(r * 0.45, r * 0.45, e * 1.12, 0, 0, 0, 0, DARK if c2 is None else c2, 10, M=T(x, y, z) @ Rx(90) @ T(0, -e * 0.56, 0), b=0.004)]


def patin(k=1.0, ailes=True, zone=1):
    """Un patin a quatre roues, de profil, pointe vers +x. Haut de 0,60 k."""
    p = [(-0.20, 0.16), (0.25, 0.16), (0.31, 0.20), (0.30, 0.27), (0.17, 0.33), (0.08, 0.40), (0.07, 0.60), (-0.20, 0.60), (-0.22, 0.42), (-0.23, 0.24)]
    ms = [Ex(p, 0.21, 0, 0, 0, zone, None, bevel=0.035), B(0.55, 0.045, 0.19, 0.03, 0.115, 0, 0, WHITE, 0.018), B(0.31, 0.075, 0.235, -0.065, 0.565, 0, 0, WHITE, 0.03)]
    for x in (-0.15, 0.20):
        for z in (-0.085, 0.085): ms += roue(0.072, 0.062, x, 0.072, z, MIEL, 3)
        ms.append(Cy(0.02, 0.02, 0.05, x, 0.075, 0, 0, METAL, 8))
    ms.append(Sp(0.045, 0.045, 0.045, 0.31, 0.125, 0, 0, ROSE, 10, 7))
    for i in range(3): y = 0.36 + 0.065 * i; ms += [Tu([(0.085 - 0.012 * i, y, z), (0.115 - 0.012 * i, y + 0.012, 0), (0.085 - 0.012 * i, y, -z)], 0.011, 0, WHITE, 5) for z in (0.09,)]
    for s in (-1, 1): ms.append(St(0.062, -0.08, 0.36, s * 0.112, 0, GOLD, 0.02))
    if ailes:
        for s in (-1, 1):
            for i, (L, a) in enumerate(((0.36, 38), (0.30, 18), (0.23, -2))):
                m = ellipsoid((L * 0.5, 0.055, 0.022), (-L * 0.5, 0, 0), 8, 6, "objet", (1, 1, 1)); m.c[:, :3] = mixc(H("#CFE6FF"), WHITE, np.clip(-m.v[:, 0] / L, 0, 1) ** 0.6)
                ms.append(z2(m.transform(T(-0.10, 0.43 - 0.045 * i, s * (0.125 + 0.012 * i)) @ Ry(s * 16) @ Rz(-a))))
    return tr(ms, S(k)) if k != 1.0 else ms


# ------------------------------------------------------------------------------------------------ a poser sur l'ile
def panneau_fetes():
    ms = []
    for s in (-1, 1): ms += [La([(0, 0), (0.15, 0), (0.15, 0.05), (0.11, 0.12), (0, 0.12)], s * 0.86, 0, 0, 0, STONE, 12), Cy(0.058, 0.050, 2.02, s * 0.86, 0.08, 0, 2, None, 12), Sp(0.078, 0.078, 0.078, s * 0.86, 2.16, 0, 3, None, 12, 9)]
    ms += [B(1.72, 1.20, 0.075, 0, 0.66, 0, 2, None, 0.035, 2), B(1.54, 1.02, 0.022, 0, 0.75, 0.036, 0, H("#E2B47C"), 0.012), B(1.54, 1.02, 0.022, 0, 0.75, -0.036, 0, H("#D3A36C"), 0.012)]
    # le toit : deux pans et un liseré de festons
    for s in (-1, 1):
        ms.append(B(2.06, 0.045, 0.40, 0, 0, 0, 1, None, 0.02, M=T(0, 2.10, s * 0.150) @ Rx(s * 30)))
        for k in range(11):
            x = -0.93 + 0.186 * k; ms.append(Sp(0.096, 0.082, 0.020, x, 1.985, s * 0.338, 1 if k % 2 else 0, None if k % 2 else WHITE, 10, 6))
    ms.append(Tu([(-1.03, 2.225, 0), (1.03, 2.225, 0)], 0.034, 3, None, 8))
    # une horloge, au milieu du faîte
    ms += [Cy(0.205, 0.205, 0.10, 0, 0, 0, 3, None, 26, M=T(0, 2.33, 0) @ Rx(90) @ T(0, -0.05, 0), b=0.02)]
    for s in (-1, 1):
        ms += [Cy(0.165, 0.165, 0.012, 0, 0, 0, 0, WHITE, 24, M=T(0, 2.33, s * 0.053) @ Rx(90) @ T(0, -0.006, 0), b=0.003), B(0.018, 0.105, 0.010, 0, 0, 0, 0, DARK, 0.004, M=T(0, 2.33, s * 0.064)), B(0.080, 0.018, 0.010, 0.036, 2.322, s * 0.066, 0, CORAIL, 0.004), Sp(0.016, 0.016, 0.010, 0, 2.33, s * 0.068, 0, DARK, 8, 5)]
        for a in range(12): ms.append(plat(0.012, 0.024 if a % 3 == 0 else 0.013, T(0, 2.33, s * 0.0605) @ (Ry(180) if s < 0 else np.eye(4)) @ Rz(-a * 30) @ T(0, 0.136, 0), DARK))
    # les affiches
    AFF = [(-0.52, 1.46, 0.34, 0.42, "#FFFFFF", 4, "etoile"), (-0.10, 1.50, 0.36, 0.30, "#FFE08A", -5, "ballon"), (0.36, 1.44, 0.40, 0.44, "#FFC2D0", 3, "patin"), (-0.54, 1.02, 0.36, 0.30, "#BFE6F2", -4, "ligne"), (-0.12, 1.04, 0.34, 0.42, "#E3D4FF", 5, "lune"), (0.33, 1.00, 0.44, 0.28, "#CDEFC4", -3, "ligne"), (0.62, 1.24, 0.17, 0.20, "#FFF6E3", 8, "")]
    for x, y, w, h, c, a, quoi in AFF:
        G = T(x, y, 0.050) @ Rz(a); ms.append(plat(w, h, G, H(c))); ms.append(Sp(0.018, 0.018, 0.018, 0, 0, 0, 0, CORAIL, 8, 6)); ms[-1].transform(G @ T(0, h * 0.40, 0.012))
        if quoi == "etoile": ms.append(St(0.100, 0, 0, 0, 0, GOLD, 0.012, M=G @ T(0, 0.04, 0.008)))
        elif quoi == "lune":
            a_ = np.linspace(-2.05, 2.05, 15); e = np.array([(cos(t) * 0.092, sin(t) * 0.092, 0) for t in a_]); i_ = np.array([(cos(t * 0.94) * 0.072 + 0.040, sin(t) * 0.080, 0) for t in a_]); i_[0], i_[-1] = e[0], e[-1]; e *= [-1, 1, 1]; i_ *= [-1, 1, 1]
            m = Mesh(np.vstack([e, i_]), [t for k in range(14) for t in ((k, k + 1, 15 + k), (k + 1, 16 + k, 15 + k))]); m.n[:] = (0, 0, 1); q = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]])[:, 2] < 0; m.f[q] = m.f[q][:, ::-1]; m.c[:, :3] = LILAS; m.mat = "objet"; ms.append(z2(m.transform(G @ T(0.012, 0.05, 0.006))))
        elif quoi == "ballon":
            for k, cc in ((-1, CORAIL), (0, CIEL), (1, MENTHE)): ms.append(Sp(0.040, 0.048, 0.010, 0, 0, 0, 0, cc, 12, 6)); ms[-1].transform(G @ T(k * 0.075, 0.045 - 0.02 * abs(k), 0.008))
        elif quoi == "patin": ms += tr(patin(0.34, False), G @ T(-0.015, -0.055, 0.008) @ S(1, 1, 0.10))
        for k in range(3 if quoi == "ligne" else 2):
            yy = (h * 0.20 - 0.065 * k) if quoi == "ligne" else (-h * 0.24 - 0.048 * k); ms.append(plat(w * (0.66 - 0.14 * (k % 2)), 0.018, G @ T(0, yy, 0.0055), H("#9A93B8")))
    # guirlande de petites lampes
    for s in (1,):
        P = [(x, 1.90 - 0.085 * (1 - ((x * 2.0) % 0.92 / 0.46 - 1) ** 2), 0.125) for x in np.linspace(-0.84, 0.84, 33)]; ms.append(Tu(P, 0.007, 0, DARK, 4))
        for k in range(1, 32, 3): x, y, z = P[k]; ms.append(Sp(0.027, 0.034, 0.027, x, y - 0.032, z, 0, [H("#FFE08A"), H("#FFB0C4"), H("#A9E4F2"), H("#C8F0B4")][k % 4], 8, 6, glow=1.0))
    # au pied, deux touffes de fleurs
    for s in (-1, 1): ms += M_.foliage(s * 0.70, 0.02, 0.10, 0.26, 6, 0)
    return ms


def arche(R, y0, z=0.0, n=30): return [(-R, 0.06, z), (-R, y0 * 0.5, z)] + [(-cos(a) * R, y0 + sin(a) * R, z) for a in np.linspace(0, PI, n)] + [(R, y0 * 0.5, z), (R, 0.06, z)]


def portail_rollers():
    ms = [La([(0, 0), (1.80, 0), (1.80, 0.05), (1.72, 0.10), (0, 0.10)], 0, 0, 0, 0, H("#E9E2F6"), 44, rz=0.52), La([(0, 0), (1.52, 0), (1.52, 0.012), (0, 0.012)], 0, 0.10, 0, 2, None, 40, rz=0.48)]
    for R, zone, d in ((1.50, 1, 0.0), (1.355, 3, 0.012), (1.21, 2, 0.0)): ms.append(Tu(arche(R, 1.30, d, 22), 0.080, zone, None, 8))
    # ampoules posees sur l'arc du milieu, devant et derriere
    P = np.array(arche(1.355, 1.30, 0, 60)[2:-2]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    for k, d in enumerate(np.arange(0.12, L[-1], 0.27)):
        x, y = np.interp(d, L, P[:, 0]), np.interp(d, L, P[:, 1])
        for s in (-1, 1): ms.append(Sp(0.040, 0.040, 0.030, x, y, s * 0.095, 0, [H("#FFF3C4"), H("#FFD0DE")][k % 2], 10, 7, glow=1.0))
    for s in (-1, 1):
        ms += [La([(0, 0), (0.30, 0), (0.30, 0.10), (0.24, 0.17), (0, 0.17)], s * 1.355, 0.06, 0, 0, WHITE, 20), St(0.12, s * 1.355, 0.30, 0.10, 0, GOLD, 0.05), St(0.12, s * 1.355, 0.30, -0.10, 0, GOLD, 0.05)]
        # un drapeau a damier de chaque cote
        ms.append(Tu([(s * 1.72, 0.05, 0), (s * 1.78, 1.55, 0)], 0.020, 0, METAL, 8)); ms.append(Sp(0.036, 0.036, 0.036, s * 1.782, 1.57, 0, 0, GOLD, 10, 7))
        for i in range(5):
            for j in range(4): ms.append(plat(0.092, 0.080, T(s * (1.835 + 0.092 * i), 1.22 + 0.080 * j + 0.018 * sin(i * 1.1), 0.016 * sin(i * 1.3)) @ Ry(-14 * cos(i * 1.3)), WHITE if (i + j) % 2 else DARK, True))
    # tout en haut, une etoile ; sur l'arc, trois medaillons : un patin, un volant, une moto
    ms += [St(0.40, 0, 3.02, 0, 0, GOLD, 0.16), St(0.22, 0, 3.02, 0.10, 0, H("#FFF3C4"), 0.03, glow=0.8), St(0.22, 0, 3.02, -0.10, 0, H("#FFF3C4"), 0.03, glow=0.8)]
    for a, z_, quoi in ((142, 3, "patin"), (90, 1, "volant"), (38, 2, "guidon")):
        x, y = cos(np.radians(a)) * 1.40, 1.30 + sin(np.radians(a)) * 1.40; y -= 0.02 if a == 90 else 0.0
        ms += [Cy(0.335, 0.335, 0.20, 0, 0, 0, 0, WHITE, 28, M=T(x, y, 0) @ Rx(90) @ T(0, -0.10, 0), b=0.03), Cy(0.275, 0.275, 0.232, 0, 0, 0, z_, None, 26, M=T(x, y, 0) @ Rx(90) @ T(0, -0.116, 0), b=0.01)]
        for s_ in (-1, 1): ms += tr(embleme(quoi), T(x, y, s_ * 0.118) @ (np.eye(4) if s_ > 0 else Ry(180)))
    return ms


def embleme(quoi):
    """Un petit relief blanc, de face, pour les medaillons et les fleches : un patin, un volant ou une moto. Haut d'environ 34 cm."""
    if quoi == "patin": return tr(patin(0.50, False), T(-0.015, -0.13, 0.010) @ S(1, 1, 0.16))
    if quoi == "volant":
        ms = [Tu([(cos(t) * 0.155, sin(t) * 0.155, 0.012) for t in np.linspace(0, 2 * PI, 27)], 0.027, 0, WHITE, 7), Sp(0.050, 0.050, 0.026, 0, 0, 0.012, 0, WHITE, 12, 7)]
        return ms + [Tu([(0, 0, 0.012), (cos(np.radians(t)) * 0.15, sin(np.radians(t)) * 0.15, 0.012)], 0.022, 0, WHITE, 6) for t in (180, 0, 270)]
    ms = [Tu([(x + cos(t) * 0.072, -0.075 + sin(t) * 0.072, 0.012) for t in np.linspace(0, 2 * PI, 19)], 0.020, 0, WHITE, 6) for x in (-0.115, 0.115)]
    return ms + [Tu([(-0.115, -0.075, 0.012), (-0.035, 0.0, 0.012), (0.055, 0.005, 0.012), (0.085, 0.085, 0.012)], 0.026, 0, WHITE, 6), Tu([(0.115, -0.075, 0.012), (0.085, 0.085, 0.012), (0.045, 0.110, 0.012)], 0.018, 0, WHITE, 6), Tu([(-0.150, 0.055, 0.012), (-0.02, 0.025, 0.012)], 0.026, 0, WHITE, 6)]


def poteau_circuits():
    """Au bord de chaque place : trois fleches, une par course. C'est la que l'on change de piste."""
    ms = [La([(0, 0), (0.24, 0), (0.24, 0.05), (0.17, 0.13), (0, 0.13)], 0, 0, 0, 0, STONE, 16), Cy(0.055, 0.047, 2.05, 0, 0.10, 0, 0, WHITE, 12), Sp(0.085, 0.085, 0.085, 0, 2.20, 0, 0, GOLD, 12, 9)]
    for k, (y, a, c, quoi) in enumerate(((1.78, -16, "#8F7BE0", "patin"), (1.36, 14, "#F2564E", "volant"), (0.94, -8, "#3FA38E", "guidon"))):
        s_ = 1 if k % 2 == 0 else -1; p = [(-0.40, -0.175), (0.36, -0.175), (0.56, 0.0), (0.36, 0.175), (-0.40, 0.175)]; p = [(x * s_, yy) for x, yy in p]; G = T(0, y, 0) @ Ry(a)
        ms += tr([Ex(p[:: s_], 0.075, 0, 0, 0, 0, H(c), bevel=0.014), Ex([(x * 0.93 - 0.004 * s_, yy * 0.84) for x, yy in p][:: s_], 0.090, 0, 0, 0, 0, mixc(H(c), WHITE, np.array([0.16]))[0], bevel=0.006)], G @ T(0.03 * s_, 0, 0))
        for f in (-1, 1): ms += tr(embleme(quoi), G @ T(0.03 * s_, 0, 0) @ (np.eye(4) if f > 0 else Ry(180)) @ T(-0.02 * s_ * f, 0.0, 0.046) @ S(0.86, 0.86, 1.0))
    return ms


def portail_voile():
    """La nappe de lumiere, tendue dans l'arche : UV de -1 a 1 en largeur, de 0 (sol) a 1 (haut)."""
    p = np.array([(-1.15, 0.11), (1.15, 0.11)] + [(cos(a) * 1.15, 1.30 + sin(a) * 1.15) for a in np.linspace(0, PI, 28)], float); n = len(p); v = np.vstack([np.c_[p, np.zeros(n)], [[0, 1.15, 0]]]); f = [[n, i, (i + 1) % n] for i in range(n)]
    m = Mesh(v, f, uv=np.c_[v[:, 0] / 1.15, (v[:, 1] - 0.11) / 2.34]); m.recompute_normals(); m.mat = "voile"; return m


def coupe_rollers(k):
    c = [H("#D08A5C"), H("#C9CEDA"), GOLD][k]; h = 0.30 + 0.05 * k
    ms = [Cy(0.17, 0.15, 0.10, 0, 0, 0, 2, None, 18), B(0.16, 0.05, 0.012, 0, 0.025, 0.158, 0, c, 0.004), La([(0, 0), (0.055, 0), (0.035, 0.07), (0.030, 0.12), (0.10, 0.17), (0.155, 0.23), (0.17, h + 0.10), (0.155, h + 0.10), (0.13, 0.25), (0, 0.20)], 0, 0.10, 0, 0, c, 20)]
    for s in (-1, 1): ms.append(Tu([(s * 0.150, 0.10 + h + 0.04, 0), (s * 0.235, 0.10 + h, 0), (s * 0.215, 0.10 + h - 0.10, 0), (s * 0.120, 0.10 + h - 0.12, 0)], 0.014, 0, c, 6))
    return ms + tr(patin(0.52), T(-0.01, 0.10 + h + 0.03, 0)) + [St(0.045, 0, 0.36, 0.145 + 0.012 * k, 0, WHITE, 0.012)]


POSES = {
    "panneau_fetes": (panneau_fetes, "Panneau des événements", "m", V1, "Tout ce qui se fête, avec l'heure. On ne rate plus rien.", F(boite=[0.95, 0.20], action="evenements", lum=[0, 1.75, 0.35, 0.7, 3.2, "#ffe6b0"])),
    "portail_rollers": (portail_rollers, "Portail du circuit", "m", VJ, "De l'autre côté, ça roule. En rollers, en voiture ou à moto.", F(boite=[1.72, 0.34], action="portail", voile=["portail_voile", 0, 0, 0], lum=[0, 1.4, 0.4, 1.0, 5.0, "#d9b8ff"])),
}
for k_, (n_, g_, d_) in enumerate((("Coupe de bronze des rollers", "f", "Troisième marche, premier sourire."), ("Coupe d'argent des rollers", "f", "Elle sent encore le caoutchouc chaud."), ("Coupe d'or des rollers", "f", "Pirouette l'astique en cachette, la nuit."))):
    POSES["coupe_rollers_%d" % (k_ + 1)] = ((lambda k: lambda: coupe_rollers(k))(k_), n_, g_, V1, d_, F(rond=True, rayon=0.17, lieu="partout"))


def faire_poses():
    p = os.path.join(DATA, "meubles.json"); base = json.load(open(p)); ms = {}
    for k, (iid, (fn, nom, gen, var, desc, ex)) in enumerate(POSES.items()):
        semer(4100 + k); m = finish(fn()); ms[iid] = m; t, h = measure(m)
        d = dict(nom=nom, genre=gen, cat="deco", lieu="dehors", style="", glb="aventures", taille=t, h=h, prix=0, niv=1, recette={}, var=var, desc=desc, exclu=True); d.update(ex); base["objets"][iid] = d
    ms["portail_voile"] = portail_voile(); ms["poteau_circuits"] = finish(poteau_circuits())
    print("poses", save_static(os.path.join(OUT, "meubles_aventures.glb"), ms)); json.dump(base, open(p, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["poses", "piste", "cage"]
    if "poses" in quoi: faire_poses()
    if "piste" in quoi:
        from aventures_piste import faire_piste; faire_piste()
    if "cage" in quoi:
        from aventures_cage import faire_cage; faire_cage()
