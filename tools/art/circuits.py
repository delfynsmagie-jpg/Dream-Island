"""Les deux autres pistes du Circuit Etincelle : les voitures, au bord de la mer, en plein soleil ; les motos, au fond d'un canyon dore.
Meme methode que la piste des rollers (aventures_piste.py) : le trace sert a la fois a l'image et a la course.

Sorties : assets/models/circuit_auto.glb et circuit_moto.glb, data/circuit_auto.json et circuit_moto.json.
Usage : python3 tools/art/circuits.py [auto] [moto]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, plat, roue, tr, semer, rnd, DATA, OUT, DARK, INK, ROSE, CYAN, LILAS, MIEL, CORAIL, MENTHE, CIEL  # noqa: E402,F401
import aventures_piste as AP  # noqa: E402
from aventures_piste import boule, casque, catmull, coupe, etoile_bonus, feu, montgolfiere, podium, store_raye  # noqa: E402

ROUGE, BLEU, OR, SABLE, BOIS, BOIS2, PAILLE = H("#F2564E"), H("#3F8FE0"), H("#FFC23D"), H("#F2D9A0"), H("#B07A4E"), H("#8A5E40"), H("#F0CB72")


def face_haut(m):
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m


class Circuit:
    """Une boucle fermee : son milieu tous les metres, sa pente, sa largeur, et le terrain autour."""

    def __init__(self, pts, W, place, relief, rx, rz, fond):
        self.W, self.place, self.relief, self.rx, self.rz, self.fond = W, place, relief, rx, rz, fond
        C = catmull(pts); C2 = np.vstack([C, C[:1]]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C2, axis=0), axis=1))]); n = int(round(L[-1])); s = np.arange(n) * L[-1] / n
        P = np.stack([np.interp(s, L, C2[:, 0]), np.interp(s, L, C2[:, 1])], 1)
        for _ in range(4): P = (np.roll(P, 1, 0) + P * 2 + np.roll(P, -1, 0)) / 4

        def rayons(P):
            t = np.roll(P, -1, 0) - np.roll(P, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True); a = np.unwrap(np.arctan2(t[:, 0], t[:, 1])); a = np.concatenate([a, a[:1] + np.round((a[-1] - a[0]) / (2 * PI)) * 2 * PI])
            d = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1); return d / np.maximum(np.abs(np.diff(a)), 1e-6)
        # aucun virage plus serre que la piste n'est large : sinon le bord interieur se replierait. On arrondit seulement la ou il faut
        for _ in range(400):
            r = rayons(P); serre = r < W + 1.3
            if not serre.any(): break
            m = serre.astype(float)
            for _k in range(6): m = np.maximum(m, (np.roll(m, 1) + np.roll(m, -1)) / 2)
            P = P + ((np.roll(P, 1, 0) + np.roll(P, -1, 0)) / 2 - P) * (0.5 * m)[:, None]
        # un point tous les metres, pour de bon
        P2 = np.vstack([P, P[:1]]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P2, axis=0), axis=1))]); n = int(round(L[-1])); s = np.arange(n) * L[-1] / n; P = np.stack([np.interp(s, L, P2[:, 0]), np.interp(s, L, P2[:, 1])], 1)
        y = relief(P[:, 0], P[:, 1])
        for _ in range(4): y = np.mean([np.roll(y, k) for k in range(-5, 6)], 0)
        t = np.roll(P, -1, 0) - np.roll(P, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True)
        self.P, self.Y, self.T, self.pas = P, y, t, L[-1] / n; self.N = np.stack([-t[:, 1], t[:, 0]], 1); self.long = self.pas * n
        print("  longueur %.0f m, virage le plus serre : rayon %.1f m (demi-largeur %.1f), pente %.2f" % (self.long, rayons(P).min(), W, np.abs(np.diff(y)).max() / self.pas))

    def point(self, s, u, dy=0.0):
        k = (s / self.pas) % len(self.P); i = int(k); f = k - i; j = (i + 1) % len(self.P); p = self.P[i] * (1 - f) + self.P[j] * f; n = self.N[i] * (1 - f) + self.N[j] * f
        return np.array([p[0] + n[0] * u, self.Y[i] * (1 - f) + self.Y[j] * f + dy, p[1] + n[1] * u])

    def cap(self, s):
        k = int(s / self.pas) % len(self.P); return float(np.degrees(np.arctan2(self.T[k, 0], self.T[k, 1])))

    def proche(self, x, z):
        d = (self.P[None, :, 0] - x[:, None]) ** 2 + (self.P[None, :, 1] - z[:, None]) ** 2; i = d.argmin(1); return np.sqrt(d[np.arange(len(x)), i]), i

    def libre(self, x, z, plus): return self.proche(np.array([float(x)]), np.array([float(z)]))[0][0] > self.W + plus

    def ruban(self, us, dy):
        n = len(self.P); V, UV = [], []
        for i in range(n + 1):
            for u in us: V.append(self.point(i * self.pas, u, dy)); UV.append((u / self.W, i * self.pas))
        m = Mesh(np.array(V), grid_faces(n + 1, len(us)), uv=np.array(UV)); m.recompute_normals(); m = face_haut(m); m.mat = "piste"; return m

    def bande(self, u0, u1, dy, couleurs, pas_, prof):
        """Un boudin le long du bord, en morceaux de couleurs qui alternent."""
        n = len(self.P); k = max(1, int(round(pas_ / self.pas))); V, C, F_ = [], [], []
        for a in range(0, n, k):
            b = min(a + k, n); c = couleurs[(a // k) % len(couleurs)]; base = len(V)
            for i in range(a, b + 1):
                for o, h in prof: V.append(self.point(i * self.pas, u0 + (u1 - u0) * o, h + dy)); C.append(c)
            F_ += (grid_faces(b - a + 1, len(prof)) + base).tolist()
        m = Mesh(np.array(V), np.array(F_)); m.recompute_normals(); m = face_haut(m); m.c[:, :3] = np.array(C); m.mat = "objet"; return z2(m)

    def hauteur(self, x, z):
        d, i = self.proche(x, z); h = self.relief(x, z) + self.fond(x, z); k = smoothstep(self.W + 0.6, self.W + 8.0, d); y = (self.Y[i] - 0.05) * (1 - k) + h * k
        x0, z0, R = self.place; rp = np.hypot(x - x0, z - z0); q = smoothstep(R + 4.0, R + 1.0, rp); return y * (1 - q) - 0.05 * q, d, i

    def haut(self, x, z): return float(self.hauteur(np.array([float(x)]), np.array([float(z)]))[0][0])

    def sol(self, pas_, couleur):
        X, Z = np.meshgrid(np.arange(-self.rx, self.rx + 0.1, pas_), np.arange(-self.rz, self.rz + 0.1, pas_), indexing="ij"); x, z = X.ravel() + self.cx, Z.ravel() + self.cz; y, d, i = self.hauteur(x, z)
        near = d < self.W + 0.9; y[near] = self.Y[i][near] - 0.12
        m = Mesh(np.stack([x, y, z], 1), grid_faces(*X.shape)); m.recompute_normals(); m = face_haut(m); m.c[:, :3] = couleur(x, y, z, d); m.mat = "objet"; return z2(m)

    cx = cz = 0.0


def anneaux(R, couleurs, etoile):
    """Le sol d'une place : des anneaux de dalles, et une etoile au milieu."""
    ms = []; rs = [R, R * 0.905, R * 0.665, R * 0.625, R * 0.312, R * 0.27, 0.0]
    for k_, (r1, r0) in enumerate(zip(rs[:-1], rs[1:])):
        a, b = couleurs[k_ % len(couleurs)]; n = [48, 40, 40, 32, 32, 20][k_]
        for k in range(n):
            t = np.linspace(k, k + 1, 3) / n * 2 * PI; V = [(np.sin(q) * r, 0, np.cos(q) * r) for r in (r0, r1) for q in t]; m = Mesh(np.array(V), grid_faces(2, 3)); m.n[:] = (0, 1, 0); q_ = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]])[:, 1] < 0; m.f[q_] = m.f[q_][:, ::-1]; m.c[:, :3] = H(a if k % 2 else b); m.mat = "objet"; ms.append(z2(m))
    ms.append(Tu([(np.sin(t) * R, 0.0, np.cos(t) * R) for t in np.linspace(0, 2 * PI, 61)], 0.14, 0, WHITE, 6))
    ms.append(Ex([(np.cos(a) * r, np.sin(a) * r) for a, r in ((PI / 2 + k * PI / 5, 1.9 if k % 2 == 0 else 0.95) for k in range(10))], 0.02, 0, 0, 0, 0, etoile, 0.004, M=Rx(-90)))
    return ms


