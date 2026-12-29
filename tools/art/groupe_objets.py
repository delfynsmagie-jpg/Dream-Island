"""Ce que le groupe de musique offre : instruments sur leur pied, ampli, micro et disque d'etoiles. Rien ne s'achete : cela se gagne sur scene.

python3 tools/art/groupe_objets.py            tout refaire (modeles et fiches)
python3 tools/art/groupe_objets.py fiches     noms et textes seulement
Sorties : assets/models/meubles_groupe.glb, data/meubles.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, H, mfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static  # noqa: E402
import groupe as G_  # noqa: E402

FER = H("#4A4470"); ARG = H("#E6E9F5")


def pied(h=0.30):
    """Un trepied bas, deux bras qui tiennent la caisse et une fourche pour le manche."""
    ms = [Tu([(0, 0.10, -0.04), (sin(a) * 0.20, 0.012, -0.04 + cos(a) * 0.17)], 0.011, 2, FER, 7) for a in (0.5, -0.5, PI)]
    ms += [Sp(0.017, 0.013, 0.017, sin(a) * 0.20, 0.012, -0.04 + cos(a) * 0.17, 2, FER, 9, 6) for a in (0.5, -0.5, PI)]
    ms += [Tu([(0, 0.09, -0.04), (0, h + 0.36, -0.075)], 0.012, 2, FER, 8)] + [Tu([(0, 0.17, -0.045), (s * 0.075, 0.165, -0.01), (s * 0.085, 0.175, 0.055)], 0.010, 2, FER, 7, n=8) for s in (1, -1)]
    return ms + [Tu([(0, h + 0.36, -0.075), (s * 0.034, h + 0.36, -0.04), (s * 0.034, h + 0.365, 0.0)], 0.007, 2, FER, 6, n=7) for s in (1, -1)]


def debout(ms, y, k=1.0): return [m.transform(T(0, y, 0.012) @ Rx(-7) @ Rz(90) @ S(k)) for m in ms]


def guitare_etoile(): return pied(0.30) + debout(G_.guitare(), 0.350, 1.18)
def basse_lune(): return pied(0.42) + debout(G_.basse(), 0.385, 1.18)


def ampli_etoile():
    ms = [B(0.56, 0.50, 0.27, 0, 0.035, 0, 0, None, 0.045), B(0.47, 0.325, 0.02, 0, 0.070, 0.129, 1, None, 0.018), B(0.47, 0.070, 0.018, 0, 0.428, 0.130, 2, None, 0.012)]
    for x in (-0.115, 0.115): ms += [Cy(0.093, 0.093, 0.012, x, 0, 0, 2, FER, 30, M=T(0, 0.232, 0.139) @ Rx(90) @ T(0, 0, 0)), Sp(0.040, 0.040, 0.020, x, 0.232, 0.150, 0, None, 18, 10)]
    for i in range(5): ms.append(Cy(0.013, 0.011, 0.016, 0, 0, 0, 0, GOLD if i != 2 else H("#FF8FB1"), 12, M=T(-0.165 + 0.0825 * i, 0.463, 0.140) @ Rx(90)))
    ms += [St(0.052, 0, 0.232, 0.140, 0, GOLD, 0.018, glow=0.7), Tu([(-0.12, 0.530, 0), (-0.10, 0.578, 0), (0.10, 0.578, 0), (0.12, 0.530, 0)], 0.014, 2, FER, 8, n=12)]
    return ms + [Sp(0.026, 0.018, 0.026, x, 0.018, z, 2, FER, 10, 6) for x in (-0.21, 0.21) for z in (-0.09, 0.09)]


def micro_scene():
    ms = [Cy(0.155, 0.170, 0.026, 0, 0, 0, 0, None, 34, b=0.010), Cy(0.060, 0.075, 0.018, 0, 0.026, 0, 2, FER, 20), Tu([(0, 0.03, 0), (0, 0.98, 0)], 0.0115, 2, ARG, 10), Cy(0.018, 0.018, 0.045, 0, 0.60, 0, 2, FER, 12)]
    tete = [Cy(0.026, 0.017, 0.130, 0, 0, 0, 2, FER, 16), Sp(0.043, 0.048, 0.043, 0, 0.158, 0, 1, None, 22, 14), Cy(0.0445, 0.0445, 0.012, 0, 0.150, 0, 0, GOLD, 22), St(0.018, 0, 0.066, 0.026, 0, GOLD, 0.008, glow=0.5)]
    ms += [m.transform(T(0, 0.985, -0.010) @ Rx(52)) for m in tete]
    return ms + [Tu([(0, 1.0, -0.02), (0.03, 0.80, -0.06), (0.018, 0.45, -0.03), (0.05, 0.10, -0.06), (0.15, 0.030, -0.13)], 0.006, 1, None, 6, n=22)]


def disque_etoiles():
    """Un disque d'or dans son cadre, pour le mur. Dos en z = 0."""
    ms = [B(0.60, 0.60, 0.035, 0, 0, 0.0175, 0, None, 0.020), B(0.52, 0.52, 0.010, 0, 0.04, 0.036, 1, None, 0.008)]
    d = lambda r, z, c, g=0.0: Cy(r, r, 0.007, 0, 0, 0, 0, c, 56, M=T(0, 0.30, z) @ Rx(90), glow=g) if g else Cy(r, r, 0.007, 0, 0, 0, 0, c, 56, M=T(0, 0.30, z) @ Rx(90))
    ms += [d(0.215, 0.040, H("#F6C24A"))] + [d(0.205 - 0.034 * i, 0.0445 + 0.0012 * i, H("#FFD873") if i % 2 == 0 else H("#EDB138")) for i in range(4)] + [d(0.070, 0.0505, H("#FF8FB1")), St(0.046, 0, 0.30, 0.056, 0, WHITE, 0.010, glow=0.6)]
    return ms + [St(0.024, s * 0.225, 0.075, 0.042, 0, GOLD, 0.008, glow=0.5) for s in (1, -1)] + [St(0.030, 0, 0.068, 0.042, 0, GOLD, 0.008, glow=0.5)]


