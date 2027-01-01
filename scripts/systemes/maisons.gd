class_name Maisons
extends RefCounted
## Les quatorze maisons de jeux de Belle-Étoile : qui accueille, ce que l'on y dit, ce que l'on y joue et ce que l'on y gagne.
## Les parties passent par Defis, comme à l'arène ou au stade ; les salles sont des LieuMaison ; les jeux sont dans scripts/maisons.
## Seul, des habitants jouent avec nous. À plusieurs, ils complètent les équipes. On y gagne des points, à échanger sur place.

const TOUTES := ["bowling", "boule_neige", "piste_danse", "cuisine_folle", "patinoire", "chaises", "minigolf", "podium_mode", "chapeau_vole", "mystere", "cafe_jeux", "studio_photo", "hauts_forme", "grand_chantier"]
const INFO := {
	"bowling": {
		"hote": "rigole", "teintes": ["#f0705e", "#fff6e0", "#5b6fe0"], "pleins": 7,
		"bonjour": ["Salut ! Rigole. C'est moi qui relève les quilles. Elles ne disent jamais merci.", "Te revoilà ! Les quilles se sont vantées toute la nuit. Il est temps de les calmer."], "question": "On lance ?",
		"regles": ["Glisse pour te placer, puis penche la flèche. Garde le doigt sur la boule : plus longtemps, plus fort.", "Après l'avoir lancée, glisse à gauche ou à droite : la boule tourne un peu. Un tout petit peu.", "Six tours, deux boules par tour. Un abat, et le tour suivant compte double ! Chacun a sa piste, tout le monde joue en même temps."],
		"cartes": [["Une partie", "Six tours, chacun sa piste.", "quille", "corail", "De 1 à 6 joueurs. Des habitants prennent les pistes libres.", "bowling"]], "rangs": true,
		"prix": [["lampe_quille", 45], ["boule_trophee", 80], ["tenue:chemise_bowling", 130], ["mini_bowling", 190]],
		"rayon": ["Les prix du bowling", "points du bowling"],
	},
	"boule_neige": {
		"hote": "flocon", "teintes": ["#f0705e", "#ffffff", "#5fa9e0"], "pleins": 6,
		"bonjour": ["Entre vite, tu laisses sortir la neige ! Flocon. Ici, c'est l'hiver, même en août.", "Ah ! Ton équipe t'attendait. L'autre aussi, mais avec des boules de neige."], "question": "Tu rejoins la bataille ?",
		"regles": ["Deux équipes, les Rouges et les Bleus. Touche la boule de neige : elle part vers l'adversaire qui est devant toi.", "« Mur » en construit un, tout de suite. Il arrête les boules, mais pas longtemps.", "Trois boules reçues, et te voilà bonhomme de neige : tu repars de ton camp. La première équipe à trente touches gagne."],
		"cartes": [["La grande bataille", "Six contre six, et des murs de neige.", "globe_neige", "ciel", "De 2 à 12 joueurs. Des habitants complètent les deux équipes.", "neige"]], "rangs": true,
		"prix": [["bonhomme_poche", 45], ["globe_neige", 90], ["tenue:bonnet_flocon", 130], ["igloo_jardin", 210]],
		"rayon": ["Les prix de la Boule à Neige", "points de neige"],
	},
	"piste_danse": {
		"hote": "tempo", "teintes": ["#ff7fb0", "#fff6ff", "#7be0f5"], "pleins": 7,
		"bonjour": ["Yo. Tempo. Je change de couleur avec la musique. C'est pratique, et un peu fatigant.", "Le sol s'ennuyait. Fais-lui plaisir, marche dessus en rythme."], "question": "On danse ?",
		"regles": ["Les flèches montent. Touche la bonne quand elle arrive sur la ligne : juste à temps, c'est « Parfait ! ».", "Sans faute, ta série grandit, et tes points aussi.", "Plus on est nombreux à danser, plus le sol s'allume. Et toute la piste gagne un petit quelque chose."],
		"cartes": [["Petit Nuage", "Doux, pour s'échauffer.", "note", "menthe", "De 1 à 12 danseurs, tous en même temps.", "danse"], ["Les Lampions", "Ça balance un peu plus.", "note", "ciel", "De 1 à 12 danseurs, tous en même temps.", "danse"], ["Minuit", "Vite, vite, vite !", "eclat", "corail", "De 1 à 12 danseurs, tous en même temps.", "danse"]],
		"prix": [["boule_facettes", 60], ["dalle_disco", 90], ["tenue:lunettes_disco", 140]],
		"rayon": ["Les prix de la piste", "points de danse"],
	},
	"cuisine_folle": {
		"hote": "marmite", "teintes": ["#e8664f", "#ffffff", "#f2b84b"], "pleins": 6,
		"bonjour": ["CHEF MARMITE ! Pardon, je crie, c'est le métier. Deux équipes, deux marmites, et des gens qui ont faim !", "TE REVOILÀ ! La soupe d'hier est partie. On ne sait pas où, mais elle est partie."], "question": "Tu mets un tablier ?",
		"regles": ["Regarde la commande. Prends l'ingrédient, coupe-le sur la planche, et jette-le dans ta marmite.", "Quand tout y est, ça mijote. Sers le plat au passe : c'est un point pour ton équipe.", "Ne laisse pas brûler ! Un plat noir part à la poubelle. L'équipe qui sert le plus de plats gagne."],
		"cartes": [["Le grand service", "Deux équipes, deux minutes et demie.", "toque", "corail", "De 2 à 8 joueurs. Des habitants aident chaque équipe.", "cuisine"]], "rangs": true,
		"prix": [["planche_legumes", 50], ["marmite_cuivre", 85], ["tenue:toque_chef", 130], ["fourneau_chef", 200]],
		"rayon": ["Les prix du chef", "points de cuisine"],
	},
	"patinoire": {
		"hote": "glissade", "teintes": ["#4fa8e0", "#ffffff", "#f0705e"], "pleins": 7,
		"bonjour": ["Attention, ça gl… voilà. Glissade, enchantée. Tu n'es pas le premier à entrer sur les fesses.", "Bon retour sur la glace ! Je viens de la lisser. Ne lui dis pas que tu vas la rayer."], "question": "Tu chausses les patins ?",
		"regles": ["Sur la glace, on ne s'arrête pas tout de suite : vise un peu avant.", "Pousse le palet, et touche « Tirer » pour l'envoyer. Trois joueurs par équipe.", "Cinq buts, et c'est gagné. Pour seulement patiner, va sur la glace : elle est à tout le monde."],
		"cartes": [["Le palet", "Trois contre trois, sur la glace.", "patin_glace", "ciel", "De 1 à 6 joueurs. Des habitants complètent les équipes.", "palet"]], "rangs": true,
		"prix": [["palet_geant", 45], ["sapin_givre", 85], ["tenue:echarpe_patineur", 140], ["coupe_glace", 200]],
		"rayon": ["Les prix de la patinoire", "points de glace"],
	},
	"chaises": {
		"hote": "tabouret", "teintes": ["#c9485b", "#fff3de", "#8f7ee6"], "pleins": 7,
		"bonjour": ["Maestro Tabouret. Je joue du piano. Mal assis, mais très bien.", "Mon fauteuil ! Pardon, mon ami. J'ai compté les chaises : il en manque une."], "question": "On tourne ?",
		"regles": ["Tant que la musique joue, tourne autour des chaises. Interdit de s'approcher !", "Elle s'arrête ? Cours t'asseoir. Il y a toujours une chaise de moins.", "Le dernier debout sort, et l'on enlève une chaise. Jusqu'à ce qu'il n'en reste qu'une, et toi dessus."],
		"cartes": [["La grande ronde", "Une chaise de moins que de fesses.", "chaise", "corail", "De 1 à 12 joueurs. Des habitants complètent la ronde.", "chaises"]], "rangs": true,
		"prix": [["chaise_doree", 50], ["pianola", 110], ["tenue:noeud_maestro", 120], ["trone_musique", 220]],
		"rayon": ["Les prix du Maestro", "points de musique"],
	},
	"minigolf": {
		"hote": "paquerette", "teintes": ["#63b060", "#fff6e2", "#f0705e"], "pleins": 5,
		"bonjour": ["Bêêê. Bonjour ! Pâquerette. Je tonds le parcours moi-même. Ne demande pas comment.", "Le moulin a tourné toute la nuit. Il est de mauvaise humeur, vise bien."], "question": "On joue les neuf trous ?",
		"regles": ["Touche ta balle, tire en arrière, et lâche. Plus tu tires loin, plus ça part fort.", "Tout le monde joue en même temps : les balles des autres sont des fantômes, elles ne te gênent pas.", "Neuf trous. Le moins de coups gagne. Si tu tombes dans l'eau, un coup de plus."],
		"cartes": [["Trois trous", "Un petit tour, vite fait.", "golf", "menthe", "De 1 à 6 joueurs. Les trous changent chaque jour.", "golf"], ["Les neuf trous", "Le grand parcours, du canard au volcan.", "golf", "corail", "De 1 à 6 joueurs. Presque trois fois plus de points.", "golf"]],
		"prix": [["drapeau_golf", 40], ["nain_golfeur", 85], ["tenue:visiere_golf", 120], ["moulin_golf", 210]],
		"rayon": ["Les prix du golf", "points de golf"],
	},
	"podium_mode": {
		"hote": "satin", "teintes": ["#d9468a", "#fff4f6", "#f2b84b"], "pleins": 6,
		"bonjour": ["Madame Satin. Tourne-toi. Encore. Mmh. Il y a quelque chose. Il y a peut-être même trop de choses.", "Chéri ! Chérie ! Le public est déjà assis. Il ne sait pas encore ce qui l'attend, et toi non plus."], "question": "Tu défiles ?",
		"regles": ["Je donne un thème. Tu as une minute et demie pour t'habiller. Tous les vêtements sont prêtés.", "Puis chacun défile, et les autres donnent des étoiles. On ne vote pas pour soi, voyons.", "Le mieux habillé gagne. À la sortie, tu retrouves tes vêtements à toi."],
		"cartes": [["Le grand défilé", "Un thème, et toute la salle qui regarde.", "podium", "rose", "De 1 à 12 joueurs. Des habitants défilent aussi, et votent.", "mode"]],
		"prix": [["projecteur_mode", 55], ["mannequin_salon", 90], ["tenue:echarpe_gala", 130], ["podium_maison", 210]],
		"rayon": ["Les prix du Podium", "points de mode"],
	},
	"chapeau_vole": {
		"hote": "flair", "teintes": ["#8a5a3a", "#f6ead6", "#b5483e"], "pleins": 5,
		"bonjour": ["Ne touche à rien. Inspectrice Flair. Quelqu'un vole des chapeaux dans ce salon, et c'est toujours quelqu'un de gentil.", "Ah, te revoilà. Comme par hasard, un chapeau vient de disparaître. Je ne dis rien. Je note."], "question": "Tu mènes l'enquête ?",
		"regles": ["Une carte te dit en secret si tu es le voleur, ou un honnête invité.", "Invité, fais tes petites missions, et garde l'œil sur les autres. Voleur, prends un chapeau quand personne ne regarde.", "Un chapeau disparaît ? On se réunit, chacun dit où il était, et l'on vote. Le voleur est trouvé : les invités gagnent. Sinon, c'est lui."],
		"cartes": [["Une soirée au salon", "Trois manches, trois voleurs.", "melon", "prune", "De 1 à 12 joueurs. Des habitants sont aussi de la soirée.", "voleur"]],
		"prix": [["porte_chapeaux", 50], ["loupe_geante", 90], ["tenue:chapeau_detective", 130], ["bureau_inspectrice", 210]],
		"rayon": ["Les prix de l'enquête", "points d'enquête"],
	},
	"mystere": {
		"hote": "verrou", "teintes": ["#4b3b8c", "#efe9ff", "#e9a23c"], "pleins": 4,
		"bonjour": ["Chut ! Professeur Verrou. J'ai fermé la porte. Et la fenêtre. Et le tiroir où est la clé. Oups.", "Tu es revenu ! Par où ? Non, ne me dis rien, c'est l'énigme de demain."], "question": "Tu entres dans la Chambre Close ?",
		"regles": ["La porte se referme. Pour sortir, il faut résoudre quatre mécanismes, l'un après l'autre.", "Chacun trouve des indices que les autres n'ont pas. Touche « Le dire » pour que tout le monde le sache.", "Seul, un habitant t'accompagne et te dit les siens. Tout change à chaque partie."],
		"cartes": [["La Chambre Close", "Quatre mécanismes, et des indices cachés.", "cadenas", "lavande", "De 1 à 4 joueurs. Chacun voit un indice différent.", "mystere"]], "rangs": true,
		"prix": [["sablier_geant", 55], ["bibliotheque_secrete", 110], ["tenue:cape_mystere", 140], ["coffre_enigme", 210]],
		"rayon": ["Les prix du professeur", "points de mystère"],
	},
	"cafe_jeux": {
		"hote": "cappucine", "teintes": ["#4fa38b", "#fff1dc", "#c97b4e"], "pleins": 8,
		"bonjour": ["Bienvenue ! Cappucine. Le chocolat est chaud, les pions sont rangés par ordre de gourmandise.", "Ta table t'attend. Quelqu'un a laissé une dame dessus. Un pion, je veux dire."], "question": "On joue à quoi ?",
		"regles": ["Les dames : avance en diagonale, saute par-dessus les pions de l'autre pour les prendre. Prendre est obligatoire. Au bout, le pion devient une dame.", "Quatre à la suite : laisse tomber tes jetons. Le premier qui en aligne quatre gagne, même en diagonale.", "Le memory : retourne deux cartes. Pareilles ? Elles sont à toi, et tu rejoues."],
		"cartes": [["Les dames", "On prend, on saute, on devient dame.", "dames", "menthe", "À deux. Seul, un habitant s'assoit en face.", "dames"], ["Quatre à la suite", "Quatre jetons alignés, et c'est gagné.", "jeu", "ciel", "À deux. Seul, un habitant s'assoit en face.", "quatre"], ["Le memory", "Retrouve toutes les paires.", "carte", "corail", "De 1 à 4 joueurs. Seul, un habitant joue avec toi.", "memory"]], "rangs": true,
		"prix": [["tasse_geante", 45], ["table_damier", 90], ["tenue:beret_cafe", 120], ["comptoir_cafe", 200]],
		"rayon": ["Les prix du café", "points du café"],
	},
	"studio_photo": {
		"hote": "zoom", "mot": "Parle à Zoom, au comptoir, pour une photo", "teintes": ["#e9709f", "#fff6ec", "#4f6fc8"], "pleins": 4,
		"bonjour": ["Ne bouge plus ! … Trop tard. Zoom, photographe. Les sourires, je les attrape au vol.", "Encore toi ? Parfait. La dernière photo était très bien, sauf que tu clignais des deux yeux."], "question": "On fait une photo ?",
		"cartes": [["Le portrait", "Rien que toi, ou toi et tes amis.", "profil", "rose", "De 1 à 12 joueurs. Huit décors, et toutes les poses.", "portrait"], ["La photo de groupe", "Des habitants viennent poser avec toi.", "amis", "ciel", "De 1 à 12 joueurs. Des habitants complètent la photo.", "photo"]],
		"regles": ["Choisis un décor, puis place-toi devant avec tes amis. Chacun prend la pose qu'il veut.", "N'importe qui peut lancer le compte à rebours : trois, deux, un… Souriez !", "La photo est rangée dans ton album. Tu peux aussi l'encadrer, et l'accrocher chez toi."],
	},
	"hauts_forme": {
		"hote": "paillasson", "mot": "L'ascenseur est au fond du hall, derrière la porte dorée", "teintes": ["#3f4c8c", "#ffefdc", "#d9709a"], "pleins": 4,
		"bonjour": ["Monsieur Paillasson, concierge. Essuyez-vous sur… non, pas sur moi.", "Bonsoir. Le courrier est monté, l'ascenseur est descendu, et personne ne s'est croisé. Une belle journée."], "question": "Que puis-je pour toi ?",
		"regles": ["Un appartement à toi, en pleine ville : tu l'achètes une fois, et il reste à toi.", "Meuble-le comme ta maison, avec ce que tu as dans ta réserve.", "Les joueurs de la ville peuvent sonner chez toi. C'est toi qui choisis si ta porte est ouverte."],
	},
	"grand_chantier": {
		"hote": "truelle", "mot": "Apporte des bûches et des cailloux au monument", "teintes": ["#ffc23d", "#f4f2ff", "#f08a3c"], "pleins": 4,
		"bonjour": ["Casque obligatoire ! Truelle, chef de chantier. Le monument pousse, mais il a faim : du bois, des pierres !", "Ah, des bras ! Le monument a pris un étage pendant que tu dormais. Enfin, un demi."], "question": "Tu apportes quelque chose ?",
		"regles": ["Toute la ville construit le même monument. Chacun apporte ce qu'il veut, quand il veut.", "Chaque étape se voit : les fondations, les murs, le toit, puis l'inauguration.", "Les noms de ceux qui ont aidé sont gravés sur la plaque. Et le chantier d'après commence aussitôt."],
		"prix": [["brouette_fleurie", 50], ["panneau_chantier", 80], ["tenue:casque_chantier", 130], ["grue_jouet", 220]],
		"rayon": ["Les prix du chantier", "points du chantier"],
	},
}
const COULEURS := {"corail": "CORAIL", "menthe": "MENTHE", "ciel": "CIEL", "lavande": "LAVANDE", "rose": "ROSE"}
const AVEC_RANG := ["golf", "danse"]      ## ici, la difficulté est dans le choix de la carte


