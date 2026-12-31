"""Le poney et son poulain, et les animaux de la reserve : cerf, ecureuil, capybara, flamant, tortue. (Le renard, le herisson, le panda roux, le
poussin et le mouton existaient deja.)      python3 tools/art/sauvages.py [noms]   -> assets/models/bete_*.glb, data/betes_points.json"""
import json, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from galerie_betes import *  # noqa: E402,F403
from galerie_betes import H, P, Bete, quatre, corps_quatre, queue, forme, zone, teinte, bille, oeil, oreille, collier, et, ou, pointe, ruban_, ROOT, NOIR, BLANC, sin, cos, PI  # noqa: E402
from meshlib import *  # noqa: E402,F403


def sabots(b, lx, lz, r, c="#4A3A4A"):
    for sx in (1, -1):
        for sz, nom in ((1, "PatteAvG" if sx > 0 else "PatteAvD"), (-1, "PatteArG" if sx > 0 else "PatteArD")): m = lathe([(0, 0), (r * 1.50, 0), (r * 1.42, r * 0.85), (r * 1.12, r * 1.30), (0, r * 1.30)], 16, "objet", H(c), rx=1.0, rz=1.24); m.transform(T(lx * sx * 1.045, 0, lz * sz + r * 0.36)); m.c[:, 3] = 1; b.dur(nom, zone(m, 0))


def narines(b, x, y, z, c, r=0.0045): b.dur("Tete", *[bille((r, r * 1.3, r * 0.8), (x * s, y, z), H(c), seg=8, rings=5) for s in (1, -1)])


def sourire(b, w, y, z, creux, c, r=0.0022, recul=0.004): m = sweep([(w * t, y - creux * (1 - t * t), z - recul * t * t) for t in np.linspace(-1, 1, 7)], r, 5, "objet", H(c), n=12); m.c[:, 3] = 1; b.dur("Tete", zone(m, 0))


