"""Sols et ponts poses par le joueur : motifs de chemins, ponts, parcelles de potager, occlusion du relief.

Sorties : assets/textures/chemins.png (motifs de 2 m, empiles : 8 pour le joueur, 4 pour la ville), assets/models/terrain.glb, data/ile_ao.bin.
"""
import os
import sys

import cairocffi as cairo
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, leaf, finish as _finish, CREAM, GOLD, METAL, PI, R_  # noqa: E402

H = hexc
S_ = 256


# --------------------------------------------------------------------------- motifs de chemins (se repetent bord a bord)
def bruit(seed, k, oct_=3):
    """Bruit doux qui se repete tous les S_ pixels, sans couture."""
    r = np.random.default_rng(seed); out = np.zeros((S_, S_)); a = 1.0
    for o in range(oct_): z = ndi.gaussian_filter(r.normal(size=(S_, S_)), S_ / (k * 2 ** o * 3.0), mode="wrap"); out += a * z / (np.abs(z).max() + 1e-9); a *= 0.5
    return out / 1.75


def image(fn, base):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, S_, S_); c = cairo.Context(s); c.set_source_rgb(*H(base)); c.paint(); c.set_line_join(cairo.LINE_JOIN_ROUND)
    def partout(draw):
        for dx in (-S_, 0, S_):
            for dy in (-S_, 0, S_): c.save(); c.translate(dx, dy); draw(c); c.restore()
    fn(partout, np.random.default_rng(5)); s.flush(); a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(S_, S_, 4)[:, :, 2::-1].astype(float) / 255; return a


def rr(c, x, y, w, h, r):
    c.new_sub_path(); c.arc(x + w - r, y + r, r, -PI / 2, 0); c.arc(x + w - r, y + h - r, r, 0, PI / 2); c.arc(x + r, y + h - r, r, PI / 2, PI); c.arc(x + r, y + r, r, PI, 1.5 * PI); c.close_path()


def pierre(c, col, k=1.0):
    c.set_source_rgb(*np.clip(H(col) * k, 0, 1)); c.fill_preserve(); c.set_line_width(2.2); c.set_source_rgba(1, 1, 1, 0.18); c.stroke()


def m_terre():
    a = np.ones((S_, S_, 3)) * H("#CFA476"); n = bruit(1, 5); f = bruit(2, 26, 2); a *= (1 + 0.10 * n + 0.05 * f)[..., None]; r = np.random.default_rng(3)
    for _ in range(46): x, y = r.integers(0, S_, 2); q = r.uniform(1.6, 4.2); yy, xx = np.mgrid[0:S_, 0:S_]; d = np.hypot((xx - x + S_ / 2) % S_ - S_ / 2, ((yy - y + S_ / 2) % S_ - S_ / 2) * 1.3); a = np.where((d < q)[..., None], a * r.uniform(0.80, 1.16), a)
    return a


def m_paves():
    def f(partout, r):
        n = 5; c_ = S_ / n
        for i in range(n):
            for j in range(n):
                x = (i + 0.5 * (j % 2)) * c_ + r.uniform(-3, 3); y = (j + 0.5) * c_ + r.uniform(-3, 3); w, h = c_ * r.uniform(0.80, 0.90), c_ * r.uniform(0.78, 0.88); k = r.uniform(0.90, 1.08); col = ("#CFC6D0", "#BEB6C6", "#DAD2D8")[int(r.integers(3))]
                partout(lambda c: (rr(c, x - w / 2, y - h / 2, w, h, 14), pierre(c, col, k)))
    return image(f, "#8F87A0")


def m_briques():
    def f(partout, r):
        w, h = S_ / 4, S_ / 8
        for j in range(8):
            for i in range(4): x = (i + 0.5 * (j % 2)) * w; k = r.uniform(0.88, 1.08); col = ("#D98A70", "#CF7C63", "#E29A80")[int(r.integers(3))]; partout(lambda c: (rr(c, x + 2.5, j * h + 2.5, w - 5, h - 5, 5), pierre(c, col, k)))
    return image(f, "#A9685A")


def m_planches():
    def f(partout, r):
        n = 6; w = S_ / n
        for i in range(n):
            y0 = r.uniform(0, S_)
            for k_ in range(2): k = r.uniform(0.90, 1.08); partout(lambda c: (rr(c, i * w + 2, y0 + k_ * S_ / 2 + 2, w - 4, S_ / 2 - 4, 5), pierre(c, "#C08E62", k))); [partout(lambda c, d=d: (c.new_sub_path(), c.arc(i * w + w / 2, y0 + k_ * S_ / 2 + d, 2.6, 0, 7), c.set_source_rgb(*H("#7A563F")), c.fill())) for d in (12, S_ / 2 - 12)]
    a = image(f, "#6F4E3A"); n = bruit(8, 3, 1); y, x = np.mgrid[0:S_, 0:S_]; return a * (1 + 0.05 * np.sin(x * 0.9 + 5 * n))[..., None]


