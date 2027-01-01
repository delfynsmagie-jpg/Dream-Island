"""Les deux iles du bout du monde : le volcan et la grande montagne. Leur decor, leurs portes, l'interieur de la Forge et du Palais de
glace, et tout ce qui les garde. Les pieces d'un donjon portent les memes noms et font les memes tailles que celles du manoir.

python3 tools/art/cimes.py [volcan] [froid] [forge] [glacier]      (sans rien : tout)
Sorties : assets/models/volcan.glb, froid.glb, forge.glb, glacier.glb
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from defis import *  # noqa: E402,F403
from defis import B, Cy, Sp, Tu, Ex, St, La, H, finish, mixc, plat_rect, PI, OUT, OR, INK, CREME, MIEL, ROSE  # noqa: E402
from meshlib import Mesh, T, S, Rx, Ry, Rz, F32, sdf_mesh, sd_ellipsoid, sd_capsule, sd_box, sd_torus, sd_tube, smin, smax, save_static, merge, grid_faces, smoothstep, ellipsoid  # noqa: E402
from meubles import z2  # noqa: E402
from abysses import bruit, ruban, couronne  # noqa: E402

A = lambda h: np.asarray(H(h), float)
BASALTE, BASALTE_F, BASALTE_C = A("#4A3D4C"), A("#2C2333"), A("#7A6572")
LAVE, LAVE_C, LAVE_F = A("#FF7A2E"), A("#FFD66B"), A("#E2452B")
FER, FER_F, BRONZE = A("#5E5A6E"), A("#3A3547"), A("#C98A4A")
NEIGE, NEIGE_O, GLACE, GLACE_C, GLACE_F = A("#F4F9FF"), A("#C9DAF0"), A("#8FCBEE"), A("#D5F2FF"), A("#4F86C2")
BLANC = A("#FFFFFF"); cos, sin = np.cos, np.sin


def bosses(p, pas, graine, k=1.0):
    """Un relief doux et irregulier, pour la roche."""
    r = np.random.default_rng(graine); f = r.uniform(0.6, 1.4, (4, 3)) / pas; h = r.uniform(0, 6.28, 4); return k * 0.25 * sum(np.sin(p @ f[i] + h[i]) * np.cos(p @ f[(i + 1) % 4][::-1] + h[(i + 2) % 4]) for i in range(4))


def peindre(m, bas, haut, creux=None, y0=0.0, y1=1.0):
    t = np.clip((m.v[:, 1:2] - y0) / max(y1 - y0, 1e-3), 0, 1); c = mixc(bas, haut, t); m.c[:, :3] = c if creux is None else c; return m


# ------------------------------------------------------------------------------------------------------------ le volcan, dehors
HAUT_VOLCAN = 17.5
# les coulees du cratere : angle, ou elles s'arretent (0 : au pied), demi-largeur en haut, au milieu, en bas. La premiere nourrit la riviere de lave
COULEES = ((2.376, -0.042, 0.70, 0.62, 1.72), (0.75, 0.30, 0.50, 0.40, 0.16), (3.6, 0.22, 0.46, 0.36, 0.15), (5.2, 0.35, 0.44, 0.34, 0.14), (1.35, 0.55, 0.34, 0.26, 0.12))


def flanc_volcan(p):
    """La forme du cone, en champ de distance."""
    H0 = HAUT_VOLCAN; r = np.hypot(p[:, 0], p[:, 2]); a = np.arctan2(p[:, 2], p[:, 0]); y = np.clip(p[:, 1] / H0, 0, 1.2); R = 8.3 * np.clip(1 - y, 0, None) ** 1.22 + 3.2 + 0.75 * np.sin(a * 7 + 1.2 * np.sin(a * 2)) * (1 - y * 0.7) + 0.35 * np.sin(a * 13 + y * 5)
    d = (r - R) * 0.62; d = smax(d, p[:, 1] - H0 + 0.5 * np.sin(a * 3 + 0.8) + 0.3 * np.sin(a * 5), 0.5); d = smax(d, -(np.hypot(r / 2.7, (p[:, 1] - H0 - 0.7) / 3.3) - 1) * 2.4, 0.35)
    d = d + bosses(p, 1.5, 4, 0.55); return smax(d, -sd_box(p, (0, 1.2, 10.9), (1.75, 2.3, 4.2), 0.5), 0.35)


def sur_le_flanc(q, y):
    """Le point de la roche, vu de dehors, dans cette direction et a cette hauteur."""
    rs = np.linspace(15.5, 1.0, 1160); d = flanc_volcan(np.stack([np.cos(q) * rs, np.full_like(rs, y), np.sin(q) * rs], 1)); k = int(np.argmax(d < 0)); k = max(k, 1)
    g = rs[k - 1] + (rs[k] - rs[k - 1]) * np.clip(d[k - 1] / max(d[k - 1] - d[k], 1e-6), 0, 1); return np.array([np.cos(q) * g, y, np.sin(q) * g])


def trace_coulee(a0, bas, n=46):
    """Le milieu d'une coulee, de la levre du cratere jusqu'en bas : elle serpente un peu, collee a la roche."""
    out = []
    for t in np.linspace(0, 1, n):
        y = (0.955 + (bas - 0.955) * t) * HAUT_VOLCAN; q = a0 + (0.085 * np.sin(t * 9 + a0) + 0.03 * np.sin(t * 21)) * min(1.0, (1 - t) * 4); out.append((t, q, sur_le_flanc(q, y)))
    return out


def coulees():
    """Des rubans poses sur la roche, habilles par la matiere de la lave (shaders/lave.gdshader) : UV.y en metres, COLOR.g la pente, COLOR.a la force."""
    ms = []; COUPE = (-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0)
    for a0, bas, w0, w1, w2 in COULEES:
        V, C, UV = [], [], []; far = 0.0; last = None
        for t, q, m in trace_coulee(a0, bas):
            far += 0.0 if last is None else float(np.linalg.norm(m - last)) * 0.6; last = m; w = float(np.interp(t, [0, 0.55, 0.86, 1], [w0, w1, w1 * 1.1 if w2 > 1 else (w1 + w2) / 2, w2])); w *= 1 + 0.10 * np.sin(t * 31 + a0); g = np.hypot(m[0], m[2])
            for c in COUPE:
                p = sur_le_flanc(q + c * w / g, m[1]); o = p / max(np.linalg.norm(p * [1, 0, 1]), 1e-6) * [1, 0, 1]; V.append(p + (o * 0.9 + [0, 0.35, 0]) * (0.11 * (1 - c * c) + 0.02)); UV.append((0.5 + 0.5 * c, far)); C.append((1, 0.62 if t < 0.9 or w2 < 1 else 0.62 * (1 - t) * 10, 1, 1.0 if w2 > 1 else float(np.clip((1 - t) * 2.6, 0, 1))))
        k = len(COUPE); F = []
        for r in range(len(V) // k - 1):
            for c in range(k - 1): q = r * k + c; F += [(q, q + k, q + 1), (q + 1, q + k, q + k + 1)]
        V = np.array(V); F = np.array(F); n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); mid = V[F].mean(1)
        if ((mid * [1, 0, 1]) * n).sum() < 0: F = F[:, ::-1]
        m = Mesh(V, F, uv=np.array(UV), c=np.array(C), mat="objet"); m.recompute_normals(); ms.append(m)
    return ms


def cime_volcan():
    """Le cone : des cotes de lave figee, une bouche rouge, et l'entree creusee dans son flanc. Les coulees sont a part (coulees)."""
    H0 = HAUT_VOLCAN
    m = sdf_mesh(flanc_volcan, (-13.6, -1.5, -13.6), (13.6, 18.8, 13.6), 0.50, 6400, "objet", BLANC, ao=1.1, project=3); v = m.v; a = np.arctan2(v[:, 2], v[:, 0]); y = np.clip(v[:, 1] / H0, 0, 1)
    c = mixc(BASALTE_F, BASALTE_C, np.clip(0.25 + 0.75 * m.n[:, 1:2] + 0.25 * np.sin(a[:, None] * 9 + y[:, None] * 6), 0, 1)); c = mixc(c, A("#8C4A44"), np.clip((y[:, None] - 0.62) * 1.7, 0, 0.75))
    for a0, bas, w0, w1, w2 in COULEES:                                                     # la roche rougit le long des coulees
        pts = np.array([p for _, _, p in trace_coulee(a0, bas)]); d = np.min(np.linalg.norm(v[:, None, :] - pts[None], axis=2), axis=1); c = mixc(c, A("#9A3A26"), (0.72 * np.exp(-np.clip(d - w1, 0, None) / 0.75))[:, None] * (np.clip((v[:, 1:2] / H0 - bas) * 5 + 0.35, 0, 1)))
    m.c[:, :3] = c * m.c[:, :3] if m.c[:, :3].mean() < 0.99 else c
    return [z2(m)]


def cratere():
    """Le lac de lave, tout en haut, et sa lueur."""
    return [Cy(2.9, 2.9, 0.06, 0, 15.6, 0, 0, LAVE, 30, glow=1.0), Cy(1.9, 1.9, 0.06, 0.2, 15.66, 0.1, 0, LAVE_C, 26, glow=1.0)] + [Sp(0.42, 0.20, 0.34, cos(q) * 1.9, 15.72, sin(q) * 1.7, 0, BASALTE_F, 9, 5) for q in (0.4, 2.0, 3.9, 5.1)]


def prisme(h, r, n=6, c=None, tilt=(0, 0), top=0.0):
    m = La([(0, 0), (r, 0), (r * 0.97, h - 0.05), (r * 0.86, h), (0, h + top)], 0, 0, 0, 0, BLANC, n, M=Rx(tilt[0]) @ Rz(tilt[1])); c = BASALTE if c is None else c; m.c[:, :3] = mixc(c * 0.62, c * 1.25, np.clip(m.v[:, 1:2] / max(h, 0.1), 0, 1)).clip(0, 1); return m


def colonnes(graine=1, n=13, R=1.0, h0=0.6, h1=2.6):
    """Des orgues de basalte : des colonnes serrees comme des crayons."""
    r = np.random.default_rng(graine); ms = []
    for i in range(n):
        q = i * 2.39996; d = np.sqrt(i / n) * R; h = h0 + (h1 - h0) * (1 - d / (R * 1.15)) * r.uniform(0.7, 1.1); m = prisme(h, 0.235, 6, mixc(BASALTE_F, BASALTE_C, r.uniform(0.2, 0.7))); m.transform(T(cos(q) * d, -0.15, sin(q) * d) @ Ry(r.uniform(0, 60))); ms.append(m)
    return ms


def arbre_brule(graine=1, h=2.3):
    """Un arbre noir, avec encore quelques braises au bout des branches."""
    r = np.random.default_rng(graine); ms = [Tu([(0, -0.1, 0), (0.06, h * 0.35, 0.03), (-0.04, h * 0.7, 0), (0.05, h, 0.04)], [0.19, 0.14, 0.09, 0.035], 0, A("#33293A"), 8, n=12)] + [Tu([(0, 0.12, 0), (cos(q) * 0.26, 0.02, sin(q) * 0.26), (cos(q) * 0.42, -0.08, sin(q) * 0.42)], [0.09, 0.03], 0, A("#33293A"), 6, n=6) for q in (0.3, 2.3, 4.2)]
    for k in range(7):
        q = k * 2.4 + r.uniform(-0.3, 0.3); y = h * (0.42 + 0.075 * k); L = 0.75 * (1.1 - 0.09 * k); d = np.array([cos(q), 0, sin(q)]); P = [np.array([0, y, 0]), d * L * 0.55 + [0, y + 0.20, 0], d * L + [0, y + 0.52, 0]]; ms.append(Tu([tuple(p) for p in P], [0.065, 0.045, 0.014], 0, A("#3B3042"), 6, n=8))
        for s in (-1, 1): e = np.array([cos(q + s * 0.7), 0.6, sin(q + s * 0.7)]) * 0.28; ms.append(Tu([tuple(P[1]), tuple(P[1] + e)], [0.028, 0.008], 0, A("#3B3042"), 5, n=4)); ms.append(Sp(0.040, 0.040, 0.040, *(P[1] + e), 0, LAVE if (k + s) % 3 else LAVE_C, 7, 5, glow=1.0))
        ms.append(Sp(0.050, 0.050, 0.050, *P[2], 0, LAVE, 7, 5, glow=1.0))
    return ms


def fumerolle():
    """Un petit cone qui fume."""
    return [La([(0.02, 0.30), (0.16, 0.34), (0.22, 0.42), (0.34, 0.30), (0.56, 0.08), (0.78, -0.08)], 0, 0, 0, 0, BASALTE, 16), Cy(0.17, 0.17, 0.04, 0, 0.30, 0, 0, LAVE, 14, glow=1.0)] + [Sp(0.10 + 0.03 * (k % 2), 0.08, 0.10, cos(k * 1.3) * 0.72, 0.0, sin(k * 1.3) * 0.72, 0, mixc(BASALTE_F, BASALTE_C, 0.2 * k), 8, 5) for k in range(5)]


def pont_basalte():
    """Un pont de dalles noires : un metre de long, on le met a la taille."""
    ms = []; r = np.random.default_rng(5)
    for k in range(4): z = -0.375 + 0.25 * k; ms += [B(1.86, 0.20, 0.235, 0, -0.17, z, 0, mixc(BASALTE, BASALTE_C, r.uniform(0, 0.6)), 0.03)] + [B(0.20, 0.30, 0.20, s * 0.90, -0.06, z, 0, mixc(BASALTE_F, BASALTE, r.uniform(0, 1)), 0.04) for s in (-1, 1)]
    return ms


def brasero():
    """Une grande vasque de pierre sur trois griffes. Eteinte depuis tres longtemps."""
    ms = [La([(0, 0), (0.72, 0), (0.70, 0.12), (0.50, 0.18), (0.30, 0.24), (0.24, 0.56), (0.34, 0.72), (0.74, 0.92), (0.86, 1.10), (0.78, 1.14), (0.62, 1.00), (0, 0.90)], 0, 0, 0, 0, BASALTE_C, 24)]
    for k in range(3): q = k * 2 * PI / 3 + PI / 2; ms.append(Tu([(cos(q) * 0.30, 0.62, sin(q) * 0.30), (cos(q) * 0.66, 0.52, sin(q) * 0.66), (cos(q) * 0.80, 0.10, sin(q) * 0.80)], [0.085, 0.07, 0.05], 0, BRONZE, 8, n=9))
    ms += [Tu([(cos(q) * 0.84, 1.12, sin(q) * 0.84) for q in np.linspace(0, 2 * PI, 33)], 0.045, 0, BRONZE, 7, caps=False)] + [Sp(0.16, 0.10, 0.14, cos(k * 2.4) * 0.12 * (k ** 0.5), 0.98 + 0.03 * (k % 3), sin(k * 2.4) * 0.12 * (k ** 0.5), 0, A("#2B222F"), 9, 6) for k in range(14)]
    return ms


