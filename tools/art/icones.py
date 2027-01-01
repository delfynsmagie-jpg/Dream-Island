"""Icones de l'interface : traits ronds et pleins, blancs sur fond transparent (teintes par le jeu).

python3 tools/art/icones.py [noms]    tout refaire, ou seulement les icones nommees
"""
import math
import os
import sys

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
        if len(sys.argv) < 2 or name in sys.argv[1:]: k = C(); f(k); k.save(name)
        return f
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


# --- outils
@I("marteau")
def _(k): k.line((24, 80), (58, 40), w=11); k.c.save(); k.c.translate(62, 34); k.c.rotate(0.87); k.rect(-30, -13, 52, 26, 7); k.c.restore()


@I("hache")
def _(k): k.line((26, 84), (62, 30), w=10); k.cur((50, 20), (66, 8), (86, 18), (90, 42), (80, 46), (68, 46), (60, 38), fill=True, close=True)


@I("pioche")
def _(k): k.line((26, 86), (60, 38), w=10); k.cur((30, 22), (48, 12), (80, 24), (88, 60), (76, 44), (56, 32), (30, 22), fill=True, close=True)


@I("pelle")
def _(k): k.line((74, 22), (46, 54), w=9); k.line((64, 12), (86, 32), w=9); k.cur((52, 46), (62, 58), (44, 84), (18, 86), (18, 62), (36, 40), (52, 46), fill=True, close=True)


@I("arrosoir")
def _(k): k.poly((34, 42), (70, 42), (66, 80), (38, 80), r=7); k.line((36, 66), (14, 40), w=8); k.line((8, 44), (20, 34), w=8); k.cur((44, 38), (46, 14), (84, 14), (78, 56), w=7)


@I("canne")
def _(k): k.line((16, 88), (74, 14), w=8); k.cur((74, 14), (90, 26), (88, 44), (84, 58), w=4); k.dot(84, 66, 8); k.dot(34, 74, 9)


@I("filet")
def _(k): k.line((14, 88), (44, 56), w=9); k.ring(62, 36, 24, 7); [k.line((62 + dx, 16), (62 + dx, 56), w=3) for dx in (-9, 3, 14)]; [k.line((42, 36 + dy), (82, 36 + dy), w=3) for dy in (-9, 3, 13)]


# --- construction
@I("construire")
def _(k): [k.rect(x, y, w, 17, 4) for x, y, w in ((10, 71, 36), (52, 71, 38), (10, 48, 18), (34, 48, 34))]; k.c.save(); k.c.translate(70, 27); k.c.rotate(-0.32); k.rect(-18, -9, 36, 18, 4); k.c.restore(); k.line((24, 14), (40, 30), w=8); k.line((24, 30), (40, 14), w=0.1)


@I("chemin")
def _(k): k.cur((40, 88), (10, 62), (84, 52), (58, 14), w=22); k.erase(); [k.dot(x, y, 5) for x, y in ((40, 74), (52, 58), (62, 42), (60, 26))]; k.erase(False)


@I("relief")
def _(k): k.poly((10, 80), (38, 34), (54, 56), (64, 42), (90, 80), r=8); k.line((38, 24), (38, 8), w=6); k.line((30, 15), (38, 7), (46, 15), w=6)


@I("lever")
def _(k): k.cur((12, 82), (30, 82), (32, 52), (50, 52), (68, 52), (70, 82), (88, 82), fill=True, close=True); k.line((50, 42), (50, 14), w=9); k.line((37, 27), (50, 14), (63, 27), w=9)


@I("creuser")
def _(k): k.poly((10, 60), (28, 60), (42, 82), (58, 82), (72, 60), (90, 60), (90, 88), (10, 88), r=5); k.line((50, 14), (50, 50), w=9); k.line((37, 38), (50, 51), (63, 38), w=9)


@I("aplanir")
def _(k): k.rect(12, 66, 76, 18, 7); k.line((22, 40), (78, 40), w=9); k.line((34, 28), (22, 40), (34, 52), w=8); k.line((66, 28), (78, 40), (66, 52), w=8)


@I("pont")
def _(k): k.cur((10, 58), (30, 26), (70, 26), (90, 58), w=12); [k.line((x, y), (x, 78), w=8) for x, y in ((16, 58), (38, 42), (62, 42), (84, 58))]; k.line((8, 80), (92, 80), w=6)


@I("tourner")
def _(k): k.ring(50, 52, 29, 10, -0.35, 4.55); k.poly((84, 24), (84, 52), (60, 44), r=5)


@I("annuler")
def _(k): k.cur((26, 40), (60, 26), (92, 48), (74, 82), w=10); k.poly((38, 20), (14, 42), (42, 58), r=6)


@I("ranger")
def _(k): k.poly((14, 50), (30, 50), (38, 64), (62, 64), (70, 50), (86, 50), (86, 86), (14, 86), r=7); k.line((50, 12), (50, 46), w=9); k.line((37, 34), (50, 47), (63, 34), w=9)


@I("palette")
def _(k): k.cur((50, 14), (88, 14), (96, 60), (68, 62), (54, 62), (68, 88), (46, 88), (12, 86), (8, 14), (50, 14), fill=True, close=True); k.erase(); [k.dot(x, y, 6.5) for x, y in ((34, 38), (54, 28), (72, 40), (28, 60))]; k.erase(False)


@I("gomme")
def _(k): k.c.save(); k.c.translate(52, 46); k.c.rotate(-0.7); k.rect(-34, -17, 68, 34, 9); k.erase(); k.rect(-8, -17, 5, 34, 1); k.erase(False); k.c.restore(); k.line((26, 88), (84, 88), w=7)


@I("deplacer")
def _(k): k.line((50, 14), (50, 86), w=9); k.line((14, 50), (86, 50), w=9); [k.line(*p, w=9) for p in (((39, 25), (50, 14), (61, 25)), ((39, 75), (50, 86), (61, 75)), ((25, 39), (14, 50), (25, 61)), ((75, 39), (86, 50), (75, 61)))]


@I("meuble")
def _(k): k.rect(28, 12, 12, 48, 5); k.rect(28, 48, 46, 13, 5); [k.line((x, 58), (x, 88), w=8) for x in (33, 70)]


@I("coffre")
def _(k): k.cur((14, 46), (14, 14), (86, 14), (86, 46), fill=True, close=True); k.rect(14, 50, 72, 36, 7); k.erase(); k.rect(43, 42, 14, 20, 4); k.erase(False); k.dot(50, 54, 4)


@I("ampoule")
def _(k): k.dot(50, 40, 27); k.poly((38, 60), (62, 60), (59, 72), (41, 72), r=4); k.line((41, 82), (59, 82), w=7); k.erase(); k.line((40, 40), (47, 48), (53, 40), (60, 48), w=4); k.erase(False)


@I("pot")
def _(k): k.poly((28, 56), (72, 56), (65, 88), (35, 88), r=7); k.line((50, 52), (50, 34), w=6); k.ell(36, 30, 18, 9, 0.6); k.ell(64, 26, 18, 9, -0.6)


# --- vie de l'ile
@I("graine")
def _(k): k.line((50, 88), (50, 48), w=8); k.ell(32, 40, 21, 12, 0.5); k.ell(68, 32, 21, 12, -0.5); k.cur((20, 88), (34, 78), (66, 78), (80, 88), fill=True, close=True)


@I("fleur")
def _(k): [k.dot(50 + math.cos(a) * 20, 40 + math.sin(a) * 20, 14) for a in [i * 2 * PI / 5 - PI / 2 for i in range(5)]]; k.erase(); k.dot(50, 40, 9); k.erase(False); k.dot(50, 40, 5); k.line((50, 64), (50, 90), w=7)


@I("poisson")
def _(k): k.cur((14, 50), (30, 20), (58, 22), (72, 50), (58, 78), (30, 80), (14, 50), fill=True, close=True); k.poly((70, 50), (90, 30), (90, 70), r=6); k.erase(); k.dot(32, 44, 5); k.cur((46, 34), (54, 44), (54, 56), (46, 66), w=4); k.erase(False)


@I("insecte")
def _(k): k.ell(32, 38, 22, 17, 0.6); k.ell(68, 38, 22, 17, -0.6); k.ell(36, 66, 15, 12, -0.5); k.ell(64, 66, 15, 12, 0.5); k.erase(); k.line((50, 26), (50, 82), w=15); k.erase(False); k.line((50, 32), (50, 80), w=8); k.cur((48, 28), (42, 18), (36, 14), (32, 12), w=4); k.cur((52, 28), (58, 18), (64, 14), (68, 12), w=4)


@I("fossile")
def _(k):
    pts = []; 
    for i in range(60): a = i * 0.21; r = 5 + i * 0.56; pts.append((50 + math.cos(a) * r, 50 + math.sin(a) * r))
    k.line(*pts, w=9)


@I("bulles")
def _(k):
    for x, y, r in ((40, 58, 29), (73, 30, 17), (77, 72, 10)):
        k.dot(x, y, r); k.erase(); k.dot(x, y, r - 7.5); k.erase(False); k.cur((x - r * 0.50, y - r * 0.10), (x - r * 0.46, y - r * 0.40), (x - r * 0.28, y - r * 0.54), (x - r * 0.08, y - r * 0.56), w=5.5 if r > 12 else 3.5)


