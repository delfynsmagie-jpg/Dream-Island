"""La grotte sous l'ile : huit salles creusees dans la roche, et tout ce qui y brille.

python3 tools/art/grotte.py salles      la roche des salles (assets/models/grotte.glb) ; le reste est dans grotte_decor.py
Chaque salle est un creux dans un bloc de roche (champ de distance), maille puis allege. Le bord avant est bas : la camera
regarde de la. Le meme champ donne la carte des obstacles : on ne traverse donc jamais ce que l'on voit.
"""
import json
import os
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meshlib import F32, GLB, Mesh, T, Rx, Ry, Rz, S, hexc, merge, mixc, save_static, sdf_mesh, sd_capsule, sd_ellipsoid, smax, smin, smoothstep, sweep, ellipsoid, lathe, extrude, bezier  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
H = hexc
PI = np.pi
PAS = 0.25                               # carte des obstacles : une valeur tous les 25 cm


# --------------------------------------------------------------------------- bruit et formes a plat
_G = {}


def bruit(p, taille, graine, octaves=2):
    """Bruit doux dans l'espace, entre -1 et 1. « taille » : longueur d'une bosse, en metres."""
    out = np.zeros(len(p)); amp, tot = 1.0, 0.0
    for o in range(octaves):
        k = (graine, o)
        if k not in _G: _G[k] = np.random.default_rng(graine * 31 + o).uniform(-1, 1, (24, 24, 24))
        q = p / (taille / 2 ** o); out += amp * ndi.map_coordinates(_G[k], [q[:, 0], q[:, 1], q[:, 2]], order=2 if False else 1, mode="grid-wrap"); tot += amp; amp *= 0.5
    return out / tot


def bruit2(x, z, taille, graine, octaves=2):
    return bruit(np.stack([x, np.full_like(x, 7.3), z], -1), taille, graine, octaves)


def ell2(x, z, cx, cz, rx, rz, a=0.0):
    c, s = np.cos(np.radians(a)), np.sin(np.radians(a)); u, v = (x - cx) * c + (z - cz) * s, -(x - cx) * s + (z - cz) * c
    k0 = np.hypot(u / rx, v / rz); k1 = np.hypot(u / rx ** 2, v / rz ** 2); return k0 * (k0 - 1.0) / (k1 + 1e-9)


def cap2(x, z, ax, az, bx, bz, r0, r1=None):
    r1 = r0 if r1 is None else r1; dx, dz = bx - ax, bz - az; t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz + 1e-9), 0, 1); return np.hypot(x - ax - t * dx, z - az - t * dz) - (r0 + (r1 - r0) * t)


