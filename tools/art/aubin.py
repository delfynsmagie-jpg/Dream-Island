"""Genere Aubin, renard reveur : premier habitant d'Island Crossing.

Signature des habitants : chacun porte un morceau de ciel dans son pelage. Celui d'Aubin est l'aube,
visible sur sa queue (degrade peche -> rose -> lavande, etoiles qui scintillent la nuit).
"""
import os
import sys

import cairocffi as cairo
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from anims import build_animations  # noqa: E402
import avatar as av  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "assets")
FUR, CREAM, DARK, PINK = hexc("#F0935A"), hexc("#FFF0DA"), hexc("#6B4152"), hexc("#F4A7B9")
FACE_SIZE = 0.62
Y0 = 0.625

TAIL = np.array([(0, 0.355, -0.075), (0.0, 0.315, -0.205), (0.030, 0.420, -0.345), (0.030, 0.620, -0.395), (-0.030, 0.800, -0.325)])
bones = av.humanoid_bones()
bones = [b if b[0] != "Head" else ("Head", "Neck", (0, 0.612, 0)) for b in bones]
bones += [("Tail1", "Hips", (0, 0.352, -0.080)), ("Tail2", "Tail1", (0.006, 0.330, -0.225)), ("Tail3", "Tail2", (0.032, 0.455, -0.360)), ("Tail4", "Tail3", (0.026, 0.640, -0.392)),
          ("LeftEar", "Head", (0.118, 0.972, -0.020)), ("RightEar", "Head", (-0.118, 0.972, -0.020))]
RIG = Rig(bones)
HEAD_SHIFT = np.array([0, 0.612 - 0.625, 0])


def head_fn(p):
    d = sd_ellipsoid(p, (0, 0.850, 0.000), (0.214, 0.190, 0.194))
    for s in (1, -1):
        d = smin(d, sd_ellipsoid(p, (0.118 * s, 0.775, 0.040), (0.108, 0.086, 0.105)), 0.07)
        d = smin(d, sd_tube(p, [(0.165 * s, 0.795, 0.010), (0.232 * s, 0.770, -0.004), (0.292 * s, 0.735, -0.030)], [0.068, 0.046, 0.006], 6), 0.028)
        d = smin(d, sd_tube(p, [(0.165 * s, 0.835, -0.015), (0.226 * s, 0.825, -0.030), (0.276 * s, 0.808, -0.055)], [0.062, 0.040, 0.006], 6), 0.018)
        d = smin(d, sd_tube(p, [(0.150 * s, 0.745, 0.015), (0.200 * s, 0.712, 0.004), (0.246 * s, 0.668, -0.016)], [0.060, 0.038, 0.006], 6), 0.018)
    d = smin(d, sd_ellipsoid(p, (0, 0.764, 0.176), (0.080, 0.056, 0.080)), 0.055)
    # epi sur le front
    for a, b, c, r in (((0.0, 1.015, 0.045), (0.012, 1.070, 0.050), (0.052, 1.100, 0.070), 0.036), ((-0.02, 1.015, 0.020), (-0.030, 1.068, 0.012), (-0.010, 1.115, 0.012), 0.034), ((-0.02, 1.01, 0.05), (-0.055, 1.050, 0.058), (-0.082, 1.062, 0.082), 0.030)):
        d = smin(d, sd_tube(p, [a, b, c], [r, r * 0.75, 0.004], 7), 0.018)
    return d


def head():
    m = sdf_mesh(head_fn, (-0.31, 0.62, -0.21), (0.31, 1.14, 0.27), 0.0085, 3000, "face", FUR, ao=0.05)
    m.uv = np.stack([m.v[:, 0] / FACE_SIZE + 0.5, 1.0 - (m.v[:, 1] - Y0) / FACE_SIZE], 1).astype(F32)
    front = smoothstep(-0.030, 0.035, m.v[:, 2] + 0.10 * np.abs(m.v[:, 0]))
    m.uv2 = np.stack([front, np.zeros_like(front)], 1)
    nose = ellipsoid((0.0235, 0.0165, 0.0165), (0, 0.797, 0.2535), 14, 9, "soft", DARK * 0.62)
    nose.uv[:] = (-1, 1); nose.c[:, 3] = 1; nose.uv2 = np.zeros((len(nose.v), 2), F32)
    return [m, nose]