@I("goutte")
def _(k): k.cur((50, 12), (62, 34), (78, 46), (78, 62), (78, 94), (22, 94), (22, 62), (22, 46), (38, 34), (50, 12), fill=True, close=True); k.erase(); k.cur((34, 62), (34, 74), (42, 80), (50, 81), w=5); k.erase(False)


@I("note")
def _(k): k.dot(30, 74, 13); k.dot(72, 66, 13); k.line((40, 72), (40, 24), w=7); k.line((82, 64), (82, 16), w=7); k.poly((40, 20), (82, 12), (82, 26), (40, 34), r=5)


# --- meteo et saisons
@I("nuage")
def _(k): k.dot(34, 56, 19).dot(56, 44, 24).dot(74, 60, 16); k.rect(18, 56, 70, 20, 10)


@I("pluie")
def _(k): k.dot(34, 40, 17).dot(56, 30, 22).dot(74, 44, 14); k.rect(20, 40, 66, 18, 9); [k.line((x, 70), (x - 7, 86), w=7) for x in (34, 54, 74)]


@I("orage")
def _(k): k.dot(34, 38, 17).dot(56, 28, 22).dot(74, 42, 14); k.rect(20, 38, 66, 18, 9); k.poly((54, 58), (38, 78), (50, 78), (44, 94), (66, 70), (53, 70), (60, 58), r=3)


@I("neige")
def _(k): [k.line((50, 50), (50 + math.cos(a) * 36, 50 + math.sin(a) * 36), w=7) for a in [i * PI / 3 + PI / 6 for i in range(6)]]; [k.line((50 + math.cos(a) * 24, 50 + math.sin(a) * 24), (50 + math.cos(a + s * 0.42) * 35, 50 + math.sin(a + s * 0.42) * 35), w=5) for a in [i * PI / 3 + PI / 6 for i in range(6)] for s in (-1, 1)]


@I("vent")
def _(k): k.cur((12, 40), (30, 40), (50, 40), (62, 40), (82, 40), (82, 14), (64, 16), w=8); k.cur((12, 58), (40, 58), (60, 58), (74, 58), (94, 60), (88, 86), (72, 80), w=8); k.line((20, 76), (50, 76), w=8)


@I("feuille")
def _(k): k.cur((20, 80), (10, 30), (50, 12), (86, 16), (90, 54), (66, 92), (20, 80), fill=True, close=True); k.erase(); k.line((30, 72), (68, 34), w=5); k.erase(False); k.line((12, 90), (24, 78), w=7)


# --- progression et commerces
@I("songe")
def _(k): k.dot(50, 50, 38); k.erase(); k.ring(50, 50, 30, 4); k.star(50, 51, 17, 8.5, lw=4); k.erase(False)


@I("eclat")
def _(k): k.poly((50, 8), (60, 40), (92, 50), (60, 60), (50, 92), (40, 60), (8, 50), (40, 40), r=6)


@I("livre")
def _(k): k.poly((12, 24), (46, 30), (46, 82), (12, 74), r=7); k.poly((88, 24), (54, 30), (54, 82), (88, 74), r=7)


@I("musee")
def _(k): k.poly((12, 38), (50, 12), (88, 38), r=7); [k.rect(x, 44, 11, 30, 3) for x in (20, 44, 69)]; k.rect(12, 78, 76, 11, 4)


@I("coupe")
def _(k): k.cur((28, 14), (28, 54), (38, 62), (50, 62), (62, 62), (72, 54), (72, 14), fill=True, close=True); k.ring(28, 30, 13, 7, PI / 2, 1.5 * PI); k.ring(72, 30, 13, 7, -PI / 2, PI / 2); k.line((50, 62), (50, 78), w=9); k.rect(30, 78, 40, 11, 5)


@I("profil")
def _(k): k.dot(50, 34, 20); k.cur((14, 88), (16, 50), (84, 50), (86, 88), fill=True, close=True)


@I("amis")
def _(k): k.dot(36, 36, 15); k.cur((10, 82), (12, 50), (60, 50), (62, 82), fill=True, close=True); k.dot(68, 32, 13); k.erase(); k.dot(68, 32, 0.1); k.erase(False); k.cur((68, 82), (72, 60), (64, 54), (60, 52), (78, 46), (92, 60), (92, 82), fill=True, close=True)


@I("calendrier")
def _(k): k.rect(14, 20, 72, 68, 10); k.erase(); k.rect(22, 40, 56, 40, 4); k.erase(False); k.star(50, 60, 15, 7.5, lw=4); [k.line((x, 12), (x, 26), w=8) for x in (32, 68)]


@I("boutique")
def _(k): k.poly((16, 18), (84, 18), (90, 42), (10, 42), r=6); [k.dot(x, 44, 9) for x in (18, 34, 50, 66, 82)]; k.rect(18, 54, 64, 34, 5); k.erase(); k.rect(28, 62, 18, 26, 3); k.rect(56, 62, 18, 12, 3); k.erase(False)


@I("vendre")
def _(k): k.poly((16, 16), (54, 16), (88, 50), (54, 86), (16, 50), r=8); k.erase(); k.dot(32, 32, 7); k.erase(False)


@I("message")
def _(k): k.rect(10, 16, 80, 52, 14); k.poly((26, 62), (48, 62), (28, 86), r=5); k.erase(); [k.dot(x, 42, 5.5) for x in (32, 50, 68)]; k.erase(False)


@I("cle")
def _(k): k.ring(32, 34, 17, 10); k.line((44, 46), (84, 84), w=10); k.line((70, 72), (80, 62), w=9); k.line((58, 60), (66, 52), w=9)


@I("verrou")
def _(k): k.rect(18, 44, 64, 44, 10); k.ring(50, 44, 19, 9, PI, 2 * PI); k.erase(); k.dot(50, 62, 7); k.line((50, 64), (50, 74), w=6); k.erase(False)


@I("drapeau")
def _(k): k.line((22, 10), (22, 90), w=9); k.cur((26, 16), (44, 6), (62, 28), (84, 16), (84, 32), (84, 40), (84, 54), (62, 66), (44, 44), (26, 54), fill=True, close=True)


@I("wifi")
def _(k): [k.ring(50, 74, r, 9, -PI * 0.76, -PI * 0.24) for r in (50, 32)]; k.dot(50, 72, 10)


@I("globe_net")
def _(k): k.ring(50, 50, 37, 7); k.line((13, 50), (87, 50), w=6); k.c.save(); k.c.translate(50, 50); k.c.scale(0.45, 1); k.c.new_sub_path(); k.c.arc(0, 0, 37, 0, 7); k.c.restore(); k.c.set_line_width(6); k.c.stroke()


@I("bouclier")
def _(k): k.cur((50, 10), (62, 20), (76, 22), (86, 22), (88, 58), (72, 80), (50, 92), (28, 80), (12, 58), (14, 22), (24, 22), (38, 20), (50, 10), fill=True, close=True); k.erase(); k.line((34, 50), (46, 62), (68, 38), w=8); k.erase(False)


@I("stop")
def _(k): k.ring(50, 50, 35, 10); k.line((26, 26), (74, 74), w=10)


@I("echange")
def _(k): k.line((16, 34), (78, 34), w=9); k.line((64, 18), (80, 34), (64, 50), w=9); k.line((84, 68), (22, 68), w=9); k.line((36, 52), (20, 68), (36, 84), w=9)


@I("chrono")
def _(k): k.ring(50, 56, 31, 9); k.line((50, 56), (50, 38), w=8); k.line((50, 56), (62, 62), w=7); k.line((40, 12), (60, 12), w=9); k.line((50, 14), (50, 24), w=8)


@I("style")
def _(k): k.poly((22, 88), (30, 62), (74, 16), (86, 28), (42, 74), r=5); k.dot(78, 80, 8); k.star(28, 26, 16, 8, lw=4)


@I("mairie")
def _(k): k.rect(16, 46, 68, 42, 5); k.rect(34, 14, 32, 24, 4); k.rect(24, 34, 52, 8, 4); k.erase(); k.rect(43, 62, 14, 26, 6); k.rect(24, 56, 11, 13, 3); k.rect(65, 56, 11, 13, 3); k.erase(False)


@I("gare")
def _(k): k.rect(20, 18, 60, 54, 14); k.erase(); k.rect(29, 28, 42, 20, 5); k.dot(34, 60, 5); k.dot(66, 60, 5); k.erase(False); k.line((32, 76), (22, 90), w=7); k.line((68, 76), (78, 90), w=7)


@I("kiosque")
def _(k): k.cur((8, 40), (20, 14), (80, 14), (92, 40), fill=True, close=True); [k.line((x, 40), (x, 80), w=7) for x in (20, 50, 80)]; k.rect(10, 80, 80, 10, 4)


@I("fontaine")
def _(k): k.cur((50, 30), (44, 8), (22, 14), (24, 38), w=6); k.cur((50, 30), (56, 8), (78, 14), (76, 38), w=6); k.line((50, 26), (50, 60), w=7); k.poly((14, 60), (86, 60), (74, 86), (26, 86), r=7)


