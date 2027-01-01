class_name Nouvelles
extends Systeme
## Ce qui vient d'arriver : une nouveauté qui s'ouvre avec le niveau, un rendez-vous qui commence, un cadeau qui attend. Une annonce passe à
## l'écran, et tout reste dans le téléphone, avec une pastille rouge tant qu'on ne l'a pas lu. Rien ne s'affiche pendant une partie.
##
## Jeu.state.nouvelles = {l: [{t titre, x texte, i icône, j jour, h heure, lu, o où aller dans le téléphone}], vus: {clé: 1}}

const GARDE := 40                    ## au-delà, les plus anciennes s'effacent
## ce que l'on annonce quand son niveau est atteint : clé -> [titre, texte, icône, page à ouvrir]
const OUVERTURES := {
	"telephone": ["Ton téléphone", "Il est dans ta poche : messages, appels, amis, photos, événements, météo et codes secrets.", "telephone", ""],
	"maquillage": ["Les peintures de visage", "Tigre, papillon, pirate… Boréal les fait en trois coups de pinceau, à la couture.", "maquillage", ""],
	"gestes": ["Les gestes à deux", "Approche-toi d'un habitant ou d'un ami, touche le bouton du sourire, puis « À deux » : on se tape dans la main, on danse, on se serre fort.", "tape", ""],
	"boutons": ["Les boutons", "Ils ouvrent les portes et allument les lumières. Kaki les vend à l'atelier.", "bouton", ""],
	"atours": ["Chapeaux et capes pour compagnons", "Brume a cousu de quoi habiller tes compagnons, à la jardinerie.", "chapeau", ""],
	"cabane": ["La cabane dans les arbres", "Aubin a les plans, à la mairie. On y monte par une échelle.", "cabane", ""],
	"skatepark": ["Le skatepark", "Deux rampes, une bosse, une barre : on y entre en roulant, et l'on fait ses figures. Aubin a les plans, à la mairie.", "skateboard", ""],
	"concours_iles": ["Le concours de la plus belle île", "Inscris ton île, visite celles des autres joueurs, et donne-leur des cœurs. Résultat chaque lundi.", "vote", "concours"],
	"piscine": ["La piscine", "Avec son grand toboggan. Aubin a les plans, à la mairie.", "piscine", ""],
	"arcade": ["La salle de jeux", "Une pièce de plus chez toi, avec trois bornes d'arcade. Demande à Aubin, à la mairie.", "borne", ""],
	"concours_betes": ["Le concours des compagnons", "Brume organise trois épreuves, à la jardinerie : la course, les sauts et la grâce.", "coupe", ""],
	"montgolfiere": ["La montgolfière", "On monte, on regarde, et l'on saute en parachute. Aubin a les plans, à la mairie.", "ballon", ""],
	"ecurie": ["L'écurie", "Un poney à monter, et des bébés animaux à élever. Aubin a les plans, à la mairie.", "fer", ""],
	"sous_marin": ["Le sous-marin", "Nérée fait visiter les abysses, bien au sec. Il y a deux places.", "sousmarin", ""],
	"foot": ["Le foot géant", "Trois contre trois, avec un ballon plus grand que toi. C'est à Belle-Étoile.", "foot", ""],
	"colosse": ["Le boss du dimanche", "Chaque dimanche, un géant arrive à Belle-Étoile. À cinq, on peut le battre.", "couronne", "evenements"],
	"grands_jeux": ["Quatre grands jeux en ville", "1, 2, 3, soleil, le grand quiz, le concours de pêche et la parade : tout se joue au kiosque de la récré, à Belle-Étoile.", "soleil", "evenements"],
	"labyrinthe": ["Le labyrinthe du jour", "Des haies qui changent chaque matin, au nord de Belle-Étoile. Au milieu, une cloche.", "labyrinthe", "evenements"],
	"marche_joueurs": ["Ton étal en ville", "À Belle-Étoile, rue de l'ouest : pose tes récoltes, les autres joueurs te les achètent, même quand tu n'es pas là.", "etal", "evenements"],
	"volcan": ["L'île du Volcan", "Une quatrième île, au départ du port. Un donjon, un dragon de feu, et une forgeronne difficile.", "braise", ""],
	"restaurant": ["Ton restaurant", "Tu cuisines, les habitants s'installent. Aubin a les plans, à la mairie.", "restaurant", ""],
	"froid": ["L'île du Grand Froid", "Une cinquième île, avec une énorme montagne. Un donjon, un yéti, et un vieux yack bourru.", "neige", ""],
	"reserve": ["La réserve", "Des animaux sauvages, en liberté sur ton île. Aubin a les plans, à la mairie.", "reserve", ""],
	"port": ["Le port", "Nérée y vend de quoi pêcher.", "ancre", ""], "voyages": ["Les îles à ressources", "Au port, Nérée t'emmène aux îles.", "ile", ""],
	"bateau": ["Ton petit bateau", "Il attend au bout du ponton.", "ancre", ""], "ville": ["Belle-Étoile", "Le paquebot t'emmène dans la grande ville.", "paquebot", ""],
	"nuages": ["Le Monde des Nuages", "Le train t'y emmène, depuis la gare.", "nuage", ""], "aeroport": ["L'aéroport", "Aubin a les plans, à la mairie.", "avion", ""],
	"quai_cargo": ["Le quai des marchandises", "Aubin a les plans, à la mairie.", "cargo", ""], "grotte": ["La Grotte des échos", "Au pied de la falaise. Prends ta pioche.", "grotte", ""],
}
## les rendez-vous dont on prévient quand ils commencent
const SUIVIS := ["minuit", "grandprix", "marche", "cargo", "ville", "visiteur", "colosse", "concours", "restaurant", "parade"]

