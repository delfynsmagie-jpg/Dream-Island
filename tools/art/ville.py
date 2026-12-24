"""Belle-Etoile, la grande ville : relief, quais, rues, trottoirs et disposition.

L'ile tient dans la meme grille que les autres (321 x 321, pas de 0,5 m) : tout le jeu y marche sans changement.
Au sud, un long quai de pierre ou accoste le paquebot ; une avenue mene a la place de l'Etoile, puis a l'esplanade et a la grande
tour. Trois rues d'est en ouest, bordees de boutiques qui regardent toutes le sud (la camera les voit de face). Plage a l'est,
parc au nord-ouest, fete foraine au nord-est.

Sorties : data/iles/ville.json, ville_relief.bin, ville_zones.bin, ville_eau.bin, ville_courant.bin, ville_rues.bin (style des rues,
un octet par point), assets/models/ile_ville_sol.glb, assets/models/ville_rues.glb (bordures, marquages, quai),
assets/textures/ile_ville_sols.png, ile_ville_eau.png, carte_ville.png.
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import island as I  # noqa: E402
from island import N, SIZE, STEP, X, Z, curve, ground_mesh, sample, save_textures, seg_field, ss, vnoise  # noqa: E402
import iles_reve as R  # noqa: E402
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, finish, CREAM, GOLD, PI  # noqa: E402

H_ = hexc
ROOT = I.ROOT
SOL = 1.25                              # hauteur de la ville
QUAI = 46.0                             # bord du quai

# --------------------------------------------------------------------------- plan (metres ; x vers l'est, z vers le sud)
PLACE = (0.0, 9.0, 12.5)                # place de l'Etoile : fontaine
ESPLANADE = (0.0, -12.0, 9.5)           # devant la scene et la tour
ALLEES = (-31.6, 31.6)                  # deux allees du nord au sud
RUES = [(41.6, 46.6), (16.4, 46.8), (-9.6, 47.2)]     # axe z, demi-longueur : le quai, la rue du milieu, la rue du nord
ETANG = (-41.0, -33.0, 5.4)
ROUE = (41.0, -32.0)                    # grande roue
# styles de sol : 0 a 7 comme sur l'ile, puis ceux de la ville
CHAUSSEE, TROTTOIR, ECAILLES, QUAI_S = 8, 9, 10, 11


def boite(x0, x1, z0, z1, X=X, Z=Z):
    """Distance signee a un rectangle (negative dedans)."""
    cx, cz, hx, hz = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2
    qx, qz = np.abs(X - cx) - hx, np.abs(Z - cz) - hz
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def rond(x, z, r, X=X, Z=Z): return np.hypot(X - x, Z - z) - r


def union(*f): return np.minimum.reduce(f)


def lisse(a, b, k):
    """Union arrondie : les carrefours ont des angles doux."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def chaussees(X=X, Z=Z):
    """Ou l'on roule : l'avenue, trois rues, deux allees."""
    f = boite(-2.9, 2.9, 20.0, 47.5, X, Z)
    for z, l in RUES[1:]: f = lisse(f, boite(-l, l, z - 2.1, z + 2.1, X, Z), 1.6)
    f = lisse(f, boite(-RUES[0][1], RUES[0][1], RUES[0][0] - 2.1, RUES[0][0] + 1.2, X, Z), 1.6)
    for x in ALLEES: f = lisse(f, boite(x - 1.7, x + 1.7, -27.0, 41.6, X, Z), 1.4)
    f = np.maximum(f, -(rond(*PLACE, X, Z)))                 # la place et l'esplanade sont aux pietons
    return np.maximum(f, -(rond(*ESPLANADE, X, Z)))


def trottoirs(X=X, Z=Z):
    f = union(boite(-6.3, 6.3, 20.0, 47.5, X, Z), *[boite(-l - 1.6, l + 1.6, z - 4.1, z + 4.1, X, Z) for z, l in RUES[1:]], *[boite(x - 3.1, x + 3.1, -28.0, 44.0, X, Z) for x in ALLEES])
    return union(f, rond(*PLACE[:2], PLACE[2] + 1.6, X, Z), rond(*ESPLANADE[:2], ESPLANADE[2] + 1.4, X, Z), boite(-5.0, 5.0, -5.0, 0.0, X, Z), boite(-7.5, 7.5, -28.5, -18.0, X, Z))


SENTIERS = [curve(p, 50) for p in (
    [(-31.6, -27.0), (-33.0, -33.0), (-37.0, -40.0), (-44.0, -40.5), (-49.5, -36.0), (-48.5, -28.0), (-42.0, -25.0), (-34.0, -26.0)],     # tour de l'etang
    [(-7.0, -26.0), (-16.0, -29.0), (-24.0, -30.0), (-31.6, -28.0)], [(7.0, -26.0), (16.0, -29.0), (24.0, -30.0), (31.6, -28.0)],
    [(31.6, -27.0), (35.0, -27.5), (41.0, -27.0), (48.0, -26.0), (52.0, -20.0), (53.5, -10.0)],
    [(47.0, -9.6), (52.0, -8.0), (55.0, 2.0), (54.0, 12.0), (47.5, 16.4)], [(-47.0, -9.6), (-52.0, -6.0), (-54.5, 3.0), (-53.0, 11.0), (-47.5, 16.4)],
    [(-48.0, -28.0), (-54.0, -20.0), (-54.5, -10.0), (-52.0, -6.0)], [(47.5, 16.4), (52.0, 22.0), (52.0, 32.0), (47.0, 39.0)], [(-47.5, 16.4), (-52.0, 22.0), (-52.0, 32.0), (-47.0, 39.0)])]


