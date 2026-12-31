"""Ce que l'on ramasse sur l'ile du Volcan et sur l'ile du Grand Froid, ce que l'on en fabrique, les trophees des deux donjons, les reliques cachees,
et les fiches des familiers (dragon de feu, yeti) et de leurs couleurs.

python3 tools/art/cimes_objets.py [sac] [meubles] [fiches]      (sans rien : tout)
Sorties : assets/models/cimes_sac.glb, meubles_cimes.glb, et les fiches (objets, meubles, compagnons).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, mfinish, cfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD, WOOD, WOOD_D, STONE, STONE_D  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static, sdf_mesh, sd_ellipsoid, sd_capsule, smin, smax, grid_faces, Mesh  # noqa: E402
from meubles import z2, mixc  # noqa: E402
from nouveautes import ring  # noqa: E402

BRAISE, OR_, LAVE, SUIE, BASALTE = H("#FF8A3A"), H("#FFC75A"), H("#FF5A2A"), H("#2C2535"), H("#4A4052")
GLACE, GIVRE, NEIGE, BLEU = H("#8FD4F2"), H("#DDF4FF"), H("#F6FBFF"), H("#4F8FD0")
F_ = lambda c: np.asarray(c, float)[:3]


def degrade(m, bas, haut, y0, y1, p=1.0):
    k = np.clip((m.v[:, 1:2] - y0) / max(y1 - y0, 1e-5), 0, 1) ** p; m.c[:, :3] = mixc(F_(bas), F_(haut), k); return m


def eclat(h, r, x, z, a, b, bas, haut, n=6, glow=0.0, tourne=0.0, y=0.0):
    """Un cristal a pans, pointu, penche de (a, b)."""
    m = La([(0, 0), (r * 0.86, 0), (r, h * 0.62), (r * 0.36, h * 0.93), (0.001, h)], 0, 0, 0, 0, WHITE, n, glow=glow); degrade(m, bas, haut, 0, h); m.transform(T(x, y, z) @ Ry(tourne) @ Rz(-a) @ Rx(b)); return m


def caillou(r, x, y, z, c, seed=1, zone=0, tris=220, plat=0.8, glow=0.0):
    R = np.random.default_rng(seed); D = R.normal(size=(7, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; q = R.uniform(0.74, 0.96, 7) * r
    def fn(p):
        o = p - np.array([x, y, z], np.float32); d = sd_ellipsoid(o, (0, 0, 0), (r, r * plat, r))
        for a, k in zip(D, q): d = smax(d, o @ a.astype(np.float32) - np.float32(k * 0.92), r * 0.10)
        return d
    m = sdf_mesh(fn, (x - r * 1.2, y - r * 1.2, z - r * 1.2), (x + r * 1.2, y + r * 1.2, z + r * 1.2), r / 11, tris, "objet", c if c is not None else (1, 1, 1), ao=0.05); return z2(m, zone, glow) if glow else z2(m, zone)


def fentes(r, x, y, z, n, seed, c=BRAISE, e=0.0075, plat=0.8, glow=1.0):
    """Des fentes qui luisent, a la surface d'un caillou."""
    R = np.random.default_rng(seed); out = []
    for _ in range(n):
        a, b = R.uniform(0, 2 * PI), R.uniform(-0.1, 1.1); L = []
        for _ in range(5): L.append((x + cos(a) * cos(b) * r * 0.965, y + sin(b) * r * plat * 0.965, z + sin(a) * cos(b) * r * 0.965)); a += R.uniform(-0.42, 0.42); b += R.uniform(-0.40, 0.18)
        out.append(Tu(L, [e * 0.5, e, e * 0.4], 0, c, 5, n=9, glow=glow))
    return out


# --------------------------------------------------------------------------- dans le sac : le volcan
def obsidienne():
    """Un eclat de verre noir. On s'y voit, en un peu plus mysterieux."""
    ms = [caillou(0.060, 0, 0.026, 0, SUIE, 3, plat=0.5)]
    for h, r, x, z, a, b, t in ((0.200, 0.046, 0.0, 0.0, 4, -6, 10), (0.140, 0.036, 0.058, 0.014, 28, -8, 40), (0.150, 0.036, -0.054, 0.010, -24, 6, 80), (0.100, 0.030, 0.012, 0.058, 8, 30, 20)): ms.append(eclat(h, r, x, z, a, b, SUIE, H("#7A64A8"), 5, 0.0, t))
    return ms + [B(0.007, 0.090, 0.004, 0.014, 0.060, 0.043, 0, H("#D9C6FF"), 0.001, glow=0.35, M=None), Sp(0.012, 0.016, 0.005, -0.050, 0.100, 0.038, 0, H("#C6B4F2"), 8, 5, glow=0.3)]


def pierre_feu():
    """Une pierre qui a garde le feu dedans. Elle est tiede, meme la nuit."""
    r, y = 0.098, 0.078; return [caillou(r, 0, y, 0, H("#4B3A46"), 8, tris=420)] + fentes(r, 0, y, 0, 8, 4) + [caillou(0.034, 0.105, 0.024, 0.030, H("#5A4652"), 5, tris=120)] + fentes(0.034, 0.105, 0.024, 0.030, 3, 9, e=0.0050)


def fleur_braise():
    """Elle pousse dans la cendre, et ses petales sont des flammes."""
    ms = [Tu([(0, 0, 0), (0.012, 0.075, 0.004), (0, 0.150, 0)], [0.0120, 0.0095, 0.0085], 0, H("#5A4038"), 7, n=9)]
    for k in range(3): a = k * 2.2 + 0.5; P = np.array([cos(a), 0, sin(a)]); ms.append(Sp(0.046, 0.007, 0.017, 0, 0, 0, 0, H("#7F5A44"), 11, 6).transform(T(*(P * 0.042 + [0, 0.040 + 0.012 * k, 0])) @ Ry(-np.degrees(a)) @ Rz(26)))
    for q, n, L, w, y, c0, c1, op in ((0, 7, 0.088, 0.030, 0.150, H("#F0402E"), H("#FFB03A"), 34), (0.45, 6, 0.070, 0.024, 0.158, H("#FF7A2E"), H("#FFE07A"), 60)):
        for k in range(n):
            a = 2 * PI * k / n + q; f = Ex([(0, 0), (w * 0.62, L * 0.26), (w * 0.52, L * 0.60), (0.004, L), (-w * 0.40, L * 0.66), (-w * 0.62, L * 0.26)], 0.006, 0, 0, 0, 0, WHITE, 0.0018, glow=0.55); degrade(f, c0, c1, 0, L); f.transform(T(cos(a) * 0.010, y, sin(a) * 0.010) @ Ry(90 - np.degrees(a)) @ Rx(90 - op)); ms.append(f)
    return ms + [Sp(0.019, 0.015, 0.019, 0, 0.168, 0, 0, H("#FFF0A8"), 12, 8, glow=1.0)] + [Sp(0.0045, 0.0045, 0.0045, cos(a) * 0.024, 0.186 + 0.006 * (k % 2), sin(a) * 0.024, 0, OR_, 6, 4, glow=1.0) for k, a in enumerate(np.linspace(0, 2 * PI, 7)[:-1])]


def opale_feu():
    """Un oeuf de lumiere, dans son nid de roche."""
    ms = [La([(0, 0), (0.100, 0), (0.112, 0.022), (0.096, 0.052), (0.066, 0.058), (0.040, 0.036), (0, 0.030)], 0, 0, 0, 0, H("#4B3A46"), 13, rz=0.86)] + [caillou(0.030, cos(a) * 0.092, 0.020, sin(a) * 0.080, H("#3D3142"), k + 2, tris=90) for k, a in enumerate(np.linspace(0.3, 2 * PI + 0.3, 7)[:-1])]
    g = Sp(0.062, 0.078, 0.062, 0, 0.102, 0, 0, WHITE, 26, 18, glow=0.55); v = g.v; t = 0.5 + 0.5 * np.sin(v[:, 0] * 62 + 2.2 * np.sin(v[:, 1] * 40) + v[:, 2] * 38); u = 0.5 + 0.5 * np.sin(v[:, 1] * 74 + 1.7 * np.sin(v[:, 2] * 52)); c = mixc(F_(H("#FF6A3A")), F_(H("#FFD76A")), t[:, None]); c = mixc(c, F_(H("#7FE0C8")), (np.clip(u - 0.62, 0, 1) * 1.9)[:, None]); g.c[:, :3] = np.clip(c, 0, 1); ms.append(g)
    return ms + [Sp(0.015, 0.022, 0.007, -0.024, 0.132, 0.050, 0, WHITE, 9, 6, glow=0.6)]