@I("perle")
def _(k): k.dot(50, 44, 30); k.erase(); k.ring(50, 44, 21, 5, PI * 1.05, PI * 1.5); k.erase(False); k.cur((24, 82), (36, 92), (64, 92), (76, 82), w=8)


@I("recherche")
def _(k): k.ring(43, 43, 26, 10); k.line((62, 62), (86, 86), w=12)


@I("tete")
def _(k): k.poly((22, 40), (24, 10), (46, 26), r=6); k.poly((78, 40), (76, 10), (54, 26), r=6); k.ell(50, 54, 35, 31); k.erase(); k.dot(38, 50, 5); k.dot(62, 50, 5); k.cur((42, 66), (46, 72), (54, 72), (58, 66), w=5); k.erase(False)


@I("ile")
def _(k): k.cur((10, 72), (24, 52), (76, 52), (90, 72), fill=True, close=True); k.line((50, 56), (56, 26), w=7); [k.ell(56 + math.cos(a) * 15, 22 + math.sin(a) * 8, 17, 6, a * 0.7) for a in (0.3, 2.9, -0.9, 4.0)]; k.cur((8, 88), (24, 78), (38, 96), (52, 86), (66, 78), (78, 94), (92, 86), w=6)


@I("bras")
def _(k): k.cur((20, 84), (12, 50), (30, 22), (38, 14), (52, 10), (52, 26), (44, 32), (44, 42), (48, 48), (52, 50), (66, 38), (90, 50), (84, 84), fill=True, close=True)


@I("brouillard")
def _(k): k.line((20, 30), (66, 30), w=9); k.line((82, 30), (84, 30), w=9); k.line((14, 47), (30, 47), w=9); k.line((44, 47), (88, 47), w=9); k.line((22, 64), (78, 64), w=9); k.line((34, 81), (62, 81), w=9); k.line((76, 81), (80, 81), w=9)


@I("carnet")
def _(k): k.rect(22, 14, 60, 74, 12); k.erase(); k.line((36, 16), (36, 86), w=4); k.star(59, 48, 15, 7.6, lw=4); k.erase(False); [k.line((14, y), (28, y), w=7) for y in (32, 51, 70)]


@I("medaille")
def _(k): k.poly((30, 12), (46, 12), (56, 44), (42, 48), r=4); k.poly((70, 12), (54, 12), (44, 44), (58, 48), r=4); k.dot(50, 64, 25); k.erase(); k.star(50, 65, 13, 6.6, lw=4); k.erase(False)


@I("jeu")
def _(k): k.cur((14, 68), (16, 30), (24, 28), (36, 30), (44, 34), (56, 34), (64, 30), (76, 28), (84, 30), (86, 68), (88, 86), (74, 84), (66, 66), (60, 60), (40, 60), (34, 66), (26, 84), (12, 86), (14, 68), fill=True, close=True); k.erase(); k.line((24, 46), (40, 46), w=6).line((32, 38), (32, 54), w=6); k.dot(64, 50, 4.6).dot(74, 42, 4.6); k.erase(False)


@I("panier")
def _(k): k.poly((16, 48), (84, 48), (74, 84), (26, 84), r=8); k.cur((26, 46), (26, 8), (74, 8), (74, 46), w=8); k.erase(); [k.line((x, 56), (x2, 78), w=4) for x, x2 in ((36, 38), (50, 50), (64, 62))]; k.erase(False)


@I("gateau")
def _(k): k.rect(16, 52, 68, 34, 9); k.rect(28, 34, 44, 24, 7); k.line((50, 34), (50, 24), w=6); k.ell(50, 14, 4.6, 7); k.erase(); k.cur((18, 64), (28, 74), (36, 74), (42, 64), (50, 74), (58, 74), (64, 64), (70, 72), (78, 72), (84, 64), w=5); k.erase(False)


@I("bloquer")
def _(k): k.ring(50, 50, 33, 11); k.line((28, 28), (72, 72), w=11)


@I("copier")
def _(k): k.rect(34, 34, 50, 52, 10); k.erase(); k.rect(28, 28, 44, 46, 10); k.erase(False); k.rect(16, 14, 50, 54, 10, False, 8)


@I("partage")
def _(k): k.line((28, 50), (72, 26), w=8); k.line((28, 50), (72, 74), w=8); k.dot(26, 50, 14).dot(74, 25, 14).dot(74, 75, 14)


@I("scene")
def _(k): k.rect(12, 14, 76, 12, 5); k.cur((14, 24), (18, 60), (30, 60), (34, 24), fill=True, close=True); k.cur((86, 24), (82, 60), (70, 60), (66, 24), fill=True, close=True); k.cur((36, 24), (40, 40), (60, 40), (64, 24), fill=True, close=True); k.rect(10, 76, 80, 10, 4); k.star(50, 60, 9, 4.6, lw=3)


@I("pomme")
def _(k): k.cur((50, 34), (36, 22), (16, 30), (18, 56), (20, 76), (36, 92), (50, 84), (64, 92), (80, 76), (82, 56), (84, 30), (64, 22), (50, 34), fill=True, close=True); k.cur((50, 32), (50, 22), (54, 16), (60, 12), w=6); k.ell(68, 17, 11, 6, -0.4)


@I("plaine")
def _(k): k.rect(10, 62, 80, 16, 7); k.cur((30, 58), (30, 44), (24, 40), (22, 36), w=6); k.cur((32, 58), (32, 42), (38, 38), (42, 32), w=6); k.cur((66, 58), (66, 46), (62, 42), (60, 38), w=6)


@I("etage1")
def _(k): k.rect(10, 72, 80, 14, 5); k.rect(26, 50, 48, 22, 5)


@I("etage2")
def _(k): k.rect(10, 74, 80, 13, 5); k.rect(20, 52, 60, 20, 5); k.rect(34, 30, 32, 20, 5)


@I("etage3")
def _(k): k.rect(10, 77, 80, 11, 4); k.rect(18, 58, 64, 17, 4); k.rect(28, 39, 44, 17, 4); k.rect(38, 20, 24, 17, 4)


@I("falaise")
def _(k): k.poly((12, 30), (56, 30), (62, 82), (12, 82), r=8); k.line((62, 82), (90, 82), w=10); k.erase(); k.line((14, 48), (36, 46), (58, 50), w=4); k.line((14, 64), (40, 66), (60, 64), w=4); k.line((36, 46), (40, 66), w=4); k.erase(False); k.cur((8, 26), (24, 16), (48, 20), (62, 28), w=8)


@I("rampe")
def _(k): k.poly((10, 82), (72, 42), (90, 42), (90, 82), r=7); k.line((20, 50), (52, 28), w=8); k.line((38, 24), (54, 26), (50, 42), w=7)


@I("riviere")
def _(k): k.cur((38, 8), (10, 30), (86, 40), (54, 62), w=20); k.cur((54, 62), (40, 72), (36, 80), (38, 92), w=20); k.erase(); k.cur((40, 20), (30, 32), (62, 38), (60, 48), w=4); k.cur((48, 64), (42, 72), (40, 78), (40, 86), w=4); k.erase(False)


@I("combler")
def _(k): k.poly((14, 58), (30, 58), (40, 74), (60, 74), (70, 58), (86, 58), (86, 86), (14, 86), r=6); [k.dot(x, y, r) for x, y, r in ((50, 60, 8), (38, 46, 7), (60, 42, 8), (50, 26, 7), (34, 26, 5), (66, 24, 5))]


@I("velo")
def _(k): k.ring(26, 66, 17, 7).ring(76, 66, 17, 7); k.line((26, 66), (42, 38), (68, 38), (50, 66), (26, 66), w=6); k.line((42, 38), (50, 66), w=6); k.line((76, 66), (66, 28), (76, 24), w=6); k.line((34, 30), (48, 30), w=8)


@I("tandem")
def _(k): k.ring(20, 68, 14, 6).ring(80, 68, 14, 6); k.line((20, 68), (34, 42), (74, 42), (80, 68), w=6); k.line((34, 42), (38, 68), (62, 68), (74, 42), w=5); k.line((28, 34), (40, 34), w=7); k.line((56, 34), (68, 34), w=7); k.line((80, 68), (74, 30), (84, 26), w=6)


@I("trottinette")
def _(k): k.dot(20, 80, 10).dot(76, 80, 10); k.line((20, 72), (62, 72), (56, 18), w=8); k.line((42, 18), (70, 18), w=9)


@I("skateboard")
def _(k): k.cur((8, 46), (18, 58), (22, 58), (30, 58), w=11); k.line((30, 58), (70, 58), w=11); k.cur((70, 58), (78, 58), (82, 58), (92, 46), w=11); k.dot(30, 76, 9).dot(70, 76, 9)


@I("roller")
def _(k): k.poly((28, 16), (54, 16), (55, 42), (82, 52), (82, 62), (28, 62), r=8); [k.dot(x, 82, 8) for x in (30, 48, 66, 84)]; k.erase(); k.line((42, 27), (54, 27), w=4); k.line((42, 38), (54, 38), w=4); k.erase(False)


@I("tente")
def _(k): k.poly((50, 20), (90, 82), (10, 82), r=7); k.erase(); k.poly((50, 48), (62, 82), (38, 82), r=3); k.erase(False); k.line((50, 20), (50, 8), w=5); k.poly((52, 6), (66, 11), (52, 16), r=2)


