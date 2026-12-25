class_name Guide
extends Systeme
## Le fil de l'aventure : des chapitres, dans l'ordre, et dans chacun quelques étapes. Chaque chapitre fait découvrir un
## lieu ou un savoir-faire, et se termine par un cadeau. Une étape se coche toute seule dès qu'elle est faite, même en
## avance : on n'est jamais bloqué, et il y a toujours une prochaine étape.

## identifiant -> [titre, explication, icône, lieu où aller (ou « »)]
const PAS := {
	"hache": ["Fabriquer une hache", "L'établi est devant ta maison, à gauche de la porte. Touche-le, choisis la hache, puis « Fabriquer ».", "hache", "etabli"],
	"bois": ["Couper du bois", "Approche-toi d'un arbre et choisis « Couper du bois ». Chaque coup fait tomber une bûche, l'arbre reste debout.", "bois", ""],
	"pioche": ["Fabriquer une pioche", "À l'établi, comme la hache. Elle casse les rochers.", "pioche", "etabli"],
	"roche": ["Casser un rocher", "Approche-toi d'un rocher et choisis « Frapper ». On y trouve cailloux, argile, minerai, et parfois un cristal.", "caillou", ""],

	"voir_boutique": ["Rencontrer Grisou", "Le chat au béret tient la Boutique. Il s'y trouve une partie de la journée, sinon il se promène tout près.", "boutique", "boutique"],
	"vendre": ["Vendre trois trouvailles", "Entre dans la Boutique, va au comptoir, onglet « Vendre ». Fruits, coquillages, branches : tout se vend.", "vendre", "boutique"],
	"meuble": ["Acheter un meuble", "À la Boutique, onglet « Acheter ». Les articles changent chaque jour.", "meuble", "boutique"],
	"poser": ["Poser un objet", "Le bouton « Construire », en haut de l'écran, ouvre ta réserve. Choisis un objet, glisse-le, puis valide.", "construire", ""],

	"voir_garage": ["Rencontrer Ventôse", "La tortue la plus rapide de l'île vend tout ce qui roule.", "ventose", "garage"],
	"vehicule": ["Acheter un véhicule", "Trottinette, vélo, rollers ou skateboard : entre dans le magasin et touche celui qui te plaît.", "velo", "garage"],
	"rouler": ["Rouler 200 mètres", "Dehors, touche le bouton du véhicule pour monter dessus, puis en avant !", "trottinette", ""],

	"voir_port": ["Rencontrer Nérée", "La loutre du port parle fort, mais elle sait tout de la mer.", "ancre", "port"],
	"canne": ["Fabriquer une canne à pêche", "À l'établi. Les fibres se trouvent en fouillant les buissons.", "canne", "etabli"],
	"poisson": ["Pêcher un poisson", "Une ombre dans l'eau ? Place-toi face à elle et choisis « Pêcher ». Quand le bouchon plonge, touche l'écran.", "poisson", ""],
	"achat_port": ["Acheter quelque chose au port", "Au comptoir du port : coquillages, bouteilles et souvenirs de la mer.", "panier", "port"],

	"voir_couture": ["Rencontrer Boréal", "Le pingouin couturier a ouvert une maison sous une grande capeline rose.", "cintre", "couture"],
	"vetement": ["Acheter un vêtement", "À la maison de couture, onglet « Acheter ». Boréal rachète aussi ce que tu ne portes plus.", "cintre", "couture"],
	"tenue": ["Changer de tenue", "Chez toi, touche l'armoire pour choisir comment tu t'habilles.", "chapeau", "maison"],

	"voir_musee": ["Rencontrer Quasar", "Le hérisson savant veut une chose de chaque sorte pour son musée.", "musee", "musee"],
	"filet": ["Fabriquer un filet à papillons", "À l'établi.", "filet", "etabli"],
	"insecte": ["Attraper un insecte", "Papillons sur les fleurs, scarabées sur les troncs : avance doucement, sinon ils s'envolent.", "insecte", ""],
	"pelle": ["Fabriquer une pelle", "À l'établi.", "pelle", "etabli"],
	"fouille": ["Creuser la terre grattée", "Par endroits, la terre est grattée autour d'un petit trou. Creuse là : un fossile, de l'argile ou une surprise.", "fossile", "fouille"],
	"don": ["Offrir cinq pièces au musée", "Au musée, choisis « Donner mes trouvailles » : poissons, insectes et fossiles.", "medaille", "musee"],

	"maison": ["Agrandir ta maison", "Va voir Aubin à la mairie, de 7 h à 22 h, et choisis « Je voudrais agrandir ma maison ».", "maison", "mairie"],
	"meubler": ["Poser trois meubles chez toi", "À l'intérieur, touche le bouton « Construire » et choisis dans ta réserve.", "lit", "maison"],

	"voisin": ["Inviter un villageois", "Chaque semaine, un visiteur plante sa tente à l'est du camp d'Aubin. Rends-lui service, puis propose-lui de rester.", "tente", "visiteur"],
	"maison_voisin": ["Bâtir sa maison", "Va à la mairie et choisis « Je voudrais bâtir une maison ». Aubin te laisse choisir l'endroit, puis les travaux commencent.", "maison", "mairie"],

	"voir_jardinerie": ["Rencontrer Brume", "La lapine timide tient la jardinerie, sous un chapeau de paille.", "fleur", "jardinerie"],
	"parcelle": ["Poser une parcelle de terre", "Une parcelle t'attend dans ta réserve. « Construire », puis « Décorer », onglet « Potager » : pose-la où tu veux.", "champ", ""],
	"graine": ["Acheter des graines", "À la jardinerie, onglet « Graines et plants ». Une petite étoile soleil montre celles qui aiment la saison.", "graine", "jardinerie"],
	"semer": ["Semer au potager", "Approche-toi de ta parcelle, touche la terre et choisis une graine. Tu peux remplir toute la parcelle d'un coup.", "graine", "potager"],
	"arroser": ["Arroser tes plants", "L'arrosoir se fabrique à l'établi. Un coup arrose toute la parcelle ; la terre devient sombre.", "arrosoir", "potager"],
	"recolter": ["Récolter un légume", "Les plants poussent jour après jour, tant que la terre est humide. « Mon potager », dans le carnet, dit où ils en sont.", "panier", "potager"],

	"voir_atelier": ["Rencontrer Kaki", "La panda roux exploratrice vend des matériaux et des outils.", "marteau", "atelier"],
	"materiau": ["Acheter un matériau", "À l'atelier : bûches, cailloux, argile, fibres, minerai. Pratique quand il en manque un peu.", "minerai", "atelier"],
	"pont": ["Construire un pont", "« Construire », puis « Modeler l'île », onglet « Ponts ». Il enjambe la rivière où tu veux.", "pont", ""],

	"voir_cafe": ["Rencontrer Honoré", "L'ours gourmand cuisine toujours trop. Tant mieux.", "manger", "cafe"],
	"gouter": ["Acheter un plat", "Au Café, le menu change chaque jour. Un bon plat donne un petit coup de pouce.", "gateau", "cafe"],
	"cuisiner": ["Cuisiner un plat", "Il faut une cuisine : c'est le deuxième agrandissement de ta maison, à la mairie. Ensuite, touche les fourneaux.", "manger", "maison"],

	"deux_parcelles": ["Agrandir ton potager", "Brume vend d'autres parcelles : longues, grandes, surélevées, et plus tard la serre. Pose-en une deuxième.", "champ", "jardinerie"],
	"cinq_cultures": ["Récolter cinq légumes différents", "De nouvelles graines arrivent avec les niveaux. Les buissons en cachent aussi.", "panier", "potager"],
	"table_jardin": ["Poser une table du jardinier", "Brume en vend une, et l'établi sait la fabriquer. Elle se pose dehors ou chez toi.", "table_jardinier", "jardinerie"],
	"transformer": ["Transformer une récolte", "Touche la table du jardinier : le blé devient farine, les tomates du coulis. Ça se vend mieux, et ça se cuisine.", "farine", ""],

	"combinaison": ["Acheter une combinaison", "Boréal en a toujours une en vitrine, à la maison de couture. Avec elle, l'eau n'arrête plus personne.", "cintre", "couture"],
	"nager": ["Nager 60 mètres", "Avance simplement dans l'eau : la combinaison s'enfile toute seule. On peut traverser la rivière sans pont.", "nager", ""],
	"plonger": ["Plonger trois fois", "Des bulles à la surface ? Nage jusque-là et choisis « Plonger ». Il y a des trésors au fond, en mer comme en rivière.", "goutte", ""],

	"voir_salle": ["Rencontrer Clapotine", "La grenouille artiste répète à la salle des fêtes.", "joie", "salle_fetes"],
	"danser": ["Danser", "Touche le bouton des gestes, puis la danse. Les habitants tout proches te suivent.", "danse", ""],
	"voir_loisirs": ["Rencontrer Samare", "L'écureuil sportive tient le centre de jeux.", "jeu", "loisirs"],
	"jouer": ["Jouer une partie", "Au centre de jeux : rythme, mémoire ou pluie d'étoiles.", "chrono", "loisirs"],
	"lire": ["Lire un livre", "La bibliothèque est ouverte à tous. Touche une étagère.", "livre", "bibliotheque"],

	"modeler": ["Modeler l'île", "« Construire », puis « Modeler l'île » : falaises, rivières, collines, chemins. Dessine avec le doigt.", "relief", ""],
	"trois_voisins": ["Accueillir trois villageois", "Un nouveau visiteur arrive chaque semaine. Chacun a besoin de sa maison.", "tete", "visiteur"],
	"voyage": ["Partir en voyage", "À partir du niveau 10, Nérée t'emmène sur trois îles pleines de ressources, contre une perle de rêve. Le port en vend.", "gare", "port"],

	"paquebot": ["Prendre le paquebot", "Il est amarré au Grand Port, au bout de la plage, à l'ouest. À partir du niveau 15, il t'emmène à Belle-Étoile, la grande ville, autant de fois que tu veux.", "paquebot", "grand_port"],
	"citadins": ["Faire connaissance avec trois citadins", "À Belle-Étoile, tout le monde a quelque chose à raconter. Approche-toi et parle-leur.", "parler", "grand_port"],
	"achat_ville": ["Faire les boutiques en ville", "Meubles de tous les styles, haute couture, fleurs rares, instruments : achète quelque chose dans une boutique de Belle-Étoile.", "boutique", "grand_port"],
	"roue": ["Monter dans la Grande Roue", "Au nord-est de la ville. On s'assoit, et l'on regarde.", "etoile", "grand_port"],
	"fete_ville": ["Danser à la fête", "Chaque soir de 20 h à 1 h, devant la grande tour. Personne ne juge.", "danse", "grand_port"],
	"invite_ville": ["Inviter un citadin sur ton île", "Six habitants de Belle-Étoile rêvent d'une île. Deviens leur ami, puis choisis « Viens habiter sur mon île ».", "tente", "grand_port"],
}
const EN_VILLE := ["mille_tiroirs", "paillette", "casserole", "octave", "verriere"]      ## là où l'on achète, en ville
## [identifiant, nom, icône, cadeau de fin, étapes]
const CHAPITRES := [
	["outils", "Premiers outils", "marteau", ["lampadaire", 2], ["hache", "bois", "pioche", "roche"]],
	["boutique", "La Boutique de Grisou", "boutique", ["banc", 2], ["voir_boutique", "vendre", "meuble", "poser"]],
	["port", "L'appel de la mer", "ancre", ["telescope", 1], ["voir_port", "canne", "poisson", "achat_port"]],
	["couture", "Du fil et des boutons", "cintre", ["miroir_pied", 1], ["voir_couture", "vetement", "tenue"]],
	["musee", "Les trésors de Quasar", "musee", ["globe", 1], ["voir_musee", "filet", "insecte", "pelle", "fouille", "don"]],
	["maison", "Une maison à toi", "maison", ["horloge_pied", 1], ["maison", "meubler"]],
	["voisin", "Un voisin de plus", "tete", ["table_pique_nique", 1], ["voisin", "maison_voisin"]],
	["garage", "Tout ce qui roule", "velo", ["borne_etoile", 2], ["voir_garage", "vehicule", "rouler"]],
	["jardin", "Le jardin de Brume", "fleur", ["arche_fleurie", 1], ["voir_jardinerie", "parcelle", "graine", "semer", "arroser", "recolter"]],
	["atelier", "Du solide", "marteau", ["totem", 1], ["voir_atelier", "materiau", "pont"]],
	["cafe", "À table !", "manger", ["corbeille_fruits", 1], ["voir_cafe", "gouter", "cuisiner"]],
	["potager", "Un vrai potager", "champ", ["epouvantail", 1], ["deux_parcelles", "cinq_cultures", "table_jardin", "transformer"]],
	["plongee", "Sous la surface", "nager", ["planche_surf", 1], ["combinaison", "nager", "plonger"]],
	["fete", "Rire et danser", "joie", ["gramophone", 1], ["voir_salle", "danser", "voir_loisirs", "jouer", "lire"]],
	["reve", "Une île à ton idée", "ile", ["statue_etoile", 1], ["modeler", "trois_voisins", "voyage"]],
	["ville", "Belle-Étoile", "paquebot", ["mini_tour", 1], ["paquebot", "citadins", "achat_ville", "roue", "fete_ville", "invite_ville"]],
]
const SONGES := 40
const ECLATS := 22
const ECLATS_FIN := 30               ## à la fin d'un chapitre : les quinze chapitres mènent, à eux seuls, autour du niveau 10
const BONUS := 150                   ## piécettes à la fin d'un chapitre, avec le cadeau

