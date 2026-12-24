"""Les neuf habitants qui rejoignent Aubin. Chacun porte un morceau de ciel dans son pelage et tient un lieu.

Un seul programme, une fiche par animal : tete, oreilles, queue, masque du visage, ciel, tenue, chapeau.
Usage : python tools/art/animaux.py [noms]
"""
import json
import os
import sys

import cairocffi as cairo
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from anims import build_animations  # noqa: E402
import avatar as av  # noqa: E402
import aubin as ab  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
FACE, Y0, SHIFT = 0.62, 0.625, np.array([0, -0.050, 0])      # tete posee plus bas que celle d Aubin : pas de poncho pour cacher le cou
MAIN, TRIM, LIGHT, DARK = (0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1)
P_ = av._pp


def rig_for(tail, ear_at):
    b = [x if x[0] != "Head" else ("Head", "Neck", (0, 0.612, 0)) for x in av.humanoid_bones()]
    b += [("Tail1", "Hips", tuple(tail[0])), ("Tail2", "Tail1", tuple(tail[1])), ("Tail3", "Tail2", tuple(tail[2])), ("Tail4", "Tail3", tuple(tail[3]))]
    b += [("LeftEar", "Head", tuple(ear_at)), ("RightEar", "Head", (-ear_at[0], ear_at[1], ear_at[2]))]
    return Rig(b)


# ----------------------------------------------------------------------------------------- tete
def head_mesh(A):
    r = A.get("r", (0.218, 0.190, 0.194)); ck = A.get("joues3d", (0.112, 0.775, 0.040, 0.104, 0.084, 0.102)); sn = A.get("museau", (0.0, 0.768, 0.170, 0.066, 0.046, 0.056, 0.045))

    def fn(p):
        d = sd_ellipsoid(p, (0, 0.850, 0.0), r)
        for s in (1, -1):
            d = smin(d, sd_ellipsoid(p, (ck[0] * s, ck[1], ck[2]), ck[3:6]), 0.07)
            for a, b, c, q in A.get("meches", []):
                d = smin(d, sd_tube(p, [(a[0] * s, a[1], a[2]), (b[0] * s, b[1], b[2]), (c[0] * s, c[1], c[2])], [q, q * 0.68, 0.005], 6), 0.022)
            for c, q, k in A.get("bosses", []):
                d = smin(d, sd_ellipsoid(p, (c[0] * s, c[1], c[2]), q), k)
        if sn: d = smin(d, sd_ellipsoid(p, sn[0:3], sn[3:6]), sn[6])
        for a, b, c, q in A.get("epi", []): d = smin(d, sd_tube(p, [a, b, c], [q, q * 0.75, 0.004], 7), 0.018)
        return d
    m = sdf_mesh(fn, (-0.32, 0.61, -0.23), (0.32, 1.17, 0.29), 0.0088, 2900, "face", hexc(A["dos"]), ao=0.05)
    m.uv = np.stack([m.v[:, 0] / FACE + 0.5, 1.0 - (m.v[:, 1] - Y0) / FACE], 1).astype(F32)
    f = smoothstep(-0.030, 0.035, m.v[:, 2] + 0.10 * np.abs(m.v[:, 0])); m.uv2 = np.stack([f, np.zeros_like(f)], 1); out = [m]
    n = A.get("nez")
    if n:
        e = ellipsoid(n[3:6], n[0:3], 14, 9, "soft", hexc(A.get("nez_couleur", "#4a3038"))); e.uv[:] = (-1, 1); e.c[:, 3] = 1; e.uv2 = np.zeros((len(e.v), 2), F32); out.append(e)
    if A.get("bec"):
        def bk(p):
            up = sd_ellipsoid(p, (0, 0.803, 0.205), (0.058, 0.026, 0.062)); lo = sd_ellipsoid(p, (0, 0.782, 0.196), (0.046, 0.018, 0.048)); return smin(smax(up, -(p[:, 1] - F32(0.792)), 0.004), smax(lo, p[:, 1] - F32(0.789), 0.004), 0.002)
        b = sdf_mesh(bk, (-0.09, 0.74, 0.12), (0.09, 0.85, 0.29), 0.0055, 420, "soft", hexc(A["bec"])); b.uv = np.tile((-1.0, 1.0), (len(b.v), 1)).astype(F32); b.c[:, 3] = 1; out.append(b)
    return out


def ear_mesh(A, s):
    """Une oreille ; renvoie (maille, est-ce un morceau de ciel)."""
    E = A.get("oreille")
    if not E: return None
    base, tip = np.array(E["base"], float), np.array(E["pointe"], float); base[0] *= s; tip[0] *= s
    if E.get("plie") == s: tip = np.array(E["plie_vers"], float) * [s, 1, 1]
    ax = tip - base; L = np.linalg.norm(ax); ax /= L; side = np.cross(ax, [0, 0, 1.0]); side /= np.linalg.norm(side); fw = np.cross(side, ax); R = np.stack([side, ax, fw], 1); w = E["large"]; fl = E.get("plat", 1.9)
    prof = {"pointue": ([-0.03, L * 0.34, L * 1.02], [w * 0.98, w, 0.012]), "ronde": ([-0.02, L * 0.55, L * 0.80], [w * 0.72, w, w * 0.80]), "longue": ([-0.03, L * 0.55, L], [w * 0.62, w, w * 0.45])}[E["genre"]]
    mid = np.array([0, 0, 0.0]) if E.get("plie") != s else np.array([0, 0, 0])

    def fn(p):
        q = (p - P_(base)) @ R.astype(F32); q2 = q * P_((1, 1, fl)); pts = [(0, y, 0) for y in prof[0]]
        d = sd_tube(q2, pts, prof[1], 9) / fl
        inn = sd_tube(q * P_((1, 1, 1.4)) - P_((0, 0, w * 0.74)), [(0, y * 0.92, 0) for y in prof[0]], [x * 0.64 for x in prof[1]], 9) / 1.4
        return smax(d, -inn, 0.010)
    m = sdf_mesh(fn, np.minimum(base, tip) - max(0.10, w + 0.025), np.maximum(base, tip) + max(0.10, w + 0.025), 0.0068, 850 if E["genre"] != "longue" else 1250, "sky_fur" if E.get("ciel") else "soft", hexc(E.get("dedans", "#F4A7B9")), ao=0.03)
    q = (m.v - base) @ R
    if E.get("ciel"):
        m.uv = np.stack([np.arctan2(q[:, 0], q[:, 2]) / (2 * np.pi), np.clip(q[:, 1] / L, 0, 1)], 1).astype(F32); return m
    inner = np.minimum(np.minimum((m.n @ fw - 0.40) * 2, (w * 0.62 - np.abs(q[:, 0])) * 40), (L * 0.72 - q[:, 1]) * 20)
    m.uv = np.stack([(q[:, 1] - L * E.get("bout", 9.0)) * 14 + 0.18 * np.cos(q[:, 0] * 160), inner], 1).astype(F32); return m