def poney(nom="poney", petit=False):
    """Un poney bien rond. Le grand porte une selle a sa place ; le petit a des jambes trop longues pour lui."""
    if petit: hb, R, lx, lz, lr, lh, c, hr, mu = 0.226, (0.062, 0.062, 0.104), 0.037, 0.072, 0.0178, 0.180, (0, 0.392, 0.142), 0.080, (0, 0.360, 0.204)
    else: hb, R, lx, lz, lr, lh, c, hr, mu = 0.238, (0.084, 0.080, 0.138), 0.052, 0.092, 0.0245, 0.176, (0, 0.424, 0.196), 0.064, (0, 0.386, 0.262)
    b = quatre(nom, hb, None, c, hr, lx, lz, lr, lh, dict(genre="m", **({} if petit else dict(grand=1))), ((0, hb + 0.042, -R[2] * 0.96), (0, hb + 0.004, -R[2] * 0.96 - 0.075)), (0, c[1] + 0.008, c[2] + hr * 0.72), [("OreilleG", "Tete", (0.034, c[1] + 0.058, c[2] - 0.024)), ("OreilleD", "Tete", (-0.034, c[1] + 0.058, c[2] - 0.024))])
    corps_quatre(b, hb, R, lx, lz, lr, lh, ((0, c[1] - (0.056 if petit else 0.070), c[2] - (0.030 if petit else 0.050)), 0.050 if petit else 0.066, 0.043 if petit else 0.050), 1700, pattes=0.046 if petit else 0.056, ventre=-0.9)
    def tete(p):
        d = sd_ellipsoid(p, c, (hr * 0.92, hr * 0.94, hr * 0.98)); d = smin(d, sd_ellipsoid(p, mu, (0.042, 0.038, 0.052) if not petit else (0.039, 0.035, 0.044)), 0.042)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (hr * 0.60 * s, c[1] - 0.018, c[2] + 0.012), (0.033, 0.036, 0.042)), 0.028)
        return d
    e = 0.06; b.dur("Tete", forme(tete, (-hr - e, mu[1] - e - 0.02, c[2] - hr - e), (hr + e, c[1] + hr + e, mu[2] + 0.052 + e), 1100, lambda v, n: ou(0.043 - np.linalg.norm((v - [0, mu[1] - 0.006, mu[2] + 0.022]) * [0.86, 1.0, 0.95], axis=1), et(0.013 - np.abs(v[:, 0]) - 0.20 * np.maximum(0, c[1] - 0.01 - v[:, 1]), v[:, 1] - c[1] + 0.022, v[:, 2] - c[2] - 0.015))))
    narines(b, 0.016, mu[1] + 0.010, mu[2] + 0.0485 if not petit else mu[2] + 0.041, "#7A4A4E"); sourire(b, 0.019, mu[1] - 0.012, mu[2] + (0.0475 if not petit else 0.041), 0.005, "#7A4A4E")
    b.dur("Yeux", *[oeil((0.041 if not petit else 0.048) * s, c[1] + 0.012, c[2] + hr * 0.70, 0.0165 if not petit else 0.0195, (0.62, 0.02, 1), 1.24, "#6B4630") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.033 * s, c[1] + 0.050, c[2] - 0.022), (0.050 * s, c[1] + 0.112, c[2] - 0.026), 0.0195, 2.2, "pointue", True, 200))
    # la criniere : des meches qui retombent d'un cote, et la frange entre les yeux
    k_ = 0.74 if petit else 1.0
    for k in range(10):
        t = k / 9; A = np.array([0.0, c[1] + 0.056 - (0.150 if not petit else 0.120) * t, c[2] - 0.050 - (0.078 if not petit else 0.056) * t]); s = 1 if k % 2 == 0 else -0.45; L = (0.100 + 0.020 * sin(k * 2.1)) * k_
        b.dur("Tete" if t < 0.50 else "Racine", ruban_([A, A + np.array([0.030 * s * k_, 0.020 * k_, -0.014]), A + np.array([0.056 * s * k_, -0.020 * k_, -0.022]), A + np.array([0.052 * s * k_, -L, -0.012])], [0.015 * k_, 0.020 * k_, 0.016 * k_, 0.004], 2, 7, 11))
    for x, L in ((0.0, 0.070), (0.020, 0.058), (-0.020, 0.062)): b.dur("Tete", ruban_([(x * 0.4, c[1] + 0.060, c[2] - 0.020), (x, c[1] + 0.072, c[2] + 0.024), (x * 1.5, c[1] + 0.062 - L * 0.5, c[2] + hr * 0.92), (x * 1.3, c[1] + 0.066 - L, c[2] + hr * 1.02)], [0.012, 0.015, 0.012, 0.003], 2, 7, 10))
    q0 = np.array([0, hb + 0.040, -R[2] * 0.93])
    for x, L in ((0.0, 0.200), (0.020, 0.180), (-0.020, 0.184), (0.011, 0.165), (-0.011, 0.170)): L *= k_; b.dur("Queue1", ruban_([q0, q0 + np.array([x * 0.7, 0.022, -0.036]), q0 + np.array([x * 1.6, -L * 0.42, -0.070]), q0 + np.array([x * 1.9, -L, -0.056])], [0.013, 0.023 * k_, 0.022 * k_, 0.004], 2, 7, 13))
    sabots(b, lx, lz, lr)
    if petit: return b.dur("Collier", collier((0, hb + 0.074, 0.098), 0.049, 0.046, -0.40))
    # la selle : un tapis, un siege, le pommeau, la sangle et les rienes
    sw = np.asarray(H("#8A5A3C"), float)[:3]; hb_ = hb
    tapis = forme(lambda p: smax(sd_ellipsoid(p, (0, hb_, -0.006), (0.0900, 0.0860, 0.146)), ou(np.abs(p[:, 2] + F32(0.008)) - F32(0.056), F32(hb_ - 0.018) - p[:, 1]), 0.006), (-0.11, hb_ - 0.04, -0.09), (0.11, hb_ + 0.11, 0.07), 520, 3, 0.0055, 0.0)
    siege = forme(lambda p: smin(sd_ellipsoid(p, (0, hb_ + 0.092, -0.012), (0.044, 0.014, 0.050)), sd_ellipsoid(p, (0, hb_ + 0.108, -0.056), (0.040, 0.020, 0.014)), 0.018), (-0.07, hb_ + 0.06, -0.09), (0.07, hb_ + 0.14, 0.06), 260, 0, 0.0050, 0.0); siege.c[:, :3] *= sw
    t = np.linspace(0, 2 * PI, 33); sangle = zone(sweep([(0.0880 * cos(a), hb_ + 0.0845 * sin(a), 0.022) for a in t], 0.0062, 6, "objet", H("#8A5A3C"), caps=False), 0); sangle.c[:, 3] = 1
    b.dur("Racine", tapis, siege, sangle, *[bille((0.012, 0.012, 0.008), (0.0885 * s, hb_ - 0.004, 0.026), H("#FFD35C"), 0, 10, 6, 0.1) for s in (1, -1)])
    for s in (1, -1): r_ = sweep([(0.036 * s, mu[1] + 0.006, mu[2] + 0.006), (0.060 * s, c[1] - 0.034, c[2] + 0.020), (0.064 * s, c[1] - 0.060, c[2] - 0.040)], 0.0036, 5, "objet", H("#8A5A3C"), n=10); r_.c[:, 3] = 1; b.dur("Tete", zone(r_, 0), bille((0.0085, 0.0085, 0.005), (0.0405 * s, mu[1] + 0.004, mu[2] + 0.004), H("#FFD35C"), 0, 9, 6, 0.1))
    m_ = np.array([(0.0425 * cos(a), mu[1] + 0.004 + 0.0385 * sin(a), mu[2] - 0.004) for a in t]); mus = zone(sweep(m_, 0.0040, 5, "objet", H("#8A5A3C"), caps=False), 0); mus.c[:, 3] = 1; b.dur("Tete", mus)
    return b.dur("Collier", collier((0, hb_ + 0.082, 0.128), 0.062, 0.058, -0.55))


