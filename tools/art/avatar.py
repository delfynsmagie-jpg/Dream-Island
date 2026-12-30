"""Genere l'avatar du joueur : corps, tetes, coiffures, vetements, chaussures, chapeaux, accessoires.

Sorties :
  assets/models/avatar_body.glb  pieces deformables (squelette DreamRig + animations)
  assets/models/avatar_head.glb  pieces rigides fixees a la tete (origine = os Head)
Les couleurs de sommets des vetements sont des masques : R = lisere, G = detail clair, B = detail fonce.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from anims import build_animations  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models")
os.makedirs(OUT, exist_ok=True)

# --------------------------------------------------------------------------- squelette commun
A = np.radians(42)
ARM = np.array([np.sin(A), -np.cos(A), 0.0])
SH = np.array([0.086, 0.553, 0.0]); EL = SH + ARM * 0.105; WR = EL + ARM * 0.098 + np.array([0, 0, 0.004]); HE = WR + ARM * 0.062
HIP = np.array([0.054, 0.322, 0.0]); KN = np.array([0.060, 0.185, 0.004]); AN = np.array([0.062, 0.055, -0.004]); TO = np.array([0.066, 0.02, 0.07])


def mx(p):
    return np.array([-p[0], p[1], p[2]])


def humanoid_bones():
    b = [("Root", None, (0, 0, 0)), ("Hips", "Root", (0, 0.345, 0)), ("Spine", "Hips", (0, 0.405, 0)),
         ("Chest", "Spine", (0, 0.475, 0)), ("Neck", "Chest", (0, 0.575, 0)), ("Head", "Neck", (0, 0.607, 0))]
    for s, f in (("Left", lambda p: p), ("Right", mx)):
        b += [(s + "Shoulder", "Chest", f(np.array([0.035, 0.556, 0]))), (s + "UpperArm", s + "Shoulder", f(SH)),
              (s + "LowerArm", s + "UpperArm", f(EL)), (s + "Hand", s + "LowerArm", f(WR)),
              (s + "UpperLeg", "Hips", f(HIP)), (s + "LowerLeg", s + "UpperLeg", f(KN)), (s + "Foot", s + "LowerLeg", f(AN))]
    return b


RIG = Rig(humanoid_bones())
SEG_TORSO = {"Hips": ((0, 0.30, 0), (0, 0.385, 0), 0.10), "Spine": ((0, 0.40, 0), (0, 0.46, 0), 0.10),
             "Chest": ((0, 0.48, 0), (0, 0.56, 0), 0.10)}


def seg_arm(s):
    f = (lambda p: p) if s == "Left" else mx
    return {s + "UpperArm": (f(SH + ARM * 0.012), f(EL), 0.034), s + "LowerArm": (f(EL + ARM * 0.004), f(WR), 0.030),
            s + "Hand": (f(WR + ARM * 0.004), f(HE), 0.032)}


def seg_leg(s):
    f = (lambda p: p) if s == "Left" else mx
    return {s + "UpperLeg": (f(HIP), f(KN), 0.050), s + "LowerLeg": (f(KN + np.array([0, -0.004, 0])), f(AN), 0.042),
            s + "Foot": (f(AN), f(TO), 0.040)}


SEG_ALL = {**SEG_TORSO, **seg_arm("Left"), **seg_arm("Right"), **seg_leg("Left"), **seg_leg("Right")}


def skin_side(m, segs_l, segs_r, extra=None, power=4.0):
    """Poids separes gauche/droite pour eviter qu'une jambe tire l'autre."""
    out = skin(m.copy(), RIG, {**segs_l, **segs_r, **(extra or {})}, power)
    return out


# --------------------------------------------------------------------------- UV metriques des tissus
def cloth_uv(m, arms=True, legs=False):
    """UV en metres : le long du corps pour les rayures, autour pour les motifs. Coutures dupliquees."""
    fc = m.v[m.f].mean(1)
    part = np.zeros(len(m.f), int)
    if arms:
        for k, f in ((1, lambda p: p), (2, mx)):
            a, b = f(SH), f(HE)
            t = ((fc - a) @ (b - a)) / ((b - a) @ (b - a))
            d = np.linalg.norm(fc - (a + np.clip(t, 0, 1)[:, None] * (b - a)), axis=1)
            part[(t > 0.02) & (d < 0.075) & (np.abs(fc[:, 0]) > 0.092)] = k
    if legs:
        part[(fc[:, 1] < 0.30) & (fc[:, 0] > 0)] = 3
        part[(fc[:, 1] < 0.30) & (fc[:, 0] <= 0)] = 4
    V, U, FF, SRC = [], [], [], []
    cache = {}
    for fi, tri in enumerate(m.f):
        p = part[fi]
        c = fc[fi]
        if p == 0:
            ctr = lambda q: (q[0], q[2]); r = 0.095
        elif p in (1, 2):
            s = 1 if p == 1 else -1
            ax = np.array([ARM[0] * s, ARM[1], 0]); o = SH * np.array([s, 1, 1])
            e1 = np.array([-ax[1], ax[0], 0]) * s; r = 0.045
            ctr = lambda q: (np.dot(q - o, e1), q[2])
        else:
            s = 1 if p == 3 else -1; r = 0.05
            ctr = lambda q: (q[0] - 0.058 * s, q[2])
        a0 = np.arctan2(*ctr(c))
        ids = []
        for vi in tri:
            q = m.v[vi]
            an = np.arctan2(*ctr(q))
            while an - a0 > np.pi: an -= 2 * np.pi
            while an - a0 < -np.pi: an += 2 * np.pi
            vv = (np.dot(q - o, ax) + 2.45) if p in (1, 2) else q[1]          # les manches, loin de la poitrine : un dessin ne s'y pose pas
            key = (vi, p, round(an, 4))
            if key not in cache:
                cache[key] = len(SRC); SRC.append(vi); U.append((an * r, vv))
            ids.append(cache[key])
        FF.append(ids)
    SRC = np.array(SRC)
    r = Mesh(m.v[SRC], FF, m.n[SRC], U, m.c[SRC], m.mat)
    if m.j is not None:
        r.j, r.w = m.j[SRC], m.w[SRC]
    return r


def flare(p, y0, y1, r0, r1, zs=0.83):
    """Tronc de cone (ourlet evase) : rayon r0 en haut (y0), r1 en bas (y1)."""
    rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / F32(zs)) ** 2)
    t = np.clip((y0 - p[:, 1]) / (y0 - y1), 0, 1)
    return np.maximum((rad - (r0 + (r1 - r0) * t)) * F32(0.88), np.maximum(p[:, 1] - F32(y0), F32(y1) - p[:, 1])).astype(F32)


MAIN, TRIM, LIGHT, DARK = (0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1)


# --------------------------------------------------------------------------- corps
def torso(p, grow=0.0, y0=0.34, y1=0.520, r0=0.094, r1=0.082, zs=0.84):
    q = p * np.array([1, 1, 1 / zs], F32)
    return sd_capsule(q, (0, y0, 0), (0, y1, 0), r0 + grow, r1 + grow) * zs


def arm(p, s, r0, r1, r2, end=1.0):
    f = (lambda q: q) if s > 0 else mx
    a, b, c = f(SH), f(EL), f(WR)
    d = sd_capsule(p, a, b, r0, r1)
    if end > 0.5:
        d = smin(d, sd_capsule(p, b, b + (c - b) * min(1.0, (end - 0.5) * 2), r1, r2), 0.01)
    return d


def cut_arm(p, s, dist):
    f = (lambda q: q) if s > 0 else mx
    n = ARM * np.array([s, 1, 1]); o = f(SH)
    return (p - _pp(o + n * dist)) @ _pp(n)


def _pp(x):
    return np.asarray(x, F32)


def body_skin():
    def fn(p):
        d = sd_capsule(p, (0, 0.54, -0.002), (0, 0.67, 0.0), 0.046, 0.043)
        d = smin(d, sd_ellipsoid(p, (0, 0.545, 0), (0.088, 0.035, 0.060)), 0.03)
        for s in (1, -1):
            f = (lambda q: q) if s > 0 else mx
            a = arm(p, s, 0.0345, 0.0315, 0.0275)
            h = f(WR + ARM * 0.034 + np.array([0, 0, 0.002]))
            q = (p - _pp(h)) @ np.asarray([[ARM[0] * s, -ARM[1] * s, 0], [ARM[1], ARM[0], 0], [0, 0, 1]], F32)
            hand = sd_ellipsoid(q, (0, 0, 0), (0.039, 0.026, 0.033))
            thumb = sd_capsule(p, f(WR + ARM * 0.018 + np.array([-0.006, 0.0, 0.022])), f(WR + ARM * 0.046 + np.array([-0.008, 0.004, 0.036])), 0.0125, 0.0115)
            a = smin(a, smin(hand, thumb, 0.012), 0.014)
            d = np.minimum(d, a)
            l = sd_capsule(p, f(HIP), f(KN), 0.050, 0.0405)
            l = smin(l, sd_capsule(p, f(KN), f(AN), 0.0405, 0.0345), 0.012)
            l = smin(l, sd_ellipsoid(p, f(np.array([0.064, 0.030, 0.022])), (0.036, 0.027, 0.056)), 0.02)
            d = np.minimum(d, l)
        return d
    m = sdf_mesh(fn, (-0.30, 0.0, -0.09), (0.30, 0.68, 0.10), 0.0065, 2600, "skin", (1, 1, 1), ao=0.05)
    segs = {**{k: v for k, v in SEG_ALL.items() if k not in ("Hips", "Spine")},
            "Neck": ((0, 0.585, 0), (0, 0.625, 0), 0.045), "Head": ((0, 0.655, 0), (0, 0.70, 0), 0.045),
            "Chest": ((0, 0.50, 0), (0, 0.555, 0), 0.07)}
    m.uv2 = np.stack(limb_params(m.v), 1).astype(F32) + 1.0; arm_, leg_ = m.v[:, 0] ** 2 > 0.0081, m.v[:, 1] < 0.36
    m.uv2[~(arm_ & ~leg_ & (m.v[:, 1] < 0.60)), 0] = 0; m.uv2[~leg_ | (np.abs(m.v[:, 0]) > 0.125), 1] = 0
    return skin(m, RIG, segs, 5)


def limb_params(v):
    """Position le long du bras (0 epaule, 1 poignet) et de la jambe (0 hanche, 1 cheville)."""
    q = np.asarray(v, float).copy(); q[:, 0] = np.abs(q[:, 0]); a, l = WR - SH, AN - HIP
    return (q - SH) @ a / (a @ a), (q - HIP) @ l / (l @ l)


def coverage(ms):
    """Jusqu'ou un vetement couvre les bras et les jambes, et d'ou part une chaussure."""
    v = np.concatenate([m.v for m in ms]); j = np.concatenate([m.j[np.arange(len(m.v)), np.argmax(m.w, 1)] for m in ms]); names = np.array(RIG.names)[j]; ta, tl = limb_params(v)
    a = np.array([("Arm" in n or "Hand" in n) for n in names]); l = np.array([("Leg" in n or "Foot" in n) for n in names])
    return [round(float(np.percentile(ta[a], 98)), 3) if a.sum() > 30 else 0.0, round(float(np.percentile(tl[l], 97)), 3) if l.sum() > 30 else 0.0, round(float(np.percentile(tl[l], 4)), 3) if l.sum() > 30 else 9.0]


HC = np.array([0, 0.845, 0.004]); HR = np.array([0.224, 0.206, 0.206])


def head_sdf(p, grow=0.0):
    d = sd_ellipsoid(p, HC, HR + grow)
    d = smin(d, sd_ellipsoid(p, (0, 0.785, 0.014), np.array([0.208, 0.146, 0.190]) + grow), 0.10)
    return d


def head_mesh():
    def fn(p):
        d = head_sdf(p)
        d = smin(d, sd_ellipsoid(p, (0, 0.788, 0.214), (0.0185, 0.0145, 0.0185)), 0.010)
        for s in (1, -1):
            e = sd_ellipsoid(p, (0.224 * s, 0.822, -0.006), (0.021, 0.040, 0.031))
            e = smax(e, -sd_ellipsoid(p, (0.246 * s, 0.824, 0.008), (0.014, 0.026, 0.018)), 0.01)
            d = smin(d, e, 0.016)
        return d
    m = sdf_mesh(fn, (-0.26, 0.62, -0.22), (0.26, 1.06, 0.24), 0.0075, 2600, "head", (1, 1, 1), ao=0.05)
    face_uv(m)
    return m


def face_uv(m, y0=0.625, size=0.44):
    m.uv = np.stack([m.v[:, 0] / size + 0.5, 1.0 - (m.v[:, 1] - y0) / size], 1).astype(F32)
    # masque "avant du visage" dans le rouge ; la teinte de peau vient du shader
    front = smoothstep(0.02, 0.09, m.v[:, 2])
    m.c[:, 0] = front
    # rougeur douce sur les oreilles et le nez
    ear = smoothstep(0.215, 0.245, np.abs(m.v[:, 0]))
    nose = np.exp(-((m.v[:, 0] / 0.018) ** 2 + ((m.v[:, 1] - 0.788) / 0.015) ** 2)) * (m.v[:, 2] > 0.15)
    m.c[:, 1] = np.clip(ear * 0.9 + nose, 0, 1)
    m.c[:, 2] = 0
    return m


# --------------------------------------------------------------------------- coiffures
def on_head(theta, phi, off=0.0):
    t, f = np.radians(theta), np.radians(phi)
    return HC + (HR + off) * np.array([np.cos(f) * np.sin(t), np.sin(f), np.cos(f) * np.cos(t)])


def cap(p, grow=0.016, y=0.935, z=0.165, slope=(0.575, 0.818), k=0.02):
    d = head_sdf(p, grow)
    return smax(d, sd_plane(p - _pp((0, y, z)), (0, -slope[0], slope[1]), 0.0), k)


def lock(p, pts, r, prof=(0.75, 1.0, 0.85, 0.5, 0.12), n=9):
    return sd_tube(p, pts, [r * q for q in prof], n)


def fringe(p, specs, k=0.008):
    """Meches de frange : (theta depart, theta arrivee, hauteur d'arrivee, rayon)."""
    d = None
    for t0, t1, y1, r in specs:
        a = on_head(t0, 62, 0.006); b = on_head((t0 + t1) / 2, 38, 0.020)
        ph = np.degrees(np.arcsin(np.clip((y1 - HC[1]) / HR[1], -0.95, 0.95)))
        c = on_head(t1, ph, 0.018)
        s = lock(p, [a, b, c], r)
        d = s if d is None else smin(d, s, k)
    return d


def hair_styles():
    H = {}

    def court(p):
        d = cap(p, 0.018)
        d = smin(d, fringe(p, [(-38, -52, 0.885, 0.040), (-20, -34, 0.905, 0.043), (2, -13, 0.898, 0.044), (18, 10, 0.912, 0.043), (34, 34, 0.895, 0.041), (46, 56, 0.875, 0.036)]), 0.012)
        for t, ph, L in ((70, 10, .06), (105, 0, .06), (140, -8, .06), (180, -10, .06), (-140, -8, .06), (-105, 0, .06), (-70, 10, .06)):
            a = on_head(t, ph + 28, 0.004); b = on_head(t, ph, 0.020); c = on_head(t, ph - 24, 0.012)
            d = smin(d, lock(p, [a, b, c], 0.046), 0.010)
        for (x, y, z), (x2, y2, z2) in (((0.02, 1.045, 0.02), (0.07, 1.115, 0.05)), ((-0.05, 1.04, -0.02), (-0.09, 1.105, 0.0)), ((0.03, 1.03, -0.09), (0.03, 1.095, -0.13))):
            d = smin(d, lock(p, [(x, y, z), ((x + x2) / 2, (y + y2) / 2 + 0.012, (z + z2) / 2), (x2, y2, z2)], 0.044), 0.018)
        return d
    H["court"] = (court, 2000)

    def carre(p):
        d = cap(p, 0.022)
        vol = sd_ellipsoid(p, (0, 0.80, -0.045), (0.258, 0.205, 0.205))
        vol = smax(vol, -(p[:, 1] - F32(0.668)), 0.03)
        vol = smax(vol, sd_plane(p - _pp((0, 0.80, 0.075)), (0, 0.0, 1.0), 0.0), 0.02)
        d = smin(d, vol, 0.03)
        d = smin(d, fringe(p, [(-44, -46, 0.888, 0.040), (-26, -27, 0.884, 0.042), (-8, -9, 0.882, 0.043), (9, 9, 0.882, 0.043), (26, 27, 0.884, 0.042), (44, 46, 0.888, 0.040)], 0.006), 0.010)
        for s in (1, -1):
            d = smin(d, lock(p, [on_head(62 * s, 30, 0.012), (0.242 * s, 0.82, 0.070), (0.226 * s, 0.712, 0.078)], 0.046, (0.8, 1, 1.0, 0.95, 0.72)), 0.014)
        return d
    H["carre"] = (carre, 2000)

    def queue(p):
        d = cap(p, 0.015)
        d = smin(d, fringe(p, [(-48, -62, 0.86, 0.036), (-34, -46, 0.90, 0.040), (-14, -30, 0.915, 0.044), (10, -8, 0.925, 0.046), (30, 20, 0.92, 0.044), (46, 48, 0.89, 0.040), (54, 66, 0.85, 0.034)]), 0.012)
        d = smin(d, sd_tube(p, [(0, 0.985, -0.175), (0, 1.01, -0.27), (0.015, 0.90, -0.335), (0.0, 0.74, -0.30), (0.02, 0.64, -0.325)], [0.030, 0.066, 0.078, 0.058, 0.008], 14), 0.012)
        d = smin(d, sd_tube(p, [(0.01, 0.985, -0.18), (0.05, 0.99, -0.275), (0.055, 0.85, -0.32), (0.035, 0.72, -0.265)], [0.02, 0.045, 0.045, 0.006], 10), 0.006)
        return d
    H["queue"] = (queue, 2100)

    def chignons(p):
        d = cap(p, 0.015)
        d = smin(d, fringe(p, [(-10, -46, 0.875, 0.040), (-6, -30, 0.905, 0.042), (6, 30, 0.905, 0.042), (10, 46, 0.875, 0.040), (-14, -60, 0.835, 0.034), (14, 60, 0.835, 0.034)]), 0.010)
        for s in (1, -1):
            c = np.array([0.148 * s, 1.052, -0.035])
            b = sd_ellipsoid(p, c, (0.080, 0.074, 0.080))
            q = p - _pp(c)
            an = np.arctan2(q[:, 1], q[:, 0] * s)
            b = b - 0.0026 * np.sin(an * 5 + q[:, 2] * 30)
            d = smin(d, b, 0.010)
        return d
    H["chignons"] = (chignons, 2200)

    def long(p):
        d = cap(p, 0.020)
        back = sd_ellipsoid(p, (0, 0.735, -0.105), (0.232, 0.285, 0.135))
        back = back - 0.006 * np.sin(p[:, 0] * 60) * smoothstep(0.92, 0.75, p[:, 1])
        back = smax(back, -(p[:, 1] - F32(0.50)), 0.05)
        d = smin(d, back, 0.04)
        d = smin(d, fringe(p, [(6, -40, 0.885, 0.042), (4, -24, 0.915, 0.044), (8, 14, 0.925, 0.042), (14, 34, 0.905, 0.044), (20, 50, 0.875, 0.040)]), 0.010)
        for s in (1, -1):
            d = smin(d, sd_tube(p, [on_head(58 * s, 30, 0.012), (0.238 * s, 0.80, 0.082), (0.212 * s, 0.69, 0.092), (0.176 * s, 0.60, 0.088), (0.160 * s, 0.515, 0.100)], [0.034, 0.042, 0.042, 0.036, 0.006], 12), 0.010)
            d = smin(d, sd_tube(p, [on_head(80 * s, 20, 0.012), (0.255 * s, 0.78, 0.020), (0.222 * s, 0.64, 0.012), (0.205 * s, 0.50, -0.01)], [0.034, 0.048, 0.050, 0.010], 12), 0.010)
        return d
    H["long"] = (long, 2400)

    rng = np.random.default_rng(5)
    curls = []
    for i in range(300):
        v = rng.normal(size=3); v /= np.linalg.norm(v)
        if v[1] < -0.35 or (v[2] > 0.34 and v[1] < 0.50) or (v[2] > 0.0 and v[1] < 0.05):
            continue
        if all(np.linalg.norm(v - c) > 0.40 for c, _ in curls):
            curls.append((v, rng.uniform(0.064, 0.082)))

    def boucles(p):
        d = cap(p, 0.024)
        for v, r in curls:
            d = smin(d, sd_sphere(p, HC + v * (HR + 0.030), r), 0.012)
        for t, y in ((-34, 0.93), (-12, 0.945), (12, 0.945), (34, 0.93)):
            ph = np.degrees(np.arcsin((y - HC[1]) / HR[1]))
            d = smin(d, sd_sphere(p, on_head(t, ph, 0.022), 0.048), 0.010)
        return d
    H["boucles"] = (boucles, 2600)

    def tresses(p):
        d = cap(p, 0.016)
        d = smin(d, fringe(p, [(-36, -44, 0.888, 0.038), (-18, -22, 0.90, 0.041), (0, 0, 0.905, 0.042), (18, 22, 0.90, 0.041), (36, 44, 0.888, 0.038)], 0.006), 0.010)
        for s in (1, -1):
            pts = bezier([(0.215 * s, 0.775, -0.045), (0.232 * s, 0.70, -0.005), (0.195 * s, 0.60, 0.055), (0.168 * s, 0.50, 0.085)], 9)
            for i, q in enumerate(pts[:-1]):
                r = 0.043 - 0.0022 * i
                off = 0.008 * (1 if i % 2 else -1)
                d = smin(d, sd_ellipsoid(p, q + np.array([off, 0, off]), (r, 0.030, r * 0.92)), 0.004)
            d = smin(d, sd_capsule(p, pts[-1] + np.array([0, -0.004, 0]), pts[-1] + np.array([0, -0.045, 0.004]), 0.016, 0.026), 0.004)
        return d
    H["tresses"] = (tresses, 2600)

    def nuage(p):
        d = cap(p, 0.024)
        blobs = [((0.0, 1.035, 0.075), 0.105), ((0.125, 1.01, 0.060), 0.085), ((-0.125, 1.01, 0.060), 0.085), ((0.185, 0.945, -0.02), 0.088), ((-0.185, 0.945, -0.02), 0.088),
                 ((0.10, 1.035, -0.075), 0.105), ((-0.10, 1.035, -0.075), 0.105), ((0.0, 0.98, -0.155), 0.100), ((0.13, 0.90, -0.135), 0.090), ((-0.13, 0.90, -0.135), 0.090), ((0.0, 0.865, -0.165), 0.085),
                 ((0.02, 1.115, -0.01), 0.088), ((-0.035, 1.165, 0.0), 0.058), ((-0.075, 1.195, 0.005), 0.034), ((-0.10, 1.186, 0.005), 0.018)]
        for c, r in blobs:
            d = smin(d, sd_sphere(p, c, r), 0.022)
        return d
    H["nuage"] = (nuage, 2000)

    def epis(p):
        d = cap(p, 0.016)
        for t, ph, L, r in ((0, 72, .15, .058), (40, 58, .14, .054), (-40, 58, .14, .054), (90, 48, .14, .054), (-90, 48, .14, .054), (140, 45, .14, .054), (-140, 45, .14, .054), (180, 62, .15, .056), (180, 18, .12, .050), (115, 10, .11, .048), (-115, 10, .11, .048), (150, -8, .10, .046), (-150, -8, .10, .046)):
            a = on_head(t, ph, -0.012); n = (a - HC); n /= np.linalg.norm(n)
            tip = a + n * L + np.array([0.0, 0.030, -0.020])
            d = smin(d, lock(p, [a, a + n * L * 0.5 + np.array([0, 0.004, 0]), tip], r, (0.95, 1.0, 0.75, 0.42, 0.06)), 0.012)
        d = smin(d, fringe(p, [(-40, -54, 0.90, 0.036), (-16, -30, 0.925, 0.040), (10, 0, 0.93, 0.040), (36, 48, 0.905, 0.038)]), 0.012)
        return d
    H["epis"] = (epis, 2200)

    def ras(p):
        d = cap(p, 0.0085, 0.955, 0.150, (0.52, 0.854), 0.008)
        return d
    H["ras"] = (ras, 900)

    # ------------------------------------------------------------------ quatre coupes folles, au salon de Belle-Etoile seulement
    def crete(p):
        d = cap(p, 0.010, 0.955, 0.150, (0.52, 0.854), 0.010)
        for k, (ph, L) in enumerate(((58, .150), (78, .190), (100, .205), (122, .190), (144, .165), (166, .125))):
            f_ = np.radians(ph); a = HC + HR * np.array([0, np.sin(f_), np.cos(f_)]); n = np.array([0, np.sin(f_), np.cos(f_) * 0.75]); n /= np.linalg.norm(n); w = 0.012 * (1 if k % 2 else -1)
            d = smin(d, sd_tube(p * _pp((1.25, 1, 1)), [a - n * 0.02, a + n * L * 0.5 + np.array([w, 0, 0]), a + n * L + np.array([w * 1.6, 0.012, -0.034])], [0.058, 0.052, 0.006], 8) / 1.25, 0.012)
        return d
    H["crete"] = (crete, 1900)

    def palmier(p):
        d = cap(p, 0.016)
        d = smin(d, fringe(p, [(-44, -56, 0.875, 0.036), (-24, -34, 0.90, 0.040), (0, -8, 0.915, 0.043), (22, 18, 0.905, 0.041), (42, 52, 0.878, 0.037)]), 0.010)
        d = smin(d, sd_tube(p, [(0, 1.020, -0.030), (0, 1.095, -0.036), (0, 1.140, -0.040)], [0.046, 0.032, 0.040], 7), 0.014)
        for k in range(7):
            q = k * 2 * np.pi / 7 + 0.3; u = np.array([np.sin(q), 0, np.cos(q)]); o = np.array([0, 1.140, -0.040])
            d = smin(d, sd_tube(p, [o, o + u * 0.070 + [0, 0.062, 0], o + u * 0.150 + [0, 0.030, 0], o + u * 0.185 + [0, -0.060, 0]], [0.026, 0.036, 0.030, 0.005], 10), 0.008)
        return d
    H["palmier"] = (palmier, 2400)

    def lion(p):
        d = cap(p, 0.022)
        d = smin(d, fringe(p, [(-20, -58, 0.90, 0.044), (-8, -34, 0.945, 0.046), (6, 8, 0.965, 0.046), (16, 42, 0.940, 0.046), (26, 62, 0.895, 0.044)]), 0.012)
        for ph, n, L, r in ((34, 9, .125, .056), (6, 10, .145, .058), (-24, 9, .130, .054)):
            for k in range(n):
                t = -150 + 300 * (k + 0.5) / n + 180
                if abs((t + 180) % 360 - 180) < 52: continue
                a = on_head(t, ph, -0.006); n_ = a - HC; n_ /= np.linalg.norm(n_); d = smin(d, lock(p, [a, a + n_ * L * 0.55 + np.array([0, 0.010, 0]), a + n_ * L + np.array([0, -0.046, -0.010])], r, (0.95, 1.0, 0.80, 0.46, 0.06)), 0.014)
        return d
    H["lion"] = (lion, 2700)

    def couettes(p):
        d = cap(p, 0.016)
        d = smin(d, fringe(p, [(-4, -46, 0.880, 0.040), (-2, -26, 0.905, 0.042), (4, 26, 0.905, 0.042), (6, 46, 0.880, 0.040), (-8, -62, 0.840, 0.034), (8, 62, 0.840, 0.034)]), 0.010)
        for s in (1, -1):
            d = smin(d, sd_tube(p, [(0.176 * s, 0.985, -0.050), (0.262 * s, 1.030, -0.060), (0.335 * s, 0.930, -0.050), (0.318 * s, 0.780, -0.010), (0.262 * s, 0.665, 0.028)], [0.026, 0.056, 0.066, 0.052, 0.006], 15), 0.010)
            d = smin(d, sd_tube(p, [(0.182 * s, 0.990, -0.060), (0.268 * s, 1.005, -0.110), (0.310 * s, 0.880, -0.105), (0.272 * s, 0.742, -0.060)], [0.02, 0.042, 0.042, 0.006], 10), 0.008)
        return d
    H["couettes"] = (couettes, 2500)

    out = {}
    for name, (fn, tris) in H.items():
        m = sdf_mesh(fn, (-0.42, 0.40, -0.42), (0.42, 1.30, 0.30), 0.0085, tris, "hair", (1, 1, 1), ao=0.05)
        # degrade : racines plus sombres, pointes plus claires (canal rouge)
        m.c[:, 0] = np.clip(smoothstep(0.55, 1.12, m.v[:, 1]), 0, 1)
        m.uv = np.stack([m.v[:, 0], m.v[:, 1]], 1)
        out["hair_" + name] = m
    tie = sweep(np.stack([np.cos(np.linspace(0, 2 * np.pi, 13)) * 0.036, np.sin(np.linspace(0, 2 * np.pi, 13)) * 0.036, np.zeros(13)], 1), 0.012, 6, "accent", (1, 1, 1), caps=False)
    tie.transform(T(0, 0.988, -0.196) @ Rx(-8))
    out["hair_queue"] = [out["hair_queue"], tie]
    ties = []
    for s in (1, -1):
        t = ellipsoid((0.022, 0.012, 0.022), (0.168 * s, 0.508, 0.083), 10, 6, "accent")
        ties.append(t)
    out["hair_tresses"] = [out["hair_tresses"], merge(ties)]
    return out


# --------------------------------------------------------------------------- vetements
def garment(fn, tris, h=0.0065, mask=MAIN, lo=(-0.30, 0.0, -0.17), hi=(0.30, 0.68, 0.17), uv=True, legs=False, segs=None, power=4.5, ao=0.045):
    m = sdf_mesh(fn, lo, hi, h, tris, "cloth", mask, ao=ao)
    skin(m, RIG, segs or SEG_ALL, power)
    return cloth_uv(m, True, legs) if uv else m


HEM = {"LeftUpperLeg": (HIP + np.array([0.012, 0, 0]), KN + np.array([0.012, 0, 0]), 0.021), "RightUpperLeg": (mx(HIP + np.array([0.012, 0, 0])), mx(KN + np.array([0.012, 0, 0])), 0.021)}
SEG_TOP = {**SEG_TORSO, **seg_arm("Left"), **seg_arm("Right"), **HEM}
SEG_BOT = {"Hips": SEG_TORSO["Hips"], "Spine": SEG_TORSO["Spine"], **seg_leg("Left"), **seg_leg("Right")}


def ring(y, rx, rz, r, mask=TRIM, cz=0.0, segs=None, tilt=0.0, seg=20):
    a = np.linspace(0, 2 * np.pi, seg + 1)
    m = sweep(np.stack([np.sin(a) * rx, np.full(seg + 1, y) + np.cos(a) * tilt, cz + np.cos(a) * rz], 1), r, 6, "cloth", mask, caps=False)
    skin(m, RIG, segs or {**SEG_TORSO, "Neck": ((0, 0.585, 0), (0, 0.625, 0), 0.05)}, 4)
    return m


def cuff(s, dist, r, rr, mask=TRIM, seg=14):
    f = 1 if s > 0 else -1
    o = SH + ARM * dist
    e1 = np.array([np.cos(A), np.sin(A), 0]); a = np.linspace(0, 2 * np.pi, seg + 1)
    P = o + np.outer(np.cos(a) * r, e1) + np.outer(np.sin(a) * r, [0, 0, 1])
    P[:, 0] *= f
    m = sweep(P, rr, 6, "cloth", mask, caps=False)
    skin(m, RIG, seg_arm("Left" if s > 0 else "Right"), 5)
    return m


def leg_ring(s, y, r, rr, mask=TRIM, seg=14):
    c = KN if y > 0.12 else AN
    t = np.clip((0.322 - y) / (0.322 - 0.055), 0, 1); cx = (0.054 + 0.008 * t) * s
    a = np.linspace(0, 2 * np.pi, seg + 1)
    m = sweep(np.stack([cx + np.sin(a) * r, np.full(seg + 1, y), np.cos(a) * r], 1), rr, 6, "cloth", mask, caps=False)
    skin(m, RIG, seg_leg("Left" if s > 0 else "Right"), 5)
    return m


def button(x, y, z, r=0.008, mask=LIGHT, segs=None):
    m = ellipsoid((r, r, r * 0.55), (x, y, z), 8, 5, "cloth", mask)
    skin(m, RIG, segs or SEG_TORSO, 4)
    return m


def tops():
    G = {}

    def sleeve(p, s, r0, r1, r2, end, dist, k=0.02):
        a = arm(p, s, r0, r1, r2, 1.0)
        return smax(a, cut_arm(p, s, dist), 0.006)

    def neck_hole(p, d, r=0.054, y=0.60):
        return smax(d, -sd_capsule(p, (0, y - 0.02, 0.004), (0, y + 0.10, 0.004), r), 0.010)

    # t-shirt
    def tee(p):
        d = smin(torso(p, 0.007, 0.345, 0.520), flare(p, 0.45, 0.292, 0.098, 0.124), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0465, 0.0475, 0.047, 0.5, 0.086), 0.022)
        d = smax(d, -(p[:, 1] - F32(0.292)), 0.010)
        return neck_hole(p, d)
    G["tee"] = [garment(tee, 1500, segs=SEG_TOP), ring(0.583, 0.054, 0.052, 0.0085, TRIM, 0.003, tilt=-0.010),
                cuff(1, 0.084, 0.0455, 0.0055), cuff(-1, 0.084, 0.0455, 0.0055)]

    # pull / mariniere a manches longues
    def pull(p):
        d = smin(torso(p, 0.011, 0.345, 0.520), flare(p, 0.45, 0.288, 0.102, 0.122), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0470, 0.0425, 0.0400, 1, 0.196), 0.024)
        d = smax(d, -(p[:, 1] - F32(0.288)), 0.010)
        return neck_hole(p, d)
    G["pull"] = [garment(pull, 1700, segs=SEG_TOP), ring(0.584, 0.055, 0.053, 0.0105, TRIM, 0.003, tilt=-0.010), ring(0.293, 0.1165, 0.097, 0.0098, TRIM, segs=SEG_TOP),
                 cuff(1, 0.192, 0.0355, 0.0095), cuff(-1, 0.192, 0.0355, 0.0095)]

    # sweat a capuche
    def hood(p):
        d = smin(torso(p, 0.016, 0.345, 0.522), flare(p, 0.45, 0.286, 0.108, 0.125), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0510, 0.0460, 0.0430, 1, 0.192), 0.026)
        d = smax(d, -(p[:, 1] - F32(0.286)), 0.012)
        d = neck_hole(p, d, 0.056)
        c = sd_torus(p, (0, 0.585, -0.004), 0.066, 0.024, 1, (1, 1, 0.98))
        c = smin(c, sd_ellipsoid(p, (0, 0.560, -0.092), (0.076, 0.058, 0.036)), 0.03)
        c = smax(c, -sd_ellipsoid(p, (0, 0.625, -0.060), (0.050, 0.050, 0.034)), 0.012)
        d = smin(d, c, 0.010)
        pk = sd_box(p, (0, 0.372, 0.088), (0.052, 0.030, 0.010), 0.009)
        return smin(d, pk, 0.006)
    strings = []
    for s in (1, -1):
        t = sweep(bezier([(0.022 * s, 0.566, 0.074), (0.026 * s, 0.535, 0.092), (0.024 * s, 0.500, 0.096)], 6), [0.0042, 0.0042, 0.0058], 6, "cloth", LIGHT)
        skin(t, RIG, SEG_TORSO, 4); strings.append(t)
    G["sweat"] = [garment(hood, 2300, segs=SEG_TOP), ring(0.292, 0.1175, 0.098, 0.0118, TRIM, segs=SEG_TOP), cuff(1, 0.190, 0.0375, 0.0110), cuff(-1, 0.190, 0.0375, 0.0110)] + strings

    # chemise et gilet
    def shirt(p):
        d = smin(torso(p, 0.006, 0.345, 0.520), flare(p, 0.44, 0.284, 0.096, 0.119), 0.03)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0460, 0.0405, 0.0385, 1, 0.194), 0.022)
        d = smax(d, -(p[:, 1] - F32(0.284)), 0.008)
        return neck_hole(p, d, 0.052)

    def vest(p):
        d = smin(torso(p, 0.016, 0.345, 0.515, r1=0.080), flare(p, 0.45, 0.298, 0.106, 0.124), 0.03)
        for s in (1, -1):
            d = smax(d, -sd_capsule(p, SH * np.array([s, 1, 1]) + np.array([0.030 * s, -0.01, 0]), SH * np.array([s, 1, 1]) + np.array([0.1 * s, -0.02, 0]), 0.056), 0.012)
        d = smax(d, -(p[:, 1] - F32(0.300)), 0.008)
        v = np.abs(p[:, 0]) - np.maximum(0.0, (p[:, 1] - 0.455) * 0.42)
        return smax(d, np.where(p[:, 2] > 0, -v * 0.9, -1.0).astype(F32), 0.006)
    col = []
    for s in (1, -1):
        c = extrude([(0.004 * s, 0.0), (0.046 * s, 0.016), (0.050 * s, 0.036), (0.012 * s, 0.026)][::s], 0.009, "cloth", LIGHT, 0.002)
        c.transform(T(0, 0.556, 0.066) @ Rx(-24)); skin(c, RIG, SEG_TORSO, 4); col.append(c)
    bow = [ellipsoid((0.021, 0.013, 0.010), (0.021 * s, 0.557, 0.086), 10, 6, "cloth", TRIM) for s in (1, -1)] + [ellipsoid((0.0085, 0.009, 0.009), (0, 0.557, 0.089), 8, 6, "cloth", TRIM)]
    G["chic"] = [garment(shirt, 1500, mask=LIGHT, segs=SEG_TOP), garment(vest, 1200, segs={**SEG_TORSO, **HEM})] + col + [skin(b, RIG, SEG_TORSO, 4) for b in bow] + \
                [button(0, y, 0.094 + (0.44 - y) * 0.07, 0.0072, TRIM) for y in (0.440, 0.390, 0.340)]

    # salopette (haut) : t-shirt raye dessous
    def bib(p):
        d = smin(torso(p, 0.0155, 0.345, 0.515), flare(p, 0.42, 0.292, 0.108, 0.125), 0.03)
        d = smax(d, p[:, 1] - F32(0.405), 0.010)
        f = smax(torso(p, 0.0165, 0.345, 0.515), smax(np.abs(p[:, 0]) - F32(0.060), p[:, 1] - F32(0.505), 0.014), 0.010)
        f = smax(f, -p[:, 2], 0.006)
        d = smin(d, f, 0.008)
        d = smax(d, -(p[:, 1] - F32(0.292)), 0.006)
        pk = sd_box(p, (0, 0.452, 0.0915), (0.028, 0.022, 0.006), 0.006)
        return smin(d, pk, 0.003)
    straps = []
    for s in (1, -1):
        a = bezier([(0.044 * s, 0.500, 0.083), (0.052 * s, 0.560, 0.062), (0.050 * s, 0.588, 0.004), (0.045 * s, 0.555, -0.066), (0.036 * s, 0.470, -0.088), (0.026 * s, 0.400, -0.092)], 14)
        t = sweep(a, 1.0, 4, "cloth", MAIN, section=[(-0.013, -0.004), (0.013, -0.004), (0.013, 0.004), (-0.013, 0.004)])
        skin(t, RIG, SEG_TORSO, 4); straps.append(t)

    def tee2(p):
        d = torso(p, 0.005, 0.345, 0.520)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0455, 0.0425, 0.0405, 1, 0.128), 0.022)
        d = smax(d, -(p[:, 1] - F32(0.330)), 0.008)
        return neck_hole(p, d, 0.053)
    under = garment(tee2, 1200, mask=LIGHT, segs=SEG_TOP)
    G["salopette"] = [under, garment(bib, 1500, segs={**SEG_TORSO, **HEM})] + straps + [button(0.044 * s, 0.497, 0.0905, 0.0085, TRIM) for s in (1, -1)] + \
                     [cuff(1, 0.126, 0.0405, 0.0060, LIGHT), cuff(-1, 0.126, 0.0405, 0.0060, LIGHT)]

    # cire (nature / pluie)
    def coat(p):
        d = torso(p, 0.020, 0.345, 0.522)
        q = p * np.array([1, 1, 1 / 0.86], F32)
        d = smin(d, sd_capsule(q, (0, 0.27, 0), (0, 0.44, 0), 0.135, 0.105) * 0.86, 0.02)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0540, 0.0520, 0.0530, 1, 0.186), 0.028)
        d = smax(d, -(p[:, 1] - F32(0.238)), 0.010)
        d = neck_hole(p, d, 0.056)
        c = sd_torus(p, (0, 0.588, -0.006), 0.068, 0.026, 1)
        c = smin(c, sd_ellipsoid(p, (0, 0.562, -0.100), (0.082, 0.066, 0.040)), 0.03)
        c = smax(c, -sd_ellipsoid(p, (0, 0.63, -0.064), (0.054, 0.054, 0.036)), 0.012)
        d = smin(d, c, 0.010)
        for s in (1, -1):
            d = smin(d, sd_box(p, (0.062 * s, 0.335, 0.104), (0.030, 0.024, 0.012), 0.008), 0.005)
        return d
    G["cire"] = [garment(coat, 2300, segs={**SEG_TOP, "LeftUpperLeg": (HIP, KN, 0.032), "RightUpperLeg": (mx(HIP), mx(KN), 0.032)}),
                 cuff(1, 0.184, 0.0460, 0.0075), cuff(-1, 0.184, 0.0460, 0.0075)] + [button(0, y, z, 0.0105, LIGHT) for y, z in ((0.50, 0.093), (0.44, 0.099), (0.38, 0.106), (0.32, 0.113))]

    # pyjama etoile (tenue de depart, signature du jeu)
    def pyj(p):
        d = torso(p, 0.014, 0.345, 0.520)
        q = p * np.array([1, 1, 1 / 0.86], F32)
        d = smin(d, sd_capsule(q, (0, 0.29, 0), (0, 0.44, 0), 0.118, 0.10) * 0.86, 0.02)
        for s in (1, -1):
            d = smin(d, sleeve(p, s, 0.0500, 0.0480, 0.0500, 1, 0.190), 0.026)
        d = smax(d, -(p[:, 1] - F32(0.272)), 0.010)
        return neck_hole(p, d, 0.054)
    pc = []
    for s in (1, -1):
        c = ellipsoid((0.036, 0.012, 0.024), (0, 0, 0), 12, 6, "cloth", TRIM)
        c.transform(T(0.031 * s, 0.578, 0.056) @ Ry(28 * s) @ Rz(-12 * s) @ Rx(28)); skin(c, RIG, SEG_TORSO, 4); pc.append(c)
    G["pyjama"] = [garment(pyj, 1900, segs={**SEG_TOP, "LeftUpperLeg": (HIP, KN, 0.024), "RightUpperLeg": (mx(HIP), mx(KN), 0.024)}), ring(0.279, 0.114, 0.098, 0.0075, TRIM),
                   cuff(1, 0.188, 0.0445, 0.0075), cuff(-1, 0.188, 0.0445, 0.0075)] + pc + [button(0, y, z, 0.0095, TRIM) for y, z in ((0.51, 0.088), (0.455, 0.0915), (0.40, 0.0955), (0.345, 0.099))]

    # combinaison de plongee : une seule piece, pres du corps, des poignets aux chevilles
    def combi(p):
        d = torso(p, 0.0075, 0.345, 0.520)
        for s in (1, -1):
            f = (lambda q: q) if s > 0 else mx
            d = smin(d, sleeve(p, s, 0.0455, 0.0415, 0.0400, 1, 0.196), 0.022)
            l = sd_capsule(p, f(HIP + np.array([0.0, 0.006, 0])), f(KN), 0.060, 0.0475)
            d = smin(d, smax(smin(l, sd_capsule(p, f(KN), f(AN), 0.0475, 0.0415), 0.014), F32(0.062) - p[:, 1], 0.006), 0.014)
        d = smax(d, -np.maximum(sd_box(p, (0, 0.13, 0), (0.0035, 0.135, 0.2), 0.0), -10), 0.010)
        return neck_hole(p, d, 0.052, 0.606)
    G["combi"] = [garment(combi, 2300, segs={**SEG_TOP, **SEG_BOT}, legs=True), ring(0.592, 0.053, 0.051, 0.0115, TRIM, 0.003, tilt=-0.010), cuff(1, 0.192, 0.0385, 0.0070), cuff(-1, 0.192, 0.0385, 0.0070)] + [leg_ring(s, 0.066, 0.0435, 0.0070) for s in (1, -1)] + [ring(0.405, 0.0995, 0.0845, 0.0080, LIGHT)] + [button(0, 0.560 - 0.0125 * i, 0.0755 + 0.0085 * min(1, i / 5), 0.0058, TRIM) for i in range(11)]

    # robe d'ete
    def robe(p):
        d = torso(p, 0.006, 0.40, 0.518, r0=0.086)
        for s in (1, -1):
            d = smin(d, smax(sd_ellipsoid(p, SH * np.array([s, 1, 1]) + np.array([0.022 * s, -0.014, 0]), (0.050, 0.044, 0.050)), cut_arm(p, s, 0.060), 0.008), 0.014)
        an = np.arctan2(p[:, 0], p[:, 2] / 0.92)
        rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / 0.92) ** 2)
        t = np.clip((0.435 - p[:, 1]) / 0.215, 0, 1)
        R = 0.086 + 0.088 * t ** 0.85 + 0.008 * t * np.cos(an * 9)
        sk = np.maximum((rad - R) * 0.80, np.maximum(p[:, 1] - F32(0.440), F32(0.215) - p[:, 1]))
        d = smin(d, sk.astype(F32), 0.012)
        return neck_hole(p, d, 0.056, 0.592)
    seg_dress = {**SEG_TOP, "LeftUpperLeg": (HIP + np.array([0.02, 0, 0]), KN + np.array([0.03, 0, 0]), 0.040), "RightUpperLeg": (mx(HIP + np.array([0.02, 0, 0])), mx(KN + np.array([0.03, 0, 0])), 0.040),
                 "Hips": ((0, 0.24, 0), (0, 0.40, 0), 0.115)}
    bowb = [ellipsoid((0.030, 0.019, 0.012), (0.027 * s, 0.430, -0.092), 10, 6, "cloth", TRIM) for s in (1, -1)] + [ellipsoid((0.011, 0.012, 0.011), (0, 0.430, -0.096), 8, 6, "cloth", TRIM)]
    G["robe"] = [garment(robe, 2200, segs=seg_dress, power=3.0), ring(0.432, 0.0905, 0.079, 0.0095, TRIM)] + [skin(b, RIG, SEG_TORSO, 4) for b in bowb]
    from galerie_habits import hauts
    G.update(hauts((sleeve, neck_hole, seg_dress, garment, ring, cuff, button)))      # la Galerie des Merveilles
    return G