# --------------------------------------------------------------------------- les salles
# creux : ellipses (x, z, rayon x, rayon z, angle) ; sorties : nom -> (x, z du seuil dans la paroi, angle vers dehors en degres : 0 = devant, 90 = droite, 180 = fond)
# haut : hauteur des parois du fond ; avant : hauteur du rebord de devant ; monte : bosses et creux du sol (x, z, rayon, hauteur)
SALLES = {
    "seuil": dict(creux=[(0, 0.2, 5.6, 3.9, 0), (-3.4, -1.6, 3.1, 2.5, 12), (3.4, -1.5, 3.0, 2.5, -14)], haut=3.6, graine=3,
                  sorties={"": (0.0, 4.1, 0), "galerie": (-4.7, -3.5, 214), "cristaux": (4.6, -3.4, 146), "secret_flair": (-6.35, 0.3, 270)}, monte=[(-4.2, -2.4, 2.2, 0.16), (4.4, -2.0, 2.2, 0.12)], garde=[(0.0, -3.4, 2.1)]),
    "galerie": dict(creux=[(0.5, 0.0, 7.6, 4.3, 4), (-5.6, -1.2, 4.0, 3.4, 0), (6.0, -0.6, 3.6, 3.2, 0), (0.6, -3.0, 3.6, 2.6, 0)], haut=3.9, graine=11,
                    sorties={"seuil": (9.3, -0.4, 92), "lac": (-9.0, -1.6, 262), "secret_echo": (0.7, -5.5, 180)}, monte=[(0.6, -3.6, 2.8, 0.34), (-6.4, -1.8, 2.4, 0.26), (6.4, 0.2, 2.6, -0.10)],
                    garde=[(3.0, -4.0, 1.5), (-2.9, -2.5, 0.9), (-1.7, -3.2, 0.9)]),
    "lac": dict(creux=[(0, 0.0, 8.6, 5.2, 0), (-6.0, 0.8, 3.6, 3.2, 0), (6.2, 0.2, 3.6, 3.4, 0), (0.2, -3.6, 5.0, 2.6, 0)], haut=4.4, graine=17,
                sorties={"galerie": (-9.3, 0.7, 268), "cristaux": (9.4, -0.2, 90), "secret_cascade": (0.4, -6.0, 180)}, monte=[(-7.0, 0.8, 2.2, 0.18), (7.0, 0.2, 2.2, 0.20)],
                lac=[(0.3, -1.7, 5.3, 3.0, 0), (2.6, 0.2, 2.6, 1.7, -12)], gue=[(-4.9, -1.4), (-3.6, -2.2), (-2.3, -2.6), (-0.9, -3.3), (0.3, -4.0), (0.4, -5.2)], ilot=(1.7, -1.5, 1.15), garde=[(0.4, -5.4, 2.0)]),
    "cristaux": dict(creux=[(0, -0.2, 7.4, 4.9, 0), (-5.4, 0.4, 3.4, 3.2, 0), (5.6, 0.6, 3.4, 3.0, 0), (0, -3.8, 4.2, 2.8, 0)], haut=4.6, graine=23,
                     sorties={"lac": (-8.5, 0.4, 268), "seuil": (8.7, 0.8, 92), "nid": (0.0, -6.3, 180)}, monte=[(0, -4.6, 3.0, 0.42), (-5.8, 0.0, 2.2, 0.12), (6.0, 0.4, 2.4, 0.16)],
                     garde=[(-5.0, 1.9, 1.1), (-3.4, -3.0, 1.1), (4.0, -1.9, 1.1), (1.75, -5.3, 1.2)]),
    "nid": dict(creux=[(0, 0.0, 5.6, 4.0, 0), (0, -2.4, 3.6, 2.6, 0)], haut=4.8, graine=29, sorties={"cristaux": (5.7, 0.2, 92)}, monte=[(0, -2.4, 2.9, 0.55)], garde=[(0.0, -2.4, 2.0)]),
    "secret_flair": dict(creux=[(0, 0, 2.9, 2.4, 0)], haut=2.9, graine=37, sorties={"seuil": (2.95, 0.1, 90)}, monte=[(0.0, -1.65, 1.7, 0.18)], garde=[(0.0, -1.65, 1.0)]),
    "secret_echo": dict(creux=[(0, 0, 3.1, 2.5, 0)], haut=3.0, graine=41, sorties={"galerie": (-3.1, 0.2, 270)}, monte=[(0.0, -1.75, 1.8, 0.20)], garde=[(0.0, -1.75, 1.0)]),
    "secret_cascade": dict(creux=[(0, 0, 3.2, 2.5, 0)], haut=3.0, graine=43, sorties={"lac": (3.2, 0.2, 90)}, monte=[(0.0, -1.85, 1.8, 0.18)], garde=[(0.0, -1.85, 1.0)]),
}
COULOIR, FOND = 0.74, 1.75               # demi-largeur et profondeur des passages dans la paroi


def vers(a):
    """Direction dans le plan pour un angle : 0 = devant (+z), 90 = droite (+x), 180 = fond."""
    return np.sin(np.radians(a)), np.cos(np.radians(a))