var _t := 3.0
var _was := {}                       ## rendez-vous -> ouvert ou non, au dernier regard
var _look := 0.0


static func store() -> Dictionary:
	return Jeu.state.get_or_add("nouvelles", {"l": [], "vus": {}})


static func unread() -> int:
	return (store().l as Array).filter(func(n: Dictionary) -> bool: return not n.get("lu", false)).size()


static func write(title: String, text: String, icon: String, where := "") -> void:
	## Garde une nouvelle dans le téléphone, sans rien afficher.
	var l: Array = store().l
	l.push_front({"t": title, "x": text, "i": icon, "j": Clock.today(), "h": snappedf(Clock.hour, 0.01), "lu": false, "o": where})
	if l.size() > GARDE:
		l.resize(GARDE)


func say(title: String, text: String, icon: String, where := "", col := Style.CORAIL) -> void:
	## Une annonce à l'écran, et la même dans le téléphone.
	write(title, text, icon, where)
	main.news.push(title, Style.icon(icon), [[null, text]], col, 6.0)
	refresh()


func refresh() -> void:
	## La pastille rouge du téléphone.
	main.hud.show_phone(Telephone.open_())
	main.hud.set_phone(Telephone.badge())


static func read_all() -> void:
	for n: Dictionary in store().l:
		n["lu"] = true


func world_ready() -> void:
	_was.clear()
	_t = 4.0
	refresh()


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 5.0
	if not Jeu.state.started or not Jeu.flag("rencontre_aubin") or Jeu.creative() or main.at_play():
		return
	if not Jeu.guest() or Jeu.partner():
		_openings()                      # chez un ami, le niveau est celui de son île : il n'ouvre rien sur la nôtre
	_dates()
	refresh()