def cerf():
    """Le grand cerf de la reserve, et ses bois comme deux branches."""
    c, hr = (0, 0.486, 0.176), 0.066; b = quatre("cerf", 0.272, None, c, hr, 0.044, 0.092, 0.0195, 0.214, dict(genre="m"), ((0, 0.312, -0.126), (0, 0.330, -0.150)), (0, 0.494, 0.226), [("OreilleG", "Tete", (0.050, 0.520, 0.150)), ("OreilleD", "Tete", (-0.050, 0.520, 0.150))])
    corps_quatre(b, 0.272, (0.070, 0.072, 0.128), 0.044, 0.092, 0.0195, 0.214, ((0, 0.424, 0.140), 0.052, 0.043), 1600, pattes=0.0, ventre=0.10)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.063, 0.062, 0.064)); d = smin(d, sd_ellipsoid(p, (0, 0.456, 0.236), (0.033, 0.029, 0.048)), 0.036)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.040 * s, 0.470, 0.184), (0.030, 0.030, 0.038)), 0.026)
        return d
    b.dur("Tete", forme(tete, (-0.11, 0.38, 0.06), (0.11, 0.58, 0.32), 950, lambda v, n: ou(0.040 - np.linalg.norm((v - [0, 0.442, 0.252]) * [0.90, 1.05, 0.85], axis=1), 0.428 - v[:, 1])), bille((0.0145, 0.0105, 0.0095), (0, 0.468, 0.279), H("#3A2A38")))
    b.dur("Yeux", *[oeil(0.040 * s, 0.496, 0.222, 0.0165, (0.60, 0.03, 1), 1.22, "#6B4630") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.046 * s, 0.516, 0.148), (0.122 * s, 0.538, 0.130), 0.026, 2.4, "longue", True, 240))
    B0 = H("#C79A6B")
    for s in (1, -1):
        A = [np.array(q) * np.array([s, 1, 1]) for q in ((0.022, 0.540, 0.166), (0.050, 0.606, 0.140), (0.104, 0.664, 0.122), (0.120, 0.750, 0.136), (0.098, 0.806, 0.160))]; bo = ruban_(A, [0.0135, 0.0125, 0.0110, 0.0085, 0.0028], 0, 8, 16); bo.c[:, :3] *= np.asarray(B0, float)[:3]; b.dur("Tete", bo)
        for i, (d, L) in ((1, ((0.15 * s, 0.55, 0.85), 0.082)), (2, ((0.95 * s, 0.55, 0.0), 0.080)), (2, ((-0.35 * s, 0.75, 0.55), 0.060)), (3, ((0.85 * s, 0.75, -0.15), 0.066))): u = np.array(d, float); u /= np.linalg.norm(u); b.dur("Tete", pointe(A[i], A[i] + u * L, 0.0098, 0, 7, B0, n=4))
    for x, z, r in ((0.030, 0.030, 0.0100), (-0.030, 0.016, 0.0105), (0.038, -0.022, 0.0095), (-0.036, -0.038, 0.0100), (0.014, -0.066, 0.0095), (-0.012, 0.052, 0.0085), (0.052, 0.010, 0.0085), (-0.053, -0.008, 0.0085)):
        q = np.array([x / 0.070, 0, z / 0.128]); h = np.sqrt(max(0.03, 1 - q[0] ** 2 - q[2] ** 2)); b.dur("Racine", bille((r, 0.0035, r), (x, 0.272 + 0.072 * h, z), H("#FFF1DC"), 0, 9, 5))
    sabots(b, 0.044, 0.092, 0.0195); b.dur("Queue1", forme(lambda p: sd_ellipsoid(p, (0, 0.322, -0.140), (0.022, 0.034, 0.020)), (-0.05, 0.27, -0.18), (0.05, 0.37, -0.10), 150, 2)); return b.dur("Collier", collier((0, 0.352, 0.120), 0.054, 0.050, -0.40))