# ------------------------------------------------------------------------------------------------ ce que les deux pistes partagent
def profil_auto(k=1.0, zone=1):
    """Une voiture de course decoupee, de profil, pour une enseigne : pointe vers +x."""
    p = [(-0.62, 0.14), (0.66, 0.12), (0.70, 0.17), (0.30, 0.30), (0.13, 0.33), (0.08, 0.42), (-0.02, 0.44), (-0.10, 0.36), (-0.16, 0.50), (-0.24, 0.50), (-0.40, 0.33), (-0.62, 0.30)]
    ms = [Ex(p, 0.26, 0, 0, 0, zone, None, bevel=0.03), B(0.17, 0.035, 0.52, -0.60, 0.53, 0, 3, None, 0.012), B(0.04, 0.22, 0.05, -0.58, 0.31, 0, 0, DARK, 0.01), B(0.20, 0.03, 0.56, 0.66, 0.085, 0, 3, None, 0.01), Sp(0.085, 0.085, 0.085, 0.01, 0.50, 0, 0, OR, 12, 8)]
    for x, r in ((-0.40, 0.155), (0.38, 0.140)):
        for z in (-0.19, 0.19): ms += roue(r, 0.12, x, r, z, INK, 0, WHITE, 16)
    for s in (-1, 1): ms.append(St(0.075, -0.22, 0.235, s * 0.145, 0, WHITE, 0.02))
    return tr(ms, S(k))


def profil_moto(k=1.0, zone=1):
    """Une moto de course decoupee, de profil."""
    p = [(-0.44, 0.40), (-0.30, 0.34), (-0.12, 0.20), (0.16, 0.20), (0.26, 0.34), (0.32, 0.46), (0.24, 0.54), (0.10, 0.52), (-0.04, 0.44), (-0.22, 0.46), (-0.48, 0.54)]
    ms = [Ex(p, 0.17, 0, 0, 0, zone, None, bevel=0.03), Tu([(0.22, 0.52, 0), (0.36, 0.17, 0)], 0.030, 0, METAL, 7), Tu([(-0.10, 0.22, 0), (-0.36, 0.17, 0)], 0.030, 0, DARK, 7), Tu([(0.20, 0.60, -0.17), (0.20, 0.62, 0), (0.20, 0.60, 0.17)], 0.020, 0, DARK, 7), Tu([(0.0, 0.16, 0.10), (-0.24, 0.20, 0.11), (-0.44, 0.33, 0.11)], [0.022, 0.035, 0.040], 0, METAL, 8), Sp(0.045, 0.040, 0.050, 0.32, 0.46, 0, 0, H("#FFF3C4"), 9, 6, glow=1.0)]
    for x in (-0.36, 0.36): ms += roue(0.17, 0.09, x, 0.17, 0, INK, 0, WHITE, 18)
    for s in (-1, 1): ms.append(St(0.060, 0.06, 0.36, s * 0.098, 0, WHITE, 0.02))
    return tr(ms, S(k))


def comptoir(enseigne, bois=False):
    """Le comptoir des inscriptions : un store raye, un registre, les coupes, et l'enseigne de la course."""
    c = BOIS if bois else WHITE; ms = [B(2.7, 0.92, 0.62, 0, 0, 0.0, 1, None, 0.06, 2), B(2.9, 0.09, 0.80, 0, 0.90, 0.02, 0, c, 0.03)]
    for k in range(6): ms.append(St(0.115, -1.05 + 0.42 * k, 0.48, 0.325, 0, GOLD if k % 2 else WHITE, 0.02))
    for s in (-1, 1): ms += [Cy(0.055, 0.055, 2.55, s * 1.36, 0, -0.42, 0, c, 10), Cy(0.055, 0.055, 2.25, s * 1.36, 0, 0.42, 0, c, 10)]
    ms += store_raye(3.0, 1.5, 2.62, 2.28, 0.72) + tr(enseigne, T(0, 2.60, 0.06) @ S(1.15))
    ms += [B(0.44, 0.03, 0.32, -0.55, 0.99, 0.05, 0, BOIS2, 0.01), B(0.40, 0.03, 0.28, -0.55, 1.015, 0.05, 0, WHITE, 0.008), Tu([(-0.28, 1.02, 0.08), (-0.20, 1.24, 0.02)], 0.012, 0, CORAIL, 6), Sp(0.10, 0.10, 0.10, 0.60, 1.05, 0.05, 0, MIEL, 12, 8), Cy(0.13, 0.13, 0.03, 0.60, 0.985, 0.05, 0, METAL, 14)]
    for k in range(3): ms += tr(coupe([GOLD, METAL, H("#D08A5C")][k]), T(0.98 + 0.17 * k, 0.99, 0.10 - 0.12 * k) @ S(0.40 - 0.05 * k))
    return ms


def garage(enseigne, bois=False):
    """La boutique : un atelier ouvert, des casques et des pneus sur les etageres, un drapeau a damier."""
    c = BOIS if bois else WHITE; ms = [B(3.4, 0.14, 1.9, 0, 0, -0.35, 0, H("#D9C8F2") if not bois else SABLE, 0.03), B(3.3, 2.5, 0.12, 0, 0.1, -1.18, 2, None, 0.03), B(2.7, 0.86, 0.52, 0, 0.1, 0.30, 1, None, 0.05, 2), B(2.9, 0.08, 0.66, 0, 0.94, 0.32, 0, c, 0.03)]
    for s in (-1, 1): ms += [B(0.12, 2.5, 1.0, s * 1.60, 0.1, -0.72, 2, None, 0.03), Cy(0.055, 0.055, 2.35, s * 1.60, 0.1, 0.52, 0, c, 10)]
    for i, y in enumerate((1.22, 1.78)):
        ms.append(B(2.9, 0.05, 0.36, 0, y, -0.95, 0, c, 0.012))
        for k in range(4):
            x = -1.05 + 0.70 * k
            if (i + k) % 2: ms += tr(casque([ROUGE, BLEU, OR, MENTHE][k]), T(x, y + 0.09, -0.93))
            else: ms += roue(0.15, 0.12, x, y + 0.175, -0.93, INK, 0, WHITE, 16)
    ms += store_raye(3.6, 1.5, 2.78, 2.42, 0.80, 12) + tr(enseigne, T(0, 2.72, 0.10) @ S(1.25))
    for s in (-1, 1):
        ms.append(Tu([(s * 1.98, 0.0, 0.60), (s * 2.02, 2.35, 0.60)], 0.026, 0, METAL, 7)); ms.append(Sp(0.045, 0.045, 0.045, s * 2.022, 2.37, 0.60, 0, GOLD, 9, 6))
        for i in range(6):
            for j in range(4): ms.append(plat(0.125, 0.125, T(s * (2.10 + 0.125 * i), 1.90 + 0.125 * j + 0.03 * sin(i * 1.1), 0.60 + 0.03 * sin(i * 1.4)) @ Ry(-16 * cos(i * 1.4)), WHITE if (i + j) % 2 else INK, True))
    ms += tr(casque(ROUGE), T(-0.85, 1.05, 0.34)) + roue(0.14, 0.11, 0.82, 1.13, 0.34, INK, 0, WHITE, 16) + [B(0.34, 0.20, 0.24, 0.05, 0.98, 0.28, 0, METAL, 0.03), B(0.26, 0.10, 0.02, 0.05, 1.06, 0.41, 0, MENTHE, 0.008)]
    return ms


