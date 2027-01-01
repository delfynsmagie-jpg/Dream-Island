"""Mouvements de la 0.25, pour le joueur, ses amis et les habitants : se taper dans la main, se serrer fort, danser a deux, glisser, sauter en
parachute, monter a cheval ou a dos de dragon, jouer a la borne, taper dans un ballon, attraper sa planche. Ecrit data/anims_plus.json, que
scripts/characters/gestes.gd apprend a celui qui en a besoin.      python3 tools/art/mouvements.py"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meshlib import *  # noqa: E402,F403
from anims import PI2, Pose, breathe, bump, sm, up, _base  # noqa: E402
from groupe import euler_quat  # noqa: E402

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")


def tape(t, T):
    """L'elan, la main qui part, le claquement a 0,52 s, et le petit bond de joie."""
    p = _base(Pose(), t); a = bump(0.0, 0.26, 0.40, 0.52, t); b = bump(0.36, 0.52, 0.66, 0.92, t); j = bump(0.60, 0.74, 0.80, 1.02, t)
    p.arm("Right", -18 * a + 118 * b, -26 + 40 * a + 22 * b, 0, 14 + 66 * a + 6 * b, 26 * b); p.arm("Left", -26 * a + 10 * b, -26, 0, 20 + 20 * a)
    p.add("Chest", -6 * a + 6 * b, -14 * a + 16 * b, 0); p.add("Head", -8 * b, 6 * a - 6 * b, 5 * b); p.hips(0, 0.045 * j - 0.022 * a, -0.02 * a + 0.03 * b)
    p.leg("Left", 10 * a + 16 * j, 18 * a + 34 * j, -10 * j, 3, 6); p.leg("Right", -10 * a + 8 * j, 12 * a + 26 * j, -10 * j, 3, 6); p.tail(16 * b, 20 * np.sin(PI2 * t * 3) * b); p.ears(-6 * b); return p


def calin(t, T):
    """Les bras s'ouvrent, puis se referment ; on se balance un peu, la tete sur le cote."""
    p = _base(Pose(), t); breathe(p, t, 3.2); o = bump(0.0, 0.34, 0.50, 0.80, t); k = bump(0.50, 0.86, T - 0.55, T - 0.05, t); s = np.sin(PI2 * (t - 0.8) / 1.2) * k
    for sd in ("Left", "Right"): p.arm(sd, 50 * o + 74 * k, -26 + 64 * o + 14 * k, 0, 14 + 6 * o + 34 * k, 0, fold=34 * k)
    p.add("Hips", 5 * k, 0, 2.5 * s); p.add("Spine", 4 * k); p.add("Chest", -4 * o + 4 * k); p.add("Head", 6 * k, 0, 15 * k + 2 * s); p.hips(0.010 * s, -0.004 * k, 0); p.tail(18 * k, 22 * np.sin(PI2 * t * 2.2) * k); p.ears(10 * k); return p


def duo_danse(t, T):
    """Main dans la main, un pas a gauche, un pas a droite."""
    p = Pose(); a = PI2 * t / T; s, b = np.sin(a), abs(np.sin(2 * a))
    p.hips(0.030 * s, -0.016 + 0.020 * b); p.leg("Left", 6 + 12 * max(0, s), 12 + 28 * max(0, s), -6, 6 + 5 * s, 8); p.leg("Right", 6 + 12 * max(0, -s), 12 + 28 * max(0, -s), -6, 6 - 5 * s, 8)
    p.arm("Left", 66 + 8 * s, -4 + 12 * s, 0, 22 + 6 * b, 0, fold=6); p.arm("Right", 66 - 8 * s, -4 - 12 * s, 0, 22 + 6 * b, 0, fold=6)
    p.add("Hips", 0, 0, 6 * s); p.add("Chest", 0, 5 * s, -4 * s); p.add("Head", -3 * b, 5 * s, 9 * s); p.tail(16, 26 * s); p.ears(-5 * b); return p


def glisse(t, T):
    """Assis sur le toboggan, les bras en l'air."""
    p = Pose(); s, c = np.sin(PI2 * t / T), np.cos(2 * PI2 * t / T)
    p.hips(0, -0.205 + 0.003 * c, 0); p.add("Hips", -16); p.add("Spine", 4); p.add("Head", 4, 3 * s, 3 * s)
    for sd, k in (("Left", 1), ("Right", -1)): p.leg(sd, 92 + 2 * k * s, 16, -8, 5, 4); up(p, sd, 1.0, 96 + 5 * k * s, 16 + 7 * s, 14)
    p.tail(30, 8 * s); p.ears(16); return p


