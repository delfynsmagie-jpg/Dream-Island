"""Coiffures des personnages : chaque coupe est faite de vraies meches, posees par couches depuis la nuque.

Une meche est un ruban bombe qui suit le crane puis retombe : bords nets, creux sombres entre deux meches, stries fines
dessinees par le shader « hair » le long de UV.y (0 a la racine, 1 a la pointe), UV.x allant d'un bord a l'autre.
COLOR.r = 1 a la racine, 0 a la pointe ; COLOR.g = nuance propre a la meche ; COLOR.b = 1 sur une meche, 0 sur le crane.
Sortie : assets/models/coiffures.glb, un modele « hair_<id> » par coiffure de data/wardrobe.json.
Usage : python tools/art/coiffures.py [id ...]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import HC, HR, on_head, head_sdf, join  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
PI = np.pi
R = np.random.default_rng(7)
LARGE = ((0, 0.58), (0.18, 0.92), (0.45, 1.0), (0.72, 0.78), (0.90, 0.40), (1, 0.05))        # meche en pointe
CARREE = ((0, 0.62), (0.2, 0.95), (0.5, 1.0), (0.85, 0.96), (0.96, 0.80), (1, 0.52))         # bout droit, coupe nette
FINE = ((0, 0.45), (0.3, 0.9), (0.55, 1.0), (0.8, 0.62), (1, 0.04))


# --------------------------------------------------------------------------- une meche
def dehors(P, flat=0.55):
    """Direction qui s'eloigne de la tete ; sous le menton, a l'horizontale."""
    d = P - HC; k = np.clip((HC[1] - 0.02 - P[:, 1]) / 0.16, 0, 1); d[:, 1] *= (1 - k) * flat + 0.02; return d / (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9)


def meche(pts, w, ep=0.42, prof=LARGE, n=8, roll=0.0, teinte=None, creux=0.0, N=None):
    """pts : points de passage ; w : demi-largeur ; ep : epaisseur relative ; roll : torsion en degres, de la racine a la pointe."""
    P = bezier(pts, n); t = np.linspace(0, 1, n); W = w * np.interp(t, [p[0] for p in prof], [p[1] for p in prof]); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True) + 1e-9
    O = dehors(P.copy()) if N is None else np.broadcast_to(np.asarray(N, float), P.shape).copy(); S_ = np.cross(T_, O); S_ /= np.linalg.norm(S_, axis=1, keepdims=True) + 1e-9
    for i in range(1, n):                                                       # pas de retournement en route
        if S_[i] @ S_[i - 1] < 0: S_[i] = -S_[i]
    N_ = np.cross(S_, T_); flip = np.sum(N_ * O, 1) < 0; N_[flip] *= -1
    a = np.radians(np.linspace(*(roll if np.ndim(roll) else (roll * 0.3, roll)), n))[:, None]; S2 = S_ * np.cos(a) + N_ * np.sin(a); N2 = N_ * np.cos(a) - S_ * np.sin(a)
    sec = [(-1.0, 0.0, 0.0), (-0.62, 0.70, 0.19), (-0.02, 1.0 - creux, 0.5), (0.60, 0.72, 0.80), (1.0, 0.0, 1.0), (0.45, -0.30, 0.75), (-0.45, -0.30, 0.25)]
    V, U = [], []
    for i in range(n):
        for s, h, u in sec: V.append(P[i] + S2[i] * s * W[i] + N2[i] * h * W[i] * ep); U.append((u, t[i]))
    k = len(sec); F = grid_faces(n, k, close_v=True); c0 = len(V); V.append(P[0]); U.append((0.5, 0)); V.append(P[-1]); U.append((0.5, 1)); F = np.vstack([F, [[c0, j, (j + 1) % k] for j in range(k)], [[c0 + 1, (n - 1) * k + (j + 1) % k, (n - 1) * k + j] for j in range(k)]])
    m = Mesh(np.array(V), F, uv=np.array(U), mat="hair"); a_, b_, c_ = (m.v[m.f[:, q]] for q in range(3)); g = np.cross(b_ - a_, c_ - a_); ctr = (a_ + b_ + c_) / 3; near = P[np.argmin(np.linalg.norm(ctr[:, None] - P[None], axis=2), 1)]
    if np.sum(g * (ctr - near)) < 0: m.f = m.f[:, ::-1]
    m.recompute_normals(); g_ = R.uniform(0, 1) if teinte is None else teinte; m.c[:, 0] = 1 - m.uv[:, 1]; m.c[:, 1] = g_; m.c[:, 2] = 1.0; return m


def _surface():
    """Distance du centre a la vraie surface de la tete, dans chaque direction : les joues et la nuque depassent de l'ellipse."""
    t, p = np.meshgrid(np.radians(np.arange(-180, 181, 5.0)), np.radians(np.arange(-90, 91, 5.0)), indexing="ij"); d = np.stack([np.cos(p) * np.sin(t), np.sin(p), np.cos(p) * np.cos(t)], -1) * HR; d /= np.linalg.norm(d, axis=-1, keepdims=True); D = d.reshape(-1, 3); lo, hi = np.full(len(D), 0.12), np.full(len(D), 0.34)
    for _ in range(26): m = (lo + hi) / 2; f = head_sdf((HC + D * m[:, None]).astype(F32)); lo = np.where(f < 0, m, lo); hi = np.where(f < 0, hi, m)
    return hi.reshape(t.shape)


SURF = _surface()


def rayon(d):
    """Rayon de la tete dans la direction d (vecteurs en lignes)."""
    u = np.atleast_2d(d) / HR; u = u / (np.linalg.norm(u, axis=1, keepdims=True) + 1e-12); t = (np.degrees(np.arctan2(u[:, 0], u[:, 2])) + 180) / 5; p = (np.degrees(np.arcsin(np.clip(u[:, 1], -1, 1))) + 90) / 5; i, j = np.clip(t.astype(int), 0, 71), np.clip(p.astype(int), 0, 35); a, b = t - i, p - j; return SURF[i, j] * (1 - a) * (1 - b) + SURF[i + 1, j] * a * (1 - b) + SURF[i, j + 1] * (1 - a) * b + SURF[i + 1, j + 1] * a * b


def sur(d, o):
    """Point pose a la distance o au-dessus de la tete, dans la direction d (depuis son centre)."""
    d = np.asarray(d, float); n = d / np.linalg.norm(d); return HC + n * (float(rayon(n)[0]) + o)


def T3(t, p, o):
    t, f = np.radians(t), np.radians(p); return sur(HR * np.array([np.cos(f) * np.sin(t), np.sin(f), np.cos(f) * np.cos(t)]), o)


def libre(t, y, r, z0=0.0):
    """Point suspendu sous la tete : direction t, hauteur y, distance r a l'axe."""
    a = np.radians(t); return np.array([np.sin(a) * r, y, HC[2] + z0 + np.cos(a) * r * 0.92])


def crane(grow=0.0075, front=0.952, nuque=0.672, oreille=0.778, tris=620, trou=True):
    """Le cuir chevelu : une calotte fine qui s'arrete a la nuque et contourne les oreilles."""
    def fn(p):
        d = head_sdf(p, grow); d = smax(d, sd_plane(p - np.array((0, front, 0.150), F32), (0, -0.52, 0.854), 0.0), 0.006); k = (oreille - nuque) / 0.19; d = smax(d, (nuque + (p[:, 2] + F32(0.17)) * F32(k)) - p[:, 1], 0.006)
        if trou:
            for s in (1, -1): d = smax(d, -sd_ellipsoid(p, (0.236 * s, 0.822, 0.004), (0.050, 0.052, 0.048)), 0.006)
        return d
    m = sdf_mesh(fn, (-0.27, 0.60, -0.26), (0.27, 1.10, 0.26), 0.0085, tris, "hair", (1, 1, 1)); m.c[:, 0] = 1.0; m.c[:, 1] = 0.35; m.c[:, 2] = 0.0; m.uv = np.zeros((len(m.v), 2), F32); return m


# --------------------------------------------------------------------------- les zones de la tete
def jit(a): return float(R.uniform(-a, a))