def flamme(h=1.3):
    """Un feu bien vif : trois langues l'une dans l'autre."""
    ms = []
    for r, k, c in ((0.46, 1.0, LAVE_F), (0.33, 0.78, LAVE), (0.20, 0.52, LAVE_C)): ms.append(La([(0, 0), (r * 0.80, 0.02), (r, h * k * 0.22), (r * 0.72, h * k * 0.50), (r * 0.34, h * k * 0.78), (0.004, h * k)], 0, 0, 0, 0, c, 13, glow=1.0))
    for s, q in ((0.50, 0.6), (0.42, 2.7), (0.46, 4.6)): ms.append(La([(0, 0), (0.15, 0.03), (0.17, 0.18), (0.07, 0.42), (0.003, 0.62)], cos(q) * 0.27, 0.0, sin(q) * 0.27, 0, LAVE, 9, glow=1.0, M=Rx(sin(q) * 16) @ Rz(-cos(q) * 16) @ S(1, s * 1.6, 1)))
    return ms


def facade_volcan():
    """L'entree : deux piliers de basalte, un linteau en gueule de dragon, trois anneaux qui s'allumeront."""
    ms = []
    for s in (-1, 1):
        ms += [m.transform(T(s * 2.05, 0, 0.1)) for m in colonnes(7 + s, 9, 0.62, 2.4, 3.9)] + [B(0.62, 0.34, 0.62, s * 1.62, 0, 0.35, 0, BASALTE_C, 0.06), B(0.46, 2.55, 0.46, s * 1.62, 0.30, 0.35, 0, BASALTE, 0.05), B(0.66, 0.26, 0.66, s * 1.62, 2.80, 0.35, 0, BASALTE_C, 0.05)] + [B(0.10, 1.70, 0.02, s * 1.62, 0.70, 0.585, 0, LAVE, 0.01, glow=0.9)]
    a = np.linspace(0, PI, 15); ms.append(Ex([(cos(q) * 2.15, 2.95 + sin(q) * 1.20) for q in a] + [(cos(q) * 1.36, 2.60 + sin(q) * 0.62) for q in a[::-1]], 0.62, 0, 0, 0.35, 0, BASALTE, 0.06))
    # la tete : deux yeux, deux cornes, des dents
    for s in (-1, 1): ms += [Sp(0.20, 0.15, 0.12, s * 0.62, 3.62, 0.70, 0, LAVE_C, 13, 9, glow=1.0), Sp(0.06, 0.13, 0.05, s * 0.62, 3.62, 0.80, 0, A("#3A1D22"), 8, 6), Tu([(s * 1.05, 3.85, 0.45), (s * 1.62, 4.45, 0.40), (s * 1.70, 5.10, 0.62)], [0.24, 0.17, 0.04], 0, A("#E9D9BF"), 9, n=12), Tu([(s * 0.36, 3.84, 0.70), (s * 0.92, 3.98, 0.66)], [0.09, 0.05], 0, BASALTE_F, 7, n=4)]
    ms += [La([(0.11, 0), (0.02, -0.36)][::-1], x, 3.24 - 0.55 * (x / 1.4) ** 2, 0.60, 0, A("#F3E8D2"), 8) for x in np.linspace(-1.0, 1.0, 7)]
    return ms + [Sp(0.055, 0.05, 0.05, s * 0.16, 3.42, 0.72, 0, A("#1F1723"), 8, 6) for s in (-1, 1)]


def rune():
    """Un anneau grave dans la pierre : il s'allume quand son brasero brule."""
    return [Tu([(cos(q) * 0.17, sin(q) * 0.17, 0) for q in np.linspace(0, 2 * PI, 25)], 0.030, 0, BLANC, 6, caps=False, glow=1.0), Sp(0.075, 0.075, 0.03, 0, 0, 0, 0, BLANC, 12, 7, glow=1.0)]


def battant_pierre(c, clair, rivet):
    ms = [B(1.36, 2.78, 0.22, 0.68, 0, 0, 0, c, 0.03)] + [B(1.20, 0.10, 0.04, 0.68, y, 0.12, 0, clair, 0.015) for y in (0.25, 1.32, 2.42)] + [B(0.10, 2.45, 0.04, x, 0.15, 0.12, 0, clair, 0.015) for x in (0.14, 1.22)]
    return ms + [Sp(0.05, 0.05, 0.03, x, y, 0.15, 0, rivet, 8, 6) for x in (0.14, 1.22) for y in (0.30, 1.37, 2.47)] + [Tu([(1.10 + cos(q) * 0.11, 1.05 + sin(q) * 0.11, 0.17) for q in np.linspace(0, 2 * PI, 19)], 0.025, 0, rivet, 6, caps=False)]


def forge_dehors():
    """Chez Escarbille : un toit de tole, une cheminee qui ronfle, une enclume, et une baignoire de lave."""
    ms = [B(3.0, 0.12, 2.2, 0, 0, -0.35, 0, BASALTE, 0.03)] + [B(0.16, 2.0, 0.16, x, 0.1, z, 0, A("#6B4A3A"), 0.03) for x in (-1.35, 1.35) for z in (-1.30, 0.62)]
    ms += [B(3.0, 1.70, 0.14, 0, 0.10, -1.34, 0, A("#5E4F63"), 0.02), B(0.14, 1.70, 1.0, -1.38, 0.10, -0.82, 0, A("#5E4F63"), 0.02)] + [B(0.52, 0.045, 2.55, -1.42 + 0.565 * k, 2.12 + 0.012 * (k % 2), -0.32, 0, mixc(A("#C4523C"), A("#E07A4E"), 0.5 * (k % 2)), 0.015, M=Rx(7)) for k in range(6)]
    ms += [B(0.95, 1.05, 0.80, 0.85, 0.10, -0.82, 0, BASALTE_C, 0.05), B(0.62, 0.42, 0.10, 0.85, 0.40, -0.40, 0, A("#3A1D22"), 0.06), B(0.50, 0.30, 0.10, 0.85, 0.42, -0.375, 0, LAVE, 0.08, glow=1.0), La([(0.36, 0), (0.24, 0.9), (0.22, 2.0), (0.28, 2.05), (0.28, 2.2), (0.17, 2.2)], 0.85, 1.12, -0.86, 0, BASALTE, 14)]
    ms += [Cy(0.24, 0.30, 0.42, -0.35, 0.12, -0.15, 0, A("#6B4A3A"), 12), B(0.50, 0.12, 0.22, -0.35, 0.62, -0.15, 0, FER, 0.03), B(0.26, 0.10, 0.16, -0.35, 0.54, -0.15, 0, FER_F, 0.02), La([(0.10, 0), (0.0, 0.30)], -0.62, 0.68, -0.15, 0, FER, 8, M=Rz(90))]
    ms += [La([(0, 0), (0.52, 0), (0.60, 0.42), (0.66, 0.46), (0.60, 0.50), (0.52, 0.42), (0, 0.38)], -0.95, 0.10, -0.80, 0, BRONZE, 20), Cy(0.51, 0.51, 0.03, -0.95, 0.48, -0.80, 0, LAVE, 18, glow=1.0)] + [Tu([(-0.30 + 0.2 * k, 1.55, -1.25), (-0.30 + 0.2 * k, 1.15, -1.22)], 0.018, 0, A("#8A5A3E"), 5, n=2) for k in range(3)] + [B(0.14, 0.09, 0.08, -0.30 + 0.2 * k, 1.06, -1.22, 0, FER, 0.015) for k in range(3)]
    return ms


# ------------------------------------------------------------------------------------------------------------ la grande montagne, dehors
def cime_froid():
    """La montagne : trois pics, des murs de glace, de la neige jusqu'en bas, et une grande gueule bleue."""
    pics = [(0.6, -1.6, 35.0, 10.2), (-9.4, 0.2, 20.5, 7.4), (10.0, -1.4, 24.5, 7.8), (4.4, -7.0, 27.0, 8.2), (-4.8, 4.8, 13.5, 6.0), (5.6, 5.0, 10.8, 5.6)]
    def fn(p):
        d = None; Rb = 0
        for i, (x, z, h, r) in enumerate(pics):
            q = np.hypot(p[:, 0] - x, p[:, 2] - z); a = np.arctan2(p[:, 2] - z, p[:, 0] - x); y = np.clip(p[:, 1] / h, -0.1, 1.15); R = r * np.sign(1 - y) * np.abs(1 - y) ** 0.92 * (1 + 0.13 * np.sin(a * 3 + i * 2.1 + y * 1.5) + 0.07 * np.sin(a * 5 - i)) + 0.05; e = (q - R) * (0.36 if i in (0, 2, 3) else 0.46); Rb = R if d is None else np.where(e < d, R, Rb); d = e if d is None else smin(d, e, 0.22)
        ar = np.abs(np.sin(p[:, 0] * 0.55 + p[:, 1] * 0.33 + bosses(p, 2.0, 9, 4.0))) + np.abs(np.sin(p[:, 2] * 0.55 - p[:, 1] * 0.38 + bosses(p, 2.0, 5, 4.0))); w = np.clip(Rb / 3.4, 0.06, 1.0); d = d + w * (0.34 * (1 - ar * 0.8)) + w * 0.16 * np.abs(np.sin(p[:, 1] * 0.5 + bosses(p, 2.4, 3, 3.0))) + w * bosses(p, 0.9, 11, 0.25); return smax(d, -sd_box(p, (0, 1.4, 11.4), (1.85, 2.5, 4.6), 0.6), 0.3)
    m = sdf_mesh(fn, (-19, -1.5, -18), (19.5, 34.6, 18), 0.62, 9000, "objet", BLANC, ao=1.2, project=3); n = m.n[:, 1:2]; y = np.clip(m.v[:, 1:2] / 34.0, 0, 1); h = 0.5 + 0.5 * np.sin(m.v[:, 1:2] * 1.3 + bosses(m.v, 2.4, 3, 3.0)[:, None])
    c = mixc(mixc(A("#4F6FA8"), A("#8FB4DE"), h), NEIGE, np.clip((n - 0.40 + 0.30 * (y - 0.35)) * 4.5, 0, 1)); m.c[:, :3] = c * np.clip(m.c[:, :3], 0.60, 1); ms = [z2(m)]
    r = np.random.default_rng(6)                                                          # de grandes lames de glace, au pied
    for k in range(16): q = 0.55 + k * 2 * PI / 16.5; R = 12.4 + r.uniform(-0.5, 1.2); h = r.uniform(1.4, 4.4); ms.append(eclat_glace(h, 0.42 + 0.10 * h, T(cos(q) * R, -0.3, sin(q) * R) @ Ry(r.uniform(0, 90)) @ Rx(r.uniform(-14, 14)) @ Rz(r.uniform(-14, 14))) if not (abs(cos(q) * R) < 3.4 and sin(q) > 0) else Sp(0.4, 0.2, 0.4, cos(q) * R + 4, 0, sin(q) * R, 0, NEIGE, 9, 5))
    return ms


def eclat_glace(h, r, M, n=5, glow=0.25):
    m = La([(0, 0), (r, 0), (r * 0.92, h * 0.55), (r * 0.30, h * 0.92), (0.004, h)], 0, 0, 0, 0, BLANC, n, glow=glow, M=None); t = np.clip(m.v[:, 1:2] / h, 0, 1); m.c[:, :3] = mixc(GLACE_F, GLACE_C, t); m.transform(M); return m


def stalagmites(graine=1, n=7, R=0.8, h1=2.2):
    r = np.random.default_rng(graine); ms = []
    for i in range(n): q = i * 2.4; d = np.sqrt(i / n) * R; h = h1 * (1 - 0.72 * d / R) * r.uniform(0.75, 1.1); ms.append(eclat_glace(h, 0.13 + 0.10 * h, T(cos(q) * d, -0.12, sin(q) * d) @ Rx(sin(q) * d * 18) @ Rz(-cos(q) * d * 18) @ Ry(r.uniform(0, 72))))
    return ms + [Sp(R * 1.05, 0.16, R * 1.0, 0, 0, 0, 0, NEIGE, 16, 7)]


def arche_glace():
    """Une arche de glace, avec des dents."""
    P = [(cos(q) * 2.3, sin(q) * 2.7 - 0.3, 0.12 * sin(q * 5)) for q in np.linspace(0, PI, 17)]; ms = [Tu(P, [0.62, 0.42, 0.34, 0.42, 0.62], 0, BLANC, 9, n=26, glow=0.2)]; m = ms[0]; m.c[:, :3] = mixc(GLACE_F, GLACE_C, np.clip(m.v[:, 1:2] / 2.6, 0, 1))
    ms += [La([(0.10, 0), (0.004, -(0.35 + 0.3 * ((k * 7) % 4) / 3))][::-1], x, 2.18 - 0.42 * abs(x) ** 1.6 * 0.5, 0, 0, GLACE_C, 6, glow=0.3) for k, x in enumerate(np.linspace(-1.3, 1.3, 8))]
    return ms + [Sp(0.55, 0.16, 0.42, cos(q) * 2.3, sin(q) * 2.7 + 0.02, 0, 0, NEIGE, 12, 6) for q in (0.9, 1.3, 1.7, 2.2)] + [Sp(0.95, 0.20, 0.8, s * 2.35, 0, 0, 0, NEIGE, 14, 6) for s in (-1, 1)]


def bonhomme():
    """Un bonhomme de neige grand comme une armoire. Il a un avis sur tout."""
    ms = [Sp(0.82, 0.74, 0.78, 0, 0.62, 0, 0, NEIGE, 20, 13), Sp(0.60, 0.55, 0.58, 0, 1.62, 0, 0, NEIGE, 18, 12), Sp(0.44, 0.42, 0.43, 0, 2.38, 0, 0, NEIGE, 17, 12)]
    ms += [Sp(0.05, 0.06, 0.04, s * 0.15, 2.48, 0.39, 0, INK, 8, 6) for s in (-1, 1)] + [La([(0.075, 0), (0.004, 0.46)], 0, 2.36, 0.40, 0, A("#F28B3C"), 9, M=Rx(88))] + [Sp(0.05, 0.05, 0.04, 0.02 * k, 1.38 + 0.24 * k, 0.55 - 0.02 * k, 0, A("#C4523C"), 9, 6) for k in range(3)]
    ms += [Tu([(cos(q) * 0.42, 2.02 + 0.03 * sin(q * 3), sin(q) * 0.42) for q in np.linspace(0, 2 * PI, 25)], 0.10, 0, A("#E2574C"), 8, caps=False), B(0.20, 0.62, 0.09, 0.24, 1.42, 0.52, 0, A("#E2574C"), 0.03), Cy(0.52, 0.52, 0.05, 0, 2.70, 0, 0, A("#4A4F8E"), 22), Cy(0.33, 0.30, 0.48, 0, 2.73, 0, 0, A("#4A4F8E"), 20), Cy(0.34, 0.335, 0.10, 0, 2.77, 0, 0, A("#FFD35C"), 20)]
    for s in (-1, 1): ms += [Tu([(s * 0.50, 1.72, 0), (s * 1.02, 2.02, 0.10), (s * 1.28, 2.42, 0.12)], [0.045, 0.030], 0, A("#6B4A3A"), 6, n=6), Tu([(s * 1.02, 2.02, 0.10), (s * 1.34, 2.02, 0.16)], [0.028, 0.012], 0, A("#6B4A3A"), 5, n=3)]
    return ms


