"""Succes, objectifs facultatifs et collections. Ecrit data/succes.json, data/objectifs.json et data/collections.json."""
import json
import os

D = os.path.join(os.path.dirname(__file__), "..", "..", "data")
S = {}


def s(id, nom, desc, icone, mesure, n, songes, titre=""):
    """mesure : « stat:cle » (compteur) ou « calc:nom » (valeur calculee par Progres)."""
    S[id] = dict(nom=nom, desc=desc, icone=icone, mesure=mesure, n=n, songes=songes, titre=titre)


s("pas_1", "Premiers pas", "Marcher 500 mètres.", "chaussures", "stat:steps", 500, 50)
s("pas_2", "Le tour de l'île", "Marcher 10 kilomètres.", "chaussures", "stat:steps", 10000, 300, "Grand marcheur")
s("ramasse_1", "Poches pleines", "Ramasser 50 trouvailles.", "main", "stat:picked", 50, 80)
s("ramasse_2", "Rien ne se perd", "Ramasser 500 trouvailles.", "main", "stat:picked", 500, 400, "Glaneur")
s("parole_1", "Bonjour bonjour", "Parler 20 fois avec les habitants.", "parler", "stat:talks", 20, 80)
s("parole_2", "Moulin à paroles", "Parler 200 fois avec les habitants.", "parler", "stat:talks", 200, 400, "Oreille attentive")
s("cadeau_1", "Un petit paquet", "Offrir 10 cadeaux.", "cadeau", "stat:gifts", 10, 120)
s("cadeau_2", "Père Noël toute l'année", "Offrir 75 cadeaux.", "cadeau", "stat:gifts", 75, 500, "Cœur généreux")
s("lettre_1", "Une jolie plume", "Envoyer 10 lettres.", "lettre", "stat:lettres", 10, 200, "Plume de l'île")
s("poisson_1", "Ça mord !", "Pêcher 10 poissons.", "poisson", "stat:poissons", 10, 120)
s("poisson_2", "Vieux loup de mer", "Pêcher 100 poissons.", "poisson", "stat:poissons", 100, 600, "Vieux loup de mer")
s("espece_p1", "Carnet d'écailles", "Découvrir 15 espèces de poissons.", "poisson", "calc:poissons", 15, 300)
s("espece_p2", "Amitié aquatique", "Découvrir toutes les espèces de poissons.", "poisson", "calc:poissons", 42, 1500, "Maître des eaux")
s("insecte_1", "Pas de velours", "Attraper 10 insectes.", "filet", "stat:insectes", 10, 120)
s("insecte_2", "Ailes dans le vent", "Attraper 100 insectes.", "filet", "stat:insectes", 100, 600, "Ami des papillons")
s("espece_i1", "Six pattes, douze amis", "Découvrir 12 espèces d'insectes.", "insecte", "calc:insectes", 12, 300)
s("espece_i2", "Bestiaire complet", "Découvrir tous les insectes.", "insecte", "calc:insectes", 24, 1500, "Entomologiste rêveur")
s("fossile_1", "Sous la terre", "Déterrer 5 fossiles.", "pelle", "stat:fossiles", 5, 150)
s("fossile_2", "Le Rêveur endormi", "Découvrir tous les fossiles.", "fossile", "calc:fossiles", 12, 1200, "Gardien du Rêveur")
s("recolte_1", "Les mains dans la terre", "Récolter 20 légumes.", "graine", "stat:recoltes", 20, 150)
s("recolte_2", "Panier débordant", "Récolter 200 légumes.", "graine", "stat:recoltes", 200, 600, "Main verte")
s("fleur_1", "Une couleur nouvelle", "Voir naître une fleur croisée.", "fleur", "stat:croisements", 1, 120)
s("fleur_2", "Arc-en-ciel de pétales", "Découvrir 20 couleurs de fleurs.", "fleur", "calc:fleurs", 20, 800, "Peintre de jardins")
s("batir_1", "Un vrai village", "Bâtir 2 maisons de villageois.", "maison", "calc:maisons", 2, 250)
s("batir_2", "Petite ville, grands chapeaux", "Bâtir les 5 maisons de villageois.", "maison", "calc:maisons", 5, 2000, "Bâtisseur")
s("deco_1", "À ma façon", "Poser 25 objets.", "meuble", "stat:poses", 25, 120)
s("deco_2", "Il y a de l'idée", "Poser 200 objets.", "meuble", "stat:poses", 200, 700, "Décorateur né")
s("chemin_1", "Par ici", "Tracer 150 pas de chemin.", "chemin", "calc:chemins", 150, 200)
s("fabrique_1", "Fait maison", "Fabriquer 10 objets.", "marteau", "stat:fabriques", 10, 120)
s("fabrique_2", "Doigts d'or", "Fabriquer 75 objets.", "marteau", "stat:fabriques", 75, 600, "Doigts d'or")
s("cuisine_1", "Ça sent bon", "Cuisiner 10 plats.", "manger", "stat:plats", 10, 150)
s("cuisine_2", "Toque étoilée", "Goûter 16 plats différents.", "manger", "calc:plats", 16, 900, "Toque étoilée")
s("maison_1", "Chez moi, en mieux", "Agrandir la maison jusqu'au niveau 4.", "cle", "calc:maison", 4, 250)
s("maison_2", "De la cave au grenier", "Terminer tous les travaux de la maison.", "cle", "calc:maison", 8, 1500, "Propriétaire heureux")
s("songes_1", "Tirelire", "Gagner 5 000 piécettes en tout.", "songe", "stat:songes_gagnes", 5000, 200)
s("songes_2", "Matelas de piécettes", "Gagner 50 000 piécettes en tout.", "songe", "stat:songes_gagnes", 50000, 1000, "Riche en piécettes")
s("vente_1", "Bon commerce", "Vendre 100 objets.", "vendre", "stat:vendus", 100, 250)
s("ami_1", "Un cœur plein", "Atteindre 5 cœurs avec un habitant.", "coeur", "calc:meilleur_ami", 5, 300)
s("ami_2", "Tout le monde t'aime", "Atteindre 3 cœurs avec les dix habitants.", "coeur", "calc:amis3", 10, 1500, "Ami de tout le monde")
s("histoire_1", "Il était une fois", "Terminer 5 histoires d'habitants.", "quete", "stat:histoires", 5, 300)
s("histoire_2", "Le livre de l'île", "Terminer les 20 histoires.", "quete", "stat:histoires", 20, 1500, "Conteur")
s("service_1", "Toujours là", "Rendre 15 petits services.", "valider", "stat:demandes", 15, 300)
s("fete_1", "Lampions et confettis", "Réussir une fête.", "note", "stat:fetes", 1, 200)
s("fete_2", "Une année de fêtes", "Réussir les sept fêtes.", "note", "calc:fetes", 7, 1200, "Roi de la fête")
s("voyage_1", "Au-delà des vagues", "Visiter une île rêvée.", "ancre", "calc:iles", 1, 200)
s("voyage_2", "Cartographe", "Visiter toutes les îles rêvées.", "ancre", "calc:iles", 3, 900, "Cartographe du rêve")
s("mode_1", "Garde-robe", "Acheter 8 vêtements chez Boréal.", "cintre", "calc:vetements", 8, 400, "Élégance naturelle")
s("jeu_1", "Bon joueur", "Jouer 10 parties au centre de loisirs.", "chrono", "stat:parties", 10, 200)
s("niveau_10", "Dixième étoile", "Atteindre le niveau 10.", "etoile", "calc:niveau", 10, 300)
s("niveau_30", "Étoile de l'île", "Atteindre le niveau 30.", "etoile", "calc:niveau", 30, 3000, "Étoile de l'île")

