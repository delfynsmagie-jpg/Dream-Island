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


# --- la Piste Etincelle : casques, bandeau, visiere, genouilleres, fusee dorsale
def _bol(haut=1.120, bas=0.912, avant=0.030, col=MAIN):
    """Casque rond : plus haut devant, pour degager les yeux."""
    w = lambda an, r: avant * np.cos(an) * np.clip((r - 0.10) / 0.14, 0, 1)
    k = (haut - bas) / 0.21; y = lambda q: haut - (1.120 - q) * k
    return lathe([(0.001, y(1.120)), (0.085, y(1.116)), (0.160, y(1.096)), (0.213, y(1.054)), (0.243, y(0.992)), (0.251, y(0.940)), (0.249, bas), (0.238, bas - 0.003), (0.232, bas + 0.020)], 40, w, col=col)


def _arete(x, col, r=0.013, y0=0.0):
    """Nervure qui passe du front a la nuque."""
    t = np.linspace(-1.12, 1.22, 19); R = 0.252 * np.sqrt(max(0.05, 1 - (x / 0.27) ** 2)); return sweep(np.stack([np.full(19, x) * (0.75 + 0.25 * np.cos(t)), 0.905 + y0 + np.cos(t) * 0.218 * np.sqrt(max(0.05, 1 - (x / 0.30) ** 2)), -np.sin(t) * R - 0.004], 1), 1.0, 6, "cloth", col, section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 6, endpoint=False)) * r * 1.5, np.sin(np.linspace(0, 2 * np.pi, 6, endpoint=False)) * r * 0.7], 1))


def _sangle():
    return [sweep(bezier([(0.246 * s, 0.925, 0.020), (0.243 * s, 0.840, 0.030), (0.196 * s, 0.742, 0.062), (0.0, 0.690, 0.110)], 12), 0.0075, 5, "cloth", LIGHT) for s in (1, -1)]


def casque_bol():
    return [_bol(), ring_at(0.2505, 0.940, 0.006, 0.014, TRIM), star_on(0, 1.000, 0.242, 0.034)] + [_arete(x, TRIM) for x in (-0.085, 0.0, 0.085)] + _sangle()


def casque_comete():
    """Profile pour la vitesse : une queue pointue et une bande centrale."""
    def fn(p):
        q = p.copy(); d = sd_ellipsoid(q, (0, 0.925, -0.010), (0.253, 0.200, 0.258)); d = smin(d, sd_tube(q, [(0, 0.985, -0.120), (0, 0.992, -0.250), (0, 0.990, -0.365)], [0.152, 0.102, 0.020], 10), 0.10)
        cut = (F32(0.925) - q[:, 1]) + F32(0.13) * q[:, 2]; return smax(d, cut, 0.012)
    m = sdf_mesh(fn, (-0.29, 0.86, -0.46), (0.29, 1.16, 0.28), 0.0105, 1500, "cloth", MAIN, ao=0.03); m.uv = np.c_[m.v[:, 0] * 2.2, m.v[:, 2] * 2.2]
    # les bandes suivent la surface, du front jusqu'au bout de la queue
    def bande(x, large, col, dy):
        P = []
        for z in np.linspace(0.212, -0.350, 23):
            lo, hi = 0.925 + 0.13 * z + 0.016, 1.30
            for _ in range(18):
                mid = (lo + hi) / 2
                if fn(np.array([[x * np.clip((z + 0.43) / 0.35, 0.15, 1), mid, z]], F32))[0] < 0: lo = mid
                else: hi = mid
            P.append((x * np.clip((z + 0.43) / 0.35, 0.15, 1), lo + dy, z))
        return sweep(np.array(P), 1.0, 4, "cloth", col, section=[(-large, -0.006), (large, -0.006), (large * 0.8, 0.004), (-large * 0.8, 0.004)])
    deco = [bande(0.0, 0.030, LIGHT, 0.004), bande(0.062, 0.010, TRIM, 0.002), bande(-0.062, 0.010, TRIM, 0.002)]
    v = sweep(np.stack([np.sin(np.linspace(-1.25, 1.25, 19)) * 0.250, np.full(19, 0.948), np.cos(np.linspace(-1.25, 1.25, 19)) * 0.246 - 0.004], 1), 0.010, 6, "cloth", TRIM); return [m, v] + deco + _sangle()


