"""Textures repetables peintes par calcul : details de sol, bruit, vagues, nuages, etincelles."""
import os

import cairocffi as cairo
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def tnoise(n, cells, octaves=4, seed=0, gain=0.5):
    """Bruit repetable 0..1 (interpolation cubique sur grille cyclique)."""
    r = np.random.default_rng(seed); out = np.zeros((n, n)); amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = cells * 2 ** o
        if c > n // 2: break
        g = r.uniform(0, 1, (c, c)); u = np.arange(n) / n * c
        yy, xx = np.meshgrid(u, u, indexing="ij")
        out += amp * ndi.map_coordinates(g, [yy, xx], order=3, mode="grid-wrap"); tot += amp; amp *= gain
    out /= tot
    return np.clip((out - out.min()) / (out.max() - out.min()), 0, 1)


def cairo_gray(n, draw):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n); c = cairo.Context(s); c.set_source_rgb(0.5, 0.5, 0.5); c.paint(); draw(c)
    a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(n, n, 4)[..., 1].astype(float) / 255
    return a


def wrapped(c, n, x, y, r, fn):
    for dx in (-n, 0, n):
        for dy in (-n, 0, n):
            if -r < x + dx < n + r and -r < y + dy < n + r:
                c.save(); c.translate(x + dx, y + dy); fn(c); c.restore()


def ground_detail(n=512):
    def grass(c):
        c.set_line_cap(cairo.LINE_CAP_ROUND)
        for i in range(1150):
            x, y = rng.uniform(0, n, 2); L = rng.uniform(7, 17); a = rng.normal(-np.pi / 2, 0.55); v = 0.5 + rng.choice([-1, 1]) * rng.uniform(0.10, 0.30); w = rng.uniform(1.6, 3.4); k = rng.uniform(-0.4, 0.4)

            def f(c, L=L, a=a, v=v, w=w, k=k):
                c.set_source_rgba(v, v, v, 0.75); c.set_line_width(w); c.move_to(0, 0); c.curve_to(np.cos(a) * L * 0.4, np.sin(a) * L * 0.4, np.cos(a + k) * L * 0.8, np.sin(a + k) * L * 0.8, np.cos(a + k) * L, np.sin(a + k) * L); c.stroke()
            wrapped(c, n, x, y, 24, f)
        for i in range(70):
            x, y = rng.uniform(0, n, 2); r = rng.uniform(2.2, 4.0)

            def f(c, r=r):
                c.set_source_rgba(0.86, 0.86, 0.86, 0.9)
                for q in range(3): c.arc(np.cos(q * 2.09) * r, np.sin(q * 2.09) * r, r * 0.95, 0, 7); c.fill()
            wrapped(c, n, x, y, 12, f)
    R = cairo_gray(n, grass); R = np.clip(R * 0.8 + tnoise(n, 6, 4, 3) * 0.2, 0, 1)
    # sable : ondulations tres douces et grains
    yy, xx = np.meshgrid(np.arange(n) / n, np.arange(n) / n, indexing="ij"); w = tnoise(n, 4, 3, 11)
    G = 0.5 + 0.13 * np.sin((yy * 9 + w * 1.6 + 0.35 * np.sin(xx * 2 * np.pi)) * 2 * np.pi) + 0.10 * (tnoise(n, 32, 3, 12) - 0.5)
    sp = rng.uniform(size=(n, n)); G += ndi.gaussian_filter((sp > 0.9965).astype(float), 0.9, mode="wrap") * 2.2 - ndi.gaussian_filter((sp < 0.003).astype(float), 0.9, mode="wrap") * 2.0

    def pebbles(c):
        for i in range(240):
            x, y = rng.uniform(0, n, 2); r = rng.uniform(3, 11) if i > 60 else rng.uniform(10, 19); v = rng.uniform(0.40, 0.92); a = rng.uniform(0, 3.1); q = rng.uniform(0.65, 0.95)

            def f(c, r=r, v=v, a=a, q=q):
                c.rotate(a); c.scale(1, q); c.set_source_rgba(0.18, 0.18, 0.18, 0.5); c.arc(1.2, 2.2, r, 0, 7); c.fill(); c.set_source_rgba(v, v, v, 0.95); c.arc(0, 0, r, 0, 7); c.fill(); c.set_source_rgba(1, 1, 1, 0.28); c.arc(-r * 0.25, -r * 0.30, r * 0.5, 0, 7); c.fill()
            wrapped(c, n, x, y, 26, f)
    B = np.clip(cairo_gray(n, pebbles) * 0.85 + tnoise(n, 10, 4, 21) * 0.15, 0, 1)
    A = tnoise(n, 5, 5, 31)
    im = np.stack([R, np.clip(G, 0, 1), B, A], -1)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "sol_details.png"))


