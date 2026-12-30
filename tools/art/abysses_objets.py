"""Ce que l'on remonte des abysses, ce que l'on en fait, l'equipement du plongeur, et le compagnon du temple.

python3 tools/art/abysses_objets.py [sac] [meubles] [habits] [bete] [fiches]      (sans rien : tout)
Sorties : assets/models/abysses_sac.glb, meubles_abysses.glb, avatar_plongee.glb, bete_poulpe.glb, et les fiches (objets, meubles, wardrobe, compagnons).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from mer_objets import galet  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, mfinish, cfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD, WOOD, WOOD_D, STONE, STONE_D  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static, ellipsoid, lathe, sdf_mesh, sd_ellipsoid, smin, smax, smoothstep, grid_faces, Mesh, GLB, sweep  # noqa: E402
from meubles import col, z2, mixc, round_poly  # noqa: E402
from nouveautes import ring  # noqa: E402
import abysses as A_  # noqa: E402

LUM, LUM_V, LUM_J, LUM_R = H("#6FF0E6"), H("#B99AFF"), H("#FFE58F"), H("#FF9ACB")


def zoner(ms, zone, fort=1.12):
    """La meme piece, en couleur au choix : elle ne garde que ses ombres et ses clairs."""
    out = []
    for m in ms:
        lum = m.c[:, :3] @ np.array([0.30, 0.55, 0.15]); m.c[:, :3] = np.clip(lum / max(np.percentile(lum, 90), 1e-3) * 0.92 * fort, 0, 1)[:, None]; m.uv2[:, 0] = zone; out.append(m)
    return out


# --------------------------------------------------------------------------- dans le sac
def corail_lumineux():
    """Une petite branche rose ; le bout de chaque doigt brille encore."""
    ms = []; c = H("#F2789F"); r = np.random.default_rng(8)
    def br(o, d, L, e, k):
        q = o + d * L; ms.append(Tu([tuple(o), tuple(o + d * L * 0.5 + r.uniform(-0.006, 0.006, 3)), tuple(q)], [e, e * 0.74], 0, c, 7, n=5))
        if k == 0: ms.append(Sp(e * 1.02, e * 1.15, e * 1.02, *q, 0, LUM, 9, 7, glow=0.95)); return
        for s in range(2 + (k > 1)): a = s * 2.2 + r.uniform(0, 1.2); t = d * 0.85 + np.array([cos(a), 0.55, sin(a)]) * 0.72; br(q, t / np.linalg.norm(t), L * 0.72, e * 0.76, k - 1)
    br(np.array([0, 0.0, 0]), np.array([0.05, 1.0, 0.0]), 0.075, 0.026, 2); return ms + [Sp(0.052, 0.020, 0.046, 0, 0.010, 0, 0, H("#8E7FB5"), 14, 7)]


def eponge_abysse():
    """Une eponge lilas, pleine de petites cheminees."""
    R = np.random.default_rng(5); T_ = [(0.0, 0.085, 0.0, 0.040), (0.070, 0.065, 0.020, 0.032), (-0.066, 0.060, 0.026, 0.034), (0.020, 0.060, -0.062, 0.030), (-0.030, 0.050, 0.075, 0.026)]
    def fn(p):
        d = sd_ellipsoid(p, (0, 0.045, 0), (0.115, 0.055, 0.092))
        for x, y, z, r in T_: d = smin(d, sd_ellipsoid(p, (x, y, z), (r, r * 1.5, r)), 0.022)
        for x, y, z, r in T_: d = smax(d, -sd_ellipsoid(p, (x, y + r * 1.5, z), (r * 0.50, r * 1.1, r * 0.50)), 0.008)
        return d
    m = sdf_mesh(fn, (-0.16, -0.02, -0.14), (0.16, 0.19, 0.14), 0.0075, 760, "objet", H("#B99AFF"), ao=0.04); g = np.sin(m.v[:, 0] * 160) * np.sin(m.v[:, 2] * 150) * np.sin(m.v[:, 1] * 140); m.c[:, :3] = mixc(np.asarray(H("#7F63CF"), float), np.asarray(H("#D9C6FF"), float), np.clip(m.v[:, 1:2] / 0.15 * 0.8 + 0.16 * g[:, None], 0, 1)); return [z2(m)]


def ecaille_abysse():
    """Une ecaille plus grande que la main. Le poisson, lui, court toujours."""
    n, k = 17, 7; V, C = [], []
    for i in range(n):
        a = np.radians(-88 + 176 * i / (n - 1))
        for j in range(k): t = j / (k - 1); r = 0.155 * t * (1 + 0.05 * cos(a * 9)); V.append((sin(a) * r * 0.86, 0.030 + 0.040 * (1 - t * t) - 0.012 * abs(sin(a)), 0.050 - cos(a) * r)); C.append(t)
    m = Mesh(np.array(V), grid_faces(n, k)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    t = np.array(C)[:, None]; b = 0.5 + 0.5 * np.sin(t * 26); c = mixc(np.asarray(H("#3FA9C9"), float), np.asarray(H("#A58BF0"), float), t); m.c[:, :3] = np.clip(c * (0.86 + 0.26 * b), 0, 1); d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.v[:, 1] -= 0.010; d.c[:, :3] *= 0.7
    bord = [(sin(a) * 0.157 * 0.86, 0.022, 0.050 - cos(a) * 0.157) for a in np.radians(np.linspace(-88, 88, 25))]; return [z2(m), z2(d), Tu(bord, 0.0075, 0, H("#D9F6FF"), 6), Sp(0.026, 0.016, 0.022, 0, 0.055, 0.045, 0, H("#D9F6FF"), 10, 6)]


def cristal_marin():
    ms = [Sp(0.085, 0.022, 0.070, 0, 0.012, 0, 0, H("#4E6C98"), 14, 7)]
    for x, z, h, r, a, b in ((0.0, 0.0, 0.200, 0.036, 0, 6), (0.052, 0.012, 0.130, 0.027, 22, -10), (-0.050, 0.018, 0.145, 0.028, -20, 8), (0.016, -0.046, 0.115, 0.024, 8, -24), (-0.018, 0.052, 0.090, 0.021, -8, 26)):
        m = La([(0, 0), (r * 0.82, 0), (r, h * 0.66), (0.002, h)], 0, 0, 0, 0, H("#7FF0DC"), 6, glow=0.42, M=T(x, 0.012, z) @ Rz(-a) @ Rx(b)); m.c[:, :3] = mixc(np.asarray(H("#2FA7B8"), float), np.asarray(H("#C9FFF2"), float), np.clip(m.v[:, 1:2] / 0.20, 0, 1)); ms.append(m)
    return ms


def encre_etoile():
    """Un flacon tout rond : de la nuit liquide, et trois etoiles qui n'ont pas voulu se dissoudre."""
    ms = [Sp(0.078, 0.076, 0.078, 0, 0.076, 0, 0, H("#2B2F78"), 22, 15), Cy(0.026, 0.024, 0.040, 0, 0.142, 0, 0, H("#BFE3F2"), 14, b=0.003), ring(0.026, 0.007, 0.182, 0, H("#D9F3FC"), 18, seg=7), Cy(0.021, 0.024, 0.036, 0, 0.176, 0, 0, H("#C98F5C"), 12, b=0.006)]
    for a, b, r in ((0.0, 0.15, 0.028), (1.3, -0.25, 0.021), (-1.2, 0.30, 0.018), (2.6, 0.05, 0.024), (-2.5, -0.2, 0.020)): ms.append(St(r, 0, 0, 0, 0, LUM_J, 0.008, M=T(sin(a) * cos(b) * 0.077, 0.076 + sin(b) * 0.075, cos(a) * cos(b) * 0.077) @ Ry(np.degrees(a)) @ Rx(-np.degrees(b)), glow=0.9))
    return ms + [Sp(0.018, 0.026, 0.008, -0.032, 0.108, 0.060, 0, H("#8F96E8"), 9, 6)]


