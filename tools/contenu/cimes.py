"""Les deux habitants difficiles : Escarbille, au pied du volcan, et Gresil, au pied de la grande montagne. Leurs fiches, leurs paroles, leurs
histoires, leurs maisons, et les questions auxquelles il faut repondre pour les convaincre. Ecrit data/cimes.json.

python3 tools/contenu/cimes.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ciel as K  # noqa: E402
import villageois as V  # noqa: E402

for d in (K.B, K.I, K.F, K.P, K.H): d.clear()
B, I, F, P, H, C, fiche, h, cadeau, salut = K.B, K.I, K.F, K.P, K.H, K.C, K.fiche, K.h, K.cadeau, K.salut
Q = {}

# ======================================================================================================= Escarbille, la salamandre
fiche("escarbille", "Escarbille", "Salamandre", "Exigeante", "Ciel de forge, rouge et or", [8, 1], 12, "forge au pied du volcan", "#D9583E",
      dict(haut=C("#5E5A6E", "#FFE3B8", "#FF8A3E"), tablier=C("#8A5A3C", "#6E452C", "#F0C25A"), echarpe_hiver=C("#D9583E", "#D9583E", "#FFC75A"), collier_ete=C("#F0C25A", "#3B3444", "#FFFFFF", d="#FF8A3E")),
      ["obsidienne", "pierre_feu", "or", "chocolat_chaud"], ["minerai", "plat"], ["glace_bleue", "limonade"], dict(aider=4, feu=5, observer=3, rocher=3, flaner=2, bavarder=2),
      voisin=dict(toit="forgeron", meubles=["lit_rustique", "etabli", "tapis_laine", "cheminee_volcan", "lampe_lave"], papier=14, sol=4))
P["escarbille"] = dict(
    salut=salut("Le soleil se lève. Il a l'air tiède, vu d'ici.", ["Mmh. {nom}. Essuie tes pieds, il y a de la cendre.", "Bonjour. J'ai déjà tapé quatre cents fois sur la même barre. Elle commence à comprendre."], "Reste à l'ombre du volcan. Oui, il a une ombre. Elle est chaude.", "Bonsoir. La lave est plus belle le soir. Elle le sait, d'ailleurs.", "Je ne dors pas. Le fer non plus."),
    aurevoir=["File. Et ne marche pas dans la lave, ça l'énerve.", "À plus tard. Ferme bien derrière toi : il n'y a pas de porte, mais fais semblant."], cadeau=cadeau("{objet}… C'est du beau travail. Je ne dis pas ça souvent. Je ne le répéterai pas.", "{objet}. Bien. Très bien, même.", "{objet}. Ça servira. Tout sert.", "{objet}… Tu veux éteindre ma forge, c'est ça ?", "Un par jour. Un forgeron ne s'achète pas, il se convainc."),
    dort=["Zzz… tape… retourne… tape… zzz…", "Zzz… trois cents ans… et toujours droite… zzz…"],
    rencontre=["Halte. Qui a posé le pied sur mon île sans prévenir ?|pensif", "Escarbille. Forgeronne. Cette forge a trois cents ans, et elle est encore droite. Moi aussi.|content|nod", "Là-haut, Sire Fournaise s'est installé dans le volcan. Il fait un bruit de casserole toutes les nuits. Il m'a même pris mon soufflet.|triste", "Les trois braseros de l'île ouvraient sa porte. Il les a éteints. Rallume-les avec des pierres de feu, et on verra ce que tu vaux.|content"],
    attente=["C'est donc ça, ton île. C'est vert. C'est très vert. On s'habitue ?|surpris", "Pas un seul volcan. J'ai cherché partout. Même sous le banc.|gene"],
    rester=["Trois séries de questions, et pas une excuse. Tu m'as écoutée jusqu'au bout. Même les clients ne font pas ça.|surpris", "Bon. Je viens. Mais je garde mon enclume, et on ne touche pas à Douceur. C'est mon marteau.|content|nod"],
    emmenage=["J'ai posé l'enclume. Le plancher a dit « aïe ». Il s'y fera.|content", "Une maison à moi, sans un seigneur qui ronfle au-dessus. Je n'en reviens pas.|reveur"],
    demande=["Il me faut {objet}. Pas demain. Hier.", "Tu vas du côté de {objet} ? Rapporte-m'en. Je paie bien, et je ne discute pas."], merci_demande=["Du premier coup. Toi, tu as de bonnes mains.", "Voilà. C'est exactement ça. Je n'ai rien à redire, et ça m'agace."],
    papotes=[["Mon marteau s'appelle Douceur.|content", "C'est pour qu'il ne se fasse pas d'idées.|rieur"], ["Cette forge a trois cents ans.|content", "Elle n'a jamais refroidi. Une fois, j'ai éternué dedans. On n'est pas passés loin.|gene"], ["La première chose que j'ai forgée, c'est une cuillère.|content", "Elle était tordue. Je m'en sers encore. On a vieilli ensemble.|reveur"], "Je ne mets pas de sucre dans mon chocolat. J'y mets une braise. Ça le tient éveillé.|content", ["L'eau froide ? Jamais.|triste", "J'y ai mis un orteil, un été. Il ne m'a pas parlé pendant une semaine.|rieur"], "Le fer rouge, c'est du fer qui hésite. Blanc, il a décidé.|content", ["Sire Fournaise m'a pris mon soufflet.|triste", "Il s'en sert pour faire de grands soupirs. Il se croit profond.|gene"],
             ["Je dors dans la cheminée.|content", "Les invités croient toujours que je plaisante.|rieur"], ["Je rêve d'une chose, tu sais. Une seule.|gene", "Voir la mer de près. De loin, on dirait du métal qui n'a pas fini de fondre.|reveur"], {"si": {"meteo": ["pluie", "orage"]}, "t": ["La pluie ! Vite, un toit ! … Je n'ai pas peur. Je fais « pchhh », c'est tout.|gene"]}, {"si": {"heure": [20, 5]}, "t": ["La nuit, le volcan éclaire mes outils. C'est lui qui tient la lampe. On ne se parle pas, mais on s'entend bien.|content"]}, "Une chose bien faite, ça ne crie pas. Ça dure.|content", ["Les petites taches orange, sur mon dos ? Elles s'allument quand je suis contente.|gene", "Ne regarde pas maintenant.|content"], "On m'a proposé de travailler plus vite. J'ai proposé qu'on me laisse tranquille.|neutre"],
    coeur3=["Tu sais ce qu'on dit d'une salamandre ? Qu'elle traverse le feu sans se brûler.|pensif", "C'est vrai pour la peau. Pour le reste, je t'assure que ça chauffe.|triste", "J'ai mis longtemps à laisser quelqu'un s'approcher. Tu es encore là. Tes sourcils aussi. C'est bon signe.|content|nod"],
    coeur5=["J'ai retrouvé la cuillère. La première. Tordue, noire, pas présentable.|content", "Je l'ai regardée, et je me suis dit : elle a servi tous les jours pendant des années, et personne n'a jamais remarqué qu'elle était tordue.|pensif", "Sauf moi.|triste", "Alors voilà. J'ai décidé d'arrêter de te parler de ce qui est tordu. Assieds-toi, {nom}. Le chocolat est chaud.|content|happy"],
    lettres={"2": ["Note de forge", "{nom},\nTon passage a laissé une trace de pas dans la cendre. Je ne l'ai pas balayée.\nEscarbille"], "4": ["Réparation", "{nom},\nTout se répare. Il faut du chaud, du temps, et quelqu'un qui tient l'autre bout.\nMerci de tenir l'autre bout.\nEscarbille"], "6": ["Pas une facture", "{nom},\nJ'ai voulu t'écrire une facture, par habitude. Je n'ai rien trouvé à te compter.\nEscarbille"]},
    fete=["Mon anniversaire ? Trois cent et quelques. On ne compte pas les bougies : je dors dedans.|rieur|happy"], fete_joueur=["Joyeux anniversaire, {nom}. Je t'ai forgé une cuillère. Elle est tordue. C'est exprès.|content|happy"])
h("escarbille", 0, 1, "Du verre noir", ["J'ai une commande. Une lame qui ne coupe que les mauvaises nuits. Il me faut du verre de volcan.|pensif", "Quatre obsidiennes. Elles traînent partout, chez moi. Ici, c'est plus rare.|content"], {"apporter": {"obsidienne": 4}}, "Quatre obsidiennes. Du verre noir, sur l'île du Volcan. Ça brille quand on le regarde de travers.", ["Joli grain. Pas une bulle. Tu sais choisir.|content|nod", "Voilà ta part. Un forgeron ne doit rien à personne.|content"], songes=1900, eclats=95)
h("escarbille", 1, 3, "Six rochers et un silence", ["Le bruit de la pioche me manque. Le mien, je ne l'entends plus.|triste", "Casse six rochers. J'écouterai d'ici. Ferme les yeux au premier coup, ça sonne mieux.|reveur"], {"compte": ["roches", 6]}, "Six rochers, à la pioche. J'écoute.", ["Le quatrième sonnait creux. Tu l'as fait chanter quand même.|content|happy", "Prends ça. Pour les soirs où il fait froid et où tu ne veux pas le dire.|content"], songes=2600, eclats=125, objet="torche_volcan")
h("escarbille", 2, 5, "Voir la mer de près", ["J'ai pris une décision. Elle est mouillée.|gene", "Je veux tremper un pied dans la mer. Un seul. Mais il me faut de quoi me réchauffer juste après.|pensif", "Trois pierres de feu et deux opales. Et toi, à côté, qui ne ris pas.|content"], {"apporter": {"pierre_feu": 3, "opale_feu": 2}}, "Trois pierres de feu et deux opales de feu. Et pas un rire.", ["… Pchhh. … Oh. Oh ! C'est vivant ! Ça bouge tout seul ! Tu as vu comme elle revient ?|surpris|happy", "Trois cents ans à la regarder de loin, {nom}. Quelle andouille.|rieur", "Prends la gardienne. Elle veillait sur ma forge. Maintenant, c'est toi.|content"], songes=5200, eclats=220, objet="statue_salamandre")

Q["escarbille"] = dict(
    intro="Tu veux que je vienne ? Tout le monde veut que je vienne. Trois séries de cinq questions. Une seule erreur par série, pas deux. Le feu d'abord, ton île ensuite, et moi pour finir.",
    encore="On reprend où tu en étais. Une seule erreur par série, pas deux.",
    rate="Trop d'erreurs. Le fer raté, on le refond : reviens dans {temps}, avec d'autres idées.", attend="Le fer refroidit encore. Reviens dans {temps}.", passe=["Mmh. Correct. Série suivante.", "Pas mal du tout. La dernière est sur moi : j'espère que tu m'as écoutée."], gagne="Quinze questions. Et tu souris encore. … D'accord.",
    conseil="La dernière série est sur moi. Je raconte tout à qui bavarde avec moi : il suffit d'écouter.",
    manches=[["Le feu", [
        ["Comment s'appelle la roche brûlante qui coule d'un volcan ?", "La lave", "La boue", "Le goudron", "Sous terre, on dit magma. Dehors, on dit lave."],
        ["Quelle roche noire brille comme du verre ?", "L'obsidienne", "La craie", "Le grès", "De la lave qui a refroidi trop vite."],
        ["Comment s'appelle le trou, tout en haut du volcan ?", "Le cratère", "La crique", "Le grenier", "Et on ne regarde pas dedans en se penchant."],
        ["Un volcan qui se repose, on dit qu'il est…", "Endormi", "Fâché", "Mouillé", "Chut."],
        ["De quoi un feu a-t-il besoin pour brûler ?", "D'air", "De sable", "De silence", "Sans air, il s'étouffe. Comme tout le monde."],
        ["Quelle pierre de volcan flotte sur l'eau ?", "La pierre ponce", "Le marbre", "Le galet", "Elle est pleine de petites bulles."],
        ["Quel fer est le plus chaud ?", "Le fer blanc de chaleur", "Le fer rouge", "Le fer gris", "Rouge, puis orange, puis jaune, puis blanc."],
        ["Une eau chaude qui jaillit très haut, c'est…", "Un geyser", "Un ruisseau", "Un arrosoir", "Il prévient rarement."],
        ["Sur quoi tape-t-on le fer, à la forge ?", "Sur l'enclume", "Sur l'éponge", "Sur le pouce", "Le pouce, une fois. Pas deux."],
        ["Celui qui étudie les volcans s'appelle…", "Un volcanologue", "Un cratériste", "Un chaudronnier", "Et il a de bonnes chaussures."],
        ["La terre d'un volcan refroidi est très bonne pour…", "Les plantes", "Les chaussettes", "Les fenêtres", "Rien ne pousse mieux que sur de la vieille cendre."],
        ["Quand le volcan gronde, qu'est-ce qui tremble ?", "La terre", "La lune", "Le calendrier", "Et un peu les genoux."]]],
        ["Ton île", [
        ["Combien de villageois peuvent vivre sur ton île ?", "Cinq", "Dix", "Deux", "Cinq maisons, cinq villageois."],
        ["Avec quel outil casse-t-on un rocher ?", "La pioche", "Le filet", "L'arrosoir", "Un arrosoir, ça le vexe seulement."],
        ["Qui garde les plans, à la mairie ?", "Aubin", "Ventôse", "Personne", "Il les range par ordre d'envie."],
        ["Où montre-t-on un insecte rare à tout le monde ?", "Au musée", "À la gare", "Dans une poche", "Il y est mieux logé que moi."],
        ["Toutes les combien de temps ton île se renouvelle-t-elle ?", "Toutes les demi-heures", "Tous les ans", "Jamais", "Le temps d'un bon rougeoiement."],
        ["Qui t'emmène en barque jusqu'aux îles ?", "Nérée", "Brume", "Un canard", "Le canard a refusé."],
        ["Comment s'appelle la grande ville ?", "Belle-Étoile", "Grand-Soleil", "Bonne-Nuit", "On la voit d'ici, les soirs clairs."],
        ["Que faut-il pour partir en barque, quand le voyage offert est déjà pris ?", "Une perle de rêve", "Une carotte", "Un parapluie", "La carotte aide, mais moralement."],
        ["Avec quoi attrape-t-on un papillon ?", "Un filet", "Une pelle", "Un seau", "Et sur la pointe des pieds."],
        ["Quel jour le marché s'installe-t-il ?", "Le dimanche", "Le lundi", "Le jeudi", "Le mercredi, le samedi et le dimanche."],
        ["Avec quoi paie-t-on, sur ton île ?", "Des piécettes", "Des boutons", "Des confettis", "Je n'accepte pas les confettis."],
        ["Qui vend les vélos et les trottinettes ?", "Ventôse", "Aubin", "Nérée", "Une tortue pressée. J'aime l'idée."]]],
        ["Escarbille", [
        ["Quel âge a ma forge ?", "Trois cents ans", "Trente ans", "Trois jours", "Et toujours droite."],
        ["Comment s'appelle mon marteau ?", "Douceur", "Tonnerre", "Gérard", "Pour qu'il ne se fasse pas d'idées."],
        ["Qu'ai-je forgé en tout premier ?", "Une cuillère", "Une épée", "Un volcan", "Tordue. Je l'ai encore."],
        ["Qu'est-ce que Sire Fournaise m'a pris ?", "Mon soufflet", "Mon goûter", "Mes lunettes", "Il s'en sert pour soupirer."],
        ["Que mets-je dans mon chocolat ?", "Une braise", "Deux sucres", "Un glaçon", "Ça le tient éveillé."],
        ["Où est-ce que je dors ?", "Dans la cheminée", "Dans un hamac", "Au grenier", "Les invités croient que je plaisante."],
        ["Qu'est-ce que je n'aime pas du tout ?", "L'eau froide", "Le bruit du marteau", "La soupe chaude", "Mon orteil s'en souvient."],
        ["De quel animal suis-je de la famille ?", "La salamandre", "Le crapaud", "La tortue", "Le crapaud est un ami, pas un cousin."],
        ["De quelle couleur sont mes taches ?", "Orange", "Vertes", "Bleues", "Elles s'allument quand je suis contente. N'en parle pas."],
        ["Qu'est-ce que je rêve de voir de près ?", "La mer", "Un défilé", "Un embouteillage", "De loin, on dirait du métal."],
        ["Quel est mon métier ?", "Forgeronne", "Boulangère", "Capitaine", "Le pain, ça se tape moins bien."]]]])

# ======================================================================================================= Gresil, le yack
fiche("gresil", "Grésil", "Yack", "Bourru", "Grand ciel blanc, avant la neige", [1, 17], 20, "garde la grande montagne", "#5B7FBE",
      dict(haut=C("#5B7FBE", "#EAF3FB", "#FFFFFF", p="rayures", pc="#EAF3FB", scale=5), bas=C("#4A4456", "#4A4456", "#C98A5C"), foulard=C("#C8453F", "#C8453F", "#FFFFFF"), echarpe_hiver=C("#C8453F", "#C8453F", "#FFFFFF"), collier_ete=C("#8FCBF2", "#FFFFFF", "#FFFFFF", d="#C8453F")),
      ["plume_neige", "glace_bleue", "confiture", "laine"], ["plat", "produit"], ["pierre_feu", "soupe_algues"], dict(observer=5, vue=4, flaner=3, banc=3, bavarder=2, cueillir=2),
      voisin=dict(toit="chapka", meubles=["lit_scandinave", "fauteuil_traineau", "tapis_flocon", "lampe_aurore", "horloge_pied"], papier=6, sol=2))
P["gresil"] = dict(
    salut=salut("Le soleil arrive. Il n'est pas pressé. Il a raison.", ["Hrmf. {nom}. Tu as pris une écharpe, au moins ?", "Bonjour. J'ai écouté la neige toute la matinée. Elle n'a rien dit de grave."], "Bois quelque chose de chaud. Ce n'est pas un conseil, c'est le règlement.", "Bonsoir. Les aurores ne vont plus tarder. Elles sont coquettes : elles aiment qu'on lève la tête.", "Tout dort, là-haut. Sauf lui. Il chante faux."),
    aurevoir=["Va. Pas trop vite. La neige n'aime pas qu'on coure.", "Hrmf. À bientôt. Si tu te perds, reste où tu es : je te trouverai."], cadeau=cadeau("{objet}… Hrmf. J'ai quelque chose dans l'œil. C'est le vent.", "{objet}. Bien. Ça tient chaud, ces choses-là.", "{objet}. Je le mettrai avec le reste. Le reste sera content.", "{objet}… C'est tiède. Je n'aime pas ce qui est tiède.", "Un par jour, petit. Il faut laisser le temps à la joie de descendre."),
    dort=["Zzz… un pas… puis l'autre… zzz…", "Zzz… dix-huit moufles… zzz…"],
    rencontre=["Qui va là ? Parle doucement : la neige écoute.|pensif", "Grésil. Je garde la grande montagne. Elle ne risque pas de s'envoler, mais on ne sait jamais.|content|nod", "Le Roi Glaglagla s'est enfermé dedans, dans son palais. Il a pris les trois cloches du Nord dans la glace, pour qu'on ne le réveille plus.|triste", "Un peu de feu, et la glace fondra. Libère les cloches, elles sonneront, et sa porte s'ouvrira. Si tu y arrives, on discutera.|content"],
    attente=["Il fait doux, ici. Trop doux. J'ai retiré un pull. Il m'en reste quatre.|gene", "J'ai cherché une montagne. On m'a montré une butte. Je l'ai saluée quand même.|content"],
    rester=["Quinze réponses. Hrmf. Mon frère n'en a jamais eu plus de sept.|surpris", "Je viens. Mais pas pour toi, hein. C'est pour mon dos. … Bon. Un peu pour toi.|gene|nod"],
    emmenage=["J'ai planté mon bâton devant la porte. C'est comme ça qu'on dit « chez moi », là-haut.|content", "J'ai ouvert la fenêtre pour qu'il fasse froid. Le voisin est venu la fermer. Il est gentil, ce voisin.|rieur"],
    demande=["Il me faudrait {objet}. Pas pour moi. … Si, pour moi.", "Mes vieilles cornes ne passent plus partout. Tu me trouverais {objet} ?"], merci_demande=["Hrmf. C'est parfait. Je déteste quand c'est parfait, je ne sais plus quoi dire.", "Merci, petit. Assieds-toi, je fais chauffer quelque chose."],
    papotes=[["J'ai un bâton. Il s'appelle Marcel.|content", "Il m'a sorti de plus de trous que mes trois frères réunis.|rieur"], ["J'ai fait l'ascension de cette montagne quarante fois.|content", "La quarante et unième, je suis resté en bas, et j'ai regardé. C'était la plus belle.|reveur"], "Je tricote des moufles. J'en suis à dix-huit. Je n'ai que deux mains, mais je prévois.|content", ["Mon plat préféré, c'est la confiture de myrtilles. Sans pain. À la cuillère.|gene", "Ne le répète pas à l'ours.|rieur"], ["Le Roi Glaglagla chante, la nuit.|triste", "Faux. Très faux. Les glaçons tombent d'eux-mêmes.|gene"], ["J'ai peur d'une seule chose. Les papillons.|gene", "On ne sait jamais où ils vont. Eux non plus. Ça m'angoisse.|triste"], "La neige, ce n'est pas du silence. C'est du bruit qui s'est assis.|reveur",
             ["Autrefois, je tirais le traîneau du courrier.|content", "Je lisais les cartes postales. Tout le monde le savait. On m'écrivait un petit bonjour en bas.|rieur"], ["Mon grand-père disait : « Quand tu es perdu, fais du thé. »|pensif", "On ne retrouve pas son chemin plus vite. Mais on s'en moque davantage.|content"], {"si": {"meteo": ["neige"]}, "t": ["Ah. Voilà. Enfin un temps normal.|content"]}, {"si": {"heure": [20, 5]}, "t": ["Lève la tête. Un peu à gauche. Là. C'est vert, ça bouge, et c'est gratuit.|reveur"]}, "Bourru ? Moi ? C'est la fourrure. Dessous, je souris tout le temps.|content", ["J'ai trois frères.|content", "Bourrasque, Verglas et Jean-Luc. On ne parle pas beaucoup de Jean-Luc : il vit à la plage.|gene"], "On met trois heures à monter, dix minutes à regarder, et toute une vie à en parler.|reveur"],
    coeur3=["Je vais te dire pourquoi je garde cette montagne.|pensif", "Un hiver, un petit s'y est perdu. J'ai marché toute la nuit. Je l'ai trouvé au matin, assis, qui chantait pour ne pas avoir peur.|triste", "Depuis, je reste. Au cas où quelqu'un chanterait.|content|nod"],
    coeur5=["La dix-neuvième moufle. Elle est pour toi. L'autre aussi, d'ailleurs.|gene", "J'ai compris pourquoi j'en tricotais autant. Ce n'est pas que je prévoyais.|pensif", "C'est que j'attendais des mains à mettre dedans.|triste", "Hrmf. Mets-les. Elles sont trop grandes ? Tant mieux. Tu reviendras quand tu auras grandi. Et avant, aussi.|content|happy"],
    lettres={"2": ["Bulletin de la montagne", "{nom},\nNeige fraîche, vent faible, confiture entamée. Tout va bien.\nGrésil"], "4": ["Un pull de trop", "{nom},\nJ'ai retiré un pull aujourd'hui. Ce n'est pas le temps qui se réchauffe, j'ai vérifié.\nGrésil"], "6": ["Ne lis pas ça devant les autres", "{nom},\nTu es quelqu'un de bien. Voilà. C'est dit. Je vais marcher un peu.\nGrésil"]},
    fete=["Mon anniversaire. Hrmf. Mes frères ont envoyé un gâteau. Glacé. Jean-Luc a mis du sable dessus.|rieur|happy"], fete_joueur=["Joyeux anniversaire, petit. Il fait beau, il fait froid, et tu es né. C'est une très bonne journée.|content|happy"])
h("gresil", 0, 1, "Une écharpe pour la montagne", ["La montagne s'enrhume. Ne ris pas. Elle a coulé toute la semaine.|triste", "Quatre plumes de harfang, et je lui tricote quelque chose.|content"], {"apporter": {"plume_neige": 4}}, "Quatre plumes de harfang. Elles tombent sur l'île du Grand Froid. Lentement : tu as le temps.", ["Douces. Très douces. Elle ne dira rien, mais elle appréciera.|content|nod", "Tiens. Et mets un bonnet.|content"], songes=1900, eclats=95)
h("gresil", 1, 3, "Regarder", ["Les gens montent, redescendent, et disent « c'était haut ». Personne ne regarde.|triste", "Prends six photos. De tout ce que tu veux. Mais regarde d'abord.|content"], {"compte": ["photos", 6]}, "Six photos. En regardant d'abord.", ["Celle-là, avec le bout de ton pouce, c'est la meilleure. On voit que quelqu'un était là.|content|happy", "Prends ce fauteuil. Il a porté le courrier pendant vingt ans. Il a mérité de s'asseoir. Toi aussi.|content"], songes=2600, eclats=125, objet="fauteuil_traineau")
h("gresil", 2, 5, "La quarante-deuxième", ["Hrmf. J'ai envie de remonter. Une dernière fois. Mais mes genoux ont voté contre.|triste", "Alors on va la faire ici. En petit. Quatre glaces bleues et deux perles de givre, et je te construis la montagne dans le jardin.|content"], {"apporter": {"glace_bleue": 4, "perle_givre": 2}}, "Quatre glaces bleues et deux perles de givre. Je m'occupe de la vue.", ["Voilà. Dix centimètres de haut. … On voit tout, d'ici. On voit même toi.|reveur|happy", "La quarante-deuxième, {nom}. Et c'est la première fois que je ne la fais pas tout seul.|content", "Garde l'igloo. On y tient à deux, si on s'aime bien.|rieur"], songes=5200, eclats=220, objet="igloo_jardin")

Q["gresil"] = dict(
    intro="Descendre chez toi ? Hrmf. Je ne suis pas n'importe qui les épaules pleines de neige. Trois séries de cinq questions. Une erreur par série, on est tous humains. Enfin, pas moi.",
    encore="Où en était-on ? Ah oui. Une erreur par série, pas davantage.",
    rate="Hrmf. Trop d'erreurs. Va boire quelque chose de chaud, et reviens dans {temps}.", attend="Laisse fondre un peu. Reviens dans {temps}.", passe=["Hrmf. Pas mal. On continue.", "Bien. Très bien, même. La dernière série est sur moi. On va voir si tu écoutes quand je grogne."], gagne="Quinze. Hrmf. J'ai quelque chose dans l'œil. C'est la neige.",
    conseil="La dernière série est sur moi. Bavarde avec moi plusieurs fois : je grogne, mais je raconte tout.",
    manches=[["Le froid", [
        ["À quelle température l'eau gèle-t-elle ?", "Zéro degré", "Dix degrés", "Cent degrés", "À cent, elle bout. Ne confonds pas dans la baignoire."],
        ["Combien de branches a un flocon de neige ?", "Six", "Quatre", "Neuf", "Toujours six. La neige compte bien."],
        ["Quelle maison bâtit-on avec des blocs de neige ?", "Un igloo", "Un moulin", "Un château fort", "Et il y fait bon, dedans."],
        ["Comment s'appellent les lumières vertes du ciel du Nord ?", "Les aurores boréales", "Les lucioles", "Les lampions", "C'est vert, ça bouge, et c'est gratuit."],
        ["Lequel vit au pôle Nord ?", "L'ours blanc", "Le manchot", "Le chameau", "Le manchot, c'est tout en bas, vers le pôle Sud."],
        ["Que fait un glaçon dans un verre d'eau ?", "Il flotte", "Il coule", "Il s'excuse", "La glace est plus légère que l'eau."],
        ["Comment s'appelle une montagne de glace qui flotte sur la mer ?", "Un iceberg", "Une banane", "Un paquebot", "On n'en voit que le petit bout."],
        ["Que fait la marmotte, tout l'hiver ?", "Elle dort", "Elle skie", "Elle déménage", "C'est ma voisine. Très calme."],
        ["Quelle est la plus haute montagne du monde ?", "L'Everest", "Le mont Blanc", "La tour Eiffel", "La tour Eiffel n'est pas une montagne. J'ai vérifié."],
        ["Comment s'appelle la neige qui dévale d'un coup la montagne ?", "Une avalanche", "Une flaque", "Une récréation", "Alors on parle doucement."],
        ["Quel légume fait le nez d'un bonhomme de neige ?", "Une carotte", "Un poireau", "Une betterave", "Le poireau, ça fait vieux."],
        ["Que faut-il pour se réchauffer, après une grande marche ?", "Une boisson chaude", "Un glaçon", "Un ventilateur", "Ce n'est pas un conseil, c'est le règlement."]]],
        ["Ton île", [
        ["Qui s'occupe des compagnons, sur ton île ?", "Brume", "Aubin", "Nérée", "Elle leur parle tout bas."],
        ["Où attend-on le train des nuages ?", "À la gare", "Au café", "Dans le puits", "Pas dans le puits."],
        ["Où ranges-tu les meubles que tu n'utilises pas ?", "À la remise", "Dans la rivière", "Sur le toit", "La rivière, c'est humide."],
        ["Quel jour débarque un nouveau visiteur ?", "Le mercredi", "Le lundi", "Le vendredi", "Le mercredi et le samedi."],
        ["Sous ton bateau, tout au fond de la mer, il y a…", "Un temple", "Une piscine", "Une boulangerie", "Avec un roi dedans. Encore un."],
        ["Que fait-on d'un beau fossile ?", "On le porte au musée", "On le plante", "On le mange", "Je connais quelqu'un qui a essayé."],
        ["Avec quoi creuse-t-on un trou ?", "Une pelle", "Une canne à pêche", "Un peigne", "Et on le rebouche. C'est une question d'éducation."],
        ["Quelle île a des palmiers penchés ?", "L'île aux Palmes", "L'île de Givre", "L'île du Grand Froid", "Ici, les palmiers porteraient une écharpe."],
        ["Dans quelle maison de la grande ville y a-t-il des ombres ?", "Au manoir", "À la fontaine", "Au Grand Parcours", "Brr. Et moi qui suis d'un pays froid."],
        ["Que fait-on de l'eau d'un arrosoir ?", "On arrose le potager", "On la met en banque", "On la repasse", "Un légume qui a bu, ça se voit."],
        ["À quelle heure la lumière de minuit s'allume-t-elle ?", "À 22 heures", "À midi", "À 8 heures", "Jusqu'à minuit. Couvre-toi."],
        ["Où gares-tu tes véhicules ?", "Au garage", "Au musée", "Dans la baignoire", "Le vélo fait des traces."]]],
        ["Grésil", [
        ["Comment s'appelle mon bâton ?", "Marcel", "Robert", "Bâton", "Il m'a sorti de bien des trous."],
        ["Combien de fois ai-je gravi la montagne ?", "Quarante fois", "Deux fois", "Mille fois", "La quarante et unième, je l'ai regardée d'en bas."],
        ["Qu'est-ce que je tricote ?", "Des moufles", "Des rideaux", "Un vélo", "J'en suis à dix-huit."],
        ["De quoi ai-je peur ?", "Des papillons", "Des avalanches", "Du noir", "On ne sait jamais où ils vont."],
        ["Que faisait mon traîneau, autrefois ?", "Il portait le courrier", "Il portait des pizzas", "Il faisait la course", "Je lisais les cartes postales."],
        ["Que faut-il faire quand on est perdu, disait mon grand-père ?", "Du thé", "Un trou", "Demi-tour", "On s'en moque davantage, après."],
        ["Lequel de ces trois est mon frère ?", "Jean-Luc", "Marcel", "Aubin", "Il vit à la plage. On en parle peu."],
        ["Quel est mon plat préféré ?", "La confiture de myrtilles", "La soupe d'algues", "Le piment", "À la cuillère. Sans témoin."],
        ["De quel animal suis-je de la famille ?", "Le yack", "Le cheval", "Le bélier", "Regarde les cornes. Et la frange."],
        ["Que fait le Roi Glaglagla, la nuit ?", "Il chante faux", "Il fait du ski", "Il jardine", "Les glaçons en tombent."],
        ["Combien de frères ai-je ?", "Trois", "Aucun", "Vingt", "Bourrasque, Verglas et Jean-Luc."]]]])


def ecrire():
    lire = lambda f: json.load(open(os.path.join(K.D, f), encoding="utf-8")); m = lire("meubles.json")["objets"]; o = lire("objets.json"); fa = lire("faune.json")
    for k, i in (("escarbille", "volcan"), ("gresil", "froid")): F[k].pop("nuee"); F[k]["cime"] = i
    V.F, V.BAT, V.INT = dict(F), {}, {}; V.FRENCH = {k: ("d'" if f["nom"][0] in "AEIOUÉÈ" else "de ") + f["nom"] for k, f in F.items()}
    V.TOITS = {"escarbille": "casque de forge", "gresil": "grosse chapka"}; V.PLUS = {"escarbille": ("tonneau", "fauteuil_basalte"), "gresil": ("etagere_scandinave", "chaise_scandinave")}; V.plans(m)
    for k in F: B["chez_" + k] = V.BAT["chez_" + k]; I["chez_" + k] = V.INT["chez_" + k]
    connus = set(m) | set(o) | set(fa); mal = [x[0] for i in I.values() for x in i["meubles"] if x[0] not in m] + [a for f in F.values() for a in f["aime"] + f["n_aime_pas"] if a not in connus] + [a for q in H.values() for a in q["objectif"].get("apporter", {}) if a not in o] + [q["gain"]["objet"] for q in H.values() if "objet" in q["gain"] and q["gain"]["objet"] not in m]
    for w, q in Q.items():
        for t, l in q["manches"]:
            assert len(l) >= 11 and all(len(x) == 5 and len(set(x[1:4])) == 3 for x in l), (w, t)
    print("manque :", sorted(set(mal))); json.dump(dict(batiments=B, interieurs=I, fiches=F, paroles=P, histoires=H, questions=Q), open(os.path.join(K.D, "cimes.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(B), "maisons,", len(F), "habitants,", len(H), "histoires,", sum(len(l) for q in Q.values() for _, l in q["manches"]), "questions")


if __name__ == "__main__":
    ecrire()
