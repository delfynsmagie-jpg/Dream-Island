"""Ce que la 0.26 ajoute aux listes communes : niveaux (cles et annonces), quetes de niveau, succes, et « Quoi de neuf ». Se relance sans rien doubler.
python3 tools/contenu/v026.py"""
import json, os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
lire = lambda n: json.load(open(os.path.join(D, n), encoding="utf-8"))
def ecrire(n, d): json.dump(d, open(os.path.join(D, n), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

N, O, S = lire("niveaux.json"), lire("objectifs.json"), lire("succes.json")

# cle -> [niveau, image, ce que l'on annonce]
CLES = {
    "grands_jeux": [15, "soleil", "Au kiosque de Belle-Étoile : 1, 2, 3, soleil, le grand quiz, le concours de pêche et la parade"],
    "labyrinthe": [15, "labyrinthe", "Le labyrinthe du jour, à Belle-Étoile : il change chaque matin"],
    "marche_joueurs": [15, "etal", "Ton étal au marché des joueurs, à Belle-Étoile"],
}
for l in N["liste"]: l["gains"] = [g for g in l["gains"] if g["t"] not in {v[2] for v in CLES.values()}]
for k, (n, i, t) in CLES.items(): N["cles"][k] = n; N["liste"][n - 1]["gains"].insert(0, dict(i=i, t=t))
# le niveau 15 ouvre la grande ville : on l'annonce dans l'ordre où l'on y va
ORDRE = ["Le paquebot", "La récré", "Au kiosque", "L'arène", "Le labyrinthe", "Ton étal", "Le foot", "Le grand boss", "Au potager"]
N["liste"][14]["gains"].sort(key=lambda g: next((k for k, d in enumerate(ORDRE) if g["t"].startswith(d)), 99))

# [compteur, quantite au niveau 5, texte, niveau, image, ce qu'il faut avoir, maximum]
QUETES = [["labyrinthes", 1, "Sonner {n} fois la cloche du labyrinthe", 15, "labyrinthe", "labyrinthe", 4], ["lots_bazar", 1, "Poser {n} lots sur ton étal, en ville", 15, "etal", "bazar", 8]]
O["niveau"] = [o for o in O["niveau"] if o[0] not in {x[0] for x in QUETES}] + QUETES


def succes(k, nom, desc, icone, mesure, n, songes, titre=""): S[k] = dict(nom=nom, desc=desc, icone=icone, mesure=mesure, n=n, songes=songes, titre=titre)


succes("soleil_1", "Comme une statue", "Arriver au soleil, à 1, 2, 3, soleil.", "soleil", "stat:gagne_soleil", 1, 600)
succes("soleil_2", "Plus calme qu'un caillou", "Arriver quinze fois au soleil.", "soleil", "stat:gagne_soleil", 15, 4000, "Calme comme un caillou")
succes("quiz_1", "Sur la bonne dalle", "Gagner un grand quiz.", "question", "stat:gagne_quiz", 1, 800)
succes("quiz_2", "Tête bien pleine", "Gagner quinze grands quiz.", "question", "stat:gagne_quiz", 15, 5000, "Tête bien pleine")
succes("concours_peche_1", "Le plus gros du quai", "Gagner un concours de pêche à Belle-Étoile.", "poisson", "stat:gagne_peche", 1, 1000)
succes("concours_peche_2", "La balance s'en souvient", "Gagner dix concours de pêche.", "poisson", "stat:gagne_peche", 10, 5000, "Légende du quai")
succes("parade_1", "Sous les confettis", "Défiler une première fois dans la parade.", "parade", "stat:recre_parade", 1, 500)
succes("parade_2", "Toute la ville applaudit", "Défiler quinze fois.", "parade", "stat:recre_parade", 15, 4000, "Étoile de la parade")
succes("labyrinthe_1", "Au cœur des haies", "Sonner la cloche du labyrinthe.", "labyrinthe", "stat:labyrinthes", 1, 600)
succes("labyrinthe_2", "On ne se perd plus", "Sonner vingt fois la cloche du labyrinthe.", "labyrinthe", "stat:labyrinthes", 20, 5000, "Boussole vivante")
succes("bazar_1", "Première vente", "Vendre une récolte sur ton étal, à Belle-Étoile.", "etal", "stat:ventes_bazar", 1, 400)
succes("bazar_2", "Frais du matin", "Vendre cent récoltes ou plats sur ton étal.", "etal", "stat:ventes_bazar", 100, 3000, "As du marché")
succes("bazar_3", "On vient de loin", "Vendre mille récoltes ou plats sur ton étal.", "etal", "stat:ventes_bazar", 1000, 15000, "Légende du marché")
for n, d in (("niveaux.json", N), ("objectifs.json", O), ("succes.json", S)): ecrire(n, d)
ecrire("neuf.json", {"version": "0.26", "lignes": [
    ["soleil", "1, 2, 3, soleil", "Au kiosque de Belle-Étoile. Avance quand le soleil géant dort. De un à douze joueurs.", "#F2B134"],
    ["question", "Le grand quiz", "Une question, quatre dalles : cours sur la bonne réponse. Le dernier debout gagne.", "#8f7be0"],
    ["poisson", "Le concours de pêche", "Cinq minutes au bout du quai. Le plus gros poisson gagne.", "#4FA8D8"],
    ["parade", "La parade du samedi", "Décore ton char, et fais le tour de la ville sous les confettis.", "#f0705e"],
    ["labyrinthe", "Le labyrinthe du jour", "Des haies qui changent chaque matin, et des portes à ouvrir à deux.", "#63b98d"],
    ["etal", "Le marché des joueurs", "Ton étal en ville : on achète tes récoltes, même quand tu n'es pas là. Les prix sont limités.", "#F0955A"],
    ["amis", "Jamais seul", "Dans chaque jeu, des habitants complètent la partie. Tout marche seul, ou avec tes amis.", "#6CC29A"],
    ["chrono", "Chaque jeu a son heure", "À son heure, tout compte double. Le panneau au bout du quai les donne toutes.", "#e0679a"]]})
print("0.26 :", len(CLES), "cles,", len(O["niveau"]), "quetes de niveau,", len(S), "succes")