def perle_noire():
    ms = [m.transform(T(0, 0.020, -0.075) @ S(0.150)) for m in A_.coquille(False)] + [Sp(0.052, 0.052, 0.052, 0, 0.052, 0.010, 0, H("#352F4C"), 20, 14), Sp(0.016, 0.011, 0.010, -0.020, 0.080, 0.045, 0, H("#D9CCFF"), 9, 6, glow=0.7)]
    return ms


SAC = {
    "corail_lumineux": (corail_lumineux, "Corail lumineux", "m", "matiere", 70, "Il s'allume quand on lui parle doucement. Ou quand on éteint.", {}),
    "eponge_abysse": (eponge_abysse, "Éponge des abysses", "f", "matiere", 60, "Si on la presse, il en sort un tout petit bout d'océan.", {}),
    "ecaille_abysse": (ecaille_abysse, "Grande écaille", "f", "matiere", 90, "Son propriétaire devait avoir une très grande brosse à dents.", {}),
    "cristal_marin": (cristal_marin, "Cristal marin", "m", "matiere", 120, "Du sel, du temps, et beaucoup de patience.", {}),
    "encre_etoile": (encre_etoile, "Encre étoilée", "f", "matiere", 110, "Avec elle, on n'écrit que des histoires du soir.", {}),
    "perle_noire": (perle_noire, "Perle noire", "f", "plage", 260, "L'huître a mis cent ans à la finir. Elle dit que ce n'est qu'un brouillon.", {}),
}