def ecureuil():
    """Tout petit, tout roux, et une queue plus grande que lui."""
    c, hr = (0, 0.226, 0.078), 0.072; b = quatre("ecureuil", 0.112, None, c, hr, 0.034, 0.046, 0.0165, 0.070, dict(genre="m", bond=1), ((0, 0.112, -0.066), (0, 0.170, -0.150)), (0, 0.234, 0.128), [("OreilleG", "Tete", (0.038, 0.286, 0.070)), ("OreilleD", "Tete", (-0.038, 0.286, 0.070))])
    corps_quatre(b, 0.112, (0.058, 0.062, 0.076), 0.034, 0.046, 0.0165, 0.070, ((0, 0.176, 0.060), 0.046, 0.040), 1100, pattes=0.0, ventre=0.10)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.074, 0.066, 0.066)); d = smin(d, sd_ellipsoid(p, (0, 0.206, 0.132), (0.024, 0.020, 0.028)), 0.028)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.050 * s, 0.206, 0.092), (0.034, 0.030, 0.036)), 0.02)
        return d
    b.dur("Tete", forme(tete, (-0.11, 0.13, -0.02), (0.11, 0.32, 0.19), 900, lambda v, n: et(0.216 - v[:, 1] + 0.25 * np.clip(np.abs(v[:, 0]) - 0.03, 0, 1), v[:, 2] - 0.062)), bille((0.0095, 0.0080, 0.0080), (0, 0.213, 0.158), H("#4A2E3A")), bille((0.0075, 0.0100, 0.0040), (0, 0.188, 0.147), H("#FFF8EA"), seg=8, rings=5))
    b.dur("Yeux", *[oeil(0.037 * s, 0.234, 0.126, 0.0165, (0.50, 0.03, 1), 1.20, "#3A2A38") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.037 * s, 0.276, 0.070), (0.052 * s, 0.338, 0.064), 0.021, 2.2, "pointue", True, 200), pointe((0.050 * s, 0.326, 0.062), (0.060 * s, 0.372, 0.060), 0.0110, 1, 7), pointe((0.046 * s, 0.328, 0.062), (0.044 * s, 0.366, 0.056), 0.0085, 1, 7))
    queue(b, [(0, 0.108, -0.060), (0, 0.112, -0.122), (0, 0.190, -0.184), (0, 0.300, -0.182), (0, 0.366, -0.120), (0, 0.342, -0.070)], [0.018, 0.040, 0.060, 0.062, 0.044, 0.014], 900, bout=0.10)
    g = lathe([(0, -0.016), (0.014, -0.010), (0.017, 0.004), (0.012, 0.016), (0, 0.020)], 12, "objet", H("#B4763F")); g.transform(T(0, 0.118, 0.100)); g.c[:, 3] = 1; cu = lathe([(0, 0.016), (0.018, 0.010), (0.019, 0.016), (0.010, 0.026), (0, 0.028)], 12, "objet", H("#7A4E30")); cu.transform(T(0, 0.118, 0.100)); cu.c[:, 3] = 1; b.dur("Racine", zone(g, 0), zone(cu, 0)); return b.dur("Collier", collier((0, 0.164, 0.056), 0.050, 0.046, -0.20))