@I("equipe")
def _(k): k.dot(50, 28, 13); k.dot(19, 40, 9).dot(81, 40, 9); k.poly((34, 54), (66, 54), (70, 80), (30, 80), r=12); k.poly((10, 60), (18, 58), (17, 78), (8, 78), r=9); k.poly((90, 60), (82, 58), (83, 78), (92, 78), r=9)


@I("telecharger")
def _(k): k.line((50, 12), (50, 58), w=10); k.line((32, 42), (50, 60), (68, 42), w=10); k.line((15, 64), (15, 85), (85, 85), (85, 64), w=10)


@I("monter")
def _(k): k.line((14, 88), (38, 88), (38, 68), (60, 68), (60, 48), (84, 48), (84, 30), w=10); k.line((26, 56), (26, 14), w=9); k.line((12, 28), (26, 14), (40, 28), w=9)


@I("descendre")
def _(k): k.line((14, 30), (14, 40), (38, 40), (38, 60), (60, 60), (60, 80), (86, 80), w=10); k.line((72, 12), (72, 54), w=9); k.line((58, 40), (72, 54), (86, 40), w=9)


@I("cadre")
def _(k): k.line((28, 30), (50, 10), (72, 30), w=6); k.rect(12, 30, 76, 58, 7); k.erase(); k.rect(22, 40, 56, 38, 3); k.erase(False); k.poly((28, 72), (43, 52), (52, 63), (60, 55), (72, 72), r=3); k.dot(65, 49, 5)


@I("cloture")
def _(k): k.line((8, 48), (92, 48), w=8); k.line((8, 72), (92, 72), w=8); [k.poly((x - 7, 88), (x - 7, 32), (x, 20), (x + 7, 32), (x + 7, 88), r=5) for x in (23, 50, 77)]


@I("tapis")
def _(k): k.poly((27, 24), (73, 24), (89, 68), (11, 68), r=6); [k.line((x, 72), (50 + (x - 50) * 1.05, 86), w=5) for x in (14, 28, 43, 57, 72, 86)]; k.erase(); k.line((33, 32), (67, 32), (77, 60), (23, 60), w=4, close=True); k.poly((50, 39), (60, 46), (50, 53), (40, 46), r=2); k.erase(False)


@I("champ")
def _(k): k.poly((14, 58), (86, 58), (96, 88), (4, 88), r=6); k.erase(); [k.line(a, b, w=4) for a, b in (((36, 62), (30, 86)), ((64, 62), (70, 86)), ((50, 62), (50, 86)))]; k.erase(False); k.line((50, 52), (50, 26), w=6); k.poly((50, 34), (30, 32), (22, 14), (42, 16), r=6); k.poly((50, 30), (68, 28), (76, 10), (57, 12), r=6)


@I("rocher")
def _(k): k.poly((10, 82), (16, 52), (34, 34), (56, 26), (78, 42), (92, 82), r=9); k.erase(); k.line((36, 48), (50, 56), (46, 70), w=4); k.line((66, 46), (62, 58), w=4); k.erase(False)


@I("nager")
def _(k): k.dot(70, 34, 11); k.line((16, 34), (38, 26), (56, 50), w=10); k.cur((8, 66), (22, 54), (36, 78), (50, 66), w=8); k.cur((50, 66), (64, 54), (78, 78), (92, 66), w=8); k.cur((8, 86), (22, 74), (36, 98), (50, 86), w=7); k.cur((50, 86), (64, 74), (78, 98), (92, 86), w=7)


@I("paquebot")
def _(k):
    k.rect(54, 9, 13, 24, 3).rect(36, 30, 36, 13, 4).rect(24, 41, 56, 15, 4).poly((8, 57), (94, 57), (80, 80), (20, 80), r=5)
    k.erase(); [k.dot(x, 48.5, 3.2) for x in (33, 45, 57, 69)]; [k.dot(x, 67, 3.6) for x in (30, 44, 58, 72)]; k.line((52, 17), (70, 17), w=4); k.erase(False)
    k.cur((6, 92), (20, 84), (34, 100), (50, 92), w=6); k.cur((50, 92), (64, 84), (80, 100), (94, 92), w=6)



# --- compagnons et ferme
@I("patte")
def _(k): k.cur((50, 48), (66, 48), (80, 66), (74, 78), (68, 90), (56, 82), (50, 82), (44, 82), (32, 90), (26, 78), (20, 66), (34, 48), (50, 48), fill=True, close=True); [k.ell(x, y, 8.5, 11.5, a) for x, y, a in ((20, 48, -0.5), (38, 28, -0.15), (62, 28, 0.15), (80, 48, 0.5))]


@I("balle")
def _(k): k.dot(50, 50, 34); k.erase(); k.star(50, 50, 15, 7.5, lw=3); k.cur((18, 40), (34, 22), (66, 22), (82, 40), w=4.5); k.cur((18, 60), (34, 78), (66, 78), (82, 60), w=4.5); k.erase(False)


@I("poule")
def _(k): k.cur((14, 40), (22, 62), (34, 62), (46, 50), (52, 44), (52, 26), (66, 24), (80, 22), (86, 36), (80, 48), (88, 74), (62, 82), (46, 80), (24, 78), (10, 62), (14, 40), fill=True, close=True); k.poly((82, 36), (94, 42), (82, 46), r=3); [k.dot(x, y, 5) for x, y in ((60, 21), (68, 17), (76, 21))]; k.line((46, 78), (44, 92), w=5); k.line((58, 78), (58, 92), w=5); k.erase(); k.dot(70, 36, 3.6); k.cur((30, 62), (38, 72), (50, 70), (54, 60), w=4); k.erase(False)


@I("mouton")
def _(k): [k.dot(x, y, 14) for x, y in ((28, 46), (42, 36), (58, 38), (66, 52), (54, 62), (38, 62), (26, 58))]; k.dot(46, 50, 18); k.line((36, 70), (36, 88), w=7); k.line((58, 70), (58, 88), w=7); k.erase(); k.ell(76, 46, 17, 20); k.erase(False); k.ell(76, 47, 12, 15); k.ell(62, 40, 7, 4, 0.5); k.erase(); k.dot(79, 43, 3); k.erase(False)


@I("abeille")
def _(k): k.ell(50, 60, 27, 20); k.ell(38, 32, 11, 17, -0.45); k.ell(62, 32, 11, 17, 0.45); k.erase(); k.line((42, 42), (42, 78), w=6); k.line((56, 42), (56, 78), w=6); k.erase(False); k.line((77, 60), (88, 60), w=6); k.line((26, 46), (18, 36), w=4.5)


@I("oeuf")
def _(k): k.cur((50, 14), (68, 14), (80, 46), (80, 60), (80, 78), (67, 88), (50, 88), (33, 88), (20, 78), (20, 60), (20, 46), (32, 14), (50, 14), fill=True, close=True); k.erase(); k.cur((34, 58), (34, 46), (38, 36), (44, 30), w=5.5); k.erase(False)


@I("epi")
def _(k): k.line((50, 92), (50, 30), w=6); [k.ell(50 + s * 13, y, 6.5, 12, s * 0.65) for y in (34, 50, 66) for s in (-1, 1)]; k.ell(50, 18, 6.5, 12)


@I("grotte")
def _(k): k.cur((8, 88), (6, 60), (14, 38), (32, 24), (48, 12), (74, 14), (84, 34), (94, 52), (94, 70), (92, 88), fill=True, close=True); k.erase(); k.cur((28, 90), (28, 40), (72, 40), (72, 90), fill=True, close=True); k.erase(False); [k.poly((x - w, 88), (x - w, 88 - h * 0.62), (x, 88 - h), (x + w, 88 - h * 0.62), (x + w, 88), r=1) for x, w, h in ((50, 7, 32), (39, 4.5, 17), (61, 4.5, 20))]


@I("champignon")
def _(k): k.cur((8, 50), (8, 20), (30, 8), (50, 8), (70, 8), (92, 20), (92, 50), (92, 60), (70, 59), (50, 59), (30, 59), (8, 60), (8, 50), fill=True, close=True); k.cur((37, 60), (42, 72), (34, 82), (31, 89), (42, 95), (58, 95), (69, 89), (66, 82), (58, 72), (63, 60), fill=True, close=True); k.erase(); k.dot(32, 34, 7.5); k.dot(58, 25, 6.5); k.dot(72, 43, 5.5); k.erase(False)


@I("cristal")
def _(k): k.poly((38, 88), (36, 34), (50, 10), (64, 34), (62, 88), r=3); k.poly((30, 88), (12, 60), (14, 44), (28, 46), (34, 88), r=3); k.poly((70, 88), (88, 56), (86, 40), (72, 42), (66, 88), r=3); k.erase(); k.line((46, 82), (45, 38), w=4.5); k.line((45, 38), (50, 24), w=4.5); k.erase(False)


@I("crayon")
def _(k): k.poly((18, 82), (24, 60), (68, 16), (84, 32), (40, 76), r=3); k.erase(); k.line((60, 25), (75, 40), w=5); k.line((27, 63), (37, 73), w=4); k.erase(False)


