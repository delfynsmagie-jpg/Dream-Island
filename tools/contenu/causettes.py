"""Conversations des villageois entre eux : petites scènes à deux voix, choisies selon ce qui se passe vraiment sur l'île.
Sortie : data/causettes.json.  python3 tools/contenu/causettes.py

Une scène : [sujet, condition, suite, [répliques]].  Réplique : « voix|texte|visage » (voix 0 : celui qui commence, 1 : l'autre).
{a} {b} prénoms, {j} le joueur, {x} la chose dont on parle, {o} un autre habitant, {l} un lieu.
Suite : ce qu'ils font ensuite, pour de vrai (« chez », « cafe », « balade », « peche », « danse », « promenade », « pique_nique », « etoiles »), ou « ».
"""
import json
import os

S = []


def s(sujet, cond, suite, *rep):
    S.append({"sujet": sujet, "si": cond, "suite": suite, "dit": [r.split("|") for r in rep]})


# --- se saluer
s("bonjour", "matin", "", "0|Déjà debout, {b} ?|content", "1|Le soleil a frappé à ma fenêtre. Je lui ai ouvert.|rieur", "0|Il est passé chez moi aussi. Sans s'essuyer les pieds.|content")
s("bonjour", "matin", "cafe", "0|Tu as pris ton petit-déjeuner ?|content", "1|J'ai mangé une idée. Elle était petite.|pensif", "0|Viens, on va arranger ça au café.|rieur", "1|Je te suis !|content")
s("bonjour", "soir", "", "0|Belle soirée, {b}.|content", "1|Écoute… même les vagues parlent plus bas.|reveur", "0|Alors chut.|content", "1|Chut.|rieur")
s("bonjour", "nuit", "etoiles", "0|Tu ne dors pas ?|surpris", "1|J'attends une étoile filante. Elle est en retard.|reveur", "0|On l'attend à deux ? Ça va plus vite.|content")
s("bonjour", "", "", "0|Tiens, {b} ! Quoi de neuf ?|content", "1|Rien. Et c'est très bien, rien.|content", "0|Garde-m'en un peu.|rieur")
s("bonjour", "copains", "", "0|{b} ! J'allais justement penser à toi.|rieur", "1|Tu allais ? Et maintenant ?|surpris", "0|Maintenant c'est fait. Merci.|content")
s("bonjour", "inconnus", "", "0|On ne s'est jamais vraiment parlé, je crois.|gene", "1|C'est vrai. Commençons par le début : bonjour.|content", "0|Bonjour ! C'était un bon début.|rieur")
# --- le temps
s("temps", "pluie", "", "0|Il pleut.|pensif", "1|Le ciel arrose. Il a pris exemple sur Brume.|rieur", "0|J'aurais dû prendre un chapeau.|content", "1|Tous les toits d'ici en ont un. Mets-toi dessous.|content")
s("temps", "pluie", "chez1", "0|J'ai de l'eau jusqu'aux idées !|surpris", "1|Viens te sécher chez moi. J'ai du thé et deux tasses.|content", "0|Deux tasses, comme par hasard…|rieur")
s("temps", "neige", "", "0|Regarde, le ciel s'émiette !|surpris", "1|C'est de la neige, {a}.|rieur", "0|C'est ce que j'ai dit.|content")
s("temps", "orage", "chez", "0|Tu as entendu ? Le tonnerre a dit ton nom.|surpris", "1|On rentre ? Tout de suite ?|gene", "0|Tout de suite.|content")
s("temps", "vent", "", "0|Ce vent veut me voler mes pensées.|surpris", "1|Accroche-les à un arbre, elles sécheront.|content")
s("temps", "soleil", "pique_nique", "0|Quel soleil ! Ce serait dommage de le laisser seul.|content", "1|J'ai du pain et de l'herbe. Enfin, l'herbe est à tout le monde.|rieur", "0|Pique-nique ?|content", "1|Pique-nique !|rieur")
s("temps", "ete", "peche", "0|Il fait chaud à faire fondre un caillou.|gene", "1|Au bord de l'eau, il y a toujours un peu d'air.|content", "0|Je prends les cannes. Toi, la patience.|rieur")
s("temps", "automne", "promenade", "0|Les arbres changent de chapeau.|reveur", "1|Orange, cette année. Très chic.|content", "0|On va les féliciter ?|rieur")
s("temps", "hiver", "chez1", "0|J'ai froid aux oreilles.|gene", "1|J'ai un poêle qui s'ennuie. Tu viens ?|content", "0|J'arrive avant toi.|rieur")
s("temps", "printemps", "promenade", "0|Tu sens ? Ça sent le vert.|reveur", "1|Le vert, c'est ma saison préférée.|content", "0|Alors marchons dedans.|content")
# --- le joueur
s("joueur", "poisson", "peche", "0|{j} a pêché : {x} !|surpris", "1|Encore ? Il va falloir laisser des poissons à la mer.|rieur", "0|On va vérifier s'il en reste ?|content", "1|Je prends ma canne.|content")
s("joueur", "poisson", "", "0|Il paraît que {j} a sorti de l'eau : {x}.|content", "1|Et Quasar, il a pleuré de joie ?|rieur", "0|Deux fois.|content")
s("joueur", "insecte", "", "0|J'ai vu {j} courir avec un filet.|rieur", "1|Pour attraper quoi ?|surpris", "0|{x}. L'autre courait plus vite, au début.|rieur")
s("joueur", "fossile", "", "0|{j} a déterré : {x}. Tu te rends compte ?|surpris", "1|Il dormait là depuis mille ans, et on marchait dessus.|pensif", "0|J'espère qu'on ne ronflait pas.|gene")
s("joueur", "bati", "", "0|Tu as vu ? {x}, c'est ouvert !|surpris", "1|{j} n'arrête pas. L'île a encore grandi d'une porte.|content", "0|Et d'un paillasson.|rieur")
s("joueur", "maison", "", "0|{j} a agrandi sa maison.|content", "1|Bientôt il faudra une carte pour trouver la cuisine.|rieur", "0|J'en veux bien une copie.|content")
s("joueur", "potager", "", "0|Le potager de {j} pousse à vue d'œil.|content", "1|{x}, surtout. J'ai regardé. De loin. De très près, en fait.|gene", "0|Tu as goûté ?|surpris", "1|…Non.|gene")
s("joueur", "decor", "", "0|C'est joli, tout ce que {j} a posé par ici.|content", "1|J'aime surtout : {x}.|reveur", "0|Moi aussi. On a bon goût, tous les deux.|rieur")
s("joueur", "roule", "balade", "0|{j} vient de filer en roulant. J'ai senti le vent.|surpris", "1|Moi aussi, j'ai des roues, tu sais.|content", "0|On fait un tour ?|rieur", "1|Le dernier au ponton range tout !|rieur")
s("joueur", "nage", "", "0|{j} nage maintenant ! En combinaison !|surpris", "1|Les poissons doivent être très impressionnés.|rieur", "0|Ou très inquiets.|gene")
s("joueur", "tenue", "", "0|Tu as vu la tenue de {j} aujourd'hui ?|content", "1|{x} ? Ça lui va très bien.|reveur", "0|Je devrais changer de foulard.|pensif", "1|Garde-le. Il te ressemble.|content")
s("joueur", "proche", "", "0|{j} est vraiment quelqu'un de bien.|content", "1|Hier encore, un sourire. Gratuit.|reveur", "0|Il faudrait lui rendre.|content", "1|Je m'entraîne.|rieur")
s("joueur", "ici", "", "0|Chut, {j} nous écoute.|gene", "1|Alors disons du bien.|content", "0|C'est ce qu'on faisait !|rieur")
# --- les autres
s("autre", "", "", "0|Tu as croisé {o} aujourd'hui ?|content", "1|Oui ! En ce moment, {o} {x}.|rieur", "0|Le jour où ça change, je m'inquiète.|content")
s("autre", "", "promenade", "0|Je me demande ce que fait {o}.|pensif", "1|Il n'y a qu'un moyen de le savoir : aller se promener par là, par hasard.|rieur", "0|Par hasard, bien sûr.|content")
s("autre", "ami_commun", "", "0|{o} m'a parlé de toi.|content", "1|En bien ?|surpris", "0|En très bien. Avec les mains.|rieur", "1|Ah, alors c'est sérieux.|content")
# --- inviter
s("inviter", "copains", "chez", "0|Tu passes à la maison ? J'ai rangé.|content", "1|Vraiment rangé ?|surpris", "0|J'ai poussé.|gene", "1|J'arrive.|rieur")
s("inviter", "copains", "chez", "0|Viens voir chez moi, j'ai déplacé une chaise.|content", "1|Une chaise ? Il faut que je voie ça.|rieur", "0|Elle regarde vers la fenêtre maintenant.|reveur")
s("inviter", "", "cafe", "0|Un café chez Honoré ?|content", "1|S'il reste de la tarte, je cours.|rieur", "0|Alors cours. Il en restait une part.|surpris")
s("inviter", "", "danse", "0|J'ai une musique dans la tête depuis ce matin.|reveur", "1|Laquelle ?|surpris", "0|Celle-ci. Écoute avec les pieds.|rieur", "1|Oh ! Mes pieds la connaissent !|rieur")
s("inviter", "sec", "balade", "0|J'ai graissé mes roues.|content", "1|Ça s'entend : ça ne s'entend plus.|pensif", "0|On fait le tour de l'île ?|rieur", "1|Doucement dans les virages !|gene")
s("inviter", "sec", "peche", "0|Les poissons sont bavards aujourd'hui.|content", "1|Et qu'est-ce qu'ils disent ?|surpris", "0|Rien. Mais avec conviction. Tu viens ?|rieur")
s("inviter", "nuit", "etoiles", "0|Il y a une étoile de plus, ce soir.|reveur", "1|Tu les comptes ?|surpris", "0|Je fais l'appel. Viens m'aider.|content")
s("inviter", "sec", "promenade", "0|Tu vas quelque part ?|content", "1|Nulle part. C'est juste après le grand arbre.|reveur", "0|Je t'accompagne, j'adore cet endroit.|rieur")
# --- souvenirs partagés
s("souvenir", "chez", "", "0|C'était bien, l'autre jour, chez toi.|reveur", "1|Tu as oublié ton rire, il traînait sur le canapé.|rieur", "0|Garde-le, j'en ai d'autres.|content")
s("souvenir", "balade", "", "0|Je repense à notre tour en roulant.|reveur", "1|Le virage du ponton…|surpris", "0|On n'en parle pas.|gene", "1|On n'en parle pas.|rieur")
s("souvenir", "peche", "", "0|Tu te souviens du poisson qu'on a failli avoir ?|reveur", "1|Il était grand comme ça.|surpris", "0|Hier il était plus petit.|pensif", "1|Il grandit dans mon souvenir. C'est la saison.|rieur")
s("souvenir", "cafe", "", "0|La tarte d'Honoré, l'autre fois…|reveur", "1|Ne m'en parle pas, j'en ai rêvé.|reveur", "0|Moi, j'ai rêvé que tu avais mangé la mienne.|surpris", "1|Ce n'était pas un rêve.|gene")
s("souvenir", "danse", "", "0|J'ai encore la musique de l'autre jour dans les jambes.|content", "1|Moi, c'est ton pied. Dans les miennes.|gene", "0|Pardon !|gene", "1|C'était en rythme.|rieur")
# --- pour rire, ou pas d'accord
s("blague", "", "", "0|Tu connais l'histoire du nuage qui voulait être un mouton ?|content", "1|Non ?|surpris", "0|Il s'est fait tondre.|rieur", "1|…|pensif", "1|Ha !|rieur")
s("blague", "", "", "0|Qu'est-ce qui est jaune et qui attend ?|content", "1|Je ne sais pas.|pensif", "0|Moi, quand j'ai mon ciré.|rieur")
s("blague", "", "", "0|J'ai demandé l'heure à un crabe.|content", "1|Et alors ?|surpris", "0|Il m'a répondu à côté.|rieur")
s("dispute", "", "", "0|La mer est bleue.|content", "1|Verte.|pensif", "0|Bleue !|fache", "1|Verte !|fache", "0|…Turquoise ?|gene", "1|Turquoise. Amis ?|rieur", "0|Amis.|rieur")
s("dispute", "", "", "0|C'est toi qui as mangé ma dernière pomme ?|fache", "1|Elle avait l'air si seule…|gene", "0|{b} !|surpris", "1|Je t'en rapporte trois. Et un pardon.|triste", "0|Garde le pardon. Les pommes, je veux bien.|rieur")
# --- manies : ce que chacun aime par-dessus tout
s("manie", "peche", "peche", "0|Tu sais ce que j'aime dans la pêche ?|content", "1|Les poissons ?|pensif", "0|L'attente. Les poissons, c'est en plus.|reveur", "1|Montre-moi comment on attend.|content")
s("manie", "fleurs", "promenade", "0|Les fleurs du sentier m'ont demandé de tes nouvelles.|reveur", "1|Et tu leur as dit quoi ?|surpris", "0|Que tu passerais les voir.|content")
s("manie", "lire", "", "0|J'ai lu un livre sans images.|pensif", "1|Même pas une petite ?|surpris", "0|Si, dans ma tête. Des grandes.|reveur")
s("manie", "sport", "balade", "0|Encore douze tours et je m'échauffe !|rieur", "1|Tu ne te reposes jamais ?|surpris", "0|Si, entre deux pas.|content")
s("manie", "observer", "etoiles", "0|J'ai noté tout ce que j'ai vu ce matin.|content", "1|Et tu as vu quoi ?|surpris", "0|Que je n'avais plus de papier.|gene")
s("manie", "danse", "danse", "0|Un, deux, trois… Tes épaules dansent déjà.|rieur", "1|Elles font ça toutes seules.|gene", "0|Laissons-les faire !|rieur")

