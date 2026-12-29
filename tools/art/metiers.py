"""Les petits metiers : le chariot du courrier, les colis de la tournee et la balise devant chaque porte.

python3 tools/art/metiers.py    -> assets/models/metiers.glb
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, OUT, WHITE, GOLD, H, finish, save_static, PI  # noqa: E402

BOIS = H("#C98F5C"); BOIS_F = H("#8A5B3A"); KRAFT = H("#E2B27C"); KRAFT_C = H("#F0CB9C"); CORAIL_ = H("#FF8D78"); MENTHE_ = H("#6FCBAA"); CIEL_ = H("#7DB8F2"); LILAS = H("#A797EC"); FER = H("#4A4470")


def colis(w, h, p, ruban, c=KRAFT):
    """Un carton bien ficele, pose sur y = 0."""
    return [B(w, h, p, 0, 0, 0, 0, c, 0.020), B(w * 1.012, h * 0.16, p * 1.012, 0, h * 0.86, 0, 0, KRAFT_C if c is KRAFT else c, 0.014), B(w * 0.16, h * 1.03, p * 1.022, 0, -0.002, 0, 0, ruban, 0.008), B(w * 1.022, h * 1.03, p * 0.16, 0, -0.002, 0, 0, ruban, 0.008)] + \
        [Tu([(0, h * 1.01, 0), (s * w * 0.20, h * 1.01 + w * 0.17, 0.0), (s * w * 0.27, h * 1.01 + w * 0.05, 0), (0, h * 1.015, 0)], w * 0.032, 0, ruban, 7, n=14) for s in (1, -1)] + [Sp(w * 0.055, w * 0.045, w * 0.055, 0, h * 1.03, 0, 0, ruban, 10, 7)]


def pose(ms, x, y, z, r=0.0): return [m.transform(T(x, y, z) @ Ry(r)) for m in ms]


def roue(x, y, z, r=0.20):
    ms = [Cy(r, r, 0.045, 0, 0, 0, 0, FER, 26, b=0.010), Cy(r * 0.80, r * 0.80, 0.050, 0, -0.0025, 0, 0, KRAFT_C, 24), Cy(r * 0.22, r * 0.22, 0.062, 0, -0.0085, 0, 0, GOLD, 14)] + [B(r * 1.55, 0.054, 0.024, 0, -0.0045, 0, 0, BOIS, 0.004).transform(Ry(a)) for a in (0, 60, 120)]
    return [m.transform(T(x, y, z) @ Rz(90) @ T(0, -0.0225, 0)) for m in ms]


def chariot():
    """Le chariot du courrier : bois peint, deux grandes roues, une pile de colis, un fanion a l'etoile. Long de x, brancards vers +z."""
    ms = [B(1.16, 0.07, 0.66, 0, 0.34, 0, 0, BOIS, 0.018)] + [B(1.20, 0.17, 0.045, 0, 0.40, s * 0.325, 0, CORAIL_, 0.016) for s in (1, -1)] + [B(0.045, 0.17, 0.64, s * 0.58, 0.40, 0, 0, CORAIL_, 0.016) for s in (1, -1)]
    ms += roue(0.62, 0.25, -0.02, 0.25) + roue(-0.62, 0.25, -0.02, 0.25) + [Cy(0.022, 0.022, 1.24, 0, 0, 0, 0, FER, 10, M=T(0.62, 0.25, -0.02) @ Rz(90))]
    ms += [Tu([(s * 0.40, 0.375, 0.30), (s * 0.40, 0.42, 0.62), (s * 0.36, 0.56, 0.88)], 0.024, 0, BOIS_F, 9) for s in (1, -1)] + [Cy(0.020, 0.020, 0.74, 0, 0, 0, 0, BOIS_F, 9, M=T(0.37, 0.56, 0.88) @ Rz(90))] + [Tu([(s * 0.32, 0.37, 0.27), (s * 0.32, 0.0, 0.31)], 0.022, 0, BOIS_F, 8) for s in (1, -1)]
    ms += pose(colis(0.42, 0.30, 0.36, MENTHE_), -0.30, 0.412, -0.05, 6) + pose(colis(0.36, 0.24, 0.40, LILAS), 0.13, 0.412, 0.02, -9) + pose(colis(0.24, 0.34, 0.24, CORAIL_), 0.43, 0.412, -0.10, 12) + pose(colis(0.30, 0.20, 0.28, CIEL_, H("#F6E3C6")), -0.20, 0.735, -0.02, -18) + pose(colis(0.20, 0.16, 0.20, GOLD), 0.16, 0.672, 0.03, 22)
    ms += [Tu([(-0.56, 0.40, -0.31), (-0.56, 1.42, -0.31)], 0.016, 0, FER, 8), Sp(0.030, 0.030, 0.030, -0.56, 1.44, -0.31, 0, GOLD, 12, 9), Ex([(0, 0), (0.40, 0.03), (0.32, 0.14), (0.40, 0.25), (0, 0.28)], 0.014, -0.545, 1.11, -0.31, 0, CIEL_, bevel=0.004), St(0.075, -0.37, 1.25, -0.300, 0, WHITE, 0.010, glow=0.3), St(0.075, -0.37, 1.25, -0.320, 0, WHITE, 0.010, glow=0.3)]
    return ms


def balise():
    """Un cercle d'etoiles pose au sol, devant la porte ou l'on est attendu."""
    ms = [Tu([(np.cos(a) * 0.92, 0.035, np.sin(a) * 0.92) for a in np.linspace(0, 2 * PI, 48)], 0.030, 0, H("#FFD873"), 7)]
    for k in range(8): a = k * PI / 4; ms.append(St(0.085, 0, 0, 0, 0, H("#FFF3C4"), 0.030, M=T(np.cos(a) * 0.92, 0.040, np.sin(a) * 0.92) @ Ry(-np.degrees(a)) @ Rx(-90), glow=0.9))
    return ms


if __name__ == "__main__":
    print("metiers", save_static(os.path.join(OUT, "metiers.glb"), {"chariot": finish(chariot()), "colis": finish(colis(0.40, 0.32, 0.36, CORAIL_)), "balise": finish(balise(), wall=True)}))
