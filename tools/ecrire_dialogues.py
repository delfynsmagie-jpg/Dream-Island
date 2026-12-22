"""Compile les dialogues d'Aubin vers data/dialogues.json (format lu par le jeu).

Chaque conversation : id, priorite, conditions (si), une_fois, et des repliques reliees entre elles.
Replique : dit, expr (visage), anim, suite, choix [{t, vers, effets, si}], effets.
"""
import json
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "data", "dialogues.json")


def r(dit, expr="neutre", anim=None, suite=None, choix=None, effets=None):
    d = {"dit": dit, "expr": expr}
    if anim: d["anim"] = anim
    if suite: d["suite"] = suite
    if choix: d["choix"] = choix
    if effets: d["effets"] = effets
    return d


def c(t, vers=None, effets=None, si=None):
    d = {"t": t}
    if vers: d["vers"] = vers
    if effets: d["effets"] = effets
    if si: d["si"] = si
    return d


A = []


def conv(id, prio, si, noeuds, une_fois=False, papote=False):
    A.append({"id": id, "priorite": prio, "si": si, "une_fois": une_fois, "papote": papote, "noeuds": noeuds})


# ------------------------------------------------------------------ premiere rencontre et quete
conv("rencontre", 100, {"sans_drapeau": "rencontre_aubin"}, {
    "debut": r("Oh ! Tes yeux sont ouverts.", "surpris", "surprise", "b"),
    "b": r("Bonjour… ou bonne nuit. Sur une île toute neuve, on ne sait jamais vraiment.", "content", "wave", "c"),
    "c": r("Moi, c'est Aubin. Et toi, c'est {nom}. Les vagues l'ont répété toute la nuit.", "content", None, "q"),
    "q": r("Tu veux me demander quelque chose ?", "neutre", None, None, [
        c("Où sommes-nous ?", "ou1"), c("Ta queue brille !", "queue1"), c("À qui est cette maison ?", "maison1")]),
    "ou1": r("Sur une île née cette nuit. Quand un rêve est assez doux, il se met à flotter…", "reveur", "lookout-loop", "ou2"),
    "ou2": r("Et parfois, il devient une île. Celui-ci, je crois bien que c'est le tien.", "content", None, "fin"),
    "queue1": r("Ah… tu as remarqué. C'est un morceau d'aube. Chez nous, chacun porte un petit bout de ciel.", "gene", None, "queue2"),
    "queue2": r("On raconte que le mien fait lever le soleil. En vérité, je me lève juste très tôt.", "rieur", None, "fin"),
    "maison1": r("À toi, bien sûr ! Regarde, elle porte encore son bonnet de nuit.", "rieur", None, "maison2"),
    "maison2": r("Entre quand tu veux. Elle adore avoir du monde.", "content", None, "fin"),
    "fin": r("J'ai une petite idée, si tu as envie de m'aider. Mais l'île n'est pas pressée, et moi non plus.", "content", None, None, [
        c("Dis-moi ton idée !", "idee"), c("Plus tard, promis.", "plus_tard")], {"drapeau": "rencontre_aubin", "amitie": 4}),
    "plus_tard": r("Alors promène-toi. Respire. Je serai par là… ou un peu plus loin.", "reveur"),
    "idee": r("Là-haut, sur la falaise, il y a une étoile tombée. On l'appelle la Pierre d'aube. Elle dort.", "reveur", None, "idee2"),
    "idee2": r("Pour la réveiller, il faut lui raconter la mer. Tu m'apportes trois coquillages ? La plage en est pleine.", "content", None, "idee3", None, {"quete": ["pierre", "coquillages"]}),
    "idee3": r("Suis n'importe quel chemin. C'est une île : on finit toujours par trouver la mer.", "rieur"),
}, True)

conv("idee_plus_tard", 90, {"drapeau": "rencontre_aubin", "quete": ["pierre", ""]}, {
    "debut": r("Tu te souviens de ma petite idée ? Elle a grandi depuis tout à l'heure.", "content", None, None, [c("Raconte !", "idee"), c("Pas encore.", "non")]),
    "non": r("D'accord. Je la garde au chaud.", "content"),
    "idee": r("Là-haut, sur la falaise, il y a une étoile tombée. On l'appelle la Pierre d'aube. Elle dort.", "reveur", None, "idee2"),
    "idee2": r("Pour la réveiller, il faut lui raconter la mer. Tu m'apportes trois coquillages ? La plage en est pleine.", "content", None, None, None, {"quete": ["pierre", "coquillages"]}),
})