var _t := 0.0


static func store() -> Dictionary:
	return Jeu.state.get_or_add("guide", {})


static func steps() -> Array:
	## Toutes les étapes, dans l'ordre des chapitres.
	var out := []
	for c: Array in CHAPITRES:
		out.append_array(c[4])
	return out


static func chapter_of(step: String) -> int:
	for k in CHAPITRES.size():
		if step in CHAPITRES[k][4]:
			return k
	return -1


static func chapter_done(k: int) -> int:
	return CHAPITRES[k][4].filter(func(s: String) -> bool: return store().has(s)).size()


static func icon_of(id: String) -> Texture2D:
	var i: String = PAS[id][2] if PAS.has(id) else "etoile"
	if Db.habitants.has(i):
		return CourrierPanel.face(i)
	return Db.icon(i) if Db.items.has(i) else Style.icon(i)


static func _stat(k: String) -> int:
	return int(Jeu.state.stats.get(k, 0))


static func ok(id: String) -> bool:
	## Cette étape est-elle faite ? On regarde la partie, jamais la façon d'y arriver.
	var w: Dictionary = Jeu.home
	match id:
		"hache", "pioche", "canne", "filet", "pelle":
			return Jeu.has_tool(id)
		"bois":
			return _stat("bois") > 0
		"roche":
			return _stat("roches") > 0
		"voir_boutique", "voir_garage", "voir_port", "voir_couture", "voir_musee", "voir_jardinerie", "voir_atelier", "voir_cafe", "voir_loisirs", "voir_salle":
			var b := id.trim_prefix("voir_") if id != "voir_salle" else "salle_fetes"
			return Jeu.flag("rencontre_" + Habitants.keeper(b))
		"vendre":
			return _stat("vendus") >= 3
		"meuble":
			return _stat("achats_boutique") > 0
		"poser":
			return _stat("poses") > 0
		"vehicule":
			return not Vehicules.owned().is_empty()
		"rouler":
			return _stat("roule") >= 200
		"poisson":
			return _stat("poissons") > 0
		"achat_port":
			return _stat("achats_port") > 0
		"vetement":
			return _stat("achats_couture") > 0
		"tenue":
			return _stat("tenues") > 0
		"insecte":
			return _stat("insectes") > 0
		"fouille":
			return _stat("fouilles") > 0
		"don":
			return Jeu.state.musee.size() >= 5
		"maison":
			return int(w.maison.niveau) > 1 or w.maison.has("travaux")
		"meubler":
			return furnished() >= 3
		"voisin":
			return Residents.count() > 0
		"maison_voisin":
			return houses() >= 1
		"trois_voisins":
			return houses() >= 3
		"graine":
			return _stat("achats_jardinerie") > 0
		"combinaison":
			return Plongee.owned()
		"nager":
			return _stat("nage") >= 60
		"plonger":
			return _stat("plongees") >= 3
		"parcelle":
			return not Potager.plots().is_empty()
		"semer":
			return _stat("semis") > 0
		"arroser":
			return _stat("arrosages") > 0
		"deux_parcelles":
			return Potager.plots().size() >= 2
		"cinq_cultures":
			return crops_known() >= 5
		"table_jardin":
			return owns_placed("table_jardinier")
		"transformer":
			return _stat("transformes") > 0
		"recolter":
			return _stat("recoltes") > 0
		"materiau":
			return _stat("achats_atelier") > 0
		"pont":
			return not w.ponts.is_empty()
		"gouter":
			return _stat("achats_cafe") > 0
		"cuisiner":
			return _stat("plats") > 0
		"danser":
			return _stat("danses") > 0
		"jouer":
			return _stat("parties") > 0
		"lire":
			return _stat("livres") > 0
		"modeler":
			return _stat("modelages") > 0
		"voyage":
			return _stat("voyages") > 0
		"paquebot":
			return _stat("villes") > 0
		"citadins":
			return townsfolk_met() >= 3
		"achat_ville":
			return EN_VILLE.any(func(b: String) -> bool: return _stat("achats_" + b) > 0)
		"roue", "fete_ville", "invite_ville":
			return _stat(id) > 0
	return false


