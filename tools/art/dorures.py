"""La pepite d'or et les six outils dores. Les formes des outils sont celles de collection.py : seule la matiere change.
Sortie : assets/models/or.glb. Les fiches et les recettes : tools/contenu/dorures.py
  python3 tools/art/dorures.py"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import collection as C
from collection import *  # noqa: F401,F403

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OR_F, OR, OR_C, OR_B = (np.array(H(c)) for c in ("#DB8E10", "#FFBE1F", "#FFD95A", "#FFF6C4"))
NACRE = np.array(H("#FFF6E6"))


def or_():
    """Une pepite dans son morceau de quartz : blanc laiteux, et l'or qui deborde."""
    r = np.random.default_rng(8); ms = [rocher_fac(H("#CFC7E6"), (0.17, 0.115, 0.15), 4)]
    for x, y, z, s in ((0.055, 0.185, 0.075, 0.072), (-0.075, 0.150, 0.095, 0.058), (0.005, 0.245, 0.010, 0.062), (0.125, 0.105, 0.045, 0.046), (-0.125, 0.170, -0.010, 0.044), (0.020, 0.110, 0.140, 0.040)):
        c = OR * r.uniform(0.94, 1.06); b = Sp(s, s * 0.80, s * 0.92, 0, 0, 0, 0, np.clip(c, 0, 1), 11, 8, 0.12); b.v += r.uniform(-0.05, 0.05, b.v.shape) * s; b.recompute_normals(); b.translate(x, y, z); ms.append(b)
    return ms


def dorer(m):
    """Garde les ombres et les details de l'outil ; toute sa matiere devient de l'or, le manche un ton plus clair."""
    rgb = m.c[:, :3]; l = rgb @ np.array([0.30, 0.59, 0.11]); lo, hi = np.percentile(l, 4), np.percentile(l, 97); t = np.clip((l - lo) / max(hi - lo, 1e-3), 0, 1)[:, None]
    bois = ((rgb[:, 0] - rgb[:, 2]) > 0.10)[:, None]
    a = np.where(t < 0.45, OR_F + (OR - OR_F) * (t / 0.45), np.where(t < 0.8, OR + (OR_C - OR) * ((t - 0.45) / 0.35), OR_C + (OR_B - OR_C) * ((t - 0.8) / 0.2)))
    m.c[:, :3] = np.where(bois, a * 0.42 + NACRE * 0.58 * (0.80 + 0.20 * t), a); return m


def main():
    out = {"or": C.finish(or_())}
    for k in ("hache", "pioche", "pelle", "canne", "filet", "arrosoir"): out[k + "_or"] = dorer(C.finish(C.OUTILS[k](), wall=True))
    print(save_static(os.path.join(ROOT, "assets/models/or.glb"), out)); print({k: len(m.f) for k, m in out.items()})


if __name__ == "__main__":
    main()