func _openings() -> void:
	## Un niveau de plus, une porte de plus. Une partie déjà avancée ne reçoit pas vingt annonces d'un coup : une seule, qui les compte.
	var seen: Dictionary = store().vus
	var fresh := []
	for k: String in OUVERTURES:
		if Db.cles.has(k) and Jeu.open(k) and not seen.has(k):
			seen[k] = 1
			fresh.append(k)
	if fresh.is_empty():
		return
	var old: bool = not store().has("suivi")
	store()["suivi"] = 1
	for k: String in fresh:
		var o: Array = OUVERTURES[k]
		write(o[0], o[1], o[2], o[3])
	if fresh.size() == 1:
		var o: Array = OUVERTURES[fresh[0]]
		main.news.push("Nouveau : %s" % Style.low(o[0]), Style.icon(o[2]), [[null, o[1]]], Style.CORAIL, 7.0)
	elif old:
		# la première fois : ce qui était déjà connu est déjà lu
		for n: Dictionary in store().l:
			n["lu"] = true
		for k: String in fresh:
			if k in ["telephone", "volcan", "froid", "maquillage", "gestes", "boutons", "atours", "cabane", "skatepark", "concours_iles", "piscine", "arcade", "concours_betes", "montgolfiere", "ecurie", "sous_marin", "foot", "colosse", "restaurant", "reserve", "grands_jeux", "labyrinthe", "marche_joueurs"]:
				for n: Dictionary in store().l:
					if n.t == OUVERTURES[k][0]:
						n["lu"] = false
		var n := unread()
		if n > 0:
			main.news.push("%d nouveautés t'attendent" % n if n > 1 else "Une nouveauté t'attend", Style.icon("telephone"), [[null, "Touche le téléphone, à droite de l'écran : tout y est écrit."]], Style.CORAIL, 7.0)
	else:
		main.news.push("%d nouveautés d'un coup !" % fresh.size(), Style.icon("telephone"), [[null, "Touche le téléphone, à droite de l'écran : tout y est écrit."]], Style.CORAIL, 7.0)
	Son.play("message", -6.0)


func _dates() -> void:
	## Les rendez-vous qui commencent pendant que l'on joue. En arrivant, un seul mot dit ce qui se passe déjà.
	if Jeu.dream() and not Jeu.in_town() or main.inside:
		return
	var on := []
	for e: Dictionary in main.board.list():
		if e.id not in SUIVIS and not String(e.id).begins_with("fete:"):
			continue
		var now: bool = e.s[1]
		if now and _was.has(e.id) and not _was[e.id]:
			say("Ça commence : %s" % Style.low(e.nom), String(e.s[0]).replace("En ce moment, encore", "Encore"), _name_of(e), "evenements", e.couleur)
			Son.play("carillon", -8.0)
		elif now and not _was.has(e.id) and _was.is_empty():
			on.append(e)
		_was[e.id] = now
	# à Belle-Étoile, on dit aussi quand un jeu du kiosque prend son heure double
	for g: String in Recre.HEURES:
		var now := Jeu.in_town() and Recre.open_to_me() and Recre.rush(g)
		if now and _was.has("kiosque:" + g) and not _was["kiosque:" + g] and g != "parade":
			say("C'est l'heure : %s" % Style.low(Recre.JEUX[g].nom), "Au kiosque, pendant une heure, tout y compte double.", Recre.JEUX[g].icone, "evenements", Style.LAVANDE)
			Son.play("carillon", -8.0)
		_was["kiosque:" + g] = now
	# et quelle maison compte double, quand l'heure tourne
	var house := Maisons.of_hour() if Jeu.in_town() else ""
	if house != "" and _was.get("maison", house) != house:
		main.hud.toast("Points doublés pendant une heure : %s" % Enseigne.word(house), Style.icon(Db.batiments[house].icone), Style.LAVANDE)
	_was["maison"] = house if house != "" else _was.get("maison", "")
	if not on.is_empty() and int(store().get("accueil", -1)) != Clock.today():
		store()["accueil"] = Clock.today()
		main.news.push("En ce moment", Style.icon("calendrier"), on.slice(0, 3).map(func(e: Dictionary) -> Array: return [e.tex, "%s : %s" % [e.nom, String(e.s[0]) if e.id == "visiteur" else Style.low(String(e.s[0]).replace("En ce moment, encore", "encore"))]]), Style.CIEL, 7.0)


static func _name_of(e: Dictionary) -> String:
	## Le nom du pictogramme d'un rendez-vous, pour le garder dans la partie.
	return {"minuit": "eclat", "grandprix": "coupe", "marche": "etal", "cargo": "cargo", "ville": "note", "visiteur": "tente", "colosse": "couronne", "concours": "vote", "restaurant": "restaurant", "parade": "parade"}.get(e.id, "calendrier")
