"""Combinaisons de course et tenues de legende : tout ce qui se coud au corps, ajoute en 0.24.

Appele par hommes.py (python3 tools/art/hommes.py), qui taille chaque piece pour un homme et pour une femme.
Les tenues de legende (Galaxie, Phenix, Cristal) ont deux dessins vraiment differents : une robe, et un habit d'homme.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import *  # noqa: E402,F403
from chapeaux import lathe  # noqa: E402
import avatar as A  # noqa: E402

PI, sin, cos = np.pi, np.sin, np.cos
Z0 = np.zeros(3)
BUSTE = {**SEG_TORSO}
JUPE = {**A.SEG_TOP, "LeftUpperLeg": (HIP + np.array([0.02, 0, 0]), KN + np.array([0.03, 0, 0]), 0.040), "RightUpperLeg": (mx(HIP + np.array([0.02, 0, 0])), mx(KN + np.array([0.03, 0, 0])), 0.040)}
E1 = np.array([cos(A.A), sin(A.A), 0.0])                    # vers l'exterieur du bras gauche


# --------------------------------------------------------------------------- petits outils
def sl(p, s, r0, r1, r2, dist): return smax(arm(p, s, r0, r1, r2, 1.0), cut_arm(p, s, dist), 0.006)


def encolure(p, d, r=0.054, y=0.60): return smax(d, -sd_capsule(p, (0, y - 0.02, 0.004), (0, y + 0.10, 0.004), r), 0.010)


def devant(fn, x, y):
    z = np.linspace(0.20, 0.0, 401); d = fn(np.stack([np.full_like(z, x), np.full_like(z, y), z], 1).astype(F32)); k = np.argmax(d <= 0); return float(z[k]) if (d <= 0).any() else 0.085


def derriere(fn, x, y):
    z = np.linspace(-0.20, 0.0, 401); d = fn(np.stack([np.full_like(z, x), np.full_like(z, y), z], 1).astype(F32)); k = np.argmax(d <= 0); return float(z[k]) if (d <= 0).any() else -0.085


def ruban(P, N, w, t, mask, segs, power=4.5, w1=None):
    """Une bande plate posee sur une surface : P les points, N les normales, w la demi-largeur."""
    P, N = np.array(P, float), np.array(N, float); N /= np.linalg.norm(N, axis=1, keepdims=True); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True); W = np.cross(T_, N); W /= np.linalg.norm(W, axis=1, keepdims=True); n = len(P)
    L = np.broadcast_to(np.asarray(w, float) if w1 is None else np.linspace(w, w1, n), (n,)); V = []
    for a, b in ((-1, -1), (-0.92, 1), (0.92, 1), (1, -1)): V.append(P + W * (a * L)[:, None] + N * (b * t))
    V = np.stack(V, 1).reshape(-1, 3); F = grid_faces(n, 4); k = len(V); F = np.vstack([F, [[0, 1, 2], [0, 2, 3]], [[k - 4, k - 2, k - 3], [k - 4, k - 1, k - 2]]]); m = Mesh(V, F, mat="cloth"); m.recompute_normals(); c = np.repeat(P, 4, 0)
    if ((m.n * np.repeat(N, 4, 0)).sum(1)).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(mask); return skin(m, RIG, segs, power)


def cousu(fn, pts, w, mask, haut=0.0022, t=0.0020, segs=None, dos=False, **k):
    """Une bande cousue sur le devant (ou le dos) du vetement."""
    s = -1 if dos else 1; f = derriere if dos else devant; return ruban([(x, y, f(fn, x, y) + haut * s) for x, y in pts], [(x * 2.0, 0.0, 0.10 * s) for x, y in pts], w, t, mask, segs or {**SEG_TORSO, **A.HEM}, **k)


def jambe_pt(s, y, ang, r_plus):
    """Un point sur la jambe : hauteur, angle (0 devant, 90 dehors), distance au tissu."""
    u = np.clip((HIP[1] - y) / (HIP[1] - AN[1]), 0, 1); cx = HIP[0] + (AN[0] - HIP[0]) * u; r = np.interp(y, [AN[1], KN[1], HIP[1]], [0.0450, 0.0510, 0.0635]) + r_plus; a = np.radians(ang); return np.array([s * (cx + sin(a) * r), y, cos(a) * r + 0.002]), np.array([s * sin(a), 0, cos(a)])


def bande_jambe(s, ang, w, mask, y0=0.316, y1=0.076, plus=0.0015, t=0.0020, **k):
    Q = [jambe_pt(s, y, ang, plus) for y in np.linspace(y0, y1, 11)]; return ruban([q[0] for q in Q], [q[1] for q in Q], w, t, mask, {**SEG_TORSO, **seg_leg("Left" if s > 0 else "Right")}, 4.5, **k)


def bras_pt(s, d, ang, r):
    """Un point sur le bras : distance depuis l'epaule, angle (0 dehors, 90 devant), rayon."""
    a = np.radians(ang); n = E1 * cos(a) + np.array([0, 0, 1.0]) * sin(a); p = SH + ARM * d + n * r; f = np.array([s, 1, 1]); return p * f, n * f


def bande_bras(s, ang, w, mask, d0=0.0, d1=0.18, r=(0.0500, 0.0455, 0.0430), plus=0.0015, t=0.0020, **k):
    Q = [bras_pt(s, d, ang, np.interp(d, [0, 0.105, 0.19], r) + plus) for d in np.linspace(d0, d1, 9)]; return ruban([q[0] for q in Q], [q[1] for q in Q], w, t, mask, {**SEG_TORSO, **seg_arm("Left" if s > 0 else "Right")}, 5, **k)


def fixe(m, os_, segs=None):
    """Une piece rigide, tenue par un seul os."""
    return skin(m, RIG, segs or {os_: SEG_ALL[os_]}, 4)