def bottoms():
    G = {}

    def legs(p, g0, g1, y_end, pelvis=True):
        d = None
        if pelvis:
            d = torso(p, 0.0035, 0.340, 0.40, 0.092, 0.088)
            d = smax(d, p[:, 1] - F32(0.415), 0.006)
        for s in (1, -1):
            f = (lambda q: q) if s > 0 else mx
            l = sd_capsule(p, f(HIP + np.array([0.0, 0.006, 0])), f(KN), 0.054 + g0, 0.0425 + g0)
            l = smin(l, sd_capsule(p, f(KN), f(AN), 0.0425 + g0, 0.036 + g1), 0.014)
            l = smax(l, F32(y_end) - p[:, 1], 0.006)
            d = l if d is None else smin(d, l, 0.012)
        # ecart net entre les deux jambes
        gap = sd_box(p, (0, 0.13, 0), (0.0035, 0.135, 0.2), 0.0)
        return smax(d, -gap, 0.010)
    G["jean"] = [garment(lambda p: legs(p, 0.007, 0.010, 0.060), 1700, segs=SEG_BOT, legs=True)] + [leg_ring(s, 0.068, 0.0455, 0.0085) for s in (1, -1)]
    G["short"] = [garment(lambda p: legs(p, 0.010, 0.012, 0.205), 1300, segs=SEG_BOT, legs=True)] + [leg_ring(s, 0.210, 0.0565, 0.0055) for s in (1, -1)]
    G["jogging"] = [garment(lambda p: legs(p, 0.011, 0.017, 0.078), 1700, segs=SEG_BOT, legs=True)] + [leg_ring(s, 0.080, 0.0430, 0.0125) for s in (1, -1)]

    def jupe(p):
        an = np.arctan2(p[:, 0], p[:, 2] / 0.88)
        rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / 0.88) ** 2)
        t = np.clip((0.405 - p[:, 1]) / 0.175, 0, 1)
        R = 0.093 + 0.062 * t ** 0.9 + 0.0075 * t * np.cos(an * 11)
        return np.maximum((rad - R) * 0.82, np.maximum(p[:, 1] - F32(0.410), F32(0.228) - p[:, 1])).astype(F32)
    G["jupe"] = [garment(jupe, 1500, segs={"Hips": ((0, 0.25, 0), (0, 0.40, 0), 0.105), "Spine": SEG_TORSO["Spine"], "LeftUpperLeg": (HIP + np.array([0.02, 0, 0]), KN + np.array([0.02, 0, 0]), 0.040),
                                                "RightUpperLeg": (mx(HIP + np.array([0.02, 0, 0])), mx(KN + np.array([0.02, 0, 0])), 0.040)}, power=3.0)]
    G["collant"] = [garment(lambda p: legs(p, 0.0035, 0.0035, 0.045), 1500, segs=SEG_BOT, legs=True)]
    return G