conv("coquillages_ok", 95, {"quete": ["pierre", "coquillages"], "objets": {"coquillage_*": 3}}, {
    "debut": r("Trois coquillages ! Écoute… on entend encore la marée dedans.", "rieur", "happy", None, [c("Tiens, ils sont pour toi.", "oui"), c("Je les garde un peu.", "non")]),
    "non": r("Bien sûr. Les coquillages savent attendre, c'est même leur métier.", "content"),
    "oui": r("Merci. Je leur dirai que tu les as bien choisis.", "content", "give", "pomme", None, {"prend": {"coquillage_*": 3}, "amitie": 8}),
    "pomme": r("Maintenant, il lui faut le goût de la terre. Une pomme d'étoile, bien mûre.", "pensif", "think-loop", "pomme2", None, {"quete": ["pierre", "pomme"]}),
    "pomme2": r("Secoue un pommier, un vert tout rond. Les pommes n'attendent que ça pour descendre.", "content"),
})
conv("coquillages_non", 40, {"quete": ["pierre", "coquillages"]}, {
    "debut": r("Il me faut trois coquillages pour la Pierre d'aube. Cherche près de l'eau, là où le sable est foncé.", "content", None, None, [c("J'y vais !"), c("Parlons d'autre chose.", "action:menu")]),
})
conv("pomme_ok", 95, {"quete": ["pierre", "pomme"], "objets": {"pomme": 1}}, {
    "debut": r("Oh, cette odeur… C'est une pomme d'étoile, non ?", "surpris", None, None, [c("Oui, elle est pour toi.", "oui"), c("Peut-être…", "non")]),
    "non": r("Tu me taquines. Ma queue le sait, elle s'est mise à remuer.", "rieur"),
    "oui": r("Elle sent l'automne et la lumière. C'est parfait.", "content", "give", "suite", None, {"prend": {"pomme": 1}, "amitie": 8}),
    "suite": r("Tout est prêt. Monte sur la falaise par le chemin de l'ouest, et pose ta main sur l'étoile.", "reveur", None, "fin", None, {"quete": ["pierre", "toucher"]}),
    "fin": r("Le mieux, c'est à l'aube ou à la nuit tombée. Mais une étoile n'est jamais très à cheval sur l'heure.", "content"),
})
conv("pomme_non", 40, {"quete": ["pierre", "pomme"]}, {
    "debut": r("Il nous manque une pomme d'étoile. Place-toi contre un pommier et secoue-le, sans méchanceté.", "content", None, None, [c("Compris !"), c("Parlons d'autre chose.", "action:menu")]),
})
conv("toucher_rappel", 40, {"quete": ["pierre", "toucher"]}, {
    "debut": r("La Pierre d'aube t'attend sur la falaise. Prends le chemin de l'ouest, il monte tout doucement.", "content", None, None, [c("J'y vais !"), c("Parlons d'autre chose.", "action:menu")]),
})
conv("pierre_reveillee", 98, {"quete": ["pierre", "reveillee"]}, {
    "debut": r("Tu l'as réveillée ! Je l'ai senti d'ici : le ciel a fait un petit bond.", "rieur", "happy", "b"),
    "b": r("Tiens, c'est pour toi. Je l'ai tressée ce matin, au cas où tu réussirais.", "gene", "give", "c", None, {"tenue": "couronne", "amitie": 20, "quete": ["pierre", "finie"]}),
    "c": r("Sa lumière se voit de très loin. D'autres habitants vont sûrement l'apercevoir…", "reveur", "lookout-loop", "d"),
    "d": r("Ça veut dire que l'île va grandir. Et que je vais devoir ranger ma tente.", "rieur"),
}, True)

# ------------------------------------------------------------------ menu
conv("menu", 1, {}, {"debut": r("{salut}", "content", None, None, [c("Discuter", "action:papote"), c("Offrir un cadeau", "action:cadeau"), c("À bientôt !", "aurevoir")]),
                     "aurevoir": r("{aurevoir}", "content", "wave")})

# ------------------------------------------------------------------ petites conversations
def papote(id, si, noeuds, une_fois=False): conv(id, 10, si, noeuds, une_fois, True)