static func townsfolk_met() -> int:
	return Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.is_one(w) and Jeu.flag("rencontre_" + w)).size()


static func crops_known() -> int:
	return Db.cultures.keys().filter(func(c: String) -> bool: return Progres.known(c)).size()


static func owns_placed(item: String) -> bool:
	## Cet objet est-il posé quelque part, dehors ou chez soi ?
	var w: Dictionary = Jeu.home
	if w.poses.values().any(func(o: Dictionary) -> bool: return o.i == item):
		return true
	return w.maison.pieces.values().any(func(p: Dictionary) -> bool: return p.get("poses", {}).values().any(func(o: Dictionary) -> bool: return o.i == item))


static func houses() -> int:
	## Maisons de villageois déjà posées.
	return Jeu.home.batiments.values().filter(func(o: Dictionary) -> bool: return Db.batiments[o.b].get("voisin", false)).size()


static func furnished() -> int:
	## Meubles posés chez soi par le joueur, en plus de ceux du premier matin.
	var n := -Monde.CHAMBRE.size()
	for p: String in Jeu.home.maison.pieces:
		n += Jeu.home.maison.pieces[p].poses.size()
	return maxi(0, n)


static func next() -> String:
	## Première étape qui reste à faire, ou « » quand l'aventure est finie.
	for s: String in steps():
		if not store().has(s):
			return s
	return ""


