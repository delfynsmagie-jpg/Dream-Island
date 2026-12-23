"""Island Crossing - petite boite a outils de modelisation procedurale.

Tout le contenu 3D du jeu est genere par du code (aucun modele achete ou copie) :
  * formes organiques douces par champs de distance (SDF) puis maillage + simplification,
  * formes construites (lathe, extrusion, balayage) pour les decors,
  * squelette commun "DreamRig" partage par les avatars et les habitants,
  * ecriture directe au format standard glTF binaire (.glb).

Convention : 1 unite = 1 metre, Y vers le haut, les personnages regardent vers +Z.
Couleurs de sommets en sRGB ; le canal alpha contient l'occlusion ambiante (1 = lumineux).
"""
from __future__ import annotations

import json
import struct

import numpy as np

F32 = np.float32


# --------------------------------------------------------------------------- couleurs
def hexc(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=F32)


def mixc(a, b, t):
    a, b = np.asarray(a, F32), np.asarray(b, F32)
    t = np.asarray(t, F32)
    if t.ndim == 1:
        t = t[:, None]
    return a * (1 - t) + b * t


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-12), 0, 1)
    return t * t * (3 - 2 * t)


# --------------------------------------------------------------------------- maillage
class Mesh:
    """Maillage simple : sommets, normales, UV, couleurs, triangles et poids de squelette."""

    def __init__(self, v, f, n=None, uv=None, c=None, mat="mat", uv2=None):
        self.v = np.asarray(v, F32).reshape(-1, 3)
        self.f = np.asarray(f, np.int64).reshape(-1, 3)
        self.n = np.asarray(n, F32).reshape(-1, 3) if n is not None else None
        self.uv = np.asarray(uv, F32).reshape(-1, 2) if uv is not None else np.zeros((len(self.v), 2), F32)
        self.uv2 = np.asarray(uv2, F32).reshape(-1, 2) if uv2 is not None else None
        if c is None:
            c = np.ones((len(self.v), 4), F32)
        c = np.asarray(c, F32)
        if c.ndim == 1:
            c = np.tile(c, (len(self.v), 1))
        if c.shape[1] == 3:
            c = np.concatenate([c, np.ones((len(c), 1), F32)], 1)
        self.c = c.copy()
        self.mat = mat
        self.j = None
        self.w = None
        if self.n is None:
            self.recompute_normals()

    # -- outils
    def copy(self):
        m = Mesh(self.v.copy(), self.f.copy(), self.n.copy(), self.uv.copy(), self.c.copy(), self.mat,
                 None if self.uv2 is None else self.uv2.copy())
        m.j = None if self.j is None else self.j.copy()
        m.w = None if self.w is None else self.w.copy()
        return m

    def recompute_normals(self):
        a, b, c = (self.v[self.f[:, i]] for i in range(3))
        fn = np.cross(b - a, c - a)
        n = np.zeros_like(self.v)
        for i in range(3):
            np.add.at(n, self.f[:, i], fn)
        self.n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
        return self

    def smooth_normals_by_position(self, tol=1e-4):
        """Normales lisses meme quand des sommets sont dupliques au meme endroit."""
        key = np.round(self.v / tol).astype(np.int64)
        _, inv = np.unique(key, axis=0, return_inverse=True)
        inv = inv.reshape(-1)
        a, b, c = (self.v[self.f[:, i]] for i in range(3))
        fn = np.cross(b - a, c - a)
        acc = np.zeros((inv.max() + 1, 3))
        for i in range(3):
            np.add.at(acc, inv[self.f[:, i]], fn)
        n = acc[inv]
        self.n = (n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)).astype(F32)
        return self

    def flat(self):
        """Duplique les sommets pour un rendu a facettes nettes."""
        idx = self.f.reshape(-1)
        a, b, c = (self.v[self.f[:, i]] for i in range(3))
        fn = np.cross(b - a, c - a)
        fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12
        m = Mesh(self.v[idx], np.arange(len(idx)).reshape(-1, 3), np.repeat(fn, 3, 0), self.uv[idx], self.c[idx], self.mat)
        return m

    def transform(self, M):
        M = np.asarray(M, np.float64)
        self.v = (self.v @ M[:3, :3].T + M[:3, 3]).astype(F32)
        N = np.linalg.inv(M[:3, :3]).T
        n = self.n @ N.T
        self.n = (n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)).astype(F32)
        if np.linalg.det(M[:3, :3]) < 0:
            self.f = self.f[:, ::-1]
        return self

    def translate(self, x=0, y=0, z=0):
        self.v = self.v + np.array([x, y, z], F32)
        return self

    def color(self, rgb, a=None):
        self.c[:, :3] = np.asarray(rgb, F32)[:3]
        if a is not None:
            self.c[:, 3] = a
        return self

    def tris(self):
        return len(self.f)

    def bounds(self):
        return self.v.min(0), self.v.max(0)