# ----------------------------------------------------------------------------------------- corps
def body_mesh(A, RIG):
    fat = A.get("rond", 1.0); hab = A.get("habille", True); r0, r1, zs = (0.092, 0.080, 0.84) if hab else (0.104 * fat, 0.082 * (0.6 + 0.4 * fat), 0.88); hand_k = A.get("mains", 1.0); foot = A.get("pieds", (0.043, 0.031, 0.064))

    def fn(p):
        q = p * P_((1, 1, 1 / zs)); d = sd_capsule(q, (0, 0.350, 0), (0, 0.520, 0), r0, r1) * zs; d = smin(d, sd_capsule(p, (0, 0.53, 0), (0, 0.66, 0), 0.056, 0.056), 0.03)
        if not hab and fat > 1.05: d = smin(d, sd_ellipsoid(p, (0, 0.385, 0.020), (0.112 * fat, 0.115 * fat, 0.100 * fat)), 0.04)
        for s in (1, -1):
            f = (lambda x: x) if s > 0 else av.mx; a = av.arm(p, s, 0.0385, 0.0355, 0.0325); hc = f(av.WR + av.ARM * 0.032 + np.array([0, 0, 0.002])); B = np.asarray([[av.ARM[0] * s, -av.ARM[1] * s, 0], [av.ARM[1], av.ARM[0], 0], [0, 0, 1]], F32); qh = (p - P_(hc)) @ B
            if A.get("ailes"):
                hand = sd_ellipsoid(qh, (0.004, 0, 0), (0.062, 0.020, 0.046)); a = smin(a, sd_ellipsoid((p - P_(f(av.EL))) @ B, (0.02, 0, 0), (0.105, 0.024, 0.052)), 0.02)
            else: hand = smin(sd_ellipsoid(qh, (0, 0, 0), (0.041 * hand_k, 0.031 * hand_k, 0.036 * hand_k)), sd_capsule(p, f(av.WR + av.ARM * 0.016 + np.array([-0.006, 0, 0.022])), f(av.WR + av.ARM * 0.042 + np.array([-0.008, 0.004, 0.038])), 0.0145, 0.013), 0.012)
            d = smin(d, smin(a, hand, 0.014), 0.012); l = sd_capsule(p, f(av.HIP), f(av.KN), 0.058, 0.045); l = smin(l, sd_capsule(p, f(av.KN), f(av.AN), 0.045, 0.040), 0.014); l = smin(l, sd_ellipsoid(p, f(np.array([0.064, 0.031, 0.024])), foot), 0.022); d = smin(d, smax(l, F32(0.002) - p[:, 1], 0.006), 0.014)
        return smax(d, -sd_box(p, (0, 0.12, 0), (0.004, 0.13, 0.2), 0), 0.010)
    m = sdf_mesh(fn, (-0.33, 0.0, -0.17), (0.33, 0.68, 0.19), 0.0072, 2900, "soft", hexc(A["creme"]), ao=0.05); v, n = m.v, m.n; bw = A.get("ventre", 0.062)
    belly = np.minimum(np.minimum((n[:, 2] - 0.42) * 2.2, (bw - np.abs(v[:, 0])) * 30), (v[:, 1] - A.get("ventre_bas", 0.292)) * 25); t = np.maximum((v - av.SH) @ av.ARM, (v - av.mx(av.SH)) @ av.mx(av.ARM)); ang = np.arctan2(np.abs(v[:, 0]) - 0.06, v[:, 2]); ly, at = A.get("chaussettes", 0.116), A.get("gants", 0.158)
    leg = (ly - v[:, 1]) * 22 + 0.22 * np.cos(ang * 6) * (1 if ly > 0.08 else 0.2); armv = np.where(np.abs(v[:, 0]) > 0.13, (t - at) * 22 + 0.20 * np.cos(np.arctan2(v[:, 2], v[:, 1] - 0.45) * 9), -9); m.uv = np.stack([np.where(v[:, 1] < 0.24, leg, armv), belly], 1).astype(F32)
    segs = {**av.SEG_ALL, "Neck": ((0, 0.585, 0), (0, 0.62, 0), 0.05), "Head": ((0, 0.65, 0), (0, 0.70, 0), 0.05)}; return skin(m, RIG, segs, 4.5)


def sky_uv(m, t, ang): m.uv = np.stack([ang / (2 * np.pi), np.clip(t, 0, 1)], 1).astype(F32); m.mat = "sky_fur"; m.c[:, :3] = 1.0; return m


def tail_mesh(A, RIG):
    Q = A.get("queue")
    if not Q: return None
    pts, rr = np.array(Q["pts"], float), Q["r"]

    def fn(p):
        d = sd_tube(p, pts, rr, 20, 0.0)
        for a, b, c, r in Q.get("meches", []): d = smin(d, sd_tube(p, [a, b, c], [r, r * 0.8, 0.005], 7), 0.024)
        return d
    lo, hi = pts.min(0) - max(rr) - 0.07, pts.max(0) + max(rr) + 0.07; m = sdf_mesh(fn, lo, hi, 0.0098, Q.get("tris", 1700), "sky_fur", (1, 1, 1), ao=0.05); C = bezier(pts, 60); k = np.linalg.norm(m.v[:, None] - C[None], axis=2).argmin(1); sky_uv(m, k / 59.0, np.arctan2(m.v[:, 0] - C[k, 0], m.v[:, 2] - C[k, 2])); P = [RIG.pos[RIG.idx["Tail%d" % i]] for i in (1, 2, 3, 4)]; segs = {"Hips": ((0, 0.355, 0), (0, 0.355, -0.05), 0.05)}
    for i in range(4): segs["Tail%d" % (i + 1)] = (P[i], P[i + 1] if i < 3 else pts[-1], 0.08)
    return skin(m, RIG, segs, 4.0)


def pompon(A, RIG):
    c, r = np.array([0, 0.372, -0.112]), A["pompon"]; rng = np.random.default_rng(3); D = rng.normal(size=(16, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
    m = sdf_mesh(lambda p: np.minimum.reduce([smin(sd_sphere(p, tuple(c), r), sd_sphere(p, tuple(c + q * r * 0.62), r * 0.50), 0.02) for q in D[:7]]), c - r * 1.6, c + r * 1.6, 0.008, 520, "sky_fur", (1, 1, 1), ao=0.03); q = m.v - c; sky_uv(m, np.linalg.norm(q[:, :2], axis=1) / r * 0.5 + 0.35, np.arctan2(q[:, 0], q[:, 1])); return skin_rigid_(m, RIG, "Hips")


def skin_rigid_(m, RIG, bone): skin_rigid(m, RIG, bone); return m


def spines(A, RIG):
    """Piquants du herisson : la Voie lactee, du front jusqu'au bas du dos."""
    H, B = [], []; rng = np.random.default_rng(11)
    base = sdf_mesh(lambda p: smax(sd_ellipsoid(p, (0, 0.868, -0.030), (0.236, 0.208, 0.205)), p[:, 2] - F32(0.052) + np.clip(0.95 - p[:, 1], 0, 1) * F32(0.42), 0.02), (-0.27, 0.62, -0.27), (0.27, 1.11, 0.12), 0.012, 800, "sky_fur", (1, 1, 1), ao=0.04); q = base.v - [0, 0.868, -0.03]; sky_uv(base, 0.55 - q[:, 1] * 1.6, np.arctan2(q[:, 0], q[:, 2])); H.append(base)

    def cone(c, d, L, w, t, seg=6):
        d = np.asarray(d, float); d /= np.linalg.norm(d); a = np.linspace(0, 2 * np.pi, seg + 1)[:-1]; u = np.cross(d, [0.3, 1, 0.2]); u /= np.linalg.norm(u); w2 = np.cross(d, u); ring = c + np.outer(np.cos(a) * w, u) + np.outer(np.sin(a) * w, w2); tip = c + d * L; m = Mesh(np.r_[ring, [tip]], [[i, (i + 1) % seg, seg] for i in range(seg)], mat="sky_fur"); nn = np.r_[np.outer(np.cos(a), u) + np.outer(np.sin(a), w2), [d]]; m.n = (nn / np.linalg.norm(nn, axis=1)[:, None]).astype(F32); fn_ = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]]); flip = np.sum(fn_ * (m.v[m.f].mean(1) - c), 1) < 0; m.f[flip] = m.f[flip][:, ::-1]; m.c = np.ones((seg + 1, 4), F32); m.uv = np.tile((rng.uniform(), t), (seg + 1, 1)).astype(F32); m.uv[-1, 1] = min(1.0, t + 0.42); return m
    for i in range(150):                                                    # spirale reguliere sur la calotte
        y = 1 - (i + 0.5) / 150 * 1.62; th = i * 2.39996; rr = np.sqrt(max(0, 1 - y * y)); d = np.array([rr * np.sin(th), y, rr * np.cos(th)])
        if d[2] > 0.10 + 0.55 * max(0, d[1]) - 0.25 * (d[1] < 0.2) or d[1] < -0.70: continue
        c = np.array([0, 0.868, -0.030]) + d * [0.226, 0.198, 0.196]; H.append(cone(c, d * [1, 1, 1] + [0, 0.10, -0.42], 0.092 + 0.02 * rng.uniform(), 0.033, 0.30 + 0.30 * (0.5 - d[1] * 0.5)))
    for k in range(6):
        for j in range(5):
            y = 0.555 - 0.043 * k; an = np.radians(180 + (j - 2) * 27 + (k % 2) * 13); rx = 0.092 + 0.012 * min(k, 3); c = np.array([np.sin(an) * rx, y, np.cos(an) * rx * 0.86]); B.append(cone(c, [np.sin(an), -0.25, np.cos(an)], 0.070, 0.030, 0.45 + 0.07 * k))
    h, b = merge(H), merge(B); skin_rigid(h, RIG, "Head"); h.v = (h.v + SHIFT).astype(F32); skin(b, RIG, av.SEG_TORSO, 4); return [h, b]


