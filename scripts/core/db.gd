extends Node
## Base de contenu : tout ce qui n'est pas du code vit dans des fichiers JSON du dossier data/.
## Ajouter un objet, un vêtement, une recette ou un dialogue ne demande donc pas de modifier les systèmes.

var wardrobe := {}
var habitants := {}
var items := {}                      ## tout ce qui se range : objets, meubles, plants de fleurs, trouvailles
var dialogues := {}
var ile := {}                        ## disposition d'origine de l'île principale
var styles := {}                     ## styles de meubles
var fleurs := {}                     ## espèces de fleurs, couleurs et croisements
var recettes := {}                   ## objet fabriqué -> {mat, niv, n, lieu}
var batiments := {}
var niveaux := []
var cles := {}                        ## système -> niveau qui l'ouvre

var _wardrobe_by_id := {}
var _icons := {}


func _enter_tree() -> void:
	reload()


func reload() -> void:
	wardrobe = read_json("res://data/wardrobe.json")
	habitants = read_json("res://data/habitants.json")
	dialogues = read_json("res://data/dialogues.json")
	ile = read_json("res://data/ile.json")
	fleurs = read_json("res://data/fleurs.json")
	batiments = read_json("res://data/batiments.json")
	var nv: Dictionary = read_json("res://data/niveaux.json")
	niveaux = nv.liste
	cles = nv.cles
	_wardrobe_by_id.clear()
	for it in wardrobe["items"]:
		_wardrobe_by_id[it.id] = it
	items = read_json("res://data/objets.json")
	_furniture()
	_flower_plants()
	_recipes()


func _furniture() -> void:
	var m: Dictionary = read_json("res://data/meubles.json")
	styles = m.styles
	for id in m.objets:
		var it: Dictionary = m.objets[id]
		it["type"] = "meuble"
		it["valeur"] = maxi(1, int(it.prix) / 4)
		if not it.has("mesh"):
			it["mesh"] = id
		if it.glb not in ["decors", "interieur"]:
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


func _recipes() -> void:
	recettes = read_json("res://data/recettes.json")
	for id in items:
		var it: Dictionary = items[id]
		if it.type == "meuble":
			recettes[id] = {"mat": it.recette, "niv": it.niv, "n": 1, "lieu": "etabli"}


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
	if id in ["fibre", "argile", "ble", "bois_flotte", "poussiere_etoile", "minerai", "engrais"]:
		return ("de l'" if n.left(1).to_lower() in "aàâeéèêiîoôuûh" else ("de la " if it.genre == "f" else "du ")) + small
	return ("une " if it.get("genre", "m") == "f" else "un ") + small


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
		return 0 if int(it.niv) < 6 else (1 if int(it.niv) < 11 else 2)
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