def igloo():
    """Chez Toundra : des blocs de neige bien ranges, une porte de laine, une fenetre jaune, un poisson qui seche."""
    ms = []; r = np.random.default_rng(3); R0 = 1.75
    for j in range(7):
        t0, t1 = j / 7 * 1.45, (j + 1) / 7 * 1.45; n = max(4, int(17 * cos(t0)))
        for i in range(n):
            q0, q1 = 2 * PI * (i + 0.5 * (j % 2)) / n, 2 * PI * (i + 1 + 0.5 * (j % 2)) / n; qm = (q0 + q1) / 2
            if j < 3 and abs((qm - PI / 2 + PI) % (2 * PI) - PI) < 0.42: continue
            g = 0.018; V = np.array([(cos(q) * cos(t) * k, sin(t) * k * 0.98, sin(q) * cos(t) * k) for k in (R0, R0 * 0.86) for q, t in ((q0 + g, t0 + g), (q1 - g, t0 + g), (q1 - g, t1 - g), (q0 + g, t1 - g))]); f = np.array([(0, 2, 1), (0, 3, 2), (0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7)]); m = Mesh(V, f); m.recompute_normals(); m.f = m.f if (m.n[0] @ V[0]) > 0 else m.f[:, ::-1]; m.recompute_normals(); m.c[:, :3] = mixc(NEIGE_O, NEIGE, r.uniform(0.3, 1.0)); ms.append(z2(m))
    ms += [Sp(R0 * 0.87, R0 * 0.86, R0 * 0.87, 0, 0, 0, 0, A("#A9C3E4"), 24, 12)]
    a = np.linspace(0, PI, 11); ms += [Ex([(cos(q) * 0.78, sin(q) * 1.20) for q in a] + [(cos(q) * 0.52, sin(q) * 0.92) for q in a[::-1]], 0.85, 0, 0, 1.80, 0, NEIGE, 0.05), Ex([(cos(q) * 0.52, sin(q) * 0.92) for q in a], 0.05, 0, 0, 1.75, 0, A("#C4523C"), 0.01)] + [B(0.09, 0.80, 0.03, x, 0.05, 1.79, 0, A("#FFE3A0"), 0.01) for x in (-0.26, 0, 0.26)]
    ms += [m.transform(T(cos(q) * 1.66, 0.86, sin(q) * 1.66) @ Ry(90 - np.degrees(q))) for q in (0.62, 2.50) for m in (Cy(0.24, 0.24, 0.06, 0, 0, 0, 0, A("#FFE08A"), 16, glow=1.0, M=Rx(90)), Tu([(cos(b) * 0.25, sin(b) * 0.25, 0.06) for b in np.linspace(0, 2 * PI, 17)], 0.045, 0, A("#8A5A3E"), 6, caps=False))]
    ms += [Tu([(2.1, 0, 0.5), (2.1, 1.45, 0.5)], 0.045, 0, A("#8A5A3E"), 6, n=2), Tu([(2.1, 0, 1.7), (2.1, 1.45, 1.7)], 0.045, 0, A("#8A5A3E"), 6, n=2), Tu([(2.1, 1.38, 0.5), (2.1, 1.30, 1.1), (2.1, 1.38, 1.7)], 0.014, 0, CREME, 5)]
    for k in range(3): ms += [Sp(0.035, 0.17, 0.085, 2.1, 1.10, 0.75 + 0.33 * k, 0, (A("#7FB6D9"), A("#F2A07A"), A("#9FC58F"))[k], 10, 8), Ex([(-0.08, -0.10), (0.08, -0.10), (0, 0.03)], 0.02, 2.1, 0.93, 0.75 + 0.33 * k, 0, (A("#5F93B8"), A("#D97F5A"), A("#7BA56C"))[k], 0.004, M=Ry(90))]
    return ms + [Sp(2.25, 0.17, 2.2, 0, -0.02, 0, 0, NEIGE, 26, 7)]


def bloc_glace():
    """Un gros glacon. Quelque chose brille dedans."""
    fn = lambda p: smax(sd_box(p, (0, 0.95, 0), (0.78, 0.98, 0.72), 0.16) + bosses(p, 0.8, 5, 0.16), -10 - p[:, 0], 0.1); m = sdf_mesh(fn, (-1.1, -0.15, -1.1), (1.1, 2.2, 1.1), 0.10, 760, "objet", BLANC); m.c[:, :3] = mixc(GLACE_F, GLACE_C, np.clip(m.v[:, 1:2] / 1.9, 0, 1)); return [z2(m, 0, 0.32), Sp(1.02, 0.16, 0.95, 0, 0, 0, 0, NEIGE, 18, 7)]


def cloche_nord():
    """La cloche du Nord : le son qu'elle fait a une couleur."""
    ms = [B(1.25, 0.16, 0.9, 0, 0, 0, 0, GLACE_F, 0.05), B(0.95, 0.12, 0.66, 0, 0.14, 0, 0, GLACE, 0.04)] + [Tu([(s * 0.50, 0.2, 0), (s * 0.48, 1.2, 0), (s * 0.30, 1.72, 0), (0, 1.86, 0)], [0.075, 0.06], 0, A("#B9874A"), 8, n=12) for s in (-1, 1)]
    return ms + [La([(0, 1.62), (0.10, 1.60), (0.20, 1.46), (0.25, 1.12), (0.36, 0.92), (0.38, 0.86), (0.30, 0.86), (0.18, 1.10), (0, 1.40)], 0, 0, 0, 0, A("#FFD98A"), 22, glow=0.35), Sp(0.085, 0.085, 0.085, 0, 0.88, 0, 0, A("#D99A3A"), 11, 8), St(0.10, 0, 1.24, 0.27, 0, GLACE_C, 0.02, glow=0.9)]


def ogive(w, s_, a, n=17):
    """Une arche en pointe, du pied droit au pied gauche : demi-largeur, naissance, sommet."""
    h = a - s_
    if h < w: return [(w * cos(q), s_ + h * sin(q)) for q in np.linspace(0, PI, 2 * n - 1)]      # trop basse pour une pointe : une anse de panier
    c = (h * h - w * w) / (2 * w); r = w + c; q1 = np.arctan2(h, c); d = [(-c + r * cos(q), s_ + r * sin(q)) for q in np.linspace(0, q1, n)]; return d + [(-x, y) for x, y in d[::-1][1:]]


PORTE = (1.36, 1.85, 3.55)                                                   # celle du Palais de glace


def _plan(region, z, couleur, glow=0.0):
    """Un polygone dresse face a +z (trous compris). couleur(x, y) -> trois valeurs."""
    import mapbox_earcut
    ms = []
    for g in (region.geoms if hasattr(region, "geoms") else [region]):
        if g.is_empty or g.geom_type != "Polygon" or g.area < 1e-4: continue
        an = [np.array(g.exterior.coords)[:-1]] + [np.array(k.coords)[:-1] for k in g.interiors]; V = np.vstack(an); F_ = mapbox_earcut.triangulate_float64(V, np.cumsum([len(k) for k in an]).astype(np.uint32)).reshape(-1, 3).astype(int)
        m = Mesh(np.array([(x, y, z) for x, y in V]), F_); m.recompute_normals(); mal = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]])[:, 2] < 0; m.f[mal] = m.f[mal][:, ::-1]; m.n[:] = (0, 0, 1); m.c[:, :3] = [couleur(x, y) for x, y in V]; m.mat = "objet"; ms.append(z2(m, 0, glow))
    return ms


def _bande(P, z0, z1, c0, c1, dehors=True, glow=0.0):
    """Ce qui relie deux copies d'un contour, l'une a z0, l'autre a z1 : l'epaisseur d'un mur, l'interieur d'une arche."""
    V, F_, C = [], [], []
    for k in range(len(P) - 1):
        (x0, y0), (x1, y1) = P[k], P[k + 1]; b = len(V); V += [(x0, y0, z0), (x1, y1, z0), (x1, y1, z1), (x0, y0, z1)]; C += [c0, c0, c1, c1]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    m = Mesh(np.array(V, float), np.array(F_)); m.recompute_normals(); ctr = np.array(P, float).mean(0); mid = m.v[m.f].mean(1)[:, :2] - ctr; n = m.n[m.f[:, 0]][:, :2]; mal = ((mid * n).sum(1) < 0) == dehors; m.f[mal] = m.f[mal][:, ::-1]; m.recompute_normals(); m.c[:, :3] = np.array(C); m.mat = "objet"; return [z2(m, 0, glow)]


def flocon(R, z, c=BLANC, r=0.03, glow=0.6, cx=0.0, cy=0.0, demi=0):
    """Un flocon a six branches ; demi = 1 ou -1 : seulement sa moitie droite ou gauche."""
    ms = []
    for k in range(6):
        q = k * PI / 3 + PI / 6; d = np.array([cos(q), sin(q)])
        if demi and abs(d[0]) > 0.01 and d[0] * demi < 0: continue
        L = [[(0, 0), (d[0] * R, d[1] * R)]] + [[(d[0] * R * t, d[1] * R * t), (d[0] * R * t + cos(q + s * 1.0) * R * e, d[1] * R * t + sin(q + s * 1.0) * R * e)] for t, e in ((0.42, 0.24), (0.70, 0.22)) for s in (-1, 1)]
        for a, b in L:
            if demi and (b[0] * demi < -0.01): continue
            ms.append(Tu([(cx + a[0], cy + a[1], z), (cx + b[0], cy + b[1], z)], r, 0, c, 6, n=2, glow=glow))
    return ms


def facade_froid():
    """La porte du Palais : un petit chateau de blocs de glace qui entre dans la montagne, une arche en pointe, deux tours, de la neige partout.
    Trois etoiles y attendent les cloches ; derriere les battants, voir vestibule."""
    from shapely.geometry import Polygon, box as boite
    r = np.random.default_rng(21); ms = []; zf, zb = 0.62, -2.9; L = 2.50; arche = Polygon(ogive(*PORTE) + [(-PORTE[0], -0.2), (PORTE[0], -0.2)])
    toit = [(-L, 4.15), (-1.62, 4.55), (-0.80, 5.10), (0, 5.95), (0.80, 5.10), (1.62, 4.55), (L, 4.15)]; mur_ = Polygon([(-L, -0.35), (L, -0.35)] + toit[::-1]).difference(arche)
    ton = lambda y, k: np.clip(mixc(A("#5C97CF"), A("#A9DCF6"), np.clip(np.array([y / 5.2]), 0, 1))[0] * k, 0, 1)
    ms += _plan(mur_, zf - 0.03, lambda x, y: ton(y, 0.72))
    for j in range(15):                                                      # les blocs, un rang sur deux decale
        y = -0.35 + 0.44 * j
        for i in range(-5, 6):
            x = i * 0.80 + (0.40 if j % 2 else 0.0); g = boite(x - 0.385, y + 0.02, x + 0.385, y + 0.42).intersection(mur_.buffer(-0.01))
            if not g.is_empty: k = r.uniform(0.93, 1.07); ms += _plan(g, zf + r.uniform(-0.010, 0.016), lambda a, b, k=k: ton(b, k * (1.05 if b > y + 0.3 else 0.97)), 0.06)
    # l'epaisseur : les cotes, le dessous de l'arche, le toit de neige
    for s in (-1, 1):
        ms += [B(0.10, 4.5, zf - zb, s * (L - 0.05), -0.35, (zf + zb) / 2, 0, ton(1.6, 0.86), 0.0)]
        for j in range(9):
            for i in range(4): ms.append(B(0.03, 0.40, 0.76, s * (L + 0.005), -0.33 + 0.44 * j + 0.02, zf - 0.45 - 0.80 * i - 0.25 * (j % 2), 0, ton(0.44 * j, r.uniform(0.92, 1.06)), 0.0))
    og = ogive(*PORTE); ms += _bande([(PORTE[0], -0.2)] + og + [(-PORTE[0], -0.2)], zf, -0.28, A("#BFE8FB"), A("#5C97CF"), False, 0.12)
    neige = [(x * 1.04, y + 0.10 + 0.05 * sin(x * 5)) for x, y in toit]; V = [(x, y + dy, z) for z in (zf + 0.16, zb) for x, y in neige for dy in (0.0, 0.20)]
    for k in range(len(neige) - 1):                                          # une epaisse couche de neige, bien ronde au bord
        (x0, y0), (x1, y1) = neige[k], neige[k + 1]; ms.append(Ex([(x0, y0 - 0.16), (x1, y1 - 0.16), (x1, y1 + 0.16), (x0, y0 + 0.16)], zf - zb + 0.24, 0, 0, (zf + zb) / 2 + 0.06, 0, NEIGE, 0.0))
    ms.append(Tu([(x, y + 0.02, zf + 0.17) for x, y in neige], 0.20, 0, NEIGE, 10, n=40))
    for k in range(17): x = -2.30 + 0.2875 * k; y = np.interp(x, [a for a, _ in toit], [b for _, b in toit]); h = 0.18 + 0.30 * ((k * 7) % 5) / 4; ms.append(La([(0.004, -h), (0.045, -h * 0.45), (0.075, 0)], x, y + 0.02, zf + 0.16, 0, GLACE_C, 7, glow=0.35))
    # les voussures : trois cordons qui suivent l'arche, et une cle de voute
    for w, c, e, z, g in ((0.10, BLANC, 0.085, 0.70, 0.25), (0.28, A("#F2BE4E"), 0.045, 0.66, 0.15), (0.43, A("#8CCBF0"), 0.075, 0.66, 0.15)): P = ogive(PORTE[0] + w, PORTE[1], PORTE[2] + w * 1.15, 21); ms += [Tu([(P[0][0], 0.30, z)] + [(x, y, z) for x, y in P] + [(P[-1][0], 0.30, z)], e, 0, c, 8, n=72, glow=g)]
    for s in (-1, 1): ms += [B(0.62, 0.34, 0.46, s * (PORTE[0] + 0.28), 0, 0.68, 0, A("#DDF4FF"), 0.06, 2), B(0.52, 0.10, 0.38, s * (PORTE[0] + 0.28), 0.34, 0.68, 0, A("#F2BE4E"), 0.03)]
    ms += [Cy(0.27, 0.27, 0.10, 0, 0, 0, 0, A("#3F78BC"), 26, M=T(0, 5.18, 0.62) @ Rx(90))] + [Tu([(cos(q) * 0.27, 5.18 + sin(q) * 0.27, 0.74) for q in np.linspace(0, 2 * PI, 27)], 0.035, 0, A("#F2BE4E"), 7, n=27, caps=False)] + flocon(0.21, 0.75, BLANC, 0.018, 0.8, 0, 5.18)
    # deux tours de glace, coiffees d'une fleche
    for s in (-1, 1):
        x, z = s * 2.62, 0.42; ms += [La([(0.66, -0.3), (0.66, 0.30), (0.56, 0.42), (0.52, 2.2), (0.50, 4.10), (0.64, 4.26), (0.64, 4.62), (0, 4.62)], x, 0, z, 0, A("#9CD2F2"), 8), La([(0.665, 0.28), (0.70, 0.33), (0.60, 0.42)], x, 0, z, 0, BLANC, 8), La([(0.645, 4.32), (0.675, 4.40), (0.645, 4.48)], x, 0, z, 0, A("#F2BE4E"), 8)]
        ms += [La([(0, 0), (0.62, 0.0), (0.50, 0.34), (0.26, 1.10), (0.05, 2.00), (0, 2.05)], x, 4.62, z, 0, A("#7DB9E6"), 8, glow=0.12), La([(0.50, 0.0), (0.72, 0.02), (0.70, 0.14), (0.52, 0.30), (0.40, 0.36)], x, 4.60, z, 0, NEIGE, 18), Sp(0.085, 0.085, 0.085, x, 6.72, z, 0, A("#F2BE4E"), 12, 9), St(0.17, x, 6.95, z, 0, A("#FFE08A"), 0.05, glow=0.9)]
        for y in (1.45, 2.95): ms += [Ex([(cx, cy) for cx, cy in ((-0.13, 0), (0.13, 0), (0.13, 0.42), (0, 0.66), (-0.13, 0.42))], 0.05, x, y, z + 0.485, 0, A("#FFE9A8"), 0.0, glow=0.85), Tu([(x - 0.15, y, z + 0.50), (x - 0.15, y + 0.43, z + 0.50), (x, y + 0.69, z + 0.50), (x + 0.15, y + 0.43, z + 0.50), (x + 0.15, y, z + 0.50), (x - 0.15, y, z + 0.50)], 0.026, 0, BLANC, 5, n=22)]
        ms += [La([(0, 0), (0.10, 0.02), (0.13, 0.14), (0.09, 0.26), (0, 0.30)], s * 1.98, 2.20, 0.90, 0, A("#BFEFFF"), 8, glow=1.0), La([(0.09, 0), (0.15, 0.01), (0.02, 0.10), (0, 0.10)], s * 1.98, 2.49, 0.90, 0, A("#F2BE4E"), 10), Tu([(s * 1.98, 2.58, 0.90), (s * 1.98, 2.78, 0.88), (s * 1.98, 2.80, 0.60)], 0.020, 0, A("#F2BE4E"), 6, n=9)]
        ms += [m.transform(T(s * 3.55, 0, 0.15)) for m in stalagmites(3 + s, 6, 0.62, 2.7)] + [Sp(0.85, 0.20, 0.62, s * 2.70, 0.0, 0.85, 0, NEIGE, 16, 7)]
    # le seuil : deux dalles, un flocon grave
    ms += [B(3.4, 0.05, 1.30, 0, -0.02, 1.15, 0, A("#CFEBFA"), 0.02), B(2.5, 0.05, 0.95, 0, 0.01, 1.08, 0, A("#EAF7FF"), 0.02)] + [m.transform(T(0, 0.062, 1.08) @ Rx(-90)) for m in flocon(0.36, 0, A("#7DB9E6"), 0.016, 0.3)]
    return ms


