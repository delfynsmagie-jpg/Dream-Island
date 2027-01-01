"""Les cadeaux des jeux de la grande ville (0.26) : trois du kiosque, deux du labyrinthe, et la tirelire du marche des joueurs.

python3 tools/art/ville_objets.py            modeles et fiches
python3 tools/art/ville_objets.py fiches     les fiches seulement
-> assets/models/meubles_jeux_ville.glb, data/meubles.json. Puis les vignettes : tools/dev/vignettes.gd
Zones : 1, 2, 3 les trois couleurs du joueur ; 0 garde sa couleur.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import labyrinthe as lab  # noqa: E402
import parade as par  # noqa: E402
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, OUT, WHITE, GOLD, H, finish, save_static, PI  # noqa: E402
from fetes25 import coeur_pts  # noqa: E402
from nouveautes import S, measure, semer  # noqa: E402
from recre import SOLEIL, LUNE, CREME, ROSE_, lune, soleil  # noqa: E402

sin, cos = np.sin, np.cos
NOIR = H("#3A2B4F"); ROSE_F = H("#FF7FA8"); VERT = [H("#5B9E5E"), H("#4E9258"), H("#6DB56A"), H("#8ED07E")]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def petit(ms, k, y=0.0):
    """Les memes formes, en plus petit."""
    for m in ms: m.transform(S(k, k, k)); m.transform(T(0, y, 0))
    return ms


def soleil_dormeur():
    """Un petit soleil endormi sur son nuage, le bonnet de travers. La nuit, il eclaire doucement."""
    ms = [Sp(0.17, 0.085, 0.13, 0, 0.080, 0, 2, None, 20, 12), Sp(0.11, 0.070, 0.10, -0.145, 0.066, 0.01, 2, None, 16, 10), Sp(0.12, 0.072, 0.10, 0.150, 0.068, 0.0, 2, None, 16, 10), Sp(0.09, 0.055, 0.08, 0.03, 0.055, 0.085, 2, None, 14, 9)]
    P = T(0, 0.300, 0) @ Rz(9); tete = [Sp(0.150, 0.146, 0.118, 0, 0, 0, 0, H("#FFC737"), 26, 18, glow=0.55)]
    for k in range(11):
        a = -62 + k * 30.4; tete.append(Cy(0.036, 0.004, 0.085, zone=0, c=H("#FF9F2E"), seg=10, glow=0.4, M=Rz(-a) @ T(0, 0.146, 0)))
    for s in (-1, 1):                                                         # il dort : deux arcs, deux joues
        tete.append(Tu([(s * 0.058 + 0.030 * cos(t), 0.016 - 0.020 * sin(t), 0.1115 - 0.012 * abs(cos(t))) for t in np.linspace(0, PI, 10)], 0.0062, 0, NOIR, 7, n=14))
        tete.append(Sp(0.022, 0.014, 0.010, s * 0.088, -0.026, 0.093, 0, ROSE_F, 12, 7))
    tete += [Tu([(0.020 * cos(t), -0.040 - 0.011 * sin(t), 0.1135) for t in np.linspace(0, PI, 9)], 0.0050, 0, NOIR, 6, n=10)]
    # le bonnet : il retombe sur le cote
    tete += [Tu([(-0.090, 0.108, 0.030), (-0.030, 0.142, 0.050), (0.040, 0.146, 0.048), (0.098, 0.104, 0.026)], 0.030, 3, None, 9, n=16)]
    for k, (x, y, z, r) in enumerate(((0.004, 0.160, 0.016, 0.098), (0.018, 0.196, 0.006, 0.078), (0.046, 0.226, 0.0, 0.056), (0.086, 0.236, 0.0, 0.040), (0.122, 0.222, 0.004, 0.028))): tete.append(Sp(r, r * 0.66, r * 0.86, x, y, z, 1, None, 16, 10))
    tete.append(Sp(0.027, 0.027, 0.027, 0.150, 0.196, 0.008, 3, None, 12, 8))
    for m in tete: m.transform(P)
    return ms + tete


def tapis_reponses():
    """Le tapis du quiz : quatre dalles, quatre images. On se met sur la bonne, ou l'on fait semblant de savoir."""
    A = T(0, 0.0235, 0) @ Rx(-90); ms = [B(2.00, 0.018, 2.00, 0, 0, 0, 1, None, 0.008, 1)]
    for x, z, c in ((-0.49, -0.49, "#FFE29A"), (0.49, -0.49, "#CFC8FA"), (-0.49, 0.49, "#BDEBD6"), (0.49, 0.49, "#FFCBD5")): ms.append(B(0.90, 0.006, 0.90, x, 0.016, z, 0, H(c), 0.003))
    for x, z, forme in ((-0.49, -0.49, soleil(0.34, A, SOLEIL, 0.006)), (0.49, -0.49, lune(0.33, A, LUNE, 0.006)), (-0.49, 0.49, [Ex([((0.34 if k % 2 == 0 else 0.165) * sin(k * PI / 5), (0.34 if k % 2 == 0 else 0.165) * cos(k * PI / 5)) for k in range(10)], 0.006, 0, 0, 0, 0, H("#3FB58C"), 0.001, M=A)]), (0.49, 0.49, [Ex(coeur_pts(0.31), 0.006, 0, 0, 0, 0, H("#F0637F"), 0.001, M=A)])):
        for m in forme: m.transform(T(x, 0, z)); ms.append(m)
    for s in (-1, 1):                                                         # des franges
        for k in range(18): ms.append(B(0.030, 0.008, 0.075, -0.935 + k * 0.110, 0.002, s * 1.030, 0, CREME, 0.002))
    return ms


