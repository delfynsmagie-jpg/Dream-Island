class_name Guide
extends Systeme
## Les premiers pas : une liste d'idées, dans l'ordre, pour découvrir tout ce que l'on peut faire.
## Rien n'est obligatoire : une étape déjà faite se coche toute seule, et le guide peut être masqué.

## identifiant, titre, explication, icône
const PAS := [
	["hache", "Fabriquer une hache", "L'établi est devant ta maison, à gauche de la porte. Il faut 3 branches et 3 cailloux : on en trouve dans l'herbe, et les sapins secoués en perdent.", "hache"],
	["bois", "Couper du bois", "Approche-toi d'un arbre et choisis « Couper ». Trois coups de hache font tomber des bûches, l'arbre reste debout.", "bois"],
	["canne", "Fabriquer une canne à pêche", "À l'établi, avec 3 branches et 3 fibres. Fouille les buissons pour trouver des fibres.", "canne"],
	["poisson", "Pêcher un poisson", "Une ombre dans l'eau ? Place-toi face à elle et choisis « Pêcher ». Quand le bouchon plonge, touche l'écran.", "poisson"],
	["filet", "Fabriquer un filet à papillons", "À l'établi, avec 3 branches et 4 fibres.", "filet"],
	["insecte", "Attraper un insecte", "Papillons sur les fleurs, scarabées sur les troncs : avance doucement, sinon ils s'envolent.", "insecte"],
	["pelle", "Fabriquer une pelle", "À l'établi, avec 3 bûches et 2 cailloux.", "pelle"],
	["fouille", "Creuser le sol", "La terre a été grattée par endroits, autour d'un petit trou. Creuse là : c'est un fossile, de l'argile ou une surprise.", "fossile"],
	["poser", "Poser un objet", "Le bouton « Construire », en haut de l'écran, ouvre le mode construction. Choisis un objet, glisse-le, valide.", "construire"],
	["modeler", "Modeler l'île", "Dans le mode construction, onglets « Chemins » et « Relief » : dessine avec le doigt.", "relief"],
	["boutique", "Bâtir la boutique", "Mode construction, onglet « Bâtiments ». Grisou y vend des meubles et achète tes trouvailles.", "boutique"],
	["maison", "Agrandir ta maison", "À l'établi, onglet « Maison » : jusqu'à huit pièces, à meubler comme tu veux.", "maison"],
	["vehicule", "Rouler sur l'île", "Bâtis La Tortue pressée, le magasin de Ventôse, puis choisis une trottinette, un vélo, des rollers ou un skateboard. Un bouton apparaît à l'écran pour monter dessus.", "trottinette"],
	["voisin", "Accueillir un villageois", "Chaque semaine, un visiteur plante sa tente à l'est du camp d'Aubin. Parle-lui, rends-lui service, puis propose-lui de rester. Cinq maisons au maximum.", "tente"],
	["musee", "Bâtir le musée", "Quasar y expose tes poissons, tes insectes et tes fossiles.", "musee"],
	["don", "Offrir cinq pièces au musée", "Chaque collection complète rapporte un trophée à poser chez toi.", "medaille"],
	["couture", "Bâtir la maison de couture", "Boréal y vend des vêtements, et rachète ceux que tu ne portes plus.", "cintre"],
]
const SONGES := 40
const ECLATS := 14

var _t := 0.0


static func store() -> Dictionary:
	return Jeu.state.get_or_add("guide", {})


static func icon_of(id: String) -> Texture2D:
	for p: Array in PAS:
		if p[0] == id:
			return Db.icon(p[3]) if Db.items.has(p[3]) else Style.icon(p[3])
	return Style.icon("etoile")


static func ok(id: String) -> bool:
	var st: Dictionary = Jeu.state.stats
	match id:
		"hache", "canne", "filet", "pelle":
			return Jeu.has_tool(id)
		"bois":
			return int(st.get("bois", 0)) > 0
		"poisson":
			return int(st.get("poissons", 0)) > 0
		"insecte":
			return int(st.get("insectes", 0)) > 0
		"fouille":
			return int(st.get("fouilles", 0)) > 0
		"poser":
			return int(st.get("poses", 0)) > 0
		"modeler":
			return int(st.get("modelages", 0)) > 0
		"maison":
			return int(Jeu.state.world.maison.niveau) > 1
		"voisin":
			return Residents.count() > 0
		"vehicule":
			return not Vehicules.owned().is_empty()
		"don":
			return Jeu.state.musee.size() >= 5
		"boutique", "musee", "couture":
			for b in Jeu.state.world.batiments:
				if Jeu.state.world.batiments[b].b == id:
					return true
	return false


static func next() -> String:
	## Première étape qui reste à faire, ou « » quand tout est découvert.
	for p: Array in PAS:
		if not store().has(p[0]):
			return p[0]
	return ""


static func done_count() -> int:
	return PAS.filter(func(p: Array) -> bool: return store().has(p[0])).size()


static func goal_text() -> String:
	if not Settings.get_v("guide") or not Jeu.flag("rencontre_aubin"):
		return ""
	var id := next()
	for p: Array in PAS:
		if p[0] == id:
			return p[1]
	return ""


func load_world() -> void:
	## Partie commencée avant l'arrivée du guide : ce qui est déjà fait se coche sans cérémonie.
	if Jeu.away() or not store().is_empty() or not Jeu.flag("rencontre_aubin"):
		return
	for p: Array in PAS:
		if ok(p[0]):
			store()[p[0]] = Clock.day


func tick(delta: float) -> void:
	_t += delta
	if _t < 0.6:
		return
	_t = 0.0
	if Jeu.away() or not Jeu.flag("rencontre_aubin") or Jeu.state.get("vitrine", false):
		return
	for p: Array in PAS:
		if not store().has(p[0]) and ok(p[0]):
			store()[p[0]] = Clock.day
			Jeu.earn(SONGES)
			Jeu.gain(ECLATS)
			var after := next()
			var l := [[Style.icon("songe"), "%d songes" % SONGES]]
			for q: Array in PAS:
				if q[0] == after:
					l.append([icon_of(after), "Ensuite : %s" % String(q[1]).to_lower()])
			main.news.push("Premiers pas : %s" % String(p[1]).to_lower(), icon_of(p[0]), l, Style.MENTHE)
			main._refresh_goal()
			return
