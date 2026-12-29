"""Les batiments publics : des maisons rondes, chacune coiffee d'un chapeau different.

UV2.x : 1 = chapeau, 2 = murs, 3 = accent (porte, volets, ruban) ; UV2.y = lumiere la nuit.
Sorties : assets/models/bat_<nom>.glb (visible, ombre, pieces mobiles) et data/batiments_points.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, leaf, foliage, blossom, round_poly, arch_poly, cloud_poly, col, CREAM, GOLD, METAL, LEAF, PI, R_  # noqa: E402
import maison  # noqa: E402
from maison import supel, wall_shell, round_window, STONE_D  # noqa: E402

H = hexc


# --------------------------------------------------------------------------- corps commun
def on_wall(a, rx, rz, off=0.0):
    """Point du mur a l'angle a (0 = face avant) et angle de sa normale en degres."""
    x, z = supel(np.array([a]), rx + off, rz + off); n = np.arctan2(np.sign(x[0]) * abs(x[0] / rx) ** 2 / rx, np.sign(z[0]) * abs(z[0] / rz) ** 2 / rz); return float(x[0]), float(z[0]), float(np.degrees(n))


def socle(rx, rz, seed=2, trou=0.75, rows=2):
    ms = []; rng = np.random.default_rng(seed); n = int(27 * (rx + rz) / 4.4)
    for row in range(rows):
        for i in range(n):
            a = (i + 0.5 * row + rng.uniform(-0.1, 0.1)) * 2 * PI / n; x, z, ny = on_wall(a, rx, rz, 0.07)
            if abs(x) < trou and z > 0: continue
            e = ellipsoid((0.27, 0.135, 0.15), (0, 0, 0), 6, 4, color=mixc(STONE_D, H("#DAD3DA"), np.array([rng.uniform()]))[0]); e.transform(T(x, 0.09 + 0.20 * row, z) @ Ry(np.degrees(a))); ms.append(z2(e))
    ms.append(z2(wall_shell(rx, rz, [(0.06, -0.55), (0.06, 0.36), (0.0, 0.38)], color=STONE_D))); return ms


def murs(rx, rz, h, zone=2, bombe=0.05, c=None, sur=-0.04):
    w = wall_shell(rx, rz, [(0.02, 0.30), (bombe, 0.30 + h * 0.22), (bombe * 0.8, h * 0.62), (0.0, h * 0.86), (-0.05, h), (-0.10, h + sur), (-0.6, h + sur + 0.03)], color=WHITE if c is None else c); w.c[:, :3] *= (0.90 + 0.10 * np.clip((w.v[:, 1] - 0.3) / 1.2, 0, 1))[:, None]; return [z2(w, zone)]


def poutres(rx, rz, h, degs, c=WOOD, ceinture=True):
    ms = []
    for a in np.radians(degs): x, z, ny = on_wall(a, rx, rz, 0.05); b = rbox(0.15, h - 0.58, 0.12, 0.03, 1, color=c); b.transform(T(x, 0.3 + (h - 0.58) / 2, z) @ Ry(ny)); ms.append(z2(b))
    if ceinture: q = np.linspace(0, 2 * PI, 41); x, z = supel(q, rx + 0.045, rz + 0.045); P = np.stack([x, np.full(41, h - 0.30), z], 1); P[-1] = P[0]; ms.append(z2(sweep(P, 0.085, 6, color=c, caps=False)))
    return ms


def porte(rz, x=0.0):
    ms = maison.door(); [m.translate(x, 0, rz - maison.RZ) for m in ms]; return ms


def fenetre(a, rx, rz, y=1.22, r=0.35, bac=True, seed=0):
    x, z, ny = on_wall(np.radians(a), rx, rz, 0.075); return round_window(T(x, y, z) @ Ry(ny), r, bac, seed)


def lanterne(x, y, z, s=1.0):
    return [Tu([(x, y + 0.16, z - 0.27), (x, y + 0.24, z - 0.12), (x, y + 0.16, z)], 0.020, 0, H("#5B4636"), 6, n=6), Sp(0.085 * s, 0.105 * s, 0.085 * s, x, y, z, 0, H("#FFE6A8"), 10, 7, glow=1.0), La([(0.105 * s, 0), (0.06 * s, 0.055), (0, 0.08)], x, y + 0.085, z, 0, H("#5B4636"), 10)]


def marquise(w, y, z, d=0.85, n=7, z1=1, z2_=3, tomb=0.28):
    """Store raye au-dessus de la porte."""
    ms = []
    for i in range(n): x = -w / 2 + (i + 0.5) * w / n; ms.append(B(w / n + 0.004, 0.03, d, 0, 0, 0, z1 if i % 2 else z2_, None if i % 2 else None, r=0.008, M=T(x, y - tomb / 2, z + d / 2) @ Rx(np.degrees(np.arctan2(tomb, d))))); ms.append(Ex([(-w / n / 2, 0), (w / n / 2, 0), (w / n / 2, -0.07), (0, -0.14), (-w / n / 2, -0.07)], 0.02, x, y - tomb + 0.01, z + d, z1 if i % 2 else z2_, bevel=0.004))
    return ms + [Tu([(s * w / 2, y - tomb, z + d - 0.05), (s * w / 2, y - tomb - 0.45, z + 0.02)], 0.016, 0, WOOD_D, 5, n=2) for s in (-1, 1)]


def enseigne(x, y, z, fn, r=0.30):
    """Petite enseigne ronde pendue a une potence."""
    ms = [Tu([(x, y + 0.42, z - 0.10), (x, y + 0.42, z + 0.52)], 0.022, 0, H("#5B4636"), 6, n=2)] + [Tu([(x, y + 0.42, z + dz), (x, y + r - 0.02, z + dz)], 0.007, 0, H("#5B4636"), 4, n=2) for dz in (0.10, 0.38)]
    d = [La([(0, -0.03), (r, -0.03), (r, 0.03), (0, 0.03)], 0, 0, 0, 0, CREAM, 20), La([(r - 0.01, -0.04), (r + 0.03, 0), (r - 0.01, 0.04)], 0, 0, 0, 0, WOOD, 20)]; [m.transform(T(x, y, z + 0.24) @ Rz(90)) for m in d]; ms += d
    for s in (-1, 1): g = fn(); [m.transform(T(x + s * 0.045, y, z + 0.24) @ Ry(90 * s)) for m in g]; ms += g
    return ms


def dome(rx, rz, h, y, n=9, seg=30, zone=1, c=None, e=2.0, f=0.0):
    """Calotte de chapeau : du bord (y) au sommet ; f = pli leger."""
    prof = [(np.cos(t) ** (2 / e), np.sin(t) ** (2 / e)) for t in np.linspace(0, PI / 2 * 0.985, n)]; V = []; a = np.linspace(0, 2 * PI, seg + 1)
    for r, k in prof: rr = r * (1 + f * np.cos(a * 6) * (1 - k)); V.append(np.stack([np.sin(a) * rx * rr, np.full(seg + 1, y + h * k), np.cos(a) * rz * rr], 1))
    V.append(np.tile([0, y + h, 0], (seg + 1, 1))); m = Mesh(np.concatenate(V), grid_faces(n + 1, seg + 1)); m.recompute_normals(); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n * (m.v - [0, y, 0]), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(zone, c)); return z2(m, zone)


def bord(rx, rz, dx, y, ep=0.10, onde=0.0, k=5, tombe=0.0, seg=40, zone=1, c=None, ph=0.0):
    """Bord de chapeau : anneau plat, ondule ou tombant."""
    a = np.linspace(0, 2 * PI, seg + 1); V = []
    P = [(-0.10, 0, 0), (0.4, ep * 0.5, 0), (0.85, ep * 0.55, 0), (1.0, ep * 0.1, 0), (0.94, -ep * 0.5, 0), (0.4, -ep * 0.5, 0), (-0.10, -ep * 0.5, 0)]
    for t, dy, _ in P: w = np.clip(t, 0, 1) ** 1.5; V.append(np.stack([np.sin(a) * (rx + dx * t), y + dy - tombe * w + onde * w * np.sin(a * k + ph), np.cos(a) * (rz + dx * t)], 1))
    m = Mesh(np.concatenate(V), grid_faces(len(P), seg + 1)); m.recompute_normals(); m.smooth_normals_by_position(); up = m.n[seg + 1: 2 * (seg + 1), 1].mean()
    if up < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(zone, c)); return z2(m, zone)


def ruban(rx, rz, y, h=0.32, zone=3, c=None, seg=36, ep=0.05):
    a = np.linspace(0, 2 * PI, seg + 1); V = [np.stack([np.sin(a) * (rx + o), np.full(seg + 1, y + k), np.cos(a) * (rz + o)], 1) for o, k in ((0, 0), (ep, 0.03), (ep, h - 0.03), (0, h))]; m = Mesh(np.concatenate(V), grid_faces(4, seg + 1)); m.recompute_normals(); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(zone, c)); return z2(m, zone)


def coiffe(ms, rx, rz, M, y0=0.40, y1=1.5):
    """Pose un chapeau sur des murs a coins arrondis : sa base epouse leur forme, puis on l'incline."""
    for m in ms:
        a = np.arctan2(m.v[:, 0] / rx, m.v[:, 2] / rz); r = (np.abs(np.sin(a)) ** 3 + np.abs(np.cos(a)) ** 3) ** (-1 / 3); f = np.clip((y1 - m.v[:, 1]) / (y1 - y0), 0, 1); k = 1 + (r - 1) * f * f * (3 - 2 * f); m.v[:, 0] *= k; m.v[:, 2] *= k; m.transform(M)
    return ms


def incline(ms, M):
    [m.transform(M) for m in ms]; return ms


def lierre(rx, rz, h, seed=12, n=60, cotes=(-70, 72)):
    rng = np.random.default_rng(seed); ms = []
    for a0 in cotes:
        for i in range(n):
            y = rng.uniform(0, 1) ** 1.35 * h * 0.8 + 0.10; a = np.radians(a0) + rng.normal(0, 0.15) * (1.15 - y / 2.8); x, z, ny = on_wall(a, rx, rz, 0.075); s = rng.uniform(0.075, 0.125)
            lf = Mesh([(0, 0, 0), (-s * 0.72, -s * 0.62, 0.02), (0, -s * 1.5, 0.035), (s * 0.72, -s * 0.62, 0.02)], [[0, 1, 2], [0, 2, 3]]); lf.n[:] = (0, 0.25, 1); lf.color(mixc(H("#3E8650"), H("#86C062"), np.array([rng.uniform()]))[0]); lf.transform(T(x, y, z) @ Ry(ny) @ Rz(rng.uniform(-40, 40)) @ Rx(-rng.uniform(5, 30))); ms.append(z2(lf))
    return ms