@I("pinceau")
def _(k): k.poly((46, 54), (78, 14), (88, 24), (56, 62), r=4); k.cur((44, 52), (30, 52), (26, 66), (24, 74), (22, 82), (16, 86), (12, 88), (30, 92), (52, 88), (56, 66), (54, 60), (50, 54), (44, 52), fill=True, close=True)


@I("seau")
def _(k): k.poly((14, 48), (48, 14), (80, 46), (46, 82), r=6); k.cur((86, 58), (92, 68), (96, 76), (90, 84), (86, 88), (80, 86), (78, 80), (78, 74), (84, 64), (86, 58), fill=True, close=True); k.line((30, 10), (52, 34), w=7); k.erase(); k.poly((26, 46), (48, 24), (68, 44), r=3); k.erase(False); k.line((36, 16), (50, 32), w=6)


@I("miroir")
def _(k): k.line((50, 8), (50, 92), w=5); k.poly((40, 24), (40, 78), (10, 78), r=4); k.poly((60, 24), (60, 78), (90, 78), r=4); k.erase(); k.poly((69, 52), (69, 70), (79, 70), r=2); k.erase(False)


@I("refaire")
def _(k): k.cur((22, 72), (10, 40), (34, 20), (56, 24), (66, 26), (74, 32), (78, 38), w=11); k.poly((92, 20), (92, 52), (62, 46), r=4)


@I("corbeille")
def _(k): k.poly((22, 32), (78, 32), (72, 90), (28, 90), r=6); k.line((14, 24), (86, 24), w=9); k.line((40, 14), (60, 14), w=9); k.erase(); [k.line((x, 44), (x, 78), w=5) for x in (40, 50, 60)]; k.erase(False)


@I("ciseaux")
def _(k): k.ring(28, 74, 12, 7); k.ring(72, 74, 12, 7); k.line((35, 64), (68, 14), w=9); k.line((65, 64), (32, 14), w=9); k.erase(); k.dot(50, 41, 3); k.erase(False)


@I("batterie")
def _(k): k.ell(50, 60, 27, 10).rect(23, 58, 54, 22, 9); k.erase(); k.ell(50, 59, 20, 5.4); k.erase(False); k.line((16, 22), (42, 54), w=6).line((84, 22), (58, 54), w=6).dot(16, 22, 6).dot(84, 22, 6)


@I("guitare")
def _(k): k.dot(35, 66, 21).dot(48, 53, 15); k.line((44, 57), (76, 24), w=9).line((71, 17), (84, 30), w=9); k.erase(); k.dot(39, 62, 7.5); k.erase(False)


@I("basse")
def _(k): k.dot(32, 66, 22); k.erase(); k.dot(44, 80, 14); k.erase(False); k.line((36, 63), (80, 20), w=8).line((72, 12), (88, 28), w=10).star(27, 60, 8, 4, lw=1)


@I("clavier")
def _(k):
    k.rect(12, 32, 76, 40, 7); k.erase(); [k.line((x, 38), (x, 67), w=3) for x in (27, 42.5, 57.5, 73)]; [k.rect(x - 4, 33, 8, 20, 2) for x in (27, 42.5, 57.5, 73)]; k.erase(False)


@I("flute")
def _(k): k.line((16, 72), (82, 34), w=13); k.erase(); [k.dot(x, y, 3.6) for x, y in ((40, 58.2), (50, 52.4), (60, 46.7), (70, 40.9))]; k.erase(False); k.dot(24, 34, 7).line((30, 34), (30, 14), w=4.5).line((30, 14), (42, 18), w=5)


@I("gant")
def _(k): k.ell(56, 40, 28, 26).rect(36, 40, 47, 26, 9).ell(29, 49, 12, 16, -0.25).rect(39, 73, 42, 17, 6); k.erase(); k.line((39, 40), (39, 57), w=4.5).line((52, 55), (72, 55), w=4); k.erase(False)


@I("fantome")
def _(k):
    k.dot(50, 40, 29); k.rect(21, 40, 58, 36, 2); [k.dot(x, 77, 9.7) for x in (30.7, 50, 69.3)]; k.erase(); [k.ell(x, 41, 5.5, 8) for x in (39, 61)]; k.ell(50, 60, 6, 7.5); k.erase(False)


@I("sauter")
def _(k): k.rect(8, 66, 30, 22, 7).rect(62, 66, 30, 22, 7); k.ring(50, 56, 27, 8, PI * 1.03, PI * 1.86); k.poly((66, 45), (87, 40), (80, 59), r=4)


@I("formes")
def _(k): k.dot(28, 32, 19).rect(54, 13, 36, 36, 9); k.cur((10, 78), (32, 52), (56, 102), (90, 66), w=15)


def _table(k, y=0):
    k.poly((12, 46 + y), (88, 46 + y), (88, 78 + y), (12, 78 + y), r=7); k.erase(); k.poly((22, 14 + y), (78, 14 + y), (98, 51 + y), (2, 51 + y), r=5); k.erase(False); k.poly((29, 18 + y), (71, 18 + y), (87, 45 + y), (13, 45 + y), r=7)


def _onde(k, *l):
    k.erase(); [k.cur((x, y), (x + 7, y - 7), (x + 13, y + 7), (x + 20, y), w=4.5) for x, y in l]; k.erase(False)


@I("f_butte")
def _(k): k.poly((15, 44), (85, 44), (80, 80), (20, 80), r=11); k.erase(); k.ell(50, 42, 42, 21); k.erase(False); k.ell(50, 38, 35, 15.5)


@I("f_plateau")
def _(k): _table(k)


@I("f_terrasse")
def _(k): k.poly((4, 56), (96, 56), (96, 78), (4, 78), r=6); k.erase(); k.poly((12, 30), (88, 30), (106, 61), (-6, 61), r=5); k.erase(False); k.poly((18, 33), (82, 33), (95, 55), (5, 55), r=6)


@I("f_montee")
def _(k): _table(k, -8); k.erase(); k.poly((31, 34), (69, 34), (82, 100), (18, 100), r=4); k.erase(False); k.poly((38, 36), (62, 36), (74, 92), (26, 92), r=5); k.erase(); k.line((50, 80), (50, 52), w=6).line((40, 61), (50, 51), (60, 61), w=6); k.erase(False)


@I("f_cascade")
def _(k): _table(k, -8); k.erase(); k.rect(33, 24, 34, 60, 3); k.ell(50, 86, 42, 15); k.erase(False); [k.line((x, 30), (x, 74), w=6) for x in (40, 50, 60)]; k.ell(50, 86, 35, 9)


@I("f_etang")
def _(k): k.ell(50, 52, 42, 29); _onde(k, (28, 46), (52, 60))


@I("f_haricot")
def _(k): k.cur((24, 66), (16, 24), (84, 24), (76, 66), w=36); _onde(k, (22, 56), (41, 33), (60, 56))


@I("f_riviere")
def _(k): k.rect(3, 33, 94, 36, 12); _onde(k, (12, 46), (42, 58), (68, 45))


@I("f_origine")
def _(k): k.ring(50, 54, 31, 10, -PI * 0.42, PI * 1.12); k.poly((46, 6), (72, 24), (46, 42), r=4); k.dot(50, 54, 9)


@I("sifflet")
def _(k): k.dot(36, 58, 25).rect(36, 33, 52, 21, 6).poly((20, 40), (60, 33), (60, 50), (30, 60), r=4); k.erase(); k.dot(36, 59, 10); k.rect(58, 32, 9, 12, 2); k.erase(False); [k.line(a, b, w=6) for a, b in (((52, 22), (48, 9)), ((66, 21), (69, 8)), ((38, 25), (28, 15)))]


@I("cloche")
def _(k): k.cur((14, 72), (16, 36), (32, 22), (50, 22), (68, 22), (84, 36), (86, 72), fill=True); k.rect(6, 72, 88, 11, 5); k.dot(50, 16, 8); k.erase(); k.cur((27, 58), (29, 44), (35, 37), (44, 34), w=5)


@I("etal")
def _(k): k.poly((14, 14), (86, 14), (96, 40), (4, 40), r=5); [k.dot(x, 41, 11.5) for x in (15.5, 38.5, 61.5, 84.5)]; k.erase(); [k.line((x, 17), (y, 40), w=4) for x, y in ((32, 27), (50, 50), (68, 73))]; k.erase(False); k.rect(12, 62, 76, 12, 4); k.rect(14, 44, 7, 46, 2); k.rect(79, 44, 7, 46, 2)


@I("cargo")
def _(k): k.poly((4, 62), (96, 62), (82, 88), (18, 88), r=5); k.rect(14, 42, 20, 16, 3); k.rect(37, 42, 20, 16, 3); k.rect(25, 23, 20, 16, 3); k.poly((64, 58), (64, 22), (84, 22), (84, 58), r=4); k.erase(); k.rect(69, 28, 10, 8, 2)


@I("voiture")
def _(k):
    # une voiture de course vue de cote : un nez bas, un aileron, un casque
    k.poly((8, 58), (22, 50), (36, 48), (62, 48), (94, 60), (94, 68), (8, 68), r=5); k.rect(3, 34, 16, 8, 3); k.line((12, 42), (14, 52), w=6); k.dot(47, 38, 12.5)
    k.erase(); k.dot(25, 69, 18.5); k.dot(75, 69, 18.5); k.rect(48, 33, 13, 6, 3); k.erase(False); k.ring(25, 69, 10.5, 8); k.ring(75, 69, 10.5, 8)