# --------------------------------------------------------------------------- a fabriquer
def lampe_meduse():
    """Une meduse de verre, posee sur ses filaments."""
    ms = [La([(0, 0), (0.150, 0), (0.156, 0.016), (0.135, 0.034), (0.060, 0.044), (0, 0.046)], 0, 0, 0, 2, None, 28)]
    ms += [La([(0, 0.205), (0.090, 0.196), (0.160, 0.140), (0.190, 0.050), (0.184, 0.0), (0.160, 0.012), (0.146, 0.052), (0.080, 0.110), (0, 0.126)], 0, 0.330, 0, 1, None, 34, glow=0.62), Sp(0.055, 0.046, 0.055, 0, 0.425, 0, 3, None, 14, 9, glow=0.95)]
    for k in range(10): q = k * PI / 5; e = 0.125 if k % 2 else 0.070; ms.append(Tu([(cos(q) * e, 0.36, sin(q) * e), (cos(q + 0.5) * e * 1.08, 0.24, sin(q + 0.5) * e * 1.08), (cos(q + 0.1) * e * 0.80, 0.12, sin(q + 0.1) * e * 0.80), (cos(q - 0.2) * 0.050, 0.040, sin(q - 0.2) * 0.050)], [0.0105, 0.0085, 0.0060], 1 if k % 2 else 3, None, 6, n=12, glow=0.45))
    return ms + [Sp(0.0125, 0.0125, 0.0125, cos(q) * 0.186, 0.342, sin(q) * 0.186, 3, None, 8, 6, glow=0.95) for q in np.linspace(0, 2 * PI, 15)[:-1]]


def fauteuil_coquille():
    """Une grande coquille ouverte, un coussin bien rond dedans, une perle sur chaque bras."""
    ms = []; n = 13
    for i in range(n):                                                                   # le dossier : des cotes en eventail
        a = np.radians(-78 + 156 * i / (n - 1)); L = 0.70 * (0.80 + 0.20 * cos(a)); P = [(sin(a) * 0.07, 0.300, -0.170), (sin(a) * L * 0.52, 0.300 + cos(a) * L * 0.52, -0.250 - 0.040 * cos(a)), (sin(a) * L, 0.300 + cos(a) * L, -0.225 + 0.050 * abs(sin(a)))]
        ms += [Tu(P, [0.026, 0.062, 0.070], 1, None, 9, n=9), Sp(0.066, 0.066, 0.052, *P[-1], 1, None, 11, 8)]
    ms += [La([(0, 0.055), (0.300, 0.060), (0.400, 0.150), (0.420, 0.225), (0.375, 0.235), (0.330, 0.190), (0, 0.185)], 0, 0, 0, 1, None, 36, rz=0.90), Cy(0.345, 0.330, 0.125, 0, 0.180, 0.010, 3, None, 34, b=0.050), Sp(0.022, 0.012, 0.022, 0, 0.306, 0.010, 2, None, 10, 6)]
    for s in (1, -1): ms += [Sp(0.060, 0.060, 0.060, s * 0.375, 0.300, 0.060, 2, None, 16, 11), Sp(0.017, 0.013, 0.010, s * 0.375 - 0.022, 0.328, 0.106, 0, WHITE, 8, 5)]
    for x, z in ((0.24, 0.20), (-0.24, 0.20), (0.24, -0.20), (-0.24, -0.20)): ms.append(Cy(0.040, 0.055, 0.075, x, 0, z, 2, None, 12, b=0.012))
    return [m.transform(S(0.88)) for m in ms]


def lanterne_abysse():
    """Trois ampoules des profondeurs, au bout de longues tiges. Elles s'eteignent le jour, par politesse."""
    ms = [Sp(0.30, 0.13, 0.27, 0, 0.05, 0, 2, None, 18, 9), Sp(0.18, 0.09, 0.16, 0.20, 0.04, 0.10, 2, None, 13, 7), Sp(0.15, 0.08, 0.15, -0.20, 0.03, 0.06, 2, None, 12, 7)]
    for a, h, r, w in ((0.3, 1.62, 0.135, 0.42), (2.4, 1.30, 0.115, 0.36), (4.4, 1.02, 0.100, 0.33)):
        d = np.array([cos(a), 0, sin(a)]); P = [tuple(d * 0.04 + [0, 0.10, 0]), tuple(d * 0.10 + [0, h * 0.52, 0]), tuple(d * w * 0.62 + [0, h * 0.97, 0]), tuple(d * w + [0, h * 0.93, 0])]
        ms += [Tu(P, [0.036, 0.027, 0.018], 1, None, 8, n=14), La([(0, 0), (r * 0.55, -r * 0.10), (r, -r * 0.85), (r * 0.80, -r * 1.55), (0, -r * 1.75)], *P[-1], 3, None, 20, glow=1.0), La([(0, r * 0.24), (r * 0.62, 0.0), (r * 0.72, -r * 0.26)], *P[-1], 1, None, 18)]
    for k in range(9): a = k * 2.4; ms.append(A_.ruban([(cos(a) * 0.10, 0.12, sin(a) * 0.10), (cos(a) * 0.17, 0.30, sin(a) * 0.17), (cos(a) * 0.30, 0.44 + 0.04 * (k % 3), sin(a) * 0.30)], 0.030, H("#2F7F72"), H("#8FE0B4"), vers=(sin(a), 0, -cos(a))))
    return ms