def relief():
    # --- cote : grand rectangle aux coins ronds ; coins du sud serres (le quai), ceux du nord larges
    hx, hz, cz = 63.0, 46.0, 0.0; r = np.where(Z > 0, 15.0, np.where(X > 0, 30.0, 32.0)); qx, qz = np.abs(X) - hx + r, np.abs(Z - cz) - hz + r
    f = np.minimum(np.maximum(qx, qz), 0) + np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) - r
    nat = ss(37, 26, Z)                                       # 1 : rivage naturel, 0 : quai
    d = -f + nat * (1.5 * vnoise(71, 16) + 1.2 * np.sin(np.arctan2(Z, X) * 5 + 0.8)) - nat * 4.0 * np.exp(-(((X - 62) / 14) ** 2 + ((Z - 4) / 17) ** 2))
    dn = d * np.where(X > 30, 0.80, 1.0)
    plage = np.interp(dn, [-16, -8, -3, 0, 3.0, 6.5, 9.5], [-3.4, -2.3, -0.85, 0.0, 0.36, 0.86, SOL]); quai = np.interp(d, [-9, -1.4, -0.55, 0.05], [-3.4, -2.6, -2.2, SOL])
    H = quai * (1 - nat) + plage * nat
    # --- parc : butte et etang
    H = H + 1.9 * np.exp(-(((X + 52.0) ** 2) / 42 + ((Z + 21.0) ** 2) / 34)) * ss(5, 11, d) + 0.22 * vnoise(73, 13, 2) * ss(9, 14, d) * ss(-22, -27, Z)
    x, z, r = ETANG; dp = np.hypot((X - x) / 1.18, Z - z) - r + 0.5 * vnoise(74, 5, 2); y = 0.84; lit = y - 0.24 - 0.50 * ss(0.0, -1.6, dp); berge = ss(1.8, 0.0, dp)
    H = np.where(dp < 0, np.minimum(H, lit), H * (1 - berge) + np.minimum(H, y + 0.10 + 0.40 * np.clip(dp, 0, 1.8) / 1.8) * berge)
    # la ville est plate
    plat = ss(2.4, 0.4, union(trottoirs(), boite(-50, 50, -24, 40), *[rond(ROUE[0], ROUE[1], 8.0)])) * ss(-0.3, 0.6, np.where(Z > 30, d, d - 6.0)); H = H * (1 - plat) + SOL * plat
    H = np.where(Z > 34, H, ndi.gaussian_filter(H, 0.9)); H = np.where((Z > 34) & (d > 0.5), np.maximum(H, SOL * (1 - nat) + H * nat), H)
    return H, d, dp, y, nat


def construire():
    H, d, dp, y, nat = relief(); water = (dp < 0) | (H < -0.02)
    pd = np.minimum.reduce([seg_field(p)[0] for p in SENTIERS]) - 0.95; gy, gx = np.gradient(H, STEP); slope = np.hypot(gx, gy)
    sable = np.where(H > 2.2, -3, (7.4 - d * np.where(X > 30, 0.80, 1.0)) + 1.3 * vnoise(75, 8, 2)); sable = np.where(nat < 0.999, np.minimum(sable, (nat - 0.45) * 7 + 0.8 * vnoise(78, 5, 2)), sable); sable = np.maximum(sable, (0.34 - np.clip(dp, 0, 2)) * 1.6 - 0.1)
    dur = union(trottoirs(), chaussees(), boite(-49.5, 49.5, 37.5, 47.0)); sable = np.where(dur < 1.5, np.minimum(sable, dur - 1.5), sable); pd = np.where((H < 0.5) | (dur < 0.3), 3.0, pd)
    roche = np.where((Z > 30) & (nat < 0.9), -2.0, (slope - 1.02) * 2.4); enc = lambda f: np.clip(0.5 + f / 4.0, 0, 1); tone = 0.5 + 0.5 * (0.6 * vnoise(76, 14, 2) + 0.4 * vnoise(77, 5, 2))
    # --- styles de sol peints
    S_ = np.full((N, N), -1); q = boite(-49.8, 49.8, 37.2, QUAI + 0.4)
    S_[q < 0] = QUAI_S; S_[trottoirs() < 0] = np.where((S_ == QUAI_S) & (Z > 37.2) & (np.abs(X) > 6.4), QUAI_S, TROTTOIR)[trottoirs() < 0]
    S_[chaussees() < 0] = CHAUSSEE
    r0 = rond(*PLACE); S_[r0 < 0] = 4; S_[(r0 < 0) & (r0 > -2.6)] = ECAILLES; S_[r0 < -9.0] = ECAILLES
    r1 = rond(*ESPLANADE); S_[r1 < 0] = ECAILLES; S_[boite(-7.5, 7.5, -28.5, -19.5) < 0] = TROTTOIR; S_[boite(-3.2, 3.2, -4.6, -1.0) < 0] = 4
    S_[(H < 0.6) | water | (d < 0.2)] = -1
    zones = np.zeros((N, N), np.uint8); zones[sable > 0] = 1; zones[pd < 0] = 2; zones[roche > 0] = 3; zones[(dp < 0.7) & (dp >= 0)] = 5; zones[water] = 4; zones[S_ >= 0] = 2
    eau = np.full((N, N), -100.0); m = (dp < 0.02) & (np.hypot(X - ETANG[0], Z - ETANG[1]) < 12) & (H < y - 0.03); eau[m] = y
    return dict(H=H, d=np.where((Z > 34), d * 2.0, d), pl=np.full(X.shape, 99.0), fresh=dp, pd=pd, sand=sable, rock=roche, slope=slope, zones=zones, enc=enc, tone=tone, eau=eau, courant=np.zeros((N, N, 2)), rues=S_, dur=dur, vrai_d=d)


# --------------------------------------------------------------------------- bordures, passages, quai : un seul maillage par morceau de ville
FIN = 0.125