static func waits(s: String) -> bool:
	## Cette étape n'attend-elle plus qu'un niveau ? En attendant, ce sont les quêtes de niveau qui montrent le chemin.
	if s == "voyage":
		return not Voyages.reached()
	return s in CHAPITRES[-1][4] and not Ville.reachable()


static func done_count() -> int:
	return steps().filter(func(s: String) -> bool: return store().has(s)).size()


func load_world() -> void:
	## Partie commencée avant les chapitres : ce qui est déjà fait se coche sans cérémonie, une seule fois.
	if Jeu.away() or store().has("chapitres") or not Jeu.flag("rencontre_aubin"):
		return
	store()["chapitres"] = Clock.day
	for s: String in steps():
		if ok(s) and not store().has(s):
			store()[s] = Clock.day
	for k in CHAPITRES.size():
		if chapter_done(k) == CHAPITRES[k][4].size():
			store()["fin_" + String(CHAPITRES[k][0])] = Clock.day


func tick(delta: float) -> void:
	_t += delta
	if _t < 0.6:
		return
	_t = 0.0
	if Jeu.away() and not Jeu.in_town() or Jeu.loose() or not Jeu.flag("rencontre_aubin"):
		return
	if not store().has("chapitres"):
		store()["chapitres"] = Clock.day
	for s: String in steps():
		if not store().has(s) and ok(s):
			_done(s)
			return