def corps(rx, rz, h, fen=((-38, 1), (38, 2)), cote=True, degs=(28, -28, 62, -62, 118, -118, 152, -152, 180), zone=2, bois_=WOOD, seed=2, c=None, sur=-0.04):
    ms = murs(rx, rz, h, zone, c=c, sur=sur) + socle(rx, rz, seed) + poutres(rx, rz, h, degs, bois_) + porte(rz)
    for a, s in fen: ms += fenetre(a, rx, rz, seed=s)
    if cote: ms += fenetre(90, rx, rz, 1.25, 0.34, False) + fenetre(-90, rx, rz, 1.25, 0.34, False)
    return ms


# --------------------------------------------------------------------------- les treize
def boutique():
    rx, rz, h = 2.55, 2.05, 2.25; ms = corps(rx, rz, h, sur=0.32) + marquise(2.0, 2.05, rz + 0.02)
    hat = [dome(rx * 1.30, rz * 1.32, 1.05, 0.30, e=2.5, f=0.012), ruban(rx * 1.02, rz * 1.02, -0.22, 0.24, 3), Tu([(0.0, 1.30, 0), (0.03, 1.50, 0.02), (0.10, 1.62, 0.02)], [0.075, 0.05], 1, seg=8, n=6)]
    under = La([(1.03, -0.02), (1.22, 0.12), (1.30, 0.31)], 0, 0, 0, 1, seg=34, rx=rx, rz=rz * 1.01); under.c[:, :3] *= 0.86; hat.append(under)
    ms += coiffe(hat, rx, rz, T(-0.16, h + 0.02, 0) @ Rz(5))
    ms += enseigne(rx * 0.86, 1.95, rz * 0.72, lambda: [Ex([(-0.11, 0.08), (0.02, 0.12), (0.14, 0.0), (0.02, -0.12), (-0.11, -0.08)], 0.02, 0, 0, 0, 3, bevel=0.006), Sp(0.022, 0.022, 0.014, -0.06, 0.03, 0.012, 0, CREAM, 8, 5)])
    ms += incline(caisse(), T(-1.55, 0, rz + 0.55) @ Ry(18)) + incline(caisse("#FFB23F"), T(-2.10, 0, rz + 0.18) @ Ry(-12))
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30], [0, 1.6, rz + 1.0]])


def caisse(c="#E8566A"):
    ms = [B(0.52, 0.05, 0.40, 0, 0.0, 0, 0, WOOD_L, r=0.01)] + [B(0.52, 0.11, 0.03, 0, 0.05 + k * 0.13, s * 0.19, 0, WOOD_L, r=0.01) for s in (-1, 1) for k in (0, 1)] + [B(0.03, 0.24, 0.38, s * 0.25, 0.04, 0, 0, WOOD, r=0.01) for s in (-1, 1)]
    return ms + [Sp(0.072, 0.068, 0.072, -0.17 + 0.115 * (k % 4), 0.29 + 0.02 * (k % 2), -0.11 + 0.11 * (k // 4), 0, H(c) * R_.uniform(0.92, 1.02), 7, 5) for k in range(12)]


def jardinerie():
    rx, rz, h = 2.70, 2.15, 2.25; ms = corps(rx, rz, h, fen=((-40, 3), (40, 4)), seed=5) + lierre(rx, rz, h, 5, 70, (-66, 68, 150))
    hat = [bord(rx * 0.98, rz * 0.98, 1.05, 0.0, 0.13, 0.09, 5, 0.12), dome(rx * 0.86, rz * 0.86, 1.65, 0.05, e=3.0), ruban(rx * 0.865, rz * 0.865, 0.10, 0.36, 3)]
    for k in range(1, 7): hat.append(La([(1.0, 0), (1.012, 0.012), (1.0, 0.024)], 0, 0.42 + k * 0.17, 0, 1, seg=30, rx=rx * 0.86 * (1 - (max(0, 0.37 + k * 0.17) / 1.65) ** 3) ** (1 / 3), rz=rz * 0.86 * (1 - (max(0, 0.37 + k * 0.17) / 1.65) ** 3) ** (1 / 3)))
    for i, a in enumerate((-30, -12, 6, 24, 42)): x, z = np.sin(np.radians(a)) * rx * 0.90, np.cos(np.radians(a)) * rz * 0.90; hat += blossom(x, 0.30, z, 0.24 - 0.02 * abs(i - 2), H(("#FF8FA6", "#FFFFFF", "#FFD35C", "#FFFFFF", "#C9A2F5")[i]), Ry(a) @ Rx(82)) + [leaf(0.30, 0.09, T(x, 0.16, z) @ Ry(a) @ Rz(200 + i * 40) @ Rx(90))]
    ms += coiffe(hat, rx, rz, T(0, h + 0.06, 0) @ Rx(3) @ Rz(-3))
    for i, x in enumerate((-2.05, -1.60, 1.60, 2.05)): ms += incline(pot_fleuri(("#FF8FA6", "#FFD35C", "#C9A2F5", "#FFFFFF")[i]), T(x, 0, rz + 0.52 + 0.12 * (i % 2)))
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]])


def pot_fleuri(c, r=0.17, h=0.24):
    ms = [La([(0, 0), (r * 0.72, 0), (r * 0.94, h * 0.86), (r, h * 0.88), (r, h), (r * 0.84, h), (0, h * 0.86)], 0, 0, 0, 0, H("#C9744F"), 14)] + foliage(0, h - 0.03, 0, 0.17, 7, up=62)
    for i in range(4): a = i * 1.7; ms += blossom(np.cos(a) * 0.09, h + 0.20, np.sin(a) * 0.09, 0.075, H(c), Rx(18 * np.sin(a)) @ Rz(-18 * np.cos(a)))
    return ms


def port():
    rx, rz, h = 2.55, 2.05, 2.20; ms = corps(rx, rz, h, bois_=H("#7FA6C4"), seed=7, sur=0.30)
    band = [La([(1.0, -0.12), (1.05, -0.08), (1.05, 0.40), (1.0, 0.44)], 0, 0, 0, 3, seg=34, rx=rx * 1.0, rz=rz * 1.0), La([(1.045, 0), (1.065, 0.03), (1.045, 0.06)], 0, 0.05, 0, 0, GOLD, 34, rx=rx, rz=rz)]
    top = dome(rx * 1.24, rz * 1.24, 0.88, 0.52, e=2.6, f=0.02); under = La([(1.02, 0.40), (1.22, 0.46), (1.24, 0.53)], 0, 0, 0, 1, seg=34, rx=rx, rz=rz)
    a = np.linspace(-0.85, 0.85, 15); V = []
    for k, (d, dy) in enumerate(((0.0, 0.0), (0.55, -0.10), (0.95, -0.30), (0.93, -0.36), (0.5, -0.17), (0.0, -0.07))):
        for q in a: w = np.cos(q / 0.85 * PI / 2) ** 0.45 if abs(q) < 0.849 else 0.02; V.append((np.sin(q) * (rx * 1.04 + d * w), dy * w, np.cos(q) * (rz * 1.04 + d * w)))
    vis = Mesh(V, grid_faces(6, 15)); vis.recompute_normals(); vis.smooth_normals_by_position()
    if vis.n[15:30, 1].mean() < 0: vis.f = vis.f[:, ::-1]; vis.n = -vis.n
    vis.color(H("#3B3A5E")); hat = band + [top, under, z2(vis)]
    ank = [Tu([(0, -0.16, 0), (0, 0.16, 0)], 0.028, 0, GOLD, 6, n=2), Tu([(np.cos(q) * 0.15, -0.02 + np.sin(q) * 0.15, 0) for q in np.linspace(PI * 1.05, PI * 1.95, 9)], 0.026, 0, GOLD, 6), Tu([(-0.08, 0.09, 0), (0.08, 0.09, 0)], 0.022, 0, GOLD, 6, n=2), La([(0.035, -0.02), (0.058, 0), (0.035, 0.02)], 0, 0.19, 0, 0, GOLD, 10, M=Rx(90))]
    hat += incline(ank, T(0, 0.72, rz * 1.20) @ Rx(-8) @ S(1.35)); ms += coiffe(hat, rx, rz, T(0, h + 0.05, 0) @ Rz(-4))
    ms += incline(bouee(), T(-1.52, 1.25, rz * 0.90) @ Ry(-34)) + [Tu([(2.35, 0, 1.6), (2.42, 1.9, 1.55)], 0.045, 0, WOOD, 7, n=2), Tu([(2.05, 0, 2.05), (2.10, 0.85, 2.02)], 0.055, 0, WOOD_D, 7, n=2)]
    ms += [Tu([(2.42, 1.75, 1.55), (2.26, 1.35, 1.85), (2.10, 0.80, 2.02)], 0.016, 0, H("#E6D3AC"), 5, n=8)] + [Sp(0.085, 0.085, 0.085, *(np.array([2.42, 1.75, 1.55]) * (1 - k) + np.array([2.10, 0.80, 2.02]) * k + np.array([0, -0.06 - 0.10 * np.sin(k * PI), 0])), 0, H(c), 9, 6) for k, c in ((0.3, "#FF6F5E"), (0.55, "#FFFFFF"), (0.8, "#FFD166"))]
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]])


def bouee():
    ms = []
    for k in range(8): a = np.linspace(k * PI / 4, (k + 1) * PI / 4, 5); ms.append(Tu([(np.cos(q) * 0.26, np.sin(q) * 0.26, 0) for q in a], 0.085, 0, H("#FF6F5E") if k % 2 else WHITE, 8, caps=False))
    return ms