def combi(grow=0.0, bas=0.062, manche=0.196, r=0.053):
    def f(p):
        d = torso(p, 0.0105 + grow, 0.345, 0.520)
        for s in (1, -1):
            g = (lambda q: q) if s > 0 else mx; d = smin(d, sl(p, s, 0.0490 + grow, 0.0445 + grow, 0.0420 + grow, manche), 0.022); l = sd_capsule(p, g(HIP + np.array([0.0, 0.006, 0])), g(KN), 0.0635 + grow, 0.0510 + grow)
            d = smin(d, smax(smin(l, sd_capsule(p, g(KN), g(AN), 0.0510 + grow, 0.0450 + grow), 0.014), F32(bas) - p[:, 1], 0.006), 0.014)
        d = smax(d, -np.maximum(sd_box(p, (0, 0.13, 0), (0.0035, 0.135, 0.2), 0.0), -10), 0.010); return encolure(p, d, r, 0.603)
    return f


def etoile(x, y, z, R, ry=0.0, rx=0.0, col=LIGHT, ep=0.5):
    m = A.star_mesh(R, R * 0.5, R * ep, color=col); m.transform(T(x, y, z) @ Ry(ry) @ Rx(rx)); return m


def miroir(m):
    c = m.copy(); c.v = c.v * np.array([-1, 1, 1], c.v.dtype); c.n = c.n * np.array([-1, 1, 1], c.n.dtype); c.f = c.f[:, ::-1]; return c


def plate(m):
    """Des facettes franches : chaque triangle garde sa propre normale."""
    v = m.v[m.f].reshape(-1, 3); q = Mesh(v, np.arange(len(v)).reshape(-1, 3), uv=m.uv[m.f].reshape(-1, 2) if m.uv is not None else None, mat=m.mat); a, b, c = (q.v[q.f[:, k]] for k in range(3)); n = np.cross(b - a, c - a); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12; q.n = np.repeat(n, 3, 0).astype(F32); q.c = m.c[m.f].reshape(-1, m.c.shape[1]); return q


def eclat(p0, p1, r, col, n=6):
    """Un cristal : deux pointes, un ventre."""
    p0, p1 = np.array(p0, float), np.array(p1, float); u = (p1 - p0) / np.linalg.norm(p1 - p0); e = np.cross(u, [0, 1, 0] if abs(u[1]) < 0.9 else [1, 0, 0]); e /= np.linalg.norm(e); g = np.cross(u, e); V = [p0]
    for t, k in ((0.22, 0.86), (0.62, 1.0)): V += [p0 + (p1 - p0) * t + (e * cos(a) + g * sin(a)) * r * k for a in 2 * PI * np.arange(n) / n]
    V.append(p1); F = []
    for i in range(n): j = (i + 1) % n; F += [[0, 1 + j, 1 + i], [1 + i, 1 + j, 1 + n + j], [1 + i, 1 + n + j, 1 + n + i], [1 + n + i, 1 + n + j, 1 + 2 * n]]
    m = Mesh(np.array(V), np.array(F), mat="cloth"); m.recompute_normals(); c = V[0] * 0.5 + V[-1] * 0.5
    if ((m.n * (m.v - c)).sum(1)).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col); return plate(m)


# --------------------------------------------------------------------------- la combinaison du pilote
def pilote():
    f = combi(0.0010); segs = {**A.SEG_TOP, **SEG_BOT}; ms = [A.garment(f, 2500, segs=segs, legs=True)]
    ms += [A.ring(0.594, 0.0560, 0.0535, 0.0105, TRIM, 0.003, tilt=-0.010), A.ring(0.606, 0.0550, 0.0525, 0.0070, LIGHT, 0.002, tilt=-0.010), A.ring(0.392, 0.1030, 0.0880, 0.0115, DARK), A.cuff(1, 0.190, 0.0400, 0.0085), A.cuff(-1, 0.190, 0.0400, 0.0085)]
    ms += [A.leg_ring(s, 0.068, 0.0450, 0.0085) for s in (1, -1)]
    ms.append(cousu(f, [(0.0, y) for y in np.linspace(0.572, 0.405, 10)], 0.0048, DARK)); ms.append(cousu(f, [(0.0, y) for y in np.linspace(0.380, 0.345, 4)], 0.0048, DARK))
    ms += [cousu(f, [(x, y) for y in np.linspace(0.566, 0.404, 10)], w, c) for x, w, c in ((-0.042, 0.0135, TRIM), (-0.0635, 0.0040, LIGHT))]                                         # deux bandes sur le coeur
    ms += [cousu(f, [(x, y) for y in np.linspace(0.560, 0.404, 9)], w, c, dos=True) for x, w, c in ((0.0, 0.0200, TRIM), (0.030, 0.0040, LIGHT), (-0.030, 0.0040, LIGHT))]
    for s in (1, -1): ms += [bande_jambe(s, 90, 0.0165, TRIM), bande_jambe(s, 58, 0.0036, LIGHT), bande_bras(s, 0, 0.0145, TRIM, -0.004, 0.182), bande_bras(s, 36, 0.0034, LIGHT, 0.010, 0.182)]
    # les ecussons : une etoile, un damier, une boucle de ceinture
    z = devant(f, 0.046, 0.500); d = lathe([(0.001, 0.0040), (0.0215, 0.0036), (0.0235, 0.0), (0.0215, -0.0036)], 18, scale_z=1.0, cz=0.0, col=LIGHT); d.transform(T(0.046, 0.500, z + 0.001) @ Ry(22) @ Rx(84)); ms.append(fixe(d, "Chest")); ms.append(fixe(etoile(0.0475, 0.500, z + 0.0065, 0.0165, 22, -6, TRIM), "Chest"))
    for i in range(3):
        for j in range(2): x, y = 0.028 + 0.0125 * i, 0.446 + 0.0125 * j; q = rbox(0.0125, 0.0125, 0.0040, 0.0008, 1, "cloth", LIGHT if (i + j) % 2 else DARK); q.transform(T(x + 0.004, y, devant(f, x, y) + 0.0012) @ Ry(20)); ms.append(fixe(q, "Spine"))
    b = rbox(0.030, 0.022, 0.0100, 0.003, 1, "cloth", LIGHT, (0, 0.392, 0.0985)); ms.append(fixe(b, "Hips")); return ms