def portique(W, c, c2, bois=False):
    """Le portique du depart : deux tours, un damier, et la place des cinq feux (poses a part). Regarde vers -z comme vers +z."""
    ms = []; L = W + 1.25; P = BOIS if bois else WHITE; n = int((2 * L - 0.4) / 0.40); x0 = -0.40 * (n - 1) / 2; trou = 5
    for s in (-1, 1):
        for dx in (-0.26, 0.26):
            for dz in (-0.26, 0.26): ms.append(Cy(0.06, 0.06, 5.4, s * L + dx, 0, dz, 0, P, 6))
        for k in range(8): y = 0.3 + 0.62 * k; ms += [Tu([(s * L - 0.26, y, z), (s * L + 0.26, y + 0.55, z)], 0.026, 0, c2, 4) for z in (0.26, -0.26)]
        ms += [B(0.96, 0.30, 0.96, s * L, 0, 0, 0, c, 0.05), St(0.50, s * L, 5.85, 0, 0, MIEL, 0.16, glow=0.6)]
    ms.append(B(2 * L + 0.7, 1.06, 0.28, 0, 4.50, 0, 0, c, 0.05))
    for s in (-1, 1):
        R_ = np.eye(4) if s > 0 else Ry(180)
        for i in range(n):
            if abs(i - (n - 1) / 2) < trou: continue
            for j in range(4): ms.append(plat(0.40, 0.235, R_ @ T(x0 + 0.40 * i, 4.675 + 0.235 * j, 0.146), WHITE if (i + j) % 2 else INK))
        ms += [St(0.30, x, 5.03, s * 0.165, 0, k, 0.03) for x, k in ((-1.62, ROSE), (1.62, CYAN))]; ms.append(B(2.4, 0.66, 0.02, 0, 4.70, s * 0.146, 0, INK, 0.03))
        for y, k in ((5.55, MIEL), (4.50, ROSE)): ms.append(Tu([(-L, y, s * 0.12), (L, y, s * 0.12)], 0.040, 0, k, 5, glow=1.0))
    return ms


def gradins(c, bois=False):
    """Une tribune de quatre rangs, sous une toile rayee."""
    ms = []; a, b = (H("#C98F58"), H("#B47C4A")) if bois else (H("#7FA9D6"), H("#93BAE2")); P = BOIS2 if bois else WHITE
    for i in range(4): ms += [B(7.4, 0.46, 0.92, 0, 0.46 * i, -0.92 * i, 0, [a, b][i % 2], 0.03), B(7.4, 0.06, 0.40, 0, 0.46 * (i + 1), -0.92 * i - 0.14, 0, [ROUGE, BLEU, OR, MENTHE][i], 0.02)]
    for x in (-3.65, 0, 3.65): ms.append(Cy(0.07, 0.07, 4.2, x, 0, -3.15, 0, P, 8))
    n = 12
    for k in range(n):
        x0 = -3.9 + 7.8 * k / n; P_ = np.array([[(x0 + 7.8 / n * i, 4.62 - 0.42 * (j / 4) ** 1.7, -3.35 + 3.9 * j / 4) for j in range(5)] for i in range(2)]).reshape(-1, 3); m = Mesh(P_, grid_faces(2, 5)); m.recompute_normals(); k_ = WHITE if k % 2 else c
        for s in (1, -1): q = m.copy(); q.v = q.v - [0, 0.02 * (s < 0), 0]; up = q.n[:, 1].mean() > 0; q.f = q.f if (up == (s > 0)) else q.f[:, ::-1]; q.n = np.tile([0, float(s), 0.1], (len(q.v), 1)); q.c[:, :3] = k_; q.mat = "objet"; ms.append(z2(q))
        ms.append(Sp(0.32, 0.16, 0.03, x0 + 0.325, 4.16, 0.56, 0, k_, 10, 5))
    ms.append(B(7.8, 0.10, 0.10, 0, 3.72, -0.02, 0, P, 0.03)); return ms


def rampe(w, l, h, c, c2, bois=False):
    """Un tremplin, sa pente douce et ses fleches."""
    t = np.linspace(0, 1, 9); y = h * t ** 1.7; V = np.array([[(x, y[k], -l / 2 + l * t[k]) for k in range(9)] for x in (-w / 2, w / 2)]).reshape(-1, 3); top = Mesh(V, grid_faces(2, 9)); top.recompute_normals(); top = face_haut(top); top.c[:, :3] = c; top.mat = "objet"; ms = [z2(top)]
    for s in (-1, 1):
        ms.append(Tu([(s * w / 2, y[k] + 0.02, -l / 2 + l * t[k]) for k in range(9)], 0.065, 0, c2 if bois else (CYAN if s < 0 else ROSE), 6, glow=0.0 if bois else 1.0))
        Vc = np.array([(s * w / 2, 0, -l / 2 + l * q) for q in t] + [(s * w / 2, y[k], -l / 2 + l * t[k]) for k in range(9)]); m = Mesh(Vc, grid_faces(2, 9)); m.recompute_normals()
        if m.n[:, 0].mean() * s < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = c2; m.mat = "objet"; ms.append(z2(m))
    ms.append(B(w, h, 0.06, 0, 0, l / 2 - 0.03, 0, c2, 0.01))
    if bois:
        for q in np.linspace(0.10, 0.94, 8): ms.append(B(w * 0.98, 0.012, 0.030, 0, np.interp(q, t, y) + 0.004, -l / 2 + l * q, 0, c2, 0.003))
    for q in (0.32, 0.56, 0.80):
        k = np.interp(q, t, y) + 0.035; a = np.degrees(np.arctan(h * 1.7 * q ** 0.7 / l))
        for s in (-1, 1): ms.append(z2(B(w * 0.36, 0.02, 0.22, 0, 0, 0, 0, OR if bois else MIEL, 0.006).transform(T(0, k, -l / 2 + l * q) @ Rx(-a) @ T(s * w * 0.138, 0, -0.19) @ Ry(s * 28)), 0, 0.8))
    return ms


def guirlande(p, q, creux, n, cs):
    """Des fanions tendus entre deux points."""
    p, q = np.array(p, float), np.array(q, float); P = [p + (q - p) * t - [0, creux * 4 * t * (1 - t), 0] for t in np.linspace(0, 1, n + 1)]; ms = [Tu([tuple(x) for x in P], 0.016, 0, DARK, 4)]; d = (q - p) / np.linalg.norm(q - p); a = np.degrees(np.arctan2(-d[2], d[0]))
    for k in range(n):
        m = (P[k] + P[k + 1]) / 2; L = np.linalg.norm(P[k + 1] - P[k]) * 0.82; v = [(-L / 2, 0, 0), (L / 2, 0, 0), (0, -L * 0.95, 0)]; t = Mesh(np.array(v + v, float), np.array([(0, 2, 1), (3, 4, 5)])); t.recompute_normals(); t.c[:, :3] = cs[k % len(cs)]; t.mat = "objet"; ms.append(z2(t.transform(T(*m) @ Ry(a))))
    return ms