def atelier():
    rx, rz, h = 2.70, 2.15, 2.30; ms = corps(rx, rz, h, fen=((-40, 6), (40, 7)), seed=9, sur=0.30); rng = np.random.default_rng(4); fur = H("#F6E3C8"); hat = []
    for i in range(30): a = i * 2 * PI / 30; hat.append(Sp(0.36, 0.33, 0.36, np.sin(a) * rx * 1.07, 0.18 + rng.uniform(-0.04, 0.04), np.cos(a) * rz * 1.07, 0, fur * rng.uniform(0.95, 1.02), 8, 6))
    for i in range(24): a = (i + 0.5) * 2 * PI / 24; hat.append(Sp(0.33, 0.28, 0.33, np.sin(a) * rx * 0.98, 0.46 + rng.uniform(-0.04, 0.04), np.cos(a) * rz * 0.98, 0, fur * rng.uniform(0.95, 1.02), 8, 6))
    hat += [dome(rx * 0.96, rz * 0.96, 1.55, 0.35, e=2.5), Tu([(np.sin(a) * rx * 0.97 * np.cos(t), 0.35 + 1.56 * np.sin(t), np.cos(a) * rz * 0.97 * np.cos(t)) for a, t in [(0, q) for q in np.linspace(0.2, PI / 2, 9)]], 0.035, 3, seg=6), Tu([(0.0, 0.35 + 1.56 * np.sin(t), -rz * 0.97 * np.cos(t)) for t in np.linspace(0.2, PI / 2, 9)], 0.035, 3, seg=6), Tu([(s * rx * 0.97 * np.cos(t), 0.35 + 1.56 * np.sin(t), 0) for s in (1,) for t in np.linspace(0.2, PI / 2, 9)], 0.035, 3, seg=6), Tu([(-rx * 0.97 * np.cos(t), 0.35 + 1.56 * np.sin(t), 0) for t in np.linspace(0.2, PI / 2, 9)], 0.035, 3, seg=6), Sp(0.20, 0.17, 0.20, 0, 1.96, 0, 0, fur, 10, 7)]
    for s in (-1, 1):                                                       # oreillettes : deux larges auvents
        V = []; W = 0.95
        for k, (d, dy) in enumerate(((0.0, 0.0), (0.38, -0.35), (0.52, -0.80), (0.42, -1.18), (0.36, -1.14), (0.44, -0.78), (0.30, -0.36), (-0.06, -0.04))):
            w = W * (1.0 - 0.42 * (max(0, -dy) / 1.18) ** 2.2)
            for q in np.linspace(-1, 1, 9): V.append((s * (rx * 1.0 + d), dy, q * w))
        fl = Mesh(V, grid_faces(8, 9)); fl.recompute_normals(); fl.smooth_normals_by_position(); fl.color(v_wh()); fb = fl.copy(); fb.f = fb.f[:, ::-1]; fb.n = -fb.n; hat += [z2(fl, 1), z2(fb, 1)]
        for q in np.linspace(-1, 1, 7): hat.append(Sp(0.17, 0.16, 0.16, s * (rx + 0.40), -1.16 + 0.10 * q * q, q * 0.56, 0, fur * rng.uniform(0.95, 1.02), 7, 5))
        for q in (-1, 1): hat += [Sp(0.15, 0.17, 0.15, s * (rx + 0.40 + 0.10 * (t < 0.6)), -1.0 + t * 0.85, q * (0.60 + 0.30 * t), 0, fur * rng.uniform(0.95, 1.02), 7, 5) for t in np.linspace(0, 1, 5)]
        hat += [Tu([(s * (rx + 0.42), -1.25, 0), (s * (rx + 0.50), -1.62, 0.04)], 0.030, 3, seg=5, n=2), Sp(0.10, 0.10, 0.10, s * (rx + 0.50), -1.70, 0.04, 0, fur, 8, 6)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.02, 0)); ms += enseigne(rx * 0.80, 1.85, rz * 0.80, lambda: incline([Tu([(0, -0.13, 0), (0, 0.10, 0)], 0.022, 0, WOOD, 6, n=2), B(0.17, 0.075, 0.05, 0, 0.07, 0, 0, H("#8E8AA0"), r=0.015)], Rz(-28)))
    ms += incline(rondins(), T(-1.95, 0, rz + 0.45) @ Ry(8)); return ms, dict(taille=[rx + 0.15, rz + 0.15], lum=[[0.95, 1.36, rz + 0.30]], fumee=None)


def rondins():
    ms = []
    for x, y in ((-0.24, 0.12), (0, 0.12), (0.24, 0.12), (-0.12, 0.33), (0.12, 0.33), (0, 0.54)): ms += [Tu([(x, y, -0.42), (x, y, 0.42)], 0.115, 0, WOOD * R_.uniform(0.92, 1.06), 9, n=2), La([(0, 0), (0.10, 0), (0, 0.006)], x, y, 0.422, 0, WOOD_L, 12, M=Rx(90))]
    return ms


def musee():
    rx, rz, h = 3.25, 2.45, 2.65; ms = murs(rx, rz, h) + socle(rx, rz, 11, 1.5) + poutres(rx, rz, h, (), STONE, True) + porte(rz) + fenetre(-52, rx, rz, 1.35, 0.38, False) + fenetre(52, rx, rz, 1.35, 0.38, False) + fenetre(90, rx, rz, 1.35, 0.36, False) + fenetre(-90, rx, rz, 1.35, 0.36, False)
    for x in (-1.45, -0.85, 0.85, 1.45): ms += [La([(0.20, 0), (0.20, 0.08), (0.14, 0.14), (0.12, 1.0), (0.13, 1.95), (0.20, 2.05), (0.20, 2.14), (0, 2.14)], x, 0.14, rz + 0.62, 0, H("#F3EDE4"), 14)]
    ms += [B(3.5, 0.18, 1.15, 0, -0.02, rz + 0.45, 0, STONE, r=0.04), B(3.9, 0.10, 1.65, 0, -0.06, rz + 0.60, 0, STONE_D, r=0.04), B(3.45, 0.20, 0.62, 0, 2.26, rz + 0.55, 0, H("#F3EDE4"), r=0.04), Ex([(-1.70, 0), (1.70, 0), (0, 0.72)], 0.30, 0, 2.46, rz + 0.55, 3, bevel=0.03)]
    ms += [La([(np.cos(0) * 0.0, 0), (0.20, 0), (0, 0.03)], 0, 2.76, rz + 0.71, 0, GOLD, 18, M=Rx(90), glow=0.5)] + [Tu([(np.cos(a) * r, 2.76 + np.sin(a) * r, rz + 0.735) for a, r in zip(np.linspace(0, 11, 34), np.linspace(0.02, 0.15, 34))], 0.014, 0, H("#A8792C"), 5)]
    hat = [bord(rx * 0.96, rz * 0.96, 0.62, 0.0, 0.16, 0.0, 2, 0.34), dome(rx * 0.94, rz * 0.94, 2.0, 0.02, e=2.25), ruban(rx * 0.95, rz * 0.95, 0.12, 0.30, 3), La([(0, 0), (0.24, 0), (0.22, 0.10), (0.10, 0.17), (0, 0.18)], 0, 1.98, 0, 1, seg=14)]
    hat += [Tu([(np.sin(a) * rx * 0.945 * np.cos(t) ** 0.89, 0.02 + 2.0 * np.sin(t) ** 0.89, np.cos(a) * rz * 0.945 * np.cos(t) ** 0.89) for t in np.linspace(0.28, PI / 2, 10)], 0.030, 1, seg=5) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    ms += coiffe(hat, rx, rz, T(0, h + 0.10, -0.10) @ Rx(3)); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[1.1, 1.5, rz + 1.0], [-1.1, 1.5, rz + 1.0]], seuil=[0, rz + 1.75], porte=[0, rz + 0.5], colonnes=[[x, rz + 0.62] for x in (-1.45, -0.85, 0.85, 1.45)])


def cafe():
    rx, rz, h = 2.65, 2.25, 2.30; ms = corps(rx, rz, h, fen=((-40, 8), (40, 9)), seed=13, sur=0.40) + marquise(2.2, 2.10, rz + 0.02, 0.95, 7, 3, 2); rng = np.random.default_rng(8)
    hat = [La([(1.0, -0.08), (1.045, -0.02), (1.03, 0.72), (0.98, 0.78)], 0, 0, 0, 1, seg=36, rx=rx * 1.0, rz=rz * 1.0)] + [Tu([(np.sin(a) * rx * 1.045, 0.05, np.cos(a) * rz * 1.045), (np.sin(a) * rx * 1.035, 0.70, np.cos(a) * rz * 1.035)], 0.020, 1, seg=5, n=2) for a in np.linspace(0, 2 * PI, 31)[:-1]]
    for i in range(9): a = i * 2 * PI / 9; hat.append(Sp(1.15, 0.78, 1.10, np.sin(a) * rx * 0.72, 1.18 + 0.06 * (i % 2), np.cos(a) * rz * 0.72, 1, seg=14, rings=9))
    hat += [Sp(1.6, 0.85, 1.4, 0, 1.52, 0, 1, seg=18, rings=10), ruban(rx * 1.045, rz * 1.045, 0.0, 0.16, 3)]
    ms += coiffe(hat, rx, rz, T(0.05, h + 0.03, 0) @ Rz(-5))
    ms += enseigne(-rx * 0.88, 1.92, rz * 0.68, lambda: [La([(0, 0), (0.055, 0), (0.085, 0.10), (0.075, 0.10), (0, 0.09)], -0.015, -0.09, 0.0, 3, seg=12), Tu([(0.06, -0.01, 0), (0.12, -0.02, 0), (0.055, -0.065, 0)], 0.012, 3, seg=5, n=8), Tu([(-0.03, 0.04, 0.01), (-0.01, 0.09, 0.01), (-0.03, 0.14, 0.01)], 0.010, 0, H("#C9A98A"), 5, n=6), Tu([(0.02, 0.04, 0.01), (0.04, 0.09, 0.01), (0.02, 0.13, 0.01)], 0.010, 0, H("#C9A98A"), 5, n=6)])
    for s, x in ((1, 2.25), (-1, -2.25)): ms += [Cy(0.32, 0.32, 0.03, x, 0.44, rz + 0.75, 0, CREAM, 18), Tu([(x, 0, rz + 0.75), (x, 0.44, rz + 0.75)], 0.035, 0, H("#5B4636"), 7, n=2), Cy(0.20, 0.16, 0.03, x, 0, rz + 0.75, 0, H("#5B4636"), 14), Cy(0.045, 0.055, 0.075, x + 0.06, 0.47, rz + 0.72, 3, seg=9)] + [Cy(0.17, 0.17, 0.05, x + dx, 0.24, rz + 0.75 + dz, 3, seg=14) for dx, dz in ((0.02, 0.55), (0.52 * s, 0.05))] + [Tu([(x + dx, 0, rz + 0.75 + dz), (x + dx, 0.24, rz + 0.75 + dz)], 0.03, 0, H("#5B4636"), 6, n=2) for dx, dz in ((0.02, 0.55), (0.52 * s, 0.05))]
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30], [0, 1.7, rz + 1.0]], tables=[[2.25, rz + 0.75], [-2.25, rz + 0.75]])