def mantle(A, RIG):
    """Manteau de ciel sur le dos : il habille l'arriere du corps et de la tete (pingouin, grenouille)."""
    a0 = np.radians(A["manteau"]); out = []
    # dos
    rows, cols = 16, 25; V, U = [], []; ys = np.linspace(0.590, A.get("manteau_bas", 0.215), rows)
    for i, y in enumerate(ys):
        t = i / (rows - 1); r = np.interp(y, [0.20, 0.30, 0.36, 0.52, 0.60], [0.126, 0.121, 0.116, 0.098, 0.066]) + 0.006; w = a0 * (1.0 - 0.30 * t ** 2.5) if not A.get("manteau_pointe") else a0 * (1 - t ** 3 * 0.75)
        for j in range(cols):
            q = np.pi + (j / (cols - 1) * 2 - 1) * w; e = 1 - abs(j / (cols - 1) * 2 - 1) ** 6; V.append((np.sin(q) * r * (0.985 + 0.015 * e), y - 0.018 * t * np.cos((j / (cols - 1)) * np.pi * 6), np.cos(q) * r * 0.90)); U.append((j / (cols - 1) * 0.8, t))
    m = Mesh(V, grid_faces(rows, cols), uv=np.array(U), mat="sky_fur"); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] = 1; m.c[:, :3] = 1; m = merge([m, b]); skin(m, RIG, {**av.SEG_TORSO, **av.HEM, "Neck": ((0, 0.585, 0), (0, 0.62, 0), 0.05)}, 4); out.append(m)
    # nuque
    if A.get("capuche", True):
        r = A.get("r", (0.218, 0.190, 0.194)); g = 0.010; d = lambda p: np.maximum(smin(sd_ellipsoid(p, (0, 0.850, 0), (r[0] + g, r[1] + g, r[2] + g)), sd_ellipsoid(p, (0, 0.80, -0.02), (r[0] * 0.94, 0.13, r[2] * 0.95)), 0.05), p[:, 2] - F32(A.get("capuche_z", 0.02)) + 0.09 * np.cos(np.clip(p[:, 0] * 9, -3.1, 3.1)).astype(F32) * (p[:, 1] > 0.9))
        h = sdf_mesh(d, (-0.27, 0.62, -0.25), (0.27, 1.12, 0.16), 0.011, 900, "sky_fur", (1, 1, 1), ao=0.04); sky_uv(h, 0.62 - (h.v[:, 1] - 0.72) * 1.5, np.arctan2(h.v[:, 0], h.v[:, 2])); skin_rigid(h, RIG, "Head"); h.v = (h.v + SHIFT).astype(F32); out.append(h)
    return out


def sun_belly(A, RIG):
    """Medaillon de plein soleil sur le ventre de l'ours."""
    rows, cols = 9, 37; V, U = [], []; c = np.array([0, 0.392]); fat = A["rond"]
    for i in range(rows):
        t = i / (rows - 1)
        for j in range(cols):
            a = j / (cols - 1) * 2 * np.pi; R = 0.088 * t * (1 + (0.16 * np.cos(a * 12) if t > 0.8 else 0)); x, y = np.cos(a) * R, c[1] + np.sin(a) * R; zz = 0.020 + 0.100 * fat * np.sqrt(max(0.02, 1 - (x / (0.112 * fat)) ** 2 - ((y - 0.385) / (0.115 * fat)) ** 2)); V.append((x, y, zz + 0.0045)); U.append((a / (2 * np.pi), 0.10 + 0.70 * t))
    m = Mesh(V, grid_faces(rows, cols), uv=np.array(U), mat="sky_fur"); m.smooth_normals_by_position()
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = 1; return skin(m, RIG, av.SEG_TORSO, 4)


# ----------------------------------------------------------------------------------------- chapeaux
def cl(m, mask=MAIN): m.mat = "cloth"; m.color(mask); m.c[:, 3] = 1; return m


def band(y, r, h, mask=TRIM, z=0.0, sq=0.96, t=0.006, seg=33):
    a = np.linspace(0, 2 * np.pi, seg); return sweep(np.stack([np.sin(a) * r, np.full(seg, y), np.cos(a) * r * sq + z], 1), 1.0, 4, "cloth", mask, caps=False, section=[(-t * 0.6, -h / 2), (t, -h / 2), (t, h / 2), (-t * 0.6, h / 2)])


