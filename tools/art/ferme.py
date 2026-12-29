"""La ferme et les compagnons : poulailler, bergerie, ruche, paniers et jouets a poser ; oeufs, laine, miel et ce que l'on en cuisine.
Memes formes de base que jardin.py et meubles.py, mais leurs propres fichiers : les modeles plus anciens ne changent pas d'un point.

python3 tools/art/ferme.py            tout refaire (modeles et fiches)
python3 tools/art/ferme.py fiches     noms, prix, recettes, niveaux seulement
Sorties : assets/models/ferme.glb (objets de sac), meubles_ferme.glb (objets a poser), compagnie.glb (balle, abeille, parc de Brume),
et les fiches dans data/objets.json, recettes.json, meubles.json.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, put, assiette, bol, verre, blossom, cfinish, mfinish, measure, semer_, rnd, cos, sin, PI, ROOT, V1, V2, V3, VB, VJ, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, WHITE, CREAM, GOLD, METAL, EARTH  # noqa: E402
from meubles import arch_poly, round_poly, cloud_poly, z2, leaf as mleaf  # noqa: E402
from meshlib import T, Rx, Ry, Rz, ellipsoid, sweep, extrude, save_static, sdf_mesh, sd_ellipsoid, sd_capsule, sd_tube, smin, smax, F32, merge, Mesh  # noqa: E402

STRAW, STRAW_D, SOMBRE, DORE, BISCUIT = H("#EBC871"), H("#CF9F4E"), H("#4A3036"), H("#F4B93E"), H("#D79A55")
D_ = np.degrees


def planchette(w, h, d, x, y, z, zone, c=None):
    """Une petite planche a aretes vives : douze triangles, pour ce qui se repete beaucoup."""
    q = []; n = []; f = []
    for ax in range(3):
        for s in (-1, 1):
            u, v = (ax + 1) % 3, (ax + 2) % 3; b = len(q)
            for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = s; p[u] = a_; p[v] = b_; q.append(p * [w / 2, h / 2, d / 2]); k = np.zeros(3); k[ax] = s; n.append(k)
            f += [(b, b + 1, b + 2), (b, b + 2, b + 3)] if s > 0 else [(b, b + 2, b + 1), (b, b + 3, b + 2)]
    m = Mesh(np.array(q), np.array(f), np.array(n), mat="objet"); m.c[:, :3] = J_.M_.col(zone, c); return z2(m.translate(x, y + h / 2, z), zone)


def paille(cx, cz, y, rx, rz, n, L=(0.07, 0.16)):
    """Une poignee de brins de paille, couches n'importe comment."""
    out = []
    for i in range(n):
        a, r, t, l = rnd(0, 2 * PI), rnd() ** 0.5, rnd(0, PI), rnd(*L); x, z = cx + cos(a) * r * rx, cz + sin(a) * r * rz; out.append(Tu([(x - cos(t) * l / 2, y + rnd(0, 0.012), z - sin(t) * l / 2), (x + cos(t) * l / 2, y + rnd(0.004, 0.030), z + sin(t) * l / 2)], 0.0055, 0, (STRAW, STRAW_D, H("#F5DB93"))[i % 3], 3, n=2, caps=False))
    return out


def pan(w, d, x, y, z, ang, zone=1, t=0.05, rangs=4):
    """Un pan de toit en bardeaux arrondis, incline autour de l'axe des x (ang en degres)."""
    ms = []; M = T(x, y, z) @ Rx(ang)
    ms.append(B(w, t * 0.6, d, 0, -t * 0.3, d / 2, zone, r=0.012, M=None).transform(M))
    pas = d / rangs; n = max(3, int(round(w / 0.26))); lw = w / n
    for i in range(rangs):
        for k in range(n + (i % 2)):
            xx = -w / 2 + lw * (k + (0.5 if i % 2 == 0 else 0)); ww = lw * 0.97
            if i % 2 and k in (0, n): ww = lw * 0.5; xx += lw * 0.25 * (1 if k == 0 else -1)
            e = planchette(ww, 0.022, pas * 1.20, 0, 0, 0, zone).transform(T(xx, t * 0.36, pas * (i + 0.50)) @ Rx(6)); e.c[:, :3] *= rnd(0.88, 1.04); ms.append(e.transform(M))
    for m in ms: m.c[:, :3] = np.clip(m.c[:, :3], 0, 1)
    return ms


# --------------------------------------------------------------------------- objets a poser
def oeuf_forme(r, x, y, z, c, M=None):
    e = La([(0, 0), (r * 0.62, r * 0.12), (r * 0.94, r * 0.55), (r, r * 0.95), (r * 0.86, r * 1.55), (r * 0.52, r * 2.10), (0, r * 2.36)], 0, 0, 0, 0, c, 14)
    if M is not None: e.transform(M)
    return e.translate(x, y, z)