def shoes():
    G = {}
    F = np.array([0.064, 0.030, 0.022])

    def pair(fn_up, fn_sole, tu=520, ts=320, up=MAIN, sole=LIGHT, extra=None):
        ms = []
        for s in (1, -1):
            bone = "LeftFoot" if s > 0 else "RightFoot"
            legb = "LeftLowerLeg" if s > 0 else "RightLowerLeg"
            f = _pp((s, 1, 1))
            u = sdf_mesh(lambda p: fn_up(p * f), (-0.13 if s < 0 else 0.0, -0.005, -0.075), (0.0 if s < 0 else 0.13, 0.19, 0.12), 0.0055, tu, "cloth", up, ao=0.03)
            skin(u, RIG, {bone: ((0.064 * s, 0.03, -0.03), (0.064 * s, 0.03, 0.08), 0.05), legb: ((0.062 * s, 0.11, 0), (0.060 * s, 0.185, 0), 0.040)}, 6)
            ms.append(u)
            if fn_sole:
                so = sdf_mesh(lambda p: fn_sole(p * f), (-0.13 if s < 0 else 0.0, -0.01, -0.075), (0.0 if s < 0 else 0.13, 0.06, 0.12), 0.0055, ts, "cloth", sole, ao=0.02)
                ms.append(skin_rigid(so, RIG, bone))
            if extra:
                for e in extra(s):
                    ms.append(skin_rigid(e, RIG, bone))
        for m in ms:
            m.uv = m.v[:, [0, 2]].copy()
        return ms

    def foot(p, g=0.0):
        d = sd_ellipsoid(p, F + np.array([0, 0.004, 0.006]), (0.042 + g, 0.036 + g, 0.066 + g))
        d = smin(d, sd_ellipsoid(p, (0.064, 0.036, -0.022), (0.038 + g, 0.040 + g, 0.036 + g)), 0.03)
        return d

    def flat(p, d, y0=0.0):
        return smax(d, F32(y0) - p[:, 1], 0.006)

    def sole(p, h=0.015, g=0.006):
        q = p * _pp((1, 0, 1)) + _pp((0, 0.030, 0))
        d = np.maximum(foot(q, g - 0.001), np.abs(p[:, 1] - F32(h / 2)) - F32(h / 2))
        return smax(d, np.abs(p[:, 1] - F32(h / 2)) - F32(h / 2), 0.008)

    def basket(p):
        d = smin(foot(p, 0.004), sd_capsule(p, (0.063, 0.045, -0.012), (0.062, 0.088, -0.006), 0.042, 0.043), 0.022)
        d = smax(d, -sd_capsule(p, (0.062, 0.088, -0.006), (0.062, 0.14, -0.006), 0.037), 0.004)
        d = smax(d, p[:, 1] - F32(0.090), 0.006)
        return flat(p, d, 0.010)

    def laces(s):
        out = []
        for k, (y, z) in enumerate(((0.066, 0.052), (0.074, 0.038), (0.081, 0.025))):
            c = sweep([(0.064 * s - 0.017, y - 0.002, z), (0.064 * s, y + 0.004, z + 0.002), (0.064 * s + 0.017, y - 0.002, z)], 0.0042, 5, "cloth", LIGHT, n=5)
            out.append(c)
        return out
    G["baskets"] = pair(basket, sole, extra=laces)

    def botte(p):
        d = smin(foot(p, 0.006), sd_capsule(p, (0.063, 0.045, -0.010), (0.061, 0.150, -0.002), 0.049, 0.0575), 0.024)
        d = smax(d, -sd_capsule(p, (0.061, 0.135, -0.002), (0.061, 0.20, -0.002), 0.050), 0.004)
        d = smax(d, p[:, 1] - F32(0.150), 0.008)
        return flat(p, d, 0.010)

    def botte_rim(s):
        a = np.linspace(0, 2 * np.pi, 15)
        return [sweep(np.stack([0.061 * s + np.sin(a) * 0.0545, np.full(15, 0.148), -0.002 + np.cos(a) * 0.0545], 1), 0.0068, 6, "cloth", TRIM, caps=False)]
    G["bottes"] = pair(botte, sole, 620, extra=botte_rim)

    def chausson(p):
        d = foot(p, 0.009)
        d = smax(d, -sd_ellipsoid(p, (0.063, 0.088, -0.018), (0.036, 0.034, 0.040)), 0.012)
        return flat(p, d, 0.004)

    def pompon(s):
        return [ellipsoid((0.0165, 0.0165, 0.0165), (0.064 * s, 0.074, 0.058), 10, 7, "cloth", TRIM)]
    G["chaussons"] = pair(chausson, None, 560, extra=pompon)

    def ballerine(p):
        d = smax(foot(p, 0.0035), p[:, 1] - F32(0.052) - (p[:, 2] < 0.035) * 0.0, 0.006)
        d = smax(d, -sd_ellipsoid(p, (0.063, 0.074, 0.000), (0.034, 0.040, 0.050)), 0.006)
        return flat(p, d, 0.004)

    def strap(s):
        a = np.linspace(-1, 1, 9)
        return [sweep(np.stack([0.063 * s + np.sin(a * 1.5) * 0.041, 0.058 + np.cos(a * 1.5) * 0.020, np.full(9, 0.012)], 1), 0.0055, 5, "cloth", TRIM)]
    G["ballerines"] = pair(ballerine, sole, 480, sole=TRIM, extra=strap)
    from galerie_habits import bottines
    G["etoile"] = bottines(pair, botte, sole)
    return G