def couche(t0, t1, n, haut, bas, w, o=(0.012, 0.026, 0.016), prof=LARGE, ep=0.40, jy=4.0, jt=3.0, sway=0.0, rang=8, dec=0.0, roll=0.0):
    """Rangee de meches qui glissent sur le crane, de l'angle « haut » a l'angle « bas »."""
    ms = []
    for i in range(n):
        t = t0 + (t1 - t0) * (i + 0.5 + dec) / n + jit(jt); b = bas + jit(jy); m = (haut + b) / 2; q = sway * (1 if (t % 360) < 180 else -1); ms.append(meche([T3(t, haut, o[0]), T3(t + q * 0.4, haut * 0.6 + b * 0.4, o[1]), T3(t + q, b, o[2])], w * R.uniform(0.92, 1.08), ep, prof, rang, roll + jit(5)))
    return ms


def frange(specs, haut=70, o=(0.012, 0.030, 0.020), w=1.0, prof=LARGE, ep=0.42):
    """Meches du front : (angle a la racine, angle a la pointe, hauteur de la pointe, demi-largeur)."""
    ms = []
    for t0, t1, y1, r in specs:
        ph = np.degrees(np.arcsin(np.clip((y1 - HC[1]) / HR[1], -0.95, 0.95))); ms.append(meche([T3(t0, haut, o[0]), T3(t0 * 0.62 + t1 * 0.38, haut * 0.45 + ph * 0.55 + 6, o[1]), T3(t1, ph, o[2])], r * w, ep, prof, 8, jit(4)))
    return ms


def rideau(t0, t1, n, haut, y1, r0, r1, w, prof=LARGE, jy=0.012, sway=0.0, onde=0.0, rang=11, ep=0.34, z1=0.0, dec=0.0, tours=1.5):
    """Cheveux longs : du crane, ils passent la nuque et tombent jusqu'a y1."""
    ms = []
    for i in range(n):
        t = t0 + (t1 - t0) * (i + 0.5 + dec) / n + jit(1.5); y = y1 + jit(jy); P = [T3(t, haut, 0.010), T3(t, haut * 0.35, 0.026)]; top = 0.775; ph0 = R.uniform(0, 2 * PI)
        for k in range(1, 5): u = k / 4; r = r0 + (r1 - r0) * u + onde * np.sin(ph0 * 0 + u * tours * 2 * PI + (i % 2) * 0.8); P.append(libre(t + sway * u, top + (y - top) * u, r, z1 * u))
        ms.append(meche(P, w * R.uniform(0.92, 1.08), ep, prof, rang, jit(6)))
    return ms


def raie(s, n, suite, x0=0.0, w=0.044, prof=LARGE, ep=0.36, rang=12, o=0.036, a0=50, a1=150, t0=46, t1=174):
    """Cheveux qui partent de la raie, au sommet, et couvrent tout un cote. suite(t) : les points d'apres, sous le crane."""
    ms = []
    for i in range(n):
        u = (i + 0.5) / n; psi = np.radians(a0 + (a1 - a0) * u); t = (t0 + (t1 - t0) * u) * s + jit(1.2); root = sur(HR * np.array([x0 + 0.03 * s, np.sin(psi), np.cos(psi)]), 0.018); k = T3(t, 50, o); k0 = sur((root + k) / 2 - HC, o * 1.02); ms.append(meche([root, k0, k, T3(t, 16, o + 0.002)] + suite(t), w * R.uniform(0.94, 1.06), ep, prof, rang, jit(4)))
    if s > 0 and t1 > 165: psi = np.radians(a1 - 40); q = np.radians(a1 - 14); ms.append(meche([sur(HR * np.array([x0, np.sin(psi), np.cos(psi)]), 0.020), sur(HR * np.array([x0 * 0.6, np.sin(q), np.cos(q)]), o * 0.95), T3(180, 40, o + 0.004), T3(180, 14, o + 0.005)] + suite(180), w * 1.1, ep, prof, rang))
    return ms


def tire_raie(s, vers, n, w, o=0.014, a0=48, a1=214):
    """Les cheveux du milieu, tires vers la couette de leur cote."""
    ms = []; v = np.asarray(vers, float)
    for i in range(n):
        psi = np.radians(a0 + (a1 - a0) * (i + 0.5) / n); a = sur(HR * np.array([0.02 * s, np.sin(psi), np.cos(psi)]), 0.010); P = [a]
        for u in (0.33, 0.70): P.append(sur(a * (1 - u) + v * u - HC, o + 0.006 * np.sin(u * PI)))
        ms.append(meche(P + [v], w * R.uniform(0.94, 1.06), 0.30, ((0, 0.62), (0.3, 1.0), (0.65, 0.82), (1, 0.38)), 8))
    return ms


def tresse(pts, r, tours, n=None, boule=True):
    """Vraie tresse a trois brins, avec son elastique et sa pointe."""
    n = n or int(tours * 9) + 1; P = bezier(pts, n); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True) + 1e-9; O = dehors(P.copy()); S_ = np.cross(T_, O); S_ /= np.linalg.norm(S_, axis=1, keepdims=True) + 1e-9; N_ = np.cross(S_, T_); ms = []; g = R.uniform(0.2, 0.8); u = np.linspace(0, 1, n); taper = np.interp(u, [0, 0.12, 0.85, 1], [0.80, 1.0, 0.82, 0.62])
    for b in range(3):
        a = u * tours * 2 * PI + b * 2 * PI / 3; Q = P + S_ * (np.sin(a) * r * 0.62 * taper)[:, None] + N_ * (np.sin(2 * a) * r * 0.36 * taper)[:, None]; m = sweep(Q, r * 0.60 * taper, 6, "hair", caps=True); m.c[:, 0] = np.repeat(1 - u * 0.75, 6).tolist() + [0.9] * (len(m.v) - 6 * n) if len(m.v) >= 6 * n else 0.6; m.c[:, 1] = np.clip(g + 0.22 * (b - 1), 0, 1); m.c[:, 2] = 1.0; m.uv = np.stack([m.uv[:, 0] * 2 % 1.0, m.uv[:, 1] * tours * 1.5 % 1.0 * 0.8 + 0.1], 1).astype(F32); ms.append(m)
    e, d = P[-1], T_[-1]; t = ellipsoid((r * 0.72, r * 0.42, r * 0.72), tuple(e + d * r * 0.15), 10, 6, "accent"); ms.append(t)
    if boule:
        for k in range(3): q = np.array([np.sin(k * 2.1), 0, np.cos(k * 2.1)]) * r * 0.35; ms.append(meche([e + d * r * 0.2, e + d * r * 1.4 + q, e + d * r * 2.7 + q * 0.6], r * 0.62, 0.7, FINE, 5))
    return ms


def bouclette(c, r, axe, tours=1.35, ep=0.36, n=11, seg=5):
    """Une boucle serree, en escargot, posee sur le crane."""
    axe = np.asarray(axe, float); axe /= np.linalg.norm(axe); B = frame_from(axe)[:3, :3]; a0 = R.uniform(0, 2 * PI); t = np.linspace(0, 1, n); s = 1 if R.uniform() > 0.5 else -1; a = a0 + s * t * tours * 2 * PI; q = r * (1.0 - 0.66 * t); L = np.stack([np.cos(a) * q, t * r * 0.62, np.sin(a) * q], 1); P = c + L @ B.T; m = sweep(P, r * ep * np.interp(t, [0, 0.15, 0.8, 1], [0.55, 1, 0.95, 0.5]), seg, "hair"); m.c[:, 0] = R.uniform(0.35, 0.9); m.c[:, 1] = R.uniform(0, 1); m.c[:, 2] = 1.0; m.uv = np.stack([m.uv[:, 0], 0.2 + 0.6 * m.uv[:, 1]], 1).astype(F32); return m


