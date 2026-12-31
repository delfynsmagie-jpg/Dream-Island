"""Boutons et portes : l'interrupteur, le gros bouton, la dalle magique ; le grand portail, la haie secrete, la bibliotheque secrete.
python3 tools/art/boutons.py   -> assets/models/meubles_boutons.glb, data/meubles.json"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nouveautes as nv  # noqa: E402
import meubles as mb  # noqa: E402
from nouveautes import *  # noqa: E402,F403
from nouveautes import H, B, Cy, Tu, St, Sp, Ex, T, Rx, Ry, Rz, finish, measure, semer, save_static, INK, METAL, GOLD, OUT, V1, V2, VJ, F  # noqa: E402

PIERRE, BOIS = H("#C9C2D6"), H("#A87B55")


def interrupteur():
    return [B(0.20, 0.26, 0.030, 0, -0.13, 0.015, 1, None, r=0.020, seg=2), B(0.115, 0.165, 0.016, 0, -0.0825, 0.034, 0, H("#FFFFFF"), r=0.012), B(0.070, 0.105, 0.026, 0, -0.052, 0.046, 3, None, r=0.012, M=Rx(-10)), St(0.018, 0, 0.100, 0.034, 3, None, 0.006, glow=0.8)]


def gros_bouton(): return [Cy(0.200, 0.215, 0.050, zone=0, c=PIERRE, seg=26), Cy(0.115, 0.150, 0.380, zone=1, seg=24, M=T(0, 0.045, 0)), Cy(0.175, 0.160, 0.070, zone=2, seg=28, M=T(0, 0.420, 0)), Cy(0.150, 0.150, 0.012, zone=0, c=INK, seg=26, M=T(0, 0.488, 0))] + [St(0.030, 0, 0.250, 0.137, 3, None, 0.010, glow=0.5)]


def gros_bouton_tete(): return [Cy(0.118, 0.124, 0.050, zone=3, seg=28, glow=0.35), Sp(0.118, 0.040, 0.118, 0, 0.050, 0, 3, None, 24, 10, glow=0.35)]


def dalle_magique(): return [B(0.92, 0.030, 0.92, 0, 0, 0, 0, PIERRE, r=0.012, seg=2), B(0.76, 0.012, 0.76, 0, 0.028, 0, 1, None, r=0.006)] + [Cy(0.030, 0.030, 0.012, zone=2, seg=12, M=T(sx * 0.41, 0.028, sz * 0.41)) for sx in (-1, 1) for sz in (-1, 1)]


def dalle_magique_etoile(): return [St(0.240, 0, 0, 0, 3, None, 0.014, glow=0.8).transform(Rx(-90))]


def grand_portail():
    ms = []
    for s in (-1, 1): ms += [B(0.26, 1.62, 0.26, s * 1.02, 0, 0, 0, PIERRE, r=0.030, seg=2), B(0.34, 0.10, 0.34, s * 1.02, 1.60, 0, 1, None, r=0.025, seg=2), B(0.32, 0.14, 0.32, s * 1.02, 0, 0, 0, H("#A9A1BC"), r=0.02), Sp(0.105, 0.105, 0.105, s * 1.02, 1.80, 0, 3, None, 18, 12, glow=0.6)]
    return ms + [Tu([(-1.02, 1.62, 0), (-0.72, 2.06, 0), (0, 2.26, 0), (0.72, 2.06, 0), (1.02, 1.62, 0)], 0.042, 2, seg=10, n=25), St(0.135, 0, 2.26, 0, 3, None, 0.06, glow=0.6)]


def battant(s):
    """Un battant : l'axe est au bord, le bois part vers le milieu."""
    w = 0.86; x = -s; ms = [B(0.055, 1.36, 0.055, x * 0.028, 0.06, 0, 2, None, r=0.012), B(0.055, 1.20, 0.055, x * (w - 0.028), 0.06, 0, 2, None, r=0.012)] + [B(w, 0.070, 0.050, x * w / 2, y, 0, 2, None, r=0.012) for y in (0.14, 0.72)]
    ms += [B(0.092, 0.98 + 0.26 * (1 - i / 6), 0.030, x * (0.085 + i * 0.116), 0.08, 0.004, 1, None, r=0.012) for i in range(7)]
    return ms + [Tu([(x * 0.05, 0.20, 0.026), (x * (w - 0.06), 0.70, 0.026)], 0.020, 2, seg=7, n=2), Cy(0.036, 0.036, 0.020, zone=3, seg=16, M=T(x * (w - 0.075), 0.60, 0.030) @ Rx(90))]


def grand_portail_g(): return battant(-1)


def grand_portail_d(): return battant(1)


def haie_secrete(): return [B(1.10, 0.050, 0.46, 0, 0, 0, 0, PIERRE, r=0.018, seg=2), B(0.98, 0.012, 0.34, 0, 0.044, 0, 0, H("#6E5A78"), r=0.004)] + [St(0.045, s * 0.50, 0.052, 0.17, 3, None, 0.012, glow=0.6).transform(T(0, 0, 0)) for s in (-1, 1)]


def haie_secrete_bloc():
    semer("haie_secrete"); return [B(1.00, 1.10, 0.36, 0, 0, 0, 0, H("#5B9E5E"), r=0.13, seg=3)] + [Sp(0.080, 0.060, 0.060, *p, 0, H(("#4E9258", "#6DB56A", "#8ED07E")[i % 3]), 8, 6) for i, p in enumerate([(float(nv.R_.uniform(-0.44, 0.44)), float(nv.R_.uniform(0.10, 1.10)), float(nv.R_.choice([-1, 1]) * nv.R_.uniform(0.14, 0.18))) for _ in range(46)])] + [q for i in range(9) for q in mb.blossom(float(nv.R_.uniform(-0.40, 0.40)), float(nv.R_.uniform(0.25, 1.14)), 0.185 * (1 if i % 2 else -1) if i > 2 else 0.0, 0.050, H("#FFFFFF") if i % 2 else H("#FFC2D4"))]