def capybara():
    """Rien ne le presse. Il a une mandarine sur la tete, et il le sait."""
    c, hr = (0, 0.262, 0.146), 0.080; b = quatre("capybara", 0.158, None, c, hr, 0.056, 0.086, 0.0265, 0.086, dict(genre="m"), ((0, 0.160, -0.150), (0, 0.160, -0.160)), (0, 0.276, 0.196), [("OreilleG", "Tete", (0.050, 0.326, 0.104)), ("OreilleD", "Tete", (-0.050, 0.326, 0.104))])
    corps_quatre(b, 0.158, (0.100, 0.092, 0.150), 0.056, 0.086, 0.0265, 0.086, ((0, 0.214, 0.112), 0.074, 0.064), 1500, pattes=0.030, ventre=-0.9, k=0.05)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.074, 0.070, 0.082)); q = np.abs(p - P(0, 0.244, 0.212)) - P(0.030, 0.024, 0.026); bo = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(np.max(q, axis=1), 0) - F32(0.026); d = smin(d, bo, 0.040)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.050 * s, 0.234, 0.160), (0.036, 0.034, 0.050)), 0.03)
        return d
    b.dur("Tete", forme(tete, (-0.12, 0.15, 0.03), (0.12, 0.36, 0.30), 1100, lambda v, n: 0.050 - np.linalg.norm((v - [0, 0.246, 0.262]) * [0.80, 0.95, 1.1], axis=1))); narines(b, 0.018, 0.262, 0.2625, "#4A3038", 0.0060); sourire(b, 0.026, 0.226, 0.2610, 0.004, "#4A3038", 0.0025)
    b.dur("Yeux", *[oeil(0.053 * s, 0.288, 0.186, 0.0135, (0.72, 0.05, 1), 0.92, "#3A2A30") for s in (1, -1)])
    for s in (1, -1): b.dur("Tete", bille((0.020, 0.0075, 0.013), (0.0545 * s, 0.301, 0.187), (1, 1, 1), 1, 12, 7))      # la paupiere : il est a moitie endormi
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.048 * s, 0.316, 0.104), (0.066 * s, 0.348, 0.098), 0.0170, 2.2, "ronde", True, 140))
    o = np.array([0, 0.3585, 0.138]); m = bille((0.036, 0.031, 0.036), tuple(o), H("#FF9A3D"), 0, 16, 11); b.dur("Tete", m, bille((0.007, 0.004, 0.007), tuple(o + [0, 0.030, 0]), H("#5A8F4A"), seg=8, rings=5)); f = extrude([(0, -0.006), (0.020, -0.010), (0.034, 0.0), (0.020, 0.010), (0, 0.006)], 0.003, "objet", H("#6DB56A"), 0.0008); f.transform(T(0.004, 0.3905, 0.136) @ Ry(24) @ Rz(22) @ Rx(-90)); f.c[:, 3] = 1; b.dur("Tete", zone(f, 0)); return b.dur("Collier", collier((0, 0.206, 0.112), 0.082, 0.070, -0.75))


