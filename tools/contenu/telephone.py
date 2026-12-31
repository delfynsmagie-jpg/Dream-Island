"""Ce que l'on trouve dans le telephone : les messages des habitants et leurs reponses, ce qu'ils disent quand on les appelle, les blagues, et
les petits papiers caches avec leurs codes. Ecrit data/telephone.json.   python3 tools/contenu/telephone.py"""
import json, os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
T, n = [], 0


def m(qui, texte, *rep, **si):
    """Un message : de qui (« * » : n'importe qui), ce qu'il ecrit, puis [ce que l'on repond, ce qu'il repond, amitie]."""
    global n
    n += 1; T.append(dict(id="t%d" % n, qui=qui, m=texte, r=[list(x) for x in rep], si=si))


m("aubin", "J'ai trouvé une feuille en forme de cœur. Je l'ai remise à sa place. Elle avait l'air d'attendre quelqu'un.", ["C'est très toi, ça", "Tu trouves ? Je le prends comme un compliment. Et je le range avec les autres.", 2], ["Tu me la montres ?", "Elle est près du grand pin. Enfin, elle y était. Le vent a peut-être un rendez-vous.", 2])
m("aubin", "Question de maire : est-ce qu'une île peut avoir le hoquet ?", ["Oui, le mardi", "Le mardi ! Voilà. J'en étais sûr. Je le note dans le registre.", 2], ["Tu dors bien, en ce moment ?", "Pas assez. Mais ce sont de très belles insomnies.", 2])
m("aubin", "Quand tu as posé le pied ici, il n'y avait que du vent. Regarde, maintenant.", ["C'est grâce à nous tous", "Oui. Mais c'est toi qui as commencé. Je voulais juste que quelqu'un te le dise.", 3], ["Le vent est toujours là, tu sais", "C'est vrai. Il a juste plus de monde à décoiffer.", 2])
m("grisou", "J'ai perdu mon béret. Fausse alerte : il est sur ma tête. Ne le dis à personne.", ["Je l'ai déjà dit à tout le monde", "Traître ! Tant pis. J'augmente le prix du silence.", 2], ["Promis", "Tu es quelqu'un de bien. Je te fais un prix. Demain. Peut-être.", 2])
m("grisou", "Devinette : qu'est-ce qui a quatre pattes, un béret, et qui s'ennuie derrière un comptoir ?", ["Une table chic ?", "Je suis vexé, et j'ai ri. C'est très désagréable.", 2], ["J'arrive !", "Enfin ! J'ai mis la bouilloire. Enfin, j'ai regardé la bouilloire.", 3])
m("brume", "Je te dérange ? Non, pardon. Je voulais juste dire que la jacinthe a ouvert. Voilà. Bonne journée.", ["Tu ne me déranges jamais", "Oh. … Je vais relire cette phrase plusieurs fois.", 3], ["Quelle couleur ?", "Bleue. Un bleu qui parle tout bas.", 2])
m("brume", "J'ai parlé à une plante, et je crois qu'elle m'a coupé la parole.", ["Elle a dit quoi ?", "« De l'eau. » Elles vont droit au but, les plantes.", 2], ["Ça m'arrive aussi", "Vraiment ? Alors on est deux. C'est beaucoup, deux.", 2])
m("neree", "LA MER EST TELLEMENT BELLE QUE J'ÉCRIS EN MAJUSCULES", ["JE COMPRENDS TRÈS BIEN", "TU ES MA PERSONNE PRÉFÉRÉE DE LA MATINÉE !!!", 3], ["Tu m'as fait peur", "Oups ! Je baisse la voix. Elle est belle quand même.", 2])
m("neree", "Un crabe vient de me pincer. On est devenus amis. Il s'appelle Pince-Moi.", ["Il a de bonnes manières ?", "Aucune ! C'est pour ça que je l'aime bien.", 2], ["Mets un pansement !", "J'ai mis une algue. C'est pareil, en plus joli.", 2])
m("kaki", "Test de solidité : j'ai sauté sur le nouveau banc. Le banc a gagné.", ["Tu n'as rien ?", "Rien du tout ! Le banc non plus ! C'est une victoire pour tout le monde !", 2], ["Recommence, j'ai rien vu", "HA ! Viens, je te garde le deuxième saut.", 3])
m("kaki", "Je pars explorer derrière la falaise. Si je ne reviens pas, c'est que c'est GÉNIAL.", ["Prends une lampe", "J'ai deux lampes, une corde, et un sandwich. Je suis invincible.", 2], ["Attends-moi !", "Dépêche-toi alors ! L'aventure n'attend pas. Bon, si, elle peut attendre cinq minutes.", 3])
m("quasar", "Savais-tu qu'une fourmi ne dort que quelques minutes à la fois ? Moi non plus. Je n'en dors plus.", ["Fascinant !", "N'est-ce pas ?! J'en ai douze autres comme ça. Je t'en garde une par jour.", 2], ["Va te coucher, Quasar", "Tu as raison. Quelques minutes. Comme une fourmi.", 2])
m("quasar", "Une question scientifique. Préfères-tu les choses qui brillent, ou celles qui grouillent ?", ["Celles qui brillent", "Je le savais. Tu as un profil de caillou. C'est un très beau compliment.", 2], ["Celles qui grouillent", "AH ! Enfin quelqu'un ! Viens voir la vitrine du fond !", 3])
m("honore", "J'ai raté une tarte. Elle est tellement ratée qu'elle est devenue une autre recette.", ["J'en veux une part", "Ah, mon petit ! C'est ça, l'amitié : goûter d'abord, demander après.", 3], ["Elle s'appelle comment ?", "« Pardon ». La tarte Pardon. Je crois que je tiens quelque chose.", 2])
m("honore", "Mange quelque chose, ce midi. Ce n'est pas une question.", ["Oui, chef !", "Bien. Et prends du rab. Le rab, c'est la partie que l'on mange avec le cœur.", 2], ["J'ai déjà mangé", "Alors mange le dessert. On ne laisse pas un repas sans sa fin.", 2])
m("boreal", "Je t'ai aperçu ce matin. La tenue : oui. Les chaussettes : nous en reparlerons.", ["Qu'est-ce qu'elles ont ?", "De la personnalité. Beaucoup. Peut-être trop.", 2], ["Je n'ai pas de chaussettes", "… Je m'assois. Donne-moi une minute.", 2])
m("boreal", "Le noir va avec tout. J'en suis la preuve vivante, depuis la naissance.", ["Et le blanc devant ?", "Une faute de goût de ma mère. Je l'assume avec élégance.", 2], ["Tu es toujours chic", "Je sais. Mais c'est délicieux à lire.", 3])
m("clapotine", "J'ai une chanson dans la tête depuis ce matin. Elle a mis ses pantoufles. Je crois qu'elle reste.", ["Chante-la-moi !", "La la la… non, par écrit, ça ne rend rien. Viens à la salle des fêtes !", 3], ["Moi aussi, j'en ai une", "Échange ! La mienne contre la tienne ! Trop tard, j'ai déjà la tienne.", 2])
m("clapotine", "Est-ce qu'on peut applaudir la pluie ? Parce que je viens de le faire.", ["Bien sûr", "Alors elle a eu un rappel ! Elle est revenue !", 2], ["Tu es trempée, non ?", "Je suis une grenouille. Je suis très à l'aise dans cette situation.", 2])
m("samare", "120 SAUTS CE MATIN !! Et toi ??", ["Zéro", "C'est un excellent début ! Zéro, c'est la case départ ! ALLEZ !", 2], ["121", "QUOI. Je sors. Ne bouge pas. Je reviens à 122.", 3])
m("samare", "Le secret d'un bon champion ? Le goûter !", ["Je note", "Note en gros ! Et souligne « goûter » !", 2], ["Et l'entraînement ?", "C'est ce qu'on fait en allant chercher le goûter !", 2])
m("caramel", "BONJOUR !! C'EST MOI !! CARAMEL !! TU ES LÀ ??", ["OUI !!", "IL EST LÀ !! OU ELLE !! JE SUIS TELLEMENT CONTENT !!", 3], ["Je suis toujours là", "C'EST LA MEILLEURE NOUVELLE DE LA JOURNÉE !! ET IL EST TÔT !!", 3])
m("praline", "J'ai reclassé mes cailloux par ordre de gentillesse. Le tien est troisième.", ["Troisième ?", "Les deux premiers sont ronds. Il faut être juste.", 2], ["C'est un honneur", "C'en est un. Il pourrait finir deuxième, s'il s'applique.", 2])
m("nimbus", "mmh… j'ai rêvé que je t'écrivais. … Ah. Non. C'est maintenant.", ["Rendors-toi", "mmerci… bonne nuit… il est quelle heure… non, ne me dis pas…", 2], ["Tu rêvais de quoi ?", "De moutons. J'étais dedans. C'était très… zzz", 2])
m("sorbier", "Un message est une feuille que l'on n'a pas besoin de ramasser.", ["C'est beau", "C'est court. Souvent, c'est la même chose.", 2], ["Tu écris encore ?", "Toujours. Ce soir, la mare. Elle pose très bien.", 2])
m("colvert", "Tes voisins font du bruit. Trop. Et moi, personne ne m'invite. Enfin, je dis ça.", ["Viens goûter chez moi !", "Pff. Bon. Puisque tu insistes. J'apporte des biscuits. Ne le répète pas.", 3], ["Tu râles encore ?", "Je ne râle pas. J'informe. Avec énergie.", 2])
m("eucalypte", "Rien à signaler. C'est merveilleux.", ["Rien du tout ?", "Une feuille est tombée. J'ai regardé. C'était bien.", 2], ["Profite", "Je profite. Doucement. Il ne faut pas brusquer un bon moment.", 2])
m("truffe", "J'ai acheté un vase. Il est trop beau. Je l'ai caché pour ne pas être jalouse.", ["Montre-le-moi !", "Toi, oui. Toi, tu as l'œil. Et des mains propres, j'espère.", 2], ["Tu es unique, Truffe", "Évidemment. Mais dis-le encore, je n'avais pas mes lunettes.", 3])
m("sirius", "Ne regarde pas derrière toi. … Non, je plaisante. Il n'y a que moi, et je suis loin.", ["J'ai regardé !", "Tout le monde regarde. C'est comme ça que je me fais des amis.", 2], ["Tu m'as fait rire", "C'était le but. Garde-le pour toi : j'ai une réputation.", 3])
m("biscotte", "Mon petit, as-tu mis quelque chose sur ton dos ? Il y a un courant d'air dans le ciel.", ["Oui, maman Biscotte", "Oh ! Ça y est, je pleure dans la confiture.", 3], ["Je n'ai pas froid", "On n'a jamais froid. Et puis on éternue. J'arrive avec une couverture.", 2])
m("ventose", "Message rapide. Tout va bien. Toi ? Parfait. Au revoir. C'était une bonne conversation.", ["Tu vas trop vite !", "On me le dit. Je n'entends que le début.", 2], ["Moi ça va", "J'avais déjà répondu ! On gagne un temps fou, tous les deux.", 2])
# n'importe qui
m("*", "Coucou ! Je pensais à toi. C'est tout. C'est déjà pas mal, non ?", ["Moi aussi !", "Alors on est synchronisés. Je le savais.", 3], ["C'est gentil", "Ça fait du bien de l'écrire. J'aurais dû commencer plus tôt.", 2])
m("*", "Quelqu'un a laissé un parapluie devant chez moi. Il ne pleut pas. Je me sens observé par le temps.", ["C'est un signe", "De pluie ? De mystère ? D'oubli ? Je vais dormir avec, au cas où.", 2], ["Garde-le bien ouvert", "Dedans ? Ça porte malheur ! … Dehors, alors. Il aura un beau parapluie, le jardin.", 2])
m("*", "Si tu étais un biscuit, tu serais lequel ?", ["Une madeleine", "Tendre, avec un souvenir dedans. Oui. Ça te va très bien.", 2], ["Un sablé", "Solide dehors, fragile dedans. Je ferai attention à toi.", 2], ["Je suis pas un biscuit", "C'est exactement ce que dirait un biscuit.", 2])
m("*", "On m'a dit que tu avais fait une bêtise. Je n'ai pas demandé laquelle. Je suis de ton côté.", ["C'était pas moi !", "Je te crois. Et si c'était toi, je te crois aussi.", 3], ["Laquelle ?", "Ah, donc il y en a plusieurs. Je m'assois. Raconte.", 2])
m("*", "Je viens de voir un nuage qui te ressemblait. En plus rond.", ["Hé !", "C'était un très joli nuage ! Il souriait !", 2], ["Il allait où ?", "Vers la mer. Comme toi, quand tu réfléchis.", 2])
m("*", "Urgent ! Comment on fait une omelette ?", ["Deux œufs et un champignon", "Et on casse les œufs avant ? … D'accord. Je recommence.", 2], ["Demande à Honoré", "Il pleure quand on fait mal cuire un œuf. Je préfère te demander à toi.", 2])
m("*", "J'ai compté mes pas jusqu'à la plage : sept cent douze. Enfin, sept cent onze. J'ai trébuché.", ["Ça compte quand même", "Tu crois ? Alors sept cent douze ! Je préférais.", 2], ["Fais attention à toi", "Promis. Je regarde mes pieds. Et maintenant, je rentre dans les arbres.", 2])
m("*", "Tu veux bien me prendre en photo, un jour ? Je m'entraîne à sourire. Ça me fait mal aux joues.", ["Avec plaisir", "Je mets ma plus belle tête. Je n'en ai qu'une, ça tombe bien.", 3], ["Ne force pas", "Tu as raison. Mon sourire normal est très bien. Je crois.", 2])
m("*", "Il paraît qu'il y a des petits papiers cachés un peu partout, avec un code dessus. Tu en as trouvé, toi ?", ["Pas encore", "Cherche dans les coins où personne ne va. C'est là que j'aurais caché le mien.", 2], ["Bien sûr !", "J'en étais sûr. Ne me dis pas où ! … Bon, dis-le-moi un petit peu.", 2])
m("*", "La lumière était belle, ce soir. J'ai regardé pour deux.", ["Merci", "Avec plaisir. Demain, c'est ton tour.", 3], ["Je l'ai vue aussi", "Alors on l'a vue ensemble. De loin, mais ensemble.", 3], heure=[18, 24])
m("*", "Il pleut. J'ai mis un bol sous la fuite. Ça fait une petite musique. Je crois que je ne réparerai pas.", ["Une chanson gratuite", "Exactement ! Et elle change selon le bol.", 2], ["Je peux t'aider ?", "Tu es quelqu'un de bien. Viens, plutôt, on écoutera à deux.", 3], meteo=["pluie", "orage"])
m("*", "IL NEIGE. Je répète : IL NEIGE. Ceci n'est pas un exercice.", ["J'ARRIVE", "PRENDS UNE CAROTTE ! C'EST POUR LE NEZ !", 3], ["Je reste au chaud", "Je comprends. Je ferai un bonhomme à ta place. Il aura ton manteau.", 2], meteo=["neige"])
m("*", "J'ai fait un gâteau. Il est tombé. Je l'ai retourné. C'est maintenant un gâteau renversé. De rien.", ["Tu es un génie", "Je sais. Mais je n'ose le dire qu'aux gâteaux.", 2], ["Il en reste ?", "Une part. La moins poussiéreuse. Elle est pour toi.", 3])
m("*", "J'ai voulu t'écrire quelque chose de drôle, et j'ai oublié. C'était vraiment drôle, je crois.", ["Je ris quand même", "Merci. C'est exactement la réaction que j'espérais.", 2], ["Ça te reviendra", "Oui. À trois heures du matin. Je te réveillerai.", 2])
m("*", "Dis, tu crois que les étoiles nous trouvent petits ?", ["Minuscules", "Alors on doit être très mignons, vus d'en haut.", 2], ["Elles nous trouvent beaux", "Ça me plaît. Je vais dormir là-dessus.", 3], heure=[20, 5])
m("*", "Je t'ai gardé une place sur le banc. Au soleil. Il commence à me demander quand tu arrives.", ["J'arrive !", "Il est content. Moi aussi. Le banc aussi.", 3], ["Garde-la encore un peu", "Je ne bouge pas. Je suis très fort à ce jeu.", 2], heure=[8, 18])
m("*", "Petite annonce : échange chaussette gauche contre chaussette gauche. Oui, j'ai deux droites.", ["J'ai une gauche !", "MARCHÉ CONCLU. On ne pose pas de questions sur l'odeur.", 2], ["Il n'y a pas de gauche ni de droite", "… Tu viens de changer ma vie.", 2])
m("*", "J'ai appris un mot nouveau : « bruine ». C'est de la pluie qui n'ose pas.", ["Joli mot", "N'est-ce pas ? Je vais le placer partout. Bruine.", 2], ["Moi : « ripopée »", "Ça existe ?! Je vérifie. … ÇA EXISTE.", 2])
m("*", "Tu te souviens de ton premier jour ici ? Moi, oui. Tu marchais dans le mauvais sens.", ["C'était pour visiter", "C'est ce que j'ai dit à tout le monde. On t'a trouvé très organisé.", 2], ["Et maintenant ?", "Maintenant, c'est nous qui te suivons.", 3])