def char_parade():
    """Le char gateau de la parade, en plus petit, pour le jardin : il ne roule plus, mais il se souvient."""
    ms = par.gateau()
    for z in (-0.86, 0.86):
        for m in par.essieu(): m.transform(T(0, 0.235, z)); ms.append(m)
    for m in par.etoile_geante(): m.transform(T(0, 1.12, -0.25) @ S(0.62, 0.62, 0.62)); ms.append(m)
    for s in (-1, 1):
        for q in par.fanions(): q.transform(T(s * 0.64, 0.44, 0.0) @ (Ry(0) if s > 0 else Ry(180))); ms.append(q)
    return petit(ms, 0.56)


def rosier(g, n, pts, r=0.060, d=0.17, plat=False):
    """Des feuilles et des roses a la surface d'une haie, autour d'une ligne (en travers de celle-ci pour l'arc)."""
    ms = []
    for k in range(n):
        x, y, z = pts[int(g.integers(len(pts)))]; a, b = g.uniform(0, 2 * PI), g.uniform(-1, 1)
        if plat: u = np.array([x, y - 1.26]) / max(1e-6, np.hypot(x, y - 1.26)); p = (x + u[0] * cos(a) * d, y + u[1] * cos(a) * d, z + sin(a) * d)
        else: f = d * 1.10 / max(abs(cos(a)), abs(sin(a))) if d * 1.10 / max(abs(cos(a)), abs(sin(a))) < d * 1.28 else d * 1.28; p = (x + cos(a) * f, y + b * 0.10, z + sin(a) * f)
        if k % 4 == 0: ms += [Sp(r * 0.72, r * 0.62, r * 0.72, *p, 2, None, 7, 5), Sp(r * 0.34, r * 0.30, r * 0.34, p[0] + cos(a) * r * 0.42, p[1] + 0.006, p[2] + sin(a) * r * 0.42, 3, None, 6, 4)]
        else: ms.append(Sp(r * 1.05, r * 0.72, r * 0.90, *p, 0, VERT[1 + k % 3], 6, 4))
    return ms


def arche_haie():
    """Une arche de haie taillee, comme a l'entree du labyrinthe. Dessous, on hesite toujours : a gauche, ou a droite ?"""
    g = np.random.default_rng(21); R = 0.72; ms = []
    for s in (-1, 1): ms += [B(0.44, 0.10, 0.44, s * R, 0, 0, 0, H("#E4DCCB"), 0.03, 2), B(0.34, 1.26, 0.34, s * R, 0.08, 0, 0, VERT[0], 0.10, 3)]
    arc = [(R * cos(t), 1.26 + 0.60 * sin(t), 0.0) for t in np.linspace(0, PI, 17)]; ms.append(Tu(arc, 0.165, 0, VERT[0], 10, n=20))
    montants = [(s * R * 1.0, y, 0.0) for s in (-1, 1) for y in np.linspace(0.22, 1.24, 7)]
    ms += rosier(g, 54, montants, 0.062, 0.155) + rosier(g, 52, arc, 0.062, 0.155, True)
    return ms


def cloche_labyrinthe():
    """Le petit portique blanc du coeur du labyrinthe, et sa cloche d'or."""
    ms = lab.cloche_coeur()
    for m in lab.cloche(): m.transform(T(0, 1.98, 0)); ms.append(m)
    return petit(ms, 0.80)