def anglaise(pts, r, tours, fil=0.52, n=None):
    """Longue boucle en ressort, qui rebondit."""
    n = n or int(tours * 8) + 2; P = bezier(pts, n); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True) + 1e-9; O = dehors(P.copy()); S_ = np.cross(T_, O); S_ /= np.linalg.norm(S_, axis=1, keepdims=True) + 1e-9; N_ = np.cross(S_, T_); u = np.linspace(0, 1, n); s = 1 if R.uniform() > 0.5 else -1; a = R.uniform(0, 2 * PI) + s * u * tours * 2 * PI; k = np.interp(u, [0, 0.2, 0.8, 1], [0.35, 1.0, 1.0, 0.45]) * r; Q = P + S_ * (np.cos(a) * k)[:, None] + N_ * (np.sin(a) * k)[:, None]; m = sweep(Q, r * fil * np.interp(u, [0, 0.1, 0.85, 1], [0.8, 1, 0.9, 0.25]), 5, "hair"); m.c[:, 0] = np.clip(1 - m.uv[:, 1], 0, 1); m.c[:, 1] = R.uniform(0, 1); m.c[:, 2] = 1.0; m.uv = np.stack([m.uv[:, 0], m.uv[:, 1]], 1).astype(F32); return m


def elastique(c, axe, r, tube=0.011):
    t = np.linspace(0, 2 * PI, 13); m = sweep(np.stack([np.cos(t) * r, np.zeros(13), np.sin(t) * r], 1), tube, 6, "accent", caps=False); M = np.eye(4); M[:3, :3] = frame_from(np.asarray(axe, float) / np.linalg.norm(axe))[:3, :3]; M[:3, 3] = c; m.transform(M); return m


def ruban(c, k=1.0, yaw=0.0, pitch=0.0):
    """Noeud de tissu."""
    ms = []
    for s in (1, -1): q = ellipsoid((0.044, 0.030, 0.014), (s * 0.042, 0.006, 0), 10, 6, "accent"); q.transform(Rz(s * 16)); ms.append(q); q = extrude([(0, 0), (s * 0.020, 0), (s * 0.052, -0.078), (s * 0.030, -0.070), (s * 0.018, -0.084)][::s], 0.008, "accent"); ms.append(q)
    ms.append(ellipsoid((0.015, 0.017, 0.017), (0, 0, 0.004), 8, 6, "accent"))
    for m in ms: m.transform(T(*c) @ Ry(yaw) @ Rx(pitch) @ S(k, k, k))
    return ms


def tire(t0, t1, n, vers, w, bas=-20, o=0.014, dec=0.0, rang=8, garde=None):
    """Cheveux tires vers un point (queue, chignon) : chaque meche part du bord du front ou de la nuque et y converge."""
    ms = []; v = np.asarray(vers, float)
    for i in range(n):
        t = t0 + (t1 - t0) * (i + 0.5 + dec) / n + jit(1.0); tt = (t + 180) % 360 - 180
        if garde and abs(tt) < garde: continue
        b = bas if abs(tt) > 85 else np.interp(abs(tt), [0, 45, 70, 85], [47, 40, 14, -4]); a = T3(t, b, 0.008); ms.append(meche([a, sur(a * 0.72 + v * 0.28 - HC, o + 0.004), sur((a + v) / 2 - HC, o + 0.007), sur(a * 0.24 + v * 0.76 - HC, o + 0.005), v], w * R.uniform(0.94, 1.06), 0.30, ((0, 0.55), (0.25, 1.0), (0.6, 0.86), (1, 0.42)), rang))
    return ms


# --------------------------------------------------------------------------- les coupes
def nuque(w=0.034, bas=-54, o=(0.008, 0.018, 0.012), n=10): return couche(100, 260, n, -6, bas, w, o, LARGE, 0.36, 3, 2)


def court():
    """Ebouriffe : trois couches decalees, des pointes qui rebiquent."""
    ms = [crane()]; ms += nuque(0.036, -56, (0.008, 0.022, 0.026)); ms += couche(100, 260, 9, 26, -28, 0.040, (0.010, 0.030, 0.034), jy=5, dec=0.4); ms += couche(92, 268, 10, 54, 2, 0.043, (0.012, 0.038, 0.046), jy=6); ms += couche(62, 298, 12, 82, 34, 0.045, (0.012, 0.040, 0.056), jy=7, jt=6)
    for s in (1, -1): ms += [meche([T3(62 * s, 58, 0.012), T3(72 * s, 26, 0.032), T3(69 * s, -10, 0.016)], 0.034), meche([T3(84 * s, 60, 0.012), T3(92 * s, 32, 0.034), T3(98 * s, 4, 0.040)], 0.036)]
    ms += frange([(-46, -60, 0.880, 0.034), (-30, -44, 0.905, 0.038), (-12, -26, 0.898, 0.040), (6, -6, 0.912, 0.040), (22, 18, 0.900, 0.039), (36, 40, 0.908, 0.037), (50, 60, 0.878, 0.033)], 74, (0.014, 0.036, 0.030))
    for t, a, L in ((20, 82, .075), (-60, 78, .070), (150, 74, .080), (-150, 70, .072), (80, 76, .066), (-20, 88, .060)): b = T3(t, a, 0.012); n = (b - HC) / np.linalg.norm(b - HC); f = np.array([np.sin(np.radians(t)), 0, np.cos(np.radians(t))]); ms.append(meche([b - f * 0.02, b + n * L * 0.55 + f * 0.012, b + n * L * 0.85 + f * 0.052], 0.030, 0.55))
    return ms


FRANGE_RAIE = [(2, -46, 0.866, 0.034), (3, -32, 0.896, 0.038), (3, -14, 0.914, 0.036), (-2, 46, 0.866, 0.034), (-3, 32, 0.896, 0.038), (-3, 14, 0.914, 0.036)]


def carre():
    """Carre net au menton, raie au milieu."""
    ms = [crane(trou=False)]; ms += rideau(84, 276, 13, 34, 0.664, 0.226, 0.212, 0.042, CARREE, 0.003, ep=0.38, rang=9)
    for s in (1, -1): ms += raie(s, 9, lambda t: [libre(t, 0.765, 0.248), libre(t, 0.676, 0.226)], 0.0, 0.046, CARREE, 0.36, 12, 0.036, 48, 152, 58, 176)
    return ms + frange(FRANGE_RAIE, 80, (0.016, 0.034, 0.024))


def queue():
    """Queue de cheval haute, bien fournie, un ruban autour."""
    A = np.array([0, 0.985, -0.196]); ms = [crane()]; ms += tire(0, 360, 28, A, 0.036, -52)
    ms += frange([(-30, -58, 0.876, 0.034), (-16, -44, 0.902, 0.036), (-2, -28, 0.914, 0.038), (14, 40, 0.910, 0.036), (26, 56, 0.880, 0.034)], 72, (0.016, 0.034, 0.026))
    for k in range(12):
        a = k * 2.4; q = np.array([np.cos(a) * 0.052, np.sin(a) * 0.030, np.sin(a) * 0.030]) * (0.45 + 0.55 * ((k % 3) / 2)); L = 0.60 + 0.05 * (k % 4); ms.append(meche([A + q * 0.35, A + q + [0, 0.030, -0.085], A + q * 1.35 + [0, -0.085, -0.150], A + q * 1.2 + [0.012 * np.sin(k), -0.230, -0.128], [q[0] * 0.8 + 0.02 * np.sin(k * 1.7), L, -0.30 + 0.02 * np.cos(k)]], 0.037, 0.55, LARGE, 11))
    ms.append(elastique(A + [0, 0.006, -0.012], (0, 0.42, -0.90), 0.036, 0.012)); return ms + ruban(A + [0, 0.036, -0.016], 1.0, 180, -20)