def etoile(c, x, y, R, rot=0.0):
    for k in range(10): q = -PI / 2 + rot + k * PI / 5; rad = R if k % 2 == 0 else R * 0.52; (c.move_to if k == 0 else c.line_to)(x + np.cos(q) * rad, y + np.sin(q) * rad)
    c.close_path()


def m_dalles():
    def f(partout, r):
        w = S_ / 2
        for i in range(2):
            for j in range(2):
                k = r.uniform(0.95, 1.04); partout(lambda c: (rr(c, i * w + 4, j * w + 4, w - 8, w - 8, 12), pierre(c, "#EDE3EE", k)))
                partout(lambda c: (etoile(c, (i + 0.5) * w, (j + 0.5) * w, 34 if (i + j) % 2 == 0 else 20, 0.2 * i), c.set_source_rgb(*H("#F4CC6A" if (i + j) % 2 == 0 else "#B9A9E6")), c.set_line_width(7), c.stroke_preserve(), c.fill()))
    return image(f, "#A79CBF")


def m_sable():
    y, x = np.mgrid[0:S_, 0:S_]; n = bruit(12, 4, 2); w = np.sin((y + 13 * n) * 2 * PI / 32); return np.ones((S_, S_, 3)) * H("#F0DBAE") * (1 + 0.055 * w + 0.03 * bruit(13, 30, 1))[..., None]


def m_mosaique():
    def f(partout, r):
        n = 10; w = S_ / n; cs = ("#7FC8D8", "#5FAFC8", "#A6DDE2", "#F4F0E4", "#F2B98A")
        for i in range(n):
            for j in range(n): col = cs[4 if (i % 5 == 2 and j % 5 == 2) else (3 if (i + j) % 5 == 0 else int(r.integers(3)))]; k = r.uniform(0.93, 1.05); partout(lambda c: (rr(c, i * w + 1.6, j * w + 1.6, w - 3.2, w - 3.2, 3), pierre(c, col, k)))
    return image(f, "#E9E2D6")


def m_gravier():
    def f(partout, r):
        for _ in range(420): x, y = r.uniform(0, S_, 2); q = r.uniform(4, 9); e = r.uniform(0.65, 1); t = r.uniform(0, PI); col = ("#D8D0CC", "#C3BBC0", "#EAE3DC", "#B4ABB6")[int(r.integers(4))]; partout(lambda c: (c.save(), c.translate(x, y), c.rotate(t), c.scale(q, q * e), c.new_sub_path(), c.arc(0, 0, 1, 0, 7), c.restore(), c.set_source_rgb(*H(col)), c.fill()))
    return image(f, "#A39AA8")


# --- la ville : chaussee, trottoir, ecailles, dalles du quai
def m_chaussee():
    """Enrobe clair, un peu lilas, avec de tout petits grains."""
    a = np.ones((S_, S_, 3)) * H("#A9A0B8"); a *= (1 + 0.035 * bruit(21, 4) + 0.030 * bruit(22, 40, 2))[..., None]; r = np.random.default_rng(23); yy, xx = np.mgrid[0:S_, 0:S_]
    for _ in range(150): x, y = r.integers(0, S_, 2); q = r.uniform(0.9, 1.9); d = np.hypot((xx - x + S_ / 2) % S_ - S_ / 2, (yy - y + S_ / 2) % S_ - S_ / 2); a = np.where((d < q)[..., None], a * r.uniform(0.90, 1.12), a)
    return a


def m_trottoir():
    def f(partout, r):
        n = 3; w = S_ / n
        for i in range(n):
            for j in range(n): k = r.uniform(0.965, 1.025); partout(lambda c: (rr(c, i * w + 2.4, j * w + 2.4, w - 4.8, w - 4.8, 7), pierre(c, ("#EFE3DF", "#F3E9E2", "#EADFE2")[int(r.integers(3))], k)))
    return image(f, "#C3B6C2")


def m_ecailles():
    """Paves en queue de paon : des arcs qui se recouvrent."""
    def f(partout, r):
        n = 4; w = S_ / n
        for j in range(4 * n, -1, -1):
            for i in range(n):
                x, y = (i + 0.5 * (j % 2)) * w, j * w / 4
                def draw(c):
                    c.new_sub_path(); c.arc(x + w / 2, y, w / 2 - 1.6, 0, PI); c.close_path(); pierre(c, ("#D9CCE2", "#CFC1DB", "#E3D8E8")[(i + j) % 3], 1.0)
                    for q in (0.66, 0.34): c.new_sub_path(); c.arc(x + w / 2, y, w / 2 * q, 0, PI); c.set_source_rgba(0.42, 0.34, 0.56, 0.22); c.set_line_width(2.2); c.stroke()
                partout(draw)
    return image(f, "#A89ABF")