BLAGUES = [
    ["Que dit une vague qui rencontre une autre vague ?", "Rien. Elle fait signe."], ["Pourquoi le poisson rouge ne sort jamais ?", "Il a déjà fait le tour."], ["Qu'est-ce qu'un nuage pressé ?", "Un nuage qui est en retard pour pleuvoir."],
    ["Pourquoi la carotte ne joue jamais à cache-cache ?", "On voit toujours ses cheveux."], ["Que fait un escargot sur le dos d'une tortue ?", "« Youhouuu ! »"], ["Quel est le comble du jardinier ?", "Raconter des salades."],
    ["Pourquoi l'arbre n'est jamais perdu ?", "Il a ses racines."], ["Qu'est-ce qui est jaune et qui attend ?", "Un citron patient."], ["Que dit un oignon quand il se cogne ?", "« Aïl ! »"],
    ["Pourquoi les mouettes volent-elles au-dessus de la mer ?", "Au-dessus de la baie, ce seraient des bagels. Je ne l'ai jamais comprise, celle-là."], ["Quel est le sport préféré des moutons ?", "La laine-gym. Pardon."], ["Comment appelle-t-on un chien qui fait de la magie ?", "Un labracadabrador."],
    ["Que fait une fraise sur un cheval ?", "« Tagada, tagada ! »"], ["Pourquoi le livre de maths est triste ?", "Il a trop de problèmes."], ["Qu'est-ce qui monte et qui descend sans bouger ?", "L'escalier."], ["Que dit le zéro au huit ?", "« Jolie, ta ceinture ! »"],
]
# ou l'on est, selon l'endroit ; ce que l'on dit quand on est reveille
APPELS = dict(
    allo=["Allô ? … Oh, c'est toi !", "Allô allô ! Attends, je me recoiffe. … Voilà. On ne me voit pas ? Dommage.", "Tiens, je parlais justement de toi. À moi-même.", "Allô ? Parle plus fort, il y a un oiseau à côté."],
    dort=["Zzz… allô ?… zzz… laissez un message après le ronflement…", "Le téléphone sonne dans le vide. À cette heure-ci, tout le monde dort."],
    dehors=["Je suis dehors. L'air sent bon. Tu devrais venir le respirer, il y en a pour deux.", "Je me promène. Je n'ai pas de but. C'est le but.", "Là, tout de suite ? Je regarde une coccinelle. Elle a plus de rendez-vous que moi."],
    dedans=["Je suis chez moi. J'ai rangé. Enfin, j'ai poussé.", "À l'intérieur, au chaud, avec une tasse. Elle est vide, mais elle fait compagnie."], boutique=["Je suis à mon comptoir. Passe donc, je t'ai mis quelque chose de côté. Je ne sais plus quoi.", "Je travaille ! Enfin, j'attends. C'est la partie la plus difficile du métier."],
    viens=["J'arrive ! Ne bouge pas, je vais te trouver.", "Vraiment ? J'accours ! Enfin, je marche vite.", "Oh oui ! Je prends mes chaussures. Et j'arrive."], viens_non=["J'adorerais, mais je tiens la boutique. Passe me voir, toi !", "Je ne peux pas laisser le comptoir tout seul. Il fait des bêtises."],
    viens_loin=["D'ici ? Il me faudrait un bateau, et une bonne excuse. Viens plutôt, toi !"], bonjour=["Bien ! Et mieux depuis dix secondes.", "Un peu fatigué, mais de bonne humeur. Un mélange très agréable.", "Très bien. J'ai trouvé un caillou plat. Il y a des jours comme ça."],
    fin=["À bientôt ! C'était bien, de t'entendre.", "Je raccroche. Non, toi d'abord. … Bon. Ensemble.", "Au revoir ! Je garde le téléphone contre mon oreille encore un peu."],
)
# les petits papiers caches : ou, ce que dit l'indice, le code, le cadeau [piecettes, objet, combien]
PAPIERS = [
    ["ile", "Sur ton île, tout près de la vieille pierre, en haut de la falaise du nord.", "AUBE-77", [600, "poussiere_etoile", 3]],
    ["palmes", "Sur l'île aux Palmes, loin du ponton, là où personne ne va.", "COCO-12", [800, "perle_reve", 1]],
    ["givre", "Sur l'île de Givre, dans un coin où la neige reste intacte.", "FLOCON-6", [800, "cristal", 3]],
    ["feuilles", "Sur l'île des Mille Feuilles. Compte bien : c'est la mille et unième.", "FEUILLE-1001", [800, "or", 1]],
    ["ville", "À Belle-Étoile, derrière la Grande Roue, dans les jardins.", "ROUE-41", [1500, "perle_reve", 2]],
    ["nuages", "Au Monde des Nuages, sur l'îlot le plus discret.", "COTON-18", [2000, "plume_aurore", 5]],
    ["volcan", "Sur l'île du Volcan, au bout du monde, loin du feu.", "BRAISE-300", [2000, "opale_feu", 2]],
    ["froid", "Sur l'île du Grand Froid, là où même Grésil ne va plus.", "MARCEL-40", [2500, "perle_givre", 2]],
    ["enigmes", "Sur l'îlot de Maître Rébus. Il jure qu'il n'y est pour rien.", "REBUS-3", [1500, "perle_noire", 1]],
    ["abysses", "Tout au fond de la mer, devant une très grande porte.", "POULPE-8", [2500, "encre_etoile", 4]],
]
P = [dict(ou=a, indice=b, mot=c, songes=g[0], objet=g[1], n=g[2]) for a, b, c, g in PAPIERS]
json.dump(dict(textos=T, blagues=BLAGUES, appels=APPELS, papiers=P), open(os.path.join(D, "telephone.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(T), "messages,", len(BLAGUES), "blagues,", len(P), "papiers")
