"""Icones de l'interface : traits ronds et pleins, blancs sur fond transparent (teintes par le jeu)."""
import math
import os

import cairocffi as cairo

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "icons")
os.makedirs(OUT, exist_ok=True)
N = 128
PI = math.pi


class C:
    def __init__(self):
        self.s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); self.c = cairo.Context(self.s); self.c.scale(N / 100, N / 100); self.c.set_source_rgb(1, 1, 1); self.c.set_line_cap(cairo.LINE_CAP_ROUND); self.c.set_line_join(cairo.LINE_JOIN_ROUND); self.w = 8

    def line(self, *p, w=None, close=False):
        self.c.set_line_width(w or self.w); self.c.move_to(*p[0]); [self.c.line_to(*q) for q in p[1:]]
        if close: self.c.close_path()
        self.c.stroke(); return self

    def poly(self, *p, r=6):
        self.c.move_to(*p[0]); [self.c.line_to(*q) for q in p[1:]]; self.c.close_path(); self.c.set_line_width(r); self.c.stroke_preserve(); self.c.fill(); return self

    def dot(self, x, y, r):
        self.c.arc(x, y, r, 0, 7); self.c.fill(); return self

    def ell(self, x, y, a, b, rot=0):
        self.c.save(); self.c.translate(x, y); self.c.rotate(rot); self.c.scale(a, b); self.c.arc(0, 0, 1, 0, 7); self.c.restore(); self.c.fill(); return self

    def ring(self, x, y, r, w=None, a=0, b=2 * PI):
        self.c.set_line_width(w or self.w); self.c.new_sub_path(); self.c.arc(x, y, r, a, b); self.c.stroke(); return self

    def rect(self, x, y, w, h, r=8, fill=True, lw=None):
        c = self.c; c.new_sub_path(); c.arc(x + w - r, y + r, r, -PI / 2, 0); c.arc(x + w - r, y + h - r, r, 0, PI / 2); c.arc(x + r, y + h - r, r, PI / 2, PI); c.arc(x + r, y + r, r, PI, 1.5 * PI); c.close_path()
        if fill: c.fill()
        else: c.set_line_width(lw or self.w); c.stroke()
        return self

    def cur(self, *p, w=None, fill=False, close=False):
        c = self.c; c.move_to(*p[0])
        for i in range(1, len(p), 3): c.curve_to(*p[i], *p[i + 1], *p[i + 2])
        if close: c.close_path()
        if fill: c.fill()
        else: c.set_line_width(w or self.w); c.stroke()
        return self

    def erase(self, on=True):
        self.c.set_operator(cairo.OPERATOR_CLEAR if on else cairo.OPERATOR_OVER); return self

    def star(self, x, y, R, r=None, n=5, rot=-PI / 2, lw=5):
        r = r or R * 0.5; self.poly(*[(x + math.cos(rot + k * PI / n) * (R if k % 2 == 0 else r), y + math.sin(rot + k * PI / n) * (R if k % 2 == 0 else r)) for k in range(n * 2)], r=lw); return self

    def heart(self, x, y, s, fill=True):
        c = self.c; c.move_to(x, y + s * 0.85); c.curve_to(x - s * 1.35, y - s * 0.05, x - s * 0.95, y - s * 1.0, x, y - s * 0.35); c.curve_to(x + s * 0.95, y - s * 1.0, x + s * 1.35, y - s * 0.05, x, y + s * 0.85); c.close_path()
        if fill: c.fill()
        else: c.set_line_width(7); c.stroke()
        return self

    def save(self, n):
        import numpy as np
        from PIL import Image
        a = np.frombuffer(bytes(self.s.get_data()), np.uint8).reshape(N, N, 4)[..., 3]; im = np.full((N, N, 4), 255, np.uint8); im[..., 3] = a; Image.fromarray(im, "RGBA").save(os.path.join(OUT, n + ".png"))