def grand_poulailler():
    """Cabane sur pattes, porte ronde, rampe, pondoir sur le cote et une girouette en forme d'oeuf."""
    ms = []; W, D, y0, h = 1.30, 1.02, 0.36, 0.72
    ms += [B(0.09, y0 + 0.10, 0.09, sx * (W / 2 - 0.05), 0, sz * (D / 2 - 0.05) - 0.18, 2, r=0.016) for sx in (-1, 1) for sz in (-1, 1)]
    ms += [B(W + 0.10, 0.06, D + 0.10, 0, y0, -0.18, 2, r=0.016)]
    for i in range(6): ms.append(B(W, h / 6 - 0.006, D, 0, y0 + 0.06 + i * h / 6, -0.18, 3, r=0.012))
    ms += [Ex([(-D / 2, 0), (D / 2, 0), (0, 0.40)], W - 0.02, 0, 0, 0, 3, bevel=0.004, M=T(0, y0 + 0.06 + h, -0.18) @ Ry(90))]
    top, half = y0 + 0.06 + h + 0.44, D / 2 + 0.16; ang = D_(np.arctan2(0.44 + 0.10, half)); L = np.hypot(half, 0.54) + 0.02
    ms += pan(W + 0.30, L, 0, top, -0.18, ang) + [m.transform(T(0, 0, -0.36) @ Ry(180)) for m in pan(W + 0.30, L, 0, top, -0.18, ang)]
    ms += [Tu([(-W / 2 - 0.16, top + 0.012, -0.18), (W / 2 + 0.16, top + 0.012, -0.18)], 0.040, 1, seg=8, n=2)]
    zf = D / 2 - 0.18
    ms += [Ex(round_poly(0.215, 0.245), 0.04, -0.20, y0 + 0.36, zf + 0.004, 2, bevel=0.012), Ex(round_poly(0.165, 0.195), 0.02, -0.20, y0 + 0.36, zf + 0.030, 0, SOMBRE, 0.004)]
    ms += [Ex(round_poly(0.115, 0.115), 0.03, 0.34, y0 + 0.50, zf + 0.004, 2, bevel=0.010), Ex(round_poly(0.085, 0.085), 0.02, 0.34, y0 + 0.50, zf + 0.022, 0, H("#FFE7A8"), 0.003, glow=0.9)] + [B(0.012, 0.17, 0.012, 0.34, y0 + 0.415, zf + 0.040, 2, r=0.003), B(0.17, 0.012, 0.012, 0.34, y0 + 0.494, zf + 0.040, 2, r=0.003)]
    # rampe et ses barreaux
    a, b = np.array([-0.20, y0 + 0.08, zf + 0.03]), np.array([-0.20, 0.03, zf + 0.72]); an = D_(np.arctan2(a[1] - b[1], b[2] - a[2])); lr = np.linalg.norm(b - a); M = T(*a) @ Rx(an)
    ms += [B(0.30, 0.035, lr, 0, -0.018, lr / 2, 2, r=0.010).transform(M)] + [B(0.30, 0.020, 0.030, 0, 0.012, lr * (k + 0.6) / 7, 0, WOOD_D, r=0.006).transform(M) for k in range(7)]
    # pondoir : un coffre a couvercle, avec trois oeufs qui depassent de la paille
    x = W / 2 + 0.18; ms += [B(0.36, 0.30, 0.66, x, y0 + 0.12, -0.18, 2, r=0.018), B(0.42, 0.035, 0.72, 0.02, 0, 0, 1, r=0.012, M=T(x, y0 + 0.445, -0.18) @ Rz(-14))]
    ms += [B(0.05, 0.12, 0.42, x + 0.185, y0 + 0.24, -0.18, 0, SOMBRE, r=0.008)] + paille(x + 0.19, -0.18, y0 + 0.25, 0.03, 0.18, 10, (0.05, 0.10)) + [oeuf_forme(0.030, x + 0.205, y0 + 0.25, -0.18 + dz, c) for dz, c in ((-0.10, H("#FFF3E0")), (0.02, H("#E8B98E")), (0.12, H("#FFF8EE")))]
    # une mangeoire, un peu de grain, et la girouette
    ms += [B(0.52, 0.10, 0.20, 0.34, 0.0, zf + 0.42, 2, r=0.018), B(0.44, 0.02, 0.13, 0.34, 0.085, zf + 0.42, 0, STRAW, r=0.006)] + [Sp(0.012, 0.009, 0.012, 0.34 + rnd(-0.2, 0.2), 0.108, zf + 0.42 + rnd(-0.05, 0.05), 0, (GOLD, STRAW_D)[i % 2], 5, 4) for i in range(16)]
    ms += [Tu([(0.40, top, -0.18), (0.40, top + 0.24, -0.18)], 0.010, 0, METAL, 6, n=2), oeuf_forme(0.050, 0.40, top + 0.22, -0.18, GOLD)] + paille(0.10, zf + 0.62, 0.004, 0.55, 0.22, 26)
    return ms


def bergerie():
    """Un abri ouvert : poteaux, grand toit, litiere de paille, rateliers et une cloche."""
    ms = []; W, D, h = 2.70, 1.70, 1.28
    ms += [B(0.12, h + (0.42 if sz < 0 else 0.0), 0.12, sx * (W / 2 - 0.06), 0, sz * (D / 2 - 0.06), 2, r=0.022) for sx in (-1, 1) for sz in (-1, 1)] + [B(0.12, h + 0.42, 0.12, 0, 0, -D / 2 + 0.06, 2, r=0.022)]
    for i in range(5): ms.append(B(W - 0.10, 0.17, 0.045, 0, 0.10 + i * 0.185, -D / 2 + 0.05, 3, r=0.012))
    for sx in (-1, 1):
        for i in range(3): ms.append(B(0.045, 0.15, D - 0.16, sx * (W / 2 - 0.05), 0.12 + i * 0.20, 0, 3, r=0.012))
        ms.append(Tu([(sx * (W / 2 - 0.06), h - 0.30, D / 2 - 0.06), (sx * (W / 2 - 0.36), h + 0.02, D / 2 - 0.06)], 0.030, 2, seg=6, n=2))
    ms += [B(W + 0.02, 0.11, 0.11, 0, h - 0.02, D / 2 - 0.06, 2, r=0.020), B(W + 0.02, 0.11, 0.11, 0, h + 0.40, -D / 2 + 0.06, 2, r=0.020)]
    ang = D_(np.arctan2(0.42, D - 0.12)); L = np.hypot(D + 0.50, 0.50); ms += pan(W + 0.42, L, 0, h + 0.60, -D / 2 - 0.22, ang, rangs=5)
    # litiere, ratelier, auge
    ms += [La([(0, 0), (1.0, 0), (0.92, 0.035), (0, 0.055)], 0, 0.0, -0.06, 0, STRAW, 22, rx=W * 0.43, rz=D * 0.38)] + paille(0, -0.06, 0.050, W * 0.42, D * 0.36, 60, (0.10, 0.22))
    ms += [B(1.10, 0.05, 0.05, -0.55, 0.86, -D / 2 + 0.24, 2, r=0.012), B(1.10, 0.05, 0.05, -0.55, 0.52, -D / 2 + 0.12, 2, r=0.012)] + [Tu([(-1.06 + k * 0.17, 0.52, -D / 2 + 0.12), (-1.06 + k * 0.17, 0.88, -D / 2 + 0.25)], 0.012, 2, seg=5, n=2) for k in range(7)]
    ms += [Sp(0.52, 0.15, 0.10, -0.55, 0.74, -D / 2 + 0.13, 0, STRAW, 16, 8)] + paille(-0.55, -D / 2 + 0.17, 0.80, 0.48, 0.06, 26, (0.10, 0.20))
    ms += [B(0.86, 0.20, 0.30, 0.72, 0.02, -D / 2 + 0.30, 2, r=0.022), B(0.76, 0.02, 0.21, 0.72, 0.195, -D / 2 + 0.30, 0, H("#8FD6EA"), r=0.004)]
    ms += [Tu([(0, h - 0.02, D / 2 - 0.06), (0, h - 0.12, D / 2 - 0.06)], 0.010, 0, WOOD_D, 5, n=2), La([(0, 0.13), (0.030, 0.125), (0.045, 0.09), (0.055, 0.03), (0.075, 0.0), (0.060, 0.004), (0, 0.02)], 0, h - 0.24, D / 2 - 0.06, 0, GOLD, 14), Sp(0.016, 0.016, 0.016, 0, h - 0.245, D / 2 - 0.06, 0, H("#C98A2E"), 7, 5)]
    # une petite pelote accrochee au poteau, pour dire qui habite la
    y = h - 0.28; ms += [Sp(0.085, 0.085, 0.05, W / 2 - 0.06, y, D / 2 + 0.03, 0, H("#FFF6E8"), 12, 8)] + [Tu([(W / 2 - 0.06 + cos(t) * 0.075, y + sin(t) * 0.075 * cos(k), D / 2 + 0.055 + 0.022 * sin(t * 2)) for t in np.linspace(0.3, 2.8, 7)], 0.008, 1, seg=5) for k in (0.0, 0.7, 1.4)]
    return ms


