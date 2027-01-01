#!/usr/bin/env python3
"""Lit les photos de tests/envers.gd et liste les modèles que l'on voit par l'envers (donc transparents), du plus gros au plus petit.

python3 tools/dev/envers_lit.py <dossier> [pixels]"""
import glob, json, os, re, sys
import numpy as np
from PIL import Image

B = 16


def main():
    dos = sys.argv[1]; mini = int(sys.argv[2]) if len(sys.argv) > 2 else 25
    meta = json.load(open(os.path.join(dos, "noms.json"))); series = [{v: k for k, v in s.items()} for s in meta["noms"]]
    vu = {}
    for f in sorted(glob.glob(os.path.join(dos, "*.png"))):
        a = np.asarray(Image.open(f).convert("RGB")).astype(np.int32)
        k = np.rint(a / 255 * (B - 1)).astype(np.int32)
        ok = (np.abs(a - np.rint(k * 255 / (B - 1))) <= 3).all(-1)
        i = (k[..., 0] + B * k[..., 1] + B * B * k[..., 2]) * ok
        n, c = np.unique(i[i > 0], return_counts=True); de = series[int(meta["photos"][os.path.basename(f)[:-4]][6])]
        for x, y in zip(n.tolist(), c.tolist()):
            if x in de:
                vu.setdefault(de[x], []).append((y, os.path.basename(f)[:-4]))
    # le même modèle peut être posé cent fois : on les rassemble
    par = {}
    for k, l in vu.items():
        f, m, chemin = k.split("|", 2)
        nom = (f + " " + m).strip() or re.sub(r"\d+", "#", chemin)
        y, photo = max(l)
        e = par.setdefault(nom, [0, "", "", 0, 0]); e[3] += len(l); e[4] += 1
        if y > e[0]:
            e[:3] = [y, photo, chemin]
    for nom, e in sorted(par.items(), key=lambda t: -t[1][0]):
        if e[0] >= mini:
            print("%6d px  %-50s photo %-22s (%d photos, %d exemplaires)  %s" % (e[0], nom[:50], e[1], e[3], e[4], e[2][-90:]))


if __name__ == "__main__":
    main()