def flamant():
    """Une patte, puis l'autre. Le cou en point d'interrogation."""
    o = [("Racine", None, (0, 0.318, 0)), ("Tete", "Racine", (0, 0.372, 0.078)), ("Yeux", "Tete", (0, 0.602, 0.128)), ("PatteAvG", "Racine", (0.028, 0.284, 0)), ("PatteAvD", "Racine", (-0.028, 0.284, 0)), ("AileG", "Racine", (0.062, 0.344, 0.020)), ("AileD", "Racine", (-0.062, 0.344, 0.020)), ("Queue1", "Racine", (0, 0.330, -0.096)), ("Queue2", "Queue1", (0, 0.330, -0.130)), ("Collier", "Racine", (0, 0.372, 0.070))]
    b = Bete("flamant", o, dict(genre="m", deux=1)); b.dur("Racine", forme(lambda p: smin(sd_ellipsoid(p, (0, 0.324, -0.010), (0.068, 0.058, 0.100)), sd_ellipsoid(p, (0, 0.342, -0.100), (0.036, 0.028, 0.050)), 0.03), (-0.10, 0.24, -0.18), (0.10, 0.42, 0.12), 800, 1))
    cou = [(0, 0.350, 0.062), (0, 0.396, 0.124), (0, 0.462, 0.128), (0, 0.512, 0.074), (0, 0.566, 0.062), (0, 0.602, 0.094)]; b.dur("Tete", forme(lambda p: smin(sd_tube(p, cou, [0.034, 0.027, 0.022, 0.020, 0.021, 0.026], 14), sd_ellipsoid(p, (0, 0.602, 0.104), (0.037, 0.035, 0.042)), 0.012), (-0.07, 0.30, 0.0), (0.07, 0.66, 0.18), 900, 1))
    bec = sweep([(0, 0.596, 0.136), (0, 0.590, 0.168), (0, 0.566, 0.186), (0, 0.542, 0.182)], [0.0175, 0.0155, 0.0115, 0.0030], 10, "objet", H("#FFF1DC"), n=16); k = np.clip((0.574 - bec.v[:, 1:2]) / 0.006, 0, 1); bec.c[:, :3] = bec.c[:, :3] * (1 - k) + np.asarray(H("#3A2A38"), float)[:3] * k; bec.c[:, 3] = 1; b.dur("Tete", zone(bec, 0))
    b.dur("Yeux", *[oeil(0.0300 * s, 0.612, 0.122, 0.0108, (0.95, 0.05, 0.55), 1.15, "#3A2A38") for s in (1, -1)])
    for s, n in ((1, "PatteAvG"), (-1, "PatteAvD")):
        L = [sweep([(0.028 * s, 0.290, 0.0), (0.028 * s, 0.150, -0.006), (0.028 * s, 0.010, 0.0)], [0.0088, 0.0074, 0.0068], 8, "objet", H("#F2788F"), n=10), bille((0.0115, 0.0115, 0.0115), (0.028 * s, 0.150, -0.006), H("#E8627C"), seg=9, rings=6)] + [sweep([(0.028 * s, 0.009, 0.0), (0.028 * s + dx, 0.006, dz)], [0.0076, 0.0046], 6, "objet", H("#E8627C")) for dx, dz in ((0, 0.046), (0.024, 0.034), (-0.024, 0.034))]
        for q in L: q.c[:, 3] = 0.95; b.dur(n, zone(q, 0))
    for s, n in ((1, "AileG"), (-1, "AileD")):
        b.dur(n, forme(lambda p, s=s: smin(sd_ellipsoid(p, (0.066 * s, 0.338, -0.006), (0.016, 0.040, 0.070)), sd_ellipsoid(p, (0.060 * s, 0.330, -0.084), (0.011, 0.020, 0.040)), 0.02), (min(0.03 * s, 0.10 * s), 0.28, -0.15), (max(0.03 * s, 0.10 * s), 0.40, 0.09), 240, 2, 0.0050, 0.02))
        pl = ruban_([(0.066 * s, 0.316, -0.070), (0.058 * s, 0.310, -0.120), (0.050 * s, 0.306, -0.152)], [0.010, 0.012, 0.003], 0, 6, 8); pl.c[:, :3] *= np.asarray(H("#4A3A4A"), float)[:3]; b.dur(n, pl)
    for x, L in ((0, 0.075), (0.018, 0.062), (-0.018, 0.062)): b.dur("Queue1", ruban_([(x * 0.4, 0.344, -0.112), (x, 0.350, -0.148), (x * 1.4, 0.336, -0.112 - L)], [0.013, 0.016, 0.004], 2, 6, 8))
    return b.dur("Collier", collier((0, 0.372, 0.092), 0.034, 0.034, -0.55))