static func has(h: String) -> bool:
	return INFO.has(h)


## La maison de l'heure : chaque heure, les points comptent double dans l'une d'elles, pour que tout le monde s'y retrouve. L'heure et la date
## suffisent à la trouver : c'est la même chez tous les joueurs, sans rien demander à personne. Dans la journée, chacune a son tour ; et à la
## même heure, le lendemain, c'est une autre.
const RONDE := ["bowling", "piste_danse", "stade", "boule_neige", "chaises", "minigolf", "arene", "cuisine_folle", "patinoire", "podium_mode", "manoir", "cafe_jeux", "chapeau_vole", "mystere"]


static func of_hour(hour := -1.0, day := -1) -> String:
	return RONDE[posmod((Clock.civil() if day < 0 else day) * 5 + int(floorf(Clock.hour if hour < 0.0 else hour)), RONDE.size())]


static func feast(h: String) -> bool:
	return h == of_hour()


static func host(h: String) -> String:
	return INFO[h].hote


static func tints(h: String) -> Dictionary:
	var t: Array = INFO[h].teintes
	return {"teinte_a": Color(t[0]), "teinte_b": Color(t[1]), "teinte_c": Color(t[2])}


static func tone(name_: String) -> Color:
	match name_:
		"corail":
			return Style.CORAIL
		"menthe":
			return Style.MENTHE
		"ciel":
			return Style.CIEL
		"lavande":
			return Style.LAVANDE
		"rose":
			return Style.ROSE
	return Color("#a8657e")