def parachute(t, T):
    """Pendu aux sangles : les mains en haut, les jambes qui flottent."""
    p = Pose(); s, c = np.sin(PI2 * t / T), np.cos(PI2 * t / T)
    for sd, k in (("Left", 1), ("Right", -1)): up(p, sd, 1.0, 98 + 2 * k * s, 10, 10); p.leg(sd, 14 + 9 * k * s, 22 + 7 * k * c, 26, 5, 5)
    p.add("Hips", 5, 2 * s, 2 * c); p.add("Head", 7, 5 * s, 2 * s); p.tail(-14, 10 * s); p.ears(-14); return p


def cheval(t, T, vite=False):
    """A califourchon : les jambes ecartees, les mains sur l'encolure. Au galop, le dos accompagne."""
    p = Pose(); a = PI2 * t / T; s, b = np.sin(a), np.sin(a) if vite else 0.25 * np.sin(a)
    p.hips(0, (0.022 if vite else 0.004) * (0.5 + 0.5 * b), 0); p.add("Hips", 10 + 5 * b if vite else 2); p.add("Spine", 5 - 3 * b if vite else 1); p.add("Chest", 5 - 3 * b if vite else 1); p.add("Head", (-15 + 2 * b) if vite else -3, 0 if vite else 6 * s, 0)
    for sd in ("Left", "Right"): p.leg(sd, 66 + 3 * b, 74 + 5 * b, 4, 30, 14); p.arm(sd, 52 + (7 * b if vite else 2 * s), -30, 0, 30 - (7 * b if vite else 0), 0, fold=20)
    p.tail(20 + 12 * b, 6 * s); p.ears(12 if vite else 0); return p


def borne(t, T):
    """Devant la borne d'arcade : une main sur le manche, l'autre qui tape sur les boutons."""
    p = Pose(); breathe(p, t, T, 0.6); a = PI2 * t / T; w = abs(np.sin(4 * a)); m = np.sin(a) * np.cos(2 * a)
    p.arm("Left", 52, -24 + 9 * m, 0, 62 + 5 * m, 0, fold=14 + 8 * m); p.arm("Right", 52, -24, 0, 58 + 13 * w, 10 * w, fold=16)
    p.add("Spine", 6); p.add("Head", 6 + 2 * w, 5 * m, 5 * m); p.leg("Left", 6, 10, 0, 5, 8); p.leg("Right", -4, 8 + 8 * max(0, m), 0, 5, 8); p.hips(0.012 * m, -0.010); p.tail(12, 20 * m); return p


def tir(t, T):
    """Un grand coup de pied dans le ballon."""
    p = _base(Pose(), t); a = bump(0.0, 0.14, 0.17, 0.25, t); b = bump(0.18, 0.28, 0.34, T, t)
    p.leg("Right", -46 * a + 72 * b, 66 * a + 8 * b, -10 * a - 18 * b, 3, 6); p.leg("Left", 8 * a - 6 * b, 14 * a + 8 * b, 0, 4, 8)
    p.arm("Left", 40 * a - 30 * b, 10 * (a + b), 0, 24); p.arm("Right", -34 * a + 46 * b, 10 * (a + b), 0, 24); p.add("Hips", 6 * a - 14 * b); p.add("Chest", 0, 10 * a - 12 * b); p.add("Head", 8 * a + 2 * b); p.hips(0, -0.012 * a, 0.02 * b); p.tail(18 * b, 0); return p


def planche(t, T):
    """En l'air, on attrape sa planche : tout le monde se plie, une main dessous, l'autre au ciel."""
    p = _base(Pose(), t); k = bump(0.0, 0.16, T - 0.18, T, t)
    for sd in ("Left", "Right"): p.leg(sd, 78 * k, 104 * k, 10 * k, 6, 8)
    p.hips(0, -0.030 * k); p.add("Hips", 14 * k); p.add("Spine", 10 * k); p.arm("Right", 66 * k, -30, 0, 14 + 4 * k); up(p, "Left", k, 96, 12, 16); p.add("Head", -12 * k, 0, 8 * k); p.tail(30 * k, 0); return p


def cuisine(t, T):
    """Une main tient la poele, l'autre remue, et le nez hume."""
    p = Pose(); breathe(p, t, T, 0.6); a = PI2 * t / T; s, c = np.sin(2 * a), np.cos(2 * a)
    p.arm("Left", 50, -24, 0, 62, 0, fold=8); p.arm("Right", 54 + 5 * s, -24 + 6 * c, 0, 52 + 7 * c, 0, fold=22 + 8 * s); p.add("Spine", 5); p.add("Head", 10 + 2 * s, 0, 4 * np.sin(a)); p.leg("Left", 0, 4, 0, 4, 8); p.leg("Right", 0, 4 + 5 * abs(np.sin(a)), 0, 4, 8); p.tail(10, 16 * np.sin(a)); return p