# --------------------------------------------------------------------------- la combinaison du motard
def motard():
    f = combi(0.0020); segs = {**A.SEG_TOP, **SEG_BOT}; ms = [A.garment(f, 2500, segs=segs, legs=True)]
    ms += [A.ring(0.594, 0.0570, 0.0545, 0.0120, DARK, 0.003, tilt=-0.010), A.ring(0.392, 0.1045, 0.0890, 0.0130, DARK), A.cuff(1, 0.186, 0.0415, 0.0110, DARK), A.cuff(-1, 0.186, 0.0415, 0.0110, DARK)] + [A.leg_ring(s, 0.070, 0.0460, 0.0110, DARK) for s in (1, -1)]
    # plaques du torse et du dos
    for s in (1, -1):
        P = [(0.010, 0.000), (0.066, 0.004), (0.074, 0.044), (0.050, 0.070), (0.010, 0.060)]; m = extrude(P, 0.013, "cloth", TRIM, 0.004); m.v[:, 2] -= 1.9 * m.v[:, 0] ** 2; m.recompute_normals(); m.transform(T(0, 0.462, devant(f, 0.0, 0.495) + 0.005) @ Rx(-6)); ms.append(fixe(m if s > 0 else miroir(m), "Chest"))
        m = extrude([(0.018, 0.0), (0.058, 0.004), (0.062, 0.026), (0.018, 0.026)], 0.009, "cloth", LIGHT, 0.003); m.v[:, 2] -= 1.9 * m.v[:, 0] ** 2; m.recompute_normals(); m.transform(T(0, 0.428, devant(f, 0.0, 0.44) + 0.004)); ms.append(fixe(m if s > 0 else miroir(m), "Spine"))
    for k in range(5): y = 0.556 - 0.036 * k; w = 0.044 - 0.004 * k; m = rbox(w * 2, 0.031, 0.020, 0.009, 2, "cloth", TRIM if k % 2 == 0 else LIGHT, (0, y, derriere(f, 0, y) - 0.005)); ms.append(fixe(m, "Chest" if y > 0.47 else "Spine"))
    # les coques : epaules, coudes, genoux
    for s in (1, -1):
        g = "Left" if s > 0 else "Right"
        for d, r, c, k in ((0.010, (0.034, 0.056, 0.058), TRIM, 0.0), (0.052, (0.026, 0.034, 0.048), LIGHT, 0.004)):
            p, n = bras_pt(s, d, 0, 0.034 + k); e = ellipsoid(r, (0, 0, 0), 14, 9, "cloth", c); e.transform(T(*p) @ Rz(np.degrees(A.A) * s)); ms.append(skin(e, RIG, {g + "UpperArm": SEG_ALL[g + "UpperArm"], "Chest": SEG_TORSO["Chest"]}, 5))
        p, n = bras_pt(s, 0.108, 0, 0.032); e = ellipsoid((0.021, 0.031, 0.034), (0, 0, 0), 12, 8, "cloth", TRIM); e.transform(T(*p) @ Rz(np.degrees(A.A) * s)); ms.append(fixe(e, g + "LowerArm"))
        kx = KN[0] * s; e = ellipsoid((0.036, 0.042, 0.022), (kx, KN[1] + 0.002, 0.050), 14, 9, "cloth", TRIM); ms.append(fixe(e, g + "LowerLeg")); e = ellipsoid((0.018, 0.022, 0.012), (kx, KN[1] + 0.004, 0.066), 10, 7, "cloth", LIGHT); ms.append(fixe(e, g + "LowerLeg"))
        m = rbox(0.052, 0.070, 0.018, 0.009, 2, "cloth", DARK, (kx * 1.02, 0.116, 0.044)); ms.append(fixe(m, g + "LowerLeg")); ms.append(bande_jambe(s, 90, 0.0200, TRIM, 0.312, 0.215)); ms.append(bande_bras(s, 70, 0.0060, LIGHT, 0.070, 0.176))
    ms.append(fixe(etoile(0, 0.523, devant(f, 0, 0.523) + 0.012, 0.0195, 0, -6, LIGHT), "Chest")); ms.append(fixe(rbox(0.040, 0.026, 0.012, 0.004, 1, "cloth", LIGHT, (0, 0.392, 0.0995)), "Hips")); return ms


# --------------------------------------------------------------------------- robes de legende
def corsage(r0=0.086, bas=0.40, manches=True, dec=0.064, dy=0.590, grow=0.0065):
    def f(p):
        d = torso(p, grow, bas, 0.518, r0=r0)
        if manches:
            for s in (1, -1): d = smin(d, smax(sd_ellipsoid(p, SH * np.array([s, 1, 1]) + np.array([0.026 * s, -0.010, 0]), (0.060, 0.050, 0.060)), cut_arm(p, s, 0.066), 0.008), 0.012)
        return encolure(p, d, dec, dy)
    return f


def jupe(R, bas, haut=0.440, sz=0.92, k=0.80):
    """R(t, an) : le rayon ; bas(an) : la hauteur du bord."""
    def f(p):
        an = np.arctan2(p[:, 0], p[:, 2] / sz); rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / sz) ** 2); return np.maximum((rad - R(p[:, 1], an)) * k, np.maximum(p[:, 1] - F32(haut), bas(an) - p[:, 1])).astype(F32)
    return f