def pneus(k, cs):
    """Trois pneus empiles, peints."""
    ms = []
    for j in range(3): ms.append(La([(0.17, 0.0), (0.30, 0.0), (0.36, 0.05), (0.36, 0.17), (0.30, 0.22), (0.17, 0.22)], 0.02 * ((k + j) % 3 - 1), 0.22 * j, 0.02 * ((k * 2 + j) % 3 - 1), 0, cs[(k + j) % len(cs)], 12))
    return ms


# ------------------------------------------------------------------------------------------------ les voitures : au bord de la mer
AUTO_PTS = [(0, -23.5), (20, -23.5), (40, -23), (57, -16), (63, -1), (55, 13), (38, 15), (27, 23), (30, 38), (20, 51), (2, 52), (-11, 42), (-18, 28), (-33, 24), (-48, 33), (-64, 27), (-69, 9), (-59, -6), (-56, -19), (-40, -25), (-20, -23.5)]
GAZON, GAZON2, MER, MER2, PLAGE = H("#8ED06E"), H("#A6DE80"), H("#3FB7D8"), H("#7FDCE8"), H("#FBE7B4")


def palmier(k):
    """Un palmier penche, cinq a sept palmes et trois noix de coco."""
    h = rnd(3.2, 4.4); b = rnd(0.4, 0.9); P = [(0, 0, 0), (b * 0.25, h * 0.4, 0), (b * 0.6, h * 0.75, 0), (b, h, 0)]; ms = [Tu(P, [0.17, 0.13, 0.11, 0.09], 0, H("#A87650"), 7, n=8)]
    for i in range(7):
        a = i * 360 / 7 + k * 20; L = rnd(1.5, 1.9); V, C = [], []
        for j in range(6):
            t = j / 5; w = 0.30 * sin(PI * (0.16 + 0.80 * t)); y = 0.42 * sin(t * 2.2) - 0.95 * t * t
            for s in (-1, 0, 1): V.append((L * t, y - abs(s) * 0.10 * (1 - t * 0.3), s * w)); C.append(mixc(H("#4FA85C"), H("#A8DE74"), np.array([0.25 + 0.65 * t - 0.15 * abs(s)]))[0])
        m = Mesh(np.array(V), grid_faces(6, 3)); m.recompute_normals(); m = face_haut(m); m.c[:, :3] = np.array(C); m.mat = "objet"; q = m.copy(); q.f = q.f[:, ::-1]; q.n = -q.n
        for x in (m, q): ms.append(z2(x.transform(T(b, h, 0) @ Ry(a))))
    for i in range(3): ms.append(Sp(0.11, 0.11, 0.11, b + 0.13 * cos(i * 2.1), h - 0.12, 0.13 * sin(i * 2.1), 0, H("#8A5E40"), 8, 6))
    return ms


def parasol(k):
    c = [ROUGE, BLEU, OR, MENTHE][k % 4]; ms = [Cy(0.045, 0.04, 2.3, 0, 0, 0, 0, WHITE, 7)]; n = 8
    for i in range(n):
        t = np.linspace(i, i + 1, 3) / n * 2 * PI; V = [(np.sin(q) * r, y, np.cos(q) * r) for r, y in ((0.02, 2.62), (0.55, 2.52), (1.05, 2.26), (1.20, 2.10)) for q in t]; m = Mesh(np.array(V), grid_faces(4, 3)); m.recompute_normals(); m = face_haut(m); q_ = m.copy(); q_.f = q_.f[:, ::-1]; q_.n = -q_.n
        for x in (m, q_): x.c[:, :3] = WHITE if i % 2 else c; x.mat = "objet"; ms.append(z2(x))
    ms += [B(0.62, 0.10, 1.35, 1.0, 0.22, 0.2, 0, WHITE, 0.04), B(0.62, 0.55, 0.10, 1.0, 0.26, -0.48, 0, c, 0.04, M=Rx(-24)), B(0.52, 0.22, 1.2, 1.0, 0.0, 0.2, 0, SABLE, 0.03)]; return ms


def phare():
    """Le petit phare qui regarde la course."""
    ms = [La([(0, 0), (1.9, 0), (1.9, 0.5), (1.5, 0.8), (0, 0.8)], 0, 0, 0, 0, STONE, 18)]
    for k in range(6): r0, r1 = 1.25 - 0.10 * k, 1.25 - 0.10 * (k + 1); ms.append(Cy(r0, r1, 1.45, 0, 0.8 + 1.45 * k, 0, 0, WHITE if k % 2 else ROUGE, 20, b=0.01))
    ms += [Cy(1.05, 1.05, 0.16, 0, 9.5, 0, 0, H("#4A5578"), 20), Cy(0.55, 0.55, 1.0, 0, 9.66, 0, 0, H("#FFF3C4"), 14, glow=1.0), La([(0, 1.1), (0.10, 1.05), (0.62, 0.25), (0.78, 0.0), (0, 0.0)], 0, 10.66, 0, 0, ROUGE, 18), Sp(0.12, 0.12, 0.12, 0, 11.82, 0, 0, GOLD, 9, 6)]
    ms.append(Tu([(np.sin(t) * 0.98, 10.05, np.cos(t) * 0.98) for t in np.linspace(0, 2 * PI, 21)], 0.030, 0, WHITE, 5)); [ms.append(Tu([(np.sin(t) * 0.98, 9.62, np.cos(t) * 0.98), (np.sin(t) * 0.98, 10.05, np.cos(t) * 0.98)], 0.020, 0, WHITE, 4)) for t in np.arange(12) * PI / 6]
    return ms


def grand_drapeau(c):
    ms = [Tu([(0, 0, 0), (0, 5.2, 0)], [0.075, 0.045], 0, WHITE, 8), Sp(0.10, 0.10, 0.10, 0, 5.28, 0, 0, GOLD, 9, 6)]
    for i in range(9):
        for j in range(6): ms.append(plat(0.235, 0.235, T(0.17 + 0.235 * i, 3.75 + 0.235 * j + 0.07 * sin(i * 0.8), 0.09 * sin(i * 0.95)) @ Ry(-18 * cos(i * 0.95)), WHITE if (i + j) % 2 else c, True))
    return ms


def bateau_voile(c): return [La([(0, 0), (0.5, 0.05), (0.85, 0.45), (0.80, 0.5), (0, 0.4)], 0, -0.15, 0, 0, WHITE, 14, rx=1.7, rz=0.6), Tu([(0.1, 0.3, 0), (0.1, 3.4, 0)], 0.04, 0, BOIS, 6)] + [z2(m) for m in (_voile([(0.18, 0.55), (1.45, 0.62), (0.18, 3.2)], c), _voile([(0.0, 0.55), (-1.05, 0.62), (0.0, 2.7)], WHITE))]


def _voile(p, c):
    v = [(x, y, 0.10 * (i == 1)) for i, (x, y) in enumerate(p)]; m = Mesh(np.array(v + v, float), np.array([(0, 1, 2), (3, 5, 4)])); m.recompute_normals(); m.c[:, :3] = c; m.mat = "objet"; return m


