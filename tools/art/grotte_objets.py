"""Ce que l'on rapporte de la grotte : cristaux, champilunes, plats, lampe, et les objets a poser que l'on en fait.
S'y ajoutent la fresque du vestibule et l'entree au pied de la falaise, coiffee d'un casque de mineur.

python3 tools/art/grotte_objets.py            tout refaire (modeles, textures et fiches)
python3 tools/art/grotte_objets.py fiches     noms, prix, recettes et niveaux seulement
Sorties : assets/models/grotte_sac.glb, meubles_grotte.glb, bat_grotte.glb, assets/textures/fresque.png, data/objets|recettes|meubles|batiments_points.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, put, assiette, bol, blossom, cfinish, mfinish, measure, semer_, rnd, cos, sin, PI, ROOT, V1, V2, V3, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, WHITE, CREAM, GOLD, METAL  # noqa: E402
from meubles import arch_poly, round_poly, z2  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, ellipsoid, lathe, sweep, extrude, save_static, sdf_mesh, sd_ellipsoid, smin, smax, smoothstep, F32, merge, Mesh, vertex_ao, frame_from, mixc  # noqa: E402
import grotte_decor as D_  # noqa: E402
import grotte as G_  # noqa: E402


def eclats(ms, zone, lueur=(0.0, 0.0)):
    """Cristaux de la grotte, dans la matiere des meubles : la teinte vient de la zone, le degrade reste."""
    out = []
    for m in ms:
        t = m.v[:, 1] / max(1e-6, m.v[:, 1].max()); g = np.clip(0.62 + 0.46 * t, 0, 1); m = m.copy(); m.mat = "objet"; m.uv = np.zeros((len(m.v), 2), F32); m.uv2 = np.zeros((len(m.v), 2), F32); m.uv2[:, 0] = zone; m.uv2[:, 1] = lueur[0] + (lueur[1] - lueur[0]) * t
        if zone: m.c[:, :3] = g[:, None]
        m.c[:, 3] = 1.0; out.append(m)
    return out


def bouquet(n, r, h, graine, zone, lueur=(0.05, 0.30), c=("#FFFFFF", "#FFFFFF"), **k): return eclats(D_.touffe(n, r, h, c, graine, **k), zone, lueur)


def champi(h, r, chapeau, pied, points, graine, lueur=0.55, x=0, z=0, y=0, seg=18):
    """Champignon de lune en trois zones de couleur : chapeau, pied, points."""
    ms = []
    for i, m in enumerate(D_.champi(h, r, ("#FFFFFF", "#FFFFFF"), graine, "#FFFFFF", "#FFFFFF", 0.5, seg, 0.66, 0.06)):
        q = m.copy(); q.mat = "objet"; q.uv = np.zeros((len(q.v), 2), F32); zone = pied if i == 0 else (chapeau if i in (1, 2) else points); q.uv2 = np.zeros((len(q.v), 2), F32); q.uv2[:, 0] = zone; q.uv2[:, 1] = 0.0 if i == 0 else lueur * (1.5 if i == 2 else (1.0 if i == 1 else 1.3)); q.c[:, :3] = 1.0 if i else 0.96; q.c[:, 3] = 1; ms.append(q.translate(x, y, z))
    return ms


# --------------------------------------------------------------------------- objets de sac
def cristal_sac(c, graine, n=4, r=0.026, h=0.125):
    ms = D_.touffe(n, r, h, c, graine, 30, 0.6); out = []
    for m in ms: m = m.copy(); m.mat = "objet"; m.uv = np.zeros((len(m.v), 2), F32); g = m.uv2[:, 1].copy(); m.uv2 = np.zeros((len(m.v), 2), F32); m.c[:, 3] = 1; out.append(m)
    return out


def quartz(): return cristal_sac(("#F2A7C3", "#FFF3F8"), 5)
def amethyste(): return cristal_sac(("#7B52D8", "#E3CEFF"), 8, 5, 0.024, 0.135)


def champilune():
    out = []
    for i, m in enumerate(D_.bouquet(3, 0.105, 0.052, ("#2FA8C0", "#B8FFF6"), 14, seg=14)): m = m.copy(); m.mat = "objet"; m.uv = np.zeros((len(m.v), 2), F32); m.uv2 = np.zeros((len(m.v), 2), F32); m.c[:, 3] = 1; out.append(m)
    return out


def larme_lune():
    """Une goutte de lumiere pale, avec un croissant pris dedans."""
    k = lathe([(0, 0), (0.026, 0.004), (0.043, 0.022), (0.047, 0.044), (0.040, 0.066), (0.024, 0.092), (0.009, 0.118), (0, 0.128)], 22, color=H("#BFD8FF")); t = np.clip(k.v[:, 1] / 0.128, 0, 1); k.c[:, :3] = mixc(H("#9FC0FF"), H("#FFFFFF"), t); m = z2(k); ms = [m]
    cr = D_.croissant(0.022, 0.017, 0.007, 0.006, "#FFF6CF", 18); cr.mat = "objet"; cr.uv = np.zeros((len(cr.v), 2), F32); ms.append(z2(cr.translate(0, 0.046, 0.045)))
    return ms


def lampe():
    """La lampe d'explorateur, tenue par son anse : le bas pend sous la main."""
    out = []
    for m in D_.lanterne():
        m = m.copy(); m.mat = "objet"; m.uv = np.zeros((len(m.v), 2), F32); m.uv2 = np.zeros((len(m.v), 2), F32) if m.uv2 is None else m.uv2 * [1, 0]; m.c[:, 3] = 1; out.append(m)
    return out


def bout_champi(x, y, z, s=1.0, g=3): return [m.transform(T(x, y, z) @ S(s)) for m in champilune()[:0]] + [Sp(0.018 * s, 0.011 * s, 0.018 * s, x, y + 0.010 * s, z, 0, H("#6FE0DA"), 9, 5), Cy(0.006 * s, 0.007 * s, 0.014 * s, x, y - 0.002, z, 0, H("#EADFF6"), 7)]


def veloute_lune():
    ms = bol("#8F7EE6", 0.105) + [La([(0, 0), (0.092, 0), (0, 0.002)], 0, 0.070, 0, 0, H("#BFF3EA"), 24)]
    for a in (0.4, 2.5, 4.4): ms += bout_champi(cos(a) * 0.046, 0.074, sin(a) * 0.046, 1.0)
    return ms + [Tu([(cos(t) * (0.012 + 0.010 * t), 0.0735, sin(t) * (0.012 + 0.010 * t)) for t in np.linspace(0, 5.2, 16)], 0.0032, 0, WHITE, 5, n=26)]


def risotto_lune():
    ms = assiette(0.145, c2="#8F7EE6") + [La([(0, 0), (0.098, 0), (0.090, 0.022), (0.050, 0.036), (0, 0.040)], 0, 0.012, 0, 0, H("#FFF1CF"), 22)]
    for i in range(46): a, r = rnd(0, 2 * PI), 0.086 * rnd() ** 0.5; ms.append(Sp(0.0065, 0.0040, 0.0042, cos(a) * r, 0.052 - 3.6 * r * r * 0.9, sin(a) * r, 0, H(["#FFF8E6", "#FFE9BE", "#F6DCA8"][i % 3]), 5, 3))
    for a in (0.2, 1.9, 3.4, 5.0): ms += bout_champi(cos(a) * 0.050, 0.048, sin(a) * 0.050, 0.95)
    return ms + [Ex([(0, 0), (0.030, 0.008), (0.044, 0), (0.030, -0.008)], 0.003, 0, 0.064, 0, 0, H("#5E9C4E"), 0.0008, Rx(-90))]


