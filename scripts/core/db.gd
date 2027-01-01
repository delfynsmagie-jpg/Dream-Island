extends Node
## Base de contenu : tout ce qui n'est pas du code vit dans des fichiers JSON du dossier data/.
## Ajouter un objet, un vêtement, une recette ou un dialogue ne demande donc pas de modifier les systèmes.

## Celles dont on dit « elle » : « Brume est rentrée », « retourne la voir ». Les phrases qu'elles disent s'accordent déjà.
const ELLES := ["brume", "neree", "kaki", "clapotine", "aurore", "lyra", "celestine", "praline", "nimbus", "truffe", "biscotte", "cannelle", "garance",
	"eglantine", "ondine", "safran", "bergamote", "braise", "myrtille", "grenadine", "mimosa", "escarbille"]

var wardrobe := {}
var habitants := {}
var hotes := {}                      ## ceux qui nous accueillent dans les lieux à part (piste, vaisseau, nuages)
var items := {}                      ## tout ce qui se range : objets, meubles, plants de fleurs, trouvailles
var dialogues := {}
var ile := {}                        ## disposition d'origine de l'île principale
var styles := {}                     ## styles de meubles
var fleurs := {}                     ## espèces de fleurs, couleurs et croisements
var secretes := {}                   ## recettes à découvrir -> {r: rareté, s: source, mot}
var recettes := {}                   ## objet fabriqué -> {mat, niv, n, lieu}
var batiments := {}
var points := {}                     ## bâtiments : dimensions, portes, lumières, couleurs (mesurées sur les modèles)
var props := {}                      ## aménagement des lieux publics : dimensions
var papiers := {}                    ## papiers peints et revêtements de sol
var interieurs := {}                 ## plans des lieux publics
var vehicules := {}                  ## trottinette, vélo, rollers, skateboard
var betes := {}                      ## compagnons et bêtes de la ferme : espèces, couleurs, goûts
var motifs := {}                       ## palettes et dessins tout prêts du carnet à dessin
var grotte := {}                       ## salles de la grotte : dimensions, couleurs, lumières, récoltes et mécanismes
var evenements := {}                 ## fêtes de l'année
var missions := {}                   ## histoires des habitants, demandes et objectifs
var feuilletons := {}                ## les histoires entre habitants : brouilles, surprises, mariage
var succes := {}
var objectifs := {}                  ## petites idées du jour et de la semaine
var collections := {}
var village := {}                    ## place des magasins et tracé des rues sur une île neuve
var village_avant := {}              ## l'ancien plan (0.8.1 à 0.9), pour reconnaître ce qui en vient dans une partie commencée
var ville := {}                      ## Belle-Étoile : ce qui lui est propre
var livres := {}                     ## livres de la bibliothèque
var cultures := {}                   ## légumes : jours de croissance, récolte, saisons préférées
var quiz := []                       ## les questions du grand quiz, en ville : {q, r: [bonne, trois autres], n: difficulté}
var niveaux := []
var sommets := []                    ## titres des niveaux qui suivent le trentième
var questions := {}                  ## celles des habitants difficiles : qui -> {intro, manches…}
var cles := {}                        ## système -> niveau qui l'ouvre
var telephone := {}                  ## messages, appels, blagues et petits papiers du téléphone

var _wardrobe_by_id := {}
var _icons := {}


func _enter_tree() -> void:
	reload()