func _done(s: String) -> void:
	## Une étape de faite : récompense, puis la suite. Le chapitre fini, un cadeau rejoint la réserve.
	store()[s] = Clock.day
	var k := chapter_of(s)
	var c: Array = CHAPITRES[k]
	var end: bool = chapter_done(k) >= c[4].size() and not store().has("fin_" + String(c[0]))
	if end:
		store()["fin_" + String(c[0])] = Clock.day
		Jeu.add_stock(c[3][0], int(c[3][1]))
	Jeu.gain(Jeu.share(0.04, ECLATS) + (Jeu.share(0.05, ECLATS_FIN) if end else 0))
	celebrate(s, end)


func celebrate(s: String, end: bool) -> void:
	## Annonce une étape franchie, et donne sa récompense à chacun de ceux qui sont sur l'île.
	var k := chapter_of(s)
	if k < 0:
		return
	var c: Array = CHAPITRES[k]
	Jeu.earn(SONGES + (BONUS if end else 0))
	var after := next()
	var follow := [[icon_of(after), "Ensuite : %s" % String(PAS[after][0]).to_lower()]] if after != "" else [[Style.icon("etoile"), "L'aventure est complète. L'île est à toi !"]]
	if not end:
		main.news.push("C'est fait : %s" % String(PAS[s][0]).to_lower(), icon_of(s), [[Style.icon("songe"), Besoins.coins(SONGES)]] + follow, Style.MENTHE)
	else:
		Son.play("succes", -4.0)
		main.news.push("Chapitre %d terminé : %s" % [k + 1, c[1]], Style.icon(c[2]), [[Style.icon("songe"), Besoins.coins(SONGES + BONUS)], [Db.icon(c[3][0]), "Cadeau : %s" % (("%d × " % int(c[3][1]) if int(c[3][1]) > 1 else "") + Db.item_name(c[3][0]).to_lower())]] + follow, Style.SOLEIL, 6.0)
	main._refresh_goal()