def battant_glace():
    """Le battant de gauche, charniere a gauche, en haut il suit l'arche. Ferme, sa moitie de flocon rejoint celle de l'autre."""
    from shapely.geometry import Polygon
    w, s_, a = PORTE; h = a - s_; c = (h * h - w * w) / (2 * w); rr = w + c; haut = lambda x, e=0.0: s_ + np.sqrt(max(0.0, (rr - e) ** 2 - (max(0.0, w - x) + c) ** 2)) if (max(0.0, w - x) + c) < rr - e else s_ * 0.0
    X = np.linspace(0.012, w - 0.006, 17); forme = lambda e: Polygon([(X[0] + e, 0.02 + e)] + [(X[-1] - e, 0.02 + e)] + [(x, max(0.3, haut(x, e + 0.006) )) for x in np.clip(X[::-1], X[0] + e, X[-1] - e)]).buffer(0)
    P = forme(0.0); bleu = lambda x, y: mixc(A("#3F78BC"), A("#6FB2E6"), np.clip(np.array([y / 3.4]), 0, 1))[0]; pale = lambda x, y: mixc(A("#8CC9F0"), A("#D5F2FF"), np.clip(np.array([y / 3.4]), 0, 1))[0]; ms = []
    for z, sg in ((0.10, 1), (-0.10, -1)):
        f = _plan(P, 0.10, bleu, 0.08) + [m for reg in (forme(0.13).intersection(Polygon([(0, 0), (w, 0), (w, 1.02), (0, 1.02)])), forme(0.13).intersection(Polygon([(0, 1.14), (w, 1.14), (w, 4), (0, 4)]))) for m in _plan(reg, 0.118, pale, 0.16)]
        if sg < 0:
            for m in f: m.v[:, 2] *= -1; m.n[:, 2] *= -1; m.f = m.f[:, ::-1]
        ms += f
    C_ = np.array(P.exterior.coords); ms += _bande([tuple(q) for q in C_], 0.10, -0.10, A("#DDF4FF"), A("#DDF4FF"), True, 0.1)
    bord = [(0.10, 0.10)] + [(x, haut(x, 0.10)) for x in np.linspace(0.10, w - 0.09, 12)] + [(w - 0.09, 0.10), (0.10, 0.10)]
    for z in (0.125, -0.125):
        ms += [Tu([(x, y, z) for x, y in bord], 0.026, 0, A("#F2BE4E"), 6, n=60, caps=False), B(w - 0.20, 0.075, 0.03, w / 2 + 0.005, 1.045, z, 0, A("#F2BE4E"), 0.012)]
        ms += [B(0.58, 0.085, 0.03, 0.31, y, z, 0, A("#F2BE4E"), 0.02) for y in (0.46, 1.62)] + [Sp(0.05, 0.05, 0.03, 0.60, y + 0.042, z, 0, A("#F2BE4E"), 9, 6) for y in (0.46, 1.62)]
        ms += flocon(0.66, z + (0.012 if z > 0 else -0.012), BLANC, 0.028, 0.55, w, 2.12, -1)
        ms += [Tu([(w - 0.24 + cos(q) * 0.11, 0.98 + sin(q) * 0.11, z * 1.5) for q in np.linspace(0, 2 * PI, 21)], 0.026, 0, A("#FFE08A"), 7, n=21, caps=False), Sp(0.05, 0.05, 0.05, w - 0.24, 1.09, z * 1.3, 0, A("#F2BE4E"), 9, 7)]
    return ms


def vestibule(feu=False):
    """Ce que l'on voit quand la grande porte est ouverte : une galerie voutee qui s'enfonce, et une lumiere au bout. Elle retrecit un peu, pour
    sembler plus longue que la montagne n'est profonde."""
    if feu: w, s_, a, fond_, k1, N_ = 1.66, 2.15, 3.12, -4.0, 0.60, 5; M0, M1, SOL0, SOL1, NERF, METAL_, FIN0, FIN1, LUE = A("#4A3046"), A("#C4623C"), A("#5A4250"), A("#7A5560"), A("#8A6A62"), BRONZE, A("#FFF0B0"), A("#FF8A3C"), A("#FFB04A")
    else: w, s_, a, fond_, k1, N_ = 1.76, 2.05, 3.72, -4.7, 0.56, 5; M0, M1, SOL0, SOL1, NERF, METAL_, FIN0, FIN1, LUE = A("#3E6FB4"), A("#C8EEFF"), A("#9CCBEC"), A("#E4F5FF"), A("#F2FBFF"), A("#F2BE4E"), A("#FFFFFF"), A("#A9DFFB"), A("#CFF4FF")
    O = ogive(w, s_, a, 13); O = [(w, 0.0), (w, s_ * 0.5)] + O + [(-w, s_ * 0.5), (-w, 0.0)]; zs = np.linspace(-0.26, fond_, 15); kk = lambda z: 1.0 + (k1 - 1.0) * ((z - zs[0]) / (fond_ - zs[0])) ** 0.9; ms = []; V, F_, Co = [], [], []
    clair = lambda z: ((z - zs[0]) / (fond_ - zs[0])) ** 1.5; r = np.random.default_rng(8)
    for i in range(len(zs) - 1):                                             # les parois, bloc par bloc
        for k in range(len(O) - 1):
            b = len(V); q = [(O[k], zs[i]), (O[k + 1], zs[i]), (O[k + 1], zs[i + 1]), (O[k], zs[i + 1])]; V += [(x * kk(z), y * kk(z), z) for (x, y), z in q]; j = r.uniform(0.92, 1.06) * (1.0 if (i + k) % 2 else 0.94); Co += [np.clip(mixc(M0, M1, np.array([clair(z)]))[0] * j, 0, 1) for _, z in q]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals(); mid = m.v[m.f].mean(1); mal = (mid[:, 0] * m.n[m.f[:, 0]][:, 0] + (mid[:, 1] - 1.5) * m.n[m.f[:, 0]][:, 1]) > 0; m.f[mal] = m.f[mal][:, ::-1]; m.recompute_normals(); m.c[:, :3] = np.array(Co); m.mat = "objet"; ms.append(z2(m, 0, 0.42))
    V, F_, Co = [], [], []; nx = 6                                            # le sol : un damier qui brille, et trois marches au bout
    for i in range(len(zs) - 1):
        for k in range(nx):
            u0, u1 = -1 + 2 * k / nx, -1 + 2 * (k + 1) / nx; b = len(V); V += [(u0 * w * kk(zs[i]), 0.03, zs[i]), (u1 * w * kk(zs[i]), 0.03, zs[i]), (u1 * w * kk(zs[i + 1]), 0.03, zs[i + 1]), (u0 * w * kk(zs[i + 1]), 0.03, zs[i + 1])]; c = SOL1 if (i + k) % 2 else SOL0; t = clair((zs[i] + zs[i + 1]) / 2); Co += [np.clip(c * (0.80 + 0.28 * t), 0, 1)] * 4; F_ += [(b, b + 2, b + 1), (b, b + 3, b + 2)]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]
    m.recompute_normals(); m.c[:, :3] = np.array(Co); m.mat = "objet"; ms.append(z2(m, 0, 0.34))
    for j, z in enumerate(np.linspace(-0.95, fond_ + 0.45, N_)):              # les nervures, leurs colonnes, et une lampe sur deux
        k = kk(z) * 0.965; P = [(x * k, y * k, z) for x, y in ogive(w, s_, a, 13)]; c = np.clip(NERF * (0.86 + 0.14 * clair(z)), 0, 1); ms += [Tu(P, 0.085 * k, 0, c, 7, n=40, glow=0.30), Sp(0.11 * k, 0.11 * k, 0.09 * k, 0, (a - 0.02) * k, z, 0, METAL_, 10, 7, glow=0.2)]
        for s in (-1, 1): ms += [Cy(0.105 * k, 0.095 * k, s_ * k - 0.10, s * w * k, 0.08, z, 0, c, 9, glow=0.26), B(0.30 * k, 0.16 * k, 0.28 * k, s * w * k, 0.02, z, 0, METAL_, 0.03), B(0.28 * k, 0.13 * k, 0.26 * k, s * w * k, s_ * k - 0.06, z, 0, METAL_, 0.03)]
        if j % 2 == 0:
            ms += [Cy(0.012, 0.012, 0.50 * k, 0, (a - 0.55) * k, z, 0, METAL_, 5), La([(0, 0), (0.09 * k, 0.06 * k), (0.12 * k, 0.17 * k), (0.07 * k, 0.30 * k), (0, 0.34 * k)], 0, (a - 0.88) * k, z, 0, LUE, 8, glow=1.0)]
    k = kk(fond_); P = [(x * k, y * k) for x, y in O]; ctr = (0.0, 1.35 * k); V = [(ctr[0], ctr[1], fond_ + 0.02)] + [(x, y, fond_ + 0.02) for x, y in P]; m = Mesh(np.array(V), np.array([(0, i, i + 1) for i in range(1, len(P))] + [(0, len(P), 1)])); m.recompute_normals()      # la lumiere du bout
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]
    m.n[:] = (0, 0, 1); m.c[0, :3] = FIN0; m.c[1:, :3] = FIN1; m.mat = "objet"; ms.append(z2(m, 0, 1.0))
    for j in range(4): z = fond_ + 0.14 + 0.24 * (3 - j); ms.append(B(1.62 * kk(z) * 1.05, 0.13 * (j + 1), 0.26, 0, 0.02, z, 0, np.clip(mixc(SOL0, FIN0, np.array([0.25 + 0.2 * j]))[0], 0, 1), 0.02, glow=0.45))
    if feu:
        for s in (-1, 1): ms += [_ruban_lave([(s * 1.28 * kk(z), 0.045, z) for z in zs], 0.13), *[La([(0, 0), (0.10, 0.0), (0.16, 0.16), (0.13, 0.17), (0, 0.10)], s * 1.10 * kk(z), 0.95, z, 0, BRONZE, 12) for z in (-1.75,)], *[La([(0, 0), (0.09, 0.05), (0.07, 0.18), (0, 0.34)], s * 1.10 * kk(z), 1.06, z, 0, A("#FFC24A"), 10, glow=1.0) for z in (-1.75,)], *[Cy(0.05, 0.035, 0.95, s * 1.10 * kk(z), 0.02, z, 0, BRONZE, 8) for z in (-1.75,)]]
    else:
        for s in (-1, 1): ms += [m.transform(T(s * 1.00, 0.03, -2.15) @ Ry(-16 * s) @ S(0.60)) for m in statue_ours()]
        ms += [La([(0.003, -h), (0.03, -h * 0.4), (0.055, 0)], x, np.interp(abs(x), [0, 0.6, 1.2], [3.38, 3.1, 2.55]), -0.62, 0, GLACE_C, 6, glow=0.5) for x, h in ((-1.05, 0.34), (-0.72, 0.52), (-0.36, 0.36), (0.0, 0.58), (0.40, 0.40), (0.76, 0.54), (1.08, 0.32))]
    return ms


def _ruban_lave(P, l):
    V = [(x + d * l * (0.5 + 0.5 * abs(x) / 1.28), y, z) for x, y, z in P for d in (-1, 1)]; n = len(P); m = Mesh(np.array(V), np.array([t for i in range(n - 1) for t in ((2 * i, 2 * i + 1, 2 * i + 3), (2 * i, 2 * i + 3, 2 * i + 2))])); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]
    m.n[:] = (0, 1, 0); m.c[:, :3] = [mixc(LAVE, LAVE_C, np.array([0.5 + 0.5 * sin(i * 1.3)]))[0] for i in range(n) for _ in (0, 1)]; m.mat = "objet"; return z2(m, 0, 1.0)


def etoile_porte(): return [St(0.24, 0, 0, 0, 0, BLANC, 0.05, glow=1.0)]


def traineau():
    ms = [Tu([(s * 0.38, 0.16, -0.95), (s * 0.38, 0.06, -0.3), (s * 0.38, 0.06, 0.6), (s * 0.38, 0.22, 1.0), (s * 0.38, 0.52, 1.02)], 0.035, 0, BRONZE, 7, n=16) for s in (-1, 1)] + [B(0.14, 0.05, 1.5, x, 0.34, -0.1, 0, A("#A86B45"), 0.02) for x in (-0.30, -0.10, 0.10, 0.30)] + [Tu([(s * 0.38, 0.06, z), (s * 0.34, 0.36, z)], 0.025, 0, BRONZE, 6, n=2) for s in (-1, 1) for z in (-0.6, 0.4)]
    return ms + [B(0.62, 0.32, 0.50, 0, 0.39, -0.40, 0, A("#5B9BE0"), 0.05), B(0.12, 0.33, 0.52, 0, 0.39, -0.40, 0, A("#FFD35C"), 0.02), Sp(0.30, 0.17, 0.24, 0.02, 0.50, 0.22, 0, A("#E2574C"), 13, 8)]