def ruche_bois():
    """Trois hausses peintes sur un pied, un toit pointu, et la planche d'envol."""
    ms = [B(0.06, 0.30, 0.06, sx * 0.21, 0, sz * 0.21, 2, r=0.012) for sx in (-1, 1) for sz in (-1, 1)] + [B(0.60, 0.05, 0.60, 0, 0.28, 0, 2, r=0.014)]
    for i, z in enumerate((1, 3, 1)): ms += [B(0.52, 0.215, 0.52, 0, 0.33 + i * 0.225, 0, z, r=0.030, seg=2), B(0.13, 0.026, 0.02, 0, 0.45 + i * 0.225, 0.265, 0, WOOD_D, r=0.008)]
    y = 0.33 + 3 * 0.225; ms += [La([(0, 0.34), (0.03, 0.33), (0.20, 0.14), (0.43, 0.0), (0.43, -0.035), (0, -0.02)], 0, y + 0.03, 0, 2, seg=4, M=Ry(45)), Sp(0.045, 0.045, 0.045, 0, y + 0.40, 0, 0, GOLD, 10, 7)]
    ms += [B(0.30, 0.025, 0.14, 0, 0.335, 0.32, 2, r=0.008), Ex(arch_poly(0.17, 0.055), 0.012, 0, 0.36, 0.258, 0, SOMBRE, 0.002)]
    for x, yy, r, c in ((-0.13, 0.71, 0.040, "#FF9FB2"), (0.14, 0.90, 0.034, "#FFFFFF"), (0.12, 0.60, 0.030, "#FFFFFF")):
        ms += [m.transform(T(x, yy, 0.262) @ Rx(90)) for m in blossom(0, 0, 0, r, H(c))]
    ms += [La([(0, 0), (0.05, 0), (0.055, 0.06), (0.05, 0.075), (0, 0.075)], 0.34, 0.0, 0.28, 0, H("#F6B73C"), 12), La([(0, 0), (0.046, 0), (0.046, 0.018), (0, 0.022)], 0.34, 0.075, 0.28, 0, H("#FFF1D6"), 12)]
    return ms


def panier_compagnon():
    """Un panier tresse, un gros coussin et une petite couverture pliee."""
    ms = []; n = 26
    for j in range(5):
        r, y = 0.36 + 0.012 * j, 0.035 + j * 0.036; pts = [(cos(a) * r * 1.0, y + 0.008 * sin(a * n / 2 + j * PI) + (0.0 if sin(a) < 0.72 else -0.05 * (sin(a) - 0.72) / 0.28 * j / 2), sin(a) * r * 0.80) for a in np.linspace(0, 2 * PI, 41)]; ms.append(Tu(pts, 0.024, 2, seg=6, caps=False))
    ms += [La([(0, 0), (0.95, 0), (1.0, 0.03), (0, 0.03)], 0, 0.0, 0, 2, seg=24, rx=0.36, rz=0.29), z2(ellipsoid((0.325, 0.075, 0.255), (0, 0.105, 0), 22, 9, "objet", M_col(1)), 1), Sp(0.022, 0.014, 0.022, 0, 0.176, 0, 3, seg=9, rings=5)]
    ms += [B(0.24, 0.035, 0.17, -0.12, 0.165, -0.12, 3, r=0.016, seg=2, M=Ry(18)), B(0.22, 0.030, 0.15, -0.12, 0.196, -0.12, 0, CREAM, r=0.014, seg=2, M=Ry(18))]
    return ms


def M_col(zone): return J_.M_.col(zone, None)