def horizon_mer():
    """Au loin : la mer d'un cote, des collines vertes de l'autre."""
    ms = []
    for r, h0, a, c0, c1, ph in ((112, 9.0, 5.0, "#7CC98A", "#A9DFA0", 0.4), (140, 17.0, 8.0, "#7FBFC8", "#B9E2DE", 2.0)):
        n = 84; V, C = [], []
        for i in range(n + 1):
            t = i / n * 2 * PI; cote = smoothstep(-0.10, 0.45, -cos(t)); h = max(0.0, (h0 * 0.5 + a * (0.55 + 0.45 * sin(t * 5 + ph)) * (0.7 + 0.3 * sin(t * 11 + ph * 2))) * cote) - 0.4 * (1 - cote)
            for y, c in ((-8, c0), (h * 0.5, c0), (h, c1)): V.append((np.sin(t) * r, y, np.cos(t) * r)); C.append(H(c))
        m = Mesh(np.array(V), grid_faces(n + 1, 3)); m.recompute_normals(); m.c[:, :3] = np.array(C); m.mat = "fond"; e = m.copy(); e.f = e.f[:, ::-1]; e.n = -e.n; ms += [m if np.dot(m.n[n], m.v[n]) < 0 else e]
    # la mer, en eventail, devant (z positif)
    n = 60; V, C = [], []
    for i in range(n + 1):
        t = -PI * 0.62 + i / n * PI * 1.24
        for r, k in ((60, 0.0), (90, 0.35), (230, 1.0)): V.append((np.sin(t) * r, -2.35 - 0.6 * k, np.cos(t) * r + 14)); C.append(mixc(MER2, MER, np.array([k]))[0])
    m = Mesh(np.array(V), grid_faces(n + 1, 3)); m.recompute_normals(); m = face_haut(m); m.c[:, :3] = np.array(C); m.mat = "fond"; return ms + [m]


def spectateurs(C, poses, prob, base):
    """Le public des tribunes : [x, y, z, sorte, couleur, phase], et l'orientation de sa tribune."""
    fans = []
    for x, z, a in poses:
        M = T(x, base(x, z), z) @ Ry(a)
        for i in range(4):
            for j in range(9):
                if rnd() < prob: p = M @ np.array([-3.2 + 0.80 * j + rnd(-0.12, 0.12), 0.46 * (i + 1) + 0.05, -0.92 * i - 0.05, 1.0]); fans.append([round(float(p[0]), 2), round(float(p[1]), 2), round(float(p[2]), 2), int(rnd(0, 3)), int(rnd(0, 6)), round(rnd(), 2), round(float(np.radians(a)), 2)])
    return fans


def finir(nom, C, ms, Q, J):
    for k, v in Q.items(): ms["decor_" + k] = merge(v, "objet"); vertex_ao([ms["decor_" + k]], 8, 1.0, 0.5, ground=None)
    J = dict(pas=C.pas, long=C.long, large=C.W, centre=[[round(float(p[0]), 3), round(float(y), 3), round(float(p[1]), 3)] for p, y in zip(C.P, C.Y)], place=list(C.place), **J)
    st = save_static(os.path.join(OUT, nom + ".glb"), ms); print(nom, st, sum(st.values()), "triangles"); json.dump(J, open(os.path.join(DATA, nom + ".json"), "w"), separators=(",", ":"))


def sur(C, l): return [[round(C.long * f, 1), u] for f, u in l]


