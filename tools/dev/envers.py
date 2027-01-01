#!/usr/bin/env python3
"""Dépouille les images de tools/dev/envers.gd : pour chaque modèle, la part de ce que l'on voit qui est vue par l'envers (donc transparente).

python3 tools/dev/envers.py /tmp/envers [seuil] [--json sortie.json]"""
import glob, json, os, sys
import numpy as np

CASE, COLS, ROWS = 64, 20, 11


def lire(dos):
    meta = json.load(open(os.path.join(dos, "noms.json")))
    noms, vues = meta["noms"], meta["vues"]
    w, h = COLS * CASE, ROWS * CASE
    res = {n: [] for n in noms}
    for f in sorted(glob.glob(os.path.join(dos, "*.rgb"))):
        b, v = (int(x) for x in os.path.basename(f)[:-4].split("_"))
        a = np.fromfile(f, np.uint8).reshape(-1, w, 3)
        assert a.shape[0] == h, (f, a.shape)
        rouge = (a[..., 0] > 128) & (a[..., 2] < 128)
        bleu = (a[..., 2] > 128) & (a[..., 0] < 128)
        for k in range(COLS * ROWS):
            i = b * COLS * ROWS + k
            if i >= len(noms):
                break
            y, x = (k // COLS) * CASE, (k % COLS) * CASE
            r, g = int(rouge[y:y + CASE, x:x + CASE].sum()), int(bleu[y:y + CASE, x:x + CASE].sum())
            res[noms[i]].append((r, g, vues[v]))
    return res


if __name__ == "__main__":
    res = lire(sys.argv[1]); seuil = float(sys.argv[2]) if len(sys.argv) > 2 and not sys.argv[2].startswith("-") else 0.02
    out = []
    for n, l in res.items():
        pire = max(l, key=lambda t: t[0] / max(1, t[0] + t[1]))
        part = pire[0] / max(1, pire[0] + pire[1])
        if part >= seuil and pire[0] >= 12:
            out.append((part, pire[0], n, pire[2], sum(t[0] for t in l) / max(1, sum(t[0] + t[1] for t in l))))
    out.sort(reverse=True)
    if "--json" in sys.argv:
        json.dump([dict(part=a, px=b, nom=c, vue=d, moyenne=e) for a, b, c, d, e in out], open(sys.argv[sys.argv.index("--json") + 1], "w"))
    print(len(out), "modeles a regarder sur", len(res))
    for a, b, c, d, e in out:
        print("%5.1f %%  moyenne %4.1f %%  %4d px  %-44s vue %s" % (a * 100, e * 100, b, c, d))
