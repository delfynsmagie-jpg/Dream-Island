"""Les neuf autres salles des maisons de jeux de Belle-Etoile (voir maisons.py, qui les ecrit avec les siennes).

salon de l'enquete, cafe des jeux, studio photo, hall des Hauts-de-Forme, cuisine, chambre close, podium de mode, mini-golf et grand chantier.
"""
import numpy as np

from maisons import *  # noqa: F401,F403
from maisons import B, Bo, Cy, Sp, Tu, Ex, St, La, T, Rx, Ry, Rz, S, PI, H, GOLD, METAL, WHITE, CREAM, WOOD, WOOD_D, WOOD_L, NEIGE, ENCRE, VERT, OR, CREME_, ROUGE_, BLEU_, NOIR_, pose, mixc, quads, sol, mur, salle, fenetre, rideau, tapis_rond, applique, cadre, plante, banquette, gradin, sapin, piano_droit, _copie, arch_poly, round_poly, Mesh, z2, neon_trait
import ville_batiments as VIL
from maisons_ville import chapeau_melon, tasse, toque, appareil, cadenas, point_question, mannequin, drapeau_golf, casque_chantier, note

sin, cos = np.sin, np.cos
BLANC = np.ones(3)
ROND = lambda n, a0=0.0: [a0 + 2 * PI * k / n for k in range(n)]


# ------------------------------------------------------------------------------------------------ petits meubles communs
def livres(w, y, z, r, h=0.30, couleurs=("#B5483E", "#4B5FA8", "#5E8F63", "#D9A441", "#7A5AA6", "#F0E2C4")):
    ms, x = [], -w / 2
    while x < w / 2 - 0.05:
        e = r.uniform(0.045, 0.085); hh = h * r.uniform(0.72, 1.0)
        if r.uniform() < 0.10: x += 0.07; continue
        ms.append(B(e - 0.006, hh, 0.20 * r.uniform(0.85, 1.0), x + e / 2, y, z, 0, H(couleurs[int(r.integers(len(couleurs)))]) * r.uniform(0.92, 1.06), 0.0)); x += e
    return ms


def biblio(w=2.4, h=2.7, rangs=6, graine=3, c=WOOD_D):
    r = np.random.default_rng(graine); ms = [B(w + 0.16, 0.14, 0.44, 0, 0, 0, 0, c * 0.92, 0.02), B(w + 0.22, 0.12, 0.50, 0, h, 0, 0, c * 1.12, 0.03), B(w, h, 0.05, 0, 0, -0.18, 0, c * 0.70, 0.01)] + [B(0.08, h, 0.40, s * (w / 2 + 0.02), 0, 0, 0, c, 0.015) for s in (-1, 1)]
    for k in range(rangs): y = 0.16 + (h - 0.20) * k / rangs; ms += [B(w, 0.04, 0.36, 0, y - 0.04, 0, 0, c * 1.05, 0.008)] + livres(w - 0.10, y, 0.02, r, (h - 0.2) / rangs - 0.10)
    return ms


def fauteuil(zone=1, c=None):
    return [B(0.92, 0.24, 0.86, 0, 0.14, 0, zone, c, 0.06, 2), B(0.66, 0.16, 0.66, 0, 0.36, 0.05, zone, c, 0.07, 2), B(0.92, 0.72, 0.24, 0, 0.36, -0.33, zone, c, 0.10, 2)] + [B(0.20, 0.36, 0.84, s * 0.40, 0.28, 0.0, zone, c, 0.09, 2) for s in (-1, 1)] + [Cy(0.035, 0.028, 0.15, sx * 0.36, 0, sz * 0.34, 0, OR, 8) for sx in (-1, 1) for sz in (-1, 1)] + [Sp(0.018, 0.018, 0.012, x, 0.80 + 0.12 * (k % 2), -0.205, 0, OR, 7, 5) for k, x in enumerate((-0.24, -0.12, 0, 0.12, 0.24))]


def table_ronde(r=0.48, h=0.72, nappe=None, c=WOOD):
    ms = [La([(0, 0), (r * 0.62, 0), (r * 0.60, 0.03), (0.06, 0.07), (0.045, 0.14), (0.045, h - 0.05), (0, h - 0.05)], 0, 0, 0, 0, c * 0.82, 20), La([(0, 0), (r, 0), (r + 0.015, 0.02), (r, 0.045), (0, 0.045)], 0, h - 0.045, 0, 0, c, 34)]
    if nappe is not None: ms.append(La([(0, 0.006), (r + 0.02, 0.006), (r + 0.03, -0.01), (r + 0.045, -0.22), (r + 0.03, -0.22), (r + 0.01, -0.01)], 0, h, 0, nappe if isinstance(nappe, int) else 0, None if isinstance(nappe, int) else H(nappe), 34))
    return ms


def chaise(zone=1, c=WOOD_D):
    ms = [B(0.44, 0.05, 0.42, 0, 0.42, 0, 0, c, 0.015), B(0.38, 0.06, 0.36, 0, 0.46, 0.01, zone, None, 0.03)] + [B(0.045, 0.43, 0.045, sx * 0.18, 0, sz * 0.17, 0, c, 0.01) for sx in (-1, 1) for sz in (-1, 1)] + [B(0.045, 0.50, 0.045, sx * 0.18, 0.44, -0.18, 0, c, 0.01) for sx in (-1, 1)]
    return ms + [B(0.40, 0.09, 0.035, 0, y, -0.18, 0, c * 1.08, 0.012) for y in (0.64, 0.84)]


def lustre_or(n=8, r=0.95):
    return [Cy(0.02, 0.02, 1.2, 0, 0.35, 0, 0, OR, 6), La([(0, 0.30), (0.10, 0.26), (0.20, 0.10), (0.10, -0.06), (0, -0.10)], 0, 0.1, 0, 0, OR, 18)] + [Tu([(0, 0.18, 0), (cos(a) * r * 0.58, -0.02, sin(a) * r * 0.58), (cos(a) * r, 0.20, sin(a) * r)], 0.028, 0, OR, 6, n=10) for a in ROND(n)] + [Sp(0.06, 0.10, 0.06, cos(a) * r, 0.34, sin(a) * r, 0, H("#FFE9B8"), 9, 7, glow=1.0) for a in ROND(n)]


def guirlande(a, b, creux=0.5, n=14, couleurs=("#FFE08A", "#FF9EC8", "#9EEAFF", "#B8F0C0"), r=0.055):
    """Une guirlande de lampions entre deux points."""
    a, b = np.array(a, float), np.array(b, float); P = [a + (b - a) * t + np.array([0, -creux * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, n * 2 + 1)]
    return [Tu(P, 0.012, 0, ENCRE, 4, n=len(P))] + [Sp(r, r * 1.3, r, *(P[2 * k + 1] - np.array([0, r * 1.2, 0])), 0, H(couleurs[k % len(couleurs)]), 9, 7, glow=1.0) for k in range(n)]


def fanions(a, b, creux=0.35, n=12, couleurs=("#F0705E", "#FFD35C", "#5FA9E0", "#7CC7A0")):
    a, b = np.array(a, float), np.array(b, float); P = [a + (b - a) * t + np.array([0, -creux * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, n * 2 + 1)]; d = (b - a)[[0, 2]]; ang = np.degrees(np.arctan2(-d[1], d[0]))
    return [Tu(P, 0.010, 0, WHITE, 4, n=len(P))] + [Ex([(-0.14, 0), (0.14, 0), (0, -0.28)], 0.012, 0, 0, 0, 0, H(couleurs[k % len(couleurs)]), 0.0, M=T(*P[2 * k + 1]) @ Ry(ang)) for k in range(n)]


def disque(r, y, c, x=0.0, z=0.0, n=40, rz=None):
    """Une tache ronde a plat, en aplat."""
    rz = rz or r; Q = [(((x, y, z), (x + cos(a) * r, y, z + sin(a) * rz), (x + cos(b) * r, y, z + sin(b) * rz), (x, y, z)), H(c) if isinstance(c, str) else c, 1.0) for a, b in zip(np.linspace(0, 2 * PI, n + 1)[:-1], np.linspace(0, 2 * PI, n + 1)[1:])]
    return _vers_haut(quads(Q))


def _vers_haut(m):
    f = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]])[:, 1] < 0; m.f[f] = m.f[f][:, ::-1]; m.n[:] = (0, 1, 0); return m


def tapis(w, d, x, z, couleurs=("#B5483E", "#F2D58E", "#8A3A34"), y=0.012, franges=True):
    """Un tapis rectangulaire, a lisere et losanges."""
    A, B_, C_ = [H(c) for c in couleurs]; R = lambda x0, x1, z0, z1, c, yy: (((x + x0, yy, z + z1), (x + x1, yy, z + z1), (x + x1, yy, z + z0), (x + x0, yy, z + z0)), c, 1.0); hw, hd = w / 2, d / 2
    Q = [R(-hw, hw, -hd, hd, C_, y), R(-hw + 0.12, hw - 0.12, -hd + 0.12, hd - 0.12, B_, y + 0.003), R(-hw + 0.20, hw - 0.20, -hd + 0.20, hd - 0.20, A, y + 0.006)]; n = max(2, int(w / 0.9))
    for k in range(n): cx = -hw + (k + 0.5) * w / n; a, b = w / n * 0.30, hd * 0.55; Q.append((((x + cx - a, y + 0.009, z), (x + cx, y + 0.009, z + b), (x + cx + a, y + 0.009, z), (x + cx, y + 0.009, z - b)), B_, 1.0)); Q.append((((x + cx - a * 0.55, y + 0.012, z), (x + cx, y + 0.012, z + b * 0.55), (x + cx + a * 0.55, y + 0.012, z), (x + cx, y + 0.012, z - b * 0.55)), C_, 1.0))
    ms = [_vers_haut(quads(Q))]
    return ms + ([B(0.10, 0.012, 0.03, x + s * (hw + 0.05), y, z - hd + 0.08 + k * 0.12, 0, B_, 0.0) for s in (-1, 1) for k in range(int((d - 0.1) / 0.12))] if franges else [])