# ------------------------------------------------------------------------------------------------------------ la Forge, dedans
MUR, MUR_F, MUR_C = A("#6A5262"), A("#45344A"), A("#8F7180")


def assises(w, h, e, coul, graine=3):
    """Un pan de grosses pierres, mal taillees."""
    c0, c1, c2 = coul; r = np.random.default_rng(graine); ms = [B(w, h, e, 0, 0, 0, 0, c1, 0.004)]; n = max(1, int(round(h / 0.55)))
    for j in range(n):
        m = max(1, int(round(w / 0.80))); d = 0.5 if j % 2 else 0.0; X_ = np.unique(np.round(np.clip(np.array([-w / 2] + [(-w / 2 + (k + d) * w / m) for k in range(m + 1)] + [w / 2]), -w / 2, w / 2), 3))
        for a, b in zip(X_[:-1], X_[1:]):
            if b - a > 0.12: ms.append(B(b - a - 0.05, h / n - 0.05, 0.05 + r.uniform(0, 0.03), (a + b) / 2, j * h / n + 0.025, e / 2 + 0.005, 0, mixc(c0, c2, r.uniform(0, 0.5)), 0.018))
    return ms


FORGE = (MUR, MUR_F, MUR_C)
def pan_f(w=2.0, g=3): return assises(w, 2.72, 0.16, FORGE, g) + [B(w, 0.20, 0.34, 0, 2.70, 0, 0, MUR_C, 0.03), B(w, 0.16, 0.30, 0, 0, 0, 0, MUR_F, 0.02), B(w, 0.07, 0.24, 0, 1.52, 0, 0, BRONZE, 0.01)]
def pan_f1(): return pan_f(g=5) + [Tu([(-0.62, 2.62, 0.13), (-0.50, 2.10, 0.13), (-0.66, 1.62, 0.13)], [0.05, 0.03, 0.012], 0, LAVE, 6, n=9, glow=1.0), Tu([(0.40, 1.45, 0.13), (0.55, 1.00, 0.13), (0.44, 0.40, 0.13)], [0.035, 0.024, 0.010], 0, LAVE, 6, n=9, glow=1.0)]


def pan_f2():
    """Une bouche de four : on y voit rougeoyer le coeur de la montagne."""
    a = np.linspace(0, PI, 15); ms = pan_f(g=8) + [Ex([(-0.52, 0.72), (0.52, 0.72)] + [(cos(q) * 0.52, 1.35 + sin(q) * 0.58) for q in a], 0.05, 0, 0, 0.10, 0, LAVE, 0.01, glow=1.0), Ex([(cos(q) * 0.74, 1.35 + sin(q) * 0.80) for q in a] + [(cos(q) * 0.54, 1.35 + sin(q) * 0.60) for q in a[::-1]], 0.14, 0, 0, 0.12, 0, MUR_C, 0.02), B(1.34, 0.14, 0.24, 0, 0.62, 0.12, 0, BRONZE, 0.02)]
    return ms + [Tu([(x, 0.76, 0.18), (x, 1.88 - 0.55 * x * x * 2, 0.18)], 0.026, 0, FER_F, 6, n=2) for x in (-0.34, -0.11, 0.11, 0.34)] + [Sp(0.10, 0.07, 0.03, x, 0.86, 0.14, 0, LAVE_C, 8, 5, glow=1.0) for x in (-0.25, 0.05, 0.28)]


def pan_f3():
    """Le portrait du maitre des lieux, en cuivre martele. Il s'est fait la moustache plus grande."""
    ms = pan_f(g=11) + [B(1.36, 1.56, 0.06, 0, 0.98, 0.10, 0, BRONZE, 0.03), B(1.14, 1.34, 0.03, 0, 1.09, 0.135, 0, A("#3A2A38"), 0.01)]; y = 1.70
    ms += [B(0.74, 0.62, 0.05, 0, y - 0.34, 0.155, 0, A("#A84A3C"), 0.10), B(0.40, 0.24, 0.03, 0, y - 0.27, 0.19, 0, LAVE, 0.06, glow=0.9)] + [Sp(0.085, 0.10, 0.03, s * 0.17, y + 0.15, 0.185, 0, BLANC, 11, 8) for s in (-1, 1)] + [Sp(0.036, 0.05, 0.02, s * 0.16, y + 0.14, 0.210, 0, INK, 7, 5) for s in (-1, 1)] + [Tu([(0, y + 0.02, 0.20), (s * 0.22, y - 0.02, 0.21), (s * 0.44, y + 0.12, 0.20)], [0.055, 0.045, 0.012], 0, A("#E9E1F2"), 7, n=8) for s in (-1, 1)]
    return ms + [Cy(0.16, 0.13, 0.26, 0.02, y + 0.26, 0.16, 0, A("#4A3D4C"), 12)]


def pan_f_porte():
    ms = []
    for s in (-1, 1): ms += [m.translate(s * 1.5, 0, 0) for m in assises(1.0, 2.72, 0.16, FORGE, 14 + s)] + [B(1.0, 0.20, 0.34, s * 1.5, 2.70, 0, 0, MUR_C, 0.03), B(0.24, 2.50, 0.30, s * 1.10, 0, 0.07, 0, FER, 0.04), B(0.06, 2.0, 0.02, s * 1.10, 0.25, 0.225, 0, LAVE, 0.01, glow=1.0)]
    a = np.linspace(0, PI, 17); return ms + [B(2.0, 0.40, 0.16, 0, 2.50, 0, 0, MUR_F, 0.004), B(2.44, 0.22, 0.36, 0, 2.46, 0.04, 0, FER, 0.04), Ex([(cos(q) * 0.62, sin(q) * 0.46) for q in a], 0.16, 0, 2.66, 0.12, 0, FER, 0.03), Sp(0.24, 0.20, 0.08, 0, 2.82, 0.20, 0, LAVE, 16, 9, glow=1.0), Sp(0.13, 0.10, 0.05, 0, 2.79, 0.265, 0, LAVE_C, 12, 7, glow=1.0)]


def battant_f():
    """Un battant de fer rivete, avec un petit hublot rouge."""
    ms = [B(0.97, 2.42, 0.10, 0.485, 0.02, 0, 0, FER, 0.02)]
    for f in (1, -1): ms += [B(0.93, 0.11, 0.03, 0.485, y, f * 0.060, 0, FER_F, 0.01) for y in (0.14, 1.10, 2.22)] + [Sp(0.030, 0.030, 0.020, x, y + 0.055, f * 0.078, 0, BRONZE, 7, 5) for y in (0.14, 1.10, 2.22) for x in (0.10, 0.36, 0.62, 0.88)] + [Cy(0.17, 0.17, 0.02, 0, 0, 0, 0, LAVE, 18, glow=1.0, M=T(0.50, 1.70, f * 0.055) @ Rx(90)), Tu([(0.50 + cos(q) * 0.18, 1.70 + sin(q) * 0.18, f * 0.070) for q in np.linspace(0, 2 * PI, 19)], 0.028, 0, BRONZE, 6, caps=False)]
    return ms


def pan_f_bas(w=2.0): return [B(w, 0.34, 0.20, 0, 0, 0, 0, MUR_F, 0.02), B(w, 0.09, 0.30, 0, 0.34, 0, 0, BRONZE, 0.02)]


def dalle_f():
    r = np.random.default_rng(19); ms = [plat_rect(x, z, 0.965, 0.965, 0.0, mixc(A("#5E4B5C"), A("#75606E"), r.random())) for x in (-0.5, 0.5) for z in (-0.5, 0.5)] + [plat_rect(0, 0, 2.0, 2.0, -0.006, A("#C2502E"))]; ms[-1] = z2(ms[-1], 0, 0.55); ms[-1].uv2[:, 1] = 0.55; return ms


def tapis_f():
    """Un chemin de fer noir borde de braises."""
    return [plat_rect(0, 0, 1.60, 2.0, 0.012, A("#3A2F40"))] + [z2(plat_rect(s * 0.74, 0, 0.09, 2.0, 0.014, LAVE), 0, 0.9) for s in (-1, 1)] + [plat_rect(0, z, 1.24, 0.05, 0.014, A("#5E4B5C")) for z in (-0.75, -0.25, 0.25, 0.75)]


def torchere():
    ms = [La([(0, 0), (0.26, 0), (0.22, 0.08), (0.09, 0.14), (0, 0.15)], 0, 0, 0, 0, FER_F, 16), Tu([(0, 0.1, 0), (0, 1.12, 0)], 0.055, 0, FER, 8, n=2), La([(0, 0), (0.13, 0.02), (0.26, 0.22), (0.24, 0.24), (0.13, 0.10), (0, 0.08)], 0, 1.08, 0, 0, BRONZE, 16)]
    return ms + [m.transform(T(0, 1.18, 0) @ S(0.50, 0.42, 0.50)) for m in flamme(1.2)]


def armure_f():
    """Une armure de forgeron, debout. Elle a chaud pour tout le monde."""
    ms = [Cy(0.24, 0.20, 0.72, s * 0.22 * 0.72, 0.0, 0, 0, FER_F, 12) for s in (-1, 1)] + [Sp(0.40, 0.46, 0.30, 0, 1.16, 0, 0, FER, 18, 12), Sp(0.24, 0.27, 0.24, 0, 1.80, 0, 0, FER, 16, 11), B(0.30, 0.05, 0.05, 0, 1.79, 0.22, 0, LAVE, 0.01, glow=1.0), La([(0.05, 0), (0.12, 0.10), (0.02, 0.34)], 0, 2.04, 0, 0, A("#C4523C"), 10)]
    for s in (-1, 1): ms += [Sp(0.18, 0.15, 0.18, s * 0.42, 1.42, 0, 0, BRONZE, 12, 8), Tu([(s * 0.45, 1.36, 0), (s * 0.52, 1.0, 0.05), (s * 0.40, 0.78, 0.22)], [0.10, 0.085], 0, FER, 8, n=6)]
    return ms + [Tu([(0.40, 0.20, 0.26), (0.40, 1.75, 0.26)], 0.035, 0, A("#6B4A3A"), 7, n=2), B(0.46, 0.24, 0.22, 0.40, 1.62, 0.26, 0, FER_F, 0.03), St(0.12, 0, 1.18, 0.29, 0, LAVE_C, 0.03, glow=0.8)]


def coffre_c(bois, fer, interieur, gemmes):
    ms = [B(0.98, 0.46, 0.64, 0, 0, 0, 0, bois, 0.04)] + [B(0.09, 0.48, 0.67, x, 0, 0, 0, fer, 0.012) for x in (-0.40, 0.40)] + [B(1.00, 0.07, 0.67, 0, 0.41, 0, 0, fer, 0.012), B(0.86, 0.03, 0.52, 0, 0.43, 0, 0, interieur, 0.0)]
    return ms + [Sp(0.060, 0.060, 0.060, x, 0.47, z, 0, c, 10, 8, glow=0.6) for (x, z), c in zip(((-0.22, 0.05), (0.05, -0.08), (0.24, 0.07), (-0.02, 0.12)), gemmes)]


def couvercle_c(bois, fer, gemme):
    f = lambda r, h: [(cos(a) * r + 0.33, sin(a) * h) for a in np.linspace(PI, 0, 13)]
    return [Ex(f(0.33, 0.25), 0.98, 0, 0, 0, 0, bois, 0.01, M=Ry(-90))] + [Ex(f(0.345, 0.265), 0.09, 0, 0, 0, 0, fer, 0.004, M=T(x, 0, 0) @ Ry(-90)) for x in (-0.40, 0.40)] + [Sp(0.13, 0.15, 0.06, 0, -0.02, 0.67, 0, fer, 14, 9), Sp(0.045, 0.045, 0.03, 0, -0.01, 0.725, 0, gemme, 9, 6, glow=0.9)]


def source_f():
    """La source tiede : le seul endroit de la montagne ou l'on respire."""
    ms = [La([(0, 0), (0.66, 0), (0.70, 0.14), (0.52, 0.30), (0.62, 0.56), (0.74, 0.66), (0.66, 0.72), (0.54, 0.62), (0, 0.58)], 0, 0, 0, 0, MUR_C, 28), Cy(0.60, 0.60, 0.02, 0, 0.62, 0, 0, A("#8FE8E0"), 28, glow=0.55)] + [Sp(0.14, 0.09, 0.12, cos(q) * 0.66, 0.03, sin(q) * 0.66, 0, mixc(MUR_F, MUR_C, 0.12 * k), 8, 5) for k, q in enumerate(np.linspace(0, 2 * PI, 8)[:-1])]
    return ms + [La([(0.05, 0), (0.14, 0.18), (0.08, 0.40), (0.16, 0.56), (0.02, 0.62)], 0, 0.62, 0, 0, A("#D6FFF6"), 13, glow=0.8), Sp(0.10, 0.10, 0.10, 0, 1.30, 0, 0, A("#E9FFFA"), 12, 8, glow=0.9)]


def buse_f(): return [Cy(0.40, 0.36, 0.03, 0, 0, 0, 0, MUR_F, 20), couronne(0.27, 0.34, 0.034, LAVE)] + [Sp(0.05, 0.02, 0.05, cos(q) * 0.13, 0.035, sin(q) * 0.13, 0, INK, 7, 4) for q in np.linspace(0, 2 * PI, 6)[:-1]]
def jet_f(): return [La([(0, 0), (0.20, 0.04), (0.28, 0.40), (0.22, 0.85), (0.29, 1.25), (0.02, 1.75)], 0, 0, 0, 0, LAVE, 13, glow=1.0), La([(0, 0.02), (0.11, 0.08), (0.16, 0.45), (0.10, 0.95), (0.01, 1.45)], 0, 0, 0, 0, LAVE_C, 10, glow=1.0)]


def trone_f():
    """La grande cheminee ou dort Sire Fournaise : un manteau de pierre, des casseroles, et un paillasson roussi."""
    a = np.linspace(0, PI, 15); ms = [B(3.4, 2.5, 0.8, 0, 0, -0.65, 0, MUR, 0.08), B(3.8, 0.30, 1.0, 0, 2.45, -0.60, 0, MUR_C, 0.05), B(2.2, 1.2, 0.7, 0, 2.7, -0.70, 0, MUR_F, 0.08)] + [Ex([(-0.95, 0.05), (0.95, 0.05)] + [(cos(q) * 0.95, 1.05 + sin(q) * 0.75) for q in a], 0.06, 0, 0, -0.22, 0, LAVE, 0.01, glow=1.0), Ex([(cos(q) * 1.25, 1.05 + sin(q) * 1.02) for q in a] + [(cos(q) * 0.97, 1.05 + sin(q) * 0.77) for q in a[::-1]], 0.18, 0, 0, -0.16, 0, BRONZE, 0.03)]
    ms += [Sp(0.17, 0.12, 0.14, x, 0.12, -0.10, 0, c, 9, 6, glow=g) for x, c, g in ((-0.6, A("#2B222F"), 0), (-0.25, LAVE_C, 1), (0.1, A("#2B222F"), 0), (0.45, LAVE, 1), (0.7, A("#2B222F"), 0))]
    ms += [La([(0, 0), (0.17, 0), (0.20, 0.16), (0.18, 0.16), (0.15, 0.02), (0, 0.02)], -1.2 + 0.36 * k, 2.76, -0.32, 0, BRONZE if k % 2 else FER, 13) for k in range(3)] + [La([(0, 0), (0.08, 0), (0.10, 0.24), (0.05, 0.34), (0, 0.34)], 0.7 + 0.28 * k, 2.76, -0.32, 0, (A("#5B9BE0"), A("#FFD35C"), A("#6CC9AD"))[k], 11) for k in range(3)]
    return ms + [B(2.0, 0.05, 0.75, 0, 0, 0.35, 0, A("#A8794E"), 0.02), B(1.7, 0.06, 0.12, 0, 0, 0.35, 0, A("#6B4A3A"), 0.02)]