def brim(r0, r1, y, drop=0.02, wave=0.0, mask=MAIN, sq=0.97, seg=37, n=2):
    a = np.linspace(0, 2 * np.pi, seg); R = []
    for r, dy in ((r0, 0.004), ((r0 + r1) / 2, -drop * 0.3), (r1, -drop), (r1 - 0.002, -drop - 0.008), ((r0 + r1) / 2, -drop * 0.3 - 0.010), (r0, -0.006)): R.append(np.stack([np.sin(a) * r, y + dy + wave * np.cos(a * n + 0.5) * (r - r0) / (r1 - r0), np.cos(a) * r * sq], 1))
    m = Mesh(np.concatenate(R), grid_faces(6, seg), uv=np.stack([np.tile(a / (2 * np.pi) * 1.6, 6), np.repeat(np.linspace(0, 0.4, 6), seg)], 1), mat="cloth"); m.smooth_normals_by_position(); m.color(mask)
    if m.n[seg + 3][1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m


def dome(r, h, y, mask=MAIN, sq=0.96, prof=None, seg=28):
    prof = prof or [(r, 0), (r * 1.0, h * 0.35), (r * 0.92, h * 0.68), (r * 0.66, h * 0.92), (0, h)]; m = lathe([(a, b) for a, b in prof], seg, "cloth", mask, rz=sq); m.translate(0, y, 0); return m


def place(ms, tilt=(0, 0, 0), at=(0, 0, 0)):
    M = T(*at) @ T(0, 1.0, 0) @ Rz(tilt[2]) @ Rx(tilt[0]) @ T(0, -1.0, 0)
    for m in ms: m.transform(M)
    return ms


def hat(kind):
    if kind == "beret":
        b = sdf_mesh(lambda p: smin(sd_ellipsoid(p, (0.030, 1.055, -0.012), (0.176, 0.044, 0.168)), sd_ellipsoid(p, (0, 1.030, 0), (0.128, 0.030, 0.124)), 0.03), (-0.19, 0.98, -0.21), (0.24, 1.12, 0.19), 0.009, 700, "cloth", MAIN); return place([b, band(1.022, 0.128, 0.018, TRIM), cl(ellipsoid((0.010, 0.020, 0.010), (0.03, 1.102, -0.01), 8, 6), TRIM)], (0, 0, -13), (0.010, -0.006, 0.0))
    if kind == "marin":
        return place([dome(0.128, 0.060, 1.020, MAIN, prof=[(0.120, 0), (0.138, 0.030), (0.140, 0.050), (0.110, 0.066), (0, 0.070)]), band(1.030, 0.124, 0.030, TRIM), visor(0.120, 1.022), cl(av.star_mesh(0.020, 0.010, 0.012), LIGHT).transform(T(0, 1.034, 0.126))], (-4, 0, 9), (0.0, -0.004, 0.0))
    if kind == "chapka":
        f = sdf_mesh(lambda p: sd_torus(p, (0, 1.004, -0.004), 0.150, 0.044, 1, (1, 1, 0.95)) + 0.004 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 22).astype(F32), (-0.23, 0.93, -0.23), (0.23, 1.08, 0.23), 0.010, 900, "cloth", TRIM); d = dome(0.148, 0.110, 1.010, MAIN); return [f, d, cl(av.star_mesh(0.030, 0.0155, 0.016), LIGHT).transform(T(0, 1.018, 0.186) @ Rx(-6))]
    if kind == "explorateur":
        c = dome(0.136, 0.108, 1.018, MAIN, prof=[(0.138, 0), (0.134, 0.050), (0.120, 0.088), (0.082, 0.104), (0.040, 0.092), (0, 0.090)]); return place([c, brim(0.130, 0.236, 1.020, 0.012, 0.022), band(1.034, 0.139, 0.028, TRIM), feather((0.128, 1.045, 0.045))], (-5, 0, 7))
    if kind == "toque":
        puff = sdf_mesh(lambda p: np.minimum.reduce([smin(sd_ellipsoid(p, (0, 1.150, 0), (0.105, 0.060, 0.100)), sd_ellipsoid(p, (np.sin(k * 1.047) * 0.070, 1.155, np.cos(k * 1.047) * 0.068), (0.066, 0.052, 0.064)), 0.03) for k in range(6)]), (-0.17, 1.07, -0.17), (0.17, 1.24, 0.17), 0.010, 800, "cloth", MAIN); return place([puff, band(1.070, 0.098, 0.092, MAIN, t=0.010), band(1.030, 0.101, 0.016, TRIM)], (-5, 0, -7), (0, -0.004, 0))
    if kind == "capeline":
        c = dome(0.150, 0.110, 1.006, MAIN); b = brim(0.146, 0.330, 1.008, 0.030, 0.030, MAIN, n=1); bow = [cl(ellipsoid((0.050, 0.032, 0.018), (s * 0.044, 0, 0), 10, 7), TRIM).transform(Rz(s * 16)) for s in (1, -1)] + [cl(ellipsoid((0.016, 0.018, 0.018), (0, 0, 0.004), 8, 6), LIGHT)]
        for m in bow: m.transform(T(0.128, 1.040, 0.088) @ Ry(54))
        return place([c, b, band(1.026, 0.153, 0.034, TRIM)] + bow, (0, 0, -15), (0.006, -0.012, -0.012))
    if kind == "cone":
        c = lathe([(0.078, 0), (0.054, 0.090), (0.026, 0.176), (0.0, 0.232)], 22, "cloth", MAIN); c.translate(0, 1.018, 0); a = np.linspace(0, 2 * np.pi, 25); r_ = sweep(np.stack([np.sin(a) * 0.080, np.full(25, 1.020), np.cos(a) * 0.080], 1), 0.014, 7, "cloth", LIGHT, caps=False); p = cl(ellipsoid((0.030,) * 3, (0, 1.250, 0), 10, 7), TRIM); return place([c, r_, p], (-6, 0, 8), (0.0, 0.004, -0.030))
    if kind == "helice":
        d = dome(0.158, 0.112, 0.995, MAIN); g = np.floor((np.arctan2(d.v[:, 0], d.v[:, 2]) + np.pi) / (np.pi / 3) + 1e-4).astype(int) % 2; d.c[g == 1, :3] = LIGHT; st = sweep([(0, 1.10, 0), (0, 1.142, 0)], 0.007, 6, "cloth", DARK, n=2); bl = [cl(ellipsoid((0.062, 0.006, 0.018), (s * 0.052, 1.145, 0), 12, 5), TRIM).transform(T(0, 1.145, 0) @ Ry(24) @ T(0, -1.145, 0)) for s in (1, -1)]; return [d, visor(0.152, 1.000, TRIM), st, cl(ellipsoid((0.013,) * 3, (0, 1.150, 0), 8, 6), DARK)] + bl
    if kind == "paille_dos":
        b = brim(0.110, 0.225, 0, 0.012, 0.012); c = dome(0.114, 0.075, 0.0, MAIN); r_ = band(0.014, 0.116, 0.024, TRIM); ms = [b, c, r_]; fl = [cl(ellipsoid((0.018, 0.018, 0.008), (0.092 + 0.021 * np.cos(q), 0.030, 0.078 + 0.021 * np.sin(q)), 8, 5), LIGHT) for q in np.linspace(0, 2 * np.pi, 6)[:-1]]; ms += fl
        for m in ms: m.transform(T(0, 0.520, -0.128) @ Rx(-98))
        return ms
    return []