def ear(s):
    base, tip = np.array([0.118 * s, 0.985, -0.020]), np.array([0.182 * s, 1.205, -0.034])
    ax = (tip - base) / np.linalg.norm(tip - base)
    side = np.cross(ax, [0, 0, 1.0]); side /= np.linalg.norm(side)
    R = np.stack([side, ax, np.array([0, 0, 1.0])], 1)

    def fn(p):
        q = (p - av._pp(base)) @ R.astype(F32)
        q2 = q * av._pp((1, 1, 1.9))
        d = sd_tube(q2, [(0, -0.03, 0), (0, 0.075, 0), (0, 0.228, 0)], [0.074, 0.078, 0.014], 9) / 1.9
        inner = sd_tube(q * av._pp((1, 1, 1.4)) - av._pp((0, 0, 0.056)), [(0, -0.02, 0), (0, 0.07, 0), (0, 0.175, 0)], [0.048, 0.050, 0.008], 9) / 1.4
        return smax(d, -inner, 0.010)

    m = sdf_mesh(fn, np.minimum(base, tip) - 0.09, np.maximum(base, tip) + 0.09, 0.0065, 900, "soft", PINK, ao=0.03)
    q = (m.v - base) @ R
    inner = np.minimum(np.minimum((m.n[:, 2] - 0.45) * 2, (0.044 - np.abs(q[:, 0])) * 40), (0.150 - q[:, 1]) * 20)
    m.uv = np.stack([(q[:, 1] - 0.150) * 14 + 0.18 * np.cos(q[:, 0] * 160), inner], 1).astype(F32)
    return m


def body():
    def fn(p):
        q = p * av._pp((1, 1, 1 / 0.88))
        d = sd_capsule(q, (0, 0.355, 0), (0, 0.520, 0), 0.104, 0.080) * 0.88
        d = smin(d, sd_capsule(p, (0, 0.53, 0), (0, 0.66, 0.0), 0.056, 0.056), 0.03)
        for s in (1, -1):
            f = (lambda x: x) if s > 0 else av.mx
            a = av.arm(p, s, 0.0385, 0.0355, 0.0325)
            hc = f(av.WR + av.ARM * 0.032 + np.array([0, 0, 0.002]))
            qh = (p - av._pp(hc)) @ np.asarray([[av.ARM[0] * s, -av.ARM[1] * s, 0], [av.ARM[1], av.ARM[0], 0], [0, 0, 1]], F32)
            hand = smin(sd_ellipsoid(qh, (0, 0, 0), (0.041, 0.031, 0.036)), sd_capsule(p, f(av.WR + av.ARM * 0.016 + np.array([-0.006, 0, 0.022])), f(av.WR + av.ARM * 0.042 + np.array([-0.008, 0.004, 0.038])), 0.0145, 0.013), 0.012)
            d = np.minimum(d, smin(a, hand, 0.014)) if False else smin(d, smin(a, hand, 0.014), 0.012)
            l = sd_capsule(p, f(av.HIP), f(av.KN), 0.058, 0.045)
            l = smin(l, sd_capsule(p, f(av.KN), f(av.AN), 0.045, 0.040), 0.014)
            l = smin(l, sd_ellipsoid(p, f(np.array([0.064, 0.031, 0.024])), (0.043, 0.031, 0.064)), 0.022)
            l = smax(l, F32(0.002) - p[:, 1], 0.006)
            d = smin(d, l, 0.014)
        return smax(d, -sd_box(p, (0, 0.12, 0), (0.004, 0.13, 0.2), 0), 0.010)

    m = sdf_mesh(fn, (-0.31, 0.0, -0.11), (0.31, 0.68, 0.11), 0.0068, 3400, "soft", CREAM, ao=0.05)
    v, n = m.v, m.n
    belly = np.minimum(np.minimum((n[:, 2] - 0.42) * 2.2, (0.062 - np.abs(v[:, 0])) * 30), (v[:, 1] - 0.292) * 25)
    t = np.maximum((v - av.SH) @ av.ARM, (v - av.mx(av.SH)) @ av.mx(av.ARM))
    ang = np.arctan2(np.abs(v[:, 0]) - 0.06, v[:, 2])
    leg = (0.116 - v[:, 1]) * 22 + 0.22 * np.cos(ang * 6)
    armv = np.where(np.abs(v[:, 0]) > 0.13, (t - 0.158) * 22 + 0.20 * np.cos(np.arctan2(v[:, 2], v[:, 1] - 0.45) * 9), -9)
    m.uv = np.stack([np.where(v[:, 1] < 0.24, leg, armv), belly], 1).astype(F32)
    segs = {**av.SEG_ALL, "Neck": ((0, 0.585, 0), (0, 0.62, 0), 0.05), "Head": ((0, 0.65, 0), (0, 0.70, 0), 0.05)}
    return skin(m, RIG, segs, 4.5)