s("ami_poilu_1", "Une petite ombre", "Adopter un compagnon.", "patte", "stat:compagnons", 1, 120)
s("ami_poilu_2", "Inséparables", "Atteindre 5 cœurs avec un compagnon.", "coeur", "calc:compagnon", 5, 600, "Meilleur ami à quatre pattes")
s("ami_poilu_3", "Quel flair !", "Suivre 25 fois le flair d'un compagnon.", "patte", "stat:flair", 25, 600, "Suivi à la trace")
s("ami_poilu_4", "La petite famille", "Adopter trois compagnons.", "patte", "stat:compagnons", 3, 900)
s("oeuf_1", "Cot cot", "Ramasser 10 œufs.", "oeuf", "stat:oeufs", 10, 150)
s("oeuf_2", "Omelette géante", "Ramasser 150 œufs.", "poule", "stat:oeufs", 150, 700, "Roi du poulailler")
s("oeuf_3", "La poule aux œufs d'or", "Trouver un œuf doré.", "oeuf", "stat:oeufs_dores", 1, 400)
s("laine_1", "Compter les moutons", "Tondre 15 fois un mouton.", "mouton", "stat:laines", 15, 500, "Berger de nuages")
s("miel_1", "Le butin des abeilles", "Récolter 15 pots de miel.", "abeille", "stat:miels", 15, 600, "Ami des abeilles")
s("dessin_1", "Premier coup de pinceau", "Garder un dessin dans son carnet.", "palette", "stat:dessins", 1, 120)
s("dessin_2", "Carnet bien rempli", "Peindre 12 dessins.", "crayon", "stat:dessins", 12, 700, "Artiste de l'île")
s("dessin_3", "Signé de ta main", "Mettre 10 dessins sur des objets.", "pinceau", "stat:dessins_poses", 10, 500)
s("gourmand_1", "Petit creux, grand sourire", "Manger 10 fois.", "manger", "stat:bouchees", 10, 100)
s("gourmand_2", "Fine bouche", "Manger 150 fois.", "gateau", "stat:bouchees", 150, 700, "Fine bouche")
s("source_1", "À la source", "Boire 25 gorgées d'eau fraîche.", "goutte", "stat:gorgees", 25, 150)
s("roller_1", "En piste !", "Finir 3 courses de rollers.", "roller", "stat:courses", 3, 150)
s("roller_2", "Plus vite que le vent", "Gagner 5 courses de rollers.", "coupe", "stat:victoires", 5, 500, "Roues ailées")
s("roller_3", "Légende de la piste", "Gagner 40 courses de rollers.", "coupe", "stat:victoires", 40, 2000, "Comète à roulettes")
s("ombre_1", "Ça brille dans le noir", "Faire éclater 100 ombres.", "eclat", "stat:ombres", 100, 200)
s("ombre_2", "Veilleur de minuit", "Faire éclater 1 500 ombres.", "eclat", "stat:ombres", 1500, 1000, "Veilleur de minuit")
s("ombre_3", "La couronne de travers", "Faire éclater le Roi des Ombres.", "eclat", "stat:rois", 1, 600, "Ami du Capitaine Zouf")
s("grotte_1", "Casque vissé", "Entrer dans la Grotte des échos.", "grotte", "stat:salles_grotte", 1, 150)
s("grotte_2", "Plus un seul coin sombre", "Découvrir les huit salles de la grotte, secrets compris.", "ampoule", "stat:salles_grotte", 8, 900, "Spéléologue rêveur")
s("cristal_1", "Petits éclats", "Extraire 40 cristaux dans la grotte.", "cristal", "stat:cristaux", 40, 400)
s("cristal_2", "Fièvre violette", "Extraire 250 cristaux dans la grotte.", "cristal", "stat:cristaux", 250, 1200, "Main de cristal")
s("champilune_1", "Cueillette de minuit", "Cueillir 60 champilunes.", "champignon", "stat:champilunes", 60, 500)
s("echo_1", "Question, réponse", "Apprendre 7 chansons de l'écho.", "note", "stat:chansons", 7, 500, "Voix de la grotte")
s("fresque_1", "Une histoire en trois morceaux", "Compléter la fresque du vestibule.", "livre", "stat:fresques", 1, 800, "Gardien de la fresque")
s("dragon_1", "Cent ans de sieste", "Faire éclore l'œuf de la grotte.", "coeur", "stat:dragonnets", 1, 800, "Ami des dragons")
s("mer_1", "Larguez les amarres !", "Prendre la mer dans ton propre bateau.", "ancre", "stat:mer", 10, 400)
s("mer_2", "Au long cours", "Naviguer dix kilomètres.", "vent", "stat:mer", 10000, 3000, "Capitaine au long cours")
s("mer_ilots", "Cinq points sur la carte", "Poser le pied sur les cinq îlots.", "ile", "calc:ilots", 5, 2500, "Explorateur d'îlots")
s("mer_phare", "Quelqu'un veille", "Rallumer le vieux phare.", "ampoule", "stat:phare", 1, 1500, "Gardien du phare")
s("mer_large", "Ceux du large", "Remonter les huit poissons du large.", "poisson", "calc:large", 8, 3500, "Loup de mer")
s("mer_tours", "La gamme complète", "Faire dix fois le tour de l'île en bateau.", "chrono", "stat:tours_mer", 10, 2000, "Ami des bouées")
s("mer_bouteilles", "Courrier salé", "Repêcher quinze bouteilles à la mer.", "lettre", "stat:bouteilles", 15, 1500, "Facteur des vagues")
s("mer_mamie", "Deux cents ans de sieste", "Écouter cinq confidences de Mamie Écaille.", "coeur", "stat:mamie", 5, 1200, "Petit de Mamie Écaille")
s("recre_1", "Un, deux, trois… partez !", "Finir une partie au kiosque de la récré.", "jeu", "stat:recres", 1, 300)
s("recre_2", "Introuvable", "Rester caché jusqu'au bout, cinq fois.", "oeil", "stat:gagne_cache", 5, 1500, "As de la cachette")
s("recre_3", "Esprit d'équipe", "Gagner vingt parties à la récré.", "equipe", "stat:recres_gagnees", 20, 3000, "Capitaine de Belle-Étoile")
s("recre_4", "Champion de la récré", "Gagner les 36 étoiles du kiosque.", "etoile", "stat:etoiles_recre", 36, 5000, "Champion de la récré")
s("scene_1", "Premier rappel", "Jouer un morceau en entier sur la Scène des Étoiles.", "note", "stat:concerts", 1, 300)
s("scene_2", "Tous les instruments", "Jouer de la batterie, de la basse, de la guitare, du clavier et de la flûte.", "guitare", "stat:instruments_scene", 5, 1000, "Orchestre à moi seul")
s("scene_3", "En tournée", "Jouer 40 concerts.", "note", "stat:concerts", 40, 2500, "Idole de Belle-Étoile")
s("scene_4", "Le disque d'étoiles", "Gagner les 45 étoiles de la scène.", "etoile", "stat:etoiles_scene", 45, 5000, "Légende de la scène")
s("metier_1", "Premier salaire", "Finir un service, une série de bouquets ou une tournée.", "songe", "stat:metiers", 1, 300)
s("metier_2", "Trois tabliers", "Atteindre le rang de maître dans les trois métiers.", "medaille", "stat:maitrises", 3, 4000, "Pilier de Belle-Étoile")
s("metier_3", "Toujours à l'heure", "Faire 60 services, bouquets ou tournées.", "chrono", "stat:metiers", 60, 3000, "Travail d'orfèvre")
s("ciel_1", "La tête dans les nuages", "Monter au Monde des Nuages.", "nuage", "stat:nuages", 1, 200)
s("ciel_2", "Habitué de la ligne", "Prendre 20 fois le train des nuages.", "gare", "stat:nuages", 20, 700, "Chef de gare céleste")
s("ciel_soleils", "Debout, les petits !", "Réveiller les trois petits soleils.", "soleil", "stat:soleils_ciel", 3, 600)
s("ciel_grand", "Quelqu'un a rallumé", "Rallumer le Grand Soleil.", "soleil", "stat:grand_soleil", 1, 1500, "Allumeur de soleils")
s("ciel_secret", "Là où personne ne va", "Trouver un endroit que la carte du ciel ne montre pas.", "recherche", "stat:ilot_oublie", 1, 1000)
s("ciel_petit", "Un trésor qui fait des bulles", "Gagner l'amitié d'une toute petite créature, très loin là-haut.", "coeur", "stat:baleineaux", 1, 1500, "Ami de la Grande Dormeuse")
s("ciel_coton", "Filer du coton", "Récolter 100 cotons de nuage.", "nuage", "stat:coton_ciel", 100, 500)
s("ciel_etabli", "Fait là-haut, posé ici", "Fabriquer 10 objets des nuages.", "marteau", "stat:fabriques_ciel", 10, 800, "Menuisier du ciel")
s("ciel_habits", "Très haute couture", "Acheter 5 vêtements aux Étoffes du Ciel.", "cintre", "stat:achats_etoffes", 5, 1200, "Élégance céleste")
s("ciel_voisin", "Un voisin tombé du ciel", "Voir un être rare s'installer sur ton île.", "maison", "calc:rares", 1, 2500, "Voisin des étoiles")
s("ciel_confiance", "Les quatre", "Gagner toute la confiance d'Aurore, de Lyra, de Cendre et d'Azur.", "etoile", "calc:confiances", 4, 5000, "Gardien du ciel")
s("belle_nuit", "La plus belle nuit", "Réunir toute l'île sous l'arbre de lumière.", "scene", "stat:grande_nuit", 1, 3000, "Légende des terres vivantes")