def merge(meshes, mat=None):
    meshes = [m for m in meshes if m is not None and len(m.f)]
    assert meshes, "rien a fusionner"
    off, V, N, U, C, FF = 0, [], [], [], [], []
    has_w = all(m.w is not None for m in meshes)
    has_u2 = any(m.uv2 is not None for m in meshes)
    U2 = []
    J, W = [], []
    for m in meshes:
        V.append(m.v); N.append(m.n); U.append(m.uv); C.append(m.c); FF.append(m.f + off)
        if has_u2:
            U2.append(m.uv2 if m.uv2 is not None else np.zeros((len(m.v), 2), F32))
        off += len(m.v)
        if has_w:
            J.append(m.j); W.append(m.w)
    r = Mesh(np.concatenate(V), np.concatenate(FF), np.concatenate(N), np.concatenate(U), np.concatenate(C),
             mat or meshes[0].mat, np.concatenate(U2) if has_u2 else None)
    if has_w:
        r.j, r.w = np.concatenate(J), np.concatenate(W)
    return r


# --------------------------------------------------------------------------- matrices
def T(x=0, y=0, z=0):
    M = np.eye(4); M[:3, 3] = (x, y, z); return M


def S(x=1, y=None, z=None):
    y = x if y is None else y
    z = x if z is None else z
    return np.diag([x, y, z, 1.0])


def Rx(d):
    a = np.radians(d); c, s = np.cos(a), np.sin(a); M = np.eye(4); M[1:3, 1:3] = [[c, -s], [s, c]]; return M


def Ry(d):
    a = np.radians(d); c, s = np.cos(a), np.sin(a); M = np.eye(4); M[0, 0] = c; M[0, 2] = s; M[2, 0] = -s; M[2, 2] = c; return M


def Rz(d):
    a = np.radians(d); c, s = np.cos(a), np.sin(a); M = np.eye(4); M[:2, :2] = [[c, -s], [s, c]]; return M


def frame_from(normal, up=(0, 1, 0)):
    """Matrice 3x3 dont la colonne Y suit `normal`."""
    y = np.asarray(normal, float); y = y / (np.linalg.norm(y) + 1e-12)
    u = np.asarray(up, float)
    if abs(np.dot(u, y)) > 0.98:
        u = np.array([0, 0, 1.0]) if abs(y[2]) < 0.9 else np.array([1.0, 0, 0])
    x = np.cross(u, y); x /= np.linalg.norm(x) + 1e-12
    z = np.cross(x, y)
    M = np.eye(4); M[:3, 0] = x; M[:3, 1] = y; M[:3, 2] = z
    return M


# --------------------------------------------------------------------------- SDF
def _p(x):
    return np.asarray(x, F32)


def sd_sphere(p, c, r):
    return np.linalg.norm(p - _p(c), axis=-1) - F32(r)


def sd_ellipsoid(p, c, r):
    r = _p(r)
    q = p - _p(c)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1.0) / (k1 + 1e-9)


def sd_capsule(p, a, b, ra, rb=None):
    """Capsule conique : rayon ra en a, rb en b."""
    rb = ra if rb is None else rb
    a, b = _p(a), _p(b)
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab + 1e-12), 0, 1)
    d = np.linalg.norm(p - (a + t[..., None] * ab), axis=-1)
    return d - (F32(ra) + (F32(rb) - F32(ra)) * t)


def sd_box(p, c, half, r=0.0, R=None):
    q = p - _p(c)
    if R is not None:
        q = q @ np.asarray(R, F32)
    h = _p(half) - F32(r)
    d = np.abs(q) - h
    out = np.linalg.norm(np.maximum(d, 0), axis=-1)
    ins = np.minimum(np.max(d, axis=-1), 0)
    return out + ins - F32(r)