def ourlet(R, bas, mask, r=0.0062, sz=0.92, n=71, dr=0.0, dy=0.0):
    a = np.linspace(0, 2 * PI, n); y = bas(a) + dy; q = R(y, a) + dr; m = sweep(np.stack([sin(a) * q, y, cos(a) * q * sz], 1), r, 6, "cloth", mask, caps=False); return skin(m, RIG, JUPE, 3.2)


def ceinture(y, mask=TRIM, r=0.0120, rx=0.0965, rz=0.0840): return A.ring(y, rx, rz, r, mask)


def robe_galaxie():
    """Une longue robe de bal : trois volants tailles en pointes d'etoile, un bustier, des manches ballon."""
    c = corsage(); fond_R = lambda y, a: 0.088 + 0.122 * np.clip((0.432 - y) / 0.320, 0, 1) ** 0.80 + 0.009 * np.clip((0.432 - y) / 0.32, 0, 1) * cos(a * 9); fond_b = lambda a: 0.118 + 0.006 * cos(a * 9)
    tri = lambda a, n, ph=0.0: np.abs(((a + ph) * n / (2 * PI)) % 1.0 * 2 - 1)                       # 0 au creux, 1 a la pointe
    v1R = lambda y, a: fond_R(y, a) + 0.0125; v1b = lambda a: 0.268 - 0.070 * tri(a, 5, PI) ** 1.3; v2R = lambda y, a: fond_R(y, a) + 0.0210; v2b = lambda a: 0.356 - 0.056 * tri(a, 5, PI + PI / 5) ** 1.3
    ms = [A.garment(lambda p: smin(c(p), jupe(fond_R, fond_b)(p), 0.012), 2300, segs=JUPE, power=3.2), A.garment(jupe(v1R, v1b, 0.436), 1300, segs=JUPE, power=3.2), A.garment(jupe(v2R, v2b, 0.440), 1000, segs=JUPE, power=3.2)]
    ms += [ourlet(fond_R, fond_b, LIGHT, 0.0070), ourlet(v1R, v1b, TRIM, 0.0056), ourlet(v2R, v2b, TRIM, 0.0052), ceinture(0.432, TRIM, 0.0115), A.ring(0.578, 0.0700, 0.0640, 0.0085, TRIM, 0.004, tilt=-0.014)] + [A.cuff(s, 0.062, 0.0525, 0.0085, TRIM) for s in (1, -1)]
    # a chaque pointe, une etoile qui pend ; une rangee d'etoiles a la taille
    for k in range(5):
        for R, b, ph, r in ((v1R, v1b, 0.0, 0.0165), (v2R, v2b, PI / 5, 0.0135)): a = 2 * PI * k / 5 + ph + (PI if False else 0.0); a = a - (2 * PI if a > PI else 0); y = float(b(np.array([a]))[0]) - 0.012; q = float(R(np.array([y]), np.array([a]))[0]) + 0.010; ms.append(skin(etoile(sin(a) * q, y, cos(a) * q * 0.92, r, np.degrees(a)), RIG, JUPE, 3.2))
    for a in (-0.9, -0.45, 0.45, 0.9): ms.append(fixe(etoile(sin(a) * 0.109, 0.432, cos(a) * 0.097, 0.0125, np.degrees(a)), "Spine"))
    ms.append(fixe(etoile(0, 0.434, 0.099, 0.0270), "Spine"))
    # un croissant de lune sur le coeur
    from bijoux import lune
    m = lune(0.0235, 0.0100, LIGHT, T(0.0, 0.521, devant(c, 0, 0.521) + 0.004) @ Rx(-8) @ Rz(200), 0.44); ms.append(fixe(m, "Chest"))
    for s in (1, -1): ms.append(cousu(c, [(x * s, y) for x, y in ((0.052, 0.548), (0.046, 0.515), (0.034, 0.480), (0.018, 0.448))], 0.0040, TRIM))
    return ms


def flamme(L, w, col, ep=0.0095, courbe=0.030):
    """Une plume de feu, pointe en bas, dessinee dans son plan, un peu relevee au bout."""
    P = [(-w * 0.30, 0.0), (w * 0.30, 0.0), (w * 0.88, -L * 0.34), (w * 0.72, -L * 0.62), (w * 0.95, -L * 0.70), (w * 0.10, -L), (-w * 0.52, -L * 0.72), (-w * 0.80, -L * 0.36)]; m = extrude(P, ep, "cloth", col, 0.0028); m.v[:, 2] += courbe * (m.v[:, 1] / L) ** 2 * np.sign(courbe) * (1 if courbe >= 0 else 1) - 0.35 * m.v[:, 0] ** 2 / w; m.recompute_normals(); return m


def rang_flammes(n, y, R, L, w, inc, col, ph=0.0, a0=0.0, a1=2 * PI, segs=None, sz=0.90, alt=0.0, courbe=0.030):
    ms = []
    for k in range(n):
        a = a0 + (a1 - a0) * (k + 0.5 + ph) / n; l = L * (1 + alt * (1 if k % 2 else -1)); m = flamme(l, w, col, courbe=courbe)
        if k % 2: m = miroir(m)
        m.transform(T(sin(a) * R, y, cos(a) * R * sz) @ Ry(np.degrees(a)) @ Rx(-inc)); ms.append(skin(m, RIG, segs or JUPE, 3.2))
    return ms


