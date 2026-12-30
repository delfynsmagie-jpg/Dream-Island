"""Les meubles gagnes au Circuit Etincelle : chez Cambouis (voitures) et chez Petarade (motos).

python3 tools/art/bolides_objets.py [fiches]
Sorties : assets/models/meubles_circuit.glb et les fiches de data/meubles.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, mfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static, Mesh, grid_faces  # noqa: E402
from meubles import round_poly, z2  # noqa: E402

GOMME, GOMME2, NOIR, BLANC, CHROME = H("#3A3748"), H("#4C4860"), H("#2E2A3E"), H("#FBF7EE"), H("#C9D2E3")


def pneu(R, w, M=None, zone=0, c=GOMME, creux=0.58, seg=24, crampons=True):
    """Un pneu couche a plat, epais de w."""
    M = np.eye(4) if M is None else M; r = R * creux; h = w / 2; ms = [La([(r, -h * 0.70), (r + 0.012, -h), (R * 0.90, -h), (R, -h * 0.62), (R, h * 0.62), (R * 0.90, h), (r + 0.012, h), (r, h * 0.70), (r, -h * 0.70)], 0, 0, 0, zone, c, seg, M=M), La([(r - 0.001, h * 0.68), (r - 0.001, -h * 0.68)], 0, 0, 0, zone, c, seg, M=M)]
    if crampons:
        n = 12
        for k in range(n): a = 2 * PI * k / n; ms.append(B(0.038, w * 0.34, 0.016, 0, 0, 0, zone, c if c is None else GOMME2, 0.004, M=M @ Ry(np.degrees(a)) @ T(0, (0.18 if k % 2 else -0.18) * w - w * 0.17, R - 0.002)))
    return ms


def damier(L, Ht, n, k, M, onde=0.05, ep=0.012):
    """Un drapeau a damier qui flotte, des deux cotes."""
    ms = []
    for face in (1, -1):
        for q in (0, 1):
            V, F = [], []
            for i in range(n):
                for j in range(k):
                    if (i + j) % 2 != q: continue
                    b = len(V)
                    for u, v in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)): x = L * u / n; V.append((x, Ht * v / k - 0.05 * L * sin(u / n * 2.2), onde * sin(u / n * 5.2 + v * 0.18) * (0.25 + u / n) + face * ep * 0.5))
                    F += [[b, b + 1, b + 2], [b, b + 2, b + 3]] if face > 0 else [[b, b + 2, b + 1], [b, b + 3, b + 2]]
            m = Mesh(np.array(V, float), np.array(F)); m.recompute_normals(); m = z2(m, 0 if q else 3); m.c[:, :3] = NOIR if q else np.array(BLANC) if False else (NOIR if q else np.ones(3)); m.transform(M); ms.append(m)
    return ms


def drapeau_damier():
    ms = [La([(0, 0), (0.200, 0), (0.205, 0.020), (0.150, 0.045), (0.060, 0.060), (0.045, 0.095), (0, 0.100)], 0, 0, 0, 1, None, 30), Tu([(0, 0.05, 0), (0, 1.62, 0)], 0.020, 0, CHROME, 10), Sp(0.042, 0.042, 0.042, 0, 1.655, 0, 2, None, 14, 10)]
    return ms + damier(0.78, 0.50, 7, 5, T(0.016, 1.08, 0) @ Ry(-8)) + [Tu([(0, y, -0.022), (0.022, y, 0), (0, y, 0.022), (-0.022, y, 0), (0, y, -0.022)], 0.008, 2, None, 6) for y in (1.10, 1.56)]


def pile_pneus():
    """Trois pneus empiles, un raye, et un petit drapeau plante au milieu."""
    ms = pneu(0.330, 0.170, T(0.000, 0.085, 0.000)) + pneu(0.320, 0.165, T(0.014, 0.252, -0.010) @ Ry(20), 1, None) + pneu(0.330, 0.170, T(-0.010, 0.420, 0.008) @ Ry(41))
    for k in range(8): a = PI * k / 4; ms.append(B(0.090, 0.090, 0.010, 0, 0, 0, 3, None, 0.004, M=T(0.014, 0.207, -0.010) @ Ry(np.degrees(a)) @ T(0, 0, 0.322)))
    ms += [La([(0.190, 0), (0.0, 0.004)], -0.010, 0.440, 0.008, 0, H("#6B4A3E"), 22), Tu([(0.02, 0.43, 0), (0.05, 1.03, 0.0)], 0.013, 0, CHROME, 8), Sp(0.026, 0.026, 0.026, 0.0515, 1.045, 0, 2, None, 11, 8)]
    ms += damier(0.38, 0.26, 5, 4, T(0.052, 0.76, 0) @ Rz(-4) @ Ry(-12), 0.030)
    for x, z, s in ((-0.10, 0.06, 1.0), (-0.05, -0.11, 0.85), (-0.13, -0.05, 0.7)):
        for q in range(5): a = 2 * PI * q / 5; ms.append(Sp(0.030 * s, 0.013, 0.022 * s, x + cos(a) * 0.030 * s, 0.505 + 0.02 * s, z + sin(a) * 0.030 * s, 2, None, 9, 5))
        ms += [Sp(0.017 * s, 0.014, 0.017 * s, x, 0.514 + 0.02 * s, z, 0, H("#FFD35C"), 8, 5), Tu([(x, 0.44, z), (x, 0.515, z)], 0.006, 0, H("#5FA95A"), 5)]
    return ms


def fauteuil_pneu():
    """Un gros pneu couche pour l'assise, un autre dresse pour le dossier, deux coussins."""
    ms = pneu(0.420, 0.250, T(0, 0.165, 0.02), creux=0.60, seg=34); D = T(0, 0.560, -0.285) @ Rx(-78)
    ms += pneu(0.340, 0.150, D, creux=0.60, seg=32); ms += [La([(0, 0.045), (0.150, 0.042), (0.205, 0.020), (0.212, -0.010), (0.200, -0.035), (0, -0.040)], 0, 0, 0, 1, None, 30, M=D), La([(0, 0.082), (0.180, 0.078), (0.262, 0.050), (0.278, 0.010), (0.260, -0.030), (0, -0.035)], 0, 0.300, 0.02, 1, None, 34)]
    ms += [St(0.060, 0, 0, 0, 2, None, 0.020, M=D @ Rx(-90) @ T(0, 0, 0.044)), La([(0.262, 0), (0.272, 0.010), (0.262, 0.020)], 0, 0.302, 0.02, 2, None, 34)]
    for s in (1, -1): ms += [Tu([(0.30 * s, 0.26, -0.20), (0.39 * s, 0.43, -0.12), (0.40 * s, 0.455, 0.06), (0.34 * s, 0.40, 0.19)], 0.032, 2, None, 10, n=14), Sp(0.040, 0.034, 0.040, 0.335 * s, 0.392, 0.195, 3, None, 12, 8)]
    return ms + [Cy(0.050, 0.060, 0.045, x, 0, z, 0, NOIR, 14, b=0.010) for x, z in ((0.25, 0.22), (-0.25, 0.22), (0.25, -0.20), (-0.25, -0.20))]