class Salle:
    def __init__(self, nom):
        self.nom = nom; self.d = SALLES[nom]; self.g = self.d["graine"]
        q = self.d["creux"]; self.x1 = max(abs(c[0]) + c[2] for c in q) + 2.4; self.z0 = min(c[1] - c[3] for c in q) - 2.6; self.z1 = max(c[1] + c[3] for c in q) + (2.6 if "" in self.d["sorties"] else 1.4)
        self.av = max(c[1] + c[3] for c in q)          # bord avant du creux
        self.decor = []                               # (x, z, rayon) : prismes, cloches et autres pieds qui arretent le joueur
        self.pics = []; self.pics = self._pics()

    def _pics(self):
        """Stalagmites et gros rochers le long des parois, loin des passages : (x, z, rayon, hauteur)."""
        r = np.random.default_rng(self.g); out = []; petit = self.nom.startswith("secret"); n = 7 if petit else 26
        libre = [(v[0], v[1], 1.7 if k else 2.6) for k, v in self.d["sorties"].items()] + [(a, b, 1.0) for a, b in self.d.get("gue", [])] + [(a, b, c) for a, b, c in self.d.get("garde", [])]
        for _ in range(4000):
            if len(out) >= n: break
            x, z = r.uniform(-self.x1, self.x1), r.uniform(self.z0, self.z1); p = float(self.plan(np.array([x]), np.array([z]))[0]); l = float(self.lac(np.array([x]), np.array([z]))[0])
            if not (-1.25 < p < -0.02) or abs(l) < 0.55 or any(np.hypot(x - a, z - b) < c for a, b, c in libre): continue
            devant = z > self.av - 2.3; h = r.uniform(0.18, 0.42) if devant else r.uniform(0.45, 2.5) * (0.6 if petit else 1.0) * (1.0 if p > -0.7 else 0.55); w = 0.13 + 0.17 * h + r.uniform(0, 0.10)
            if any(np.hypot(x - a, z - b) < 0.62 * (w + c) for a, b, c, _ in out): continue
            out.append((x, z, w, h))
        return out

    def aiguilles(self, p):
        """Les stalagmites : cones aux flancs plisses, pointe arrondie."""
        d = np.full(len(p), 9.0); y0 = None
        for x, z, w, h in self.pics:
            b = float(self.sol(np.array([x]), np.array([z]))[0]); q = p - [x, b, z]; k = np.clip(q[:, 1] / h, 0, 1); ray = w * (1 - k) ** 0.75 * (1 + 0.10 * np.sin(q[:, 1] * 11 + x * 5)) + 0.03; e = np.maximum(np.hypot(q[:, 0], q[:, 2]) - ray, q[:, 1] - h) * 0.86; d = np.minimum(d, e) if y0 is None else d
        return d

    def plan(self, x, z):
        """Distance au contour, a plat : negative dans le creux."""
        d = None
        for c in self.d["creux"]:
            e = ell2(x, z, *c); d = e if d is None else smin(d, e, 1.4)
        d = d + 0.24 * bruit2(x, z, 1.9, self.g) + 0.10 * bruit2(x, z, 0.7, self.g + 1)
        for v, (sx, sz, a) in self.d["sorties"].items():
            ux, uz = vers(a); p = FOND if v else 2.4; d = smin(d, cap2(x, z, sx - ux * 1.3, sz - uz * 1.3, sx + ux * p, sz + uz * p, COULOIR + 0.16, COULOIR), 0.5)
        return d

    def lac(self, x, z):
        if "lac" not in self.d: return np.full_like(x, 9.0)
        d = None
        for c in self.d["lac"]:
            e = ell2(x, z, *c); d = e if d is None else smin(d, e, 0.8)
        d = d + 0.13 * bruit2(x, z, 1.2, self.g + 5); ix, iz, ir = self.d["ilot"]; return smax(d, -(np.hypot(x - ix, z - iz) - ir - 0.10 * bruit2(x, z, 0.6, self.g + 6)), 0.25)

    def sol(self, x, z):
        y = 0.045 * bruit2(x, z, 1.1, self.g + 2)
        for mx, mz, r, k in self.d["monte"]: y = y + k * smoothstep(r, r * 0.35, np.hypot(x - mx, z - mz))
        l = self.lac(x, z); return y - 1.15 * smoothstep(0.30, -0.85, l)

    def haut(self, x, z):
        """Hauteur des parois : hautes au fond et sur les cotes, basses devant."""
        k = smoothstep(self.av - 0.7, self.av - 3.6, z); k = np.maximum(k * 1.0, 0.0); h = 0.42 + (self.d["haut"] - 0.42) * k
        return h + 0.80 * k * bruit2(x, z, 1.7, self.g + 3) + 0.05 * bruit2(x, z, 0.5, self.g + 4)

    def paroi(self, p):
        """Roche des parois seules : negatif dans la roche."""
        x, y, z = p[:, 0], p[:, 1], p[:, 2]; e = self.plan(x, z); yy = np.clip(y, 0, 6)
        # la paroi penche un peu vers l'exterieur, avec un renflement a mi-hauteur
        gros = bruit(p * [1, 0.7, 1], 2.3, self.g + 7, 1); fin = bruit(p, 0.95, self.g + 9, 2)
        etage = np.sin(y * 4.4 + 2.2 * bruit2(x, z, 2.6, self.g + 10, 1))                     # la roche s'est deposee par couches
        e = e - 0.12 * yy + 0.16 * np.sin(np.clip(yy / 2.2, 0, 1) * PI) + (0.34 * gros + 0.13 * fin + 0.055 * etage) * smoothstep(0.05, 0.9, y)
        return smin(-e, self.aiguilles(p), 0.20)

    def roche(self, p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]; sol = y - self.sol(x, z); s = smin(sol, self.paroi(p), 0.42)
        for v, (sx, sz, a) in self.d["sorties"].items():                      # au-dessus des passages, la roche se referme en voute
            if v == "": continue
            ux, uz = vers(a); cx, cz = sx + ux * 0.95, sz + uz * 0.95
            t = (x - sx) * ux + (z - sz) * uz; lat = -(x - sx) * uz + (z - sz) * ux
            voute = np.maximum(np.maximum(-0.10 - t, t - 3.8), np.maximum(np.abs(lat) - 1.6, 1.80 - 0.42 * (lat / 0.8) ** 2 - y)); s = smin(s, voute, 0.30)
        s = smax(s, y - self.haut(x, z), 0.35); return s

    def solide(self, p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]; s = self.roche(p); s = smax(s, self.plan(x, z) - 1.55, 0.4); return np.maximum(s, -(y + (1.7 if "lac" in self.d else 0.55)))

    def cartes(self):
        """Carte des obstacles (metres jusqu'a la roche ou a l'eau) et hauteur du sol, en grille."""
        nx, nz = int(np.ceil(2 * self.x1 / PAS)) + 1, int(np.ceil((self.z1 - self.z0) / PAS)) + 1
        X, Z = np.meshgrid(-self.x1 + np.arange(nx) * PAS, self.z0 + np.arange(nz) * PAS); x, z = X.reshape(-1), Z.reshape(-1); h = self.sol(x, z); d = np.full(len(x), 9.0)
        for y in (0.30, 0.55, 0.85, 1.15): d = np.minimum(d, self.paroi(np.stack([x, h + y, z], -1)))
        l = self.lac(x, z)
        if "gue" in self.d:                                                    # les pierres plates laissent passer au-dessus de l'eau
            g = self.d["gue"]; q = None
            for a, b in zip([(-6.2, -0.7)] + g, g + [(0.4, -6.4)]):
                e = cap2(x, z, a[0], a[1], b[0], b[1], 0.52); q = e if q is None else np.minimum(q, e)
            iles = self.d["ilot"]; e = cap2(x, z, g[3][0], g[3][1], iles[0], iles[1], 0.50); q = np.minimum(q, e); l = np.maximum(l, -q)
            h = np.maximum(h, np.where(q < 0.15, -0.02, -9.0))
        d = np.minimum(d, l)
        for cx, cz, r in self.decor: d = np.minimum(d, np.hypot(x - cx, z - cz) - r)
        return nx, nz, d.reshape(nz, nx), h.reshape(nz, nx)