def robe_phenix():
    """Une robe de plumes : quatre rangs de flammes, une collerette de feu, des epaules qui s'envolent."""
    c = corsage(manches=False, dec=0.066); R = lambda y, a: 0.086 + 0.082 * np.clip((0.435 - y) / 0.245, 0, 1) ** 0.85; b = lambda a: np.full_like(np.asarray(a, float), 0.205)
    ms = [A.garment(lambda p: smin(c(p), jupe(R, b)(p), 0.012), 1900, segs=JUPE, power=3.2)]
    ms += rang_flammes(10, 0.330, 0.134, 0.205, 0.056, 17, MAIN, alt=0.06, courbe=0.040) + rang_flammes(10, 0.372, 0.119, 0.180, 0.050, 25, TRIM, 0.5, alt=0.05) + rang_flammes(9, 0.404, 0.105, 0.140, 0.044, 33, MAIN, 0.0, alt=0.05) + rang_flammes(8, 0.428, 0.094, 0.094, 0.036, 42, LIGHT, 0.5)
    ms += [ceinture(0.434, LIGHT, 0.0100, 0.0925, 0.0805)]
    # la collerette et les epaules
    for s in (1, -1):
        for k, (dx, L, r, col) in enumerate(((0.000, 0.120, 128, MAIN), (0.012, 0.100, 104, TRIM), (0.020, 0.074, 82, LIGHT))): m = flamme(L, 0.030 - 0.004 * k, col, 0.0080, 0.014); m.transform(T((0.086 + dx) * s, 0.566 - 0.006 * k, 0.010 + 0.012 * k) @ Rz(r * s) @ Ry(18 * s)); ms.append(skin(m, RIG, {("Left" if s > 0 else "Right") + "UpperArm": SEG_ALL[("Left" if s > 0 else "Right") + "UpperArm"], "Chest": SEG_TORSO["Chest"]}, 4))
        for k in range(4): a = (0.35 + 0.42 * k); m = flamme(0.052 - 0.004 * k, 0.017, TRIM if k % 2 else LIGHT, 0.0065, 0.008); m.transform(T(sin(a) * 0.070 * s, 0.560 + 0.006 * k, cos(a) * 0.076 + 0.002) @ Ry(np.degrees(a) * s) @ Rx(-24)); ms.append(fixe(m, "Chest"))
    g = lathe([(0.001, 0.010), (0.012, 0.008), (0.017, 0.0), (0.012, -0.004)], 14, scale_z=1.0, cz=0.0, col=LIGHT); g.transform(T(0, 0.536, devant(c, 0, 0.530) + 0.006) @ Rx(80)); ms.append(fixe(g, "Chest"))
    for s in (1, -1): ms.append(A.cuff(s, 0.150, 0.0395, 0.0085, TRIM)); ms.append(A.cuff(s, 0.166, 0.0380, 0.0065, LIGHT))
    return ms


def facettes(n, ys, Rs, col, sz=0.92, dent=0.0, segs=None, ph=0.0):
    """Une jupe taillee comme une pierre : n pans, bord en dents."""
    V = []
    for i, (y, R) in enumerate(zip(ys, Rs)):
        for k in range(n): a = 2 * PI * (k + 0.5 * (i % 2) + ph) / n; r = R * (1.0 if i % 2 == 0 else 1.035); V.append((sin(a) * r, y - (dent if i == len(ys) - 1 and k % 2 == 0 else 0), cos(a) * r * sz))
    F = []
    for i in range(len(ys) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n; c, d = a + n, b + n
            if i % 2 == 0: F += [[a, c, b], [b, c, d]] if False else [[a, c, b], [c, d, b]]
            else: F += [[a, c, d], [a, d, b]]
    m = Mesh(np.array(V), np.array(F), mat="cloth"); m.recompute_normals(); q = m.v * np.array([1, 0, 1])
    if ((m.n * q).sum(1)).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col); d = m.copy(); d.f = d.f[:, ::-1]; d.n = -d.n; d.v[:, [0, 2]] *= 0.985; m, d = plate(m), plate(d)
    return [skin(x, RIG, segs or JUPE, 3.2) for x in (m, d)]


def robe_cristal():
    """Une robe taillee dans la glace : deux jupes a facettes, une frange de glacons, une collerette de givre."""
    c = corsage(manches=False, dec=0.066); ms = [A.garment(c, 1100, segs=JUPE, power=3.6)]
    ms += facettes(12, (0.436, 0.370, 0.270, 0.150), (0.086, 0.122, 0.168, 0.198), MAIN, dent=0.030) + facettes(10, (0.438, 0.392, 0.318, 0.262), (0.092, 0.122, 0.156, 0.176), TRIM, dent=0.036, ph=0.25)
    for k in range(12): a = 2 * PI * (k + 0.5) / 12; r = 0.204; ms.append(skin(eclat((sin(a) * r, 0.158 - (0.026 if k % 2 == 0 else 0), cos(a) * r * 0.92), (sin(a) * (r + 0.006), 0.092 - (0.022 if k % 2 == 0 else 0.0), cos(a) * (r + 0.006) * 0.92), 0.0115, LIGHT if k % 2 == 0 else MAIN), RIG, JUPE, 3.2))
    ms.append(ceinture(0.436, LIGHT, 0.0095, 0.0915, 0.0800))
    for s in (1, -1):
        g = "Left" if s > 0 else "Right"; q = {g + "UpperArm": SEG_ALL[g + "UpperArm"], "Chest": SEG_TORSO["Chest"]}
        for k, (L, r, z) in enumerate(((0.120, 62, 0.004), (0.094, 36, 0.026), (0.090, 30, -0.026), (0.070, 8, 0.004))): u = np.array([cos(np.radians(r)) * s, sin(np.radians(r)), z * 6]); o = np.array([0.088 * s, 0.556, z]); ms.append(skin(eclat(o, o + u * L, 0.0165 - 0.002 * k, (MAIN, TRIM, TRIM, LIGHT)[k]), RIG, q, 4))
        ms += [A.cuff(s, 0.158, 0.0390, 0.0080, LIGHT), A.cuff(s, 0.172, 0.0375, 0.0060, TRIM)]
        for k in range(4): a = 0.30 + 0.44 * k; o = np.array([sin(a) * 0.070 * s, 0.566, cos(a) * 0.072]); ms.append(fixe(eclat(o, o + np.array([sin(a) * 0.026 * s, 0.044 - 0.004 * k, cos(a) * 0.024]), 0.0085, LIGHT if k % 2 else TRIM), "Chest"))
    # un flocon sur le coeur
    z = devant(c, 0, 0.505) + 0.006
    for k in range(3):
        a = PI * k / 3 + PI / 2; u = np.array([cos(a), sin(a), 0]) * 0.026; m = sweep(np.array([np.array([0, 0.508, z]) - u, np.array([0, 0.508, z]) + u]), 0.0036, 5, "cloth", LIGHT); ms.append(fixe(m, "Chest"))
        for e in (1, -1):
            for w in (1, -1): b = np.array([0, 0.508, z]) + u * 0.60 * e; v = np.array([cos(a + 0.9 * w), sin(a + 0.9 * w), 0]) * 0.0105 * e; ms.append(fixe(sweep(np.array([b, b + v]), 0.0026, 4, "cloth", LIGHT), "Chest"))
    return ms