def roue(x, y, z, R, w, s):
    M = T(x, y, z) @ Rz(90); ms = pneu(R, w, M, creux=0.62, seg=22, crampons=False); ms += [La([(0, w * 0.42), (R * 0.20, w * 0.46), (R * 0.40, w * 0.30), (R * 0.62, w * 0.40), (R * 0.62, -w * 0.40), (0, -w * 0.42)], 0, 0, 0, 3, None, 24, M=M @ (Rx(180) if s > 0 else np.eye(4)))]
    for k in range(5): a = 2 * PI * k / 5; ms.append(B(w * 0.10, R * 0.36, 0.028, 0, 0, 0, 0, CHROME, 0.006, M=T(x + s * w * 0.40, y, z) @ Rx(np.degrees(a)) @ T(0, R * 0.12, 0)))
    return ms + [Sp(0.016, 0.026, 0.026, x + s * w * 0.46, y, z, 2, None, 10, 7)]


def lit_bolide():
    """Un lit en voiture de course : quatre roues, un aileron pour tete de lit, deux phares pour veilleuse."""
    ms = [Ex([(-0.52, -0.98), (0.52, -0.98), (0.56, -0.30), (0.54, 0.55), (0.40, 0.98), (0.16, 1.16), (-0.16, 1.16), (-0.40, 0.98), (-0.54, 0.55), (-0.56, -0.30)][::-1], 0.20, 0, 0.245, 0, 1, None, 0.045, M=T(0, 0.245, 0) @ Rx(90) @ T(0, -0.245, 0))]
    ms = [m for m in ms]; base = []
    # la coque : une cuve arrondie, plus haute sur les cotes
    P = [(-0.98, 0.52), (-0.40, 0.57), (0.40, 0.55), (0.86, 0.44), (1.12, 0.20)]; Z = np.array([p[0] for p in P]); X = np.array([p[1] for p in P]); V = []; n, k = 25, 9
    zz = np.linspace(-0.98, 1.16, n); xx = np.interp(zz, Z, X); xx[-1] = 0.10
    for z, x in zip(zz, xx):
        h = 0.43 + 0.10 * np.clip((-z - 0.35) / 0.6, 0, 1) - 0.13 * np.clip((z - 0.55) / 0.6, 0, 1); bas = 0.13
        for u in np.linspace(0, 1, k):                                                # du flanc gauche au flanc droit, en passant par-dessus
            a = PI * u; V.append((-cos(a) * x * (1.0 if u in (0, 1) else 1.02), bas + (h - bas) * sin(a) ** 0.55, z))
    m = Mesh(np.array(V, float), grid_faces(n, k)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m = z2(m, 1); m.c[:, :3] = 1.0; base.append(m); base += [B(1.00, 0.05, 1.96, 0, 0.105, -0.02, 0, NOIR, 0.02)]
    # l'habitacle : le matelas, le drap, l'oreiller
    base += [B(0.84, 0.16, 1.46, 0, 0.42, -0.18, 0, BLANC, 0.06, 2), B(0.88, 0.075, 0.98, 0, 0.53, 0.07, 3, None, 0.032, 2), B(0.885, 0.080, 0.15, 0, 0.535, -0.44, 0, BLANC, 0.032, 2), B(0.60, 0.13, 0.32, 0, 0.545, -0.70, 0, BLANC, 0.060, 3)]
    base += [B(0.10, 0.012, 0.92, 0, 0.603, 0.07, 1, None, 0.004)] + [St(0.10, 0.24, 0.606, 0.16, 2, None, 0.012, M=T(0.24, 0.606, 0.16) @ Rx(-90) @ T(-0.24, -0.606, -0.16))]
    # le bourrelet du cockpit et les flancs hauts
    q = np.linspace(-1, 1, 33); base.append(Tu([(0.475 * np.sign(u) * min(1, abs(u) * 1.9), 0.505 + 0.050 * (abs(u) > 0.5) * 0, 0.62 - 1.46 * max(0, (abs(u) - 0.52) / 0.48)) for u in q], 0.040, 2, None, 10))
    # l'aileron, tete de lit
    base += [B(1.24, 0.045, 0.30, 0, 1.02, -0.98, 2, None, 0.020, 2, M=None)] + [B(0.045, 0.27, 0.36, 0.63 * s, 0.93, -0.98, 1, None, 0.018, 2) for s in (1, -1)] + [B(0.050, 0.50, 0.16, 0.30 * s, 0.54, -0.97, 0, NOIR, 0.016) for s in (1, -1)] + [B(0.96, 0.44, 0.070, 0, 0.50, -0.955, 1, None, 0.030, 2)]
    # le museau et l'aileron avant
    base += [B(1.16, 0.035, 0.24, 0, 0.115, 1.10, 2, None, 0.014, 2)] + [B(0.035, 0.13, 0.28, 0.585 * s, 0.115, 1.10, 1, None, 0.012) for s in (1, -1)]
    for s in (1, -1): base += roue(0.655 * s, 0.215, 0.66, 0.215, 0.185, s) + roue(0.665 * s, 0.245, -0.66, 0.245, 0.215, s); base += [Tu([(0.40 * s, 0.25, 0.66), (0.62 * s, 0.215, 0.66)], 0.024, 0, CHROME, 8), Tu([(0.40 * s, 0.26, -0.66), (0.62 * s, 0.245, -0.66)], 0.028, 0, CHROME, 8)]
    for s in (1, -1): base += [Sp(0.075, 0.060, 0.050, 0.27 * s, 0.350, 0.945, 0, BLANC, 16, 10), Sp(0.055, 0.044, 0.040, 0.27 * s, 0.350, 0.968, 0, H("#FFE9A8"), 14, 9, glow=0.95)]
    base += [La([(0, 0.010), (0.135, 0.010), (0.140, 0), (0, 0)], 0, 0, 0, 3, None, 26, M=T(0, 0.408, 0.80) @ Rx(12))] + [St(0.085, 0, 0, 0, 2, None, 0.014, M=T(0, 0.424, 0.803) @ Rx(-78))]
    return [m.transform(S(0.93)) for m in base]


def volant_or():
    """Le volant d'or, sur son socle : il tourne encore tout seul, la nuit."""
    ms = [La([(0, 0), (0.170, 0), (0.176, 0.020), (0.150, 0.046), (0.120, 0.052), (0.112, 0.085), (0, 0.088)], 0, 0, 0, 1, None, 30), La([(0.030, 0.080), (0.022, 0.140), (0.020, 0.210), (0.034, 0.250), (0, 0.255)], 0, 0, 0, 2, None, 18)]
    c = np.array([0, 0.430, 0.005]); M = T(*c) @ Rx(-12); a = np.linspace(0, 2 * PI, 37); ms.append(Tu([(sin(t) * 0.185, (cos(t) * 0.185 if cos(t) > -0.62 else -0.62 * 0.185), 0) for t in a], 0.0235, 2, None, 10, caps=False).transform(M))
    for t in (0.0, 2.15, -2.15): u = np.array([sin(t + PI / 2) if t == 0 else sin(t), cos(t + PI / 2) if t == 0 else cos(t), 0])
    for u in ((1, 0.10, 0), (-1, 0.10, 0), (0, -0.62, 0)): ms.append(Tu([(0, 0, 0.004), tuple(np.array(u) * 0.178)], [0.026, 0.016], 2, None, 8).transform(M))
    ms += [La([(0, 0.030), (0.040, 0.028), (0.056, 0.012), (0.056, -0.010), (0, -0.014)], 0, 0, 0, 3, None, 24, M=M @ Rx(90)), St(0.034, 0, 0, 0, 1, None, 0.012, M=M @ T(0, 0, 0.034))]
    for s in (1, -1): ms.append(Tu([(sin(t) * 0.186 * s, cos(t) * 0.186, 0) for t in np.linspace(1.10, 1.95, 9)], 0.0285, 1, None, 10).transform(M))
    return ms


def borne_essence():
    """Une vieille pompe a essence. Elle ne donne plus que de la limonade."""
    ms = [B(0.52, 0.09, 0.42, 0, 0, 0, 0, H("#D9D2E3"), 0.03, 2), B(0.42, 0.92, 0.30, 0, 0.09, 0, 1, None, 0.07, 4), B(0.46, 0.06, 0.34, 0, 0.98, 0, 0, CHROME, 0.024, 2), B(0.38, 0.32, 0.26, 0, 1.03, 0, 1, None, 0.09, 4), B(0.26, 0.20, 0.018, 0, 1.075, 0.128, 0, BLANC, 0.012, 2)]
    ms += [B(0.20, 0.010, 0.008, 0, 1.11 + 0.045 * k, 0.139, 0, NOIR, 0.002) for k in range(3)] + [Tu([(0, 1.12, 0.143), (0.055, 1.20, 0.143)], 0.006, 0, H("#E8455A"), 5)]
    ms += [Cy(0.045, 0.050, 0.05, 0, 1.33, 0, 0, CHROME, 18), Sp(0.150, 0.150, 0.085, 0, 1.515, 0, 0, H("#FFF3CF"), 24, 16, glow=0.85), Tu([(sin(t) * 0.152, 1.515 + cos(t) * 0.152, 0) for t in np.linspace(0, 2 * PI, 29)], 0.018, 2, None, 8, caps=False), St(0.085, 0, 1.515, 0.082, 1, None, 0.018), St(0.085, 0, 1.515, -0.082, 1, None, 0.018)]
    ms += [B(0.30, 0.34, 0.016, 0, 0.42, 0.150, 2, None, 0.030, 2), B(0.24, 0.05, 0.010, 0, 0.665, 0.160, 0, BLANC, 0.008)] + [B(0.36, 0.030, 0.020, 0, 0.20 + 0.06 * k, 0.146, 3, None, 0.008) for k in range(2)]
    # une goutte dessinee, le tuyau, le pistolet
    ms += [La([(0, 0.09), (0.018, 0.055), (0.042, 0.010), (0.044, -0.018), (0.026, -0.044), (0, -0.050)], 0, 0.575, 0.158, 1, None, 18, rz=0.22), Tu([(0.215, 0.86, 0.0), (0.330, 0.80, 0.02), (0.345, 0.42, 0.03), (0.300, 0.24, 0.03), (0.262, 0.42, 0.04), (0.252, 0.66, 0.05)], 0.019, 0, NOIR, 9, n=26), B(0.05, 0.13, 0.05, 0.252, 0.64, 0.05, 2, None, 0.016, 2), Tu([(0.252, 0.77, 0.05), (0.252, 0.82, 0.055), (0.236, 0.87, 0.10)], 0.014, 0, CHROME, 8, n=8)]
    return ms + [Cy(0.028, 0.028, 0.03, 0.212, 0.845, 0, 0, CHROME, 12, M=None)]


def petite_moto(k=1.0, zone=2, c=None, zone2=3, M=None):
    """Une moto de profil, le nez vers +x."""
    M = np.eye(4) if M is None else M; ms = []
    for x, R in ((-0.200, 0.108), (0.215, 0.108)):
        a = np.linspace(0, 2 * PI, 27); ms += [Tu([(x + cos(t) * R, R + sin(t) * R + 0.016, 0) for t in a], 0.024, zone, c, 9, caps=False), Sp(0.026, 0.026, 0.030, x, R + 0.016, 0, zone2, None, 10, 7)] + [Tu([(x - cos(t) * R, R + 0.016 - sin(t) * R, 0), (x + cos(t) * R, R + 0.016 + sin(t) * R, 0)], 0.0062, zone, c, 5) for t in (0.3, 1.35, 2.4)]
    y = 0.016
    ms += [Tu([(-0.200, 0.108 + y, 0), (-0.030, 0.125 + y, 0), (0.045, 0.250 + y, 0), (0.120, 0.300 + y, 0)], 0.017, zone, c, 8, n=12), Tu([(-0.200, 0.108 + y, 0), (-0.110, 0.245 + y, 0), (0.030, 0.260 + y, 0)], 0.015, zone, c, 8, n=10)]
    for s in (1, -1): ms += [Tu([(0.215, 0.108 + y, 0.034 * s), (0.150, 0.300 + y, 0.034 * s), (0.128, 0.350 + y, 0.026 * s)], 0.0110, zone, c, 7, n=9), Tu([(0.128, 0.350 + y, 0.020 * s), (0.110, 0.372 + y, 0.075 * s), (0.082, 0.366 + y, 0.112 * s)], 0.0105, zone, c, 7, n=8), Tu([(-0.040, 0.118 + y, 0.044 * s), (-0.170, 0.100 + y, 0.050 * s), (-0.300, 0.142 + y, 0.050 * s)], [0.013, 0.015, 0.022], zone, c, 9, n=11)]
    ms += [Sp(0.082, 0.052, 0.050, 0.045, 0.292 + y, 0, zone2, None, 18, 12), Sp(0.105, 0.028, 0.046, -0.105, 0.282 + y, 0, zone2, None, 16, 9), Sp(0.055, 0.050, 0.044, -0.010, 0.165 + y, 0, zone, c, 14, 9), Sp(0.036, 0.036, 0.034, 0.172, 0.330 + y, 0, zone, c, 13, 9), Ex([(-0.300, 0.300), (-0.190, 0.290), (-0.160, 0.318), (-0.300, 0.336)], 0.062, 0, y, 0, zone2, None, 0.010)]
    return [m.transform(M @ S(k)) for m in ms]


def moto_or():
    """La moto d'or, sur un rocher du canyon."""
    ms = [La([(0, 0), (0.235, 0), (0.242, 0.022), (0.215, 0.045), (0.190, 0.050), (0, 0.052)], 0, 0, 0, 1, None, 34), Sp(0.200, 0.070, 0.105, 0, 0.055, 0, 0, H("#D98A4E"), 16, 8), Sp(0.110, 0.055, 0.085, 0.080, 0.090, 0.0, 0, H("#E8A05C"), 13, 7)]
    return ms + petite_moto(0.98, 2, None, 3, T(0, 0.108, 0) @ Rz(13)) + [St(0.040, 0, 0.026, 0.236, 2, None, 0.012)]


def enseigne_moto():
    """Un neon de garage : une moto en tubes de lumiere, sur une plaque de tole."""
    Q = [(sx * 0.35 + cos(a + b) * 0.11, sy * 0.20 + sin(a + b) * 0.11) for sx, sy, b in ((1, 1, 0), (-1, 1, PI / 2), (-1, -1, PI), (1, -1, 3 * PI / 2)) for a in np.linspace(0, PI / 2, 6)]
    ms = [Ex(Q, 0.030, 0, 0.0, 0.015, 1, None, 0.010)]; z = 0.052; L = lambda P, r=0.0125, k=2, n=None: Tu([(x, y, z) for x, y in P], r, k, None, 8, n=n, glow=0.95)
    a = np.linspace(0, 2 * PI, 27)
    for x in (-0.215, 0.215): ms += [L([(x + cos(t) * 0.112, -0.085 + sin(t) * 0.112) for t in a]), L([(x + cos(t) * 0.040, -0.085 + sin(t) * 0.040) for t in a], 0.0085, 3)]
    ms += [L([(-0.215, -0.085), (-0.060, -0.075), (0.030, 0.050), (0.130, 0.105)], n=14), L([(0.215, -0.085), (0.150, 0.080), (0.115, 0.160), (0.060, 0.168)], n=12), L([(-0.310, 0.092), (-0.180, 0.070), (-0.060, 0.062), (0.010, 0.110), (0.080, 0.118), (0.128, 0.090)], 0.0125, 3, 18), L([(-0.215, -0.085), (-0.150, 0.045), (-0.060, 0.060)], n=9), L([(-0.090, -0.100), (-0.210, -0.125), (-0.345, -0.085)], 0.0105, 3, 10)]
    for k, y in enumerate((0.02, -0.03, -0.08)): ms.append(L([(-0.375 - 0.0 * k, y), (-0.345 + 0.01 * k, y)], 0.0095, 3))
    for x, y, r in ((0.330, 0.170, 0.050), (-0.345, 0.190, 0.040), (0.245, 0.215, 0.028)): ms.append(L([(x + cos(PI / 2 + PI * q / 5) * (r if q % 2 == 0 else r * 0.46), y + sin(PI / 2 + PI * q / 5) * (r if q % 2 == 0 else r * 0.46)) for q in range(11)], 0.0085, 2))
    return ms + [Sp(0.018, 0.018, 0.012, s * 0.395, t * 0.245, 0.032, 0, CHROME, 10, 6) for s in (1, -1) for t in (1, -1)]


def tabouret_piston():
    """Un piston geant, un coussin rond. Il monte et il descend quand personne ne regarde."""
    ms = [La([(0, 0), (0.215, 0), (0.222, 0.018), (0.200, 0.040), (0.090, 0.056), (0.066, 0.075), (0, 0.078)], 0, 0, 0, 0, CHROME, 34), Cy(0.050, 0.044, 0.19, 0, 0.070, 0, 0, H("#AEB8CC"), 20)]
    ms += [La([(0, 0.235), (0.150, 0.235), (0.168, 0.248), (0.168, 0.415), (0.155, 0.428), (0, 0.430)], 0, 0, 0, 2, None, 36)] + [La([(0.1685, y), (0.176, y + 0.005), (0.176, y + 0.017), (0.1685, y + 0.022)], 0, 0, 0, 0, NOIR, 36) for y in (0.340, 0.372, 0.400)]
    ms += [Tu([(-0.172, 0.285, 0), (0.172, 0.285, 0)], 0.026, 0, CHROME, 12), La([(0, 0.505), (0.120, 0.502), (0.178, 0.482), (0.192, 0.458), (0.180, 0.430), (0, 0.428)], 0, 0, 0, 1, None, 36), La([(0.186, 0.446), (0.197, 0.456), (0.186, 0.466)], 0, 0, 0, 3, None, 36), Sp(0.020, 0.010, 0.020, 0, 0.504, 0, 3, None, 10, 5)]
    return ms


V1_ = [["#F2564E", "#FFD35C", "#FFFFFF"], ["#3F8FE0", "#FFC24D", "#FFFFFF"], ["#4DB98A", "#FFE08A", "#FFFFFF"], ["#8F6FEA", "#FFD0E2", "#FFFFFF"], ["#33304A", "#F2C24E", "#FFFFFF"]]
VO = [["#7A5AC8", "#F2C14E", "#F2564E"], ["#33304A", "#F2C14E", "#3F8FE0"], ["#F4EFE6", "#F2C14E", "#4DB98A"], ["#A8443C", "#DDE4F0", "#33304A"]]
M_OBJ = {
    "drapeau_damier": (drapeau_damier, "Drapeau à damier", "m", "deco", "partout", V1_, "Il annonce l'arrivée. Même celle du facteur.", dict(rond=True, rayon=0.16)),
    "pile_pneus": (pile_pneus, "Pile de pneus", "f", "deco", "partout", V1_, "Trois pneus et trois pâquerettes : on appelle ça un jardin rapide.", dict(rond=True, rayon=0.34)),
    "fauteuil_pneu": (fauteuil_pneu, "Fauteuil pneu", "m", "assise", "partout", [["#F2564E", "#FFD35C", "#FFFFFF"], ["#3F8FE0", "#FFFFFF", "#FFC24D"], ["#FFC24D", "#33304A", "#FFFFFF"], ["#4DB98A", "#FFF1D6", "#FFE08A"]], "On s'y enfonce. Il a déjà cent mille kilomètres, il ne craint plus rien.", dict(assise=[[0, 0.06, 0, 0.06]])),
    "lit_bolide": (lit_bolide, "Lit bolide", "m", "lit", "partout", [["#F2564E", "#FFD35C", "#FFFFFF"], ["#3F8FE0", "#FFC24D", "#D9ECFF"], ["#8F6FEA", "#FFD0E2", "#F0E6FF"], ["#33304A", "#F2C24E", "#E8E6F2"], ["#4DB98A", "#FFF1D6", "#DDF5E6"]], "Zéro à cent en un seul ronflement.", dict(action="lit", lit=0.56, lum=[0, 0.42, 1.05, 0.7, 3.2, "#ffe9b8"])),
    "volant_or": (volant_or, "Volant d'or", "m", "deco", "partout", VO, "Il ne conduit rien, mais il indique toujours la bonne direction.", dict(petit=True, rond=True, rayon=0.17)),
    "borne_essence": (borne_essence, "Vieille pompe à essence", "f", "lumiere", "partout", V1_, "À sec depuis longtemps. Elle sert encore de la limonade.", dict(lum=[0, 1.50, 0.10, 0.9, 4.2, "#ffeec0"])),
    "enseigne_moto": (enseigne_moto, "Néon du canyon", "m", "mur", "mur", [["#33304A", "#FF9A3D", "#6FE3F0"], ["#5B2E4A", "#FF7FA8", "#FFE08A"], ["#1F3F4A", "#7FF0C8", "#FFD35C"], ["#3F3560", "#B99AFF", "#FF9ACB"]], "Il grésille un peu. C'est sa façon de ronronner.", dict(lum=[0, 0.0, 0.30, 0.9, 3.4, "#ffc890"], neon=0.85)),
    "tabouret_piston": (tabouret_piston, "Tabouret piston", "m", "assise", "partout", [["#F2564E", "#DDE4F0", "#FFFFFF"], ["#FF9A3D", "#AEB8CC", "#33304A"], ["#3FA9A3", "#DDE4F0", "#FFE08A"], ["#33304A", "#F2C24E", "#FFFFFF"]], "Il monte et il descend, mais seulement quand personne ne regarde.", dict(rond=True, rayon=0.21, assise=[[0, 0, 0, 0.105]])),
    "moto_or": (moto_or, "Moto d'or", "f", "deco", "partout", VO, "Elle a fait le tour du canyon. En rêve, et en première.", dict(petit=True, rond=True, rayon=0.22)),
}


def main(only=()):
    D = os.path.join(ROOT, "data"); p = os.path.join(D, "meubles.json"); meubles = json.load(open(p, encoding="utf-8")); F = meubles["objets"]; pose = {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in M_OBJ.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="circuit")
        if "fiches" not in only: semer_(k); m = mfinish(fn(), wall=cat == "mur"); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=1, recette={}, var=var, desc=desc, exclu=True, **ex); F[k] = d
    if pose: print("meubles_circuit", save_static(os.path.join(ROOT, "assets/models/meubles_circuit.glb"), pose))
    J_.ecrire(p, meubles); print({k: (F[k]["taille"], F[k]["h"]) for k in M_OBJ})


if __name__ == "__main__":
    main(sys.argv[1:])