@I("moto")
def _(k):
    # une moto de course vue de cote : deux roues, une selle relevee, un guidon
    k.ring(21, 68, 14.5, 8.5); k.ring(79, 68, 14.5, 8.5); k.poly((30, 44), (56, 40), (70, 44), (62, 60), (40, 62), r=6); k.poly((8, 30), (30, 40), (36, 48), (22, 46), r=5); k.line((66, 24), (72, 42), (79, 68), w=7.5); k.line((54, 24), (68, 24), w=8); k.line((40, 58), (21, 68), w=8)


@I("derapage")
def _(k):
    # deux traces de pneus qui tournent, et une fleche
    k.cur((14, 90), (20, 58), (44, 40), (66, 36), w=10); k.cur((38, 92), (42, 72), (56, 62), (70, 58), w=10); k.poly((66, 14), (94, 40), (66, 70), r=6)
    k.erase(); [k.line(a, b, w=4.5) for a, b in (((8, 74), (26, 78)), ((16, 56), (31, 65)), ((31, 40), (42, 54)), ((34, 76), (50, 82)), ((47, 58), (57, 72)))]


@I("circuit")
def _(k):
    # une boucle de piste, et le damier de l'arrivee
    k.cur((20, 74), (4, 54), (10, 22), (36, 22), (56, 22), (52, 44), (66, 44), (88, 44), (98, 60), (88, 76), (78, 88), (32, 88), (20, 74), w=15)
    [k.rect(66 + 9 * i, 10 + 9 * j, 9, 9, 0.5) for i in range(3) for j in range(3) if (i + j) % 2 == 0]


@I("avion")
def _(k):
    q = lambda *l: tuple((50 + ((x - 50) * 0.7071 - (y - 50) * 0.7071) * 1.02, 50 + ((x - 50) * 0.7071 + (y - 50) * 0.7071) * 1.02) for x, y in l)
    k.line(*q((50, 14), (50, 86)), w=15); k.poly(*q((50, 32), (98, 60), (98, 70), (50, 58), (2, 70), (2, 60)), r=3); k.poly(*q((50, 74), (70, 88), (70, 95), (50, 89), (30, 95), (30, 88)), r=2)


@I("helico")
def _(k): k.ell(38, 58, 30, 21); k.poly((60, 48), (96, 36), (97, 45), (62, 64), r=3); k.dot(93, 40, 9); k.line((4, 24), (76, 24), w=7); k.line((40, 24), (40, 40), w=7); k.line((16, 90), (66, 90), w=6); k.line((28, 76), (26, 90), w=5); k.line((50, 76), (54, 90), w=5); k.erase(); k.cur((13, 56), (16, 46), (24, 42), (34, 42), (34, 50), (34, 54), (34, 57), fill=True)

# --- les nouveautes de la 0.25 ---------------------------------------------------------------------------------------------------------

@I("braise")
def _(k):
    # une flamme, et son coeur
    k.cur((50, 10), (56, 28), (82, 40), (80, 64), (78, 84), (62, 92), (50, 92), (36, 92), (20, 82), (20, 62), (20, 48), (30, 42), (33, 30), (40, 34), (42, 40), (43, 46), (50, 38), (52, 24), (50, 10), fill=True, close=True)
    k.erase(); k.cur((51, 54), (54, 62), (64, 66), (62, 76), (60, 84), (54, 86), (50, 86), (44, 86), (37, 82), (38, 74), (39, 66), (48, 64), (51, 54), fill=True, close=True); k.erase(False)


@I("telephone")
def _(k): k.rect(27, 8, 46, 84, 11); k.erase(); k.rect(34, 20, 32, 52, 4); k.dot(50, 82, 4.6); k.line((44, 14), (56, 14), w=3.6); k.erase(False); k.heart(50, 47, 10)


@I("ballon")
def _(k):
    # une montgolfiere
    k.cur((50, 6), (76, 6), (86, 26), (84, 40), (82, 54), (68, 62), (62, 70), (38, 70), (38, 70), (38, 70), (32, 62), (18, 54), (16, 40), (14, 26), (24, 6), (50, 6), fill=True, close=True); k.rect(40, 80, 20, 14, 4)
    k.erase(); k.cur((40, 12), (30, 26), (32, 50), (44, 66), w=4.5); k.cur((60, 12), (70, 26), (68, 50), (56, 66), w=4.5); k.erase(False); k.line((40, 70), (43, 82), w=4); k.line((60, 70), (57, 82), w=4)


@I("parachute")
def _(k):
    k.cur((10, 44), (10, 4), (90, 4), (90, 44), (82, 36), (74, 36), (68, 44), (60, 36), (40, 36), (32, 44), (26, 36), (18, 36), (10, 44), fill=True, close=True)
    for x in (12, 34, 66, 88): k.line((x, 44), (50, 74), w=4)
    k.dot(50, 74, 7.5); k.line((50, 80), (50, 92), w=8)


@I("piscine")
def _(k):
    # un toboggan qui plonge dans l'eau
    k.line((22, 12), (22, 62), w=7); k.line((38, 12), (38, 50), w=7); [k.line((22, y), (38, y), w=5.5) for y in (24, 38)]; k.cur((38, 16), (58, 18), (56, 50), (84, 54), w=10)
    for y in (72, 88): k.cur((8, y), (16, y - 8), (24, y - 8), (32, y), (40, y + 8), (48, y + 8), (56, y), (64, y - 8), (72, y - 8), (80, y), (84, y + 4), (88, y + 5), (93, y + 5), w=7)


@I("cabane")
def _(k):
    # une cabane perchee dans un arbre
    k.rect(44, 58, 13, 34, 3); k.dot(20, 40, 15).dot(80, 40, 15).dot(28, 58, 11).dot(72, 58, 11); k.erase(); k.poly((22, 38), (50, 10), (78, 38), (78, 66), (22, 66), r=4); k.erase(False)
    k.poly((26, 36), (50, 13), (74, 36), r=6); k.rect(31, 38, 38, 25, 3); k.erase(); k.rect(43, 44, 14, 19, 5); k.erase(False)


@I("restaurant")
def _(k):
    # une cloche de service sur son plateau
    k.ring(50, 24, 5, 5); k.cur((14, 68), (16, 20), (84, 20), (86, 68), fill=True, close=True); k.rect(8, 74, 84, 11, 5); k.erase(); k.cur((28, 58), (30, 44), (40, 38), (48, 38), w=5.5); k.erase(False)


@I("borne")
def _(k):
    # une borne d'arcade
    k.poly((26, 12), (70, 12), (70, 40), (80, 56), (72, 62), (72, 90), (26, 90), r=7); k.erase(); k.rect(33, 20, 30, 22, 4); k.line((44, 56), (44, 49), w=4.5); k.dot(44, 48, 4.6); k.dot(58, 56, 3.8); k.dot(66, 54, 3.2); k.line((36, 74), (62, 74), w=5); k.erase(False)


@I("maquillage")
def _(k):
    # un visage peint en tigre
    k.dot(50, 52, 36).dot(20, 24, 12).dot(80, 24, 12); k.erase(); k.dot(37, 50, 4.6).dot(63, 50, 4.6); k.cur((38, 66), (44, 74), (56, 74), (62, 66), w=5)
    [k.line(a, b, w=5) for a, b in (((50, 20), (50, 34)), ((38, 23), (41, 34)), ((62, 23), (59, 34)), ((16, 56), (28, 58)), ((19, 68), (30, 66)), ((84, 56), (72, 58)), ((81, 68), (70, 66)))]; k.erase(False)


@I("tape")
def _(k):
    # deux mains qui se tapent
    for s in (-1, 1):
        x = lambda v: 50 + s * v; k.poly((x(6), 50), (x(26), 44), (x(32), 62), (x(24), 80), (x(10), 78), r=8); [k.line((x(a), 50), (x(b), c), w=7.5) for a, b, c in ((9, 8, 24), (17, 19, 22), (25, 30, 28))]; k.line((x(28), 66), (x(40), 54), w=7.5)
    k.line((50, 4), (50, 14), w=5); k.line((34, 8), (38, 16), w=5); k.line((66, 8), (62, 16), w=5)


@I("sousmarin")
def _(k):
    k.ell(48, 60, 36, 23); k.rect(38, 26, 22, 20, 6); k.line((50, 26), (50, 12), (64, 12), w=6.5); k.poly((84, 46), (94, 42), (94, 78), (84, 74), r=4); k.erase(); k.ring(34, 58, 7.5, 5); k.dot(56, 58, 5).dot(70, 58, 4); k.erase(False); k.dot(78, 22, 4).dot(88, 12, 3)


@I("foot")
def _(k):
    k.dot(50, 50, 40); k.erase(); k.poly(*[(50 + 13 * math.cos(-PI / 2 + i * 2 * PI / 5), 50 + 13 * math.sin(-PI / 2 + i * 2 * PI / 5)) for i in range(5)], r=3)
    for i in range(5): a = -PI / 2 + i * 2 * PI / 5; k.line((50 + 17 * math.cos(a), 50 + 17 * math.sin(a)), (50 + 29 * math.cos(a), 50 + 29 * math.sin(a)), w=4.5); k.dot(50 + 36 * math.cos(a), 50 + 36 * math.sin(a), 7.5)
    k.erase(False); k.ring(50, 50, 38.5, 4)


