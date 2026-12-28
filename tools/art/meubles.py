"""Fabrique de meubles et d'objets a poser : neuf styles, chacun avec sa silhouette, ses matieres et ses couleurs.

Chaque piece est composee de formes simples ; un style definit ses pieds, ses panneaux et ses coussins.
UV2.x = zone de couleur choisie par le joueur : 1 tissu, 2 structure, 3 accent. UV2.y = lumiere la nuit.
Sorties : assets/models/meubles_*.glb et data/meubles.json (dimensions mesurees sur les modeles).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import star_mesh  # noqa: E402
from maison import z2, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, WHITE  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
R_ = np.random.default_rng(29)
CREAM = hexc("#FFF8EA")
GOLD = hexc("#F0C25A")
METAL = hexc("#8E8AA0")
LEAF = hexc("#5FA86A")
PI = np.pi


# --------------------------------------------------------------------------- formes de base
def v_(k=0.05):
    """Blanc a peine varie : la vraie couleur vient de la zone choisie."""
    return np.clip(np.ones(3) * R_.uniform(1 - k, 1.0), 0, 1)


def col(zone, c):
    return v_() if (zone and c is None) else (WHITE if c is None else c)


def B(w, h, d, x=0, y=0, z=0, zone=2, c=None, r=0.02, seg=1, glow=0.0, M=None):
    m = rbox(w, h, d, r, seg, color=col(zone, c)); m.translate(0, h / 2, 0)
    if M is not None: m.transform(M)
    return z2(m.translate(x, y, z), zone, glow)


def Cy(r0, r1, h, x=0, y=0, z=0, zone=2, c=None, seg=12, glow=0.0, M=None, b=0.012):
    b = min(b, h * 0.3, max(r0, r1) * 0.4)
    m = lathe([(0, 0), (max(r0 - b, 0.001), 0), (r0, b), (r1, h - b), (max(r1 - b, 0.001), h), (0, h)], seg, color=col(zone, c))
    if M is not None: m.transform(M)
    return z2(m.translate(x, y, z), zone, glow)


def Sp(rx, ry, rz, x=0, y=0, z=0, zone=2, c=None, seg=12, rings=8, glow=0.0):
    return z2(ellipsoid((rx, ry, rz), (x, y, z), seg, rings, color=col(zone, c)), zone, glow)


def Tu(path, r, zone=2, c=None, seg=6, n=None, glow=0.0, caps=True):
    return z2(sweep(path, r, seg, color=col(zone, c), n=n, caps=caps), zone, glow)


def Ex(poly, depth, x=0, y=0, z=0, zone=2, c=None, bevel=0.01, M=None, glow=0.0):
    m = extrude(poly, depth, color=col(zone, c), bevel=bevel)
    if M is not None: m.transform(M)
    return z2(m.translate(x, y, z), zone, glow)


def St(R, x, y, z, zone=0, c=GOLD, depth=0.03, M=None, glow=0.0):
    m = star_mesh(R, R * 0.52, depth, color=c if c is not None else v_())
    if M is not None: m.transform(M)
    return z2(m.translate(x, y, z), zone, glow)


def La(prof, x=0, y=0, z=0, zone=2, c=None, seg=16, glow=0.0, rx=1.0, rz=1.0, M=None):
    m = lathe(prof, seg, color=col(zone, c), rx=rx, rz=rz)
    if M is not None: m.transform(M)
    return z2(m.translate(x, y, z), zone, glow)


def flat_up(ms):
    return Rx(-90)


def cloud_poly(w, h, n=40):
    """Silhouette de nuage, vue de face, base plate."""
    blobs = [(-0.33, 0.30, 0.21), (-0.12, 0.44, 0.27), (0.16, 0.40, 0.25), (0.36, 0.27, 0.19), (0.0, 0.20, 0.30), (-0.22, 0.18, 0.22), (0.24, 0.17, 0.22)]
    out = []
    for a in np.linspace(0, 2 * PI, n, endpoint=False):
        d = np.array([np.cos(a), np.sin(a)]); best = 0.05
        for bx, by, br in blobs:
            c = np.array([bx, by - 0.30]); p = c @ d; q = br * br - (c @ c - p * p)
            if q > 0: best = max(best, p + np.sqrt(q))
        out.append((d[0] * best * w, max(-0.30, d[1] * best) * h / 0.72 + 0.417 * h))
    return out


def arch_poly(w, h, n=11, k=0.5):
    """Panneau arrondi en haut."""
    r = w / 2; y0 = h - r * 2 * k
    return [(-r, 0), (r, 0)] + [(np.cos(a) * r, y0 + np.sin(a) * r * 2 * k) for a in np.linspace(0, PI, n)]


def round_poly(rx, ry, n=20):
    return [(np.cos(a) * rx, np.sin(a) * ry) for a in np.linspace(0, 2 * PI, n, endpoint=False)]


def leaf(L, w, M, c=LEAF, zone=0):
    m = ellipsoid((L * 0.5, 0.010, w), (L * 0.5, 0, 0), 8, 3, color=c); m.transform(M); return z2(m, zone)


def foliage(x, y, z, L, n, zone=0, base="#3E8650", tip="#8CCB6E", w=0.26, up=70, spread=5):
    ms = []
    for i in range(n):
        a = i * 2.399; k = i / max(1, n - 1)
        ms.append(leaf(L * (0.8 + 0.3 * k), L * w, T(x, y, z) @ Ry(np.degrees(a)) @ Rz(up - i * spread), mixc(hexc(base), hexc(tip), np.array([k]))[0], zone))
    return ms


def blossom(x, y, z, r, c, M=None):
    ms = []
    for i in range(5):
        a = i * 2 * PI / 5; m = ellipsoid((r * 0.55, r * 0.16, r * 0.42), (np.cos(a) * r * 0.62, 0, np.sin(a) * r * 0.62), 7, 4, color=c); m.transform(T(x, y, z) @ (M if M is not None else np.eye(4))); ms.append(z2(m))
    m = ellipsoid((r * 0.32, r * 0.24, r * 0.32), (0, r * 0.08, 0), 7, 4, color=hexc("#FFD35C")); m.transform(T(x, y, z) @ (M if M is not None else np.eye(4))); ms.append(z2(m)); return ms


# --------------------------------------------------------------------------- styles
# variantes : [tissu, structure, accent]
STYLES = {
    "rustique": dict(nom="rustique", prix=1.0, var=[["#E58A72", "#B98A5E", "#FFF1D6"], ["#7FA9C9", "#A87B55", "#F7F1E4"], ["#8DB87A", "#C79A6B", "#FFF1D6"], ["#C86F7E", "#8A6248", "#F4D6B0"]]),
    "scandinave": dict(nom="scandinave", prix=1.2, var=[["#A9BFC9", "#E6C9A0", "#FBF7EF"], ["#F2B8A0", "#E9D2AE", "#FFFFFF"], ["#9DB79A", "#DDBB8C", "#F5F1E6"], ["#6E7F95", "#CFAE82", "#F7F4EE"]]),
    "moderne": dict(nom="moderne", prix=1.4, var=[["#FF8D78", "#4A4A5E", "#F7F5F8"], ["#4FB3B0", "#3C3F55", "#FFFFFF"], ["#FFD166", "#5B5870", "#F4F1F7"], ["#8F7EE6", "#F2F0F5", "#3F3B5C"]]),
    "japonais": dict(nom="japonais", prix=1.4, var=[["#B94F4F", "#6B4A3A", "#FFF6E2"], ["#6F8F5F", "#54392E", "#FFF9EA"], ["#4B5F8F", "#7A5644", "#FBF1DC"], ["#D9A3B0", "#8C6A54", "#FFF8EC"]]),
    "mediterraneen": dict(nom="méditerranéen", prix=1.3, var=[["#3F8FC9", "#FBF7F0", "#D98A5E"], ["#F2B84B", "#F6EFE2", "#3F8FC9"], ["#5FB0A8", "#FFFFFF", "#C9744F"], ["#E07A5F", "#F3E9DA", "#4C9AA8"]]),
    "tropical": dict(nom="tropical", prix=1.2, var=[["#5FAE6B", "#D9B36C", "#FF8F70"], ["#FF9E7A", "#CFA55C", "#5FB87A"], ["#F7D04F", "#B98A4A", "#F28AA0"], ["#4FB9C4", "#E0C07F", "#FFB25F"]]),
    "fantaisie": dict(nom="de rêve", prix=1.7, var=[["#B9A5EE", "#FDF7FF", "#FFD35C"], ["#F9B7CE", "#FFF7FA", "#A9C4F5"], ["#9FD0F2", "#F7FBFF", "#FFB9A0"], ["#5B5AA8", "#C9C4F0", "#FFE08A"]]),
    "luxe": dict(nom="de luxe", prix=2.6, var=[["#3E4C9A", "#7A4A3E", "#E6B54A"], ["#8E2F4A", "#4E3430", "#E9BE58"], ["#2F7F6E", "#5E3E34", "#EBC66A"], ["#F3E6EC", "#F7F1F0", "#D9A441"]]),
    "minimaliste": dict(nom="minimaliste", prix=1.1, var=[["#D9D4CC", "#F5F1EA", "#C9A67A"], ["#B8C4BE", "#EFEAE2", "#8F8A86"], ["#E8C9BC", "#FAF7F2", "#B98F6B"], ["#8D93A8", "#E3DFDA", "#5F5B6B"]]),
}


def legs(s, w, d, h, top=0.03):
    """Quatre pieds (ou deux flancs) selon le style ; h = hauteur sous le plateau."""
    ms = []; X, Z = w / 2, d / 2; P = [(sx, sz) for sx in (-1, 1) for sz in (-1, 1)]
    if s == "rustique":
        for sx, sz in P: ms.append(Tu([(sx * (X - 0.05), 0, sz * (Z - 0.05)), (sx * (X - 0.055), h * 0.5, sz * (Z - 0.052)), (sx * (X - 0.06), h, sz * (Z - 0.06))], [0.040, 0.034, 0.036], seg=8))
        for sx in (-1, 1): ms.append(Tu([(sx * (X - 0.05), h * 0.38, -Z + 0.05), (sx * (X - 0.05), h * 0.38, Z - 0.05)], 0.020))
    elif s == "scandinave":
        for sx, sz in P: ms.append(Tu([(sx * (X - 0.005), 0, sz * (Z - 0.005)), (sx * (X - 0.085), h, sz * (Z - 0.085))], [0.014, 0.027], seg=8, n=2))
    elif s == "moderne":
        for sx in (-1, 1): ms.append(Tu([(sx * (X - 0.04), h, -Z + 0.05), (sx * (X - 0.04), 0.012, -Z + 0.05), (sx * (X - 0.04), 0.012, Z - 0.05), (sx * (X - 0.04), h, Z - 0.05)], 0.013, seg=6, n=None))
    elif s == "japonais":
        for sx, sz in P: ms.append(B(0.055, h, 0.055, sx * (X - 0.05), 0, sz * (Z - 0.05), r=0.008))
        for sz in (-1, 1): ms.append(B(w - 0.10, 0.030, 0.022, 0, h - 0.07, sz * (Z - 0.05), r=0.006))
    elif s == "mediterraneen":
        for sx, sz in P: ms.append(La([(0, 0), (0.020, 0), (0.030, 0.03), (0.020, 0.06), (0.032, h * 0.5), (0.020, h - 0.06), (0.034, h - 0.02), (0.034, h), (0, h)], sx * (X - 0.05), 0, sz * (Z - 0.05), seg=10)); ms.append(Cy(0.034, 0.030, 0.045, sx * (X - 0.05), 0, sz * (Z - 0.05), 1, seg=10))
    elif s == "tropical":
        for sx, sz in P:
            x, z = sx * (X - 0.045), sz * (Z - 0.045); n = max(2, int(h / 0.12)); pr = [(0, 0)]
            for i in range(n): y0, y1 = h * i / n, h * (i + 1) / n; pr += [(0.030, y0), (0.025, y0 + 0.012), (0.025, y1 - 0.012), (0.030, y1)]
            ms.append(La(pr + [(0, h)], x, 0, z, seg=9))
    elif s == "fantaisie":
        for sx, sz in P: ms.append(La([(0, 0), (0.040, 0.0), (0.046, 0.035), (0.026, 0.075), (0.020, h * 0.55), (0.034, h - 0.015), (0.034, h), (0, h)], sx * (X - 0.06), 0, sz * (Z - 0.06), seg=10))
    elif s == "luxe":
        for sx, sz in P: ms.append(Tu([(sx * (X - 0.005), 0.018, sz * (Z - 0.005)), (sx * (X - 0.045), h * 0.30, sz * (Z - 0.045)), (sx * (X - 0.022), h * 0.72, sz * (Z - 0.022)), (sx * (X - 0.060), h, sz * (Z - 0.060))], [0.024, 0.014, 0.028, 0.030], 3, seg=8, n=9)); ms.append(Sp(0.026, 0.018, 0.026, sx * (X - 0.005), 0.018, sz * (Z - 0.005), 3, seg=8, rings=5))
    else:
        for sx in (-1, 1): ms.append(B(0.045, h, d - 0.02, sx * (X - 0.03), 0, 0, r=0.012))
    return ms


def back(s, w, h, y, z, tilt=-8):
    """Dossier ou tete de lit : la signature du style."""
    ms = []
    if s == "rustique":
        for sx in (-1, 1): ms.append(Tu([(sx * (w / 2 - 0.03), 0, 0), (sx * (w / 2 - 0.028), h + 0.02, 0)], [0.030, 0.026], seg=8, n=2)); ms.append(Sp(0.034, 0.026, 0.034, sx * (w / 2 - 0.028), h + 0.03, 0, seg=8, rings=5))
        for k in range(max(2, int(h / 0.13))): q = max(2, int(h / 0.13)); ms.append(B(w - 0.05, h / q * 0.70, 0.026, 0, h * (k + 0.18) / q, 0.0, r=0.012))
    elif s == "scandinave":
        for sx in (-1, 1): ms.append(Tu([(sx * (w / 2 - 0.05), 0, 0), (sx * (w / 2 - 0.045), h * 0.8, 0)], 0.016, seg=7, n=2))
        ms.append(B(w, h * 0.46, 0.036, 0, h * 0.54, 0, r=0.018, seg=2, zone=3 if w > 0.8 else 2))
    elif s == "moderne":
        ms.append(B(w, h, 0.05, 0, 0, 0, 3, r=0.022, seg=2)); ms.append(B(w * 0.92, h * 0.78, 0.045, 0, h * 0.12, 0.022, 1, r=0.022, seg=2))
    elif s == "japonais":
        for sx in (-1, 1): ms.append(B(0.034, h, 0.034, sx * (w / 2 - 0.017), 0, 0, r=0.006))
        for yy in (0.0, h * 0.5, h - 0.034): ms.append(B(w - 0.03, 0.026, 0.026, 0, yy, 0, r=0.005))
        n = max(2, int(w / 0.16))
        for k in range(1, n): ms.append(B(0.014, h - 0.03, 0.016, -w / 2 + w * k / n, 0, 0, r=0.003))
        ms.append(B(w - 0.06, h - 0.05, 0.008, 0, 0.02, -0.004, 3, r=0.002))
    elif s == "mediterraneen":
        ms.append(Ex(arch_poly(w, h), 0.045, 0, 0, 0, 2, bevel=0.012)); ms.append(Ex(arch_poly(w * 0.70, h * 0.74), 0.052, 0, h * 0.09, 0.0, 1, bevel=0.010))
        for k in (-1, 0, 1): ms.append(Ex([(-0.028, 0), (0, -0.028), (0.028, 0), (0, 0.028)], 0.058, k * w * 0.18, h * 0.42 + (0.05 if k == 0 else 0), 0, 3, bevel=0.004))
    elif s == "tropical":
        rim = [(np.cos(a) * w / 2, h * 0.18 + max(-h * 0.18, np.sin(a) * h * 0.82), 0) for a in np.linspace(0, 2 * PI, 25)]; ms.append(Tu(rim, 0.022, seg=6, caps=False))
        for k in range(-4, 5): x = k * w / 10; hh = h * 0.18 + h * 0.80 * np.sqrt(max(0, 1 - (2 * x / w) ** 2)); ms.append(Tu([(x, 0.0, 0), (x, hh, 0)], 0.007, seg=4, n=2, caps=False))
        for k in range(1, 5): y_ = h * k / 5; ww = w / 2 * np.sqrt(max(0.02, 1 - (max(0, y_ - h * 0.18) / (h * 0.82)) ** 2)); ms.append(Tu([(-ww, y_, 0.008), (ww, y_, 0.008)], 0.007, 2, seg=4, n=2, caps=False))
        ms += [leaf(w * 0.34, w * 0.075, T(0, h * 0.40, 0.022) @ Rz(a) @ Rx(90), None if False else hexc("#FFFFFF"), 3) for a in (40, 90, 140)]
    elif s == "fantaisie":
        ms.append(Ex(cloud_poly(w * 1.10, h * 1.05), 0.06, 0, 0.0, 0, 2, bevel=0.018)); ms.append(St(min(w, h) * 0.20, 0, h * 0.52, 0.035, 3, None, 0.03)); ms += [St(min(w, h) * 0.085, sx * w * 0.27, h * 0.36, 0.035, 3, None, 0.02) for sx in (-1, 1)]
    elif s == "luxe":
        ms.append(Ex(arch_poly(w, h, k=0.32), 0.055, 0, 0, 0, 3, bevel=0.014)); ms.append(Ex(arch_poly(w * 0.88, h * 0.88, k=0.32), 0.072, 0, h * 0.05, 0.004, 1, bevel=0.020))
        for sx in (-1, 0, 1):
            for r_ in (0.34, 0.62): ms.append(Sp(0.012, 0.012, 0.008, sx * w * 0.24, h * r_, 0.040, 3, seg=7, rings=4))
        ms.append(St(0.045, 0, h + 0.012, 0, 3, None, 0.03))
    else:
        ms.append(B(w, h, 0.05, 0, 0, 0, 2, r=0.014))
    M = T(0, y, z) @ Rx(tilt)
    for m in ms: m.transform(M)
    return ms


def cushion(s, w, d, y, t=0.05, x=0, z=0, zone=1):
    r = min(t * 0.48, 0.045); return [B(w, t, d, x, y, z, zone, r=r, seg=3)]


def top(s, w, d, y, t=0.035, zone=2):
    if s in ("fantaisie", "tropical", "luxe") and abs(w - d) < 0.05: return [La([(0, 0), (w / 2 - 0.02, 0), (w / 2, t * 0.5), (w / 2 - 0.02, t), (0, t)], 0, y, 0, zone, seg=26)]
    r = {"moderne": 0.008, "minimaliste": 0.008, "japonais": 0.008}.get(s, 0.016)
    if s == "rustique":
        n = max(3, int(d / 0.18)); return [B(w, t, d / n * 0.96, 0, y, -d / 2 + d * (k + 0.5) / n, zone, r=0.010) for k in range(n)]
    return [B(w, t, d, 0, y, 0, zone, r=r, seg=2)]


# --------------------------------------------------------------------------- huit pieces par style
def chaise(s):
    low = 0.0; h = 0.245
    ms = legs(s, 0.42, 0.42, h) + top(s, 0.42, 0.42, h, 0.030) + cushion(s, 0.36, 0.36, h + 0.022, 0.040)
    return ms + back(s, 0.42, 0.36, h + 0.03, -0.185)


def table(s):
    if s in ("scandinave", "minimaliste", "japonais", "rustique", "moderne"):
        w, d, h = 1.15, 0.74, (0.30 if s == "japonais" else 0.42); ms = legs(s, w, d, h) + top(s, w, d, h, 0.045, 3 if s == "moderne" else 2)
        if s == "japonais": ms.append(B(w * 0.30, 0.004, d + 0.01, 0, h + 0.044, 0, 1, r=0.001))
        return ms
    ms = top(s, 0.98, 0.98, 0.42, 0.045)
    if s == "mediterraneen":
        ms = [La([(0, 0), (0.47, 0), (0.49, 0.022), (0.47, 0.045), (0, 0.045)], 0, 0.42, 0, 2, seg=26), La([(0, 0), (0.40, 0), (0.40, 0.003), (0, 0.003)], 0, 0.464, 0, 1, seg=26)]
        for i in range(8): a = i * PI / 4; ms.append(Ex([(-0.05, 0), (0, -0.05), (0.05, 0), (0, 0.05)], 0.004, 0, 0, 0, 3, bevel=0, M=T(np.cos(a) * 0.24, 0.469, np.sin(a) * 0.24) @ Ry(np.degrees(-a)) @ Rx(-90)))
        return ms + [La([(0, 0), (0.26, 0), (0.24, 0.04), (0.06, 0.09), (0.05, 0.30), (0.17, 0.42), (0, 0.42)], seg=16)]
    if s == "tropical": return ms + [La([(0, 0), (0.30, 0), (0.17, 0.21), (0.30, 0.42), (0, 0.42)], seg=18)] + [Tu([(np.cos(a) * 0.30, 0.01, np.sin(a) * 0.30), (np.cos(a + 0.5) * 0.175, 0.21, np.sin(a + 0.5) * 0.175), (np.cos(a + 1.0) * 0.30, 0.41, np.sin(a + 1.0) * 0.30)], 0.010, 3, seg=5, n=7) for a in np.linspace(0, 2 * PI, 11)[:-1]]
    if s == "fantaisie":
        ms = [La([(0, 0), (0.47, 0), (0.50, 0.024), (0.47, 0.048), (0, 0.048)], 0, 0.42, 0, 2, seg=28), Sp(0.17, 0.10, 0.17, 0, 0.08, 0), Sp(0.13, 0.09, 0.13, 0.13, 0.07, 0.05), Sp(0.13, 0.09, 0.13, -0.12, 0.07, 0.07), Sp(0.12, 0.09, 0.12, 0.02, 0.07, -0.13), Cy(0.045, 0.055, 0.34, 0, 0.10, 0, 1)]
        return ms + [St(0.22, 0, 0.470, 0, 3, None, 0.006, Rx(-90))]
    return ms + [La([(0, 0), (0.24, 0), (0.25, 0.03), (0.08, 0.10), (0.05, 0.20), (0.09, 0.32), (0.20, 0.42), (0, 0.42)], 0, 0, 0, 3, seg=18), La([(0.44, 0), (0.50, 0.01), (0.50, 0.045), (0.44, 0.048)], 0, 0.418, 0, 3, seg=28)]


def lit(s):
    w, d = 1.12, 1.86; h = 0.10 if s == "japonais" else 0.17; ms = legs(s, w, d, h + 0.02) if s not in ("japonais",) else [B(w + 0.16, 0.10, d + 0.12, 0, 0, 0, r=0.015)]
    ms += [B(w, 0.10, d, 0, h, 0, 2, r=0.03, seg=2)]
    y = h + 0.08; ms += [B(w - 0.04, 0.16, d - 0.05, 0, y, 0.01, 0, CREAM, r=0.065, seg=3)]
    ms += [B(w + 0.03, 0.12, d * 0.62, 0, y + 0.075, d * 0.175, 1, r=0.055, seg=3), B(w + 0.035, 0.055, 0.22, 0, y + 0.135, -d * 0.145, 0, WHITE, r=0.026, seg=2)]
    for sx in ((-0.25, 0.25) if s in ("luxe", "moderne", "scandinave") else (0,)): ms.append(Sp(0.24 if sx else 0.34, 0.085, 0.17, sx, y + 0.18, -d * 0.36, 0, WHITE, 14, 8))
    ms += back(s, w + 0.04, 0.60 if s != "japonais" else 0.42, h, -d / 2 - 0.01, -3)
    if s == "fantaisie": ms += [St(0.06, x, y + 0.197, z, 3, None, 0.012, Rx(-90)) for x, z in ((-0.32, 0.25), (0.10, 0.50), (0.34, 0.20), (-0.12, 0.72))]
    if s == "rustique": ms += [B(w + 0.036, 0.121, 0.05, 0, y + 0.076, z, 3, r=0.024, seg=2) for z in (0.05, 0.32, 0.59)]
    return ms


def canape(s):
    w, d, h = 1.36, 0.62, (0.10 if s == "japonais" else 0.17); ms = legs(s, w, d, h + 0.01) + [B(w, 0.075, d, 0, h, 0, 2, r=0.025, seg=2)]; y = h + 0.065; t = 0.30 - y + 0.015
    for sx in (-1, 1): ms.append(B((w - 0.20) / 2 - 0.006, max(t, 0.05), d - 0.13, sx * (w - 0.20) / 4, y, 0.055, 1, r=0.035, seg=3))
    if s in ("rustique", "japonais", "tropical", "scandinave", "minimaliste"): ms += back(s, w, 0.34, y, -d / 2 + 0.045, -7); ms += [B((w - 0.20) / 2 - 0.02, 0.25, 0.10, sx * (w - 0.20) / 4, y + 0.05, -d / 2 + 0.115, 1, r=0.045, seg=3, M=Rx(-10)) for sx in (-1, 1)]
    else: ms += back(s, w, 0.42, h + 0.02, -d / 2 + 0.04, -6); ms += [B((w - 0.20) / 2 - 0.02, 0.24, 0.10, sx * (w - 0.20) / 4, y + 0.06, -d / 2 + 0.125, 1, r=0.045, seg=3, M=Rx(-10)) for sx in (-1, 1)]
    for sx in (-1, 1):
        x = sx * (w / 2 - 0.045)
        if s in ("luxe", "fantaisie", "mediterraneen", "moderne"): ms.append(B(0.105, 0.30, d - 0.04, x, h, 0.01, 1 if s != "mediterraneen" else 2, r=0.048, seg=3))
        elif s == "japonais": ms.append(B(0.05, 0.22, d - 0.08, x, h, 0, 2, r=0.010))
        else: ms += [Tu([(x, h, d / 2 - 0.05), (x, h + 0.25, d / 2 - 0.05), (x, h + 0.27, -d / 2 + 0.05)], 0.024, seg=7, n=8)]
    ms.append(B(0.24, 0.24, 0.09, 0.40, y + t - 0.01, -0.09, 3, r=0.042, seg=3, M=Rx(-18) @ Rz(8)))
    return ms


def commode(s):
    w, d, H = 0.96, 0.40, 0.60; h = 0.10 if s not in ("minimaliste", "japonais") else 0.02; ms = legs(s, w, d, h + 0.02) if h > 0.05 else []
    ms += [B(w, H - h - 0.03, d, 0, h, 0, 2, r=0.018, seg=2)] + ([B(w + 0.05, 0.035, d + 0.04, 0, H - 0.035, 0, 3 if s in ("moderne", "luxe", "fantaisie") else 2, r=0.014, seg=2)])
    rows = 3 if s != "japonais" else 2; cols = 2 if s in ("rustique", "japonais", "luxe") else 1; fh = (H - h - 0.09) / rows; fz = {"mediterraneen": 1, "moderne": 3, "fantaisie": 1, "scandinave": 3, "minimaliste": 2, "tropical": 3}.get(s, 2)
    for r_ in range(rows):
        for c_ in range(cols):
            fw = (w - 0.07) / cols - 0.014; x = -w / 2 + 0.035 + (c_ + 0.5) * (w - 0.07) / cols; y = h + 0.030 + r_ * fh; ms.append(B(fw, fh - 0.018, 0.022, x, y, d / 2 + 0.002, fz, r=0.009, seg=2)); yy = y + (fh - 0.018) / 2
            if s == "fantaisie": ms.append(St(0.030, x, yy, d / 2 + 0.018, 3, None, 0.02))
            elif s in ("minimaliste", "moderne"): ms.append(B(fw * 0.34, 0.012, 0.02, x, yy + 0.03, d / 2 + 0.012, 3 if s == "minimaliste" else 2, r=0.004))
            elif s == "japonais": ms.append(Cy(0.026, 0.026, 0.012, x, yy, d / 2 + 0.010, 0, hexc("#4A3A3A"), 10, M=Rx(90)))
            else: ms.append(Sp(0.018, 0.018, 0.018, x, yy, d / 2 + 0.026, 3, seg=8, rings=5))
    return ms


def etagere(s):
    w, d, H = 1.0, 0.28, 1.32; ms = []; sh = 4; books = ["#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#F3A6B8"]
    for k in range(sh): ms.append(B(w - 0.03, 0.034, d, 0, 0.04 + k * (H - 0.09) / (sh - 1), 0, 2 if s != "moderne" else 3, r=0.010))
    for sx in (-1, 1):
        x = sx * (w / 2 - 0.02)
        if s in ("scandinave", "moderne", "tropical", "luxe"):
            for sz in (-1, 1): ms.append(Tu([(x, 0, sz * (d / 2 - 0.03)), (x, H, sz * (d / 2 - 0.03))], {"tropical": 0.022, "luxe": 0.016}.get(s, 0.014), 3 if s == "luxe" else 2, seg=7, n=2))
        else: ms.append(B(0.04, H, d + 0.01, x, 0, 0, 2, r=0.012))
    if s == "mediterraneen": ms.append(Ex(arch_poly(w, 0.26, k=0.35), 0.03, 0, H - 0.04, -d / 2 + 0.02, 2, bevel=0.01))
    if s == "fantaisie": ms.append(Ex(cloud_poly(w * 0.9, 0.26), 0.05, 0, H - 0.05, 0, 2, bevel=0.014)); ms.append(St(0.07, 0, H + 0.08, 0.04, 3, None, 0.03))
    if s in ("rustique", "japonais", "minimaliste"): ms.append(B(w - 0.04, H - 0.06, 0.014, 0, 0.03, -d / 2 + 0.012, 3 if s == "japonais" else 2, r=0.003))
    for lv, x0, n in ((1, -0.42, 7), (2, -0.10, 7), (0, 0.10, 4)):
        x = x0; y = 0.074 + lv * (H - 0.09) / (sh - 1)
        for i in range(n): hh = R_.uniform(0.20, 0.29); wd = R_.uniform(0.040, 0.066); ms.append(B(wd, hh, 0.17, x + wd / 2, y, 0.01, 0, hexc(books[(i * 2 + lv) % 6]), r=0.006)); x += wd + 0.005
    y1 = 0.074 + (H - 0.09) / (sh - 1); y2 = 0.074 + 2 * (H - 0.09) / (sh - 1)
    ms.append(La([(0, 0), (0.05, 0), (0.085, 0.07), (0.045, 0.16), (0.055, 0.19), (0, 0.17)], 0.24, y1, 0, 1, seg=12)); ms += foliage(-0.32, y2 + 0.09, 0, 0.15, 8); ms.append(Cy(0.06, 0.075, 0.10, -0.32, y2, 0, 3)); ms.append(B(0.30, 0.13, 0.19, -0.26, 0.074, 0, 1, r=0.02, seg=2))
    return ms


def lampe(s):
    ms = []
    if s == "rustique": ms = [Cy(0.15, 0.13, 0.05), Tu([(0, 0.04, 0), (0.02, 0.5, 0.01), (-0.01, 0.98, 0)], 0.026, seg=7, n=6), La([(0.20, 0), (0.12, 0.24), (0.115, 0.24), (0.185, 0.01)], 0, 0.94, 0, 1, seg=18, glow=0.85)]
    elif s == "scandinave": ms = [Tu([(np.cos(a) * 0.20, 0, np.sin(a) * 0.20), (0, 0.80, 0)], [0.012, 0.016], seg=7, n=2) for a in (0.4, 2.5, 4.6)] + [La([(0.17, 0), (0.17, 0.26), (0.160, 0.26), (0.160, 0.0)], 0, 0.82, 0, 3, seg=20, glow=0.9)]
    elif s == "moderne": ms = [Cy(0.15, 0.15, 0.025), Tu([(0, 0.02, 0), (0, 0.8, 0), (0.05, 1.12, 0), (0.24, 1.22, 0), (0.36, 1.12, 0)], 0.011, seg=6, n=16), La([(0.13, 0), (0.115, 0.07), (0.02, 0.12), (0, 0.12)], 0.36, 1.02, 0, 1, seg=16), Sp(0.055, 0.055, 0.055, 0.36, 1.04, 0, 0, CREAM, glow=1.0)]
    elif s == "japonais": ms = [B(0.30, 0.03, 0.30, 0, 0, 0, r=0.006)] + [B(0.022, 0.78, 0.022, x, 0.02, z, r=0.004) for x in (-0.125, 0.125) for z in (-0.125, 0.125)] + [B(0.235, 0.66, 0.235, 0, 0.08, 0, 3, r=0.01, glow=0.9)] + [B(0.27, 0.016, 0.27, 0, y, 0, r=0.004) for y in (0.08, 0.30, 0.52, 0.74)] + [B(0.30, 0.03, 0.30, 0, 0.78, 0, r=0.006)]
    elif s == "mediterraneen": ms = [La([(0, 0), (0.10, 0), (0.16, 0.16), (0.13, 0.36), (0.05, 0.46), (0.06, 0.50), (0, 0.50)], 0, 0, 0, 3, seg=18), La([(0.166, 0.13), (0.170, 0.16), (0.166, 0.19)], 0, 0, 0, 1, seg=18), Tu([(0, 0.48, 0), (0, 0.66, 0)], 0.014, seg=6, n=2), La([(0.24, 0), (0.13, 0.26), (0.122, 0.26), (0.226, 0.01)], 0, 0.62, 0, 2, seg=20, glow=0.85)]
    elif s == "tropical": ms = [Cy(0.14, 0.12, 0.04), Tu([(0, 0.03, 0), (0.01, 0.5, 0), (0, 0.92, 0)], 0.022, seg=8, n=5), La([(0.10, 0), (0.19, 0.12), (0.17, 0.26), (0.08, 0.34), (0.07, 0.33), (0.16, 0.25), (0.18, 0.12), (0.09, 0.01)], 0, 0.86, 0, 2, seg=16, glow=0.8)] + [leaf(0.26, 0.06, T(0, 1.18, 0) @ Ry(a) @ Rz(-20), hexc("#FFFFFF"), 1) for a in range(0, 360, 60)]
    elif s == "fantaisie": ms = [Sp(0.17, 0.07, 0.17, 0, 0.055, 0), Sp(0.10, 0.06, 0.10, 0.12, 0.05, 0.05), Sp(0.10, 0.06, 0.10, -0.10, 0.05, 0.08), Tu([(0, 0.08, 0), (0.0, 0.7, 0), (0.06, 1.05, 0), (0.24, 1.15, 0)], 0.014, 1, seg=6, n=14), St(0.17, 0.27, 0.98, 0, 3, None, 0.10, glow=1.0), Tu([(0.24, 1.15, 0), (0.27, 1.12, 0)], 0.008, 1, seg=5, n=2)]
    elif s == "luxe": ms = [La([(0, 0), (0.15, 0), (0.16, 0.03), (0.05, 0.08), (0.03, 0.16), (0.055, 0.34), (0.022, 0.52), (0.022, 0.92), (0.04, 0.95), (0, 0.95)], 0, 0, 0, 3, seg=16), La([(0.23, 0), (0.12, 0.28), (0.112, 0.28), (0.218, 0.01)], 0, 0.92, 0, 1, seg=22, glow=0.7), La([(0.232, -0.008), (0.240, 0.004), (0.232, 0.016)], 0, 0.92, 0, 3, seg=22), Sp(0.022, 0.03, 0.022, 0, 1.22, 0, 3)]
    else: ms = [Cy(0.13, 0.13, 0.03, 0, 0, 0, 3), Tu([(0, 0.02, 0), (0, 0.98, 0)], 0.010, 3, seg=6, n=2), Sp(0.15, 0.15, 0.15, 0, 1.06, 0, 2, glow=1.0, seg=16, rings=11)]
    return ms


def tapis(s):
    if s in ("fantaisie", "tropical", "mediterraneen", "luxe", "rustique"):
        ms = [La([(0, 0), (0.96, 0), (0.98, 0.009), (0.96, 0.018), (0, 0.018)], 0, 0, 0, 1, seg=36), La([(0, 0), (0.80, 0), (0.80, 0.003), (0, 0.003)], 0, 0.018, 0, 3 if s != "rustique" else 2, seg=36), La([(0, 0), (0.70, 0), (0.70, 0.003), (0, 0.003)], 0, 0.021, 0, 1, seg=36)]
        if s == "fantaisie": ms.append(St(0.50, 0, 0.026, 0, 3, None, 0.006, Rx(-90)))
        elif s == "tropical": ms += [leaf(0.60, 0.13, T(0, 0.025, 0) @ Ry(a), hexc("#FFFFFF"), 3) for a in range(0, 360, 45)]
        elif s == "mediterraneen": ms += [Ex([(-0.10, 0), (0, -0.16), (0.10, 0), (0, 0.16)], 0.004, 0, 0, 0, 2, bevel=0, M=T(np.cos(a) * 0.42, 0.026, np.sin(a) * 0.42) @ Ry(np.degrees(-a) + 90) @ Rx(-90)) for a in np.linspace(0, 2 * PI, 9)[:-1]]
        elif s == "luxe": ms += [La([(0.40, 0), (0.44, 0.002), (0.48, 0)], 0, 0.024, 0, 3, seg=36), St(0.26, 0, 0.027, 0, 3, None, 0.006, Rx(-90))]
        else: ms += [La([(r - 0.05, 0), (r, 0.004), (r + 0.05, 0)], 0, 0.022, 0, z, seg=36) for r, z in ((0.58, 3), (0.42, 2), (0.26, 3), (0.10, 2))]
        return ms
    w, d = 2.0, 1.36; ms = [B(w, 0.018, d, 0, 0, 0, 1, r=0.007)]
    if s == "scandinave": ms += [B(0.10, 0.004, d - 0.08, x, 0.017, 0, 3, r=0.001) for x in (-0.72, -0.36, 0, 0.36, 0.72)] + [B(0.030, 0.010, 0.05, sx * (w / 2 + 0.018), 0.002, z, 3, r=0.004) for sx in (-1, 1) for z in np.linspace(-d / 2 + 0.06, d / 2 - 0.06, 12)]
    elif s == "moderne": ms += [Ex(round_poly(0.30, 0.30), 0.004, -0.42, 0.019, 0.12, 3, bevel=0, M=Rx(-90)), Ex(round_poly(0.42, 0.42), 0.003, 0.40, 0.0185, -0.12, 2, bevel=0, M=Rx(-90)), B(0.70, 0.004, 0.07, -0.05, 0.018, 0.46, 3, r=0.001)]
    elif s == "japonais": ms = [B(w, 0.030, d, 0, 0, 0, 0, hexc("#C9CB8A"), r=0.006), B(w, 0.032, 0.05, 0, 0, -d / 2 + 0.025, 2, r=0.006), B(w, 0.032, 0.05, 0, 0, d / 2 - 0.025, 2, r=0.006), B(0.03, 0.032, d, 0, 0, 0, 2, r=0.006)] + [B(w * 0.49, 0.031, 0.006, sx * w / 4, 0, z, 0, hexc("#B9BB78"), r=0.001) for sx in (-1, 1) for z in np.linspace(-d / 2 + 0.12, d / 2 - 0.12, 9)]
    else: ms += [B(w - 0.16, 0.004, d - 0.16, 0, 0.017, 0, 2, r=0.001), B(w - 0.22, 0.004, d - 0.22, 0, 0.019, 0, 1, r=0.001)]
    return ms


PIECES = {
    # id : (fonction, nom, genre, article de style, piece, prix de base, matieres)
    "chaise": (chaise, "Chaise", "f", "assise", 60, {"bois": 2, "fibre": 1}),
    "table": (table, "Table", "f", "surface", 110, {"bois": 4}),
    "lit": (lit, "Lit", "m", "lit", 220, {"bois": 5, "fibre": 5}),
    "canape": (canape, "Canapé", "m", "assise", 200, {"bois": 4, "fibre": 6}),
    "commode": (commode, "Commode", "f", "rangement", 150, {"bois": 5, "caillou": 1}),
    "etagere": (etagere, "Étagère", "f", "rangement", 140, {"bois": 5}),
    "lampe": (lampe, "Lampe", "f", "lumiere", 90, {"bois": 1, "argile": 1, "poussiere_etoile": 1}),
    "tapis": (tapis, "Tapis", "m", "tapis", 80, {"fibre": 6}),
}
STYLE_MATIERE = {"rustique": {"branche": 3}, "scandinave": {"bois": 1}, "moderne": {"minerai": 2}, "japonais": {"argile": 2}, "mediterraneen": {"argile": 3}, "tropical": {"noix_coco": 1}, "fantaisie": {"poussiere_etoile": 1}, "luxe": {"cristal": 2}, "minimaliste": {"caillou": 2}}


# --------------------------------------------------------------------------- objets uniques : interieur
def evier():
    return [B(1.0, 0.44, 0.50, 0, 0.03, 0, 2, r=0.02, seg=2), B(1.04, 0.04, 0.54, 0, 0.47, 0, 3, r=0.014, seg=2), B(0.46, 0.03, 0.34, -0.14, 0.487, 0.02, 0, hexc("#D7E3EA"), r=0.02, seg=2), B(0.38, 0.012, 0.26, -0.14, 0.510, 0.02, 0, hexc("#9FC3D6"), r=0.01),
            Tu([(-0.14, 0.50, -0.18), (-0.14, 0.70, -0.18), (-0.14, 0.76, -0.12), (-0.14, 0.72, -0.05)], 0.016, 0, METAL, n=12), B(0.44, 0.36, 0.02, -0.24, 0.07, 0.252, 1, r=0.012), B(0.44, 0.36, 0.02, 0.24, 0.07, 0.252, 1, r=0.012), Sp(0.017, 0.017, 0.017, -0.05, 0.28, 0.27, 3), Sp(0.017, 0.017, 0.017, 0.05, 0.28, 0.27, 3),
            Cy(0.045, 0.055, 0.12, 0.34, 0.51, -0.10, 1), Tu([(0.33, 0.55, -0.10), (0.30, 0.74, -0.12)], 0.007, 0, WOOD, n=2), Tu([(0.35, 0.55, -0.10), (0.38, 0.72, -0.08)], 0.007, 0, WOOD_L, n=2), Sp(0.022, 0.030, 0.010, 0.30, 0.75, -0.12, 0, WOOD)]


def cuisiniere():
    ms = [B(0.72, 0.48, 0.52, 0, 0.03, 0, 2, r=0.035, seg=2), B(0.74, 0.03, 0.54, 0, 0.50, 0, 0, hexc("#4A4A5E"), r=0.012), B(0.72, 0.18, 0.06, 0, 0.52, -0.24, 2, r=0.02, seg=2), B(0.50, 0.24, 0.02, 0, 0.12, 0.262, 0, hexc("#3E3A52"), r=0.03, seg=2), B(0.42, 0.16, 0.012, 0, 0.16, 0.272, 0, hexc("#FFB25F"), r=0.02, glow=0.8), Tu([(-0.22, 0.395, 0.30), (0.22, 0.395, 0.30)], 0.013, 3, n=2)]
    for x in (-0.18, 0.18):
        for z in (-0.10, 0.13): ms.append(La([(0.085, 0), (0.085, 0.012), (0.062, 0.012), (0.062, 0)], x, 0.53, z, 0, hexc("#6D6A80"), 14))
    for i in range(4): ms.append(Cy(0.022, 0.018, 0.022, -0.21 + i * 0.14, 0.46, 0.265, 3, seg=10, M=Rx(90)))
    return ms + [La([(0, 0), (0.095, 0), (0.105, 0.04), (0.10, 0.12), (0.09, 0.12), (0, 0.10)], -0.18, 0.545, 0.13, 1, seg=16), La([(0.098, 0), (0.05, 0.035), (0.012, 0.04), (0.018, 0.06), (0, 0.065)], -0.18, 0.665, 0.13, 1, seg=16)]


def refrigerateur():
    return [B(0.66, 1.22, 0.56, 0, 0.05, 0, 2, r=0.10, seg=3), B(0.60, 0.40, 0.03, 0, 0.82, 0.275, 2, r=0.05, seg=2), B(0.60, 0.68, 0.03, 0, 0.11, 0.275, 2, r=0.05, seg=2), Tu([(-0.22, 0.90, 0.30), (-0.22, 1.06, 0.31)], 0.014, 3, n=2), Tu([(-0.22, 0.50, 0.30), (-0.22, 0.72, 0.31)], 0.014, 3, n=2), Ex(cloud_poly(0.20, 0.12), 0.015, 0.13, 0.96, 0.296, 0, WHITE, 0.004), St(0.035, 0.20, 0.58, 0.296, 0, GOLD, 0.012), B(0.07, 0.09, 0.006, 0.05, 0.46, 0.293, 0, hexc("#FFB3C4"), r=0.002)] + [Cy(0.03, 0.03, 0.05, x, 0, z, 0, METAL) for x in (-0.24, 0.24) for z in (-0.18, 0.18)]


def plan_travail():
    return [B(1.0, 0.44, 0.50, 0, 0.03, 0, 2, r=0.02, seg=2), B(1.04, 0.04, 0.54, 0, 0.47, 0, 3, r=0.014, seg=2)] + [B(0.30, 0.36, 0.02, x, 0.07, 0.252, 1, r=0.012) for x in (-0.32, 0, 0.32)] + [Sp(0.015, 0.015, 0.015, x + 0.11, 0.28, 0.27, 3) for x in (-0.32, 0, 0.32)]


def baignoire():
    ms = [La([(0, 0.06), (0.40, 0.07), (0.52, 0.18), (0.58, 0.40), (0.62, 0.42), (0.60, 0.45), (0.54, 0.42), (0.47, 0.20), (0, 0.13)], 0, 0, 0, 2, seg=30, rx=1.25, rz=0.68), La([(0, 0), (0.52, 0), (0, 0.004)], 0, 0.36, 0, 0, hexc("#BFE6F2"), seg=26, rx=1.22, rz=0.66)]
    ms += [Sp(0.05, 0.05, 0.05, x, 0.05, z, 3) for x in (-0.42, 0.42) for z in (-0.18, 0.18)]
    for x, z, r in ((0.32, 0.05, 0.11), (0.45, -0.08, 0.09), (0.20, -0.12, 0.10), (0.36, 0.16, 0.08), (0.10, 0.08, 0.07), (0.50, 0.08, 0.07)): ms.append(Sp(r, r * 0.8, r, x, 0.39, z, 0, WHITE, 10, 7))
    return ms + [Tu([(-0.70, 0.30, 0), (-0.70, 0.62, 0), (-0.62, 0.68, 0), (-0.55, 0.62, 0)], 0.018, 3, n=12), Sp(0.055, 0.045, 0.04, -0.20, 0.40, 0.10, 0, hexc("#FFD35C")), Sp(0.034, 0.032, 0.032, -0.16, 0.45, 0.10, 0, hexc("#FFD35C")), Sp(0.02, 0.009, 0.012, -0.125, 0.445, 0.10, 0, hexc("#FF9A4A"))]


def lavabo():
    return [La([(0, 0), (0.13, 0), (0.12, 0.03), (0.06, 0.08), (0.055, 0.34), (0.10, 0.40), (0, 0.40)], 0, 0, 0, 2, seg=16), La([(0, 0.38), (0.12, 0.40), (0.27, 0.50), (0.29, 0.53), (0.25, 0.52), (0.12, 0.44), (0, 0.43)], 0, 0, 0, 2, seg=24, rz=0.78), La([(0, 0), (0.20, 0), (0, 0.003)], 0, 0.485, 0, 0, hexc("#A9D8EA"), seg=20, rz=0.76), Tu([(0, 0.50, -0.17), (0, 0.63, -0.17), (0, 0.66, -0.11), (0, 0.62, -0.07)], 0.013, 3, n=10), Ex(round_poly(0.22, 0.28), 0.03, 0, 1.0, -0.20, 1, bevel=0.01), Ex(round_poly(0.185, 0.245), 0.034, 0, 1.0, -0.198, 0, hexc("#D5EEF7"), 0.004), Tu([(0, 0.45, -0.20), (0, 0.76, -0.205)], 0.012, 3, n=2)]


def toilettes():
    return [La([(0, 0), (0.15, 0), (0.12, 0.05), (0.11, 0.16), (0.20, 0.27), (0, 0.27)], 0, 0, 0.05, 2, seg=20, rz=1.15), La([(0.10, 0), (0.215, 0.0), (0.22, 0.03), (0.10, 0.035)], 0, 0.265, 0.05, 1, seg=22, rz=1.18), La([(0, 0), (0.115, 0), (0, 0.003)], 0, 0.275, 0.05, 0, hexc("#A9D8EA"), seg=16, rz=1.1), B(0.42, 0.34, 0.16, 0, 0.27, -0.24, 2, r=0.045, seg=3), B(0.45, 0.035, 0.19, 0, 0.60, -0.24, 1, r=0.016, seg=2), Sp(0.022, 0.014, 0.022, 0, 0.642, -0.24, 3), B(0.38, 0.40, 0.03, 0, 0.29, -0.145, 1, r=0.013, seg=2, M=Rx(-6))]


def porte_serviettes():
    ms = [Tu([(sx * 0.32, 0, sz * 0.12), (sx * 0.32, 0.70, 0)], 0.014, 2, n=2) for sx in (-1, 1) for sz in (-1, 1)] + [Tu([(-0.32, y, 0), (0.32, y, 0)], 0.012, 2, n=2) for y in (0.70, 0.40)]
    for x, w, zn, y in ((-0.13, 0.24, 1, 0.71), (0.15, 0.22, 3, 0.71)): ms += [B(w, 0.32, 0.022, x, y - 0.32, 0.018, zn, r=0.010, seg=2), B(w, 0.24, 0.022, x, y - 0.24, -0.018, zn, r=0.010, seg=2), B(w, 0.026, 0.06, x, y - 0.012, 0, zn, r=0.012, seg=2), B(w + 0.002, 0.03, 0.024, x, y - 0.28, 0.018, 0, WHITE, r=0.008)]
    return ms


def bureau():
    ms = [B(1.24, 0.045, 0.60, 0, 0.44, 0, 2, r=0.016, seg=2), B(0.36, 0.42, 0.54, 0.41, 0.02, 0, 2, r=0.014, seg=2)] + [B(0.31, 0.115, 0.02, 0.41, 0.05 + k * 0.13, 0.272, 1, r=0.010) for k in range(3)] + [Sp(0.014, 0.014, 0.014, 0.41, 0.11 + k * 0.13, 0.29, 3) for k in range(3)] + [Tu([(-0.56, 0, z), (-0.54, 0.44, z * 0.92)], [0.018, 0.024], 2, n=2) for z in (-0.25, 0.25)]
    ms += [B(0.26, 0.006, 0.34, -0.12, 0.485, 0.06, 0, CREAM, r=0.002, M=Ry(8)), B(0.20, 0.03, 0.27, -0.40, 0.485, -0.06, 1, r=0.008, M=Ry(-12)), B(0.19, 0.03, 0.25, -0.40, 0.515, -0.06, 3, r=0.008, M=Ry(4)), Tu([(-0.05, 0.492, 0.0), (0.03, 0.492, 0.14)], 0.006, 0, hexc("#F2A65A"), n=2), Cy(0.032, 0.036, 0.075, 0.14, 0.485, -0.18, 1, seg=10)] + [Tu([(0.14, 0.52, -0.18), (0.14 + dx, 0.64, -0.18 + dz)], 0.005, 0, c, n=2) for dx, dz, c in ((0.02, 0.01, hexc("#E98B77")), (-0.02, 0.0, hexc("#7FB9A2")), (0.0, -0.02, hexc("#6E86D6")))]
    return ms + [Cy(0.065, 0.06, 0.02, 0.46, 0.485, -0.14, 3), Tu([(0.46, 0.50, -0.14), (0.50, 0.66, -0.16), (0.40, 0.76, -0.10)], 0.009, 3, n=8), La([(0.075, 0), (0.045, 0.07), (0.012, 0.085), (0, 0.085)], 0.37, 0.69, -0.08, 1, seg=14, M=Rz(28)), Sp(0.032, 0.032, 0.032, 0.36, 0.70, -0.08, 0, CREAM, glow=1.0)]


def globe():
    m = ellipsoid((0.125, 0.125, 0.125), (0, 0.24, 0), 20, 14, color=hexc("#7CC6E2")); n = m.n; land = (np.sin(n[:, 0] * 5 + 1) * np.cos(n[:, 1] * 4) + np.sin(n[:, 2] * 6 + n[:, 0] * 2)) > 0.55; m.c[land, :3] = hexc("#8CC46A")
    return [z2(m), Cy(0.085, 0.07, 0.03, zone=2), Tu([(0, 0.03, 0), (0, 0.10, 0)], 0.016, 2, n=2), Tu([(np.cos(a) * 0.155, 0.24 + np.sin(a) * 0.155, 0) for a in np.linspace(-1.9, 1.3, 15)], 0.010, 3)]


def machine_ecrire():
    return [B(0.34, 0.09, 0.30, 0, 0, 0, 1, r=0.035, seg=3), B(0.30, 0.08, 0.12, 0, 0.07, -0.07, 1, r=0.03, seg=3), Tu([(-0.18, 0.165, -0.08), (0.18, 0.165, -0.08)], 0.026, 0, hexc("#4A4A5E"), seg=10, n=2), B(0.24, 0.16, 0.004, 0, 0.17, -0.09, 0, CREAM, r=0.001, M=Rx(-12))] + [Cy(0.012, 0.012, 0.014, -0.10 + c * 0.04 + (r % 2) * 0.015, 0.086, 0.03 + r * 0.035, 3, seg=8) for r in range(3) for c in range(6)]


def pile_livres():
    ms = []; y = 0
    for i, (c, w, a) in enumerate((("#E98B77", 0.24, 6), ("#6E86D6", 0.22, -9), ("#F2C46B", 0.23, 14), ("#7FB9A2", 0.19, -4))): h = 0.042; ms += [B(w, h, w * 0.72, 0, y, 0, 0, hexc(c), r=0.006, M=Ry(a)), B(w - 0.02, h - 0.014, w * 0.72 - 0.004, 0.006, y + 0.007, 0.006, 0, CREAM, r=0.002, M=Ry(a))]; y += h
    return ms


def chevalet():
    return [Tu([(-0.24, 0, 0.16), (-0.03, 1.14, -0.04)], 0.017, 2, n=2), Tu([(0.24, 0, 0.16), (0.03, 1.14, -0.04)], 0.017, 2, n=2), Tu([(0, 0, -0.28), (0, 1.08, -0.06)], 0.016, 2, n=2), B(0.52, 0.03, 0.07, 0, 0.40, 0.09, 2, r=0.008), B(0.56, 0.44, 0.03, 0, 0.43, 0.075, 0, CREAM, r=0.006, M=Rx(-10)), Ex(round_poly(0.13, 0.13), 0.01, -0.08, 0.68, 0.055, 0, hexc("#FFC48A"), 0.002, M=Rx(-10)), Ex(round_poly(0.17, 0.06), 0.012, 0.06, 0.55, 0.080, 0, hexc("#8C82E8"), 0.002, M=Rx(-10)), St(0.045, 0.13, 0.76, 0.045, 0, GOLD, 0.012, Rx(-10))]


def cheminee():
    ms = [B(1.20, 0.09, 0.46, 0, 0, 0.02, 0, STONE, r=0.02), B(1.10, 0.90, 0.36, 0, 0.09, -0.03, 2, r=0.03, seg=2), B(1.26, 0.07, 0.46, 0, 0.98, 0, 3, r=0.02, seg=2), Ex(arch_poly(0.56, 0.52), 0.05, 0, 0.09, 0.145, 0, hexc("#3A2E3E"), 0.006)]
    for i in range(9): a = np.pi * i / 8; ms.append(B(0.10, 0.13, 0.07, np.cos(a) * 0.33, 0.27 + np.sin(a) * 0.33, 0.16, 0, np.clip(STONE * R_.uniform(0.9, 1.06), 0, 1), r=0.018, M=Rz(np.degrees(a) - 90)))
    for x in (-0.33, 0.33): ms += [B(0.10, 0.09, 0.07, x, 0.09 + k * 0.095, 0.16, 0, np.clip(STONE * R_.uniform(0.9, 1.06), 0, 1), r=0.018) for k in range(2)]
    ms += [Tu([(-0.16, 0.13, 0.19), (0.16, 0.13, 0.19)], 0.034, 0, WOOD_D, n=2), Tu([(-0.12, 0.18, 0.17), (0.14, 0.17, 0.21)], 0.030, 0, WOOD, n=2)]
    ms += [La([(0, 0), (r, 0.03), (r * 0.8, h * 0.45), (r * 0.3, h * 0.8), (0, h)], x, 0.17, 0.185, 0, hexc(c), seg=8, glow=1.0) for x, r, h, c in ((-0.05, 0.075, 0.26, "#FF9A4A"), (0.07, 0.06, 0.20, "#FFC04A"), (0.0, 0.045, 0.15, "#FFF1B0"))]
    return ms + [Cy(0.05, 0.06, 0.13, 0.44, 1.05, 0.02, 1), Sp(0.07, 0.07, 0.07, -0.42, 1.12, 0.02, 0, GOLD, glow=0.5), B(0.24, 0.18, 0.025, -0.05, 1.05, -0.06, 1, r=0.008, M=Rx(-10))]


def piano():
    ms = [B(1.26, 0.78, 0.40, 0, 0.0, -0.06, 2, r=0.03, seg=2), B(1.32, 0.045, 0.46, 0, 0.78, -0.06, 2, r=0.018, seg=2), B(1.22, 0.07, 0.24, 0, 0.40, 0.20, 2, r=0.018, seg=2), B(1.12, 0.018, 0.15, 0, 0.465, 0.23, 0, WHITE, r=0.004)] + [B(0.004, 0.020, 0.15, -0.56 + i * 0.08, 0.465, 0.23, 0, hexc("#B9B3C4"), r=0.001) for i in range(1, 14)]
    ms += [B(0.036, 0.020, 0.09, -0.52 + i * 0.08, 0.476, 0.20, 0, hexc("#3A3550"), r=0.006) for i in range(13) if i % 7 not in (2, 6)] + [B(0.06, 0.40, 0.06, x, 0, 0.28, 2, r=0.012) for x in (-0.56, 0.56)] + [St(0.07, 0, 0.64, 0.145, 3, None, 0.02), B(0.30, 0.20, 0.012, 0, 0.53, 0.155, 0, CREAM, r=0.004, M=Rx(-14)), B(0.56, 0.05, 0.30, 0, 0.26, 0.62, 1, r=0.024, seg=3), Sp(0.035, 0.05, 0.035, 0.42, 0.87, -0.06, 0, GOLD, glow=0.6)]
    return ms + [Tu([(sx * 0.22, 0, 0.62 + sz * 0.10), (sx * 0.20, 0.27, 0.62 + sz * 0.08)], 0.018, 2, n=2) for sx in (-1, 1) for sz in (-1, 1)]


def gramophone():
    return [B(0.34, 0.16, 0.34, 0, 0, 0, 2, r=0.02, seg=2), B(0.38, 0.025, 0.38, 0, 0, 0, 3, r=0.01), La([(0, 0), (0.145, 0), (0.145, 0.012), (0, 0.012)], 0, 0.165, 0, 0, hexc("#3A3550"), seg=22), La([(0, 0), (0.05, 0), (0, 0.004)], 0, 0.177, 0, 1, seg=14), Tu([(-0.14, 0.16, -0.14), (-0.14, 0.32, -0.16), (-0.06, 0.40, -0.12)], 0.018, 3, n=9), La([(0.022, 0), (0.035, 0.08), (0.07, 0.17), (0.17, 0.26), (0.165, 0.27), (0.06, 0.18), (0.02, 0.08)], -0.05, 0.40, -0.12, 1, seg=18, M=Rz(-28) @ Rx(38)), Tu([(0.18, 0.08, 0), (0.24, 0.08, 0), (0.24, 0.14, 0)], 0.010, 3, n=None), Sp(0.018, 0.018, 0.018, 0.24, 0.15, 0, 1)]


def aquarium():
    ms = [B(0.90, 0.40, 0.40, 0, 0, 0, 2, r=0.02, seg=2), B(0.86, 0.42, 0.36, 0, 0.42, 0, 0, hexc("#A9E0EE"), r=0.02, seg=2, glow=0.25), B(0.90, 0.045, 0.40, 0, 0.83, 0, 3, r=0.014), B(0.90, 0.04, 0.40, 0, 0.40, 0, 3, r=0.012), B(0.84, 0.05, 0.365, 0, 0.44, 0, 0, hexc("#F3DDB0"), r=0.02)]
    for x, y, c in ((-0.24, 0.66, "#FF9A5F"), (0.05, 0.58, "#FFD35C"), (0.28, 0.70, "#F28AA0")): ms += [Sp(0.055, 0.035, 0.012, x, y, 0.186, 0, hexc(c)), Ex([(-0.05, -0.030), (0, 0), (-0.05, 0.030)], 0.012, x - 0.04, y, 0.186, 0, hexc(c), 0), Sp(0.007, 0.007, 0.005, x + 0.030, y + 0.008, 0.197, 0, hexc("#3A3550"), 6, 4)]
    return ms + [Tu([(x, 0.47, 0.184), (x + 0.02, 0.56, 0.186), (x - 0.01, h, 0.184)], 0.010, 0, LEAF, seg=5, n=7) for x, h in ((-0.34, 0.72), (-0.30, 0.64), (0.18, 0.62), (0.36, 0.68))] + [Sp(0.06, 0.05, 0.02, -0.06, 0.485, 0.180, 0, STONE_D)]


def bibliotheque_haute():
    ms = [B(1.10, 1.72, 0.32, 0, 0, 0, 2, r=0.02, seg=2), B(1.18, 0.06, 0.38, 0, 1.70, 0, 3, r=0.018, seg=2)]; cols = ["#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#F3A6B8", "#5E6E9E"]
    for k in range(5):
        y = 0.07 + k * 0.325; ms.append(B(1.00, 0.285, 0.02, 0, y, 0.152, 0, hexc("#5A4038"), r=0.004)); x = -0.48
        while x < 0.42:
            if R_.uniform() < 0.10: x += 0.09; continue
            h = R_.uniform(0.19, 0.27); w = R_.uniform(0.040, 0.066); ms.append(B(w, h, 0.05, x + w / 2, y, 0.165, 0, hexc(cols[int(R_.integers(7))]), r=0.006)); x += w + 0.004
    return ms


def horloge_pied():
    return [B(0.38, 0.14, 0.28, 0, 0, 0, 2, r=0.02, seg=2), B(0.30, 0.80, 0.22, 0, 0.12, 0, 2, r=0.02, seg=2), B(0.42, 0.42, 0.28, 0, 0.90, 0, 2, r=0.05, seg=2), Ex(arch_poly(0.44, 0.18), 0.28, 0, 1.30, 0, 2, bevel=0.012), Ex(round_poly(0.155, 0.155, 26), 0.02, 0, 1.11, 0.145, 0, CREAM, 0.005), La([(0.155, 0), (0.175, 0.012), (0.155, 0.024)], 0, 1.11, 0.140, 3, seg=26, M=Rx(90)), Tu([(0, 1.11, 0.16), (0, 1.21, 0.16)], 0.007, 0, hexc("#4A3550"), n=2), Tu([(0, 1.11, 0.16), (0.07, 1.09, 0.16)], 0.008, 0, hexc("#4A3550"), n=2), B(0.20, 0.60, 0.012, 0, 0.22, 0.110, 0, hexc("#4A3036"), r=0.03, seg=2), Tu([(0, 0.78, 0.125), (0.03, 0.42, 0.125)], 0.007, 3, n=2), Ex(round_poly(0.055, 0.055, 16), 0.016, 0.032, 0.38, 0.126, 3, bevel=0.004), St(0.06, 0, 1.50, 0, 3, None, 0.04)]


def coffre():
    m = lathe([(0, -0.40), (0.23, -0.40), (0.23, 0.40), (0, 0.40)], 18, color=v_()); m.transform(Rz(90)); m.v[:, 1] = np.maximum(m.v[:, 1], 0) * 0.85; m.recompute_normals()
    ms = [B(0.80, 0.26, 0.46, 0, 0.02, 0, 2, r=0.02, seg=2), z2(m.translate(0, 0.28, 0), 2)]
    for x in (-0.28, 0.28): ms.append(B(0.055, 0.27, 0.475, x, 0.015, 0, 3, r=0.008)); ms.append(Tu([(x, 0.28 + np.sin(a) * 0.205, np.cos(a) * 0.238) for a in np.linspace(0, PI, 11)], 0.022, 3, seg=5))
    return ms + [B(0.12, 0.11, 0.03, 0, 0.21, 0.235, 3, r=0.012, seg=2), St(0.032, 0, 0.265, 0.256, 1, None, 0.012)]


def pouf():
    m = lathe([(0, 0.0), (0.22, 0.0), (0.27, 0.06), (0.27, 0.17), (0.22, 0.24), (0, 0.255)], 20, color=v_()); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = 1 + 0.035 * np.cos(a * 8); m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); return [z2(m, 1), Sp(0.035, 0.018, 0.035, 0, 0.255, 0, 3)]


def fauteuil_nuage():
    return [Sp(0.34, 0.16, 0.30, 0, 0.16, 0.02, 1, seg=16, rings=10), Sp(0.28, 0.26, 0.17, 0, 0.42, -0.20, 1, seg=16, rings=10), Sp(0.17, 0.17, 0.15, -0.23, 0.50, -0.17, 1), Sp(0.17, 0.17, 0.15, 0.23, 0.50, -0.17, 1), Sp(0.16, 0.15, 0.15, 0, 0.64, -0.20, 1), Sp(0.13, 0.14, 0.24, -0.34, 0.27, 0.0, 1), Sp(0.13, 0.14, 0.24, 0.34, 0.27, 0.0, 1), B(0.40, 0.06, 0.36, 0, 0.255, 0.05, 2, r=0.028, seg=3), St(0.10, 0, 0.47, -0.02, 3, None, 0.04, Rx(-10))]


def paravent():
    ms = []
    for i, (x, a) in enumerate(((-0.42, 18), (0.0, -18), (0.42, 18))): M = T(x, 0, 0) @ Ry(a); ps = [B(0.42, 1.10, 0.03, 0, 0.04, 0, 2, r=0.01), B(0.35, 0.98, 0.036, 0, 0.10, 0, 1, r=0.008), Ex(round_poly(0.09, 0.09), 0.042, 0, 0.80 - i * 0.18, 0, 3, bevel=0.004), leaf(0.28, 0.05, T(-0.10, 0.30 + i * 0.1, 0.022) @ Rz(40) @ Rx(90), WHITE, 3)]; [p.transform(M) for p in ps]; ms += ps
    return ms


def miroir_pied():
    return [Tu([(np.cos(a) * 0.25, 0.72 + np.sin(a) * 0.50, 0) for a in np.linspace(0, 2 * PI, 33)], 0.026, 2, caps=False), Ex(round_poly(0.24, 0.49, 28), 0.016, 0, 0.72, 0, 0, hexc("#CDEAF4"), 0.004), Ex([(-0.05, -0.2), (0.0, -0.2), (0.12, 0.22), (0.07, 0.22)], 0.018, 0.02, 0.76, 0.002, 0, WHITE, 0), St(0.07, 0, 1.26, 0, 3, None, 0.03)] + [Tu([(sx * 0.27, 0, 0.20), (sx * 0.27, 0.30, 0), (sx * 0.27, 0, -0.20)], 0.018, 2, n=9) for sx in (-1, 1)] + [Tu([(sx * 0.27, 0.27, 0), (sx * 0.262, 0.72, 0)], 0.016, 2, n=2) for sx in (-1, 1)]


def pot(r, h, x=0, y=0, z=0, zone=2):
    return La([(0, 0), (r * 0.72, 0), (r * 0.94, h * 0.86), (r, h * 0.88), (r, h), (r * 0.84, h), (0, h * 0.86)], x, y, z, zone, seg=16)


def monstera():
    ms = [pot(0.17, 0.26)]
    for i in range(9): a = i * 2.4; h = 0.55 + 0.35 * R_.uniform(); x, z = np.cos(a) * 0.26, np.sin(a) * 0.26; ms.append(Tu([(0, 0.22, 0), (x * 0.4, h * 0.8, z * 0.4), (x, h, z)], 0.010, 0, hexc("#4E8A55"), 5, n=7)); lf = Ex([(np.cos(t) * 0.13 * (1 + 0.25 * np.cos(t)) * (0.86 if k % 3 == 1 else 1), np.sin(t) * 0.12 * (0.80 if k % 3 == 1 else 1)) for k, t in enumerate(np.linspace(0, 2 * PI, 24)[:-1])], 0.010, 0, 0, 0, 0, mixc(hexc("#3E8650"), hexc("#7CC06A"), np.array([i / 9]))[0], 0); lf.transform(T(x, h, z) @ Ry(np.degrees(-a)) @ Rz(-24) @ Rx(-90)); ms.append(lf)
    return ms


def cactus():
    ms = [pot(0.075, 0.09)]; g = hexc("#6DAE6F"); ms += [Cy(0.050, 0.045, 0.17, 0, 0.08, 0, 0, g, 10, b=0.03), Tu([(0.04, 0.15, 0), (0.09, 0.16, 0), (0.09, 0.22, 0)], 0.022, 0, g, 8, n=8), Tu([(-0.04, 0.13, 0), (-0.08, 0.14, 0), (-0.08, 0.19, 0)], 0.018, 0, g, 8, n=8)]; return ms + blossom(0, 0.25, 0, 0.035, hexc("#FF8FB0"))


def bonsai():
    ms = [B(0.26, 0.055, 0.17, 0, 0.012, 0, 2, r=0.012), Tu([(0, 0.05, 0), (0.03, 0.12, 0.01), (-0.03, 0.20, 0), (0.05, 0.28, 0)], [0.020, 0.010], 0, WOOD_D, 7, n=10)]
    return ms + [Sp(rx, ry, rz, x, y, z, 0, mixc(hexc("#3E8650"), hexc("#8CCB6E"), np.array([k]))[0], 10, 6) for x, y, z, rx, ry, rz, k in ((0.06, 0.31, 0, 0.10, 0.045, 0.08, 0.9), (-0.07, 0.24, 0.02, 0.08, 0.035, 0.06, 0.5), (0.10, 0.23, -0.02, 0.06, 0.030, 0.05, 0.3))]


def bouquet():
    ms = [La([(0, 0), (0.045, 0), (0.07, 0.06), (0.04, 0.15), (0.055, 0.18), (0.044, 0.18), (0, 0.14)], 0, 0, 0, 2, seg=14)]
    for i, c in enumerate(("#FF8FA6", "#FFD35C", "#C9A2F5", "#FFFFFF", "#FF9E7A")): a = i * 1.26; x, z = np.cos(a) * 0.075, np.sin(a) * 0.075; h = 0.30 + 0.025 * (i % 3); ms.append(Tu([(0, 0.14, 0), (x, h, z)], 0.006, 0, LEAF, 4, n=2)); ms += blossom(x, h, z, 0.045, hexc(c), Rx(26 * np.sin(a)) @ Rz(-26 * np.cos(a)))
    return ms


def terrarium():
    return [Cy(0.115, 0.115, 0.05, zone=2, seg=18), Sp(0.105, 0.085, 0.105, 0, 0.055, 0, 0, hexc("#7FB86A"), 14, 8), Sp(0.04, 0.03, 0.035, 0.05, 0.12, 0.03, 0, STONE), Cy(0.013, 0.010, 0.05, -0.04, 0.12, 0.02, 0, CREAM, 8), La([(0.036, 0), (0.030, 0.02), (0, 0.034)], -0.04, 0.165, 0.02, 1, seg=12)] + foliage(0.0, 0.10, -0.04, 0.11, 6) + [Tu([(np.cos(a) * 0.118, 0.05 + 0.0, np.sin(a) * 0.118), (np.cos(a) * 0.118, 0.17, np.sin(a) * 0.118), (0, 0.29, 0)], 0.006, 3, seg=5, n=10) for a in np.linspace(0, 2 * PI, 7)[:-1]] + [Sp(0.018, 0.014, 0.018, 0, 0.295, 0, 3)]


def lanterne_papier():
    return [Cy(0.06, 0.06, 0.016, zone=2, seg=14), La([(0.05, 0.016), (0.105, 0.07), (0.12, 0.14), (0.105, 0.21), (0.05, 0.262)], 0, 0, 0, 1, seg=18, glow=1.0), Cy(0.055, 0.055, 0.016, 0, 0.26, 0, 2, seg=14)] + [La([(r - 0.002, 0), (r + 0.004, 0.004), (r - 0.002, 0.008)], 0, y, 0, 2, seg=18) for r, y in ((0.085, 0.045), (0.115, 0.10), (0.119, 0.14), (0.113, 0.18), (0.085, 0.23))]


def bougies():
    ms = [La([(0, 0), (0.13, 0), (0.14, 0.014), (0.12, 0.012), (0, 0.010)], 0, 0, 0, 2, seg=18)]
    for x, z, h, r in ((-0.045, 0.02, 0.13, 0.026), (0.04, 0.035, 0.09, 0.028), (0.015, -0.045, 0.17, 0.024)): ms += [Cy(r, r, h, x, 0.01, z, 1, seg=10), Sp(0.010, 0.022, 0.010, x, h + 0.034, z, 0, hexc("#FFE08A"), 7, 6, glow=1.0)]
    return ms


def lampe_lune():
    return [Cy(0.07, 0.055, 0.03, zone=2), Sp(0.11, 0.11, 0.11, 0, 0.135, 0, 1, seg=18, rings=12, glow=1.0)] + [Sp(r, r, 0.006, x, y, 0.104, 0, hexc("#F1DDA6"), 8, 4, glow=0.8) for x, y, r in ((-0.03, 0.16, 0.020), (0.035, 0.12, 0.014), (0.0, 0.09, 0.011))]


def peluche():
    o = hexc("#FFF6E6"); return [Sp(0.085, 0.10, 0.075, 0, 0.10, 0, 1), Sp(0.095, 0.085, 0.085, 0, 0.245, 0.01, 1), Sp(0.045, 0.034, 0.035, 0, 0.225, 0.085, 0, o), Sp(0.011, 0.009, 0.009, 0, 0.238, 0.118, 0, hexc("#4A3036"), 6, 4)] + [Sp(0.034, 0.055, 0.020, sx * 0.062, 0.33, 0, 1) for sx in (-1, 1)] + [Sp(0.009, 0.012, 0.007, sx * 0.034, 0.262, 0.088, 0, hexc("#4A3036"), 6, 4) for sx in (-1, 1)] + [Sp(0.036, 0.034, 0.055, sx * 0.055, 0.036, 0.065, 1) for sx in (-1, 1)] + [Sp(0.026, 0.052, 0.028, sx * 0.090, 0.125, 0.02, 1) for sx in (-1, 1)] + [Sp(0.052, 0.062, 0.02, 0, 0.10, 0.062, 0, o), St(0.028, 0, 0.17, 0.076, 3, None, 0.014)]


def cheval_bascule():
    ms = [Tu([(sx * 0.13, 0.09, -0.36), (sx * 0.13, 0.015, 0), (sx * 0.13, 0.09, 0.36)], 0.020, 3, seg=7, n=12) for sx in (-1, 1)] + [Tu([(sx * 0.12, 0.045, z), (sx * 0.055, 0.28, z * 0.8)], 0.024, 2, n=2) for sx in (-1, 1) for z in (-0.18, 0.18)]
    return ms + [Sp(0.105, 0.10, 0.22, 0, 0.32, 0, 2), Tu([(0, 0.36, 0.14), (0, 0.50, 0.22), (0, 0.56, 0.28)], [0.075, 0.055], 2, seg=9, n=7), Sp(0.055, 0.055, 0.105, 0, 0.555, 0.32, 2), B(0.17, 0.035, 0.20, 0, 0.405, -0.01, 1, r=0.016, seg=2), Tu([(-0.10, 0.50, 0.24), (0.10, 0.50, 0.24)], 0.013, 3, n=2)] + [Sp(0.020, 0.05, 0.05, 0, 0.62 - i * 0.055, 0.24 - i * 0.035, 1, seg=8, rings=5) for i in range(5)] + [Tu([(0, 0.35, -0.20), (0, 0.33, -0.30), (0, 0.20, -0.34)], [0.030, 0.012], 1, seg=7, n=7)]


def boite_musique():
    return [B(0.22, 0.11, 0.16, 0, 0, 0, 2, r=0.014, seg=2), B(0.225, 0.025, 0.165, 0, 0.06, 0, 3, r=0.008), B(0.22, 0.02, 0.16, 0, 0.20, -0.075, 2, r=0.008, M=Rx(-100)), B(0.18, 0.008, 0.12, 0, 0.108, 0, 1, r=0.003), Tu([(0, 0.11, 0), (0, 0.17, 0)], 0.005, 3, n=2), St(0.035, 0, 0.20, 0, 3, None, 0.018), Tu([(0.11, 0.05, 0), (0.15, 0.05, 0), (0.15, 0.09, 0)], 0.007, 3, n=None)]


def gateau():
    ms = [La([(0, 0), (0.04, 0), (0.015, 0.025), (0.015, 0.06), (0.15, 0.075), (0.16, 0.085), (0, 0.085)], 0, 0, 0, 3, seg=20), Cy(0.115, 0.115, 0.075, 0, 0.085, 0, 2, seg=20), Cy(0.085, 0.085, 0.065, 0, 0.158, 0, 1, seg=18), La([(0.112, 0), (0.122, 0.012), (0.108, 0.026)], 0, 0.145, 0, 0, WHITE, seg=20)]
    return ms + [Sp(0.017, 0.017, 0.017, np.cos(a) * 0.098, 0.172, np.sin(a) * 0.098, 0, hexc("#E8566A"), 7, 5) for a in np.linspace(0, 2 * PI, 9)[:-1]] + [St(0.042, 0, 0.255, 0, 0, GOLD, 0.02)]


def corbeille_fruits():
    ms = [La([(0, 0), (0.08, 0), (0.15, 0.075), (0.155, 0.09), (0.14, 0.085), (0.07, 0.02), (0, 0.02)], 0, 0, 0, 2, seg=18)]
    return ms + [Sp(r, r * 0.95, r, x, y, z, 0, hexc(c), 10, 7) for x, y, z, r, c in ((-0.055, 0.10, 0.03, 0.048, "#E8566A"), (0.05, 0.10, 0.04, 0.046, "#FFB23F"), (0.0, 0.10, -0.055, 0.047, "#9CCB5A"), (0.005, 0.155, 0.01, 0.045, "#FF9E5F"))] + [Tu([(-0.055, 0.145, 0.03), (-0.05, 0.17, 0.03)], 0.005, 0, WOOD_D, 4, n=2)] + [leaf(0.06, 0.016, T(0.0, 0.198, 0.01) @ Rz(20))]


def service_the():
    c = lambda x, z: [La([(0, 0), (0.030, 0), (0.042, 0.045), (0.036, 0.045), (0, 0.012)], x, 0.018, z, 1, seg=12), Tu([(x + 0.038, 0.05, z), (x + 0.060, 0.045, z), (x + 0.038, 0.026, z)], 0.005, 1, seg=5, n=7), La([(0, 0), (0.034, 0), (0, 0.002)], x, 0.052, z, 0, hexc("#B9743F"), seg=12)]
    return [B(0.42, 0.016, 0.28, 0, 0, 0, 2, r=0.006, seg=2), La([(0, 0), (0.05, 0), (0.085, 0.05), (0.06, 0.11), (0.03, 0.115), (0.012, 0.13), (0.016, 0.145), (0, 0.15)], -0.09, 0.016, 0, 1, seg=16), Tu([(-0.165, 0.075, 0), (-0.215, 0.09, 0), (-0.225, 0.13, 0)], [0.016, 0.009], 1, seg=7, n=8), Tu([(-0.012, 0.10, 0), (0.035, 0.09, 0), (-0.008, 0.045, 0)], 0.008, 1, seg=6, n=9)] + c(0.10, 0.06) + c(0.12, -0.06)


# --- a accrocher au mur : fond a z = 0, face vers +Z, centre vertical a y = 0
def cadre(w, h, inner):
    return [B(w, h, 0.035, 0, -h / 2, 0.018, 2, r=0.012, seg=2), B(w - 0.09, h - 0.09, 0.02, 0, -h / 2 + 0.045, 0.030, 0, inner, r=0.004)]


def tableau_mer():
    return cadre(0.70, 0.50, hexc("#FFD9B0")) + [B(0.61, 0.16, 0.012, 0, -0.205, 0.040, 0, hexc("#5FB6D6"), r=0.002), B(0.61, 0.05, 0.014, 0, -0.205, 0.041, 0, hexc("#3F93BC"), r=0.002), Ex(round_poly(0.075, 0.075), 0.008, 0.12, 0.02, 0.042, 0, hexc("#FF9E7A"), 0.001), Ex([(-0.05, 0), (0.05, 0), (0.0, 0.13)], 0.008, -0.13, -0.05, 0.050, 0, WHITE, 0), Ex([(-0.07, 0.03), (0.07, 0.03), (0.045, 0), (-0.045, 0)], 0.010, -0.13, -0.085, 0.051, 0, hexc("#C8553D"), 0)]


def tableau_montagne():
    return cadre(0.56, 0.68, hexc("#C9DDF5")) + [Ex([(-0.23, 0), (0.10, 0), (-0.07, 0.26)], 0.008, 0, -0.29, 0.043, 0, hexc("#8C82C8"), 0), Ex([(-0.05, 0), (0.23, 0), (0.10, 0.34)], 0.010, 0, -0.29, 0.046, 0, hexc("#6E66B0"), 0), Ex([(0.055, 0.24), (0.145, 0.24), (0.10, 0.34)], 0.012, 0, -0.29, 0.047, 0, WHITE, 0), B(0.47, 0.07, 0.014, 0, -0.29, 0.048, 0, hexc("#7FB86A"), r=0.002), St(0.03, -0.12, 0.20, 0.042, 0, GOLD, 0.008), St(0.02, 0.02, 0.25, 0.042, 0, GOLD, 0.008)]


def tableau_ciel():
    return [Ex(round_poly(0.27, 0.27, 28), 0.035, 0, 0, 0.018, 2, bevel=0.010), Ex(round_poly(0.225, 0.225, 28), 0.02, 0, 0, 0.030, 0, hexc("#4B4A8C"), 0.003), Ex(round_poly(0.075, 0.075), 0.008, -0.06, 0.06, 0.043, 0, hexc("#FFF0C2"), 0.001, glow=0.5), Ex(round_poly(0.060, 0.060), 0.009, -0.035, 0.075, 0.044, 0, hexc("#4B4A8C"), 0.001)] + [St(r, x, y, 0.043, 0, GOLD, 0.008, glow=0.5) for r, x, y in ((0.035, 0.09, 0.03), (0.022, 0.03, -0.09), (0.018, -0.12, -0.08), (0.020, 0.12, -0.10))]


def horloge_murale():
    return [Ex(round_poly(0.20, 0.20, 28), 0.045, 0, 0, 0.022, 2, bevel=0.014), Ex(round_poly(0.165, 0.165, 28), 0.02, 0, 0, 0.040, 0, CREAM, 0.003), Tu([(0, 0, 0.055), (0, 0.12, 0.055)], 0.008, 3, n=2), Tu([(0, 0, 0.055), (0.075, -0.03, 0.055)], 0.009, 3, n=2), Sp(0.014, 0.014, 0.010, 0, 0, 0.056, 1)] + [Sp(0.009, 0.009, 0.006, np.sin(a) * 0.14, np.cos(a) * 0.14, 0.050, 1, seg=6, rings=4) for a in np.linspace(0, 2 * PI, 13)[:-1]]


def guirlande():
    cs = ["#FF8D78", "#FFD166", "#6CC9AD", "#8CC4F4", "#F79AB5"]; ms = []; f = lambda x: -0.16 * (1 - (x / 0.75) ** 2)
    ms.append(Tu([(x, f(x), 0.012) for x in np.linspace(-0.75, 0.75, 17)], 0.007, 0, CREAM, 5))
    for i in range(9): x = -0.64 + i * 0.16; ms.append(Ex([(-0.055, 0), (0.055, 0), (0, -0.13)], 0.008, x, f(x) - 0.002 + 0.13 / 3 - 0.043, 0.014, 0, hexc(cs[i % 5]), 0))
    return ms


def miroir_soleil():
    ms = [Ex(round_poly(0.17, 0.17, 26), 0.03, 0, 0, 0.018, 3, bevel=0.008), Ex(round_poly(0.14, 0.14, 26), 0.02, 0, 0, 0.028, 0, hexc("#D5EEF7"), 0.003)]
    return ms + [Tu([(np.cos(a) * 0.17, np.sin(a) * 0.17, 0.015), (np.cos(a) * (0.27 if i % 2 else 0.23), np.sin(a) * (0.27 if i % 2 else 0.23), 0.015)], [0.018, 0.006], 3, seg=6, n=2) for i, a in enumerate(np.linspace(0, 2 * PI, 17)[:-1])]


def etagere_murale():
    ms = [B(0.80, 0.03, 0.18, 0, 0, 0.09, 2, r=0.01)] + [Tu([(x, 0, 0.02), (x, -0.10, 0.02), (x, 0, 0.14)], 0.009, 3, n=None) for x in (-0.28, 0.28)]
    x = -0.34
    for i, c in enumerate(("#E98B77", "#6E86D6", "#F2C46B", "#7FB9A2")): h = 0.17 + 0.02 * (i % 3); ms.append(B(0.045, h, 0.12, x, 0.03, 0.09, 0, hexc(c), r=0.005)); x += 0.050
    return ms + [Cy(0.045, 0.055, 0.075, 0.20, 0.03, 0.09, 1)] + foliage(0.20, 0.10, 0.09, 0.12, 7) + [St(0.05, 0.0, 0.085, 0.09, 0, GOLD, 0.025)]


def couronne_fleurs():
    ms = [Tu([(np.cos(a) * 0.20, np.sin(a) * 0.20, 0.03) for a in np.linspace(0, 2 * PI, 25)], 0.028, 0, hexc("#7A9E62"), caps=False)]
    for i in range(10): a = i * 2 * PI / 10; c = ("#FF8FA6", "#FFFFFF", "#FFD35C", "#C9A2F5")[i % 4]; ms += blossom(np.cos(a) * 0.20, np.sin(a) * 0.20, 0.058, 0.042, hexc(c), Rx(90)); ms.append(leaf(0.09, 0.022, T(np.cos(a + 0.3) * 0.21, np.sin(a + 0.3) * 0.21, 0.045) @ Rz(np.degrees(a) + 60) @ Rx(90)))
    return ms


# --------------------------------------------------------------------------- objets uniques : exterieur
def etabli():
    ms = [B(1.16, 0.07, 0.60, 0, 0.44, 0, 2, r=0.018, seg=2)] + [Tu([(sx * 0.49, 0, sz * 0.23), (sx * 0.48, 0.44, sz * 0.22)], [0.045, 0.038], 2, seg=8, n=2) for sx in (-1, 1) for sz in (-1, 1)] + [B(1.0, 0.03, 0.46, 0, 0.13, 0, 2, r=0.01)]
    ms += [B(1.14, 0.40, 0.03, 0, 0.52, -0.285, 2, r=0.012), B(0.20, 0.05, 0.10, -0.40, 0.51, 0.14, 0, METAL, r=0.015, seg=2), Tu([(-0.52, 0.55, 0.14), (-0.28, 0.55, 0.14)], 0.010, 0, METAL, n=2)]
    ms += [Tu([(-0.30, 0.90, -0.255), (-0.30, 0.66, -0.255)], 0.014, 0, WOOD_L, n=2), B(0.15, 0.06, 0.05, -0.30, 0.86, -0.25, 0, METAL, r=0.012), Tu([(0.02, 0.88, -0.255), (0.02, 0.74, -0.255)], 0.015, 0, hexc("#E98B77"), n=2), Tu([(0.02, 0.74, -0.255), (0.02, 0.62, -0.255)], 0.007, 0, METAL, n=2), Ex([(0, 0), (0.24, 0.02), (0.24, 0.09), (0.0, 0.07)], 0.010, 0.20, 0.72, -0.262, 0, hexc("#C9C6D6"), 0), B(0.09, 0.10, 0.03, 0.18, 0.71, -0.26, 0, WOOD, r=0.012, seg=2)]
    ms += [Tu([(0.18, 0.53, 0.05), (0.46, 0.53, 0.16)], 0.030, 0, WOOD_L, n=2), St(0.075, 0.02, 0.525, 0.08, 3, None, 0.03, Rx(-90)), Cy(0.05, 0.055, 0.11, 0.44, 0.51, -0.12, 1), B(0.30, 0.18, 0.24, 0.26, 0.145, 0, 1, r=0.02, seg=2), Tu([(-0.42, 0.18, -0.1), (-0.42, 0.18, 0.15)], 0.038, 0, WOOD, n=2), Tu([(-0.33, 0.18, -0.12), (-0.33, 0.18, 0.13)], 0.038, 0, WOOD_L, n=2), Tu([(-0.375, 0.25, -0.1), (-0.375, 0.25, 0.14)], 0.038, 0, WOOD, n=2)]
    return ms


def table_pique_nique():
    ms = [B(1.36, 0.045, 0.145, 0, 0.44, z, 2, r=0.012) for z in (-0.225, -0.075, 0.075, 0.225)] + [B(1.36, 0.045, 0.22, 0, 0.255, z, 2, r=0.012) for z in (-0.56, 0.56)]
    for x in (-0.48, 0.48): ms += [Tu([(x, 0, -0.50), (x, 0.44, -0.12)], 0.030, 2, n=2), Tu([(x, 0, 0.50), (x, 0.44, 0.12)], 0.030, 2, n=2), Tu([(x, 0.225, -0.62), (x, 0.225, 0.62)], 0.026, 2, n=2)]
    return ms + [B(0.50, 0.004, 0.56, 0, 0.487, 0, 1, r=0.001)] + [t.translate(-0.42, 0.485, 0.0) for t in corbeille_fruits()]


def chaise_longue():
    ms = [Tu([(sx * 0.27, 0, 0.62), (sx * 0.27, 0.20, 0.58), (sx * 0.27, 0.20, -0.20), (sx * 0.27, 0.56, -0.66)], 0.020, 2, seg=7, n=16) for sx in (-1, 1)] + [Tu([(sx * 0.27, 0.20, -0.18), (sx * 0.27, 0.0, -0.44)], 0.018, 2, n=2) for sx in (-1, 1)]
    return ms + [B(0.50, 0.045, 0.78, 0, 0.205, 0.20, 1, r=0.020, seg=2), B(0.50, 0.045, 0.62, 0, 0.36, -0.41, 1, r=0.020, seg=2, M=Rx(38)), Tu([(-0.18, 0.56, -0.58), (0.18, 0.56, -0.58)], 0.050, 3, seg=9, n=2)] + [B(0.502, 0.047, 0.07, 0, 0.206, z, 3, r=0.020, seg=2) for z in (0.0, 0.26, 0.52)]


def parasol():
    ms = [Cy(0.18, 0.15, 0.07, zone=0, c=STONE), Tu([(0, 0.05, 0), (0, 1.80, 0)], 0.020, 2, n=2)]; n = 8
    for i in range(n):
        a0, a1 = 2 * PI * i / n, 2 * PI * (i + 1) / n; V = []
        for r, y in ((0.02, 1.86), (0.45, 1.74), (0.85, 1.50), (0.95, 1.40)):
            for a in np.linspace(a0, a1, 4): k = 1 - 0.05 * np.sin((a - a0) / (a1 - a0) * PI) * r; V.append((np.cos(a) * r * k, y, np.sin(a) * r * k))
        m = Mesh(V, grid_faces(4, 4)); m.recompute_normals(); 
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(v_(0.02)); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] *= 0.80; ms += [z2(m, 1 if i % 2 else 3), z2(b, 1 if i % 2 else 3)]
    return ms + [Sp(0.035, 0.05, 0.035, 0, 1.90, 0, 2)]


def hamac():
    ms = []
    for sx in (-1, 1): ms += [Tu([(sx * 1.10, 0, 0), (sx * 1.02, 0.95, 0)], [0.055, 0.045], 2, seg=8, n=2), Tu([(sx * 1.10, 0.02, 0), (sx * 0.62, 0.02, 0)], 0.035, 2, n=2), Tu([(sx * 1.02, 0.88, 0), (sx * 0.80, 0.70, 0)], 0.012, 0, CREAM, n=2)]
    V, nx, nz = [], 13, 5
    for i in range(nx):
        x = -0.82 + 1.64 * i / (nx - 1); k = 1 - (x / 0.82) ** 2
        for j in range(nz): z = (j / (nz - 1) - 0.5) * 2; V.append((x, 0.70 - 0.40 * k + 0.13 * z * z * k, z * (0.05 + 0.28 * np.sqrt(max(k, 0)))))
    m = Mesh(V, grid_faces(nx, nz)); m.recompute_normals(); m.color(v_(0.02)); st = np.arange(len(V)) // nz % 4 < 2; 
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; ms += [z2(m, 1), z2(b, 1)]
    return ms + [Tu([(0.0 * i + x, 0.70 - 0.40 * (1 - (x / 0.82) ** 2) + 0.012, z * (0.05 + 0.28 * np.sqrt(max(1 - (x / 0.82) ** 2, 0)))) for z in np.linspace(-1, 1, 7)], 0.008, 3, seg=5) for i, x in enumerate(np.linspace(-0.6, 0.6, 7))] + [Sp(0.15, 0.07, 0.17, -0.50, 0.50, 0, 3)]


def balancoire():
    ms = []
    for sx in (-1, 1): ms += [Tu([(sx * 0.86, 0, 0.46), (sx * 0.78, 1.62, 0)], 0.042, 2, seg=8, n=2), Tu([(sx * 0.86, 0, -0.46), (sx * 0.78, 1.62, 0)], 0.042, 2, seg=8, n=2)]
    ms += [Tu([(-0.94, 1.62, 0), (0.94, 1.62, 0)], 0.048, 2, seg=8, n=2), St(0.12, 0, 1.72, 0, 3, None, 0.05)] + [Tu([(x, 1.60, 0), (x, 0.32, 0)], 0.012, 0, CREAM, n=2) for x in (-0.42, 0.42)]
    return ms + [B(0.94, 0.035, 0.34, 0, 0.275, 0, 1, r=0.014, seg=2), B(0.94, 0.26, 0.03, 0, 0.36, -0.16, 1, r=0.014, seg=2, M=Rx(-8))] + [Tu([(np.cos(a) * 0.0 + x, 1.66 + 0.02 * i % 2, 0.02)] * 1 + [(x, 1.60, 0.06)], 0.02, 3, n=2) for i, (a, x) in enumerate(((0, -0.6), (1, 0.6)))]


def fontaine():
    w = hexc("#8FD6EA"); ms = [La([(0, 0), (0.92, 0), (0.95, 0.05), (0.90, 0.30), (0.95, 0.34), (0.95, 0.40), (0.82, 0.40), (0.80, 0.12), (0, 0.12)], 0, 0, 0, 2, seg=30), La([(0, 0), (0.80, 0), (0, 0.003)], 0, 0.30, 0, 0, w, seg=28), La([(0, 0.10), (0.16, 0.10), (0.12, 0.30), (0.10, 0.62), (0.18, 0.70), (0.46, 0.80), (0.48, 0.86), (0.42, 0.86), (0.16, 0.78), (0, 0.78)], 0, 0, 0, 2, seg=24), La([(0, 0), (0.42, 0), (0, 0.003)], 0, 0.835, 0, 0, w, seg=24), La([(0, 0.78), (0.07, 0.78), (0.05, 1.00), (0.09, 1.06), (0, 1.08)], 0, 0, 0, 2, seg=14), St(0.17, 0, 1.24, 0, 3, None, 0.09, glow=0.6)]
    return ms + [Tu([(np.cos(a) * 0.45, 0.85, np.sin(a) * 0.45), (np.cos(a) * 0.60, 0.70, np.sin(a) * 0.60), (np.cos(a) * 0.66, 0.31, np.sin(a) * 0.66)], [0.030, 0.018, 0.026], 0, hexc("#C6EEF7"), 6, n=8) for a in np.linspace(0, 2 * PI, 7)[:-1]]


def puits():
    ms = []
    for k in range(3):
        for i in range(12): a = 2 * PI * (i + 0.5 * (k % 2)) / 12; ms.append(B(0.27, 0.145, 0.16, 0, 0.0, 0, 0, np.clip(STONE * R_.uniform(0.88, 1.08), 0, 1), r=0.030, M=T(np.sin(a) * 0.50, k * 0.145, np.cos(a) * 0.50) @ Ry(np.degrees(a))))
    ms += [La([(0, 0), (0.44, 0), (0, 0.003)], 0, 0.26, 0, 0, hexc("#4E8FAE"), seg=22)] + [B(0.08, 1.05, 0.08, x, 0.36, 0, 2, r=0.015) for x in (-0.48, 0.48)] + [Tu([(-0.52, 1.10, 0), (0.52, 1.10, 0)], 0.034, 2, n=2), Tu([(0.0, 1.10, 0.02), (0.0, 0.72, 0.02)], 0.010, 0, CREAM, n=2), Cy(0.085, 0.10, 0.15, 0, 0.58, 0.02, 1)]
    for s in (-1, 1): ms.append(B(1.24, 0.045, 0.62, 0, 0, 0, 3, r=0.014, seg=2, M=T(0, 1.52, s * 0.24) @ Rx(s * 34)))
    return ms


def statue(kind):
    ms = [La([(0, 0), (0.30, 0), (0.30, 0.09), (0.22, 0.13), (0.19, 0.44), (0.25, 0.50), (0.25, 0.56), (0, 0.56)], 0, 0, 0, 2, seg=18)]
    if kind == "etoile": return ms + [St(0.36, 0, 0.93, 0, 3, None, 0.17, Rz(8), glow=0.35)]
    a = np.linspace(0.5, 2 * PI - 0.5, 23); return ms + [Tu([(np.cos(t + 0.35) * 0.27, 0.92 + np.sin(t + 0.35) * 0.27, 0) for t in a], [0.02, 0.09, 0.115, 0.09, 0.02], 3, seg=10, glow=0.35), St(0.09, 0.10, 0.96, 0, 1, None, 0.05)]


def arche_fleurie():
    A = lambda t, z: (np.cos(t) * 0.78, 1.05 + np.sin(t) * 0.72, z); ms = []
    for z in (-0.16, 0.16): ms.append(Tu([(0.78, 0, z), (0.78, 0.6, z)] + [A(t, z) for t in np.linspace(0, PI, 13)] + [(-0.78, 0.6, z), (-0.78, 0, z)], 0.026, 2, seg=7))
    for y in (0.25, 0.60, 0.95): ms += [Tu([(x, y, -0.16), (x, y, 0.16)], 0.014, 2, n=2) for x in (-0.78, 0.78)]
    ms += [Tu([A(t, -0.16), A(t, 0.16)], 0.014, 2, n=2) for t in np.linspace(0.3, PI - 0.3, 6)]; cs = ("#FF8FA6", "#FFFFFF", "#FFC2D4", "#FFD98A")
    pts = [(sx * 0.78, y) for sx in (-1, 1) for y in (0.18, 0.42, 0.66, 0.90)] + [(np.cos(t) * 0.80, 1.05 + np.sin(t) * 0.74) for t in np.linspace(0.15, PI - 0.15, 11)]
    for i, (x, y) in enumerate(pts):
        z = 0.17 * (1 if i % 2 else -1); ms.append(Sp(0.115, 0.095, 0.13, x, y, z * 0.5, 0, mixc(hexc("#4E9258"), hexc("#86C46C"), np.array([R_.uniform()]))[0], 8, 6)); ms += blossom(x + R_.uniform(-0.05, 0.05), y + 0.045, z + 0.02, 0.062, hexc(cs[i % 4]), Rx(70 if z > 0 else -70))
    return ms


def jardiniere():
    ms = [B(0.98, 0.24, 0.30, 0, 0.02, 0, 2, r=0.02, seg=2), B(1.02, 0.045, 0.34, 0, 0.225, 0, 2, r=0.012), B(0.90, 0.02, 0.24, 0, 0.245, 0, 0, hexc("#6B4A3E"), r=0.004)]
    for i, x in enumerate(np.linspace(-0.38, 0.38, 6)): ms += foliage(x, 0.255, 0, 0.13, 5, up=62); ms.append(Tu([(x, 0.25, 0), (x, 0.40 + 0.04 * (i % 2), 0.02)], 0.007, 0, LEAF, 4, n=2)); ms += blossom(x, 0.41 + 0.04 * (i % 2), 0.02, 0.058, (WHITE, hexc("#FFE7A8"))[i % 2] if False else (hexc("#FF9FB2"), hexc("#FFE08A"), hexc("#FFFFFF"))[i % 3], Rx(24))
    return ms


def pot_fleurs(cs):
    ms = [pot(0.17, 0.24)] + foliage(0, 0.21, 0, 0.17, 9, up=66)
    for i in range(7): a = i * 2.4; r = 0.10 * (i > 0); h = 0.44 - 0.05 * (i > 0); x, z = np.cos(a) * r, np.sin(a) * r; ms.append(Tu([(0, 0.20, 0), (x, h, z)], 0.006, 0, LEAF, 4, n=2)); ms += blossom(x, h, z, 0.060, hexc(cs[i % len(cs)]), Rx(18 * np.sin(a)) @ Rz(-18 * np.cos(a)))
    return ms


def lanterne_sol():
    return [B(0.20, 0.03, 0.20, 0, 0, 0, 2, r=0.008)] + [B(0.020, 0.24, 0.020, sx * 0.082, 0.03, sz * 0.082, 2, r=0.005) for sx in (-1, 1) for sz in (-1, 1)] + [B(0.145, 0.22, 0.145, 0, 0.035, 0, 0, CREAM, r=0.01, glow=1.0), La([(0.155, 0), (0.05, 0.09), (0.02, 0.10), (0, 0.10)], 0, 0.265, 0, 2, seg=4, M=Ry(45)), Tu([(np.cos(a) * 0.045, 0.375 + np.sin(a) * 0.045, 0) for a in np.linspace(0, 2 * PI, 13)], 0.008, 3, seg=5, caps=False)]


def lampions():
    cs = [1, 3, 1, 3, 1]; ms = [Tu([(sx * 1.0, 0, 0), (sx * 1.0, 1.55, 0)], [0.040, 0.030], 2, seg=8, n=2) for sx in (-1, 1)] + [Sp(0.045, 0.045, 0.045, sx * 1.0, 1.57, 0, 3) for sx in (-1, 1)]; f = lambda x: 1.50 - 0.26 * (1 - x * x); ms.append(Tu([(x, f(x), 0) for x in np.linspace(-1, 1, 15)], 0.008, 0, CREAM, 5))
    for i, x in enumerate(np.linspace(-0.72, 0.72, 5)): y = f(x) - 0.15; ms += [Sp(0.085, 0.10, 0.085, x, y, 0, cs[i], seg=14, rings=9, glow=0.9), Cy(0.035, 0.035, 0.018, x, y + 0.09, 0, 2, seg=9), Cy(0.035, 0.035, 0.018, x, y - 0.108, 0, 2, seg=9)]
    return ms


def brasero():
    ms = [Tu([(np.cos(a) * 0.26, 0, np.sin(a) * 0.26), (np.cos(a) * 0.14, 0.24, np.sin(a) * 0.14), (np.cos(a) * 0.26, 0.40, np.sin(a) * 0.26)], 0.016, 2, seg=6, n=8) for a in np.linspace(0, 2 * PI, 4)[:-1]] + [La([(0, 0.20), (0.16, 0.22), (0.30, 0.36), (0.32, 0.39), (0.28, 0.38), (0.15, 0.26), (0, 0.25)], 0, 0, 0, 2, seg=18)]
    return ms + [Tu([(-0.16, 0.34, 0.05), (0.17, 0.36, -0.03)], 0.030, 0, WOOD_D, n=2), Tu([(0.05, 0.35, -0.17), (-0.04, 0.37, 0.16)], 0.028, 0, WOOD, n=2)] + [La([(0, 0), (r, 0.03), (r * 0.8, h * 0.45), (r * 0.3, h * 0.8), (0, h)], x, 0.35, z, 0, hexc(c), seg=8, glow=1.0) for x, z, r, h, c in ((-0.05, 0.02, 0.10, 0.36, "#FF9A4A"), (0.08, -0.03, 0.07, 0.27, "#FFC04A"), (0, 0, 0.055, 0.20, "#FFF1B0"))]


def borne_etoile():
    return [La([(0, 0), (0.12, 0), (0.09, 0.05), (0.05, 0.10), (0.045, 0.50), (0.08, 0.56), (0, 0.57)], 0, 0, 0, 2, seg=14), St(0.17, 0, 0.72, 0, 3, None, 0.09, glow=1.0)]


def nichoir():
    return [Tu([(0, -0.05, 0), (0, 1.12, 0)], [0.040, 0.030], 2, seg=8, n=2), B(0.28, 0.26, 0.24, 0, 1.08, 0, 1, r=0.02, seg=2), Ex(round_poly(0.045, 0.045), 0.02, 0, 1.23, 0.118, 0, hexc("#4A3036"), 0.002), Tu([(0, 1.15, 0.12), (0, 1.15, 0.19)], 0.010, 2, n=2), B(0.24, 0.026, 0.32, 0, 0, 0, 3, r=0.008, M=T(-0.085, 1.39, 0) @ Rz(38)), B(0.24, 0.026, 0.32, 0, 0, 0, 3, r=0.008, M=T(0.085, 1.39, 0) @ Rz(-38)), Sp(0.045, 0.040, 0.055, 0.07, 1.52, 0.02, 0, hexc("#6FB6F7")), Sp(0.030, 0.028, 0.030, 0.07, 1.565, 0.055, 0, hexc("#6FB6F7")), Ex([(-0.010, 0), (0.010, 0), (0, 0.022)], 0.006, 0.07, 1.56, 0.088, 0, hexc("#FFB23F"), 0, Rx(90))]


def epouvantail():
    return [Tu([(0, 0, 0), (0, 1.05, 0)], 0.030, 0, WOOD, n=2), Tu([(-0.42, 0.72, 0), (0.42, 0.72, 0)], 0.024, 0, WOOD, n=2), B(0.30, 0.36, 0.16, 0, 0.42, 0, 1, r=0.05, seg=2), B(0.24, 0.10, 0.12, -0.25, 0.67, 0, 1, r=0.04, seg=2), B(0.24, 0.10, 0.12, 0.25, 0.67, 0, 1, r=0.04, seg=2), Sp(0.15, 0.145, 0.14, 0, 0.95, 0, 0, hexc("#F3DDB0"), 14, 9), La([(0.27, 0), (0.28, 0.012), (0.13, 0.05), (0.10, 0.19), (0.02, 0.24), (0, 0.24)], 0.0, 1.03, 0, 2, seg=18, M=Rz(6)), La([(0.128, 0.05), (0.136, 0.07), (0.122, 0.10)], 0, 1.03, 0, 3, seg=18, M=Rz(6)), Sp(0.016, 0.020, 0.010, -0.05, 0.965, 0.135, 0, hexc("#4A3036"), 7, 5), Sp(0.016, 0.020, 0.010, 0.05, 0.965, 0.135, 0, hexc("#4A3036"), 7, 5), Tu([(-0.05, 0.90, 0.132), (0, 0.885, 0.142), (0.05, 0.90, 0.132)], 0.007, 0, hexc("#C8553D"), 5, n=7)] + [Tu([(sx * (0.36 + 0.02 * k), 0.71, 0), (sx * (0.46 + 0.02 * k), 0.68 - 0.05 * k, 0.03 * (k - 1))], 0.007, 0, hexc("#E9C46A"), 4, n=2) for sx in (-1, 1) for k in range(3)] + [St(0.05, 0, 0.60, 0.09, 3, None, 0.02)]


def brouette():
    ms = [B(0.42, 0.20, 0.56, 0, 0.20, 0.0, 1, r=0.04, seg=2), B(0.36, 0.03, 0.50, 0, 0.385, 0, 0, hexc("#6B4A3E"), r=0.01), La([(0, -0.03), (0.13, -0.03), (0.13, 0.03), (0, 0.03)], 0, 0.13, 0.42, 0, hexc("#4A4A5E"), 16, M=Rz(90)), Sp(0.04, 0.04, 0.04, 0, 0.13, 0.42, 3)]
    ms += [Tu([(sx * 0.10, 0.13, 0.42), (sx * 0.19, 0.22, 0.10), (sx * 0.21, 0.36, -0.58)], 0.018, 2, n=9) for sx in (-1, 1)] + [Tu([(sx * 0.17, 0.22, -0.22), (sx * 0.19, 0, -0.26)], 0.018, 2, n=2) for sx in (-1, 1)]
    for i, (x, z, c) in enumerate(((-0.10, -0.12, "#FF8FA6"), (0.10, 0.0, "#FFD35C"), (-0.06, 0.14, "#C9A2F5"), (0.09, 0.20, "#FFFFFF"), (0.0, -0.02, "#FF9E7A"))): ms += foliage(x, 0.39, z, 0.11, 5, up=55); ms += blossom(x, 0.50 + 0.02 * (i % 2), z, 0.058, hexc(c))
    return ms


def tonneau():
    ms = [La([(0, 0), (0.19, 0), (0.235, 0.16), (0.245, 0.27), (0.235, 0.38), (0.19, 0.54), (0.165, 0.54), (0.165, 0.51), (0, 0.51)], 0, 0, 0, 2, seg=20)]; return ms + [La([(r, 0), (r + 0.010, 0.02), (r, 0.04)], 0, y, 0, 3, seg=20) for r, y in ((0.212, 0.075), (0.241, 0.20), (0.241, 0.30), (0.212, 0.425))]


def moulin():
    ms = [La([(0, 0), (0.44, 0), (0.42, 0.05), (0.30, 1.10), (0.32, 1.14), (0, 1.14)], 0, 0, 0, 2, seg=18), La([(0.37, 0), (0.36, 0.05), (0.16, 0.36), (0.03, 0.52), (0, 0.53)], 0, 1.12, 0, 1, seg=18), Ex(arch_poly(0.24, 0.40), 0.04, 0, 0, 0.415, 1, bevel=0.006), Ex(round_poly(0.075, 0.075), 0.03, 0, 0.78, 0.335, 0, hexc("#BFE6F2"), 0.004, glow=0.9), La([(0.075, 0), (0.095, 0.012), (0.075, 0.024)], 0, 0.78, 0.33, 3, seg=16, M=Rx(90)), Tu([(0, 1.22, 0.25), (0, 1.22, 0.46)], 0.030, 2, n=2), Sp(0.055, 0.055, 0.04, 0, 1.22, 0.47, 3), St(0.075, 0, 1.70, 0, 3, None, 0.035)]
    return ms


def ailes_moulin():
    ms = []
    for k in range(4): M = Rz(90 * k); ps = [Tu([(0, 0, 0), (0, 0.72, 0)], 0.014, 2, n=2), B(0.20, 0.50, 0.012, 0.10, 0.20, 0, 1 if k % 2 else 3, r=0.004)] + [Tu([(0, y, 0.01), (0.20, y, 0.01)], 0.007, 2, seg=4, n=2) for y in (0.22, 0.37, 0.52, 0.68)]; [p.transform(M) for p in ps]; ms += ps
    return ms


def pergola():
    ms = [B(0.10, 1.75, 0.10, x, 0, z, 2, r=0.02) for x in (-0.95, 0.95) for z in (-0.80, 0.80)] + [B(2.20, 0.10, 0.08, 0, 1.74, z, 2, r=0.02) for z in (-0.80, 0.80)] + [B(0.06, 0.09, 1.96, x, 1.83, 0, 2, r=0.015) for x in np.linspace(-0.92, 0.92, 7)]
    for i in range(18): x, z = R_.uniform(-0.95, 0.95), R_.uniform(-0.85, 0.85); ms.append(Sp(0.16, 0.07, 0.14, x, 1.93, z, 0, mixc(hexc("#4E9258"), hexc("#8CCB6E"), np.array([R_.uniform()]))[0], 8, 5)); ms += (blossom(x, 1.985, z, 0.07, hexc(("#C9A2F5", "#F5B8E0", "#FFFFFF")[i % 3])) if i % 2 == 0 else [Sp(0.035, 0.10, 0.035, x, 1.76, z, 0, hexc("#B58CEB"), 8, 6)])
    return ms


def totem():
    ms = [Cy(0.17, 0.15, 0.10, zone=0, c=STONE)]; y = 0.10
    for z_, h, r in ((1, 0.30, 0.15), (3, 0.26, 0.16), (2, 0.28, 0.15)): ms += [Cy(r, r * 0.94, h, 0, y, 0, z_, seg=16, b=0.03)] + [Sp(0.026, 0.032, 0.014, sx * 0.055, y + h * 0.60, r * 0.95, 0, hexc("#4A3036"), 8, 5) for sx in (-1, 1)] + [Tu([(-0.05, y + h * 0.36, r * 0.98), (0, y + h * 0.29, r * 1.02), (0.05, y + h * 0.36, r * 0.98)], 0.010, 0, hexc("#4A3036"), 5, n=7)]; y += h
    return ms + [Ex([(0, -0.05), (0.26, 0.02), (0.22, 0.12), (0, 0.06)], 0.03, sx * 0.0, 0.72, 0, 3, bevel=0.006, M=(Ry(0) if sx > 0 else Ry(180)) @ T(0.12, 0, 0)) for sx in (-1, 1)] + [St(0.13, 0, y + 0.10, 0, 3, None, 0.06, glow=0.6)]


def bassin():
    ms = [La([(0, 0), (0.72, 0), (0, 0.004)], 0, 0.055, 0, 0, hexc("#8FD6EA"), seg=26, rz=0.78)]
    for i in range(15): a = 2 * PI * i / 15; ms.append(Sp(R_.uniform(0.12, 0.17), R_.uniform(0.07, 0.11), R_.uniform(0.10, 0.14), np.cos(a) * 0.76, 0.045, np.sin(a) * 0.60, 0, np.clip(STONE * R_.uniform(0.86, 1.08), 0, 1), 9, 6))
    for x, z, r in ((-0.25, 0.10, 0.13), (0.20, -0.18, 0.11), (0.05, 0.28, 0.09)): ms.append(La([(0, 0), (r, 0), (r, 0.006), (0, 0.010)], x, 0.062, z, 0, hexc("#6FB36B"), seg=14))
    return ms + blossom(-0.22, 0.095, 0.10, 0.075, hexc("#FFB3D0")) + [Tu([(x, 0.05, z), (x + 0.02, h, z)], 0.008, 0, LEAF, 4, n=2) for x, z, h in ((0.52, 0.22, 0.42), (0.56, 0.16, 0.34), (0.48, 0.26, 0.36))] + [Tu([(0.54, 0.42, 0.22), (0.545, 0.52, 0.22)], 0.020, 0, hexc("#8A5A3E"), 7, n=2)]


def rocher_moussu():
    m = sdf_mesh(lambda p: smin(sd_ellipsoid(p, (0, 0.20, 0), (0.42, 0.30, 0.34)), sd_ellipsoid(p, (0.28, 0.12, 0.10), (0.24, 0.19, 0.22)), 0.10), (-0.6, -0.05, -0.5), (0.6, 0.6, 0.5), 0.045, 420, "objet", STONE, project=2)
    m.c[:, :3] = np.where((m.n[:, 1:2] > 0.62), hexc("#8CBF66"), STONE * 0.98); m.v[:, 1] = np.maximum(m.v[:, 1], 0); return [z2(m)] + blossom(0.10, 0.51, 0.06, 0.05, hexc("#FFFFFF")) + blossom(-0.12, 0.49, 0.10, 0.045, hexc("#FFD98A"))


def pancarte():
    return [B(0.07, 0.72, 0.07, 0, 0, 0, 2, r=0.014), B(0.74, 0.38, 0.05, 0, 0.46, 0.05, 2, r=0.03, seg=2), B(0.65, 0.29, 0.02, 0, 0.505, 0.075, 3, r=0.01), St(0.07, 0, 0.90, 0.05, 1, None, 0.03)]


def cloture_blanche():
    return [B(1.02, 0.045, 0.03, 0, y, -0.02, 2, r=0.008) for y in (0.14, 0.36)] + [Ex([(-0.045, 0), (0.045, 0), (0.045, 0.46), (0, 0.54), (-0.045, 0.46)], 0.03, x, 0, 0.005, 2, bevel=0.006) for x in np.linspace(-0.43, 0.43, 6)]


def cloture_bambou():
    ms = [Tu([(x, 0, 0), (x, 0.52 + 0.03 * (i % 2), 0)], 0.026, 2, seg=8, n=2) for i, x in enumerate(np.linspace(-0.47, 0.47, 14))]; return ms + [Tu([(-0.51, y, 0.03), (0.51, y, 0.03)], 0.018, 2, seg=7, n=2) for y in (0.15, 0.40)] + [Tu([(x, y - 0.03, 0.05), (x, y + 0.03, 0.05)], 0.010, 1, n=2) for x in (-0.36, 0, 0.36) for y in (0.15, 0.40)]


def muret():
    ms = []
    for k in range(3):
        xs = np.linspace(-0.50, 0.50, 4 + k % 2 + 1); 
        for a, b in zip(xs[:-1], xs[1:]): ms.append(B(b - a - 0.012, 0.125, 0.24, (a + b) / 2, k * 0.125, 0, 0, np.clip(STONE * R_.uniform(0.86, 1.08), 0, 1), r=0.028))
    return ms + [Sp(0.13, 0.03, 0.10, x, 0.375, 0.02, 0, hexc("#8CBF66"), 8, 4) for x in (-0.28, 0.12, 0.36)]


def haie():
    ms = [B(1.02, 0.50, 0.34, 0, 0.0, 0, 0, hexc("#5B9E5E"), r=0.13, seg=3)]
    for i in range(34): x, y, z = R_.uniform(-0.46, 0.46), R_.uniform(0.10, 0.50), R_.choice([-1, 1]) * R_.uniform(0.13, 0.17); y = 0.50 if i % 3 == 0 else y; z = R_.uniform(-0.12, 0.12) if i % 3 == 0 else z; ms.append(Sp(0.075, 0.055, 0.06, x, y, z, 0, mixc(hexc("#4E9258"), hexc("#93CF74"), np.array([R_.uniform()]))[0], 7, 5))
    for i in range(7): ms += blossom(R_.uniform(-0.42, 0.42), 0.555, R_.uniform(-0.10, 0.10), 0.045, WHITE if i % 2 else hexc("#FFC2D4"))
    return ms


def cloture_fleurie():
    ms = [Tu([(x, 0, 0), (x, 0.54, 0)], 0.030, 2, seg=8, n=2) for x in (-0.49, 0, 0.49)] + [Tu([(-0.51, 0.44, 0), (0.51, 0.44, 0)], 0.022, 2, seg=7, n=2), Tu([(-0.51, 0.20, 0), (0.51, 0.20, 0)], 0.022, 2, seg=7, n=2)]
    for i, x in enumerate(np.linspace(-0.42, 0.42, 9)): y = 0.44 + 0.03 * np.sin(i * 2); ms.append(Sp(0.075, 0.060, 0.07, x, y, 0.0, 0, mixc(hexc("#4E9258"), hexc("#86C46C"), np.array([R_.uniform()]))[0], 8, 5)); ms += blossom(x, y + 0.03, 0.055, 0.045, hexc(("#FF8FA6", "#FFFFFF", "#FFD98A", "#C9A2F5")[i % 4]), Rx(65))
    return ms


def portillon():
    ms = [B(0.12, 0.80, 0.12, sx * 0.62, 0, 0, 2, r=0.02) for sx in (-1, 1)] + [Sp(0.075, 0.055, 0.075, sx * 0.62, 0.83, 0, 3) for sx in (-1, 1)]
    return ms + [Tu([(-0.62, 1.05, 0), (-0.45, 1.42, 0), (0, 1.56, 0), (0.45, 1.42, 0), (0.62, 1.05, 0)], 0.030, 2, seg=7, n=19)] + [Tu([(sx * 0.62, 0.78, 0), (sx * 0.62, 1.08, 0)], 0.030, 2, n=2) for sx in (-1, 1)] + [St(0.12, 0, 1.56, 0, 3, None, 0.05, glow=0.5)]


def toboggan():
    ms = [B(0.46, 0.05, 0.46, 0, 0.86, -0.62, 2, r=0.014)] + [Tu([(sx * 0.21, 0, -0.42 - 0.42 * k), (sx * 0.21, 0.88, -0.42 - 0.40 * k)], 0.026, 2, n=2) for sx in (-1, 1) for k in (0, 1)] + [Tu([(-0.21, 0.16 + k * 0.17, -0.84), (0.21, 0.16 + k * 0.17, -0.84)], 0.018, 3, n=2) for k in range(5)]
    P = [(0, 0.88, -0.42), (0, 0.72, -0.15), (0, 0.38, 0.28), (0, 0.14, 0.62), (0, 0.12, 0.88)]; C = bezier(P, 14)
    V = [(x * 0.19, y + (0.0 if abs(x) < 0.9 else 0.075), z) for _, y, z in C for x in (-1.0, -0.88, 0, 0.88, 1.0)]; m = Mesh(V, grid_faces(14, 5)); m.recompute_normals(); 
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(v_(0.02)); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; ms += [z2(m, 1), z2(b, 1)]
    return ms + [Tu([(sx * 0.20, y + 0.08, z) for _, y, z in C], 0.016, 3, seg=6) for sx in (-1, 1)] + [Tu([(sx * 0.21, 0.88, -0.84), (sx * 0.21, 1.18, -0.80), (sx * 0.21, 1.18, -0.46), (sx * 0.21, 0.90, -0.42)], 0.018, 3, n=12) for sx in (-1, 1)]


def bac_sable():
    ms = [B(1.30, 0.16, 0.12, 0, 0, sz * 0.59, 2, r=0.025, seg=2) for sz in (-1, 1)] + [B(0.12, 0.16, 1.30, sx * 0.59, 0, 0, 2, r=0.025, seg=2) for sx in (-1, 1)] + [B(1.10, 0.10, 1.10, 0, 0, 0, 0, hexc("#F3DDB0"), r=0.02)]
    for x, z in ((-0.20, -0.15), (0.02, -0.28), (-0.38, -0.30)): ms.append(La([(0.12, 0), (0.10, 0.13), (0.10, 0.15), (0, 0.15)], x, 0.09, z, 0, hexc("#E9CB92"), 12))
    return ms + [La([(0, 0), (0.07, 0), (0.095, 0.13), (0.080, 0.13), (0, 0.02)], 0.30, 0.10, 0.22, 1, seg=14), Tu([(0.30 + np.cos(a) * 0.09, 0.23 + np.sin(a) * 0.09, 0.22) for a in np.linspace(0, PI, 9)], 0.007, 3, seg=5), Tu([(0.02, 0.11, 0.30), (0.02, 0.16, 0.12)], 0.010, 3, n=2), Sp(0.045, 0.008, 0.06, 0.02, 0.105, 0.36, 3)] + [Tu([(-0.36, 0.23, -0.30), (-0.36, 0.42, -0.30)], 0.006, 0, WOOD, n=2), Ex([(0, 0), (0.12, 0.04), (0, 0.08)], 0.006, -0.355, 0.33, -0.30, 1, bevel=0)]


def cerf_volant():
    ms = [Tu([(0, 0, 0), (0.02, 0.30, 0)], 0.022, 0, WOOD, n=2), Tu([(0.02, 0.30, 0), (0.25, 1.2, 0), (0.70, 1.95, 0)], 0.005, 0, CREAM, 4, n=9)]; M = T(0.80, 2.10, 0) @ Rz(-28) @ Rx(12)
    for i, (P, z_) in enumerate((([(0, 0), (0.24, 0.10), (0, 0.38)], 1), ([(0, 0), (0, 0.38), (-0.24, 0.10)], 3), ([(0, 0), (0, -0.34), (0.24, 0.10)], 3), ([(0, 0), (-0.24, 0.10), (0, -0.34)], 1))): ms.append(Ex(P, 0.014, 0, 0, 0, z_, bevel=0, M=M @ T(0, 0, 0)))
    return ms + [Tu([(0.66, 1.80, 0), (0.55, 1.62, 0.05), (0.62, 1.44, -0.03), (0.50, 1.26, 0.03)], 0.007, 0, CREAM, 4, n=10)] + [Ex([(-0.06, -0.03), (0, 0), (-0.06, 0.03), (0.06, 0.03), (0, 0), (0.06, -0.03)][:3] + [(0.06, 0.03), (0.06, -0.03)], 0.01, x, y, 0, 1 if i % 2 else 3, bevel=0) for i, (x, y) in enumerate(((0.57, 1.60), (0.60, 1.44), (0.52, 1.29)))]


def bonhomme_neige():
    w = hexc("#F7FAFF"); return [Sp(0.31, 0.28, 0.31, 0, 0.25, 0, 0, w, 18, 12), Sp(0.23, 0.21, 0.23, 0, 0.64, 0, 0, w, 16, 11), Sp(0.18, 0.17, 0.18, 0, 0.95, 0, 0, w, 16, 11), La([(0.20, 0), (0.21, 0.012), (0.12, 0.02), (0.115, 0.19), (0.12, 0.20), (0, 0.20)], 0, 1.08, 0, 2, seg=16, M=Rz(-6)), La([(0.118, 0.025), (0.125, 0.045), (0.117, 0.065)], 0, 1.08, 0, 3, seg=16, M=Rz(-6)), Tu([(0, 0.95, 0.17), (0, 0.94, 0.32)], [0.026, 0.006], 0, hexc("#FF9A4A"), 7, n=2), Tu([(np.cos(a) * 0.17, 0.80 + 0.01 * np.sin(a * 2), np.sin(a) * 0.17) for a in np.linspace(0, 2 * PI, 17)], 0.036, 1, seg=8, caps=False), B(0.08, 0.24, 0.04, 0.10, 0.56, 0.20, 1, r=0.018, seg=2, M=Rz(8))] + [Sp(0.018, 0.020, 0.012, sx * 0.06, 1.0, 0.165, 0, hexc("#4A3550"), 7, 5) for sx in (-1, 1)] + [Sp(0.018, 0.018, 0.012, 0, y, 0.225, 0, hexc("#4A3550"), 7, 5) for y in (0.60, 0.70)] + [Tu([(sx * 0.20, 0.68, 0), (sx * 0.42, 0.84, 0.04), (sx * 0.50, 0.82, 0.05)], 0.013, 0, WOOD_D, 5, n=7) for sx in (-1, 1)]


def citrouille():
    m = lathe([(0, 0.0), (0.16, 0.01), (0.27, 0.10), (0.29, 0.20), (0.22, 0.33), (0.08, 0.36), (0, 0.33)], 40, color=v_(0.02)); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = 1 - 0.075 * np.abs(np.cos(a * 5)) ** 6; m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); m.smooth_normals_by_position()
    return [z2(m, 1), Tu([(0, 0.33, 0), (0.02, 0.42, 0), (0.08, 0.46, 0)], [0.035, 0.020], 0, hexc("#6E9C4E"), 7, n=7)] + [Ex([(-0.035, 0), (0.035, 0), (0, 0.06)], 0.02, sx * 0.095, 0.20, 0.262, 3, bevel=0, M=Rx(-6) @ Ry(sx * 16), glow=1.0) for sx in (-1, 1)] + [Ex([(-0.11, 0.05), (-0.06, 0.0), (0.06, 0.0), (0.11, 0.05), (0.05, 0.035), (-0.05, 0.035)], 0.02, 0, 0.10, 0.272, 3, bevel=0, glow=1.0)]


def sapin_lumineux():
    ms = [Cy(0.10, 0.09, 0.22, 0, 0, 0, 0, WOOD)]; cs = ("#FF8D78", "#FFD166", "#8CC4F4", "#F79AB5")
    for k, (y, r, h) in enumerate(((0.18, 0.56, 0.52), (0.52, 0.44, 0.46), (0.84, 0.32, 0.40), (1.12, 0.20, 0.34))):
        m = lathe([(r, 0), (r * 0.98, 0.03), (r * 0.42, h * 0.62), (0, h)], 24, color=mixc(hexc("#2E7A62"), hexc("#4FA37C"), np.array([k / 3]))[0]); a = np.arctan2(m.v[:, 0], m.v[:, 2]); q = 1 - 0.10 * np.cos(a * 8) * np.clip(1 - m.v[:, 1] / h, 0, 1); m.v[:, 0] *= q; m.v[:, 2] *= q; m.recompute_normals(); ms.append(z2(m.translate(0, y, 0)))
        for i in range(7 - k): a_ = i * 2 * PI / (7 - k) + k * 0.6; ms.append(Sp(0.034, 0.034, 0.034, np.cos(a_) * r * 0.90, y + 0.035, np.sin(a_) * r * 0.90, 0, hexc(cs[(i + k) % 4]), 8, 6, glow=0.9))
    return ms + [St(0.14, 0, 1.52, 0, 3, None, 0.06, glow=1.0), B(0.26, 0.18, 0.22, 0.42, 0, 0.34, 1, r=0.014, seg=2), B(0.05, 0.185, 0.225, 0.42, 0, 0.34, 3, r=0.006), B(0.20, 0.14, 0.18, 0.18, 0, 0.52, 3, r=0.012, seg=2), B(0.04, 0.145, 0.185, 0.18, 0, 0.52, 1, r=0.005)]


def panier_moisson():
    ms = [La([(0, 0), (0.17, 0), (0.24, 0.17), (0.25, 0.19), (0.22, 0.18), (0.15, 0.03), (0, 0.03)], 0, 0, 0, 2, seg=18), Tu([(np.cos(a) * 0.24, 0.18 + np.sin(a) * 0.24, 0) for a in np.linspace(0, PI, 13)], 0.014, 2, seg=6)]
    ms += [Sp(0.085, 0.075, 0.085, -0.09, 0.20, 0.05, 0, hexc("#F08A3C"), 10, 7), Sp(0.065, 0.065, 0.065, 0.08, 0.20, 0.07, 0, hexc("#E8566A"), 10, 7), Sp(0.062, 0.062, 0.062, 0.05, 0.21, -0.08, 0, hexc("#9CCB5A"), 10, 7)]
    return ms + [Tu([(x, 0.16, -0.05), (x * 1.6, 0.44, -0.10)], 0.006, 0, hexc("#D9A94A"), 4, n=2) for x in (-0.10, -0.05, 0.0)] + [Sp(0.018, 0.055, 0.018, x * 1.7, 0.48, -0.11, 0, hexc("#E9C15A"), 7, 5) for x in (-0.10, -0.05, 0.0)]


def oeuf_fleuri():
    m = lathe([(0, 0), (0.12, 0.01), (0.25, 0.14), (0.28, 0.28), (0.23, 0.46), (0.11, 0.60), (0, 0.635)], 24, color=v_(0.01)); band = (np.abs(m.v[:, 1] - 0.30) < 0.075); m = z2(m, 1); m.uv2[band, 0] = 3; m.translate(0, 0.05, 0); ms = [m, Tu([(np.cos(a) * 0.24, 0.05, np.sin(a) * 0.24) for a in np.linspace(0, 2 * PI, 17)], 0.055, 0, hexc("#7FB86A"), 7, caps=False)]
    for i in range(8): a = i * PI / 4; ms += blossom(np.cos(a) * 0.29, 0.09, np.sin(a) * 0.29, 0.05, hexc(("#FFFFFF", "#FFD98A", "#FF9FB2", "#C9A2F5")[i % 4]), Rx(50 * np.sin(a)) @ Rz(-50 * np.cos(a)))
    return ms + [St(0.05, np.sin(a) * 0.282, 0.36, np.cos(a) * 0.282, 2, None, 0.012, Ry(np.degrees(a))) for a in np.linspace(0, 2 * PI, 7)[:-1]]


def barbecue():
    return [Tu([(np.cos(a) * 0.26, 0, np.sin(a) * 0.26), (np.cos(a) * 0.14, 0.40, np.sin(a) * 0.14)], 0.016, 0, METAL, n=2) for a in (0.5, 2.6, 4.7)] + [La([(0, 0.34), (0.16, 0.36), (0.27, 0.46), (0.28, 0.54), (0.25, 0.54), (0.24, 0.48), (0, 0.44)], 0, 0, 0, 1, seg=20), La([(0, 0), (0.24, 0), (0, 0.004)], 0, 0.50, 0, 0, hexc("#FF9A4A"), seg=18, glow=0.8)] + [Tu([(x, 0.545, -np.sqrt(max(0.0, 0.0625 - x * x))), (x, 0.545, np.sqrt(max(0.0, 0.0625 - x * x)))], 0.006, 0, METAL, 4, n=2) for x in np.linspace(-0.20, 0.20, 7)] + [Tu([(-0.10, 0.57, 0.07), (0.12, 0.57, 0.05)], 0.024, 0, hexc("#C8553D"), 7, n=2), Tu([(-0.10, 0.57, -0.02), (0.11, 0.57, -0.04)], 0.024, 0, hexc("#D9724F"), 7, n=2), Tu([(0.27, 0.50, 0), (0.42, 0.50, 0)], 0.014, 2, n=2)]


def four_pierre():
    ms = [B(1.0, 0.36, 0.86, 0, 0, 0, 0, STONE, r=0.05, seg=2), B(1.08, 0.06, 0.94, 0, 0.35, 0, 2, r=0.02, seg=2)]; m = ellipsoid((0.46, 0.44, 0.40), (0, 0.40, -0.02), 22, 12, color=v_(0.02)); m.v[:, 1] = np.maximum(m.v[:, 1], 0.40); m.recompute_normals(); ms.append(z2(m, 1))
    ms += [Ex(arch_poly(0.34, 0.27), 0.12, 0, 0.41, 0.33, 0, hexc("#3A2E3E"), 0.004), Ex(arch_poly(0.22, 0.16), 0.125, 0, 0.42, 0.332, 0, hexc("#FF9A4A"), 0.003, glow=1.0)] + [B(0.075, 0.09, 0.10, np.cos(a) * 0.21, 0.54 + np.sin(a) * 0.15, 0.37, 0, np.clip(STONE * R_.uniform(0.88, 1.06), 0, 1), r=0.016, M=Rz(np.degrees(a) - 90)) for a in np.linspace(0, PI, 7)]
    return ms + [Cy(0.085, 0.075, 0.30, 0.14, 0.76, -0.12, 1), Cy(0.10, 0.10, 0.04, 0.14, 1.04, -0.12, 3), Sp(0.10, 0.05, 0.10, -0.36, 0.435, 0.32, 0, hexc("#E0A85A"))]


def etal():
    ms = [B(1.40, 0.42, 0.62, 0, 0, 0, 2, r=0.02, seg=2), B(1.46, 0.04, 0.70, 0, 0.42, 0, 2, r=0.014, seg=2)] + [Tu([(sx * 0.68, 0.42, sz * 0.30), (sx * 0.68, 1.42 - 0.10 * (sz > 0), sz * 0.30)], 0.024, 2, n=2) for sx in (-1, 1) for sz in (-1, 1)]
    for i in range(8):
        x = -0.70 + i * 0.20 + 0.0; ms.append(B(0.2005, 0.022, 0.92, 0, 0, 0, 1 if i % 2 else 3, r=0.006, M=T(x, 1.40, 0.02) @ Rx(9))); ms.append(Ex([(-0.10, 0), (0.10, 0), (0.09, -0.06), (0, -0.10), (-0.09, -0.06)], 0.02, x, 1.36, 0.475, 1 if i % 2 else 3, bevel=0.004))
    for x, c in ((-0.45, "#E8566A"), (0.0, "#FFB23F"), (0.45, "#9CCB5A")): ms.append(B(0.36, 0.09, 0.36, x, 0.46, 0.08, 2, r=0.012)); ms += [Sp(0.050, 0.048, 0.050, x - 0.10 + 0.10 * (k % 3), 0.565, 0.0 + 0.10 * (k // 3), 0, hexc(c) * R_.uniform(0.92, 1.0), 8, 6) for k in range(9)]
    return ms


def nappe():
    ms = [B(1.50, 0.014, 1.20, 0, 0, 0, 1, r=0.005)] + [B(0.14, 0.004, 1.18, x, 0.012, 0, 3, r=0.001) for x in np.linspace(-0.60, 0.60, 5)] + [B(1.48, 0.004, 0.14, 0, 0.0135, z, 3, r=0.001) for z in (-0.40, 0, 0.40)]
    return ms + [t.translate(-0.42, 0.016, -0.28) for t in panier_moisson()] + [La([(0, 0), (0.11, 0), (0.12, 0.012), (0, 0.010)], x, 0.018, z, 0, WHITE, 16) for x, z in ((0.32, 0.18), (0.34, -0.26))] + [t.translate(0.0, 0.016, 0.30) for t in gateau()]


def tabouret_souche():
    return [Cy(0.19, 0.175, 0.29, zone=0, c=WOOD, seg=16), La([(0, 0), (0.155, 0), (0, 0.004)], 0, 0.288, 0, 0, WOOD_L, seg=16), La([(0.07, 0), (0.085, 0.003), (0.10, 0)], 0, 0.291, 0, 0, WOOD * 0.95, seg=16), Sp(0.05, 0.03, 0.05, 0.17, 0.06, 0.09, 0, hexc("#8CBF66"), 8, 5), Cy(0.012, 0.010, 0.05, -0.17, 0.05, 0.10, 0, CREAM, 8), La([(0.034, 0), (0.028, 0.02), (0, 0.032)], -0.17, 0.095, 0.10, 1, seg=12)]


def table_souche():
    return [Cy(0.34, 0.31, 0.44, zone=0, c=WOOD, seg=20), La([(0, 0), (0.29, 0), (0, 0.004)], 0, 0.438, 0, 0, WOOD_L, seg=20)] + [La([(r - 0.012, 0), (r, 0.003), (r + 0.012, 0)], 0, 0.441, 0, 0, WOOD, seg=20) for r in (0.09, 0.17, 0.24)] + [Sp(0.08, 0.035, 0.07, np.cos(a) * 0.32, 0.05, np.sin(a) * 0.32, 0, hexc("#8CBF66"), 8, 5) for a in (0.5, 2.8, 4.6)]


def barque_fleurie():
    from decors import boat
    ms = boat(); [m.transform(T(0, 0.30, 0) @ S(0.62)) for m in ms]; ms = [m for m in ms]; 
    for i in range(12): z = -0.80 + i * 0.145; x = 0.16 * (1 if i % 2 else -1); ms += foliage(x, 0.24, z, 0.15, 5, up=52); ms += blossom(x, 0.40 + 0.02 * (i % 3), z, 0.070, hexc(("#FF8FA6", "#FFD35C", "#C9A2F5", "#FFFFFF")[i % 4]))
    return ms


# --------------------------------------------------------------------------- catalogue
V1 = [["#E58A72", "#C79A6B", "#FFD35C"], ["#7FA9C9", "#A87B55", "#FFF1D6"], ["#8DB87A", "#E6C9A0", "#FF8D78"], ["#B9A5EE", "#8A6248", "#FFE08A"]]
V2 = [["#FF8D78", "#FBF7F0", "#F0C25A"], ["#7FB9D9", "#FFFFFF", "#8E8AA0"], ["#8CCFB4", "#F7F3EA", "#E58A72"], ["#B9A5EE", "#F5F1FA", "#FFD35C"]]
V3 = [["#FF9FB2", "#D9CFC6", "#FFE3A0"], ["#8CC4F4", "#C6BFCB", "#FFF1C4"], ["#A9D8A0", "#CFC6BA", "#FFD9A0"], ["#C9A2F5", "#B9B3C4", "#FFE08A"]]
VB = [["#BFE3F2", "#FFFFFF", "#F0C25A"], ["#F7C9D4", "#FFFFFF", "#F0C25A"], ["#CDE8C6", "#FBF7F0", "#8E8AA0"], ["#D9CEF5", "#FFFFFF", "#FFD35C"]]
VJ = [["#FF8D78", "#6CC9AD", "#FFD166"], ["#8CC4F4", "#FFB25F", "#FFFFFF"], ["#B98CF2", "#FFD166", "#8CC4F4"], ["#6CC9AD", "#FF8D78", "#FFF1D6"]]

STYLE_DESC = {
    "rustique": "Du bois solide, qui sent encore la forêt.", "scandinave": "Clair et simple comme un matin de neige.", "moderne": "Des lignes nettes, une couleur qui claque.",
    "japonais": "Tout y est calme, même le silence.", "mediterraneen": "On entend presque les cigales.", "tropical": "Il manque juste le bruit des vagues. Ah non, il y est.",
    "fantaisie": "Tombé tout droit d'un rêve, encore tiède.", "luxe": "Il brille même quand personne ne regarde.", "minimaliste": "Rien de trop. Rien qui manque.",
}
PIECE_DESC = {
    "chaise": "On s'y pose cinq minutes, on y reste une heure.", "table": "Assez grande pour un goûter et deux coudes.", "lit": "Les rêves y font la queue.", "canape": "Deux places, trois en se serrant.",
    "commode": "Pour ranger ce qu'on retrouvera plus tard.", "etagere": "Les livres s'y tiennent chaud.", "lampe": "Elle garde un peu de jour pour la nuit.", "tapis": "Doux pour les pieds, et pour les siestes.",
}
STYLE_NIV = {"rustique": 2, "scandinave": 5, "tropical": 7, "mediterraneen": 9, "minimaliste": 10, "japonais": 12, "moderne": 14, "fantaisie": 16, "luxe": 20}
F = lambda **k: k

UNIQUES = {
    # --- cuisine et salle de bain
    "evier": (evier, "Évier", "m", "cuisine", "dedans", 180, {"bois": 3, "minerai": 2}, V2, 6, "L'eau y chante une note de plus que dans la rivière.", F()),
    "cuisiniere": (cuisiniere, "Cuisinière", "f", "cuisine", "dedans", 260, {"minerai": 4, "argile": 2}, V2, 8, "Quatre feux, et toujours une marmite qui s'ennuie.", F(lum=[0, 0.25, 0.45, 0.6, 2.2, "#ffb25f"])),
    "refrigerateur": (refrigerateur, "Réfrigérateur", "m", "cuisine", "dedans", 280, {"minerai": 4, "cristal": 1}, V2, 9, "Il ronronne. Ne le réveille pas.", F()),
    "plan_travail": (plan_travail, "Plan de travail", "m", "cuisine", "dedans", 140, {"bois": 4, "caillou": 3}, V2, 6, "Pour couper, pétrir et laisser traîner des miettes.", F(surface=0.505)),
    "baignoire": (baignoire, "Baignoire-nuage", "f", "bain", "dedans", 340, {"argile": 6, "minerai": 2}, VB, 11, "Le canard est fourni. Il a son petit caractère.", F()),
    "lavabo": (lavabo, "Lavabo", "m", "bain", "dedans", 170, {"argile": 4, "minerai": 1}, VB, 8, "Son miroir ne montre que les bonnes mines.", F()),
    "toilettes": (toilettes, "Toilettes", "f", "bain", "dedans", 160, {"argile": 5}, VB, 8, "Le petit coin le plus tranquille de l'île.", F(assise=[[0, 0.06, 0, 0.03]])),
    "porte_serviettes": (porte_serviettes, "Porte-serviettes", "m", "bain", "dedans", 80, {"bois": 2, "fibre": 3}, VB, 7, "Une serviette pour toi, une pour les invités.", F()),
    # --- bureau, salon
    "bureau": (bureau, "Bureau", "m", "table", "dedans", 230, {"bois": 6, "minerai": 1}, V1, 6, "Il y a déjà une lettre commencée.", F(lum=[-0.36 * -1, 0.75, -0.08, 0.7, 2.4, "#ffe2a0"])),
    "globe": (globe, "Globe", "m", "deco", "partout", 90, {"argile": 3, "bois": 1}, V1, 7, "Ton île n'y est pas encore. Prends un crayon.", F(petit=True)),
    "machine_ecrire": (machine_ecrire, "Machine à écrire", "f", "deco", "partout", 120, {"minerai": 2}, V2, 10, "La touche « rêve » est un peu usée.", F(petit=True)),
    "pile_livres": (pile_livres, "Pile de livres", "f", "deco", "partout", 40, {"fibre": 3}, V1, 2, "Celui du milieu est le meilleur. Évidemment.", F(petit=True)),
    "chevalet": (chevalet, "Chevalet", "m", "deco", "partout", 130, {"bois": 3, "fibre": 2}, V1, 8, "Un coucher de soleil pas tout à fait sec.", F()),
    "cheminee": (cheminee, "Cheminée", "f", "deco", "dedans", 380, {"caillou": 12, "argile": 3}, V1, 9, "Elle raconte des histoires, mais tout bas.", F(lum=[0, 0.35, 0.45, 1.5, 4.2, "#ff9d4d"], flamme=[0, 0.17, 0.19, 0.45], jour=0.8)),
    "piano": (piano, "Piano droit", "m", "deco", "dedans", 520, {"bois": 10, "minerai": 2}, V1, 13, "Même les fausses notes y sont jolies.", F(action="musique", lum=[0.42, 1.0, 0, 0.5, 2.0, "#ffe08a"])),
    "gramophone": (gramophone, "Gramophone", "m", "deco", "partout", 210, {"minerai": 3, "bois": 1}, V1, 9, "Il connaît toutes les chansons, et surtout les vieilles.", F(petit=True, action="musique")),
    "aquarium": (aquarium, "Aquarium", "m", "deco", "dedans", 320, {"cristal": 2, "caillou": 4}, V1, 11, "Trois poissons, trois avis différents.", F(lum=[0, 0.65, 0.3, 0.6, 2.2, "#9fe0f0"])),
    "bibliotheque_haute": (bibliotheque_haute, "Grande bibliothèque", "f", "rangement", "dedans", 300, {"bois": 10}, V1, 7, "Il faut une chaise pour l'étage des secrets.", F()),
    "horloge_pied": (horloge_pied, "Horloge comtoise", "f", "deco", "dedans", 260, {"bois": 6, "minerai": 2}, V1, 12, "Elle a toujours une minute d'avance. Par politesse.", F()),
    "coffre": (coffre, "Coffre", "m", "rangement", "partout", 150, {"bois": 5, "caillou": 4}, V1, 3, "On y range la réserve de la maison.", F(action="reserve")),
    "pouf": (pouf, "Pouf", "m", "assise", "partout", 60, {"fibre": 5}, V1, 3, "Il fait « pouf ». C'est son métier.", F(assise=[[0, 0, 0, 0.0]], rond=True)),
    "fauteuil_nuage": (fauteuil_nuage, "Fauteuil-nuage", "m", "assise", "partout", 280, {"fibre": 8, "poussiere_etoile": 1}, V2, 15, "On s'y enfonce jusqu'à lundi prochain.", F(assise=[[0, 0.06, 0, 0.055]])),
    "paravent": (paravent, "Paravent", "m", "deco", "dedans", 170, {"bois": 4, "fibre": 4}, V1, 10, "Pour couper une pièce en deux secrets.", F()),
    "miroir_pied": (miroir_pied, "Miroir sur pied", "m", "deco", "dedans", 180, {"bois": 3, "cristal": 1}, V1, 9, "Il te trouve très bien comme ça.", F()),
    # --- plantes et petites choses
    "monstera": (monstera, "Grande plante", "f", "nature", "partout", 90, {"fibre": 3, "argile": 2}, V1, 3, "Elle pousse un peu quand tu lui parles.", F(rond=True)),
    "cactus": (cactus, "Petit cactus", "m", "nature", "partout", 45, {"argile": 1, "fibre": 1}, V1, 4, "Pas très câlin, mais très fidèle.", F(petit=True)),
    "bonsai": (bonsai, "Arbre miniature", "m", "nature", "partout", 110, {"argile": 2, "bois": 1}, V1, 11, "Une forêt pour les fourmis pressées.", F(petit=True)),
    "bouquet": (bouquet, "Bouquet du jardin", "m", "nature", "partout", 55, {"tulipe": 1, "cosmos": 1, "marguerite": 1}, V1, 2, "Cinq fleurs qui s'entendent bien.", F(petit=True)),
    "terrarium": (terrarium, "Terrarium", "m", "nature", "partout", 130, {"cristal": 1, "champignon": 1}, V1, 10, "Une île sur ton île.", F(petit=True)),
    "lanterne_papier": (lanterne_papier, "Lanterne de papier", "f", "lumiere", "partout", 70, {"fibre": 3, "bois": 1}, V1, 5, "Sa lumière marche sur la pointe des pieds.", F(petit=True, lum=[0, 0.14, 0, 0.9, 3.0, "#ffe0a8"])),
    "bougies": (bougies, "Bougies", "f", "lumiere", "partout", 50, {"fibre": 1, "argile": 1}, V1, 4, "Trois sœurs, jamais de la même taille.", F(petit=True, lum=[0, 0.2, 0, 0.7, 2.6, "#ffc873"])),
    "lampe_lune": (lampe_lune, "Lampe-lune", "f", "lumiere", "partout", 160, {"poussiere_etoile": 1, "argile": 1}, [["#FFF3CF", "#C79A6B", "#FFD35C"], ["#FFE0E6", "#A87B55", "#FFD35C"], ["#DDEBFF", "#8E8AA0", "#FFD35C"], ["#E9DCFF", "#6B4A3A", "#FFD35C"]], 12, "Une pleine lune rien que pour ta table de nuit.", F(petit=True, lum=[0, 0.14, 0, 1.0, 3.2, "#fff0c2"])),
    "peluche": (peluche, "Peluche renard", "f", "deco", "partout", 85, {"fibre": 5}, [["#F0935A", "#C79A6B", "#FFD35C"], ["#B9A5EE", "#C79A6B", "#FFE08A"], ["#8CC4F4", "#C79A6B", "#FFF1D6"], ["#F79AB5", "#C79A6B", "#FFE08A"]], 5, "Aubin jure que ce n'est pas lui.", F(petit=True)),
    "cheval_bascule": (cheval_bascule, "Cheval à bascule", "m", "deco", "partout", 140, {"bois": 5}, V1, 7, "Il a fait trois fois le tour du salon.", F()),
    "boite_musique": (boite_musique, "Boîte à musique", "f", "deco", "partout", 180, {"minerai": 1, "bois": 1, "poussiere_etoile": 1}, V1, 9, "Elle joue l'air que l'île chantait en naissant.", F(petit=True, action="musique")),
    "gateau": (gateau, "Gâteau étoilé", "m", "deco", "partout", 95, {"fraise": 2, "ble": 2}, V2, 10, "Trop joli pour être mangé. Enfin, presque.", F(petit=True)),
    "corbeille_fruits": (corbeille_fruits, "Corbeille de fruits", "f", "deco", "partout", 60, {"pomme": 2, "branche": 2}, V1, 3, "Prends-en un, elle se remplit toute seule.", F(petit=True)),
    "service_the": (service_the, "Service à thé", "m", "deco", "partout", 100, {"argile": 4}, V2, 8, "Deux tasses. À toi de trouver la deuxième personne.", F(petit=True)),
    # --- murs
    "tableau_mer": (tableau_mer, "Tableau marin", "m", "mur", "mur", 90, {"bois": 2, "fibre": 2}, V1, 4, "Le petit bateau avance quand on ne regarde pas.", F()),
    "tableau_montagne": (tableau_montagne, "Tableau des cimes", "m", "mur", "mur", 90, {"bois": 2, "fibre": 2}, V1, 6, "Il y fait frais.", F()),
    "tableau_ciel": (tableau_ciel, "Hublot de nuit", "m", "mur", "mur", 130, {"bois": 2, "poussiere_etoile": 1}, V1, 11, "Une fenêtre où il est toujours minuit.", F(lum=[0, 0, 0.2, 0.4, 1.8, "#fff0c2"])),
    "horloge_murale": (horloge_murale, "Horloge murale", "f", "mur", "mur", 80, {"bois": 1, "minerai": 1}, V1, 6, "Tic. Tac. Elle n'en sait pas plus.", F()),
    "guirlande": (guirlande, "Guirlande de fanions", "f", "mur", "mur", 50, {"fibre": 4}, V1, 3, "Pour fêter le fait qu'on est mardi.", F()),
    "miroir_soleil": (miroir_soleil, "Miroir-soleil", "m", "mur", "mur", 150, {"cristal": 1, "minerai": 1}, V1, 10, "Il se lève à la même heure que toi.", F()),
    "etagere_murale": (etagere_murale, "Étagère murale", "f", "mur", "mur", 90, {"bois": 3}, V1, 4, "Quatre livres, une plante et une bonne étoile.", F()),
    "couronne_fleurs": (couronne_fleurs, "Couronne de fleurs", "f", "mur", "mur", 70, {"marguerite": 2, "cosmos": 2, "fibre": 1}, V1, 3, "Les abeilles la confondent avec le jardin.", F()),
    # --- exterieur : mobilier
    "etabli": (etabli, "Établi", "m", "mobilier", "partout", 200, {"branche": 8, "caillou": 4}, V1, 2, "Un marteau, une idée, et hop.", F(action="etabli")),
    "table_pique_nique": (table_pique_nique, "Table de pique-nique", "f", "mobilier", "dehors", 180, {"bois": 7}, V1, 4, "Les fourmis ont déjà réservé.", F(assise=[[-0.32, 0.56, 180, 0.03], [0.32, 0.56, 180, 0.03], [-0.32, -0.56, 0, 0.03], [0.32, -0.56, 0, 0.03]])),
    "chaise_longue": (chaise_longue, "Chaise longue", "f", "mobilier", "dehors", 130, {"bois": 3, "fibre": 4}, V1, 6, "Pour regarder les nuages dans le bon sens.", F(assise=[[0, 0.10, 0, -0.02]])),
    "parasol": (parasol, "Parasol", "m", "mobilier", "dehors", 120, {"bois": 2, "fibre": 6}, VJ, 6, "Il tourne le dos au soleil, mais sans méchanceté.", F(rond=True, rayon=0.2)),
    "hamac": (hamac, "Hamac", "m", "mobilier", "dehors", 220, {"bois": 4, "fibre": 8}, V1, 8, "Une sieste attachée à deux bouts de bois.", F(assise=[[0, 0, 0, 0.03]])),
    "balancoire": (balancoire, "Balancelle", "f", "jeux", "dehors", 260, {"bois": 9, "fibre": 4}, V1, 9, "Elle grince en do majeur.", F(assise=[[-0.22, 0.0, 0, 0.035], [0.22, 0.0, 0, 0.035]])),
    "tabouret_souche": (tabouret_souche, "Souche-tabouret", "f", "mobilier", "dehors", 40, {"bois": 2}, V1, 2, "Un champignon y habite. Demande-lui avant.", F(assise=[[0, 0, 0, 0.03]], rond=True)),
    "table_souche": (table_souche, "Souche-table", "f", "mobilier", "dehors", 70, {"bois": 4}, V1, 2, "On peut y compter son âge.", F(rond=True, surface=0.442)),
    # --- exterieur : lumieres
    "lanterne_sol": (lanterne_sol, "Lanterne de jardin", "f", "lumiere", "partout", 80, {"argile": 2, "bois": 1}, V1, 4, "Elle montre le chemin aux escargots.", F(rond=True, lum=[0, 0.2, 0, 1.1, 4.2, "#ffe0a0"])),
    "lampions": (lampions, "Fil de lampions", "m", "lumiere", "dehors", 170, {"bois": 2, "fibre": 6}, VJ, 8, "La fête n'est jamais loin.", F(lum=[0, 1.2, 0, 1.4, 5.0, "#ffd9a0"])),
    "brasero": (brasero, "Brasero", "m", "lumiere", "dehors", 150, {"minerai": 3, "bois": 2}, [["#8E8AA0", "#5B5870", "#FFD35C"], ["#C9744F", "#8A5A46", "#FFD35C"]], 7, "Un petit soleil qui sent le bois.", F(rond=True, lum=[0, 0.6, 0, 1.6, 5.2, "#ff9d4d"], flamme=[0, 0.36, 0, 0.75], jour=0.35)),
    "borne_etoile": (borne_etoile, "Borne-étoile", "f", "lumiere", "dehors", 140, {"caillou": 4, "poussiere_etoile": 1}, V3, 10, "Une étoile filante qui a trouvé un travail.", F(rond=True, lum=[0, 0.72, 0, 1.3, 4.8, "#ffe6a0"])),
    # --- exterieur : decors
    "fontaine": (fontaine, "Fontaine", "f", "deco", "dehors", 900, {"caillou": 20, "argile": 8, "cristal": 2}, V3, 15, "Fais un vœu. Elle est très discrète.", F(rond=True, son="riviere", action="boire", lum=[0, 1.2, 0, 0.8, 4.0, "#cfeaff"])),
    "puits": (puits, "Puits", "m", "deco", "dehors", 420, {"caillou": 14, "bois": 4}, V3, 9, "On remplit l'arrosoir, et parfois on entend l'écho.", F(rond=True, action="eau")),
    "statue_etoile": (lambda: statue("etoile"), "Statue de l'étoile", "f", "deco", "dehors", 380, {"caillou": 10, "poussiere_etoile": 2}, V3, 13, "Elle a posé trois jours sans bouger. Bravo.", F(rond=True, lum=[0, 0.95, 0.2, 0.6, 3.4, "#ffe6a0"])),
    "statue_lune": (lambda: statue("lune"), "Statue de la lune", "f", "deco", "dehors", 380, {"caillou": 10, "poussiere_etoile": 2}, V3, 13, "Toujours en croissant. Elle surveille sa ligne.", F(rond=True, lum=[0, 0.95, 0.2, 0.6, 3.4, "#fff0d0"])),
    "arche_fleurie": (arche_fleurie, "Arche fleurie", "f", "deco", "dehors", 260, {"bois": 4, "cosmos": 4, "fibre": 4}, V1, 7, "On se sent un peu important en passant dessous.", F(arche=0.62)),
    "jardiniere": (jardiniere, "Jardinière", "f", "nature", "partout", 85, {"bois": 3, "marguerite": 2}, V1, 3, "Un jardin qui tient sur un rebord.", F()),
    "pot_fleurs": (lambda: pot_fleurs(["#FF8FA6", "#FFC2D4", "#FFFFFF"]), "Pot de fleurs roses", "m", "nature", "partout", 60, {"argile": 2, "cosmos": 1}, V1, 2, "Il rosit quand on le complimente.", F(rond=True)),
    "pot_soleil": (lambda: pot_fleurs(["#FFD35C", "#FFB23F", "#FFF1B0"]), "Pot de soleils", "m", "nature", "partout", 60, {"argile": 2, "marguerite": 1}, V1, 4, "Il a toujours l'air de midi.", F(rond=True)),
    "nichoir": (nichoir, "Nichoir", "m", "deco", "dehors", 95, {"bois": 4}, V1, 5, "Le locataire paie en chansons.", F(rond=True, rayon=0.12)),
    "epouvantail": (epouvantail, "Épouvantail", "m", "deco", "dehors", 110, {"bois": 2, "fibre": 5}, V1, 5, "Il n'épouvante personne, et il en est ravi.", F(rond=True, rayon=0.18)),
    "brouette": (brouette, "Brouette fleurie", "f", "deco", "dehors", 150, {"bois": 4, "minerai": 1, "tulipe": 2}, V1, 7, "Elle promène ses fleurs à une roue.", F()),
    "tonneau": (tonneau, "Tonneau", "m", "deco", "partout", 75, {"bois": 4}, V1, 4, "Vide. Mais avec dignité.", F(rond=True, surface=0.51)),
    "moulin": (moulin, "Petit moulin", "m", "deco", "dehors", 640, {"bois": 12, "caillou": 8, "fibre": 6}, V3, 14, "Il moud le vent et rend la farine des nuages.", F(rond=True, tourne=["ailes_moulin", 0, 1.22, 0.50])),
    "pergola": (pergola, "Pergola", "f", "deco", "dehors", 520, {"bois": 14, "fibre": 6}, V1, 12, "L'ombre y sent la glycine.", F(piliers=[[0.95, 0.80], [-0.95, 0.80], [0.95, -0.80], [-0.95, -0.80]])),
    "totem": (totem, "Totem rieur", "m", "deco", "dehors", 290, {"bois": 8}, VJ, 11, "Trois têtes, une seule bonne humeur.", F(rond=True, rayon=0.2, lum=[0, 1.15, 0.2, 0.5, 3.0, "#ffe6a0"])),
    "bassin": (bassin, "Bassin aux nénuphars", "m", "nature", "dehors", 340, {"caillou": 12, "argile": 3}, V3, 10, "Une grenouille passe le lundi.", F(rond=True)),
    "rocher_moussu": (rocher_moussu, "Rocher moussu", "m", "nature", "dehors", 60, {"caillou": 6}, V3, 5, "Il ne bouge pas. Il réfléchit.", F(rond=True)),
    "pancarte": (pancarte, "Pancarte", "f", "deco", "dehors", 60, {"bois": 2}, V1, 3, "Écris-y ce que tu veux. Elle ne juge pas.", F(action="pancarte")),
    "barque_fleurie": (barque_fleurie, "Barque fleurie", "f", "nature", "dehors", 240, {"bois": 6, "tulipe": 2, "jacinthe": 2}, V1, 11, "Elle navigue dans l'herbe, très lentement.", F()),
    # --- clotures
    "cloture_blanche": (cloture_blanche, "Barrière blanche", "f", "cloture", "dehors", 25, {"branche": 3}, [["#E58A72", "#FFFFFF", "#FFD35C"], ["#E58A72", "#FFD9E2", "#FFD35C"], ["#E58A72", "#CFE6FA", "#FFD35C"], ["#E58A72", "#D8B48C", "#FFD35C"]], 4, "Elle trace une limite, mais gentiment.", F(rang=1.0)),
    "cloture_bambou": (cloture_bambou, "Palissade de bambou", "f", "cloture", "dehors", 30, {"branche": 4}, [["#6B4A3A", "#C9C46C", "#FFD35C"], ["#6B4A3A", "#D9B36C", "#FFD35C"], ["#6B4A3A", "#8FB35F", "#FFD35C"]], 8, "Le vent y joue de la flûte.", F(rang=1.0)),
    "muret": (muret, "Muret de pierre", "m", "cloture", "dehors", 35, {"caillou": 4}, V3, 6, "Les lézards y prennent le soleil.", F(rang=1.0)),
    "haie": (haie, "Haie fleurie", "f", "cloture", "dehors", 40, {"fibre": 4}, V1, 5, "Un mur qui sent bon.", F(rang=1.0)),
    "cloture_fleurie": (cloture_fleurie, "Clôture fleurie", "f", "cloture", "dehors", 45, {"branche": 3, "marguerite": 1}, V1, 7, "Les papillons s'y arrêtent pour discuter.", F(rang=1.0)),
    "portillon": (portillon, "Portail étoilé", "m", "cloture", "dehors", 120, {"bois": 3, "poussiere_etoile": 1}, V1, 6, "Toujours ouvert. C'est le principe.", F(arche=0.50, lum=[0, 1.56, 0, 0.5, 2.8, "#ffe6a0"])),
    # --- jeux
    "toboggan": (toboggan, "Toboggan", "m", "jeux", "dehors", 260, {"bois": 6, "minerai": 2}, VJ, 10, "Un petit nuage pour descendre plus vite.", F()),
    "bac_sable": (bac_sable, "Bac à sable", "m", "jeux", "dehors", 120, {"bois": 4, "argile": 2}, VJ, 6, "Trois châteaux, aucun impôt.", F()),
    "cerf_volant": (cerf_volant, "Cerf-volant", "m", "jeux", "dehors", 90, {"fibre": 5, "branche": 2}, VJ, 7, "Il tire un peu. Il a envie de voir.", F(rond=True, rayon=0.1)),
    # --- saisons et fetes
    "bonhomme_neige": (bonhomme_neige, "Bonhomme de neige", "m", "saison", "dehors", 90, {"flocon": 6}, [["#FF8D78", "#4A4A5E", "#FF8D78"], ["#7FA9C9", "#6B4A3A", "#FFD35C"], ["#8DB87A", "#5B4A7A", "#F79AB5"]], 1, "Il fond de tendresse, jamais de chaud.", F(rond=True, saison="hiver")),
    "sapin_lumineux": (sapin_lumineux, "Sapin de lumière", "m", "saison", "partout", 240, {"flocon": 4, "bois": 3, "poussiere_etoile": 1}, VJ, 1, "Les cadeaux sont vides, l'intention est pleine.", F(rond=True, saison="hiver", lum=[0, 1.0, 0, 1.3, 4.6, "#ffe0a8"])),
    "citrouille": (citrouille, "Citrouille rieuse", "f", "saison", "partout", 80, {"courge": 1}, [["#F08A3C", "#6E9C4E", "#FFC04A"], ["#F7F1E4", "#6E9C4E", "#FFB25F"], ["#8CB86A", "#6E9C4E", "#FFE08A"]], 1, "Elle a mangé la bougie.", F(rond=True, saison="automne", lum=[0, 0.25, 0.3, 0.9, 3.2, "#ffb25f"])),
    "panier_moisson": (panier_moisson, "Panier de moisson", "m", "saison", "partout", 90, {"ble": 2, "courge": 1, "branche": 2}, V1, 1, "Tout l'automne dans deux anses.", F(petit=True, saison="automne")),
    "oeuf_fleuri": (oeuf_fleuri, "Grand œuf fleuri", "m", "saison", "partout", 90, {"tulipe": 2, "argile": 2}, VJ, 1, "Il n'a pas encore éclos. On attend.", F(rond=True, saison="printemps")),
    # --- cuisine dehors et marche
    "barbecue": (barbecue, "Barbecue", "m", "mobilier", "dehors", 170, {"minerai": 4}, [["#E05A4E", "#8A6248", "#FFD35C"], ["#3F6E8F", "#8A6248", "#FFD35C"], ["#5B5870", "#C79A6B", "#FFD35C"]], 9, "Les saucisses sont à tout le monde.", F(rond=True, lum=[0, 0.7, 0, 0.7, 2.8, "#ff9d4d"])),
    "four_pierre": (four_pierre, "Four à pain", "m", "mobilier", "dehors", 360, {"caillou": 14, "argile": 6}, V3, 11, "L'île entière sait quand il est chaud.", F(lum=[0, 0.5, 0.6, 1.1, 3.6, "#ff9d4d"])),
    "etal": (etal, "Étal de marché", "m", "mobilier", "dehors", 260, {"bois": 8, "fibre": 4}, VJ, 10, "Goûter n'est pas voler. Enfin, une fois.", F()),
    "nappe": (nappe, "Nappe de pique-nique", "f", "mobilier", "dehors", 100, {"fibre": 6, "pomme": 1}, V1, 5, "Le gâteau est surveillé de près.", F(plat=True)),
}
# objets deja modelises dans decors.glb
REPRIS = {
    "banc": ("Banc", "m", "mobilier", 90, {"bois": 4}, 2, "Il a vu plus de couchers de soleil que toi.", [1.36, 0.52], 0.74, F(assise=[[-0.32, 0.0, 0, 0.035], [0.32, 0.0, 0, 0.035]], boite=[0.68, 0.20])),
    "lampadaire": ("Lampadaire-clochette", "m", "lumiere", 130, {"minerai": 1, "bois": 2}, 6, "Une fleur qui s'ouvre quand le soleil se ferme.", [0.75, 0.40], 2.2, F(rond=True, rayon=0.13, lum=[0.53, 1.72, 0, 1.25, 5.6, "#ffe0a0"])),
    "cloture": ("Clôture de bois", "f", "cloture", 20, {"branche": 3}, 2, "Deux planches et de la bonne volonté.", [1.34, 0.12], 0.62, F(rang=1.24, boite=[0.66, 0.06])),
    "caisse": ("Caisse", "f", "deco", 40, {"bois": 2}, 2, "Il y a sûrement quelque chose dedans. Ou pas.", [0.54, 0.54], 0.45, F(surface=0.43)),
    "rondin": ("Rondin", "m", "mobilier", 45, {"bois": 2}, 2, "Le meilleur siège pour regarder un feu.", [1.28, 0.36], 0.37, F(assise=[[-0.28, 0, 0, 0.105], [0.28, 0, 0, 0.105]], boite=[0.62, 0.17])),
    "feu": ("Feu de camp", "m", "lumiere", 90, {"branche": 4, "caillou": 6}, 3, "Il fait les ombres et les amitiés.", [1.2, 1.2], 0.4, F(rond=True, rayon=0.52, lum=[0, 0.75, 0, 1.9, 6.2, "#ff9d4d"], flamme=[0, 0.05, 0, 1.0], jour=0.35, son="feu")),
    "telescope": ("Longue-vue", "f", "deco", 260, {"minerai": 3, "cristal": 1}, 9, "Pour voir de près ce qui est loin, et inversement.", [0.85, 0.85], 1.2, F(rond=True, rayon=0.34, action="telescope")),
    "lit_reve": ("Lit de rêve", "m", "lit", 260, {"bois": 6, "fibre": 6}, 3, "C'est ici que tout a commencé.", [1.28, 1.93], 1.24, F(glb="interieur", mesh="lit", lieu="dedans", action="lit", lit=0.50, boite=[0.62, 0.95], var=[["#8fa3ec", "#ffffff", "#ffffff"], ["#f79ab5", "#ffffff", "#ffffff"], ["#8dcfb0", "#ffffff", "#ffffff"], ["#f6c36a", "#ffffff", "#ffffff"]])),
    "armoire_reve": ("Armoire étoilée", "f", "rangement", 240, {"bois": 8}, 3, "Elle sait déjà ce que tu vas porter.", [1.27, 0.63], 2.13, F(glb="interieur", mesh="armoire", lieu="dedans", action="habits", boite=[0.60, 0.28], var=[["#ffffff", "#ffffff", "#b9a5ee"], ["#ffffff", "#ffffff", "#f7a5b5"], ["#ffffff", "#ffffff", "#8cc4f4"], ["#ffffff", "#ffffff", "#8dcfb0"]])),
    "table_reve": ("Guéridon fleuri", "m", "table", 120, {"bois": 4, "marguerite": 1}, 3, "Le bouquet change tout seul la nuit.", [0.92, 0.92], 0.94, F(glb="interieur", mesh="table", lieu="partout", rond=True, rayon=0.46)),
    "tabouret_reve": ("Tabouret", "m", "assise", 45, {"bois": 2}, 2, "Trois pieds, et l'équilibre d'un chat.", [0.40, 0.41], 0.31, F(glb="interieur", mesh="tabouret", lieu="partout", rond=True, rayon=0.15, assise=[[0, 0, 0, 0.035]])),
    "etagere_reve": ("Étagère aux trésors", "f", "rangement", 130, {"bois": 5}, 3, "Chaque livre a une page cornée.", [1.05, 0.29], 1.59, F(glb="interieur", mesh="etagere", lieu="dedans", boite=[0.52, 0.15])),
    "lampe_reve": ("Lampe-champignon", "f", "lumiere", 110, {"bois": 2, "champignon": 1}, 4, "Elle s'allume quand tu bâilles.", [0.40, 0.40], 1.38, F(glb="interieur", mesh="lampe", lieu="partout", rond=True, rayon=0.18, lum=[0.26, 1.25, 0, 1.5, 5.0, "#ffd79a"])),
    "tapis_reve": ("Tapis étoilé", "m", "tapis", 90, {"fibre": 8}, 3, "Il amortit même les mauvais jours.", [2.10, 2.10], 0.04, F(glb="interieur", mesh="tapis", lieu="dedans", plat=True, rond=True, var=[["#9db2f0", "#ffffff", "#ffffff"], ["#f7a5b5", "#ffffff", "#ffffff"], ["#8dcfb0", "#ffffff", "#ffffff"], ["#e58a72", "#ffffff", "#ffffff"]])),
    "plante_reve": ("Plante du matin", "f", "nature", 60, {"argile": 2, "fibre": 2}, 2, "Elle se tourne vers toi, pas vers le soleil.", [0.50, 0.50], 0.58, F(glb="interieur", mesh="plante", lieu="partout", rond=True, rayon=0.22)),
    "tableau_reve": ("Tableau de l'île", "m", "mur", 80, {"bois": 2, "fibre": 1}, 3, "Peint par quelqu'un qui te connaît bien.", [0.72, 0.07], 0.52, F(glb="interieur", mesh="tableau", lieu="mur")),
    "tente": ("Tente d'Aubin", "f", "deco", 0, {}, 1, "Elle sent le feu de bois et les longues histoires.", [2.84, 2.60], 2.2, F(boite=[1.42, 1.30], exclu=True)),
    "boite_lettres": ("Boîte aux lettres", "f", "deco", 0, {}, 1, "Le facteur la connaît par son petit nom.", [0.42, 0.66], 1.2, F(glb="@maison", rond=True, rayon=0.2, action="lettre", exclu=True, var=[["#F08A7A", "#FFFFFF", "#FFFFFF"], ["#7FA9C9", "#FFFFFF", "#FFFFFF"], ["#8DB87A", "#FFFFFF", "#FFFFFF"], ["#B9A5EE", "#FFFFFF", "#FFFFFF"], ["#F6C36A", "#FFFFFF", "#FFFFFF"]])),
    "panneau": ("Poteau indicateur", "m", "deco", 70, {"bois": 3}, 3, "Il connaît le chemin, mais il aime qu'on demande.", [0.9, 0.9], 1.65, F(rond=True, rayon=0.14)),
}
GROUPES = {"cuisine": "piece", "bain": "piece", "table": "piece", "rangement": "piece", "assise": "piece", "deco": None, "nature": "petit", "lumiere": "petit", "mur": "mur"}


def measure(m):
    lo, hi = m.v.min(0), m.v.max(0); half = np.maximum(np.abs(lo), np.abs(hi)); return [round(float(half[0] * 2), 2), round(float(half[2] * 2), 2)], round(float(hi[1]), 2)


CLAIR = [hexc(c) for c in ("#BFE6F2", "#8FD6EA", "#A9D8EA", "#4E8FAE", "#9FC3D6", "#C6EEF7", "#F3DDB0", "#CDEAF4", "#D5EEF7", "#4B4A8C")] + [CREAM, WHITE]


def finish(ms, ground=0.0, wall=False):
    """Fusionne, calcule l'occlusion, puis eclaircit l'eau, le sable, les miroirs et ce qui brille."""
    m = merge(ms, "objet"); vertex_ao([m], 16, 0.5, 0.72, ground=None if wall else ground); g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1
    for c in CLAIR: k = np.abs(m.c[:, :3] - c).max(1) < 0.004; m.c[k, 3] = np.maximum(m.c[k, 3], 0.80 + 0.20 * m.c[k, 3])
    return m


def reprises(out):
    for iid, (nom, gen, cat, prix, mat, niv, desc, size, h, ex) in REPRIS.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu="dehors", style="", glb="decors", taille=size, h=h, prix=prix, niv=niv, recette=mat, var=[], desc=desc); d.update(ex); out[iid] = d


def ecrire(out):
    # les objets uniques (tools/art/reliques.py) gardent leur fiche
    for k, v in json.load(open(os.path.join(ROOT, "data/meubles.json")))["objets"].items():
        if v.get("exclu") and k not in out: out[k] = v
    json.dump(dict(styles={k: dict(nom=v["nom"], niv=STYLE_NIV[k], desc=STYLE_DESC[k]) for k, v in STYLES.items()}, objets=out), open(os.path.join(ROOT, "data/meubles.json"), "w"), ensure_ascii=False, indent=1)


def fiches():
    """Met a jour les fiches (noms, prix, recettes...) sans refabriquer les modeles : dimensions conservees."""
    out = json.load(open(os.path.join(ROOT, "data/meubles.json")))["objets"]
    for iid, (fn, nom, gen, cat, lieu, prix, mat, var, niv, desc, ex) in UNIQUES.items(): o = out[iid]; new = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb=o["glb"], taille=o["taille"], h=o["h"], prix=prix, niv=niv, recette=mat, var=var, desc=desc); new.update(ex); out[iid] = new
    reprises(out); ecrire(out); print(len(out), "fiches")


def main(only=None):
    out, files = {}, {}

    def put(gid, name, m):
        files.setdefault(gid, {})[name] = m
    for s, st in STYLES.items():
        for p, (fn, nom, gen, cat, prix, mat) in PIECES.items():
            iid = "%s_%s" % (p, s); m = finish(fn(s)); size, h = measure(m); put("style_" + s, iid, m); price = int(round(prix * st["prix"] / 5) * 5); rec = dict(mat)
            for k, n in STYLE_MATIERE[s].items(): rec[k] = rec.get(k, 0) + n
            d = dict(nom="%s %s" % (nom, {"f": {"moderne": "moderne", "japonais": "japonaise", "mediterraneen": "méditerranéenne", "tropical": "tropicale"}, "m": {}}[gen].get(s, st["nom"])), genre=gen, cat={"assise": "assise", "surface": "table", "lit": "lit", "rangement": "rangement", "lumiere": "lumiere", "tapis": "tapis"}[cat], lieu="dedans" if p in ("lit", "tapis", "commode", "etagere") else "partout", style=s, glb="style_" + s, taille=size, h=h, prix=price, niv=STYLE_NIV[s], recette=rec, var=st["var"], desc=PIECE_DESC[p] + " " + STYLE_DESC[s])
            if p == "chaise": d["assise"] = [[0, 0.01, 0, 0.045]]
            if p == "canape": d["assise"] = [[-0.29, 0.06, 0, 0.055], [0.29, 0.06, 0, 0.055]]
            if p == "table": d["surface"] = round(h, 3); d["rond"] = s in ("tropical", "fantaisie", "luxe", "mediterraneen")
            if p == "commode": d["surface"] = round(h, 3)
            if p == "lit": d["action"] = "lit"; d["lit"] = round(0.18 + (0.10 if s == "japonais" else 0.17) + 0.08, 3)
            if p == "tapis": d["plat"] = True
            if p == "lampe": d["rond"] = True; d["lum"] = [0.27 if s == "fantaisie" else (0.36 if s == "moderne" else 0), round(min(h, 1.0) * 0.9, 2), 0, 1.1, 4.0, "#ffdfa0"]
            out[iid] = d
        print(s, {k: len(m.f) for k, m in files["style_" + s].items()}, flush=True)
    for iid, (fn, nom, gen, cat, lieu, prix, mat, var, niv, desc, ex) in UNIQUES.items():
        m = finish(fn(), wall=(lieu == "mur")); size, h = measure(m); gid = "mur" if lieu == "mur" else ("dehors_" + ("cloture" if cat == "cloture" else ("saison" if cat in ("saison", "jeux") else "decor")) if lieu == "dehors" else ("maison" if lieu == "dedans" else "petit")); put(gid, iid, m)
        out[iid] = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb=gid, taille=size, h=h, prix=prix, niv=niv, recette=mat, var=var, desc=desc, **ex)
    put("dehors_decor", "ailes_moulin", finish(ailes_moulin(), wall=True))
    reprises(out)
    tot = 0
    for gid, ms in files.items(): st = save_static(os.path.join(ROOT, "assets/models/meubles_%s.glb" % gid if gid != "decors" else gid), ms); tot += sum(st.values()); print(gid, st, flush=True)
    ecrire(out)
    print(len(out), "objets,", tot, "triangles")


if __name__ == "__main__":
    fiches() if sys.argv[1:] == ["fiches"] else main()