# objectifs facultatifs : compteur, fourchette, texte, niveau, icone
JOUR = [["champilunes", 2, 4, "Cueillir {n} champilunes", 13, "champilune"], ["cristaux", 3, 5, "Extraire {n} cristaux dans la grotte", 13, "quartz"], ["caresses", 1, 3, "Câliner {n} fois ton compagnon", 4, "patte"], ["oeufs", 2, 4, "Ramasser {n} œufs", 7, "oeuf"], ["picked", 8, 15, "Ramasser {n} trouvailles", 1, "main"], ["talks", 3, 5, "Discuter {n} fois", 1, "parler"], ["gifts", 1, 2, "Offrir {n} cadeau(x)", 1, "cadeau"], ["poses", 3, 6, "Poser {n} objets", 2, "meuble"],
        ["fabriques", 1, 3, "Fabriquer {n} objet(s)", 2, "marteau"], ["poissons", 2, 4, "Pêcher {n} poissons", 5, "poisson"], ["insectes", 2, 3, "Attraper {n} insectes", 6, "insecte"], ["recoltes", 3, 6, "Récolter {n} légumes", 5, "graine"],
        ["arrosages", 4, 8, "Arroser {n} plantes", 4, "arrosoir"], ["fossiles", 1, 2, "Déterrer {n} fossile(s)", 8, "fossile"], ["vendus", 5, 10, "Vendre {n} objets", 3, "vendre"], ["demandes", 1, 2, "Rendre {n} service(s)", 3, "quete"], ["danses", 1, 3, "Danser {n} fois", 1, "danse"],
        ["bouchees", 2, 3, "Manger {n} fois", 2, "manger"], ["courses", 1, 2, "Finir {n} course(s) de rollers", 2, "roller"], ["ombres", 30, 60, "Faire éclater {n} ombres", 2, "eclat"], ["coton_ciel", 4, 8, "Récolter {n} cotons de nuage", 18, "coton_nuage"], ["mer", 200, 400, "Naviguer {n} mètres", 14, "ancre"], ["peche_large", 1, 2, "Pêcher {n} poisson(s) au large", 14, "canne"]]