# --------------------------------------------------------------------------- habits de legende, pour un homme
def habit_galaxie():
    """Un grand manteau d'officier des etoiles : pans longs, revers d'or, epaulettes a franges, echarpe d'etoiles."""
    dessous = combi(0.0); segs = {**A.SEG_TOP, **SEG_BOT}

    def plein(p):
        d = torso(p, 0.0190, 0.345, 0.524)
        for s in (1, -1): d = smin(d, sl(p, s, 0.0540, 0.0495, 0.0500, 0.178), 0.026)
        an = np.arctan2(p[:, 0], p[:, 2] / 0.92); rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / 0.92) ** 2); t = np.clip((0.400 - p[:, 1]) / 0.27, 0, 1); d = smin(d, np.maximum((rad - 0.104 - 0.072 * t ** 0.9 - 0.006 * t * cos(an * 6)) * 0.82, np.maximum(p[:, 1] - F32(0.410), F32(0.128) - p[:, 1])).astype(F32), 0.014); return encolure(p, d, 0.058, 0.602)

    def manteau(p):
        o = np.minimum(np.abs(p[:, 0]) - np.maximum(F32(0.0), (p[:, 1] - F32(0.430)) * F32(0.52)), np.abs(p[:, 0]) - np.maximum(F32(0.0), (F32(0.392) - p[:, 1]) * F32(0.46))); return smax(plein(p), np.where(p[:, 2] > 0, -o * F32(0.88), F32(-1.0)).astype(F32), 0.005)
    ms = [A.garment(dessous, 1700, mask=DARK, segs=segs, legs=True), A.garment(manteau, 2500, segs=JUPE, power=3.4)]
    for s in (1, -1):
        g = "Left" if s > 0 else "Right"; ms.append(cousu(plein, [(((y - 0.430) * 0.52 + 0.0150) * s, y) for y in np.linspace(0.440, 0.568, 9)], 0.0150, TRIM, 0.0030, 0.0030, w1=0.0205)); ms.append(cousu(plein, [(((0.392 - y) * 0.46 + 0.0070) * s, y) for y in np.linspace(0.388, 0.142, 10)], 0.0058, TRIM, 0.0024, 0.0026, segs=JUPE, power=3.2))
        ms += [fixe(ellipsoid((0.0075, 0.0075, 0.0045), (x * s, y, devant(plein, x, y) + 0.003), 9, 6, "cloth", LIGHT), "Chest" if y > 0.46 else "Spine") for x, y in ((0.026, 0.420), (0.026, 0.400), (0.060, 0.470), (0.052, 0.440))]
        # l'epaulette : un plateau d'or, une etoile, une frange
        p, n = bras_pt(s, 0.004, 0, 0.040); q = {g + "UpperArm": SEG_ALL[g + "UpperArm"], "Chest": SEG_TORSO["Chest"]}; e = ellipsoid((0.0140, 0.0480, 0.0560), (0, 0, 0), 16, 9, "cloth", TRIM); e.transform(T(*p) @ Rz(np.degrees(A.A) * s + 8 * s)); ms.append(skin(e, RIG, q, 4)); st = etoile(0, 0, 0, 0.0210); st.transform(T(*(p + n * 0.013)) @ Rz(np.degrees(A.A) * s - 0 * s) @ Ry(90 * s)); ms.append(skin(st, RIG, q, 4))
        for k in range(9): a = -66 + 132 * k / 8; b, nb = bras_pt(s, 0.044, a, 0.056); c, _ = bras_pt(s, 0.074, a, 0.058); ms.append(skin(sweep(np.array([b, c]), np.array([0.0052, 0.0040]), 5, "cloth", LIGHT if k % 2 else TRIM), RIG, q, 4))
        ms += [A.cuff(s, 0.162, 0.0530, 0.0060, TRIM), A.cuff(s, 0.178, 0.0525, 0.0075, TRIM), bande_jambe(s, 90, 0.0100, TRIM, 0.300, 0.078, 0.0010)]
    # l'echarpe, de l'epaule a la hanche
    P = [(x, y) for x, y in zip(np.linspace(0.074, -0.082, 13), np.linspace(0.552, 0.402, 13))]; ms.append(ruban([(x, y, devant(plein, x, y) + 0.0068) for x, y in P], [(x * 1.4, 0.05, 0.10) for x, y in P], 0.0165, 0.0026, LIGHT, SEG_TORSO)); ms += [fixe(etoile(x, y, devant(plein, x, y) + 0.0120, 0.0105, x * 420, 0, TRIM), "Chest" if y > 0.47 else "Spine") for x, y in P[2:12:3]]
    ms += [ceinture(0.394, TRIM, 0.0120, 0.1130, 0.0975), fixe(etoile(0, 0.394, 0.112, 0.0270), "Hips"), A.ring(0.596, 0.0640, 0.0610, 0.0125, TRIM, 0.003, tilt=-0.010), A.ring(0.612, 0.0660, 0.0630, 0.0100, TRIM, 0.002, tilt=-0.012)]
    return ms