@I("couronne")
def _(k): k.poly((12, 30), (32, 50), (50, 16), (68, 50), (88, 30), (80, 74), (20, 74), r=6); k.rect(18, 80, 64, 10, 4); k.dot(12, 26, 6).dot(50, 12, 6).dot(88, 26, 6)


@I("vote")
def _(k):
    # une urne, et un bulletin avec un coeur
    k.rect(12, 50, 76, 40, 7); k.erase(); k.line((32, 58), (68, 58), w=5.5); k.erase(False); k.rect(30, 8, 40, 46, 4); k.erase(); k.heart(50, 32, 12); k.rect(26, 52, 48, 4, 1); k.erase(False)


@I("bouton")
def _(k):
    # un gros bouton sur son socle
    k.poly((16, 78), (24, 62), (76, 62), (84, 78), (84, 88), (16, 88), r=5); k.cur((28, 56), (30, 34), (70, 34), (72, 56), fill=True, close=True); k.line((50, 8), (50, 22), w=6); k.line((24, 16), (31, 28), w=6); k.line((76, 16), (69, 28), w=6)


@I("fer")
def _(k):
    # un fer a cheval
    k.cur((26, 86), (4, 50), (14, 14), (50, 14), (86, 14), (96, 50), (74, 86), w=17); k.erase(); [k.dot(x, y, 3.3) for x, y in ((24, 68), (19, 46), (30, 26), (50, 18), (70, 26), (81, 46), (76, 68))]; k.erase(False)


@I("reserve")
def _(k):
    # des jumelles
    for x in (29, 71): k.dot(x, 64, 21); k.poly((x - 9, 28), (x + 9, 28), (x + 15, 60), (x - 15, 60), r=5); k.rect(x - 10, 16, 20, 10, 3)
    k.rect(42, 42, 16, 18, 4); k.erase(); [k.ring(x, 64, 12, 4.5) for x in (29, 71)]; k.erase(False)


@I("code")
def _(k):
    # un cadenas, et ses chiffres
    k.ring(50, 36, 19, 10, PI, 2 * PI); k.line((31, 36), (31, 48), w=10); k.line((69, 36), (69, 48), w=10); k.rect(16, 46, 68, 42, 9); k.erase(); [k.dot(x, 67, 5.2) for x in (32, 50, 68)]; k.erase(False)


@I("alliance")
def _(k): k.ring(36, 60, 24, 9); k.ring(64, 60, 24, 9); k.poly((50, 6), (60, 16), (50, 28), (40, 16), r=4)


@I("guide")
def _(k):
    # des pas qui menent quelque part
    k.poly((78, 8), (92, 22), (78, 36), (78, 28), (60, 28), (60, 16), (78, 16), r=3); [k.dot(x, y, r) for x, y, r in ((48, 26, 6), (36, 38, 6.5), (30, 54, 7), (36, 70, 7.5), (50, 82, 8), (68, 84, 8))]


@I("poney")
def _(k):
    # une tete de cheval de profil, et sa criniere
    k.poly((34, 92), (38, 62), (30, 58), (12, 62), (6, 50), (20, 32), (40, 20), (44, 6), (56, 18), (74, 30), (84, 52), (86, 92), r=7); k.erase(); k.dot(37, 37, 5); k.dot(14, 50, 3); k.line((56, 26), (66, 40), (70, 58), (71, 84), w=5.5); k.erase(False)
    [k.cur(a, b, c, d, w=8) for a, b, c, d in (((66, 22), (80, 20), (90, 28), (92, 38)), ((78, 36), (92, 38), (98, 50), (97, 60)))]


@I("dragon")
def _(k):
    # une tete de dragon, deux cornes, et un petit nuage de fumee
    k.poly((30, 92), (36, 66), (18, 66), (8, 56), (12, 44), (34, 38), (44, 28), (62, 28), (80, 42), (88, 66), (88, 92), r=7); k.cur((50, 28), (54, 16), (66, 8), (80, 8), w=9); k.cur((66, 32), (74, 24), (84, 20), (94, 22), w=8); k.erase(); k.dot(46, 46, 5.2); k.dot(18, 53, 3); k.line((16, 62), (36, 61), w=4); k.erase(False); [k.dot(x, y, r) for x, y, r in ((12, 24, 7), (22, 14, 5), (6, 12, 3.4))]


@I("biberon")
def _(k):
    # une tetine, une bague, et du lait jusqu'a mi-hauteur
    k.cur((40, 22), (42, 4), (58, 4), (60, 22), fill=True, close=True); k.rect(30, 24, 40, 12, 4); k.rect(28, 40, 44, 54, 12); k.erase(); k.rect(35, 47, 30, 15, 4); [k.line((58, y), (65, y), w=3.6) for y in (70, 79)]; k.erase(False)


@I("brosse")
def _(k):
    # une brosse a poney, ses poils et un eclat
    k.rect(10, 34, 66, 22, 10); [k.line((18 + 10 * i, 60), (18 + 10 * i, 78), w=6) for i in range(6)]; k.erase(); k.cur((22, 42), (34, 38), (52, 38), (64, 42), w=4.5); k.erase(False); k.star(84, 20, 13, 5.5, 4, 0) if hasattr(k, "star") else k.poly((84, 6), (88, 16), (98, 20), (88, 24), (84, 34), (80, 24), (70, 20), (80, 16), r=2)


@I("cape")
def _(k):
    # une cape qui vole, tenue par une broche
    k.poly((34, 16), (66, 16), (84, 84), (68, 78), (56, 90), (42, 80), (28, 90), (14, 80), r=7); k.erase(); k.dot(50, 22, 7); [k.line(a, b, w=4) for a, b in (((40, 38), (32, 72)), ((52, 38), (54, 74)), ((62, 38), (70, 66)))]; k.erase(False); k.dot(50, 22, 4)


@I("masque")
def _(k):
    # un loup de carnaval, et une plume
    k.cur((6, 46), (24, 34), (40, 42), (50, 48), w=2); k.poly((8, 44), (30, 38), (50, 46), (70, 38), (92, 44), (88, 64), (70, 76), (56, 66), (50, 60), (44, 66), (30, 76), (12, 64), r=8); k.erase(); k.ell(31, 55, 9.5, 6.5, 0.25); k.ell(69, 55, 9.5, 6.5, -0.25); k.erase(False); k.cur((72, 36), (66, 20), (74, 8), (92, 6), (90, 20), (84, 32), fill=True, close=True) if False else k.poly((72, 34), (70, 18), (88, 6), (90, 20), r=6)


@I("fusee")
def _(k):
    # un feu d'artifice qui s'ouvre
    for i in range(10):
        a = i * PI / 5; k.line((50 + 14 * math.cos(a), 40 + 14 * math.sin(a)), (50 + 28 * math.cos(a), 40 + 28 * math.sin(a)), w=6.5); k.dot(50 + 38 * math.cos(a), 40 + 38 * math.sin(a), 3.8) if i % 2 == 0 else None
    k.dot(50, 40, 6.5); k.cur((50, 74), (52, 82), (46, 88), (50, 96), w=5)


@I("bete_assise")
def _(c): c.ell(46, 66, 19, 22, -0.25).ell(60, 32, 16, 14).poly((50, 24), (47, 10), (58, 19), r=4).poly((66, 20), (75, 9), (74, 25), r=4).rect(58, 58, 9, 30, 4).rect(30, 80, 42, 9, 4); c.line((28, 74), (16, 66), (17, 52), w=8)


@I("bete_saute")
def _(c):
    c.ell(48, 42, 27, 14, -0.42).ell(74, 26, 14, 12).poly((66, 18), (63, 5), (73, 14), r=4).poly((79, 15), (87, 4), (86, 20), r=4); c.line((62, 46), (76, 54), w=9); c.line((32, 56), (20, 68), w=9); c.line((24, 48), (11, 50), w=7)
    for x in (22, 46, 70): c.line((x, 88), (x + 10, 88), w=7)


@I("bete_tourne")
def _(c): c.ell(50, 58, 15, 13).ell(50, 38, 13, 11).poly((41, 31), (38, 19), (48, 28), r=4).poly((52, 28), (62, 19), (59, 31), r=4); c.ring(50, 50, 38, w=8, a=0.35, b=2.75); c.ring(50, 50, 38, w=8, a=3.5, b=5.9); c.poly((6, 62), (18, 72), (22, 56), r=3).poly((94, 38), (82, 28), (78, 44), r=3)


@I("bete_couchee")
def _(c): c.ell(42, 66, 30, 15).ell(74, 54, 15, 13).poly((65, 46), (62, 32), (72, 42), r=4).poly((79, 42), (88, 32), (86, 48), r=4).rect(20, 74, 62, 9, 4); c.line((14, 68), (8, 58), (12, 46), w=7)


