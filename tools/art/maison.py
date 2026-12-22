"""La maison-bonnet : murs ronds, toit d'ardoises en bonnet de nuit, etoile-lanterne au bout de la pointe.

UV2.x : 1 = teinte du toit, 2 = teinte des murs, 3 = teinte de la porte et des volets ; UV2.y = lumiere la nuit.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meshlib import *  # noqa: E402,F403
from avatar import star_mesh  # noqa: E402
from nature import flower_head, canopy, one_surface  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models")
WOOD, WOOD_D, WOOD_L = hexc("#A87B55"), hexc("#7A563F"), hexc("#D0A675")
STONE, STONE_D = hexc("#C6BFCB"), hexc("#9D96AA")
WHITE = (1, 1, 1)


def z2(m, tint=0, glow=0.0):
    m.uv2 = np.tile([float(tint), float(glow)], (len(m.v), 1)).astype(F32); m.mat = "objet"; return m


def supel(a, rx, rz, e=3.0):
    """Contour en rectangle tres arrondi."""
    c, s = np.sin(a), np.cos(a); k = (np.abs(c / rx) ** e + np.abs(s / rz) ** e) ** (-1 / e); return c * k, s * k


def wall_shell(rx, rz, prof, seg=44, e=3.0, color=WHITE):
    """Mur : profil [(retrait, y)] le long du contour arrondi."""
    a = np.linspace(0, 2 * np.pi, seg + 1); V, U = [], []
    for r, y in prof:
        x, z = supel(a, rx + r, rz + r, e); V.append(np.stack([x, np.full(seg + 1, y), z], 1)); U.append(np.stack([a, np.full(seg + 1, y)], 1))
    m = Mesh(np.concatenate(V), grid_faces(len(prof), seg + 1), uv=np.concatenate(U)); m.smooth_normals_by_position()
    if np.mean(np.sum(m.n[:, [0, 2]] * m.v[:, [0, 2]], 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(color); return m


RX, RZ = 2.35, 2.05
TIP = [(0, 2.05, 0), (0.0, 3.0, 0.0), (0.12, 3.95, -0.05), (0.52, 4.80, -0.10), (1.20, 5.22, -0.14), (1.86, 5.02, -0.16), (2.16, 4.42, -0.16)]


def roof():
    """Bonnet : une section qui se resserre le long d'une courbe qui retombe, couverte d'ardoises en ecailles."""
    n = 120; C = bezier(TIP, n); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; Lt = L[-1]; t = L / Lt
    kr = np.interp(t, [0, 0.07, 0.18, 0.32, 0.46, 0.60, 0.74, 0.88, 1.0], [1.30, 1.16, 0.90, 0.63, 0.43, 0.29, 0.195, 0.125, 0.055])
    tan = np.gradient(C, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    side0 = np.array([0, 0, 1.0]); X, Z = [], []
    for i in range(n):
        z = side0 - tan[i] * np.dot(side0, tan[i]); z /= np.linalg.norm(z); x = np.cross(tan[i], z); x = -x if np.dot(x, [1, 0, 0]) < 0 and i == 0 else x; X.append(x); Z.append(z); side0 = z
    X, Z = np.array(X), np.array(Z)
    if X[0][0] < 0: X = -X

    def at(ti, a, off=0.0):
        """Point du toit a l'abscisse ti et l'angle a, avec sa normale."""
        def p(tt, aa, o):
            c = np.array([np.interp(tt, t, C[:, k]) for k in range(3)]); xx = np.array([np.interp(tt, t, X[:, k]) for k in range(3)]); zz = np.array([np.interp(tt, t, Z[:, k]) for k in range(3)]); k = np.interp(tt, t, kr) + o / 2.2
            e = np.interp(tt, [0, 0.35, 0.6], [3.0, 2.3, 2.0]); sx, sz = supel(np.array([aa]), RX * k, RZ * k, e); dip = 0.0
            return c + xx * sx[0] + zz * sz[0] + np.array([0, dip, 0])
        P = p(ti, a, off); da = p(ti, a + 0.02, off) - p(ti, a - 0.02, off); dt = p(min(1, ti + 0.01), a, off) - p(max(0, ti - 0.01), a, off); nn = np.cross(dt, da); nn /= np.linalg.norm(nn) + 1e-9
        out = P - np.array([np.interp(ti, t, C[:, k]) for k in range(3)])
        return P, (nn if np.dot(nn, out) > 0 else -nn), dt / (np.linalg.norm(dt) + 1e-9)
    rng = np.random.default_rng(4); parts = []
    # peau interieure (visible par-dessous)
    a = np.linspace(0, 2 * np.pi, 33); V = []; rows = np.linspace(0, 1, 26)
    for r in rows: V += [at(r, q, -0.10)[0] for q in a]
    skin_ = Mesh(V, grid_faces(len(rows), 33)); skin_.smooth_normals_by_position(); ctr = np.array([0, TIP[1][1], 0])
    if np.mean(np.sum(skin_.n * (skin_.v - ctr), 1)) < 0: skin_.f = skin_.f[:, ::-1]; skin_.n = -skin_.n
    parts.append(z2(skin_.color(np.array(WHITE) * 0.62), 1))
    under = skin_.copy(); under.f = under.f[:, ::-1]; under.n = -under.n; parts.append(z2(under.color(hexc("#B88F68") * 0.75), 0))
    # ardoises
    row, y = 0, 0.035
    while y < 0.985:
        k = np.interp(y, t, kr); per = 2 * np.pi * np.sqrt((RX ** 2 + RZ ** 2) / 2) * k; w = float(np.clip(0.56 * (0.45 + 0.55 * k / 1.3) * 1.18, 0.16, 0.58)); cnt = max(6, int(round(per / w))); h = w * 1.18
        for i in range(cnt):
            aa = (i + 0.5 * (row % 2) + rng.uniform(-0.04, 0.04)) * 2 * np.pi / cnt; P, N_, D = at(y + 0.004, aa); sd = np.cross(D, N_); sd /= np.linalg.norm(sd); hw = per / cnt * 0.54
            tilt = N_ * 0.052 * (w / 0.5) + 0; low = -D * h * 0.42
            sh = [(-hw, 0.0), (-hw * 0.98, 0.42), (-hw * 0.72, 0.78), (0, 1.0), (hw * 0.72, 0.78), (hw * 0.98, 0.42), (hw, 0.0)]     # ecaille arrondie, du haut vers le bas
            top = [P + sd * x + D * h * (0.58 - 0.98 * q) + N_ * (0.012 + 0.052 * q * (w / 0.42)) for x, q in sh]; bot = [p_ - N_ * 0.040 * (w / 0.45) for p_ in top[1:6]]
            V = top + bot + [P + D * h * 0.15 + N_ * (0.045 * (w / 0.42))]; c = len(V) - 1
            F_ = [[c, j, j + 1] for j in range(6)] + [[c, 6, 0]]
            if row < 9: F_ += [q for j in range(4) for q in ([1 + j, 7 + j, 8 + j], [1 + j, 8 + j, 2 + j])]
            m = Mesh(V, F_); fn_ = np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]]); fl = fn_[0] @ N_ < 0
            if fl: m.f = m.f[:, ::-1]
            m.n[:] = N_; m.n[7:12] = (N_ * 0.2 - D * 0.9); m.n /= np.linalg.norm(m.n, axis=1, keepdims=True)
            shade = rng.uniform(0.86, 1.08) * (0.94 + 0.10 * y); col = np.clip(np.array(WHITE) * shade + rng.normal(0, 0.012, 3), 0, 1.0); m.color(col); m.c[7:12, :3] *= 0.62; m.c[0, :3] *= 0.80; m.c[6, :3] *= 0.80; parts.append(z2(m, 1))
        y += h * 0.60 / Lt; row += 1
    # bord en fourrure claire, comme le revers d'un bonnet
    ang = np.linspace(0, 2 * np.pi, 61); ring_ = np.array([at(0.0, q, 0.02)[0] + np.array([0, -0.02, 0]) for q in ang]); ring_[-1] = ring_[0]
    rim = sweep(ring_, 0.165, 8, color=hexc("#FFF6E6"), caps=False); bump_ = 1 + 0.05 * np.sin(np.arctan2(rim.v[:, 0], rim.v[:, 2]) * 34); ctr_ = np.repeat(ring_[:-1], 8, 0); rim.v = (ctr_ + (rim.v - ctr_) * bump_[:, None]).astype(F32); rim.smooth_normals_by_position(); parts.append(z2(rim, 0))
    tip = at(1.0, 0)[0]
    return parts, C[-1]


def lantern(tip):
    """Etoile-lanterne suspendue a la pointe du bonnet."""
    ch = sweep([tip + [0, 0.05, 0], tip + [0, -0.15, 0], tip + [0, -0.34, 0]], 0.016, 5, color=hexc("#8A6A3E"), n=4); st = star_mesh(0.34, 0.175, 0.24, color=hexc("#FFE08A")); st.transform(T(tip[0], tip[1] - 0.66, tip[2])); cap_ = lathe([(0.075, 0), (0.05, 0.05), (0.02, 0.08)], 8, color=hexc("#8A6A3E")); cap_.translate(tip[0], tip[1] - 0.36, tip[2])
    pom = ellipsoid(0.16, tip + np.array([0.02, 0.02, 0]), 12, 8, color=hexc("#FFF6E6"))
    return [z2(ch), z2(st, 0, 1.0), z2(cap_), z2(pom)]


def door():
    ms = []; w, h, zf = 0.60, 1.66, RZ + 0.03
    a = np.linspace(0, np.pi, 15); arch = [(-w, 0.0)] + [(-np.cos(q) * w, h - w + np.sin(q) * w) for q in a] + [(w, 0.0)]
    panel = extrude(arch, 0.10, color=hexc("#FFFFFF")); panel.translate(0, 0.10, zf); g = np.floor((panel.v[:, 0] + w) / (2 * w / 5)); panel.c[:, :3] *= (0.90 + 0.10 * (g % 2))[:, None]; ms.append(z2(panel, 3))
    for x in (-0.36, -0.12, 0.12, 0.36): ms.append(z2(rbox(0.022, h - 0.42, 0.02, 0.008, 1, color=WHITE, center=(x, 0.10 + (h - 0.42) / 2, zf + 0.055)).color(np.array(WHITE) * 0.66), 3))
    fr = np.array([(x * 1.13, y * 1.045 + 0.09, zf + 0.02) for x, y in arch]); fr[0, 1] = fr[-1, 1] = 0.06; f_ = sweep(fr, 0.088, 7, color=WOOD); ms.append(z2(f_))
    st = star_mesh(0.165, 0.085, 0.06, color=hexc("#FFE9A8")); st.transform(T(0, 1.26, zf + 0.055)); ms.append(z2(st, 0, 1.0)); rg = sweep(np.stack([np.cos(np.linspace(0, 2 * np.pi, 25)) * 0.205, 1.26 + np.sin(np.linspace(0, 2 * np.pi, 25)) * 0.205, np.full(25, zf + 0.055)], 1), 0.026, 6, color=WOOD_D, caps=False); ms.append(z2(rg))
    ms.append(z2(ellipsoid(0.048, (0.40, 0.82, zf + 0.10), 10, 7, color=hexc("#F6C453")))); ms.append(z2(ellipsoid((0.07, 0.07, 0.02), (0.40, 0.82, zf + 0.06), 10, 5, color=hexc("#C9973A"))))
    for i, (r, d, hh) in enumerate(((1.02, 0.86, 0.10), (0.80, 0.46, 0.20))):
        s = lathe([(0, 0), (r, 0.0), (r, hh * 0.7), (r - 0.05, hh), (0, hh)], 22, color=STONE); s.transform(T(0, -0.02 + 0.0 * i, zf + 0.10) @ S(1, 1, d / r)); ms.append(z2(s))
    mat = rbox(0.86, 0.022, 0.46, 0.01, 1, color=hexc("#E98B77"), center=(0, 0.195, zf + 0.36)); ms.append(z2(mat)); ms.append(z2(rbox(0.70, 0.024, 0.32, 0.01, 1, color=hexc("#FFE3BD"), center=(0, 0.197, zf + 0.36))))
    return ms


def round_window(M, r=0.36, box=True, seed=0):
    ms = []; a = np.linspace(0, 2 * np.pi, 21); fr = sweep(np.stack([np.cos(a) * r, np.sin(a) * r, np.zeros(21)], 1), 0.062, 6, color=WOOD_L, caps=False); ms.append(z2(fr))
    gl = disc(r, 24, 0, color=hexc("#9ED8EE")); gl.transform(Rx(90)); gl.c[:, :3] = mixc(hexc("#7FC2E6"), hexc("#D7F2FB"), np.clip(gl.v[:, 1] / r * 0.5 + 0.5, 0, 1)); gl.translate(0, 0, -0.005); ms.append(z2(gl, 0, 1.0))
    ms.append(z2(rbox(0.034, 2 * r, 0.034, 0.01, 1, color=WOOD_L))); ms.append(z2(rbox(2 * r, 0.034, 0.034, 0.01, 1, color=WOOD_L)))
    for s in (-1, 1):
        ac = np.linspace(-np.pi / 2, np.pi / 2, 9); half = [(np.cos(q) * r * 0.98, np.sin(q) * r * 1.02) for q in ac]; sh = extrude(half, 0.045, color=WHITE, bevel=0.0); sh.transform(T(s * (r + 0.085), 0, 0.02) @ Ry(0 if s > 0 else 180)); ms.append(z2(sh, 3)); h_ = star_mesh(0.055, 0.028, 0.03, color=hexc("#FFF3D0")); h_.transform(T(s * (r + 0.085 + r * 0.42), 0, 0.055)); ms.append(z2(h_))
    if box:
        bx = rbox(0.92, 0.19, 0.24, 0.04, 2, color=WOOD, center=(0, -r - 0.17, 0.14)); ms.append(z2(bx)); rng = np.random.default_rng(seed); cols = [hexc(c) for c in ("#FF8FA6", "#FFD35C", "#FFFFFF", "#C9A2F5")]
        for i in range(6):
            f = flower_head("rond", 0.095); f.transform(T(-0.36 + i * 0.144, -r - 0.015 + rng.uniform(-0.01, 0.055), 0.16 + rng.uniform(-0.05, 0.08)) @ Rx(48) @ Ry(rng.uniform(0, 90))); p_ = f.uv2[:, 0] > 0.5; f.c[p_, :3] = cols[int(rng.integers(4))]; ms.append(z2(f))
        for i in range(13):
            q = -0.42 + i * 0.07; lf = ellipsoid((0.030, 0.012, 0.070), (0, 0, 0), 6, 3, color=mixc(hexc("#4E9A50"), hexc("#8CCB62"), np.array([rng.uniform()]))[0]); lf.transform(T(q, -r - 0.06, 0.22) @ Rx(42 + rng.uniform(-20, 20)) @ Ry(rng.uniform(-40, 40))); ms.append(z2(lf))
    for m in ms: m.transform(M)
    return ms


def dormer():
    """Lucarne en croissant de lune."""
    ms = []; body = sdf_mesh(lambda p: smax(smin(sd_capsule(p, (0, 0, -0.9), (0, 0, 0.42), 0.46), sd_box(p, (0, -0.25, -0.24), (0.42, 0.25, 0.66), 0.05), 0.05), p[:, 2] - F32(0.44), 0.02), (-0.5, -0.55, -1.0), (0.5, 0.5, 0.5), 0.045, 300, "objet", WHITE); ms.append(z2(body, 2))
    a = np.linspace(-0.15, np.pi + 0.15, 17); hood = sweep(np.stack([np.cos(a) * 0.50, np.sin(a) * 0.50, np.full(17, 0.40)], 1), 0.075, 7, color=hexc("#FFF6E6")); ms.append(z2(hood))
    for k in range(4):
        for i in range(7):
            q = (i + 0.5 * (k % 2)) * np.pi / 6.5; z = 0.30 - k * 0.21; n_ = np.array([np.cos(q), np.sin(q), 0]); e = ellipsoid((0.135, 0.030, 0.150), (0, 0, 0), 7, 3, color=np.array(WHITE) * (0.90 + 0.12 * ((i * 7 + k * 3) % 5) / 4)); e.transform(T(*(n_ * 0.485 + [0, 0, z])) @ frame_from(n_, (0, 0, 1)) @ Rx(6)); ms.append(z2(e, 1))
    # croissant lumineux
    t = np.linspace(0, 2 * np.pi, 41)[:-1]; o = np.stack([np.cos(t) * 0.25, np.sin(t) * 0.25], 1); V = []; m_ = 14
    out = [(np.cos(q) * 0.25, np.sin(q) * 0.25) for q in np.linspace(np.radians(52), np.radians(308), m_)]; inn = [(0.115 + np.cos(q) * 0.205, np.sin(q) * 0.205) for q in np.linspace(np.radians(74), np.radians(286), m_)]
    V = [(x, y, 0.0) for x, y in out] + [(x, y, 0.0) for x, y in inn]; F_ = [q for i in range(m_ - 1) for q in ([i, i + 1, m_ + i + 1], [i, m_ + i + 1, m_ + i])]
    cr = Mesh(V, F_); cr.n[:] = (0, 0, 1); nz = np.cross(cr.v[cr.f[:, 1]] - cr.v[cr.f[:, 0]], cr.v[cr.f[:, 2]] - cr.v[cr.f[:, 0]])[:, 2]; cr.f[nz < 0] = cr.f[nz < 0][:, ::-1]; cr.color(hexc("#FFE9A8")); cr.translate(-0.02, 0.02, 0.462); ms.append(z2(cr, 0, 1.0))
    dk = disc(0.36, 22, 0, color=WOOD); dk.transform(Rx(90)); dk.translate(0, 0.02, 0.452); ms.append(z2(dk))
    for m in ms: m.transform(T(0.02, 2.96, 1.74) @ Rx(-3))
    return ms


def chimney():
    ms = []; y = 3.0; rng = np.random.default_rng(6); x0, z0 = -1.18, -0.62
    for i in range(6):
        w = 0.62 - 0.012 * i; b = rbox(w, 0.235, w * 0.92, 0.045, 1, color=mixc(hexc("#C98A78"), hexc("#E3B09C"), np.array([rng.uniform()]))[0]); b.transform(T(x0 - 0.028 * i + rng.uniform(-0.02, 0.02), y + 0.22 * i, z0) @ Ry(rng.uniform(-7, 7))); ms.append(z2(b))
    cp = rbox(0.80, 0.12, 0.74, 0.04, 1, color=STONE); cp.translate(x0 - 0.17, y + 1.36, z0); pot = lathe([(0.17, 0), (0.20, 0.10), (0.16, 0.26), (0.19, 0.30), (0.14, 0.30), (0.13, 0.05)], 12, color=hexc("#C97B63")); pot.translate(x0 - 0.17, y + 1.40, z0)
    return ms + [z2(cp), z2(pot)], [x0 - 0.17, y + 1.78, z0]


def ivy():
    rng = np.random.default_rng(12); ms = []
    for x_, side in ((-1.95, -1), (1.98, 1)):
        for i in range(70):
            y = rng.uniform(0, 1) ** 1.35 * 2.0 + 0.10; a = np.arctan2(x_, 1.25) + rng.normal(0, 0.17) * (1.15 - y / 2.6); sx, sz = supel(np.array([a]), RX + 0.03, RZ + 0.03); p_ = np.array([sx[0], y, sz[0]]); n_ = np.array([sx[0] / RX ** 2, 0, sz[0] / RZ ** 2]); n_ /= np.linalg.norm(n_); s = rng.uniform(0.075, 0.125)
            lf = Mesh([(0, 0, 0), (-s * 0.72, -s * 0.62, 0.02), (0, -s * 1.5, 0.035), (s * 0.72, -s * 0.62, 0.02)], [[0, 1, 2], [0, 2, 3]]); lf.n[:] = (0, 0.25, 1); lf.color(mixc(hexc("#3E8650"), hexc("#86C062"), np.array([rng.uniform()]))[0]); R_ = np.eye(4); R_[:3, 2] = n_; R_[:3, 1] = (0, 1, 0); R_[:3, 0] = np.cross([0, 1, 0], n_); lf.transform(T(*(p_ + n_ * 0.045)) @ R_ @ Rz(rng.uniform(-40, 40)) @ Rx(-rng.uniform(5, 30))); ms.append(z2(lf))
    return ms


def house():
    ms = []
    wall = wall_shell(RX, RZ, [(0.02, 0.30), (0.055, 0.75), (0.045, 1.35), (0.0, 1.95), (-0.05, 2.32)]); wall.c[:, :3] *= (0.90 + 0.10 * np.clip((wall.v[:, 1] - 0.3) / 1.2, 0, 1))[:, None]; ms.append(z2(wall, 2))
    rng = np.random.default_rng(2)
    for row in range(2):                                                                     # soubassement en pierres rondes
        for i in range(27):
            a = (i + 0.5 * row + rng.uniform(-0.1, 0.1)) * 2 * np.pi / 27; x, z = supel(np.array([a]), RX + 0.07, RZ + 0.07)
            if abs(x[0]) < 0.72 and z[0] > 0: continue
            e = ellipsoid((0.275, 0.135, 0.15), (0, 0, 0), 7, 4, color=mixc(STONE_D, hexc("#DAD3DA"), np.array([rng.uniform()]))[0]); e.transform(T(x[0], 0.09 + 0.20 * row, z[0]) @ Ry(np.degrees(a))); ms.append(z2(e))
    ms.append(z2(wall_shell(RX, RZ, [(0.06, -0.12), (0.06, 0.36), (0.0, 0.38)], color=STONE_D)))
    # poutres apparentes
    for a in np.radians([28, -28, 62, -62, 118, -118, 152, -152, 180]):
        x, z = supel(np.array([a]), RX + 0.05, RZ + 0.05); b = rbox(0.15, 2.0, 0.12, 0.03, 1, color=WOOD, center=(0, 0, 0)); b.transform(T(x[0], 1.30, z[0]) @ Ry(np.degrees(np.arctan2(x[0] / RX ** 2, z[0] / RZ ** 2)))); ms.append(z2(b))
    q = np.linspace(0, 2 * np.pi, 45); x, z = supel(q, RX + 0.045, RZ + 0.045); P = np.stack([x, np.full(45, 1.98), z], 1); P[-1] = P[0]; ms.append(z2(sweep(P, 0.085, 6, color=WOOD, caps=False)))
    rf, tip = roof(); ms += rf + lantern(tip) + door() + dormer(); ch, smoke = chimney(); ms += ch
    for x, sd in ((-1.42, 1), (1.42, 2)):
        a = np.arctan2(x, 1.75); sx, sz = supel(np.array([a]), RX + 0.07, RZ + 0.07); n_ = np.degrees(np.arctan2(sx[0] / RX ** 2.4, sz[0] / RZ ** 2.4)) * 0.62; ms += round_window(T(sx[0] * 0.985, 1.22, sz[0]) @ Ry(n_), 0.35, True, sd)
    for s in (-1, 1): ms += round_window(T(s * (RX + 0.075), 1.25, -0.25) @ Ry(90 * s), 0.34, False)
    ms += ivy()
    # lanterne murale pres de la porte
    for s in (1,):
        arm = sweep([(0.90 * s, 1.52, RZ + 0.02), (0.92 * s, 1.60, RZ + 0.16), (0.92 * s, 1.52, RZ + 0.27)], 0.020, 6, color=hexc("#5B4636"), n=6); g_ = ellipsoid((0.085, 0.105, 0.085), (0.92 * s, 1.36, RZ + 0.27), 10, 7, color=hexc("#FFE6A8")); t_ = lathe([(0.105, 0), (0.06, 0.055), (0.0, 0.08)], 10, color=hexc("#5B4636")); t_.translate(0.92 * s, 1.445, RZ + 0.27); ms += [z2(arm), z2(g_, 0, 1.0), z2(t_)]
    m = merge(ms, "objet")
    vertex_ao([m], 28, 1.1, 0.85, ground=0.0)
    glow = m.uv2[:, 1] > 0.5; m.c[glow, 3] = 1.0
    return m, dict(lanterne=[float(tip[0]), float(tip[1] - 0.66), float(tip[2])], fumee=smoke, porte=[0.0, 0.2, RZ + 0.1])


def mailbox():
    ms = [z2(sweep([(0, -0.1, 0), (0.02, 0.45, 0), (0, 0.80, 0)], [0.055, 0.045, 0.05], 7, color=WOOD, n=5))]
    b = sdf_mesh(lambda p: smin(sd_box(p, (0, 0.92, 0), (0.15, 0.10, 0.21), 0.03), sd_capsule(p, (0, 1.0, -0.17), (0, 1.0, 0.17), 0.145), 0.02), (-0.2, 0.78, -0.35), (0.2, 1.2, 0.35), 0.02, 300, "objet", WHITE); ms.append(z2(b, 1)); ms.append(z2(rbox(0.20, 0.022, 0.012, 0.004, 1, color=hexc("#4A3A4F"), center=(0, 1.0, 0.312)))); s = star_mesh(0.052, 0.027, 0.03, color=hexc("#FFD35C")); s.transform(T(0, 0.90, 0.232)); ms.append(z2(s))
    ms.append(z2(sweep([(0.155, 0.95, 0.05), (0.175, 1.18, 0.05)], 0.012, 5, color=hexc("#F27C5E"), n=2))); ms.append(z2(rbox(0.012, 0.075, 0.12, 0.005, 1, color=hexc("#F27C5E"), center=(0.176, 1.18, 0.10))))
    m = merge(ms, "objet"); vertex_ao([m], 20, 0.5, 0.7, ground=0.0); return m


def shadow_proxy():
    """Volume tres simple, glisse sous la surface : lui seul projette l'ombre de la maison."""
    na, V, I = 14, [], []
    A = np.linspace(0, 2 * np.pi, na, endpoint=False)
    def ring(pts): V.extend(pts); return len(V) - na
    prev = None
    for y in (-0.1, 2.3):
        x, z = supel(A, RX - 0.03, RZ - 0.03); r = ring([(x[k], y, z[k]) for k in range(na)])
        if prev is not None:
            for k in range(na): a, b = prev + k, prev + (k + 1) % na; c, d = r + k, r + (k + 1) % na; I += [(a, b, d), (a, d, c)]
        prev = r
    n = 40; C = bezier(TIP, n); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; t = L / L[-1]
    kr = np.interp(t, [0, 0.07, 0.18, 0.32, 0.46, 0.60, 0.74, 0.88, 1.0], [1.30, 1.16, 0.90, 0.63, 0.43, 0.29, 0.195, 0.125, 0.055])
    tan = np.gradient(C, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True); side0 = np.array([0, 0, 1.0]); prev = None
    for i in range(n):
        z = side0 - tan[i] * np.dot(side0, tan[i]); z /= np.linalg.norm(z); x = np.cross(tan[i], z); side0 = z
        if x[0] < 0: x = -x
        if i % 3 and i != n - 1: continue
        k = max(0.02, kr[i] - 0.03); sx, sz = supel(A, RX * k, RZ * k, np.interp(t[i], [0, 0.35, 0.6], [3.0, 2.3, 2.0])); r = ring([tuple(C[i] + x * sx[q] + z * sz[q]) for q in range(na)])
        if prev is not None:
            for q in range(na): a, b = prev + q, prev + (q + 1) % na; c, d = r + q, r + (q + 1) % na; I += [(a, b, d), (a, d, c)]
        else:
            for q in range(1, na - 1): I.append((r, r + q + 1, r + q))
        prev = r
    m = Mesh(np.array(V, F32), np.array(I, np.uint32)); m.mat = "objet"; return m