# ------------------------------------------------------------------------------------------------------------ ceux de la Forge
def yeux(x, y, z, r, c=BLANC, fache=0.0, p=0.45):
    """Deux yeux ronds ; « fache » : l'angle des sourcils."""
    ms = []
    for s in (-1, 1):
        ms += [Sp(r, r * 1.10, r * 0.60, s * x, y, z, 0, c, 11, 8), Sp(r * p, r * p * 1.3, r * 0.3, s * x * 0.96, y, z + r * 0.50, 0, INK, 8, 6), Sp(r * 0.16, r * 0.16, r * 0.10, s * x * 0.96 + r * 0.16, y + r * 0.26, z + r * 0.74, 0, BLANC, 6, 4)]
        if fache: ms.append(Ex([(-r * 1.1, 0), (r * 1.1, 0), (r * 1.1, r * 0.34), (-r * 1.1, r * 0.34)], r * 0.30, s * x, y + r * 1.15, z + r * 0.36, 0, INK, 0.003, M=Rz(s * fache)))
    return ms


def braisette():
    """Une petite flamme avec des pieds. Elle sautille, elle s'en veut un peu."""
    ms = [La([(0, 0.06), (0.24, 0.10), (0.30, 0.28), (0.22, 0.50), (0.09, 0.70), (0.003, 0.88)], 0, 0, 0, 1, None, 15, glow=0.75), La([(0, 0.10), (0.16, 0.12), (0.20, 0.26), (0.13, 0.42), (0.003, 0.56)], 0, 0, 0.045, 2, None, 12, glow=0.95)] + [La([(0, 0), (0.09, 0.02), (0.09, 0.12), (0.003, 0.34)], s * 0.19, 0.40, -0.03, 1, None, 9, glow=0.75, M=Rz(-s * 26)) for s in (-1, 1)]
    return ms + yeux(0.105, 0.335, 0.245, 0.066, fache=20) + [Sp(0.080, 0.045, 0.110, s * 0.11, 0.045, 0.05, 0, A("#3A2A38"), 9, 6) for s in (-1, 1)] + [Tu([(-0.04, 0.22, 0.292), (0, 0.245, 0.300), (0.04, 0.22, 0.292)], 0.011, 0, INK, 5, n=6)]


def chaudron():
    """Un chaudron qui a mal digere : il recrache tout."""
    ms = [La([(0, 0.10), (0.20, 0.11), (0.36, 0.26), (0.38, 0.44), (0.30, 0.60), (0.34, 0.66), (0.30, 0.70), (0.24, 0.62), (0, 0.58)], 0, 0, 0, 1, None, 20), Cy(0.27, 0.27, 0.03, 0, 0.60, 0, 0, LAVE, 18, glow=1.0)] + [Sp(0.06, 0.05, 0.06, x, 0.64, z, 0, LAVE_C, 9, 6, glow=1.0) for x, z in ((-0.10, 0.05), (0.08, -0.06), (0.13, 0.10))]
    ms += [Cy(0.045, 0.035, 0.14, cos(q) * 0.20, 0.0, sin(q) * 0.20, 0, A("#2B222F"), 8) for q in (-PI / 2, -PI / 2 + 2.1, -PI / 2 + 4.2)] + [Tu([(s * 0.36, 0.52, 0), (s * 0.50, 0.50, 0), (s * 0.48, 0.38, 0), (s * 0.38, 0.38, 0)], 0.030, 0, BRONZE, 7, n=9) for s in (-1, 1)]
    return ms + yeux(0.125, 0.42, 0.335, 0.075, fache=18) + [Sp(0.085, 0.060, 0.04, 0, 0.255, 0.345, 0, A("#3A1D22"), 12, 8), Sp(0.055, 0.035, 0.03, 0, 0.245, 0.368, 0, LAVE, 10, 6, glow=1.0)]


def chauve_cendre():
    """Une chauve-souris de cendre. Ses ailes laissent des traces partout."""
    ms = [Sp(0.17, 0.16, 0.16, 0, 0.06, 0, 1, None, 15, 11)] + [La([(0.07, 0), (0.05, 0.10), (0.003, 0.20)], s * 0.09, 0.16, 0, 1, None, 7, M=Rz(-s * 14)) for s in (-1, 1)] + yeux(0.066, 0.085, 0.135, 0.050, fache=16) + [La([(0.018, 0), (0.002, -0.06)][::-1], s * 0.035, -0.01, 0.150, 0, BLANC, 6) for s in (-1, 1)]
    for s in (-1, 1): m = Ex([(0, 0.05), (0.20, 0.20), (0.46, 0.16), (0.40, 0.0), (0.30, 0.04), (0.24, -0.10), (0.13, -0.02), (0, -0.08)], 0.018, 0, 0, 0, 2, None, 0.004); m.transform(S(s, 1, 1)) if s > 0 else (setattr(m, "v", m.v * [-1, 1, 1]), setattr(m, "n", m.n * [-1, 1, 1]), setattr(m, "f", m.f[:, ::-1])); m.translate(s * 0.12, 0.04, -0.03); ms.append(m)
    return ms


def boulet():
    """Un boulet de basalte heriss e : il roule, et il n'a pas de freins."""
    ms = [Sp(0.28, 0.28, 0.28, 0, 0, 0, 1, None, 16, 11)]; n = 26
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n; r = np.sqrt(1 - y * y); a = i * 2.39996; d = np.array([cos(a) * r, y, sin(a) * r])
        if d[2] > 0.80 and abs(d[1]) < 0.5: continue
        x = np.cross([0.1, 1, 0.2], d); x /= np.linalg.norm(x); w = np.cross(d, x); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = x, d, -w; ms.append(La([(0.062, 0), (0.05, 0.06), (0.004, 0.19)], 0, 0, 0, 2, None, 6, M=T(*(d * 0.24)) @ M, glow=0.35 if i % 3 == 0 else 0.0))
    return ms + yeux(0.090, 0.050, 0.262, 0.058, fache=22)


def enclume():
    """Une enclume qui s'est levee du mauvais pied. Elle en a deux, tres courts."""
    fn = lambda p: smin(smin(sd_box(p, (0, 1.06, 0), (0.56, 0.20, 0.36), 0.06), sd_box(p, (0, 0.72, 0), (0.30, 0.24, 0.24), 0.05), 0.08), sd_box(p, (0, 0.38, 0), (0.46, 0.13, 0.34), 0.05), 0.08)
    m = sdf_mesh(fn, (-0.8, 0.1, -0.6), (0.8, 1.5, 0.6), 0.055, 900, "objet", BLANC, ao=0.2); m.c[:, :3] = 0.70 + 0.30 * np.clip((m.v[:, 1:2] - 0.2) / 1.1, 0, 1); ms = [z2(m, 1), La([(0.19, 0), (0.15, 0.22), (0.004, 0.52)], -0.52, 1.06, 0, 1, None, 11, M=Rz(90)), B(0.96, 0.03, 0.56, 0.02, 1.255, 0, 2, None, 0.012)]
    for s in (-1, 1): ms += [Cy(0.12, 0.10, 0.28, s * 0.22, 0.02, 0, 0, FER_F, 10), Sp(0.16, 0.08, 0.22, s * 0.22, 0.06, 0.07, 0, A("#6B4A3A"), 11, 7), Tu([(s * 0.46, 0.92, 0.05), (s * 0.76, 0.76, 0.18), (s * 0.70, 0.62, 0.42)], [0.085, 0.075], 1, None, 8, n=8), Sp(0.13, 0.13, 0.13, s * 0.70, 0.62, 0.46, 1, None, 12, 8)]
    ms += [Tu([(0.70, 0.30, 0.50), (0.70, 1.15, 0.50)], 0.035, 0, A("#8A5A3E"), 7, n=2), B(0.44, 0.24, 0.24, 0.70, 1.10, 0.50, 0, A("#C9CBDA"), 0.03)]
    return ms + yeux(0.17, 1.06, 0.36, 0.095, fache=20) + [Tu([(-0.13, 0.80, 0.262), (0, 0.76, 0.275), (0.13, 0.80, 0.262)], 0.020, 0, INK, 6, n=7)]


def fournaise():
    """Sire Fournaise : un poele de fonte haut comme une cabane, une porte en guise de bouche, une moustache de fumee."""
    ms = [B(2.10, 0.26, 1.70, 0, 0.42, 0, 0, FER_F, 0.08), B(1.90, 1.75, 1.50, 0, 0.64, 0, 0, A("#A8423A"), 0.22, 3), B(2.14, 0.24, 1.74, 0, 2.34, 0, 0, FER_F, 0.08), B(1.70, 0.18, 1.34, 0, 2.55, 0, 0, FER, 0.06)]
    ms += [B(1.16, 0.62, 0.10, 0, 0.86, 0.76, 0, FER_F, 0.09), B(0.98, 0.46, 0.10, 0, 0.94, 0.785, 0, LAVE, 0.09, glow=1.0), B(0.60, 0.26, 0.10, 0, 0.98, 0.80, 0, LAVE_C, 0.09, glow=1.0)] + [La([(0.075, 0), (0.004, -0.22)][::-1], x, 1.46, 0.86, 0, A("#F3E8D2"), 7) for x in np.linspace(-0.42, 0.42, 6)] + [La([(0.075, 0), (0.004, 0.18)], x, 0.90, 0.86, 0, A("#F3E8D2"), 7) for x in np.linspace(-0.33, 0.33, 5)]
    ms += [Sp(0.27, 0.29, 0.16, s * 0.42, 1.98, 0.74, 0, BLANC, 18, 13) for s in (-1, 1)] + [Sp(0.105, 0.145, 0.05, s * 0.38, 1.96, 0.885, 0, INK, 12, 9) for s in (-1, 1)] + [Sp(0.034, 0.034, 0.02, s * 0.38 + 0.04, 2.03, 0.93, 0, BLANC, 7, 5) for s in (-1, 1)] + [Tu([(s * 0.12, 2.20, 0.84), (s * 0.44, 2.40, 0.84), (s * 0.80, 2.36, 0.74)], [0.075, 0.06, 0.03], 0, A("#2B222F"), 7, n=8) for s in (-1, 1)]
    for s in (-1, 1):                                                                       # la moustache, les bras, les pieds
        ms += [Tu([(0.02 * s, 1.62, 0.88), (s * 0.36, 1.66, 0.98), (s * 0.78, 1.52, 0.92), (s * 1.06, 1.74, 0.78)], [0.17, 0.20, 0.14, 0.04], 0, A("#EDE6F5"), 10, n=14), Tu([(s * 0.92, 1.55, 0.05), (s * 1.42, 1.30, 0.30), (s * 1.36, 0.96, 0.80)], [0.17, 0.16], 0, FER, 9, n=11), Sp(0.30, 0.28, 0.32, s * 1.36, 0.92, 0.92, 0, BRONZE, 15, 11), Cy(0.24, 0.17, 0.46, s * 0.62, 0.0, 0.05, 0, FER, 13), Sp(0.36, 0.17, 0.48, s * 0.62, 0.13, 0.16, 0, FER_F, 15, 9)]
        ms += [Tu([(s * 0.96, y, 0.55), (s * 0.99, y, -0.55)], 0.035, 0, BRONZE, 6, n=2) for y in (0.95, 1.55, 2.12)]
    # le tuyau, sa couronne de braises, la bouilloire
    ms += [Cy(0.34, 0.30, 0.85, 0.34, 2.70, -0.20, 0, FER, 16), La([(0.30, 0), (0.44, 0.05), (0.44, 0.16), (0.30, 0.20)], 0.34, 3.48, -0.20, 0, FER_F, 18), Cy(0.27, 0.27, 0.04, 0.34, 3.60, -0.20, 0, LAVE, 16, glow=1.0), La([(0, 0), (0.24, 0), (0.28, 0.14), (0.17, 0.32), (0, 0.35)], -0.48, 2.72, 0.10, 0, A("#5B9BE0"), 17), Tu([(-0.70, 2.84, 0.10), (-0.90, 2.98, 0.10), (-0.92, 3.10, 0.10)], [0.06, 0.035], 0, A("#5B9BE0"), 7, n=5), Sp(0.045, 0.045, 0.045, -0.48, 3.10, 0.10, 0, BRONZE, 8, 6)]
    q = np.linspace(0, 2 * PI, 31); ms += [Tu([(cos(a) * 0.40 + 0.34, 3.72, sin(a) * 0.40 - 0.20) for a in q], 0.055, 0, OR, 7, caps=False)] + [La([(0.075, 0), (0.004, 0.30)], cos(k * PI / 3) * 0.40 + 0.34, 3.74, sin(k * PI / 3) * 0.40 - 0.20, 0, OR, 7) for k in range(6)]
    return ms


# ------------------------------------------------------------------------------------------------------------ le Palais de glace, dedans
GLA, GLA_F, GLA_C = A("#8FBDE6"), A("#5580B8"), A("#CDE8FA")
PALAIS = (GLA, GLA_F, GLA_C)
def pan_g(w=2.0, g=3): return assises(w, 2.72, 0.16, PALAIS, g) + [B(w, 0.20, 0.34, 0, 2.70, 0, 0, NEIGE, 0.05), B(w, 0.16, 0.30, 0, 0, 0, 0, GLA_F, 0.02), B(w, 0.06, 0.24, 0, 1.52, 0, 0, GLA_C, 0.01)]
def pan_g1(): return pan_g(g=5) + [La([(0.08, 0), (0.003, -h)][::-1], x, 2.70, 0.20, 0, GLACE_C, 6, glow=0.35) for x, h in ((-0.75, 0.55), (-0.42, 0.34), (-0.08, 0.72), (0.30, 0.42), (0.66, 0.60))]


def pan_g2():
    """Une fenetre ronde sur une aurore."""
    y = 1.76; ms = pan_g(g=8) + [Cy(0.62, 0.62, 0.05, 0, 0, 0, 0, A("#2B3F86"), 32, glow=0.55, M=T(0, y, 0.09) @ Rx(90))] + [Tu([(-0.52, y - 0.12 + 0.13 * k, 0.15), (-0.15, y + 0.10 + 0.13 * k, 0.15), (0.18, y - 0.06 + 0.13 * k, 0.15), (0.50, y + 0.10 + 0.11 * k, 0.15)], [0.035, 0.065, 0.055, 0.02], 0, c, 6, n=14, glow=1.0) for k, c in enumerate((A("#7DFFC8"), A("#7FD6FF"), A("#C79BFF")))]
    return ms + [Tu([(cos(q) * 0.64, y + sin(q) * 0.64, 0.17) for q in np.linspace(0, 2 * PI, 37)], 0.085, 0, NEIGE, 8, caps=False)] + [St(0.045, x, y_, 0.16, 0, BLANC, 0.01, glow=1.0) for x, y_ in ((-0.30, y + 0.42), (0.34, y + 0.38), (0.05, y + 0.50), (0.42, y - 0.34))]


