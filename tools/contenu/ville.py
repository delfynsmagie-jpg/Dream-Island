"""Belle-Étoile, la grande ville : lieux, intérieurs, habitants, paroles, histoires et boutiques. Écrit data/ville.json.

python3 tools/contenu/ville.py
"""
import json
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
B, I, F, P, H = {}, {}, {}, {}, {}


def lieu(id_, nom, article, chapeau, desc, tenancier="", heures=(8, 24), icone="maison"):
    B[id_] = dict(nom=nom, article=article, chapeau=chapeau, tenancier=tenancier, niv=10, prix=0, mat={}, desc=desc, heures=list(heures), ville=True, icone=icone)


lieu("mille_tiroirs", "Aux Mille Tiroirs", "", "melon de verre", "Un grand magasin rangé dans une commode. Il y a forcément un tiroir pour toi.", "cannelle", (8, 23), "meuble")
lieu("paillette", "Maison Paillette", "la", "bibi à plume", "La haute couture, très haute : il faut parfois monter sur un tabouret.", "garance", (9, 23), "cintre")
lieu("coiffeur", "Les Mèches Folles", "", "perruque", "On y entre décoiffé. On en sort décoiffé aussi, mais exprès.", "basile", (9, 22), "cheveux")
lieu("casserole", "La Casserole d'Étoiles", "", "casserole", "La soupe du soir y mijote depuis l'ouverture. Personne ne sait quand c'était.", "cumin", (7, 25), "manger")
lieu("octave", "Chez Octave", "", "tambour", "Instruments, jouets, et tout ce qui fait du bruit gentiment.", "octave", (9, 22), "note")
lieu("verriere", "La Verrière", "", "canotier", "Des plantes sous verre et des fleurs que l'on ne croise nulle part ailleurs.", "eglantine", (8, 21), "fleur")
lieu("palais_jeux", "Le Palais des Jeux", "le", "bonnet de fou", "Trois jeux, zéro perdant, et beaucoup de grelots.", "pistache", (10, 26), "jeu")
lieu("voisins", "La Maison des Voisins", "la", "bonnet à pompon", "C'est ici que l'on se trouve une île, un voisin, ou les deux.", "tamaris", (8, 22), "tete")
for k, n in (("melon", "melon"), ("canotier", "canotier"), ("pointu", "chapeau pointu"), ("haut", "haut-de-forme"), ("beret", "béret")): lieu("imm_" + k, "Immeuble", "l'", n, "Des fenêtres, des balcons, et des voisins derrière.")
lieu("grande_tour", "La Tour du Chapeau", "la", "trois hauts-de-forme", "Trois chapeaux l'un sur l'autre. De là-haut, on voit presque demain.", "", (0, 24), "monter")
lieu("scene", "La Scène des Étoiles", "la", "conque", "Chaque soir à 20 h, la ville entière vient danser devant.", "", (0, 24), "joie")
lieu("grande_roue", "La Grande Roue", "la", "ombrelles", "Dix nacelles en forme de chapeau. On monte, on redescend, on recommence.", "", (0, 24), "etoile")
lieu("fontaine_etoile", "La Fontaine de l'Étoile", "la", "étoile", "On s'y donne rendez-vous. On s'y perd aussi, mais moins longtemps.", "", (0, 24), "fontaine")
lieu("grand_port", "L'Embarcadère", "l'", "casquette de capitaine", "Le paquebot pour Belle-Étoile part d'ici, aussi souvent que tu veux.", "", (0, 24), "ancre")


def ecrire():
    json.dump(dict(batiments=B, interieurs=I, fiches=F, paroles=P, histoires=H), open(os.path.join(D, "ville.json"), "w"), ensure_ascii=False, indent=1)
    print(len(B), "lieux,", len(I), "interieurs,", len(F), "habitants")


if __name__ == "__main__":
    ecrire()
