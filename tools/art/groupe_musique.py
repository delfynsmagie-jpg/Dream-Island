"""Les trois morceaux du groupe : chacun en cinq pistes qui demarrent ensemble (batterie, basse, guitare, clavier, flute), et les
notes que l'on joue du doigt, tirees des memes partitions. Tout est compose ici, note par note.

Usage : python3 tools/art/groupe_musique.py [verifier]   -> assets/audio/groupe_<morceau>_<piste>.ogg, data/groupe.json
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from sons import SR, Mix, bass, epiano, flute, pluck, seq, write  # noqa: E402
from musiques import brush, clapping, kick, loudness, shaker, tom  # noqa: E402

DATA = os.path.join(os.path.dirname(__file__), "..", "..", "data")
PISTES = ["batterie", "basse", "guitare", "clavier", "flute"]
VISE = dict(batterie=-21.0, basse=-22.5, guitare=-23.5, clavier=-24.0, flute=-20.5)
_ = None

C, G_B, Am, F, G, Dm, E7, Gm, C7, Bb, Em = ((48, (55, 60, 64)), (47, (55, 59, 62)), (45, (57, 60, 64)), (41, (57, 60, 65)), (43, (55, 59, 62)), (50, (57, 62, 65)), (40, (56, 59, 64)), (43, (58, 62, 67)), (48, (58, 60, 64)), (46, (58, 62, 65)), (40, (55, 59, 64)))
F5 = (41, (57, 60, 65)); FG = "FG"

A1 = [[(76, 1), (79, .5), (81, .5), (79, 1), (76, 1)], [(74, 1), (79, 1), (74, 1.5), (71, .5)], [(72, 1), (76, .5), (79, .5), (76, 1), (72, 1)], [(69, 1), (72, 1), (77, 1), (76, .5), (74, .5)],
      [(76, 1), (79, .5), (81, .5), (84, 1), (81, 1)], [(83, 1.5), (81, .5), (79, 2)], [(81, 1), (77, .5), (81, .5), (84, 1), (81, 1)], [(79, 3), (_, 1)]]
B1 = [[(81, 1), (84, 1), (81, .5), (79, .5), (76, 1)], [(77, 1), (81, 1), (77, .5), (76, .5), (72, 1)], [(76, 1), (79, 1), (76, .5), (74, .5), (72, 1)], [(74, 2), (71, 1), (74, 1)],
      [(81, 1), (84, 1), (88, 1), (84, 1)], [(81, 1.5), (79, .5), (77, 1), (81, 1)], [(77, 1), (81, 1), (86, 1), (81, 1)], [(83, 1), (79, 1), (74, 1), (79, 1)]]
A2 = [[(81, .5), (84, .5), (81, .5), (77, 1), (72, .5), (77, 1)], [(81, 1), (77, .5), (74, 1), (77, .5), (81, 1)], [(82, .5), (81, .5), (79, .5), (74, 1), (79, .5), (82, 1)], [(81, .5), (79, .5), (76, 1), (79, 2)],
      [(81, .5), (84, .5), (81, .5), (77, 1), (81, .5), (84, 1)], [(86, 1), (84, .5), (81, 1), (77, .5), (74, 1)], [(74, .5), (77, .5), (82, 1), (81, .5), (79, .5), (77, 1)], [(79, 3), (_, 1)]]
B2 = [[(82, 1.5), (86, .5), (89, 1), (86, 1)], [(88, 1.5), (84, .5), (79, 2)], [(84, 1.5), (81, .5), (76, 1), (81, 1)], [(77, 1), (81, 1), (86, 2)],
      [(82, 1.5), (81, .5), (79, 1), (74, 1)], [(76, 1), (79, 1), (84, 1), (88, 1)], [(89, 1.5), (84, .5), (81, 2)], [(79, 1), (82, .5), (79, .5), (76, 1), (_, 1)]]
A3 = [[(81, .5), (_, .5), (76, .5), (79, .5), (81, 1), (84, 1)], [(83, .5), (81, .5), (79, .5), (76, 1.5), (_, 1)], [(84, .5), (_, .5), (81, .5), (84, .5), (86, 1), (84, 1)], [(83, 1), (79, .5), (74, 1.5), (_, 1)],
      [(81, .5), (_, .5), (76, .5), (79, .5), (81, 1), (88, 1)], [(86, .5), (84, .5), (81, .5), (79, 1.5), (_, 1)], [(81, .5), (84, .5), (89, 1), (88, .5), (84, .5), (81, 1)], [(80, 1), (83, 1), (88, 1), (_, 1)]]
B3 = [[(77, 1), (81, 1), (84, 2)], [(79, 1), (83, 1), (86, 2)], [(88, 1.5), (86, .5), (84, 1), (79, 1)], [(81, 1), (84, 1), (88, 2)],
      [(89, 1), (88, .5), (86, .5), (84, 1), (81, 1)], [(79, 1), (81, .5), (83, .5), (86, 1), (83, 1)], [(81, 1), (83, .5), (84, .5), (88, 1), (84, 1)], [(83, 1), (80, 1), (76, 1), (_, 1)]]
FIN1 = [[(81, 1), (84, 1), (83, 1), (86, 1)], [(84, 3), (_, 1)]]

MORCEAUX = {
    "petit_nuage": dict(nom="Petit Nuage", dit="Doux et tranquille, pour commencer.", bpm=100, style="pop",
                        acc=[C, G_B, Am, F, C, G, F, G] + [Am, F, C, G, Am, F, Dm, G] + [C, G_B, Am, F, C, G, FG, C], ch=A1 + B1 + A1[:6] + FIN1),
    "danse_lampions": dict(nom="La Danse des Lampions", dit="Ça balance. On a envie de bouger les épaules.", bpm=112, style="danse",
                           acc=[F, Dm, Gm, C7, F, Dm, Bb, C] + [Bb, C, Am, Dm, Gm, C, F, C7] + [F, Dm, Gm, C7, F, Dm, C7, F5], ch=A2 + B2 + A2[:6] + [[(79, 1), (76, .5), (79, .5), (82, 1), (79, 1)], [(77, 3), (_, 1)]]),
    "minuit": dict(nom="Minuit sur l'Esplanade", dit="Vif et brillant. Pour les doigts qui n'ont pas peur.", bpm=122, style="funk",
                   acc=[Am, Am, F, G, Am, Am, F, E7] + [F, G, C, Am, F, G, Am, E7] + [Am, Am, F, G, Am, Am, E7, Am], ch=A3 + B3 + A3[:6] + [[(80, .5), (83, .5), (86, 1), (83, .5), (80, .5), (76, 1)], [(81, 3), (_, 1)]]),
}


def accords(S):
    """[(temps, basse, voix, duree)] : une mesure « FG » porte deux accords."""
    out = []
    for i, a in enumerate(S["acc"]):
        out += [(4 * i, F[0], F[1], 2), (4 * i + 2, G[0], G[1], 2)] if a == FG else [(4 * i, a[0], a[1], 4)]
    return out


def jouer(nom):
    """Rend {piste: son} et {piste: [(temps, hauteur, importance)]}."""
    S = MORCEAUX[nom]; B = 60 / S["bpm"]; n = len(S["acc"]); M = {p: Mix(n * 4 * B + 1.2) for p in PISTES}; N = {p: [] for p in PISTES}; st = S["style"]
    # batterie : pied = 0, tom ou charley = 1, claque = 2
    for i in range(n):
        t = 4 * i; D = M["batterie"]; dernier = i % 8 == 7
        pied = {"pop": (0, 2), "danse": (0, 1.5, 2, 3.5), "funk": (0, 1, 2, 3)}[st]; claque = (1, 3)
        for q in pied: D.add(kick(1.15), (t + q) * B, 0.62, 0, 0.03); N["batterie"].append((t + q, 0, 1 if q in (0, 2) else 2 if q % 1 == 0 else 3))
        for q in claque:
            if dernier and q == 3: continue
            D.add(clapping(), (t + q) * B, 0.30, 0, 0.18); D.add(brush(0.17, 24), (t + q) * B, 0.18, 0, 0.15); N["batterie"].append((t + q, 2, 1 if q == 3 and i % 2 or q == 1 and i % 2 == 0 else 2))
        for q in range(8): D.add(shaker(70 if q % 2 else 110), (t + q * .5) * B, 0.10 if q % 2 else 0.055, 0, 0.08)
        if st != "pop":
            for q in (.5, 1.5, 2.5, 3.5): N["batterie"].append((t + q, 1, 3))
        if dernier:
            for q, k in ((3, 52), (3.25, 52), (3.5, 47), (3.75, 43)): D.add(tom(k), (t + q) * B, 0.42, 0, 0.12)
            N["batterie"] += [(t + 3, 1, 2), (t + 3.5, 1, 3)]
    for t, bs, ch, d in accords(S):
        # basse
        bas = {"pop": ((0, 0, 1.4), (1.5, 0, .5), (2, 7, 1.0), (3, 12, .5), (3.5, 7, .5)), "danse": ((0, 0, 1.2), (1.5, 7, .5), (2, 12, 1.0), (3.5, 7, .5)), "funk": ((0, 0, .45), (.5, 12, .45), (1, 0, .45), (1.5, 12, .45), (2, 7, .45), (2.5, 12, .45), (3, 0, .45), (3.5, 10, .45))}[st]
        for q, up, dur in bas:
            if q >= d: continue
            M["basse"].add(bass(bs + up, dur * B * 0.96, 1.0), (t + q) * B, 0.80, 0, 0.03); N["basse"].append((t + q, bs + up, 1 if q in (0, 2) else 2 if q % 1 == 0 or st != "funk" else 3))
        # guitare : un balayage
        gr = {"pop": ((0, 1.0), (1, .7), (1.5, .6), (2.5, .8), (3, .7), (3.5, .6)), "danse": ((.5, .9), (1, .7), (2, .9), (2.5, .7), (3.5, .8)), "funk": ((.5, .8), (.75, .5), (1.5, .9), (2.5, .8), (2.75, .5), (3.5, .9))}[st]
        for k, (q, g) in enumerate(gr):
            if q >= d: continue
            court = 0.30 if st == "funk" else 1.1
            for j, x in enumerate(ch if k % 2 == 0 else ch[::-1]): M["guitare"].add(pluck(x + 12 * (j == 0 and st == "funk"), court, 0.62), (t + q) * B + j * 0.011, 0.30 * g, 0, 0.14)
            N["guitare"].append((t + q, (0, 2, 1)[k % 3] * 3 + bs % 3, 1 if k in (0, 3) else 2 if q % .5 == 0 and k != 4 else 3))
        # clavier : l'accord, puis des arpeges
        cl = {"pop": ((0, 2.4), (2.5, 1.3)), "danse": ((0, 1.0), (1.5, 1.0), (3, .9)), "funk": ((0, .5), (1.5, .4), (3, .5))}[st]
        for k, (q, dur) in enumerate(cl):
            if q >= d: continue
            for j, x in enumerate(ch): M["clavier"].add(epiano(x + 12, dur * B, 0.85), (t + q) * B + j * 0.006, 0.26, 0, 0.22)
            N["clavier"].append((t + q, (2, 0, 1)[k % 3] * 5 + bs % 5, 1 if k < 2 else 2))
        for k, q in enumerate((1, 1.5, 2, 3.5) if st == "pop" else (.5, 1, 2, 2.5) if st == "danse" else (.5, 1, 2, 2.5, 3.5)):
            if q >= d: continue
            M["clavier"].add(epiano(ch[(k * 2 + int(t) // 4) % 3] + 24, 0.7 * B, 0.6), (t + q) * B, 0.17, 0, 0.3); N["clavier"].append((t + q, ch[(k * 2 + int(t) // 4) % 3], 2 if q % 1 == 0 else 3))
    for t, m, d in seq(S["ch"]):
        M["flute"].add(flute(m, max(0.16, d * B * 0.94), 0.95, 5.2, 0.05), t * B, 0.62, 0, 0.38); N["flute"].append((t, m, 1 if t % 2 == 0 or d >= 1.5 else 2 if t % 1 == 0 else 3))
    sons = {}
    for p in PISTES: x = M[p].render(1.1, False, 0.8); x = x[:int((n * 4 * B + 1.2) * SR)]; sons[p] = x * 10 ** ((VISE[p] - loudness(x)) / 20)
    tout = sum(sons.values()); k = 0.86 / np.abs(tout).max(); return {p: x * min(k, 1.0) for p, x in sons.items()}, N, B


def doigts(notes, B):
    """Trois touches. La hauteur choisit la touche dans chaque mesure ; jamais deux notes trop proches pour un pouce."""
    out = []; notes = sorted(set((round(t, 3), h, v) for t, h, v in notes))
    for m in range(int(notes[-1][0] // 4) + 1):
        L = [x for x in notes if 4 * m <= x[0] < 4 * m + 4]
        if not L: continue
        hs = sorted({h for _t, h, _v in L}); lo, hi = hs[0], hs[-1]
        for t, h, v in L: out.append([round(t * B, 3), 1 if hi == lo else int(np.clip(round(2 * (h - lo) / (hi - lo)), 0, 2)), v])
    gardees = []
    for niveau, ecart in ((1, 0.50), (2, 0.30), (3, 0.20)):
        for x in out:
            if x[2] == niveau and all(abs(x[0] - y[0]) >= ecart - 1e-6 for y in gardees): gardees.append(x)
    return sorted(gardees)


def verifier():
    for k, S in MORCEAUX.items():
        for i, b in enumerate(S["ch"]): assert abs(sum(d for _n, d in b) - 4) < 1e-6, (k, i, sum(d for _n, d in b))
        assert len(S["ch"]) == len(S["acc"]), (k, len(S["ch"]), len(S["acc"]))
        frotte = 0
        for i, b in enumerate(S["ch"]):
            t = 0
            for m, d in b:
                a = S["acc"][i]; a = (F if t < 2 else G) if a == FG else a
                if m is not None and d >= 1 and any((m - x) % 12 in (1, 11) for x in a[1]): frotte += 1
                t += d
        print(k, "mesures justes, %d notes longues qui frottent" % frotte)


if __name__ == "__main__":
    verifier()
    if "verifier" in sys.argv: sys.exit()
    out = []
    for k, S in MORCEAUX.items():
        sons, N, B = jouer(k); tot = 0
        for p in PISTES: write("groupe_%s_%s" % (k, p), sons[p], 2, True); tot += os.path.getsize(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "groupe_%s_%s.ogg" % (k, p)))
        notes = {p: doigts(N[p], B) for p in PISTES}; long = len(sons["flute"]) / SR
        out.append(dict(id=k, nom=S["nom"], dit=S["dit"], bpm=S["bpm"], long=round(long, 2), notes=notes))
        print(k, "%.1f s" % long, "crete %.2f" % np.abs(sum(sons.values())).max(), "%d ko" % (tot // 1024), {p: [sum(1 for x in notes[p] if x[2] <= v) for v in (1, 2, 3)] for p in PISTES})
    json.dump(dict(pistes=PISTES, morceaux=out), open(os.path.join(DATA, "groupe.json"), "w"), ensure_ascii=False, separators=(",", ":"))
