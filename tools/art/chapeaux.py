"""Accessoires de la maison Boreal : chapeaux, lunettes et ailes ajoutes a la garde-robe.
Sortie : assets/models/avatar_plus.glb (memes reperes que avatar_head ; « dos_* » se place sur le buste)."""
import os
import numpy as np
from meshlib import *
from avatar import *
import avatar as A

OUT = A.OUT


def lathe(prof, n=36, wave=None, mat="cloth", col=MAIN, scale_z=0.96, cz=-0.004):
    """Surface de revolution autour de la tete, lissee."""
    an = np.linspace(0, 2 * np.pi, n + 1); rows = []
    for r, y in prof:
        dy = wave(an, r) if wave else 0.0
        rows.append(np.stack([np.sin(an) * r, np.full(n + 1, y) + dy, np.cos(an) * r * scale_z + cz], 1))
    U = np.stack([np.tile(an / (2 * np.pi), len(prof)) * 1.6, np.repeat(np.linspace(0, 0.6, len(prof)), n + 1)], 1)
    m = Mesh(np.concatenate(rows), grid_faces(len(prof), n + 1), uv=U, mat=mat); m.smooth_normals_by_position(); m.color(col)
    # normales vers l'exterieur
    c = m.v - np.array([0, m.v[:, 1].mean(), cz]); k = (m.n * c).sum(1).mean()
    if k < 0:
        m.f = m.f[:, ::-1]; m.n = -m.n
    return m


def ring_at(r, y, w, h, col=TRIM, n=33, sz=0.96, cz=-0.004):
    a = np.linspace(0, 2 * np.pi, n)
    return sweep(np.stack([np.sin(a) * r, np.full(n, y), np.cos(a) * r * sz + cz], 1), 1.0, 4, "cloth", col, caps=False, section=[(-w, -h), (w, -h), (w, h), (-w, h)])


def star_on(x, y, z, R=0.030, ry=0.0, col=LIGHT):
    s = A.star_mesh(R, R * 0.5, 0.016, color=col); s.transform(T(x, y, z) @ Ry(ry)); return s


def haut_de_forme():
    body = lathe([(0.001, 1.235), (0.12, 1.236), (0.188, 1.232), (0.198, 1.220), (0.192, 1.12), (0.186, 1.03), (0.196, 0.968), (0.212, 0.956)])
    brim = lathe([(0.190, 0.962), (0.250, 0.958), (0.305, 0.968), (0.318, 0.978), (0.312, 0.966), (0.250, 0.946), (0.185, 0.948)])
    return [body, brim, ring_at(0.195, 0.995, 0.005, 0.024), star_on(0.0, 0.997, 0.196)]


def beret():
    def d(p):
        q = p - np.array([0.026, 0.0, -0.010], F32)
        return smax(sd_ellipsoid(q, (0, 1.000, 0), (0.262, 0.098, 0.250)), -(p[:, 1] - F32(0.952) - p[:, 0] * F32(0.10)), 0.016)
    m = sdf_mesh(d, (-0.27, 0.90, -0.28), (0.32, 1.12, 0.27), 0.009, 1200, "cloth", MAIN)
    a = np.linspace(0, 2 * np.pi, 33)
    rim = sweep(np.stack([np.sin(a) * 0.228, 0.950 + np.sin(a) * 0.022, np.cos(a) * 0.214 - 0.002], 1), 0.015, 7, "cloth", TRIM, caps=False)
    stem = sweep(bezier([(0.030, 1.090, -0.010), (0.034, 1.118, -0.012), (0.048, 1.132, -0.018)], 5), 0.009, 6, "cloth", TRIM)
    return [m, rim, stem]


def sorcier():
    cone = sdf_mesh(lambda p: smax(sd_tube(p, [(0, 0.95, -0.004), (0.0, 1.10, -0.012), (0.035, 1.235, -0.040), (0.120, 1.330, -0.075), (0.205, 1.335, -0.090)], [0.212, 0.142, 0.082, 0.040, 0.012], 18), -(p[:, 1] - F32(0.945)), 0.010),
                    (-0.26, 0.92, -0.26), (0.26, 1.40, 0.25), 0.010, 1500, "cloth", MAIN)
    wave = lambda an, r: 0.020 * np.cos(an * 3 + 0.5) * max(0.0, (r - 0.2) / 0.17)
    brim = lathe([(0.195, 0.958), (0.26, 0.950), (0.33, 0.938), (0.372, 0.930), (0.366, 0.920), (0.32, 0.924), (0.25, 0.934), (0.185, 0.944)], 48, wave)
    tip = star_on(0.222, 1.312, -0.092, 0.040, 25)
    return [cone, brim, ring_at(0.207, 0.985, 0.005, 0.022), star_on(0, 0.987, 0.207, 0.034), tip]