def faire_auto():
    semer(61); W = 5.4; place_ = (0.0, -5.0, 9.6)
    C = Circuit(AUTO_PTS, W, place_, lambda x, z: 1.6 * np.exp(-((x - 48) ** 2 / 260 + (z - 2) ** 2 / 300)) + 2.1 * np.exp(-((x + 52) ** 2 / 330 + (z - 20) ** 2 / 300)), 92, 74, lambda x, z: 1.4 * smoothstep(0.70, 1.0, np.hypot(x / 92, (z - 12) / 74)) * smoothstep(20, -20, z) * (1.2 + np.sin(x * 0.10)) - 3.4 * smoothstep(58, 74, z))
    C.cz = 12.0

    def vert(x, y, z, d):
        bande = 0.5 + 0.5 * np.sign(np.sin((x * 0.55 + z * 0.60) * 0.72)); g = mixc(GAZON, GAZON2, bande); g = mixc(g, H("#C8ECA0"), 0.55 * np.exp(-((d - W - 1.2) / 1.1) ** 2)); p = smoothstep(57.5, 61.0, z); g = mixc(g, PLAGE, p); return mixc(g, H("#E9CF92"), smoothstep(-1.6, -2.6, y) * p)
    ms = {"sol": C.sol(2.0, vert), "horizon": horizon_mer(), "piste": C.ruban(np.linspace(-W, W, 9), 0.0), "place": merge(tr(anneaux(9.6, [("#FFFFFF", "#F2F6FB"), ("#BFE0F5", "#A9D2EE"), ("#FFFFFF", "#FFFFFF"), ("#F6D3C4", "#F2C3B0"), ("#FFFFFF", "#FFFFFF"), ("#FFE3A0", "#FFD986")], ROUGE), T(place_[0], 0, place_[1])), "objet")}
    prof = [(0.0, 0.0), (0.12, 0.10), (0.40, 0.15), (0.78, 0.11), (1.0, 0.0)]
    ms["bordures"] = merge([C.bande(s * W, s * (W + 0.62), -0.01, [WHITE, ROUGE if s > 0 else BLEU], 1.6, prof) for s in (-1, 1)] + [Tu([tuple(C.point(i * C.pas, s * (W + 1.02), 0.62)) for i in range(0, len(C.P), 3)] + [tuple(C.point(0, s * (W + 1.02), 0.62))], 0.065, 0, WHITE if s > 0 else H("#DDE8F4"), 5) for s in (-1, 1)] + [B(0.09, 0.66, 0.09, *C.point(q, s * (W + 1.02), -0.04), 0, H("#C6D2E4"), 0.01) for s in (-1, 1) for q in np.arange(0, C.long, 6.0)], "objet")
    Q = {}
    quartier = lambda x, z: ("o" if x < -20 else ("e" if x > 24 else "m")) + ("n" if z < 2 else "s")

    def pose(m_, x, z, a=0.0, y=None): Q.setdefault(quartier(x, z), []).extend(tr(m_, T(x, C.haut(x, z) if y is None else y, z) @ Ry(a)))
    TR = [(-20.0, -31.8, 0.0), (-10.0, -31.8, 0.0), (0.0, -31.8, 0.0), (10.0, -31.8, 0.0), (20.0, -31.8, 0.0), (44.0, 33.0, 205.0), (-38.0, 8.0, 20.0)]
    for k, (x, z, a) in enumerate(TR): pose(gradins([ROUGE, BLEU, OR, BLEU, ROUGE, MENTHE, CORAIL][k]), x, z, a)
    fans = spectateurs(C, TR, 0.80, C.haut); pris = [(x, z, 7.0) for x, z, a in TR] + [(place_[0], place_[1], 13.0)]
    pose(phare(), 47.0, 52.0); pris.append((47.0, 52.0, 5.0))
    for x, z in ((-13.5, -14.6), (13.5, -14.6), (36.0, -9.5), (-42.0, -11.5), (9.0, 38.0), (-30.0, 45.0)): pose(grand_drapeau(INK if x < 30 else ROUGE), x, z, rnd(-20, 20)); pris.append((x, z, 3.0))
    n = 0
    for k in range(900):
        if n >= 46: break
        x, z = rnd(-84, 84), rnd(-54, 66)
        if not C.libre(x, z, 3.2) or any(np.hypot(x - a, z - b) < r for a, b, r in pris): continue
        pris.append((x, z, 4.4)); q = z > 44 or rnd() < 0.40; pose(palmier(n) if q else AP.arbre(3), x, z, rnd(0, 360)); n += 1
    for k in range(9):
        x = -66 + 15.5 * k; z = 64.5 + 1.5 * sin(k * 2.0); pose(parasol(k), x, z, rnd(-30, 30))
    # des murs de pneus a la sortie des virages
    for f0, s, m in ((0.105, -1, 9), (0.20, -1, 9), (0.300, 1, 6), (0.395, -1, 9), (0.505, 1, 6), (0.62, -1, 8), (0.735, -1, 9), (0.865, -1, 8)):
        for j in range(m): p = C.point(C.long * f0 + (j - m / 2) * 0.86, s * (W + 1.75)); pose(pneus(j, [WHITE, ROUGE] if j % 2 else [ROUGE, WHITE]), p[0], p[2], 0, p[1] - 0.05)
    # les fanions au-dessus de la ligne droite, et de grandes arches de ballons
    for q in (0.035, 0.955):
        a, b = C.point(C.long * q, -(W + 1.3), 5.0), C.point(C.long * q, W + 1.3, 5.0)
        for p in (a, b): Q.setdefault(quartier(p[0], p[2]), []).append(Tu([(p[0], p[1] - 5.1, p[2]), tuple(p)], 0.06, 0, WHITE, 6))
        Q.setdefault(quartier(a[0], a[2]), []).extend(guirlande(a, b, 0.9, 22, [ROUGE, WHITE, BLEU, OR]))
    for q, c1, c2 in ((0.265, ROUGE, WHITE), (0.56, BLEU, OR), (0.80, MENTHE, WHITE)):
        s0 = C.long * q
        for i in range(25): t = PI * i / 24; p = C.point(s0, -cos(t) * (W + 1.5), sin(t) * 5.6 + 0.2); Q.setdefault(quartier(p[0], p[2]), []).append(Sp(0.44, 0.48, 0.44, *p, 0, c1 if i % 2 else c2, 9, 6))
    for k in range(200):
        x, z = rnd(-70, 70), rnd(-40, 56)
        if not C.libre(x, z, 2.0) or np.hypot(x - place_[0], z - place_[1]) < 10.4: continue
        c = [WHITE, OR, ROSE, H("#C9E6FF")][k % 4]; y = C.haut(x, z) + 0.10
        for a in (0, 60, 120): Q.setdefault(quartier(x, z), []).append(plat(0.26, 0.10, T(x, y, z) @ Ry(a) @ Rx(-62), c, True))
    # la haie autour de la place
    for a0, a1 in ((0.50, 1.35), (1.75, 2.62), (3.66, 4.53), (4.93, 5.78)):
        m = int((a1 - a0) * 10.4 / 0.75)
        for k in range(m + 1): a = a0 + (a1 - a0) * k / m; Q.setdefault("mn", []).append(boule(place_[0] + np.sin(a) * 10.35, 0.30, place_[1] + np.cos(a) * 10.35, 0.46, "#5FB79A", "#B4EBC4", 9, 6))
    ms["accueil"] = finish(comptoir(profil_auto())); ms["echoppe"] = finish(garage(profil_auto())); ms["podium"] = finish(podium()); ms["depart"] = finish(portique(W, H("#33406B"), H("#A9C4E6"))); ms["rampe"] = finish(rampe(4.2, 4.4, 0.72, H("#4A6FC0"), H("#33406B"))); ms["cone"] = finish(AP.cone()); ms["etoile_bonus"] = finish(etoile_bonus()); ms["montgolfiere"] = finish(montgolfiere()); ms["feu"] = finish(feu()); ms["voilier"] = finish(bateau_voile(ROUGE))
    finir("circuit_auto", C, ms, Q, dict(fans=fans, elans=sur(C, ((0.045, 2.4), (0.155, -2.6), (0.245, 2.2), (0.350, -2.4), (0.455, 2.4), (0.560, 0.0), (0.665, -2.5), (0.775, 2.5), (0.905, -2.0))), rampes=sur(C, ((0.590, 0.0), (0.952, 2.4))),
          plots=sur(C, ((0.118, 3.4), (0.124, 1.2), (0.285, -3.6), (0.291, -1.0), (0.420, 3.4), (0.426, 0.6), (0.520, -3.4), (0.700, 3.6), (0.706, 1.4), (0.835, -3.4), (0.841, -1.0))), huiles=sur(C, ((0.180, 1.4), (0.320, 0.6), (0.480, -1.6), (0.640, 2.0), (0.810, 0.4))),
          etoiles=sur(C, ((0.070, -3.0), (0.076, -3.0), (0.082, -3.0), (0.140, 3.6), (0.146, 3.6), (0.215, 0.0), (0.221, 0.0), (0.270, 3.6), (0.335, -3.8), (0.341, -3.8), (0.385, 3.6), (0.440, 0.0), (0.446, 0.0), (0.500, 3.6), (0.575, -3.4), (0.581, -3.4), (0.625, 0.0), (0.685, -3.6), (0.691, -3.6), (0.750, 0.0), (0.756, 0.0), (0.795, -3.6), (0.870, 3.4), (0.876, 3.4), (0.930, 0.0), (0.936, 0.0)))))


# ------------------------------------------------------------------------------------------------ les motos : le canyon dore
MOTO_PTS = [(0, -22), (17, -22), (33, -20), (45, -10), (43, 4), (30, 11), (25, 24), (34, 36), (25, 47), (8, 46), (-3, 34), (-15, 25), (-30, 30), (-45, 23), (-48, 7), (-37, -4), (-39, -16), (-22, -22)]
OCRE, OCRE2, ROC, ROC2, ROC3 = H("#EDB06A"), H("#E39A56"), H("#D9794A"), H("#E9A063"), H("#B85B3E")


