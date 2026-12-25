"""Palettes et dessins tout prets du carnet de motifs. Ecrit data/motifs.json.

Un dessin tient en 257 caracteres : la palette (0 a e), puis 16 lignes de 16 cases ; « 0 » est une case vide,
« 1 » a « f » une couleur de la palette. python3 tools/contenu/motifs.py [planche.png]
"""
import json
import os
import sys

import numpy as np

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
# nom, niveau, quinze couleurs
PALETTES = [
    ("Arc-en-ciel", 7, "E8433F F47B36 F9B233 FBE04B 8CCB4A 2FA36B 2BB7C4 3E86E0 4A56C8 8B55D6 E15FB0 FFFFFF A9A3B5 5B4A6B 2B2440"),
    ("Pastel", 7, "FFB3B5 FFCFA6 FFE7A8 FFF6CF D5EDB3 AEE3C6 AEE6EC B5D3F7 C5C2F5 E0C2F2 F9C6E2 FFFFFF D8D2DE 9C90AC 5E5373"),
    ("Encre et papier", 7, "FFFFFF F4EBDD E2D3BE C8B49C A08A75 77614F 4F3E36 2C2220 E9E9EE C4C4CF 9496A4 686A7A 3F4152 1C1D2A D9403C"),
    ("Forêt", 10, "F0F3C8 CFE08A 9CC65A 6AA748 3F8243 2A5E3B 1C3F2F C9A26A 9A6F42 6B4A2E 3F2C20 E9D9B5 E36B4A F2B93F 8FB8B0"),
    ("Bord de mer", 13, "FFFFFF E6F7F5 B2E6E6 74CBDA 3FA6CC 2678B4 1D4E8C 152F5E FBE7BE F2CB8C D9A05F FF8A6B E8553F 6FC5A0 5E6B7A"),
    ("Bonbons", 18, "FFFFFF FFE3F0 FFB4D8 FF7AB9 EE3E94 B52078 C6F5EC 6FE0D0 21B8AE FFF39A FFD23E FF9D3B C9A6FF 8A5CF0 4B2A8C"),
    ("Automne", 20, "FFF3DC F9D9A0 F4B85A E88F34 D0622A A63F26 742A22 431C1C C9B458 93903A 5C6630 8A5A3C D98E6A B9A18A F26D4E"),
    ("Nuit étoilée", 21, "FFFBE0 FFE68A FFC94A E4E0FF B8B0F5 8A7BE6 5F4FC4 3F3592 2A2466 181440 0D0A26 6FC8F0 3E7FD0 F08AC0 8C3F8F"),
    ("Volcan", 22, "FFF6D8 FFE07A FFB52E FF7F1E F04A1C C4241C 861420 4E0E20 27101C 6E6470 4A4250 2C2836 C8B8B4 9A8480 3FC7B8"),
    ("Glacier", 23, "FFFFFF EEF8FF D4ECFB B0DBF5 84C2EA 5AA0DA 3C78BE 2B5494 1E3768 DCE3EE B3BECF 808EA6 566279 C9F3E6 F5C9DC"),
    ("Épices", 25, "FFF5E0 FBDE9C F5C043 E09A26 BE6B1E 8C431C 5A2818 D94F2B A82E24 6F1D22 C2A13A 7F7A2C 4C5A2A 2F6B62 E8A58C"),
    ("Jardin", 26, "FFFFFF FFF0A8 FFD24A FF9FB0 F5637F C9335C D9B5F2 A374D9 6A3FA6 DDF0A5 A5D45E 5FA843 327A3C 1F4F33 8C6242"),
    ("Crépuscule", 27, "FFF1D6 FFD3A0 FFA880 FB7C78 E2567E B23C86 7E2F86 50287A 2F2060 1A1644 F9E07F 9CC4E8 5E8AC8 C7A5C9 6B4F73"),
    ("Minéral", 28, "F7F4F0 DDD6D2 B9AFAE 8F8588 675F68 433E4B 26232F CBE8DF 8CCBBB 4F9F92 2C6B68 E7D2EE B48CCB 7A5299 E2B866"),
    ("Or et ombre", 29, "FFFBEA FFF0B5 FFDF70 F7C437 D99F1F A87414 744C10 45300E 241A0C FFFFFF BFBAC8 7E778C 4A4458 25212F B83A4B"),
]
CASES = [(7, 4), (10, 6), (14, 8), (20, 12), (24, 16)]      # niveau, dessins que l'on peut garder
Y, X = np.mgrid[0:16, 0:16] + 0.5


