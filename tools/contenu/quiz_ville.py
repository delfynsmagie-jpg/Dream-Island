#!/usr/bin/env python3
"""Les questions du grand quiz de Belle-Etoile.        python3 tools/contenu/quiz_ville.py  -> data/quiz_ville.json

Chaque ligne : question | bonne reponse | trois mauvaises | difficulte (0 facile, 1 normal, 2 difficile).
Une seule reponse juste, sans piege de langue : les memes questions se jouent en francais, en anglais et en espagnol."""
import json
import os

Q = """
Combien de pattes a une araignée ?|Huit|Six|Dix|Quatre|0
Quel animal nous donne la laine ?|Le mouton|La poule|La grenouille|Le lézard|0
Quel est le petit de la vache ?|Le veau|Le poulain|L'agneau|Le chaton|0
Quel est le petit de la jument ?|Le poulain|Le veau|Le porcelet|Le faon|0
Quel insecte fabrique le miel ?|L'abeille|La fourmi|La coccinelle|La libellule|0
Quel oiseau ne vole pas, mais nage très bien ?|Le manchot|L'hirondelle|Le pigeon|La chouette|0
Quel est le plus grand animal du monde ?|La baleine bleue|L'éléphant|La girafe|Le requin blanc|0
Quel animal porte sa maison sur son dos ?|L'escargot|Le lapin|La souris|Le hérisson|0
Quel est l'animal le plus rapide sur la terre ferme ?|Le guépard|Le lion|Le lièvre|Le loup|0
Que mange surtout le panda géant ?|Du bambou|Du poisson|Du miel|Des noisettes|0
Quel animal dort la tête en bas ?|La chauve-souris|Le hibou|Le chat|La tortue|0
Combien de pattes a un insecte ?|Six|Huit|Quatre|Douze|0
Que devient la chenille en grandissant ?|Un papillon|Un escargot|Une araignée|Un oiseau|0
Que devient le têtard en grandissant ?|Une grenouille|Un poisson|Un serpent|Un canard|0
Combien de bras a une pieuvre ?|Huit|Six|Dix|Douze|0
Quel animal a une très longue trompe ?|L'éléphant|Le rhinocéros|Le chameau|L'ours|0
Comment s'appelle la maison des abeilles ?|La ruche|La niche|Le terrier|Le poulailler|0
Quel animal est le plus haut ?|La girafe|L'éléphant|Le cheval|L'autruche|0
Quelle saison vient juste après l'hiver ?|Le printemps|L'été|L'automne|La rentrée|0
En quelle saison les feuilles des arbres tombent-elles ?|En automne|Au printemps|En été|Tous les matins|0
Que peut-on voir quand il pleut et qu'il fait soleil ?|Un arc-en-ciel|Une éclipse|Une aurore|Une étoile filante|0
On mélange du bleu et du jaune. Quelle couleur obtient-on ?|Du vert|Du rouge|Du rose|Du noir|0
On mélange du rouge et du jaune. Quelle couleur obtient-on ?|De l'orange|Du vert|Du bleu|Du gris|0
On mélange du rouge et du bleu. Quelle couleur obtient-on ?|Du violet|Du vert|Du jaune|Du blanc|0
Que sort-il d'un volcan en éruption ?|De la lave|De la neige|Du sable|Du sirop|0
Quel dinosaure avait trois cornes ?|Le tricératops|Le tyrannosaure|Le diplodocus|Le vélociraptor|0
Quelle est la capitale de la France ?|Paris|Lyon|Marseille|Bruxelles|0
Dans quel pays trouve-t-on des kangourous sauvages ?|En Australie|En Italie|Au Japon|Au Canada|0
De quel pays vient la pizza ?|D'Italie|De Chine|Du Mexique|De Norvège|0
Dans quel pays se trouvent les pyramides de Gizeh ?|En Égypte|En Italie|En Inde|Au Brésil|0
Combien de côtés a un triangle ?|Trois|Quatre|Cinq|Six|0
Combien de jours y a-t-il dans une semaine ?|Sept|Cinq|Huit|Dix|0
Combien de mois y a-t-il dans une année ?|Douze|Dix|Onze|Treize|0
Combien de minutes y a-t-il dans une heure ?|60|100|30|24|0
Combien font 12 + 15 ?|27|25|29|37|0
Combien font 5 × 5 ?|25|20|10|55|0
Quelle est la moitié de 50 ?|25|20|15|100|0
Combien de faces a un dé à jouer ?|Six|Quatre|Huit|Douze|0
Quel instrument a des touches noires et des touches blanches ?|Le piano|Le violon|Le tambour|La trompette|0
Avec quoi joue-t-on au tennis ?|Une raquette|Une crosse|Un filet à papillons|Une canne|0
Avec quoi fait-on les frites ?|Des pommes de terre|Des carottes|Du fromage|Des pommes|0
Qu'est-ce qui est fait avec du lait ?|Le fromage|Le pain|Le miel|La confiture|0
Quel légume est orange et pousse sous la terre ?|La carotte|La tomate|La salade|Le concombre|0
Avec quoi fait-on le pain ?|De la farine|Du sable|Des glaçons|Du café|0
À vélo, que met-on sur sa tête pour se protéger ?|Un casque|Un bonnet|Une couronne|Une casquette|0
Que fait-on avant de traverser la rue ?|On regarde des deux côtés|On ferme les yeux|On court très vite|On chante|0
Un inconnu demande ton adresse sur internet. Que fais-tu ?|Je ne la donne pas|Je la donne vite|Je donne celle d'un ami|Je l'invite|0
De quelle couleur est le feu quand les voitures doivent s'arrêter ?|Rouge|Vert|Bleu|Violet|0
Comment s'appelle la monnaie de l'île ?|Les piécettes|Les coquillages|Les étoiles|Les billets|0
Comment s'appelle la grande ville où accoste le paquebot ?|Belle-Étoile|Petit-Port|Grand-Large|Bois-Joli|0
Qui tient la boutique de l'île ?|Grisou|Honoré|Aubin|Nérée|0
Qui t'accueille à la mairie ?|Aubin|Grisou|Pistache|Boréal|0
Quel véhicule se déplace sous l'eau ?|Le sous-marin|L'hélicoptère|Le tramway|La montgolfière|0
Comment s'appelle quelqu'un qui voyage dans l'espace ?|Un astronaute|Un pompier|Un marin|Un facteur|0
Quel animal construit des barrages dans les rivières ?|Le castor|Le renard|Le canard|La loutre|1
Quelle est la femelle du cerf ?|La biche|La laie|La brebis|La chèvre|1
Combien de bosses a un dromadaire ?|Une|Deux|Trois|Aucune|1
Quel est le plus grand oiseau du monde ?|L'autruche|L'aigle|Le cygne|Le paon|1
Un dauphin, qu'est-ce que c'est ?|Un mammifère|Un poisson|Un reptile|Un oiseau|1
Comment appelle-t-on un groupe de loups ?|Une meute|Un banc|Un troupeau|Un essaim|1
Comment appelle-t-on un groupe de poissons qui nagent ensemble ?|Un banc|Une meute|Un essaim|Une portée|1
Quel est le seul mammifère qui vole vraiment ?|La chauve-souris|L'écureuil|Le manchot|Le chat|1
Où vit l'ours polaire ?|En Arctique|En Antarctique|En Afrique|En Australie|1
Où vit le manchot empereur ?|En Antarctique|En Arctique|Au Groenland|En Écosse|1
Quelle est la plus grande planète du système solaire ?|Jupiter|La Terre|Vénus|Saturne|1
Quelle planète est la plus proche du Soleil ?|Mercure|Neptune|La Terre|Jupiter|1
Combien de planètes tournent autour du Soleil ?|Huit|Sept|Neuf|Douze|1
Pourquoi la Lune brille-t-elle ?|Le Soleil l'éclaire|Elle est en feu|Elle a des lampes|Elle est en or|1
Combien de temps met la Terre pour faire le tour du Soleil ?|Un an|Un jour|Un mois|Dix ans|1
Combien de temps met la Terre pour tourner sur elle-même ?|Un jour|Une heure|Un mois|Un an|1
Vers où pointe l'aiguille d'une boussole ?|Vers le nord|Vers la mer|Vers la Lune|Vers la maison|1
De quel gaz de l'air notre corps a-t-il besoin pour vivre ?|L'oxygène|L'hélium|Le néon|La vapeur|1
Comment s'appelle la pluie qui tombe en billes de glace ?|La grêle|Le brouillard|La rosée|Le givre|1
À quelle température l'eau gèle-t-elle ?|0 degré Celsius|10 degrés Celsius|50 degrés Celsius|100 degrés Celsius|1
Quel est l'os le plus long du corps humain ?|Celui de la cuisse|Celui du bras|Celui du nez|Celui du pied|1
Quel organe fait circuler le sang ?|Le cœur|Le foie|Les poumons|L'estomac|1
Qui étudie les fossiles et les dinosaures ?|Un paléontologue|Un dentiste|Un astronome|Un jardinier|1
Avec quoi regarde-t-on des choses minuscules ?|Un microscope|Un télescope|Des jumelles|Un périscope|1
Quelle est la pierre la plus dure ?|Le diamant|Le marbre|La craie|Le charbon|1
Quelle est la capitale de l'Italie ?|Rome|Venise|Milan|Athènes|1
Quelle est la capitale de l'Espagne ?|Madrid|Barcelone|Séville|Lisbonne|1
Quelle est la capitale du Japon ?|Tokyo|Kyoto|Pékin|Séoul|1
Quelle est la capitale de l'Allemagne ?|Berlin|Munich|Vienne|Hambourg|1
Quelle est la plus haute montagne du monde ?|L'Everest|Le mont Blanc|Le Kilimandjaro|Le Vésuve|1
Quel est le plus grand océan ?|L'océan Pacifique|L'océan Atlantique|L'océan Indien|L'océan Arctique|1
Dans quel pays se trouve la Grande Muraille ?|En Chine|En Égypte|En Grèce|Au Pérou|1
Quel fleuve traverse Paris ?|La Seine|La Loire|Le Rhône|Le Rhin|1
Quelle mer se trouve entre l'Europe et l'Afrique ?|La mer Méditerranée|La mer du Nord|La mer Rouge|La mer Baltique|1
Combien font 7 × 8 ?|56|54|48|64|1
Combien font 9 × 6 ?|54|56|45|63|1
Combien font 100 − 37 ?|63|73|67|53|1
Combien de côtés a un hexagone ?|Six|Cinq|Huit|Sept|1
Quel mois peut avoir 28 ou 29 jours ?|Février|Avril|Juin|Novembre|1
Combien d'heures y a-t-il dans deux jours ?|48|24|36|72|1
Quel nombre vient ensuite : 2, 4, 8, 16… ?|32|18|24|20|1
Combien de cordes a un violon ?|Quatre|Six|Cinq|Huit|1
Combien de cordes a une guitare classique ?|Six|Quatre|Huit|Douze|1
Combien de joueurs une équipe de football a-t-elle sur le terrain ?|Onze|Neuf|Dix|Quinze|1
Combien d'anneaux y a-t-il sur le drapeau olympique ?|Cinq|Quatre|Six|Sept|1
Aux échecs, quelle pièce avance en forme de L ?|Le cavalier|Le fou|La tour|La reine|1
De quoi le chocolat est-il fait ?|De fèves de cacao|De noisettes|De caramel|De réglisse|1
Pour un botaniste, qu'est-ce qu'une tomate ?|Un fruit|Une racine|Une feuille|Un champignon|1
Quel numéro d'urgence marche dans toute l'Union européenne ?|Le 112|Le 100|Le 999|Le 12|1
Combien de temps faut-il se brosser les dents ?|Deux minutes|Dix secondes|Une heure|Vingt minutes|1
À quelle heure arrive la lumière de minuit ?|À 22 heures|À 18 heures|À 3 heures|À midi|1
Combien d'habitants au plus peuvent s'installer sur ton île ?|Cinq|Deux|Dix|Vingt|1
Quel jour le Colosse prend-il le terrain du Stade ?|Le dimanche|Le lundi|Le mercredi|Le vendredi|1
Tous les combien l'île se regarnit-elle ?|Toutes les demi-heures|Tous les lundis|Toutes les minutes|Tous les mois|1
Comment appelle-t-on une année de 366 jours ?|Une année bissextile|Une année lumière|Une année double|Une grande année|1
Comment s'appelaient les dessins qui servaient d'écriture aux Égyptiens ?|Les hiéroglyphes|Les mosaïques|Les vitraux|Les tatouages|1
Combien de cœurs a une pieuvre ?|Trois|Un|Deux|Huit|2
De quelle couleur est le sang d'une pieuvre ?|Bleu|Vert|Jaune|Noir|2
Combien de temps une éléphante attend-elle son petit ?|Près de deux ans|Trois mois|Neuf mois|Cinq ans|2
Quel animal a des empreintes digitales presque comme les nôtres ?|Le koala|Le crocodile|Le pigeon|Le homard|2
Combien d'os a un adulte ?|206|106|306|406|2
Combien de dents a un adulte, dents de sagesse comprises ?|32|20|28|40|2
Quel métal est liquide à la maison, sans le chauffer ?|Le mercure|Le fer|L'argent|Le cuivre|2
Quelle roche peut flotter sur l'eau ?|La pierre ponce|Le granit|Le marbre|L'ardoise|2
Quelle planète est la plus éloignée du Soleil ?|Neptune|Uranus|Saturne|Mercure|2
Quelle planète tourne sur elle-même plus lentement qu'autour du Soleil ?|Vénus|Jupiter|Saturne|Neptune|2
Quelle est la capitale du Canada ?|Ottawa|Toronto|Montréal|Vancouver|2
Quelle est la capitale de l'Australie ?|Canberra|Sydney|Melbourne|Perth|2
Quelle est la capitale du Portugal ?|Lisbonne|Porto|Madrid|Rome|2
Quel est le plus petit pays du monde ?|Le Vatican|Monaco|Le Luxembourg|Malte|2
Quel est le plus grand pays du monde ?|La Russie|Le Canada|La Chine|Le Brésil|2
Dans quel pays se trouve le Machu Picchu ?|Au Pérou|Au Mexique|En Inde|En Turquie|2
Combien font 13 × 7 ?|91|81|97|87|2
Combien font 144 divisé par 12 ?|12|14|10|16|2
Quel nombre vient ensuite : 1, 1, 2, 3, 5, 8… ?|13|10|11|16|2
Combien de cases a un échiquier ?|64|36|49|100|2
Combien de côtés a un octogone ?|Huit|Six|Sept|Dix|2
Qui a peint la Joconde ?|Léonard de Vinci|Claude Monet|Vincent van Gogh|Pablo Picasso|2
Qui a marché le premier sur la Lune ?|Neil Armstrong|Youri Gagarine|Thomas Pesquet|Marie Curie|2
Qui a été le premier humain dans l'espace ?|Youri Gagarine|Neil Armstrong|Buzz Aldrin|Léonard de Vinci|2
En quelle année a-t-on marché sur la Lune pour la première fois ?|1969|1950|1984|2001|2
Quel savant a découvert que tout s'attire, comme la pomme et la Terre ?|Isaac Newton|Louis Pasteur|Gustave Eiffel|Mozart|2
Quelle est la chienne qui a fait le tour de la Terre dans l'espace ?|Laïka|Lassie|Belle|Rintintin|2
Combien d'encres suffisent pour imprimer un magazine en couleurs ?|Quatre|Deux|Vingt|Cent|2
Combien de zéros y a-t-il dans un million ?|Six|Cinq|Sept|Neuf|2
Qu'est-ce qui voyage le plus vite ?|La lumière|Le son|Une fusée|Un éclair au chocolat|2
Quelle partie de la plante fabrique sa nourriture avec la lumière ?|Les feuilles|Les racines|Les pétales|Les graines|2
Comment s'appelle le passage de l'eau en vapeur ?|L'évaporation|La fonte|Le gel|La digestion|2
Quel océan borde l'ouest de la France ?|L'océan Atlantique|L'océan Pacifique|L'océan Indien|L'océan Arctique|2
Combien de temps dure un match de football, sans la pause ?|90 minutes|60 minutes|45 minutes|120 minutes|2
Quel arbre donne des glands ?|Le chêne|Le sapin|Le pommier|Le saule|2
"""

ICI = os.path.dirname(os.path.abspath(__file__))
out, vues = [], set()
for l in Q.strip().splitlines():
    p = l.split("|"); assert len(p) == 6, l
    assert p[0] not in vues, l; vues.add(p[0]); assert len(set(p[1:5])) == 4, l; assert len(p[0]) <= 80 and max(map(len, p[1:5])) <= 26, (len(p[0]), l)
    out.append({"q": p[0], "r": p[1:5], "n": int(p[5])})
json.dump(out, open(os.path.join(ICI, "..", "..", "data", "quiz_ville.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out), "questions", [sum(o["n"] == k for o in out) for k in range(3)])