# --------------------------------------------------------------------------- chapeaux, lunettes, sacs
def hats():
    G = {}

    def paille():
        cr = sdf_mesh(lambda p: smax(sd_ellipsoid(p, (0, 0.985, -0.012), (0.212, 0.150, 0.205)), -(p[:, 1] - F32(0.945)), 0.010), (-0.24, 0.92, -0.24), (0.24, 1.16, 0.22), 0.009, 700, "cloth", MAIN)
        an = np.linspace(0, 2 * np.pi, 41)
        prof = []
        rings_ = []
        for r, y in ((0.195, 0.950), (0.255, 0.944), (0.315, 0.928), (0.352, 0.914), (0.350, 0.906), (0.312, 0.919), (0.25, 0.934), (0.18, 0.940)):
            rings_.append(np.stack([np.sin(an) * r, y + 0.016 * np.cos(an * 2 + 0.4) * (r / 0.35) ** 2, np.cos(an) * r * 0.98 - 0.012], 1))
        V = np.concatenate(rings_)
        U = np.stack([np.tile(an / (2 * np.pi), len(rings_)) * 1.6, np.repeat(np.linspace(0, 0.4, len(rings_)), 41)], 1)
        br = Mesh(V, grid_faces(len(rings_), 41, flip=False), uv=U, mat="cloth"); br.color(MAIN)
        if br.n[2 * 41 + 3][1] < 0:
            br.f = br.f[:, ::-1]; br.n = -br.n
        band = sweep(np.stack([np.sin(an) * 0.209, np.full(41, 0.966), np.cos(an) * 0.203 - 0.012], 1), 1.0, 4, "cloth", TRIM, caps=False, section=[(-0.004, -0.018), (0.005, -0.018), (0.005, 0.018), (-0.004, 0.018)])
        fl = []
        for k in range(5):
            a = k * 2 * np.pi / 5
            fl.append(ellipsoid((0.017, 0.017, 0.007), (0.148 + 0.020 * np.cos(a), 0.972 + 0.020 * np.sin(a), 0.150), 8, 5, "cloth", LIGHT))
        fl = merge(fl + [ellipsoid((0.011, 0.011, 0.009), (0.148, 0.972, 0.156), 8, 5, "cloth", TRIM)])
        fl.transform(T(0.148, 0.972, 0.15) @ Ry(43) @ T(-0.148, -0.972, -0.15))
        return [cr, br, band, fl]
    G["paille"] = paille()

    def bonnet_nuit():
        d = lambda p: smin(smax(head_sdf(p, 0.030), -(p[:, 1] - F32(0.950) + (p[:, 2]) * F32(-0.10)), 0.012),
                           sd_tube(p, [(0, 1.00, -0.02), (0.025, 1.080, -0.055), (0.115, 1.135, -0.105), (0.215, 1.090, -0.125), (0.262, 0.985, -0.110)], [0.165, 0.128, 0.088, 0.058, 0.030], 16), 0.06)
        m = sdf_mesh(d, (-0.27, 0.88, -0.28), (0.33, 1.29, 0.26), 0.009, 1500, "cloth", MAIN)
        a = np.linspace(0, 2 * np.pi, 33)
        rim = sweep(np.stack([np.sin(a) * 0.236, 0.945 + np.cos(a) * 0.024, np.cos(a) * 0.221 + 0.002], 1), 0.026, 9, "cloth", TRIM, caps=False)
        star = star_mesh(0.052, 0.026, 0.022); star.transform(T(0.268, 0.930, -0.106) @ Ry(20) @ Rz(12)); star.mat = "cloth"; star.color(LIGHT)
        return [m, rim, star]
    G["bonnet_nuit"] = bonnet_nuit()

    def bonnet():
        m = sdf_mesh(lambda p: smax(head_sdf(p, 0.032) - 0.0028 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 26).astype(F32), -(p[:, 1] - F32(0.955)), 0.012), (-0.28, 0.90, -0.27), (0.28, 1.12, 0.28), 0.009, 1300, "cloth", MAIN)
        a = np.linspace(0, 2 * np.pi, 33)
        rim = sweep(np.stack([np.sin(a) * 0.241, np.full(33, 0.955), np.cos(a) * 0.224 + 0.003], 1), 1.0, 8, "cloth", TRIM, caps=False,
                    section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.013, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.030], 1))
        return [m, rim, ellipsoid((0.056, 0.052, 0.056), (0, 1.110, 0.0), 14, 9, "cloth", LIGHT)]
    G["bonnet"] = bonnet()

    def couronne():
        a = np.linspace(0, 2 * np.pi, 33); ms = [sweep(np.stack([np.sin(a) * 0.226, 0.985 + np.cos(a) * 0.012, np.cos(a) * 0.205 - 0.002], 1), 0.011, 6, "cloth", DARK, caps=False)]
        for k in range(11):
            t = np.radians(-150 + k * 30); big = k % 2 == 0
            c = np.array([np.sin(t) * 0.234, 0.990 + np.cos(t) * 0.012, np.cos(t) * 0.214 - 0.002])
            R = (0.022 if big else 0.015); fl = []
            for q in range(5):
                an = q * 2 * np.pi / 5 + k
                fl.append(ellipsoid((R * 0.74, R * 0.74, R * 0.34), (R * 0.86 * np.cos(an), R * 0.86 * np.sin(an), 0), 8, 5, "cloth", MAIN if big else TRIM))
            fl.append(ellipsoid((R * 0.55,) * 3, (0, 0, R * 0.22), 8, 5, "cloth", LIGHT))
            m = merge(fl); m.transform(T(*c) @ Ry(np.degrees(t)) @ Rx(-18)); ms.append(m)
        return ms
    G["couronne"] = couronne()

    def casquette():
        m = sdf_mesh(lambda p: smax(head_sdf(p, 0.026), -(p[:, 1] - F32(0.955) - np.clip(-p[:, 2], 0, 1) * F32(-0.10)), 0.010), (-0.27, 0.90, -0.26), (0.27, 1.10, 0.26), 0.009, 900, "cloth", MAIN)
        th = np.linspace(-1.05, 1.05, 15); rows = []
        for e, dy in ((0.0, 0.0), (0.055, -0.004), (0.112, -0.020), (0.118, -0.030), (0.055, -0.016), (0.0, -0.012)):
            rows.append(np.stack([np.sin(th) * (0.236 + e * 0.35), 0.962 + dy - 0.022 * (th / 1.05) ** 2, np.cos(th) * 0.216 + 0.004 + e * np.cos(th * 0.9)], 1))
        br = Mesh(np.concatenate(rows), grid_faces(len(rows), 15), mat="cloth"); br.smooth_normals_by_position(); br.color(TRIM)
        if br.n[15 + 7][1] < 0:
            br.f = br.f[:, ::-1]; br.n = -br.n
        return [m, br, ellipsoid((0.015, 0.009, 0.015), (0, 1.080, 0.0), 8, 5, "cloth", TRIM)]
    G["casquette"] = casquette()

    def noeud():
        ms = []
        for s in (1, -1):
            w = sdf_mesh(lambda p: smax(sd_ellipsoid(p, (0.052 * s, 0, 0), (0.054, 0.040, 0.024)), -sd_ellipsoid(p, (0.066 * s, 0.0, 0.030), (0.030, 0.018, 0.020)), 0.010), (-0.12, -0.05, -0.03), (0.12, 0.05, 0.04), 0.005, 420, "cloth", MAIN)
            ms.append(w)
        ms.append(ellipsoid((0.017, 0.021, 0.021), (0, 0, 0.004), 10, 7, "cloth", TRIM))
        m = merge(ms); m.transform(T(0.120, 1.040, 0.075) @ Ry(38) @ Rz(-24) @ Rx(-26))
        return [m]
    G["noeud"] = noeud()
    return G