# ------------------------------------------------------------------------------------------------ 1. le salon de l'inspectrice
def cheminee():
    P = H("#CDBBA4"); ms = [B(0.52, 1.24, 0.62, s * 1.02, 0, 0, 0, P, 0.04, 2) for s in (-1, 1)] + [B(0.60, 0.14, 0.70, s * 1.02, 0, 0, 0, P * 0.86, 0.03) for s in (-1, 1)] + [B(2.62, 0.30, 0.64, 0, 1.20, 0, 0, P * 1.04, 0.04), B(3.0, 0.11, 0.82, 0, 1.50, 0.02, 0, WOOD_D, 0.03), B(1.60, 1.24, 0.06, 0, 0, -0.26, 0, H("#2E2226"), 0.0), B(1.9, 0.07, 0.95, 0, 0, 0.16, 0, H("#8C7A6A"), 0.02)]
    ms += [Cy(0.085, 0.085, 0.95, 0, 0, 0, 0, H("#6E4630"), 9, M=T(0.47 + dx, 0.18 + y, z) @ Rz(90) @ Rx(ry)) for dx, y, z, ry in ((0, 0, -0.02, 0), (0.02, 0, 0.16, 0), (0, 0.15, 0.07, 0))] + [La([(0, 0), (r, 0.10 * h), (r * 0.9, 0.35 * h), (r * 0.35, 0.75 * h), (0, h)], x, 0.26, z, 0, H(c), 12, glow=1.0) for x, z, r, h, c in ((0, 0.06, 0.22, 0.72, "#FF9A3D"), (-0.26, 0.04, 0.15, 0.46, "#FF7A3D"), (0.26, 0.05, 0.16, 0.50, "#FF7A3D"), (0.02, 0.12, 0.12, 0.44, "#FFE08A"), (-0.18, 0.12, 0.08, 0.28, "#FFD35C"), (0.19, 0.13, 0.08, 0.30, "#FFD35C"))]
    ms += [B(1.9, 2.5, 0.40, 0, 1.60, -0.10, 0, P * 0.98, 0.05)] + cadre(0, 3.42, 0.12, 0, 1.20, 1.34, "#5E3A34", pose(chapeau_melon(1.35), T(0, -0.17, 0.05) @ Rx(12) @ S(1, 1, 0.35)))
    return ms + [Cy(0.035, 0.035, 0.22, x, 1.61, 0.10, 0, CREME_, 10) for x in (-1.25, 1.25)] + [Sp(0.03, 0.055, 0.03, x, 1.90, 0.10, 0, H("#FFD98A"), 8, 6, glow=1.0) for x in (-1.25, 1.25)] + pose(VIL.haut(0.42) if False else chapeau_melon(0.7, 3), T(0.85, 1.61, 0.12) @ Ry(20))


def horloge():
    ms = [B(0.62, 0.30, 0.46, 0, 0, 0, 0, WOOD_D, 0.03), B(0.50, 1.36, 0.36, 0, 0.28, 0, 0, WOOD, 0.03), B(0.34, 1.06, 0.03, 0, 0.42, 0.175, 0, H("#2E2226"), 0.01), B(0.66, 0.66, 0.46, 0, 1.60, 0, 0, WOOD_D, 0.04), Ex([(-0.36, 0), (0.36, 0), (0.20, 0.16), (0, 0.24), (-0.20, 0.16)], 0.44, 0, 2.26, 0, 0, WOOD_D, 0.02), Sp(0.06, 0.06, 0.06, 0, 2.54, 0, 0, OR, 10, 8)]
    return ms + [Cy(0.25, 0.25, 0.03, 0, 0, 0, 0, CREME_, 30, M=T(0, 1.93, 0.215) @ Rx(90), glow=0.35), La([(0.24, 0), (0.28, 0.015), (0.24, 0.03)], 0, 0, 0, 0, OR, 30, M=T(0, 1.93, 0.225) @ Rx(90)), B(0.022, 0.17, 0.012, 0, 0, 0, 0, NOIR_, 0.002, M=T(0, 1.93, 0.255) @ Rz(-50)), B(0.018, 0.22, 0.012, 0, 0, 0, 0, NOIR_, 0.002, M=T(0, 1.93, 0.255) @ Rz(40)), B(0.02, 0.62, 0.012, 0.03, 0.78, 0.20, 0, OR, 0.002), Cy(0.085, 0.085, 0.02, 0, 0, 0, 0, OR, 20, M=T(0.03, 0.76, 0.20) @ Rx(90))]


def gramophone():
    ms = [B(0.74, 0.70, 0.60, 0, 0, 0, 0, WOOD, 0.03), B(0.82, 0.06, 0.68, 0, 0.70, 0, 0, WOOD_D, 0.02), B(0.50, 0.16, 0.46, 0, 0.76, 0, 0, WOOD_D, 0.02), Cy(0.20, 0.20, 0.02, 0, 0.92, 0.02, 0, NOIR_, 28), Cy(0.06, 0.06, 0.024, 0, 0.92, 0.02, 1, None, 16)] + [B(0.60, 0.26, 0.02, 0, y, 0.30, 0, WOOD_L, 0.01) for y in (0.08, 0.38)] + [Sp(0.022, 0.022, 0.02, 0, y, 0.32, 0, OR, 8, 6) for y in (0.21, 0.51)]
    return ms + [Tu([(0.0, 0.95, -0.16), (0.02, 1.14, -0.24), (0.0, 1.26, -0.16)], 0.026, 0, OR, 8, n=10), La([(0.03, 0), (0.05, 0.14), (0.11, 0.30), (0.24, 0.42), (0.40, 0.48), (0.385, 0.50), (0.22, 0.45), (0.08, 0.32), (0.0, 0.10)], 0, 0, 0, 3, None, 26, M=T(0, 1.24, -0.18) @ Rx(56)), Tu([(0.16, 0.95, 0.12), (0.10, 1.00, -0.02), (0.04, 0.95, 0.03)], 0.012, 0, METAL, 6, n=8)]


def the():
    ms = table_ronde(0.50, 0.66, 2) + [La([(0, 0), (0.26, 0), (0.30, 0.02), (0.28, 0.035), (0, 0.02)], 0, 0.67, 0, 0, METAL, 28)]
    ms += [Sp(0.105, 0.09, 0.105, -0.02, 0.78, 0, 1, None, 16, 11), Tu([(0.07, 0.76, 0), (0.15, 0.79, 0), (0.17, 0.86, 0)], [0.026, 0.02, 0.013], 1, None, 7, n=8), Tu([(-0.11, 0.84, 0), (-0.19, 0.82, 0), (-0.18, 0.74, 0), (-0.11, 0.73, 0)], 0.013, 1, None, 6, n=10), Sp(0.022, 0.022, 0.022, -0.02, 0.885, 0, 0, OR, 8, 6)]
    return ms + [m for a in (0.6, 2.2, 3.9, 5.4) for m in pose(tasse(0.22, 0), T(cos(a) * 0.37, 0.68, sin(a) * 0.37) @ Ry(np.degrees(a)))]


def echiquier():
    ms = [B(0.86, 0.06, 0.86, 0, 0.62, 0, 0, WOOD_D, 0.02)] + [Cy(0.035, 0.05, 0.62, sx * 0.34, 0, sz * 0.34, 0, WOOD_D, 9) for sx in (-1, 1) for sz in (-1, 1)] + [B(0.088, 0.012, 0.088, -0.315 + 0.09 * i, 0.68, -0.315 + 0.09 * j, 0, CREME_ if (i + j) % 2 else H("#8A5A3C"), 0.0) for i in range(8) for j in range(8)]
    r = np.random.default_rng(4)
    for c, rows in ((CREME_, (0, 1, 3)), (NOIR_, (7, 6, 4))):
        for j in rows:
            for i in range(8):
                if r.uniform() < (0.9 if j in (0, 1, 6, 7) else 0.25): hh = 0.07 if j in (1, 6, 3, 4) else r.uniform(0.09, 0.14); ms.append(La([(0, 0), (0.030, 0), (0.030, 0.012), (0.012, 0.03), (0.014, hh * 0.7), (0.022, hh * 0.82), (0.014, hh), (0, hh)], -0.315 + 0.09 * i, 0.692, -0.315 + 0.09 * j, 0, c, 9))
    return ms


def socle_chapeau():
    """Une tete de bois sur son pied : on y pose un chapeau."""
    return [La([(0, 0), (0.27, 0), (0.27, 0.035), (0.08, 0.07), (0.04, 0.12), (0.035, 0.84), (0.05, 0.88), (0, 0.88)], 0, 0, 0, 0, WOOD_D, 24), La([(0.235, 0.036), (0.25, 0.045), (0.235, 0.052)], 0, 0, 0, 0, OR, 24), Sp(0.13, 0.15, 0.13, 0, 1.0, 0, 0, WOOD_L, 18, 12), B(0.22, 0.10, 0.012, 0, 0.42, 0.045, 0, OR, 0.004)]