# --------------------------------------------------------------------------- dans le sac : le grand froid
def glace_bleue():
    """De la glace si vieille qu'elle est devenue bleue."""
    ms = [Sp(0.090, 0.020, 0.074, 0, 0.012, 0, 0, NEIGE, 15, 7)]
    for h, r, x, z, a, b, t in ((0.190, 0.044, 0.0, -0.004, 3, 4, 12), (0.130, 0.034, 0.060, 0.012, 24, -6, 50), (0.150, 0.036, -0.056, 0.006, -20, 6, 30), (0.095, 0.028, 0.018, 0.058, 8, 26, 8), (0.080, 0.024, -0.026, 0.056, -14, 22, 60)): ms.append(eclat(h, r, x, z, a, b, BLEU, GIVRE, 6, 0.30, t, 0.010))
    return ms


def fleur_givre():
    """Une fleur qui n'ouvre que lorsqu'il gele."""
    ms = [Tu([(0, 0, 0), (-0.010, 0.080, 0.004), (0, 0.150, 0)], [0.0110, 0.0090, 0.0080], 0, H("#7FB8C9"), 7, n=9)] + [Sp(0.044, 0.007, 0.016, 0, 0, 0, 0, H("#A8DCE6"), 11, 6).transform(T(cos(a) * 0.040, 0.044 + 0.014 * k, sin(a) * 0.040) @ Ry(-np.degrees(a)) @ Rz(24)) for k, a in enumerate((0.6, 2.9, 4.8))]
    for k in range(6):
        a = k * PI / 3; L = 0.084; M = T(0, 0.152, 0) @ Ry(90 - np.degrees(a)) @ Rx(58); f = Ex([(0, 0), (0.019, L * 0.36), (0.010, L * 0.52), (0.017, L * 0.70), (0, L), (-0.017, L * 0.70), (-0.010, L * 0.52), (-0.019, L * 0.36)], 0.0065, 0, 0, 0, 0, WHITE, 0.0018, glow=0.30); degrade(f, H("#7FC0F0"), WHITE, 0, L); f.transform(M); ms.append(f)
        g = Ex([(0, 0), (0.012, 0.024), (0, 0.050), (-0.012, 0.024)], 0.005, 0, 0, 0, 0, H("#BFA8F2"), 0.0015, glow=0.30); g.transform(T(0, 0.160, 0) @ Ry(90 - np.degrees(a + PI / 6)) @ Rx(32)); ms.append(g)
    return ms + [Sp(0.016, 0.013, 0.016, 0, 0.170, 0, 0, H("#FFF3C4"), 12, 8, glow=0.8)]