def star_mesh(R, r, depth, seg=5, mat="cloth", color=(1, 1, 1), round_=0.0):
    """Etoile bombee (motif signature du jeu)."""
    pts = []
    for k in range(seg * 2):
        a = np.pi / 2 + k * np.pi / seg
        q = R if k % 2 == 0 else r
        pts.append([np.cos(a) * q, np.sin(a) * q])
    P = np.array(pts); n = len(P)
    # arrondit legerement les pointes
    Q = []
    for i in range(n):
        p0, p1, p2 = P[i - 1], P[i], P[(i + 1) % n]
        if i % 2 == 0:
            Q += [p1 * 0.90 + p0 * 0.10, p1 * 0.965 + (p0 + p2) * 0.0175, p1 * 0.90 + p2 * 0.10]
        else:
            Q += [p1]
    Q = np.array(Q); n = len(Q)
    v = np.vstack([np.c_[Q, np.zeros(n)], np.c_[Q * 0.78, np.full(n, depth * 0.42)], [[0, 0, depth * 0.5]], np.c_[Q * 0.78, np.full(n, -depth * 0.42)], [[0, 0, -depth * 0.5]]])
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [[i, j, n + j], [i, n + j, n + i], [n + i, n + j, 2 * n], [j, i, 2 * n + 1 + i], [j, 2 * n + 1 + i, 2 * n + 1 + j], [2 * n + 1 + j, 2 * n + 1 + i, 3 * n + 1]]
    m = Mesh(v, f, mat=mat); m.color(color)
    return m