def visor(r, y, mask=TRIM):
    th = np.linspace(-0.95, 0.95, 13); R = [np.stack([np.sin(th) * (r + e * 0.35), y + dy - 0.016 * (th / 0.95) ** 2, np.cos(th) * r * 0.97 + e * np.cos(th * 0.9)], 1) for e, dy in ((0, 0.004), (0.045, -0.002), (0.088, -0.016), (0.092, -0.024), (0.045, -0.012), (0, -0.008))]; m = Mesh(np.concatenate(R), grid_faces(6, 13), mat="cloth"); m.smooth_normals_by_position(); m.color(mask)
    if m.n[13 + 6][1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m


def feather(at):
    m = extrude([(0, 0), (0.016, 0.03), (0.020, 0.07), (0.010, 0.115), (-0.004, 0.13), (-0.014, 0.09), (-0.014, 0.04)], 0.006, "cloth", LIGHT); m.transform(T(*at) @ Ry(70) @ Rz(-28)); return m


# ----------------------------------------------------------------------------------------- vetements propres
def tint(m, mask): m.color(mask); return m


def apron(RIG, y0=0.250, y1=0.500, half=62, bib=True):
    """Tablier : un pan devant, une ceinture, une bretelle autour du cou."""
    rows, cols = 12, 17; V, U = [], []
    for i in range(rows):
        t = i / (rows - 1); y = y1 + (y0 - y1) * t; w = np.radians(half) * (np.interp(y, [0.385, 0.42, 0.5], [1.0, 0.62, 0.50]) if bib else 1.0); r = np.interp(y, [0.24, 0.30, 0.36, 0.52], [0.142, 0.132, 0.124, 0.104])
        for j in range(cols):
            q = (j / (cols - 1) * 2 - 1) * w; V.append((np.sin(q) * r, y, np.cos(q) * r * 0.90)); U.append((q * 0.1, y))
    m = Mesh(V, grid_faces(rows, cols), uv=np.array(U), mat="cloth"); m.smooth_normals_by_position()
    if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(MAIN); e = np.zeros(len(m.v), bool); idx = np.arange(rows * cols).reshape(rows, cols); e[idx[-1]] = True; m.c[e, :3] = TRIM; b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; m = merge([m, b]); skin(m, RIG, {**av.SEG_TORSO, **av.HEM}, 4); st = []
    st.append(av.ring(0.398, 0.128, 0.114, 0.0075, TRIM)); pk = tint(rbox(0.070, 0.042, 0.010, 0.006, 1, "cloth", TRIM), TRIM); pk.transform(T(0, 0.330, 0.1235) @ Rx(6)); skin(pk, RIG, av.SEG_TORSO, 4); st.append(pk)
    a = np.linspace(-0.6, np.pi + 0.6, 21); strap = sweep(np.stack([np.cos(a) * 0.052, 0.500 + np.clip(np.sin(a), -0.05, 1) * 0.098, 0.090 - 0.085 * np.clip(np.sin(a), 0, 1)], 1), 0.0065, 6, "cloth", TRIM); skin(strap, RIG, {**av.SEG_TORSO, "Neck": ((0, 0.585, 0), (0, 0.62, 0), 0.05)}, 4); st.append(strap); return [m] + st


def scarf(RIG, knot=True, mask=TRIM):
    an = np.linspace(0, 2 * np.pi, 21); m = sweep(np.stack([np.sin(an) * 0.082, 0.598 + 0.005 * np.sin(an * 3), np.cos(an) * 0.080 + 0.002], 1), 1.0, 8, "cloth", mask, caps=False, section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.024, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.031], 1)); out = [m]
    if knot:
        out.append(cl(ellipsoid((0.026, 0.022, 0.020), (0.034, 0.572, 0.096), 10, 7), mask))
        for dx, ln, rz in ((0.006, 0.10, 8), (0.036, 0.13, -9)):
            e = rbox(0.036, ln, 0.013, 0.006, 1, "cloth", mask, center=(0, -ln / 2, 0)); e.v = e.v.astype(F32); lo = e.v[:, 1] < -ln * 0.80; e.color(mask); e.c[lo, :3] = LIGHT; e.transform(T(0.030 + dx, 0.566, 0.100) @ Rx(-9) @ Rz(rz)); out.append(e)
    segs = {"Chest": ((0, 0.46, 0), (0, 0.56, 0), 0.085), "Neck": ((0, 0.60, 0), (0, 0.62, 0), 0.05)}
    for q in out: skin(q, RIG, segs, 3.0)
    return out


def bowtie(RIG, y=0.566, z=0.088, k=1.0):
    ms = [cl(ellipsoid((0.036 * k, 0.026 * k, 0.012), (s * 0.036 * k, 0, 0), 10, 7), TRIM).transform(Rz(s * 10)) for s in (1, -1)] + [cl(ellipsoid((0.012 * k, 0.014 * k, 0.014), (0, 0, 0.004), 8, 6), LIGHT)]
    for m in ms: m.transform(T(0, y, z)); skin_rigid(m, RIG, "Chest")
    return ms


def vest(RIG):
    """Gilet sans manches, ouvert devant."""
    def fn(p):
        d = smin(av.torso(p, 0.018, 0.345, 0.520), av.flare(p, 0.45, 0.300, 0.108, 0.128), 0.03)
        for s in (1, -1): d = smin(d, sd_capsule(p, (0.070 * s, 0.548, 0), (0.094 * s, 0.545, 0), 0.044), 0.02); d = smax(d, -sd_capsule(p, (0.105 * s, 0.500, 0), (0.150 * s, 0.560, 0), 0.036), 0.008)
        d = smax(d, -(av.torso(p, 0.004, 0.33, 0.530)), 0.004); d = smax(d, -(p[:, 1] - F32(0.300)), 0.010); d = smax(d, -sd_capsule(p, (0, 0.58, 0.004), (0, 0.70, 0.004), 0.060), 0.010); return smax(d, -np.maximum(np.abs(p[:, 0]) - F32(0.020) - np.clip(p[:, 1] - 0.42, 0, 1) * F32(0.25), -p[:, 2]), 0.008)
    m = av.garment(fn, 1700, segs=av.SEG_TOP); ms = [m]
    for s in (1, -1):
        pk = tint(rbox(0.046, 0.036, 0.010, 0.006, 1, "cloth", TRIM), TRIM); pk.transform(T(0.060 * s, 0.352, 0.1025) @ Ry(26 * s)); skin(pk, RIG, av.SEG_TORSO, 4); ms.append(pk)
    return ms


def tutu(RIG):
    ms = []
    for k, (r1, y1, mask) in enumerate(((0.205, 0.300, LIGHT), (0.190, 0.318, TRIM), (0.170, 0.336, MAIN))):
        a = np.linspace(0, 2 * np.pi, 49); R = []
        for t in (0, 0.5, 1.0): r = 0.100 + (r1 - 0.100) * t; R.append(np.stack([np.sin(a) * r, 0.385 + (y1 - 0.385) * t + 0.012 * t * np.cos(a * 14 + k), np.cos(a) * r * 0.90], 1))
        m = Mesh(np.concatenate(R), grid_faces(3, 49), mat="cloth"); m.smooth_normals_by_position(); m.color(mask)
        if m.n[60][1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; m = merge([m, b]); skin(m, RIG, av.SEG_TORSO, 4); ms.append(m)
    return ms


def necklace(RIG):
    """Collier de fleurs des beaux jours."""
    ms = []; n = 11
    for i in range(n):
        a = i * 2 * np.pi / n; c = np.array([np.sin(a) * 0.098, 0.560 - 0.030 * np.cos(a), np.cos(a) * 0.090 + 0.006])
        for q in range(4): e = ellipsoid((0.0125, 0.0125, 0.006), (0.0120 * np.cos(q * 1.5708), 0.0120 * np.sin(q * 1.5708), 0), 5, 3); ms.append(cl(e, [MAIN, TRIM, LIGHT][i % 3]).transform(T(*c) @ Ry(np.degrees(a)) @ Rx(-24)))
        ms.append(cl(ellipsoid((0.007,) * 3, (0, 0, 0.004), 5, 3), DARK).transform(T(*c) @ Ry(np.degrees(a)) @ Rx(-24)))
    m = merge(ms, "cloth"); return [skin(m, RIG, {"Chest": ((0, 0.46, 0), (0, 0.58, 0), 0.085)}, 3)]


def glasses(RIG, z=0.205, x=0.100, y=0.868, r=0.052, one=False):
    ms = []; a = np.linspace(0, 2 * np.pi, 25)
    for s in ((1,) if one else (1, -1)):
        q = sweep(np.stack([np.cos(a) * r, np.sin(a) * r, np.zeros(25)], 1), 0.0062, 6, "cloth", MAIN, caps=False); q.transform(T(x * s, y, z) @ Ry(24 * s)); ms.append(q)
        if not one: ms.append(sweep([(s * (x + r * 0.86), y + 0.012, z - 0.030), (s * 0.196, y + 0.014, 0.080), (s * 0.214, y + 0.014, 0.0)], 0.0052, 5, "cloth", MAIN, n=8))
    ms.append(sweep([(-(x - r) * 1.02, y + 0.008, z + 0.018), (0, y + 0.020, z + 0.030), ((x - r) * 1.02, y + 0.008, z + 0.018)], 0.0058, 5, "cloth", MAIN, n=8) if not one else sweep([(x + r * 0.7, y - r * 0.8, z - 0.006), (0.165, 0.72, 0.13), (0.12, 0.62, 0.10)], 0.0030, 5, "cloth", TRIM, n=10))
    for m in ms: skin_rigid(m, RIG, "Head"); m.v = (m.v + SHIFT).astype(F32)
    return ms


# ----------------------------------------------------------------------------------------- visage peint
def face_texture(name, A):
    N = 512; s = cairo.ImageSurface(cairo.FORMAT_RGB24, N, N); c = cairo.Context(s); k = N / FACE
    def rgb(h, a=1.0): c.set_source_rgba(*map(float, hexc(h)), a)
    rgb(A["dos"]); c.paint()
    for m in A["masque"]:
        if m[0] == "e":                                                     # ellipse : x, y, rx, ry, angle, couleur, miroir
            _, x, y, rx, ry, rot, col, mir = m[:8]
            for sg in ((1, -1) if mir else (1,)):
                rgb(col, m[8] if len(m) > 8 else 1.0); c.save(); c.translate((x * sg / FACE + 0.5) * N, (1 - (y - Y0) / FACE) * N); c.rotate(-np.radians(rot) * sg); c.scale(rx * k, ry * k); c.arc(0, 0, 1, 0, 7); c.restore(); c.fill()
        else:                                                               # contour lisse : couleur, points, miroir
            _, col, pts, mir = m[:4]
            for sg in ((1, -1) if mir else (1,)):
                rgb(col, m[4] if len(m) > 4 else 1.0); P = [((x * sg / FACE + 0.5) * N, (1 - (y - Y0) / FACE) * N) for x, y in pts]; n = len(P); c.move_to(*P[0])
                for i in range(n):                                          # courbe fermee passant par tous les points
                    p0, p1, p2, p3 = P[i - 1], P[i], P[(i + 1) % n], P[(i + 2) % n]; c.curve_to(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6, p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1])
                c.close_path(); c.fill()
    s.write_to_png(os.path.join(ROOT, "assets", "textures", "habitants", name + "_visage.png"))