static func panel(h: String, games: Array) -> DefiPanel:
	## Ce que l'on peut jouer dans cette maison ; « games » reçoit le jeu de chaque carte.
	var l := []
	for c: Array in INFO[h].cartes:
		l.append([c[0], c[1], c[2], tone(c[3]), c[4]])
		games.append(c[5])
	var p := DefiPanel.new(Db.batiments[h].nom, l, Defis.RANGS if INFO[h].get("rangs", false) else [])
	return p


static func rank_of(h: String, card: int, rank: int) -> int:
	## La difficulté choisie : celle des boutons, ou la carte elle-même.
	return rank if INFO[h].get("rangs", false) else card


static func make(g: String) -> PartieRecre:
	match g:
		"chaises":
			return ChaisesMusicales.new()
		"danse":
			return PisteDeDanse.new()
		"bowling":
			return Bowling.new()
		"neige":
			return BatailleNeige.new()
		"palet":
			return Palet.new()
		"golf":
			return MiniGolf.new()
		"voleur":
			return VoleurDeChapeau.new()
		"mode":
			return DefileDeMode.new()
		"cuisine":
			return CuisineEnFolie.new()
		"mystere":
			return ChambreClose.new()
		"portrait", "photo":
			return StudioPhoto.new()
		"quatre":
			return QuatreSuite.new()
		"dames":
			return JeuDeDames.new()
		"memory":
			return JeuMemory.new()
	return null


static func deal(d: Dictionary) -> void:
	## Ce que celui qui ouvre décide une fois pour toutes : les habitants de la partie, et le hasard.
	pass


# --- après une partie -----------------------------------------------------------------------------------------------------------------

static func scored(n: PartieRecre, res: Dictionary, m: Dictionary, l: Array) -> void:
	## Une partie de plus dans cette maison : les compteurs, l'avancée, et le tampon du passeport la première fois.
	var h: String = Defis.JEUX[n.kind].lieu
	m.joues = int(m.joues) + 1
	m.gagnes = int(m.gagnes) + (1 if res.gagne else 0)
	Jeu.stat("maisons")
	Jeu.stat("maison_" + h)
	if res.gagne:
		Jeu.stat("maisons_gagnees")
	Jeu.gain(Jeu.share(0.004 + (0.003 if res.gagne else 0.0), 2))
	if Passeport.stamp(h):
		l.append(["tampon", "Nouveau tampon dans ton passeport de la ville : %d / %d" % [Passeport.count(), TOUTES.size()]])