def accessories():
    G = {}
    a = np.linspace(0, 2 * np.pi, 25)

    def glasses(kind):
        ms = []
        for s in (1, -1):
            c = np.array([0.088 * s, 0.826, 0.0])
            if kind == "rondes":
                x, y = np.cos(a) * 0.052, np.sin(a) * 0.052
            elif kind == "etoiles":
                rr = 0.052 + 0.014 * np.cos(5 * (a - np.pi / 2)); x, y = np.cos(a) * rr, np.sin(a) * rr
            z = 0.226 - 0.9 * (np.abs(x + c[0]) - 0.05).clip(0) ** 1.6
            fr = sweep(np.stack([c[0] + x, c[1] + y, z], 1), 0.0058, 6, "cloth", MAIN, caps=False); ms.append(fr)
            br = sweep(bezier([(0.140 * s, 0.834, 0.210), (0.214 * s, 0.838, 0.120), (0.236 * s, 0.836, 0.0)], 8), 0.0052, 5, "cloth", MAIN); ms.append(br)
        ms.append(sweep(bezier([(-0.037, 0.832, 0.228), (0, 0.840, 0.234), (0.037, 0.832, 0.228)], 6), 0.0050, 5, "cloth", MAIN))
        return ms
    G["lunettes_rondes"] = glasses("rondes")
    G["lunettes_etoiles"] = glasses("etoiles")
    b = []
    for s in (1, -1):
        st = star_mesh(0.022, 0.011, 0.012); st.transform(T(0.236 * s, 0.755, 0.004) @ Ry(70 * s)); b.append(st)
        b.append(ellipsoid((0.0055,) * 3, (0.233 * s, 0.782, 0.0), 6, 5, "cloth", TRIM))
    G["boucles_etoile"] = b
    return G