def plume_neige():
    """Une plume de harfang. Elle tombe si doucement qu'on a le temps de faire un voeu."""
    n = 15; V, C = [], []
    for i in range(n):
        t = i / (n - 1); w = 0.052 * np.sin(PI * min(1, 0.10 + t * 0.92)) ** 0.75 * (1 - 0.30 * t); x0 = 0.050 * np.sin(t * 1.5); z0 = 0.150 - 0.300 * t; y0 = 0.018 + 0.055 * t ** 1.6
        for j, u in enumerate((-1, -0.5, 0, 0.5, 1)): V.append((x0 + u * w, y0 + 0.012 * (1 - u * u), z0 - 0.030 * abs(u) + 0.006 * ((i + (u > 0)) % 2) * abs(u))); C.append((t, abs(u)))
    m = Mesh(np.array(V), grid_faces(n, 5)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    C = np.array(C); c = mixc(F_(WHITE), F_(H("#BFD9F2")), np.clip(C[:, 1:2] * 0.75, 0, 1)); taches = (np.sin(C[:, 0] * 34) > 0.55) & (C[:, 1] > 0.2) & (C[:, 0] > 0.25); c[taches] = F_(H("#7F93B8")); m.c[:, :3] = c; d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.v[:, 1] -= 0.004; d.c[:, :3] *= 0.86
    return [z2(m), z2(d), Tu([(0, 0.022, 0.195), (0.004, 0.026, 0.120), (0.030, 0.040, 0.0), (0.050, 0.075, -0.140)], [0.0055, 0.0050, 0.0040, 0.0018], 0, H("#E9E1D2"), 6, n=16)]


def perle_givre():
    """Une bille de givre : il neige dedans, toute l'annee."""
    ms = [La([(0, 0), (0.070, 0), (0.078, 0.014), (0.052, 0.030), (0.046, 0.044), (0, 0.046)], 0, 0, 0, 0, H("#9FC4E8"), 22)] + [eclat(0.055, 0.015, cos(a) * 0.060, sin(a) * 0.060, cos(a) * 26, -sin(a) * 26, BLEU, GIVRE, 5, 0.25, k * 30, 0.012) for k, a in enumerate(np.linspace(0, 2 * PI, 7)[:-1])]
    g = Sp(0.064, 0.064, 0.064, 0, 0.102, 0, 0, WHITE, 26, 18, glow=0.42); degrade(g, H("#7FB4F0"), H("#F4F0FF"), 0.045, 0.160); ms.append(g)
    for a, b, r in ((0.2, 0.2, 0.014), (1.3, -0.2, 0.010), (-1.0, 0.5, 0.011), (2.5, 0.3, 0.013), (-2.3, -0.1, 0.010), (3.6, 0.7, 0.009)): ms.append(St(r, 0, 0, 0, 0, WHITE, 0.004, M=T(sin(a) * cos(b) * 0.063, 0.102 + sin(b) * 0.063, cos(a) * cos(b) * 0.063) @ Ry(np.degrees(a)) @ Rx(-np.degrees(b)), glow=0.9))
    return ms


SAC = {
    "obsidienne": (obsidienne, "Obsidienne", "f", "matiere", 80, "Du verre noir, soufflé par un volcan qui n'a jamais pris de cours.", {}),
    "pierre_feu": (pierre_feu, "Pierre de feu", "f", "matiere", 95, "Elle a gardé la chaleur pour plus tard. C'est peut-être maintenant.", {}),
    "fleur_braise": (fleur_braise, "Fleur de braise", "f", "matiere", 70, "Ne la mets pas dans l'eau. Elle le prendrait très mal.", {}),
    "opale_feu": (opale_feu, "Opale de feu", "f", "plage", 240, "Un coucher de soleil, format poche.", {}),
    "glace_bleue": (glace_bleue, "Glace bleue", "f", "matiere", 80, "Elle a mille ans, et elle n'a toujours pas fondu. Quel caractère.", {}),
    "fleur_givre": (fleur_givre, "Fleur de givre", "f", "matiere", 70, "Elle s'ouvre quand il gèle. Le reste du temps, elle boude.", {}),
    "plume_neige": (plume_neige, "Plume de harfang", "f", "matiere", 90, "Elle tombe si lentement qu'on a le temps de faire un vœu.", {}),
    "perle_givre": (perle_givre, "Perle de givre", "f", "plage", 240, "Il neige dedans toute l'année. Personne n'a pensé à dégager.", {}),
}


# --------------------------------------------------------------------------- a fabriquer : le volcan
def colonne(r, h, x, z, zone=2, c=None, tourne=0.0, haut=None):
    m = Cy(r, r * 0.985, h, x, 0, z, zone, c, 6, M=None); a = np.radians(tourne); p = m.v - [x, 0, z]; m.v = (np.stack([p[:, 0] * cos(a) + p[:, 2] * sin(a), p[:, 1], -p[:, 0] * sin(a) + p[:, 2] * cos(a)], 1) + [x, 0, z]).astype(np.float32); return m


def lampe_lave():
    """Des bulles qui montent, qui hesitent, et qui redescendent."""
    ms = [La([(0, 0), (0.135, 0), (0.142, 0.020), (0.090, 0.120), (0.082, 0.150), (0, 0.150)], 0, 0, 0, 2, None, 26), La([(0.084, 0.0), (0.098, 0.012), (0.088, 0.026)], 0, 0.140, 0, 3, None, 26), La([(0.052, 0), (0.064, 0.010), (0.058, 0.060), (0.020, 0.090), (0, 0.092)], 0, 0.560, 0, 2, None, 22), La([(0.056, 0.0), (0.068, 0.010), (0.058, 0.022)], 0, 0.552, 0, 3, None, 22)]
    v = La([(0.080, 0), (0.094, 0.100), (0.092, 0.200), (0.074, 0.320), (0.052, 0.400)], 0, 0.158, 0, 0, H("#FFE6C4"), 26, glow=0.55); degrade(v, H("#FFB25A"), H("#FFE9CF"), 0.16, 0.56); ms.append(v)
    for a, y, r, k in ((0.3, 0.225, 0.040, 1.25), (2.2, 0.300, 0.032, 1.0), (4.0, 0.260, 0.026, 1.0), (1.2, 0.390, 0.029, 1.1), (3.3, 0.420, 0.022, 1.0), (5.2, 0.350, 0.024, 1.0), (0.0, 0.480, 0.020, 1.0)): R_ = np.interp(y, [0.158, 0.258, 0.358, 0.478, 0.558], [0.080, 0.094, 0.092, 0.074, 0.052]); ms.append(Sp(r, r * k, r * 0.62, 0, 0, 0, 1, None, 13, 9, glow=0.9).transform(T(cos(a) * (R_ - r * 0.36), y, sin(a) * (R_ - r * 0.36)) @ Ry(90 - np.degrees(a))))
    return ms


def fauteuil_basalte():
    """Des colonnes de basalte, un coussin de braise. Etonnamment confortable."""
    ms = []; R = np.random.default_rng(6)
    for i, x in enumerate((-0.30, -0.15, 0.0, 0.15, 0.30)): h = 0.86 - 0.62 * abs(x) + R.uniform(-0.03, 0.04); ms.append(colonne(0.094, h, x, -0.235 + 0.10 * abs(x), 2, None, 30)); ms.append(colonne(0.080, 0.018, x, -0.235 + 0.10 * abs(x), 3, None, 30).transform(T(0, h - 0.004, 0)))
    for s in (1, -1):
        for z, h in ((-0.085, 0.50), (0.070, 0.42), (0.215, 0.33)): ms.append(colonne(0.090, h + R.uniform(-0.02, 0.02), s * 0.355, z, 2, None, 30))
    for x in (-0.20, 0.0, 0.20): ms += [colonne(0.118, 0.20, x, 0.170, 2, None, 0), colonne(0.118, 0.20, x, 0.0, 2, None, 0)]
    return ms + [B(0.52, 0.130, 0.46, 0, 0.195, 0.045, 1, None, 0.060, 4), B(0.46, 0.34, 0.110, 0, 0.36, -0.130, 1, None, 0.052, 4, M=None), Sp(0.024, 0.012, 0.024, 0, 0.327, 0.05, 3, None, 11, 7, glow=0.6)] + [Tu([(s * 0.25, 0.205, 0.255), (s * 0.12, 0.196, 0.284), (0, 0.206, 0.290)], [0.010, 0.012, 0.008], 0, BRAISE, 6, n=9, glow=0.9) for s in (1, -1)]


def table_obsidienne():
    """Un plateau de verre noir, une veine de lave au milieu."""
    r = np.random.default_rng(3); a = np.linspace(0, 2 * PI, 10)[:-1]; P = [(cos(q) * 0.47 * k, sin(q) * 0.44 * k) for q, k in zip(a, r.uniform(0.92, 1.05, 9))]
    ms = [Ex(P, 0.055, 0, 0, 0, 1, None, 0.014, M=T(0, 0.425, 0) @ Rx(-90) @ T(0, 0, 0))]
    ms += [Tu([(-0.36, 0.4835, 0.05), (-0.18, 0.4835, -0.05), (0.0, 0.4835, 0.03), (0.16, 0.4835, -0.02), (0.37, 0.4835, 0.08)], [0.006, 0.011, 0.013, 0.010, 0.005], 3, None, 6, n=22, glow=0.95), Tu([(0.0, 0.4835, 0.03), (0.06, 0.4835, 0.16), (0.02, 0.4835, 0.30)], [0.010, 0.008, 0.004], 3, None, 6, n=12, glow=0.95)]
    for x, z, h, t in ((-0.12, -0.09, 0.41, 10), (0.10, -0.10, 0.42, 34), (0.0, 0.10, 0.42, 22), (0.17, 0.05, 0.24, 5), (-0.17, 0.07, 0.19, 50)): ms.append(colonne(0.092, h, x, z, 2, None, t))
    return ms


def cheminee_volcan():
    """Un petit volcan domestique. Il ne se met en colere que le dimanche soir."""
    R = np.random.default_rng(5)
    def fn(p):
        q = np.sqrt((p[:, 0] / 1.0) ** 2 + (p[:, 2] / 0.72) ** 2); prof = np.interp(p[:, 1], [0, 0.30, 0.75, 1.05, 1.22], [0.62, 0.52, 0.34, 0.235, 0.215]).astype(np.float32); d = (q - prof) * 0.72; d = smax(d, p[:, 1] - np.float32(1.20), 0.05); d = smax(d, -p[:, 1], 0.01); d = smax(d, -(p[:, 2] + np.float32(0.27)), 0.03)
        a = np.arctan2(p[:, 2], p[:, 0]); d = d + np.float32(0.018) * np.sin(a * 7 + p[:, 1] * 3).astype(np.float32)
        d = smax(d, -sd_ellipsoid(p, (0, 0.24, 0.44), (0.27, 0.27, 0.34)), 0.03); return smax(d, -sd_ellipsoid(p, (0, 1.26, 0), (0.150, 0.20, 0.110)), 0.03)
    m = sdf_mesh(fn, (-0.75, -0.02, -0.40), (0.75, 1.30, 0.60), 0.026, 2600, "objet", (1, 1, 1), ao=0.10); m = z2(m, 2); ms = [m]
    for a, h0, h1, w in ((1.75, 1.16, 0.62, 0.032), (1.25, 1.17, 0.74, 0.026), (2.35, 1.15, 0.50, 0.026), (0.55, 1.14, 0.60, 0.022)):
        P = []
        for t in np.linspace(0, 1, 6): y = h0 + (h1 - h0) * t; q = np.interp(y, [0, 0.30, 0.75, 1.05, 1.22], [0.62, 0.52, 0.34, 0.235, 0.215]) + 0.004; b = a + 0.12 * np.sin(t * 5 + a); P.append((cos(b) * q, y, sin(b) * q * 0.72))
        ms.append(Tu(P, [w * 0.7, w, w * 1.05, w * 0.7], 3, None, 7, n=18, glow=0.95))
    ms += [La([(0, 0), (0.140, 0), (0, 0.030)], 0, 1.10, 0, 3, None, 20, rz=0.72, glow=1.0), Tu([(cos(a) * 0.285, 0.245 + sin(a) * 0.275, 0.355 - 0.05 * sin(a)) for a in np.linspace(-0.35, PI + 0.35, 15)], 0.034, 1, None, 9, n=26)]
    for x, z, t in ((-0.07, 0.235, 12), (0.08, 0.250, -14)): ms.append(Cy(0.036, 0.036, 0.30, 0, -0.15, 0, 0, WOOD_D, 9).transform(T(x * 0.4, 0.075, z) @ Ry(t) @ Rz(90)))
    return ms + [caillou(0.070, x, 0.030, z, None, k + 1, 1, 90) for k, (x, z) in enumerate(((-0.40, 0.34), (0.42, 0.33), (-0.28, 0.44), (0.29, 0.44)))]


def torche_volcan():
    """Une grande torche de basalte. Le vent a essaye, et il a renonce."""
    ms = [colonne(0.150, 0.10, 0, 0, 2, None, 0), colonne(0.100, 0.92, 0, 0, 2, None, 30)] + [colonne(0.060, h, cos(a) * 0.110, sin(a) * 0.110, 2, None, 10) for a, h in ((0.5, 0.42), (2.6, 0.30), (4.4, 0.54))]
    ms += [La([(0.060, 0), (0.180, 0.110), (0.190, 0.150), (0.160, 0.150), (0.060, 0.060), (0, 0.055)], 0, 0.90, 0, 1, None, 22), La([(0, 0), (0.150, 0), (0, 0.035)], 0, 1.010, 0, 0, BRAISE, 18, glow=1.0)] + [Sp(0.022, 0.030, 0.012, cos(a) * 0.168, 0.985, sin(a) * 0.168, 3, None, 9, 6, glow=0.6).transform(T(0, 0, 0)) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    for k in range(3): a = k * 2.1 + 0.3; ms.append(Tu([(cos(a) * 0.101, 0.86, sin(a) * 0.101), (cos(a + 0.2) * 0.103, 0.62, sin(a + 0.2) * 0.103), (cos(a - 0.1) * 0.103, 0.40, sin(a - 0.1) * 0.103)], [0.011, 0.014, 0.004], 0, BRAISE, 6, n=9, glow=0.9))
    return ms


def statue_salamandre():
    """La gardienne du cratere, en pierre. La vraie est plus bavarde."""
    ms = [colonne(0.34, 0.16, 0, 0, 2, None, 0), colonne(0.28, 0.12, 0, 0, 2, None, 30).transform(T(0, 0.15, 0))]; y = 0.27
    def fn(p):
        d = sd_ellipsoid(p, (0, y + 0.30, -0.02), (0.150, 0.250, 0.140)); d = smin(d, sd_ellipsoid(p, (0, y + 0.62, 0.05), (0.180, 0.135, 0.160)), 0.07); d = smin(d, sd_ellipsoid(p, (0, y + 0.575, 0.160), (0.130, 0.062, 0.080)), 0.05)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.105 * s, y + 0.705, 0.090), (0.052, 0.050, 0.052)), 0.02); d = smin(d, sd_capsule(p, (0.130 * s, y + 0.42, 0.04), (0.090 * s, y + 0.27, 0.170), 0.044, 0.036), 0.03); d = smin(d, sd_ellipsoid(p, (0.140 * s, y + 0.09, 0.050), (0.085, 0.090, 0.120)), 0.04); d = smin(d, sd_ellipsoid(p, (0.150 * s, y + 0.030, 0.150), (0.060, 0.032, 0.070)), 0.02)
        for a, b, r0, r1 in (((0, y + 0.12, -0.12), (0.16, y + 0.06, -0.22), 0.075, 0.060), ((0.16, y + 0.06, -0.22), (0.27, y + 0.05, -0.06), 0.060, 0.045), ((0.27, y + 0.05, -0.06), (0.25, y + 0.05, 0.10), 0.045, 0.022)): d = smin(d, sd_capsule(p, a, b, r0, r1), 0.03)
        return d
    m = sdf_mesh(fn, (-0.32, y - 0.02, -0.32), (0.34, y + 0.82, 0.28), 0.0155, 3000, "objet", (1, 1, 1), ao=0.08); ms.append(z2(m, 1))
    for s in (1, -1): ms += [Sp(0.030, 0.034, 0.018, 0.112 * s, y + 0.715, 0.134, 0, OR_, 11, 8, glow=0.8)]
    ms += [Sp(0.062, 0.062, 0.062, 0, y + 0.285, 0.205, 3, None, 16, 11, glow=0.9)] + [Ex([(0, 0), (0.030, 0.050), (0, 0.130), (-0.030, 0.050)], 0.016, 0, 0, 0, 3, None, 0.004, M=T(0, yy, zz) @ Rx(-30 - 14 * k) @ Ry(90), glow=0.6) for k, (yy, zz) in enumerate(((y + 0.73, 0.030), (y + 0.68, -0.080), (y + 0.52, -0.130), (y + 0.36, -0.150)))]
    return ms + [Sp(r, r, r * 0.5, x, yy, zz, 3, None, 9, 6, glow=0.5) for x, yy, zz, r in ((0.10, y + 0.44, 0.085, 0.020), (-0.11, y + 0.36, 0.080, 0.024), (0.12, y + 0.26, 0.075, 0.018))]