## ce qu'il dit tout haut quand il regarde le joueur
V = {
    "peche": ["Chut… il arrive !", "Ferre ! Maintenant ! Enfin, quand tu veux.", "Je retiens mon souffle avec toi."],
    "potager": ["Tes légumes ont bonne mine.", "Même les vers de terre applaudissent.", "Tu leur parles ? Moi, je leur chante."],
    "bati": ["Ça avance !", "Un peu plus à gauche. Non, à droite. Non, c'est parfait.", "J'adore quand l'île change."],
    "nage": ["Elle est bonne ?", "Tu as vu un poisson ? Dis-lui bonjour."],
    "roule": ["Quelle allure !", "Attention au virage !"],
    "rien": ["Belle journée pour ne rien faire à deux.", "Je passais par là. Exprès.", "Tu marches vite, {j}. Tu as rendez-vous avec le vent ?"],
}
## ce qu'il raconte de sa journée au joueur, selon ce qu'il a vraiment fait
J = {
    "chez": "J'ai rendu visite à {o}. On a parlé de tout, surtout de rien.", "cafe": "J'ai pris quelque chose de chaud au café avec {o}.", "balade": "J'ai fait un tour en roulant avec {o}. J'ai encore du vent dans les oreilles.",
    "balade_seul": "J'ai fait le tour de l'île en roulant. Le paysage va plus vite, comme ça.", "peche": "On a pêché côte à côte, {o} et moi. Résultat : une belle conversation.", "danse": "J'ai dansé avec {o}. Mes pieds t'en parleraient mieux que moi.",
    "promenade": "On a marché ensemble, {o} et moi. Nulle part, et c'était loin.", "pique_nique": "Pique-nique avec {o} ! Il reste des miettes et un souvenir.", "etoiles": "J'ai compté les étoiles avec {o}. On n'est pas d'accord sur le total.",
    "courses": "J'ai fait des courses. J'ai rapporté : {x}.", "aide": "J'ai arrosé quelques plants de ton potager. Ils avaient soif, et moi du temps.", "causette": "J'ai bavardé avec {o}. Il paraît que… non, rien.",
    "dispute": "{o} et moi, on n'était pas d'accord. Ça a duré trois minutes. On est amis de nouveau.", "regarde": "Je t'ai regardé faire, tout à l'heure. J'apprends beaucoup en ne faisant rien.",
}
json.dump({"scenes": S, "regarde": V, "journal": J}, open(os.path.join(os.path.dirname(__file__), "../../data/causettes.json"), "w"), ensure_ascii=False, indent=1)
print(len(S), "scènes,", sum(len(x["dit"]) for x in S), "répliques")
