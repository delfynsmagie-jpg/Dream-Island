"""Creuser : la terre grattee ou quelque chose dort, puis le bord du vrai trou et la terre que l'on en a sortie.

Le fond du trou n'est pas un modele : c'est shaders/trou.gdshader qui calcule sa profondeur sur un simple disque.
COLOR = teinte de la terre, alpha = occlusion ; UV2.x = 1 pour un brin d'herbe ; UV2.y = 0 au milieu, 1 au bord :
la matiere y dechire la terre pour qu'elle se perde dans l'herbe, au lieu de finir par un trait net.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "creuse.glb")
R_ = np.random.default_rng(41)
SOIL = hexc("#A9805C")
DARK = hexc("#6E4C38")
PI = np.pi


def wave(a, seed, amp):
    """Contour irregulier mais ferme : quelques ondes tirees au hasard."""
    r = np.random.default_rng(seed); return sum(amp / k * np.sin(k * a + r.uniform(0, 6.3)) for k in (2, 3, 5, 7))


def polar(rings, height, seed, na=30, contour=0.0, fade=1.0):
    """Surface en couronne : rayons, hauteur(r, angle), contour qui ondule. fade : rayon ou la terre commence a se perdre."""
    V, C, E, F = [], [], [], []
    for r in rings:
        for k in range(na):
            a = k * 2 * PI / na; q = r * (1 + wave(a, seed, contour) * min(1.0, r / rings[-1] * 1.2)); V.append((q * np.cos(a), height(r, a) + R_.normal(0, 0.0035), q * np.sin(a))); t = np.clip(R_.normal(0.35, 0.18), 0, 1); C.append(mix_(SOIL, DARK, t)); E.append(np.clip((r - fade) / max(rings[-1] - fade, 1e-6), 0, 1))
    for i in range(len(rings) - 1):
        for k in range(na):
            a, b, c, d = i * na + k, i * na + (k + 1) % na, (i + 1) * na + k, (i + 1) * na + (k + 1) % na; F += [(a, b, c), (b, d, c)]
    m = Mesh(np.array(V), np.array(F)); m.c[:, :3] = np.array(C); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.recompute_normals()
    m.uv2 = np.stack([np.zeros(len(V)), np.array(E)], 1).astype(np.float32); return m


def mix_(a, b, t):
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def clod(x, y, z, s, k):
    """Petite boule de terre bosselee."""
    m = ellipsoid((s * R_.uniform(0.85, 1.2), s * R_.uniform(0.65, 0.95), s * R_.uniform(0.85, 1.2)), (0, 0, 0), 9, 6, color=mix_(SOIL, DARK, np.clip(R_.normal(0.3, 0.2), 0, 1)))
    n = m.v / (np.linalg.norm(m.v, axis=1, keepdims=True) + 1e-9); f = R_.uniform(0, 6.3, 3); m.v = (m.v * (1 + 0.14 * np.sin(n[:, :1] * 4 + f[0]) * np.sin(n[:, 1:2] * 5 + f[1]) + 0.10 * np.sin(n[:, 2:3] * 7 + f[2]))).astype(np.float32); m.recompute_normals()
    return m.transform(T(x, y, z) @ Ry(R_.uniform(0, 360)))


def blade(x, z, h, a):
    """Brin d'herbe couche par la pelle : une lame pliee, eclairee comme le sol."""
    d = np.array([np.cos(a), np.sin(a)]); n = np.array([-d[1], d[0]]); w = 0.017
    P = [(0.0, -0.02, w), (0.22 * h, h * 0.62, w * 0.85), (0.70 * h, h * 0.95, w * 0.45), (1.15 * h, h * 0.86, 0.0)]; V, C, F = [], [], []
    for i, (o, y, q) in enumerate(P):
        for sd in (-1, 1): V.append((x + d[0] * o + n[0] * q * sd, y, z + d[1] * o + n[1] * q * sd)); C.append(mix_(hexc("#5F9A4C"), hexc("#A8D26A"), i / 3))
    for i in range(3): a_ = 2 * i; F += [(a_, a_ + 1, a_ + 2), (a_ + 1, a_ + 3, a_ + 2), (a_, a_ + 2, a_ + 1), (a_ + 1, a_ + 2, a_ + 3)]
    m = Mesh(np.array(V), np.array(F)); m.c[:, :3] = np.array(C); m.n = np.tile(np.array([[0, 1, 0]], np.float32), (len(V), 1)); return m