def chignons():
    """Deux chignons enroules, tout en haut."""
    ms = [crane()]
    for s in (1, -1):
        C = np.array([0.140 * s, 1.040, -0.030]); u = (C - HC) / np.linalg.norm(C - HC); ms += tire(0 if s > 0 else 180, 180 if s > 0 else 360, 15, C, 0.037, -52); ms += tire_raie(s, C, 7, 0.036); B = frame_from(u)[:3, :3]
        for k in range(3): t = np.linspace(0, 2 * PI, 15) + k * 2.0; r = 0.050 - 0.013 * k; h = 0.012 + 0.030 * k; P = np.stack([np.cos(t) * r, np.full(15, h) + 0.008 * np.sin(t * 2 + k), np.sin(t) * r], 1) @ B.T + C; m = sweep(P, 0.028 - 0.003 * k, 7, "hair", caps=False); m.c[:, 0] = 0.65 - 0.18 * k; m.c[:, 1] = 0.3 + 0.2 * k; m.c[:, 2] = 1.0; m.uv = np.stack([m.uv[:, 0] * 2 % 1, m.uv[:, 1]], 1).astype(F32); ms.append(m)
        q = ellipsoid((0.026, 0.022, 0.026), (0, 0, 0), 9, 6, "hair"); q.c[:, 0] = 0.3; q.c[:, 1] = 0.5; q.c[:, 2] = 1.0; M = np.eye(4); M[:3, :3] = B; M[:3, 3] = C + u * 0.082; q.transform(M); ms.append(q); ms.append(elastique(C - u * 0.004, u, 0.050, 0.010)); ms.append(meche([T3(60 * s, 40, 0.010), T3(68 * s, 14, 0.026), libre(64 * s, 0.79, 0.236), libre(58 * s, 0.725, 0.222)], 0.016, 0.6, FINE, 9))
    return ms + frange(FRANGE_RAIE, 76, (0.014, 0.032, 0.024))


def long_():
    """Longs et lisses, raie sur le cote."""
    ms = [crane(trou=False)]; ms += rideau(92, 268, 12, 30, 0.470, 0.206, 0.178, 0.046, LARGE, 0.018, rang=12)
    for s in (1, -1): ms += raie(s, 9, lambda t: [libre(t, 0.745, 0.248), libre(t * 0.985, 0.60, 0.216), libre(t * 0.97, 0.485 + jit(0.018), 0.200)], 0.18, 0.047, LARGE, 0.36, 15, 0.037, 46, 152, 54, 176)
    return ms + frange([(12, -50, 0.868, 0.036), (13, -36, 0.898, 0.040), (13, -20, 0.918, 0.038), (12, 34, 0.908, 0.036), (11, 52, 0.872, 0.034)], 80, (0.016, 0.036, 0.028))


def boule_de(n, seuil, keep):
    """Directions reparties sur le crane."""
    out = []
    for i in range(n * 6):
        y = 1 - 2 * (i + 0.5) / (n * 6); r = np.sqrt(1 - y * y); a = i * 2.39996; v = np.array([np.cos(a) * r, y, np.sin(a) * r])
        if keep(v) and all(np.linalg.norm(v - c) > seuil for c in out): out.append(v)
    return out


def garde_visage(v): return not (v[1] < -0.74 or (v[2] > 0.30 and v[1] < 0.46) or (v[2] > -0.02 and v[1] < -0.10) or (v[1] < -0.30 and v[2] > -0.30))


def boucles():
    """Boucles serrees, petites et rebondies."""
    ms = [crane(0.016, trou=False)]
    for v in boule_de(150, 0.30, garde_visage): c = HC + v * (HR + 0.020); ms.append(bouclette(c, R.uniform(0.050, 0.058), v / HR, 1.25, 0.46, 10, 5))
    for v in boule_de(90, 0.50, garde_visage): c = HC + v * (HR + 0.050); ms.append(bouclette(c, R.uniform(0.048, 0.056), v / HR, 1.2, 0.48, 10, 5))
    for t, y in ((-46, 0.905), (-28, 0.925), (-9, 0.935), (10, 0.930), (28, 0.925), (46, 0.900)): ph = np.degrees(np.arcsin((y - HC[1]) / HR[1])); c = T3(t, ph, 0.032); ms.append(bouclette(c, 0.044, c - HC, 1.3, 0.46))
    return ms


def tresses():
    """Deux vraies tresses, raie au milieu."""
    ms = [crane()]
    for s in (1, -1): C = np.array([0.196 * s, 0.790, -0.085]); ms += tire(4 if s > 0 else 184, 176 if s > 0 else 356, 13, C, 0.037, -52); ms += tire_raie(s, C, 11, 0.038); ms += tresse([C + [0.012 * s, -0.012, 0.004], [0.234 * s, 0.715, -0.034], [0.204 * s, 0.610, 0.040], [0.172 * s, 0.500, 0.082]], 0.034, 4.2)
    return ms + frange([(-3, -44, 0.876, 0.034), (-2, -28, 0.902, 0.037), (-2, -12, 0.916, 0.034), (3, 44, 0.876, 0.034), (2, 28, 0.902, 0.037), (2, 12, 0.916, 0.034)], 78, (0.014, 0.032, 0.024))


def nuage():
    """Un nuage : gros rouleaux moelleux, enroules vers le haut."""
    ms = [crane(0.014, trou=False)]
    for v in boule_de(80, 0.50, garde_visage): c = HC + v * (HR + 0.030); ms.append(bouclette(c, R.uniform(0.064, 0.078), v / HR, 1.15, 0.50, 11, 7))
    for v in boule_de(44, 0.66, lambda v: garde_visage(v) and v[1] > 0.15): c = HC + v * (HR + 0.074); ms.append(bouclette(c, R.uniform(0.060, 0.072), v / HR, 1.15, 0.52, 11, 7))
    for t, y in ((-40, 0.925), (-14, 0.945), (14, 0.945), (40, 0.925)): ph = np.degrees(np.arcsin((y - HC[1]) / HR[1])); c = T3(t, ph, 0.040); ms.append(bouclette(c, 0.052, c - HC, 1.2, 0.48, 11, 7))
    return ms


PIQUE = ((0, 0.62), (0.25, 1.0), (0.55, 0.86), (0.8, 0.46), (1, 0.02))


def epis():
    """Epis : des meches larges a la racine, dont la pointe se dresse."""
    ms = [crane()]; ms += couche(100, 260, 9, -4, -56, 0.040, (0.008, 0.022, 0.034), PIQUE, 0.46, 5); ms += couche(96, 264, 10, 28, -30, 0.045, (0.010, 0.032, 0.058), PIQUE, 0.48, 6, dec=0.4); ms += couche(88, 272, 10, 50, -2, 0.048, (0.012, 0.040, 0.078), PIQUE, 0.50, 6)
    for p, n, L, w, z in ((40, 9, 0.120, 0.050, 0.0), (60, 9, 0.140, 0.052, 0.5), (80, 5, 0.150, 0.054, 0.2)):
        for i in range(n):
            t = (i + 0.5 + z) * 360 / n + jit(5); tt = (t + 180) % 360 - 180
            if p < 50 and abs(tt) < 52: continue
            a = T3(t, p, -0.004); d = a - HC; d /= np.linalg.norm(d); up = np.array([0, 0.62, -0.10]); e = d * 0.62 + up; e /= np.linalg.norm(e); q = L * R.uniform(0.88, 1.12); ms.append(meche([a - e * 0.010, a + (d * 0.6 + e * 0.4) * q * 0.45, a + e * q * 0.98 + [jit(0.012), 0.012, 0]], w, 0.56, PIQUE, 8))
    for s in (1, -1): ms.append(meche([T3(64 * s, 56, 0.012), T3(74 * s, 24, 0.032), T3(76 * s, -4, 0.044)], 0.038, 0.46, PIQUE))
    return ms + frange([(-42, -58, 0.900, 0.036), (-24, -38, 0.922, 0.038), (-4, -16, 0.930, 0.040), (18, 8, 0.924, 0.039), (40, 48, 0.908, 0.037)], 74, (0.014, 0.038, 0.040), 1.0, PIQUE)


def ras():
    """Tres court : un duvet peigne, qui laisse voir les oreilles."""
    ms = [crane(0.0080, 0.955, 0.684)]; q = (0.0095, 0.0165, 0.0115); ms += couche(103, 257, 13, -12, -50, 0.028, q, LARGE, 0.26, 2, 1, rang=6); ms += couche(100, 260, 14, 18, -24, 0.029, q, LARGE, 0.26, 2, 1, rang=6, dec=0.5); ms += couche(90, 270, 16, 48, 6, 0.030, (0.011, 0.0185, 0.013), LARGE, 0.26, 2, 1, rang=6); ms += couche(0, 360, 26, 84, 38, 0.032, (0.012, 0.0205, 0.0145), LARGE, 0.26, 2, 1, rang=6)
    ms += frange([(t, t * 1.04, 0.955 - abs(t) * 0.0004, 0.022) for t in range(-52, 53, 13)], 58, (0.012, 0.019, 0.013), 1.0, LARGE, 0.26)
    for s in (1, -1): ms += [meche([T3(72 * s, 42, 0.010), T3(73 * s, 20, 0.016), T3(69 * s, -6, 0.009)], 0.026, 0.26), meche([T3(86 * s, 50, 0.010), T3(88 * s, 32, 0.017), T3(90 * s, 14, 0.012)], 0.026, 0.26)]
    return ms