def m_quai():
    def f(partout, r):
        for j in range(4):
            x = r.uniform(0, S_); h = S_ / 4
            for i, w in enumerate((0.36, 0.30, 0.34)): W = w * S_; k = r.uniform(0.95, 1.05); x0 = x; partout(lambda c: (rr(c, x0 + 2.2, j * h + 2.2, W - 4.4, h - 4.4, 7), pierre(c, ("#D3CBD6", "#DCD5DC", "#C9C0CF")[int(r.integers(3))], k))); x += W
    return image(f, "#9F95AC")


MOTIFS = [m_terre, m_paves, m_briques, m_planches, m_dalles, m_sable, m_mosaique, m_gravier, m_chaussee, m_trottoir, m_ecailles, m_quai]


# --------------------------------------------------------------------------- ponts : 6 m de long, etires selon la riviere
LARG = 0.86


def arc(x, h=0.38): return h * (1 - (x / 3.0) ** 2)


def rampe(z, y0, fn, n=9):
    """Garde-corps qui suit la courbe."""
    ms = []; xs = np.linspace(-2.95, 2.95, n)
    for x in xs: ms += fn(x, arc(x), z)
    return ms, [(x, arc(x) + y0, z) for x in np.linspace(-3.0, 3.0, 17)]


def pont_bois():
    ms = [B(0.23, 0.07, 2 * LARG + 0.12, 0, 0, 0, 0, WOOD_L * R_.uniform(0.90, 1.05), r=0.015, M=T(x, arc(x) - 0.07, 0) @ Rz(np.degrees(np.arctan(-0.76 * x / 9.0)))) for x in np.linspace(-2.88, 2.88, 24)]
    ms += [Tu([(x, arc(x) - 0.16, z) for x in np.linspace(-3.05, 3.05, 13)], 0.085, 0, WOOD, 7) for z in (-0.62, 0.62)]
    for z in (-LARG - 0.02, LARG + 0.02):
        p, path = rampe(z, 0.72, lambda x, y, z: [Tu([(x, y - 0.12, z), (x, y + 0.76, z)], 0.045, 0, WOOD, 7, n=2)], 7); ms += p + [Tu(path, 0.05, 0, WOOD_L, 7), Tu([(x, y - 0.32, q) for x, y, q in path], 0.030, 0, WOOD_L, 6)]
    return ms + [Sp(0.085, 0.075, 0.085, x, arc(x) + 0.80, z, 0, GOLD, 9, 6) for x in (-2.95, 2.95) for z in (-LARG - 0.02, LARG + 0.02)]