def I(name):
    def deco(f):
        k = C(); f(k); k.save(name); return f
    return deco


@I("main")
def _(k): k.rect(34, 44, 40, 38, 14); [k.line((x, y0), (x, 56), w=10.5) for x, y0 in ((39, 30), (50, 23), (61, 26), (71, 36))]; k.line((34, 66), (20, 52), w=11)


@I("arbre")
def _(k): k.dot(50, 36, 22).dot(32, 46, 16).dot(68, 46, 16).rect(45, 56, 10, 28, 3); k.line((14, 66), (8, 78), w=6).line((24, 72), (20, 84), w=6).line((86, 66), (92, 78), w=6).line((76, 72), (80, 84), w=6)


@I("parler")
def _(k): k.rect(14, 20, 72, 48, 20); k.poly((30, 62), (28, 84), (50, 64), r=4); k.erase(); [k.dot(x, 44, 5.4) for x in (34, 50, 66)]; k.erase(False)


@I("porte")
def _(k): k.rect(28, 40, 44, 46, 3).ell(50, 40, 22, 24); k.erase(); k.dot(62, 60, 4.2).star(50, 40, 9, 4.6, lw=1); k.erase(False)


@I("lettre")
def _(k): k.rect(14, 26, 72, 50, 9); k.erase(); k.line((20, 34), (50, 56), (80, 34), w=6); k.erase(False)


@I("assis")
def _(k): k.rect(18, 48, 64, 13, 5).rect(24, 22, 10, 34, 4).rect(24, 58, 9, 26, 3).rect(67, 58, 9, 26, 3).rect(22, 20, 56, 12, 5).rect(66, 22, 10, 34, 4)


@I("oeil")
def _(k): k.cur((10, 50), (28, 20), (72, 20), (90, 50), (72, 80), (28, 80), (10, 50), fill=True); k.erase(); k.dot(50, 50, 17); k.erase(False); k.dot(50, 50, 10)


@I("etoile")
def _(k): k.star(50, 53, 36, 18, lw=9)


@I("ancre")
def _(k): k.ring(50, 22, 8, 7).line((50, 32), (50, 82), w=9).line((34, 42), (66, 42), w=8).cur((18, 56), (20, 88), (80, 88), (82, 56), w=9)


@I("lire")
def _(k): k.rect(45, 20, 10, 68, 3).poly((22, 26), (72, 26), (84, 36), (72, 46), (22, 46), r=5).poly((78, 54), (34, 54), (22, 63), (34, 72), (78, 72), r=5)


@I("sac")
def _(k): k.rect(22, 34, 56, 52, 16).ring(50, 32, 14, 7, PI, 2 * PI); k.erase(); k.rect(32, 58, 36, 5, 2).dot(50, 66, 4.6); k.erase(False)


@I("cintre")
def _(k): k.cur((42, 26), (42, 14), (60, 14), (59, 27), (58, 34), (50, 34), (50, 43), w=7).line((50, 43), (86, 70), (14, 70), w=8, close=True)


@I("reglages")
def _(k):
    for i in range(8): a = i * PI / 4; k.line((50 + math.cos(a) * 24, 50 + math.sin(a) * 24), (50 + math.cos(a) * 34, 50 + math.sin(a) * 34), w=15)
    k.dot(50, 50, 28); k.erase(); k.dot(50, 50, 11.5); k.erase(False)


@I("maison")
def _(k): k.cur((12, 52), (30, 44), (44, 24), (58, 16), (74, 12), (86, 22), (84, 36), (78, 28), (70, 30), (70, 38), (74, 46), (82, 50), (88, 52), fill=True, close=True); k.rect(24, 50, 52, 36, 8); k.erase(); k.rect(42, 62, 16, 26, 7); k.erase(False); k.star(84, 46, 8, 4, lw=2)