def worn_accessories():
    """Accessoires deformables ou fixes au buste."""
    G = {}
    a = np.linspace(0, 2 * np.pi, 21)
    sc = sweep(np.stack([np.sin(a) * 0.074, 0.592 + 0.006 * np.sin(a * 3), np.cos(a) * 0.072 + 0.002], 1), 1.0, 8, "cloth", MAIN, caps=False,
               section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.021, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.030], 1))
    tails = []
    for off, L in ((0.034, 0.18), (0.058, 0.14)):
        t = sweep(bezier([(off, 0.590, 0.078), (off + 0.010, 0.545, 0.104), (off + 0.006, 0.590 - L, 0.108)], 8), 1.0, 4, "cloth", MAIN, section=[(-0.020, -0.006), (0.020, -0.006), (0.020, 0.006), (-0.020, 0.006)])
        e = rbox(0.044, 0.012, 0.016, 0.004, 1, "cloth", TRIM, (off + 0.006, 0.588 - L, 0.108))
        tails += [t, e]
    ms = [sc] + tails
    G["echarpe"] = [skin(m, RIG, {**SEG_TORSO, "Neck": ((0, 0.60, 0), (0, 0.625, 0), 0.07)}, 4) for m in ms]
    # sac a dos
    bag = sdf_mesh(lambda p: smin(sd_box(p, (0, 0.462, -0.142), (0.082, 0.092, 0.044), 0.036), sd_box(p, (0, 0.425, -0.190), (0.056, 0.038, 0.016), 0.014), 0.008), (-0.12, 0.34, -0.24), (0.12, 0.60, -0.06), 0.0065, 900, "cloth", MAIN, ao=0.04)
    flap = sdf_mesh(lambda p: smax(sd_box(p, (0, 0.520, -0.146), (0.088, 0.044, 0.052), 0.036), -sd_box(p, (0, 0.462, -0.142), (0.079, 0.089, 0.041), 0.034), 0.004), (-0.12, 0.45, -0.24), (0.12, 0.60, -0.06), 0.0065, 700, "cloth", TRIM, ao=0.03)
    st = [star_mesh(0.022, 0.011, 0.010, color=LIGHT)]; st[0].transform(T(0, 0.430, -0.210) @ Ry(180))
    strp = []
    for s in (1, -1):
        t = sweep(bezier([(0.050 * s, 0.548, -0.110), (0.066 * s, 0.598, -0.030), (0.070 * s, 0.572, 0.062), (0.074 * s, 0.480, 0.092), (0.092 * s, 0.400, 0.050), (0.072 * s, 0.385, -0.104)], 16), 1.0, 4, "cloth", TRIM,
                  section=[(-0.0125, -0.005), (0.0125, -0.005), (0.0125, 0.005), (-0.0125, 0.005)])
        strp.append(t)
    G["sac_dos"] = [skin(m, RIG, {"Chest": ((0, 0.40, -0.05), (0, 0.56, -0.05), 0.1)}, 4) for m in [bag, flap] + st + strp]
    # besace
    b2 = sdf_mesh(lambda p: sd_box(p, (0.128, 0.318, 0.020), (0.022, 0.050, 0.058), 0.020), (0.08, 0.24, -0.06), (0.18, 0.40, 0.10), 0.006, 500, "cloth", MAIN, ao=0.03)
    f2 = sdf_mesh(lambda p: smax(sd_box(p, (0.130, 0.330, 0.020), (0.026, 0.042, 0.062), 0.020), F32(0.314) - p[:, 1], 0.006), (0.08, 0.28, -0.06), (0.18, 0.40, 0.10), 0.006, 400, "cloth", TRIM, ao=0.02)
    s2 = sweep(bezier([(0.126, 0.362, -0.032), (0.060, 0.475, -0.092), (-0.050, 0.592, -0.040), (-0.062, 0.586, 0.040), (0.030, 0.480, 0.106), (0.124, 0.362, 0.072)], 18), 1.0, 4, "cloth", TRIM, section=[(-0.010, -0.0045), (0.010, -0.0045), (0.010, 0.0045), (-0.010, 0.0045)])
    st2 = star_mesh(0.016, 0.008, 0.008, color=LIGHT); st2.transform(T(0.158, 0.330, 0.020) @ Ry(90))
    G["besace"] = [skin(m, RIG, {"Hips": ((0.12, 0.28, 0), (0.12, 0.36, 0), 0.06), **{k: SEG_TORSO[k] for k in ("Spine", "Chest")}}, 4) for m in [b2, f2, s2, st2]]
    return G