def masque_fournaise():
    """Le casque de Sire Fournaise. On l'entend encore ronchonner quand on le bouge."""
    ms = [B(0.44, 0.11, 0.40, 0, 0, 0, 1, None, 0.050, 4)] + [Sp(0.024, 0.024, 0.024, x, 0.055, z, 3, None, 9, 6) for x in (-0.215, 0.215) for z in (-0.195, 0.195)]; y = 0.105
    ms += [La([(0.150, 0), (0.172, 0.040), (0.176, 0.160), (0.150, 0.260), (0.090, 0.330), (0, 0.352)], 0, y, 0, 2, None, 26), La([(0.176, 0), (0.190, 0.012), (0.176, 0.034)], 0, y + 0.02, 0, 3, None, 26), B(0.020, 0.030, 0.26, 0, y + 0.330, 0, 3, None, 0.008)]
    for x in (-0.066, 0.066): ms.append(Ex([(-0.040, 0.0), (0.040, -0.014), (0.034, 0.026), (-0.030, 0.038)] if x < 0 else [(-0.040, -0.014), (0.040, 0.0), (0.030, 0.038), (-0.034, 0.026)], 0.014, 0, 0, 0, 0, BRAISE, 0.003, M=T(x, y + 0.165, 0.162), glow=1.0))
    ms += [B(0.012, 0.070, 0.014, x, y + 0.052, 0.166 - 0.25 * x * x * 4, 0, BRAISE, 0.004, glow=1.0) for x in (-0.066, -0.033, 0.0, 0.033, 0.066)]
    for s in (1, -1): h = Tu([(s * 0.150, y + 0.235, 0.01), (s * 0.245, y + 0.270, 0.01), (s * 0.290, y + 0.390, 0.02), (s * 0.255, y + 0.480, 0.035)], [0.040, 0.034, 0.022, 0.004], 0, WHITE, 10, n=18); degrade(h, H("#4A3040"), BRAISE, y + 0.30, y + 0.50); ms.append(h)
    return ms


def relique_salamandre():
    """L'oeuf de la premiere salamandre. Il est encore chaud."""
    ms = [La([(0, 0), (0.215, 0), (0.235, 0.040), (0.190, 0.130), (0.150, 0.150), (0.090, 0.090), (0, 0.080)], 0, 0, 0, 2, None, 11)] + [colonne(0.050, h, cos(a) * 0.205, sin(a) * 0.205, 2, None, k * 20) for k, (a, h) in enumerate(((0.2, 0.24), (1.4, 0.18), (2.7, 0.30), (3.9, 0.20), (5.1, 0.26)))]
    g = Sp(0.140, 0.190, 0.140, 0, 0.300, 0, 1, None, 30, 20, glow=0.35); ms.append(g)
    for k in range(5): q = np.linspace(0, 2 * PI, 25); y = 0.165 + 0.070 * k; R_ = 0.140 * np.sqrt(max(0.02, 1 - ((y - 0.300) / 0.190) ** 2)) + 0.002; ms.append(Tu([(cos(a) * R_, y + 0.014 * np.sin(a * 5 + k), sin(a) * R_) for a in q], 0.0085, 3, None, 6, caps=False, glow=0.95))
    return ms + [Ex([(0, 0), (0.026, 0.040), (0, 0.105), (-0.026, 0.040)], 0.014, 0, 0, 0, 3, None, 0.004, M=T(cos(a) * 0.050, 0.462, sin(a) * 0.050) @ Ry(90 - np.degrees(a)) @ Rx(26), glow=0.9) for a in np.linspace(0, 2 * PI, 6)[:-1]]


