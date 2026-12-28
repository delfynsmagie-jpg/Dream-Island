"""Le groupe de la Scene des Etoiles : les instruments que l'on tient, et les gestes de ceux qui en jouent.

Usage : python3 tools/art/groupe.py    -> assets/models/groupe.glb, data/anims_groupe.json
Les gestes ne sont pas ranges dans chaque personnage : le jeu les apprend a ceux qui montent sur scene (scripts/characters/lecons.gd).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, OUT, DATA, WHITE, GOLD, H, finish, save_static, PI  # noqa: E402
from anims import PI2, Pose, breathe  # noqa: E402
from meshlib import euler_quat  # noqa: E402

BOIS = H("#C98A56"); BOIS_F = H("#7A4E36"); NUIT_ = H("#3E3A78"); ROSE_ = H("#FF8FB1"); BLEU_ = H("#6FA8F0"); ARG = H("#E6E9F5")


def cordes(x0, x1, n, z, y, e, c):
    return [Tu([(x0, y + (k - (n - 1) / 2) * e, z), (x1, y + (k - (n - 1) / 2) * e * 0.8, z)], 0.0022, 0, c, 4, n=2) for k in range(n)]


def guitare():
    """Une guitare en forme d'etoile, manche vers +x, face vers +z. Origine au milieu de la caisse."""
    etoile = [(np.cos(q) * r, np.sin(q) * r) for q, r in ((PI / 2 + i * PI / 5, 0.185 if i % 2 == 0 else 0.118) for i in range(10))]
    ms = [Ex(etoile, 0.062, 0, 0, 0, 0, ROSE_, 0.018), Ex([(x * 0.82, y * 0.82) for x, y in etoile], 0.066, 0, 0, 0, 0, H("#FFE3EC"), 0.010), Cy(0.040, 0.040, 0.012, 0, 0, 0, 0, BOIS_F, 18, M=T(0.02, 0, 0.036) @ Rx(90))]
    ms += [B(0.34, 0.040, 0.030, 0.29, -0.020, 0.012, 0, BOIS_F, 0.008), B(0.36, 0.030, 0.016, 0.28, -0.015, 0.030, 0, BOIS, 0.005), B(0.10, 0.070, 0.026, 0.50, -0.035, 0.012, 0, ROSE_, 0.012), B(0.018, 0.075, 0.014, -0.075, -0.037, 0.036, 0, BOIS_F, 0.004)]
    for k in range(4): ms.append(Sp(0.012, 0.012, 0.012, 0.475 + 0.02 * k, 0.045 if k % 2 else -0.045, 0.012, 0, GOLD, 8, 6))
    return ms + cordes(-0.075, 0.50, 5, 0.043, 0, 0.0070, ARG) + [Tu([(-0.13, 0.10, -0.02), (-0.10, 0.26, -0.13), (0.10, 0.27, -0.15), (0.26, 0.10, -0.04)], 0.011, 0, NUIT_, 6)]


def basse():
    """Une basse en croissant de lune, plus longue."""
    lune = [(np.cos(a) * 0.19, np.sin(a) * 0.19) for a in np.linspace(0.75, 2 * PI - 0.75, 26)] + [(0.085 + np.cos(a) * 0.115, np.sin(a) * 0.125) for a in np.linspace(2 * PI - 1.25, 1.25, 16)]
    ms = [Ex(lune, 0.062, 0, 0, 0, 0, BLEU_, 0.018), B(0.20, 0.10, 0.050, 0.03, -0.05, 0, 0, NUIT_, 0.02), B(0.50, 0.036, 0.030, 0.34, -0.018, 0.012, 0, BOIS_F, 0.008), B(0.50, 0.028, 0.016, 0.34, -0.014, 0.030, 0, BOIS, 0.005), B(0.11, 0.065, 0.026, 0.63, -0.032, 0.012, 0, BLEU_, 0.012)]
    for k in range(4): ms.append(Sp(0.013, 0.013, 0.013, 0.60 + 0.022 * k, 0.045, 0.012, 0, GOLD, 8, 6))
    return ms + [St(0.040, -0.115, 0.0, 0.034, 0, GOLD, 0.02, glow=0.4)] + cordes(-0.03, 0.64, 4, 0.043, 0, 0.0075, GOLD) + [Tu([(-0.13, 0.11, -0.02), (-0.10, 0.27, -0.13), (0.10, 0.28, -0.15), (0.28, 0.08, -0.04)], 0.011, 0, NUIT_, 6)]


def flute_():
    """Une flute de nacre, tenue de travers : vers +x."""
    ms = [Cy(0.017, 0.017, 0.46, 0, 0, 0, 0, H("#FFF3E0"), 14, M=T(-0.10, 0, 0) @ Rz(-90)), Cy(0.021, 0.021, 0.020, 0, 0, 0, 0, GOLD, 14, M=T(-0.10, 0, 0) @ Rz(-90)), Cy(0.021, 0.021, 0.020, 0, 0, 0, 0, GOLD, 14, M=T(0.335, 0, 0) @ Rz(-90)), Cy(0.021, 0.021, 0.014, 0, 0, 0, 0, GOLD, 14, M=T(0.06, 0, 0) @ Rz(-90))]
    for k in range(6): ms.append(Cy(0.0075, 0.0075, 0.006, 0.11 + 0.034 * k, 0.015, 0, 0, NUIT_, 8, b=0.001))
    return ms