TAIL0 = [(0, 0.352, -0.080), (0.006, 0.330, -0.225), (0.032, 0.455, -0.360), (0.026, 0.640, -0.392)]
BRIDE = dict(taille=FACE, oeil_pos=[0.102, 0.243], oeil_taille=[0.0370, 0.0460], oeil_forme=[2.2, 0.52], oeil_incline=0.0, cils=1, sourcils=[0.022, 0.006, 0.007, 0.02], sourcils_pos=[0.096, 0.320], bouche_pos=[0.0, 0.120, 0.027], bouche_style=1, sourire=1.0, joues=0.50, paupiere=0.95)

ANIMAUX = {
    "grisou": dict(
        dos="#8D94B0", sombre="#5A5F7E", creme="#F6F1EC", r=(0.226, 0.186, 0.190), joues3d=(0.118, 0.772, 0.042, 0.106, 0.080, 0.100), museau=(0, 0.772, 0.166, 0.060, 0.038, 0.046, 0.045), nez=(0, 0.792, 0.2115, 0.0165, 0.0110, 0.0110), nez_couleur="#E58C96",
        meches=[((0.180, 0.790, 0.0), (0.240, 0.782, -0.006), (0.286, 0.765, -0.020), 0.034), ((0.172, 0.750, 0.01), (0.222, 0.728, 0.004), (0.262, 0.700, -0.010), 0.032)], epi=[((0, 1.01, 0.05), (0.01, 1.055, 0.055), (0.035, 1.082, 0.075), 0.026)],
        oreille=dict(genre="pointue", base=(0.128, 0.985, -0.015), pointe=(0.182, 1.150, -0.025), large=0.080, dedans="#F2A8B5"),
        queue=dict(pts=[(0, 0.350, -0.075), (0.0, 0.250, -0.190), (0.050, 0.330, -0.330), (0.110, 0.520, -0.330), (0.060, 0.650, -0.250)], r=[0.032, 0.036, 0.042, 0.050, 0.030], tris=1000), os_queue=[(0, 0.350, -0.080), (0.01, 0.275, -0.210), (0.055, 0.350, -0.315), (0.095, 0.490, -0.318)],
        ciel=["#5E6488", "#7A5FA8", "#F0A85A", "#FFE27A"],
        masque=[("e", 0, 0.752, 0.092, 0.062, 0, "#F6F1EC", False), ("e", 0.050, 0.745, 0.070, 0.056, 0, "#F6F1EC", True), ("p", "#5A5F7E", [(-0.014, 1.06), (0.014, 1.06), (0.008, 0.985), (-0.008, 0.985)], False), ("p", "#5A5F7E", [(0.040, 1.05), (0.064, 1.04), (0.048, 0.978), (0.036, 0.982)], True), ("p", "#5A5F7E", [(0.24, 0.862), (0.175, 0.850), (0.172, 0.838), (0.24, 0.838)], True), ("p", "#5A5F7E", [(0.24, 0.815), (0.180, 0.812), (0.178, 0.800), (0.24, 0.792)], True)],
        visage=dict(iris="#F2B33D", cil="#33364d", sourcil="#4d5170", bouche="#6b3b4c", joue="#f0909c", oeil_incline=0.16, paupiere=0.82, oeil_forme=[2.4, 0.46]), echelle=1.02, voix=(1.06, 0.22), chapeau="beret", tenue="gilet"),
    "brume": dict(
        dos="#EDE6EE", sombre="#CFC2D8", creme="#FFFDFB", r=(0.208, 0.190, 0.190), joues3d=(0.104, 0.772, 0.045, 0.100, 0.082, 0.096), museau=(0, 0.772, 0.166, 0.050, 0.036, 0.040, 0.045), nez=(0, 0.796, 0.2060, 0.0145, 0.0095, 0.0095), nez_couleur="#EE94A6", chaussettes=0.05, gants=9, meches=[((0.165, 0.762, 0.012), (0.205, 0.744, 0.004), (0.232, 0.716, -0.008), 0.030)], epi=[((0, 1.02, 0.05), (0.008, 1.062, 0.06), (-0.020, 1.085, 0.080), 0.024)],
        oreille=dict(genre="longue", base=(0.075, 1.000, -0.020), pointe=(0.128, 1.330, -0.050), large=0.056, plat=1.7, ciel=True, plie=-1, plie_vers=(0.225, 1.215, 0.020)), pompon=0.054, ciel=["#FFFFFF", "#FFE3EA", "#D9DDF8", "#A9C4EE"],
        masque=[("e", 0, 0.752, 0.075, 0.052, 0, "#FFFDFB", False), ("e", 0.10, 0.955, 0.055, 0.035, 12, "#E0D4E4", True, 0.55)],
        visage=dict(iris="#6FA3D8", cil="#5b4a66", sourcil="#b59cc0", bouche="#8a4a5e", joue="#f59ab0", oeil_taille=[0.0385, 0.0500], joues=0.72, paupiere=0.92, sourcils=[0.018, 0.005, 0.0060, -0.16], cils=2), echelle=0.95, voix=(1.42, 0.12), chapeau="paille_dos", tenue="robe"),
    "neree": dict(
        dos="#8A6248", sombre="#5E4236", creme="#F3DFC2", r=(0.220, 0.182, 0.190), joues3d=(0.112, 0.768, 0.052, 0.108, 0.082, 0.100), museau=(0, 0.776, 0.168, 0.078, 0.048, 0.050, 0.045), nez=(0, 0.812, 0.2170, 0.0260, 0.0175, 0.0140), nez_couleur="#43302E", oreille=dict(genre="ronde", base=(0.176, 0.945, -0.020), pointe=(0.222, 1.000, -0.024), large=0.040, dedans="#C99A7E"),
        queue=dict(pts=[(0, 0.350, -0.070), (0, 0.270, -0.180), (0, 0.205, -0.300), (0.010, 0.215, -0.420), (0.015, 0.270, -0.510)], r=[0.060, 0.068, 0.056, 0.040, 0.012], tris=900), os_queue=[(0, 0.350, -0.080), (0, 0.280, -0.180), (0, 0.225, -0.290), (0.008, 0.218, -0.400)],
        ciel=["#6E5A58", "#2F6F8F", "#27508F", "#1E2F6B"], masque=[("p", "#F3DFC2", [(0, 0.838), (0.060, 0.822), (0.110, 0.795), (0.185, 0.800), (0.26, 0.77), (0.26, 0.62), (0, 0.60), (-0.26, 0.62), (-0.26, 0.77), (-0.185, 0.800), (-0.110, 0.795), (-0.060, 0.822)], False), ("e", 0.090, 0.955, 0.022, 0.012, 10, "#F3DFC2", True)],
        visage=dict(iris="#3F8FA8", cil="#33231f", sourcil="#5E4236", bouche="#6b3a35", joue="#f08a7a", oeil_taille=[0.0350, 0.0440], oeil_pos=[0.100, 0.246], sourire=1.3, bouche_pos=[0, 0.128, 0.034]), echelle=1.0, voix=(1.24, 0.24), chapeau="marin", tenue="mariniere"),
    "kaki": dict(
        dos="#C65B34", sombre="#4A2C2E", creme="#FFF1DE", r=(0.224, 0.188, 0.190), joues3d=(0.116, 0.776, 0.040, 0.110, 0.086, 0.100), nez=(0, 0.800, 0.2230, 0.0190, 0.0130, 0.0125), nez_couleur="#33222a", meches=[((0.170, 0.800, 0.005), (0.232, 0.790, -0.008), (0.282, 0.770, -0.030), 0.044), ((0.160, 0.752, 0.012), (0.214, 0.725, 0.002), (0.256, 0.690, -0.016), 0.040)],
        oreille=dict(genre="ronde", base=(0.152, 0.975, -0.012), pointe=(0.212, 1.082, -0.020), large=0.066, dedans="#FFF1DE"), gants=0.10, chaussettes=0.20, ventre=0.0,
        queue=dict(pts=ab.TAIL, r=[0.040, 0.080, 0.112, 0.106, 0.030], tris=1700), ciel=["#E9763F", "#E4567E", "#8E4FA8", "#3B3A86"],
        masque=[("e", 0.052, 0.768, 0.070, 0.058, 0, "#FFF1DE", True), ("e", 0.185, 0.800, 0.060, 0.050, 20, "#FFF1DE", True), ("e", 0.088, 0.958, 0.038, 0.020, 18, "#FFF1DE", True), ("p", "#4A2C2E", [(0.112, 0.852), (0.140, 0.842), (0.158, 0.775), (0.150, 0.715), (0.120, 0.712), (0.118, 0.770)], True, 0.85)],
        visage=dict(iris="#7A9A3A", cil="#33201f", sourcil="#7a3420", bouche="#6b2f33", joue="#f2836a", oeil_forme=[2.3, 0.50], sourcils=[0.024, 0.007, 0.008, 0.16], paupiere=1.0), echelle=1.05, voix=(1.12, 0.20), chapeau="chapka", tenue="aventure"),
    "quasar": dict(
        dos="#D9B08C", sombre="#7A5A56", creme="#FFF2DF", r=(0.204, 0.184, 0.186), joues3d=(0.104, 0.772, 0.045, 0.100, 0.082, 0.096), museau=(0, 0.776, 0.182, 0.052, 0.040, 0.066, 0.045), nez=(0, 0.796, 0.2460, 0.0200, 0.0165, 0.0165), nez_couleur="#3B2A3A", oreille=dict(genre="ronde", base=(0.150, 0.968, 0.030), pointe=(0.196, 1.030, 0.030), large=0.042, dedans="#EFA9A4"), piquants=True,
        ciel=["#3A3F7E", "#6B56B8", "#B07AD0", "#FBE6F2"], masque=[("p", "#FFF2DF", [(0, 0.985), (0.070, 0.975), (0.140, 0.925), (0.172, 0.850), (0.165, 0.760), (0.110, 0.690), (0, 0.660), (-0.110, 0.690), (-0.165, 0.760), (-0.172, 0.850), (-0.140, 0.925), (-0.070, 0.975)], False)],
        visage=dict(iris="#7B5CC9", cil="#3c2b3f", sourcil="#7A5A56", bouche="#7a3a4a", joue="#f29a8e", oeil_pos=[0.096, 0.244], oeil_taille=[0.0360, 0.0450], bouche_pos=[0, 0.112, 0.024], paupiere=1.05), echelle=0.90, voix=(1.34, 0.18), chapeau="explorateur", tenue="savant"),
    "honore": dict(
        dos="#A5714A", sombre="#7B4F36", creme="#F0D2A8", rond=1.30, habille=False, ventre=0.0, r=(0.232, 0.196, 0.200), joues3d=(0.120, 0.774, 0.045, 0.116, 0.092, 0.106), museau=(0, 0.776, 0.172, 0.080, 0.058, 0.064, 0.045), nez=(0, 0.818, 0.2300, 0.0270, 0.0180, 0.0150), nez_couleur="#402a26", mains=1.12, pieds=(0.050, 0.034, 0.070), chaussettes=0.045, gants=0.19,
        oreille=dict(genre="ronde", base=(0.156, 0.985, -0.014), pointe=(0.214, 1.088, -0.022), large=0.062, dedans="#E3B083"), pompon=0.044, ciel=["#FFF3B0", "#FFD34F", "#FFB02E", "#F58A2A"], soleil=True, masque=[("e", 0, 0.772, 0.092, 0.066, 0, "#F0D2A8", False), ("e", 0.088, 0.950, 0.020, 0.012, 8, "#C08A5C", True)],
        visage=dict(iris="#5C8F5A", cil="#33221c", sourcil="#6a4028", bouche="#6b3228", joue="#f0907a", oeil_taille=[0.0325, 0.0400], oeil_pos=[0.102, 0.250], sourcils=[0.025, 0.009, 0.011, 0.0], bouche_pos=[0, 0.118, 0.032], sourire=1.2), echelle=1.20, voix=(0.72, 0.10), chapeau="toque", tenue="tablier"),
    "boreal": dict(
        dos="#2F3F66", sombre="#F2A23A", creme="#FFFFFF", habille=False, rond=1.12, r=(0.214, 0.192, 0.194), joues3d=(0.108, 0.776, 0.040, 0.104, 0.086, 0.100), museau=None, bec="#F2A23A", ailes=True, ventre=0.105, ventre_bas=0.150, chaussettes=0.052, gants=9, pieds=(0.050, 0.026, 0.076), pompon=0.030, manteau=118, manteau_bas=0.200, manteau_pointe=True, ciel=["#2F3F66", "#2E9A8E", "#5FD6A0", "#8E6BD6"],
        masque=[("e", 0.078, 0.872, 0.092, 0.098, -14, "#FFFFFF", True), ("e", 0, 0.775, 0.128, 0.098, 0, "#FFFFFF", False)], visage=dict(iris="#4B7FD0", cil="#232c47", sourcil="#2F3F66", bouche="#f2a23a", joue="#f7a3b0", oeil_taille=[0.0330, 0.0440], paupiere=0.74, bouche_pos=[0, 0.095, 0.004], bouche_style=0, sourcils=[0.020, 0.006, 0.006, 0.10], sourire=0.4), echelle=0.98, voix=(0.96, 0.08), chapeau="capeline", tenue="elegant"),
    "clapotine": dict(
        dos="#7FC06A", sombre="#4F9A5E", creme="#FBF3C9", r=(0.232, 0.168, 0.196), joues3d=(0.128, 0.775, 0.046, 0.112, 0.080, 0.104), museau=(0, 0.772, 0.158, 0.110, 0.044, 0.050, 0.05), bosses=[((0.112, 0.990, 0.060), (0.072, 0.070, 0.072), 0.03)], nez=None, manteau=100, manteau_bas=0.300, capuche=False, chaussettes=0.045, gants=0.19, pieds=(0.056, 0.024, 0.078), ciel=["#FF7F8E", "#FFD35C", "#6CC9AD", "#7C8CF0"],
        masque=[("p", "#FBF3C9", [(0, 0.800), (0.110, 0.805), (0.200, 0.832), (0.27, 0.80), (0.27, 0.62), (0, 0.60), (-0.27, 0.62), (-0.27, 0.80), (-0.200, 0.832), (-0.110, 0.805)], False), ("e", 0.022, 0.862, 0.0050, 0.0036, 0, "#4F9A5E", True), ("e", 0.170, 0.905, 0.018, 0.012, 0, "#6AAE5C", True)],
        visage=dict(iris="#E07A3C", cil="#2c4a33", sourcil="#4F9A5E", bouche="#8a3f3f", joue="#ff9a86", oeil_pos=[0.112, 0.372], oeil_taille=[0.0400, 0.0440], sourcils_pos=[0.112, 0.442], sourcils=[0.016, 0.004, 0.005, 0.0], bouche_pos=[0, 0.176, 0.062], sourire=1.4, joues=0.62), echelle=0.94, voix=(1.30, 0.30), chapeau="cone", tenue="artiste"),
    "samare": dict(
        dos="#B4532E", sombre="#7C3524", creme="#FFEBD2", r=(0.208, 0.186, 0.188), joues3d=(0.116, 0.768, 0.050, 0.108, 0.088, 0.100), museau=(0, 0.774, 0.166, 0.056, 0.040, 0.046, 0.045), nez=(0, 0.798, 0.2120, 0.0150, 0.0105, 0.0105), nez_couleur="#4a2a2a", meches=[((0.166, 0.762, 0.012), (0.212, 0.744, 0.002), (0.246, 0.716, -0.012), 0.032)], oreille=dict(genre="pointue", base=(0.150, 0.968, -0.018), pointe=(0.196, 1.140, -0.030), large=0.056, dedans="#F0B49A", bout=0.72), gants=0.18, chaussettes=0.06,
        queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.250, -0.260), (0.0, 0.560, -0.430), (0.0, 0.900, -0.360), (0.0, 0.900, -0.180)], r=[0.045, 0.090, 0.125, 0.120, 0.050], tris=1900, meches=[((0.06, 0.52, -0.40), (0.10, 0.60, -0.46), (0.115, 0.69, -0.47), 0.055), ((-0.06, 0.56, -0.41), (-0.10, 0.64, -0.46), (-0.115, 0.73, -0.46), 0.055), ((0.0, 0.70, -0.45), (0.01, 0.80, -0.49), (0.0, 0.90, -0.47), 0.06)]), os_queue=[(0, 0.350, -0.085), (0, 0.330, -0.250), (0, 0.520, -0.370), (0, 0.720, -0.360)],
        ciel=["#C65A2C", "#E8883A", "#C24A5E", "#6B3A7A"], masque=[("e", 0.048, 0.755, 0.068, 0.054, 0, "#FFEBD2", True), ("e", 0.108, 0.872, 0.056, 0.064, 0, "#FFEBD2", True, 0.80)],
        visage=dict(iris="#4FA06A", cil="#3a1f1c", sourcil="#7C3524", bouche="#7a3030", joue="#f58c70", oeil_taille=[0.0370, 0.0465], oeil_pos=[0.104, 0.244], sourcils=[0.022, 0.007, 0.008, 0.20], sourire=1.25, paupiere=1.05), echelle=0.97, voix=(1.28, 0.26), chapeau="helice", tenue="sport"),
}