# --- la maison grandit : une piece de plus se voit toujours de dehors ---------------------------------

def bonnet(rx, rz, tip, x, z, h, windows=(), star=True, seed=3):
    """Petite aile ronde coiffee du meme bonnet que la maison."""
    global RX, RZ, TIP
    keep = RX, RZ, TIP; RX, RZ, TIP = rx, rz, tip; ms = []
    try:
        wall = wall_shell(rx, rz, [(0.02, 0.24), (0.04, h * 0.45), (0.02, h * 0.8), (-0.03, h)], 34, 2.4); wall.c[:, :3] *= (0.90 + 0.10 * np.clip((wall.v[:, 1] - 0.3) / 1.0, 0, 1))[:, None]; ms.append(z2(wall, 2))
        ms.append(z2(wall_shell(rx, rz, [(0.06, -0.14), (0.06, 0.26), (0.0, 0.28)], 34, 2.4, color=STONE_D)))
        rng = np.random.default_rng(seed); n = int(11 * rx + 4)
        for i in range(n):
            a = (i + rng.uniform(-0.1, 0.1)) * 2 * np.pi / n; q, w = supel(np.array([a]), rx + 0.06, rz + 0.06, 2.4); e = ellipsoid((0.21, 0.13, 0.12), (0, 0, 0), 7, 4, color=mixc(STONE_D, hexc("#DAD3DA"), np.array([rng.uniform()]))[0]); e.transform(T(q[0], 0.10, w[0]) @ Ry(np.degrees(a))); ms.append(z2(e))
        q = np.linspace(0, 2 * np.pi, 35); a, b = supel(q, rx + 0.03, rz + 0.03, 2.4); P = np.stack([a, np.full(35, h - 0.12), b], 1); P[-1] = P[0]; ms.append(z2(sweep(P, 0.065, 6, color=WOOD, caps=False)))
        rf, top = roof(); ms += rf
        pom = ellipsoid(0.12, top + np.array([0, 0.0, 0]), 10, 7, color=hexc("#FFF6E6")); ms.append(z2(pom))
        if star:
            st = star_mesh(0.15, 0.078, 0.10, color=hexc("#FFE08A")); st.transform(T(top[0], top[1] - 0.24, top[2])); ms.append(z2(st, 0, 1.0))
        for deg, y, r, box in windows:
            a = np.radians(deg); sx, sz = supel(np.array([a]), rx + 0.05, rz + 0.05, 2.4); ms += round_window(T(sx[0], y, sz[0]) @ Ry(deg), r, box, seed)
    finally:
        RX, RZ, TIP = keep
    for m in ms: m.transform(T(x, 0, z))
    return ms