def tuft(x, z, h, a):
    """Petite touffe de trois brins."""
    return merge([blade(x + R_.uniform(-0.02, 0.02), z + R_.uniform(-0.02, 0.02), h * R_.uniform(0.7, 1.1), a + q) for q in (-0.7, 0.1, 0.8)])


def done(ms, green=()):
    for m in ms:
        if m.uv2 is None: m.uv2 = np.zeros((len(m.v), 2), np.float32)
    earth = merge(list(ms), "objet"); vertex_ao([earth], 24, 0.25, 0.8, ground=None)
    for m in green: m.uv2 = np.tile(np.array([[1.0, 0.0]], np.float32), (len(m.v), 1)); m.c[:, 3] = 1.0
    return merge([earth] + list(green), "objet")


def motte():
    """La ou creuser : la terre a ete grattee, un petit trou s'ouvre au milieu d'un anneau de mottes."""
    def h(r, a):
        if r < 0.135: return -0.085 + 0.125 * np.clip((r - 0.095) / 0.04, 0, 1)
        k = np.clip((r - 0.135) / 0.33, 0, 1); w = 1 + 0.42 * np.sin(2 * a + 1.1) + 0.22 * np.sin(5 * a)
        return 0.008 + (0.032 + 0.046 * w * np.sin(PI * min(1.0, 0.12 + 0.88 * k ** 0.70))) * (1 - k) ** 0.8
    ms = [polar([0.095, 0.115, 0.135, 0.155, 0.185, 0.22, 0.26, 0.31, 0.36, 0.41, 0.46, 0.50], h, 3, 34, 0.13, 0.27)]
    for i in range(30):
        a = R_.uniform(0, 2 * PI); r = R_.uniform(0.165, 0.50); s = R_.uniform(0.014, 0.046) * (1.0 if r < 0.42 else 0.7)
        ms.append(clod(r * np.cos(a), max(0.0, h(min(r, 0.40), a)) + s * 0.25, r * np.sin(a), s, i))
    g = [tuft(np.cos(a) * q, np.sin(a) * q, R_.uniform(0.07, 0.12), a + R_.uniform(-0.7, 0.7)) for a, q in zip(np.sort(R_.uniform(0, 2 * PI, 11)), R_.uniform(0.40, 0.50, 11))]
    return done(ms, g)


def bord():
    """Autour du trou : un bourrelet qui plonge dedans, et le petit tas que la pelle a pose a cote."""
    def h(r, a):
        w = 0.030 + 0.034 * (1 + np.sin(a + 0.5)) / 2 + 0.012 * np.sin(5 * a) + 0.008 * np.sin(8 * a + 2)
        if r < 0.33: return -0.10 + (0.10 + w * 0.80) * (r - 0.29) / 0.04
        k = np.clip((r - 0.33) / 0.24, 0, 1); return 0.008 + w * np.sin(PI * (0.30 + 0.70 * k)) * (1 - k * 0.5)
    ms = [polar([0.29, 0.315, 0.335, 0.365, 0.40, 0.44, 0.485, 0.53, 0.58, 0.62], h, 8, 40, 0.10, 0.37)]
    c = np.array([0.66, 0.10]); th = lambda r, a: 0.008 + 0.195 * max(0.0, 1 - (r / 0.30) ** 1.4) * (1 + 0.14 * np.sin(3 * a))
    tas = polar([0.004, 0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35], th, 5, 26, 0.16, 0.22); ms.append(tas.translate(c[0], 0, c[1]))
    for i in range(22): a = R_.uniform(0, 2 * PI); r = R_.uniform(0.35, 0.62); s = R_.uniform(0.013, 0.036); ms.append(clod(r * np.cos(a), 0.02 + s * 0.3, r * np.sin(a), s, i))
    for i in range(20): a = R_.uniform(0, 2 * PI); r = 0.29 * np.sqrt(R_.uniform(0, 1.3)); s = R_.uniform(0.018, 0.045); ms.append(clod(c[0] + r * np.cos(a), max(0.0, th(min(r, 0.26), a)) + s * 0.25, c[1] + r * np.sin(a), s, i))
    g = [tuft(np.cos(a) * q, np.sin(a) * q, R_.uniform(0.07, 0.12), a + R_.uniform(-0.7, 0.7)) for a, q in zip(np.sort(R_.uniform(0.7, 5.6, 9)), R_.uniform(0.46, 0.58, 9))]
    return done(ms, g)


if __name__ == "__main__":
    print("creuse", save_static(OUT, {"motte": motte(), "bord": bord()}))
