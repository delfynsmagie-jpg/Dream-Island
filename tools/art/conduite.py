"""Postures de conduite de l'avatar : trottinette, velo, rollers, skateboard, voiture et moto de course.

Les mains tiennent le guidon et les pieds suivent les pedales grace a une petite resolution numerique
(cinematique inverse), image par image. Sortie : assets/models/conduite.glb (squelette + animations, sans modele).

Usage : python tools/art/conduite.py
"""
import os
import sys

import numpy as np
from scipy.optimize import minimize

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from meshlib import *  # noqa: E402,F403
import anims  # noqa: E402
from anims import PI2, Pose, bump  # noqa: E402
from avatar import RIG, HE, WR, mx  # noqa: E402
from vehicules import GUIDON, PEDALIER, PLATEAU, SELLE  # noqa: E402
from bolides import ASSISE, CALE, GUIDON_M, R_MOTO, SELLE_M, VOLANT  # noqa: E402

PALM = (HE - WR) * 0.55


def rot(rx, ry, rz):
    a, b, c = np.radians([rx, ry, rz]); ca, sa, cb, sb, cc, sc = np.cos(a), np.sin(a), np.cos(b), np.sin(b), np.cos(c), np.sin(c)
    X = np.array([[1, 0, 0], [0, ca, -sa], [0, sa, ca]]); Y = np.array([[cb, 0, sb], [0, 1, 0], [-sb, 0, cb]]); Z = np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])
    return Y @ X @ Z


def fk(p, bone):
    """Position et orientation d'un os dans la pose p."""
    ch = []; i = RIG.idx[bone]
    while i >= 0: ch.append(i); i = RIG.parent[i]
    R, q = np.eye(3), np.zeros(3)
    for i in reversed(ch):
        pa = RIG.parent[i]; o = RIG.pos[i] - (RIG.pos[pa] if pa >= 0 else 0); n = RIG.names[i]
        if n == "Hips": o = o + np.array(p["_hips"])
        q = q + R @ o; R = R @ rot(*p.get(n, (0, 0, 0)))
    return R, q


def hand(p, side):
    R, q = fk(p, side + "Hand"); return q + R @ (PALM if side == "Left" else mx(PALM))


def reach(p, side, target, start, keep=0.0004):
    """Pose le bras pour que la paume touche `target` ; `start` = (avant, ecart, torsion, coude, rentre)."""
    s0 = np.array(start, float)

    def cost(x):
        p.arm(side, x[0], x[1], x[2], np.clip(x[3], 2, 130), 0, fold=x[4])
        return np.sum((hand(p, side) - target) ** 2) * 60 + keep * np.sum(((x - s0) / 30) ** 2) + 0.02 * max(0, 2 - x[3])
    r = minimize(cost, s0, method="Nelder-Mead", options=dict(maxiter=420, xatol=0.05, fatol=1e-7)); cost(r.x); return r.x


def step(p, side, target, start, sole=0.0, yaw=6.0):
    """Pose la jambe pour que la cheville arrive en `target`, semelle inclinee de `sole` degres (pointe vers le bas > 0)."""
    s0 = np.array(start, float); pitch = p.get("Hips", (0, 0, 0))[0]

    def cost(x):
        k = np.clip(x[1], 1, 150); p.leg(side, x[0], k, 0, x[2], yaw); _, q = fk(p, side + "Foot")
        return np.sum((q - target) ** 2) * 60 + 0.0002 * np.sum(((x - s0) / 40) ** 2) + 0.02 * max(0, 1 - x[1])
    r = minimize(cost, s0, method="Nelder-Mead", options=dict(maxiter=320, xatol=0.05, fatol=1e-7)); k = np.clip(r.x[1], 1, 150)
    p.leg(side, r.x[0], k, pitch - r.x[0] + k - sole, r.x[2], yaw); return r.x


MEM = {}


def warm(key, fn, start):
    MEM[key] = fn(MEM.get(key, start)); return MEM[key]


ANK = 0.055                                                                     # hauteur de la cheville au-dessus de la semelle