def outfit(kind, RIG, TOPS, BOTS, SHOES):
    """Tenue de chaque metier : {nom du morceau: mailles}."""
    o = {}
    if kind == "gilet": o["haut"] = TOPS["tee"]; o["gilet"] = vest(RIG); o["noeud"] = bowtie(RIG, 0.572, 0.098)
    elif kind == "robe": o["haut"] = TOPS["robe"]; o["tablier"] = apron(RIG, 0.268, 0.480)
    elif kind == "mariniere": o["haut"] = TOPS["pull"]; o["bas"] = BOTS["short"]; o["foulard"] = scarf(RIG)
    elif kind == "aventure": o["haut"] = TOPS["pull"]; o["gilet"] = vest(RIG); o["bas"] = BOTS["short"]; o["foulard"] = scarf(RIG)
    elif kind == "savant": o["haut"] = TOPS["chic"]; o["lunettes"] = glasses(RIG); o["noeud"] = bowtie(RIG, 0.572, 0.100)
    elif kind == "tablier": o["foulard"] = scarf(RIG, False)
    elif kind == "elegant": o["noeud"] = bowtie(RIG, 0.572, 0.092, 1.35); o["monocle"] = glasses(RIG, 0.196, 0.100, 0.866, 0.050, True)
    elif kind == "artiste": o["haut"] = TOPS["tee"]; o["tutu"] = tutu(RIG)
    elif kind == "sport": o["haut"] = TOPS["tee"]; o["bas"] = BOTS["short"]; o["chaussures"] = SHOES["baskets"]
    return o