def gamelles():
    ms = [B(0.52, 0.045, 0.27, 0, 0, 0, 2, r=0.020, seg=2)]
    for x, c in ((-0.125, H("#A8683C")), (0.125, H("#8FD6EA"))): ms += [La([(0, 0), (0.112, 0), (0.098, 0.062), (0.084, 0.066), (0.074, 0.024), (0, 0.020)], x, 0.043, 0, 1, seg=20), La([(0, 0), (0.080, 0), (0, 0.010 if x < 0 else 0.001)], x, 0.088, 0, 0, c, 18)]
    ms += [Sp(0.016, 0.012, 0.016, -0.125 + rnd(-0.05, 0.05), 0.100, rnd(-0.05, 0.05), 0, (H("#A8683C"), H("#C48A50"))[i % 2], 6, 4) for i in range(14)] + [m.transform(T(0, 0.022, 0.138) @ Rx(90)) for m in [St(0.026, 0, 0, 0, 0, GOLD, 0.010)]]
    return ms


def tunnel_jeu():
    ms = []; L, r = 1.30, 0.27
    for k in range(9):
        z = -L / 2 + L * k / 8; a = np.linspace(-0.14 * PI, 1.14 * PI, 19); ms.append(Tu([(cos(t) * r, r * 0.92 + sin(t) * r * 0.98 - 0.02, z) for t in a], 0.020 if k in (0, 8) else 0.013, 2 if k in (0, 8) else 3, seg=6))
    n, m_ = 18, 16; V, Fs = [], []
    for k in range(m_ + 1):
        z = -L / 2 + L * k / m_; q = r * (1.0 - 0.035 * (0.5 - 0.5 * cos(2 * PI * 8 * k / m_ * 1.0)))
        for i in range(n + 1): t = -0.14 * PI + 1.28 * PI * i / n; V.append((cos(t) * q, r * 0.92 + sin(t) * q * 0.98 - 0.02, z))
    for k in range(m_):
        for i in range(n): a, b, c, d = k * (n + 1) + i, k * (n + 1) + i + 1, (k + 1) * (n + 1) + i, (k + 1) * (n + 1) + i + 1; Fs += [(a, b, c), (b, d, c), (a, c, b), (b, c, d)]
    v = np.array(V, float); half = len(Fs); Fs = np.array(Fs); up = Fs[np.arange(half) % 4 < 2]; dn = Fs[np.arange(half) % 4 >= 2] + len(v); me = Mesh(np.vstack([v * [1.0, 1.0, 1.0], v]), np.vstack([up, dn])); me.recompute_normals(); me.mat = "objet"
    z = v[:, 2]; band = np.where((np.floor((z + L / 2) / L * 8).astype(int)) % 2 == 0, 1, 3); band = np.concatenate([band, band]); me.c[:, :3] = M_col(1); me = z2(me, 1); me.uv2[:, 0] = band; ms.append(me)
    return ms + [B(0.50, 0.02, L * 0.98, 0, 0, 0, 1, r=0.006), Tu([(0, r * 1.86, L / 2 - 0.02), (0.0, r * 1.50, L / 2 + 0.03)], 0.004, 0, WHITE, 4, n=2), Sp(0.036, 0.036, 0.036, 0, r * 1.44, L / 2 + 0.035, 0, GOLD, 10, 7)]


def pouf_mouton():
    """Un mouton trop bien nourri : on s'assoit dessus, il a l'habitude."""
    ms = []; rng = np.random.default_rng(5)
    ms += [z2(ellipsoid((0.24, 0.155, 0.27), (0, 0.235, 0), 20, 12, "objet", M_col(1)), 1)]
    for a in np.arange(11) * 2 * PI / 11: ms.append(z2(ellipsoid((0.088, 0.085, 0.088), (cos(a) * 0.205, 0.235 + 0.022 * sin(a * 3), sin(a) * 0.235), 10, 7, "objet", M_col(1)), 1))
    ms += [Cy(0.034, 0.038, 0.19, sx * 0.13, 0, sz * 0.15, 3, seg=9) for sx in (-1, 1) for sz in (-1, 1)] + [Sp(0.085, 0.080, 0.075, 0, 0.275, 0.300, 3, seg=14, rings=9)] + [Sp(0.040, 0.018, 0.026, sx * 0.098, 0.300, 0.285, 3, seg=9, rings=6) for sx in (-1, 1)]
    ms += [Sp(0.013, 0.016, 0.008, sx * 0.036, 0.288, 0.369, 0, SOMBRE, 8, 6) for sx in (-1, 1)] + [Sp(0.055, 0.040, 0.050, 0, 0.352, 0.290, 1, seg=11, rings=7), Sp(0.034, 0.030, 0.032, 0.040, 0.340, 0.292, 1, seg=9, rings=6), Sp(0.034, 0.030, 0.032, -0.040, 0.340, 0.292, 1, seg=9, rings=6)]
    return ms


def tapis_laine():
    """Un tapis de grosse laine : des mailles bien rondes, et des franges."""
    ms = [B(1.90, 0.022, 1.30, 0, 0, 0, 1, r=0.010)]
    for j in range(9):
        z = -0.56 + j * 0.14; zc = (1, 3, 1, 2, 1, 2, 1, 3, 1)[j]; pts = [(-0.90 + 1.80 * k / 40, 0.024 + 0.006 * (k % 2), z + 0.026 * (1 if k % 2 else -1)) for k in range(41)]; ms.append(Tu(pts, 0.020, zc, seg=5, caps=True))
    for s in (-1, 1): ms += [Tu([(s * 0.94, 0.012, -0.60 + k * 0.092), (s * 1.00, 0.010, -0.60 + k * 0.092 + rnd(-0.015, 0.015)), (s * 1.045, 0.006, -0.60 + k * 0.092 + rnd(-0.02, 0.02))], 0.0085, 0, CREAM, 5, n=3) for k in range(14)]
    return ms