SEMAINE = [["picked", 50, 80, "Ramasser {n} trouvailles", 1, "main"], ["poissons", 12, 18, "Pêcher {n} poissons", 5, "poisson"], ["insectes", 8, 12, "Attraper {n} insectes", 6, "insecte"], ["recoltes", 18, 30, "Récolter {n} légumes", 5, "graine"],
           ["gifts", 5, 8, "Offrir {n} cadeaux", 1, "cadeau"], ["fabriques", 6, 12, "Fabriquer {n} objets", 2, "marteau"], ["poses", 15, 25, "Poser {n} objets", 2, "meuble"], ["songes_gagnes", 1500, 3000, "Gagner {n} piécettes", 2, "songe"], ["demandes", 4, 6, "Rendre {n} services", 3, "quete"]]

C = dict(
    poissons=dict(nom="Poissons", icone="poisson", type=["poisson"], gain=dict(songes=2000, objet="aquarium")),
    insectes=dict(nom="Insectes", icone="insecte", type=["insecte"], gain=dict(songes=2000, objet="terrarium")),
    fossiles=dict(nom="Fossiles", icone="fossile", type=["fossile"], gain=dict(songes=1500, objet="globe")),
    fleurs=dict(nom="Fleurs", icone="fleur", type=["plant"], gain=dict(songes=2000, objet="arche_fleurie")),
    potager=dict(nom="Fruits et légumes", icone="graine", type=["fruit", "legume"], gain=dict(songes=800, objet="corbeille_fruits")),
    plats=dict(nom="Plats", icone="manger", type=["plat"], gain=dict(songes=1200, objet="gateau")),
    tresors=dict(nom="Trésors", icone="etoile", type=["plage", "matiere", "magie", "plante", "divers"], gain=dict(songes=800, objet="lampe_lune")),
    meubles=dict(nom="Meubles", icone="meuble", type=["meuble"], gain=dict(songes=5000, objet="statue_etoile")),
    vetements=dict(nom="Vêtements", icone="cintre", type=["tenue"], gain=dict(songes=3000, objet="miroir_soleil")),
)

for n, o in (("succes", S), ("objectifs", dict(jour=JOUR, semaine=SEMAINE)), ("collections", C)):
    json.dump(o, open(os.path.join(D, n + ".json"), "w"), ensure_ascii=False, indent=1)
# les quetes de niveau vivent dans le meme fichier : on les remet aussitot
import subprocess, sys  # noqa: E402,E401
subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "progression.py")], check=True)
print(len(S), "succès,", len(JOUR), "+", len(SEMAINE), "objectifs,", len(C), "collections")