class M:
    def __init__(self, fond=0): self.g = np.full((16, 16), fond)
    def disque(self, x, y, r, c, ry=None): self.g[((X - x) / r) ** 2 + ((Y - y) / (ry or r)) ** 2 <= 1.0] = c; return self
    def anneau(self, x, y, r0, r1, c, haut=False): d = np.hypot(X - x, Y - y); self.g[(d >= r0) & (d < r1) & ((Y < y) | (not haut))] = c; return self
    def poly(self, P, c):
        P = np.asarray(P, float); dedans = np.zeros((16, 16), bool); n = len(P)
        for i in range(n):
            (x0, y0), (x1, y1) = P[i], P[(i + 1) % n]; k = (y0 > Y) != (y1 > Y); dedans ^= k & (X < (x1 - x0) * (Y - y0) / (y1 - y0 + 1e-12) + x0)
        self.g[dedans] = c; return self
    def pts(self, c, *P): [self.g.__setitem__((y, x), c) for x, y in P]; return self
    def rect(self, x0, y0, x1, y1, c): self.g[y0:y1 + 1, x0:x1 + 1] = c; return self
    def bord(self, c, sur=0):
        """Un lisere autour de tout ce qui est peint."""
        p = np.pad(self.g != sur, 1); v = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]; self.g[(self.g == sur) & v] = c; return self
    def texte(self): return "".join("%x" % v for v in self.g.reshape(-1))


def etoile(cx, cy, r, k=0.46): return [(cx + np.sin(i * np.pi / 5) * (r if i % 2 == 0 else r * k), cy - np.cos(i * np.pi / 5) * (r if i % 2 == 0 else r * k)) for i in range(10)]


def lignes(t): return "".join(t.split())