def brochette_lune():
    ms = assiette(0.150, c2="#6CC9AD")
    for k in (-1, 0, 1):
        z = k * 0.045; ms.append(Tu([(-0.125, 0.026, z), (0.125, 0.026, z)], 0.0030, 0, WOOD_L, 5, n=2))
        for i, x in enumerate((-0.075, -0.038, 0.0, 0.038, 0.075)):
            if i % 2 == 0: ms += [Sp(0.019, 0.013, 0.019, x, 0.032, z, 0, H("#4FC4BE"), 10, 6), Cy(0.008, 0.009, 0.010, x, 0.016, z, 0, H("#EADFF6"), 7)]
            else: ms.append(B(0.024, 0.022, 0.026, x, 0.016, z, 0, H(["#F2B24B", "#E9806E"][i // 2 % 2]), r=0.005))
    return ms


def sirop_lune():
    """Une boisson qui luit un peu, dans un verre a pied."""
    ms = [La([(0, 0), (0.046, 0.004), (0.010, 0.014), (0.008, 0.052), (0.040, 0.074), (0.050, 0.140), (0.045, 0.140), (0.035, 0.078), (0, 0.066)], 0, 0, 0, 0, H("#DDF2FA"), 22), La([(0, 0.070), (0.034, 0.080), (0.043, 0.126), (0, 0.128)], 0, 0, 0, 0, H("#8FA6FF"), 20), Tu([(0.012, 0.10, 0.006), (0.040, 0.20, 0.010)], 0.0042, 0, H("#FF9FC0"), 6, n=2)]
    return ms + [St(0.022, -0.040, 0.142, 0.016, 0, GOLD, 0.006, Rx(-20))] + [Sp(0.008, 0.008, 0.008, x, 0.129, z, 0, H("#EDF4FF"), 7, 5) for x, z in ((0.010, 0.018), (-0.016, -0.008), (0.020, -0.012))]


# --------------------------------------------------------------------------- objets a poser
def pierre(r, x, y, z, graine, zone=2, plat=0.8, tris=150):
    m = D_.caillou(r, graine, plat, "objet", tris); m.c[:, :3] = np.clip(0.86 + 0.10 * m.n[:, 1:2], 0, 1); m.c[:, 3] = 1; m.uv2 = np.zeros((len(m.v), 2), F32); m.uv2[:, 0] = zone; m.uv = np.zeros((len(m.v), 2), F32); return m.translate(x, y, z)


def lampe_champi(): return champi(1.50, 0.46, 1, 2, 3, 31, 0.65, seg=22) + champi(0.62, 0.22, 1, 2, 3, 32, 0.65, 0.26, 0.10, seg=14) + champi(0.38, 0.15, 1, 2, 3, 33, 0.65, -0.20, 0.17, seg=12)
def tabouret_champi(): return champi(0.34, 0.27, 1, 2, 3, 35, 0.20, seg=20)


def table_champi():
    """Un tres large chapeau plat, assez stable pour poser une theiere."""
    ms = [La([(0, 0), (0.17, 0), (0.20, 0.03), (0.13, 0.16), (0.10, 0.34), (0.14, 0.44), (0, 0.46)], 0, 0, 0, 2, seg=18), La([(0, 0.40), (0.30, 0.40), (0.52, 0.425), (0.575, 0.465), (0.555, 0.505), (0.45, 0.522), (0, 0.525)], 0, 0, 0, 1, seg=30), La([(0.13, 0.395), (0.50, 0.418), (0.13, 0.405)], 0, 0, 0, 3, seg=26, glow=0.5)]
    return ms + [Sp(r, 0.006, r, cos(a) * d, 0.523, sin(a) * d, 3, seg=12, rings=5, glow=0.25) for a, d, r in ((0.3, 0.36, 0.060), (1.5, 0.40, 0.045), (2.5, 0.31, 0.070), (3.7, 0.42, 0.040), (4.5, 0.30, 0.055), (5.6, 0.41, 0.050))]


def grappe_cristal(): return bouquet(7, 0.085, 0.72, 41, 1, (0.06, 0.34)) + bouquet(4, 0.045, 0.32, 42, 3, (0.06, 0.34)) + [pierre(0.17, x, 0.05, z, 430 + i, 2, 0.6) for i, (x, z) in enumerate(((0.22, 0.12), (-0.20, 0.16), (0.02, -0.24), (-0.24, -0.10), (0.24, -0.12)))]


def lanterne_cristal():
    ms = [La([(0, 0), (0.12, 0), (0.13, 0.02), (0.10, 0.045), (0, 0.045)], 0, 0, 0, 2, seg=18), La([(0.11, 0.30), (0.13, 0.32), (0.08, 0.40), (0.03, 0.43), (0, 0.43)], 0, 0, 0, 2, seg=18)] + [Tu([(cos(a) * 0.105, 0.04, sin(a) * 0.105), (cos(a) * 0.105, 0.31, sin(a) * 0.105)], 0.009, 2, seg=5, n=2) for a in np.arange(6) * PI / 3]
    a = np.linspace(0, PI, 11); return ms + [Tu(np.stack([np.cos(a) * 0.055, 0.42 + np.sin(a) * 0.075, 0 * a], -1), 0.009, 3, seg=6, n=14)] + [m.translate(0, 0.045, 0) for m in bouquet(4, 0.032, 0.20, 44, 1, (0.35, 0.95), penche=14, etale=0.5)]


def arche_cristal():
    ms = []; q = np.random.default_rng(45)
    for s in (-1, 1):
        ms += [pierre(0.24, s * 0.86, 0.10, 0.05, 460 + s, 2, 0.8), pierre(0.17, s * 1.02, 0.07, -0.13, 463 + s, 2, 0.8), pierre(0.15, s * 0.74, 0.06, 0.20, 466 + s, 2, 0.7)]
        for m in bouquet(5, 0.10, 0.95, 47 + s, 1, (0.05, 0.32), penche=18): ms.append(m.transform(T(s * 0.86, 0.10, 0) @ Rz(-s * 6)))
    n = 11
    for i in range(n):                                                          # la voute : des lames qui se passent le relais
        a = PI * (0.13 + 0.74 * i / (n - 1)); x, y = np.cos(a) * 0.86, 0.78 + np.sin(a) * 1.02; L = q.uniform(0.34, 0.46); z = 1 if i % 3 else 3
        for m in bouquet(1, 0.075, L, 480 + i, z, (0.08, 0.34)): ms.append(m.transform(T(x, y, 0) @ Rz(np.degrees(a) + (4 if i % 2 else -4)) @ T(0, -L / 2, 0)))
    return ms


def lit_cristal():
    ms = [B(1.16, 0.20, 1.86, 0, 0.04, 0, 2, r=0.05, seg=2), B(1.04, 0.15, 1.72, 0, 0.22, 0.02, 0, WHITE, r=0.06, seg=2), B(1.10, 0.10, 1.12, 0, 0.32, 0.32, 1, r=0.045, seg=2), B(1.12, 0.05, 0.16, 0, 0.385, -0.20, 3, r=0.02, seg=2), Sp(0.31, 0.10, 0.17, 0, 0.42, -0.62, 0, CREAM, 16, 9)]
    for i, x in enumerate(np.linspace(-0.50, 0.50, 7)): h = 1.06 - 0.62 * abs(x) ** 1.3 * 1.5; ms += [m.transform(T(x, 0.10, -0.90) @ Rz(-x * 26)) for m in bouquet(1, 0.090, h, 500 + i, 1 if i % 2 else 3, (0.05, 0.30))]
    for s in (-1, 1): ms += [m.transform(T(s * 0.52, 0.0, 0.88)) for m in bouquet(3, 0.055, 0.42, 510 + s, 1, (0.05, 0.28), penche=16)]
    return ms


def fauteuil_cristal():
    ms = [Sp(0.33, 0.15, 0.31, 0, 0.26, 0.05, 1, seg=20, rings=11), pierre(0.33, 0, 0.13, 0.0, 520, 2, 0.55, 260)]
    for i, a in enumerate(np.linspace(-1.35, 1.35, 9)): h = 0.86 - 0.26 * abs(a) ** 1.4; ms += [m.transform(T(sin(a) * 0.36, 0.08, -cos(a) * 0.32 + 0.02) @ Ry(-np.degrees(a)) @ Rx(-9)) for m in bouquet(1, 0.074, h, 530 + i, 3 if i % 2 else 2, (0.05, 0.26))]
    return ms


def guirlande_lune():
    """A accrocher au mur : une liane, des champilunes et des cristaux qui pendent."""
    t = np.linspace(-1, 1, 25); P = np.stack([t * 0.78, 0.30 - 0.20 * (1 - t ** 2), 0.05 + 0 * t], -1); ms = [Tu(P, 0.014, 2, seg=6, n=40)]
    for i, u in enumerate(np.linspace(-0.86, 0.86, 7)):
        x, y = u * 0.78, 0.30 - 0.20 * (1 - u ** 2); L = 0.10 + 0.05 * (i % 3); ms.append(Tu([(x, y, 0.05), (x, y - L, 0.06)], 0.004, 2, seg=4, n=2))
        if i % 2: ms += [m.transform(T(x, y - L + 0.02, 0.06) @ Rx(180)) for m in bouquet(3, 0.022, 0.13, 540 + i, 3, (0.25, 0.8), penche=16)]
        else: ms += [m.transform(T(x, y - L - 0.085, 0.06)) for m in champi(0.085, 0.060, 1, 2, 3, 550 + i, 0.75, seg=12)]
    return ms


def tapis_mousse():
    """Un tapis de mousse epaisse, ou poussent trois petits champignons."""
    a = np.linspace(0, 2 * PI, 40, endpoint=False); R = 0.92 + 0.07 * np.sin(a * 3 + 0.5) + 0.05 * np.sin(a * 5); P = np.stack([np.cos(a) * R * 1.05, np.sin(a) * R * 0.80], -1); ms = [Ex([tuple(p) for p in P], 0.030, 0, 0.0, 0, 1, bevel=0.012, M=Rx(-90))]
    for i in range(70): b, r = rnd(0, 2 * PI), 0.86 * rnd() ** 0.5; k = rnd(0.05, 0.10); ms.append(Sp(k, 0.016, k, cos(b) * r, 0.030, sin(b) * r * 0.76, 1 if i % 5 else 2, seg=8, rings=4))
    for x, z, h in ((0.66, 0.34, 0.12), (0.76, 0.24, 0.08), (-0.70, -0.36, 0.10)): ms += champi(h, h * 0.62, 3, 2, 3, 560 + int(h * 100), 0.6, x, z, 0.02, 12)
    return ms


def colonne_grotte():
    """Une stalagmite et sa stalactite qui se sont rejointes, avec un cristal au milieu."""
    pr = [(0, 0), (0.36, 0), (0.38, 0.05), (0.30, 0.18), (0.24, 0.42), (0.17, 0.72), (0.15, 0.95), (0.18, 1.18), (0.25, 1.50), (0.32, 1.78), (0.33, 1.90), (0.26, 1.96), (0, 1.98)]; m = lathe(pr, 24, color=H("#FFFFFF")); a = np.arctan2(m.v[:, 2], m.v[:, 0]); k = 1 + 0.07 * np.sin(a * 5 + m.v[:, 1] * 3) + 0.04 * np.sin(a * 9 - m.v[:, 1] * 5); m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); m.c[:, :3] = (0.90 + 0.10 * np.sin(m.v[:, 1:2] * 14)); ms = [z2(m, 2)]
    for i, (b, y, s) in enumerate(((0.5, 0.50, 1.0), (2.9, 0.78, 0.8), (4.6, 1.20, 0.9))): ms += [m.transform(T(cos(b) * 0.17, y, sin(b) * 0.17) @ Ry(-np.degrees(b)) @ Rz(-58) @ S(s)) for m in bouquet(4, 0.040, 0.24, 570 + i, 1, (0.10, 0.45))]
    return ms + champi(0.20, 0.12, 3, 2, 3, 575, 0.6, 0.36, 0.14, 0, 12)


def bassin_lune():
    """Un bassin rond au fond bleu nuit, ou flottent des champilunes."""
    ms = [La([(0, 0), (0.86, 0), (0.92, 0.05), (0.90, 0.30), (0.84, 0.38), (0.74, 0.38), (0.72, 0.28), (0, 0.24)], 0, 0, 0, 2, seg=34), La([(0, 0.30), (0.735, 0.30), (0, 0.302)], 0, 0, 0, 1, seg=32, glow=0.45)] + [pierre(0.13, cos(a) * 0.90, 0.33, sin(a) * 0.90, 580 + i, 2, 0.6, 90) for i, a in enumerate(np.arange(9) * 2 * PI / 9 + 0.2)]
    for i, (x, z) in enumerate(((0.36, 0.20), (-0.30, 0.34), (-0.12, -0.42))): ms += champi(0.10, 0.12, 3, 2, 3, 590 + i, 0.7, x, z, 0.29, 14)
    return ms + [m.translate(0.10, 0.24, 0.02) for m in bouquet(5, 0.055, 0.62, 595, 3, (0.10, 0.45))]


def geode_geante():
    """Un oeuf de pierre casse en deux : dedans, tout un ciel de cristaux."""
    ms = []; q = np.random.default_rng(600); f = lambda p: smax((sd_ellipsoid(p, (0, 0.52, 0), (0.62, 0.56, 0.46)) + 0.035 * G_.bruit(p.astype(np.float64) + 3, 0.5, 601, 2)).astype(F32), -(sd_ellipsoid(p, (0, 0.52, 0.34), (0.50, 0.44, 0.52))).astype(F32), 0.03)
    m = sdf_mesh(f, (-0.75, -0.1, -0.6), (0.75, 1.2, 0.6), h=0.035, tris=2600, mat="objet", project=3); d = sd_ellipsoid(m.v, (0, 0.52, 0.34), (0.50, 0.44, 0.52)); dedans = np.abs(d) < 0.03; m.uv2 = np.zeros((len(m.v), 2), F32); m.uv2[:, 0] = np.where(dedans, 1, 2); m.uv2[:, 1] = np.where(dedans, 0.22, 0); m.c[:, :3] = np.where(dedans, 0.80, 0.92)[:, None]; m.c[:, 3] = 1; m.uv = np.zeros((len(m.v), 2), F32); ms.append(m)
    for i in range(34):
        a, r = i * 2.39996, 0.94 * np.sqrt((i + 0.5) / 34); u, v = np.cos(a) * r, np.sin(a) * r; w = np.sqrt(max(0.0, 1 - u * u - v * v)); p = np.array([u * 0.50, 0.52 + v * 0.44, 0.34 - w * 0.52]); n = np.array([-u, -v, w * 0.9]); n /= np.linalg.norm(n)
        if f(p[None].astype(F32))[0] > 0.02 or p[2] > 0.20: continue
        L = q.uniform(0.12, 0.24); ms += [e.transform(T(*(p - n * 0.02)) @ frame_from(n)) for e in bouquet(1, q.uniform(0.030, 0.050), L, 610 + i, 1 if i % 3 else 3, (0.15, 0.55))]
    return ms + [pierre(0.16, x, 0.04, z, 650 + i, 2, 0.6, 90) for i, (x, z) in enumerate(((-0.46, 0.10), (0.46, 0.06), (0.10, -0.40)))]


def carillon_lune():
    """Cinq champignons-cloches sur une branche : on dirait qu'ils se retiennent de chanter."""
    ms = [La([(0, 0), (0.34, 0), (0.35, 0.05), (0.10, 0.09), (0, 0.09)], 0, 0, 0, 2, seg=22), Tu([(0, 0.05, 0), (0.04, 0.70, 0), (-0.02, 1.30, 0), (0.0, 1.52, 0)], [0.055, 0.038], 2, seg=9, n=14), Tu([(-0.66, 1.44, 0), (-0.30, 1.56, 0), (0.0, 1.50, 0), (0.34, 1.58, 0), (0.68, 1.42, 0)], [0.022, 0.040, 0.040, 0.022][:2], 2, seg=8, n=22)]
    for i, (x, y, k) in enumerate(((-0.56, 1.47, 1.0), (-0.29, 1.555, 0.86), (0.13, 1.53, 0.74), (0.36, 1.575, 0.64), (0.58, 1.48, 0.55))):
        L = 0.24 + 0.05 * (i % 2); ms.append(Tu([(x, y, 0), (x, y - L, 0)], 0.006, 3, seg=4, n=2)); c = La([(0, 0.0), (0.055, -0.015), (0.105, -0.075), (0.125, -0.150), (0.140, -0.172), (0.118, -0.165), (0.095, -0.080), (0, -0.030)], 0, 0, 0, 1 if i % 2 == 0 else 3, seg=18, glow=0.35); ms += [c.transform(T(x, y - L, 0) @ S(k)), Sp(0.022 * k, 0.022 * k, 0.022 * k, x, y - L - 0.175 * k, 0, 3, seg=9, rings=6, glow=0.5)]
    return ms


def vasque_lune():
    """Une coupe de pierre qui garde un reflet de lune, meme en plein jour."""
    ms = [La([(0, 0), (0.30, 0), (0.32, 0.05), (0.17, 0.12), (0.12, 0.34), (0.16, 0.52), (0.44, 0.66), (0.54, 0.78), (0.50, 0.80), (0.40, 0.70), (0, 0.64)], 0, 0, 0, 2, seg=30), La([(0, 0.742), (0.455, 0.742), (0, 0.744)], 0, 0, 0, 1, seg=30, glow=0.55)]
    cr = D_.croissant(0.24, 0.185, 0.075, 0.012, "#FFFFFF", 26); cr.mat = "objet"; cr.uv = np.zeros((len(cr.v), 2), F32); ms.append(z2(cr.transform(T(0, 0.746, 0) @ Rx(-90)), 3, 0.95))
    return ms + [Sp(0.022, 0.012, 0.022, cos(a) * r, 0.748, sin(a) * r, 3, seg=8, rings=5, glow=0.9) for a, r in ((0.2, 0.30), (5.7, 0.36), (0.9, 0.38), (2.2, 0.40), (4.1, 0.41))] + [m.transform(T(cos(a) * 0.50, 0.74, sin(a) * 0.50) @ Ry(-np.degrees(a)) @ Rz(-24)) for i, a in enumerate((0.6, 2.4, 4.0)) for m in bouquet(3, 0.030, 0.18, 660 + i, 1, (0.10, 0.5))]


def statue_dragon():
    """La bete de la fresque, enroulee comme un chat ; une petite ile dort sur son dos."""
    t = np.linspace(-0.10, 2.10 * PI, 70); k = np.linspace(0, 1, 70); P = np.stack([np.cos(t) * (0.52 - 0.02 * k), 0.12 + np.interp(k, [0, 0.10, 0.45, 0.75, 1], [0.17, 0.19, 0.20, 0.13, 0.05]), np.sin(t) * (0.46 + 0.10 * smoothstep(0.8, 1.0, k))], -1); r = np.interp(np.linspace(0, 1, 12), [0, 0.10, 0.25, 0.45, 0.62, 0.82, 1.0], [0.095, 0.105, 0.150, 0.185, 0.130, 0.060, 0.012]); ms = [La([(0, 0), (0.70, 0), (0.72, 0.05), (0.66, 0.12), (0, 0.12)], 0, 0, 0, 2, seg=32, rz=0.92)]
    b = Tu(P, list(r), 1, seg=14, n=70); ms.append(b); hx, hy, hz = 0.46, 0.33, 0.20
    ms += [Sp(0.135, 0.110, 0.160, hx, hy, hz, 1, seg=16, rings=11), Sp(0.082, 0.060, 0.125, hx, hy - 0.035, hz + 0.155, 1, seg=12, rings=8)] + [Tu([(hx + s * 0.060, hy + 0.08, hz - 0.05), (hx + s * 0.085, hy + 0.14, hz - 0.12), (hx + s * 0.085, hy + 0.16, hz - 0.20)], [0.020, 0.005], 3, seg=7, n=8) for s in (-1, 1)] + [Ex([(0, 0), (0.05, 0.10), (0.015, 0.13), (-0.02, 0.06)], 0.016, 0, 0, 0, 1, bevel=0.004, M=T(hx + s * 0.12, hy + 0.02, hz - 0.03) @ Ry(90) @ Rz(-20 if s > 0 else -20)) for s in (-1, 1)]
    ms += [m_ for s in (-1, 1) for m_ in (Ex([(0, 0), (0.12, 0.20), (0.34, 0.24), (0.30, 0.12), (0.36, 0.02), (0.24, 0.00), (0.22, -0.10), (0.10, -0.04)], 0.022, 0, 0, 0, 3, bevel=0.006, M=T(-0.46, 0.44, 0.10 - 0.02 * s) @ Ry(78 + 26 * s) @ Rx(-30 * s)),)]
    ms += [Tu([(hx + s * 0.095 - 0.03, hy + 0.030, hz + 0.128), (hx + s * 0.095, hy + 0.018, hz + 0.146), (hx + s * 0.095 + 0.03, hy + 0.030, hz + 0.128)], 0.006, 0, STONE_D, 5, n=7) for s in (-1, 1)] + [Sp(0.010, 0.008, 0.008, hx + s * 0.032, hy - 0.022, hz + 0.255, 0, STONE_D, 6, 4) for s in (-1, 1)]
    for i in range(12): u = 6 + i * 4; p = P[u]; ms.append(Ex([(-0.035, 0), (0.035, 0), (0, 0.075)], 0.020, 0, 0, 0, 3, bevel=0.004, M=T(p[0], p[1] + float(np.interp(k[u], [0, 0.25, 0.45, 0.62, 0.82], [0.095, 0.140, 0.172, 0.118, 0.052])), p[2]) @ Ry(-np.degrees(t[u]))))
    ms += [m_.translate(0.02, -0.09, 0.0) for m_ in (Sp(0.25, 0.09, 0.22, -0.02, 0.42, -0.02, 0, H("#7FBF78"), 16, 8), Sp(0.20, 0.16, 0.18, -0.02, 0.34, -0.02, 2, seg=14, rings=8), Cy(0.014, 0.011, 0.13, -0.12, 0.48, -0.05, 0, WOOD, 7), Sp(0.070, 0.076, 0.070, -0.12, 0.64, -0.05, 0, H("#5FA865"), 10, 7), Cy(0.045, 0.045, 0.055, 0.05, 0.485, 0.03, 0, CREAM, 12), La([(0, 0.095), (0.042, 0.055), (0.068, 0.0), (0, 0.006)], 0.05, 0.535, 0.03, 0, H("#E9806E"), 14))]
    return ms + [Ex(round_poly(0.16, 0.05), 0.01, 0, 0.055, 0.655, 3, bevel=0.003)]


# --------------------------------------------------------------------------- la fresque
def dalle_fresque():
    """Le pan de roche plat qui porte la peinture (la matiere « image » recoit la texture)."""
    ms = [D_.caillou(1.0, 700, 1.0, "roche", 1500)]; m = ms[0]; m.v *= [1.62, 1.04, 0.36]; m.v[:, 2] = np.minimum(m.v[:, 2], 0.17); m.v[:, 1] += 0.96; m.recompute_normals(); nu, nv = 25, 13; V, U, F = [], [], []
    for j in range(nv):
        for i in range(nu): u, v = i / (nu - 1), j / (nv - 1); x, y = (u - 0.5) * 2.36, 0.34 + v * 1.24; V.append((x, y, 0.182 - 0.02 * (2 * u - 1) ** 4)); U.append((u, 1 - v))
    p = Mesh(V, D_.grid_faces(nv, nu), uv=U); p.recompute_normals()
    if p.n[:, 2].mean() < 0: p.f = p.f[:, ::-1]; p.n = -p.n
    p.mat = "image"; p.uv2 = np.zeros((len(p.v), 2), F32); return ms + [p]


def peindre_fresque(chemin, W=1024, Hh=540):
    """La peinture : trois scenes a la craie et a l'ocre. Rouge = trait, vert = or, bleu = aplat (la couleur vient du shader)."""
    import cairocffi as C
    q = np.random.default_rng(5); s = C.ImageSurface(C.FORMAT_ARGB32, W, Hh); c = C.Context(s); c.set_antialias(C.ANTIALIAS_BEST); c.set_operator(C.OPERATOR_ADD)
    R, G, Bl = (1, 0, 0), (0, 1, 0), (0, 0, 1); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND)
    def trait(P, l=6, col=R, ferme=False, plein=None):
        c.new_path(); P = np.asarray(P, float); P = P + q.normal(0, 0.7, P.shape); n = len(P)
        c.move_to(*P[0])
        for i in range(n - 1 if not ferme else n): a, b, d, e = P[(i - 1) % n if ferme or i else 0], P[i], P[(i + 1) % n], P[(i + 2) % n if ferme or i + 2 < n else n - 1]; c.curve_to(*(b + (d - a) / 6), *(d - (e - b) / 6), *d)
        if plein: c.set_source_rgb(*plein); c.fill_preserve()
        c.set_source_rgb(*col); c.set_line_width(l); c.stroke()
    def rond(x, y, r, col=G, l=0): c.new_path(); c.arc(x, y, r, 0, 2 * np.pi); c.set_source_rgb(*col); (c.fill() if not l else (c.set_line_width(l), c.stroke()))
    def etoile(x, y, r, col=G): c.new_path(); [c.line_to(x + np.sin(k * np.pi / 5) * (r if k % 2 == 0 else r * 0.45), y - np.cos(k * np.pi / 5) * (r if k % 2 == 0 else r * 0.45)) for k in range(10)]; c.close_path(); c.set_source_rgb(*col); c.fill()
    def bete(cx, cy, k, plein=Bl, yeux=True):
        t = np.linspace(0.25, 5.6, 22); mid = np.stack([cx + np.cos(t) * 118 * k, cy + np.sin(t) * 66 * k], -1); e = np.interp(t, [0.25, 1.2, 3.0, 4.6, 5.6], [30, 42, 40, 22, 4]) * k; n = np.stack([np.cos(t) * 66, np.sin(t) * 118], -1); n /= np.linalg.norm(n, axis=1, keepdims=True); trait(np.concatenate([mid + n * e[:, None], (mid - n * e[:, None])[::-1]]), 6 * k + 2, R, True, plein)
        hx, hy = mid[0] + np.array([4 * k, 10 * k]); a = np.linspace(0, 2 * np.pi, 14, endpoint=False); trait(np.stack([hx + np.cos(a) * 46 * k + 10 * k * (np.cos(a) > 0), hy + np.sin(a) * 32 * k], -1), 6 * k + 2, R, True, plein)
        for d in (-1, 1): trait([(hx - 10 * k + d * 14 * k, hy - 26 * k), (hx - 22 * k + d * 16 * k, hy - 52 * k), (hx - 40 * k + d * 14 * k, hy - 62 * k)], 5 * k + 2)
        if yeux: trait([(hx + 10 * k, hy - 4 * k), (hx + 20 * k, hy + 3 * k), (hx + 30 * k, hy - 4 * k)], 4 * k + 1.5)
        for i in range(3, 16, 2): p, m_ = mid[i], n[i]; trait([p + m_ * e[i], p + m_ * (e[i] + 17 * k)], 5 * k + 1, G)
        return hx, hy
    def bonhomme(x, y, k=1.0, bras=1): rond(x, y - 34 * k, 9 * k, R); trait([(x, y - 24 * k), (x, y - 6 * k)], 5 * k); trait([(x - 9 * k, y + 10 * k), (x, y - 6 * k), (x + 9 * k, y + 10 * k)], 5 * k); trait([(x - 13 * k, y - (30 if bras else 12) * k), (x, y - 20 * k), (x + 13 * k, y - (30 if bras else 12) * k)], 5 * k)
    # 1 : l'oeuf et le petit
    a = np.linspace(0, 2 * np.pi, 16, endpoint=False); trait(np.stack([122 + np.cos(a) * 52, 372 + np.sin(a) * (68 - 8 * np.sin(a))], -1), 7, R, True, Bl)
    for x, y in ((102, 350), (140, 342), (120, 388), (150, 384), (94, 392)): rond(x, y, 6)
    trait([(72, 340), (92, 356), (108, 336), (128, 356), (146, 336), (172, 344)], 5); bete(214, 226, 0.52); [bonhomme(x, 470, 0.95) for x in (212, 252, 292)]; [etoile(x, y, r) for x, y, r in ((60, 92, 15), (128, 60, 10), (300, 74, 13), (262, 136, 8), (44, 200, 8))]
    for x, y in ((232, 392), (262, 372), (300, 398)): rond(x, y, 7, G); trait([(x + 6, y), (x + 6, y - 26), (x + 16, y - 20)], 4, G)
    # 2 : elle porte les Reveurs entre les etoiles
    hx, hy = bete(516, 286, 1.02); [bonhomme(x, y, 0.72) for x, y in ((452, 196), (498, 184), (548, 188))]; [etoile(x, y, r) for x, y, r in ((372, 88, 20), (446, 58, 12), (520, 90, 16), (610, 52, 13), (658, 118, 20), (386, 440, 13), (640, 430, 16), (516, 470, 11), (456, 404, 8))]
    trait([(368, 88), (446, 58), (520, 90), (610, 52), (658, 118)], 2.5, G)
    # 3 : elle s'endort, et l'ile pousse sur son dos
    for k in range(4): x = np.linspace(700, 1004, 15); trait(np.stack([x, 420 + k * 26 + 8 * np.sin(x * 0.05 + k * 1.7)], -1), 5, R if k % 2 else Bl)
    bete(852, 330, 0.92); a = np.linspace(np.pi, 2 * np.pi, 12); trait(np.concatenate([np.stack([842 + np.cos(a) * 92, 262 + np.sin(a) * 44], -1), [(890, 282), (800, 284)]]), 5, R, True, G)
    for x, y, k in ((800, 232, 1.0), (838, 218, 1.25), (882, 230, 0.95)): trait([(x, y), (x, y - 24 * k)], 5); rond(x, y - 38 * k, 18 * k, G); rond(x, y - 38 * k, 18 * k, R, 4)
    a = np.linspace(0.75, 2 * np.pi - 0.75, 18); trait(np.concatenate([np.stack([946 + np.cos(a) * 38, 104 + np.sin(a) * 38], -1), np.stack([958 + np.cos(a[::-1]) * 30, 104 + np.sin(a[::-1]) * 30], -1)]), 4, G, True, G); [etoile(x, y, r) for x, y, r in ((744, 74, 14), (806, 122, 10), (870, 66, 12), (730, 168, 8))]
    im = np.frombuffer(s.get_data(), np.uint8).reshape(Hh, W, 4)[:, :, [2, 1, 0]].astype(float) / 255
    from scipy import ndimage as ndi
    g = ndi.gaussian_filter(q.uniform(0, 1, (Hh, W)), 1.1); g = (g - g.min()) / (g.max() - g.min()); usure = ndi.gaussian_filter(q.uniform(0, 1, (Hh, W)), 26); usure = (usure - usure.min()) / (usure.max() - usure.min()); im = np.clip(im * np.clip(0.55 + 0.85 * g, 0, 1)[..., None] * np.clip(0.62 + 0.75 * usure, 0, 1)[..., None], 0, 1)
    from PIL import Image
    Image.fromarray((im * 255).astype(np.uint8)).save(chemin)


# --------------------------------------------------------------------------- l'entree : un rocher coiffe d'un casque de mineur
def entree():
    ms = []; hx, hz = 2.35, 1.75
    def f(p):
        b = p.astype(np.float64); d = sd_ellipsoid(p, (0, 0.75, -0.10), (2.30, 1.75, 1.70)); d = smin(d, sd_ellipsoid(p, (-1.75, 0.35, 0.35), (0.95, 0.90, 0.95)), 0.5); d = smin(d, sd_ellipsoid(p, (1.80, 0.30, 0.20), (0.90, 0.80, 1.0)), 0.5); d = d + 0.16 * G_.bruit(b + 11, 1.1, 710, 2) + 0.05 * np.sin(b[:, 1] * 5.0 + 2 * G_.bruit(b, 1.8, 711, 1))
        porte = np.maximum(np.abs(b[:, 0]) - 0.66, b[:, 1] - 1.05); porte = np.minimum(porte, np.hypot(b[:, 0], b[:, 1] - 1.05) - 0.66); trou = np.maximum(porte, -(b[:, 2] - 0.15)); return smax(d.astype(F32), -trou.astype(F32), 0.16)
    m = sdf_mesh(f, (-2.9, -0.35, -2.1), (2.9, 2.7, 2.0), h=0.085, tris=6200, mat="objet", project=3); garde = m.v[m.f].mean(1)[:, 1] > -0.20; m.f = m.f[garde]; up = np.clip(m.n[:, 1], 0, 1); m.uv2 = np.zeros((len(m.v), 2), F32); m.uv = np.zeros((len(m.v), 2), F32); dans = (np.abs(m.v[:, 0]) < 0.74) & (m.v[:, 2] < 1.25) & (m.v[:, 2] > 0.05) & (m.v[:, 1] < 1.85) & (m.n[:, 2] > -0.6)
    k = 0.5 + 0.5 * G_.bruit(m.v.astype(np.float64), 0.55, 712, 2); c = mixc(H("#8C83A2"), H("#B9B0C8"), np.clip(k + 0.25 * m.n[:, 1], 0, 1)); mousse = smoothstep(0.55, 0.85, up) * smoothstep(0.35, 0.65, k); c = mixc(c, H("#7DB56A"), mousse * 0.9); prof = smoothstep(1.15, 0.30, m.v[:, 2]) * dans; m.c = np.stack([np.clip(mousse * 1.1, 0, 1), np.clip(1.0 - up * 0.45, 0, 1), np.clip(prof * 0.96, 0, 1), np.ones(len(m.v))], -1).astype(F32); m.mat = "roche"; roche = m
    # au fond du passage : le noir, et trois eclats
    ms += [Ex(arch_poly(1.36, 1.74), 0.03, 0, -0.02, 0.10, 0, H("#120D22"), bevel=0.0)] + [m.transform(T(x, y, 0.16) @ Rx(28) @ Rz(r)) for i, (x, y, r) in enumerate(((-0.42, 0.10, 14), (0.44, 0.08, -16), (0.36, 0.95, 120))) for m in eclats(D_.touffe(4, 0.055, 0.34, ("#5E9BEA", "#D4F2FF"), 720 + i, 30, 0.6), 0, (0.25, 0.85))]
    # encadrement de vieux etais de bois et une lanterne
    ms += [B(0.17, 1.66, 0.19, s * 0.84, 0, 1.62, 0, WOOD, r=0.03, seg=2, M=Rz(s * 2.5)) for s in (-1, 1)] + [B(2.10, 0.20, 0.22, 0, 1.58, 1.64, 0, WOOD_D, r=0.03, seg=2, M=Rz(-1.5))] + [Tu([(0.60, 1.62, 1.74), (0.60, 1.40, 1.76)], 0.012, 0, METAL, 5, n=2)]
    for e in lampe(): e = e.copy(); g = e.c[:, :3].min(1) > 0.80; e.uv2[:, 1] = np.where(e.c[:, 2] < 0.95, 0, 0); ms.append(e.transform(T(0.60, 1.06, 1.76) @ S(1.75)))
    ms += [Sp(0.055, 0.075, 0.055, 0.60, 1.20, 1.76, 0, H("#FFE7A0"), 10, 7, glow=1.0)]
    # le casque : calotte, nervures, bord et lampe frontale
    y0 = 1.92; ms += [La([(1.46, -0.10), (1.72, -0.12), (1.78, -0.06), (1.70, 0.02), (1.44, 0.04)], 0, y0, -0.18, 1, seg=44, rz=0.90), La([(1.44, 0.0), (1.42, 0.30), (1.28, 0.66), (0.98, 0.98), (0.55, 1.18), (0, 1.25)], 0, y0, -0.18, 1, seg=44, rz=0.90)]
    for a in (-0.42, 0.0, 0.42):
        t = np.linspace(-1.18, 1.35, 20); r = 1.0; P = np.stack([np.sin(a) * 1.30 * np.cos(t) * 0 + a * 1.15 * np.cos(t * 0.75), y0 + 0.02 + 1.27 * np.cos(t * 1.02) ** 0.9 * np.sqrt(np.clip(1 - (a * 0.78) ** 2, 0, 1)), -0.18 + np.sin(t) * 1.34 * 0.96], -1); ms.append(Tu(P, 0.060, 2, seg=7, n=30))
    ms += [La([(0, 0), (0.30, 0), (0.33, 0.04), (0.31, 0.20), (0.25, 0.25), (0, 0.25)], 0, y0 + 0.40, 1.02, 3, seg=24, M=Rx(78)), La([(0, 0), (0.245, 0), (0.20, 0.07), (0, 0.10)], 0, y0 + 0.455, 1.262, 0, H("#FFF3C4"), seg=22, M=Rx(78), glow=1.0)]
    ms += [B(0.62, 0.10, 0.05, 0, y0 + 0.02, 1.36, 2, r=0.015)]
    # quelques cristaux et champilunes sortent deja de terre
    for i, (x, z, k) in enumerate(((-1.62, 1.42, 1.0), (1.72, 1.36, 0.85), (2.25, 0.55, 0.7))): ms += [m.transform(T(x, -0.02, z) @ S(k)) for m in eclats(D_.touffe(5, 0.085, 0.52, ("#6E8FE8", "#DCEBFF"), 730 + i, 30, 0.7), 0, (0.10, 0.60))]
    for i, (x, z, h) in enumerate(((-1.10, 1.66, 0.22), (-1.30, 1.72, 0.15), (1.22, 1.70, 0.19), (-2.25, 0.95, 0.26))):
        for m in D_.champi(h, h * 0.58, ("#2FA8C0", "#B8FFF6"), 740 + i, seg=12): m = m.copy(); m.mat = "objet"; m.uv = np.zeros((len(m.v), 2), F32); g = m.uv2[:, 1].copy(); m.uv2 = np.stack([0 * g, g * 0.9], -1).astype(F32); m.c[:, 3] = 1; ms.append(m.translate(x, 0, z))
    pts = dict(taille=[hx, hz], lum=[[0.60, 1.25, 2.1], [0, 2.55, 1.9]], seuil=[0.0, 2.65], porte=[0.0, 1.75], var=[["#F2B84B", "#C98A3A", "#5B5870"], ["#E9806E", "#B8584A", "#5B5870"], ["#6FA8D8", "#4A7DAE", "#5B5870"]])
    return ms, roche, pts


# --------------------------------------------------------------------------- fiches
VG = [["#6E8FF0", "#8A80A6", "#BFE8FF"], ["#E98CC0", "#9A86A8", "#FFE0F2"], ["#8E6BE0", "#6E648E", "#E2CEFF"], ["#4FC4B8", "#7E93A0", "#C8FFF2"], ["#F0A85A", "#9A7E78", "#FFEFC0"]]
VCH = [["#3FB6C8", "#E6DCF2", "#C8FFF6"], ["#E07AA8", "#F1E4EE", "#FFE6F2"], ["#8E7BE6", "#E9E2F6", "#F0E4FF"], ["#5FBE84", "#EEF0DE", "#E2FFD8"], ["#F0A04A", "#F4E6D2", "#FFF0C0"]]
VMO = [["#6FA85E", "#4F8A54", "#8FE8DC"], ["#8FA85A", "#6E8A46", "#FFC4E0"], ["#5E9A8A", "#457A70", "#FFE39A"]]
#  id: (forme, nom, genre, categorie, lieu, prix, niveau, materiaux, couleurs, description, champs en plus)
MEUBLES = {
    "lampe_champi": (lampe_champi, "Lampadaire champilune", "m", "lumiere", "partout", 520, 12, {"champilune": 4, "bois": 2}, VCH, "On l'arrose un peu, il éclaire beaucoup.", dict(rond=True, rayon=0.20, lum=[0.05, 1.2, 0.35, 1.2, 5.0, "#a8f0ff"], jour=1)),
    "tabouret_champi": (tabouret_champi, "Tabouret champilune", "m", "assise", "partout", 180, 12, {"champilune": 2, "bois": 1}, VCH, "Il s'enfonce à peine, et soupire de bonheur.", dict(rond=True, rayon=0.26, assise=[[0, 0, 0, 0.25]])),
    "table_champi": (table_champi, "Table champilune", "f", "table", "partout", 420, 13, {"champilune": 4, "bois": 4}, VCH, "Aucun de ses pieds n'est bancal : elle n'en a qu'un.", dict(rond=True, surface=0.528)),
    "grappe_cristal": (grappe_cristal, "Bouquet de cristaux", "m", "deco", "partout", 380, 12, {"quartz": 4, "caillou": 2}, VG, "Il ne fane jamais. C'est son seul défaut, d'après Brume.", dict(rond=True, rayon=0.33, lum=[0, 0.5, 0.3, 0.6, 3.0, "#bfe0ff"])),
    "lanterne_cristal": (lanterne_cristal, "Lanterne de cristal", "f", "lumiere", "partout", 240, 12, {"quartz": 2, "minerai": 1}, VG, "Sa flamme ne brûle pas, ne souffle pas, et ne ronfle pas.", dict(petit=True, rond=True, lum=[0, 0.2, 0, 1.0, 4.2, "#d8ecff"])),
    "colonne_grotte": (colonne_grotte, "Colonne de la grotte", "f", "deco", "dehors", 360, 12, {"caillou": 8, "argile": 3, "quartz": 1}, VG, "Le haut et le bas ont mis mille ans à se rejoindre.", dict(rond=True, rayon=0.36, lum=[0.2, 0.8, 0.2, 0.5, 2.8, "#bfe0ff"])),
    "tapis_mousse": (tapis_mousse, "Tapis de mousse", "m", "tapis", "partout", 260, 12, {"champilune": 2, "fibre": 6}, VMO, "Doux, frais, et un tout petit peu vivant.", dict(plat=True)),
    "guirlande_lune": (guirlande_lune, "Guirlande de la grotte", "f", "mur", "mur", 340, 13, {"champilune": 2, "quartz": 2, "fibre": 3}, VCH, "Elle s'allume quand on éteint. Par esprit de contradiction.", dict(lum=[0, 0.15, 0.2, 0.7, 3.2, "#c8f4ff"])),
    "fauteuil_cristal": (fauteuil_cristal, "Fauteuil de cristal", "m", "assise", "partout", 900, 14, {"amethyste": 4, "quartz": 2, "fibre": 4}, VG, "Un trône, si personne ne regarde.", dict(assise=[[0, 0.06, 0, 0.145]], lum=[0, 0.6, 0.1, 0.4, 2.6, "#d8c8ff"])),
    "arche_cristal": (arche_cristal, "Arche de cristal", "f", "deco", "dehors", 1400, 14, {"amethyste": 6, "quartz": 4, "caillou": 6}, VG, "Le matin, elle peint l'herbe de toutes les couleurs.", dict(arche=0.60, lum=[0, 1.5, 0.2, 0.9, 4.4, "#d8c8ff"])),
    "bassin_lune": (bassin_lune, "Bassin de lune", "m", "deco", "dehors", 1600, 15, {"champilune": 4, "quartz": 4, "caillou": 14}, VG, "Les étoiles y prennent des bains de pieds.", dict(rond=True, rayon=0.92, son="riviere", lum=[0, 0.5, 0, 0.9, 4.2, "#a8e4ff"])),
    "lit_cristal": (lit_cristal, "Lit de cristal", "m", "lit", "dedans", 1800, 15, {"amethyste": 6, "quartz": 4, "fibre": 8}, VG, "On y dort en couleurs.", dict(action="lit", lit=0.40, lum=[0, 0.9, -0.7, 0.5, 2.8, "#d8c8ff"])),
    "geode_geante": (geode_geante, "Géode géante", "f", "deco", "partout", 0, 12, {}, VG, "Dehors, un caillou. Dedans, une nuit d'août.", dict(exclu=True, lum=[0, 0.6, 0.4, 0.9, 3.6, "#d8c8ff"])),
    "carillon_lune": (carillon_lune, "Carillon champilune", "m", "deco", "partout", 0, 12, {}, VCH, "Il connaît une chanson de quatre notes. Toi aussi, maintenant.", dict(exclu=True, rond=True, rayon=0.34, lum=[0, 1.2, 0.2, 0.6, 3.4, "#c8f4ff"])),
    "vasque_lune": (vasque_lune, "Vasque au clair de lune", "f", "deco", "partout", 0, 12, {}, VG, "Même en plein midi, elle se souvient d'hier soir.", dict(exclu=True, rond=True, rayon=0.50, lum=[0, 1.0, 0, 0.9, 3.8, "#e0ecff"])),
    "statue_dragon": (statue_dragon, "Statue de la bête endormie", "f", "deco", "dehors", 0, 12, {}, [["#8E86B8", "#C6BFCB", "#FFD98A"], ["#7FB39A", "#CFC6BA", "#FFE3A0"], ["#C99A8E", "#D9CFC6", "#FFE08A"]], "Si tu poses l'oreille, elle ronronne. Ou c'est le vent.", dict(exclu=True, rond=True, rayon=0.74)),
}
#  id: (forme, nom, genre, pluriel, type, valeur, description, effet, recette)
SAC = {
    "quartz": (quartz, "Quartz rose", "m", False, "matiere", 48, "Il reste tiède longtemps, comme une main qu'on vient de lâcher.", None, None),
    "amethyste": (amethyste, "Améthyste", "f", False, "matiere", 75, "Un petit bout de soir qui a durci.", None, None),
    "champilune": (champilune, "Champilune", "m", False, "plante", 34, "Il brille pour lui tout seul, et ça lui suffit.", None, None),
    "larme_lune": (larme_lune, "Larme de lune", "f", False, "magie", 160, "La lune a tellement ri qu'elle en a pleuré.", None, None),
    "lampe": (lampe, "Lampe d'explorateur", "f", False, "outil", 40, "Un cristal dedans, une anse dehors, et le noir devient poli.", None, ({"bois": 3, "minerai": 2, "quartz": 2}, 12, 1, "etabli")),
    "veloute_lune": (veloute_lune, "Velouté de champilune", "m", False, "plat", 190, "On le mange à la lumière du bol.", ["bonne_etoile", 240], ({"champilune": 2, "pomme_de_terre": 1}, 12, 1, "cuisine")),
    "brochette_lune": (brochette_lune, "Brochettes de lune", "f", True, "plat", 205, "Un champilune, un légume, un champilune. On ne triche pas.", ["pied_leger", 300], ({"champilune": 3, "tomate": 1}, 12, 1, "cuisine")),
    "risotto_lune": (risotto_lune, "Risotto du mineur", "m", False, "plat", 250, "Vingt minutes à tourner la cuillère. L'écho compte pour toi.", ["main_verte", 300], ({"champilune": 3, "ble": 2}, 13, 1, "cuisine")),
    "sirop_lune": (sirop_lune, "Sirop de lune", "m", False, "plat", 380, "Une gorgée, et l'on y voit la nuit comme en plein rêve.", ["bonne_etoile", 480], ({"larme_lune": 1, "sucre": 1}, 13, 1, "cuisine")),
}


def main(only=()):
    seuls = [a for a in only if a != "fiches"]; modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); L_ = lambda n: json.load(open(os.path.join(D, n)))
    objets, recettes, meubles, points = L_("objets.json"), L_("recettes.json"), L_("meubles.json"), L_("batiments_points.json"); sac, pose = {}, {}; F = meubles["objets"]
    for k, (fn, nom, gen, plur, typ, val, desc, eff, rec) in SAC.items():
        o = {"nom": nom, "type": typ, "valeur": val, "mesh": k, "glb": "grotte_sac", "desc": desc, "genre": gen, "mangeable": typ == "plat"}
        if plur: o["pluriel"] = True
        if eff: o["effet"] = eff
        objets[k] = o
        if rec: recettes[k] = {"mat": rec[0], "niv": rec[1], "n": rec[2], "lieu": rec[3]}
        if modeles: semer_(k); sac[k] = cfinish(fn())
    for k, (fn, nom, gen, cat, lieu, prix, niv, mat, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="grotte")
        if modeles: semer_(k); m = mfinish(fn(), wall=lieu == "mur") if lieu == "mur" else mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=niv, recette=mat, desc=desc, var=var); d.update(ex); F[k] = d
    if modeles:
        for f, ms in (("grotte_sac", sac), ("meubles_grotte", pose)): st = save_static(os.path.join(ROOT, "assets/models/%s.glb" % f), ms); print(f, len(st), "modeles :", st)
        semer_("entree"); ms, roche, p = entree(); m = merge(ms, "objet"); vertex_ao([m, roche], 20, 1.0, 0.85, ground=0.0); m.c[m.uv2[:, 1] > 0.2, 3] = 1.0; p["haut"] = round(float(m.v[:, 1].max()), 2); points["grotte"] = p; om = merge([La([(0, 0), (2.2, 0), (2.1, 0.8), (1.4, 1.7), (0, 1.9)], 0, 0, -0.1, 0, WHITE, 14, rz=0.78), La([(1.7, 1.8), (1.45, 1.95), (1.25, 2.6), (0.6, 3.1), (0, 3.15)], 0, 0, -0.18, 0, WHITE, 14, rz=0.9)], "objet")
        print("entree", save_static(os.path.join(ROOT, "assets/models/bat_grotte.glb"), {"grotte": m, "grotte_roche": roche, "grotte_ombre": om}), "haut", p["haut"]); peindre_fresque(os.path.join(ROOT, "assets/textures/fresque.png"))
    J_.ecrire(os.path.join(D, "objets.json"), objets); J_.ecrire(os.path.join(D, "recettes.json"), recettes); J_.ecrire(os.path.join(D, "meubles.json"), meubles); json.dump(points, open(os.path.join(D, "batiments_points.json"), "w"), ensure_ascii=False, indent=1)
    print(len(SAC), "objets de sac,", len(MEUBLES), "objets a poser")


if __name__ == "__main__":
    main(sys.argv[1:])