# --------------------------------------------------------------------------- a fabriquer : le grand froid
def lampe_aurore():
    """Un morceau d'aurore boreale, coince dans trois cristaux."""
    ms = [La([(0, 0), (0.150, 0), (0.156, 0.018), (0.120, 0.040), (0, 0.046)], 0, 0, 0, 2, None, 24)] + [Sp(0.052, 0.028, 0.046, cos(a) * 0.110, 0.040, sin(a) * 0.110, 0, NEIGE, 11, 6) for a in np.linspace(0, 2 * PI, 8)[:-1]]
    for h, r, x, z, a, b, t in ((0.360, 0.060, 0.0, -0.010, 2, 3, 12), (0.250, 0.046, 0.072, 0.014, 17, -4, 40), (0.270, 0.046, -0.070, 0.004, -15, 5, 70)): m = eclat(h, r, x, z, a, b, WHITE, WHITE, 6, 0.60, t, 0.030); m.uv2[:, 0] = 1; m.c[:, :3] = mixc(np.array([0.80, 0.86, 0.95]), np.ones(3), np.clip(m.v[:, 1:2] / 0.36, 0, 1)); ms.append(m)
    for k, (R0, y0, dy, w, z) in enumerate(((0.150, 0.170, 0.12, 0.052, 3), (0.128, 0.300, 0.10, 0.042, 0))):                 # deux rubans d'aurore autour
        A = np.linspace(0, 2 * PI * 0.86, 30) + k * 2.0; V, C = [], []
        for i, a in enumerate(A): e = np.sin(PI * i / 29) ** 0.5; [V.append((cos(a) * (R0 + 0.012 * u), y0 + dy * i / 29 + u * w * e + 0.012 * np.sin(a * 3), sin(a) * (R0 + 0.012 * u))) for u in (-1, 0, 1)]
        for s in (1, -1):
            m = Mesh(np.array(V), grid_faces(30, 3)); m.recompute_normals(); q = (m.n[:, [0, 2]] * m.v[:, [0, 2]]).sum(1).mean()
            if q * s < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.v = (m.v + m.n * 0.0015).astype(np.float32); m = z2(m, z, 0.9); u = np.tile([-1, 0, 1], 30); m.c[:, :3] = np.where(u[:, None] > 0, np.ones(3), np.array([0.80, 0.92, 0.88])) if z else mixc(F_(H("#B08CF2")), F_(H("#F2A0DC")), (u[:, None] + 1) / 2); ms.append(m)
    return ms


def fauteuil_traineau():
    """Un traineau a la retraite, avec tout ce qu'il faut de fourrure."""
    ms = []
    for s in (1, -1):
        ms += [Tu([(s * 0.270, 0.030, -0.40), (s * 0.270, 0.024, 0.20), (s * 0.270, 0.050, 0.38), (s * 0.270, 0.170, 0.47), (s * 0.270, 0.240, 0.40), (s * 0.270, 0.215, 0.34)], [0.024, 0.024, 0.023, 0.020, 0.018, 0.012], 2, None, 9, n=30)]
        ms += [Tu([(s * 0.270, 0.030, z), (s * 0.262, 0.200, z)], 0.018, 2, None, 8, n=3) for z in (-0.24, 0.02, 0.24)]
        ms.append(Ex([(-0.34, 0.0), (0.27, 0.0), (0.33, 0.10), (0.24, 0.18), (0.02, 0.20), (-0.16, 0.34), (-0.30, 0.62), (-0.40, 0.66), (-0.38, 0.30)], 0.040, 0, 0, 0, 1, None, 0.012, M=T(s * 0.275, 0.185, 0.0) @ Ry(-90)))
        ms.append(Tu([(s * 0.275, 0.300, 0.330), (s * 0.275, 0.372, 0.240), (s * 0.275, 0.392, 0.02), (s * 0.275, 0.530, -0.160), (s * 0.275, 0.810, -0.300)], 0.018, 3, None, 8, n=22))
    ms += [B(0.54, 0.040, 0.60, 0, 0.185, -0.03, 2, None, 0.012), B(0.52, 0.62, 0.045, 0, 0, 0, 1, None, 0.016, M=T(0, 0.215, -0.290) @ Rx(-9))]
    def fur(p):
        d = smin(sd_ellipsoid(p, (0, 0.275, 0.03), (0.262, 0.070, 0.275)), sd_ellipsoid(p, (0, 0.500, -0.225), (0.235, 0.300, 0.070)), 0.07); return d - np.float32(0.010) * np.sin(p[:, 0] * 52 + 2 * np.sin(p[:, 1] * 21)) * np.sin(p[:, 1] * 44 + p[:, 2] * 46)
    m = sdf_mesh(fur, (-0.32, 0.15, -0.36), (0.32, 0.85, 0.36), 0.0185, 1900, "objet", H("#FFFFFF"), ao=0.05); degrade(m, H("#DCE4F2"), WHITE, 0.2, 0.7); ms.append(z2(m, 0))
    return ms + [Sp(0.030, 0.034, 0.030, s * 0.270, 0.200, 0.345, 0, GOLD, 11, 8) for s in (1, -1)] + [St(0.050, 0, 0.700, -0.225, 3, None, 0.014, M=None)]


def table_banquise():
    """Un morceau de banquise sur trois glacons. Pratique pour les gouters froids."""
    r = np.random.default_rng(12); a = np.linspace(0, 2 * PI, 12)[:-1]; P = [(cos(q) * 0.47 * k, sin(q) * 0.43 * k) for q, k in zip(a, r.uniform(0.93, 1.05, 11))]
    ms = [Ex(P, 0.070, 0, 0, 0, 1, None, 0.018, M=T(0, 0.400, 0) @ Rx(-90), glow=0.10), Ex([(x * 0.90, y * 0.90) for x, y in P], 0.022, 0, 0, 0, 0, NEIGE, 0.010, M=T(0, 0.466, 0) @ Rx(-90))]
    for k in range(3): q = k * 2 * PI / 3 + 0.4; m = La([(0, 0), (0.052, 0), (0.090, 0.30), (0.125, 0.40), (0, 0.41)], cos(q) * 0.20, 0, sin(q) * 0.19, 2, None, 7, glow=0.20); ms.append(m)
    return ms + [La([(0.026, 0), (0.002, -h)][::-1], cos(q) * 0.42, 0.402, sin(q) * 0.38, 2, None, 6, glow=0.25) for q, h in ((0.2, 0.10), (0.9, 0.15), (1.6, 0.08), (2.7, 0.13), (3.6, 0.10), (4.5, 0.14), (5.4, 0.09))] + [Sp(0.020, 0.013, 0.020, 0.16, 0.496, 0.10, 3, None, 10, 6), Sp(0.030, 0.012, 0.030, -0.14, 0.494, -0.08, 0, WHITE, 11, 6)]