@I("carte")
def _(k): k.poly((16, 28), (38, 20), (62, 28), (84, 20), (84, 72), (62, 80), (38, 72), (16, 80), r=6); k.erase(); k.line((38, 24), (38, 70), w=4).line((62, 30), (62, 76), w=4); k.erase(False)


@I("saut")
def _(k): k.poly((50, 14), (76, 44), (60, 44), (60, 62), (40, 62), (40, 44), (24, 44), r=7).line((28, 80), (72, 80), w=9)


@I("emote")
def _(k): k.dot(50, 50, 36); k.erase(); k.ell(37, 43, 5, 7).ell(63, 43, 5, 7).cur((32, 58), (38, 76), (62, 76), (68, 58), w=6); k.erase(False)


@I("fermer")
def _(k): k.line((28, 28), (72, 72), w=13).line((72, 28), (28, 72), w=13)


@I("valider")
def _(k): k.line((22, 52), (42, 72), (78, 30), w=13)


@I("fleche_d")
def _(k): k.line((38, 24), (64, 50), (38, 76), w=13)


@I("fleche_g")
def _(k): k.line((62, 24), (36, 50), (62, 76), w=13)


@I("coeur")
def _(k): k.heart(50, 50, 40)


@I("coeur_vide")
def _(k): k.heart(50, 50, 36, False)


@I("soleil")
def _(k):
    k.dot(50, 50, 20)
    for i in range(8): a = i * PI / 4; k.line((50 + math.cos(a) * 30, 50 + math.sin(a) * 30), (50 + math.cos(a) * 38, 50 + math.sin(a) * 38), w=8)


@I("lune")
def _(k): k.dot(48, 50, 32); k.erase(); k.dot(63, 41, 27); k.erase(False); k.star(72, 34, 9, 4, lw=2)


@I("aube")
def _(k):
    k.c.arc(50, 64, 21, PI, 2 * PI); k.c.fill(); k.line((12, 68), (88, 68), w=8).line((28, 82), (72, 82), w=7)
    for a in (-0.5, -0.25, 0, 0.25, 0.5): b = a * PI * 0.85 - PI / 2; k.line((50 + math.cos(b) * 31, 64 + math.sin(b) * 31), (50 + math.cos(b) * 39, 64 + math.sin(b) * 39), w=7)


@I("lit")
def _(k): k.rect(12, 30, 9, 50, 3).rect(12, 54, 76, 16, 5).rect(80, 58, 8, 22, 3).ell(32, 46, 11, 8).rect(44, 40, 42, 18, 8)


@I("cadeau")
def _(k): k.rect(18, 46, 64, 40, 6).rect(14, 32, 72, 16, 5); k.erase(); k.rect(46, 32, 8, 56, 1); k.erase(False); k.ring(38, 23, 9, 6).ring(62, 23, 9, 6)


@I("visage")
def _(k): k.ring(50, 50, 33, 8).ell(38, 46, 4.6, 6.8).ell(62, 46, 4.6, 6.8).cur((38, 62), (43, 70), (57, 70), (62, 62), w=6)


@I("cheveux")
def _(k): k.cur((18, 74), (6, 20), (44, 10), (52, 14), (92, 10), (96, 52), (82, 76), (82, 60), (78, 48), (70, 40), (60, 52), (44, 48), (40, 38), (34, 52), (28, 58), (26, 76), (24, 82), (20, 82), (18, 74), fill=True, close=True)


@I("chapeau")
def _(k): k.cur((22, 62), (22, 30), (44, 16), (58, 18), (80, 20), (92, 38), (86, 52), (80, 44), (74, 42), (72, 50), (74, 56), (76, 60), (78, 62), fill=True, close=True).rect(14, 60, 70, 16, 8).star(86, 58, 8, 4, lw=3)


@I("haut")
def _(k): k.poly((34, 20), (18, 28), (10, 48), (24, 54), (30, 46), (30, 82), (70, 82), (70, 46), (76, 54), (90, 48), (82, 28), (66, 20), (60, 28), (40, 28), r=5)