def pan_g3():
    """Le portrait du Roi, sculpte dans la glace. Il a froid aux oreilles."""
    ms = pan_g(g=11) + [B(1.36, 1.56, 0.06, 0, 0.98, 0.10, 0, NEIGE, 0.05), B(1.14, 1.34, 0.03, 0, 1.09, 0.135, 0, A("#3F62A8"), 0.01)]; y = 1.72
    ms += [Sp(0.36, 0.34, 0.07, 0, y, 0.165, 0, GLACE_C, 18, 11), Tu([(-0.40, y - 0.34, 0.20), (0, y - 0.44, 0.22), (0.40, y - 0.34, 0.20)], 0.075, 0, A("#E2574C"), 8, n=9)] + [Sp(0.050, 0.062, 0.02, s * 0.13, y + 0.05, 0.232, 0, INK, 9, 7) for s in (-1, 1)] + [La([(0.045, 0), (0.003, -0.26)][::-1], x, y - 0.10, 0.225, 0, BLANC, 6, glow=0.4) for x in (-0.10, 0, 0.10)] + [La([(0.045, 0), (0.003, 0.24)], x, y + 0.29, 0.18, 0, OR, 6) for x in (-0.24, -0.12, 0, 0.12, 0.24)]
    return ms


def pan_g_porte():
    ms = []
    for s in (-1, 1): ms += [m.translate(s * 1.5, 0, 0) for m in assises(1.0, 2.72, 0.16, PALAIS, 14 + s)] + [B(1.0, 0.20, 0.34, s * 1.5, 2.70, 0, 0, NEIGE, 0.05), Tu([(s * 1.10 + 0.05 * cos(t * 9), t * 2.55, 0.10 + 0.05 * sin(t * 9)) for t in np.linspace(0, 1, 22)], 0.13, 0, GLACE_C, 8, n=30, glow=0.3), B(0.40, 0.20, 0.40, s * 1.10, 0, 0.08, 0, GLA_F, 0.04)]
    return ms + [B(2.0, 0.40, 0.16, 0, 2.50, 0, 0, GLA_F, 0.004), Ex([(-1.25, 2.52), (1.25, 2.52), (0.80, 2.95), (0, 3.32), (-0.80, 2.95)], 0.26, 0, 0, 0.08, 0, GLACE, 0.04), St(0.20, 0, 2.84, 0.22, 0, GLACE_C, 0.04, glow=1.0)] + [Sp(0.55, 0.09, 0.22, x, y, 0.08, 0, NEIGE, 11, 5) for x, y in ((-0.75, 2.98), (0.75, 2.98), (0, 3.30))]


def battant_g():
    """Un battant de glace epaisse, avec un grand flocon grave."""
    ms = [B(0.97, 2.42, 0.10, 0.485, 0.02, 0, 0, GLACE, 0.03)]
    for f in (1, -1):
        for k in range(6): q = k * PI / 3; d = np.array([cos(q), sin(q)]); ms.append(Tu([(0.49, 1.45, f * 0.062), (0.49 + d[0] * 0.36, 1.45 + d[1] * 0.36, f * 0.062)], 0.022, 0, BLANC, 5, n=2, glow=0.6)); ms += [Tu([(0.49 + d[0] * 0.22, 1.45 + d[1] * 0.22, f * 0.062), (0.49 + d[0] * 0.30 + cos(q + s * 1.1) * 0.11, 1.45 + d[1] * 0.30 + sin(q + s * 1.1) * 0.11, f * 0.062)], 0.015, 0, BLANC, 5, n=2, glow=0.6) for s in (-1, 1)]
        ms += [B(0.93, 0.08, 0.03, 0.485, y, f * 0.060, 0, NEIGE, 0.012) for y in (0.10, 2.30)] + [Sp(0.06, 0.06, 0.04, 0.88, 0.95, f * 0.08, 0, OR, 10, 7)]
    return ms


def pan_g_bas(w=2.0): return [B(w, 0.32, 0.20, 0, 0, 0, 0, GLA_F, 0.02), Sp(w * 0.52, 0.12, 0.17, 0, 0.36, 0, 0, NEIGE, 14, 6)]


def dalle_g():
    r = np.random.default_rng(23); return [plat_rect(x, z, 0.975, 0.975, 0.0, mixc(A("#9CC6EA"), A("#BFE0F6"), r.random())) for x in (-0.5, 0.5) for z in (-0.5, 0.5)] + [plat_rect(0, 0, 2.0, 2.0, -0.006, A("#6F9CCF"))] + [Ex([(-0.42, 0.0), (0.05, 0.03), (0.40, 0.22), (0.38, 0.25), (0.03, 0.06), (-0.42, 0.02)], 0.003, 0.05, 0, 0.1, 0, A("#E6F6FF"), 0.0, M=T(0, 0.003, 0) @ Rx(-90))]


def tapis_g(): return [plat_rect(0, 0, 1.60, 2.0, 0.012, A("#3F62A8")), plat_rect(-0.74, 0, 0.10, 2.0, 0.014, NEIGE), plat_rect(0.74, 0, 0.10, 2.0, 0.014, NEIGE)] + [St(0.11, x, 0.016, z, 0, GLACE_C, 0.004, M=Rx(-90)) for x, z in ((-0.36, -0.6), (0.34, -0.1), (-0.30, 0.45))]


def lustre_g():
    """Un candelabre de glace : ses bougies ne fondent pas, elles gelent."""
    ms = [La([(0, 0), (0.27, 0), (0.22, 0.09), (0.09, 0.15), (0, 0.16)], 0, 0, 0, 0, GLA_F, 14), Tu([(0.03 * cos(t * 12), 0.1 + t * 1.15, 0.03 * sin(t * 12)) for t in np.linspace(0, 1, 14)], 0.055, 0, GLACE_C, 7, n=18, glow=0.25)]
    for x, y in ((-0.36, 1.42), (0.0, 1.55), (0.36, 1.42)): ms += [Tu([(0, 0.95, 0), (x * 0.7, 1.05, 0), (x, y - 0.12, 0)], [0.04, 0.026], 0, GLACE, 6, n=7), eclat_glace(0.30, 0.075, T(x, y - 0.12, 0), 6, 0.95)]
    return ms


def statue_ours():
    """Un ours de glace, assis. Il attend que l'on applaudisse."""
    fn = lambda p: smin(smin(smin(sd_ellipsoid(p, (0, 0.72, -0.05), (0.44, 0.60, 0.40)), sd_ellipsoid(p, (0, 1.46, 0.08), (0.30, 0.28, 0.29)), 0.10), np.minimum(sd_ellipsoid(p, (0.30, 0.22, 0.30), (0.17, 0.17, 0.32)), sd_ellipsoid(p, (-0.30, 0.22, 0.30), (0.17, 0.17, 0.32))), 0.08), sd_ellipsoid(p, (0, 1.38, 0.36), (0.13, 0.11, 0.14)), 0.05)
    m = sdf_mesh(fn, (-0.7, -0.05, -0.6), (0.7, 1.9, 0.8), 0.06, 1100, "objet", BLANC, ao=0.2); m.c[:, :3] = mixc(GLACE_F, GLACE_C, np.clip(m.v[:, 1:2] / 1.7, 0, 1)); ms = [z2(m, 0, 0.18)] + [Sp(0.09, 0.09, 0.06, s * 0.21, 1.70, 0.02, 0, GLACE_C, 10, 7) for s in (-1, 1)] + [Sp(0.035, 0.045, 0.02, s * 0.11, 1.52, 0.345, 0, INK, 8, 6) for s in (-1, 1)]
    return ms + [Sp(0.045, 0.035, 0.03, 0, 1.43, 0.50, 0, INK, 8, 6), Sp(0.62, 0.10, 0.55, 0, 0, 0.05, 0, NEIGE, 15, 6)] + [Tu([(s * 0.36, 1.10, 0.10), (s * 0.40, 0.82, 0.36), (s * 0.10, 0.80, 0.50)], [0.12, 0.10], 0, GLACE, 8, n=7) for s in (-1, 1)]


def source_g():
    """La source chaude : une theiere geante, toujours pleine."""
    ms = [Cy(0.62, 0.66, 0.16, 0, 0, 0, 0, GLA_F, 22), La([(0, 0), (0.42, 0), (0.56, 0.22), (0.54, 0.46), (0.34, 0.66), (0.20, 0.70), (0, 0.70)], 0, 0.16, 0, 0, A("#F0705E"), 24), La([(0.21, 0), (0.24, 0.03), (0.14, 0.12), (0, 0.14)], 0, 0.86, 0, 0, NEIGE, 18), Sp(0.055, 0.055, 0.055, 0, 1.04, 0, 0, OR, 10, 7), Tu([(0.50, 0.42, 0), (0.80, 0.56, 0), (0.92, 0.82, 0)], [0.12, 0.08, 0.055], 0, A("#F0705E"), 9, n=8), Tu([(-0.50, 0.68, 0), (-0.88, 0.70, 0), (-0.90, 0.36, 0), (-0.52, 0.30, 0)], 0.055, 0, A("#F0705E"), 8, n=13)]
    return ms + [St(0.13, 0, 0.52, 0.53, 0, NEIGE, 0.03)] + [La([(0.03, 0), (0.09, 0.14), (0.04, 0.30), (0.10, 0.44), (0.01, 0.54)], x, 0.98 + y, 0, 0, A("#FFF1E2"), 9, glow=0.7) for x, y in ((0.95, -0.05), (0.02, 0.16))]


def buse_g(): return [Cy(0.40, 0.36, 0.03, 0, 0, 0, 0, GLA_F, 20), couronne(0.27, 0.34, 0.034, A("#8FF0FF"))] + [Sp(0.05, 0.02, 0.05, cos(q) * 0.13, 0.035, sin(q) * 0.13, 0, A("#2B3F86"), 7, 4) for q in np.linspace(0, 2 * PI, 6)[:-1]]
def jet_g(): return [La([(0, 0), (0.18, 0.04), (0.26, 0.38), (0.20, 0.85), (0.27, 1.25), (0.02, 1.72)], 0, 0, 0, 0, A("#A9EEFF"), 13, glow=0.95), La([(0, 0.02), (0.10, 0.08), (0.14, 0.45), (0.09, 0.95), (0.01, 1.45)], 0, 0, 0, 0, BLANC, 10, glow=1.0)]


def trone_g():
    """Le trone du Roi Glaglagla : trois couvertures, deux bouillottes, et de la glace tout autour."""
    ms = [B(3.0, 0.34, 1.7, 0, 0, -0.35, 0, GLA_F, 0.08), B(2.4, 0.30, 1.35, 0, 0.32, -0.42, 0, GLACE, 0.07), B(1.7, 0.36, 1.05, 0, 0.60, -0.38, 0, A("#E2574C"), 0.16, 3), B(1.55, 1.9, 0.30, 0, 0.60, -0.95, 0, GLACE_C, 0.12, 2)] + [B(0.34, 0.75, 1.0, s * 0.95, 0.60, -0.42, 0, GLACE, 0.10, 2) for s in (-1, 1)]
    ms += [eclat_glace(h, 0.20 + 0.03 * h, T(x, 0.6, -1.0) @ Rz(-x * 9)) for x, h in ((-1.15, 2.1), (-0.70, 2.9), (-0.25, 3.5), (0.25, 3.5), (0.70, 2.9), (1.15, 2.1))]
    return ms + [B(1.78, 0.14, 0.30, 0, 0.92, 0.10, 0, A("#FFD35C"), 0.06), B(1.74, 0.14, 0.26, 0, 0.86, 0.22, 0, A("#5B9BE0"), 0.06), Sp(0.24, 0.13, 0.32, 0.95, 1.46, -0.25, 0, A("#F58FA8"), 13, 8), Sp(0.05, 0.05, 0.06, 0.95, 1.50, 0.08, 0, CREME, 8, 6)]


# ------------------------------------------------------------------------------------------------------------ ceux du Palais
def boule_neige():
    """Une boule de neige avec des bottes. Elle saute de joie, mais mechamment."""
    m = ellipsoid((0.30, 0.29, 0.30), (0, 0.36, 0), 18, 12); m.c[:, :3] = 0.80 + 0.20 * np.clip((m.v[:, 1:2] - 0.08) / 0.55, 0, 1); ms = [z2(m, 1)] + [Sp(0.09, 0.055, 0.13, s * 0.12, 0.05, 0.05, 2, None, 10, 6) for s in (-1, 1)] + [Cy(0.055, 0.05, 0.10, s * 0.12, 0.06, 0.0, 2, None, 8) for s in (-1, 1)]
    return ms + yeux(0.105, 0.42, 0.262, 0.064, fache=20) + [La([(0.036, 0), (0.003, 0.19)], 0, 0.345, 0.285, 0, A("#F28B3C"), 7, M=Rx(86)), Tu([(cos(q) * 0.16, 0.60 + 0.02 * sin(q * 4), sin(q) * 0.16) for q in np.linspace(0, 2 * PI, 17)], 0.040, 2, None, 6, caps=False), Sp(0.15, 0.13, 0.15, 0, 0.62, 0, 2, None, 12, 7), Sp(0.055, 0.055, 0.055, 0, 0.77, 0, 0, NEIGE, 9, 6)]


def lanceur():
    """Un bonhomme de neige en colere : il lance ses propres boutons."""
    ms = [Sp(0.34, 0.30, 0.32, 0, 0.28, 0, 1, None, 17, 11), Sp(0.24, 0.22, 0.23, 0, 0.70, 0, 1, None, 15, 10)] + yeux(0.085, 0.76, 0.195, 0.056, fache=22) + [La([(0.035, 0), (0.003, 0.22)], 0, 0.69, 0.215, 0, A("#F28B3C"), 7, M=Rx(88)), Sp(0.055, 0.045, 0.03, 0, 0.60, 0.215, 0, A("#2B3F86"), 9, 6)]
    ms += [Sp(0.030, 0.030, 0.02, 0, 0.22 + 0.12 * k, 0.315 - 0.02 * k, 0, INK, 7, 5) for k in range(3)] + [La([(0, 0), (0.20, 0.0), (0.21, 0.05), (0.16, 0.06), (0.15, 0.20), (0, 0.22)], 0.02, 0.88, 0, 2, None, 15, M=Rz(-9))] + [Tu([(cos(q) * 0.22, 0.51, sin(q) * 0.21) for q in np.linspace(0, 2 * PI, 17)], 0.045, 2, None, 6, caps=False)]
    for s in (-1, 1): ms += [Tu([(s * 0.26, 0.46, 0), (s * 0.48, 0.60, 0.08), (s * 0.56, 0.78, 0.12)], [0.024, 0.014], 0, A("#6B4A3A"), 5, n=5)]
    return ms + [Sp(0.10, 0.10, 0.10, 0.57, 0.84, 0.13, 0, NEIGE, 10, 7)]