def table_corail():
    """Un plateau de nacre sur un pied de corail."""
    ms = [Cy(0.460, 0.470, 0.042, 0, 0.418, 0, 3, None, 48, b=0.016), ring(0.462, 0.016, 0.440, 2, None, 48, seg=8), Cy(0.185, 0.150, 0.040, 0, 0, 0, 2, None, 26, b=0.012)]
    for k in range(6):
        a = k * PI / 3 + 0.2; d = np.array([cos(a), 0, sin(a)]); e = d * 0.05; ms += [Tu([tuple(e + [0, 0.03, 0]), tuple(d * 0.085 + [0, 0.17, 0]), tuple(d * 0.17 + [0, 0.30, 0]), tuple(d * 0.31 + [0, 0.415, 0])], [0.048, 0.040, 0.030], 1, None, 9, n=11)]
        t = np.array([cos(a + 0.55), 0, sin(a + 0.55)]); ms += [Tu([tuple(d * 0.130 + [0, 0.245, 0]), tuple(t * 0.200 + [0, 0.330, 0]), tuple(t * 0.255 + [0, 0.415, 0])], [0.028, 0.020], 1, None, 7, n=7)]
        ms += [Sp(0.020, 0.020, 0.020, *(d * 0.215 + [0, 0.335, 0] + t * 0.03), 0, LUM, 8, 6, glow=0.8)]
    return ms