def crete():
    """Crete de feu : les cotes rases, une vague de flammes au milieu."""
    ms = [crane(0.0080, 0.955, 0.684)]; q = (0.0095, 0.0165, 0.0115); ms += couche(100, 260, 13, -12, -50, 0.027, q, LARGE, 0.26, 2, 1, rang=6); ms += couche(84, 276, 16, 20, -22, 0.028, q, LARGE, 0.26, 2, 1, rang=6, dec=0.5); ms += couche(48, 312, 18, 52, 8, 0.029, q, LARGE, 0.26, 2, 1, rang=6)
    for k, p in enumerate(range(38, 220, 13)):
        L = 0.150 + 0.075 * np.sin((p - 30) / 190 * PI)
        for j in (-1, 0, 1):
            f = np.radians(p + j * 3); a = HC + (HR - 0.004) * np.array([0.10 * j, np.sin(f), np.cos(f)]); d = np.array([0.16 * j, np.sin(f), np.cos(f) * 0.85]); d /= np.linalg.norm(d); w = 0.014 * (1 if (k + j) % 2 else -1); ms.append(meche([a, a + d * L * 0.5 + [w, 0, 0], a + d * L * (1.0 - 0.13 * abs(j)) + [w * 1.8, 0.014, -0.044]], 0.036, 0.60, ((0, 0.9), (0.35, 1.0), (0.7, 0.62), (1, 0.03)), 7, N=(1, 0, 0)))
    return ms


def palmier():
    """Palmier : une couette toute droite qui retombe en gerbe."""
    A = np.array([0, 1.052, -0.030]); ms = [crane()]; ms += tire(0, 360, 28, A, 0.036, -52); ms.append(elastique(A + [0, 0.036, 0], (0, 1, 0), 0.032, 0.012)); ms.append(elastique(A + [0, 0.058, 0], (0, 1, 0), 0.028, 0.010))
    for k in range(16): a = k * 2.39996; u = np.array([np.sin(a), 0, np.cos(a)]); q = 0.75 + 0.35 * ((k * 7) % 5) / 4; ms.append(meche([A + [0, 0.010, 0] + u * 0.012, A + [0, 0.085, 0] + u * 0.022, A + [0, 0.150 * q + 0.015, 0] + u * 0.075, A + [0, 0.110 * q, 0] + u * 0.150 * q, A + [0, 0.010, 0] + u * 0.185 * q], 0.034, 0.45, LARGE, 11))
    return ms + frange([(-26, -54, 0.878, 0.034), (-14, -36, 0.902, 0.037), (0, -16, 0.916, 0.038), (12, 8, 0.914, 0.037), (22, 32, 0.904, 0.036), (32, 54, 0.880, 0.034)], 74, (0.014, 0.034, 0.026))


def lion():
    """Criniere : de grandes meches qui rayonnent tout autour du visage."""
    ms = [crane(0.012, trou=False)]; ms += couche(74, 286, 13, 6, -58, 0.050, (0.010, 0.040, 0.100), LARGE, 0.46, 5); ms += couche(66, 294, 13, 34, -34, 0.053, (0.012, 0.052, 0.138), LARGE, 0.46, 5, dec=0.4); ms += couche(56, 304, 12, 60, -4, 0.055, (0.014, 0.064, 0.150), LARGE, 0.46, 5); ms += couche(28, 332, 11, 84, 28, 0.056, (0.016, 0.070, 0.132), LARGE, 0.46, 5, dec=0.5)
    return ms + frange([(-14, -56, 0.900, 0.040), (-8, -36, 0.938, 0.042), (-2, -14, 0.962, 0.040), (6, 12, 0.965, 0.040), (12, 36, 0.940, 0.042), (18, 56, 0.902, 0.040)], 80, (0.018, 0.056, 0.066))


def couettes():
    """Grandes couettes hautes, avec leurs rubans."""
    ms = [crane()]
    for s in (1, -1):
        A = np.array([0.168 * s, 0.984, -0.060]); ms += tire(2 if s > 0 else 182, 178 if s > 0 else 358, 14, A, 0.037, -52); ms += tire_raie(s, A, 9, 0.038)
        for k in range(9): a = k * 2.4; q = np.array([np.cos(a) * 0.030, np.sin(a) * 0.026, np.sin(a * 1.7) * 0.042]) * (0.5 + 0.5 * (k % 2)); y = 0.60 + 0.035 * (k % 3); ms.append(meche([A + q * 0.4, A + q + [0.080 * s, 0.040, -0.004], A + q * 1.3 + [0.142 * s, -0.055, 0.004], A + q * 1.2 + [0.122 * s, -0.210, 0.030], [0.246 * s + q[0] * 0.6, y, 0.010 + q[2]]], 0.036, 0.52, LARGE, 11))
        u = (A - HC) / np.linalg.norm(A - HC); ms.append(elastique(A + u * 0.012, u, 0.034, 0.012)); ms += ruban(A + u * 0.020 + [0, 0.040, 0.020], 0.95, 40 * s, -14)
    return ms + frange(FRANGE_RAIE, 77, (0.014, 0.032, 0.024))


# ---- treize nouvelles
def garconne():
    """A la garconne : courte derriere, une grande meche balayee devant."""
    ms = [crane()]; ms += nuque(0.034, -54, (0.008, 0.016, 0.009), 11); ms += couche(98, 262, 10, 24, -28, 0.038, (0.010, 0.022, 0.013), jy=3, dec=0.5); ms += couche(92, 268, 10, 54, 2, 0.042, (0.012, 0.029, 0.018), jy=4); ms += couche(64, 306, 12, 84, 28, 0.046, (0.012, 0.034, 0.026), jy=4)
    for s in (1, -1): ms.append(meche([T3(66 * s, 56, 0.012), T3(76 * s, 24, 0.028), T3(71 * s, -16, 0.012)], 0.030))
    for k, (t1, y1, w) in enumerate(((-70, 0.812, 0.036), (-60, 0.848, 0.042), (-46, 0.876, 0.046), (-30, 0.900, 0.046), (-12, 0.918, 0.044), (8, 0.928, 0.040))): ms += frange([(46 - k * 2, t1, y1, w)], 76, (0.016 + 0.002 * k, 0.044, 0.030))
    return ms + frange([(46, 58, 0.892, 0.034)], 72, (0.014, 0.030, 0.018))


def vagues():
    """Longues ondulations de sirene."""
    on = lambda t, y1, r0, r1, a: [libre(t + 2.2 * np.sin(u * 4 * PI + t), 0.775 + (y1 - 0.775) * u, r0 + (r1 - r0) * u + a * np.sin(u * 4 * PI)) for u in np.linspace(0.12, 1, 7)]
    ms = [crane(trou=False)]; ms += rideau(92, 268, 11, 30, 0.455, 0.212, 0.190, 0.050, LARGE, 0.02, onde=0.016, rang=17, ep=0.42, tours=2.0)
    for s in (1, -1): ms += raie(s, 9, lambda t: on(t, 0.475 + jit(0.02), 0.250, 0.214, 0.018), 0.0, 0.050, LARGE, 0.44, 20, 0.040, 48, 152, 58, 176)
    return ms + frange([(3, -50, 0.862, 0.038), (3, -34, 0.894, 0.040), (3, -17, 0.916, 0.038), (-3, 50, 0.862, 0.038), (-3, 34, 0.894, 0.040), (-3, 17, 0.916, 0.038)], 80, (0.016, 0.040, 0.032))


