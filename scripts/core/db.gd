extends Node
## Base de contenu : tout ce qui n'est pas du code vit dans des fichiers JSON du dossier data/.
## Ajouter un objet, un vêtement ou un dialogue ne demande donc pas de modifier les systèmes.

var wardrobe := {}
var habitants := {}
var items := {}
var dialogues := {}

var _wardrobe_by_id := {}


func _enter_tree() -> void:
	reload()


func reload() -> void:
	wardrobe = read_json("res://data/wardrobe.json")
	habitants = read_json("res://data/habitants.json")
	items = read_json("res://data/objets.json")
	dialogues = read_json("res://data/dialogues.json")
	_wardrobe_by_id.clear()
	for it in wardrobe["items"]:
		_wardrobe_by_id[it.id] = it


func wardrobe_item(id: String) -> Dictionary:
	return _wardrobe_by_id.get(id, {})


func item_name(id: String) -> String:
	return items[id].nom if items.has(id) else id


func wardrobe_slot(slot: String) -> Array:
	return wardrobe["items"].filter(func(it): return it.slot == slot)


func read_json(path: String) -> Variant:
	var txt := FileAccess.get_file_as_string(path)
	var v = JSON.parse_string(txt)
	assert(v != null, "Fichier de données illisible : " + path)
	return v