def mosaique_poulpe():
    """Le poulpe couronne du temple, en petits carreaux. Il se trouve tres ressemblant."""
    n, k = 15, 17; c = []; r = np.random.default_rng(4); ms = [B(0.86, 0.96, 0.030, 0, -0.48, 0.015, 2, None, 0.012), B(0.76, 0.86, 0.012, 0, -0.43, 0.034, 0, H("#F2E3C2"), 0.003)]
    for i in range(n):
        for j in range(k):
            u, v = -0.59 + 1.18 * i / (n - 1), -0.69 + 1.28 * j / (k - 1); tete = np.hypot(u / 0.28, (v - 0.08) / 0.32) < 1; bras = v < -0.12 and v > -0.62 and abs(np.sin(u * 11.5 + v * 3)) > 0.52 and abs(u) < 0.52; cour = 0.40 < v < 0.52 and abs(u) < 0.20 + (0.0 if v < 0.46 else (0.02 if i % 2 else -0.3)); oeil = tete and abs(abs(u) - 0.11) < 0.045 and abs(v - 0.06) < 0.05
            c.append((u * 0.615, v * 0.655 + 0.032, A_.INK if oeil else (1 if tete or bras else (H("#F2C14E") if cour else (3 if r.random() < 0.72 else 0)))))
    for z in (0, 1, 3):
        L = [q for q in c if (isinstance(q[2], int) and q[2] == z) or (z == 0 and not isinstance(q[2], int))]; V = np.array([(x + a * 0.0225, y + b * 0.0225, 0.0475) for x, y, _ in L for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); f = np.array([(4 * i + a, 4 * i + b, 4 * i + d) for i in range(len(L)) for a, b, d in ((0, 1, 2), (0, 2, 3))])
        m = Mesh(V, f); m.recompute_normals(); w = np.repeat(np.array([[0.80 + 0.20 * r.random()] for _ in L]), 4, axis=0); m.c[:, :3] = np.repeat(np.array([(np.asarray(q[2], float)[:3] if not isinstance(q[2], int) else (np.array([0.93, 0.98, 1.0]) if q[2] == 0 else np.ones(3))) for q in L]), 4, axis=0) * w; ms.append(z2(m, z))
    return ms + [Sp(0.030, 0.030, 0.014, s * 0.395, t * 0.445, 0.034, 0, H("#F7F1E4"), 11, 6) for s in (-1, 1) for t in (-1, 1)]


def statue_hippocampe():
    """Un gardien du temple. Il monte la garde meme pendant la sieste."""
    k = 0.50; ms = [m.transform(S(k)) for m in A_.hippocampe_statue()]; out = []
    for m in ms:
        if m.uv2[:, 1].max() > 0.5: m.uv2[:, 0] = 3; m.c[:, :3] = 1.0; out.append(m)
        else: out += zoner([m], 1)
    for m in out[1:3]: m.uv2[:, 0] = 2
    return out


def couronne_bernard():
    """La couronne du Roi Bernard, sur son coussin. Il l'a donnee sans rancune : elle le grattait."""
    ms = [B(0.42, 0.120, 0.42, 0, 0.0, 0, 1, None, 0.058, 4)] + [Sp(0.026, 0.026, 0.026, x, 0.060, z, 3, None, 10, 7) for x in (-0.205, 0.205) for z in (-0.205, 0.205)]; q = np.linspace(0, 2 * PI, 37); y = 0.125
    ms += [Tu([(cos(a) * 0.135, y + 0.016, sin(a) * 0.135) for a in q], 0.020, 2, None, 8, caps=False), Tu([(cos(a) * 0.137, y + 0.058, sin(a) * 0.137) for a in q], 0.012, 2, None, 7, caps=False), La([(0.132, 0), (0.142, 0.070)], 0, y, 0, 2, None, 36), La([(0.124, 0.070), (0.120, 0)], 0, y, 0, 2, None, 36)]
    for k in range(6): a = k * PI / 3; P = np.array([cos(a), 0, sin(a)]); ms += [Tu([tuple(P * 0.136 + [0, y + 0.05, 0]), tuple(P * 0.160 + [0, y + 0.170, 0])], [0.030, 0.007], 2, None, 8, n=4), Sp(0.022, 0.022, 0.022, *(P * 0.163 + [0, y + 0.185, 0]), 0, (LUM, LUM_R, LUM_J)[k % 3], 11, 8, glow=0.75), Sp(0.015, 0.018, 0.010, *(np.array([cos(a + 0.52), 0, sin(a + 0.52)]) * 0.150 + [0, y + 0.036, 0]), 0, (LUM_R, LUM, LUM_V)[k % 3], 9, 6, glow=0.6)]
    return ms


VA = [["#7FE3E0", "#4E6C98", "#FFE58F"], ["#FF9ACB", "#5B4A78", "#FFF1C4"], ["#B99AFF", "#47407E", "#8FF0E6"], ["#8FC7FF", "#3F5E8E", "#FFFFFF"]]
MEUBLES = {
    "meduse_verre": (lampe_meduse, "Méduse de verre", "f", "lumiere", "partout", 620, {"corail_lumineux": 3, "encre_etoile": 1}, VA, "Elle éclaire sans piquer. On a vérifié deux fois.", dict(rond=True, rayon=0.18, petit=True, lum=[0, 0.40, 0, 1.1, 4.6, "#b8f2ff"])),
    "fauteuil_coquille": (fauteuil_coquille, "Fauteuil coquille", "m", "assise", "partout", 780, {"ecaille_abysse": 3, "eponge_abysse": 4, "perle_noire": 1}, [["#FFB3A0", "#FFF3E4", "#7FD0D9"], ["#B9A5F2", "#FFFFFF", "#FFD9E6"], ["#8FD8C8", "#FFF3D6", "#F2A0B8"], ["#F7E3C4", "#E8C36A", "#5B8FD0"]],
                          "Assis dedans, on entend la mer. Ou son voisin qui ronfle.", dict(assise=[[0, 0.04, 0, 0.025]])),
    "lanterne_abysse": (lanterne_abysse, "Lanterne des profondeurs", "f", "lumiere", "dehors", 560, {"corail_lumineux": 3, "cristal_marin": 1}, [["#3F6F8E", "#5E7FA8", "#7FF0E6"], ["#6B4F8E", "#7F6FA8", "#D9A8FF"], ["#4E7F6B", "#6F9A84", "#FFE58F"]],
                        "Au fond, elle attirait les curieux. Ici aussi.", dict(rond=True, rayon=0.24, lum=[0, 1.30, 0, 1.6, 6.2, "#a8f4ff"])),
    "table_corail": (table_corail, "Table de corail", "f", "table", "partout", 640, {"corail_lumineux": 2, "cristal_marin": 2, "bois_flotte": 3}, [["#F2789F", "#F2D9B0", "#FFF7F0"], ["#FF9A6A", "#D9C6A4", "#EAFBFF"], ["#8F7EE6", "#CFC6E6", "#FFF7F0"], ["#5FC4B4", "#F0DDB4", "#FFFFFF"]],
                     "Le goûter y a un petit goût de vacances.", dict(rond=True, surface=0.46)),
    "mosaique_poulpe": (mosaique_poulpe, "Mosaïque au poulpe", "f", "mur", "mur", 520, {"ecaille_abysse": 2, "encre_etoile": 2, "argile": 4}, [["#E0654F", "#7C9CC4", "#4FA9C9"], ["#8F7EE6", "#D9A83A", "#7FD0C0"], ["#F2A03D", "#5C6684", "#5B7BE0"]],
                        "Copiée sur un mur du temple. Le vrai poulpe demande des nouvelles.", {}),
    "statue_hippocampe": (statue_hippocampe, "Gardien hippocampe", "m", "deco", "dehors", 680, {"cristal_marin": 2, "caillou": 10, "argile": 4}, [["#A9C4E0", "#6F8FBC", "#6FF0E6"], ["#E9E1D2", "#C3B69E", "#FFE58F"], ["#8FBFA8", "#5F8F7A", "#FFB3D9"]],
                          "Il monte la garde, même pendant la sieste.", dict(rond=True, rayon=0.30)),
    "couronne_bernard": (couronne_bernard, "Couronne du Roi Bernard", "f", "deco", "partout", 0, {}, [["#A83A5E", "#F2C14E", "#FFE08A"], ["#3F5EA8", "#E9EEF7", "#FFE08A"], ["#2F7F6B", "#F2B27A", "#FFF1D6"]], "Il l'a donnée sans rancune : elle le grattait.", dict(petit=True, exclu=True)),
}


# --------------------------------------------------------------------------- l'equipement
def habits():
    from galerie_habits import lathe as lathe_, ring_at, MAIN, TRIM, LIGHT, bezier, feuille_, join, star_on
    import avatar as AV
    y0 = 0.825; a = np.linspace(0, 2 * PI, 41)

    def casque():
        """Le grand casque rond : un col de laiton, quatre boulons, une petite lampe sur le dessus."""
        R = 0.292; ms = [lathe_([(0.128, 0.604), (0.178, 0.598), (0.206, 0.618), (0.214, 0.648), (0.196, 0.662), (0.168, 0.650), (0.128, 0.640)], 40, None, "cloth", MAIN), ring_at(0.212, 0.634, 0.0, 0.0085, TRIM)]
        ms.append(sweep(np.stack([np.zeros(41), y0 + cos(a) * (R + 0.006), sin(a) * (R + 0.006)], 1)[np.r_[0:41]], 0.0085, 6, "cloth", MAIN, caps=False))      # l'arceau, d'avant en arriere
        ms.append(sweep(np.stack([sin(a) * 0.172, y0 - 0.012 + cos(a) * 0.150, np.sqrt(np.maximum((R + 0.006) ** 2 - (sin(a) * 0.172) ** 2 - (cos(a) * 0.150 - 0.012) ** 2, 0.0))], 1), 0.0125, 8, "cloth", MAIN, caps=False))      # la fenetre
        for q in np.linspace(0, 2 * PI, 9)[:-1]: x, y = sin(q) * 0.172, cos(q) * 0.150 - 0.012; ms.append(ellipsoid((0.0095, 0.0095, 0.0075), (x, y0 + y, np.sqrt((R + 0.016) ** 2 - x * x - y * y)), 8, 6, "cloth", TRIM))
        for s in (1, -1): ms += [ellipsoid((0.020, 0.044, 0.044), (s * (R + 0.002), y0, 0), 14, 10, "cloth", MAIN), ellipsoid((0.012, 0.026, 0.026), (s * (R + 0.016), y0, 0), 12, 8, "cloth", TRIM)]
        for q in np.radians((45, 135, 225, 315)): ms.append(ellipsoid((0.015, 0.012, 0.015), (sin(q) * 0.196, 0.660, cos(q) * 0.196), 9, 6, "cloth", TRIM))
        top = y0 + R; ms += [lathe_([(0.0, top - 0.004), (0.046, top - 0.008), (0.042, top + 0.020), (0.022, top + 0.030), (0.022, top + 0.050), (0, top + 0.052)], 18, None, "cloth", MAIN), ellipsoid((0.030, 0.026, 0.030), (0, top + 0.062, 0), 14, 9, "cloth", LIGHT)]
        return ms

    def corps(x, y, r, h, z=-0.158):
        """Une bouteille : le tube, son dome, son robinet."""
        ms = [lathe_([(0, y - h / 2), (r * 0.72, y - h / 2), (r, y - h / 2 + r * 0.42), (r, y + h / 2 - r * 0.55), (r * 0.66, y + h / 2 - r * 0.10), (r * 0.30, y + h / 2), (r * 0.30, y + h / 2 + 0.016), (0, y + h / 2 + 0.016)], 20, None, "cloth", MAIN)]
        ms += [lathe_([(r * 1.012, y - h * 0.20), (r * 1.06, y - h * 0.18), (r * 1.06, y - h * 0.08), (r * 1.012, y - h * 0.06)], 20, None, "cloth", TRIM), ellipsoid((r * 0.44, 0.013, r * 0.44), (0, y + h / 2 + 0.026, 0), 12, 8, "cloth", LIGHT)]
        for m in ms: m.translate(x, 0, z)
        return ms

    def sangles():
        ms = []
        for s in (1, -1): ms.append(sweep(bezier([(0.050 * s, 0.530, -0.112), (0.066 * s, 0.600, -0.030), (0.070 * s, 0.574, 0.064), (0.075 * s, 0.482, 0.094), (0.093 * s, 0.402, 0.050), (0.050 * s, 0.410, -0.118)], 18), 1.0, 4, "cloth", TRIM, section=None) if False else sweep(np.array(bezier([(0.050 * s, 0.530, -0.112), (0.066 * s, 0.600, -0.030), (0.070 * s, 0.574, 0.064), (0.075 * s, 0.482, 0.094), (0.093 * s, 0.402, 0.050), (0.050 * s, 0.410, -0.118)], 18)), 0.0085, 6, "cloth", TRIM))
        return ms + [feuille_([(-0.055, -0.085), (0.055, -0.085), (0.062, 0.085), (-0.062, 0.085)], 0.016, TRIM, T(0, 0.470, -0.118), 0.006)]

    def tuyau(x0, y0_, z=-0.158):
        """Le tuyau : de la bouteille jusqu'a l'epaule."""
        return [sweep(np.array(bezier([(x0, y0_, z), (0.105, y0_ + 0.035, z + 0.02), (0.148, 0.630, -0.060), (0.140, 0.640, 0.050), (0.100, 0.632, 0.108)], 20)), 0.0078, 6, "cloth", LIGHT)]

    def petite(): return corps(0, 0.470, 0.050, 0.200) + sangles() + tuyau(0.0, 0.590)
    def moyenne(): return corps(0, 0.462, 0.064, 0.285) + sangles() + tuyau(0.0, 0.626)
    def grande():
        ms = corps(0.066, 0.455, 0.060, 0.310) + corps(-0.066, 0.455, 0.060, 0.310) + sangles() + tuyau(0.066, 0.630)
        return ms + [sweep(np.array([(-0.066, 0.628, -0.158), (0.066, 0.628, -0.158)]), 0.011, 8, "cloth", LIGHT), ellipsoid((0.020, 0.020, 0.012), (0, 0.628, -0.174), 12, 8, "cloth", TRIM), star_on(0, 0.462, -0.232, 0.026, 180, LIGHT)]
    g = GLB(); st = {}
    for k, fn in {"hat_plongee": casque, "dos_bouteille_1": petite, "dos_bouteille_2": moyenne, "dos_bouteille_3": grande}.items():
        ms = join(fn())
        if k.startswith("hat_"):
            for m in ms: m.translate(0, -0.625, 0)
        st[k] = sum(m.tris() for m in ms); g.node(k, g.mesh(k, ms))
    g.save(os.path.join(ROOT, "assets/models/avatar_plongee.glb")); print("avatar_plongee", st)


def Cc(a, b, c): return {"a": a, "b": b, "c": c}


LAITON = [Cc("#E2B050", "#B9852F", "#FFE58F"), Cc("#E4574F", "#F2C66A", "#FFF1C4"), Cc("#3F8FB4", "#E2B050", "#BFF6FF"), Cc("#8F7EE6", "#E9D7A0", "#FFD9F2")]
METAL = [Cc("#F2B33D", "#3B3B4C", "#E9EEF7"), Cc("#3F8FD0", "#2F3F5E", "#FFE58F"), Cc("#E4574F", "#3B3B4C", "#FFF1DC"), Cc("#4FB08F", "#2F4F46", "#F2F0D8")]
B_ = "Chez Boréal"
HABITS = [
    dict(id="casque_plongee", slot="hat", name="Casque de plongée", cat="Sport", mesh="hat_plongee", scale=7.0, colors=LAITON, prix=1200, verrou=B_, plongeur=30, verre=[0.200, 0.286],
         desc="Tu respires 30 secondes de plus au fond de la mer. Il se met tout seul quand tu plonges depuis ton bateau."),
    dict(id="bouteille_petite", slot="bag", name="Petite bouteille d'air", cat="Sport", mesh="dos_bouteille_1", scale=7.0, colors=METAL, prix=1000, verrou=B_, plongeur=90, desc="Une minute et demie d'air en plus, à chaque plongée."),
    dict(id="bouteille_moyenne", slot="bag", name="Bouteille d'air", cat="Sport", mesh="dos_bouteille_2", scale=7.0, colors=METAL, prix=2800, verrou=B_, plongeur=180, desc="Trois minutes d'air en plus. De quoi faire le tour du jardin de corail."),
    dict(id="bouteille_grande", slot="bag", name="Double bouteille d'air", cat="Sport", mesh="dos_bouteille_3", scale=7.0, colors=METAL, prix=6500, verrou=B_, plongeur=360, desc="Six minutes d'air en plus. Les baleines commencent à te saluer."),
]


# --------------------------------------------------------------------------- le compagnon du temple
def poulpe():
    """Un tout petit poulpe : une grosse tete, huit bras qui font des vagues."""
    from galerie_betes import Bete, forme, bille, oeil, collier, ruban_, sweep as sw
    y0 = 0.350; o = [("Racine", None, (0, y0, 0)), ("Tete", "Racine", (0, y0 + 0.030, 0)), ("Yeux", "Tete", (0, y0 + 0.020, 0.105)), ("AileG", "Racine", (0.070, y0 - 0.050, 0.050)), ("AileD", "Racine", (-0.070, y0 - 0.050, 0.050)), ("Queue1", "Racine", (0, y0 - 0.050, 0)), ("Queue2", "Queue1", (0, y0 - 0.150, 0)), ("Collier", "Racine", (0, y0 - 0.046, 0))]
    b = Bete("poulpe", o, dict(genre="f", nage=1, hb=y0, ry=0.150))
    tete = lambda p: smin(sd_ellipsoid(p, (0, y0 + 0.052, -0.022), (0.126, 0.134, 0.126)), sd_ellipsoid(p, (0, y0 - 0.020, 0.012), (0.098, 0.064, 0.094)), 0.050)
    m = forme(tete, (-0.17, y0 - 0.12, -0.18), (0.17, y0 + 0.22, 0.15), 1300, lambda v, n: (v[:, 2] - 0.030) - 0.50 * np.abs(v[:, 0]) - 0.9 * np.maximum(v[:, 1] - y0 - 0.050, 0) - 0.02); b.dur("Tete", m)
    b.dur("Yeux", *[oeil(0.050 * s, y0 + 0.014, 0.104, 0.0235, (0.42, 0.05, 1), 1.12) for s in (1, -1)])
    w = sw(np.array([(0.018 * t, y0 - 0.022 - 0.007 * (1 - t * t), 0.1115) for t in np.linspace(-1, 1, 7)]), 0.0030, 5, "objet", H("#5B2F4A"), n=12); w.c[:, 3] = 1; b.dur("Tete", w)
    for s in (1, -1): b.dur("Tete", bille((0.018, 0.011, 0.006), (0.086 * s, y0 - 0.014, 0.086), H("#FF9AB0")))
    for k, (x, y, z, r) in enumerate(((0.050, 0.150, 0.045, 0.017), (-0.062, 0.128, 0.040, 0.013), (0.020, 0.180, -0.010, 0.020), (-0.040, 0.166, -0.050, 0.016), (0.086, 0.100, -0.050, 0.018), (-0.098, 0.080, -0.020, 0.015))):      # des taches qui brillent
        q = np.array([x, y - 0.052, z + 0.022]); q = q / np.linalg.norm(q / np.array([0.126, 0.134, 0.126])); b.dur("Tete", bille((r, r, r * 0.55), tuple(q * 0.985 + np.array([0, y0 + 0.052, -0.022])), H("#FFFFFF"), 3, 10, 6, 0.55))
    for k in range(8):                                                                    # huit bras : deux saluent, six ondulent
        a = 2 * PI * (k + 0.5) / 8; av = k in (0, 7); L = 0.205; pts = [(sin(a) * (0.058 + 0.105 * t) + 0.010 * sin(7 * t + k), y0 - 0.050 - L * (t - 0.42 * t ** 3), cos(a) * (0.052 + 0.105 * t) + 0.010 * cos(6 * t + k)) for t in np.linspace(0, 1, 9)]
        q = ruban_(pts, [0.0290, 0.0270, 0.0245, 0.0220, 0.0190, 0.0155, 0.0120, 0.0085, 0.0050], 1, 8, 18)
        if av: b.dur("AileG" if a < PI else "AileD", q)
        else: b.souple(q, {"Queue1": ((0, y0 - 0.05, 0), (0, y0 - 0.12, 0), 0.06), "Queue2": ((0, y0 - 0.16, 0), (0, y0 - 0.24, 0), 0.06)}, 3.0)
    return b.dur("Collier", collier((0, y0 - 0.046, 0.004), 0.094, 0.090, 0.0))


BETE = {"nom": "Petit poulpe", "genre": "m", "cle": "abysses", "cadeau": True, "cri": "bulle", "ton": 1.25, "desc": "Il gardait le coffre du temple. Maintenant, c'est toi qu'il garde.", "robe": [21, 10, 12], "aime": ["biscuit_os", "poisson_grille", "soupe_algues", "sorbet_arc"], "mange": ["plat", "poisson", "fruit"],
        "trouve": [["coquillage_nacre", 5, 0], ["algue", 5, 0], ["etoile_de_mer", 4, 0], ["corail", 4, 1], ["corail_lumineux", 3, 2], ["ecaille_abysse", 2, 3], ["cristal_marin", 2, 4], ["perle_noire", 1, 5]], "magie": [["bulles", 0, 0.16, 0, 0.22, "#d8f5ff", "#bfeaff", 6]]}
PELAGE = ["Grenadine", "#F0705E"]


def fiches():
    D = os.path.join(ROOT, "data"); lire = lambda n: json.load(open(os.path.join(D, n + ".json"), encoding="utf-8"))
    p = os.path.join(D, "wardrobe.json"); w = json.load(open(p, encoding="utf-8")); ids = {i["id"]: k for k, i in enumerate(w["items"])}
    for h in HABITS:
        if h["id"] in ids: w["items"][ids[h["id"]]] = h
        else: w["items"].append(h)
    open(p, "w", encoding="utf-8").write(json.dumps(w, ensure_ascii=False, separators=(",", ":")))
    c = lire("compagnons")
    if PELAGE[0] not in [q[0] for q in c["pelages"]]: c["pelages"].append(PELAGE)
    BETE["robe"][0] = [q[0] for q in c["pelages"]].index(PELAGE[0]); c["especes"]["poulpe"] = BETE; json.dump(c, open(os.path.join(D, "compagnons.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)


def main(only=()):
    tout = not only; D = os.path.join(ROOT, "data"); lire = lambda n: json.load(open(os.path.join(D, n + ".json"), encoding="utf-8")); meubles, objets = lire("meubles"), lire("objets"); F = meubles["objets"]
    if tout or "sac" in only:
        sac = {}
        for k, q in SAC.items(): semer_(k); sac[k] = cfinish(q[0]())
        print("abysses_sac", save_static(os.path.join(ROOT, "assets/models/abysses_sac.glb"), sac))
    for k, (fn, nom, gen, typ, val, desc, ex) in SAC.items(): objets[k] = dict(nom=nom, type=typ, valeur=val, mesh=k, glb="abysses_sac", desc=desc, genre=gen, **ex)
    pose = {}
    for k, (fn, nom, gen, cat, lieu, prix, rec, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="abysses")
        if tout or "meubles" in only: semer_(k); m = mfinish(fn(), wall=True) if cat == "mur" and "wall" in mfinish.__code__.co_varnames else mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=15, recette=rec, desc=desc, var=var); d.update(ex); F[k] = d
    if pose: print("meubles_abysses", save_static(os.path.join(ROOT, "assets/models/meubles_abysses.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); J_.ecrire(os.path.join(D, "objets.json"), objets); print({k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})
    if tout or "habits" in only: habits()
    if tout or "bete" in only:
        p = os.path.join(D, "betes_points.json"); pts = json.load(open(p)); pts["poulpe"] = poulpe().ecrire(); json.dump(pts, open(p, "w"), ensure_ascii=False, indent=1)
    fiches()


if __name__ == "__main__":
    main(sys.argv[1:])