def casque_oreilles():
    ms = [_bol(), ring_at(0.2505, 0.940, 0.006, 0.014, TRIM)]
    for s in (1, -1):
        def ear(p, g=0.0):
            q = p.copy(); q[:, 2] = (q[:, 2] - F32(0.0)) * F32(1.7); return sd_tube(q, [(0.120 * s, 1.050, 0.0), (0.150 * s, 1.125, 0.0), (0.176 * s, 1.205, 0.0)], [0.068 - g, 0.050 - g, 0.012 - g * 0.3], 10)
        ms.append(sdf_mesh(lambda p: ear(p), (min(0.03 * s, 0.26 * s), 1.00, -0.07), (max(0.03 * s, 0.26 * s), 1.24, 0.07), 0.0075, 380, "cloth", MAIN)); ms.append(sdf_mesh(lambda p: smax(ear(p - np.array([0, 0, 0.018], F32), 0.020), -(p[:, 2] - F32(0.020)), 0.004), (min(0.03 * s, 0.26 * s), 1.00, -0.02), (max(0.03 * s, 0.26 * s), 1.24, 0.09), 0.0065, 220, "cloth", TRIM))
    return ms + [star_on(0, 1.000, 0.242, 0.030)] + _sangle()


def bandeau():
    a = np.linspace(0, 2 * np.pi, 41); y = 0.968 + 0.020 * np.cos(a); m = sweep(np.stack([np.sin(a) * 0.240, y, np.cos(a) * 0.232 - 0.004], 1), 1.0, 8, "cloth", MAIN, caps=False, section=np.stack([np.cos(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.013, np.sin(np.linspace(0, 2 * np.pi, 8, endpoint=False)) * 0.030], 1)); ms = [m, star_on(0, 0.990, 0.244, 0.032)]
    for s in (1, -1): ms.append(sweep(bezier([(0.012 * s, 0.948, -0.238), (0.050 * s, 0.900, -0.275), (0.075 * s, 0.820, -0.290)], 9), 1.0, 4, "cloth", TRIM, section=[(-0.004, -0.020), (0.004, -0.020), (0.004, 0.020), (-0.004, 0.020)]))
    ms.append(ellipsoid((0.030, 0.024, 0.022), (0, 0.948, -0.242), 9, 6, "cloth", TRIM)); return ms


def lunettes_piste():
    """Une visiere d'un seul tenant et sa sangle."""
    n = 21; t = np.linspace(-0.92, 0.92, n); V, F_ = [], []
    for k, (y, o) in enumerate(((0.806, 0.004), (0.816, 0.014), (0.862, 0.018), (0.908, 0.012), (0.916, 0.002))):
        for a in t: w = 1 - 0.35 * np.abs(a / 0.92) ** 4; yy = 0.862 + (y - 0.862) * w; V.append((np.sin(a) * (0.232 + o), yy, np.cos(a) * (0.226 + o) - 0.004))
    m = Mesh(np.array(V), grid_faces(5, n), mat="cloth"); m.recompute_normals()
    if (m.n[:, 2]).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(MAIN); ms = [m]
    for y, s in ((0.916, 1), (0.806, -1)): w = lambda a: 1 - 0.35 * np.abs(a / 0.92) ** 4; ms.append(sweep(np.array([(np.sin(a) * 0.240, 0.862 + (y - 0.862) * w(a), np.cos(a) * 0.234 - 0.004) for a in t]), 0.0085, 6, "cloth", TRIM))
    b = np.linspace(0.90, 2 * np.pi - 0.90, 29); ms.append(sweep(np.stack([np.sin(b) * 0.244, np.full(29, 0.862), np.cos(b) * 0.236 - 0.004], 1), 1.0, 4, "cloth", LIGHT, section=[(-0.004, -0.017), (0.004, -0.017), (0.004, 0.017), (-0.004, 0.017)]))
    ms.append(star_on(0.0, 0.0, 0.0, 0.016)); ms[-1].transform(T(0.150, 0.875, 0.196) @ Ry(40)); return ms


def fusee():
    """Deux petits reacteurs dans le dos, avec leurs flammes."""
    ms = []
    for s in (1, -1):
        p = lathe([(0.030, 0.0), (0.046, 0.012), (0.050, 0.060), (0.050, 0.150), (0.040, 0.190), (0.018, 0.222), (0.001, 0.232)], 14, scale_z=1.0, cz=0.0, col=MAIN); e = lathe([(0.024, -0.024), (0.038, -0.020), (0.030, 0.006)], 12, scale_z=1.0, cz=0.0, col=TRIM); fl = lathe([(0.001, -0.115), (0.016, -0.075), (0.024, -0.030), (0.001, -0.018)], 9, scale_z=1.0, cz=0.0, col=LIGHT); r = ring_at(0.051, 0.110, 0.004, 0.014, TRIM, 15, 1.0, 0.0)
        for m in (p, e, fl, r): m.translate(0.060 * s, 0.385, -0.170); ms.append(m)
        a = extrude([(0, 0), (0.060, -0.040), (0.060, 0.015), (0, 0.075)], 0.010, "cloth", TRIM, 0.002); a.transform(T(0.104 * s, 0.400, -0.170) @ (Ry(180) if s < 0 else np.eye(4))); ms.append(a)
    ms.append(rbox(0.110, 0.120, 0.040, 0.014, 2, "cloth", TRIM, (0, 0.490, -0.132))); ms.append(star_on(0, 0.490, -0.156, 0.030, 180)); return ms


def pads_genou():
    """Une coque et sa sangle, autour d'une articulation (l'os est a l'origine)."""
    c = ellipsoid((0.046, 0.054, 0.026), (0, 0, 0.044), 12, 8, "cloth", MAIN); d = ellipsoid((0.027, 0.033, 0.016), (0, 0.002, 0.060), 10, 6, "cloth", TRIM); s = star_on(0, 0.002, 0.074, 0.013); b = ring_at(0.050, 0.0, 0.003, 0.016, LIGHT, 17, 0.96, 0.002); return [c, d, s, b]


# --------------------------------------------------------------------------- les Etoffes du Ciel
def aureole():
    """Un anneau de lumiere qui flotte au-dessus de la tete, et trois etoiles qui le suivent."""
    a = np.linspace(0, 2 * np.pi, 41); P = np.stack([np.sin(a) * 0.150, 1.262 + 0.012 * np.cos(a), np.cos(a) * 0.140 - 0.020], 1); ms = [sweep(P, 0.0165, 9, "cloth", MAIN, caps=False), sweep(P + [0, 0.016, 0], 0.0070, 6, "cloth", LIGHT, caps=False)]
    for k, q in enumerate((0.5, 2.6, 4.7)): ms.append(star_on(np.sin(q) * 0.205, 1.262 + (0.030, -0.018, 0.012)[k], np.cos(q) * 0.190 - 0.020, (0.030, 0.022, 0.026)[k], np.degrees(q), TRIM))
    return ms


def corne():
    """Un bandeau, deux petites oreilles, et une corne torsadee au milieu du front."""
    ms = bandeau()[:1]; b0, b1 = np.array([0, 1.000, 0.205]), np.array([0, 1.235, 0.290]); u = (b1 - b0) / np.linalg.norm(b1 - b0); e1 = np.array([1.0, 0, 0]); e2 = np.cross(u, e1); L = np.linalg.norm(b1 - b0); ms.append(sweep(np.array([b0 - u * 0.03, b0 + u * L * 0.5, b1]), np.array([0.036, 0.024, 0.004]), 10, "cloth", LIGHT))
    t = np.linspace(0, 1, 50); q = t * 2 * np.pi * 4; r = 0.035 * (1 - t) + 0.004; ms.append(sweep(np.stack([b0 + u * L * t_ + e1 * np.cos(q_) * r_ + e2 * np.sin(q_) * r_ for t_, q_, r_ in zip(t, q, r)]), np.linspace(0.0115, 0.003, 50), 5, "cloth", TRIM))
    for s_ in (1, -1):
        e = lambda p, g=0.0: sd_tube((p - np.array([0, 0, 0.0], F32)) * np.array([1, 1, 1.6], F32), [(0.135 * s_, 1.020, 0.0), (0.168 * s_, 1.090, 0.0), (0.185 * s_, 1.160, 0.0)], [0.050 - g, 0.040 - g, 0.008], 9)
        ms.append(sdf_mesh(lambda p: e(p), (min(0.05 * s_, 0.25 * s_), 0.95, -0.06), (max(0.05 * s_, 0.25 * s_), 1.19, 0.06), 0.0075, 320, "cloth", MAIN))
    return ms


def couronne_lune():
    """Un diademe : un grand croissant dresse, des perles et des etoiles sur le tour."""
    ms = [ring_at(0.214, 0.992, 0.007, 0.012, MAIN)]; q = np.linspace(-2.15, 2.15, 19); P = [(np.cos(t) * 0.105, np.sin(t) * 0.105) for t in q] + [(np.cos(t) * 0.086 + 0.044, np.sin(t) * 0.086) for t in q[::-1]]; m = extrude(P, 0.022, "cloth", LIGHT, 0.005); m.transform(T(0, 1.108, 0.196) @ Rx(-10) @ Rz(90)); ms.append(m); ms.append(star_on(0, 1.140, 0.196, 0.034, 0, TRIM))
    for k in range(1, 8):
        a = np.radians(-100 + k * 25) if k != 4 else None
        if a is None: continue
        x, z = np.sin(a) * 0.216, np.cos(a) * 0.207 - 0.004; h = 0.050 - 0.010 * abs(k - 4) + 0.020; ms += [sweep(np.array([(x, 0.998, z), (x * 1.02, 0.998 + h, z * 1.02)]), np.array([0.0065, 0.0045]), 6, "cloth", MAIN), ellipsoid((0.0135,) * 3, (x * 1.03, 1.004 + h, z * 1.03), 9, 6, "cloth", TRIM if k % 2 else LIGHT)]
    return ms


def chapeau_nuage():
    """Un nuage pose de travers sur la tete, une etoile et trois gouttes de lumiere qui pendent."""
    bo = [(np.sin(a) * 0.165, 1.030 + 0.016 * np.sin(a * 3), np.cos(a) * 0.155 - 0.010, 0.088) for a in np.arange(9) * 2 * np.pi / 9] + [(0.0, 1.105, -0.010, 0.140), (0.085, 1.135, 0.030, 0.088), (-0.080, 1.120, -0.035, 0.092), (0.010, 1.185, -0.010, 0.080)]
    def d(p):
        o = None
        for x, y, z, r in bo: e = sd_ellipsoid(p, (x, y, z), (r, r * 0.84, r)); o = e if o is None else smin(o, e, 0.030)
        return smax(o, -(sd_ellipsoid(p, (0, 0.860, -0.004), (0.216, 0.190, 0.206))), 0.010)
    ms = [sdf_mesh(d, (-0.29, 0.92, -0.29), (0.29, 1.30, 0.28), 0.0105, 1500, "cloth", MAIN), star_on(0.120, 1.130, 0.150, 0.042, 26, LIGHT)]
    for x, z, y in ((-0.180, 0.120, 0.890), (-0.225, 0.040, 0.862), (0.225, 0.045, 0.880)): ms += [sweep(np.array([(x, 1.000, z), (x * 1.05, y + 0.02, z * 1.05)]), 0.0026, 4, "cloth", TRIM), ellipsoid((0.012, 0.017, 0.012), (x * 1.055, y, z * 1.055), 8, 6, "cloth", TRIM)]
    return ms


def ailes_nuage():
    """De grandes ailes de plumes, ouvertes, dessinees plume par plume."""
    ms = []
    for s_ in (1, -1):
        for rang, (n, L0, L1, w, dz, col) in enumerate(((8, 0.44, 0.24, 0.046, 0.0, MAIN), (6, 0.27, 0.16, 0.042, -0.014, TRIM), (4, 0.15, 0.10, 0.038, -0.026, LIGHT))):
            for k in range(n):
                t = k / (n - 1); a = np.radians(66 - 98 * t); L = L0 + (L1 - L0) * t; o = np.array([0.055 + 0.150 * (1 - t) ** 1.2 * (1 if rang == 0 else 0.8), 0.500 + 0.105 * np.sin((1 - t) * 1.9), -0.172 + dz - 0.0015 * k]); P = [(0, -0.010), (L * 0.35, -w * 0.75), (L * 0.75, -w), (L * 0.95, -w * 0.55), (L, 0.0), (L * 0.93, w * 0.45), (L * 0.6, w * 0.65), (0, 0.012)]
                f = extrude(P, 0.009, "cloth", col, 0.003); f.transform(T(*o) @ Ry(-16) @ Rz(np.degrees(a)))
                if s_ < 0: f.v = f.v * np.array([-1, 1, 1], f.v.dtype); f.n = f.n * np.array([-1, 1, 1], f.n.dtype); f.f = f.f[:, ::-1]
                ms.append(f)
        ms.append(sweep(np.array([(0.030 * s_, 0.480, -0.150), (0.085 * s_, 0.560, -0.180), (0.180 * s_, 0.640, -0.190), (0.260 * s_, 0.640, -0.200)]), np.array([0.026, 0.026, 0.022, 0.010]), 7, "cloth", MAIN))
    return ms


def cape_nuit():
    """Une cape qui descend jusqu'aux mollets, nouee par une etoile."""
    n, r = 25, 13; ms = []
    for face in (1, -1):
        V = []; U = []
        for i in range(r):
            t = i / (r - 1); y = 0.592 - 0.400 * t; R_ = 0.118 + 0.118 * t ** 0.85; w = 1.42 + 0.10 * t
            for j in range(n): q = (j / (n - 1) * 2 - 1) * w; pli = 1 + 0.055 * t * np.cos(q * 7.0); V.append((np.sin(q) * (R_ + 0.014) * pli, y + 0.010 * t * np.cos(q * 7), -np.cos(q) * (R_ - 0.006) * pli - 0.030 - 0.045 * t - 0.006 * (face < 0))); U.append((j / (n - 1) * 1.6, t * 1.2))
        m = Mesh(np.array(V), grid_faces(r, n), uv=np.array(U), mat="cloth"); m.recompute_normals()
        if (m.n[:, 2].mean() < 0) != (face > 0): m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(MAIN if face > 0 else TRIM); ms.append(m)
    a = np.linspace(-1.55, 1.55, 23); ms.append(sweep(np.stack([np.sin(a) * 0.128, 0.598 + 0.010 * np.cos(a), -np.cos(a) * 0.112 - 0.028], 1), 0.020, 7, "cloth", TRIM)); ms.append(sweep(bezier([(0.128, 0.598, -0.028), (0.090, 0.588, 0.105), (0.0, 0.560, 0.142)], 9), 0.0075, 6, "cloth", LIGHT)); ms.append(sweep(bezier([(-0.128, 0.598, -0.028), (-0.090, 0.588, 0.105), (0.0, 0.560, 0.142)], 9), 0.0075, 6, "cloth", LIGHT)); ms.append(star_on(0, 0.556, 0.146, 0.030)); return ms


def main():
    g = GLB(); stats = {}
    off = -np.array([0, 0.625, 0])
    for k, v in {"hat_haut_de_forme": haut_de_forme, "hat_beret": beret, "hat_sorcier": sorcier, "hat_couronne_or": couronne_or, "hat_casque": casque, "hat_oreilles_chat": oreilles_chat, "hat_bob": bob, "acc_lunettes_coeur": lunettes_coeur, "dos_ailes": ailes, "hat_casque_bol": casque_bol, "hat_casque_comete": casque_comete, "hat_casque_oreilles": casque_oreilles, "hat_bandeau": bandeau, "acc_lunettes_piste": lunettes_piste, "dos_fusee": fusee, "pads_genou": pads_genou, "hat_aureole": aureole, "hat_corne": corne, "hat_couronne_lune": couronne_lune, "hat_nuage": chapeau_nuage, "dos_ailes_nuage": ailes_nuage, "dos_cape": cape_nuit}.items():
        ms = join(v())
        for m in ms:
            if not k.startswith(("dos_", "pads_")):
                m.translate(*off)
        stats[k] = sum(m.tris() for m in ms); g.node(k, g.mesh(k, ms))
    g.save(os.path.join(OUT, "avatar_plus.glb")); print(stats)


if __name__ == "__main__":
    main()