def water_waves(n=256):
    """RG = pente des vagues, B = caustiques, A = bruit large."""
    h = tnoise(n, 6, 4, 41, 0.55); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * n / 22; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * n / 22
    r = np.random.default_rng(5); P = r.uniform(0, 1, (46, 2)); yy, xx = np.meshgrid(np.arange(n) / n, np.arange(n) / n, indexing="ij"); D = []
    wx = (tnoise(n, 4, 3, 51) - 0.5) * 0.10; wy = (tnoise(n, 4, 3, 52) - 0.5) * 0.10
    for p in P:
        dx = np.abs(xx + wx - p[0]) % 1.0; dy = np.abs(yy + wy - p[1]) % 1.0; D.append(np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)))
    D = np.sort(np.stack(D), 0); c = np.clip(1 - (D[1] - D[0]) * 17, 0, 1) ** 2.2; c = ndi.gaussian_filter(c, 0.8, mode="wrap")
    im = np.stack([gx * 0.5 + 0.5, gy * 0.5 + 0.5, c, tnoise(n, 4, 5, 61)], -1)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "eau_vagues.png"))


def clouds(n=512):
    """R = masse des nuages (formes rondes), G = detail, B = etoiles, A = voile."""
    base = np.zeros((n, n)); r = np.random.default_rng(12); yy, xx = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
    for _ in range(15):
        cx, cy = r.uniform(0, n, 2); W = r.uniform(34, 74)
        for k in range(11):
            x = cx + r.normal(0, W * 0.62); y = cy - abs(r.normal(0, W * 0.16)) + W * 0.10; q = r.uniform(0.20, 0.48) * W * np.exp(-((x - cx) / (W * 1.4)) ** 2)
            dx = np.abs(xx - x) % n; dy = np.abs(yy - y) % n; d = np.hypot(np.minimum(dx, n - dx), np.minimum(dy, n - dy)); base = np.maximum(base, np.clip(1 - d / (q + 1e-6), 0, 1) ** 0.62)
    base = ndi.gaussian_filter(base, 2.0, mode="wrap")
    stars = np.zeros((n, n))
    for _ in range(420):
        x, y = r.integers(0, n, 2); b = r.uniform(0.35, 1) ** 2; stars[y, x] = b
        if b > 0.55:
            for d_ in (1, 2, 3):
                for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)): stars[(y + sy * d_) % n, (x + sx * d_) % n] = max(stars[(y + sy * d_) % n, (x + sx * d_) % n], b * (0.55 - 0.16 * d_))
    stars = np.clip(ndi.gaussian_filter(stars, 0.55, mode="wrap") * 1.9, 0, 1)
    im = np.stack([base, tnoise(n, 8, 5, 71), stars, tnoise(n, 3, 5, 72)], -1)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "ciel.png"))


def sprites():
    """Petites images pour les particules (blanc, forme dans l'alpha)."""
    def save(name, n, fn):
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n); c = cairo.Context(s); c.scale(n, n); fn(c); a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(n, n, 4)[..., 3]
        im = np.full((n, n, 4), 255, np.uint8); im[..., 3] = a; Image.fromarray(im, "RGBA").save(os.path.join(OUT, name + ".png"))

    def soft(c):
        g = cairo.RadialGradient(0.5, 0.5, 0, 0.5, 0.5, 0.5)
        for t in np.linspace(0, 1, 9): g.add_color_stop_rgba(t, 1, 1, 1, (1 - t) ** 1.8)
        c.set_source(g); c.paint()

    def star4(c):
        c.set_source_rgb(1, 1, 1); c.translate(0.5, 0.5)
        for k in range(8):
            a = k * np.pi / 4; r = 0.48 if k % 2 == 0 else 0.10; (c.line_to if k else c.move_to)(np.cos(a) * r, np.sin(a) * r)
        c.close_path(); c.fill()

    def petal(c):
        c.set_source_rgb(1, 1, 1); c.move_to(0.5, 0.95); c.curve_to(0.05, 0.70, 0.10, 0.15, 0.42, 0.08); c.line_to(0.5, 0.20); c.line_to(0.58, 0.08); c.curve_to(0.90, 0.15, 0.95, 0.70, 0.5, 0.95); c.fill()

    def leaf(c):
        c.set_source_rgb(1, 1, 1); c.move_to(0.5, 0.97); c.curve_to(0.08, 0.62, 0.20, 0.20, 0.5, 0.03); c.curve_to(0.80, 0.20, 0.92, 0.62, 0.5, 0.97); c.fill()

    def heart(c):
        c.set_source_rgb(1, 1, 1); c.move_to(0.5, 0.90); c.curve_to(-0.15, 0.45, 0.12, 0.02, 0.5, 0.28); c.curve_to(0.88, 0.02, 1.15, 0.45, 0.5, 0.90); c.fill()

    def note(c):
        c.set_source_rgb(1, 1, 1); c.save(); c.translate(0.34, 0.78); c.rotate(-0.35); c.scale(1.35, 1); c.arc(0, 0, 0.13, 0, 7); c.restore(); c.fill(); c.set_line_width(0.075); c.move_to(0.475, 0.75); c.line_to(0.475, 0.12); c.curve_to(0.55, 0.32, 0.86, 0.28, 0.74, 0.58); c.stroke()

    def ring(c):
        c.set_source_rgb(1, 1, 1); c.set_line_width(0.055); c.arc(0.5, 0.5, 0.42, 0, 7); c.stroke()
    save("p_doux", 64, soft); save("p_etoile", 64, star4); save("p_petale", 64, petal); save("p_feuille", 64, leaf); save("p_coeur", 64, heart); save("p_note", 64, note); save("p_anneau", 64, ring)


ground_detail(); water_waves(); clouds(); sprites()
print(sorted(f for f in os.listdir(OUT) if f.endswith(".png")))