# ------------------------------------------------------------------------------------------------ trottinette
def trott(t, T, push=0.0):
    p = Pose(); a = PI2 * t / T; b = np.sin(a)
    p.hips(0.004 + 0.012 * push, -0.020 - 0.016 * push + 0.003 * b, -0.030); p.add("Hips", 4 + 5 * push, 6); p.add("Spine", 4 + 3 * push, -3); p.add("Chest", 3, -3); p.add("Head", -8 - 5 * push, 0, 1.5 * b)
    warm("tl", lambda s: step(p, "Left", np.array([0.026, ANK, 0.045]), s, 0, 8), (16, 22, -4))
    if push <= 0: warm("tr", lambda s: step(p, "Right", np.array([-0.026, ANK + 0.012, -0.120]), s, 10, -12), (-12, 24, -4))
    else:
        ph = (t / T) % 1.0; back = 0.5 - 0.5 * np.cos(PI2 * np.clip(ph / 0.55, 0, 1) / 2); ret = np.clip((ph - 0.55) / 0.45, 0, 1); ret = ret * ret * (3 - 2 * ret)
        z = 0.150 - 0.400 * back * (1 - ret); y = ANK - PLATEAU + 0.012 + 0.085 * np.sin(np.pi * ret); warm("trp", lambda s: step(p, "Right", np.array([-0.092, y, z]), s, 24 * back * (1 - ret), 0), (10, 30, 2))
    for sd, s in (("Left", 1), ("Right", -1)): warm("ta" + sd, lambda q: reach(p, sd, np.array([GUIDON["trottinette"][0] * s, GUIDON["trottinette"][1] - PLATEAU, GUIDON["trottinette"][2]]), q), (52, -30, 0, 30, 4))
    p.tail(6, 10 * b); return p


def velo(t, T, spin=True):
    p = Pose(); a = PI2 * t / T if spin else 0.6; c = np.cos(a); b = np.sin(PI2 * t / T)
    p.hips(0.004 * np.sin(a), SELLE[1] - 0.300 + 0.004 * np.cos(2 * a), SELLE[2] + 0.004); p.add("Hips", 14, 0, 1.6 * np.sin(a)); p.add("Spine", 9); p.add("Chest", 7, 0, -1.2 * np.sin(a)); p.add("Head", -24, 0, -0.8 * np.sin(a))
    for sd, s, o in (("Left", 1, 0.0), ("Right", -1, np.pi)):
        y = PEDALIER[1] + PEDALIER[3] * np.cos(a + o); z = PEDALIER[2] + PEDALIER[3] * np.sin(a + o); warm("v" + sd, lambda q: step(p, sd, np.array([PEDALIER[0] * s, y + ANK + 0.006, z - 0.030]), q, 8 - 10 * np.sin(a + o), 2), (60, 70, 0))
        warm("va" + sd, lambda q: reach(p, sd, np.array([GUIDON["velo"][0] * s, GUIDON["velo"][1], GUIDON["velo"][2]]), q), (56, -26, 0, 26, 4))
    p.tail(10, 8 * b); return p


def patin(t, T):
    """Pas glisse des rollers : une jambe pousse vers l'exterieur, l'autre porte."""
    p = Pose(); ph = t / T; s = np.sin(PI2 * ph); c = np.cos(PI2 * ph)
    p.hips(0.030 * s, -0.042 + 0.006 * np.cos(2 * PI2 * ph), 0.0); p.add("Hips", 15, -7 * s, -4 * s); p.add("Spine", 8, 5 * s, 2.5 * s); p.add("Chest", 5, 8 * s, 2 * s); p.add("Head", -22, -6 * s, -1 * s)
    for sd, k, o in (("Left", 1, 0.0), ("Right", -1, 0.5)):
        q = (ph + o) % 1.0; push = bump(0.50, 0.72, 0.80, 0.98, q); lift = bump(0.70, 0.84, 0.90, 1.0, q)
        x = 0.050 + 0.026 * np.sin(PI2 * ph) * k + 0.105 * push; z = 0.075 - 0.120 * sm01(q / 0.6) - 0.105 * push if q < 0.62 else 0.075 - 0.120 - 0.105 * push + 0.120 * sm01((q - 0.80) / 0.20)
        warm("p" + sd, lambda w: step(p, sd, np.array([x * k, ANK + 0.050 * lift, z]), w, 10 * push, 10 + 22 * push), (24, 40, 2))
    p.arm("Left", -40 * s, -12, 0, 40 - 14 * s, fold=8); p.arm("Right", 40 * s, -12, 0, 40 + 14 * s, fold=8); p.tail(-6, 14 * s); return p