def couronne_or():
    ms = [lathe([(0.156, 1.030), (0.160, 1.034), (0.168, 1.085), (0.172, 1.092), (0.165, 1.092), (0.158, 1.082), (0.150, 1.034), (0.156, 1.030)], 32)]
    for k in range(7):
        a = np.radians(k * 360 / 7)
        x, z = np.sin(a), np.cos(a)
        sp = sweep(np.array([(x * 0.168, 1.080, z * 0.161 - 0.004), (x * 0.176, 1.120, z * 0.169 - 0.004), (x * 0.183, 1.152, z * 0.176 - 0.004)]), 1.0, 8, "cloth", MAIN, section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.018, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.018], 1))
        # pointe : on resserre l'extremite
        top = sp.v[:, 1] > 1.14; sp.v[top] = np.array([x * 0.183, 1.150, z * 0.176 - 0.004]) + (sp.v[top] - np.array([x * 0.183, 1.150, z * 0.176 - 0.004])) * 0.35
        ms += [sp, ellipsoid((0.014,) * 3, (x * 0.184, 1.160, z * 0.177 - 0.004), 9, 6, "cloth", LIGHT)]
        b = np.radians(k * 360 / 7 + 180 / 7)
        ms.append(ellipsoid((0.011, 0.011, 0.008), (np.sin(b) * 0.168, 1.060, np.cos(b) * 0.161 - 0.004), 8, 5, "cloth", TRIM))
    ms.append(star_on(0, 1.062, 0.168, 0.026, 0, TRIM))
    return ms


def casque():
    t = np.linspace(-1.42, 1.42, 25)
    arc = np.stack([np.sin(t) * 0.252, 0.842 + np.cos(t) * 0.262, np.full(25, -0.006)], 1)
    ms = [sweep(arc, 1.0, 8, "cloth", MAIN, section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.012, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.030], 1))]
    for s in (1, -1):
        ms.append(ellipsoid((0.030, 0.068, 0.062), (0.238 * s, 0.808, -0.004), 14, 9, "cloth", TRIM))
        ms.append(ellipsoid((0.026, 0.056, 0.051), (0.258 * s, 0.808, -0.004), 14, 9, "cloth", MAIN))
        st = A.star_mesh(0.030, 0.015, 0.012, color=LIGHT); st.transform(T(0.284 * s, 0.808, -0.004) @ Ry(90 * s)); ms.append(st)
    return ms


def oreilles_chat():
    t = np.linspace(-1.30, 1.30, 23)
    arc = np.stack([np.sin(t) * 0.243, 0.848 + np.cos(t) * 0.243, np.full(23, 0.012)], 1)
    ms = [sweep(arc, 0.010, 7, "cloth", MAIN)]
    for s in (1, -1):
        def ear(p, g=0.0):
            q = p.copy(); q[:, 2] = (q[:, 2] - F32(0.012)) * F32(1.9) + F32(0.012)
            return sd_tube(q, [(0.118 * s, 1.030, 0.012), (0.140 * s, 1.085, 0.012), (0.166 * s, 1.165, 0.012)], [0.060 - g, 0.046 - g, 0.010 - g * 0.3], 10)
        ms.append(sdf_mesh(lambda p: ear(p), (min(0.03 * s, 0.24 * s), 0.96, -0.06), (max(0.03 * s, 0.24 * s), 1.20, 0.08), 0.007, 420, "cloth", MAIN))
        inner = sdf_mesh(lambda p: smax(ear(p - np.array([0, 0, 0.016], F32), 0.018), -(p[:, 2] - F32(0.020)), 0.004), (min(0.03 * s, 0.24 * s), 0.96, -0.02), (max(0.03 * s, 0.24 * s), 1.20, 0.09), 0.006, 260, "cloth", TRIM)
        ms.append(inner)
    return ms