papote("p_aube", {"heure": [5, 7.5]}, {"debut": r("Chut… C'est le moment où le ciel hésite encore entre deux couleurs.", "reveur", "lookout-loop", "b"), "b": r("Je viens toujours l'encourager un peu.", "content")})
papote("p_jacinthe", {"heure": [7.5, 13]}, {"debut": r("J'ai arrosé les jacinthes. L'une d'elles m'a dit merci.", "content", None, "b"), "b": r("Enfin… je crois qu'elle a éternué.", "rieur")})
papote("p_nuages", {"heure": [11, 18]}, {"debut": r("Tu as vu comme les nuages sont lourds, l'après-midi ?", "pensif", None, "b"), "b": r("C'est parce qu'ils ont trop mangé de soleil. Moi aussi, d'ailleurs.", "rieur")})
papote("p_couchant", {"heure": [18, 21]}, {"debut": r("Quand le soleil se couche, ma queue devient un peu jalouse.", "gene", None, "b"), "b": r("Je lui dis que l'aube et le soir sont cousins. Ça la calme.", "content")})
papote("p_lucioles", {"heure": [20.6, 5]}, {"debut": r("Les lucioles, ce sont des étoiles qui s'entraînent.", "reveur", None, "b"), "b": r("Les plus douées montent. Les autres restent avec nous, et c'est tant mieux.", "content")})
papote("p_maison", {}, {"debut": r("Ta maison ronfle un peu, la nuit.", "content", None, "b"), "b": r("Mais très poliment. On dirait qu'elle compte des moutons.", "rieur")})
papote("p_cascade", {}, {"debut": r("Derrière la cascade, il n'y a rien. J'ai vérifié trois fois.", "content", None, "b"), "b": r("Quatre, si on compte la fois où j'ai glissé.", "gene")})
papote("p_barque", {}, {"debut": r("La barque, au bout du ponton ? Elle attend la suite.", "reveur", None, "b"), "b": r("Comme nous tous, je crois. En attendant, elle se fait bercer.", "content")})
papote("p_choix_ciel", {}, {"debut": r("Dis-moi, tu es plutôt aube, plutôt crépuscule… ou plutôt sieste ?", "pensif", "think-loop", None, [c("Aube !", "aube", {"amitie": 2}), c("Crépuscule.", "soir", {"amitie": 2}), c("Sieste, évidemment.", "sieste", {"amitie": 2})]),
                            "aube": r("Je le savais. Ça se voit à ta façon de regarder l'horizon.", "rieur", "happy"), "soir": r("Alors on se complète. Je commence la journée, et toi, tu la finis.", "content"), "sieste": r("Une réponse pleine de sagesse. Je prends ma couverture.", "rieur")})
papote("p_choix_super", {}, {"debut": r("Si ta maison pouvait parler, tu crois qu'elle dirait quoi en premier ?", "pensif", "think-loop", None, [c("« Encore cinq minutes. »", "a", {"amitie": 2}), c("« Essuie tes pieds ! »", "b", {"amitie": 2}), c("« Bienvenue. »", "d", {"amitie": 2})]),
                             "a": r("Oui ! Avec une voix toute froissée.", "rieur"), "b": r("Oh non. J'y suis déjà entré avec du sable partout.", "gene"), "d": r("C'est joli. Je crois qu'elle le dit déjà, mais en grinçant.", "content")})
papote("p_caillou", {}, {"debut": r("J'ai essayé de faire des ricochets avec un caillou. Un seul rebond.", "content", None, "b"), "b": r("Le caillou avait l'air vexé. Je n'offre plus de cailloux à la mer, et je n'en accepte plus non plus.", "gene")})
papote("p_pyjama", {"porte": "pyjama"}, {"debut": r("Tu portes encore ton pyjama ? Tu as raison.", "content", None, "b"), "b": r("C'est la tenue officielle des gens qui rêvent les yeux ouverts.", "rieur")})
papote("p_bonnet_nuit", {"porte": "bonnet_nuit"}, {"debut": r("Ton bonnet et celui de ta maison vont très bien ensemble.", "rieur", None, "b"), "b": r("Vous avez dû naître le même soir.", "content")})
papote("p_couronne", {"porte": "couronne"}, {"debut": r("La couronne te va si bien ! Les papillons vont te suivre partout.", "rieur", "happy")})
papote("p_lunettes", {"porte": "lunettes_etoiles"}, {"debut": r("Avec ces lunettes, est-ce que tu vois les étoiles en plein jour ?", "surpris", None, "b"), "b": r("Ne me dis pas non. J'aime bien y croire.", "content")})
papote("p_robe", {"porte": "robe"}, {"debut": r("Quand le vent passe dans ta robe, on dirait un petit champ de fleurs qui marche.", "content")})
papote("p_cire", {"porte": "cire"}, {"debut": r("Un ciré ! Tu sais quelque chose que les nuages ne savent pas encore ?", "surpris")})
papote("p_pierre", {"quete": ["pierre", "finie"]}, {"debut": r("La nuit, la Pierre d'aube fait de la lumière jusque dans ma tente.", "content", None, "b"), "b": r("J'ai mis des étoiles sur la toile pour qu'elle ne se sente pas seule.", "reveur")})