def couture():
    rx, rz, h = 2.60, 2.10, 2.30; ms = corps(rx, rz, h, fen=((-40, 10), (40, 11)), seed=17) + marquise(1.8, 2.05, rz + 0.02, 0.70, 5, 1, 2)
    hat = [bord(rx * 0.90, rz * 0.90, 1.55, 0.06, 0.12, 0.20, 3, 0.22, 48, ph=0.6), dome(rx * 0.84, rz * 0.84, 1.22, 0.05, e=2.7), ruban(rx * 0.85, rz * 0.85, 0.10, 0.40, 3)]
    for s in (-1, 1): hat.append(Ex([(0, 0), (0.50, 0.24), (0.62, 0.0), (0.50, -0.24)], 0.09, 0, 0, 0, 3, bevel=0.03, M=T(0.95, 0.34, rz * 0.86) @ Ry(24) @ Rz(0 if s > 0 else 180)))
    hat += [Sp(0.13, 0.13, 0.10, 0.95, 0.34, rz * 0.89, 3)] + blossom(-0.75, 0.42, rz * 0.86, 0.42, H("#FFF3F6"), Ry(-20) @ Rx(80)) + blossom(-1.32, 0.34, rz * 0.68, 0.27, H("#FFD98A"), Ry(-36) @ Rx(80)) + [Tu([(-0.55, 0.5, rz * 0.80), (-0.2, 1.3, rz * 0.55), (0.35, 2.05, 0.1), (0.95, 2.25, -0.35)], [0.03, 0.012], 0, WHITE, 5, n=12)]
    P = np.array(bezier([(-0.55, 0.5, rz * 0.80), (-0.2, 1.3, rz * 0.55), (0.35, 2.05, 0.1), (0.95, 2.25, -0.35)], 14)); hat += [leaf(0.36 * (1 - abs(i - 7) / 12), 0.060, T(*P[i]) @ Ry(18) @ Rz(np.degrees(np.arctan2(*(P[min(i + 1, 13)] - P[i - 1])[[1, 0]])) + s * 38), H("#FFF3F6") * (1.0 if s > 0 else 0.95), 0) for i in range(2, 14) for s in (-1, 1)]
    ms += coiffe(hat, rx, rz, T(0, h + 0.12, 0) @ Rz(-6) @ Rx(3))
    ms += enseigne(rx * 0.86, 1.80, rz * 0.72, lambda: [Cy(0.09, 0.09, 0.03, 0, 0.09, 0, 0, WOOD, 12), Cy(0.09, 0.09, 0.03, 0, -0.13, 0, 0, WOOD, 12), Cy(0.065, 0.065, 0.19, 0, -0.10, 0, 3, seg=12), Tu([(0.06, 0.02, 0.02), (0.14, 0.04, 0.03), (0.12, 0.15, 0.03)], 0.008, 3, seg=4, n=7)])
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]])


def fanion(x, y, z, zone=3, c=None, s=1.0):
    """Hampe doree et petit fanion a deux pointes."""
    return [Tu([(x, y, z), (x, y + 0.95 * s, z)], 0.020, 0, GOLD, 6, n=2), Sp(0.045, 0.045, 0.045, x, y + 0.97 * s, z, 0, GOLD, 8, 6), Ex([(0, 0), (0.50 * s, 0.03), (0.40 * s, 0.14 * s), (0.50 * s, 0.25 * s), (0, 0.28 * s)], 0.016, x + 0.015, y + 0.62 * s, z, zone, c, bevel=0.004)]


def tourelle(x, z, y=2.72):
    """Tourelle d'angle, coiffee de son propre petit haut-de-forme."""
    pierre = H("#E9E2D8"); ms = [La([(0.52, 0), (0.54, 0.05), (0.50, 0.42), (0.44, 0.48)], x, 0, z, 0, STONE_D, 18), La([(0.43, 0.40), (0.42, y - 0.30), (0.44, y - 0.22), (0.50, y - 0.10), (0.50, y), (0, y + 0.01)], x, 0, z, 2, seg=18)]
    for q in (0.95, y - 0.36): ms.append(La([(0.42, 0), (0.465, 0.02), (0.465, 0.07), (0.42, 0.09)], x, q, z, 0, GOLD if q > 1 else pierre, 18))
    # deux fenetres hautes, allumees la nuit
    for a in (0, 90 if x > 0 else -90):
        M = T(x, 0, z) @ Ry(a); ms += [Ex(arch_poly(0.30, 0.66), 0.05, 0, 0, 0, 0, pierre, 0.012, M=M @ T(0, 1.25, 0.415)), Ex(arch_poly(0.20, 0.54), 0.05, 0, 0, 0, 0, H("#9ED8EE"), 0.006, glow=0.9, M=M @ T(0, 1.30, 0.435)), Tu([(0, 1.32, 0.468), (0, 1.80, 0.468)], 0.012, 0, WHITE, 4, n=2, )]
        ms[-1].transform(M)
    ms += [La([(0.36, 0.0), (0.70, 0.02), (0.74, 0.06), (0.70, 0.10), (0.40, 0.09)], x, y + 0.02, z, 1, seg=20), La([(0.40, 0), (0.385, 0.34), (0.42, 0.80), (0.40, 0.84), (0, 0.86)], x, y + 0.10, z, 1, seg=20), La([(0.40, 0), (0.425, 0.02), (0.42, 0.20), (0.395, 0.22)], x, y + 0.12, z, 3, seg=20)]
    return ms + fanion(x, y + 0.94, z, 3)


def mairie():
    """La maison de tous : perron et tapis rouge, balcon d'honneur sur colonnes, deux tourelles, et le grand haut-de-forme a horloge."""
    rx, rz, h = 3.02, 2.38, 2.55; pierre = H("#F3EDE4"); zb = rz + 0.42
    ms = corps(rx, rz, h, fen=((-31, 12), (31, 13)), seed=19, degs=(118, -118, 152, -152, 180))
    # perron et tapis
    ms += [B(2.70, 0.10, 1.30, 0, -0.05, rz + 0.52, 0, STONE_D, r=0.045), B(2.36, 0.10, 1.02, 0, 0.01, rz + 0.40, 0, pierre, r=0.04), B(0.86, 0.022, 1.06, 0, 0.108, rz + 0.41, 0, H("#C9485B"), r=0.008), B(0.98, 0.016, 1.06, 0, 0.106, rz + 0.405, 0, GOLD, r=0.006)]
    # colonnes et balcon d'honneur
    for x in (-1.06, 1.06): ms += [La([(0.17, 0), (0.17, 0.08), (0.115, 0.14), (0.10, 1.0), (0.11, 1.86), (0.17, 1.96), (0.17, 2.06), (0, 2.06)], x, 0.08, rz + 0.70, 0, pierre, 14), La([(0.112, 0), (0.135, 0.02), (0.112, 0.04)], x, 0.62, rz + 0.70, 0, GOLD, 14)]
    ms += [B(2.62, 0.15, 0.98, 0, 2.13, zb, 0, pierre, r=0.04), B(2.70, 0.05, 1.04, 0, 2.26, zb, 0, GOLD, r=0.02)]
    zf = zb + 0.44; rail = [(-1.25, 2.72, rz - 0.02), (-1.25, 2.72, zf), (1.25, 2.72, zf), (1.25, 2.72, rz - 0.02)]
    ms += [Tu(rail[k:k + 2], 0.042, 0, GOLD, 7, n=2) for k in range(3)] + [Sp(0.075, 0.075, 0.075, x, 2.76, zf, 0, GOLD, 9, 6) for x in (-1.25, 1.25)]
    bal = [(0.045, 0), (0.030, 0.06), (0.058, 0.17), (0.028, 0.29), (0.040, 0.40)]
    ms += [La(bal, x, 2.30, zf, 0, pierre, 8) for x in np.linspace(-1.25, 1.25, 12)] + [La(bal, s * 1.25, 2.30, z, 0, pierre, 8) for s in (-1, 1) for z in np.linspace(rz + 0.14, zf - 0.22, 3)]
    # draperie au bord du balcon : festons aux couleurs de la mairie
    for k in range(5):
        x0 = -1.18 + k * 0.472; q = np.linspace(0, PI, 9); ms.append(Ex([(x0, 0), *[(x0 + 0.236 - 0.236 * np.cos(t), -0.17 * np.sin(t)) for t in q], (x0 + 0.472, 0)], 0.022, 0, 2.18, zf + 0.075, 3 if k % 2 == 0 else 1, bevel=0.005))
    ms += [Sp(0.040, 0.040, 0.030, -1.18 + k * 0.472, 2.18, zf + 0.09, 0, GOLD, 8, 5) for k in range(6)]
    # les deux tourelles d'angle
    for s in (-1, 1): ms += tourelle(s * 2.56, rz - 0.40)
    # le grand chapeau : bord dore, ruban etoile, blason et laurier sous l'horloge
    k = 0.70; hat = [bord(rx * k, rz * k, 1.30, 0.0, 0.16, 0.0, 2, -0.10), La([(1.0, 0.0), (0.97, 0.9), (0.99, 1.8), (1.07, 2.55), (1.04, 2.64), (0, 2.68)], 0, 0, 0, 1, seg=36, rx=rx * k, rz=rz * k), ruban(rx * k, rz * k, 0.10, 0.54, 3)]
    hat += [La([(1.055, 0), (1.095, 0.045), (1.05, 0.09)], 0, 2.54, 0, 0, GOLD, 36, rx=rx * k, rz=rz * k)] + [La([(1.0, 0), (1.045, 0.025), (1.0, 0.05)], 0, y, 0, 0, GOLD, 36, rx=rx * k, rz=rz * k) for y in (0.08, 0.64)]
    for a in np.linspace(0, 2 * PI, 13)[1:-1]: hat.append(St(0.13, 0, 0.37, rz * k * 1.0 + 0.055, 0, CREAM, 0.03, M=np.eye(4))); hat[-1].transform(Ry(np.degrees(a)) @ S(1, 1, 1)); hat[-1].v[:, 0] *= rx / rz
    zc = rz * k; clk = [La([(0, 0), (0.60, 0), (0.60, 0.06), (0, 0.07)], 0, 0, 0, 0, CREAM, 30, glow=0.55), La([(0.58, 0), (0.71, 0.06), (0.58, 0.14)], 0, 0, 0, 0, GOLD, 30)] + [Sp(0.036, 0.02, 0.036, np.sin(a) * 0.48, 0.075, np.cos(a) * 0.48, 0, H("#5B4A7A"), 6, 4) for a in np.linspace(0, 2 * PI, 13)[:-1]]
    hat += incline(clk, T(0, 1.62, zc + 0.045) @ Rx(93))      # penche un peu, comme le chapeau qui s'evase
    for s in (-1, 1):
        for q in range(8): a = np.radians(-80 + q * 20); r = 0.84; hat.append(leaf(0.30, 0.070, T(s * r * np.cos(a), 1.62 + r * np.sin(a), zc + 0.055 - 0.16 * np.cos(a) ** 2 + 0.03 * np.sin(a)) @ Rz(np.degrees(a) + 68 if s > 0 else 112 - np.degrees(a)) @ Rx(90), GOLD, 0))
    hat += [Ex([(-0.30, 0.28), (0.30, 0.28), (0.30, -0.06), (0.17, -0.26), (0, -0.36), (-0.17, -0.26), (-0.30, -0.06)], 0.07, 0, 0.42, zc + 0.10, 0, GOLD, bevel=0.02), Ex([(-0.24, 0.22), (0.24, 0.22), (0.24, -0.04), (0.14, -0.21), (0, -0.29), (-0.14, -0.21), (-0.24, -0.04)], 0.05, 0, 0.42, zc + 0.145, 1, bevel=0.01), St(0.15, 0, 0.42, zc + 0.185, 0, CREAM, 0.03)]
    hat += [La([(0.20, 0), (0.16, 0.06), (0.06, 0.12), (0.05, 0.22), (0, 0.24)], 0, 2.66, 0, 0, GOLD, 14), St(0.24, 0, 3.06, 0, 0, GOLD, 0.07, glow=0.5)]
    info = dict(horloge=[0, h + 0.42 + 1.62, zc + 0.155]); toit = [bord(rx * 0.98, rz * 0.98, 0.40, h - 0.04, 0.16, 0.0, 2, 0.10, zone=1), dome(rx * 0.99, rz * 0.99, 0.55, h - 0.02, e=2.4)]
    coiffe(toit, rx, rz, T(0, 0, 0), h + 0.1, h + 0.6); ms += toit + incline(hat, T(0, h + 0.42, 0))
    info.update(taille=[3.17, 2.52], lum=[[0.95, 1.50, rz + 0.62], [0, h + 2.05, zc + 0.7]], porte=[0, rz + 0.2], seuil=[0, rz + 1.42], colonnes=[[x, rz + 0.70] for x in (-1.06, 1.06)]); return ms, info