MODELES = [
    # nom, palette, dessin
    ("Étoile", 0, M().poly(etoile(8, 8.4, 7.2, 0.52), 4).bord(3).pts(15, (6, 7), (9, 7), (6, 8), (9, 8)).pts(1, (5, 9), (10, 9)).pts(15, (7, 10), (8, 10)).texte()),
    ("Cœur", 0, M().disque(5.0, 5.4, 3.4, 1).disque(11.0, 5.4, 3.4, 1).poly([(1.4, 6.6), (14.6, 6.6), (8, 14.4)], 1).bord(15).pts(12, (4, 4), (3, 5), (4, 5)).pts(11, (5, 3), (3, 6)).texte()),
    ("Lune", 7, M(9).disque(8, 8, 5.4, 2).disque(10.6, 6.6, 4.6, 9).pts(1, (12, 3), (2, 2), (13, 11), (3, 13)).pts(6, (11, 3), (13, 3), (12, 2), (12, 4)).pts(3, (4, 10), (5, 11), (6, 12), (7, 12)).texte()),
    ("Fleur", 0, M().rect(7, 10, 8, 15, 6).disque(5, 13, 2.2, 5, 1.2).disque(11, 12, 2.2, 5, 1.2).disque(8, 2.6, 2.2, 11).disque(4.4, 5.2, 2.2, 11).disque(11.6, 5.2, 2.2, 11).disque(5.6, 9.0, 2.2, 11).disque(10.4, 9.0, 2.2, 11).disque(8, 6.2, 2.1, 4).pts(3, (7, 6), (8, 7)).texte()),
    ("Champignon", 0, M().rect(5, 9, 10, 13, 12).rect(6, 14, 9, 14, 12).disque(8, 8, 7.3, 1, 6.4).rect(0, 10, 4, 15, 0).rect(11, 10, 15, 15, 0).rect(5, 10, 10, 13, 12).rect(6, 14, 9, 14, 12).pts(12, (4, 5), (5, 5), (4, 6), (5, 6), (10, 3), (11, 3), (10, 4), (11, 4), (8, 7), (12, 7)).pts(15, (6, 11), (9, 11)).pts(11, (7, 12), (8, 12)).bord(15).texte()),
    ("Fraise", 0, M().poly([(2, 5), (14, 5), (13.4, 9), (8, 15.4), (2.6, 9)], 1).disque(8, 6, 6, 1, 2.6).pts(4, (4, 6), (8, 6), (12, 6), (6, 8), (10, 8), (4, 9), (8, 10), (11, 10), (6, 12), (9, 13)).poly([(8, 0), (9.6, 3), (14, 2.6), (11, 5.2), (8, 4.4), (5, 5.2), (2, 2.6), (6.4, 3)], 6).pts(5, (7, 3), (8, 3)).texte()),
    ("Chat", 0, M().poly([(1.6, 1), (6, 4), (2, 8)], 2).poly([(14.4, 1), (10, 4), (14, 8)], 2).disque(8, 9, 6.6, 2, 5.6).pts(11, (3, 4), (12, 4)).rect(6, 11, 9, 12, 12).pts(12, (5, 12), (10, 12)).pts(15, (4, 8), (11, 8), (4, 9), (11, 9)).pts(11, (7, 11), (8, 11)).pts(15, (7, 12), (8, 12), (6, 13), (9, 13)).pts(1, (7, 4), (8, 4), (7, 5), (5, 5), (10, 5)).bord(15).texte()),
    ("Poisson", 4, M(3).disque(7, 8.4, 5.2, 13, 3.9).poly([(10.6, 8.4), (15, 4.6), (15, 12.2)], 12).disque(4.6, 7.4, 1.2, 1).pts(8, (4, 7)).rect(7, 6, 7, 10, 10).rect(9, 6, 9, 10, 10).pts(1, (2, 3), (4, 1), (1, 1)).pts(12, (6, 4), (7, 4), (8, 4)).pts(2, (12, 14), (3, 14), (9, 2)).texte()),
    ("Vagues", 4, lignes("""
        2222222222222222 2222222222222222 2222111222221112 2221333122213331 1113444311134443 3334444433344444 4444444444444444 4444111444441114
        4441555144415551 1115666511156665 5556666655566666 6666666666666666 6666555666665556 6665777566657775 5557777755577777 7777777777777777""")),
    ("Petits pois", 1, M(11).disque(4, 4, 2.3, 12).disque(12, 12, 2.3, 12).disque(12, 4, 2.3, 3).disque(4, 12, 2.3, 3).texte()),
    ("Arc-en-ciel", 0, M(0).anneau(8, 12, 6.4, 7.6, 1, True).anneau(8, 12, 5.3, 6.4, 3, True).anneau(8, 12, 4.2, 5.3, 4, True).anneau(8, 12, 3.1, 4.2, 6, True).anneau(8, 12, 2.0, 3.1, 8, True).disque(2.6, 12.4, 2.4, 12, 1.9).disque(5, 13, 1.7, 12, 1.3).disque(13.4, 12.4, 2.4, 12, 1.9).disque(11, 13, 1.7, 12, 1.3).texte()),
    ("Feuille", 3, M().poly([(13.5, 2), (14, 8), (10.5, 12.6), (5, 13), (2.6, 10), (5, 5), (9, 2.6)], 4).pts(2, (12, 3), (11, 4), (10, 5), (9, 6), (8, 7), (7, 8), (6, 9), (5, 10), (4, 11), (3, 12), (2, 13)).pts(3, (8, 5), (7, 6), (6, 7), (11, 7), (10, 8), (9, 9), (8, 10), (11, 6), (7, 11)).bord(6).pts(10, (2, 13), (1, 14)).texte()),
]


if __name__ == "__main__":
    P = []
    for nom, niv, c in PALETTES:
        c = c.split(); assert len(c) == 15 and len(set(c)) == 15, nom; P.append(dict(nom=nom, niv=niv, c=["#" + x for x in c]))
    L = []
    for nom, p, g in MODELES: assert len(g) == 256 and set(g) <= set("0123456789abcdef"), (nom, len(g)); L.append(dict(nom=nom, d="%x" % p + g))
    json.dump(dict(palettes=P, places=[list(c) for c in CASES], modeles=L), open(os.path.join(D, "motifs.json"), "w"), ensure_ascii=False, indent=1)
    print(len(P), "palettes,", len(L), "modeles")
    if len(sys.argv) > 1:
        from PIL import Image
        W = Image.new("RGB", (6 * 170, 340 + 15 * 24), (240, 236, 246))
        for i, m in enumerate(L):
            c = [(255, 250, 240)] + [tuple(int(x[k:k + 2], 16) for k in (1, 3, 5)) for x in P[int(m["d"][0], 16)]["c"]]; im = Image.new("RGB", (16, 16)); im.putdata([c[int(v, 16)] for v in m["d"][1:]]); W.paste(im.resize((160, 160), 0), (i % 6 * 170 + 5, i // 6 * 170 + 5))
        for i, p in enumerate(P):
            for k, x in enumerate(p["c"]): W.paste(tuple(int(x[q:q + 2], 16) for q in (1, 3, 5)), (10 + k * 40, 345 + i * 24, 46 + k * 40, 365 + i * 24))
        W.save(sys.argv[1])