def habit_phenix():
    """Un guerrier de feu : plastron d'or, trois rangs de plumes aux epaules, une traine de longues flammes."""
    f = combi(0.0015); segs = {**A.SEG_TOP, **SEG_BOT}; ms = [A.garment(f, 2400, segs=segs, legs=True)]
    # le plastron
    def plastron(p):
        d = torso(p, 0.0200, 0.42, 0.520); d = smax(d, F32(0.432) + np.abs(p[:, 0]) * F32(0.30) - p[:, 1], 0.006); d = smax(d, p[:, 1] - F32(0.566) - np.abs(p[:, 0]) * F32(0.12), 0.006)
        for s in (1, -1): d = smax(d, -sd_ellipsoid(p, SH * np.array([s, 1, 1]) + np.array([0.012 * s, -0.012, 0]), (0.052, 0.062, 0.120)), 0.006)
        return encolure(p, d, 0.060, 0.606)
    ms.append(A.garment(plastron, 1200, mask=TRIM, segs=SEG_TORSO)); m = extrude([(0.0, -0.040), (0.026, -0.016), (0.030, 0.012), (0.016, 0.006), (0.010, 0.040), (-0.004, 0.018), (-0.016, 0.030), (-0.028, 0.004), (-0.022, -0.020)], 0.0110, "cloth", LIGHT, 0.0030); m.transform(T(0, 0.500, devant(plastron, 0, 0.500) + 0.003) @ Rx(-4)); ms.append(fixe(m, "Chest"))
    m = ellipsoid((0.0095, 0.0125, 0.0060), (0, 0.492, devant(plastron, 0, 0.500) + 0.010), 10, 7, "cloth", MAIN); ms.append(fixe(m, "Chest"))
    for s in (1, -1):
        g = "Left" if s > 0 else "Right"; q = {g + "UpperArm": SEG_ALL[g + "UpperArm"], "Chest": SEG_TORSO["Chest"]}
        for rang, (n, d0, L, w, col, r) in enumerate(((6, 0.030, 0.082, 0.030, MAIN, 0.047), (5, 0.010, 0.070, 0.027, TRIM, 0.050), (4, -0.008, 0.050, 0.023, LIGHT, 0.050))):
            for k in range(n):
                a = -78 + 156 * (k + 0.5) / n; p, nn = bras_pt(1, d0, a, r); m = flamme(L, w, col, 0.0085, 0.020); D = -ARM; X = np.cross(D, nn); M = np.eye(4); M[:3, 0] = X / np.linalg.norm(X); M[:3, 1] = D; M[:3, 2] = nn; M[:3, 3] = p; m.transform(M @ Rx(-20 + 5 * rang)); m = m if s > 0 else miroir(m); ms.append(skin(m, RIG, q, 4))
        ms += [A.cuff(s, 0.150, 0.0455, 0.0110, TRIM), A.cuff(s, 0.172, 0.0440, 0.0100, LIGHT)]
        for k in range(3): p, nn = bras_pt(1, 0.150, -30 + 40 * k, 0.046); m = flamme(0.050, 0.016, MAIN if k % 2 else TRIM, 0.0065, 0.014); D = ARM; X = np.cross(D, nn); M = np.eye(4); M[:3, 0] = X / np.linalg.norm(X); M[:3, 1] = D; M[:3, 2] = nn; M[:3, 3] = p; m.transform(M @ Rx(-24)); m = m if s > 0 else miroir(m); ms.append(fixe(m, g + "LowerArm"))
        m = flamme(0.076, 0.033, TRIM, 0.0110, 0.006); m.transform(T(KN[0] * s, KN[1] - 0.034, 0.052) @ Rz(180)); ms.append(fixe(m, g + "LowerLeg")); ms.append(A.leg_ring(s, 0.072, 0.0465, 0.0100, LIGHT)); ms.append(bande_jambe(s, 90, 0.0110, TRIM, 0.300, 0.080))
    # la ceinture et la traine de plumes : longues derriere, courtes sur les cotes
    ms += rang_flammes(9, 0.390, 0.100, 0.235, 0.042, 12, MAIN, 0.0, PI * 0.42, PI * 1.58, alt=0.05, courbe=0.050) + rang_flammes(8, 0.394, 0.104, 0.165, 0.037, 17, TRIM, 0.0, PI * 0.42, PI * 1.58, alt=0.05) + rang_flammes(9, 0.398, 0.106, 0.095, 0.031, 24, LIGHT, 0.0, PI * 0.36, PI * 1.64)
    ms += [ceinture(0.396, TRIM, 0.0130, 0.1050, 0.0900), fixe(etoile(0, 0.396, 0.104, 0.0230), "Hips"), A.ring(0.594, 0.0600, 0.0575, 0.0115, TRIM, 0.003, tilt=-0.010)]
    return ms


def dalle(P, ep, col, bombe=0.0):
    """Une plaque taillee : contour, et un sommet au milieu, plus haut que les bords."""
    P = np.array(P, float); c = P.mean(0); n = len(P); V = [(x, y, 0.0) for x, y in P] + [(c[0] + (x - c[0]) * 0.55, c[1] + (y - c[1]) * 0.55, ep) for x, y in P] + [(c[0], c[1], ep + bombe)]; F = []
    for i in range(n): j = (i + 1) % n; F += [[i, j, n + j], [i, n + j, n + i], [n + i, n + j, 2 * n]]
    m = Mesh(np.array(V), np.array(F), mat="cloth"); m.recompute_normals()
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col); return plate(m)