def bougies_miel():
    """Trois bougies de cire sur une planchette, et un petit pot de miel."""
    ms = [La([(0, 0), (0.20, 0), (0.205, 0.018), (0, 0.022)], 0, 0, 0, 2, seg=22)]
    for x, z, r, h in ((-0.07, -0.03, 0.040, 0.19), (0.055, -0.065, 0.034, 0.13), (0.02, 0.075, 0.036, 0.085)):
        ms += [Cy(r, r, h, x, 0.020, z, 0, H("#F7C560"), 12)] + [La([(r + 0.0005, 0), (r + 0.004, 0.009), (r + 0.0005, 0.018)], x, 0.030 + k * 0.021, z, 0, H("#EBAE3E"), 6) for k in range(int((h - 0.03) / 0.021))] + [Tu([(x, h + 0.02, z), (x, h + 0.034, z)], 0.003, 0, SOMBRE, 4, n=2), z2(ellipsoid((0.011, 0.022, 0.011), (x, h + 0.052, z), 9, 7, "objet", H("#FFE49A")), 0, 1.0)]
    return ms + put(miel(), -0.115, 0.022, 0.075, 0.52)


def abreuvoir():
    ms = [B(1.16, 0.09, 0.46, 0, 0.06, 0, 2, r=0.020)] + [B(1.20, 0.24, 0.055, 0, 0.12, s * 0.225, 2, r=0.016) for s in (-1, 1)] + [B(0.055, 0.24, 0.46, s * 0.575, 0.12, 0, 2, r=0.016) for s in (-1, 1)] + [B(0.10, 0.10, 0.52, s * 0.40, 0, 0, 0, WOOD_D, r=0.016) for s in (-1, 1)]
    ms += [B(1.10, 0.02, 0.40, 0, 0.305, 0, 0, H("#8FD6EA"), r=0.004)] + [B(0.09, 0.78, 0.09, -0.46, 0.0, -0.32, 1, r=0.016), Sp(0.060, 0.045, 0.060, -0.46, 0.80, -0.32, 3), Tu([(-0.46, 0.66, -0.30), (-0.46, 0.67, -0.12), (-0.46, 0.60, -0.07)], 0.022, 0, METAL, 7, n=7), Tu([(-0.46, 0.72, -0.36), (-0.40, 0.92, -0.42), (-0.36, 0.96, -0.43)], 0.014, 0, METAL, 6, n=5)]
    return ms + [La([(0, 0), (r, 0), (r, 0.003), (0, 0.003)], x, 0.3265, z, 0, WHITE, 12) for x, z, r in ((0.22, 0.05, 0.030), (0.10, -0.08, 0.022))] + [mleaf(0.09, 0.03, T(0.30, 0.330, -0.06) @ Ry(a), H("#6E9C4E")) for a in (20, 200)]


# --------------------------------------------------------------------------- objets de sac
def oeuf(): return [oeuf_forme(0.052, 0, 0.0, 0, H("#FFF3E0"))] + [Sp(0.0045, 0.0045, 0.002, cos(a) * 0.049, y, sin(a) * 0.049, 0, H("#E3B98E"), 6, 4) for a, y in ((1.2, 0.05), (1.7, 0.035), (0.8, 0.07), (2.1, 0.066))]
def oeuf_dore(): return [oeuf_forme(0.052, 0, 0, 0, H("#FFCB3D"))] + [St(0.017, cos(a) * 0.050, y, sin(a) * 0.050, 0, H("#FFF3B8"), 0.006, Ry(90 - D_(a))) for a, y in ((1.5, 0.055), (0.6, 0.040), (2.5, 0.070))]


def laine():
    ms = [Sp(0.082, 0.080, 0.082, 0, 0.080, 0, 0, H("#FFF8EC"), 16, 11)]
    for k, (ax, c) in enumerate(((0, "#FFFFFF"), (62, "#FFF3E0"), (118, "#FFFFFF"))):
        for d in (-0.030, 0.0, 0.030): r = np.sqrt(0.084 ** 2 - d ** 2); ms.append(Tu([(cos(t) * r, sin(t) * r, d) for t in np.linspace(0, 2 * PI, 23)], 0.0075, 0, H(c), 5, caps=False).transform(T(0, 0.080, 0) @ Rz(ax) @ Rx(ax * 0.7)))
    return ms + [Tu([(0.05, 0.012, 0.05), (0.10, 0.008, 0.075), (0.125, 0.008, 0.03), (0.155, 0.008, 0.055)], 0.0075, 0, WHITE, 5, n=12)]


def miel():
    ms = [La([(0, 0), (0.058, 0), (0.074, 0.030), (0.074, 0.082), (0.056, 0.104), (0.056, 0.112), (0, 0.112)], 0, 0, 0, 0, H("#F6AE2D"), 18), La([(0.060, 0.0), (0.066, 0.006), (0.066, 0.020), (0, 0.026)], 0, 0.108, 0, 0, H("#FFF1D6"), 18)]
    ms += [Ex(round_poly(0.030, 0.026), 0.006, 0, 0.056, 0.073, 0, WHITE, 0.002), Sp(0.012, 0.009, 0.004, 0, 0.056, 0.079, 0, H("#FFC93C"), 9, 6)] + [B(0.004, 0.018, 0.003, x, 0.047, 0.0815, 0, SOMBRE, r=0.001) for x in (-0.004, 0.004)] + [Tu([(0.02, 0.128, 0.0), (0.055, 0.200, 0.01)], 0.006, 0, WOOD_L, 6, n=2), Sp(0.019, 0.025, 0.019, 0.060, 0.212, 0.012, 0, WOOD_L, 10, 7)]
    return ms


def omelette(): return assiette(0.140, c2="#FFD35C") + [La([(0, 0), (0.100, 0), (0.106, 0.016), (0.080, 0.036), (0, 0.044)], 0, 0.012, 0, 0, H("#FFCF4A"), 20, rx=1.0, rz=0.62)] + [Sp(0.013, 0.008, 0.011, x, 0.050 - abs(x) * 0.12, z, 0, H(c), 7, 5) for x, z, c in ((-0.04, 0.012, "#E9D3B4"), (0.01, -0.016, "#C98A5C"), (0.045, 0.014, "#E9D3B4"))] + [Tu([(x, 0.052 - abs(x) * 0.12, z), (x + 0.020, 0.054 - abs(x) * 0.12, z + 0.006)], 0.0030, 0, H("#5E9C4E"), 4, n=2) for x, z in ((-0.06, -0.006), (-0.02, 0.022), (0.02, 0.006), (0.06, -0.008))]