def sd_torus(p, c, R, r, axis=1, scale=(1, 1, 1)):
    q = (p - _p(c)) / _p(scale)
    ax = [i for i in range(3) if i != axis]
    l = np.sqrt(q[..., ax[0]] ** 2 + q[..., ax[1]] ** 2) - F32(R)
    return np.sqrt(l * l + q[..., axis] ** 2) - F32(r)


def sd_plane(p, n, h):
    n = _p(n); n = n / np.linalg.norm(n)
    return p @ n - F32(h)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def bezier(pts, n=24):
    """Courbe lisse (Catmull-Rom) passant par les points donnes."""
    P = np.asarray(pts, float)
    if len(P) == 2:
        t = np.linspace(0, 1, n)[:, None]
        return P[0] * (1 - t) + P[1] * t
    Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    seg = len(P) - 1
    for u in np.linspace(0, seg, n):
        i = min(int(u), seg - 1); t = u - i
        p0, p1, p2, p3 = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                          + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return np.array(out)


def sd_tube(p, pts, radii, n=10, k=0.0):
    """Tube courbe a rayon variable (chaine de capsules coniques)."""
    C = bezier(pts, n + 1)
    rr = np.interp(np.linspace(0, 1, n + 1), np.linspace(0, 1, len(radii)), radii)
    d = None
    for i in range(n):
        s = sd_capsule(p, C[i], C[i + 1], rr[i], rr[i + 1])
        d = s if d is None else smin(d, s, k)
    return d