func reload() -> void:
	wardrobe = read_json("res://data/wardrobe.json")
	habitants = read_json("res://data/habitants.json")
	var more: Dictionary = read_json("res://data/villageois.json")     # visiteurs de la semaine et magasin de véhicules
	habitants.merge(more.fiches)
	ville = read_json("res://data/ville.json")                         # la grande ville : lieux, habitants, paroles
	habitants.merge(ville.fiches)
	var ciel: Dictionary = read_json("res://data/ciel.json")           # le Monde des Nuages : sa boutique et ceux d'en haut
	habitants.merge(ciel.fiches)
	var cimes: Dictionary = read_json("res://data/cimes.json")         # les deux îles du bout du monde : Escarbille, Grésil et leurs questions
	habitants.merge(cimes.fiches)
	questions = cimes.questions
	telephone = read_json("res://data/telephone.json")
	for w: String in ELLES:
		habitants[w]["genre"] = "f"
	var looks: Dictionary = read_json("res://data/habitants_apparence.json")
	for id in looks:
		habitants[id].merge(looks[id], true)
	dialogues = read_json("res://data/dialogues.json")
	feuilletons = read_json("res://data/feuilletons.json")
	ile = read_json("res://data/ile.json")
	village = read_json("res://data/village.json")
	village_avant = read_json("res://data/village_avant.json")
	fleurs = read_json("res://data/fleurs.json")
	batiments = read_json("res://data/batiments.json")
	batiments.merge(more.batiments)
	batiments.merge(ville.batiments)
	batiments.merge(ciel.batiments)
	batiments.merge(cimes.batiments)
	points = read_json("res://data/batiments_points.json")
	props = read_json("res://data/props.json")
	papiers = read_json("res://data/papiers.json")
	interieurs = read_json("res://data/interieurs.json")
	interieurs.merge(more.interieurs)
	interieurs.merge(ville.interieurs)
	interieurs.merge(ciel.interieurs)
	interieurs.merge(cimes.interieurs)
	var nv: Dictionary = read_json("res://data/niveaux.json")
	niveaux = nv.liste
	sommets = nv.sommets
	cles = nv.cles
	_wardrobe_by_id.clear()
	for it in wardrobe["items"]:
		_wardrobe_by_id[it.id] = it
	evenements = read_json("res://data/evenements.json")
	missions = read_json("res://data/missions.json")
	missions.histoires.merge(more.histoires)
	missions.histoires.merge(ville.histoires)
	missions.histoires.merge(ciel.histoires)
	missions.histoires.merge(cimes.histoires)
	cultures = read_json("res://data/cultures.json")
	quiz = read_json("res://data/quiz_ville.json")
	succes = read_json("res://data/succes.json")
	objectifs = read_json("res://data/objectifs.json")
	collections = read_json("res://data/collections.json")
	livres = read_json("res://data/livres.json")
	vehicules = read_json("res://data/vehicules.json")
	betes = read_json("res://data/compagnons.json")
	hotes = read_json("res://data/hotes.json")
	grotte = read_json("res://data/grotte.json")
	motifs = read_json("res://data/motifs.json")
	_expand_talks(read_json("res://data/bavardages.json"))
	_expand_talks(more.paroles)
	_expand_talks(ville.paroles)
	_expand_talks(ciel.paroles)
	_expand_talks(cimes.paroles)
	for who: String in feuilletons.apres:       # ce qu'ils racontent une fois mariés
		for k in (feuilletons.apres[who] as Array).size():
			(dialogues[who].conversations as Array).append(_chain("%s_noces%d" % [who, k], [feuilletons.apres[who][k]], {"drapeau": "conte_noces_fini"}, 0, false, {}, true))
	items = read_json("res://data/objets.json")
	items.merge(read_json("res://data/faune.json"))
	for t in fleurs:
		items[t]["saisons"] = fleurs[t].saisons
	_furniture()
	_flower_plants()
	_plants_and_rocks()
	_recipes()
	_garden_levels()


func _garden_levels() -> void:
	## Ce que chaque niveau apporte au potager, ajouté à la liste de ses nouveautés.
	for l in range(2, niveaux.size() + 1):
		var names := PackedStringArray()
		for id: String in cultures:
			if int(cultures[id].niv) == l:
				names.append(String(cultures[id].nom).to_lower())
		for id: String in items:
			if items[id].get("cat", "") == "potager" and int(items[id].niv) == l:
				names.append(String(items[id].nom).to_lower())
		if not names.is_empty():
			niveaux[l - 1].gains.append({"i": "champ", "t": "Au potager : " + ", ".join(names)})