def pierre_sol(s):
    """Couleurs des sommets d'une salle : rouge = mousse, vert = paroi (0 au sol), bleu = noir du dehors, alpha = creux."""
    def f(v, n):
        x, y, z = v[:, 0], v[:, 1], v[:, 2]; p = s.plan(x, z); up = np.clip(n[:, 1], 0, 1)
        mousse = smoothstep(0.35, 0.8, up) * smoothstep(-1.4, -0.1, p) * smoothstep(-0.25, 0.5, bruit2(x, z, 1.7, s.g + 8)); mur = smoothstep(0.80, 0.45, up)
        haut = smoothstep(s.d["haut"] * 0.50, s.d["haut"] * 1.04, y)                       # vers le haut, la lumiere ne va plus
        noir = np.maximum(np.maximum(smoothstep(0.30, 1.05, p), haut), smoothstep(-0.05, -0.75, y) * (0.0 if "lac" in s.d else 1.0)); return np.stack([mousse, mur, noir], -1)
    return f


def salles(noms):
    chemin = os.path.join(ROOT, "assets/models/grotte.glb"); out = {}
    for nom in SALLES:
        s = Salle(nom); petit = nom.startswith("secret")
        m = sdf_mesh(lambda p: s.solide(p.astype(np.float64)).astype(F32), (-s.x1, -1.9 if "lac" in s.d else -0.6, s.z0), (s.x1, s.d["haut"] + 0.7, s.z1), h=0.15 if petit else 0.17, tris=5200 if petit else 13500, mat="roche", color=pierre_sol(s), project=3, ao=1.1)
        # on ne voit jamais le dessous ni l'arriere du bloc
        q = m.v[m.f].mean(1); nn = m.n[m.f].mean(1); garde = ~((q[:, 1] < (-1.6 if "lac" in s.d else -0.45)) | ((s.plan(q[:, 0], q[:, 2]) > 1.42) & (np.abs(nn[:, 1]) < 0.4))); m.f = m.f[garde]
        us, inv = np.unique(m.f, return_inverse=True); m = Mesh(m.v[us], inv.reshape(-1, 3), m.n[us], np.zeros((len(us), 2)), m.c[us], "roche"); out["salle_" + nom] = [m]
        print(nom, m.tris(), "triangles")
    save_static(chemin, out); print(os.path.getsize(chemin) // 1024, "Ko")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "tout"
    if what in ("salles", "tout"): salles(sys.argv[2:])