def tail():
    pts, rr = TAIL, [0.036, 0.082, 0.128, 0.118, 0.012]

    def fn(p):
        d = sd_tube(p, pts, rr, 22, 0.0)
        # quelques meches qui decollent, pour une silhouette touffue
        for a, b, c, r in (((0.07, 0.50, -0.42), (0.10, 0.57, -0.46), (0.128, 0.655, -0.47), 0.060), ((-0.03, 0.46, -0.42), (-0.075, 0.53, -0.455), (-0.105, 0.605, -0.47), 0.058),
                           ((0.05, 0.62, -0.46), (0.045, 0.70, -0.485), (0.020, 0.775, -0.470), 0.060), ((0.075, 0.66, -0.36), (0.085, 0.745, -0.345), (0.060, 0.825, -0.315), 0.055)):
            d = smin(d, sd_tube(p, [a, b, c], [r, r * 0.8, 0.005], 7), 0.024)
        return d
    m = sdf_mesh(fn, (-0.18, 0.22, -0.56), (0.21, 0.86, -0.02), 0.0095, 2000, "sky_fur", (1, 1, 1), ao=0.05)
    C = bezier(pts, 60)
    D = np.linalg.norm(m.v[:, None] - C[None], axis=2)
    t = D.argmin(1) / 59.0
    m.uv = np.stack([np.arctan2(m.v[:, 0] - C[D.argmin(1), 0], m.v[:, 2] - C[D.argmin(1), 2]) / (2 * np.pi), t], 1).astype(F32)
    P = {n: RIG.pos[RIG.idx[n]] for n in ("Tail1", "Tail2", "Tail3", "Tail4")}
    segs = {"Hips": ((0, 0.355, 0.0), (0, 0.355, -0.05), 0.05), "Tail1": (P["Tail1"], P["Tail2"], 0.07), "Tail2": (P["Tail2"], P["Tail3"], 0.08), "Tail3": (P["Tail3"], P["Tail4"], 0.08), "Tail4": (P["Tail4"], TAIL[-1], 0.08)}
    return skin(m, RIG, segs, 4.0)


def poncho():
    """Petite cape tricotee bleu canard, echarpe moutarde et broche etoile."""
    def fn(p):
        an = np.arctan2(p[:, 0], p[:, 2] / 0.94)
        rad = np.sqrt(p[:, 0] ** 2 + (p[:, 2] / 0.94) ** 2)
        t = np.clip((0.590 - p[:, 1]) / 0.205, 0, 1)
        dip = 0.030 * np.cos(an) ** 2 + 0.010 * np.cos(an * 6)
        R = 0.062 + 0.150 * t ** 0.42 + 0.004 * t * np.cos(an * 12)
        outer = (rad - R) * 0.72
        inner = (rad - (R - 0.013)) * 0.72
        d = np.maximum(outer, -inner)
        d = np.maximum(d, np.maximum(p[:, 1] - F32(0.594), F32(0.415) - dip - p[:, 1]))
        return d.astype(F32)

    def fringe(v, n):
        return np.tile((0, 0, 0), (len(v), 1))
    m = sdf_mesh(fn, (-0.23, 0.36, -0.22), (0.23, 0.61, 0.22), 0.0062, 1700, "cloth", fringe, project=2, ao=0.05)
    an = np.arctan2(m.v[:, 0], m.v[:, 2])
    m.uv = np.stack([an * 0.12, m.v[:, 1]], 1)
    # bord contraste
    an = np.linspace(0, 2 * np.pi, 49)
    y = 0.415 - 0.030 * np.cos(an) ** 2 - 0.010 * np.cos(an * 6)
    t = np.clip((0.590 - y) / 0.205, 0, 1); R = 0.062 + 0.150 * t ** 0.42 + 0.004 * t * np.cos(an * 12) - 0.006
    rim = sweep(np.stack([np.sin(an) * R, y, np.cos(an) * R * 0.94], 1), 0.0095, 6, "cloth", (1, 0, 0), caps=False)
    sc = sweep(np.stack([np.sin(an[::3]) * 0.082, 0.598 + 0.005 * np.sin(an[::3] * 3), np.cos(an[::3]) * 0.080 + 0.002], 1), 1.0, 8, "cloth", (0, 1, 0), caps=False,
               section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.024, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.031], 1))
    st = av.star_mesh(0.030, 0.0155, 0.018, color=(0, 0, 1)); st.transform(T(0, 0.565, 0.118) @ Rx(-20))
    segs = {"Chest": ((0, 0.46, 0), (0, 0.56, 0), 0.085), "Neck": ((0, 0.60, 0), (0, 0.62, 0), 0.05),
            "LeftUpperArm": (av.SH + av.ARM * 0.03, av.EL, 0.030), "RightUpperArm": (av.mx(av.SH + av.ARM * 0.03), av.mx(av.EL), 0.030), "Spine": av.SEG_TORSO["Spine"]}
    return [skin(q, RIG, segs, 3.0) for q in (m, rim, sc, st)]