func _expand_talks(all: Dictionary) -> void:
	## Déplie les paroles écrites en court (« texte|expression|geste ») en conversations complètes.
	for who: String in all:
		var b: Dictionary = all[who]
		if not b.get("ajout", false):
			dialogues[who] = {"conversations": [], "salut": b.salut, "aurevoir": b.aurevoir, "cadeau": b.cadeau, "dort": b.dort}
		var d: Dictionary = dialogues[who]
		var list: Array = d.conversations
		for k in ["demande", "merci_demande", "boutique", "fete", "fete_joueur", "lettres", "rester"]:
			d[k] = b.get(k, {} if k == "lettres" else [])
		if b.has("rencontre"):
			list.append(_chain("rencontre_" + who, b.rencontre, {"sans_drapeau": "rencontre_" + who}, 100, true, {"drapeau": "rencontre_" + who, "amitie": 5}))
			for i in b.attente.size():
				list.append(_chain("%s_attente%d" % [who, i], [b.attente[i]], {"etat": "tente"}, 0, false, {}, true))
			list.append(_menu(who))
		if b.has("emmenage"):
			list.append(_chain("emmenage_" + who, b.emmenage, {"etat": "installe", "sans_drapeau": "emmenage_" + who}, 90, true, {"drapeau": "emmenage_" + who, "amitie": 10}))
		list.append(_chain("fete_" + who, b.fete, {"anniversaire": true, "sans_jour": "fete_" + who}, 80, false, {"jour": "fete_" + who}))
		list.append(_chain("fetej_" + who, b.fete_joueur, {"mon_anniversaire": true, "sans_jour": "fetej_" + who}, 85, false, {"jour": "fetej_" + who, "amitie": 3}))
		var papotes: Array = b.papotes
		for i in papotes.size():
			var p = papotes[i]
			var t: Array = p.t if p is Dictionary else (p if p is Array else [p])
			list.append(_chain("%s_p%d" % [who, i], t, p.get("si", {}) if p is Dictionary else {}, 0, false, {}, true))
		for h in [3, 5]:
			if b.has("coeur%d" % h):
				list.append(_chain("%s_coeur%d" % [who, h], b["coeur%d" % h], {"coeurs": h}, 0, true, {"amitie": 6}, true))


static func _line(raw: String) -> Dictionary:
	var p := raw.split("|")
	var n := {"dit": p[0], "expr": p[1] if p.size() > 1 else "content"}
	if p.size() > 2:
		n["anim"] = p[2]
	return n


static func _chain(id: String, lines: Array, si: Dictionary, prio: int, once: bool, effects: Dictionary, papote := false) -> Dictionary:
	## Une suite de répliques sans choix ; les effets s'appliquent à la dernière.
	var nodes := {}
	for i in lines.size():
		var n := _line(lines[i])
		if i < lines.size() - 1:
			n["suite"] = "l%d" % (i + 1)
		else:
			n["effets"] = effects
		nodes["debut" if i == 0 else "l%d" % i] = n
	return {"id": id, "priorite": prio, "si": si, "une_fois": once, "papote": papote, "noeuds": nodes}


static func _menu(_who: String) -> Dictionary:
	return {"id": "menu", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {
		"debut": {"dit": "{salut}", "expr": "content", "suite": "q"},
		"q": {"dit": "{quoi}", "expr": "content", "choix": [{"t": "Papoter", "vers": "action:papote"}, {"t": "Offrir quelque chose", "vers": "action:cadeau"}, {"t": "À bientôt", "vers": "fin"}]},
		"fin": {"dit": "{aurevoir}", "expr": "content", "anim": "wave"},
	}}


func _furniture() -> void:
	var m: Dictionary = read_json("res://data/meubles.json")
	styles = m.styles
	for id in m.objets:
		var it: Dictionary = m.objets[id]
		it["type"] = "meuble"
		it["valeur"] = 0 if it.has("exclu") else maxi(1, int(it.prix) / 4)     # une pièce unique ne se vend pas
		if not it.has("mesh"):
			it["mesh"] = id
		if String(it.glb).begins_with("@"):
			it["glb"] = String(it.glb).trim_prefix("@")      # modèle rangé ailleurs que chez les meubles
		elif it.glb not in ["decors", "interieur"]:
			it["glb"] = "meubles_" + String(it.glb)
		items[id] = it


func _flower_plants() -> void:
	## Chaque couleur de chaque fleur existe en plant, à replanter où l'on veut.
	for t in fleurs:
		var f: Dictionary = fleurs[t]
		for c in f.couleurs.size():
			var rare: bool = c >= 4
			items["fl_%s_%d" % [t, c]] = {
				"nom": "%s %s" % [f.nom, f.couleurs[c][0]], "type": "plant", "genre": f.genre,
				"valeur": [12, 45, 140][0 if not rare else (2 if c == 6 else 1)], "mesh": "fleur_" + t, "glb": "fleurs",
				"fleur": t, "c": c, "couleur": f.couleurs[c][1],
				"desc": "Un plant avec ses racines, prêt à changer de jardin." if not rare else "Une couleur née d'une rencontre entre deux fleurs.",
			}