def chapeaux_salon():
    """Les cinq chapeaux du salon, a poser sur une tete (l'origine est leur bord)."""
    bande = lambda r, y, h, z: La([(r, y), (r + 0.006, y + h * 0.3), (r + 0.006, y + h * 0.7), (r, y + h)], 0, 0, 0, z, None, 30)
    haut = [La([(0, 0), (0.27, 0), (0.30, 0.02), (0.27, 0.032), (0.165, 0.026), (0.160, 0.30), (0.175, 0.36), (0.165, 0.375), (0, 0.37)], 0, 0, 0, 0, H("#33304E"), 32), bande(0.163, 0.035, 0.06, 1)]
    canotier = [La([(0, 0), (0.30, 0), (0.305, 0.012), (0.30, 0.024), (0.170, 0.024), (0.168, 0.13), (0.158, 0.145), (0, 0.145)], 0, 0, 0, 0, H("#F2D58E"), 32), bande(0.170, 0.03, 0.055, 3)]
    fee = [La([(0, 0), (0.31, 0), (0.315, 0.012), (0.30, 0.022), (0.155, 0.03), (0.10, 0.22), (0.05, 0.40), (0.012, 0.52), (0, 0.53)], 0, 0, 0, 0, H("#6C55B8"), 30), bande(0.150, 0.045, 0.05, 2), St(0.055, 0, 0.17, 0.135, 0, OR, 0.02, glow=0.6), St(0.035, 0.03, 0.36, 0.07, 0, OR, 0.014, glow=0.6)]
    plume = [Sp(0.24, 0.10, 0.23, 0, 0.06, 0, 0, H("#3F8F7C"), 24, 12), La([(0.155, 0), (0.185, 0.01), (0.185, 0.045), (0.155, 0.055)], 0, 0, 0, 0, H("#2F6F5E"), 26)] + [Tu([(0.16, 0.06, 0.04), (0.26, 0.22, 0.0), (0.20, 0.40, -0.06)], [0.03, 0.045, 0.006], 0, H("#FF9EC8"), 7, n=12)]
    return dict(chapeau_0=chapeau_melon(1.0, 3), chapeau_1=haut, chapeau_2=canotier, chapeau_3=fee, chapeau_4=plume)


SALON = dict(missions=[["cheminee", 0, -6.05, "Remettre une bûche", "buche"], ["biblio", -4.6, -6.35, "Ranger un livre", "carnet"], ["piano", 4.7, -5.75, "Jouer trois notes", "note"], ["horloge", -7.35, -3.0, "Remonter l'horloge", "horloge"], ["plante", 7.0, -3.3, "Arroser la plante", "goutte"], ["the", -3.9, 1.95, "Servir le thé", "tasse"], ["echecs", 3.9, 1.95, "Avancer un pion", "dames"], ["gramophone", 7.15, 1.4, "Changer le disque", "note"]],
             chapeaux=[[-2.35, -5.1], [2.35, -5.1], [-6.5, -0.2], [6.3, -0.9], [0.0, 2.7]], cercle=[0.0, -1.7, 1.95])


def r_salon():
    rx, rz, h, dv = 8.8, 7.8, 4.5, 7.4; K = dict(papier="#4F6B5A", raie="#577564", bas="#5E3A2A", corniche="#E9C98A")
    fixe = sol(-rx, rx, -rz, dv, "parquet", ("#A8714A", "#9B6641", "#B57D55"), 0.5, 3) + tapis_rond(2.55, 0.012, ("#8C3A42", "#F2D58E", "#5E2A3A"), 0, -1.7) + tapis(3.0, 2.0, -3.9, 1.0, ("#3F5F8A", "#F2D58E", "#2E4668")) + tapis(3.0, 2.0, 3.9, 1.0, ("#3F5F8A", "#F2D58E", "#2E4668"))
    fixe += salle(rx, rz, h, dv, **K); deco = pose(cheminee(), T(0, 0, -rz + 0.36)) + pose(biblio(2.5, 2.9, 6, 3), T(-4.6, 0, -rz + 0.26)) + pose(biblio(1.3, 2.9, 6, 9), T(-7.4, 0, -rz + 0.26)) + pose(piano_droit(), T(4.7, 0, -rz + 0.34))
    deco += pose(chaise(3), T(4.7, 0, -6.45) @ Ry(180)) + fenetre(7.3, 1.25, -rz + 0.03, 0, 1.3, 1.9, ciel=("#3A4A8C", "#FFE3C0")) + rideau(6.5, 0.06, 3.5, -rz + 0.22, 0.6, 0, 1, None, -1) + rideau(8.1, 0.06, 3.5, -rz + 0.22, 0.6, 0, 1, None, 1)
    deco += pose(horloge(), T(-rx + 0.34, 0, -3.0) @ Ry(90)) + plante(7.95, -3.3, 1.75, "#D9A441") + pose(the(), T(-3.9, 0, 0.9)) + pose(echiquier(), T(3.9, 0, 0.9)) + pose(gramophone(), T(rx - 0.55, 0, 1.4) @ Ry(-90))
    for s in (-1, 1):
        deco += pose(fauteuil(1), T(s * 5.15, 0, 0.9) @ Ry(-90 * s)) + pose(fauteuil(1), T(s * 2.65, 0, 0.9) @ Ry(90 * s))
        deco += applique(s * (rx - 0.02), 2.5, -5.4, -90 * s) + applique(s * (rx - 0.02), 2.5, 3.6, -90 * s) + applique(s * 2.15, 2.7, -rz + 0.02, 0)
    for z, c, k in ((-0.6, "#3A4A6E", 1), (-5.2, "#6E3A3A", 3)): deco += cadre(-rx + 0.05, 3.35, z, 90, 1.0, 1.2, c, pose(chapeau_melon(1.1, k), T(0, -0.14, 0.05) @ Rx(12) @ S(1, 1, 0.35)))
    deco += cadre(rx - 0.05, 3.4, -1.2, -90, 1.5, 1.0, "#2F4A5E", [Sp(0.16, 0.16, 0.02, 0.35, 0.20, 0.05, 0, H("#FFE9B8"), 16, 8, glow=0.5), Ex([(-0.68, -0.44), (0.68, -0.44), (0.68, -0.14), (0.2, 0.04), (-0.15, -0.12), (-0.5, 0.10), (-0.68, -0.06)], 0.02, 0, 0, 0.045, 0, H("#4F7F6A"), 0.0)])
    ronds = [[x, z, 0.30] for x, z in SALON["chapeaux"]] + [[-3.9, 0.9, 0.52], [3.9, 0.9, 0.55], [7.95, -3.3, 0.45]]
    return dict(salle=("nu", fixe), decor=deco, socle=socle_chapeau(), lustre=lustre_or(8, 0.9), **chapeaux_salon()), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.8, 0.47], porte=[0, 5.6], sortie=[0, 6.7], comptoir=[-6.3, 4.9, 38], etagere=[6.4, 4.9, -40], fixes=[["salle", False], ["decor", True]], tourne=[["lustre", 0, 4.9, -1.7, 0.015]],
        humeur=dict(ciel="#FFE6C8", sol="#9A7258", bord="#FFCF9A", soleil="#FFE6C0", force=0.84, fond="#231A1E"), missions=SALON["missions"], chapeaux=SALON["chapeaux"], cercle=SALON["cercle"], ronds=ronds,
        boites=[[0, -rz + 0.4, 1.55, 0.62], [-4.6, -rz + 0.3, 1.38, 0.40], [-7.4, -rz + 0.3, 0.78, 0.40], [4.7, -rz + 0.5, 0.85, 0.62], [-rx + 0.34, -3.0, 0.30, 0.36], [rx - 0.55, 1.4, 0.40, 0.45]] + [[s * x, 0.9, 0.48, 0.48] for s in (-1, 1) for x in (5.15, 2.65)],
        lumieres=[[0, 1.2, -6.5, "#FF9A4A", 1.6, 6.5], [0, 3.6, -1.7, "#FFDCA0", 1.0, 8.0], [-6.2, 2.7, 2.6, "#FFD9A0", 0.9, 6.0], [6.2, 2.7, 2.6, "#FFD9A0", 0.9, 6.0], [-5.6, 2.6, -5.2, "#FFD9A0", 0.7, 5.0], [5.6, 2.6, -5.2, "#FFD9A0", 0.7, 5.0]])


# ------------------------------------------------------------------------------------------------ 12. le cafe des jeux
def gateau(c="#F7C6D4", n=8):
    return [La([(0, 0), (0.20, 0), (0.20, 0.02), (0.04, 0.03), (0.03, 0.14), (0.20, 0.15), (0.21, 0.17), (0, 0.17)], 0, 0, 0, 0, WHITE, 24), La([(0, 0), (0.155, 0), (0.155, 0.11), (0.14, 0.125), (0, 0.125)], 0, 0.17, 0, 0, H(c), 26), La([(0.156, 0.045), (0.162, 0.055), (0.156, 0.065)], 0, 0.17, 0, 0, CREME_, 26)] + [Sp(0.022, 0.022, 0.022, cos(a) * 0.11, 0.31, sin(a) * 0.11, 0, ROUGE_, 8, 6) for a in ROND(n)]


def machine_cafe():
    return [B(0.90, 0.56, 0.46, 0, 0, 0, 1, None, 0.05, 2), B(0.94, 0.07, 0.50, 0, 0.54, 0, 0, METAL, 0.02), B(0.80, 0.24, 0.02, 0, 0.10, 0.23, 0, H("#3A3040"), 0.01), B(0.84, 0.03, 0.22, 0, 0.06, 0.28, 0, METAL, 0.01)] + [m for x in (-0.22, 0.22) for m in [Cy(0.05, 0.05, 0.06, x, 0.34, 0.27, 0, METAL, 12), Tu([(x, 0.36, 0.28), (x + 0.02, 0.35, 0.42)], 0.016, 0, WOOD_D, 6, n=2)] + pose(tasse(0.30, 0), T(x, 0.09, 0.29))] + [Cy(0.045, 0.045, 0.02, x, 0, 0, 0, CREME_, 14, M=T(0, 0.46, 0.235) @ Rx(90)) for x in (-0.10, 0.10)] + [m for x in (-0.3, -0.1, 0.1, 0.3) for m in pose(tasse(0.28, 3), T(x, 0.61, 0))]


def plateau_dames():
    return [B(0.50, 0.03, 0.50, 0, 0, 0, 0, WOOD_D, 0.008)] + [B(0.054, 0.006, 0.054, -0.196 + 0.056 * i, 0.03, -0.196 + 0.056 * j, 0, CREME_ if (i + j) % 2 else H("#A8603F"), 0.0) for i in range(8) for j in range(8)] + [Cy(0.021, 0.021, 0.014, -0.196 + 0.056 * i, 0.036, -0.196 + 0.056 * j, 0, CREME_ if j < 3 else ROUGE_, 10) for i in range(8) for j in (0, 1, 2, 5, 6, 7) if (i + j) % 2 == 0]