@I("cocarde")
def _(c):
    c.poly((36, 56), (24, 92), (38, 86), (46, 94), (52, 60), r=3).poly((64, 56), (76, 92), (62, 86), (54, 94), (48, 60), r=3)
    for k in range(12): c.dot(50 + 24 * math.cos(k * PI / 6), 36 + 24 * math.sin(k * PI / 6), 8)
    c.dot(50, 36, 22); c.erase(); c.ring(50, 36, 17, w=4); c.dot(50, 41, 7)
    for x, y in ((41, 33), (47, 28), (53, 28), (59, 33)): c.dot(x, y, 3.4)


@I("question")
def _(c):
    c.rect(10, 8, 80, 84, 24); c.erase(); c.cur((34, 37), (34, 20), (66, 20), (66, 39), (66, 52), (50, 50), (50, 62), w=10); c.dot(50, 76, 6.4)


@I("labyrinthe")
def _(c):
    w = 8.5
    c.line((42, 90), (10, 90), (10, 10), (90, 10), (90, 90), (60, 90), w=w); c.line((28, 72), (28, 28), (72, 28), (72, 54), w=w); c.line((46, 90), (46, 72), w=w).line((72, 72), (50, 72), w=w).line((50, 46), (50, 54), w=w); c.dot(50, 50, 7.5)


@I("parade")
def _(c):
    c.rect(8, 58, 84, 22, 10).poly((24, 58), (34, 40), (66, 40), (76, 58), r=5); c.erase(); c.rect(37, 46, 11, 11, 3).rect(52, 46, 11, 11, 3); c.erase(False)
    c.dot(28, 82, 10).dot(72, 82, 10); c.erase(); c.dot(28, 82, 4).dot(72, 82, 4); c.erase(False)
    c.line((40, 40), (30, 24), w=4).line((52, 40), (52, 20), w=4).line((62, 40), (74, 24), w=4); c.ell(27, 16, 9, 11).ell(52, 11, 9, 11).ell(77, 17, 9, 11)


@I("balance")
def _(c):
    c.line((50, 14), (50, 84), w=9).line((14, 26), (86, 26), w=8); c.rect(28, 82, 44, 11, 5); c.dot(50, 15, 8)
    for x in (18, 82): c.line((x, 28), (x - 14, 54), w=4.5).line((x, 28), (x + 14, 54), w=4.5); c.c.new_path(); c.c.arc(x, 54, 17, 0, PI); c.c.close_path(); c.c.fill()


@I("dalle")
def _(c):
    c.ell(50, 58, 44, 28); c.erase(); c.ell(50, 54, 35, 20); c.erase(False); c.star(50, 54, 17, 8.5, lw=3)


# --- les quatorze maisons de jeux de la ville (0.27)
@I("quille")
def _(c):
    def q(x, k):
        y = lambda v: 92 - v * k
        c.cur((x - 10 * k, y(0)), (x - 17 * k, y(28)), (x - 15 * k, y(38)), (x - 7 * k, y(54)), (x - 4 * k, y(62)), (x - 10 * k, y(68)), (x - 8 * k, y(78)), (x - 6 * k, y(85)), (x + 6 * k, y(85)), (x + 8 * k, y(78)), (x + 10 * k, y(68)), (x + 4 * k, y(62)), (x + 7 * k, y(54)), (x + 15 * k, y(38)), (x + 17 * k, y(28)), (x + 10 * k, y(0)), fill=True, close=True)
        c.erase(); c.rect(x - 9 * k, y(61), 18 * k, 4.4 * k, 1).rect(x - 9 * k, y(69), 18 * k, 4.4 * k, 1); c.erase(False)
    q(33, 0.98); c.erase(); c.dot(66, 68, 29); c.erase(False); c.dot(66, 68, 24); c.erase(); c.dot(60, 57, 3.6).dot(71, 55, 3.6).dot(68, 66, 3.6); c.erase(False)


@I("globe_neige")
def _(c):
    c.ring(50, 42, 34, w=7); c.poly((24, 80), (76, 80), (84, 92), (16, 92), r=5); c.dot(44, 57, 11.5).dot(44, 40, 8); c.poly((66, 32), (76, 50), (56, 50), r=4); c.line((66, 50), (66, 62), w=5)
    for x, y in ((34, 26), (52, 20), (60, 24), (28, 44)): c.dot(x, y, 3.2)


@I("toque")
def _(c):
    for x, y, r in ((30, 38, 19), (50, 29, 20), (70, 38, 19)): c.dot(x, y, r)
    c.rect(28, 42, 44, 34, 4); c.rect(26, 80, 48, 12, 5); c.erase(); c.line((40, 56), (40, 72), w=4).line((50, 56), (50, 72), w=4).line((60, 56), (60, 72), w=4); c.erase(False)


@I("patin_glace")
def _(c):
    c.poly((24, 12), (50, 12), (50, 38), (62, 48), (82, 52), (86, 66), (24, 66), r=7); c.erase(); c.line((38, 24), (50, 24), w=4).line((40, 35), (52, 35), w=4); c.erase(False); c.line((34, 70), (34, 84), w=6).line((72, 70), (72, 84), w=6); c.cur((14, 86), (40, 86), (70, 86), (80, 86), (88, 86), (93, 82), (93, 76), w=7)


@I("tasse")
def _(c):
    c.cur((16, 40), (17, 74), (30, 84), (45, 84), (60, 84), (73, 74), (74, 40), fill=True, close=True); c.ring(75, 55, 13, w=7); c.rect(12, 88, 66, 7, 3.5)
    for x in (32, 46, 60): c.cur((x, 32), (x - 7, 25), (x + 7, 18), (x, 9), w=5.5)


@I("golf")
def _(c):
    c.line((40, 12), (40, 78), w=7); c.poly((45, 14), (80, 27), (45, 40), r=5); c.ell(48, 82, 38, 11); c.erase(); c.ell(41, 80, 11, 4); c.erase(False); c.erase(); c.dot(74, 70, 15); c.erase(False); c.dot(74, 70, 11.5)


@I("podium")
def _(c):
    c.poly((50, 12), (56, 20), (70, 24), (66, 40), (60, 42), (78, 74), (22, 74), (40, 42), (34, 40), (30, 24), (44, 20), r=5); c.rect(8, 82, 84, 11, 5); c.erase(); c.line((41, 44), (59, 44), w=4); c.erase(False)


@I("chaise")
def _(c):
    c.line((28, 12), (28, 92), w=9).line((28, 54), (70, 54), w=14).line((70, 58), (70, 92), w=9); c.rect(24, 10, 12, 40, 6); c.dot(64, 30, 7.5).dot(86, 24, 7.5); c.line((71, 30), (71, 10), (93, 5), (93, 24), w=5)


@I("cadenas")
def _(c):
    c.rect(18, 44, 64, 48, 12); c.cur((32, 46), (32, 30), (34, 12), (50, 12), (66, 12), (68, 30), (68, 46), w=9); c.erase(); c.dot(50, 62, 7.5).poly((50, 62), (54, 78), (46, 78), r=3); c.erase(False)


@I("melon")
def _(c):
    c.cur((22, 66), (20, 30), (34, 16), (50, 16), (66, 16), (80, 30), (78, 66), fill=True, close=True); c.ell(50, 72, 45, 12); c.erase(); c.line((22, 58), (78, 58), w=5); c.erase(False)


@I("casque")
def _(c):
    c.cur((16, 68), (14, 34), (30, 18), (50, 18), (70, 18), (86, 34), (84, 68), fill=True, close=True); c.rect(6, 72, 88, 13, 6.5); c.erase(); c.line((38, 26), (36, 62), w=4.5).line((62, 26), (64, 62), w=4.5); c.erase(False); c.rect(42, 10, 16, 20, 6)


@I("dames")
def _(c):
    c.rect(8, 8, 84, 84, 10); c.erase()
    for i in range(4):
        for j in range(4):
            if (i + j) % 2: c.rect(14 + 18 * i, 14 + 18 * j, 18, 18, 1)
    c.erase(False); c.dot(59, 41, 7.5).dot(41, 23, 7.5); c.erase(); c.dot(50, 68, 15); c.erase(False); c.dot(50, 68, 11)


@I("tampon")
def _(c):
    c.dot(50, 24, 15); c.poly((44, 32), (56, 32), (60, 56), (40, 56), r=5); c.rect(18, 56, 64, 17, 8); c.rect(14, 82, 72, 10, 5)


@I("passeport")
def _(c):
    c.rect(18, 8, 64, 84, 11); c.erase(); c.ring(50, 42, 19, w=5); c.star(50, 42, 11, 5.5, lw=2); c.line((34, 76), (66, 76), w=5.5); c.erase(False)


@I("couteau")
def _(c):
    c.cur((10, 78), (20, 52), (44, 24), (66, 12), (70, 20), (70, 30), (66, 38), fill=True); c.poly((12, 78), (62, 32), (66, 38), (40, 64), r=5); c.erase(); c.line((56, 24), (76, 46), w=5); c.erase(False)
    c.line((72, 36), (90, 54), w=15)


@I("melanger")
def _(c):
    c.line((50, 46), (74, 10), w=9); c.dot(75, 9, 6.5); c.cur((8, 46), (12, 78), (30, 90), (50, 90), (70, 90), (88, 78), (92, 46), fill=True, close=True); c.rect(4, 40, 92, 11, 5.5); c.erase(); c.ring(50, 50, 27, w=5, a=0.5, b=1.25); c.erase(False)


print(len(os.listdir(OUT)), "icones")