def sm01(x):
    x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)


def patin_repos(t, T):
    p = Pose(); anims.breathe(p, t, T); s = np.sin(PI2 * t / T); p.hips(0.004 * s, -0.016, 0); p.add("Hips", 6); p.add("Spine", 3); p.add("Head", -8, 4 * s)
    for sd, k in (("Left", 1), ("Right", -1)): warm("r" + sd, lambda w: step(p, sd, np.array([0.056 * k, ANK, 0.020 * k + 0.010 * s * k]), w, 0, 14), (14, 22, 2)); p.arm(sd, 12, -4 + 3 * s, 0, 40)
    return p


def skate(t, T, push=0.0):
    """De profil sur la planche : genoux souples, bras en balancier."""
    p = Pose(); s = np.sin(PI2 * t / T); turn = 62 * (1 - push * 0.72)
    p.hips(-0.010 * push, -0.040 - 0.010 * push + 0.005 * s, -0.008); p.add("Hips", 6 + 9 * push, turn, 0); p.add("Spine", 5 + 3 * push, -6 * (1 - push)); p.add("Chest", 3, -12 * (1 - push), 0); p.add("Head", -8 - 8 * push, -(turn - 18 * (1 - push)) * 0.88 if push < 1 else -turn + 2, 2 * s)
    if push <= 0:
        warm("sl", lambda w: stepw(p, "Left", np.array([0.004, ANK, 0.135]), w, 8), (14, 34, 8)); warm("sr", lambda w: stepw(p, "Right", np.array([-0.004, ANK, -0.135]), w, -4), (14, 34, 8))
        p.arm("Left", 8 + 4 * s, 26 + 7 * s, 0, 26); p.arm("Right", 2 - 4 * s, 20 - 7 * s, 0, 30)
    else:
        warm("slp", lambda w: stepw(p, "Left", np.array([0.006, ANK, 0.110]), w, -10), (26, 44, 0)); ph = (t / T) % 1.0; back = sm01(ph / 0.52); ret = sm01((ph - 0.54) / 0.46)
        z = 0.170 - 0.430 * back * (1 - ret); y = ANK - 0.075 + 0.010 + 0.095 * np.sin(np.pi * ret); warm("srp", lambda w: stepw(p, "Right", np.array([-0.112, y, z]), w, -6), (10, 30, 2))
        c = np.cos(PI2 * ph); p.arm("Left", -34 * c, -10, 0, 34); p.arm("Right", 34 * c, -10, 0, 34)
    p.tail(4, 12 * s); return p


def stepw(p, side, target, start, yaw):
    """Comme step, mais la cible est donnee dans le repere du vehicule alors que le bassin est tourne."""
    s0 = np.array(start, float)

    def cost(x):
        k = np.clip(x[1], 1, 150); p.leg(side, x[0], k, 0, x[2], yaw); _, q = fk(p, side + "Foot")
        return np.sum((q - target) ** 2) * 60 + 0.0002 * np.sum(((x - s0) / 40) ** 2) + 0.02 * max(0, 1 - x[1])
    r = minimize(cost, s0, method="Nelder-Mead", options=dict(maxiter=320, xatol=0.05, fatol=1e-7)); k = np.clip(r.x[1], 1, 150); p.leg(side, r.x[0], k, 0, r.x[2], yaw)

    def flat(x):                                                                # semelle a plat sur la planche
        p[side + "Foot"] = (x[0], 0, x[1]); R, _ = fk(p, side + "Foot"); return (1 - R[1, 1]) * 100 + 0.0005 * (x[0] ** 2 + x[1] ** 2) * 0.01
    f = minimize(flat, (pitch0(p) - r.x[0] + k, 0.0), method="Nelder-Mead", options=dict(maxiter=160)); flat(f.x); return r.x