def mesa(r, h, k):
    """Une tour de roche, en couches de couleurs, un peu plus large en bas."""
    n = 11; ms = []; pr = [(1.0, 0.0), (0.97, 0.16), (0.86, 0.20), (0.84, 0.40), (0.76, 0.44), (0.78, 0.62), (0.70, 0.66), (0.71, 0.90), (0.62, 1.0)]; V, C = [], []; cs = [ROC3, ROC, ROC2, ROC, ROC2, H("#F2BC80"), ROC, ROC2, H("#F6CE92")]
    for j, (q, y) in enumerate(pr):
        for i in range(n + 1): a = i / n * 2 * PI; u = 1 + 0.16 * sin(a * 3 + k * 1.7) + 0.07 * sin(a * 7 + k + j * 0.4); V.append((np.sin(a) * r * q * u, y * h, np.cos(a) * r * q * u)); C.append(cs[j])
    V.append((0, h * 1.01, 0)); C.append(H("#F8D8A0")); b = (len(pr) - 1) * (n + 1); F_ = grid_faces(len(pr), n + 1).tolist() + [(b + i, b + i + 1, len(V) - 1) for i in range(n)]; m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
    if np.sum(m.n[: b, [0, 2]] * m.v[: b, [0, 2]], 1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    d = m.f[-n:]; bas = np.cross(m.v[d[:, 1]] - m.v[d[:, 0]], m.v[d[:, 2]] - m.v[d[:, 0]])[:, 1] < 0; d[bas] = d[bas][:, ::-1]; m.f[-n:] = d; m.c[:, :3] = np.array(C); m.mat = "objet"; m.recompute_normals(); return [z2(m)]


def cactus(k):
    """Un cactus tout rond, avec une fleur sur la tete."""
    v = H(["#6FB56A", "#5FA874", "#86C26A"][k % 3]); h = rnd(0.9, 1.7); ms = [La([(0, 0), (0.24, 0.02), (0.30, 0.3 * h), (0.29, 0.75 * h), (0.18, 0.95 * h), (0, h)], 0, 0, 0, 0, v, 10)]
    for s in ((1, -1) if k % 2 else (1,)): y = h * rnd(0.35, 0.55); ms.append(Tu([(s * 0.22, y, 0), (s * 0.52, y + 0.04, 0), (s * 0.55, y + 0.42, 0)], [0.13, 0.14, 0.10], 0, v, 7, n=6)); ms.append(Sp(0.10, 0.10, 0.10, s * 0.55, y + 0.43, 0, 0, v, 7, 5))
    c = [ROSE, OR, CORAIL][k % 3]
    for i in range(5): ms.append(Sp(0.075, 0.03, 0.05, 0.09 * cos(i * 1.257), h + 0.02, 0.09 * sin(i * 1.257), 0, c, 6, 4))
    ms.append(Sp(0.05, 0.05, 0.05, 0, h + 0.05, 0, 0, OR if c is not OR else WHITE, 7, 5)); return ms


def botte(): return [B(1.30, 0.52, 0.62, 0, 0, 0, 0, PAILLE, 0.08, 2)] + [B(0.05, 0.545, 0.645, x, -0.01, 0, 0, H("#C98A4A"), 0.02) for x in (-0.36, 0.36)]


def tonneau(c): return [La([(0, 0), (0.28, 0), (0.33, 0.18), (0.35, 0.42), (0.33, 0.66), (0.28, 0.84), (0, 0.84)], 0, 0, 0, 0, c, 12)] + [La([(0.335, y), (0.362, y + 0.01), (0.362, y + 0.07), (0.335, y + 0.08)], 0, 0, 0, 0, METAL, 12) for y in (0.20, 0.56)]


def arche_roche(C, s0, k):
    """Une arche de pierre au-dessus de la piste : on passe dessous a toute vitesse."""
    n = 17; ms = []; W = C.W + 2.3
    for i in range(n):
        t = PI * i / (n - 1); p = C.point(s0, -cos(t) * W, sin(t) * 6.2 - 0.3); r = 1.35 + 0.35 * abs(cos(t)) + 0.16 * sin(i * 2.3 + k); m = ellipsoid((r, r * 0.86, r), (0, 0, 0), 9, 7, "objet", (1, 1, 1)); m.v = m.v * (1 + 0.10 * np.sin(m.v[:, [0]] * 5 + k) * np.cos(m.v[:, [2]] * 4 + i)); m.recompute_normals(); y = m.v[:, 1] + p[1]; m.c[:, :3] = mixc(ROC3, H("#F2BC80"), np.clip(0.30 + 0.5 * np.sin(y * 2.2 + 0.4 * sin(i)) * 0.5 + 0.35 * m.n[:, 1] + 0.25, 0, 1)); ms.append(z2(m.translate(*p)))
    return ms


def tour_bois(k):
    """Une tour de guet en rondins, avec un petit toit et une lanterne."""
    ms = [Cy(0.09, 0.07, 3.4, s * 0.62, 0, t * 0.62, 0, BOIS2, 7) for s in (-1, 1) for t in (-1, 1)] + [B(1.7, 0.12, 1.7, 0, 2.2, 0, 0, BOIS, 0.02), B(1.7, 0.10, 0.08, 0, 2.75, 0.80, 0, BOIS, 0.02), B(1.7, 0.10, 0.08, 0, 2.75, -0.80, 0, BOIS, 0.02), B(0.08, 0.10, 1.7, 0.80, 2.75, 0, 0, BOIS, 0.02), B(0.08, 0.10, 1.7, -0.80, 2.75, 0, 0, BOIS, 0.02), La([(0, 0.95), (0.12, 0.85), (1.32, 0.05), (1.36, 0.0), (0, 0.0)], 0, 3.4, 0, 0, [ROUGE, H("#3FA38E"), OR][k % 3], 4, M=Ry(45)), Sp(0.15, 0.18, 0.15, 0, 2.95, 0, 0, H("#FFE9A8"), 10, 7, glow=1.0)]
    for z in (-0.62, 0.62): ms += [Tu([(-0.62, 0.1, z), (0.62, 2.1, z)], 0.045, 0, BOIS, 5), Tu([(0.62, 0.1, z), (-0.62, 2.1, z)], 0.045, 0, BOIS, 5)]
    return ms


def horizon_canyon():
    """Trois rangs de falaises en couches, de plus en plus claires."""
    ms = []
    for r, h0, a, cs, ph in ((86, 11.0, 5.0, ("#C46A44", "#DB8250", "#EDA668"), 0.3), (108, 17.0, 7.0, ("#D98A62", "#E8A67A", "#F4C592"), 1.9), (134, 25.0, 8.0, ("#E9B08E", "#F2C6A2", "#FADDB8"), 3.3)):
        n = 90; V, C = [], []
        for i in range(n + 1):
            t = i / n * 2 * PI; q = np.floor((0.5 + 0.5 * sin(t * 4 + ph)) * 3.2 + (0.5 + 0.5 * sin(t * 9 + ph * 2)) * 1.5) / 4.7; h = h0 * 0.55 + a * 1.35 * q
            for y, c in ((-6, cs[0]), (h * 0.42, cs[0]), (h * 0.44, cs[1]), (h * 0.76, cs[1]), (h * 0.78, cs[2]), (h, cs[2])): V.append((np.sin(t) * r, y, np.cos(t) * r)); C.append(H(c))
        m = Mesh(np.array(V), grid_faces(n + 1, 6)); m.recompute_normals(); m.c[:, :3] = np.array(C); m.mat = "fond"; e = m.copy(); e.f = e.f[:, ::-1]; e.n = -e.n; ms += [m if np.dot(m.n[n], m.v[n]) < 0 else e]
    return ms


def faire_moto():
    semer(71); W = 4.3; place_ = (0.0, -5.6, 9.6)
    rel = lambda x, z: 2.6 * np.exp(-((x - 33) ** 2 / 170 + (z - 20) ** 2 / 190)) + 3.0 * np.exp(-((x + 34) ** 2 / 210 + (z - 22) ** 2 / 170)) + 1.5 * np.exp(-((x - 6) ** 2 / 120 + (z - 44) ** 2 / 90))
    C = Circuit(MOTO_PTS, W, place_, rel, 72, 64, lambda x, z: 5.2 * smoothstep(0.66, 1.0, np.hypot(x / 72, (z - 10) / 64)) * (0.7 + 0.3 * np.sin(x * 0.13) * np.cos(z * 0.11)))
    C.cz = 10.0

    def terre(x, y, z, d):
        v = 0.5 + 0.5 * np.sin(x * 0.21 + 1.3 * np.sin(z * 0.13)) * np.cos(z * 0.17 + np.sin(x * 0.09)); g = mixc(OCRE, OCRE2, v); g = mixc(g, H("#F7D08C"), 0.55 * np.exp(-((d - W - 1.0) / 1.2) ** 2)); g = mixc(g, H("#A9B25E"), 0.42 * smoothstep(0.62, 0.92, 0.5 + 0.5 * np.sin(x * 0.33) * np.sin(z * 0.29 + 1.0)) * smoothstep(W + 2.0, W + 6.0, d)); return mixc(g, ROC, smoothstep(2.2, 5.2, y))
    ms = {"sol": C.sol(1.7, terre), "horizon": horizon_canyon(), "piste": C.ruban(np.linspace(-W, W, 9), 0.0), "place": merge(tr(anneaux(9.6, [("#F6E2BC", "#EFD3A2"), ("#E8B98A", "#DFA873"), ("#F6E2BC", "#F6E2BC"), ("#F2CFA0", "#EBC08A"), ("#F6E2BC", "#F6E2BC"), ("#FFE3A0", "#FFD986")], H("#D9663F")), T(place_[0], 0, place_[1])), "objet")}
    # un muret de rondins le long de la piste
    prof = [(0.0, 0.0), (0.06, 0.17), (0.30, 0.27), (0.70, 0.26), (0.94, 0.16), (1.0, 0.0)]
    ms["bordures"] = merge([C.bande(s * W, s * (W + 0.42), -0.02, [BOIS, H("#C4905E"), BOIS2], 2.4, prof) for s in (-1, 1)] + [Cy(0.10, 0.09, 0.62, *C.point(q, s * (W + 0.46), -0.10), 0, BOIS2, 7) for s in (-1, 1) for q in np.arange(0, C.long, 4.8)], "objet")
    Q = {}
    quartier = lambda x, z: ("o" if x < 0 else "e") + ("n" if z < 0 else ("m" if z < 28 else "s"))

    def pose(m_, x, z, a=0.0, y=None): Q.setdefault(quartier(x, z), []).extend(tr(m_, T(x, C.haut(x, z) if y is None else y, z) @ Ry(a)))
    TR = [(-13.0, -28.6, 0.0), (-3.5, -28.6, 0.0), (6.0, -28.6, 0.0), (15.5, -28.6, 0.0), (8.0, 28.0, 190.0)]
    for k, (x, z, a) in enumerate(TR): pose(gradins([CORAIL, OR, H("#3FA38E"), CORAIL, OR][k], True), x, z, a)
    fans = spectateurs(C, TR, 0.80, C.haut); pris = [(x, z, 7.0) for x, z, a in TR] + [(place_[0], place_[1], 13.0)]
    for k, (x, z) in enumerate(((22.0, -9.0), (-21.0, -8.5), (52.0, 20.0), (-56.0, -10.0), (-5.0, 12.0), (16.0, 60.0))): pose(tour_bois(k), x, z, rnd(0, 90)); pris.append((x, z, 3.0))
    n = 0
    for k in range(1200):
        if n >= 26: break
        x, z = rnd(-66, 66), rnd(-50, 70); r = rnd(1.4, 4.2)
        if not C.libre(x, z, r + 1.6) or any(np.hypot(x - a, z - b) < q + r for a, b, q in pris): continue
        pris.append((x, z, r + 0.6)); pose(mesa(r, r * rnd(1.3, 2.6), n), x, z, rnd(0, 360), C.haut(x, z) - 0.4); n += 1
    n = 0
    for k in range(900):
        if n >= 44: break
        x, z = rnd(-58, 58), rnd(-40, 62)
        if not C.libre(x, z, 1.6) or any(np.hypot(x - a, z - b) < q for a, b, q in pris): continue
        pris.append((x, z, 1.8)); pose(cactus(n), x, z, rnd(0, 360)); n += 1
    for f0, s, m in ((0.12, -1, 7), (0.205, -1, 6), (0.335, -1, 6), (0.45, -1, 7), (0.60, 1, 5), (0.70, -1, 7), (0.80, 1, 5), (0.875, -1, 6)):
        for j in range(m):
            q = C.long * f0 + (j - m / 2) * 1.45; p = C.point(q, s * (W + 1.25)); pose(botte(), p[0], p[2], C.cap(q) + 90, p[1] - 0.05)
            if j % 3 == 1: pose(botte(), p[0], p[2], C.cap(q) + 90 + 8, p[1] + 0.46)
    for k in range(14):
        q = C.long * (k + 0.5) / 14; s = 1 if k % 2 else -1; p = C.point(q, s * (W + 2.2)); 
        if np.hypot(p[0] - place_[0], p[2] - place_[1]) > 11 and not (abs(p[0]) < 22 and p[2] < -24): pose(tonneau([ROUGE, H("#3FA38E"), OR][k % 3]), p[0], p[2], 0)
    for k, q in enumerate((0.265, 0.545, 0.765)): p = C.point(C.long * q, 0); Q.setdefault(quartier(p[0], p[2]), []).extend(arche_roche(C, C.long * q, k))
    for q in (0.045, 0.94):
        a, b = C.point(C.long * q, -(W + 1.1), 4.4), C.point(C.long * q, W + 1.1, 4.4)
        for p in (a, b): Q.setdefault(quartier(p[0], p[2]), []).append(Tu([(p[0], p[1] - 4.5, p[2]), tuple(p)], 0.08, 0, BOIS2, 6))
        Q.setdefault(quartier(a[0], a[2]), []).extend(guirlande(a, b, 0.7, 18, [CORAIL, WHITE, H("#3FA38E"), OR]))
    for a0, a1 in ((0.50, 1.35), (1.75, 2.62), (3.66, 4.53), (4.93, 5.78)):
        m = int((a1 - a0) * 10.3 / 1.5)
        for k in range(m + 1): a = a0 + (a1 - a0) * k / m; Q.setdefault("en" if np.sin(a) > 0 else "on", []).extend(tr(botte(), T(place_[0] + np.sin(a) * 10.35, -0.02, place_[1] + np.cos(a) * 10.35) @ Ry(np.degrees(a))))
    ms["accueil"] = finish(comptoir(profil_moto(1.25), True)); ms["echoppe"] = finish(garage(profil_moto(1.25), True)); ms["podium"] = finish(podium()); ms["depart"] = finish(portique(W, H("#7A4A34"), H("#D9A066"), True)); ms["rampe"] = finish(rampe(3.2, 4.0, 1.05, H("#C98F58"), BOIS2, True)); ms["cone"] = finish(tr(tonneau(ROUGE), S(0.72))); ms["etoile_bonus"] = finish(etoile_bonus()); ms["montgolfiere"] = finish(montgolfiere()); ms["feu"] = finish(feu())
    finir("circuit_moto", C, ms, Q, dict(fans=fans, elans=sur(C, ((0.060, -1.8), (0.230, 1.8), (0.375, -1.6), (0.500, 1.6), (0.655, -1.8), (0.845, 1.8))), rampes=sur(C, ((0.030, 0.0), (0.180, 0.0), (0.300, 1.2), (0.415, 0.0), (0.575, 0.0), (0.735, -1.2), (0.905, 0.0))),
          plots=sur(C, ((0.105, 2.6), (0.112, 0.2), (0.260, -2.6), (0.345, 2.6), (0.351, 0.4), (0.470, -2.6), (0.625, 2.6), (0.631, 0.0), (0.690, -2.6), (0.800, 2.6), (0.806, 0.4))), huiles=[],
          etoiles=sur(C, ((0.040, 0.0), (0.046, 0.0), (0.085, -2.6), (0.092, -2.6), (0.140, 2.8), (0.192, 0.0), (0.198, 0.0), (0.245, 2.8), (0.312, 1.2), (0.318, 1.2), (0.390, -2.8), (0.428, 0.0), (0.434, 0.0), (0.520, 2.8), (0.588, 0.0), (0.594, 0.0), (0.645, -2.8), (0.748, -1.2), (0.754, -1.2), (0.825, -2.8), (0.870, 2.8), (0.918, 0.0), (0.924, 0.0)))))


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["auto", "moto"]
    if "auto" in quoi: faire_auto()
    if "moto" in quoi: faire_moto()