def flocon_vole():
    """Un flocon qui a appris a voler, puis a bouder."""
    ms = [Sp(0.15, 0.15, 0.11, 0, 0.06, 0, 1, None, 14, 10, glow=0.35)] + yeux(0.060, 0.075, 0.085, 0.045, fache=16)
    for k in range(6):
        q = k * PI / 3 + PI / 6; d = np.array([cos(q), sin(q), 0]); o = np.array([0, 0.06, 0]); ms.append(Tu([tuple(o + d * 0.10), tuple(o + d * 0.36)], [0.032, 0.018], 2, None, 6, n=3, glow=0.5))
        for s in (-1, 1): e = np.array([cos(q + s * 0.95), sin(q + s * 0.95), 0]); ms.append(Tu([tuple(o + d * 0.23), tuple(o + d * 0.23 + e * 0.11)], [0.020, 0.010], 2, None, 5, n=2, glow=0.5))
    return ms


def herisson_glace():
    """Une boule de glacons : elle roule, et elle pique."""
    ms = [Sp(0.26, 0.26, 0.26, 0, 0, 0, 1, None, 16, 11, glow=0.12)]; n = 34
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n; r = np.sqrt(1 - y * y); a = i * 2.39996; d = np.array([cos(a) * r, y, sin(a) * r])
        if d[2] > 0.80 and abs(d[1]) < 0.5: continue
        x = np.cross([0.1, 1, 0.2], d); x /= np.linalg.norm(x); w = np.cross(d, x); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = x, d, -w; ms.append(La([(0.042, 0), (0.034, 0.10), (0.003, 0.24)], 0, 0, 0, 2, None, 5, M=T(*(d * 0.23)) @ M, glow=0.35))
    return ms + yeux(0.086, 0.045, 0.244, 0.056, fache=22)


def morse_garde():
    """Un morse en uniforme. Il controle les billets, mais il n'y a jamais eu de billets."""
    fn = lambda p: smin(smin(sd_ellipsoid(p, (0, 0.62, 0), (0.50, 0.58, 0.46)), sd_ellipsoid(p, (0, 1.24, 0.10), (0.36, 0.33, 0.34)), 0.12), sd_tube(p, [(0, 0.28, -0.25), (0, 0.16, -0.62), (0, 0.20, -0.92)], [0.32, 0.22, 0.12], 10), 0.10)
    m = sdf_mesh(fn, (-0.75, 0, -1.2), (0.75, 1.8, 0.7), 0.055, 1000, "objet", BLANC, ao=0.25); m.c[:, :3] = 0.70 + 0.30 * np.clip(m.v[:, 1:2] / 1.4, 0, 1); ms = [z2(m, 1)] + yeux(0.14, 1.36, 0.40, 0.066, fache=18) + [Sp(0.17, 0.13, 0.13, s * 0.11, 1.13, 0.42, 0, A("#F2E3D6"), 13, 9) for s in (-1, 1)] + [Sp(0.055, 0.040, 0.03, 0, 1.24, 0.505, 0, INK, 9, 6)]
    ms += [Tu([(s * 0.10, 1.04, 0.50), (s * 0.11, 0.86, 0.54), (s * 0.09, 0.70, 0.50)], [0.045, 0.036, 0.010], 0, BLANC, 7, n=7) for s in (-1, 1)] + [Cy(0.27, 0.30, 0.17, 0, 1.52, 0.02, 2, None, 18), Cy(0.31, 0.31, 0.035, 0, 1.50, 0.06, 0, INK, 18), St(0.075, 0, 1.61, 0.325, 0, OR, 0.02)]
    for s in (-1, 1): ms += [Sp(0.13, 0.34, 0.07, s * 0.58, 0.66, 0.12, 1, None, 11, 9), Sp(0.24, 0.05, 0.14, s * 0.20, 0.14, -0.98, 1, None, 10, 6)] + [Tu([(s * 0.12, 1.12 - 0.03 * k, 0.54), (s * 0.34, 1.10 - 0.06 * k, 0.56)], 0.007, 0, INK, 4, n=2) for k in range(3)]
    return ms + [B(0.12, 0.60, 0.03, 0, 0.45, 0.475, 2, None, 0.01)] + [Sp(0.034, 0.034, 0.02, s * 0.13, 0.52 + 0.16 * k, 0.47 - 0.015 * k, 0, OR, 7, 5) for s in (-1, 1) for k in range(3)]


def roi_glaglagla():
    """Le Roi Glaglagla : un geant de glace qui a toujours froid. Quatre echarpes, une bouillotte, une couronne de stalactites."""
    fn = lambda p: smin(smin(smin(sd_ellipsoid(p, (0, 1.22, 0), (1.02, 1.02, 0.80)), sd_ellipsoid(p, (0, 2.42, 0.16), (0.66, 0.60, 0.58)), 0.20), np.minimum(sd_ellipsoid(p, (0.52, 0.32, 0.12), (0.36, 0.36, 0.44)), sd_ellipsoid(p, (-0.52, 0.32, 0.12), (0.36, 0.36, 0.44))), 0.14), np.minimum.reduce([sd_tube(p, [(s * 0.80, 1.75, 0.05), (s * 1.34, 1.35, 0.30), (s * 1.22, 0.92, 0.76)], [0.30, 0.28, 0.24], 10) for s in (-1, 1)]), 0.12) + 0.035 * np.abs(np.sin(p[:, 1] * 5 + bosses(p, 0.8, 2, 3.0)))
    m = sdf_mesh(fn, (-1.9, -0.05, -1.1), (1.9, 3.3, 1.4), 0.075, 3000, "objet", BLANC, ao=0.35); t = np.clip(m.v[:, 1:2] / 3.0, 0, 1); m.c[:, :3] = mixc(mixc(GLACE_F, GLACE, t), GLACE_C, np.clip(m.n[:, 1:2] * 0.9, 0, 1)); ms = [z2(m, 0, 0.10)]
    ms += [Sp(0.20, 0.23, 0.13, s * 0.25, 2.56, 0.64, 0, BLANC, 16, 11) for s in (-1, 1)] + [Sp(0.085, 0.115, 0.05, s * 0.23, 2.55, 0.755, 0, INK, 11, 8) for s in (-1, 1)] + [Sp(0.028, 0.028, 0.02, s * 0.23 + 0.03, 2.61, 0.795, 0, BLANC, 7, 5) for s in (-1, 1)] + [Tu([(s * 0.08, 2.76, 0.70), (s * 0.28, 2.88, 0.70), (s * 0.52, 2.82, 0.58)], [0.06, 0.05, 0.02], 0, NEIGE, 7, n=7) for s in (-1, 1)]
    ms += [Sp(0.13, 0.10, 0.11, 0, 2.40, 0.78, 0, A("#F58FA8"), 13, 9), B(0.44, 0.13, 0.05, 0, 2.12, 0.70, 0, A("#2B3F86"), 0.05)] + [B(0.062, 0.05, 0.05, x, 2.20, 0.725, 0, BLANC, 0.01) for x in (-0.15, -0.05, 0.05, 0.15)] + [B(0.062, 0.05, 0.05, x, 2.125, 0.725, 0, BLANC, 0.01) for x in (-0.10, 0.0, 0.10)]      # il claque des dents
    ms += [La([(0.07, 0), (0.004, -h)][::-1], x, 2.10 - 0.02 * abs(x), 0.62 - 0.35 * abs(x), 0, GLACE_C, 6, glow=0.4) for x, h in ((-0.36, 0.34), (-0.20, 0.52), (0.0, 0.62), (0.20, 0.52), (0.36, 0.34))]
    for k, c in enumerate((A("#E2574C"), A("#FFD35C"), A("#5B9BE0"), A("#6CC9AD"))): ms.append(Tu([(cos(q) * (0.66 + 0.05 * k), 1.95 - 0.12 * k + 0.03 * sin(q * 3 + k), sin(q) * (0.58 + 0.05 * k) + 0.08) for q in np.linspace(0, 2 * PI, 27)], 0.105, 0, c, 8, caps=False))
    ms += [B(0.24, 0.85, 0.10, 0.42, 1.00, 0.86, 0, A("#E2574C"), 0.03, M=Rz(-6)), B(0.22, 0.65, 0.10, -0.30, 1.05, 0.90, 0, A("#5B9BE0"), 0.03, M=Rz(8)), Sp(0.20, 0.26, 0.11, 0, 0.95, 0.92, 0, A("#F0705E"), 14, 10), Cy(0.06, 0.06, 0.10, 0, 1.20, 0.92, 0, CREME, 9)]
    ms += [eclat_glace(h, 0.11, T(x, 2.88 - 0.22 * abs(x), z) @ Rz(-x * 22) @ Rx(-6), 6, 0.55) for x, z, h in ((-0.46, 0.06, 0.52), (-0.24, 0.18, 0.74), (0.0, 0.22, 0.95), (0.24, 0.18, 0.74), (0.46, 0.06, 0.52), (-0.34, -0.26, 0.56), (0.34, -0.26, 0.56), (0.0, -0.34, 0.70))]
    q = np.linspace(0, 2 * PI, 29); return ms + [Tu([(cos(a) * 0.53, 2.90 - 0.03 * cos(a * 2), sin(a) * 0.40 - 0.02) for a in q], 0.065, 0, OR, 7, caps=False)]


def roc(k):
    """Les rochers du volcan : du basalte, et le feu qui dort encore dans leurs fentes."""
    dims = (((0.54, 0.44, 0.52), 0.20), ((0.50, 0.58, 0.42), 0.26), ((0.58, 0.36, 0.47), 0.14))[k - 1]; (rx, ry, rz), cy = dims; R = np.random.default_rng(20 + k); D = R.normal(size=(9, 3)); D[:, 1] = np.abs(D[:, 1]) * 0.8; D /= np.linalg.norm(D, axis=1)[:, None]; q = R.uniform(0.72, 0.94, 9)
    def fn(p):
        o = (p - np.array([0, cy, 0], F32)) / np.array([rx, ry, rz], F32); d = np.linalg.norm(o, axis=1) - 1
        for a, c in zip(D, q): d = smax(d, o @ a.astype(F32) - F32(c), 0.07)
        return d * min(rx, ry, rz)
    m = sdf_mesh(fn, (-0.75, -0.25, -0.70), (0.75, 1.0, 0.70), 0.045, 300, "objet", BLANC, ao=0.12); t = np.clip(0.30 + 0.70 * m.n[:, 1:2], 0, 1); m.c[:, :3] = mixc(BASALTE_F, mixc(BASALTE, BASALTE_C, 0.35), t) * np.clip(m.c[:, :3], 0.55, 1); ms = [z2(m)]
    for j in range(3):
        a, b = R.uniform(0, 6.28), R.uniform(0.1, 0.7); L = []
        for _ in range(4): u = np.array([cos(a) * cos(b), sin(b), sin(a) * cos(b)]); f = [min(1.0, q[i] / max(1e-3, float(u @ D[i]))) if u @ D[i] > 0 else 1.0 for i in range(9)]; r_ = min(f) * 0.985; L.append((u[0] * rx * r_, cy + u[1] * ry * r_, u[2] * rz * r_)); a += R.uniform(-0.5, 0.5); b += R.uniform(-0.42, 0.1)
        ms.append(Tu(L, [0.010, 0.019, 0.008], 0, LAVE, 5, n=7, glow=1.0))
    return ms


DEHORS = {
    "volcan": {"roc_1": lambda: roc(1), "roc_2": lambda: roc(2), "roc_3": lambda: roc(3), "cime": cime_volcan, "coulees": coulees, "cratere": cratere, "facade": facade_volcan, "rune": rune, "battant": lambda: battant_pierre(BASALTE, BASALTE_C, BRONZE), "vestibule": lambda: vestibule(True), "pont": pont_basalte, "brasero": brasero, "flamme": flamme, "colonnes_1": lambda: colonnes(1, 13, 1.0, 0.6, 2.7), "colonnes_2": lambda: colonnes(2, 19, 1.35, 0.8, 3.9), "colonnes_3": lambda: colonnes(3, 8, 0.72, 0.3, 1.3),
               "arbre_brule_1": lambda: arbre_brule(1, 2.3), "arbre_brule_2": lambda: arbre_brule(5, 3.0), "fumerolle": fumerolle, "forge": forge_dehors},
    "froid": {"cime": cime_froid, "facade": facade_froid, "etoile": etoile_porte, "battant": battant_glace, "vestibule": vestibule, "bloc": bloc_glace, "cloche": cloche_nord, "stalagmites_1": lambda: stalagmites(1, 7, 0.8, 2.2), "stalagmites_2": lambda: stalagmites(2, 11, 1.2, 3.4), "stalagmites_3": lambda: stalagmites(5, 5, 0.55, 1.1),
              "arche": arche_glace, "bonhomme": bonhomme, "igloo": igloo, "traineau": traineau},
}
DEDANS = {
    "forge": {"pan": pan_f1, "pan_fenetre": pan_f2, "pan_portrait": pan_f3, "pan_porte": pan_f_porte, "battant": battant_f, "pan_bas": pan_f_bas, "dalle": dalle_f, "tapis_long": tapis_f, "bougies": torchere, "armure": armure_f, "coffre": lambda: coffre_c(A("#6B3A34"), BRONZE, A("#2B1A22"), (LAVE_C, LAVE, A("#FFB3C4"), BLANC)), "couvercle": lambda: couvercle_c(A("#7F4A3E"), BRONZE, LAVE),
              "fontaine": source_f, "buse": buse_f, "feu_froid": jet_f, "trone": trone_f, "braisette": braisette, "chaudron": chaudron, "chauve": chauve_cendre, "boulet": boulet, "enclume": enclume, "fournaise": fournaise},
    "glacier": {"pan": pan_g1, "pan_fenetre": pan_g2, "pan_portrait": pan_g3, "pan_porte": pan_g_porte, "battant": battant_g, "pan_bas": pan_g_bas, "dalle": dalle_g, "tapis_long": tapis_g, "bougies": lustre_g, "armure": statue_ours, "coffre": lambda: coffre_c(A("#6FA8D8"), NEIGE, A("#1E2C55"), (GLACE_C, A("#FFE08A"), A("#C79BFF"), BLANC)), "couvercle": lambda: couvercle_c(A("#8FC4EA"), NEIGE, A("#FFE08A")),
                "fontaine": source_g, "buse": buse_g, "feu_froid": jet_g, "trone": trone_g, "boule": boule_neige, "lanceur": lanceur, "flocon": flocon_vole, "herisson": herisson_glace, "morse": morse_garde, "glaglagla": roi_glaglagla},
}
SANS_OMBRE = ("vestibule", "coulees", "dalle", "tapis_long", "feu_froid", "buse", "flamme", "cratere", "rune", "etoile")


def main(quoi=()):
    for f, l in {**DEHORS, **DEDANS}.items():
        if quoi and f not in quoi: continue
        out = {k: (merge(fn(), "objet") if k in SANS_OMBRE else finish(fn())) for k, fn in l.items()}; r = save_static(os.path.join(OUT, f + ".glb"), out); print(f, {k: int(v) for k, v in r.items()}, sum(r.values()), flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