def salle_fetes():
    rx, rz, h = 3.15, 2.45, 2.35; ms = corps(rx, rz, h, fen=((-36, 14), (36, 15)), seed=23) + marquise(2.4, 2.12, rz + 0.02, 0.95, 9, 1, 3)
    HT = 3.9; hat = [La([(1.04, 0), (1.0, 0.06), (0.03, HT), (0, HT)], 0, 0, 0, 1, seg=40, rx=rx * 0.98, rz=rz * 0.98)]
    n = 60; t = np.linspace(0.03, 0.96, n); a = t * 2 * PI * 3.2; P = np.stack([np.sin(a) * (rx * 0.99 * (1 - t) + 0.06), 0.06 + t * HT, np.cos(a) * (rz * 0.99 * (1 - t) + 0.06)], 1); hat.append(z2(sweep(P, np.linspace(0.17, 0.05, n), 6, color=v_wh()), 3))
    rng = np.random.default_rng(3)
    for i in range(24): q = rng.uniform(0.05, 0.75); b = rng.uniform(0, 2 * PI); hat.append(Sp(0.11, 0.11, 0.11, np.sin(b) * rx * 0.99 * (1 - q), 0.08 + q * HT, np.cos(b) * rz * 0.99 * (1 - q), 0, H(("#FFD166", "#FFFFFF", "#8CC4F4", "#6CC9AD")[i % 4]), 7, 5))
    hat += [Sp(0.10, 0.34, 0.10, np.sin(b) * 0.24, HT + 0.12 + 0.05 * (i % 2), np.cos(b) * 0.24, 3 if i % 2 else 0, None if i % 2 else H("#FFD166"), 7, 5) for i, b in enumerate(np.linspace(0, 2 * PI, 9)[:-1])] + [Sp(0.26, 0.26, 0.26, 0, HT + 0.10, 0, 3, seg=12, rings=8)]
    for i in range(20): b = i * 2 * PI / 20; hat.append(Sp(0.30, 0.22, 0.30, np.sin(b) * rx * 1.01, 0.02, np.cos(b) * rz * 1.01, 0 if i % 2 else 3, H("#FFF3F6") if i % 2 else None, 8, 6))
    ms += coiffe(hat, rx, rz, T(0, h - 0.02, 0) @ Rz(5)); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30], [0, 1.7, rz + 1.0]])


def v_wh(): return np.ones(3)


def loisirs():
    rx, rz, h = 3.05, 2.40, 2.35; ms = corps(rx, rz, h, fen=((-36, 16), (36, 17)), seed=29, sur=0.15); cs = [("#FF8D78"), ("#FFD166"), ("#6CC9AD"), ("#8CC4F4"), ("#FF8D78"), ("#FFD166"), ("#6CC9AD"), ("#8CC4F4")]; hat = []
    for i in range(8):
        a = np.linspace(i * PI / 4, (i + 1) * PI / 4, 6); V = []; E = 2.3
        for t in np.linspace(0, PI / 2, 10): r, k = np.cos(t) ** (2 / E) if t < PI / 2 - 1e-6 else 0.0, np.sin(t) ** (2 / E); V += [(np.sin(q) * rx * 1.04 * r, 1.85 * k, np.cos(q) * rz * 1.04 * r) for q in a]
        m = Mesh(V, grid_faces(10, 6)); m.recompute_normals(); m.smooth_normals_by_position()
        if np.mean(np.sum(m.n * m.v, 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(H(cs[i])); hat.append(z2(m)); q = i * PI / 4; hat.append(Tu([(np.sin(q) * rx * 1.045 * np.cos(t) ** (2 / E), 1.86 * np.sin(t) ** (2 / E), np.cos(q) * rz * 1.045 * np.cos(t) ** (2 / E)) for t in np.linspace(0.02, 1.5, 9)], 0.028, 0, WHITE, 5))
    hat += [ruban(rx * 1.035, rz * 1.035, -0.12, 0.30, 3), Tu([(0, 1.83, 0), (0, 2.42, 0)], 0.055, 0, GOLD, 8, n=2), Sp(0.13, 0.13, 0.13, 0, 1.90, 0, 0, GOLD, 10, 7)]
    a = np.linspace(-0.75, 0.75, 13); V = []
    for d, dy in ((0.0, 0.02), (0.6, -0.05), (0.98, -0.20), (0.96, -0.27), (0.5, -0.12), (0.0, -0.06)):
        for q in a: w = np.cos(q / 0.75 * PI / 2) ** 0.45 if abs(q) < 0.749 else 0.02; V.append((np.sin(q) * (rx * 1.05 + d * w), dy * w, np.cos(q) * (rz * 1.05 + d * w)))
    vis = Mesh(V, grid_faces(6, 13)); vis.recompute_normals(); vis.smooth_normals_by_position()
    if vis.n[13:26, 1].mean() < 0: vis.f = vis.f[:, ::-1]; vis.n = -vis.n
    vis.color(v_wh()); hat.append(z2(vis, 3)); ms += coiffe(hat, rx, rz, T(0, h, 0))
    ms += enseigne(rx * 0.86, 1.85, rz * 0.72, lambda: [St(0.16, 0, 0, 0, 0, GOLD, 0.03)]); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]], helice=[0, h + 2.42, 0])


def helice():
    return [Sp(0.12, 0.10, 0.12, 0, 0, 0, 0, GOLD, 10, 7)] + [m for s in (0, 180) for m in incline([Ex([(0, -0.03), (0.35, -0.16), (1.05, -0.17), (1.25, 0.0), (1.05, 0.17), (0.35, 0.10), (0, 0.03)], 0.05, 0, 0, 0, 0, H("#FF8D78") if s else H("#8CC4F4"), 0.015, M=Rx(68))], Ry(s))]


def bibliotheque():
    rx, rz, h = 2.90, 2.30, 2.55; ms = corps(rx, rz, h, fen=((-38, 18), (38, 19)), seed=31, sur=0.2) + lierre(rx, rz, h, 9, 50, (-64, 140))
    hat = [La([(1.03, -0.10), (1.05, 0.0), (0.98, 0.55), (0.80, 0.85), (0, 0.95)], 0, 0, 0, 1, seg=34, rx=rx, rz=rz), ruban(rx * 1.045, rz * 1.045, -0.06, 0.22, 3)]
    brd = [B(5.3, 0.16, 5.3, 0, 0, 0, 1, r=0.06, seg=2), La([(0, 0), (0.17, 0), (0.12, 0.10), (0, 0.13)], 0, 0.16, 0, 3, seg=14)]; tz = 2.45
    brd += [Tu([(0, 0.20, 0), (1.3, 0.21, 0.9), (tz, 0.18, tz), (tz + 0.10, -0.25, tz + 0.10), (tz + 0.10, -0.75, tz + 0.10)], 0.035, 3, seg=6, n=18), Sp(0.10, 0.10, 0.10, tz + 0.10, -0.78, tz + 0.10, 3)] + [Tu([(tz + 0.10, -0.82, tz + 0.10), (tz + 0.10 + np.cos(a) * 0.10, -1.32, tz + 0.10 + np.sin(a) * 0.10)], 0.022, 3, seg=4, n=2) for a in np.linspace(0, 2 * PI, 8)[:-1]]
    hat += incline(brd, T(0, 0.92, 0) @ Ry(45) @ S(0.86)); ms += coiffe(hat, rx, rz, T(0, h, 0) @ Rz(4) @ Rx(3))
    ms += enseigne(-rx * 0.87, 1.85, rz * 0.70, lambda: [Ex([(0, -0.09), (0.15, -0.06), (0.15, 0.10), (0, 0.07)], 0.02, 0, 0, 0, 3, bevel=0.004), Ex([(0, -0.09), (-0.15, -0.06), (-0.15, 0.10), (0, 0.07)], 0.02, 0, 0, 0, 3, bevel=0.004)]); return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30]])


def gare_du_ciel(rx, rz, h):
    """Ce qui fait de la gare une gare des nuages : un grand nuage pose sur son kepi, un arc-en-ciel, des etoiles, du coton au pied des murs."""
    from nuages_decor import coton, ARC
    P_ = H("#FFF7FB"); OR_ = H("#FFD36B"); r = np.random.default_rng(6); nu = lambda b, k, t, f: z2(coton(b, k, t, f, None, "objet", P_), 0, 0.0); y = h + 1.30
    b = [(0, y + 0.10, -0.05, 2.75, 0.50, 1.55), (-1.45, y + 0.52, 0.0, 1.05, 0.62, 0.95), (1.35, y + 0.55, -0.05, 1.10, 0.66, 0.95), (0.0, y + 0.72, -0.1, 1.05, 0.72, 0.90)]
    for k in range(18): a = 2 * PI * k / 18; q = r.uniform(0.88, 1.16); b.append((np.sin(a) * rx * 0.90, y - 0.05 + 0.05 * (k % 2), np.cos(a) * rz * 0.88, 0.70 * q, 0.40 * q, 0.56 * q))
    ms = [nu(b, 0.14, 2600, 0.26)]; b = []
    for k in range(26):
        a = 2 * PI * (k + 0.5) / 26
        if np.cos(a) > 0 and abs(np.sin(a) * rx) < 1.55: continue                       # la porte et le perron restent libres
        q = r.uniform(0.82, 1.2); b.append((np.sin(a) * (rx + 0.10), 0.10, np.cos(a) * (rz + 0.10), 0.52 * q, 0.30 * q, 0.42 * q))
    ms.append(nu(b, 0.10, 1700, 0.16))
    # l'arc-en-ciel, pose d'un nuage a l'autre
    for k, c in enumerate(ARC): R_ = 1.62 - 0.085 * k; ms.append(Tu([(np.cos(a) * R_, y + 0.62 + np.sin(a) * R_ * 0.98, -0.20) for a in np.linspace(0.02, PI - 0.02, 33)], 0.050, 0, c, seg=6, glow=0.25))
    for s_ in (-1, 1): ms.append(nu([(s_ * 1.38, y + 0.80, -0.16, 0.42, 0.28, 0.40), (s_ * 1.66, y + 0.72, -0.05, 0.30, 0.22, 0.30), (s_ * 1.08, y + 0.74, -0.02, 0.30, 0.20, 0.28)], 0.06, 360, 0.10))
    # des etoiles au bout de fines tiges, et une lune
    for x, yy, zz, R_ in ((-2.75, 0.95, 0.30, 0.20), (2.72, 1.05, 0.15, 0.22), (-2.15, 1.55, -0.50, 0.15), (2.15, 1.62, -0.45, 0.16)): ms += [Tu([(x, y - 0.1, zz), (x * 1.01, y + yy, zz)], 0.018, 0, OR_, 5, n=2), St(R_, x * 1.01, y + yy + R_ * 0.8, zz, 0, OR_, 0.06, glow=0.9)]
    # deux lampions-etoiles, de chaque cote de la porte
    for s_ in (-1, 1): ms += [Tu([(s_ * 1.18, 1.98, rz * 0.90), (s_ * 1.18, 2.12, rz * 0.90 + 0.22), (s_ * 1.18, 2.06, rz * 0.90 + 0.40), (s_ * 1.18, 1.94, rz * 0.90 + 0.42)], 0.024, 0, OR_, 6), St(0.15, s_ * 1.18, 1.76, rz * 0.90 + 0.42, 0, H("#FFF1B8"), 0.10, glow=1.0)]
    return ms


