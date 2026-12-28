"""Les hotes des lieux a part : ceux qui nous accueillent a la Piste Etincelle, dans le vaisseau de minuit et dans les nuages.
Un modele deja la, un autre pelage, un autre ciel, une autre garde-robe. Ils n'habitent nulle part sur l'ile : leurs fiches
sont a part, dans data/hotes.json.

Usage : python3 tools/art/hotes.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animaux as an  # noqa: E402
import citadins as ci  # noqa: E402
import villageois as vi  # noqa: E402
from animaux import BRIDE, ROOT, face_texture  # noqa: E402

T = lambda a, b, c, **k: dict(a=a, b=b, c=c, **k)

HOTES = {
    "pirouette": dict(base="safran", nom="Pirouette", metier="tient le registre des courses", couleur="#F0559A", dos="#FBC4DC", sombre="#8E3F78", teintes={"#F5A24E": "#FBC4DC", "#5A3230": "#8E3F78", "#FFF6E8": "#FFFFFF"}, ciel=["#FFE08A", "#FF8FB1", "#B66CF0", "#4FC3F0"], visage=dict(iris="#4FA8E0", sourcil="#8E3F78", cil="#4a1f40"), echelle=1.02, voix=(1.26, 0.24),
                      tenue=dict(haut=T("#4FC3F0", "#FFFFFF", "#FFE08A", p="rayures", pc="#FFFFFF", scale=6), bas=T("#5B4BB5", "#FFE08A", "#FF8FB1"), chaussures=T("#FF8FB1", "#FFFFFF", "#FFE08A"))),
    "rustine": dict(base="zephyr", nom="Rustine", metier="répare, ajuste et vend de quoi rouler", couleur="#2FA58C", dos="#EAF8F0", sombre="#2F8F7A", teintes={"#33344A": "#2F8F7A", "#FCFAF7": "#EAF8F0"}, ciel=["#C8F7C5", "#5FD3B0", "#3E9BD0", "#7A66F2"], visage=dict(iris="#F0A03C", sourcil="#2F8F7A", cil="#1f4a42"), echelle=1.04, voix=(0.92, 0.20),
                    tenue=dict(haut=T("#FF9E5E", "#FFFFFF", "#5B4BB5", p="etoiles", pc="#FFE08A", scale=7), bas=T("#3E4560", "#2C3148", "#FF9E5E"))),
    "duvet": dict(base="pepin", nom="Duvet", metier="chef de quai, à la gare des nuages", couleur="#6FA8E8", dos="#F4FAFF", sombre="#8FB4E6", teintes={"#FFC83D": "#CFE3FF"}, ciel=["#FFF3C4", "#BFE3FF", "#8FB4F5", "#B7A6F2"], visage=dict(iris="#5B6FD0", sourcil="#8FB4E6", cil="#3a4a7a"), echelle=1.04, voix=(1.32, 0.24),
                  tenue=dict(foulard=T("#5E7FD8", "#5E7FD8", "#FFE08A"), chapeau=T("#4F6BC9", "#33458F", "#FFE08A"))),
    "zouf": dict(base="ondine", nom="Capitaine Zouf", metier="pilote le vaisseau de minuit", couleur="#3FC08A", dos="#B4F2BC", sombre="#3FA878", teintes={"#FFB9CB": "#B4F2BC", "#FFE9EF": "#F2FFDC", "#E8799B": "#3FA878", "#F598B2": "#7FDDA0"}, ciel=["#D6FF8A", "#5FE0C0", "#5A7BF0", "#B05CF0"], visage=dict(iris="#7A3FD0", sourcil="#3FA878", cil="#1f4a3a", joue="#ffd08a", bouche="#2f6a58"), echelle=0.98, voix=(0.84, 0.42),
                 tenue=dict(haut=T("#3A3570", "#8FE8FF", "#FFE08A", p="etoiles", pc="#FFE08A", scale=8))),
}


def teinter(m, t):
    if isinstance(m, str): return t.get(m, m)
    return type(m)(teinter(x, t) for x in m) if isinstance(m, (list, tuple)) else m


def fiches():
    out = {}
    for n, V in HOTES.items():
        A = {**vi.VILLAGEOIS, **an.ANIMAUX}[V["base"]]; B = {**A, "dos": V["dos"], "sombre": V["sombre"], "masque": V.get("masque", teinter(A["masque"], V["teintes"]))}; face_texture(n, B)
        v = {**BRIDE, **A["visage"], **V["visage"], "texture": "res://assets/textures/habitants/%s_visage.png" % n, "dos": V["dos"], "sombre": V["sombre"]}
        out[n] = dict(nom=V["nom"], metier=V["metier"], couleur=V["couleur"], modele="res://assets/models/%s.glb" % V["base"], echelle=V["echelle"], visage=v, ciel_couleurs=V["ciel"], voix=dict(hauteur=V["voix"][0], variation=V["voix"][1]), tenue={"echarpe_hiver": T(V["ciel"][1], V["ciel"][1], V["ciel"][0]), "collier_ete": T(V["ciel"][0], V["ciel"][1], "#FFFFFF", d=V["ciel"][2]), **V["tenue"]}, saisons={})
    json.dump(out, open(os.path.join(ROOT, "data", "hotes.json"), "w"), ensure_ascii=False, indent=1); print(list(out))


if __name__ == "__main__":
    fiches()