@I("bas")
def _(k): k.poly((28, 18), (72, 18), (78, 84), (57, 84), (50, 44), (43, 84), (22, 84), r=5)


@I("chaussures")
def _(k): k.cur((14, 34), (14, 28), (36, 28), (38, 34), (44, 48), (62, 48), (76, 54), (88, 58), (90, 66), (88, 72), (60, 74), (30, 74), (14, 72), fill=True, close=True); k.rect(12, 74, 78, 8, 4)


@I("lunettes")
def _(k): k.ring(30, 52, 17, 8).ring(70, 52, 17, 8).cur((44, 48), (47, 43), (53, 43), (56, 48), w=7)


@I("sac_dos")
def _(k): k.rect(24, 26, 52, 60, 18).ring(50, 24, 11, 6, PI, 2 * PI); k.erase(); k.rect(33, 54, 34, 24, 8, False, 5).rect(34, 42, 32, 5, 2); k.erase(False)


@I("collier")
def _(k): k.cur((20, 18), (20, 70), (80, 70), (80, 18), w=8).star(50, 72, 17, 8.5, lw=5)


@I("hasard")
def _(k): k.rect(18, 18, 64, 64, 15); k.erase(); [k.dot(x, y, 6.2) for x, y in ((36, 36), (64, 36), (50, 50), (36, 64), (64, 64))]; k.erase(False)


@I("danse")
def _(k): k.ell(32, 74, 12, 9, -0.35).line((43, 72), (43, 24), (76, 16), (76, 62), w=8).ell(65, 64, 12, 9, -0.35)


@I("salut")
def _(k): k.rect(38, 46, 34, 36, 13); [k.line((x, y0), (x, 58), w=9) for x, y0 in ((42, 32), (51.5, 26), (61, 28), (69.5, 38))]; k.line((38, 66), (26, 54), w=9).ring(36, 40, 24, 5.5, PI * 1.02, PI * 1.38).ring(70, 40, 24, 5.5, PI * 1.66, PI * 1.98)


@I("joie")
def _(k): k.star(50, 50, 24, 12, lw=6); [k.line((50 + math.cos(a) * 34, 50 + math.sin(a) * 34), (50 + math.cos(a) * 42, 50 + math.sin(a) * 42), w=7) for a in [i * PI / 4 + 0.3 for i in range(8)]]


@I("surprise")
def _(k): k.line((50, 18), (50, 56), w=14).dot(50, 78, 8.5)


@I("pensif")
def _(k): k.cur((34, 38), (34, 14), (68, 14), (68, 36), (68, 50), (50, 48), (50, 62), w=11).dot(50, 80, 7.5)


@I("camera")
def _(k): k.rect(12, 32, 76, 48, 12).rect(36, 22, 28, 16, 6); k.erase(); k.dot(50, 56, 16); k.erase(False); k.dot(50, 56, 10)


@I("plus")
def _(k): k.line((50, 24), (50, 76), w=13).line((24, 50), (76, 50), w=13)


@I("moins")
def _(k): k.line((24, 50), (76, 50), w=13)


@I("manger")
def _(k): k.cur((50, 34), (30, 20), (12, 38), (20, 62), (28, 90), (44, 86), (50, 82), (56, 86), (72, 90), (80, 62), (88, 38), (70, 20), (50, 34), fill=True); k.line((50, 32), (56, 14), w=6); k.erase(); k.dot(84, 46, 13).dot(76, 32, 8); k.erase(False)


@I("quete")
def _(k): k.rect(24, 16, 52, 68, 9); k.erase(); [k.rect(42, y, 26, 5, 2) for y in (32, 47, 62)]; [k.dot(34, y + 2.5, 3.6) for y in (32, 47, 62)]; k.erase(False)


print(len(os.listdir(OUT)), "icones")