def gare():
    rx, rz, h = 3.45, 2.10, 2.40; ms = corps(rx, rz, h, fen=((-46, 20), (46, 21)), seed=37, sur=0.2); ms += fenetre(-24, rx, rz, 1.30, 0.30, False) if False else []
    hat = [La([(1.0, -0.06), (1.03, 0.0), (0.97, 1.25), (0.90, 1.40), (0, 1.46)], 0, 0, 0, 1, seg=36, rx=rx, rz=rz), ruban(rx * 1.02, rz * 1.02, 0.02, 0.32, 3), La([(1.0, 0), (1.02, 0.03), (1.0, 0.06)], 0, 1.20, 0, 0, GOLD, 36, rx=rx * 0.965, rz=rz * 0.965)]; V = []; a = np.linspace(-0.9, 0.9, 15)
    for d, dy in ((0.0, 0.0), (0.55, -0.10), (0.92, -0.28), (0.90, -0.34), (0.5, -0.17), (0.0, -0.07)):
        for q in a: w = np.cos(q / 0.9 * PI / 2) ** 0.45 if abs(q) < 0.899 else 0.02; V.append((np.sin(q) * (rx * 1.02 + d * w), dy * w, np.cos(q) * (rz * 1.02 + d * w)))
    vis = Mesh(V, grid_faces(6, 15)); vis.recompute_normals(); vis.smooth_normals_by_position()
    if vis.n[15:30, 1].mean() < 0: vis.f = vis.f[:, ::-1]; vis.n = -vis.n
    vis.color(H("#3B3A5E")); hat += [z2(vis), St(0.36, 0, 0.80, rz * 0.99, 0, GOLD, 0.05, glow=0.6)] + incline([leaf(0.50, 0.11, T(0, 0, 0) @ Rz(90 + s * (62 + 0)), GOLD, 0) for s in (-1, 1)], T(0, 0.52, rz * 1.0)); ms += coiffe(hat, rx, rz, T(0, h, 0) @ Rx(-4))
    ms += gare_du_ciel(rx, rz, h)
    ms += [B(9.4, 0.22, 1.7, 0, -0.02, -rz - 1.10, 0, STONE, r=0.05), B(9.5, 0.06, 0.25, 0, 0.19, -rz - 1.85, 0, H("#FFD166"), r=0.02)] + [Sp(0.42 + 0.10 * (i % 3), 0.20, 0.45, -5.4 + i * 0.72, 0.02, -rz - 2.75 + 0.10 * (i % 2), 0, H("#F7F4FF"), 9, 6) for i in range(16)]
    return ms, dict(taille=[rx + 0.12, rz + 0.12], lum=[[0.95, 1.36, rz + 0.30], [0, 1.8, -rz - 1.2]], quai=[0, -rz - 1.1, 4.6, 0.80], voie=-rz - 2.75)


def train():
    w = H("#F7F4FF"); ms = [Sp(1.05, 0.62, 0.70, 0, 0.75, 0, 0, w, 16, 10), Sp(0.72, 0.60, 0.66, 0.85, 0.85, 0, 0, w, 14, 9), Sp(0.66, 0.70, 0.66, -0.80, 1.0, 0, 0, w, 14, 9), Cy(0.20, 0.15, 0.55, 0.95, 1.25, 0, 0, H("#8F7EE6"), 12), La([(0.16, 0), (0.27, 0.10), (0.24, 0.13), (0, 0.10)], 0.95, 1.78, 0, 0, H("#FFD166"), 12), Ex(round_poly(0.24, 0.24), 0.06, -0.80, 1.12, 0.62, 0, H("#9ED8EE"), 0.01, glow=0.9), Sp(0.10, 0.10, 0.10, 1.55, 0.95, 0, 0, H("#FFE6A8"), 9, 6, glow=1.0), Tu([(1.3, 0.35, -0.5), (1.65, 0.28, 0), (1.3, 0.35, 0.5)], 0.06, 0, H("#FF8D78"), 7, n=9)]
    for k in (1, 2):
        x = -2.35 * k + 0.35; ms += [Sp(1.0, 0.52, 0.66, x, 0.66, 0, 0, w, 14, 9), Sp(0.50, 0.46, 0.60, x - 0.55, 0.82, 0, 0, w, 12, 8), Sp(0.50, 0.46, 0.60, x + 0.55, 0.82, 0, 0, w, 12, 8), Tu([(x + 1.0, 0.55, 0), (x + 1.45, 0.55, 0)], 0.05, 0, GOLD, 6, n=2), B(1.5, 0.08, 0.95, x, 1.15, 0, 0, H("#FF8D78") if k == 1 else H("#6CC9AD"), r=0.03)] + [Ex(round_poly(0.17, 0.17), 0.06, x + dx, 0.80, 0.63, 0, H("#9ED8EE"), 0.01, glow=0.9) for dx in (-0.45, 0.0, 0.45)]
    return ms


def kiosque():
    ms = [La([(0, -0.5), (2.75, -0.5), (2.75, 0.22), (2.65, 0.28), (0, 0.28)], 0, 0, 0, 0, STONE, 8), La([(0, 0.28), (2.45, 0.28), (2.40, 0.33), (0, 0.33)], 0, 0, 0, 0, WOOD_L, 8)]; ms += [B(1.3, 0.14, 0.42, 0, 0.0, 2.72, 0, STONE, r=0.03), B(1.5, 0.08, 0.80, 0, -0.03, 2.85, 0, STONE_D, r=0.03)]
    A = np.linspace(0, 2 * PI, 9)[:-1] + PI / 8
    for i, a in enumerate(A):
        x, z = np.sin(a) * 2.25, np.cos(a) * 2.25; ms.append(La([(0.11, 0), (0.07, 0.10), (0.055, 1.2), (0.07, 1.95), (0.12, 2.05), (0, 2.05)], x, 0.30, z, 2, seg=10))
        a2 = a + PI / 4
        if i != 7: x2, z2_ = np.sin(a2) * 2.25, np.cos(a2) * 2.25; ms += [Tu([(x, y, z), (x2, y, z2_)], 0.032, 2, seg=6, n=2) for y in (0.55, 0.98)] + [Tu([(x + (x2 - x) * k, 0.55, z + (z2_ - z) * k), (x + (x2 - x) * k, 0.98, z + (z2_ - z) * k)], 0.018, 2, seg=5, n=2) for k in (0.2, 0.4, 0.6, 0.8)]
    n = 16; V = []; a = np.linspace(0, 2 * PI, n * 4 + 1); hat = []
    for i in range(n):
        q = np.linspace(i * 2 * PI / n, (i + 1) * 2 * PI / n, 5); V = []
        for r, y in ((0.05, 1.62), (0.9, 1.42), (1.8, 0.98), (2.6, 0.36), (3.0, -0.10)): V += [(np.sin(p) * r * (1 - 0.035 * np.sin((p - q[0]) / (q[-1] - q[0]) * PI) * (r / 3.0)), y + (0.12 * np.sin((p - q[0]) / (q[-1] - q[0]) * PI) if r > 2.9 else 0), np.cos(p) * r) for p in q]
        m = Mesh(V, grid_faces(5, 5)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(v_wh()); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] *= 0.82; hat += [z2(m, 1 if i % 2 else 3), z2(b, 1 if i % 2 else 3)]; p = q[0]; hat.append(Tu([(np.sin(p) * r, y - 0.02, np.cos(p) * r) for r, y in ((0.05, 1.62), (0.9, 1.42), (1.8, 0.98), (2.6, 0.36), (3.0, -0.10))], 0.022, 0, WHITE, 4)); hat.append(Sp(0.06, 0.06, 0.06, np.sin(p) * 3.0, -0.14, np.cos(p) * 3.0, 0, GOLD, 7, 5))
    hat += [Tu([(0, 1.55, 0), (0, 2.15, 0)], [0.09, 0.03], 0, GOLD, 8, n=2), Sp(0.12, 0.12, 0.12, 0, 2.18, 0, 0, GOLD, 9, 6)]; ms += incline(hat, T(0, 2.40, 0))
    return ms, dict(taille=[2.75, 2.75], rond=2.8, lum=[[0, 2.0, 0]], ouvert=True, sol=0.33)


def tente():
    """Tente de voyage : deux couleurs au choix, un fanion, une malle."""
    ms = []; L, W, HH = 2.0, 1.15, 1.55; n = 9
    for s in (-1, 1):
        V = [(s * W * k ** 0.92, HH * (1 - k) + 0.03 * np.sin(j / (n - 1) * PI) * -1, -L / 2 + L * j / (n - 1)) for k in np.linspace(0, 1, 6) for j in range(n)]; m = Mesh(V, grid_faces(6, n)); m.recompute_normals()
        if np.mean(m.n[:, 0] * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(v_wh()); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] *= 0.7; st = (np.arange(len(V)) % n) // 2 % 2; ms += [z2(m, 1), z2(b, 1)]
        for j in (2, 6): z = -L / 2 + L * j / (n - 1); ms.append(Tu([(s * W * k ** 0.92 + 0.012 * s, HH * (1 - k) + 0.012, z) for k in np.linspace(0, 1, 6)], 0.035, 3, seg=5))
    ms += [Ex([(-W, 0), (W, 0), (0, HH)], 0.03, 0, 0, -L / 2 + 0.02, 1, bevel=0)]
    for s in (-1, 1): ms.append(Ex([(0, HH), (s * W, 0), (s * W * 0.52, 0), (0.0, HH * 0.86)] if s > 0 else [(0, HH), (0.0, HH * 0.86), (s * W * 0.52, 0), (s * W, 0)], 0.03, 0, 0, L / 2 - 0.02, 1, bevel=0))
    ms += [Tu([(0, HH - 0.05, -L / 2 - 0.12), (0, HH - 0.02, L / 2 + 0.18)], 0.035, 0, WOOD, 7, n=2), Tu([(0, HH, L / 2 + 0.10), (0, HH + 0.62, L / 2 + 0.10)], 0.016, 0, WOOD, 5, n=2), Ex([(0, 0), (0.34, 0.11), (0, 0.22)], 0.012, 0.0, HH + 0.38, L / 2 + 0.10, 3, bevel=0)] + [Tu([(s * W * 0.99, 0.08, z), (s * (W + 0.36), 0.0, z * 1.18)], 0.012, 0, H("#E6D3AC"), 4, n=2) for s in (-1, 1) for z in (-0.85, 0.85)]
    ms += [B(0.62, 0.05, 1.5, 0, 0.0, 0.05, 3, r=0.02), B(0.52, 0.30, 0.34, 1.35, 0, 1.15, 0, WOOD, r=0.03), B(0.54, 0.05, 0.36, 1.35, 0.28, 1.15, 0, WOOD_L, r=0.012), B(0.06, 0.31, 0.355, 1.22, 0, 1.15, 0, GOLD, r=0.006), B(0.06, 0.31, 0.355, 1.48, 0, 1.15, 0, GOLD, r=0.006)]
    return ms, dict(taille=[1.2, 1.05], lum=[[0, 0.9, 0.6]])


