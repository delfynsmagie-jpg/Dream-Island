"""La mer autour de l'ile : six ilots, et tout ce que l'on y croise avec le petit bateau.

python3 tools/art/mer.py            tout refaire
python3 tools/art/mer.py relief     les ilots dans le relief de l'ile (data/ile_*.bin, ile_sol.glb, ile_sols.png, ile_eau.png)
python3 tools/art/mer.py decor      le bateau, le phare, l'epave, la tortue, les macareux (assets/models/mer.glb, data/mer.json)

Les ilots sont de la vraie terre : on y marche, on y peche, l'herbe et la neige y poussent toutes seules. L'ile elle-meme n'y perd
pas un grain de sable : le relief d'origine est recalcule, agrandi (island.grandir, puis island.etendre dans un cadre plus large), et complete la ou il n'y avait que le large.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import island as I  # noqa: E402
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, tr, semer, rnd, H, WHITE, CREAM, GOLD, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, LEAF, CORAIL, CIEL, MIEL, DARK, INK, PI  # noqa: E402,F401

ROOT = I.ROOT
ss = smoothstep
#  id: x, z, rayon a fleur d'eau, hauteur du dessus, graine du contour, nom, une phrase
ILOTS = {
    "palmiers": dict(x=-57.0, z=62.0, r=7.4, haut=1.05, g=3, nom="L'Îlot aux Palmiers", mot="Trois palmiers, du sable, et personne pour dire quelle heure il est."),
    "phare": dict(x=58.0, z=61.0, r=7.0, haut=1.85, g=11, nom="Le Rocher du Phare", mot="Un vieux phare, éteint depuis longtemps. Il a l'air d'attendre quelqu'un."),
    "tortue": dict(x=66.0, z=-94.0, r=7.4, haut=2.25, g=7, nom="L'Îlot qui respire", mot="Le sol est tiède. On jurerait qu'il vient de soupirer."),
    "epave": dict(x=-66.0, z=-93.0, r=7.6, haut=0.98, g=19, nom="La Crique de l'Épave", mot="Un bateau s'est posé là un jour. Il n'est jamais reparti."),
    "macareux": dict(x=2.0, z=-98.5, r=7.0, haut=1.95, g=5, nom="Le Rocher aux Macareux", mot="Ils sont cinq. Ils font semblant de ne pas t'avoir vu."),
    "enigmes": dict(x=6.0, z=68.0, r=8.2, haut=1.10, g=13, nom="L'Îlot aux Énigmes", mot="Une seule maison, et une fumée en forme de point d'interrogation."),
}


def rivage(c, X, Z):
    """Distance au bord de l'eau, positive vers l'interieur."""
    a = np.arctan2(Z - c["z"], X - c["x"]); g = c["g"]
    r = c["r"] * (1 + 0.085 * np.sin(2 * a + g) + 0.060 * np.sin(3 * a + 1.7 * g) + 0.030 * np.sin(5 * a + 0.6 * g))
    return r - np.hypot(X - c["x"], Z - c["z"])


def dome(c, e):
    """Le dos de la tortue : bien rond, et assez doux pour y grimper."""
    q = np.clip(e / c["r"], 0, 1); return 0.30 + (c["haut"] - 0.30) * np.sin(q * PI / 2) ** 1.15


def ajoute(g):
    """Complete le relief de l'ile avec les ilots. Ailleurs, rien ne change, au bit pres."""
    X, Z = I.X, I.Z; H0 = g["H"].copy(); H = g["H"].copy(); d = g["d"].copy(); sand, rock, pd, tone = (g[k].copy() for k in ("sand", "rock", "pd", "tone")); zones = g["zones"].copy(); pris = np.zeros_like(H, bool)
    for k, c in ILOTS.items():
        e = rivage(c, X, Z); ici = e > -7.0
        assert H0[e > -9.0].max() < -2.0, "l'ilot %s touche l'ile" % k
        base = np.interp(e, [-7.0, -3.6, -1.5, 0.0, 1.5, 3.0], [-3.4, -2.2, -0.80, 0.0, 0.32, 0.66]); top = c["haut"]
        if k in ("palmiers", "epave", "enigmes"): h = base + (top - 0.66) * ss(2.6, 5.4, e) + 0.05 * I.vnoise(c["g"], 5, 2) * ss(2, 4, e)
        elif k == "tortue": h = np.where(e > 0, np.maximum(base * (e < 3), 0) * (1 - ss(0.0, 2.6, e)) + ss(0.0, 2.6, e) * dome(c, e), base)
        else: h = base + (top - 0.66) * ss(1.5, 5.2, e) + 0.10 * I.vnoise(c["g"], 4, 2) * ss(2.4, 4.4, e)
        H = np.where(ici, np.maximum(H, h), H); d = np.where(ici, np.maximum(d, np.where(e > -7.0, e, -99)), d); pris |= ici
        if k == "tortue": s = 1.15 - e
        else: s = {"palmiers": 4.1, "epave": 5.0, "enigmes": 2.6}.get(k, 2.3) - e + 0.5 * I.vnoise(c["g"] + 40, 3, 2)
        sand = np.where(ici, s, sand); pd = np.where(ici, 9.0, pd)
        # une bande de roche au pied du phare et chez les macareux
        ro = -3.0 + 0 * e
        if k in ("phare", "macareux"): ro = 1.3 - np.abs(e - 2.9) * 1.5 + 1.1 * I.vnoise(c["g"] + 80, 3, 2)
        rock = np.where(ici, ro, rock); tone = np.where(ici, np.clip(tone + {"tortue": -0.25, "palmiers": 0.15}.get(k, 0.0), 0, 1), tone)
    from scipy import ndimage as ndi
    lisse = ndi.gaussian_filter(H, 0.7); H = np.where(pris, lisse, H); H = np.where(pris | (H0 > -3.0), H, H0)
    gy, gx = np.gradient(H, I.STEP); slope = np.hypot(gx, gy)
    zones[pris] = 0; zones[pris & (sand > 0)] = 1; zones[pris & (rock > 0)] = 3; zones[pris & (H < -0.02)] = 4
    loin = ~pris; assert (H[loin] == H0[loin]).all()
    for k, c in ILOTS.items(): q = rivage(c, X, Z) > -0.4; print("%s : pente %.2f, sommet %.2f" % (k, slope[q].max(), H[q].max())); assert slope[q].max() < 0.92, k
    out = dict(g); out.update(H=H, d=d, sand=sand, rock=rock, pd=pd, tone=tone, zones=zones, slope=slope, pris=pris); return out


