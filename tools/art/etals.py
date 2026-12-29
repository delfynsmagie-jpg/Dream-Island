"""Les etals du marche : un par boutique de l'ile, a ses couleurs, avec deux ou trois choses qui disent ce que l'on y vend.
Les vrais articles du jour se posent ensuite sur la table (voir Marchands). L'avant regarde +z ; le marchand se tient derriere.

Sortie : assets/models/etals.glb, une piece « etal_<boutique> » chacune.  Usage : python tools/art/etals.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from meubles import finish  # noqa: E402

W, D, HT = 2.70, 0.86, 0.84           # largeur, profondeur et hauteur de la table
C1 = {"boutique": ("#E5685A", "#FFF3DE"), "jardinerie": ("#5FB38A", "#FFF6E2"), "port": ("#4C8FC4", "#F6FAFF"), "atelier": ("#C8794A", "#FFEBCB"), "musee": ("#6E5FC0", "#FFF0C8"),
      "cafe": ("#A8653E", "#FFF1DC"), "couture": ("#E07AA5", "#FFF4F8"), "garage": ("#E8683C", "#F4F6FB")}


def table(c, clair):
    ms = [B(W, 0.07, D, 0, HT - 0.07, 0, 0, WOOD_L, r=0.02), B(W - 0.10, 0.05, D - 0.10, 0, 0.16, 0, 0, WOOD, r=0.015)]
    ms += [B(0.09, HT - 0.07, 0.09, sx * (W / 2 - 0.08), 0, sz * (D / 2 - 0.08), 0, WOOD_D, r=0.015) for sx in (-1, 1) for sz in (-1, 1)]
    n = 9                                                                     # la nappe, a larges raies, qui tombe devant
    for i in range(n):
        x = -W / 2 + (i + 0.5) * W / n; q = H(c) if i % 2 == 0 else H(clair); ms.append(B(W / n + 0.003, 0.36, 0.03, x, HT - 0.43, D / 2 + 0.005, 0, q, r=0.008)); ms.append(Cy(W / n / 2, W / n / 2, 0.03, 0, 0, 0, 0, q, 14, M=T(x, HT - 0.43, D / 2 - 0.010) @ Rx(90)))
    # derriere, une petite estrade : on voit bien le visage du marchand
    ms += [B(0.17, 0.045, 0.62, -0.78 + 0.195 * i, 0.195, -0.98, 0, WOOD_L, r=0.008) for i in range(9)] + [B(1.74, 0.19, 0.07, 0, 0, z, 0, WOOD_D, r=0.01) for z in (-0.73, -1.23)]
    return ms


def auvent(c, clair):
    h0, h1, z0, z1 = 2.28, 1.92, -D / 2 - 0.22, D / 2 + 0.52; ms = []
    ms += [Cy(0.040, 0.036, h0 - 0.02, s * (W / 2 + 0.03), 0, -D / 2 - 0.10, 0, CREAM, 9) for s in (-1, 1)] + [Cy(0.040, 0.036, h1 + 0.10, s * (W / 2 + 0.03), 0, D / 2 + 0.16, 0, CREAM, 9) for s in (-1, 1)]
    ms += [Sp(0.06, 0.06, 0.06, s * (W / 2 + 0.03), y, z, 0, GOLD, 9, 7) for s in (-1, 1) for y, z in ((h0 + 0.02, -D / 2 - 0.10), (h1 + 0.13, D / 2 + 0.16))]
    n = 11; w = (W + 0.34) / n; l = np.hypot(z1 - z0, h0 - h1); a = np.degrees(np.arctan2(h0 - h1, z1 - z0))
    for i in range(n):
        x = -(W + 0.34) / 2 + (i + 0.5) * w; q = H(c) if i % 2 == 0 else H(clair); ms.append(B(w + 0.003, 0.035, l, 0, 0, 0, 0, q, r=0.008, M=T(x, (h0 + h1) / 2, (z0 + z1) / 2) @ Rx(a)))
        ms.append(B(w + 0.003, 0.14, 0.028, x, h1 - 0.12, z1 - 0.01, 0, q, r=0.008)); ms.append(Cy(w / 2, w / 2, 0.028, 0, 0, 0, 0, q, 12, M=T(x, h1 - 0.12, z1 - 0.024) @ Rx(90)))
    return ms


def cageot(x, z, ry, c, r=0.075, n=11, y=0.0):
    """Un cageot plein de choses rondes."""
    q = np.random.default_rng(int(abs(x * 100 + z * 10)) + 3); ms = [B(0.52, 0.05, 0.38, 0, 0, 0, 0, WOOD_L, r=0.01)] + [B(0.52, 0.10, 0.03, 0, 0.05 + k * 0.12, s * 0.18, 0, WOOD_L, r=0.01) for s in (-1, 1) for k in (0, 1)] + [B(0.03, 0.22, 0.36, s * 0.25, 0.04, 0, 0, WOOD, r=0.01) for s in (-1, 1)]
    ms += [Sp(r, r * 0.94, r, -0.17 + 0.115 * (k % 4), 0.23 + 0.03 * (k % 2) + (0.07 if k > 7 else 0), -0.10 + 0.10 * (k // 4 % 3), 0, H(c) * q.uniform(0.90, 1.05), 9, 6) for k in range(n)]
    return incline(ms, T(x, y, z) @ Ry(ry))


def pot(x, y, z, c, s=1.0): return incline(pot_fleuri(c, 0.15 * s, 0.21 * s), T(x, y, z))


def chapeau(x, y, z, c, ruban_, kind=0, s=1.0):
    """Un chapeau sur sa boule de bois."""
    ms = [Cy(0.018, 0.018, 0.20, 0, 0, 0, 0, WOOD_D, 7), Cy(0.075, 0.085, 0.02, 0, 0, 0, 0, WOOD_D, 12), Sp(0.10, 0.10, 0.10, 0, 0.25, 0, 0, WOOD_L, 12, 8)]
    if kind == 0: ms += [La([(0.24, 0.0), (0.25, 0.012), (0.125, 0.02), (0.120, 0.13), (0.10, 0.15), (0, 0.15)], 0, 0.26, 0, 0, H(c), 22), La([(0.127, 0.022), (0.131, 0.03), (0.129, 0.062), (0.122, 0.066)], 0, 0.26, 0, 0, H(ruban_), 22)]
    elif kind == 1: ms += [La([(0.15, 0.0), (0.158, 0.03), (0.150, 0.07), (0.135, 0.09), (0.12, 0.16), (0.07, 0.21), (0, 0.225)], 0, 0.24, 0, 0, H(c), 20), La([(0.150, 0.0), (0.168, 0.02), (0.168, 0.06), (0.150, 0.075)], 0, 0.235, 0, 0, H(ruban_), 20), Sp(0.045, 0.045, 0.045, 0, 0.49, 0, 0, H(ruban_), 9, 7)]
    else: ms += [La([(0.20, 0.0), (0.215, 0.03), (0.20, 0.07), (0.12, 0.10), (0, 0.11)], 0.02, 0.26, 0, 0, H(c), 20, M=Rz(-7)), Tu([(0, 0.36, 0), (0.01, 0.41, 0)], 0.012, 0, H(c), 6, n=3)]
    return incline(ms, T(x, y, z) @ S(s))


def pile(x, y, z, cs, ry=0): return incline([B(0.30, 0.055, 0.22, 0, k * 0.058, 0, 0, H(c), r=0.022, M=Ry(k * 3 - 4)) for k, c in enumerate(cs)], T(x, y, z) @ Ry(ry))


def roue_(x, y, z, r, ry): return incline([La([(r - 0.07, -0.05), (r, -0.045), (r + 0.012, 0), (r, 0.045), (r - 0.07, 0.05)], 0, 0, 0, 0, H("#3A3550"), 26, M=Rx(90)), La([(0, -0.03), (r - 0.06, -0.03), (r - 0.06, 0.03), (0, 0.035)], 0, 0, 0, 0, H("#D9D6E2"), 20, M=Rx(90)), Sp(0.05, 0.05, 0.05, 0, 0, 0, 0, GOLD, 9, 7)], T(x, y, z) @ Ry(ry))


def fossile(x, y, z, r):
    a = np.linspace(0.6, 5.2 * PI, 70); k = a / a[-1]; return incline([Tu([(np.cos(t) * r * 0.92 * q ** 1.2, np.sin(t) * r * 0.92 * q ** 1.2, 0) for t, q in zip(a, k)], [r * 0.05, r * 0.30], 0, H("#E9D3A8"), 9, n=70), B(r * 1.1, 0.05, 0.16, 0, -r * 1.22, 0, 0, WOOD_D, r=0.01)], T(x, y + r * 1.22, z))


def deco(k):
    """Ce qui entoure la table : aux pieds et dans les coins. Le milieu reste libre pour les articles du jour."""
    xl, xr, t = -W / 2 - 0.36, W / 2 + 0.36, HT
    if k == "boutique": return cageot(xl, 0.30, 12, "#E8566A") + cageot(xr, 0.26, -10, "#FFB23F") + lanterne(xr - 0.20, 1.60, D / 2 + 0.42, 0.9) + pile(-1.12, t, -0.18, ("#8CC4F4", "#FFF6E8", "#F58FA8"), 8)
    if k == "jardinerie": return pot(xl, 0, 0.34, "#F58FA8", 1.3) + pot(xl + 0.10, 0, -0.10, "#FFD35C", 1.1) + pot(xr, 0, 0.30, "#8F7EE6", 1.35) + pot(xr - 0.06, 0, -0.14, "#FFFFFF", 1.1) + pot(-1.16, t, -0.18, "#FFD35C", 0.8) + pot(1.16, t, -0.18, "#F58FA8", 0.8)
    if k == "port": return bouee_(xl, 0.34) + cageot(xr, 0.28, -12, "#9FB4CC", 0.080) + [Cy(0.22, 0.20, 0.52, xr + 0.02, 0, -0.26, 0, WOOD, 16), Cy(0.225, 0.225, 0.04, xr + 0.02, 0.10, -0.26, 0, H("#6E6A86"), 16), Cy(0.215, 0.215, 0.04, xr + 0.02, 0.40, -0.26, 0, H("#6E6A86"), 16)]
    if k == "atelier": return incline([Cy(0.10, 0.10, 0.62, 0, 0, 0, 0, WOOD, 12, M=T(-0.31, 0.10 + 0.17 * j, 0.10 * i - 0.05 + 0.10 * (j % 2)) @ Rz(-90)) for j in range(3) for i in range(3 - j)], T(xl, 0, 0.20) @ Ry(78)) + cageot(xr, 0.28, -12, "#8E8AA0", 0.085) + incline([Cy(0.020, 0.020, 0.62, 0, 0, 0, 0, WOOD_D, 8), B(0.24, 0.10, 0.09, 0, 0.58, 0, 0, H("#A9A6BC"), r=0.02)], T(1.18, t, -0.24) @ Rz(-14))
    if k == "musee": return fossile(xl, 0.0, 0.26, 0.25) + fossile(1.14, t, -0.18, 0.13) + incline([Cy(0.14, 0.17, 0.06, 0, 0, 0, 0, WOOD_D, 16), Cy(0.02, 0.02, 0.12, 0, 0.06, 0, 0, GOLD, 8), Sp(0.20, 0.20, 0.20, 0, 0.36, 0, 0, H("#7FB9E8"), 18, 12), La([(0.215, -0.012), (0.232, -0.012), (0.232, 0.012), (0.215, 0.012)], 0, 0.36, 0, 0, GOLD, 28, M=Rz(70))], T(xr, 0, 0.28) @ S(1.25))
    if k == "cafe":
        g = incline([La([(0, 0), (0.17, 0), (0.18, 0.015), (0, 0.02)], 0, 0, 0, 0, CREAM, 22), La([(0.13, 0.02), (0.14, 0.05), (0.135, 0.13), (0.12, 0.15), (0, 0.15)], 0, 0, 0, 0, H("#F6C98F"), 20), La([(0.142, 0.10), (0.146, 0.14), (0.12, 0.17), (0, 0.175)], 0, 0, 0, 0, H("#FFF1F4"), 20)] + [Sp(0.026, 0.026, 0.026, np.cos(a) * 0.09, 0.185, np.sin(a) * 0.09, 0, H("#E8566A"), 8, 6) for a in np.linspace(0, 2 * PI, 7)[:-1]], T(-1.12, t, -0.16))
        s = incline([B(0.62, 0.90, 0.05, 0, 0.04, 0, 0, WOOD_D, r=0.02), B(0.52, 0.76, 0.03, 0, 0.12, 0.025, 0, H("#3A3550"), r=0.01), Tu([(-0.16, 0.66, 0.045), (-0.05, 0.70, 0.045), (0.06, 0.64, 0.045), (0.16, 0.68, 0.045)], 0.010, 0, CREAM, 5, n=12)] + [B(0.30, 0.022, 0.01, -0.02, 0.24 + 0.11 * j, 0.042, 0, CREAM, r=0.004) for j in range(3)], T(xl, 0, 0.36) @ Ry(12) @ Rx(-8)); return g + s + cageot(xr, 0.28, -12, "#D9A05B", 0.085, 8)
    if k == "couture": return chapeau(-1.12, t, -0.16, "#8F7EE6", "#FFD35C", 0) + chapeau(1.12, t, -0.16, "#E8566A", "#FFFFFF", 1) + chapeau(0.72, t, -0.24, "#5FB38A", "#FFFFFF", 2, 0.9) + pile(xr - 0.02, 0.42, 0.24, ("#8CC4F4", "#FFF6E8", "#F58FA8", "#FFD35C"), -8) + [B(0.44, 0.42, 0.36, xr - 0.02, 0, 0.24, 0, WOOD_L, r=0.03)] + buste(xl, 0.24)
    return roue_(xl, 0.33, 0.30, 0.32, 70) + roue_(xl + 0.16, 0.26, 0.02, 0.25, 76) + incline([B(0.56, 0.34, 0.36, 0, 0, 0, 0, H("#E5484D"), r=0.03), B(0.58, 0.05, 0.38, 0, 0.30, 0, 0, H("#C9C6D6"), r=0.02), Tu([(-0.14, 0.35, 0), (-0.12, 0.46, 0), (0.12, 0.46, 0), (0.14, 0.35, 0)], 0.018, 0, H("#3A3550"), 7, n=10)], T(xr, 0, 0.26) @ Ry(-14))


def bouee_(x, z):
    ms = []
    for i in range(8): a = np.linspace(i / 8 * 2 * PI, (i + 1) / 8 * 2 * PI, 7); ms.append(Tu([(np.cos(t) * 0.27, np.sin(t) * 0.27, 0) for t in a], 0.085, 0, H("#E8566A") if i % 2 else H("#FFFFFF"), 10, n=7, caps=False))
    return incline(ms, T(x, 0.35, z) @ Ry(16) @ Rx(-12))


def buste(x, z):
    """Un buste de couture et sa robe."""
    return incline([Cy(0.17, 0.20, 0.03, 0, 0, 0, 0, WOOD_D, 16), Cy(0.022, 0.022, 0.62, 0, 0.03, 0, 0, WOOD_D, 8), La([(0.10, 0.52), (0.30, 0.50), (0.26, 0.66), (0.135, 0.86), (0.165, 1.02), (0.175, 1.12), (0.11, 1.20), (0.05, 1.23), (0, 1.235)], 0, 0, 0, 0, H("#8F7EE6"), 24, rx=1.0, rz=0.72), La([(0.137, 0.84), (0.150, 0.86), (0.137, 0.88)], 0, 0, 0, 0, H("#FFD35C"), 24, rx=1.0, rz=0.72), Cy(0.040, 0.044, 0.07, 0, 1.22, 0, 0, WOOD_L, 10), Sp(0.045, 0.045, 0.045, 0, 1.31, 0, 0, GOLD, 9, 7)], T(x, 0, z) @ Ry(14))


def pupitre():
    """L'accueil de la pension : un comptoir de bois, le registre, la cloche de laiton et le tableau des cles."""
    ms = [B(1.16, 0.80, 0.44, 0, 0.04, 0, 0, WOOD, r=0.02), B(1.20, 0.06, 0.48, 0, 0, 0, 0, WOOD_D, r=0.015), B(1.30, 0.06, 0.58, 0, 0.84, 0.02, 0, WOOD_L, r=0.02)]
    ms += [B(0.32, 0.54, 0.03, x, 0.18, 0.225, 0, WOOD_L, r=0.02) for x in (-0.37, 0, 0.37)] + [Sp(0.03, 0.03, 0.02, x, 0.45, 0.245, 0, GOLD, 9, 7) for x in (-0.37, 0, 0.37)]
    ms += incline([La([(0.115, 0.0), (0.118, 0.018), (0.02, 0.022), (0, 0.022)], 0, 0, 0, 0, WOOD_D, 22), La([(0.100, 0.03), (0.104, 0.04), (0.092, 0.085), (0.055, 0.118), (0, 0.128)], 0, 0, 0, 0, GOLD, 22), Cy(0.012, 0.012, 0.03, 0, 0.122, 0, 0, H("#FFF3DE"), 9),
                   Sp(0.022, 0.018, 0.022, 0, 0.156, 0, 0, H("#E8566A"), 10, 7)], T(0.36, 0.90, 0.08))
    ms += incline([B(0.40, 0.022, 0.28, 0, 0, 0, 0, H("#8A4B3C"), r=0.01), B(0.18, 0.026, 0.25, -0.095, 0.018, 0, 0, H("#FFFDF6"), r=0.01), B(0.18, 0.026, 0.25, 0.095, 0.018, 0, 0, H("#FFFDF6"), r=0.01)]
                  + [B(0.13, 0.004, 0.012, sx * 0.095, 0.045, -0.08 + 0.04 * j, 0, H("#9A94C0")) for sx in (-1, 1) for j in range(5)], T(-0.20, 0.90, 0.08) @ Ry(-8))
    ms += [Cy(0.035, 0.03, 1.02, s * 0.60, 0.86, -0.20, 0, WOOD_D, 9) for s in (-1, 1)] + [B(1.26, 0.52, 0.04, 0, 1.36, -0.21, 0, WOOD_L, r=0.02), B(1.34, 0.06, 0.07, 0, 1.86, -0.21, 0, WOOD_D, r=0.02)]
    for k, (c, _) in enumerate(C1.values()):                                     # une cle par marchand, a sa couleur
        x, y = -0.45 + 0.30 * (k % 4), 1.72 - 0.24 * (k // 4); ms += [Sp(0.016, 0.016, 0.03, x, y, -0.175, 0, GOLD, 8, 6), B(0.075, 0.095, 0.018, x, y - 0.13, -0.172, 0, H(c), r=0.012, M=Rz(6 * (-1) ** k)), Cy(0.007, 0.007, 0.05, x, y - 0.05, -0.172, 0, GOLD, 6)]
    return ms


def main():
    out = {}
    m = merge(pupitre(), "objet"); vertex_ao([m], 20, 0.9, 0.75, ground=0.0); m.c[:, 3] = 1; m.uv2[:, 0] = 0; out["pupitre"] = m
    for k, (c, clair) in C1.items():
        m = merge(table(c, clair) + auvent(c, clair) + deco(k), "objet"); vertex_ao([m], 20, 0.9, 0.75, ground=0.0); g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1; m.uv2[:, 0] = 0; out["etal_" + k] = m
    st = save_static(os.path.join(ROOT, "assets/models/etals.glb"), out); print(sum(st.values()), "triangles", st)


if __name__ == "__main__":
    main()