def igloo_jardin():
    """Une seule piece, vue sur rien, tres calme."""
    ms = []; R0 = 0.92; r = np.random.default_rng(9)
    for i in range(6):                                                                   # des rangs de blocs de neige
        b0, b1 = i * PI / 2 / 6.4, (i + 1) * PI / 2 / 6.4; n = max(5, int(round(15 * cos(b0)))); q = 0.5 * (i % 2)
        for k in range(n):
            a = (k + q) * 2 * PI / n; bm = (b0 + b1) / 2
            if i < 3 and abs((np.degrees(a) - 90 + 180) % 360 - 180) < 27: continue                          # la porte, devant
            w = 2 * PI * R0 * cos(bm) / n * 0.965; h = R0 * (b1 - b0) * 0.95; c = mixc(F_(H("#DCEBFA")), F_(WHITE), np.array([[r.uniform(0.2, 1)]]))[0]; ms.append(B(w, h, 0.115, 0, -h / 2, 0, 0, c, 0.030, 1, M=None).transform(T(cos(a) * cos(bm) * R0, sin(bm) * R0, sin(a) * cos(bm) * R0) @ Ry(90 - np.degrees(a)) @ Rx(-np.degrees(bm))))
    ms += [Sp(0.17, 0.075, 0.17, 0, R0 * 0.985, 0, 0, WHITE, 16, 8), La([(0, 0), (R0 * 0.93, 0), (R0 * 0.80, R0 * 0.46), (R0 * 0.46, R0 * 0.80), (0, R0 * 0.93)], 0, 0, 0, 0, H("#B9D3EC"), 24), Sp(0.30, 0.34, 0.10, 0, 0.24, 0.79, 0, H("#33466E"), 18, 11)]
    for k in range(7): a = np.radians(-4 + 188 * k / 6); ms.append(B(0.150, 0.170, 0.34, 0, -0.085, 0, 0, H("#EAF4FF") if k % 2 else WHITE, 0.036, 2).transform(T(cos(a) * 0.40, 0.055 + sin(a) * 0.46, 0.98) @ Rz(np.degrees(a) - 90)))
    ms += [Cy(0.013, 0.013, 0.62, -0.62, 0.42, 0.30, 2, None, 7, M=None), Ex([(0, 0), (0.26, 0.075), (0, 0.15)], 0.012, -0.61, 0.86, 0.30, 1, None, 0.004), La([(0.030, 0), (0.060, 0.030), (0.052, 0.100), (0.022, 0.125), (0, 0.126)], 0.52, 0.02, 1.05, 0, H("#FFDF9A"), 12, glow=0.9), Cy(0.050, 0.055, 0.022, 0.52, 0, 1.05, 2, None, 12), La([(0.060, 0), (0.030, 0.028), (0, 0.040)], 0.52, 0.138, 1.05, 2, None, 12)]
    return ms + [Sp(rx, ry, rz, x, 0.02, z, 0, NEIGE, 14, 7) for x, z, rx, ry, rz in ((-0.78, 0.62, 0.24, 0.12, 0.18), (0.86, 0.42, 0.22, 0.10, 0.22), (-0.90, -0.40, 0.20, 0.11, 0.26), (0.70, -0.72, 0.28, 0.12, 0.20))]


def bonhomme_eternel():
    """Un bonhomme de neige qui ne fond jamais. Il a signe un contrat."""
    ms = [Sp(0.330, 0.285, 0.320, 0, 0.250, 0, 0, NEIGE, 28, 18), Sp(0.245, 0.220, 0.238, 0, 0.640, 0, 0, NEIGE, 26, 17), Sp(0.190, 0.178, 0.186, 0, 0.945, 0, 0, WHITE, 26, 17), Sp(0.42, 0.070, 0.40, 0, 0.012, 0, 0, NEIGE, 24, 7)]
    ms += [Sp(0.019, 0.024, 0.012, s * 0.066, 0.985, 0.170, 0, SUIE, 10, 7) for s in (1, -1)] + [Sp(0.012, 0.011, 0.008, 0.084 * sin(a), 0.905 - 0.030 * cos(a), 0.166 + 0.008 * cos(a), 0, SUIE, 7, 5) for a in np.linspace(-0.9, 0.9, 5)] + [La([(0, 0), (0.030, 0), (0.002, 0.180)], 0, 0, 0, 0, H("#F58A3C"), 10, M=T(0, 0.945, 0.170) @ Rx(84))]
    ms += [Sp(0.020, 0.020, 0.012, 0, y, z, 0, SUIE, 9, 6) for y, z in ((0.735, 0.222), (0.650, 0.236), (0.560, 0.226))]
    q = np.linspace(0, 2 * PI, 25); ms += [Tu([(cos(a) * 0.176, 0.812 + 0.014 * np.sin(a * 2), sin(a) * 0.172) for a in q], 0.043, 1, None, 9, caps=False), Tu([(0.100, 0.805, 0.160), (0.135, 0.700, 0.225), (0.130, 0.590, 0.262)], [0.042, 0.040, 0.044], 1, None, 9, n=9), Sp(0.050, 0.020, 0.030, 0.130, 0.560, 0.264, 3, None, 10, 5)]
    for s in (1, -1): ms += [Tu([(s * 0.215, 0.680, 0.02), (s * 0.350, 0.775, 0.06), (s * 0.440, 0.900 if s > 0 else 0.760, 0.08)], [0.016, 0.013, 0.009], 0, WOOD_D, 7, n=8), Tu([(s * 0.375, 0.805 if s > 0 else 0.768, 0.066), (s * 0.440, 0.800, 0.030)], [0.009, 0.005], 0, WOOD_D, 5, n=4)]
    return ms + [La([(0, 0), (0.215, 0), (0.220, 0.018), (0.132, 0.026), (0.126, 0.170), (0.110, 0.182), (0, 0.184)], 0, 0, 0, 2, None, 26, M=T(0.012, 1.075, -0.012) @ Rz(-8)), La([(0.131, 0), (0.137, 0.006), (0.133, 0.048)], 0, 0, 0, 3, None, 26, M=T(0.016, 1.102, -0.012) @ Rz(-8))]


def tapis_flocon():
    """Un flocon geant, chaud. C'est tout l'interet."""
    P = []
    for k in range(6):
        for r, d in ((0.46, -21), (0.80, -13), (0.70, -8.5), (1.02, 0), (0.70, 8.5), (0.80, 13), (0.46, 21)): a = np.radians(k * 60 + d); P.append((cos(a) * r * 0.96, sin(a) * r * 0.96))
    ms = [Ex(P, 0.026, 0, 0, 0, 1, None, 0.009, M=T(0, 0.0, 0) @ Rx(-90)), Cy(0.40, 0.40, 0.010, 0, 0.026, 0, 2, None, 30, b=0.004), Cy(0.27, 0.27, 0.010, 0, 0.034, 0, 1, None, 26, b=0.004)]
    for k in range(6): a = np.radians(k * 60); d = np.array([cos(a), 0, sin(a)]); t = np.array([-sin(a), 0, cos(a)]); ms += [Tu([tuple(d * 0.12 + [0, 0.036, 0]), tuple(d * 0.86 + [0, 0.028, 0])], 0.017, 3, None, 6, n=5)] + [Tu([tuple(d * r + [0, 0.032, 0]), tuple(d * (r + 0.10) + t * s * 0.12 + [0, 0.030, 0])], 0.013, 3, None, 6, n=3) for r in (0.42, 0.60) for s in (1, -1)]
    return ms + [Sp(0.050, 0.014, 0.050, 0, 0.046, 0, 3, None, 14, 6)]


def couronne_glaglagla():
    """La couronne de glace du Roi Glaglagla. Il en refait une chaque hiver."""
    ms = [B(0.42, 0.120, 0.42, 0, 0.0, 0, 1, None, 0.058, 4)] + [Sp(0.026, 0.026, 0.026, x, 0.060, z, 3, None, 10, 7) for x in (-0.205, 0.205) for z in (-0.205, 0.205)]; y = 0.125; q = np.linspace(0, 2 * PI, 37)
    ms += [La([(0.138, 0), (0.150, 0.075), (0.128, 0.078), (0.120, 0)], 0, y, 0, 2, None, 36, glow=0.25), Tu([(cos(a) * 0.145, y + 0.014, sin(a) * 0.145) for a in q], 0.018, 3, None, 8, caps=False)]
    for k in range(9): a = k * 2 * PI / 9; h = 0.205 if k % 3 == 0 else 0.130; m = eclat(h, 0.031, cos(a) * 0.140, sin(a) * 0.140, cos(a) * 10, -sin(a) * 10, H("#6FB6EE"), WHITE, 6, 0.40, k * 17, y + 0.055); ms.append(m)
    return ms + [Sp(0.024, 0.028, 0.016, 0, y + 0.042, 0.152, 0, H("#FF9ACB"), 12, 8, glow=0.7)] + [Sp(0.015, 0.015, 0.012, cos(a) * 0.152, y + 0.044, sin(a) * 0.152, 0, H("#FFF0B0"), 9, 6, glow=0.6) for a in (0.55, 1.05, 2.1, 2.6, 3.7, 4.71, 5.7)]