def pitch0(p): return p.get("Hips", (0, 0, 0))[0]


def volant(t, T):
    """Au fond du baquet : les jambes devant, les deux mains sur le volant, la tete qui suit la route."""
    p = Pose(); s = np.sin(PI2 * t / T)
    p.hips(0.002 * s, ASSISE[0] - 0.300 + 0.048 + 0.0025 * np.cos(2 * PI2 * t / T), ASSISE[1]); p.add("Hips", -10); p.add("Spine", 4); p.add("Chest", 5, 0, 0.8 * s); p.add("Head", 1, 2.0 * s, 0.8 * s)
    for sd, k in (("Left", 1), ("Right", -1)):
        warm("w" + sd, lambda q: step(p, sd, np.array([0.062 * k, 0.190, 0.115]), q, -46, 4), (84, 34, 0)); warm("wa" + sd, lambda q: reach(p, sd, np.array([VOLANT[0] * k, VOLANT[1] + 0.012, VOLANT[2] - 0.008]), q), (60, -24, 0, 30, 4))
    p.tail(24, 5 * s); return p


def moto(t, T, arret=False):
    """Couche sur le reservoir, les genoux serres. A l'arret, on se redresse et l'on regarde autour de soi."""
    p = Pose(); s = np.sin(PI2 * t / T); c = np.cos(2 * PI2 * t / T)
    p.hips(0.0, SELLE_M[0] - 0.300 + 0.030 + 0.0020 * c, SELLE_M[1])
    if arret: anims.breathe(p, t, T); p.add("Hips", 8); p.add("Spine", 6); p.add("Chest", 5); p.add("Head", -14, 7 * s)
    else: p.add("Hips", 24, 0, 0.7 * s); p.add("Spine", 13); p.add("Chest", 9, 0, -0.6 * s); p.add("Head", -40, 0, 0.5 * s)
    for sd, k in (("Left", 1), ("Right", -1)):
        warm("m" + sd, lambda q: step(p, sd, np.array([CALE[0] * k, CALE[1] + ANK + 0.012, CALE[2] - 0.004]), q, 22, 6), (62, 92, 6))
        warm("mb" + sd, lambda q: reach(p, sd, np.array([GUIDON_M[0] * k, GUIDON_M[1], GUIDON_M[2]]), q), (58, -26, 0, 26, 4))
    p.tail(14, 7 * s); return p


CLIPS = {
    "trott-loop": (trott, 2.4, 10), "trott_pousse-loop": (lambda t, T: trott(t, T, 1.0), 0.72, 24), "velo-loop": (velo, 0.80, 24), "velo_libre-loop": (lambda t, T: velo(t, T, False), 2.4, 8),
    "patin-loop": (patin, 1.10, 24), "patin_repos-loop": (patin_repos, 2.6, 10), "skate-loop": (skate, 2.0, 12), "skate_pousse-loop": (lambda t, T: skate(t, T, 1.0), 0.80, 24),
    "volant-loop": (volant, 1.6, 10), "moto-loop": (moto, 1.6, 10), "moto_arret-loop": (lambda t, T: moto(t, T, True), 2.6, 8),
}

if __name__ == "__main__":
    g = GLB(); sk, base = g.skeleton(RIG); m = ellipsoid((0.001, 0.001, 0.001), (0, 0.4, 0), 4, 3); m.mat = "vide"; skin_rigid(m, RIG, "Hips"); g.node("vide", g.mesh("vide", [m]), skin=sk)
    for name, (fn, T, fps) in CLIPS.items():
        MEM.clear(); n = max(2, int(round(T * fps))); fr = [fn(T * i / n, T) for i in range(n)]; fr = [fn(T * i / n, T) for i in range(n)]      # second passage : le depart rejoint l'arrivee
        fr.append(dict(fr[0])); err = 0.0
        g.animation(name, RIG, base, n / T, [{k: v for k, v in p.items() if k == "_hips" or k in RIG.idx} for p in fr]); print(name, n, "images")
    g.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "conduite.glb"))