def grille_quatre():
    ms = [B(0.58, 0.05, 0.20, 0, 0, 0, 1, None, 0.015), B(0.54, 0.44, 0.05, 0, 0.05, 0, 1, None, 0.015)]; r = np.random.default_rng(7)
    return ms + [Cy(0.030, 0.030, 0.056, 0, 0, 0, 0, [CREME_, ROUGE_, H("#FFD35C")][int(r.integers(3)) if j < 3 else 0], 14, M=T(-0.216 + 0.072 * i, 0.10 + 0.067 * j, -0.028) @ Rx(90)) for i in range(7) for j in range(6)]


def cartes_memory():
    r = np.random.default_rng(9); return [B(0.085, 0.006, 0.115, -0.20 + 0.10 * i, 0.002, -0.14 + 0.135 * j, 0, [H("#F0705E"), H("#5FA9E0"), H("#7CC7A0"), H("#FFD35C")][int(r.integers(4))] if r.uniform() < 0.4 else H("#8F7EE6"), 0.002) for i in range(5) for j in range(3)]


CAFE = [[-5.2, -2.9, "dames"], [-1.9, -2.3, "quatre"], [1.9, -2.3, "memory"], [5.2, -2.9, "dames"], [-4.0, 1.3, "quatre"], [4.0, 1.3, "memory"]]