def sdf_mesh(fn, lo, hi, h=0.01, tris=2000, mat="mat", color=None, project=4, ao=None, pad=2):
    """Transforme un champ de distance en maillage lisse et leger."""
    from skimage.measure import marching_cubes
    import fast_simplification

    lo = np.asarray(lo, float) - pad * h
    hi = np.asarray(hi, float) + pad * h
    dims = np.ceil((hi - lo) / h).astype(int) + 1
    ax = [lo[i] + np.arange(dims[i]) * h for i in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(F32)
    vol = np.empty(dims, F32)
    # par tranches, pour limiter la memoire
    step = max(1, int(600000 // (dims[1] * dims[2])) or 1)
    for i in range(0, dims[0], step):
        vol[i:i + step] = fn(G[i:i + step].reshape(-1, 3)).reshape(G[i:i + step].shape[:3])
    v, f, _, _ = marching_cubes(vol, 0.0, spacing=(h, h, h), gradient_direction="ascent")
    v = v + lo
    if tris and len(f) > tris:
        v, f = fast_simplification.simplify(v.astype(F32), f.astype(np.int32), target_count=int(tris), agg=5.0)
    v = np.asarray(v, F32)
    eps = h * 0.75

    def grad(q):
        e = np.eye(3, dtype=F32) * eps
        return np.stack([fn(q + e[i]) - fn(q - e[i]) for i in range(3)], -1) / (2 * eps)

    for _ in range(project):
        g = grad(v)
        d = fn(v)
        v = v - (d / (np.sum(g * g, 1) + 1e-6))[:, None].clip(-h, h) * g
        v = v.astype(F32)
    n = grad(v)
    n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)
    # retire les triangles degeneres
    a, b, c = (v[f[:, i]] for i in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    f = f[area > 1e-10]
    m = Mesh(v, f, n, mat=mat)
    # orientation coherente avec les normales
    a, b, c = (v[m.f[:, i]] for i in range(3))
    fn_ = np.cross(b - a, c - a)
    flip = np.sum(fn_ * n[m.f[:, 0]], 1) < 0
    if flip.mean() > 0.5:
        m.f = m.f[:, ::-1]
    if color is not None:
        col = color(m.v, m.n) if callable(color) else np.tile(np.asarray(color, F32), (len(m.v), 1))
        m.c[:, :3] = col[:, :3]
    if ao:
        occ = np.zeros(len(m.v), F32); wsum = 0.0
        for i, dist in enumerate(np.linspace(0.15, 1.0, 5) * ao):
            wgt = 0.75 ** i; wsum += wgt
            occ += wgt * np.clip((dist - fn((m.v + m.n * dist).astype(F32))) / dist, 0, 1)
        m.c[:, 3] = np.clip(1.0 - 0.95 * occ / wsum, 0.25, 1)
    return m


# --------------------------------------------------------------------------- formes construites
def grid_faces(nu, nv, close_u=False, close_v=False, flip=False):
    f = []
    for i in range(nu if close_u else nu - 1):
        for j in range(nv if close_v else nv - 1):
            a = i * nv + j; b = ((i + 1) % nu) * nv + j
            c = ((i + 1) % nu) * nv + (j + 1) % nv; d = i * nv + (j + 1) % nv
            f += [[a, b, c], [a, c, d]] if not flip else [[a, c, b], [a, d, c]]
    return np.array(f)


def lathe(profile, seg=24, mat="mat", color=(1, 1, 1), rx=1.0, rz=1.0, smooth=True):
    """Revolution d'un profil [(rayon, y)...] autour de Y, du bas vers le haut."""
    P = np.asarray(profile, float)
    ang = np.linspace(0, 2 * np.pi, seg + 1)
    v, uv = [], []
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    L = L / max(L[-1], 1e-9)
    for a in ang:
        for k, (r, y) in enumerate(P):
            v.append([np.sin(a) * r * rx, y, np.cos(a) * r * rz]); uv.append([a / (2 * np.pi), L[k]])
    m = Mesh(v, grid_faces(seg + 1, len(P)), uv=uv, mat=mat)
    m.f = _drop_degenerate(m)
    m.smooth_normals_by_position()
    m.color(color)
    _fix_outward(m)
    if not smooth:
        m = m.flat()
    return m


def _drop_degenerate(m):
    a, b, c = (m.v[m.f[:, i]] for i in range(3))
    return m.f[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-10]


def _fix_outward(m):
    a, b, c = (m.v[m.f[:, i]] for i in range(3))
    vol = np.sum(np.cross(a, b) * c)
    if vol < 0:
        m.f = m.f[:, ::-1]; m.n = -m.n


def rbox(sx, sy, sz, r=0.03, seg=2, mat="mat", color=(1, 1, 1), center=(0, 0, 0)):
    """Boite a bords arrondis (chanfrein doux), dimensions totales sx, sy, sz."""
    r = min(r, sx / 2 - 1e-4, sy / 2 - 1e-4, sz / 2 - 1e-4)
    hs = np.array([sx, sy, sz]) / 2 - r
    ms = []
    n = 2 * seg + 2
    # sphere-cube : chaque face est une grille dont les bords sont arrondis
    for axis in range(3):
        for s in (-1, 1):
            u, w = [(1, 2), (2, 0), (0, 1)][axis]
            ts = []
            for k in range(seg + 1):
                a = np.pi / 4 * (1 - k / seg)
                ts.append((-1, -np.sin(a), np.cos(a)))
            for k in range(seg + 1):
                a = np.pi / 4 * k / seg
                ts.append((1, np.sin(a), np.cos(a)))
            v, nn = [], []
            for (su, au, _) in ts:
                for (sw, aw, _) in ts:
                    d = np.zeros(3)
                    d[u] = np.tan(np.arcsin(au)); d[w] = np.tan(np.arcsin(aw)); d[axis] = s
                    d /= np.linalg.norm(d)
                    pos = np.zeros(3)
                    pos[u] = su * hs[u]; pos[w] = sw * hs[w]; pos[axis] = s * hs[axis]
                    v.append(pos + d * r); nn.append(d)
            m = Mesh(v, grid_faces(n, n, flip=(s < 0)), nn, mat=mat)
            m.f = _drop_degenerate(m)
            ms.append(m)
    m = merge(ms)
    m.color(color)
    # UV par projection de boite
    m.uv = box_uv(m.v, m.n)
    m.translate(*center)
    return m


def box_uv(v, n, scale=1.0):
    a = np.argmax(np.abs(n), axis=1)
    uv = np.zeros((len(v), 2), F32)
    uv[a == 0] = v[a == 0][:, [2, 1]]
    uv[a == 1] = v[a == 1][:, [0, 2]]
    uv[a == 2] = v[a == 2][:, [0, 1]]
    return uv * scale


def sweep(path, radius, seg=8, mat="mat", color=(1, 1, 1), caps=True, section=None, n=None, twist=0.0):
    """Balaye une section (cercle par defaut) le long d'une courbe. radius : nombre ou liste."""
    P = np.asarray(path, float) if n is None else bezier(path, n)
    closed = len(P) > 3 and np.linalg.norm(P[0] - P[-1]) < 1e-6
    if closed:
        return _sweep_closed(P[:-1], radius, seg, mat, color, section)
    m_ = len(P)
    rad = np.interp(np.linspace(0, 1, m_), np.linspace(0, 1, np.size(radius)), np.atleast_1d(radius)) if np.size(radius) > 1 \
        else np.full(m_, float(np.asarray(radius).reshape(-1)[0]))
    tan = np.gradient(P, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-12
    u = np.array([0, 1, 0.0]) if abs(tan[0][1]) < 0.9 else np.array([1.0, 0, 0])
    x = np.cross(u, tan[0]); x /= np.linalg.norm(x)
    if section is None:
        a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
        section = np.stack([np.cos(a), np.sin(a)], 1)
    section = np.asarray(section, float)
    k = len(section)
    v, uv = [], []
    for i in range(m_):
        x = x - tan[i] * np.dot(x, tan[i]); x /= np.linalg.norm(x) + 1e-12
        y = np.cross(tan[i], x)
        ang = twist * i / max(1, m_ - 1)
        cx = x * np.cos(ang) + y * np.sin(ang); cy = -x * np.sin(ang) + y * np.cos(ang)
        for j, (sx, sy) in enumerate(section):
            v.append(P[i] + (cx * sx + cy * sy) * rad[i]); uv.append([j / k, i / max(1, m_ - 1)])
    f = grid_faces(m_, k, close_v=True)
    v = list(v)
    if caps:
        for end, ring in ((0, 0), (m_ - 1, (m_ - 1) * k)):
            if rad[end] > 1e-4:
                c = len(v); v.append(P[end]); uv.append([0.5, 0.5])
                tri = [[c, ring + j, ring + (j + 1) % k] for j in range(k)]
                f = np.vstack([f, tri if end == 0 else [[t[0], t[2], t[1]] for t in tri]])
    m = Mesh(v, f, uv=uv, mat=mat)
    m.f = _drop_degenerate(m)
    _fix_outward(m)
    m.smooth_normals_by_position()
    m.color(color)
    return m


def _sweep_closed(P, radius, seg, mat, color, section):
    """Anneau ferme : reperes calcules par rapport au centre, donc aucun raccord visible."""
    m_ = len(P); ctr = P.mean(0)
    tan = np.roll(P, -1, 0) - np.roll(P, 1, 0); tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-12
    if section is None:
        a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
        section = np.stack([np.cos(a), np.sin(a)], 1)
    section = np.asarray(section, float); k = len(section)
    r = float(np.atleast_1d(radius)[0])
    nrm = np.mean(np.cross(P - ctr, np.roll(P, -1, 0) - ctr), 0); nrm /= np.linalg.norm(nrm) + 1e-12
    v, uv = [], []
    for i in range(m_):
        y = nrm - tan[i] * np.dot(nrm, tan[i]); y /= np.linalg.norm(y) + 1e-12
        x = np.cross(tan[i], y)
        for j, (sx, sy) in enumerate(section):
            v.append(P[i] + (x * sx + y * sy) * r); uv.append([j / k, i / m_])
    m = Mesh(v, grid_faces(m_, k, close_u=True, close_v=True), uv=uv, mat=mat)
    m.f = _drop_degenerate(m)
    m.recompute_normals()
    # oriente vers l'exterieur du tube
    c = np.repeat(P, k, 0)
    if np.mean(np.sum((m.v - c) * m.n, 1)) < 0:
        m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(color)
    return m


def extrude(poly, depth, mat="mat", color=(1, 1, 1), bevel=0.0, axis="z"):
    """Extrude un polygone convexe ou etoile (liste de points 2D, sens direct) centre en z."""
    P = np.asarray(poly, float); k = len(P)
    ctr = P.mean(0)
    rings = [(-depth / 2, 1.0)] if bevel <= 0 else [(-depth / 2, None), (-depth / 2 + bevel, 1.0)]
    zs, ins = [], []
    if bevel > 0:
        zs = [-depth / 2, -depth / 2 + bevel, depth / 2 - bevel, depth / 2]; ins = [bevel, 0, 0, bevel]
    else:
        zs = [-depth / 2, depth / 2]; ins = [0, 0]
    v = []
    for z, b in zip(zs, ins):
        d = P - ctr; L = np.linalg.norm(d, axis=1, keepdims=True)
        Q = ctr + d * np.clip((L - b) / (L + 1e-9), 0, 1)
        v += [[x, y, z] for x, y in Q]
    nr = len(zs)
    f = grid_faces(nr, k, close_v=True).tolist()
    side = Mesh(v, f, mat=mat); _fix_outward(side)
    side = side.flat()
    caps = []
    for ri, sgn in ((0, -1), (nr - 1, 1)):
        ring = np.asarray(v[ri * k:(ri + 1) * k])
        cv = np.vstack([ring, [[ctr[0], ctr[1], zs[ri]]]])
        cf = [[k, j, (j + 1) % k] for j in range(k)]
        cm = Mesh(cv, cf, np.tile([0, 0, sgn], (k + 1, 1)), mat=mat)
        a, b, c = (cm.v[cm.f[:, i]] for i in range(3))
        nz = np.cross(b - a, c - a)[:, 2]
        cm.f[nz * sgn < 0] = cm.f[nz * sgn < 0][:, ::-1]
        caps.append(cm)
    m = merge([side] + caps); m.color(color)
    m.uv = box_uv(m.v, m.n)
    if axis == "y":
        m.transform(Rx(-90))
    return m


def disc(r, seg=24, y=0.0, mat="mat", color=(1, 1, 1), rz=None):
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    v = np.vstack([[0, y, 0], np.stack([np.sin(a) * r, np.full(seg, y), np.cos(a) * (rz or r)], 1)])
    f = [[0, 1 + i, 1 + (i + 1) % seg] for i in range(seg)]
    uv = np.vstack([[0.5, 0.5], np.stack([0.5 + 0.5 * np.sin(a), 0.5 + 0.5 * np.cos(a)], 1)])
    m = Mesh(v, f, np.tile([0, 1, 0], (len(v), 1)), uv, mat=mat)
    a_, b_, c_ = (m.v[m.f[:, i]] for i in range(3))
    if np.cross(b_ - a_, c_ - a_)[:, 1].mean() < 0:
        m.f = m.f[:, ::-1]
    m.color(color)
    return m


def ellipsoid(r, center=(0, 0, 0), seg=16, rings=10, mat="mat", color=(1, 1, 1)):
    t = np.linspace(0, np.pi, rings + 1)
    prof = np.stack([np.sin(t), -np.cos(t)], 1)
    prof[0, 0] = prof[-1, 0] = 0
    m = lathe(prof, seg, mat, color)
    r = np.broadcast_to(np.asarray(r, float), (3,))
    m.transform(T(*center) @ S(*r))
    return m


def vertex_ao(meshes, samples=40, dist=1.2, strength=1.0, ground=None, seed=1):
    """Occlusion ambiante cuite dans l'alpha des sommets (rayons lances avec le BVH de Blender)."""
    try: import bpy  # noqa: F401  (fournit mathutils ; sinon « pip install mathutils » suffit)
    except ImportError: pass
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    V = np.concatenate([m.v for m in meshes]); off = 0; Fs = []
    for m in meshes:
        Fs.append(m.f + off); off += len(m.v)
    Fs = np.concatenate(Fs)
    verts = [tuple(map(float, x)) for x in V]
    faces = [tuple(map(int, x)) for x in Fs]
    if ground is not None:
        b = len(verts); g = 30.0
        verts += [(-g, ground, -g), (g, ground, -g), (g, ground, g), (-g, ground, g)]
        faces += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    tree = BVHTree.FromPolygons(verts, faces, all_triangles=True)
    rng = np.random.default_rng(seed)
    i = np.arange(samples) + 0.5
    ph = np.arccos(np.sqrt(1 - i / samples)); th = np.pi * (1 + 5 ** 0.5) * i
    dirs = np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1)
    for m in meshes:
        key = np.round(np.concatenate([m.v * 200, m.n * 8], 1)).astype(np.int64)
        _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        inv = inv.reshape(-1)
        res = np.empty(len(first), F32)
        for q, k in enumerate(first):
            n = m.n[k]; B = frame_from(n)[:3, :3]
            o = Vector((m.v[k] + n * 0.006).tolist()); hit = 0.0
            D = dirs @ B.T
            for d in D:
                r = tree.ray_cast(o, Vector(d.tolist()), dist)
                if r[0] is not None:
                    hit += 1.0 - (r[3] / dist) ** 1.0
            res[q] = hit / samples
        m.c[:, 3] = np.clip(1.0 - strength * res[inv] * 1.25, 0.2, 1.0)
    return meshes


# --------------------------------------------------------------------------- squelette et poids
class Rig:
    """Squelette : os = (nom, parent, position globale au repos). Rotations de repos nulles."""

    def __init__(self, bones):
        self.names = [b[0] for b in bones]
        self.parent = [self.names.index(b[1]) if b[1] else -1 for b in bones]
        self.pos = np.array([b[2] for b in bones], float)
        self.idx = {n: i for i, n in enumerate(self.names)}

    def tail(self, name):
        i = self.idx[name]
        ch = [k for k, p in enumerate(self.parent) if p == i]
        return self.pos[ch[0]] if ch else self.pos[i]


def skin(mesh, rig, segments, power=4.0, maxi=4):
    """Poids automatiques : `segments` = {os: (a, b, rayon)} ; influence decroissante avec la distance."""
    names = list(segments)
    D = []
    for nme in names:
        a, b, r = segments[nme]
        D.append(np.maximum(sd_capsule(mesh.v, a, b, 0.0) / r, 0.02))
    D = np.stack(D, 1)
    W = 1.0 / D ** power
    order = np.argsort(-W, axis=1)[:, :maxi]
    w = np.take_along_axis(W, order, 1)
    w = w / w.sum(1, keepdims=True)
    w[w < 0.02] = 0
    w = w / w.sum(1, keepdims=True)
    ids = np.array([rig.idx[n] for n in names])[order]
    if w.shape[1] < 4:
        pad = 4 - w.shape[1]
        w = np.pad(w, ((0, 0), (0, pad))); ids = np.pad(ids, ((0, 0), (0, pad)))
    mesh.j = ids.astype(np.uint16); mesh.w = w.astype(F32)
    return mesh


def skin_rigid(mesh, rig, bone):
    mesh.j = np.zeros((len(mesh.v), 4), np.uint16); mesh.j[:, 0] = rig.idx[bone]
    mesh.w = np.zeros((len(mesh.v), 4), F32); mesh.w[:, 0] = 1
    return mesh


def euler_quat(rx, ry, rz):
    """Quaternion (x, y, z, w) pour une rotation Y * X * Z (degres)."""
    a = np.radians([rx, ry, rz]) / 2
    cx, cy, cz = np.cos(a); sx, sy, sz = np.sin(a)
    qx = np.array([sx, 0, 0, cx]); qy = np.array([0, sy, 0, cy]); qz = np.array([0, 0, sz, cz])

    def mul(p, q):
        x1, y1, z1, w1 = p; x2, y2, z2, w2 = q
        return np.array([w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
                         w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2])
    return mul(mul(qy, qx), qz)


# --------------------------------------------------------------------------- ecriture glTF
class GLB:
    def __init__(self):
        self.j = {"asset": {"version": "2.0", "generator": "Island Crossing art tools"}, "scene": 0,
                  "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": [],
                  "materials": [], "buffers": [{}]}
        self.b = bytearray()
        self._mats = {}

    def _acc(self, arr, typ, comp, target=None, norm=False, mm=False):
        while len(self.b) % 4:
            self.b.append(0)
        data = arr.tobytes()
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.b), "byteLength": len(data),
                                      **({"target": target} if target else {})})
        self.b += data
        a = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": comp, "count": len(arr), "type": typ}
        if norm:
            a["normalized"] = True
        if mm:
            r = arr.reshape(len(arr), -1)
            a["min"] = [float(x) for x in r.min(0)]; a["max"] = [float(x) for x in r.max(0)]
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def material(self, name):
        if name not in self._mats:
            self.j["materials"].append({"name": name, "pbrMetallicRoughness": {
                "baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 1.0}})
            self._mats[name] = len(self.j["materials"]) - 1
        return self._mats[name]

    def mesh(self, name, prims):
        out = []
        for m in (prims if isinstance(prims, (list, tuple)) else [prims]):
            at = {"POSITION": self._acc(m.v.astype(F32), "VEC3", 5126, 34962, mm=True),
                  "NORMAL": self._acc(m.n.astype(F32), "VEC3", 5126, 34962),
                  "TEXCOORD_0": self._acc(m.uv.astype(F32), "VEC2", 5126, 34962),
                  "COLOR_0": self._acc((np.clip(m.c, 0, 1) * 255 + 0.5).astype(np.uint8), "VEC4", 5121, 34962, norm=True)}
            if m.uv2 is not None:
                at["TEXCOORD_1"] = self._acc(m.uv2.astype(F32), "VEC2", 5126, 34962)
            if m.j is not None:
                at["JOINTS_0"] = self._acc(m.j.astype(np.uint16), "VEC4", 5123, 34962)
                at["WEIGHTS_0"] = self._acc(m.w.astype(F32), "VEC4", 5126, 34962)
            big = len(m.v) > 65535
            idx = self._acc(m.f.reshape(-1).astype(np.uint32 if big else np.uint16), "SCALAR", 5125 if big else 5123, 34963)
            out.append({"attributes": at, "indices": idx, "material": self.material(m.mat)})
        self.j["meshes"].append({"name": name, "primitives": out})
        return len(self.j["meshes"]) - 1

    def node(self, name, mesh=None, skin=None, pos=None, rot=None, children=None, root=True):
        n = {"name": name}
        if mesh is not None:
            n["mesh"] = mesh
        if skin is not None:
            n["skin"] = skin
        if pos is not None:
            n["translation"] = [float(x) for x in pos]
        if rot is not None:
            n["rotation"] = [float(x) for x in rot]
        if children:
            n["children"] = children
        self.j["nodes"].append(n)
        k = len(self.j["nodes"]) - 1
        if root:
            self.j["scenes"][0]["nodes"].append(k)
        return k

    def skeleton(self, rig):
        base = len(self.j["nodes"])
        for i, nme in enumerate(rig.names):
            p = rig.parent[i]
            loc = rig.pos[i] - (rig.pos[p] if p >= 0 else 0)
            ch = [base + k for k, q in enumerate(rig.parent) if q == i]
            self.node(nme, pos=loc, rot=(0, 0, 0, 1), children=ch, root=(p < 0))
        ibm = np.tile(np.eye(4, dtype=F32), (len(rig.names), 1, 1))
        ibm[:, 3, :3] = -rig.pos  # colonne-major : la translation est sur la derniere ligne
        self.j.setdefault("skins", []).append({
            "name": "DreamRig", "joints": [base + i for i in range(len(rig.names))], "skeleton": base,
            "inverseBindMatrices": self._acc(ibm.reshape(-1, 16).astype(F32), "MAT4", 5126)})
        return len(self.j["skins"]) - 1, base

    def animation(self, name, rig, base, fps, frames):
        """frames : liste de poses {os: (rx, ry, rz)} et '_hips' : (dx, dy, dz)."""
        t = self._acc((np.arange(len(frames)) / fps).astype(F32), "SCALAR", 5126, mm=True)
        used = sorted({k for fr in frames for k in fr if k in rig.idx}, key=lambda b: rig.idx[b])
        ch, sm = [], []
        for b in used:
            q = np.array([euler_quat(*fr.get(b, (0, 0, 0))) for fr in frames], F32)
            for i in range(1, len(q)):
                if np.dot(q[i], q[i - 1]) < 0:
                    q[i] = -q[i]
            sm.append({"input": t, "output": self._acc(q, "VEC4", 5126), "interpolation": "LINEAR"})
            ch.append({"sampler": len(sm) - 1, "target": {"node": base + rig.idx[b], "path": "rotation"}})
        h = rig.idx["Hips"]; rest = rig.pos[h] - (rig.pos[rig.parent[h]] if rig.parent[h] >= 0 else 0)
        p = np.array([rest + np.asarray(fr.get("_hips", (0, 0, 0)), float) for fr in frames], F32)
        sm.append({"input": t, "output": self._acc(p, "VEC3", 5126), "interpolation": "LINEAR"})
        ch.append({"sampler": len(sm) - 1, "target": {"node": base + h, "path": "translation"}})
        self.j.setdefault("animations", []).append({"name": name, "channels": ch, "samplers": sm})

    def save(self, path):
        while len(self.b) % 4:
            self.b.append(0)
        self.j["buffers"][0]["byteLength"] = len(self.b)
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with open(path, "wb") as fh:
            fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(self.b)))
            fh.write(struct.pack("<II", len(js), 0x4E4F534A)); fh.write(js)
            fh.write(struct.pack("<II", len(self.b), 0x004E4942)); fh.write(self.b)
        return sum(len(p.get("primitives", [])) for p in self.j["meshes"])


def save_static(path, meshes_by_name):
    """Enregistre plusieurs modeles statiques dans un seul fichier (un noeud par nom)."""
    g = GLB()
    for name, ms in meshes_by_name.items():
        g.node(name, g.mesh(name, ms))
    g.save(path)
    return {k: sum(m.tris() for m in (v if isinstance(v, (list, tuple)) else [v])) for k, v in meshes_by_name.items()}