def face_texture():
    """Masque creme du museau et des joues, projete de face."""
    N = 512; s = cairo.ImageSurface(cairo.FORMAT_RGB24, N, N); c = cairo.Context(s)
    k = N / FACE_SIZE
    X = lambda x: (x / FACE_SIZE + 0.5) * N
    Y = lambda y: (1 - (y - Y0) / FACE_SIZE) * N
    c.set_source_rgb(*map(float, FUR)); c.paint()
    # joues et museau
    c.set_source_rgb(*map(float, CREAM))
    c.move_to(X(0), Y(0.822))
    for sg in (1, -1):
        c.move_to(X(0), Y(0.826))
        c.curve_to(X(0.030 * sg), Y(0.824), X(0.040 * sg), Y(0.790), X(0.066 * sg), Y(0.784))
        c.curve_to(X(0.120 * sg), Y(0.772), X(0.165 * sg), Y(0.800), X(0.235 * sg), Y(0.792))
        c.line_to(X(0.31 * sg), Y(0.74)); c.line_to(X(0.31 * sg), Y(0.62)); c.line_to(X(0), Y(0.62)); c.close_path(); c.fill()
    # taches claires au-dessus des yeux
    for sg in (1, -1):
        c.save(); c.translate(X(0.088 * sg), Y(0.948)); c.rotate(-0.25 * sg); c.scale(1.35, 1); c.arc(0, 0, 0.0165 * k, 0, 7); c.restore(); c.fill()
    # meche sombre sur le front
    c.set_source_rgba(*[float(x) * 0.80 for x in FUR], 0.55)
    for x, w in ((0, 0.012), (0.034, 0.009), (-0.034, 0.009)):
        c.move_to(X(x - w), Y(1.06)); c.line_to(X(x + w), Y(1.06)); c.line_to(X(x * 0.75), Y(0.985)); c.close_path(); c.fill()
    os.makedirs(os.path.join(ROOT, "textures", "habitants"), exist_ok=True)
    s.write_to_png(os.path.join(ROOT, "textures", "habitants", "aubin_visage.png"))


def main():
    g = GLB(); sk, base = g.skeleton(RIG); st = {}

    def add(name, ms, bone=None, shift=None):
        ms = ms if isinstance(ms, list) else [ms]
        if shift is not None:
            for m in ms: m.translate(*shift)
        if bone:
            for m in ms: skin_rigid(m, RIG, bone)
        ms = av.join(ms); st[name] = int(sum(m.tris() for m in ms)); g.node(name, g.mesh(name, ms), skin=sk)
    add("corps", body())
    add("tete", head(), "Head", HEAD_SHIFT)
    add("oreille_g", ear(1), "LeftEar", HEAD_SHIFT); add("oreille_d", ear(-1), "RightEar", HEAD_SHIFT)
    add("queue", tail())
    add("poncho", poncho())
    build_animations(g, RIG, base, 1.0)
    g.save(os.path.join(ROOT, "models", "aubin.glb"))
    face_texture()
    print(st, "total", sum(st.values()))


if __name__ == "__main__":
    main()