def madeleines():
    ms = assiette(0.140, c2="#F2A3B0")
    for k, (x, z, a) in enumerate(((-0.050, 0.030, 20), (0.050, 0.028, -25), (0.0, -0.045, 90), (0.0, 0.012, 60))):
        y = 0.014 if k < 3 else 0.046; M = T(x, y, z) @ Ry(a); ms += [Sp(0.028, 0.016, 0.050, 0, 0.012, 0, 0, H("#EDB45F"), 12, 7).transform(M)] + [Tu([(dx * 0.4, 0.024, -0.042), (dx, 0.029, 0.0), (dx * 0.7, 0.023, 0.042)], 0.0040, 0, H("#D99344"), 5, n=6).transform(M) for dx in (-0.017, -0.006, 0.006, 0.017)]
    return ms


def flan(): return assiette(0.130, c2="#C98A5C") + [La([(0, 0), (0.078, 0), (0.060, 0.060), (0, 0.060)], 0, 0.012, 0, 0, H("#FFE3A3"), 22), La([(0, 0), (0.061, -0.004), (0.058, 0.007), (0, 0.009)], 0, 0.070, 0, 0, H("#B5662B"), 22)] + [Tu([(cos(a) * 0.058, 0.074, sin(a) * 0.058), (cos(a) * 0.068, 0.060 - l, sin(a) * 0.068), (cos(a) * 0.070, 0.052 - l, sin(a) * 0.070)], 0.0070, 0, H("#B5662B"), 6, n=5) for a, l in ((0.4, 0.008), (1.6, 0.020), (2.9, 0.012), (4.2, 0.018), (5.4, 0.006))] + [Sp(0.013, 0.013, 0.013, 0, 0.090, 0, 0, H("#E0475A"), 9, 7)]
def quiche(): return assiette(0.150, c2="#8DB87A") + [La([(0, 0), (0.105, 0), (0.122, 0.036), (0.113, 0.040), (0.100, 0.032), (0, 0.030)], 0, 0.012, 0, 0, H("#D99A4E"), 24), La([(0, 0.002), (0.100, 0), (0, 0.005)], 0, 0.045, 0, 0, H("#FFDD84"), 22)] + [La([(0.006, 0), (0.017, 0), (0.017, 0.006), (0.006, 0.006)], x, 0.048, z, 0, H("#9CC56A"), 10) for x, z in ((-0.05, 0.02), (0.03, 0.05), (0.055, -0.02), (-0.015, -0.055), (0.0, 0.005))]
def pain_epices(): return assiette(0.140, c2="#F5A83C") + [B(0.105, 0.075, 0.150, 0, 0.012, 0, 0, H("#9C5A2C"), r=0.018, seg=2), B(0.108, 0.012, 0.152, 0, 0.080, 0, 0, H("#C27A3C"), r=0.006, seg=2)] + [St(0.026, 0, 0.096, z, 0, WHITE, 0.006, Rx(-90)) for z in (-0.040, 0.030)] + [Tu([(-0.045, 0.094, -0.066 + 0.022 * k), (0.045, 0.094, -0.066 + 0.022 * k + 0.008)], 0.0022, 0, WHITE, 4, n=2) for k in (0, 6)]
def tisane_miel(): return [La([(0, 0), (0.036, 0), (0.054, 0.024), (0.060, 0.084), (0.055, 0.084), (0.048, 0.030), (0, 0.022)], 0, 0.014, 0, 0, H("#FFE7C2"), 20), La([(0, 0), (0.092, 0.004), (0.094, 0.010), (0, 0.008)], 0, 0, 0, 0, H("#FFE7C2"), 22), La([(0, 0), (0.0545, 0), (0, 0.001)], 0, 0.086, 0, 0, H("#E9A23B"), 18), Tu([(0.056, 0.084, 0), (0.090, 0.078, 0), (0.088, 0.044, 0), (0.054, 0.040, 0)], 0.0075, 0, H("#FFE7C2"), 6, n=11)] + [m.translate(-0.012, 0.088, 0.006) for m in blossom(0, 0, 0, 0.022, H("#FFFFFF"))] + [Sp(0.016, 0.012, 0.012, 0.068, 0.016, 0.042, 0, H("#F6AE2D"), 8, 5)]


def biscuit_os():
    """Une friandise pour compagnon : un os en biscuit, une etoile au milieu."""
    ms = [B(0.120, 0.022, 0.040, 0, 0.004, 0, 0, BISCUIT, r=0.010, seg=2)] + [Cy(0.026, 0.026, 0.022, sx * 0.064, 0.004, sz * 0.020, 0, BISCUIT, 14) for sx in (-1, 1) for sz in (-1, 1)] + [St(0.018, 0, 0.030, 0, 0, H("#FFF1D6"), 0.006, Rx(-90))]
    return ms + [m.transform(T(0.02, 0.026, 0.05) @ Ry(48)) for m in [B(0.120, 0.022, 0.040, 0, 0.004, 0, 0, H("#C98A48"), r=0.010, seg=2)] + [Cy(0.026, 0.026, 0.022, sx * 0.064, 0.004, sz * 0.020, 0, H("#C98A48"), 14) for sx in (-1, 1) for sz in (-1, 1)]]


# --------------------------------------------------------------------------- a cote : jouet, abeille, parc
def balle(): return [Sp(0.052, 0.052, 0.052, 0, 0, 0, 0, H("#FF7D6B"), 16, 11), La([(0.0525, -0.012), (0.0545, 0), (0.0525, 0.012)], 0, 0, 0, 0, WHITE, 18)] + [St(0.022, 0, 0, 0.050, 0, GOLD, 0.008), St(0.022, 0, 0, -0.050, 0, GOLD, 0.008)]