def bibliotheque_secrete(): return [B(1.34, 0.035, 0.40, 0, 0, 0, 2, None, r=0.010), B(1.34, 0.070, 0.40, 0, 1.78, 0, 3, None, r=0.018, seg=2)] + [B(0.060, 1.78, 0.36, s * 0.64, 0, 0, 2, None, r=0.012) for s in (-1, 1)] + [B(1.20, 1.74, 0.012, 0, 0.03, -0.170, 0, H("#2E2A4A"), r=0.002)]


def bibliotheque_secrete_rayons():
    semer("bibliotheque"); ms = [B(1.18, 1.72, 0.27, 0, 0, 0, 2, None, r=0.015, seg=2)]; cols = ["#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#F3A6B8", "#5E6E9E"]
    for k in range(5):
        y = 0.05 + k * 0.330; ms.append(B(1.08, 0.290, 0.02, 0, y, 0.128, 0, H("#5A4038"), r=0.004)); x = -0.52
        while x < 0.46:
            if nv.R_.uniform() < 0.10: x += 0.09; continue
            h = float(nv.R_.uniform(0.19, 0.27)); w = float(nv.R_.uniform(0.040, 0.066)); ms.append(B(w, h, 0.05, x + w / 2, y, 0.142, 0, H(cols[int(nv.R_.integers(7))]), r=0.006)); x += w + 0.004
    return ms


# nom, genre, categorie, lieu, prix, matieres, couleurs, niveau, phrase, le reste
FICHES = {
    "interrupteur": (interrupteur, "Interrupteur", "m", "mur", "mur", 60, {"minerai": 1, "bois": 1}, VJ, "Clic. Toute la pièce t'écoute.", dict(action="bouton")),
    "gros_bouton": (gros_bouton, "Gros bouton", "m", "deco", "partout", 160, {"caillou": 4, "minerai": 2}, VJ, "Il est rouge, il est gros, et personne ne lui résiste.", dict(rond=True, rayon=0.20, action="bouton", bouge=["gros_bouton_tete", 0, 0.494, 0])),
    "dalle_magique": (dalle_magique, "Dalle magique", "f", "deco", "partout", 180, {"caillou": 5, "cristal": 1}, VJ, "On marche dessus, et quelque chose s'ouvre quelque part.", dict(plat=True, dalle=True, action="dalle", bouge=["dalle_magique_etoile", 0, 0.042, 0])),
    "grand_portail": (grand_portail, "Grand portail", "m", "cloture", "dehors", 420, {"bois": 10, "caillou": 12, "minerai": 3}, V1, "Il s'ouvre tout seul. Enfin, avec un bouton.", dict(action="porte_auto", porte="battants", piliers=[[-1.02, 0], [1.02, 0]], barre=[0.90, 0.08], bouge=[["grand_portail_g", -0.88, 0, 0], ["grand_portail_d", 0.88, 0, 0]], lum=[0, 1.95, 0.1, 0.6, 3.4, "#ffe6a0"])),
    "haie_secrete": (haie_secrete, "Haie secrète", "f", "cloture", "dehors", 260, {"fibre": 10, "caillou": 4, "minerai": 2}, V1, "Une haie comme les autres. Juste avec un petit secret.", dict(action="porte_auto", porte="descend", plat=False, piliers=[], barre=[0.50, 0.18], bouge=[["haie_secrete_bloc", 0, 0.03, 0]], haut=1.15)),
    "bibliotheque_secrete": (bibliotheque_secrete, "Bibliothèque secrète", "f", "rangement", "dedans", 520, {"bois": 16, "minerai": 3, "cristal": 1}, V1, "Tirer le livre bleu. Non, l'autre bleu.", dict(action="porte_auto", porte="glisse", piliers=[[-0.64, 0], [0.64, 0]], barre=[0.60, 0.15], bouge=[["bibliotheque_secrete_rayons", 0, 0.03, 0.02]])),
}

if __name__ == "__main__":
    p = os.path.join(OUT, "..", "..", "data", "meubles.json"); base = json.load(open(p, encoding="utf-8")); fiches = base["objets"]; parts = {}
    for iid, (fn, nom, gen, cat, lieu, prix, mat, var, desc, ex) in FICHES.items():
        semer(iid); m = finish(fn(), wall=(lieu == "mur")); parts[iid] = m; t, h = measure(m); d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="boutons", taille=[max(0.12, x) for x in t], h=ex.pop("haut", h), prix=prix, niv=5, recette=mat, var=var, desc=desc)
        d.update(ex); fiches[iid] = d
    for k, fn in dict(gros_bouton_tete=gros_bouton_tete, dalle_magique_etoile=dalle_magique_etoile, grand_portail_g=grand_portail_g, grand_portail_d=grand_portail_d, haie_secrete_bloc=haie_secrete_bloc, bibliotheque_secrete_rayons=bibliotheque_secrete_rayons).items(): semer(k); parts[k] = finish(fn(), wall=True)
    print(save_static(os.path.join(OUT, "meubles_boutons.glb"), parts)); json.dump(base, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(len(fiches), "meubles")
