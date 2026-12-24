"""Motifs de tissu repetables (masques en niveaux de gris) dessines avec cairo."""
import math
import os

import cairocffi as cairo

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures", "patterns")
os.makedirs(OUT, exist_ok=True)
N = 256


def canvas():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N)
    c = cairo.Context(s); c.set_source_rgb(0, 0, 0); c.paint(); c.set_source_rgb(1, 1, 1); c.scale(N, N)
    return s, c


def wrap(c, fn, x, y, r):
    """Dessine en repetant les formes qui debordent, pour un raccord parfait."""
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if -r < x + dx < 1 + r and -r < y + dy < 1 + r:
                c.save(); c.translate(x + dx, y + dy); fn(c); c.restore()


def star(R, r, rot=0.0, n=5):
    def f(c):
        c.rotate(rot)
        for k in range(n * 2):
            a = -math.pi / 2 + k * math.pi / n
            q = R if k % 2 == 0 else r
            (c.line_to if k else c.move_to)(math.cos(a) * q, math.sin(a) * q)
        c.close_path(); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_width(R * 0.22); c.stroke_preserve(); c.fill()
    return f


def dot(r):
    def f(c):
        c.arc(0, 0, r, 0, 7); c.fill()
    return f


def flower(R):
    def f(c):
        for k in range(5):
            a = k * 2 * math.pi / 5
            c.arc(math.cos(a) * R * 0.62, math.sin(a) * R * 0.62, R * 0.46, 0, 7); c.fill()
        c.set_source_rgb(0.35, 0.35, 0.35); c.arc(0, 0, R * 0.30, 0, 7); c.fill(); c.set_source_rgb(1, 1, 1)
    return f


def cloud(R):
    def f(c):
        for x, y, r in ((-0.55, 0.05, 0.42), (0, -0.18, 0.58), (0.55, 0.05, 0.42), (0, 0.18, 0.42)):
            c.arc(x * R, y * R, r * R, 0, 7); c.fill()
    return f


def leaf(R, rot):
    def f(c):
        c.rotate(rot); c.move_to(-R, 0); c.curve_to(-R * 0.3, -R * 0.75, R * 0.5, -R * 0.55, R, 0); c.curve_to(R * 0.5, R * 0.55, -R * 0.3, R * 0.75, -R, 0); c.fill()
        c.set_source_rgb(0, 0, 0); c.set_line_width(R * 0.10); c.move_to(-R * 0.8, 0); c.line_to(R * 0.7, 0); c.stroke(); c.set_source_rgb(1, 1, 1)
    return f


def heart(R, rot=0.0):
    def f(c):
        c.rotate(rot); c.move_to(0, R * 0.9); c.curve_to(-R * 1.5, -R * 0.1, -R * 0.8, -R * 1.15, 0, -R * 0.4); c.curve_to(R * 0.8, -R * 1.15, R * 1.5, -R * 0.1, 0, R * 0.9); c.fill()
    return f


def moon(R, rot=0.0):
    def f(c):
        c.rotate(rot); c.arc(0, 0, R, 0.9, 5.4); c.arc_negative(R * 0.55, 0, R * 0.78, 5.0, 1.28); c.close_path(); c.fill()
    return f


def berry(R):
    def f(c):
        c.move_to(0, R); c.curve_to(-R * 1.3, 0, -R * 0.9, -R * 0.7, 0, -R * 0.5); c.curve_to(R * 0.9, -R * 0.7, R * 1.3, 0, 0, R); c.fill()
        for x, y in ((-0.35, -0.1), (0.35, -0.1), (0, 0.3)): c.set_source_rgb(0.2, 0.2, 0.2); c.arc(x * R, y * R, R * 0.09, 0, 7); c.fill()
        c.set_source_rgb(0.6, 0.6, 0.6); c.set_line_width(R * 0.2)
        for a in (-0.7, 0, 0.7): c.move_to(0, -R * 0.55); c.line_to(math.sin(a) * R * 0.5, -R * 0.55 - math.cos(a) * R * 0.4); c.stroke()
        c.set_source_rgb(1, 1, 1)
    return f


def fish(R, rot):
    def f(c):
        c.rotate(rot); c.save(); c.scale(1, 0.58); c.arc(-R * 0.15, 0, R * 0.8, 0, 7); c.fill(); c.restore(); c.move_to(R * 0.5, 0); c.line_to(R * 1.1, -R * 0.45); c.line_to(R * 1.1, R * 0.45); c.close_path(); c.fill()
        c.set_source_rgb(0, 0, 0); c.arc(-R * 0.55, -R * 0.08, R * 0.10, 0, 7); c.fill(); c.set_source_rgb(1, 1, 1)
    return f


def semis(nom, shapes):
    s, c = canvas()
    for f, x, y in shapes: wrap(c, f, x, y, 0.25)
    s.write_to_png(os.path.join(OUT, nom + ".png"))


def lignes(nom, w, pts, n=2):
    """Lignes brisees ou ondulees qui se raccordent d'un bord a l'autre."""
    s, c = canvas(); c.set_line_width(w); c.set_line_join(cairo.LINE_JOIN_ROUND)
    for j in range(-1, n + 1):
        for i in range(161):
            x = -0.3 + i / 100; (c.line_to if i else c.move_to)(x, (j + 0.5) / n + pts(x))
        c.stroke()
    s.write_to_png(os.path.join(OUT, nom + ".png"))