def abeille():
    ms = [Sp(0.030, 0.026, 0.040, 0, 0, 0, 0, H("#FFC93C"), 10, 7)] + [La([(0.026, 0), (0.0305, 0.004), (0.026, 0.008)], 0, 0, 0, 0, SOMBRE, 9, M=T(0, 0, z) @ Rx(90)) for z in (-0.018, 0.006)] + [Sp(0.019, 0.018, 0.017, 0, 0.004, 0.044, 0, SOMBRE, 8, 6)]
    return ms + [z2(ellipsoid((0.026, 0.0035, 0.015), (0, 0, 0), 8, 4, "objet", H("#E9F6FF")).transform(T(s * 0.026, 0.028, -0.002) @ Rz(s * 28) @ Ry(-s * 22))) for s in (-1, 1)] + [Sp(0.0042, 0.0052, 0.0030, s * 0.009, 0.010, 0.058, 0, WHITE, 5, 4) for s in (-1, 1)]


def parc():
    """Le coin des compagnons, chez Brume : un tapis rond, une petite barriere basse et des coussins."""
    ms = [La([(0, 0), (0.80, 0), (0.84, 0.010), (0.80, 0.020), (0, 0.020)], 0, 0, 0, 0, H("#F6C6CF"), 32), La([(0, 0.001), (0.56, 0), (0.60, 0.004), (0, 0.006)], 0, 0.020, 0, 0, H("#FFF1E2"), 30)]
    n = 15
    for k in range(n):
        a = -0.22 * PI + 1.44 * PI * k / (n - 1) + PI; x, z = cos(a + PI / 2 + PI) * 0.92, sin(a + PI / 2 + PI) * 0.92; ms += [B(0.050, 0.30, 0.050, x, 0, z, 0, WHITE, r=0.012, M=None), Sp(0.036, 0.036, 0.036, x, 0.32, z, 0, (H("#F2A3B0"), H("#8FD6EA"), GOLD)[k % 3], 9, 6)]
    for y in (0.11, 0.24): ms.append(Tu([(cos(t) * 0.92, y, sin(t) * 0.92) for t in [(-0.22 * PI + 1.44 * PI * k / 40 + PI) + PI / 2 + PI for k in range(41)]], 0.016, 0, WHITE, 6))
    for x, z, c, r in ((-0.38, -0.30, "#8FC7E8", 0.24), (0.36, -0.34, "#F7D679", 0.22), (0.02, 0.05, "#B9A5E8", 0.21)): ms += [Sp(r, 0.055, r * 0.86, x, 0.060, z, 0, H(c), 18, 8), Sp(0.018, 0.010, 0.018, x, 0.112, z, 0, WHITE, 7, 5)]
    return ms + put(balle(), 0.46, 0.074, 0.16, 1.0) + put(gamelles(), -0.44, 0.02, 0.24, 0.72, Ry(30))