def demi_queue():
    """Demi-queue nouee d'un ruban, le reste sur les epaules."""
    A = np.array([0, 0.962, -0.212]); ms = [crane(trou=False)]; ms += rideau(88, 272, 14, 24, 0.505, 0.216, 0.192, 0.046, LARGE, 0.018, rang=12); ms += tire(0, 360, 24, A, 0.037, 12)
    for s in (1, -1): ms.append(meche([T3(56 * s, 42, 0.012), T3(70 * s, 12, 0.032), libre(66 * s, 0.74, 0.240), libre(56 * s, 0.60, 0.208), libre(50 * s, 0.515, 0.196)], 0.034, 0.40, LARGE, 12)); ms.append(meche([T3(72 * s, 40, 0.012), T3(82 * s, 10, 0.034), libre(80 * s, 0.73, 0.246), libre(74 * s, 0.60, 0.220), libre(70 * s, 0.500, 0.204)], 0.040, 0.40, LARGE, 12))
    for k in range(5): x = (k - 2) * 0.026; ms.append(meche([A + [x * 0.4, 0, 0], A + [x, 0.012, -0.050], A + [x * 1.3, -0.110, -0.060], A + [x * 1.2, -0.260 - 0.02 * (k % 2), -0.034]], 0.034, 0.5, LARGE, 10))
    ms += frange([(-28, -56, 0.874, 0.034), (-14, -40, 0.902, 0.037), (0, -22, 0.916, 0.037), (10, 6, 0.918, 0.036), (22, 34, 0.906, 0.036), (34, 56, 0.876, 0.034)], 72, (0.016, 0.034, 0.024)); return ms + ruban(A + [0, 0.018, -0.030], 1.35, 180, -14)


def couronne():
    """Couronne tressee tout autour de la tete."""
    ms = [crane()]; ms += tire(0, 360, 28, (0, 1.058, -0.03), 0.036, -52); N_ = 34; P = []
    for i in range(N_): t = i * 360 / (N_ - 1) + 180; tt = abs((t + 180) % 360 - 180); P.append(T3(t, np.interp(tt, [0, 60, 120, 180], [50, 40, 24, 14]), 0.036))
    b = tresse(P, 0.032, 15, 136, False); ms += b[:3]
    for s in (1, -1): ms.append(meche([T3(58 * s, 40, 0.010), T3(66 * s, 12, 0.026), libre(62 * s, 0.78, 0.234), libre(56 * s, 0.700, 0.220)], 0.017, 0.6, FINE, 9))
    for k, t in enumerate((-38, 2, 40)): c = T3(t, np.interp(abs(t), [0, 60], [50, 40]), 0.072); q = star_(c, t); ms.append(q)
    return ms


def star_(c, t):
    from avatar import star_mesh
    m = star_mesh(0.026, 0.0135, 0.014); m.mat = "accent"; m.c[:, :3] = 1.0; m.transform(T(*c) @ Ry(t) @ Rx(-38)); return m


def nattes():
    """Nattes collees : sept sillons bien nets, puis des tresses dans la nuque."""
    ms = [crane(0.0085, 0.956)]
    for i in range(7):
        x = (i - 3) / 3.0; P = []
        for p in np.linspace(46, 206, 9): f = np.radians(p); w = np.sqrt(max(0.06, 1 - (x * 0.80) ** 2)); P.append(sur(HR * np.array([x * 0.80, np.sin(f) * w, np.cos(f) * w]), 0.014))
        e = P[-1]; P += [e + np.array([0, -0.060, -0.008]), e + np.array([-0.004 * i, -0.120 - 0.015 * (i % 2), 0.010])]; b = tresse(P, 0.0215, 8.0, 52); ms += b
    return ms


def afro():
    """Afro : une grande boule de toutes petites boucles."""
    ms = [crane(0.012, trou=False)]; fond = ellipsoid(tuple(HR + 0.066), tuple(HC + np.array([0, 0.016, -0.014])), 34, 22, "hair"); p = fond.v.copy(); n = fond.n; bump = np.sin(p[:, 0] * 95) * np.sin(p[:, 1] * 90 + 1) * np.sin(p[:, 2] * 92 + 2); fond.v = (p + n * (bump * 0.008)[:, None]).astype(F32); fond.recompute_normals()
    keep = ~((fond.v[:, 2] > 0.105) & (fond.v[:, 1] < 0.985)) & ~((fond.v[:, 1] < 0.80) & (fond.v[:, 2] > -0.02)) & (fond.v[:, 1] > 0.680); fond.f = fond.f[keep[fond.f].all(1)]; fond.c[:, 0] = 0.8; fond.c[:, 1] = 0.35; fond.c[:, 2] = 0.0; ms.append(fond)
    for v in boule_de(200, 0.205, garde_visage): r = 0.066 if v[1] > -0.2 else 0.046; c = HC + np.array([0, 0.012, -0.010]) + v * (HR + r * R.uniform(0.96, 1.05)); ms.append(bouclette(c, R.uniform(0.034, 0.041), v / HR, 1.05, 0.54, 7, 4))
    for t, y in ((-48, 0.915), (-32, 0.938), (-16, 0.950), (0, 0.955), (16, 0.950), (32, 0.938), (48, 0.915)): ph = np.degrees(np.arcsin((y - HC[1]) / HR[1])); c = T3(t, ph, 0.046); ms.append(bouclette(c, 0.040, c - HC, 1.2, 0.50, 8, 5))
    return ms


def vent():
    """Coup de vent : tout part du meme cote."""
    ms = [crane()]
    for p, n, z in ((-44, 8, 0.0), (-20, 9, 0.5), (6, 10, 0.0), (32, 10, 0.5), (58, 9, 0.0), (80, 6, 0.5)):
        for i in range(n):
            t = 60 + (i + 0.5 + z) * (245 if p < 50 else 360) / n; tt = (t + 180) % 360 - 180
            if p < 50 and abs(tt) < 58 or p < -10 and abs(tt) < 92: continue
            a = T3(t, p, 0.006); d = a - HC; d /= np.linalg.norm(d); L = 0.075 + 0.050 * max(0, np.sin(np.radians(p + 40))); ms.append(meche([a, a + d * 0.030 + [-0.040, 0.010, -0.004], a + d * 0.040 + [-0.040 - L, 0.036, -0.018]], 0.046, 0.44, LARGE, 8))
    for k, (t0, t1, y1) in enumerate(((44, 16, 0.900), (30, -4, 0.905), (16, -24, 0.898), (2, -44, 0.890), (-12, -62, 0.880))): ms += frange([(t0, t1, y1, 0.040)], 74, (0.014 + 0.002 * k, 0.044, 0.050))
    return ms


def plongeant():
    """Carre plongeant : court dans la nuque, long devant, frange droite."""
    ms = [crane(trou=False)]; bas = lambda t: float(np.interp(abs((t + 180) % 360 - 180), [60, 120, 180], [0.602, 0.680, 0.722]))
    for i in range(13): t = 76 + 208 * (i + 0.5) / 13; ms.append(meche([T3(t, 26, 0.012), T3(t, 6, 0.028), libre(t, 0.775, 0.232), libre(t, bas(t) - 0.012, 0.208)], 0.042, 0.34, CARREE, 9))
    for s in (1, -1): ms += raie(s, 9, lambda t: [libre(t, 0.765, 0.250), libre(t * 0.97, bas(t), 0.226)], 0.0, 0.047, CARREE, 0.36, 12, 0.038, 50, 152, 62, 176)
    return ms + frange([(t, t * 1.06, 0.884 + abs(t) * 0.0002, 0.030) for t in (-48, -36, -24, -12, 0, 12, 24, 36, 48)], 78, (0.014, 0.032, 0.024), 1.0, CARREE, 0.40)