def relief():
    g = I.etendre(I.cadrer(I.grandir(I.build()))); G = ajoute(g); G["H"].astype("<f4").tofile(os.path.join(ROOT, "data/ile_relief.bin")); G["zones"].tofile(os.path.join(ROOT, "data/ile_zones.bin"))
    I.save_textures(G); I.save_water(dict(G, d=np.where(G["pris"], np.minimum(G["d"], 6.0), g["d"])))
    # le sol : les dalles de l'ile, telles quelles, puis une dalle par ilot
    dalles = I.dalles(g, 56000); plus = I.dalles(dict(G, d=np.where(G["pris"], 0.0, -99.0)), 7000, big=1.6)
    for i, m in enumerate(plus.values()): dalles["ilot_%d" % i] = m
    st = save_static(os.path.join(ROOT, "assets/models/ile_sol.glb"), dalles); print("sol :", sum(st.values()), "triangles, dont ilots", sum(v for k, v in st.items() if k.startswith("ilot")))
    return G


# ------------------------------------------------------------------------------------------------ le petit bateau
LONG, LARGE = 1.42, 0.66                # demi-longueur, demi-largeur


def coque():
    """Un canot tout rond, l'avant releve. Origine : le milieu, a la ligne de flottaison ; l'avant vers +z."""
    n, k = 25, 21; ms = []
    def larg(t): return LARGE * np.sqrt(max(1 - abs((t + 0.06) / 1.06) ** (2.3 if t > 0 else 4.2), 0.0)) * (1 if t > 0 else 0.98) + 0.008
    def haut(t): return 0.235 + 0.20 * max(t, 0) ** 2.2 + 0.035 * max(-t, 0) ** 2
    def bas(t): return -0.245 + 0.30 * max(t, 0) ** 3.2 + 0.03 * max(-t, 0) ** 3
    def rang(t, e=0.0, fond=0.0):
        w, h, b = max(larg(t) - e, 0.004), haut(t), bas(t) + fond; out = []
        for j in range(k):
            a = j / (k - 1) * 2 - 1; s = np.sign(a); q = abs(a); x = w * min(1.0, 1.10 * q ** 0.62) * (0.80 + 0.20 * q); y = b + (h - b) * q ** 2.0; out.append((s * x, y, t * LONG))
        return out
    T_ = [-1.0 + 2.0 * (i / (n - 1)) for i in range(n)]
    for e, fond, dedans in ((0.0, 0.0, False), (0.055, 0.075, True)):
        V = [p for t in T_ for p in rang(t, e, fond)]; m = Mesh(np.array(V), grid_faces(n, k)); m.recompute_normals()
        if (m.n[k // 2 + k * (n // 2)][1] > 0) != dedans: m.f = m.f[:, ::-1]; m.n = -m.n
        y = m.v[:, 1]; bord = np.array([haut(z / LONG) for z in m.v[:, 2]])
        if dedans: m.c[:, :3] = H("#F3DDB4"); ms.append(z2(m))
        else:
            # la coque se partage : couleur, bande claire, puis un lisere
            rang_ = np.abs((m.f % k) / (k - 1) * 2 - 1).mean(1)                              # de la quille (0) au plat-bord (1), rang par rang
            for lo, hi, zone in ((-1, 0.70, 1), (0.70, 0.90, 2), (0.90, 9, 1)):
                sel = (rang_ >= lo) & (rang_ < hi)
                if sel.any(): u, inv = np.unique(m.f[sel], return_inverse=True); p = Mesh(m.v[u], inv.reshape(-1, 3), m.n[u]); p.c[:, :3] = 1.0; ms.append(z2(p, zone))
        if not dedans:                                                                # le tableau arriere ferme la coque
            R_ = rang(-1.0); c = (0, -0.02, -LONG); V = [c] + R_ + [(x, y_, -LONG + 0.055) for x, y_, _ in R_] + [(0, -0.02, -LONG + 0.055)]; f = []
            for j in range(k - 1): f += [(0, j + 1, j + 2), (2 * k + 1, k + j + 2, k + j + 1)]
            m = Mesh(np.array(V), np.array(f)); m.recompute_normals(); m.c[:, :3] = 1.0; ms.append(z2(m, 1))
            m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; ms.append(z2(m2, 1))
    # le plat-bord de bois
    bord = [(s * (larg(t) - 0.018), haut(t) + 0.012, t * LONG) for s, seq in ((1, np.linspace(-1, 0.997, 26)), (-1, np.linspace(0.997, -1, 26)[1:])) for t in seq]
    ms.append(Tu(bord + [bord[0]], 0.034, 0, WOOD, 8)); ms.append(Tu([(0, haut(1) + 0.03, LONG - 0.02), (0, 0.10, LONG + 0.035), (0, -0.10, LONG - 0.10)], 0.030, 0, WOOD_D, 7))
    return ms, larg, haut


def cale():
    """Le couvercle invisible de la coque, juste sous le plat-bord : il empeche la mer de se dessiner a l'interieur (shaders/masque_eau)."""
    _, larg, haut = coque(); V, F_ = [], []; T_ = np.linspace(-0.995, 0.985, 27)
    for t in T_: w = max(larg(t) - 0.030, 0.006); V += [(-w, haut(t) - 0.012, t * LONG), (w, haut(t) - 0.012, t * LONG)]
    for i in range(len(T_) - 1): F_ += [(2 * i, 2 * i + 2, 2 * i + 1), (2 * i + 1, 2 * i + 2, 2 * i + 3)]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals(); m.c[:, :3] = 1.0; return [z2(m)]


def bateau():
    ms, larg, haut = coque(); semer(5)
    # le plancher et les deux bancs
    for i in range(5): z = -0.78 + 0.36 * i; ms.append(B(2 * (larg(z / LONG) - 0.17), 0.022, 0.30, 0, -0.105, z, 0, WOOD_L if i % 2 else WOOD, 0.008))
    for z, w in ((-0.62, 0.30), (0.42, 0.26)): ms += [B(2 * (larg(z / LONG) - 0.045), 0.040, w, 0, 0.105, z, 0, WOOD_L, 0.014, 2), B(0.10, 0.20, w * 0.7, 0, -0.095, z, 0, WOOD_D, 0.02)]
    ms += [B(0.46, 0.055, 0.28, 0, 0.143, -0.62, 3, None, 0.026, 2)]                                    # un coussin
    # le petit moteur, sa barre
    ms += [B(0.23, 0.21, 0.27, 0, 0.30, -LONG - 0.10, 3, None, 0.075, 3), B(0.20, 0.055, 0.24, 0, 0.485, -LONG - 0.10, 0, WHITE, 0.026, 2), Cy(0.045, 0.040, 0.42, 0, -0.10, -LONG - 0.12, 0, H("#8F8CA6"), 10), B(0.085, 0.10, 0.17, 0, -0.17, -LONG - 0.13, 0, H("#6F6C8A"), 0.03, 2)]
    for a in range(3): ms.append(Sp(0.030, 0.075, 0.012, np.sin(a * 2 * PI / 3) * 0.07, -0.13 + np.cos(a * 2 * PI / 3) * 0.07, -LONG - 0.235, 0, GOLD, 8, 6))
    ms += [Tu([(0, 0.40, -LONG + 0.03), (0.02, 0.41, -LONG + 0.24), (0.03, 0.40, -LONG + 0.44)], 0.020, 0, H("#8F8CA6"), 7), Tu([(0.03, 0.40, -LONG + 0.40), (0.032, 0.396, -LONG + 0.53)], 0.030, 0, DARK, 8)]
    for i in range(3): ms.append(B(0.15, 0.012, 0.012, 0, 0.36 + 0.035 * i, -LONG + 0.037, 0, WHITE, 0.004))
    # la lanterne de l'avant, et son petit mat
    zl = 0.98; ms += [Cy(0.022, 0.018, 0.40, 0, 0.17, zl, 0, WOOD_D, 8), Tu([(0, 0.56, zl), (0, 0.63, zl + 0.03), (0, 0.63, zl + 0.13), (0, 0.585, zl + 0.15)], 0.013, 0, WOOD_D, 6)]
    ms += [La([(0, 0.0), (0.050, 0.0), (0.056, 0.02), (0.050, 0.03)], 0, 0.415, zl + 0.15, 0, GOLD, 10), Sp(0.045, 0.052, 0.045, 0, 0.485, zl + 0.15, 0, H("#FFE7A0"), 12, 8, glow=1.0), La([(0.056, 0.0), (0.040, 0.030), (0.010, 0.050), (0, 0.055)], 0, 0.530, zl + 0.15, 0, GOLD, 10)]
    # le fanion, a l'arriere
    ms += [Cy(0.013, 0.010, 0.78, -0.40, 0.20, -1.18, 0, WOOD_L, 7), Sp(0.024, 0.024, 0.024, -0.40, 0.99, -1.18, 0, GOLD, 8, 6)]
    V, F_, nx, ny = [], [], 9, 4
    for i in range(nx):
        t = i / (nx - 1)
        for j in range(ny): q = j / (ny - 1) - 0.5; V.append((-0.40 + 0.022 * np.sin(t * 6.0) * t, 0.86 + q * 0.21 * (1 - 0.92 * t) - 0.035 * t * t, -1.19 - 0.40 * t))
    m = Mesh(np.array(V), grid_faces(nx, ny)); m.recompute_normals(); m.c[:, :3] = 1.0; m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; ms += [z2(m, 3), z2(m2, 3)]
    for s in (-1, 1): ms.append(St(0.052, -0.40 + 0.014 * s, 0.865, -1.285, 0, WHITE, 0.008, M=Ry(90)))
    # une bouee accrochee au flanc, un seau, un cordage
    for i in range(12):
        a0, a1 = i / 12 * 2 * PI, (i + 1) / 12 * 2 * PI; A = np.linspace(a0, a1, 4); ms.append(Tu([(0.0, np.cos(a) * 0.125, np.sin(a) * 0.125) for a in A], 0.036, 0, WHITE if (i // 3) % 2 else CORAIL, 8, caps=False).transform(T(larg(0.05) + 0.045, 0.085, 0.05) @ Rz(-9)))
    ms += [La([(0, 0), (0.075, 0), (0.098, 0.17), (0.088, 0.17), (0.070, 0.02), (0, 0.02)], -0.27, -0.08, 0.12, 0, H("#9FB6D4"), 12), Tu([(-0.27 + 0.094 * np.cos(a), 0.085 + 0.10 * np.sin(a), 0.12) for a in np.linspace(0, PI, 9)], 0.007, 0, H("#6F6C8A"), 5)]
    for i in range(3): r = 0.095 - 0.018 * i; ms.append(Tu([(0.25 + r * np.cos(a), -0.065 + 0.020 * i, 0.80 + r * np.sin(a) * 0.9) for a in np.linspace(0, 2 * PI, 15)], 0.013, 0, H("#E9D3A6"), 6))
    return ms


# ------------------------------------------------------------------------------------------------ sur l'eau
def bouee():
    """Bouee a fanion et a cloche. Origine a la ligne de flottaison."""
    ms = [La([(0, -0.30), (0.20, -0.28), (0.40, -0.12), (0.46, 0.05), (0.42, 0.20), (0.27, 0.30), (0.12, 0.33), (0, 0.33)], 0, 0, 0, 0, H("#FF7F6B"), 18)]
    ms.append(La([(0.452, -0.01), (0.468, 0.05), (0.445, 0.125)], 0, 0, 0, 0, WHITE, 18))
    for i in range(4): a = i * PI / 2 + PI / 4; ms.append(Tu([(0.24 * np.cos(a), 0.26, 0.24 * np.sin(a)), (0.055 * np.cos(a), 1.10, 0.055 * np.sin(a))], 0.022, 0, WHITE, 7))
    ms += [Tu([(0.155 * np.cos(a), 0.64, 0.155 * np.sin(a)) for a in np.linspace(0, 2 * PI, 17)], 0.017, 0, WHITE, 6), Cy(0.075, 0.060, 0.07, 0, 1.08, 0, 0, H("#FF7F6B"), 12), Cy(0.014, 0.012, 0.50, 0, 1.12, 0, 0, WOOD_L, 7)]
    ms += [La([(0, 0.17), (0.028, 0.165), (0.062, 0.12), (0.075, 0.04), (0.096, 0.0), (0.080, 0.0), (0.060, 0.05), (0, 0.10)], 0, 0.70, 0, 0, GOLD, 14), Sp(0.024, 0.024, 0.024, 0, 0.695, 0, 0, H("#C98A3A"), 8, 6)]
    m = Mesh(np.array([(0, 1.60, 0), (0, 1.34, 0), (0, 1.49, 0.36)], float), np.array([[0, 1, 2]])); m.recompute_normals(); m.c[:, :3] = MIEL; m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n
    return ms + [z2(m), z2(m2)]


def lampion_bouee(): return [Sp(0.075, 0.085, 0.075, 0, 1.20, 0, 0, H("#FFE7A0"), 14, 9, glow=1.0)]


def bouteille():
    v = H("#A9E2CF"); ms = [La([(0, 0), (0.060, 0.004), (0.068, 0.03), (0.068, 0.17), (0.050, 0.215), (0.026, 0.235), (0.024, 0.285), (0.031, 0.288), (0.031, 0.305), (0, 0.305)], 0, 0, 0, 0, v, 14), Cy(0.022, 0.024, 0.05, 0, 0.295, 0, 0, H("#C98F5E"), 9)]
    ms += [La([(0.0695, 0.06), (0.0700, 0.10), (0.0695, 0.14)], 0, 0, 0, 0, H("#FFF3D8"), 14), Tu([(0.071 * np.cos(a), 0.10, 0.071 * np.sin(a)) for a in np.linspace(0, 2 * PI, 15)], 0.006, 0, CORAIL, 5)]
    return tr(ms, T(0, 0.0, 0) @ Rz(62) @ T(0, -0.13, 0))


def dauphin():
    """Un dauphin, le nez vers +z, long de 1,7 m."""
    a, b = H("#6FA6CF"), H("#F2F7FA"); n, k = 19, 12; V, C = [], []; prof = [(0, 0.02), (0.05, 0.045), (0.11, 0.055), (0.15, 0.12), (0.26, 0.185), (0.42, 0.215), (0.60, 0.170), (0.78, 0.095), (0.92, 0.040), (1, 0.028)]
    for i in range(n):
        t = i / (n - 1); r = np.interp(t, *zip(*prof)); y = 0.10 * np.sin(t * PI) - 0.05 * t
        for j in range(k + 1): q = j / k * 2 * PI; yy = np.sin(q); V.append((r * 0.86 * np.cos(q), y + r * yy * (1.0 if yy > 0 else 0.92), 0.85 - 1.70 * t)); C.append(mixc(b, a, float(ss(-0.45, -0.12, yy))) if t < 0.86 else a)
    m = Mesh(np.array(V), grid_faces(n, k + 1)); m.recompute_normals()
    if (m.n * (m.v - np.array([0, 0.03, 0]))).sum() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.array(C); ms = [z2(m)]
    ms.append(Ex([(-0.16, 0), (0.13, 0), (-0.02, 0.13), (-0.17, 0.21)], 0.036, 0, 0, 0, 0, a, 0.012, M=T(0, 0.275, -0.06) @ Ry(-90)))
    for s in (-1, 1):
        ms += [Ex([(0, 0.06), (0.24, -0.06), (0.25, -0.12), (0.02, -0.07)], 0.030, 0, 0, 0, 0, a, 0.010, M=T(s * 0.12, -0.03, 0.30) @ Rz(s * -28) @ (S(s, 1, 1) if s > 0 else Ry(180)) @ Rx(-80)), Sp(0.019, 0.019, 0.012, s * 0.098, 0.060, 0.555, 0, INK, 8, 6)]
        ms.append(Sp(0.17, 0.018, 0.075, s * 0.125, -0.035, -0.905, 0, a, 12, 6).transform(T(0, 0, 0)))
    return ms


# ------------------------------------------------------------------------------------------------ sur les ilots
def phare():
    """Le vieux phare. Origine au pied ; 6,4 m de haut. La lampe et son faisceau sont a part."""
    ms = [La([(0, 0), (1.42, 0), (1.42, 0.26), (1.30, 0.34), (1.24, 0.34)], 0, -0.10, 0, 0, STONE, 26)]
    def r(y): return 1.10 - 0.36 * (y / 4.4) ** 0.9
    for i in range(6):                                                                 # six bandes, deux couleurs
        y0, y1 = 0.22 + i * 0.70, 0.22 + (i + 1) * 0.70; ms.append(La([(r(y0), y0), (r((y0 + y1) / 2), (y0 + y1) / 2), (r(y1), y1)], 0, 0, 0, 0, H("#FFF6EA") if i % 2 else H("#F58270"), 26))
    y = 4.42; ms += [La([(0.70, 0), (1.00, 0.06), (1.04, 0.14), (1.00, 0.18), (0, 0.18)], 0, y, 0, 0, H("#FFF6EA"), 26)]
    for i in range(12): a = i / 12 * 2 * PI; ms.append(Cy(0.020, 0.020, 0.40, 0.95 * np.cos(a), y + 0.17, 0.95 * np.sin(a), 0, H("#5F78A8"), 6))
    for h in (0.38, 0.57): ms.append(Tu([(0.95 * np.cos(a), y + h, 0.95 * np.sin(a)) for a in np.linspace(0, 2 * PI, 27)], 0.022, 0, H("#5F78A8"), 6))
    for i in range(8): a = (i + 0.5) / 8 * 2 * PI; ms.append(Cy(0.030, 0.030, 0.86, 0.56 * np.cos(a), y + 0.16, 0.56 * np.sin(a), 0, H("#5F78A8"), 6))
    ms += [La([(0.66, 0), (0.70, 0.05), (0.62, 0.12), (0.40, 0.40), (0.12, 0.56), (0, 0.60)], 0, y + 1.00, 0, 0, H("#F58270"), 24), Sp(0.085, 0.085, 0.085, 0, y + 1.66, 0, 0, GOLD, 12, 8), Cy(0.012, 0.008, 0.36, 0, y + 1.70, 0, 0, GOLD, 6)]
    # la porte, son perron, deux fenetres rondes et une etoile
    ms += [B(0.92, 0.16, 0.44, 0, 0.0, 1.32, 0, STONE_D, 0.04), Ex(arch_poly(0.62, 1.22), 0.10, 0, 0, 0, 0, WOOD_D, 0.02, M=T(0, 0.20, 1.075)), Ex(arch_poly(0.48, 1.08), 0.05, 0, 0, 0, 0, H("#5FA9C4"), 0.012, M=T(0, 0.22, 1.135)), Sp(0.034, 0.034, 0.034, 0.15, 0.72, 1.185, 0, GOLD, 8, 6)]
    for yy, a in ((2.25, 18), (3.55, -14)):
        q = r(yy); M = Ry(a) @ T(0, yy, q - 0.015); ms += [Cy(0.22, 0.22, 0.09, 0, 0, 0, 0, WOOD_L, 18, M=M @ Rx(90) @ T(0, -0.02, 0)), Cy(0.155, 0.155, 0.10, 0, 0, 0, 0, H("#FFE9B0"), 16, glow=0.85, M=M @ Rx(90) @ T(0, 0.0, 0))]
    ms.append(St(0.17, 0, 1.72, 1.02, 0, GOLD, 0.05, M=Rx(-6))); return ms


def lampe_phare(): return [Cy(0.17, 0.17, 0.52, 0, 4.72, 0, 0, H("#FFF1BE"), 16, glow=1.0), Sp(0.20, 0.10, 0.20, 0, 5.28, 0, 0, H("#FFF1BE"), 14, 8, glow=1.0), Sp(0.20, 0.10, 0.20, 0, 4.72, 0, 0, H("#FFF1BE"), 14, 8, glow=1.0)]


def faisceau():
    """Deux cones de lumiere opposes, a faire tourner. UV.y : 0 a la lampe, 1 au loin."""
    V, U, F_ = [], [], []; n = 14; L_ = 26.0
    for s in (0, 1):
        b = len(V)
        for i in (0, 1, 2, 3):
            t = i / 3; r = 0.16 + 2.7 * t
            for j in range(n + 1): a = j / n * 2 * PI; p = np.array([r * np.cos(a), r * np.sin(a) * 0.8, L_ * t]); V.append(p if s == 0 else (-p[0], p[1], -p[2])); U.append((j / n, t))
        F_ += (grid_faces(4, n + 1) + b).tolist()
    m = Mesh(np.array(V), np.array(F_), uv=np.array(U)); m.recompute_normals(); m.c[:, :3] = 1.0; m.mat = "faisceau"; return [m]


def epave():
    """Un vieux bateau couche dans le sable, sur le flanc gauche. Origine au sol ; la proue vers -x."""
    semer(8); ms = []; bois = [H(c) for c in ("#A57B58", "#94694A", "#B48A62", "#87604A")]
    def cote(t): return 1.18 * np.sqrt(max(1 - abs(t) ** 2.4, 0.0)) + 0.05
    for i in range(9):                                                                 # les membrures
        t = -0.88 + 0.22 * i; w = cote(t); x = t * 3.0; h = 1.28 + 0.42 * max(-t, 0) ** 2 - (0.62 if i in (5, 7) else 0.0)
        for s in (-1, 1):
            hh = h if s < 0 else h * 0.92; P = [(x, 0.05, 0), (x, 0.10, s * w * 0.55), (x, 0.42, s * w * 0.93), (x, hh * 0.78, s * w), (x, hh, s * w * 0.95)]; ms.append(Tu(P, 0.062, 0, bois[i % 4], 7, n=9))
    for s in (-1, 1):                                                                  # les bordages, avec des trous
        for j in range(5):
            y0 = 0.16 + 0.225 * j
            for a, b in {0: [(-0.92, 0.95)], 1: [(-0.93, 0.30), (0.52, 0.93)], 2: [(-0.94, -0.05), (0.22, 0.90)], 3: [(-0.94, 0.05), (0.40, 0.72)], 4: [(-0.95, -0.42), (-0.16, 0.14)]}[j] if s < 0 else {0: [(-0.92, 0.95)], 1: [(-0.93, -0.30), (0.0, 0.93)], 2: [(-0.94, 0.42)], 3: [(-0.94, -0.60), (-0.30, 0.26)], 4: [(-0.95, -0.50)]}[j]:
                ts = np.linspace(a, b, 10); k = np.interp(y0, [0.05, 0.42, 1.0], [0.62, 0.95, 1.02]); V = []
                for t in ts:
                    for dy, dz in ((0, 0.0), (0.20, 0.0), (0.20, 0.045), (0, 0.045)): V.append((t * 3.0, y0 + dy + 0.34 * max(-t, 0) ** 2.2, s * (cote(t) * k + 0.05 + dz)))
                f = []
                for i in range(9):
                    for q in range(4): p0, p1 = i * 4 + q, i * 4 + (q + 1) % 4; f += [(p0, p1, p1 + 4), (p0, p1 + 4, p0 + 4)]
                f += [(0, 1, 2), (0, 2, 3), (36, 38, 37), (36, 39, 38)]; m = Mesh(np.array(V), np.array(f)); m.recompute_normals(); c = m.v.mean(0)
                if (m.n[4:36] * (m.v[4:36] - np.stack([m.v[4:36, 0], np.full(32, c[1]), np.full(32, c[2])], 1))).sum() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
                m.c[:, :3] = bois[(j + (s > 0) * 2) % 4]; ms.append(z2(m))
    ms += [Tu([(-3.02, 0.0, 0), (-3.16, 0.62, 0), (-3.10, 1.30, 0), (-3.36, 1.86, 0)], 0.105, 0, bois[1], 9, n=14), Sp(0.20, 0.20, 0.20, -3.42, 1.98, 0, 0, GOLD, 14, 9), Tu([(-2.9, 0.06, 0), (0, 0.03, 0), (2.9, 0.08, 0)], 0.10, 0, bois[1], 8)]
    # un bout de pont, le mat casse, et ce qu'il reste de la voile
    for i in range(5): ms.append(B(0.30, 0.055, 1.75 - 0.10 * abs(i - 2), -2.0 + 0.32 * i, 0.98 + 0.06 * (2 - i) * 0.4, 0, 0, bois[i % 4], 0.014))
    ms += [Tu([(-0.15, 0.06, 0.10), (-0.05, 1.5, 0.02), (0.18, 3.05, -0.20)], 0.095, 0, bois[2], 10, n=10), Tu([(0.02, 2.35, -1.15), (0.12, 2.52, -0.10), (0.20, 2.62, 1.00)], 0.045, 0, bois[0], 8)]
    V, nx, ny = [], 9, 7
    for i in range(nx):
        t = i / (nx - 1)
        for j in range(ny): q = j / (ny - 1); low = 1.18 + 0.30 * np.sin(t * 9.0) * q + (0.35 if i in (3, 4) else 0) * q; V.append((0.14 + 0.24 * np.sin(q * PI) * (0.5 + 0.5 * np.sin(t * PI)), 2.50 + 0.10 * t - low * q, -1.02 + 1.92 * t))
    m = Mesh(np.array(V), grid_faces(nx, ny)); m.recompute_normals(); band = np.array([(i // 2) % 2 for i in range(nx) for _ in range(ny)]); m.c[:, :3] = np.where(band[:, None] > 0, H("#F7EBD6"), H("#EFA596")); m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; ms += [z2(m), z2(m2)]
    # tonneaux, coquillages, algues : la mer s'est installee
    for x, z, a in ((2.15, 1.35, 20), (2.62, 0.95, 90)): ms += tr([La([(0, 0), (0.20, 0), (0.255, 0.16), (0.27, 0.30), (0.255, 0.44), (0.20, 0.60), (0, 0.60)], 0, 0, 0, 0, bois[2], 14)] + [La([(q, h - 0.02), (q + 0.012, h), (q, h + 0.02)], 0, 0, 0, 0, H("#7C7893"), 14) for q, h in ((0.252, 0.13), (0.252, 0.47))], T(x, 0.02 if a != 90 else 0.27, z) @ Ry(a) @ (Rz(90) @ T(0, -0.3, 0) if a == 90 else S(1)))
    for i in range(16): a = rnd(0, 2 * PI); x, z = rnd(-2.6, 2.6), (1 if i % 2 else -1) * rnd(1.15, 1.42); ms.append(Sp(0.045, 0.030, 0.045, x, rnd(0.12, 0.62), z * np.sqrt(max(1 - (x / 3.2) ** 2, 0.2)) + 0.03, 0, [H("#F6D9C6"), H("#D9CDEB"), H("#F3EFE4")][i % 3], 8, 5))
    for i in range(9): x, z = rnd(-2.7, 2.6), rnd(-1.1, 1.1); h = rnd(0.28, 0.52); ms.append(Tu([(x, 0, z), (x + 0.05, h * 0.5, z + 0.03), (x - 0.03, h, z + 0.06)], [0.030, 0.024, 0.006], 0, H("#5E9E72"), 5, n=6))
    return ms


def tortue():
    """Mamie Ecaille : sa tete, ses nageoires et le dessin de sa carapace. Origine au centre de l'ilot, au niveau de l'eau ; tete vers -z."""
    c = ILOTS["tortue"]; peau, peau2 = H("#7FB08A"), H("#A9CFA0"); ms = []
    def sol(x, z):
        return float(dome(c, rivage(c, np.array(c["x"] + x), np.array(c["z"] + z))))
    # les ecailles : un hexagone au sommet, six autour, douze au bord ; des coussins de mousse a peine bombes
    centres = [(0, 0, 1.45)] + [(2.75 * np.sin(k * PI / 3 + PI / 6), 2.75 * np.cos(k * PI / 3 + PI / 6), 1.38) for k in range(6)]
    for x, z, r in centres:
        V, C = [], []
        for i, (q, dy, m_) in enumerate(((0.0, 0.10, 0.0), (0.55, 0.095, 0.1), (0.88, 0.06, 0.5), (1.0, -0.05, 1.0))):
            for j in range(13): a = j / 12 * 2 * PI; k = 1 / np.cos((a % (PI / 3)) - PI / 6) * np.cos(PI / 6); rr = r * q * (k if q > 0.5 else 1); px, pz = x + rr * np.cos(a), z + rr * np.sin(a); V.append((px, sol(px, pz) + dy, pz)); C.append(mixc(H("#8CC48A"), H("#5E9A78"), m_))
        m = Mesh(np.array(V), grid_faces(4, 13)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.c[:, :3] = np.array(C); ms.append(z2(m))
    # quatre nageoires, posees sur l'eau
    for x, z, a, L_ in ((5.6, -4.2, 38, 2.5), (-5.6, -4.2, -38, 2.5), (5.2, 4.8, 140, 1.7), (-5.2, 4.8, -140, 1.7)):
        m = ellipsoid((0.72, 0.20, L_ * 0.62), (0, 0, 0), 16, 10, color=peau); t = np.clip((m.v[:, 2] / (L_ * 0.62) + 1) / 2, 0, 1); m.v[:, 0] *= 0.55 + 0.60 * t; m.c[:, :3] = mixc(peau, peau2, (np.sin(m.v[:, 0] * 7) * np.sin(m.v[:, 2] * 6) > 0.35).astype(float)[:, None] * 0.8); m.recompute_normals(); ms.append(z2(m.transform(T(x, 0.02, z) @ Ry(180 - a) @ Rx(6))))
    return ms


def oeil_ferme(s, X, Y, zs, trait):
    """Le trait d'un oeil qui dort : un arc tourne vers le bas, sur la paupiere."""
    m = Tu([(-0.150, 0.015, -0.062), (-0.075, -0.052, -0.098), (0, -0.075, -0.108), (0.075, -0.052, -0.098), (0.150, 0.015, -0.062)], [0.010, 0.019, 0.020, 0.019, 0.010], 0, trait, 6, n=14)
    m.transform(T(s * X, Y, zs(X, Y, -0.045)) @ Ry(-s * 15)); return m


def tete_tortue(ouverts):
    """La tete, qui sort de l'eau. Origine au ras de l'eau, au bout du cou ; elle regarde vers -z."""
    peau, peau2 = H("#7FB08A"), H("#A9CFA0"); m = Tu([(0, -0.35, 2.3), (0, 0.10, 1.5), (0, 0.62, 0.75), (0, 0.92, 0.10)], [0.80, 0.74, 0.62, 0.60], 0, peau, 16, n=16); ms = [m]
    h = ellipsoid((0.92, 0.80, 1.12), (0, 1.12, -0.42), 26, 18, color=peau); y, z = h.v[:, 1], h.v[:, 2]; h.c[:, :3] = mixc(peau, peau2, np.clip(ss(1.0, 0.55, y), 0, 1)[:, None] * 0.9); h.recompute_normals(); ms.append(z2(h))
    for x, yy, zz, r in ((0.0, 1.86, -0.30, 0.17), (0.34, 1.76, -0.10, 0.13), (-0.34, 1.76, -0.10, 0.13), (0.22, 1.80, 0.20, 0.10), (-0.22, 1.80, 0.20, 0.10)): ms.append(Sp(r, 0.05, r, x, yy, zz, 0, H("#639A78"), 10, 6))
    # tout le visage se pose sur la surface de la tete
    def zs(x, y, hors=0.0): return -0.42 - 1.12 * np.sqrt(max(0.02, 1 - (x / 0.92) ** 2 - ((y - 1.12) / 0.80) ** 2)) - hors
    def ligne(pts, r, teinte, hors=0.004, n=16): return Tu([(x, y, zs(x, y, hors)) for x, y in pts], r, 0, teinte, 6, n=n)
    # un grand sourire, qui remonte dans les joues
    trait = H("#4C7F66"); ms.append(ligne([(-0.56, 0.98), (-0.42, 0.85), (-0.22, 0.765), (0, 0.74), (0.22, 0.765), (0.42, 0.85), (0.56, 0.98)], [0.010, 0.022, 0.026, 0.026, 0.026, 0.022, 0.010], trait, n=22))
    X, Y = 0.40, 1.27
    for s in (-1, 1):
        ms.append(Sp(0.030, 0.022, 0.02, s * 0.10, 1.03, zs(0.10, 1.03), 0, trait, 6, 5)); ms.append(Sp(0.13, 0.085, 0.07, s * 0.60, 1.02, zs(0.60, 1.02, -0.03), 0, H("#F3A79A"), 14, 8))
        # les sourcils : deux arcs hauts, qui tombent vers les tempes
        ms.append(ligne([(s * 0.20, 1.640), (s * 0.33, 1.650), (s * 0.47, 1.600), (s * 0.60, 1.485)], [0.014, 0.031, 0.030, 0.012], H("#5F9777"), 0.012, 12))
        def oeil(r, c, dz, teinte, seg=18, rings=12):      # pose sur la joue, tourne un peu vers la tempe
            m = z2(ellipsoid(r, (0, 0, 0), seg, rings, color=teinte)); m.transform(T(s * X, Y, zs(X, Y, -0.045)) @ Ry(-s * 15) @ T(c[0] * s, c[1], dz)); return m
        if ouverts:
            ms += [oeil((0.180, 0.215, 0.15), (0, 0), 0.0, WHITE), oeil((0.138, 0.168, 0.075), (-0.012, -0.012), -0.090, H("#7A5636")), oeil((0.094, 0.120, 0.050), (-0.014, -0.016), -0.124, INK), oeil((0.034, 0.040, 0.018), (0.024, 0.045), -0.162, WHITE, 10, 7), oeil((0.017, 0.019, 0.010), (-0.046, -0.062), -0.164, WHITE, 8, 5)]
            # la paupiere du haut, un peu lourde, plus basse du cote de la tempe : elle a sommeil, et elle est gentille
            m = z2(ellipsoid((0.202, 0.236, 0.172), (0, 0, 0), 22, 14, color=H("#8FBE97"))); bas = m.v[:, 1] < 0.095; m.v[bas, 1] = 0.095 + (m.v[bas, 1] - 0.095) * 0.02; m.recompute_normals()
            m.transform(T(s * X, Y, zs(X, Y, -0.045)) @ Ry(-s * 15) @ Rz(-s * 14)); ms.append(m)
            ms.append(ligne([(s * 0.27, 1.035), (s * 0.40, 1.010), (s * 0.52, 1.045)], [0.006, 0.012, 0.006], H("#6FA585"), 0.0, 8))
        else: ms += [oeil((0.185, 0.200, 0.105), (0, 0), 0.0, H("#8FBE97")), oeil_ferme(s, X, Y, zs, trait)]
    # trois brins et une fleur, oublies sur le crane
    for x, z_, h_ in ((-0.10, 0.05, 0.30), (0.02, 0.0, 0.38), (0.12, 0.08, 0.26)): ms.append(Tu([(x, 1.88, z_), (x * 1.5, 1.88 + h_ * 0.6, z_ + 0.02), (x * 2.4, 1.88 + h_, z_ + 0.05)], [0.020, 0.015, 0.004], 0, LEAF, 5, n=6))
    for i in range(5): a = i / 5 * 2 * PI; ms.append(Sp(0.050, 0.030, 0.050, 0.05 + 0.062 * np.cos(a), 2.27, 0.062 * np.sin(a), 0, H("#FFB3CF"), 8, 5))
    ms.append(Sp(0.034, 0.030, 0.034, 0.05, 2.285, 0, 0, GOLD, 8, 6)); return ms


def macareux():
    """Un macareux, tout rond, qui regarde vers +z. Haut de 0,42."""
    n_, b, o = H("#3B3850"), H("#FBFAF5"), H("#FF9A4A"); ms = []; m = ellipsoid((0.130, 0.165, 0.125), (0, 0.205, 0), 18, 13, color=n_); m.c[:, :3] = mixc(n_, b, ss(0.03, 0.055, m.v[:, 2] - 0.18 * np.abs(m.v[:, 0]))[:, None]); ms.append(z2(m))
    h = ellipsoid((0.098, 0.092, 0.094), (0, 0.395, 0.022), 18, 12, color=n_); q = np.hypot(np.abs(h.v[:, 0]) - 0.055, h.v[:, 1] - 0.392); h.c[:, :3] = mixc(n_, b, (ss(0.066, 0.052, q) * ss(0.02, 0.05, h.v[:, 2]))[:, None]); ms.append(z2(h))
    ms += [Ex([(-0.005, -0.052), (0.092, -0.020), (0.098, 0.0), (0.060, 0.044), (-0.005, 0.052)], 0.034, 0, 0, 0, 0, o, 0.010, M=T(0, 0.390, 0.105) @ Ry(-90)), Ex([(-0.010, -0.053), (0.026, -0.043), (0.026, 0.049), (-0.010, 0.053)], 0.037, 0, 0, 0, 0, H("#5F78A8"), 0.008, M=T(0, 0.390, 0.105) @ Ry(-90)), Ex([(0.026, -0.044), (0.034, -0.041), (0.034, 0.047), (0.026, 0.050)], 0.0385, 0, 0, 0, 0, H("#FFE08A"), 0.004, M=T(0, 0.390, 0.105) @ Ry(-90))]
    for s in (-1, 1):
        ms += [Sp(0.015, 0.018, 0.010, s * 0.062, 0.412, 0.092, 0, INK, 9, 6), Sp(0.020, 0.010, 0.008, s * 0.066, 0.388, 0.094, 0, H("#F58270"), 8, 5), Sp(0.030, 0.105, 0.075, s * 0.128, 0.205, -0.012, 0, H("#2E2B42"), 12, 8), Tu([(s * 0.050, 0.06, 0.02), (s * 0.052, 0.018, 0.03)], 0.012, 0, o, 6)]
        for k in (-1, 0, 1): ms.append(Tu([(s * 0.052, 0.014, 0.025), (s * 0.052 + 0.028 * k, 0.008, 0.085)], [0.014, 0.006], 0, o, 5))
    ms.append(Sp(0.055, 0.022, 0.070, 0, 0.125, -0.125, 0, H("#2E2B42"), 10, 6)); return ms


def nid():
    semer(4); ms = []
    for i in range(26): a = rnd(0, 2 * PI); r = rnd(0.16, 0.21); ms.append(Tu([(r * np.cos(a), rnd(0.02, 0.09), r * np.sin(a)), (r * 1.05 * np.cos(a + 0.5), rnd(0.02, 0.10), r * 1.05 * np.sin(a + 0.5)), (r * np.cos(a + 1.0), rnd(0.02, 0.09), r * np.sin(a + 1.0))], 0.012, 0, [H("#C9A66B"), H("#B08B55"), H("#DDBE86")][i % 3], 5, n=6))
    ms.append(La([(0, 0.02), (0.16, 0.03), (0.17, 0.05)], 0, 0, 0, 0, H("#D8BC8A"), 14)); return ms


def pancarte():
    """« A vendre », au bout du ponton."""
    return [Cy(0.035, 0.032, 0.80, 0, 0, 0, 0, WOOD_D, 8), B(0.62, 0.34, 0.045, 0, 0.55, 0.03, 0, WOOD_L, 0.03, 2), B(0.54, 0.26, 0.015, 0, 0.59, 0.053, 0, H("#FFF3D8"), 0.012), St(0.075, -0.16, 0.72, 0.065, 0, GOLD, 0.02)] + [B(0.24, 0.022, 0.010, 0.11, 0.70 + 0.055 * i, 0.062, 0, H("#8A6A4C"), 0.004) for i in (0, 1)]


def rochers_bas():
    """Quelques rochers ronds, pour le pied du phare et la falaise des macareux."""
    semer(21); ms = []
    for x, y, z, r in ((0, 0.10, 0, 0.62), (0.74, 0.02, 0.24, 0.40), (-0.62, 0.0, 0.34, 0.36), (0.20, 0.0, 0.72, 0.30)):
        m = ellipsoid((r, r * 0.72, r * 0.9), (0, 0, 0), 14, 10, color=STONE); n = np.sin(m.v[:, 0] * 9 + x) * np.sin(m.v[:, 2] * 8 + z) * 0.06 + np.sin(m.v[:, 1] * 11) * 0.03; m.v *= (1 + n)[:, None]; m.recompute_normals(); m.c[:, :3] = mixc(H("#A9A3B8"), H("#CFC9D8"), np.clip((m.v[:, 1] / r + 0.4), 0, 1)[:, None]); ms.append(z2(m.translate(x, y, z)))
    return ms


# ------------------------------------------------------------------------------------------------ tout ecrire
def decor():
    """Modeles, puis data/mer.json : ou se trouve chaque chose, et ce qui arrete les pas."""
    G = {"bateau": bateau(), "bouee": bouee() + lampion_bouee(), "bouteille": bouteille(), "dauphin": dauphin(), "phare": phare(), "lampe": lampe_phare(), "epave": epave(), "tortue": tortue(), "tete_dort": tete_tortue(False), "tete_veille": tete_tortue(True),
         "macareux": macareux(), "nid": nid(), "pancarte": pancarte(), "rochers": rochers_bas()}; out = {}
    libre = ("bateau", "bouee", "bouteille", "dauphin", "tortue", "tete_dort", "tete_veille", "lampe")
    for k, ms in G.items():
        m = merge(ms, "objet")
        if not k.startswith("tete_"): vertex_ao([m], 18, 0.6 if k in ("phare", "epave", "tortue") else 0.3, 0.70, ground=None if k in libre else 0.0)      # sur un visage, l'ombre des petits traits ferait des taches
        g_ = m.uv2[:, 1] > 0.4; m.c[g_, 3] = 1; out[k] = m
    out["cale"] = merge(cale(), "objet")
    f = merge(faisceau(), "faisceau"); out["faisceau"] = f; st = save_static(os.path.join(ROOT, "assets/models/mer.glb"), out); print("mer.glb :", st)
    L = {k: dict(nom=c["nom"], mot=c["mot"], x=c["x"], z=c["z"], r=c["r"]) for k, c in ILOTS.items()}
    # poses : [modele, dx, dz, angle, taille] ; murs : [dx, dz, rayon] ou [dx, dz, demi-largeur, demi-profondeur, angle]
    L["palmiers"].update(palmiers=[[-1.9, -1.2, 40, 1.10], [2.3, 0.2, 200, 0.96], [0.1, 2.5, 300, 1.04]], poses=[], murs=[])
    L["phare"].update(poses=[["phare", -0.4, -0.7, 20, 1.0], ["rochers", 3.4, -3.6, 60, 0.9], ["rochers", -4.4, 1.9, 200, 0.75]], murs=[[-0.4, -0.7, 1.46], [3.5, -3.45, 0.80], [-4.45, 1.75, 0.66]], porte=[-0.4 + np.sin(np.radians(20)) * 2.05, -0.7 + np.cos(np.radians(20)) * 2.05])
    L["tortue"].update(poses=[["tortue", 0, 0, 0, 1.0]], murs=[], tete=[0.0, -9.3])
    L["epave"].update(poses=[["epave", 0.2, -0.3, 14, 1.0]], murs=[[0.2, -0.3, 2.75, 1.02, 14], [2.4, 0.4, 0.42]], coffre=[0.6, 2.75])
    L["macareux"].update(poses=[["rochers", -2.9, -2.4, 10, 1.15], ["rochers", 3.4, 1.5, 140, 0.85]], murs=[[-2.8, -2.2, 1.0], [3.3, 1.35, 0.74]], nids=[[-0.9, 0.9], [1.3, -1.2], [0.4, 2.4], [-2.1, 1.6], [1.9, 0.6]])
    L["enigmes"].update(poses=[["rochers", -4.9, -2.6, 40, 0.85], ["rochers", 4.6, -3.0, 210, 0.7]], murs=[[0.0, -0.7, 2.36, 2.10, 0], [-1.28, 1.72, 0.30], [2.25, 0.88, 0.30], [-1.75, 3.35, 0.36], [1.75, 3.35, 0.36], [-3.7, 0.4, 0.30], [3.75, -0.5, 0.28], [-4.85, -2.45, 0.74], [4.55, -2.85, 0.62]], maison=[0.0, -0.7, 0.0], porte=[0.0, 2.35], buis=[[-1.75, 3.35, 12], [1.75, 3.35, -12]], dalles=[[0.12, 2.75, 10], [-0.16, 3.6, 70], [0.2, 4.45, 130], [-0.1, 5.3, 200]], cerisiers=[[-3.7, 0.4, 40, 0.92], [3.75, -0.5, 190, 0.84]])
    # huit bouees tout autour de l'ile, chacune sa note
    P = [(-9.0, 53.0), (36.0, 53.0), (104.0, 24.0), (100.0, -42.0), (30.0, -86.0), (-26.0, -86.0), (-101.0, -40.0), (-104.0, 24.0)]
    J = dict(ilots=L, bouees=[[x, z] for x, z in P], large=dict(x=124.0, z=117.0)); rnd_ = lambda o: {k: rnd_(v) for k, v in o.items()} if isinstance(o, dict) else [rnd_(v) for v in o] if isinstance(o, list) else round(float(o), 2) if isinstance(o, (float, np.floating)) else o
    json.dump(rnd_(J), open(os.path.join(ROOT, "data/mer.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["relief", "decor"]
    if "relief" in quoi: relief()
    if "decor" in quoi: decor()