def r_cafe():
    rx, rz, h, dv = 7.8, 7.2, 4.3, 7.2; K = dict(papier="#CFE6DA", raie="#C4DED0", bas="#C97B4E", corniche="#FFF4DF"); r = np.random.default_rng(6)
    fixe = sol(-rx, rx, -rz, dv, "damier", ("#F3E3CC", "#D9B58E"), 0.72, 4, ombre=0.28) + salle(rx, rz, h, dv, **K)
    deco = [B(6.2, 1.02, 0.72, 0, 0, -rz + 1.75, 0, H("#A8603F"), 0.04), B(6.4, 0.08, 0.88, 0, 1.02, -rz + 1.75, 0, WOOD_L, 0.03), B(6.24, 0.10, 0.76, 0, 0.0, -rz + 1.75, 0, WOOD_D, 0.02)] + [B(0.92, 0.72, 0.03, -2.52 + 1.01 * k, 0.16, -rz + 2.12, 1 if k % 2 else 2, None, 0.02) for k in range(6)]
    deco += pose(machine_cafe(), T(-2.1, 1.10, -rz + 1.72)) + [m for x, c in ((-0.9, "#F7C6D4"), (-0.3, "#C98F5E"), (0.3, "#FFE9A8")) for m in pose(gateau(c), T(x, 1.10, -rz + 1.85))] + [m for k, x in enumerate((1.1, 1.5, 1.9)) for m in [La([(0, 0), (0.09, 0), (0.105, 0.06), (0.105, 0.26), (0.09, 0.30), (0, 0.30)], x, 1.10, -rz + 1.75, 0, [H("#F0705E"), H("#FFD35C"), H("#8F7EE6")][k] * 0.5 + 0.5 * BLANC, 18), Cy(0.075, 0.065, 0.05, x, 1.40, -rz + 1.75, 0, WOOD_D, 14)]]
    for y in (1.85, 2.45, 3.05): deco += [B(5.6, 0.06, 0.34, 0, y, -rz + 0.20, 0, WOOD_D, 0.015)]
    for k in range(13):
        x = -2.55 + 0.425 * k; deco += pose(tasse(0.55, [1, 3, 0][k % 3]), T(x, 1.91, -rz + 0.22) @ Ry(40))
        if k % 2 == 0: deco += pose(gateau(["#F7C6D4", "#FFE9A8", "#CFE6DA"][k // 2 % 3], 6), T(x, 2.51, -rz + 0.22) @ S(0.85))
        else: deco += [B(0.30, 0.26 + 0.06 * (k % 3), 0.22, x, 2.51, -rz + 0.22, 0, [H("#5FA9E0"), H("#F0705E"), H("#FFD35C")][k // 2 % 3], 0.012)]
        for j in range(3): deco.append(B(0.36 - 0.03 * j, 0.075, 0.25, x, 3.11 + 0.08 * j, -rz + 0.22, 0, [H("#F0705E"), H("#5FA9E0"), H("#7CC7A0"), H("#FFD35C"), H("#8F7EE6")][(k * 2 + j) % 5], 0.008)) if (k + j) % 4 else None
    for s in (-1, 1): deco += fenetre(s * 5.5, 1.15, -rz + 0.03, 0, 1.9, 2.2) + [B(2.5, 0.42, 0.10, s * 5.5, 3.45, -rz + 0.16, 1, None, 0.04)] + [Ex([(-0.155, 0), (0.155, 0), (0.155, -0.10), (0, -0.20), (-0.155, -0.10)], 0.05, s * 5.5 - 1.08 + 0.31 * k, 3.48, -rz + 0.20, 1 if k % 2 else 2, None, 0.0) for k in range(8)]
    places = []
    for k, (x, z, jeu) in enumerate(CAFE):
        deco += pose(table_ronde(0.56, 0.74, None, WOOD_L), T(x, 0, z)) + pose(dict(dames=plateau_dames, quatre=grille_quatre, memory=cartes_memory)[jeu](), T(x, 0.75, z) @ Ry(90 if jeu == "dames" else 0) @ S(1.3))
        for s in (-1, 1): deco += pose(chaise([1, 3][k % 2]), T(x + s * 0.88, 0, z) @ Ry(-90 * s))
        if k not in (1, 5): places += [[round(x + s * 0.84, 2), 0.50, round(z, 2), -90 * s] for s in (-1, 1)]
        deco += [Cy(0.012, 0.012, 1.3, x, 3.0, z, 0, ENCRE, 5), La([(0.02, 0.22), (0.06, 0.20), (0.28, 0.03), (0.30, 0.0), (0.27, 0.01), (0.05, 0.17), (0, 0.18)], x, 2.78, z, 1 if k % 2 else 3, None, 26), Sp(0.075, 0.075, 0.075, x, 2.84, z, 0, H("#FFE9B8"), 12, 9, glow=1.0)]
    for s in (-1, 1):
        deco += plante(s * 7.05, -0.9, 1.35, "#4FA38B") + plante(s * 3.55, -rz + 1.5, 1.15, "#F0705E") + applique(s * (rx - 0.02), 2.5, 2.6, -90 * s) + applique(s * (rx - 0.02), 2.5, -4.4, -90 * s)
    for k, (z, dess) in enumerate(((-2.6, "dames"), (0.9, "coeur"))):
        for s in (-1, 1):
            d_ = [Cy(0.17, 0.17, 0.03, 0, 0, 0, 0, ROUGE_ if s > 0 else CREME_, 20, M=T(-0.10, 0.09, 0.05) @ Rx(90)), Cy(0.17, 0.17, 0.03, 0, 0, 0, 0, NOIR_, 20, M=T(0.13, -0.10, 0.07) @ Rx(90))] if dess == "dames" else pose(tasse(1.0, 3), T(-0.05, -0.15, 0.06) @ S(1, 1, 0.3)); deco += cadre(s * (rx - 0.05), 3.2, z, -90 * s, 0.95, 1.1, ["#FFF1DC", "#4FA38B"][k], d_)
    deco += fanions((-rx + 0.1, 3.9, -3.2), (rx - 0.1, 3.9, -3.2), 0.5, 22)
    return dict(salle=("nu", fixe), decor=deco), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.3, 0.47], porte=[0, 5.5], sortie=[0, 6.5], comptoir=[-5.6, 4.8, 38], etagere=[5.7, 4.7, -40], fixes=[["salle", False], ["decor", True]], tables=CAFE, public=places,
        humeur=dict(ciel="#FFF2DC", sol="#C0A088", bord="#FFE0B0", soleil="#FFF3DC", force=0.98, fond="#2E2A2E"), boites=[[0, -rz + 1.2, 3.2, 1.05]], ronds=[[x, z, 0.62] for x, z, _ in CAFE] + [[x + s * 0.88, z, 0.26] for x, z, _ in CAFE for s in (-1, 1)] + [[s * 7.05, -0.9, 0.36] for s in (-1, 1)],
        lumieres=[[-4.6, 2.5, -0.9, "#FFE0A8", 0.9, 6.5], [4.6, 2.5, -0.9, "#FFE0A8", 0.9, 6.5], [0, 2.6, -5.2, "#FFE8C0", 1.0, 6.5], [0, 3.0, 3.4, "#FFEFD8", 0.7, 7.0]])


# ------------------------------------------------------------------------------------------------ 13. le studio photo
FW, FH = 6.6, 3.7                                                            # la toile de fond


def toile(c0, c1, pieces=(), sol_=None, devant=()):
    """Un decor : une toile degradee, ce qui est peint dessus (en leger relief), un tapis assorti, et quelques objets devant."""
    a, b = H(c0), H(c1); n = 14; V = [(x, FH * k / n, 0.0) for k in range(n + 1) for x in (-FW / 2, FW / 2)]; F_ = [t for k in range(n) for t in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals(); m.n[:] = (0, 0, 1); m.c[:, :3] = [a * (1 - k / n) + b * k / n for k in range(n + 1) for _ in (0, 1)]; m.c[:, 3] = 1.0; m.mat = "objet"; z2(m, 0)
    s0, s1 = H(sol_ or c0), H(c0); g = _vers_haut(quads([(((-FW / 2, 0.016, z + 0.5), (FW / 2, 0.016, z + 0.5), (FW / 2, 0.016, z), (-FW / 2, 0.016, z)), s1 * (1 - t) + s0 * t, 1.0) for z, t in ((0.0, 0.2), (0.5, 0.5), (1.0, 0.8), (1.5, 1.0), (2.0, 1.0), (2.5, 1.0))]))
    return [m, g] + list(pieces) + list(devant)


def colline(x, y, rx, ry, c, z=0.02):
    """Une colline peinte : elle s'arrete au bord de la toile."""
    a, b = max(-FW / 2, x - rx), min(FW / 2, x + rx); X = np.linspace(a, b, 25); return Ex([(a, 0.0), (b, 0.0)] + [(u, max(0.004, y + ry * np.sqrt(max(0.0, 1 - ((u - x) / rx) ** 2)))) for u in X[::-1]], 0.02, 0, 0, z, 0, H(c) if isinstance(c, str) else c, 0.0)
def nuage(x, y, k, z=0.04, c="#FFFFFF"): return [Sp(0.34 * k * s, 0.24 * k * s, 0.03, x + dx * k, y + dy * k, z, 0, H(c), 16, 6) for dx, dy, s in ((-0.36, 0, 0.8), (0, 0.10, 1.15), (0.38, 0.01, 0.85), (0.02, -0.08, 1.0))]
def palmier(x, k=1.0, z=0.5):
    ms = [Tu([(0, 0, 0), (0.10, 0.9, 0), (0.34, 1.8, 0)], [0.11, 0.085, 0.07], 0, H("#A8744A"), 9, n=14)] + [Tu([(0.34, 1.8, 0), (0.34 + cos(a) * 0.5, 2.02, sin(a) * 0.5), (0.34 + cos(a) * 1.0, 1.62, sin(a) * 1.0)], [0.05, 0.12, 0.02], 0, H("#4E9A5A") * (0.94 + 0.05 * (i % 3)), 5, n=10) for i, a in enumerate(ROND(8))] + [Sp(0.09, 0.09, 0.09, 0.34 + cos(a) * 0.12, 1.72, sin(a) * 0.12, 0, H("#7A4E34"), 9, 7) for a in ROND(3)]
    return pose(ms, T(x, 0, z) @ S(k if x < 0 else -k, k, k))


def planete(x, y, r, c, anneau=None, z=0.10): return [Sp(r, r, r * 0.25, x, y, z, 0, H(c), 24, 14, glow=0.25), Sp(r * 0.35, r * 0.20, r * 0.10, x - r * 0.3, y + r * 0.35, z + r * 0.20, 0, H(c) * 1.15, 12, 6, glow=0.25)] + ([Tu([(x + cos(a) * r * 1.6, y + sin(a) * r * 0.42, z + sin(a) * 0.06 + 0.10) for a in np.linspace(0, 2 * PI, 41)], r * 0.07, 0, H(anneau), 6, n=41, glow=0.3)] if anneau else [])


def fonds():
    r = np.random.default_rng(15); out = {}
    out["plage"] = toile("#FFE3B0", "#5FB6E8", [colline(0, 0.0, 6.0, 1.30, "#3F9FD8", 0.015), colline(0, 0.0, 6.0, 1.02, "#6FC7E8", 0.03), colline(0, -0.2, 6.0, 0.82, "#FFF6E0", 0.045), colline(0, -0.25, 6.0, 0.78, "#F2D39A", 0.06), Sp(0.42, 0.42, 0.05, 1.9, 2.7, 0.03, 0, H("#FFE88A"), 24, 10, glow=0.8)] + nuage(-1.2, 2.9, 1.2) + nuage(0.6, 3.2, 0.7) + [Ex([(0, 0), (0.55, 0), (0.45, -0.12), (0.10, -0.12)], 0.03, -0.6, 1.16, 0.05, 0, ROUGE_, 0.0), Ex([(0.05, 0), (0.05, 0.6), (0.42, 0.0)], 0.02, -0.4, 1.20, 0.05, 0, WHITE, 0.0)], "#F2D39A",
        palmier(-2.7, 1.15, 0.55) + palmier(2.75, 0.95, 0.6) + [Sp(0.30, 0.30, 0.30, 1.9, 0.30, 1.5, 0, WHITE, 18, 13)] + [Sp(0.305, 0.305, 0.10, 1.9, 0.30, 1.5, 0, ROUGE_, 18, 9), Sp(0.10, 0.305, 0.305, 1.9, 0.30, 1.5, 0, BLEU_, 18, 9)] + [La([(0, 0), (0.24, 0), (0.20, 0.20), (0, 0.24)], -1.9, 0.0, 1.7, 0, H("#E8C488"), 14), La([(0, 0), (0.13, 0), (0.11, 0.14), (0, 0.16)], -1.9, 0.20, 1.7, 0, H("#E8C488"), 12), Ex([(0, 0), (0.18, -0.06), (0, -0.12)], 0.01, -1.9, 0.56, 1.7, 0, ROUGE_, 0.0), Cy(0.008, 0.008, 0.24, -1.9, 0.34, 1.7, 0, WOOD_D, 5)])
    out["espace"] = toile("#2A1F5E", "#120D33", [Sp(s_, s_, 0.01, r.uniform(-3.1, 3.1), r.uniform(0.6, 3.6), 0.02, 0, H(["#FFFFFF", "#FFE9A8", "#BFE6FF"][int(r.integers(3))]), 7, 5, glow=1.0) for s_ in r.uniform(0.015, 0.045, 70)] + planete(-1.9, 2.5, 0.62, "#F08A5E", "#FFE3B0") + planete(2.2, 2.9, 0.36, "#6FD0C0") + planete(1.3, 1.5, 0.20, "#FF9EC8") + [St(0.14, -0.3, 3.2, 0.04, 0, H("#FFE08A"), 0.03, glow=1.0)], "#B9B4D6",
        [La([(0, 0), (0.6, 0), (0.55, 0.10), (0.30, 0.16), (0, 0.10)], x, 0.0, z, 0, H("#A39DC8"), 20) for x, z in ((-2.3, 1.1), (2.2, 1.6))] + pose([La([(0, 0), (0.30, 0.05), (0.38, 0.5), (0.30, 1.1), (0.12, 1.5), (0, 1.62)], 0, 0.28, 0, 0, WHITE, 24), La([(0.39, 0.45), (0.395, 0.55), (0.385, 0.62)], 0, 0.28, 0, 1, None, 24), Cy(0.11, 0.11, 0.04, 0, 0, 0, 0, H("#7FD0F5"), 18, M=T(0, 1.15, 0.33) @ Rx(86), glow=0.5), La([(0.10, 0), (0.15, 0.02), (0.10, 0.04)], 0, 0, 0, 0, OR, 18, M=T(0, 1.15, 0.345) @ Rx(86))] + [Ex([(0, 0), (0.34, -0.20), (0.34, 0.16), (0, 0.62)], 0.06, 0, 0, 0, 1, None, 0.01, M=Ry(a) @ T(0.28, 0.36, 0)) for a in (30, 150, 270)], T(2.45, 0, 0.75) @ Rz(-6)))
    arbre_ = lambda x, k, c, z: [Ex([(x - 0.13 * k, 0), (x + 0.13 * k, 0), (x + 0.08 * k, 1.5 * k), (x - 0.08 * k, 1.5 * k)], 0.03, 0, 0, z, 0, H("#6E4A3A"), 0.0)] + [Sp(0.62 * k * s, 0.56 * k * s, 0.05, x + dx * k, (1.9 + dy) * k, z + 0.03, 0, H(c) * (0.95 + 0.06 * i), 18, 8) for i, (dx, dy, s) in enumerate(((-0.35, 0, 0.9), (0.35, 0.05, 0.9), (0, 0.42, 1.0)))]
    champ = lambda x, z, k, c: [La([(0, 0), (0.09, 0), (0.07, 0.22), (0.06, 0.34), (0, 0.34)], x, 0, z, 0, CREME_, 14, M=S(k)), La([(0, 0), (0.27, 0.0), (0.26, 0.08), (0.16, 0.20), (0, 0.25)], x, 0.30 * k, z, 0, H(c), 22, M=S(k))] + [Sp(0.045 * k, 0.03 * k, 0.045 * k, x + cos(a) * 0.17 * k, (0.30 + 0.155) * k, z + sin(a) * 0.17 * k, 0, WHITE, 9, 6) for a in ROND(6, 0.3)]
    out["foret"] = toile("#CFE9B8", "#8FD0C8", [colline(-1.6, 0, 3.2, 1.2, "#8CC88A", 0.015), colline(2.0, 0, 2.8, 1.5, "#7CBC80", 0.02)] + arbre_(-2.6, 1.1, "#5EA86A", 0.04) + arbre_(-1.0, 0.85, "#74BC78", 0.03) + arbre_(1.1, 0.9, "#6AB274", 0.03) + arbre_(2.6, 1.15, "#559E64", 0.04) + [Sp(0.035, 0.035, 0.02, r.uniform(-3, 3), r.uniform(0.6, 2.6), 0.13, 0, H("#FFF3A8"), 8, 6, glow=1.0) for _ in range(22)], "#8CC88A",
        champ(-2.3, 1.2, 1.7, "#E8664F") + champ(-1.75, 1.7, 0.9, "#F2A04B") + champ(2.45, 1.1, 1.5, "#B98AE0") + champ(1.95, 1.75, 0.8, "#E8664F") + [Sp(0.20, 0.10, 0.16, x, 0.06, z, 0, H("#6AB274"), 12, 7) for x, z in ((-2.9, 1.9), (2.9, 2.0), (-1.2, 0.5), (1.3, 0.5))])
    tour = lambda x, y, w, hh, c, z=0.03: [Ex([(x - w / 2, 0), (x + w / 2, 0), (x + w / 2, y + hh), (x - w / 2, y + hh)], 0.04, 0, 0, z, 0, H(c), 0.0)] + [Ex([(x - w / 2 + w * k / 4, y + hh), (x - w / 2 + w * (k + 0.55) / 4, y + hh), (x - w / 2 + w * (k + 0.55) / 4, y + hh + 0.12), (x - w / 2 + w * k / 4, y + hh + 0.12)], 0.04, 0, 0, z, 0, H(c), 0.0) for k in range(4)]
    toit = lambda x, y, w, hh, c, z=0.06: [Ex([(x - w / 2, y), (x + w / 2, y), (x, y + hh)], 0.04, 0, 0, z, 0, H(c), 0.0), Ex([(x, y + hh + 0.26), (x + 0.24, y + hh + 0.18), (x, y + hh + 0.10)], 0.015, 0, 0, z, 0, OR, 0.0), B(0.018, 0.28, 0.018, x, y + hh, z, 0, WHITE, 0.0)]
    out["chateau"] = toile("#FFE0C8", "#A99CEB", [colline(0, 0, 4.4, 0.8, "#A8D89A", 0.02)] + tour(0, 0.4, 2.3, 1.1, "#F4E4D4") + tour(-1.35, 0.4, 0.62, 1.7, "#FBEFE2", 0.05) + tour(1.35, 0.4, 0.62, 1.7, "#FBEFE2", 0.05) + tour(0, 0.6, 0.70, 1.9, "#FFF6EC", 0.07) + toit(-1.35, 2.22, 0.80, 0.72, "#E9709F") + toit(1.35, 2.22, 0.80, 0.72, "#E9709F") + toit(0, 2.62, 0.90, 0.86, "#7E6BD8", 0.10) + [Ex(arch_poly(0.62, 0.90), 0.03, 0, 0.36, 0.10, 0, H("#8A5A3C"), 0.0)] + [Ex(arch_poly(0.18, 0.34), 0.02, x, y, 0.12, 0, H("#FFE9A8"), 0.0, glow=0.6) for x, y in ((-1.35, 1.5), (1.35, 1.5), (0, 1.9), (-0.72, 1.0), (0.72, 1.0))] + nuage(-2.5, 3.1, 0.9) + nuage(2.4, 2.7, 1.1), "#A8D89A",
        [m for s in (-1, 1) for m in [B(0.50, 1.15, 0.50, s * 2.75, 0, 0.8, 0, H("#F4E4D4"), 0.03), B(0.62, 0.14, 0.62, s * 2.75, 1.12, 0.8, 0, H("#FBEFE2"), 0.03), Sp(0.17, 0.17, 0.17, s * 2.75, 1.42, 0.8, 0, OR, 16, 11)] + [Sp(0.20, 0.16, 0.20, s * 2.75 + dx, 0.12, 1.25 + dz, 0, H(["#FF9EC8", "#FFE08A", "#FFFFFF"][k]), 12, 8) for k, (dx, dz) in enumerate(((-0.25, 0), (0.05, 0.12), (0.32, 0)))]])
    poisson = lambda x, y, k, c, z=0.08: [Sp(0.30 * k, 0.19 * k, 0.06, x, y, z, 0, H(c), 18, 9), Ex([(-0.24 * abs(k), 0), (-0.50 * abs(k), 0.20 * abs(k)), (-0.50 * abs(k), -0.20 * abs(k))], 0.03, 0, 0, 0, 0, H(c), 0.0, M=T(x, y, z) @ S(np.sign(k), 1, 1)), Sp(0.045 * abs(k), 0.045 * abs(k), 0.02, x + 0.14 * k, y + 0.04, z + 0.06, 0, WHITE, 9, 6), Sp(0.022 * abs(k), 0.022 * abs(k), 0.02, x + 0.15 * k, y + 0.04, z + 0.075, 0, ENCRE, 8, 5)]
    algue = lambda x, z, hh, c: Tu([(x, 0, z), (x + 0.12, hh * 0.35, z), (x - 0.10, hh * 0.7, z), (x + 0.08, hh, z)], [0.07, 0.09, 0.07, 0.01], 0, H(c), 5, n=16)
    out["mer"] = toile("#3FA8C8", "#1F5FA8", [Sp(0.03 + 0.05 * r.uniform(), 0.03 + 0.05 * r.uniform(), 0.02, r.uniform(-3.1, 3.1), r.uniform(0.5, 3.5), 0.05, 0, H("#CFF3FF"), 10, 7, glow=0.5) for _ in range(34)] + poisson(-1.8, 2.5, 1.1, "#FF9A4A") + poisson(1.6, 2.9, -0.9, "#FFD35C") + poisson(2.4, 1.7, -1.2, "#F27FB0") + poisson(-0.6, 3.1, 0.7, "#8FF0D0") + [Ex([(-3.3, 0.0), (-3.3, 0.5), (-2.4, 0.9), (-1.6, 0.4), (-0.4, 0.55), (0.6, 0.3), (1.8, 0.7), (2.6, 0.45), (3.3, 0.8), (3.3, 0)], 0.02, 0, 0, 0.03, 0, H("#2E7F9E"), 0.0)], "#F0DDB0",
        [algue(x, z, hh, c) for x, z, hh, c in ((-2.9, 0.6, 1.7, "#4FB07A"), (-2.6, 0.8, 1.2, "#6FC78C"), (-2.2, 0.6, 1.4, "#3F9F6E"), (2.9, 0.6, 1.6, "#4FB07A"), (2.5, 0.8, 1.1, "#6FC78C"))] + [Tu([(x, 0, z), (x + dx * 0.5, 0.35, z), (x + dx, 0.62, z)], [0.07, 0.06, 0.05], 0, H(c), 8, n=8) for x, z, c in ((2.2, 1.2, "#FF7FA0"), (-1.9, 1.5, "#FFB04A")) for dx in (-0.28, 0.0, 0.26)] + pose([B(0.72, 0.34, 0.46, 0, 0, 0, 0, WOOD, 0.03), La([(0, 0), (0.23, 0), (0.23, 0.72), (0, 0.72)], 0, 0, 0, 0, WOOD_D, 20, M=T(-0.36, 0.34, -0.04) @ Rx(-22) @ Rz(-90)), Sp(0.28, 0.10, 0.17, 0, 0.36, 0.05, 0, OR, 16, 8, glow=0.4)], T(2.55, 0, 1.75) @ Ry(-24)))
    roue = [Tu([(cos(a) * 1.15 + 1.75, 1.95 + sin(a) * 1.15, 0.05) for a in np.linspace(0, 2 * PI, 41)], 0.045, 0, H("#FF9EC8"), 6, n=41, glow=0.5)] + [Tu([(1.75, 1.95, 0.05), (1.75 + cos(a) * 1.15, 1.95 + sin(a) * 1.15, 0.05)], 0.02, 0, WHITE, 5, n=2) for a in ROND(10)] + [Sp(0.15, 0.13, 0.05, 1.75 + cos(a) * 1.15, 1.88 + sin(a) * 1.15, 0.09, 0, H(["#F0705E", "#FFD35C", "#5FA9E0", "#7CC7A0", "#B69CF5"][k % 5]), 12, 7, glow=0.3) for k, a in enumerate(ROND(10))] + [Ex([(1.75 - 0.5, 0.3), (1.75 - 0.38, 0.3), (1.79, 1.95), (1.71, 1.95)], 0.02, 0, 0, 0.03, 0, WHITE, 0.0), Ex([(1.75 + 0.38, 0.3), (1.75 + 0.5, 0.3), (1.79, 1.95), (1.71, 1.95)], 0.02, 0, 0, 0.03, 0, WHITE, 0.0)]
    tente = [Ex([(-3.1 + 0.34 * k, 0.3), (-3.1 + 0.34 * (k + 1), 0.3), (-3.0 + 0.315 * (k + 1), 1.35), (-3.0 + 0.315 * k, 1.35)], 0.03, 0, 0, 0.05, 0, ROUGE_ if k % 2 else WHITE, 0.0) for k in range(7)] + [Ex([(-1.9, 2.25), (-3.15 + 0.357 * k, 1.35), (-3.15 + 0.357 * (k + 1), 1.35)], 0.03, 0, 0, 0.06, 0, ROUGE_ if k % 2 else WHITE, 0.0) for k in range(7)] + [Ex([(-1.9, 2.62), (-1.56, 2.50), (-1.9, 2.38)], 0.015, 0, 0, 0.07, 0, OR, 0.0)]
    out["fete"] = toile("#F7A8C0", "#5A3F9A", roue + tente + [colline(0, 0, 5.0, 0.42, "#6E4FA8", 0.07)] + [Sp(s_, s_, 0.01, r.uniform(-3.1, 3.1), r.uniform(2.3, 3.6), 0.02, 0, H("#FFF3C0"), 7, 5, glow=1.0) for s_ in r.uniform(0.012, 0.035, 40)] + guirlande((-3.3, 3.55, 0.3), (3.3, 3.55, 0.3), 0.45, 20), "#F2C8A0",
        [m for x, z, c in ((-2.55, 1.0, "#FF9EC8"), (-2.75, 1.25, "#9EEAFF"), (-2.35, 1.2, "#FFE08A"), (2.6, 1.0, "#B8F0C0"), (2.8, 1.25, "#F0705E"), (2.4, 1.2, "#8F7EE6")) for m in [Tu([(x * 0.98, 0.10, z), (x, 1.25 + 0.2 * abs(sin(x * 9)), z)], 0.006, 0, WHITE, 4, n=2), Sp(0.19, 0.23, 0.19, x, 1.46 + 0.2 * abs(sin(x * 9)), z, 0, H(c), 16, 11)]] + [B(0.42, 0.42, 0.42, x, 0, z, 0, H(c), 0.02) for x, z, c in ((-2.6, 1.6, "#5FA9E0"), (2.65, 1.65, "#FFD35C"))] + [m for x, z, c in ((-2.6, 1.6, "#FFE08A"), (2.65, 1.65, "#F0705E")) for m in (B(0.44, 0.43, 0.09, x, 0, z, 0, H(c), 0.01), B(0.09, 0.43, 0.44, x, 0, z, 0, H(c), 0.01), Sp(0.11, 0.06, 0.06, x - 0.08, 0.47, z, 0, H(c), 10, 7), Sp(0.11, 0.06, 0.06, x + 0.08, 0.47, z, 0, H(c), 10, 7))])
    mont = lambda x, w, hh, z, c: [Ex([(x - w, 0), (x + w, 0), (x, hh)], 0.02, 0, 0, z, 0, H(c), 0.0), Ex([(x - w * 0.34, hh * 0.66), (x - w * 0.14, hh * 0.58), (x, hh * 0.68), (x + w * 0.16, hh * 0.57), (x + w * 0.34, hh * 0.66), (x, hh)], 0.02, 0, 0, z + 0.015, 0, WHITE, 0.0)]
    out["neige"] = toile("#E6F4FF", "#7FB6E8", mont(-1.7, 1.9, 2.7, 0.015, "#8FB0D8") + mont(1.5, 2.2, 3.1, 0.02, "#7C9FCC") + mont(0.1, 1.5, 1.9, 0.045, "#A3C0E2") + [colline(0, 0, 5.0, 0.55, "#F4FAFF", 0.07)] + [Sp(s_, s_, 0.01, r.uniform(-3.1, 3.1), r.uniform(0.5, 3.6), 0.12, 0, WHITE, 7, 5, glow=0.6) for s_ in r.uniform(0.018, 0.045, 60)], "#F4FAFF",
        pose(sapin(1.25), T(-2.65, 0, 0.8)) + pose(sapin(0.95), T(2.75, 0, 0.7)) + pose(MV.bonhomme(1.25), T(2.1, 0, 1.3) @ Ry(-18)) + [Sp(0.34, 0.14, 0.26, x, 0.02, z, 0, WHITE, 14, 8) for x, z in ((-1.9, 1.6), (-2.9, 1.9), (2.9, 1.9))])
    arc = [Tu([(cos(a) * (2.15 - 0.15 * k), 0.55 + sin(a) * (2.15 - 0.15 * k), 0.05 + 0.004 * k) for a in np.linspace(0.02, PI - 0.02, 33)], 0.078, 0, H(c), 6, n=33, glow=0.35) for k, c in enumerate(("#F0705E", "#FFB04A", "#FFE08A", "#7CD69A", "#6FC7F0", "#B69CF5"))]
    out["nuages"] = toile("#FFE3EE", "#8FC6F4", arc + nuage(-2.2, 0.75, 1.7, 0.12) + nuage(2.2, 0.75, 1.7, 0.12) + nuage(-2.5, 3.1, 0.8) + nuage(2.5, 2.9, 0.9) + [St(0.11, x, y, 0.05, 0, H("#FFE08A"), 0.03, glow=1.0) for x, y in ((-1.0, 3.2), (0.9, 3.35), (-2.9, 2.2), (3.0, 2.1))], "#FFFFFF",
        [Sp(rr * 1.2, rr * 0.7, rr, x, rr * 0.35, z, 0, WHITE, 16, 11) for x, z, rr in ((-2.7, 0.9, 0.46), (-2.2, 1.15, 0.36), (-3.0, 1.35, 0.32), (2.7, 0.9, 0.46), (2.2, 1.2, 0.34), (3.0, 1.4, 0.30))])
    return {"fond_" + k: ("nu", v) for k, v in out.items()}


def trepied(k=1.0):
    return pose([Tu([(0, 1.06, 0), (cos(a) * 0.36, 0, sin(a) * 0.36)], 0.022, 0, NOIR_, 7, n=2) for a in np.radians((90, 210, 330))] + [Cy(0.06, 0.05, 0.10, 0, 1.03, 0, 0, NOIR_, 12)], S(k))


def parapluie(c=CREME_):
    """Une lampe de studio et son parapluie."""
    return [Tu([(0, 1.9, 0), (cos(a) * 0.42, 0, sin(a) * 0.42)], 0.018, 0, NOIR_, 7, n=2) for a in np.radians((90, 210, 330))] + [Cy(0.02, 0.02, 0.7, 0, 1.8, 0, 0, NOIR_, 7), Cy(0.11, 0.14, 0.24, 0, 0, 0, 0, NOIR_, 16, M=T(0, 2.45, -0.02) @ Rx(70)), La([(0, 0.30), (0.34, 0.22), (0.62, 0.0), (0.60, -0.02), (0.33, 0.19), (0, 0.26)], 0, 0, 0, 0, c, 10, M=T(0, 2.52, 0.15) @ Rx(-110), glow=0.75), Sp(0.07, 0.07, 0.05, 0, 2.53, 0.20, 0, H("#FFF3C8"), 12, 8, glow=1.0)]


def r_studio():
    rx, rz, h, dv = 7.6, 7.0, 4.7, 7.0
    fixe = sol(-rx, rx, -rz, dv, "parquet", ("#E3C9A8", "#DABD9A", "#EAD3B6"), 0.5, 3) + salle(rx, rz, h, dv, papier="#F4D8DF", raie="#F0CDD6", bas="#4F6FC8", corniche="#FFF6EC", hbas=0.8)
    zf = -rz + 0.55; deco = [Cy(0.07, 0.07, 7.3, 0, 0, 0, 0, NOIR_, 12, M=T(3.65, FH + 0.14, zf - 0.02) @ Rz(90))] + [Cy(0.10, 0.10, 0.20, 0, 0, 0, 0, OR, 14, M=T(x, FH + 0.14, zf - 0.02) @ Rz(90)) for x in (-3.5, 3.7)] + [B(0.12, FH + 0.3, 0.12, s * 3.72, 0, zf - 0.04, 0, NOIR_, 0.02) for s in (-1, 1)] + [B(0.46, 0.10, 0.70, s * 3.72, 0, zf, 0, NOIR_, 0.03) for s in (-1, 1)]
    for s in (-1, 1): deco += pose(parapluie(), T(s * 4.7, 0, -3.5) @ Ry(-38 * s + 180 - 0)) + pose(parapluie(H("#FFE6F0")), T(s * 5.9, 0, -1.2) @ Ry(-62 * s + 180))
    # l'appareil sur son trepied, le tabouret, les rouleaux de decors, les photos au mur
    deco += pose(trepied(1.15), T(2.7, 0, 1.5)) + pose(appareil(0.95), T(2.7, 1.26, 1.5) @ Ry(180))
    for k, c in enumerate(("#5FB6E8", "#2A1F5E", "#8CC88A", "#E9709F", "#F2D39A", "#FFFFFF")): deco += pose([Cy(0.11, 0.11, 2.3, 0, 0, 0, 0, H(c), 14), Cy(0.05, 0.05, 2.42, 0, -0.06, 0, 0, WOOD_D, 10)], T(-6.7 + 0.02 * k, 0.08, -5.9 + 0.30 * k) @ Rz(4 if k % 2 else 7))
    deco += [B(0.10, 1.2, 2.0, -7.1, 0.0, -5.15, 0, WOOD_D, 0.02)]
    r = np.random.default_rng(5)
    for s in (-1, 1):
        for k in range(8):
            z = -2.9 + 1.0 * (k % 4); y = 3.45 if k < 4 else 2.35; w, hh = (0.72, 0.86) if (k + (s > 0)) % 2 else (0.80, 0.62); c = ["#BFE3F5", "#F7C6D4", "#FFE9A8", "#CFE6C4"][int(r.integers(4))]
            d_ = [Sp(0.13, 0.13, 0.03, dx, hh * 0.04, 0.05, 0, H(cc), 14, 8) for dx, cc in ((-0.14, "#F6BE97"), (0.13, "#B87146"))] + [Ex([(dx - 0.16, -hh * 0.40), (dx + 0.16, -hh * 0.40), (dx + 0.10, -hh * 0.10), (dx - 0.10, -hh * 0.10)], 0.02, 0, 0, 0.045, 0, H(cc), 0.0) for dx, cc in ((-0.14, "#F0705E"), (0.13, "#5B6FE0"))]; deco += cadre(s * (rx - 0.05), y, z, -90 * s, w, hh, c, d_, CREME_ if k % 2 else OR)
        deco += plante(s * 6.9, 2.3, 1.3, "#E9709F")
    deco += pose(banquette(2.4, 1), T(rx - 0.5, 0, 3.6) @ Ry(-90)) + pose([Cy(0.20, 0.20, 0.07, 0, 0.62, 0, 1, None, 20), Cy(0.025, 0.025, 0.6, 0, 0.03, 0, 0, METAL, 9), Cy(0.20, 0.18, 0.04, 0, 0, 0, 0, METAL, 18)], T(-2.9, 0, 1.5))
    deco += [Cy(0.05, 0.05, 2 * rx - 0.5, 0, 0, 0, 0, NOIR_, 10, M=T(rx - 0.25, 4.55, -3.2) @ Rz(90))] + [m for x in (-4.2, -1.4, 1.4, 4.2) for m in (B(0.15, 0.15, 0.32, x, 4.34, -3.2, 0, NOIR_, 0.03), La([(0.09, 0), (0.15, 0.16), (0.13, 0.17), (0, 0.10)], 0, 0, 0, 0, H("#FFF3C8"), 16, M=T(x, 4.34, -3.32) @ Rx(-140), glow=1.0))]
    return dict(salle=("nu", fixe), decor=deco, **fonds()), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.2, 0.42], porte=[0, 5.2], sortie=[0, 6.3], comptoir=[-5.5, 4.6, 38], fixes=[["salle", False], ["decor", True]], fond=[0, 0, zf + 0.06], scene=[0, zf + 1.75, 2.6, 1.05],
        humeur=dict(ciel="#FFF4F0", sol="#C9AFA8", bord="#FFE3E8", soleil="#FFF8F0", force=1.02, fond="#2A2438"), boites=[[0, zf - 0.1, 3.9, 0.30], [-7.0, -5.1, 0.45, 1.3], [rx - 0.5, 3.6, 0.5, 1.3]], ronds=[[s * 4.7, -3.5, 0.34] for s in (-1, 1)] + [[s * 5.9, -1.2, 0.34] for s in (-1, 1)] + [[2.7, 1.5, 0.36], [-2.9, 1.5, 0.26]] + [[s * 6.9, 2.3, 0.35] for s in (-1, 1)],
        lumieres=[[-3.6, 3.0, -3.0, "#FFF3D8", 1.1, 7.0], [3.6, 3.0, -3.0, "#FFF3D8", 1.1, 7.0], [0, 3.4, 2.8, "#FFEFE0", 0.8, 7.0]])


# ------------------------------------------------------------------------------------------------ 6. le hall des Hauts-de-Forme
def ascenseur():
    """La cage d'ascenseur : deux portes d'or (a part), un cadran, deux colonnes."""
    L = H("#C9CBE0"); ms = [B(0.36, 2.9, 0.40, s * 1.05, 0, 0, 0, L, 0.05, 2) for s in (-1, 1)] + [B(2.5, 0.36, 0.44, 0, 2.86, 0, 0, L, 0.05, 2), B(1.78, 2.9, 0.06, 0, 0, -0.16, 0, H("#4A4468"), 0.0)]
    ms += [La([(0.40, 0), (0.46, 0.02), (0.46, 0.05), (0.40, 0.07)], 0, 0, 0, 0, OR, 30, M=T(0, 3.30, 0.20) @ Rx(90)), Cy(0.41, 0.41, 0.04, 0, 0, 0, 0, CREME_, 30, M=T(0, 3.30, 0.19) @ Rx(90), glow=0.35), Ex([(-0.03, 0), (0.03, 0), (0, 0.32)], 0.02, 0, 0, 0, 0, ROUGE_, 0.0, M=T(0, 3.28, 0.25) @ Rz(34))] + [Sp(0.03, 0.03, 0.02, cos(a) * 0.31, 3.30 + sin(a) * 0.31, 0.24, 0, NOIR_, 8, 5) for a in np.linspace(0, PI, 7)]
    return ms + [B(0.16, 0.30, 0.04, 1.05, 1.15, 0.21, 0, OR, 0.02), Sp(0.03, 0.03, 0.02, 1.05, 1.36, 0.24, 0, H("#FFE08A"), 10, 7, glow=1.0), Sp(0.03, 0.03, 0.02, 1.05, 1.24, 0.24, 0, WHITE, 10, 7)]


def porte_ascenseur():
    ms = [B(0.86, 2.82, 0.06, 0.43, 0, 0, 0, OR, 0.02)] + [B(0.66, 0.02, 0.02, 0.43, y, 0.035, 0, OR * 0.78, 0.0) for y in (0.35, 2.45)] + [B(0.02, 2.1, 0.02, x, 0.36, 0.035, 0, OR * 0.78, 0.0) for x in (0.10, 0.76)]
    return ms + [Ex([(0.43, 0.9), (0.66, 1.4), (0.43, 1.9), (0.20, 1.4)], 0.015, 0, 0, 0.04, 0, OR * 0.86, 0.0), St(0.13, 0.43, 1.4, 0.05, 0, CREME_, 0.02)]


def boites_lettres(nx=8, ny=5):
    ms = [B(nx * 0.34 + 0.12, ny * 0.28 + 0.12, 0.16, 0, 0, 0, 0, WOOD_D, 0.02)]; r = np.random.default_rng(3)
    for i in range(nx):
        for j in range(ny):
            x, y = (i - (nx - 1) / 2) * 0.34, 0.07 + 0.28 * j; ms += [B(0.31, 0.25, 0.03, x, y, 0.085, 0, OR * r.uniform(0.9, 1.04), 0.01), B(0.18, 0.02, 0.01, x, y + 0.17, 0.103, 0, NOIR_, 0.0), Sp(0.014, 0.014, 0.01, x, y + 0.08, 0.105, 0, NOIR_, 7, 5)]
            if r.uniform() < 0.22: ms.append(B(0.15, 0.10, 0.008, x + 0.01, y + 0.16, 0.115, 0, WHITE, 0.0, M=Rz(r.uniform(-6, 6))))
    return ms


def r_hall():
    rx, rz, h, dv = 7.2, 6.6, 4.9, 6.8; M0, M1 = "#F4EEE4", "#3F4C8C"
    fixe = sol(-rx, rx, -rz, dv, "damier", ("#F4EEE4", "#AFB4D6"), 0.80, 4, ombre=0.26) + [_vers_haut(quads([(((-1.1, 0.010, dv), (1.1, 0.010, dv), (1.1, 0.010, -rz + 0.4), (-1.1, 0.010, -rz + 0.4)), H("#B5384C"), 1.0)] + [(((s * 1.0 - 0.05, 0.013, dv), (s * 1.0 + 0.05, 0.013, dv), (s * 1.0 + 0.05, 0.013, -rz + 0.4), (s * 1.0 - 0.05, 0.013, -rz + 0.4)), OR, 1.0) for s in (-1, 1)]))] + salle(rx, rz, h, dv, papier="#EFE3D2", raie="#E9DAC6", bas="#3F4C8C", corniche="#F2BE4E", hbas=1.1)
    deco = pose(ascenseur(), T(0, 0, -rz + 0.26)) + pose(boites_lettres(), T(-4.4, 1.15, -rz + 0.16))
    for s in (-1, 1):
        for z in (-rz + 0.5, -2.2, 1.4): deco += [Cy(0.24, 0.24, h - 0.5, s * (rx - 0.5), 0.22, z, 0, H("#F4EEE4"), 20), B(0.62, 0.24, 0.62, s * (rx - 0.5), 0, z, 0, H("#DCD3C6"), 0.03), B(0.60, 0.20, 0.60, s * (rx - 0.5), h - 0.44, z, 0, OR, 0.04)] + [La([(0.245, 0), (0.262, 0.02), (0.245, 0.04)], s * (rx - 0.5), y, z, 0, OR, 20) for y in (0.5, h - 0.8)]
        deco += pose(fauteuil(3), T(s * 5.3, 0, -0.9) @ Ry(-90 * s + 0)) + pose(fauteuil(3), T(s * 5.3, 0, 0.3) @ Ry(-90 * s)) + (plante(-5.5, -4.4, 1.7, "#F2BE4E") if s < 0 else plante(6.1, 2.6, 1.5, "#F2BE4E")) + pose(table_ronde(0.34, 0.50, None, WOOD_D), T(s * 4.2, 0, -0.3)) + pose(tasse(0.4, 3), T(s * 4.2, 0.50, -0.3)) + applique(s * 1.75, 2.5, -rz + 0.02, 0)
    # l'escalier qui monte, a droite du fond
    for k in range(9): deco += [B(2.2, 0.20 * (k + 1), 0.34, 4.6, 0, -rz + 3.15 - 0.34 * k, 0, H("#E9DAC6"), 0.01), B(1.5, 0.018, 0.345, 4.6, 0.20 * (k + 1), -rz + 3.15 - 0.34 * k, 0, H("#B5384C"), 0.0)]
    for s in (-1, 1): deco += [Tu([(4.6 + s * 1.08, 1.0, -rz + 3.3), (4.6 + s * 1.08, 2.75, -rz + 0.35)], 0.05, 0, OR, 9, n=2)] + [Cy(0.022, 0.022, 0.85, 4.6 + s * 1.08, 0.18 + 0.20 * k, -rz + 3.15 - 0.34 * k, 0, OR, 7) for k in range(9)] + [Cy(0.06, 0.05, 1.10, 4.6 + s * 1.08, 0, -rz + 3.40, 0, OR, 12), Sp(0.085, 0.085, 0.085, 4.6 + s * 1.08, 1.16, -rz + 3.40, 0, OR, 12, 9)]
    deco += cadre(4.6, 4.2, -rz + 0.05, 0, 1.5, 1.0, "#3F4C8C", pose(MV.VIL.pose([La([(0, 0), (0.27, 0), (0.30, 0.02), (0.27, 0.032), (0.165, 0.026), (0.160, 0.30), (0.175, 0.36), (0.165, 0.375), (0, 0.37)], 0, 0, 0, 0, CREME_, 32)], T(0, 0, 0)), T(0, -0.28, 0.05) @ Rx(10) @ S(1.5, 1.5, 0.3)))
    for s in (-1, 1): deco += fenetre(s * (rx - 0.03), 1.45, -3.9, -90 * s, 1.5, 2.1) + fenetre(s * (rx - 0.03), 1.45, 3.4, -90 * s, 1.5, 2.1)
    return dict(salle=("nu", fixe), decor=deco, porte_or=porte_ascenseur(), lustre=lustre_or(10, 1.15)), dict(
        dim=[rx - 0.35, rz - 0.35, h, dv - 0.5], vue=[7.0, 0.42], porte=[0, 5.0], sortie=[0, 6.1], comptoir=[-4.8, 3.9, 36], fixes=[["salle", False], ["decor", True]], tourne=[["lustre", 0, 5.2, -0.8, 0.015]], ascenseur=[0, -rz + 0.44],
        humeur=dict(ciel="#FFF4E4", sol="#B4A8B8", bord="#FFE0B4", soleil="#FFF4E0", force=0.96, fond="#201E38"), boites=[[0, -rz + 0.25, 1.3, 0.32], [4.6, -rz + 1.8, 1.2, 1.75]] + [[s * 5.3, -0.3, 0.5, 1.1] for s in (-1, 1)], ronds=[[s * (rx - 0.5), z, 0.34] for s in (-1, 1) for z in (-rz + 0.5, -2.2, 1.4)] + [[-5.5, -4.4, 0.45], [6.1, 2.6, 0.40]] + [[s * 4.2, -0.3, 0.36] for s in (-1, 1)],
        lumieres=[[0, 3.9, -0.8, "#FFE3B0", 1.2, 9.0], [-4.4, 2.7, -5.2, "#FFD9A0", 0.9, 5.0], [4.6, 3.2, -4.6, "#FFD9A0", 0.9, 5.0], [0, 2.6, 3.6, "#FFE8C8", 0.7, 6.0]])


SALLES = dict(chapeau_vole=r_salon, cafe_jeux=r_cafe, studio_photo=r_studio, hauts_forme=r_hall)