def habit_cristal():
    """Un chevalier de glace : armure a facettes, epaules en eclats, tassettes et greves taillees."""
    f = combi(0.0010); segs = {**A.SEG_TOP, **SEG_BOT}; ms = [A.garment(f, 2300, segs=segs, legs=True)]
    z = devant(f, 0, 0.500)
    for s in (1, -1):
        m = dalle([(0.004, 0.0), (0.050, 0.010), (0.074, 0.048), (0.058, 0.086), (0.004, 0.074)][::1], 0.017, TRIM, 0.006); m.v[:, 2] -= 2.2 * m.v[:, 0] ** 2; m = plate(m); m.transform(T(0, 0.468, z - 0.001) @ Rx(-5)); ms.append(fixe(m if s > 0 else miroir(m), "Chest"))
        for k in range(2): m = dalle([(0.004, 0.0), (0.048 - 0.006 * k, 0.004), (0.054 - 0.006 * k, 0.026), (0.004, 0.024)], 0.010, LIGHT if k == 0 else MAIN, 0.003); m.v[:, 2] -= 2.2 * m.v[:, 0] ** 2; m = plate(m); m.transform(T(0, 0.440 - 0.027 * k, devant(f, 0, 0.44) + 0.001)); ms.append(fixe(m if s > 0 else miroir(m), "Spine"))
        m = dalle([(0.004, 0.0), (0.046, 0.012), (0.070, 0.060), (0.050, 0.092), (0.004, 0.084)], 0.016, TRIM, 0.005); m.v[:, 2] -= 2.0 * m.v[:, 0] ** 2; m = plate(m); m.transform(T(0, 0.462, derriere(f, 0, 0.50) + 0.001) @ Ry(180)); ms.append(fixe(m if s < 0 else miroir(m), "Chest"))
        g = "Left" if s > 0 else "Right"; q = {g + "UpperArm": SEG_ALL[g + "UpperArm"], "Chest": SEG_TORSO["Chest"]}
        for k, (L, r, dz, w) in enumerate(((0.150, 66, 0.000, 0.0230), (0.118, 44, 0.030, 0.0190), (0.114, 40, -0.032, 0.0190), (0.096, 18, 0.014, 0.0175), (0.090, 14, -0.018, 0.0170), (0.064, -14, 0.0, 0.0165))): a = np.radians(r); u = np.array([cos(a) * s, sin(a), dz * 5]); o = np.array([0.090 * s, 0.548, dz * 0.8]); ms.append(skin(eclat(o, o + u * L, w, (MAIN, TRIM, TRIM, LIGHT, LIGHT, MAIN)[k]), RIG, q, 4))
        p, n = bras_pt(s, 0.150, 0, 0.038); m = dalle([(-0.024, -0.030), (0.024, -0.030), (0.030, 0.012), (0.0, 0.042), (-0.030, 0.012)], 0.016, TRIM, 0.006); m.transform(T(*p) @ Rz(np.degrees(A.A) * s) @ Ry(90 * s)); ms.append(fixe(m, g + "LowerArm")); ms.append(A.cuff(s, 0.186, 0.0410, 0.0085, LIGHT))
        # tassettes, genoux, greves
        for k, (a, L) in enumerate(((22, 0.092), (74, 0.100), (128, 0.086))): q_ = np.radians(a); m = dalle([(-0.026, 0.0), (0.026, 0.0), (0.034, -L * 0.62), (0.0, -L), (-0.034, -L * 0.62)][::-1], 0.013, (TRIM, MAIN, TRIM)[k], 0.005); m.transform(T(sin(q_) * 0.108 * s, 0.384, cos(q_) * 0.094) @ Ry(a * s) @ Rx(-14)); ms.append(skin(m, RIG, {"Hips": SEG_TORSO["Hips"], g + "UpperLeg": SEG_ALL[g + "UpperLeg"]}, 4))
        m = dalle([(-0.030, -0.018), (0.0, -0.036), (0.030, -0.018), (0.028, 0.022), (0.0, 0.044), (-0.028, 0.022)], 0.020, LIGHT, 0.008); m.transform(T(KN[0] * s, KN[1], 0.048)); ms.append(fixe(m, g + "LowerLeg")); m = dalle([(-0.022, -0.040), (0.022, -0.040), (0.030, 0.026), (0.0, 0.040), (-0.030, 0.026)], 0.014, TRIM, 0.005); m.transform(T(KN[0] * s * 1.02, 0.108, 0.043)); ms.append(fixe(m, g + "LowerLeg")); ms.append(A.leg_ring(s, 0.070, 0.0455, 0.0085, LIGHT))
    for k in range(9): a = np.radians(-150 + 300 * k / 8 + 180); o = np.array([sin(a) * 0.060, 0.590, cos(a) * 0.056 + 0.002]); ms.append(fixe(eclat(o, o + np.array([sin(a) * 0.030, 0.040 + 0.012 * (k % 2), cos(a) * 0.028]), 0.0110, LIGHT if k % 2 else TRIM), "Chest"))
    g_ = eclat((0, 0.462, z + 0.010), (0, 0.546, z + 0.012), 0.0165, LIGHT); ms.append(fixe(g_, "Chest")); ms += [ceinture(0.392, TRIM, 0.0125, 0.1035, 0.0885), fixe(eclat((0, 0.372, 0.106), (0, 0.416, 0.106), 0.0165, LIGHT), "Hips"), A.ring(0.592, 0.0590, 0.0565, 0.0105, TRIM, 0.003, tilt=-0.010)]
    return ms


def hauts():
    return {"pilote": pilote(), "motard": motard(), "galaxie_f": robe_galaxie(), "galaxie_h": habit_galaxie(), "phenix_f": robe_phenix(), "phenix_h": habit_phenix(), "cristal_f": robe_cristal(), "cristal_h": habit_cristal()}


if __name__ == "__main__":
    for k, v in hauts().items(): print(k, sum(m.tris() for m in v))