def baguette(): return [Cy(0.008, 0.0065, 0.26, 0, 0, 0, 0, BOIS, 8), Sp(0.012, 0.015, 0.012, 0, 0.265, 0, 0, BOIS, 8, 6)]


# --------------------------------------------------------------------------- les gestes : deux temps par boucle, a cent a la minute
def jouer_guitare(t, T_):
    p = Pose(); breathe(p, t, T_, 0.5); a = PI2 * t / T_
    p.arm("Right", 26, -20, 0, 82 + 13 * np.sin(2 * a), 6 * np.sin(2 * a), fold=56); p.arm("Left", 44, 2 + 2 * np.sin(a), 0, 66, -10, fold=16)
    p.add("Hips", 0, 0, 5 * np.sin(a)); p.hips(0.012 * np.sin(a), -0.010 * abs(np.sin(a))); p.add("Chest", 3, -6 + 3 * np.sin(a), -3 * np.sin(a)); p.add("Head", 7 + 5 * np.sin(2 * a), 14, 3 * np.sin(a))
    p.leg("Left", 6, 10 + 6 * np.sin(a), 4, 6, 10); p.leg("Right", -2, 8 - 6 * np.sin(a), 10 + 8 * np.sin(2 * a), 6, 10); p.tail(8, 16 * np.sin(a)); p.ears(4 * np.sin(2 * a)); return p


def jouer_clavier(t, T_):
    p = Pose(); breathe(p, t, T_, 0.5); a = PI2 * t / T_
    p.arm("Left", 52 + 6 * np.sin(2 * a), -21 + 5 * np.sin(a), 0, 40 - 9 * np.sin(2 * a), 14 + 12 * np.sin(4 * a), fold=8); p.arm("Right", 52 - 6 * np.sin(2 * a), -21 - 5 * np.sin(a), 0, 40 + 9 * np.sin(2 * a), 14 - 12 * np.sin(4 * a), fold=8)
    p.add("Hips", 0, 0, 3 * np.sin(a)); p.hips(0.008 * np.sin(a)); p.add("Chest", 6, 5 * np.sin(a), 4 * np.sin(a)); p.add("Head", 10 + 5 * np.sin(2 * a), -4 * np.sin(a), 4 * np.sin(a))
    p.leg("Left", 0, 5 + 4 * np.sin(a), 0, 3, 6); p.leg("Right", 0, 5 - 4 * np.sin(a), 0, 3, 6); p.tail(6, 14 * np.sin(a)); p.ears(4 * np.sin(2 * a)); return p


def jouer_batterie(t, T_):
    p = Pose(); breathe(p, t, T_, 0.5); a = PI2 * t / T_; g = max(0.0, np.sin(2 * a)) ** 0.7; d = max(0.0, -np.sin(2 * a)) ** 0.7
    p.arm("Left", 58 + 34 * g, -16 + 10 * g, 0, 46 + 34 * g, 10 + 22 * g, fold=10); p.arm("Right", 58 + 34 * d, -16 + 10 * d, 0, 46 + 34 * d, 10 + 22 * d, fold=10)
    p.add("Hips", 0, 5 * np.sin(2 * a), 0); p.hips(0, -0.030 - 0.010 * abs(np.sin(2 * a))); p.add("Chest", 8, 8 * np.sin(2 * a), 0); p.add("Head", 8 + 8 * abs(np.sin(2 * a)), -6 * np.sin(a), 5 * np.sin(a))
    p.leg("Left", 16, 26, 10, 10, 14); p.leg("Right", 16, 26, 10 + 10 * abs(np.sin(2 * a)), 10, 14); p.tail(10, 18 * np.sin(2 * a)); p.ears(8 * abs(np.sin(2 * a))); return p


GESTES = {"guitare": jouer_guitare, "clavier": jouer_clavier, "batterie": jouer_batterie}


def gestes():
    T_, n, out = 1.2, 24, {}
    for nom, fn in GESTES.items():
        F_ = [fn(T_ * i / n, T_) for i in range(n + 1)]; os_ = sorted({k for p in F_ for k in p if k != "_hips"}); d = {}
        for b in os_:
            q = np.array([euler_quat(*p.get(b, (0, 0, 0))) for p in F_])
            for i in range(1, len(q)):
                if np.dot(q[i], q[i - 1]) < 0: q[i] = -q[i]
            d[b] = np.round(q, 4).tolist()
        out[nom] = dict(duree=T_, os=d, hanches=np.round([p["_hips"] for p in F_], 4).tolist())
    json.dump(out, open(os.path.join(DATA, "anims_groupe.json"), "w"), separators=(",", ":")); return {k: len(v["os"]) for k, v in out.items()}


if __name__ == "__main__":
    ms = {"guitare": finish(guitare(), wall=True), "basse": finish(basse(), wall=True), "flute": finish(flute_(), wall=True), "baguette": finish(baguette(), wall=True)}
    print("groupe", save_static(os.path.join(OUT, "groupe.glb"), ms), "gestes", gestes())