def join(ms):
    """Fusionne par materiau (une seule surface par materiau)."""
    ms = ms if isinstance(ms, list) else [ms]
    by = {}
    for m in ms:
        by.setdefault(m.mat, []).append(m)
    return [merge(v, k) for k, v in by.items()]


def main(tete_seule=False):
    g = GLB()
    if tete_seule: return head(g, {})
    sk, base = g.skeleton(RIG)
    stats = {}

    cover = {}

    def add(name, ms):
        ms = join(ms); stats[name] = sum(m.tris() for m in ms)
        g.node(name, g.mesh(name, ms), skin=sk)
        if name != "body": cover[name] = coverage(ms)
    add("body", body_skin())
    for k, v in tops().items(): add("top_" + k, v)
    for k, v in bottoms().items(): add("bottom_" + k, v)
    for k, v in shoes().items(): add("shoes_" + k, v)
    for k, v in worn_accessories().items(): add("acc_" + k, v)
    build_animations(g, RIG, base, scale=1.0)
    g.save(os.path.join(OUT, "avatar_body.glb"))
    cover["bottom_jupe"][1] = cover["top_robe"][1] = 0.55                         # une jupe cache le haut des jambes sans les suivre
    cover["top_royal"][1] = cover["top_petales"][1] = 0.55
    json.dump(cover, open(os.path.join(OUT, "..", "..", "data", "couvertures.json"), "w"), indent=1)

    head(GLB(), stats)


def head(g, stats):
    off = -np.array([0, 0.625, 0])  # reference de modelisation de la tete
    parts = {"head": head_mesh()}
    parts.update(hair_styles())
    parts.update({"hat_" + k: v for k, v in hats().items()})
    parts.update({"acc_" + k: v for k, v in accessories().items()})
    for k, v in parts.items():
        ms = join(v)
        for m in ms: m.translate(*off)
        stats[k] = sum(m.tris() for m in ms)
        g.node(k, g.mesh(k, ms))
    g.save(os.path.join(OUT, "avatar_head.glb"))
    print({k: int(v) for k, v in stats.items()})


if __name__ == "__main__":
    main("tete" in sys.argv)