def growth():
    """Ce qui s'ajoute a la maison a chaque niveau de travaux."""
    out = {}
    # 2 : le salon s'arrondit a gauche
    out[2] = bonnet(1.00, 1.12, [(0, 1.16, 0), (0, 1.62, 0), (-0.05, 2.02, -0.02), (-0.24, 2.42, -0.04), (-0.56, 2.60, -0.05), (-0.86, 2.48, -0.05), (-0.98, 2.18, -0.05)], -2.98, -0.25, 1.36, [(-22, 0.82, 0.25, False), (-90, 0.82, 0.24, False)], seed=3)
    # 3 : la cuisine et son tuyau a droite
    ms = bonnet(0.94, 1.02, [(0, 1.10, 0), (0, 1.52, 0), (0.05, 1.90, -0.02), (0.22, 2.26, -0.04), (0.50, 2.42, -0.05), (0.76, 2.30, -0.05), (0.88, 2.04, -0.05)], 2.98, -0.35, 1.30, [(24, 0.80, 0.24, False), (90, 0.80, 0.22, False)], seed=5)
    ms.append(z2(sweep([(3.05, 1.6, -0.85), (3.05, 2.55, -0.85)], 0.095, 8, color=hexc("#8C8494"), n=2))); cap_ = lathe([(0.20, 0), (0.10, 0.10), (0.0, 0.13)], 12, color=hexc("#C97B63")); cap_.translate(3.05, 2.66, -0.85); ms.append(z2(cap_)); ms.append(z2(ring_band(0.115, 0.05, hexc("#C97B63"), (3.05, 2.20, -0.85))))
    out[3] = ms
    # 4 : la lucarne de la chambre
    ms = dormer()
    for m in ms: m.transform(T(-0.30, 0.02, -0.02) @ S(1.12, 1, 1) @ Ry(-60))
    out[4] = ms
    # 5 : la salle de bain, avec son tonneau d'eau de pluie et sa gouttiere
    ms = []; bx, bz = 2.32, 1.62
    prof = [(0.0, 0.0), (0.27, 0.0), (0.33, 0.24), (0.345, 0.42), (0.33, 0.60), (0.28, 0.82), (0.25, 0.82), (0.25, 0.74), (0.0, 0.74)]
    b = lathe(prof, 18, color=WOOD_L); g = np.floor((np.arctan2(b.v[:, 0], b.v[:, 2]) + np.pi) / (2 * np.pi / 12)); b.c[:, :3] *= (0.88 + 0.12 * (g % 2))[:, None]; top_ = b.v[:, 1] > 0.735; inner = top_ & (np.hypot(b.v[:, 0], b.v[:, 2]) < 0.255) & (b.v[:, 1] < 0.76); b.c[inner, :3] = hexc("#8FD3EE"); b.translate(bx, 0.0, bz); ms.append(z2(b))
    for y in (0.17, 0.66): ms.append(z2(ring_band(0.318, 0.055, hexc("#6E6780"), (bx, y, bz))))
    ms.append(z2(sweep([(1.95, 1.98, 1.72), (2.12, 1.86, 1.80), (2.24, 1.50, 1.74), (2.30, 1.02, 1.64)], 0.055, 7, color=hexc("#C97B63"), n=12)))
    out[5] = ms
    # 6 : la tourelle du bureau, derriere
    out[6] = bonnet(0.80, 0.80, [(0, 3.10, 0), (0, 3.62, 0), (-0.05, 4.20, -0.02), (-0.24, 4.78, -0.04), (-0.58, 5.06, -0.05), (-0.90, 4.92, -0.05), (-1.04, 4.56, -0.05)], -1.72, -2.06, 3.30, [(-60, 2.45, 0.24, False), (180, 1.2, 0.22, False), (-125, 1.9, 0.22, False)], seed=7)
    # 7 : la trappe de la cave
    ms = []; M = T(-2.62, 0, 1.86) @ Ry(-34)
    f = sdf_mesh(lambda p: sd_box(p, (0, 0.13, 0), (0.56, 0.17, 0.44), 0.06), (-0.7, -0.1, -0.6), (0.7, 0.4, 0.6), 0.05, 200, "objet", STONE); ms.append(z2(f))
    for s in (-1, 1):
        d = rbox(0.44, 0.06, 0.76, 0.02, 1, color=WHITE); g = np.floor((d.v[:, 0] + 0.22) / 0.148); d.c[:, :3] *= (0.86 + 0.14 * (g % 2))[:, None]; d.transform(T(s * 0.232, 0.335, 0) @ Rx(7)); ms.append(z2(d, 3))
        for k in (-0.24, 0.24): ms.append(z2(rbox(0.38, 0.022, 0.05, 0.008, 1, color=hexc("#5B4636")).transform(T(s * 0.232, 0.375 - k * 0.12, k) @ Rx(7)) or z2(rbox(0.01, 0.01, 0.01, 0.002, 1, color=WHITE))))
        an = np.linspace(0, 2 * np.pi, 13); ms.append(z2(sweep(np.stack([s * 0.07 + np.cos(an) * 0.045, np.full(13, 0.39), 0.16 + np.sin(an) * 0.045], 1), 0.012, 5, color=hexc("#F6C453"), caps=False)))
    for m in ms: m.transform(M)
    out[7] = [m for m in ms if m is not None]
    # 8 : guirlande d'etoiles sous le bord du bonnet, et petite girouette sur la cheminee
    ms = []; n = 26; a = np.linspace(0, 2 * np.pi, n * 4 + 1); x, z = supel(a, RX * 1.30 + 0.10, RZ * 1.30 + 0.10); y = 1.88 - 0.10 * np.abs(np.sin(a * n / 2)); P = np.stack([x, y, z], 1); P[-1] = P[0]; ms.append(z2(sweep(P, 0.013, 4, color=hexc("#5B4636"), caps=False)))
    for i in range(n):
        q = (i + 0.5) * 2 * np.pi / n; x, z = supel(np.array([q]), RX * 1.30 + 0.10, RZ * 1.30 + 0.10); st = star_mesh(0.082, 0.043, 0.055, color=[hexc("#FFE08A"), hexc("#FFB8A0"), hexc("#BFE3FF")][i % 3]); st.transform(T(x[0], 1.71, z[0]) @ Ry(np.degrees(q))); ms.append(z2(st, 0, 1.0))
    gx, gz = -1.35, -0.62; ms.append(z2(sweep([(gx, 4.60, gz), (gx, 5.35, gz)], 0.02, 5, color=hexc("#5B4636"), n=2))); st = star_mesh(0.17, 0.085, 0.05, color=hexc("#F6C453")); st.transform(T(gx, 5.45, gz)); ms.append(z2(st, 0, 0.0)); ar = rbox(0.62, 0.03, 0.03, 0.01, 1, color=hexc("#F6C453"), center=(gx, 5.12, gz)); ms.append(z2(ar))
    out[8] = ms
    res = {}
    for k, ms in out.items():
        m = merge(ms, "objet"); vertex_ao([m], 22, 0.9, 0.8, ground=0.0); g = m.uv2[:, 1] > 0.5; m.c[g, 3] = 1.0; res["plus%d" % k] = m
    return res


def ring_band(r, h, color, at):
    m = lathe([(r - 0.012, 0.0), (r, 0.01), (r, h - 0.01), (r - 0.012, h)], 18, color=color); m.translate(*at); return m


def main():
    if "plus" in sys.argv:
        print("maison_plus", save_static(os.path.join(OUT, "maison_plus.glb"), growth())); return
    m, info = house(); mb = mailbox()
    print("maison", save_static(os.path.join(OUT, "maison.glb"), {"maison": m, "boite_lettres": mb, "maison_ombre": shadow_proxy()}), info)
    import json
    json.dump(info, open(os.path.join(OUT, "..", "..", "data", "maison_points.json"), "w"))


if __name__ == "__main__":
    main()