# --------------------------------------------------------------------------- fiches
VT = [["#E9806E", "#C79A6B", "#FFF1D6"], ["#7FA9C9", "#A87B55", "#FFFFFF"], ["#8DB87A", "#E6C9A0", "#FFE7C2"], ["#B9A5EE", "#8A6248", "#FFE08A"]]
VC = [["#F2A3B0", "#D9A96C", "#FFD35C"], ["#8FC7E8", "#C79A6B", "#FFF1D6"], ["#A9D8A0", "#E6C9A0", "#FF8D78"], ["#B9A5EE", "#A87B55", "#FFE08A"]]
VR = [["#FFD979", "#C79A6B", "#FFF8EC"], ["#8FC7E8", "#A87B55", "#FFFFFF"], ["#F2A3B0", "#E6C9A0", "#FFF1D6"], ["#A9D8A0", "#8A6248", "#FFE7A8"]]
VM = [["#FFF8EC", "#E6C9A0", "#6B5560"], ["#D9D3E8", "#C79A6B", "#4A4378"], ["#FFD9E0", "#E6C9A0", "#A85A6B"], ["#C9ECDD", "#C79A6B", "#4F7A6B"]]
VL_ = [["#FFF3E0", "#8FC7E8", "#F2A3B0"], ["#D9D3E8", "#B9A5EE", "#FFD35C"], ["#E9F3DC", "#8DB87A", "#E9806E"], ["#6F7FB0", "#FFF1D6", "#FFD35C"]]
#  id: (forme, nom, genre, categorie, lieu, prix, niveau, recette, couleurs, description, autres champs)
MEUBLES = {
    "grand_poulailler": (grand_poulailler, "Grand poulailler", "m", "ferme", "dehors", 1900, 9, {"bois": 16, "fibre": 12, "caillou": 4}, VT, "Quatre poules y tiennent à l'aise. Cinq, elles se disputeraient la fenêtre.", dict(ferme=dict(espece="poule", place=4))),
    "bergerie": (bergerie, "Bergerie", "f", "ferme", "dehors", 3600, 8, {"bois": 28, "fibre": 16, "caillou": 10}, VT, "Un toit pour trois moutons, avec vue sur l'herbe.", dict(ferme=dict(espece="mouton", place=3))),
    "ruche_bois": (ruche_bois, "Ruche à étages", "f", "ferme", "dehors", 2600, 13, {"bois": 12, "fibre": 6, "argile": 6}, VR, "Mille locataires, et pas une plainte. Elles aiment les fleurs toutes proches.", dict(ferme=dict(espece="abeille", place=2))),
    "abreuvoir": (abreuvoir, "Abreuvoir", "m", "ferme", "dehors", 220, 6, {"bois": 8, "minerai": 1}, VT, "On y boit, on s'y regarde, on y boit encore.", {}),
    "panier_compagnon": (panier_compagnon, "Panier de compagnon", "m", "ferme", "partout", 90, 3, {"fibre": 6, "branche": 4}, VC, "Trop petit pour toi. Ne vérifie pas.", dict(rond=True, rayon=0.34, dodo=1)),
    "gamelles": (gamelles, "Gamelles", "f", "ferme", "partout", 60, 3, {"argile": 3}, VC, "Une pour manger, une pour éclabousser.", dict(petit=True, pluriel=True)),
    "tunnel_jeu": (tunnel_jeu, "Tunnel à cachettes", "m", "ferme", "partout", 190, 4, {"fibre": 8, "branche": 4}, VC, "On entre d'un côté. La suite est une surprise.", {}),
    "pouf_mouton": (pouf_mouton, "Pouf mouton", "m", "assise", "partout", 420, 8, {"laine": 3, "bois": 2}, VM, "Il ne bêle que si l'on se relève trop vite.", dict(rond=True, rayon=0.27, assise=[[0, 0, 0, 0.125]])),
    "tapis_laine": (tapis_laine, "Tapis de grosse laine", "m", "tapis", "dedans", 480, 8, {"laine": 4}, VL_, "Tricoté serré, un soir où il neigeait.", dict(plat=True)),
    "bougies_miel": (bougies_miel, "Bougies de cire", "f", "lumiere", "partout", 260, 11, {"miel": 1, "fibre": 1, "bois": 1}, VR, "Elles sentent le miel, et un peu les vacances.", dict(petit=True, rond=True, pluriel=True, lum=[0, 0.24, 0, 0.55, 2.4, "#ffd48a"])),
}
# deux objets qui n'etaient que des decors, et qui servent maintenant : meme modele, meme prix
REPRIS = {
    "poulailler": dict(nom="Petit poulailler", cat="ferme", desc="Deux poules y vivent à l'aise. À trois, elles se disputeraient la fenêtre.", ferme=dict(espece="poule", place=2)),
    "ruche": dict(cat="ferme", desc="Elles travaillent dur, surtout s'il y a des fleurs tout près.", ferme=dict(espece="abeille", place=1)),
}
#  id: (forme, nom, genre, pluriel, type, valeur, description, effet, recette)
SAC = {
    "oeuf": (oeuf, "Œuf", "m", False, "produit", 26, "Pondu ce matin, avec beaucoup de commentaires.", None, None),
    "oeuf_dore": (oeuf_dore, "Œuf doré", "m", False, "produit", 320, "La poule jure qu'elle ne sait pas comment elle a fait.", None, None),
    "laine": (laine, "Laine", "f", False, "produit", 85, "Un nuage qui aurait fait des études.", None, None),
    "miel": (miel, "Miel", "m", False, "produit", 120, "Trois mille fleurs, une seule cuillère.", None, None),
    "biscuit_os": (biscuit_os, "Biscuits de compagnon", "m", True, "produit", 30, "Tous les compagnons les adorent. Toi, tu as juste vérifié qu'ils étaient bons.", None, ({"farine": 1, "carotte": 1}, 3, 3, "conserve")),
    "omelette": (omelette, "Omelette aux champignons", "f", False, "plat", 120, "On la retourne, on retient son souffle, on applaudit.", ["pied_leger", 240], ({"oeuf": 2, "champignon": 1}, 6, 1, "cuisine")),
    "flan": (flan, "Flan au caramel", "m", False, "plat", 190, "Il tremble quand on le regarde. C'est un timide.", ["patience", 240], ({"oeuf": 2, "sucre": 1}, 6, 1, "cuisine")),
    "madeleines": (madeleines, "Madeleines", "f", True, "plat", 240, "Une bouchée, et te voilà en plein souvenir.", ["bonne_etoile", 240], ({"oeuf": 1, "farine": 1, "sucre": 1}, 7, 1, "cuisine")),
    "quiche": (quiche, "Quiche aux poireaux", "f", False, "plat", 235, "Elle va bien avec tout, surtout avec une deuxième part.", ["main_verte", 240], ({"oeuf": 2, "poireau": 1, "farine": 1}, 8, 1, "cuisine")),
    "pain_epices": (pain_epices, "Pain d'épices", "m", False, "plat", 330, "Il sent décembre, même en juillet.", ["bonne_etoile", 360], ({"miel": 1, "farine": 1, "oeuf": 1}, 11, 1, "cuisine")),
    "tisane_miel": (tisane_miel, "Tisane au miel", "f", False, "plat", 230, "À boire en regardant pleuvoir.", ["patience", 360], ({"miel": 1, "marguerite": 1}, 11, 1, "cuisine")),
}


def main(only=()):
    modeles = list(only) != ["fiches"]; D = os.path.join(ROOT, "data"); L_ = lambda n: json.load(open(os.path.join(D, n)))
    objets, recettes, meubles = L_("objets.json"), L_("recettes.json"), L_("meubles.json"); sac, pose = {}, {}; F = meubles["objets"]
    for k, (fn, nom, gen, plur, typ, val, desc, eff, rec) in SAC.items():
        o = {"nom": nom, "type": typ, "valeur": val, "mesh": k, "glb": "ferme", "desc": desc, "genre": gen, "mangeable": typ == "plat"}
        if plur: o["pluriel"] = True
        if eff: o["effet"] = eff
        objets[k] = o
        if rec: recettes[k] = {"mat": rec[0], "niv": rec[1], "n": rec[2], "lieu": rec[3]}
        if modeles: semer_(k); sac[k] = cfinish(fn())
    for k, (fn, nom, gen, cat, lieu, prix, niv, mat, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="ferme")
        if modeles: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=niv, recette=mat, desc=desc, var=var); d.update(ex); F[k] = d
    for k, d in REPRIS.items(): F[k].update(d)
    if modeles:
        a_cote = {}
        for k, fn in (("balle", balle), ("abeille", abeille), ("parc", parc)): semer_(k); a_cote[k] = cfinish(fn()) if k != "parc" else mfinish(fn())
        for f, ms in (("ferme", sac), ("meubles_ferme", pose), ("compagnie", a_cote)): st = save_static(os.path.join(ROOT, "assets/models/%s.glb" % f), ms); print(f, len(st), "modeles :", st)
    J_.ecrire(os.path.join(D, "objets.json"), objets); J_.ecrire(os.path.join(D, "recettes.json"), recettes); J_.ecrire(os.path.join(D, "meubles.json"), meubles)
    print(len(SAC), "objets de sac,", len(MEUBLES), "objets a poser")


if __name__ == "__main__":
    main(sys.argv[1:])