def nouveaux():
    semis("coeurs", [(heart(0.10, 0.2), 0.25, 0.25), (heart(0.10, -0.2), 0.75, 0.75), (heart(0.05), 0.75, 0.23), (heart(0.05), 0.24, 0.76)])
    semis("lunes", [(moon(0.115, 0.3), 0.25, 0.27), (moon(0.115, 2.6), 0.75, 0.75), (star(0.04, 0.019), 0.74, 0.24), (star(0.04, 0.019), 0.24, 0.76)])
    semis("fraises", [(berry(0.115), 0.26, 0.28), (berry(0.115), 0.76, 0.78), (dot(0.022), 0.76, 0.24), (dot(0.022), 0.26, 0.74)])
    semis("poissons", [(fish(0.125, 0.15), 0.25, 0.25), (fish(0.125, 3.0), 0.75, 0.72), (dot(0.022), 0.72, 0.22), (dot(0.030), 0.22, 0.72)])
    semis("bulles", [(dot(0.12), 0.27, 0.27), (dot(0.065), 0.72, 0.20), (dot(0.09), 0.73, 0.66), (dot(0.045), 0.28, 0.74), (dot(0.03), 0.50, 0.90), (dot(0.03), 0.50, 0.48)])
    lignes("vagues", 0.075, lambda x: 0.055 * math.sin(x * 4 * math.pi), 3)
    lignes("zigzag", 0.085, lambda x: 0.11 * (abs((x * 4) % 2 - 1) - 0.5) * 2, 3)
    s, c = canvas(); c.set_source_rgba(1, 1, 1, 0.75)
    for x, y in ((0.25, 0.25), (0.75, 0.75)): c.move_to(x, y - 0.25); c.line_to(x + 0.25, y); c.line_to(x, y + 0.25); c.line_to(x - 0.25, y); c.close_path(); c.fill()
    s.write_to_png(os.path.join(OUT, "losanges.png"))


def main():
    s, c = canvas()
    for x, y, R, a in ((0.24, 0.24, 0.105, 0.2), (0.74, 0.74, 0.105, -0.25), (0.72, 0.22, 0.055, 0.5), (0.22, 0.72, 0.055, -0.4)):
        wrap(c, star(R, R * 0.48, a), x, y, 0.2)
    for x, y in ((0.48, 0.05), (0.98, 0.5), (0.48, 0.5)):
        wrap(c, dot(0.017), x, y, 0.1)
    s.write_to_png(os.path.join(OUT, "etoiles.png"))

    s, c = canvas()
    for i in range(2):
        c.rectangle(0, 0.5 * i, 1, 0.22); c.fill()
    s.write_to_png(os.path.join(OUT, "rayures.png"))

    s, c = canvas()
    for x, y in ((0.25, 0.25), (0.75, 0.75)):
        wrap(c, dot(0.095), x, y, 0.2)
    s.write_to_png(os.path.join(OUT, "pois.png"))

    s, c = canvas()
    c.set_source_rgba(1, 1, 1, 0.5); c.rectangle(0, 0, 0.5, 1); c.fill(); c.rectangle(0, 0, 1, 0.5); c.fill()
    c.set_source_rgba(1, 1, 1, 0.30); c.rectangle(0.70, 0, 0.05, 1); c.fill(); c.rectangle(0, 0.70, 1, 0.05); c.fill()
    s.write_to_png(os.path.join(OUT, "carreaux.png"))

    s, c = canvas()
    for x, y, R in ((0.26, 0.28, 0.135), (0.76, 0.74, 0.135), (0.74, 0.20, 0.075), (0.22, 0.76, 0.075)):
        wrap(c, flower(R), x, y, 0.2)
    s.write_to_png(os.path.join(OUT, "fleurs.png"))

    s, c = canvas()
    for x, y, R in ((0.27, 0.27, 0.15), (0.77, 0.77, 0.15), (0.78, 0.22, 0.07)):
        wrap(c, cloud(R), x, y, 0.25)
    s.write_to_png(os.path.join(OUT, "nuages.png"))

    s, c = canvas()
    for x, y, R, a in ((0.25, 0.25, 0.14, 0.6), (0.75, 0.72, 0.14, -0.7), (0.72, 0.22, 0.085, 2.2), (0.24, 0.74, 0.085, -2.3)):
        wrap(c, leaf(R, a), x, y, 0.2)
    s.write_to_png(os.path.join(OUT, "feuilles.png"))

    # tricot : mailles en chevrons
    s, c = canvas(); c.set_line_cap(cairo.LINE_CAP_ROUND); n = 4
    c.set_line_width(0.075)
    for i in range(-1, n + 1):
        for j in range(-1, n + 1):
            x, y, d = i / n, j / n, 1 / n
            c.set_source_rgba(1, 1, 1, 0.55); c.move_to(x + d * 0.10, y); c.line_to(x + d * 0.5, y + d * 0.62); c.stroke()
            c.move_to(x + d * 0.90, y); c.line_to(x + d * 0.5, y + d * 0.62); c.stroke()
    s.write_to_png(os.path.join(OUT, "tricot.png"))
    print(sorted(os.listdir(OUT)))


main()
nouveaux()