def contours(fn, ferme=True):
    """Lignes de niveau zero d'une distance, en metres."""
    n = int(SIZE / FIN); a = (np.arange(n) + 0.5) * FIN - SIZE / 2; XX, ZZ = np.meshgrid(a, a); f = fn(XX, ZZ); out = []
    cs, _ = cv2.findContours((f < 0).astype(np.uint8), cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
    for c in cs:
        p = c[:, 0, :].astype(float) * FIN - SIZE / 2 + FIN / 2
        if len(p) < 40: continue
        # chaque point glisse sur la vraie ligne, puis on ne garde que les points utiles
        for _ in range(3):
            e = 0.05; v = fn(p[:, 0], p[:, 1]); g = np.stack([fn(p[:, 0] + e, p[:, 1]) - v, fn(p[:, 0], p[:, 1] + e) - v], 1) / e; g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6); p = p - g * v[:, None]
        q = cv2.approxPolyDP(p.astype(np.float32)[:, None, :], 0.025, True)[:, 0, :].astype(float)
        if len(q) >= 3: out.append(q)
    return out


def ruban_sol(P, larg, haut, y, c, garde=None, dedans=0.0):
    """Bordure de pierre le long d'une ligne fermee : dessus et deux joues."""
    n = len(P); T_ = np.roll(P, -1, 0) - np.roll(P, 1, 0); T_ /= np.maximum(np.linalg.norm(T_, axis=1, keepdims=True), 1e-9); Nn = np.stack([T_[:, 1], -T_[:, 0]], 1); V, F, C = [], [], []
    prof = [(-larg / 2, 0), (-larg / 2 + 0.02, haut), (larg / 2 - 0.02, haut), (larg / 2, 0)]
    for k, (o, h) in enumerate(prof): V.append(np.stack([P[:, 0] + Nn[:, 0] * (o + dedans), np.full(n, y + h), P[:, 1] + Nn[:, 1] * (o + dedans)], 1))
    V = np.concatenate(V)
    for i in range(n):
        j = (i + 1) % n
        if garde is not None and not (garde(P[i]) and garde(P[j])): continue
        for k in range(3): F += [[k * n + i, k * n + j, (k + 1) * n + j], [k * n + i, (k + 1) * n + j, (k + 1) * n + i]]
    if not F: return []
    m = Mesh(V, np.array(F)); m.recompute_normals(); v = m.v; nn = m.n
    if nn[n:2 * n, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(H_(c)); m.uv2 = np.zeros((len(m.v), 2), F32); return [m]


def plat(poly, y, c):
    P = np.asarray(poly, float); m = Mesh(np.stack([P[:, 0], np.full(len(P), y), P[:, 1]], 1), np.array([[0, k, k + 1] for k in range(1, len(P) - 1)])); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(H_(c) if isinstance(c, str) else c); m.uv2 = np.zeros((len(m.v), 2), F32); return m


def rect(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


def passages():
    """Passages pour pietons : bandes claires en travers des rues."""
    ms = []; y = SOL + 0.022; c = "#FBF4EA"
    def bandes(cx, cz, larg, long_, axe):
        n = int(larg / 0.62)
        for k in range(n):
            o = (k - (n - 1) / 2) * 0.62; ms.append(plat(rect(cx + o - 0.17, cx + o + 0.17, cz - long_ / 2, cz + long_ / 2) if axe == "z" else rect(cx - long_ / 2, cx + long_ / 2, cz + o - 0.17, cz + o + 0.17), y, c))
    bandes(0, 35.6, 5.6, 1.7, "z")                                          # avenue, en haut du quai
    for s in (-1, 1): bandes(s * 5.4, 41.2, 3.0, 1.7, "x")                  # quai, de part et d'autre de l'avenue
    for x in ALLEES:
        for z, l in RUES[1:]:
            for s in (-1, 1): bandes(x + s * 3.6, z, 4.0, 1.5, "x")
        bandes(x, 37.0, 3.2, 1.5, "z"); bandes(x, 21.6, 3.2, 1.5, "z"); bandes(x, 11.2, 3.2, 1.5, "z"); bandes(x, -4.4, 3.2, 1.5, "z")
    # ligne pointillee au milieu des rues
    def tirets(p, q):
        p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q - p); t = (q - p) / L; w = np.array([-t[1], t[0]]) * 0.055
        for s in np.arange(0.6, L - 1.2, 2.2): a, b = p + t * s, p + t * (s + 1.0); ms.append(plat([a - w, b - w, b + w, a + w], y, "#F6E7C8"))
    for z, l in RUES[1:]:
        for a, b in ((-l, -36.8), (-26.4, -14.5), (14.5, 26.4), (36.8, l)): tirets((a, z), (b, z))
    tirets((0, 23.0), (0, 34.2)); tirets((-46, 41.2), (-36.6, 41.2)); tirets((-26.6, 41.2), (-7.4, 41.2)); tirets((7.4, 41.2), (26.6, 41.2)); tirets((36.6, 41.2), (46, 41.2))
    for x in ALLEES: tirets((x, 22.8), (x, 35.8)); tirets((x, -3.2), (x, 10.0)); tirets((x, -26.0), (x, -14.4))
    return ms


def moellon(w, h, d, c, b=0.05):
    """Pierre de parement : une face et quatre biseaux."""
    a, e = np.array([(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)]), np.array([(-w / 2 + b, -h / 2 + b, d), (w / 2 - b, -h / 2 + b, d), (w / 2 - b, h / 2 - b, d), (-w / 2 + b, h / 2 - b, d)]); V, F = [*e], [[0, 1, 2], [0, 2, 3]]
    for k in range(4): n = len(V); V += [a[k], a[(k + 1) % 4], e[(k + 1) % 4], e[k]]; F += [[n, n + 1, n + 2], [n, n + 2, n + 3]]
    m = Mesh(V, F); m.recompute_normals(); m.color(c); return m


def quai():
    """Mur de pierre au bord de l'eau, couronnement clair, anneaux et echelles."""
    def bord(X, Z):
        r = 15.0; qx, qz = np.abs(X) - 63.0 + r, np.abs(Z) - 46.0 + r
        return np.minimum(np.maximum(qx, qz), 0) + np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) - r
    a = np.linspace(0, PI / 2 * 0.80, 9); coin = np.stack([48.0 + 15.0 * np.sin(a), 31.0 + 15.0 * np.cos(a)], 1)
    P = np.concatenate([(coin * [-1, 1])[::-1], [[x, 46.0] for x in np.linspace(-44, 44, 23)], coin]); n = len(P); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True); Nn = np.stack([-T_[:, 1], T_[:, 0]], 1)
    if Nn[n // 2, 1] < 0: Nn = -Nn
    ms = []; fin = np.clip((P[:, 1] - 34.0) / 5.0, 0, 1)                    # le mur s'enfonce dans le sable en quittant le port
    def bande(o0, y0, o1, y1, c, lisse_=True):
        V = np.concatenate([np.stack([P[:, 0] + Nn[:, 0] * o0, np.full(n, y0) - (1 - fin) * 0.9, P[:, 1] + Nn[:, 1] * o0], 1), np.stack([P[:, 0] + Nn[:, 0] * o1, np.full(n, y1) - (1 - fin) * 0.9, P[:, 1] + Nn[:, 1] * o1], 1)]); m = Mesh(V, grid_faces(2, n)); m.recompute_normals(); m.color(H_(c)); m.uv2 = np.zeros((len(m.v), 2), F32); return m
    prof = [(-0.62, SOL + 0.0), (-0.60, SOL + 0.09), (0.16, SOL + 0.09), (0.20, SOL + 0.05), (0.20, SOL - 0.16), (0.06, SOL - 0.18)]
    for (a0, b0), (a1, b1) in zip(prof[:-1], prof[1:]): ms.append(bande(a0, b0, a1, b1, "#E9E0E2"))
    ms.append(bande(0.06, SOL - 0.18, 0.02, -1.6, "#A99FB4"))
    for m in ms:                                                            # tous les morceaux regardent vers le large ou vers le ciel
        c = m.v[m.f].mean(1); k = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]]); dehors = np.stack([c[:, 0] * 0.0, np.full(len(c), 0.35), (c[:, 2] > 0) * 1.0], 1) + np.stack([c[:, 0] / 63.0, c[:, 0] * 0, c[:, 0] * 0], 1)
        if np.mean(np.sum(k * dehors, 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    # pierres du mur : rangees decalees
    r = np.random.default_rng(4); S_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    at = lambda s: (np.interp(s, S_, P[:, 0]), np.interp(s, S_, P[:, 1]), np.interp(s, S_, Nn[:, 0]), np.interp(s, S_, Nn[:, 1]), np.interp(s, S_, fin))
    for row in range(3):
        for s in np.arange(0.6 + 0.8 * (row % 2), S_[-1] - 0.6, 1.62):
            x, z, nx, nz, f = at(s)
            if f < 0.35: continue
            b = moellon(1.50 * r.uniform(0.92, 1.0), 0.36, 0.11, mixc(H_("#B5ABBF"), H_("#CFC5CF"), np.array([r.uniform()]))[0]); b.transform(T(x + nx * 0.06, SOL - 0.42 - row * 0.42 - (1 - f) * 0.9, z + nz * 0.06) @ Ry(np.degrees(np.arctan2(nx, nz)))); b.uv2 = np.zeros((len(b.v), 2), F32); ms.append(b)
    for x in np.arange(-44, 45, 8.0):                                       # bites d'amarrage
        if abs(x) < 3: continue
        ms += [La([(0.17, 0), (0.15, 0.05), (0.11, 0.10), (0.11, 0.30), (0.19, 0.36), (0.19, 0.43), (0.10, 0.48), (0, 0.49)], x, SOL + 0.08, 45.45, 0, H_("#4A4766"), 14)]
    for x in (-20.0, 20.0):                                                 # echelles
        ms += [Tu([(x + s * 0.22, SOL + 0.10, 45.95), (x + s * 0.22, SOL + 0.16, 46.24), (x + s * 0.22, -0.9, 46.26)], 0.03, 0, H_("#5B5878"), 6) for s in (-1, 1)] + [Tu([(x - 0.22, yy, 46.26), (x + 0.22, yy, 46.26)], 0.022, 0, H_("#5B5878"), 5, n=2) for yy in np.arange(-0.7, 1.2, 0.30)]
    return ms


def rosace():
    """Grande etoile de pierre incrustee au milieu de la place, et une autre sur l'esplanade."""
    ms = []
    def etoile(cx, cz, R0, r0, n, c, y, rot=0.0):
        a = rot - PI / 2 + np.arange(2 * n) * PI / n; rad = np.where(np.arange(2 * n) % 2 == 0, R0, r0); P = np.stack([cx + np.cos(a) * rad, cz + np.sin(a) * rad], 1)
        for k in range(2 * n): ms.append(plat([(cx, cz), P[k], P[(k + 1) % (2 * n)]], y, H_(c) * (1.0 if k % 2 else 0.90)))
    def anneau(cx, cz, r0, r1, c, y, n=56):
        a = np.linspace(0, 2 * PI, n + 1); V = np.concatenate([np.stack([cx + np.cos(a) * q, np.full(n + 1, y), cz + np.sin(a) * q], 1) for q in (r0, r1)]); m = Mesh(V, grid_faces(2, n + 1)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(H_(c)); m.uv2 = np.zeros((len(m.v), 2), F32); ms.append(m)
    x, z, r = PLACE; y = SOL + 0.014
    anneau(x, z, r - 0.30, r, "#E7DCE4", y); anneau(x, z, 9.72, 10.0, "#F4CC6A", y); etoile(x, z, 9.3, 4.2, 5, "#F2D58E", y + 0.004); etoile(x, z, 6.4, 3.0, 5, "#B9A9E6", y + 0.008, PI / 5)
    x, z, r = ESPLANADE; anneau(x, z, r - 0.30, r, "#E7DCE4", y); anneau(x, z, 6.9, 7.1, "#F4CC6A", y)
    return ms


def rues_mesh(g):
    bord = []; lim = lambda p: p[1] < 42.6
    for P in contours(chaussees): bord += ruban_sol(P, 0.20, 0.085, SOL, "#F1E8EA", lim, 0.05)
    for P in contours(lambda X, Z: union(trottoirs(X, Z), boite(-49.8, 49.8, 37.2, 47.5, X, Z))): bord += ruban_sol(P, 0.14, 0.055, SOL, "#D8CDD8", lambda p: p[1] < 45.0, -0.05)
    morceaux = {"bordures": bord, "marques": passages() + rosace(), "quai": quai()}; out = {}
    for k, ms in morceaux.items():
        ms = [m for m in ms if len(m.f)]
        for m in ms:
            if m.uv2 is None: m.uv2 = np.zeros((len(m.v), 2), F32)
            m.uv2[:, 0] = 0; m.mat = "mat"; m.uv = np.zeros((len(m.v), 2), F32) if m.uv is None or len(m.uv) != len(m.v) else m.uv
        out[k] = merge(ms, "mat")
    st = save_static(os.path.join(ROOT, "assets/models/ville_rues.glb"), out); print("rues :", st)


# --------------------------------------------------------------------------- ce que l'on trouve en ville
def batiments():
    """Numero -> [batiment, x, z, angle, couleurs]. Toutes les facades regardent le sud, au bord de leur rue."""
    A, Bz, C = 34.4, 9.7, -16.2; l = [
        ("voisins", -11.0, A, 0), ("imm_melon", -18.3, A, 4), ("imm_canotier", -25.2, A, 0), ("casserole", -38.6, A, 0), ("imm_beret", -46.0, A, 5),
        ("mille_tiroirs", 11.7, A, 0), ("imm_pointu", 19.2, A, 2), ("imm_haut", 25.5, A, 3), ("imm_canotier", 38.4, A, 6), ("imm_beret", 45.7, A, 1),
        ("paillette", -18.0, Bz, 0), ("imm_haut", -25.0, Bz, 5), ("verriere", -38.6, Bz, 0), ("imm_pointu", -45.9, Bz, 7), ("coiffeur", 18.0, Bz, 0), ("imm_canotier", 25.0, Bz, 3), ("octave", 38.4, Bz, 0), ("imm_melon", 45.7, Bz, 6),
        ("imm_canotier", -18.0, C, 2), ("imm_pointu", -25.0, C, 6), ("imm_beret", -38.5, C, 0), ("imm_melon", -45.9, C, 1), ("imm_beret", 18.0, C, 4), ("imm_haut", 25.0, C, 1), ("palais_jeux", 38.6, C, 0), ("imm_pointu", 46.2, C, 5),
        ("grande_tour", 0.0, -32.0, 0), ("scene", 0.0, -20.4, 0), ("grande_roue", ROUE[0], ROUE[1], 0), ("fontaine_etoile", PLACE[0], PLACE[1], 0)]
    return {"v%d" % k: dict(b=b, x=x, z=z, r=0.0, v=v, j=0) for k, (b, x, z, v) in enumerate(l)}


def mobilier():
    """[objet, x, z, angle, couleur] : tout vient du catalogue du jeu, on peut donc s'y asseoir ou l'allumer."""
    m = []; add = lambda i, x, z, r=0.0, v=0: m.append([i, round(float(x), 2), round(float(z), 2), float(r), int(v)]); deux = lambda i, x, z, r=0.0, v=0: (add(i, x, z, r, v), add(i, -x, z, -r, v))
    # le quai : reverberes, bancs face a la mer, terrasse du restaurant, marche
    for x in (7.4, 16.0, 26.0, 36.4, 46.2): deux("reverbere", x, 44.55)
    for x in (12.0, 21.0): deux("banc", x, 44.35)
    for x in (31.2, 41.4): add("banc", x, 44.35)
    for x in (9.6, 14.2, 23.4): deux("jardiniere", x, 44.4)
    for k, x in enumerate((-42.0, -38.6, -35.2)): add("table_mediterraneen", x, 44.0, 0, 1); add("parasol", x, 44.95, 0, k); add("chaise_mediterraneen", x - 0.95, 44.0, 90, 1); add("chaise_mediterraneen", x + 0.95, 44.0, -90, 1)
    add("mat_drapeau", 5.6, 43.6); add("mat_drapeau", -5.6, 43.6); add("cabine_telephone", 6.0, 37.9, 0); add("panneau", -5.3, 37.9, 20)
    for k, x in enumerate((29.6, 33.6)): add("etal", x, 45.0, 180, k)
    for x, r in ((44.2, 20), (45.0, -30), (43.4, 60)): add("tonneau", x, 45.2, r)
    add("casiers", 42.6, 45.1, 15); add("ancre", 48.3, 44.6, -20)
    # l'avenue
    for z in (23.6, 28.4, 33.4): deux("jardiniere", 5.75, z + 2.3, 90); deux("reverbere", 3.5, z)
    # la place
    for k in range(8):
        a = (k + 0.5) * PI / 4; x, z = PLACE[0] + np.sin(a) * 7.6, PLACE[1] + np.cos(a) * 7.6
        add("banc", x, z, np.degrees(a) + 180)
    for k in range(8):
        a = k * PI / 4 + 0.39; add("reverbere", PLACE[0] + np.sin(a) * 11.7, PLACE[1] + np.cos(a) * 11.7) if abs(np.sin(a) * 11.7) > 3.2 else None
    add("horloge_place", 10.6, 2.6, -40); add("chariot_glaces", -10.4, 2.9, 40); add("cabane_livres", 11.0, 14.9, 225)
    # rue du milieu et rue du nord : reverberes et jardinieres sur le trottoir sud
    for z in (19.75, -6.25):
        for x in (15.6 if z > 0 else 12.6, 22.0, 26.6, 37.6, 43.6): deux("reverbere" if x not in (22.0, 43.6) else "jardiniere", x, z)
        for x in (19.0, 40.6): deux("banc", x, z - 0.05, 180)
    # l'esplanade : bancs le long du bord, lampions
    for s in (-1, 1):
        for a in (62, 90, 118): add("banc", ESPLANADE[0] + s * np.sin(np.radians(a)) * 8.6, ESPLANADE[1] + np.cos(np.radians(a)) * 8.6, -s * (180 - a) if False else (np.degrees(np.arctan2(-s * np.sin(np.radians(a)), -np.cos(np.radians(a))))))
        add("reverbere", s * 7.0, -27.6); add("buis_spirale", s * 5.4, -27.9); add("reverbere", s * 9.9, -4.6)
    # jardins derriere les maisons
    for s in (-1, 1):
        add("haie", s * 9.6, 24.0, 0); add("haie", s * 11.0, 24.0, 0); add("table_pique_nique", s * 21.0, 26.0, 20 * s); add("buis_boules", s * 9.0, 29.0); add("bain_oiseaux", s * 14.6, 27.4); add("banc", s * 16.8, 29.0, 180 if s > 0 else 180)
        add("table_pique_nique", s * 22.6, 1.4, -15 * s); add("buis_lapin", s * 16.6, 2.0); add("banc", s * 26.8, -0.4, 0); add("fontaine", s * 40.6, 0.8); add("banc", s * 43.6, 0.8, -90 * s); add("banc", s * 37.6, 0.8, 90 * s); add("table_pique_nique", s * 41.0, 26.6, 30); add("arche_fleurie", s * 34.9 * 1.0, 26.0, 90)
    add("statue_renard", -28.0 + 1.6, 26.4, 45); add("statue_lune", 26.4, 26.4, -45)
    # le parc du nord-ouest
    for x, z, r in ((-34.4, -36.8, -60), (-47.8, -39.0, 40), (-50.6, -30.6, 90), (-36.8, -26.9, 200)): add("banc", x, z, r)
    add("pergola", -27.0, -34.4, 0); add("balancoire", -20.6, -35.0, 0); add("toboggan", -16.6, -34.0, 30); add("bac_sable", -13.0, -33.2, 0); add("tourniquet", -22.6, -26.4); add("bascule", -14.6, -26.6, 20); add("cabane_livres", -32.6, -31.2, 60); add("bain_oiseaux", -46.0, -25.2)
    for x, z in ((-34.9, -29.4), (-46.8, -27.0), (-42.0, -41.4), (-27.0, -31.8), (-12.6, -29.8)): add("reverbere", x, z)
    # la fete foraine
    add("cible", 29.0, -33.6, 0); add("etal", 27.0, -37.0, 0, 1); add("etal", 31.4, -37.2, 0, 2); add("trampoline", 50.2, -31.6); add("distributeur_bonbons", 35.2, -35.0, 0); add("panier_basket", 23.0, -35.4, 0); add("chariot_glaces", 48.4, -25.2, -70)
    for x, z in ((34.6, -30.4), (47.6, -29.8), (28.6, -30.8), (17.4, -30.6), (52.6, -22.6)): add("reverbere", x, z)
    for x, z, r in ((24.0, -28.4, 0), (45.2, -25.0, 200), (37.0, -25.2, 180)): add("banc", x, z, r)
    # la plage de l'est
    for k, (x, z) in enumerate(((55.4, -5.0), (56.6, 2.0), (56.0, 8.6))): add("parasol", x, z, 0, k); add("chaise_longue", x + 1.1, z + 0.9, 70, k); add("chaise_longue", x + 1.2, z - 0.9, 100, k)
    add("cabine_plage", 53.0, -14.6, 80); add("planche_surf", 54.6, -13.0, 30); add("chateau_sable", 57.8, 5.2); add("ballon_plage", 56.4, 5.4); add("transat" if False else "chaise_longue", 55.6, 15.6, 80, 2); add("parasol", 54.4, 15.0, 0, 1)
    for z in (-3.0, 11.0, 24.0): add("reverbere", 52.6, z); add("reverbere", -52.6, z)
    for z in (4.6, 27.0): add("banc", 53.0, z, 90); add("banc", -53.0, z, -90)
    return m


def plantes(g, bat, mob, tailles):
    """Arbres d'alignement, jardins et massifs. Rien ne pousse sur une rue, ni devant une porte."""
    r = np.random.default_rng(2612); val = lambda k, x, z: float(sample(g[k], x, z)[0]); pris = []
    for o in bat.values(): t = tailles.get(o["b"], [3.2, 2.6]); pris += [(o["x"] + dx * t[0] * 0.6, o["z"], max(t[1], t[0] * 0.5) + 0.5) for dx in (-1, 0, 1)]
    pris += [(q[1], q[2], 0.9) for q in mob]; libre = lambda x, z, e: all((x - a) ** 2 + (z - b) ** 2 > (e + c) ** 2 for a, b, c in pris); out = dict(arbres=[], buissons=[], fleurs=[], rochers=[])
    def arbre(t, x, z, s, e=0.9): out["arbres"].append(dict(t=t, x=round(float(x), 2), z=round(float(z), 2), r=int(r.integers(360)), s=round(float(s), 2))); pris.append((x, z, e))
    for z in (25.6, 31.0): [arbre("cerisier", s * 5.55, z - 1.6, 0.80) for s in (-1, 1)]                      # l'avenue des cerisiers
    for a in (45, 135, 225, 315): pass
    for z in (19.9, -6.1):                                                                                    # rues : un arbre de place en place
        for x in ((29.0, 34.4) if False else ()): arbre("oranger", x, z, 0.7)
    dur = lambda x, z: val("dur", x, z)
    def semer(kinds, n, zone, e, s0, s1, but="arbres", essais=6000):
        c = 0
        for _ in range(essais):
            if c >= n: break
            x, z = r.uniform(zone[0], zone[1]), r.uniform(zone[2], zone[3])
            if dur(x, z) < 1.25 or val("H", x, z) < 0.95 or val("slope", x, z) > 0.5 or val("fresh", x, z) < 1.6 or val("pd", x, z) < 0.9 or val("sand", x, z) > -0.3 or not libre(x, z, e): continue
            if but == "arbres": arbre(kinds[int(r.integers(len(kinds)))], x, z, r.uniform(s0, s1), e)
            else: out[but].append(dict(t=kinds[int(r.integers(len(kinds)))], x=round(x, 2), z=round(z, 2), r=int(r.integers(360)), s=round(float(r.uniform(s0, s1)), 2))); pris.append((x, z, e))
            c += 1
    for s in (-1, 1):
        x0, x1 = (8, 27) if s > 0 else (-27, -8); y0, y1 = (36, 50) if s > 0 else (-50, -36)
        semer(["cerisier", "pommier", "oranger"], 4, (x0, x1, 22, 30), 1.5, 0.75, 0.95); semer(["pommier", "poirier"], 3, (y0, y1, 22, 30), 1.5, 0.75, 0.95); semer(["cerisier", "citronnier"], 4, (x0, x1, -4, 5), 1.5, 0.75, 0.95); semer(["oranger", "pecher"], 3, (y0, y1, -4, 5), 1.5, 0.75, 0.95)
    semer(["sapin", "cerisier", "pommier", "sapin"], 18, (-56, -10, -44, -20), 1.7, 0.85, 1.15); semer(["sapin", "cerisier", "poirier"], 9, (10, 34, -40, -21), 1.7, 0.85, 1.1); semer(["pommier", "cerisier"], 7, (-60, -50, -18, 36), 1.6, 0.8, 1.05); semer(["palmier"], 4, (49, 60, 14, 40), 1.6, 0.85, 1.05)
    semer(["buisson", "buisson_fleuri", "buisson_baies"], 34, (-58, 58, -42, 40), 1.0, 0.8, 1.1, "buissons"); semer(["rocher1", "rocher2", "rocher3"], 7, (-58, 58, -42, 38), 0.9, 0.7, 1.1, "rochers")
    for x, z in ((58.5, -9.0), (59.0, 12.6), (57.6, 20.4), (-58.6, 6.0), (-59.0, 18.0), (18.0, -41.6), (-6.0, -40.4), (8.6, -41.0)):         # palmiers des plages
        if 0.35 < val("H", x, z) < 1.1 and libre(x, z, 1.0): arbre("palmier", x, z, r.uniform(0.85, 1.1))
    lits = [(s * x, z) for s in (-1, 1) for x, z in ((12.8, 24.6), (24.6, 28.6), (12.6, 3.4), (20.0, -1.4), (38.0, 28.8), (46.0, 25.4), (45.8, 3.0), (30.0 - 1.9, 3.0))] + [(-9.8, -30.6), (9.8, -30.6), (-6.0, -34.6), (6.0, -34.6), (-38.6, -24.4), (-30.4, -37.0), (-20.0, -31.6), (-53.0, -15.0), (24.6, -25.0), (15.0, -34.0)]
    for i, (bx, bz) in enumerate(lits):                                                                      # massifs, une couleur chacun
        kind = ("tulipe", "cosmos", "marguerite", "jacinthe")[i % 4]; c = int(r.integers(4)); n = 0
        for _ in range(300):
            if n >= 9: break
            a, q = r.uniform(0, 2 * PI), np.sqrt(r.uniform()) * 1.35; x, z = bx + np.cos(a) * q, bz + np.sin(a) * q
            if dur(x, z) < 0.6 or val("H", x, z) < 0.95 or val("pd", x, z) < 0.3 or not libre(x, z, 0.05) or any((x - f["x"]) ** 2 + (z - f["z"]) ** 2 < 0.17 for f in out["fleurs"]): continue
            out["fleurs"].append(dict(t=kind, c=c if r.uniform() < 0.75 else (c + 1) % 4, x=round(float(x), 2), z=round(float(z), 2))); n += 1
    return out


def carte(L, g):
    """La ville sur une page, dans le style des autres cartes."""
    import identite as D
    from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
    ext, P = 140.0, 860; k0, k1 = (SIZE - ext) / 2 / SIZE * (N - 1), (SIZE + ext) / 2 / SIZE * (N - 1); ii = np.linspace(k0, k1, P); XX, YY = np.meshgrid(ii, ii); H, Zo, S_ = g["H"], g["zones"], g["rues"]; c = lambda x: np.array(D.rgb(x), np.float32)
    h = map_coordinates(H, [YY, XX], order=1); soft = lambda m, s=1.0: np.clip((gaussian_filter(map_coordinates(m.astype(np.float32), [YY, XX], order=1), 1.6 * s) - 0.5) * 5 + 0.5, 0, 1)[..., None]
    land = np.clip((gaussian_filter(h, 1.6) + 0.02) * 9 + 0.5, 0, 1)[..., None]; dist = distance_transform_edt(land[..., 0] < 0.5) / P * ext; ring = 0.5 + 0.5 * np.cos(np.clip(dist, 0, 9) * 1.9); ring = gaussian_filter((ring > 0.86) * np.clip(1 - dist / 8, 0, 1), 1.0)[..., None]; t = np.clip(dist / 16, 0, 1)[..., None]
    sea = c("#8fd3e6") * (1 - t) + c("#6fbfe0") * t; img = sea * (1 - ring * 0.55) + ring * 0.55; ground = np.broadcast_to(c("#ffe9bf"), img.shape).copy(); gr = soft((Zo == 0) | (Zo == 2) | (Zo == 3)); ground = ground * (1 - gr) + c("#b4db88") * gr
    pa = soft((Zo == 2) & (S_ < 0), 1.2); ground = ground * (1 - pa) + c("#f4dcae") * pa
    for st, k in ((9, "#fbf3ea"), (11, "#e9e2ea"), (8, "#cfc6d6"), (10, "#e3d7ee"), (4, "#f6dfa4")): m = soft(S_ == st, 0.8); ground = ground * (1 - m) + c(k) * m
    img = img * (1 - land) + ground * land; fr = soft(g["fresh"] < 0, 0.9); img = img * (1 - fr) + c("#7cc9e4") * fr; ed = np.clip(1 - np.abs(land[..., 0] - 0.5) * 2, 0, 1)[..., None]; img = img * (1 - ed * 0.55) + c("#fffaf0") * ed * 0.55
    a = np.concatenate([img[..., ::-1].clip(0, 1) * 255, np.full((P, P, 1), 255.0)], -1).astype(np.uint8); s = D.cairo.ImageSurface.create_for_data(bytearray(a.tobytes()), D.cairo.FORMAT_ARGB32, P, P); q = D.cairo.Context(s); to = lambda x, z: ((x + ext / 2) / ext * P, (z + ext / 2) / ext * P); u = P / ext
    for o in L["arbres"]: x, y = to(o["x"], o["z"]); rr = 1.35 * u * o["s"]; col = {"sapin": ("#3f8a70", "#8fc4b4"), "cerisier": ("#e58fb0", "#f9c3d6"), "palmier": ("#7fbf5e", "#b4df80")}.get(o["t"], ("#5cae72", "#8ed07c")); q.arc(x, y, rr, 0, 7); q.set_source_rgb(*D.rgb(col[0])); q.fill(); q.arc(x - rr * 0.2, y - rr * 0.28, rr * 0.66, 0, 7); q.set_source_rgb(*D.rgb(col[1])); q.fill()
    import ville_batiments as VB
    for o in L["batiments"].values():
        t = L["_tailles"].get(o["b"], [3, 2.4]); x, y = to(o["x"], o["z"]); w, hh = t[0] * u, t[1] * u; cc = VB.COULEURS_VILLE[o["b"]]; cc = cc[o["v"] % len(cc)]
        if o["b"] == "fontaine_etoile": q.arc(x, y, w, 0, 7); q.set_source_rgb(*D.rgb("#ffffff")); q.fill(); q.arc(x, y, w * 0.78, 0, 7); q.set_source_rgb(*D.rgb("#8ed4ea")); q.fill(); continue
        q.rectangle(x - w + 1.5, y - hh + 3, 2 * w, 2 * hh); q.set_source_rgba(0.2, 0.2, 0.4, 0.20); q.fill(); q.rectangle(x - w, y - hh, 2 * w, 2 * hh); q.set_source_rgb(*D.rgb(cc[1])); q.fill(); q.save(); q.translate(x, y - hh * 0.15); q.scale(1, 0.78); q.arc(0, 0, w * 0.92, 0, 7); q.restore(); q.set_source_rgb(*D.rgb(cc[0])); q.fill()
    x, y = to(0.0, 50.6); q.save(); q.translate(x, y); q.scale(u, u); q.move_to(-11.6, -2.6); q.line_to(4, -2.7); q.curve_to(9, -2.4, 11.5, -1.2, 12.9, 0); q.curve_to(11.5, 1.2, 9, 2.4, 4, 2.7); q.line_to(-11.6, 2.6); q.close_path(); q.restore(); q.set_source_rgb(*D.rgb("#3f5e9e")); q.fill_preserve(); q.set_source_rgb(1, 1, 1); q.set_line_width(2.5); q.stroke(); q.rectangle(x - 8 * u, y - 1.7 * u, 13 * u, 3.4 * u); q.set_source_rgb(*D.rgb("#fff6e8")); q.fill(); [(q.arc(x + k * u, y, 0.9 * u, 0, 7), q.set_source_rgb(*D.rgb("#d9584f")), q.fill()) for k in (-1.7, -4.6)]
    im = D.to_pil(s).convert("RGB"); from PIL import ImageDraw; m = Image.new("L", (P * 2, P * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, P * 2 - 1, P * 2 - 1), 92, fill=255); im.putalpha(m.resize((P, P), Image.LANCZOS)); im.save(os.path.join(ROOT, "assets/textures/carte_ville.png"))


def ecrire(g):
    pts = json.load(open(os.path.join(ROOT, "data/batiments_points.json"))); tailles = {k: v["taille"] for k, v in pts.items()}; bat, mob = batiments(), mobilier(); items = json.load(open(os.path.join(ROOT, "data/meubles.json")))["objets"]
    assert not [m for m in mob if m[0] not in items], "objet inconnu"; L = dict(id="ville", nom="Belle-Étoile", taille=SIZE, pas=STEP, n=N, depart=[0.0, 43.4], etang=[ETANG[0], ETANG[1], ETANG[2]], place=list(PLACE), esplanade=list(ESPLANADE), quai=QUAI, allees=list(ALLEES), rues=[list(r) for r in RUES], batiments=bat, mobilier=mob, champignons=[], rivage=[], trouvailles=[], chemins=[[[round(float(a), 2), round(float(b), 2)] for a, b in p[::3]] for p in SENTIERS])
    L.update(plantes(g, bat, mob, tailles)); carte(dict(L, _tailles=tailles), g); json.dump(L, open(os.path.join(ROOT, "data/iles/ville.json"), "w"), ensure_ascii=False, separators=(",", ":")); print({k: len(L[k]) for k in ("batiments", "mobilier", "arbres", "buissons", "fleurs", "rochers")})


def main():
    g = construire(); os.makedirs(os.path.join(ROOT, "data/iles"), exist_ok=True); stem = os.path.join(ROOT, "data/iles/ville")
    g["H"].astype("<f4").tofile(stem + "_relief.bin"); g["zones"].tofile(stem + "_zones.bin"); (g["rues"] + 1).astype(np.uint8).tofile(stem + "_rues.bin")
    I.save_water(g, "data/iles/ville")
    if "--plan" not in sys.argv: save_textures(g, "ile_ville_sols", "ile_ville_eau"); ground_mesh(g, "ile_ville_sol", 15000); rues_mesh(g)
    np.savez_compressed("/tmp/ville_g.npz", **{k: g[k] for k in ("H", "zones", "rues", "slope", "vrai_d", "fresh", "dur")})
    ecrire(g)
    print("ville :", {k: int((g["rues"] == k).sum()) for k in np.unique(g["rues"])}, "relief", g["H"].min().round(2), g["H"].max().round(2))


if __name__ == "__main__":
    main()