func _plants_and_rocks() -> void:
	## Buissons et rochers : on peut les ranger dans la réserve et les replacer ailleurs.
	for d in [["buisson", "Buisson", "Un ami rond et feuillu.", 60], ["buisson_fleuri", "Buisson fleuri", "Il s'est mis sur son trente et un.", 90], ["buisson_baies", "Buisson à baies", "Les oiseaux en gardent l'adresse secrète.", 90]]:
		items["nat_" + d[0]] = {"nom": d[1], "type": "plant", "genre": "m", "valeur": d[3] / 4, "prix": d[3], "mesh": d[0], "glb": "plantes", "nature": "buisson", "t": d[0], "c": 0, "desc": d[2]}
	for k in 3:
		items["nat_rocher%d" % (k + 1)] = {"nom": "Rocher", "type": "plant", "genre": "m", "valeur": 20, "prix": 120, "mesh": "rocher%d" % (k + 1), "glb": "plantes", "nature": "rocher", "t": "rocher%d" % (k + 1), "c": 0, "desc": "Lourd, mais très conciliant."}


func _recipes() -> void:
	recettes = read_json("res://data/recettes.json")
	for id in items:
		var it: Dictionary = items[id]
		if it.type == "meuble" and not it.has("exclu"):
			recettes[id] = {"mat": it.recette, "niv": it.niv, "n": 1, "lieu": "etabli"}
	secretes = read_json("res://data/recettes_secretes.json")


func rarity_of(recipe: String) -> int:
	## Rareté d'une recette : 0 commune, 1 peu commune, 2 rare, 3 très rare.
	if secretes.has(recipe):
		return int(secretes[recipe].r)
	var n := int(recettes[recipe].niv)
	return 0 if n <= 4 else (1 if n <= 7 else 2)


func wardrobe_item(id: String) -> Dictionary:
	return _wardrobe_by_id.get(id, {})


func item_name(id: String) -> String:
	return items[id].nom if items.has(id) else id


func with_article(id: String) -> String:
	## « une pomme », « un caillou », « des bûches ».
	var it: Dictionary = items.get(id, {})
	if it.is_empty():
		return id
	var n: String = it.nom
	var small := n.left(1).to_lower() + n.substr(1)
	if it.get("pluriel", false):
		return "des " + small
	if id in ["fibre", "argile", "ble", "bois_flotte", "poussiere_etoile", "minerai", "engrais", "farine", "sucre", "huile_tournesol", "coulis_tomate", "coton", "tissu", "pop_corn", "jus_pasteque"]:
		return ("de l'" if n.left(1).to_lower() in "aàâeéèêiîoôuûh" else ("de la " if it.genre == "f" else "du ")) + small
	return ("une " if it.get("genre", "m") == "f" else "un ") + small


func giftable(id: String) -> bool:
	## Tout s'offre, sauf les outils et le sac.
	return items.has(id) and items[id].type not in ["outil", "amelioration"]


func price(id: String) -> int:
	## Prix d'achat : fixé dans la fiche, sinon quatre fois la valeur de revente.
	var it: Dictionary = items[id]
	return int(it.get("prix", int(it.valeur) * 4))


func rarity(id: String) -> int:
	## 0 commun, 1 peu commun, 2 rare, 3 étoilé.
	var it: Dictionary = items.get(id, {})
	if it.has("rarete"):
		return int(it.rarete)
	if it.get("type", "") == "meuble":
		if it.recette.has("poussiere_etoile"):
			return 3
		return 0 if int(it.niv) < 4 else (1 if int(it.niv) < 7 else 2)
	if it.get("type", "") == "plant":
		return 0 if int(it.c) < 4 else (3 if int(it.c) == 6 else 2)
	var v := int(it.get("valeur", 0))
	return 0 if v < 30 else (1 if v < 80 else (2 if v < 200 else 3))


func icon(id: String) -> Texture2D:
	## Vignette d'un objet (chargée une seule fois).
	if not _icons.has(id):
		var p := "res://assets/icons/objets/%s.png" % id
		_icons[id] = load(p) if ResourceLoader.exists(p) else load("res://assets/icons/etoile.png")
	return _icons[id]


func wardrobe_slot(slot: String) -> Array:
	return wardrobe["items"].filter(func(it): return it.slot == slot)


func read_json(path: String) -> Variant:
	var txt := FileAccess.get_file_as_string(path)
	var v = JSON.parse_string(txt)
	assert(v != null, "Fichier de données illisible : " + path)
	return v