def relique_cloche():
    """La premiere cloche du Nord. Quand elle sonne, la neige s'arrete pour ecouter."""
    ms = [La([(0, 0), (0.250, 0), (0.265, 0.030), (0.200, 0.060), (0, 0.070)], 0, 0, 0, 0, NEIGE, 24)]
    for s in (1, -1): ms += [Tu([(s * 0.225, 0.040, 0), (s * 0.245, 0.400, 0), (s * 0.150, 0.700, 0), (0, 0.770, 0)], [0.036, 0.030, 0.026, 0.024], 2, None, 9, n=20), eclat(0.150, 0.030, s * 0.200, 0.070, s * 16, 10, BLEU, GIVRE, 6, 0.30, 20, 0.03), eclat(0.105, 0.024, s * 0.230, -0.080, s * 20, -12, BLEU, GIVRE, 6, 0.30, 50, 0.03)]
    c = La([(0.180, 0), (0.188, 0.020), (0.150, 0.080), (0.122, 0.200), (0.092, 0.300), (0.040, 0.345), (0, 0.350)], 0, 0.270, 0, 1, None, 34); d = La([(0.030, 0.330), (0.110, 0.200), (0.140, 0.080), (0.176, 0.0)], 0, 0.270, 0, 1, None, 34); d.c[:, :3] *= 0.6
    ms += [c, d, La([(0.186, 0), (0.198, 0.012), (0.184, 0.030)], 0, 0.268, 0, 3, None, 34), La([(0.127, 0), (0.137, 0.010), (0.121, 0.022)], 0, 0.455, 0, 3, None, 30), Tu([(0, 0.610, 0), (0, 0.760, 0)], 0.020, 3, None, 8, n=3), Tu([(0, 0.44, 0), (0, 0.285, 0)], 0.010, 0, H("#6A5A4A"), 6, n=3), Sp(0.036, 0.038, 0.036, 0, 0.262, 0, 0, H("#6A5A4A"), 13, 9)]
    return ms + [St(0.040, 0, 0, 0, 0, H("#EAF8FF"), 0.010, M=T(sin(a) * 0.140, 0.400, cos(a) * 0.140) @ Ry(np.degrees(a)) @ Rx(-14), glow=0.8) for a in np.linspace(0, 2 * PI, 7)[:-1]] + [Sp(0.050, 0.026, 0.040, 0, 0.790, 0, 0, WHITE, 12, 7)]


VF = [["#FF7A3A", "#4A4052", "#FFC75A"], ["#F2B33A", "#3B3444", "#FFE9A8"], ["#D9427A", "#453A5A", "#FFB0D0"], ["#5FC4B4", "#3E4756", "#D9FFE9"]]
VG = [["#BFE6FA", "#6F9FD0", "#FFFFFF"], ["#D9CFFA", "#8F7FC8", "#FFF3D6"], ["#C6F2E4", "#5FA89A", "#FFFFFF"], ["#FFD9E6", "#B87FA0", "#FFFFFF"]]
MEUBLES = {
    "lampe_lave": (lampe_lave, "Lampe à lave", "f", "lumiere", "partout", 560, 16, {"pierre_feu": 2, "obsidienne": 1}, VF, "Les bulles montent, hésitent, et redescendent. Comme toi devant le frigo.", dict(rond=True, rayon=0.15, petit=True, lum=[0, 0.36, 0, 1.2, 4.6, "#ffb46a"])),
    "fauteuil_basalte": (fauteuil_basalte, "Fauteuil de basalte", "m", "assise", "partout", 760, 16, {"obsidienne": 4, "pierre_feu": 1, "fibre": 6}, [["#D9583E", "#5E5568", "#FFC75A"], ["#F2B33A", "#4A4456", "#FF8A3A"], ["#8F7EE6", "#565064", "#FFD9A0"], ["#5FC4B4", "#5A5F6E", "#FFE9A8"]], "Le siège est tiède. Le volcan offre le chauffage.", dict(assise=[[0, 0.05, 0, 0.215]])),
    "table_obsidienne": (table_obsidienne, "Table d'obsidienne", "f", "table", "partout", 680, 16, {"obsidienne": 5, "pierre_feu": 1}, [["#3B3148", "#6B6276", "#FF8A3A"], ["#4A2A38", "#6E5C66", "#FFC75A"], ["#26384A", "#5F6C7C", "#7FE0D0"], ["#4E3A6E", "#6C6486", "#F2A0DC"]], "On s'y voit en train de goûter. C'est encore meilleur à deux.", dict(rond=True, surface=0.485)),
    "cheminee_volcan": (cheminee_volcan, "Cheminée volcan", "f", "deco", "partout", 1250, 17, {"obsidienne": 6, "pierre_feu": 4, "caillou": 14}, [["#8A7468", "#5B4E60", "#FF8A3A"], ["#C98F5C", "#7A5A52", "#FFC75A"], ["#7F8FA8", "#454A62", "#FF7A9A"], ["#8FA87A", "#4F5A4E", "#FFD35C"]], "Un petit volcan domestique. Il ne gronde que le dimanche soir.", dict(lum=[0, 0.40, 0.35, 1.7, 5.0, "#ff9040"], flamme=[0, 0.10, 0.24, 0.42], jour=0.8)),
    "torche_volcan": (torche_volcan, "Grande torche du volcan", "f", "lumiere", "dehors", 620, 16, {"pierre_feu": 2, "obsidienne": 2, "fleur_braise": 2}, VF, "Le vent a essayé de l'éteindre. Il a présenté ses excuses.", dict(rond=True, rayon=0.17, lum=[0, 1.30, 0, 1.8, 6.4, "#ff9d4d"], flamme=[0, 0.99, 0, 0.62], jour=0.35)),
    "statue_salamandre": (statue_salamandre, "Gardienne salamandre", "f", "deco", "dehors", 720, 17, {"obsidienne": 4, "opale_feu": 1, "caillou": 10}, [["#6B6276", "#4A4256", "#FF8A3A"], ["#B0A08E", "#7E7264", "#FFC75A"], ["#8FA88C", "#5F7262", "#FF9A7A"]], "La vraie est plus bavarde.", dict(rond=True, rayon=0.33, lum=[0, 0.60, 0.2, 0.7, 3.0, "#ffb060"])),
    "masque_fournaise": (masque_fournaise, "Casque de Sire Fournaise", "m", "deco", "partout", 0, 16, {}, [["#8E2F3A", "#5E566A", "#FFC75A"], ["#3F5EA8", "#6B6276", "#FFD98A"], ["#5F7F4A", "#4E4A5A", "#FFB05A"]], "On l'entend encore ronchonner quand on le déplace.", dict(petit=True, exclu=True, lum=[0, 0.28, 0.2, 0.5, 2.2, "#ff9a4a"])),
    "relique_salamandre": (relique_salamandre, "Œuf de la Première Salamandre", "m", "deco", "partout", 0, 16, {}, [["#FF9A4A", "#4F4458", "#FFE08A"], ["#F26A7A", "#4A3F5A", "#FFD0C0"], ["#7FD0B8", "#48505E", "#E9FFD9"]], "Il est encore chaud. Pas de panique : elle n'est pas pressée.", dict(rond=True, exclu=True, lum=[0, 0.36, 0, 0.9, 3.4, "#ffb46a"])),
    "lampe_aurore": (lampe_aurore, "Lampe aurore", "f", "lumiere", "partout", 640, 19, {"glace_bleue": 3, "fleur_givre": 2}, [["#BFE6FA", "#7F93C8", "#8FF2C4"], ["#E3D4FF", "#8F7FC8", "#FFC0E6"], ["#D3F7EC", "#6FA8A0", "#A8E0FF"], ["#FFE3EE", "#B08FC0", "#FFE58F"]], "Un morceau de ciel du Nord, format chevet.", dict(rond=True, rayon=0.17, petit=True, lum=[0, 0.36, 0, 1.2, 5.0, "#a8f2e0"])),
    "fauteuil_traineau": (fauteuil_traineau, "Fauteuil traîneau", "m", "assise", "partout", 880, 19, {"bois_dur": 4, "plume_neige": 3, "glace_bleue": 2}, [["#C8453F", "#8A5A3C", "#FFD35C"], ["#3F6FB0", "#6A5648", "#EAF3FB"], ["#4F8F6A", "#8A6248", "#FFE08A"], ["#7A5AA8", "#5E4E62", "#FFC4DA"]], "Un traîneau à la retraite. Il a gardé la fourrure et les bons souvenirs.", dict(assise=[[0, 0.06, 0, 0.255]])),
    "table_banquise": (table_banquise, "Table banquise", "f", "table", "partout", 720, 19, {"glace_bleue": 5, "bois_flotte": 2}, VG, "Pratique pour les goûters froids. Les pingouins adorent.", dict(rond=True, surface=0.490)),
    "igloo_jardin": (igloo_jardin, "Igloo de jardin", "m", "deco", "dehors", 1600, 20, {"glace_bleue": 10, "plume_neige": 3, "perle_givre": 1}, [["#E0453F", "#8A6248", "#FFD35C"], ["#3F8FD0", "#6A5648", "#FFFFFF"], ["#8F7EE6", "#5E4E62", "#FFE08A"]], "Une seule pièce, vue sur rien, très calme.", dict(rond=True, rayon=1.02, lum=[0.52, 0.12, 1.05, 0.9, 3.6, "#ffd48a"])),
    "bonhomme_eternel": (bonhomme_eternel, "Bonhomme de neige éternel", "m", "deco", "dehors", 580, 19, {"glace_bleue": 3, "fleur_givre": 2, "carotte": 1}, [["#E0453F", "#3B3444", "#FFD35C"], ["#3F8FD0", "#4A4456", "#FFFFFF"], ["#4FA86A", "#5A4038", "#FFE08A"], ["#8F7EE6", "#3F3A56", "#FFC4DA"]], "Il ne fond jamais, même en août. Il a signé un contrat.", dict(rond=True, rayon=0.34)),
    "tapis_flocon": (tapis_flocon, "Tapis flocon", "m", "tapis", "dedans", 540, 19, {"plume_neige": 4, "fibre": 8}, VG, "Un flocon géant, et chaud. C'est tout l'intérêt.", dict(plat=True)),
    "couronne_glaglagla": (couronne_glaglagla, "Couronne du Roi Glaglagla", "f", "deco", "partout", 0, 19, {}, [["#5B4A9A", "#8FCBF2", "#FFFFFF"], ["#3F6FB0", "#BFE6FA", "#FFE58F"], ["#A83A6E", "#D9CFFA", "#FFFFFF"]], "Il en refait une chaque hiver. Celle-ci, il te l'a laissée.", dict(petit=True, exclu=True, lum=[0, 0.28, 0, 0.5, 2.4, "#bfe6ff"])),
    "relique_cloche": (relique_cloche, "Première Cloche du Nord", "f", "deco", "partout", 0, 19, {}, [["#E2B050", "#6F93C4", "#FFF1C4"], ["#C7D3E6", "#7F6FB8", "#FFFFFF"], ["#E0957F", "#5F8F8A", "#FFE9D0"]], "Quand elle sonne, la neige s'arrête de tomber pour écouter.", dict(rond=True, exclu=True, lum=[0, 0.40, 0.1, 0.5, 2.8, "#d9efff"])),
}