def bob():
    m = lathe([(0.001, 1.108), (0.10, 1.106), (0.172, 1.090), (0.212, 1.045), (0.228, 0.985), (0.234, 0.955), (0.275, 0.922), (0.322, 0.888), (0.330, 0.880), (0.318, 0.880), (0.268, 0.912), (0.226, 0.942)], 40)
    return [m, ring_at(0.232, 0.972, 0.005, 0.017)]


def lunettes_coeur():
    ms = []; a = np.linspace(0, 2 * np.pi, 29)
    for s in (1, -1):
        c = np.array([0.088 * s, 0.822]); x = 0.058 * np.sin(a) ** 3
        y = 0.0036 * (13 * np.cos(a) - 5 * np.cos(2 * a) - 2 * np.cos(3 * a) - np.cos(4 * a)) + 0.006
        z = 0.226 - 0.9 * (np.abs(x + c[0]) - 0.05).clip(0) ** 1.6
        ms.append(sweep(np.stack([c[0] + x, c[1] + y, z], 1), 0.0066, 6, "cloth", MAIN, caps=False))
        ms.append(sweep(bezier([(0.142 * s, 0.846, 0.208), (0.214 * s, 0.844, 0.120), (0.236 * s, 0.838, 0.0)], 8), 0.0052, 5, "cloth", MAIN))
    ms.append(sweep(bezier([(-0.034, 0.838, 0.228), (0, 0.846, 0.234), (0.034, 0.838, 0.228)], 6), 0.0050, 5, "cloth", MAIN))
    return ms


def ailes():
    """Quatre ailes de libellule : membrane claire, nervures et bord colore."""
    ms = []
    for s in (1, -1):
        for L, W, up, back in ((0.30, 0.105, 24, 24), (0.215, 0.085, -26, 30)):
            t = np.linspace(0, 2 * np.pi, 41)
            # goutte allongee, de l'attache (0) a la pointe (L)
            x = L * 0.5 * (1 - np.cos(t)); y = W * np.sin(t) * (0.32 + 0.68 * (x / L)) * (1 - 0.10 * (x / L) ** 4)
            zc = 0.030 * np.sin(np.pi * x / L)
            P = np.stack([x, y, zc], 1)
            C = np.stack([x, y * 0.0, zc + 0.004], 1)
            n = len(P); V = np.vstack([P, C]); F = []
            for i in range(n - 1):
                F += [[i, i + 1, n + i + 1], [i, n + i + 1, n + i]]
            F = np.array(F); F = np.vstack([F, F[:, ::-1] + 2 * n]); V = np.vstack([V, V - np.array([0, 0, 0.003])])
            m = Mesh(V, F, uv=np.c_[V[:, 0] * 2.2, V[:, 1] * 2.2], mat="cloth"); m.smooth_normals_by_position(); m.color(MAIN)
            rim = sweep(P[:-1], 0.0055, 5, "cloth", TRIM, caps=False)
            vein = sweep(np.stack([np.linspace(0.0, L * 0.94, 9), 0.012 * np.sin(np.linspace(0, 3.0, 9)), 0.030 * np.sin(np.pi * np.linspace(0, 0.94, 9)) + 0.004], 1), 0.0035, 4, "cloth", TRIM)
            for k in (m, rim, vein):
                M = T(0.022 * s, 0.475, -0.105) @ Ry(back if s > 0 else 180 - back) @ Rz(up)
                if s < 0:
                    M = T(0.022 * s, 0.475, -0.105) @ Ry(180 - back) @ Rz(up)
                k.transform(M); ms.append(k)
    ms.append(star_on(0, 0.475, -0.112, 0.026, 180))
    return ms


def main():
    g = GLB(); stats = {}
    off = -np.array([0, 0.625, 0])
    for k, v in {"hat_haut_de_forme": haut_de_forme, "hat_beret": beret, "hat_sorcier": sorcier, "hat_couronne_or": couronne_or, "hat_casque": casque, "hat_oreilles_chat": oreilles_chat, "hat_bob": bob, "acc_lunettes_coeur": lunettes_coeur, "dos_ailes": ailes}.items():
        ms = join(v())
        for m in ms:
            if not k.startswith("dos_"):
                m.translate(*off)
        stats[k] = sum(m.tris() for m in ms); g.node(k, g.mesh(k, ms))
    g.save(os.path.join(OUT, "avatar_plus.glb")); print(stats)


if __name__ == "__main__":
    main()