def natte():
    """Une grosse natte sur l'epaule."""
    A = np.array([0.156, 0.722, -0.118]); ms = [crane(trou=False)]
    for lay, (haut, o, n) in enumerate(((-14, 0.014, 8), (20, 0.022, 10), (52, 0.031, 11), (80, 0.038, 12))):
        for i in range(n): t = 84 + 192 * (i + 0.5 + 0.5 * (lay % 2)) / n; a = T3(t, haut, 0.010 + lay * 0.002); q1 = sur(a * 0.62 + A * 0.38 - HC, o + 0.004); q2 = sur(a * 0.28 + A * 0.72 - HC, o * 0.9); ms.append(meche([a, q1, q2, A], 0.042, 0.34, ((0, 0.6), (0.3, 1.0), (0.7, 0.76), (1, 0.34)), 9))
    ms += tresse([A, [0.240, 0.680, -0.050], [0.206, 0.580, 0.070], [0.140, 0.480, 0.118], [0.118, 0.420, 0.122]], 0.043, 4.6)
    for s in (1, -1): ms.append(meche([T3(58 * s, 44, 0.012), T3(70 * s, 14, 0.030), libre(66 * s, 0.77, 0.238), libre(58 * s, 0.690, 0.222)], 0.024, 0.5, FINE, 9)); ms.append(meche([T3(66 * s, 60, 0.012), T3(80 * s, 26, 0.034), T3(96 * s, -4, 0.030)], 0.042))
    return ms + frange([(20, -52, 0.866, 0.036), (21, -38, 0.894, 0.040), (21, -22, 0.914, 0.040), (20, -4, 0.924, 0.036), (19, 38, 0.906, 0.036), (18, 54, 0.872, 0.034)], 76, (0.014, 0.036, 0.028))


def anglaises():
    """Longues anglaises qui rebondissent."""
    ms = [crane(trou=False)]; ms += rideau(92, 268, 10, 26, 0.600, 0.204, 0.176, 0.050, LARGE, 0.02, rang=9)
    for s in (1, -1): ms += raie(s, 8, lambda t: [T3(t, -8, 0.030)], 0.0, 0.047, LARGE, 0.36, 9, 0.038, 50, 150, 56, 174)
    for i in range(15): t = 76 + 208 * (i + 0.5) / 15; ms.append(anglaise([T3(t, 10, 0.024), libre(t, 0.765, 0.240), libre(t, 0.645, 0.226), libre(t, 0.505 + 0.022 * (i % 2), 0.212)], 0.030, 3.6, 0.60))
    for s in (1, -1):
        for t, y, k in ((60, 0.60, 2.6), (69, 0.555, 3.2)): ms.append(anglaise([T3((t - 4) * s, 24, 0.022), libre(t * s, 0.80, 0.246), libre((t - 2) * s, 0.70, 0.234), libre((t - 6) * s, y, 0.218)], 0.026, k, 0.60))
    return ms + frange(FRANGE_RAIE, 80, (0.016, 0.034, 0.026))


def chignon_haut():
    """Chignon flou, avec des meches folles."""
    C = np.array([0, 1.062, -0.075]); u = (C - HC) / np.linalg.norm(C - HC); ms = [crane()]; ms += tire(0, 360, 28, C, 0.037, -52); B = frame_from(u)[:3, :3]
    for k in range(10): a = k * 2.39996; t = np.linspace(0, 1, 9); r = 0.066 + 0.010 * (k % 3); s = 1 if k % 2 else -1; L = np.stack([np.cos(a + s * t * 3.4) * r * np.sin(0.40 + t * 2.2), 0.026 + 0.092 * t + 0.010 * np.sin(k), np.sin(a + s * t * 3.4) * r * np.sin(0.40 + t * 2.2)], 1); ms.append(meche(list((C + L @ B.T)[::2]), 0.036, 0.62, ((0, 0.6), (0.3, 1), (0.7, 0.95), (1, 0.3)), 9, N=u))
    q = ellipsoid((0.066, 0.058, 0.066), (0, 0, 0), 12, 8, "hair"); q.c[:, 0] = 0.8; q.c[:, 1] = 0.3; q.c[:, 2] = 0; M = np.eye(4); M[:3, :3] = B; M[:3, 3] = C + u * 0.064; q.transform(M); ms += [q, elastique(C + u * 0.010, u, 0.050, 0.011)]
    for t, y, w in ((58, 0.700, 0.018), (-58, 0.716, 0.018), (150, 0.660, 0.015), (-140, 0.670, 0.015)): ms.append(meche([T3(t, 30 if abs(t) < 90 else -30, 0.010), T3(t * 1.06, 4 if abs(t) < 90 else -44, 0.026), libre(t * 1.02, 0.775 if abs(t) < 90 else 0.700, 0.236 if abs(t) < 90 else 0.176), libre(t * 0.96, y - (0 if abs(t) < 90 else 0.02), 0.222 if abs(t) < 90 else 0.176)], w, 0.6, FINE, 9))
    return ms + frange([(-10, -50, 0.884, 0.028), (-4, -30, 0.908, 0.030), (4, 24, 0.912, 0.030), (10, 48, 0.886, 0.028)], 70, (0.016, 0.034, 0.028))


def degrade():
    """Degrade : cotes tres courts, le dessus long, coiffe vers l'avant puis releve."""
    ms = [crane(0.0080, 0.955, 0.684)]; q = (0.0095, 0.0165, 0.0115); ms += couche(103, 257, 13, -12, -50, 0.027, q, LARGE, 0.26, 2, 1, rang=6); ms += couche(98, 262, 14, 18, -24, 0.028, q, LARGE, 0.26, 2, 1, rang=6, dec=0.5); ms += couche(72, 288, 18, 46, 6, 0.029, (0.011, 0.0185, 0.013), LARGE, 0.26, 2, 1, rang=6)
    for lay, (p0, p1, h0, h1, n) in enumerate(((152, 108, 0.020, 0.040, 7), (128, 84, 0.026, 0.056, 7), (104, 62, 0.032, 0.076, 7), (82, 46, 0.036, 0.098, 7))):
        for i in range(n):
            x = ((i + 0.5 + 0.35 * (lay % 2)) / n - 0.55) * 1.34; P = []
            for u in (0, 0.35, 0.7, 1.0): f = np.radians(p0 + (p1 - p0) * u); xx = np.clip(x + 0.16 * u, -0.86, 0.86); w = np.sqrt(1 - xx * xx); P.append(sur(HR * np.array([xx, np.sin(f) * w, np.cos(f) * w]), h0 + (h1 - h0) * u ** 1.4))
            ms.append(meche(P, 0.044, 0.50, LARGE, 9, jit(6)))
    return ms


def cordes():
    """Dreadlocks souples, quelques perles."""
    ms = [crane(0.010, trou=False)]; k = 0

    def corde(P, n=12, r=0.0185):
        Q = bezier(P, n); rad = r * (1 + 0.12 * np.sin(np.arange(n) * 2.1 + k)); rad[-1] *= 0.5; m = sweep(Q, rad, 6, "hair"); m.c[:, 0] = 1 - m.uv[:, 1] * 0.9; m.c[:, 1] = R.uniform(0, 1); m.c[:, 2] = 1.0; m.uv = np.stack([m.uv[:, 0], m.uv[:, 1] * 5 % 1.0 * 0.8 + 0.1], 1).astype(F32); return m, Q
    for haut, n, o, y1, r1 in ((-6, 10, 0.018, 0.530, 0.180), (26, 12, 0.030, 0.495, 0.202), (54, 12, 0.040, 0.515, 0.222)):
        for i in range(n):
            t = 70 + 220 * (i + 0.5 + 0.35 * (haut == 26)) / n; t += jit(3); y = y1 + jit(0.03); m, Q = corde([T3(t, haut, 0.010), T3(t, haut * 0.4, o)] + [libre(t + jit(4), 0.775 + (y - 0.775) * u, 0.232 + (o - 0.02) + (r1 - 0.232) * u) for u in (0.2, 0.6, 1.0)]); ms.append(m); k += 1
            if k % 5 == 0: ms.append(elastique(Q[8], Q[9] - Q[7], 0.0195, 0.0085))
    for s in (1, -1):
        for i in range(8):                                                        # du milieu vers les cotes
            u = i / 7; psi = np.radians(44 + 100 * u); t = (50 + 116 * u) * s; root = sur(HR * np.array([0.03 * s, np.sin(psi), np.cos(psi)]), 0.014); y = np.interp(u, [0, 0.3, 1], [0.70, 0.60, 0.545]); m, Q = corde([root, T3(t * 0.94, 56, 0.044), T3(t, 18, 0.048), libre(t, 0.77, 0.258), libre(t * 0.985, y, 0.240)], 13); ms.append(m); k += 1
            if k % 4 == 0: ms.append(elastique(Q[10], Q[11] - Q[9], 0.0195, 0.0085))
    for t0, t1, y1 in ((-6, -44, 0.885), (-4, -26, 0.915), (4, 28, 0.915), (6, 46, 0.885)): ph = np.degrees(np.arcsin((y1 - HC[1]) / HR[1])); m, Q = corde([T3(t0, 80, 0.014), T3(t1 * 0.7, 56, 0.036), T3(t1, ph, 0.030)], 9, 0.0175); ms.append(m)
    return ms