def cloche_service():
    """La cloche d'argent du grand service : dessous, il y a toujours une surprise."""
    a = np.linspace(0, PI / 2, 9); prof = [(0.178 * cos(t), 0.036 + 0.150 * sin(t)) for t in a]
    ms = [Cy(0.235, 0.215, 0.014, 0, 0.000, 0, 0, None, 44, b=0.005), Cy(0.190, 0.190, 0.010, 0, 0.012, 0, 1, None, 40), Cy(0.186, 0.182, 0.016, 0, 0.022, 0, 2, None, 44, b=0.005), Sp(0.178, 0.150, 0.178, 0, 0.036, 0, 2, None, 40, 20)]
    ms += [Cy(0.014, 0.018, 0.020, 0, 0.184, 0, 2, None, 16), Sp(0.026, 0.024, 0.026, 0, 0.222, 0, 0, GOLD, 18, 12), St(0.040, 0, 0.115, 0.166, 0, GOLD, 0.010, glow=0.5).transform(T(0, 0.115, 0.166) @ Rx(-26) @ T(0, -0.115, -0.166))]
    return ms


V3 = [["#F08A9B", "#FFF1DE", "#6A5AA8"], ["#6FA8F0", "#FFF6E0", "#47407E"], ["#8F7BE0", "#FFE3EC", "#3E3A78"], ["#5CBF9A", "#FFF6E0", "#4A5A78"]]
#  id: (forme, nom, genre, categorie, lieu, couleurs, description, champs en plus)
MEUBLES = {
    "cloche_service": (cloche_service, "Cloche d'argent", "f", "deco", "partout", [["#FFFFFF", "#F4E3C8", "#DDE3F2"], ["#FFF0D6", "#FFD9E0", "#F3C766"]], "Offerte par Cumin. Dessous, il y a toujours une surprise.", dict(rond=True, petit=True)),
    "micro_scene": (micro_scene, "Micro de scène", "m", "deco", "partout", V3, "Il a tout entendu : les fausses notes, les vraies, et surtout les fous rires.", dict(rond=True, rayon=0.18, action="musique")),
    "guitare_etoile": (guitare_etoile, "Guitare étoile", "f", "deco", "partout", V3[:1], "Offerte par le groupe. Elle brille un peu plus fort quand on la regarde.", dict(rond=True, rayon=0.24, action="musique")),
    "ampli_etoile": (ampli_etoile, "Ampli étoilé", "m", "deco", "partout", V3, "Il monte jusqu'à onze. Personne n'a encore osé.", dict(action="musique")),
    "basse_lune": (basse_lune, "Basse lune", "f", "deco", "partout", V3[1:2], "Ses notes sont si graves que les cailloux dansent.", dict(rond=True, rayon=0.24, action="musique")),
    "disque_etoiles": (disque_etoiles, "Disque d'étoiles", "m", "mur", "mur", V3, "Trois morceaux, cinq instruments, quarante-cinq étoiles. Personne ne fait mieux.", dict(lum=[0, 0.3, 0.25, 0.5, 2.4, "#ffe0a0"])),
}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); meubles = json.load(open(os.path.join(D, "meubles.json"))); F, pose = meubles["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="groupe")
        if modeles: semer_(k); m = mfinish(fn(), wall=True) if lieu == "mur" else mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=16, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F[k] = d
    if modeles: print("meubles_groupe", save_static(os.path.join(ROOT, "assets/models/meubles_groupe.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(MEUBLES), "objets a gagner", {k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