def pont_pierre():
    ms = []; n = 26
    V = [(x, arc(x) + dy, z) for x in np.linspace(-3.05, 3.05, n) for z, dy in ((-LARG - 0.16, 0.0), (LARG + 0.16, 0.0))]; m = Mesh(V, grid_faces(n, 2)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(H("#CFC6D0")); ms.append(z2(m))
    for s in (-1, 1):
        top = [(x, arc(x)) for x in np.linspace(-3.05, 3.05, 21)]; under = [(np.cos(a) * 2.15, -1.15 + np.sin(a) * 1.22) for a in np.linspace(0, PI, 17)]; poly = top[::-1] + [(-3.05, -1.2)] + under[::-1] + [(3.05, -1.2)]; ms.append(Ex(poly, 0.16, 0, 0, s * (LARG + 0.10), 0, H("#BEB6C6"), bevel=0.0))
        for i, a in enumerate(np.linspace(0.06, PI - 0.06, 13)): ms.append(B(0.30, 0.34, 0.20, 0, 0, 0, 0, STONE * R_.uniform(0.92, 1.08), r=0.04, M=T(np.cos(a) * 2.28, -1.15 + np.sin(a) * 1.34, s * (LARG + 0.11)) @ Rz(np.degrees(a) - 90)))
        for x in np.linspace(-2.85, 2.85, 13): ms.append(B(0.44, 0.34, 0.20, 0, 0, 0, 0, STONE * R_.uniform(0.92, 1.08), r=0.05, M=T(x, arc(x) - 0.02, s * (LARG + 0.10)) @ Rz(np.degrees(np.arctan(-0.76 * x / 9.0)))))
        for x in np.linspace(-2.95, 2.95, 9): ms.append(B(0.70, 0.10, 0.28, 0, 0, 0, 0, H("#DAD3DA"), r=0.03, M=T(x, arc(x) + 0.32, s * (LARG + 0.10)) @ Rz(np.degrees(np.arctan(-0.76 * x / 9.0)))))
    r = np.random.default_rng(7)
    for i in range(34): x = -2.85 + (i % 17) * 0.356; z = (-0.44 if i < 17 else 0.44) + r.uniform(-0.08, 0.08); ms.append(B(r.uniform(0.28, 0.34), 0.05, r.uniform(0.62, 0.78), 0, 0, 0, 0, H(("#D8D0D8", "#C6BECC", "#E2DBE0")[i % 3]), r=0.025, M=T(x, arc(x) - 0.012, z)))
    return ms


def pont_lune():
    """Pont blanc a lanternes, en demi-lune."""
    ms = [B(0.30, 0.06, 2 * LARG + 0.10, 0, 0, 0, 0, H("#F7F1FF") if i % 2 else H("#E6DCF7"), r=0.012, M=T(x, arc(x) - 0.06, 0) @ Rz(np.degrees(np.arctan(-0.76 * x / 9.0)))) for i, x in enumerate(np.linspace(-2.86, 2.86, 19))]
    ms += [Tu([(x, arc(x) - 0.15 - 0.10 * (x / 3) ** 2, z) for x in np.linspace(-3.05, 3.05, 13)], 0.09, 0, H("#8F7EE6"), 8) for z in (-LARG, LARG)]
    for z in (-LARG - 0.02, LARG + 0.02):
        for i in range(8): a = np.linspace(0, PI, 9); x0 = -2.62 + i * 0.75; ms.append(Tu([(x0 + np.cos(q) * 0.33, arc(x0 + np.cos(q) * 0.33) + np.sin(q) * 0.40, z) for q in a], 0.024, 0, H("#FFF1C4"), 6))
        ms.append(Tu([(x, arc(x) + 0.60, z) for x in np.linspace(-3.0, 3.0, 17)], 0.040, 0, H("#F7F1FF"), 7))
        for x in (-2.95, 0, 2.95): ms += [Tu([(x, arc(x) - 0.10, z), (x, arc(x) + 0.95, z)], 0.042, 0, H("#F7F1FF"), 7, n=2), Sp(0.105, 0.12, 0.105, x, arc(x) + 1.06, z, 0, H("#FFE6A8"), 11, 8, glow=1.0), La([(0.10, 0), (0.05, 0.05), (0, 0.075)], x, arc(x) + 1.15, z, 0, H("#8F7EE6"), 10)]
    return ms


# --------------------------------------------------------------------------- potager
def parcelle(humide):
    c = H("#5E4034") if humide else H("#8A6350"); ms = []; n = 13; V = [((i / (n - 1) - 0.5) * 0.98, 0.045 + 0.030 * np.cos((i / (n - 1)) * 2 * PI * 3) - 0.055 * (max(abs(i / (n - 1) - 0.5), abs(j / 6 - 0.5)) > 0.45), (j / 6 - 0.5) * 0.98) for i in range(n) for j in range(7)]
    m = Mesh(V, grid_faces(n, 7)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(c); m.c[:, :3] = np.clip(m.c[:, :3] * (0.86 + 0.26 * np.clip((m.v[:, 1:2] - 0.01) / 0.065, 0, 1)), 0, 1); ms.append(z2(m)); r = np.random.default_rng(3)
    return ms + [Sp(0.028, 0.018, 0.026, r.uniform(-0.42, 0.42), 0.062, r.uniform(-0.42, 0.42), 0, c * r.uniform(0.92, 1.18), 6, 4) for _ in range(9)]


def finish(ms, **k):
    m = _finish(ms, **k); m.uv2[:, 0] = 0; return m


def main():
    t = np.concatenate([f() for f in MOTIFS]); Image.fromarray((np.clip(t, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(ROOT, "assets/textures/chemins.png")); print("motifs", t.shape)
    print(save_static(os.path.join(ROOT, "assets/models/terrain.glb"), {"pont_bois": finish(pont_bois(), wall=True), "pont_pierre": finish(pont_pierre(), wall=True), "pont_lune": finish(pont_lune(), wall=True), "parcelle": finish(parcelle(False)), "parcelle_humide": finish(parcelle(True))}))
    H_ = np.fromfile(os.path.join(ROOT, "data/ile_relief.bin"), "<f4"); H_ = H_.reshape((int(round(len(H_) ** 0.5)),) * 2); occ = np.clip(1 - np.clip(ndi.gaussian_filter(H_, 5) - H_, 0, 1.2) * 0.42, 0.45, 1); (occ * 255 + 0.5).astype(np.uint8).tofile(os.path.join(ROOT, "data/ile_ao.bin"))


if __name__ == "__main__":
    main()
