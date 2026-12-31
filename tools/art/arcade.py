"""Les trois bornes de la salle de jeux : Casse-nuages, Le petit train, Saute-mouton.      python3 tools/art/arcade.py
Meme meuble que la borne d'arcade du Palais des Jeux, avec un autre ecran et une autre enseigne -> assets/models/meubles_arcade.glb, data/meubles.json"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nouveautes as nv  # noqa: E402
from nouveautes import *  # noqa: E402,F403
from nouveautes import H, B, Cy, Tu, St, Sp, T, Rx, Rz, finish, measure, semer, save_static, INK, OUT  # noqa: E402

src = open(nv.__file__, encoding="utf-8").read(); src = src[src.index("def borne_arcade():"):src.index("\ndef flipper():")].rstrip().split("\n")
# l'ecran et l'enseigne viennent d'ailleurs ; le reste du meuble ne change pas
ns = dict(vars(nv)); L = list(src); L[0] = "def meuble(ecran, enseigne):"; L[4] = "    ms += ecran(E) + enseigne()"; exec("\n".join(L), ns); meuble = ns["meuble"]


def ecran_casse(E):
    return [E(-0.16 + k * 0.080, 0.105 - r * 0.050, 0.062, 0.030, c) for r, c in enumerate(("#8FB4FF", "#B9A5EE", "#F2849A")) for k in range(5) if not (r == 2 and k in (1, 3))] + [E(0.03, -0.135, 0.12, 0.020, "#FFFFFF"), E(0.055, -0.055, 0.020, 0.024, "#FFE27A")]


def ecran_train(E):
    return [E(0.10, 0.03, 0.052, 0.046, "#FFFFFF"), E(0.115, 0.034, 0.018, 0.018, "#6CC9E0")] + [E(0.04 - k * 0.058, 0.03, 0.046, 0.040, c) for k, c in enumerate(("#FF8D78", "#8FE0C0", "#FFB35C"))] + [E(-0.134, 0.03 - k * 0.052, 0.046, 0.040, c) for k, c in ((1, "#8FB4FF"), (2, "#FF8D78"))] + [E(0.12, -0.10, 0.06, 0.05, "#FFE27A"), E(0.12, -0.106, 0.028, 0.034, "#1B1840"), E(-0.02, -0.11, 0.026, 0.044, "#F2849A"), E(-0.05, 0.12, 0.026, 0.044, "#8FE0C0")]


def ecran_mouton(E):
    return [E(0, -0.140, 0.42, 0.040, "#3E8E6E"), E(0.14, 0.11, 0.05, 0.05, "#FFF6D0"), E(-0.10, 0.00, 0.085, 0.052, "#FFFFFF"), E(-0.048, 0.012, 0.030, 0.032, "#8C84C8"), E(-0.125, -0.036, 0.012, 0.022, "#8C84C8"), E(-0.082, -0.036, 0.012, 0.022, "#8C84C8")] + [E(0.085 + s * 0.028, -0.085, 0.012, 0.075, "#FFE0B0") for s in (-1, 1)] + [E(0.085, y, 0.082, 0.012, "#FFB35C") for y in (-0.070, -0.100)] + [E(-0.01, 0.075, 0.026, 0.026, "#8FE0C0"), E(0.04, 0.085, 0.026, 0.026, "#8FE0C0")]


def enseigne_nuage(): return [Sp(rx, ry, 0.012, x, y, 0.205, 0, H("#FFFFFF"), 14, 9) for x, y, rx, ry in ((0, 1.432, 0.075, 0.046), (-0.06, 1.418, 0.045, 0.032), (0.065, 1.418, 0.050, 0.034))] + [St(0.036, x, 1.425, 0.205, 1, None, 0.012, glow=0.5) for x in (-0.21, 0.21)]


def enseigne_train(): return [B(0.13, 0.050, 0.014, 0.0, 1.400, 0.205, 1, None, r=0.006, glow=0.4), B(0.055, 0.075, 0.014, 0.045, 1.400, 0.205, 1, None, r=0.006, glow=0.4), B(0.020, 0.036, 0.014, -0.040, 1.440, 0.205, 1, None, r=0.004, glow=0.4)] + [Cy(0.017, 0.017, 0.016, zone=3, seg=14, M=T(x, 1.396, 0.207) @ Rx(90)) for x in (-0.045, 0.0, 0.045)] + [St(0.036, x, 1.425, 0.205, 3, None, 0.012, glow=0.5) for x in (-0.21, 0.21)]


def enseigne_mouton(): return [Sp(rx, ry, 0.012, x, y, 0.205, 0, H("#FFFFFF"), 14, 9) for x, y, rx, ry in ((0, 1.430, 0.060, 0.040), (-0.04, 1.436, 0.036, 0.034), (0.035, 1.440, 0.036, 0.032))] + [Sp(0.024, 0.028, 0.014, 0.078, 1.428, 0.208, 0, H("#4A4470"), 12, 8)] + [B(0.012, 0.034, 0.010, x, 1.378, 0.205, 0, H("#4A4470"), r=0.003) for x in (-0.03, 0.03)] + [St(0.036, x, 1.425, 0.205, 3, None, 0.012, glow=0.5) for x in (-0.21, 0.21)]


BORNES = {
    "borne_casse": (ecran_casse, enseigne_nuage, "Borne Casse-nuages", 680, [["#8CC4F4", "#FFFFFF", "#F2849A"], ["#B98CF2", "#FFD166", "#8CC4F4"], ["#3E3A56", "#8CC4F4", "#FFFFFF"]], "Une raquette, une balle, et un ciel à dégager avant le goûter.", "casse"),
    "borne_train": (ecran_train, enseigne_train, "Borne Le petit train", 680, [["#FF8D78", "#FFF1D6", "#6CC9AD"], ["#6CC9AD", "#FFF1D6", "#FF8D78"], ["#3E3A56", "#FFB25F", "#FFFFFF"]], "Prochain arrêt : le record. Attention à la fermeture des wagons.", "train"),
    "borne_mouton": (ecran_mouton, enseigne_mouton, "Borne Saute-mouton", 680, [["#8FD08A", "#FFF1D6", "#FFD166"], ["#F7A5C4", "#FFFFFF", "#8FD08A"], ["#3E3A56", "#8FD08A", "#FFFFFF"]], "On les compte pour dormir. Ici, on les compte pour gagner.", "mouton"),
}

if __name__ == "__main__":
    p = os.path.join(OUT, "..", "..", "data", "meubles.json"); base = json.load(open(p, encoding="utf-8")); fiches = base["objets"]; mod = fiches["borne_arcade"]; parts = {}
    for iid, (ec, en, nom, prix, var, desc, jeu) in BORNES.items():
        semer(iid); m = finish(meuble(ec, en)); parts[iid] = m; d = dict(mod); t, h = measure(m)
        d.update(nom=nom, glb="arcade", taille=[max(0.12, x) for x in t], h=h, prix=prix, niv=10, recette={"minerai": 7, "bois": 6, "cristal": 1}, var=var, desc=desc, action="borne_jeu", jeu=jeu); fiches[iid] = d
    print(save_static(os.path.join(OUT, "meubles_arcade.glb"), parts)); json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(fiches), "meubles")