def etoile_au_bout(P, r=0.020):
    from avatar import star_mesh
    m = star_mesh(r, r * 0.5, r * 0.55); m.mat = "accent"; m.c[:, :3] = 1.0; m.transform(T(*P) @ Ry(jit(40)) @ Rz(jit(20))); return m


def comete_f():
    """Traine de comete : de tres longues ondes, et quatre grandes meches qui flottent derriere, une etoile au bout."""
    on = lambda t, y1, r0, r1, a: [libre(t + 2.6 * np.sin(u * 4 * PI + t), 0.775 + (y1 - 0.775) * u, r0 + (r1 - r0) * u + a * np.sin(u * 4 * PI)) for u in np.linspace(0.12, 1, 7)]
    ms = [crane(trou=False)]; ms += rideau(92, 146, 5, 30, 0.330, 0.214, 0.216, 0.052, LARGE, 0.03, onde=0.020, rang=19, ep=0.42, tours=2.0) + rideau(214, 268, 5, 30, 0.330, 0.214, 0.216, 0.052, LARGE, 0.03, onde=0.020, rang=19, ep=0.42, tours=2.0)
    ms += sombre(rideau(140, 220, 6, 30, 0.640, 0.214, 0.170, 0.050, LARGE, 0.012, onde=0.010, rang=12, ep=0.40), 0.6)                          # au milieu, plus court : on voit le sac a dos
    for s in (1, -1): ms += raie(s, 9, lambda t: on(t, 0.400 + jit(0.03), 0.252, 0.226, 0.020), 0.02, 0.050, LARGE, 0.44, 20, 0.042, 48, 152, 58, 176)
    A = np.array([0.0, 1.000, -0.170])
    for k, (dx, L, y, w) in enumerate(((-0.060, 0.40, 0.05, 0.044), (0.010, 0.52, 0.02, 0.052), (0.075, 0.44, -0.04, 0.046), (0.125, 0.33, -0.10, 0.038))):
        o = A + [dx * 0.5, 0, 0]; P = [o, o + [0.045 + dx * 0.4, 0.075, -0.045], o + [0.16 + dx * 0.4, 0.065 + y * 0.4, -0.105], o + [L * 0.72, y, -0.150], o + [L, y - 0.055, -0.130]]; ms.append(meche(P, w, 0.50, LARGE, 14, 24)); ms.append(etoile_au_bout(np.array(P[-1]) + [0.012, -0.004, 0], 0.024 - 0.002 * k))
    ms.append(elastique(A + [0.020, 0.030, -0.018], [1, 0.7, -0.4], 0.040, 0.0125))
    return ms + sombre(frange([(8, -50, 0.862, 0.038), (8, -34, 0.892, 0.040), (8, -17, 0.914, 0.038), (4, 50, 0.862, 0.038), (4, 34, 0.892, 0.040), (4, 17, 0.914, 0.038)], 80, (0.016, 0.042, 0.034)), 0.45)


def sombre(ms, k):
    """Des meches qui restent de la couleur des cheveux : seule la traine s'eclaire."""
    for m in ms: m.c[:, 0] = k + (1 - k) * m.c[:, 0]
    return ms


def comete_h():
    """Sillage de comete : du front a la nuque, tout file vers l'arriere et s'effile loin derriere la tete."""
    ms = [crane(0.0080, 0.955, 0.684)]; q = (0.0095, 0.0165, 0.0115); ms += sombre(couche(100, 260, 13, -12, -50, 0.027, q, LARGE, 0.26, 2, 1, rang=6), 0.66); ms += sombre(couche(96, 264, 13, 18, -20, 0.028, q, LARGE, 0.28, 2, 1, rang=6, dec=0.5), 0.66)
    # les cotes : de la tempe, au-dessus de l'oreille, puis loin derriere
    for s in (1, -1):
        for k, (t0, p0, p1, L, dy) in enumerate(((58, 20, 16, 0.120, -0.010), (62, 34, 26, 0.155, 0.012), (60, 48, 38, 0.185, 0.034), (72, 10, 6, 0.090, -0.040))):
            e = T3(146 * s, p1 * 0.9, 0.040); d = np.array([-0.10 * s, 0.10, -1.0]); d /= np.linalg.norm(d); ms.append(meche([T3(t0 * s, p0, 0.010), T3(94 * s, p1 + 3, 0.030), T3(122 * s, p1, 0.038), e, e + d * L * 0.55 + [0, dy * 0.4, 0], e + d * L + [0, dy, 0]], 0.036, 0.46, LARGE, 14, 8 * s))
    # le dessus : de longues meches, du front jusque derriere, en deux couches
    for couche_, (n, w, o, L, y) in enumerate(((9, 0.040, 0.020, 0.150, 0.020), (8, 0.042, 0.040, 0.225, 0.060), (5, 0.040, 0.058, 0.285, 0.105))):
        for j in range(n):
            x = (j - (n - 1) / 2) / ((n - 1) / 2) * (0.86 - 0.20 * couche_); f0 = np.radians(46 + 6 * couche_ + jit(3)); P = []
            for f, h in ((f0, 0.010), (np.radians(74), o + 0.012), (np.radians(104), o + 0.020), (np.radians(132), o + 0.014)): c = np.sqrt(max(0.04, 1 - x * x * 0.86)); P.append(sur(HR * np.array([x, np.sin(f) * c, np.cos(f) * c]), h))
            e = P[-1]; k = 1 - 0.45 * abs(x); P += [e + [x * 0.012, 0.004 + y * 0.35, -L * 0.50 * k], e + [-x * 0.030 + jit(0.012), y * k + jit(0.012), -L * k]]; ms.append(meche(P, w, 0.48, LARGE, 16, jit(10)))
    for t0, t1, y1, w in ((14, 40, 0.880, 0.030), (10, 22, 0.905, 0.028)): ms += sombre(frange([(t0, t1, y1, w)], 72, (0.014, 0.040, 0.040)), 0.5)
    for c, r in (((0.045, 1.075, -0.435), 0.022), ((-0.085, 1.010, -0.395), 0.017), ((0.115, 0.985, -0.370), 0.015)): ms.append(etoile_au_bout(np.array(c), r))
    return ms


COUPES = {"court": court, "carre": carre, "queue": queue, "chignons": chignons, "long": long_, "boucles": boucles, "tresses": tresses, "nuage": nuage, "epis": epis, "ras": ras, "crete": crete, "palmier": palmier, "lion": lion, "couettes": couettes,
          "garconne": garconne, "vagues": vagues, "demi_queue": demi_queue, "couronne": couronne, "nattes": nattes, "afro": afro, "vent": vent, "plongeant": plongeant, "natte": natte, "anglaises": anglaises, "chignon_haut": chignon_haut, "degrade": degrade, "cordes": cordes, "comete_f": comete_f, "comete_h": comete_h}
MOELLEUX = ("boucles", "nuage", "afro")


def main(only=()):
    global R
    path = os.path.join(ROOT, "assets/models/coiffures.glb"); parts = {}
    for name, fn in COUPES.items():
        if only and name not in only: continue
        R = np.random.default_rng(abs(hash_(name)) % 9973); ms = join(fn()); hair = [m for m in ms if m.mat == "hair"]; vertex_ao(ms, 22, 0.075, 0.62 if name in MOELLEUX else 0.90)
        for m in ms: m.translate(0, -0.625, 0)
        parts["hair_" + name] = ms
    r = save_static(path if not only else "/tmp/coiffures_essai.glb", parts); print({k[5:]: int(v) for k, v in r.items()}, "total", int(sum(r.values())))


def hash_(s): return sum((i + 1) * ord(c) * 31 for i, c in enumerate(s))


if __name__ == "__main__":
    main(tuple(sys.argv[1:]))