def build(name):
    A = ANIMAUX[name]; tail = A.get("os_queue", TAIL0); e = A.get("oreille", dict(base=(0.118, 0.972, -0.02)))["base"]; RIG = rig_for(tail, e); g = GLB(); sk, base = g.skeleton(RIG); st = {}

    def add(n, ms, bone=None):
        ms = [m for m in (ms if isinstance(ms, list) else [ms]) if m is not None]
        if not ms: return
        if bone:
            for m in ms: m.translate(*SHIFT); skin_rigid(m, RIG, bone)
        ms = av.join(ms); st[n] = int(sum(m.tris() for m in ms)); g.node(n, g.mesh(n, ms), skin=sk)
    add("corps", body_mesh(A, RIG)); add("tete", head_mesh(A), "Head")
    if A.get("oreille"): add("oreille_g", ear_mesh(A, 1), "LeftEar"); add("oreille_d", ear_mesh(A, -1), "RightEar")
    add("queue", tail_mesh(A, RIG))
    if A.get("pompon"): add("pompon", pompon(A, RIG))
    if A.get("piquants"): add("piquants", spines(A, RIG))
    if A.get("manteau"): add("manteau", mantle(A, RIG))
    if A.get("soleil"): add("soleil", sun_belly(A, RIG))
    global _T
    if "_T" not in globals(): _T = (av.tops(), av.bottoms(), av.shoes())
    for n, ms in outfit(A["tenue"], RIG, *_T).items(): add(n, [m.copy() for m in ms])
    h = hat(A["chapeau"]); add("chapeau", h, "Head") if A["chapeau"] != "paille_dos" else add("chapeau", [skin_rigid_(m, RIG, "Chest") for m in h])
    add("echarpe_hiver", scarf(RIG)); add("collier_ete", necklace(RIG)); build_animations(g, RIG, base, 1.0); g.save(os.path.join(ROOT, "assets", "models", name + ".glb")); face_texture(name, A); print(name, sum(st.values()), st)


def fiches():
    """Ecrit la partie visible des fiches (visage, ciel, voix) dans data/habitants_apparence.json."""
    out = {}
    for n, A in ANIMAUX.items(): v = {**BRIDE, **A["visage"], "texture": "res://assets/textures/habitants/%s_visage.png" % n, "dos": A["dos"], "sombre": A["sombre"]}; out[n] = dict(modele="res://assets/models/%s.glb" % n, echelle=A["echelle"], visage=v, ciel_couleurs=A["ciel"], voix=dict(hauteur=A["voix"][0], variation=A["voix"][1]))
    json.dump(out, open(os.path.join(ROOT, "data", "habitants_apparence.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    for n in (sys.argv[1:] or ANIMAUX): build(n)
    fiches()