# secrets, selon l'amitie
papote("s_queue", {"coeurs": 1}, {"debut": r("Je peux te confier quelque chose ? Ma queue ne brillait pas, avant.", "gene", None, "b"), "b": r("J'étais un renard très pressé. Je courais après les nuages pour en attraper un.", "pensif", None, "c"), "c": r("Un matin, je me suis assis. Juste pour souffler. Et l'aube est venue s'installer.", "reveur", None, "d"), "d": r("Depuis, je ne cours plus. Enfin… sauf quand il y a de la tarte.", "rieur", None, None, None, {"amitie": 3})}, True)
papote("s_ocarina", {"coeurs": 2}, {"debut": r("Le soir, près du feu, je joue de l'ocarina. C'est ma grand-mère qui me l'a donné.", "content", None, "b"), "b": r("Elle disait : « Joue pour les gens qui ne sont pas encore arrivés. »", "reveur", None, "c"), "c": r("Et puis un jour, tu as ouvert les yeux.", "gene", None, None, None, {"amitie": 3})}, True)
papote("s_etoiles", {"coeurs": 3}, {"debut": r("Tu sais pourquoi je compte les étoiles chaque nuit ?", "reveur", None, "b"), "b": r("Parce qu'il en manque toujours une. Je me demandais où elle était tombée.", "pensif", None, "c"), "c": r("Maintenant je sais. Elle avait besoin de quelqu'un pour la réveiller.", "content", "happy", None, None, {"amitie": 3})}, True)

dialogues = {"aubin": {
    "conversations": A,
    "salut": {"aube": ["Bonjour, {nom}. Tu te lèves avec moi ?", "Ah, {nom} ! Regarde vite, le ciel change."], "matin": ["Bonjour, {nom} !", "Coucou, {nom}. Tu as bien rêvé ?"], "apres_midi": ["Salut, {nom} ! Il fait un temps à ne rien faire.", "Te revoilà, {nom} !"], "soir": ["Bonsoir, {nom}. Le ciel met son manteau orange.", "Oh, {nom} ! Viens voir la lumière."], "nuit": ["Tu ne dors pas non plus, {nom} ?", "Bonsoir, {nom}. Parlons doucement."]},
    "aurevoir": ["À bientôt, {nom}. Marche doucement.", "File ! Je garde un œil sur le ciel.", "Reviens quand tu veux."],
    "cadeau": {
        "adore": ["C'est… c'est pour moi ? {objet} ! Je vais lui trouver la meilleure place de la tente.", "{objet} ! Comment as-tu su ? Ma queue ne va plus tenir en place."],
        "aime": ["Oh, {objet} ! Merci, c'est très gentil.", "{objet} ! Ça me fait vraiment plaisir."],
        "neutre": ["{objet} ? Merci. Je trouverai bien une idée.", "Merci pour {objet_min}. Chaque chose a son histoire."],
        "naime_pas": ["{objet}… Il a l'air… très solide. Merci d'y avoir pensé.", "Ah. {objet}. Je vais le poser là. Doucement."],
        "deja": ["Encore un cadeau aujourd'hui ? Tu vas me faire rougir jusqu'au bout des oreilles."]},
    "dort": ["Zzz… encore cinq étoiles…", "Zzz… non, le nuage, il était à moi…", "Zzz… une tarte grande comme la lune…"],
}, "panneau": "Falaise et Pierre d'aube : chemin de l'ouest.\nCamp d'Aubin : par le pont.\nPlage et ponton : tout droit vers le sud.",
    "lettre": "Cher rêve éveillé,\n\nVoici ton île. Elle est petite, comme toutes les choses qui commencent.\n\nRamasse, plante ton regard partout, parle à Aubin, secoue les arbres (gentiment). Dans ta maison, l'armoire change de tenue et le lit change d'heure.\n\nRien ne presse, ici.\n\nLes gens des songes",
    "telescope": {"jour": ["Le ciel est trop bleu pour les étoiles. Par contre, tu vois très bien une mouette qui te regarde aussi.", "Au loin, une forme sur l'horizon… Une autre île ? Elle disparaît dans la brume."], "nuit": ["Une étoile filante ! Tu fais un vœu, tout bas.", "Tu comptes les étoiles jusqu'à cent douze. Puis tu recommences, pour le plaisir."]},
    "barque": "La barque se balance doucement. Les voyages vers d'autres îles arriveront plus tard dans l'aventure.",
    "pierre_dort": "L'étoile de pierre est tiède. Elle dort profondément. Aubin saurait peut-être la réveiller…"}

json.dump(dialogues, open(OUT, "w"), ensure_ascii=False, indent=1)
print(len(A), "conversations,", sum(len(x["noeuds"]) for x in A), "repliques")