def bravo_haut(t, T):
    """Les deux bras au ciel, en sautillant : pour les mariages, les buts et les feux d'artifice."""
    p = Pose(); a = PI2 * t / T; h = abs(np.sin(a)); w = np.sin(2 * a)
    for sd, k in (("Left", 1), ("Right", -1)): up(p, sd, 1.0, 92 + 8 * w * k, 18 + 12 * h, 16); p.leg(sd, 6 + 14 * h, 12 + 28 * h, -10 * h, 4, 6)
    p.hips(0, 0.060 * h - 0.012); p.add("Head", -10, 0, 5 * w); p.tail(24, 30 * w); p.ears(-6 * h); return p


def equilibre(t, T):
    """Sur la glace, l'elan continue tout seul : les bras ecartes, les genoux un peu plies, et l'on tangue."""
    p = Pose(); a = PI2 * t / T; s, c = np.sin(a), np.sin(2 * a + 0.6)
    for sd, k in (("Left", 1), ("Right", -1)): up(p, sd, 1.0, 44 + 15 * k * s + 5 * c, 20 + 5 * c, 10); p.leg(sd, 16 - 12 * k + 3 * s, 24 + 5 * c, -6, 9, 12)
    p.hips(0.012 * s, -0.022 + 0.005 * c, 0); p.add("Hips", 6, 0, 4 * s); p.add("Chest", 0, 4 * s, -7 * s); p.add("Head", -2, -4 * s, 6 * s); p.tail(20, 22 * c); p.ears(6 * c); return p


def patine(t, T):
    """Un grand pas a gauche, un grand pas a droite, le buste penche : on patine."""
    p = Pose(); a = PI2 * t / T; s = np.sin(a); g, d = max(0.0, s), max(0.0, -s)
    p.leg("Left", 20 - 52 * g ** 0.8, 26 + 20 * g, -16 * g, 6 + 22 * g, 10); p.leg("Right", 20 - 52 * d ** 0.8, 26 + 20 * d, -16 * d, 6 + 22 * d, 10)
    p.arm("Left", -46 * s, 4, 0, 26 + 10 * d, 0); p.arm("Right", 46 * s, 4, 0, 26 + 10 * g, 0); p.hips(-0.040 * s, -0.030 + 0.012 * abs(s), 0.01); p.add("Hips", 15, 9 * s, 6 * s); p.add("Spine", 6); p.add("Chest", 3, -12 * s, 0); p.add("Head", -15, 3 * s, -4 * s); p.tail(26, 24 * s); p.ears(10); return p


#  nom : [fonction, duree, images, en boucle]
TOUS = {"tape": [tape, 1.10, 33, 0], "calin": [calin, 2.60, 52, 0], "duo_danse": [duo_danse, 1.60, 32, 1], "glisse": [glisse, 1.20, 18, 1], "parachute": [parachute, 2.40, 24, 1],
        "cheval": [cheval, 3.0, 24, 1], "galop": [lambda t, T: cheval(t, T, True), 0.52, 16, 1], "borne": [borne, 2.0, 40, 1], "tir": [tir, 0.62, 24, 0], "planche": [planche, 0.90, 24, 0], "cuisine": [cuisine, 2.0, 30, 1], "hourra": [bravo_haut, 1.0, 24, 1],
        "equilibre": [equilibre, 1.50, 30, 1], "patine": [patine, 1.30, 30, 1]}

if __name__ == "__main__":
    out = {}
    for nom, (fn, T_, n, boucle) in TOUS.items():
        F_ = [fn(T_ * i / n, T_) for i in range(n + 1)]; d = {}
        for b in sorted({k for p in F_ for k in p if k != "_hips"}):
            q = np.array([euler_quat(*p.get(b, (0, 0, 0))) for p in F_])
            for i in range(1, len(q)):
                if np.dot(q[i], q[i - 1]) < 0: q[i] = -q[i]
            d[b] = np.round(q, 4).tolist() if np.abs(q - q[0]).max() > 1e-4 else np.round(q[[0, -1]], 4).tolist()
        out[nom] = dict(duree=T_, boucle=boucle, os=d, hanches=np.round([p["_hips"] for p in F_], 4).tolist())
    json.dump(out, open(os.path.join(DATA, "anims_plus.json"), "w"), separators=(",", ":")); print({k: len(v["os"]) for k, v in out.items()}, os.path.getsize(os.path.join(DATA, "anims_plus.json")) // 1024, "Ko")