def tirelire():
    """Le cochon de l'etal : il compte tout, et il ne rend jamais la monnaie."""
    ms = [B(0.30, 0.035, 0.22, 0, 0, 0, 1, None, 0.012, 2), Sp(0.095, 0.082, 0.112, 0, 0.128, 0, 2, None, 24, 16), Sp(0.040, 0.034, 0.024, 0, 0.126, 0.110, 3, None, 16, 9)]
    for s in (-1, 1):
        ms += [Sp(0.007, 0.010, 0.005, s * 0.014, 0.128, 0.1325, 0, NOIR, 8, 6), Sp(0.010, 0.012, 0.007, s * 0.043, 0.158, 0.084, 0, NOIR, 10, 7), Sp(0.0035, 0.004, 0.003, s * 0.041, 0.162, 0.0905, 0, WHITE, 6, 4)]
        ms.append(Cy(0.028, 0.004, 0.046, zone=3, seg=10, M=T(s * 0.052, 0.186, 0.050) @ Rz(-s * 26) @ Rx(12)))
        for z in (-0.058, 0.058): ms.append(Cy(0.020, 0.024, 0.050, s * 0.050, 0.032, z, 3, None, 10))
    ms += [B(0.046, 0.006, 0.014, 0, 0.207, -0.006, 0, NOIR, 0.002), Tu([(0.018 * cos(t), 0.140 + 0.018 * sin(t), -0.112 - 0.004 * t) for t in np.linspace(0, 2.1 * PI, 16)], 0.0055, 3, None, 6)]
    # une piece a moitie rentree, deux autres a cote
    ms += [Cy(0.026, 0.026, 0.007, zone=0, c=GOLD, seg=20, glow=0.15, M=T(0, 0.222, -0.006) @ Rx(90) @ T(0, -0.0035, 0))]
    for x, y, z in ((0.108, 0.035, 0.050), (0.112, 0.043, 0.046), (-0.112, 0.035, -0.040)): ms.append(Cy(0.027, 0.027, 0.008, x, y, z, 0, GOLD, 20, glow=0.15))
    return ms


DOUX = [["#8F7BE0", "#FFFFFF", "#FFD166"], ["#5B9BE8", "#F2F7FF", "#FFC4DA"], ["#F0705E", "#FFF6E2", "#FFE08A"], ["#52BD92", "#F1FFF6", "#FFB52E"]]
CHARS = [["#FF86B0", "#FFF0F6", "#7DB8F2"], ["#F0564F", "#FFF1DC", "#FFC23D"], ["#52BD92", "#F1FFF6", "#FFB52E"], ["#9A7BEA", "#F6EFFF", "#7FE0D0"]]
ROSES = [["#C98F5C", "#FF9DBB", "#FFE7B0"], ["#C98F5C", "#FFFFFF", "#FFD166"], ["#C98F5C", "#F0637F", "#FFC4DA"], ["#C98F5C", "#B9A5EE", "#FFF1D6"]]
COCHON = [["#C98F5C", "#FFB3C7", "#FF8DAB"], ["#8A6248", "#BFE3FF", "#7DB8F2"], ["#E6C9A0", "#C9F0DC", "#6FCBAA"], ["#5C4634", "#FFE08A", "#F2A65A"]]
#  id: (forme, nom, genre, categorie, lieu, couleurs, niveau, description, champs en plus)
MEUBLES = {
    "soleil_dormeur": (soleil_dormeur, "Soleil dormeur", "m", "lumiere", "partout", DOUX, 15, "Ne bouge plus ! Ah non, tout va bien : il dort.", dict(petit=True, lum=[0, 0.32, 0.12, 0.9, 3.6, "#ffe6a0"])),
    "tapis_reponses": (tapis_reponses, "Tapis des quatre réponses", "m", "tapis", "dedans", [["#47407E", "#FFF6E2", "#FFD45E"], ["#F0705E", "#FFF6E2", "#FFD45E"], ["#4FAF93", "#FFF6E2", "#FFD45E"], ["#5B9BE8", "#FFF6E2", "#FFD45E"]], 15, "Soleil, lune, étoile ou cœur ? Dans le doute, on s'assoit au milieu.", dict(plat=True)),
    "char_parade": (char_parade, "Petit char de la parade", "m", "deco", "dehors", CHARS, 15, "Il ne roule plus. Le samedi, à dix-huit heures, il frémit encore un peu.", dict(lum=[0, 1.24, 0.1, 0.7, 4.0, "#ffe6a0"])),
    "arche_haie": (arche_haie, "Arche de haie", "f", "deco", "dehors", ROSES, 15, "Dessous, on hésite toujours une seconde : à gauche, ou à droite ?", dict(arche=0.72)),
    "cloche_labyrinthe": (cloche_labyrinthe, "Cloche du labyrinthe", "f", "deco", "dehors", ROSES, 15, "Celle-ci, on la trouve du premier coup.", dict(rond=True, rayon=0.72)),
    "tirelire": (tirelire, "Tirelire du marché", "f", "deco", "partout", COCHON, 15, "Elle compte tout. Elle ne rend pas la monnaie.", dict(petit=True)),
}


def main(only=()):
    modeles = "fiches" not in only; p = os.path.join(ROOT, "data", "meubles.json"); base = json.load(open(p, encoding="utf-8")); F, pose = base["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, niv, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="jeux_ville")
        if modeles: semer(k); m = finish(fn()); pose[k] = m; t, h = measure(m); d["taille"], d["h"] = [max(0.12, x) for x in t], h
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=niv, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F[k] = d
    F["sifflet_or"]["desc"] = "Il faut beaucoup jouer pour l'avoir. Un seul coup, et toute la ville se met en équipe."
    if modeles: print(save_static(os.path.join(OUT, "meubles_jeux_ville.glb"), pose))
    json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(F), "meubles", {k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