# --------------------------------------------------------------------------- les familiers
VENTRE = ["Glacier", "#8CC8F0"]
BETES = {
    "dragon_feu": {"nom": "Dragon de feu", "genre": "m", "cle": "volcan", "cadeau": True, "cri": "ronron", "ton": 0.86, "desc": "Il gardait le trésor de Sire Fournaise. Il s'ennuyait beaucoup.", "robe": ["Braise", "Flamme", 14], "aime": ["biscuit_os", "brochette", "pizza", "tomate"], "mange": ["plat", "legume", "fruit"],
                   "trouve": [["minerai", 5, 0], ["caillou", 4, 0], ["obsidienne", 4, 1], ["pierre_feu", 3, 2], ["fleur_braise", 3, 2], ["cristal", 2, 3], ["or", 1, 4], ["opale_feu", 1, 5]], "magie": [["braises", 0, 0.20, -0.16, 0.18, "#ffc24a", "#ff6a3a", 9]], "grandit": "dragon_feu_grand"},
    "yeti": {"nom": "Yéti de neige", "genre": "m", "cle": "froid", "cadeau": True, "cri": "ronron", "ton": 0.62, "desc": "Il a essayé de te faire peur. Il s'est fait peur tout seul.", "robe": ["Perle", "Glacier", 0], "aime": ["biscuit_os", "sorbet_arc", "gateau_carotte", "carotte"], "mange": ["plat", "legume", "fruit"],
             "trouve": [["branche", 5, 0], ["pomme_de_pin", 5, 0], ["champilune", 3, 0], ["glace_bleue", 4, 1], ["fleur_givre", 3, 2], ["plume_neige", 3, 2], ["cristal", 2, 3], ["larme_lune", 1, 4], ["perle_givre", 1, 5]], "magie": [["neige", 0, 0.30, 0, 0.26, "#ffffff", "#cfe8ff", 9]]},
}


def fiches():
    D = os.path.join(ROOT, "data"); c = json.load(open(os.path.join(D, "compagnons.json"), encoding="utf-8"))
    if VENTRE[0] not in [q[0] for q in c["ventres"]]: c["ventres"].append(VENTRE)
    P_, V_ = [q[0] for q in c["pelages"]], [q[0] for q in c["ventres"]]
    for k, b in BETES.items(): c["especes"][k] = {**b, "robe": [P_.index(b["robe"][0]), V_.index(b["robe"][1]), b["robe"][2]]}
    c["especes"]["dragonnet"]["grandit"] = "dragonnet_grand"
    json.dump(c, open(os.path.join(D, "compagnons.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)


def main(only=()):
    tout = not only; D = os.path.join(ROOT, "data"); lire = lambda n: json.load(open(os.path.join(D, n + ".json"), encoding="utf-8")); meubles, objets = lire("meubles"), lire("objets"); F = meubles["objets"]
    if tout or "sac" in only:
        sac = {}
        for k, q in SAC.items(): semer_(k); sac[k] = cfinish(q[0]())
        print("cimes_sac", save_static(os.path.join(ROOT, "assets/models/cimes_sac.glb"), sac))
    for k, (fn, nom, gen, typ, val, desc, ex) in SAC.items(): objets[k] = dict(nom=nom, type=typ, valeur=val, mesh=k, glb="cimes_sac", desc=desc, genre=gen, **ex)
    pose = {}
    for k, (fn, nom, gen, cat, lieu, prix, niv, rec, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="cimes")
        if tout or "meubles" in only: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=niv, recette=rec, desc=desc, var=var); d.update(ex); F[k] = d
    if pose: print("meubles_cimes", save_static(os.path.join(ROOT, "assets/models/meubles_cimes.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); J_.ecrire(os.path.join(D, "objets.json"), objets); print({k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES}); fiches()


if __name__ == "__main__":
    main(sys.argv[1:])