def tortue():
    """Deux cents ans, et toujours pas pressee. Une petite foret pousse sur son dos."""
    c, hr = (0, 0.150, 0.176), 0.050; b = quatre("tortue", 0.104, None, c, hr, 0.078, 0.082, 0.0285, 0.066, dict(genre="f"), ((0, 0.074, -0.140), (0, 0.070, -0.162)), (0, 0.158, 0.212), ())
    corps_quatre(b, 0.092, (0.104, 0.048, 0.128), 0.078, 0.082, 0.0285, 0.066, ((0, 0.128, 0.150), 0.036, 0.032), 1000, pattes=0.0, ventre=0.2, k=0.03)
    # la carapace : un dome, un rebord, des ecailles a six cotes
    b.dur("Racine", forme(lambda p: smax(sd_ellipsoid(p, (0, 0.094, -0.012), (0.124, 0.112, 0.146)), F32(0.088) - p[:, 1], 0.010), (-0.16, 0.06, -0.19), (0.16, 0.23, 0.16), 900, 2, 0.0062, 0.06)); t = np.linspace(0, 2 * PI, 33); re = zone(sweep([(0.124 * cos(a), 0.094, -0.012 + 0.146 * sin(a)) for a in t], 0.0125, 8, "objet", (1, 1, 1), caps=False), 3); re.c[:, 3] = 1; b.dur("Racine", re)
    for x, z, r in ((0, -0.012, 0.040), (0, 0.062, 0.034), (0, -0.086, 0.034), (0.062, 0.026, 0.034), (-0.062, 0.026, 0.034), (0.062, -0.050, 0.034), (-0.062, -0.050, 0.034), (0.050, 0.092, 0.022), (-0.050, 0.092, 0.022), (0.048, -0.116, 0.022), (-0.048, -0.116, 0.022)):
        q = np.array([x / 0.124, 0, (z + 0.012) / 0.146]); h = np.sqrt(max(0.05, 1 - q[0] ** 2 - q[2] ** 2)); n = np.array([q[0] / 0.124, h / 0.112, q[2] / 0.146]); n /= np.linalg.norm(n); e = extrude([(cos(k * PI / 3 + 0.52) * r, sin(k * PI / 3 + 0.52) * r) for k in range(6)], 0.010, "objet", (1, 1, 1), 0.0035); teinte(e); e.transform(T(x + n[0] * 0.002, 0.094 + 0.112 * h + n[1] * 0.002, z + n[2] * 0.002) @ frame_from(n) @ Rx(-90)); e.c[:, 3] = 1; b.dur("Racine", zone(e, 3))
    for x, z, h, col in ((0.022, -0.020, 0.044, "#6DB56A"), (-0.020, 0.012, 0.034, "#8ED07E"), (0.004, -0.050, 0.030, "#5EA75F")): b.dur("Racine", bille((0.0055, h * 0.45, 0.0055), (x, 0.206 + h * 0.35, z), H("#8A5E3E"), 0, 7, 5), bille((0.022, 0.020, 0.022), (x, 0.212 + h * 0.85, z), H(col), 0, 11, 8))
    def tete(p): return smin(sd_ellipsoid(p, c, (0.050, 0.046, 0.054)), sd_ellipsoid(p, (0, 0.136, 0.212), (0.032, 0.025, 0.028)), 0.024)
    b.dur("Tete", forme(tete, (-0.08, 0.08, 0.09), (0.08, 0.23, 0.27), 620, 1)); sourire(b, 0.022, 0.134, 0.2385, 0.006, "#5A4A3A", 0.0022, 0.008); narines(b, 0.007, 0.148, 0.2385, "#5A4A3A", 0.0028)
    b.dur("Yeux", *[oeil(0.034 * s, 0.166, 0.206, 0.0128, (0.72, 0.05, 1), 1.10, "#3A2A30") for s in (1, -1)])
    for s in (1, -1): b.dur("Tete", bille((0.0165, 0.0060, 0.0110), (0.0355 * s, 0.1785, 0.205), (1, 1, 1), 1, 11, 7))
    b.dur("Queue1", ruban_([(0, 0.080, -0.132), (0, 0.072, -0.160), (0, 0.060, -0.182)], [0.014, 0.010, 0.003], 1, 7, 7)); return b.dur("Collier", collier((0, 0.122, 0.142), 0.040, 0.038, -0.45))


LISTE = {"poney": poney, "poulain": lambda: poney("poulain", True), "cerf": cerf, "ecureuil": ecureuil, "capybara": capybara, "flamant": flamant, "tortue": tortue}
if __name__ == "__main__":
    p = os.path.join(ROOT, "data", "betes_points.json"); pts = json.load(open(p))
    for n in (sys.argv[1:] or LISTE): pts[n] = LISTE[n]().ecrire()
    json.dump(pts, open(p, "w"), ensure_ascii=False, indent=1)