def barque_toit(L, W, HH):
    """Une vieille barque retournee, l'avant (z+) releve : c'est elle qui sert de toit. Origine : au milieu, au ras des murs."""
    n, k = 21, 17; ms = []; seuil = lambda t, p, q: np.sqrt(max(1 - abs((t + 0.05) / 1.05) ** (p if t > 0 else q), 0.0))
    larg = lambda t: W * seuil(t, 2.3, 4.6) + 0.012; quille = lambda t: HH * (1 - 0.16 * abs(t) ** 2.2) + 0.05 * max(t, 0) ** 3; bord = lambda t: 0.34 * max(t, 0) ** 2.2 + 0.03 * max(-t, 0) ** 3
    def rang(t, e=0.0):
        w, q, b = max(larg(t) - e, 0.006), quille(t) - e, bord(t); out = []
        for j in range(k): a = j / (k - 1) * 2 - 1; s, u = np.sign(a), abs(a); out.append((s * w * min(1.0, 1.06 * u ** 0.66) * (0.84 + 0.16 * u), q + (b - q) * u ** 2.1, t * L))
        return out
    T_ = np.linspace(-1, 1, n)
    for e, dedans in ((0.0, False), (0.05, True)):
        V = [p for t in T_ for p in rang(t, e)]; m = Mesh(np.array(V), grid_faces(n, k)); m.recompute_normals()
        if (m.n[k // 2 + k * (n // 2)][1] < 0) != dedans: m.f = m.f[:, ::-1]; m.n = -m.n
        if dedans: m.c[:, :3] = WOOD_D * 1.05; ms.append(z2(m)); continue
        u = np.abs((m.f % k) / (k - 1) * 2 - 1).mean(1)                                     # de la quille (0) au bord (1), planche par planche
        for lo, hi, zone, c in ((-1, 0.74, 1, 1.0), (0.74, 0.87, 0, None), (0.87, 9, 1, 0.90)):
            sel = (u >= lo) & (u < hi)
            if sel.any(): q, inv = np.unique(m.f[sel], return_inverse=True); p = Mesh(m.v[q], inv.reshape(-1, 3), m.n[q]); p.c[:, :3] = c if zone else WHITE; ms.append(z2(p, zone))
    # le tableau arriere, les joints des planches, la quille et l'etrave
    R0 = rang(-1.0); V = [(0, 0.10, -L)] + R0 + [(x, y, -L + 0.06) for x, y, _ in R0] + [(0, 0.10, -L + 0.06)]; f = []
    for j in range(k - 1): f += [(0, j + 1, j + 2), (2 * k + 1, k + j + 2, k + j + 1)]
    m = Mesh(np.array(V), np.array(f)); m.recompute_normals(); m.c[:, :3] = 0.92; b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; ms += [z2(m, 1), z2(b, 1)]
    joints = []
    for j in (2, 4, 6):
        for s in (j, k - 1 - j): joints.append(Tu([np.array(rang(t)[s]) + np.array([0, 0.004, 0]) for t in np.linspace(-0.99, 0.70, 9)], 0.013, 0, H("#6B4A3A"), 4))
    ms += [Tu([(0, quille(t) + 0.02, t * L) for t in np.linspace(-1, 0.98, 10)], 0.052, 0, WOOD, 6), Tu([(0, quille(0.98) + 0.02, 0.98 * L), (0, (quille(1) + bord(1)) * 0.5 + 0.03, L + 0.05), (0, bord(1) - 0.04, L + 0.02)], 0.048, 0, WOOD, 7)]
    seq = [(s * (larg(t) - 0.01), bord(t) - 0.005, t * L) for s, q in ((1, np.linspace(-1, 0.998, 15)), (-1, np.linspace(0.998, -1, 15)[1:])) for t in q]
    return ms + [Tu(seq + [seq[0]], 0.040, 0, WOOD, 6)], joints


def cabane():
    """La cabane des visiteurs : quatre murs de planches, et une vieille barque retournee en guise de toit. Le perron regarde la mer."""
    rx, rz, h = 1.42, 1.30, 1.52; sol = 0.22; R_.seed(31) if hasattr(R_, "seed") else None; ms = []
    # les pilotis et le plancher, qui deborde devant la porte
    for x in (-1.28, 0, 1.28):
        for z in (-1.15, 0.10, 2.02): ms.append(Cy(0.075, 0.085, sol + 0.10, x, -0.10, z, 0, WOOD_D, 8))
    for i in range(15): z = -1.36 + 0.258 * i; ms.append(B(3.02 if z > 1.25 else 3.10, 0.055, 0.242, 0.015 * (-1) ** i, sol - 0.055, z, 0, (WOOD_L if i % 2 else WOOD) * (0.94 + 0.03 * (i % 4)), r=0.0))
    ms += [B(1.10, 0.05, 0.26, 0, 0.055, 2.44, 0, WOOD_L, r=0.012), B(0.07, 0.10, 0.26, -0.42, -0.03, 2.44, 0, WOOD_D, r=0.01), B(0.07, 0.10, 0.26, 0.42, -0.03, 2.44, 0, WOOD_D, r=0.01)]
    # les murs : des planches debout, une ceinture en haut et en bas
    corps_ = []
    for x0, z0, x1, z1 in ((-rx, rz, rx, rz), (rx, rz, rx, -rz), (rx, -rz, -rx, -rz), (-rx, -rz, -rx, rz)):
        d = np.hypot(x1 - x0, z1 - z0); nb = int(round(d / 0.205)); an = np.degrees(np.arctan2(-(z1 - z0), x1 - x0))
        for i in range(nb): t = (i + 0.5) / nb; corps_.append(B(d / nb - 0.012, h, 0.075, 0, 0, 0, 2, np.ones(3) * (0.95 + 0.035 * ((i * 7) % 3)), r=0.0, M=T(x0 + (x1 - x0) * t, sol, z0 + (z1 - z0) * t) @ Ry(an)))
        for y in (0.02, h - 0.10): corps_.append(B(d + 0.10, 0.09, 0.105, 0, 0, 0, 0, WOOD, r=0.016, M=T((x0 + x1) / 2, sol + y, (z0 + z1) / 2) @ Ry(an)))
    for x in (-rx, rx):
        for z in (-rz, rz): corps_.append(B(0.15, h + 0.02, 0.15, x, sol, z, 0, WOOD, r=0.03))
    ms += corps_
    # la porte ronde, son hublot, sa poignee
    arc = [(-0.40, 0), (0.40, 0), (0.40, 0.84)] + [(0.40 * np.cos(a), 0.84 + 0.36 * np.sin(a)) for a in np.linspace(0, PI, 13)[1:-1]] + [(-0.40, 0.84)]; cad = [(x * 1.20, y * 1.075) for x, y in arc]
    ms += [Ex(cad, 0.05, 0, sol, rz + 0.045, 0, WOOD, bevel=0.012), Ex(arc, 0.05, 0, sol + 0.01, rz + 0.075, 3, bevel=0.012)]
    ms += incline([La([(0.115, -0.01), (0.155, 0.0), (0.150, 0.035), (0.110, 0.030)], 0, 0, 0, 0, GOLD, 18), La([(0, 0.006), (0.115, 0.006), (0, 0.010)], 0, 0, 0, 0, H("#FFE6A8"), 18)], T(0, sol + 0.86, rz + 0.125) @ Rx(90)); ms[-1].uv2[:, 1] = 0.5 if hasattr(ms[-1], "uv2") and ms[-1].uv2 is not None else 0
    ms += [Sp(0.036, 0.036, 0.036, 0.27, sol + 0.52, rz + 0.145, 0, GOLD, 10, 7)]
    # une fenetre de chaque cote
    for a in (-90, 90): ms += fenetre(a, rx + 0.02, rz + 0.02, sol + 0.92, 0.27, False, 3)
    # le toit : la barque retournee
    toit, joints = barque_toit(2.16, 1.74, 1.02); M = T(0, sol + h - 0.02, 0.26); ms += incline(toit, M)
    # ce que laissent les marins : une bouee, deux rames, un tonneau, un casier, un filet et ses flotteurs
    ms += incline(bouee(), T(-0.92, sol + 0.98, rz + 0.13) @ S(0.86)) + lanterne(0.86, sol + 1.12, rz + 0.34, 0.95)
    for dx, an in ((0.0, 9), (0.17, 14)): ms += incline([Cy(0.026, 0.026, 1.35, 0, 0.42, 0, 0, WOOD_L, 8), B(0.155, 0.46, 0.035, 0, 0.0, 0, 0, WHITE, r=0.016), B(0.157, 0.09, 0.037, 0, 0.10, 0, 0, CORAIL if "CORAIL" in globals() else H("#FF7D6B"), r=0.012)], T(-1.46 + dx, sol, 1.76) @ Rz(-an * 0.6) @ Rx(-an))
    ms += incline([La([(0, 0), (0.20, 0), (0.245, 0.16), (0.250, 0.27), (0.245, 0.38), (0.20, 0.54), (0, 0.54)], 0, 0, 0, 0, WOOD, 16)] + [La([(0.232 + e, y - 0.022), (0.258 + e, y), (0.232 + e, y + 0.022)], 0, 0, 0, 0, H("#7D7A92"), 16) for y, e in ((0.11, 0.0), (0.43, 0.0))], T(1.16, sol, 1.80))
    ms += incline([B(0.44, 0.24, 0.34, 0, 0, 0, 0, WOOD_L, r=0.02), B(0.46, 0.05, 0.36, 0, 0.19, 0, 0, WOOD, r=0.014)] + [Sp(0.075, 0.05, 0.075, x, 0.25, z, 0, H(c), 10, 7) for x, z, c in ((-0.11, 0.05, "#FFD9C9"), (0.05, -0.05, "#F7F3EA"), (0.13, 0.07, "#F2B8A0"))], T(0.60, sol, 1.98) @ Ry(-16))
    fil = [np.array([rx + 0.10, sol + 1.32, 1.10]), np.array([rx + 0.12, sol + 1.28, -1.05])]; pts = [fil[0] * (1 - q) + fil[1] * q + np.array([0.03, -0.30 * np.sin(q * PI), 0]) for q in np.linspace(0, 1, 11)]; ms.append(Tu(pts, 0.014, 0, H("#E6D3AC"), 5))
    ms += [Sp(0.072, 0.072, 0.072, *(pts[i] + np.array([0.02, -0.06, 0])), 0, H(c), 10, 7) for i, c in ((2, "#FF6F5E"), (4, "#FFFFFF"), (6, "#F6C453"), (8, "#5FA3C7"))]
    # un petit fanion sur l'etrave
    ms += [Cy(0.018, 0.014, 0.62, 0, sol + h + 0.98, -1.62, 0, WOOD_L, 7), Sp(0.030, 0.030, 0.030, 0, sol + h + 1.62, -1.62, 0, GOLD, 8, 6), Ex([(0, 0), (0.42, 0.13), (0, 0.26)], 0.014, 0.01, sol + h + 1.32, -1.62, 3, bevel=0)]
    joints = incline(joints, M); [m.transform(S(0.88)) for m in ms + joints]
    return ms, dict(taille=[1.40, 1.34], lum=[[0.76, 1.18, 1.46]], apres=joints)


def chantier():
    """Chantier en cours : echafaudage, planches, pancarte."""
    ms = [Tu([(x, 0, z), (x, 2.2, z)], 0.055, 0, WOOD_L, 7, n=2) for x in (-1.6, 0, 1.6) for z in (-1.2, 1.2)] + [Tu([(-1.8, y, z), (1.8, y, z)], 0.045, 0, WOOD_L, 6, n=2) for y in (1.05, 2.05) for z in (-1.2, 1.2)] + [Tu([(x, y, -1.35), (x, y, 1.35)], 0.045, 0, WOOD_L, 6, n=2) for y in (1.05, 2.05) for x in (-1.6, 1.6)] + [Tu([(-1.6, 0.1, 1.24), (0, 1.0, 1.24)], 0.035, 0, WOOD, 6, n=2), Tu([(1.6, 0.1, 1.24), (0, 1.0, 1.24)], 0.035, 0, WOOD, 6, n=2)]
    ms += [B(3.4, 0.05, 0.36, 0, 1.10, 1.05 - k * 0.38, 0, WOOD_L * R_.uniform(0.9, 1.04), r=0.012) for k in range(3)] + incline(rondins(), T(-1.0, 0, 0.1) @ Ry(80)) + [B(0.40, 0.18, 0.22, 0.7 + 0.03 * k, 0.18 * k, -0.2, 0, H("#D98F72"), r=0.03) for k in range(3)] + [B(0.40, 0.18, 0.22, 1.15, 0, -0.1, 0, H("#C97F62"), r=0.03)]
    ms += [B(0.07, 0.95, 0.07, 0, 0, 2.0, 0, WOOD, r=0.014), B(0.86, 0.46, 0.05, 0, 0.66, 2.05, 3, r=0.03, seg=2)] + incline([Tu([(0, -0.13, 0), (0, 0.10, 0)], 0.024, 0, WOOD, 6, n=2), B(0.19, 0.085, 0.05, 0, 0.07, 0, 0, H("#8E8AA0"), r=0.015)], T(0, 0.90, 2.10) @ Rz(-28)); return ms, dict(taille=[1.8, 1.4], lum=[])


LISTE = dict(boutique=boutique, jardinerie=jardinerie, port=port, atelier=atelier, musee=musee, cafe=cafe, couture=couture, mairie=mairie, salle_fetes=salle_fetes, loisirs=loisirs, bibliotheque=bibliotheque, gare=gare, kiosque=kiosque, tente=tente, cabane=cabane, chantier=chantier)
COULEURS = dict(
    cabane=[["#3F87B5", "#FFF3E0", "#FF8D6B"], ["#D9584F", "#FFF6E8", "#4FA3A0"], ["#4FA38B", "#FFF1DA", "#F6B84A"], ["#8F7EE6", "#FFF3EE", "#F58FA8"]],
    boutique=[["#D9584F", "#FFF0DA", "#F6C453"], ["#5E73D6", "#FFF3E2", "#FF9E7A"], ["#4FA38B", "#FBEBD3", "#FFD166"]],
    jardinerie=[["#EBCB86", "#E3F0D2", "#E9806E"], ["#DDB56A", "#FFF0DA", "#7FBF8A"], ["#F2DCA6", "#FCE3E6", "#8F7EE6"]],
    port=[["#FBFBFF", "#DDF0F6", "#3F6EA8"], ["#FBFBFF", "#FFF0DA", "#D9584F"], ["#FFF6E2", "#E4F3E6", "#3E8E86"]],
    atelier=[["#A8553F", "#F1D9BC", "#FFD166"], ["#4C6E9E", "#EFE2CF", "#FF9E7A"], ["#5E8A5A", "#F1DEBF", "#F6C453"]],
    musee=[["#E8D6B4", "#EDE6F2", "#6E5FA8"], ["#DCC79C", "#E6F0F4", "#B5654A"], ["#F1E6CC", "#F4EADF", "#3E8E86"]],
    cafe=[["#FFFFFF", "#F9D9B8", "#D9705A"], ["#FFFFFF", "#DDEBD2", "#4F9A78"], ["#FFFFFF", "#FBE3E8", "#8F7EE6"]],
    couture=[["#F3A9C0", "#FFF3F0", "#8F7EE6"], ["#BBD7F2", "#FFF6E8", "#F08A7A"], ["#E9DCF7", "#FFF0F2", "#D9709A"]],
    mairie=[["#1F7A6C", "#FFF6E4", "#C9485B"], ["#5A4632", "#FBEBD3", "#C8553D"], ["#4B4A5E", "#E9F1F4", "#6CC9AD"], ["#3F4C8C", "#FFF3DE", "#E9B44C"]],
    salle_fetes=[["#8F7EE6", "#FFF0E6", "#FF8D78"], ["#FF8DA6", "#FFF6DC", "#6CC9AD"], ["#5FB6D6", "#FFEFF3", "#FFD166"]],
    loisirs=[["#FFFFFF", "#FFF3DE", "#D9584F"], ["#FFFFFF", "#E6F3F7", "#3F6EA8"], ["#FFFFFF", "#F0F5DF", "#E9A23C"]],
    bibliotheque=[["#4A3F6B", "#F6E9D2", "#E9B44C"], ["#3E5A4C", "#F3E6D3", "#D9705A"], ["#6B3F4A", "#F4EADF", "#F0C25A"]],
    gare=[["#8FAEF0", "#FFF3FA", "#F59AC0"], ["#B9A2F2", "#FFF6EC", "#FFC46B"], ["#7FD0C8", "#F6F3FF", "#FF9E8A"]],
    kiosque=[["#F7A5B8", "#FFFFFF", "#FFF6E8"], ["#8CC4F4", "#FFFFFF", "#FFF6E8"], ["#6CC9AD", "#FFFFFF", "#FFF1C4"]],
    tente=[["#F6C36A", "#FFFFFF", "#D9584F"], ["#8CC4F4", "#FFFFFF", "#FFF1C4"], ["#F7A5B8", "#FFFFFF", "#8F7EE6"], ["#8DCFB0", "#FFFFFF", "#E9806E"]], chantier=[["#FFFFFF", "#FFFFFF", "#FFD166"]],
    maison=[["#5f74d6", "#fff0da", "#4a9c95"], ["#d9584f", "#fff3e2", "#5E73D6"], ["#4fa38b", "#fbebd3", "#d9705a"], ["#8f7ee6", "#fff0f2", "#e9a23c"], ["#e9a23c", "#eaf3e2", "#8f5a7a"], ["#5b4a7a", "#f3edf8", "#f7a5b8"]])


def ombre(rx, rz, h, ht, top):
    """Volume simple qui projette l'ombre a la place du modele detaille."""
    ms = [wall_shell(rx - 0.04, rz - 0.04, [(0, -0.1), (0, h)], seg=16)]; m = lathe([(1.0, 0), (0.98, ht * 0.4), (top, ht), (0, ht)], 14, rx=rx * 1.02, rz=rz * 1.02); m.translate(0, h, 0); return merge([z2(x) for x in ms + [m]], "objet")


OMBRES = dict(boutique=(3.0, 2.4, 2.2, 1.1, 0.5), jardinerie=(2.9, 2.35, 2.2, 1.6, 0.6), port=(2.9, 2.35, 2.2, 1.4, 0.6), atelier=(2.85, 2.3, 2.3, 1.7, 0.4), musee=(3.4, 2.6, 2.6, 2.0, 0.3), cafe=(2.9, 2.5, 2.3, 2.2, 0.5), couture=(2.75, 2.2, 2.3, 1.3, 0.6), mairie=(2.95, 2.3, 2.7, 3.0, 0.80), salle_fetes=(3.2, 2.5, 2.3, 3.9, 0.05), loisirs=(3.1, 2.45, 2.3, 1.9, 0.2), bibliotheque=(2.95, 2.35, 2.5, 1.0, 0.9), gare=(3.5, 2.15, 2.4, 1.45, 0.9), kiosque=(0.1, 0.1, 2.4, 0.1, 0.5))


def main(only=None):
    info = json.load(open(os.path.join(ROOT, "data/batiments_points.json"))) if only else {}; tot = 0
    for k, fn in LISTE.items():
        if only and k not in only: continue
        ms, p = fn(); m = merge(ms, "objet"); vertex_ao([m], 24, 1.1, 0.85, ground=0.0); fins = p.pop("apres", None); m = merge([m, merge(fins, "objet")], "objet") if fins else m; g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1.0; out = {k: m}; p["haut"] = round(float(m.v[:, 1].max()), 2); p["var"] = COULEURS[k]; info[k] = p
        if k in OMBRES: out[k + "_ombre"] = ombre(*OMBRES[k])
        if k == "loisirs": h_ = merge(helice(), "objet"); h_.c[:, 3] = 1; out["helice"] = h_
        if k == "gare": t_ = merge(train(), "objet"); vertex_ao([t_], 16, 0.8, 0.6, ground=None); t_.c[t_.uv2[:, 1] > 0.4, 3] = 1; out["train"] = t_
        st = save_static(os.path.join(ROOT, "assets/models/bat_%s.glb" % k), out); tot += sum(st.values()); print(k, st, "haut", p["haut"], flush=True)
    info["maison"] = dict(var=COULEURS["maison"], taille=[2.38, 2.10], haut=5.75, lum=[[0.6, 1.3, 3.0]])
    print(tot, "triangles"); json.dump(info, open(os.path.join(ROOT, "data/batiments_points.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:] or None)
