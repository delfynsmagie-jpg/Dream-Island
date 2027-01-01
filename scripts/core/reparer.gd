class_name Reparer
extends RefCounted
## Une partie abîmée ou bricolée se répare avant d'être jouée : ce qui n'est pas du bon genre s'en va, tout le reste est gardé. Une partie
## saine n'est jamais touchée (l'essai « t_parties_abimees » le vérifie).

## ce que contient chaque liste ou chaque boîte : d une boîte, n un nombre, s un texte, b vrai ou faux
const CONTENU := {"habitants": "d", "collection": "d", "courrier": "d", "chute": "s", "outfits": "s", "outils": "s", "recettes": "s", "seen_items": "s", "styles": "s",
	"friends": "n", "musee": "n", "quests": "s", "stats": "n", "succes": "n", "flags": "bn", "pos": "n"}
## les choses posées dans le monde -> le champ qui dit ce que c'est
const CHOSES := {"arbres": "t", "buissons": "t", "rochers": "t", "fleurs": "t", "poses": "i", "batiments": "b", "ponts": "s"}


static func num(v: Variant, or_: int) -> int:
	return int(v) if v is int or v is float or v is bool else or_


static func box(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _kind(v: Variant) -> String:
	if v is Dictionary:
		return "d"
	if v is String:
		return "s"
	if v is bool:
		return "b"
	return "n" if v is int or v is float else "?"


static func mend(d: Dictionary) -> void:
	for k: String in CONTENU:
		var v: Variant = d.get(k)
		if v is Array:
			d[k] = (v as Array).filter(func(x: Variant) -> bool: return _kind(x) in CONTENU[k])
		elif v is Dictionary:
			for id: Variant in (v as Dictionary).keys():
				if not _kind(v[id]) in CONTENU[k]:
					v.erase(id)
	if d.get("pos") is Array and (d.pos as Array).size() == 1:
		d.pos = []
	if d.get("look") is Dictionary and not (d.look as Dictionary).is_empty():
		var right := Avatar.default_look()
		for k: Variant in (d.look as Dictionary).keys():
			if right.has(k) and typeof(d.look[k]) != typeof(right[k]) and not (_kind(d.look[k]) == "n" and _kind(right[k]) == "n"):
				d.look[k] = right[k]
	world(box(d.get("world")))


static func world(w: Dictionary) -> void:
	for list: String in CHOSES:
		if w.get(list) is Dictionary:
			things(w[list], CHOSES[list])
	var B: Dictionary = Db.ile.maison
	if w.get("batiments") is Dictionary and not w.has("creatif") and not (w.batiments as Dictionary).values().any(func(o: Dictionary) -> bool: return o.b == "maison"):
		w.batiments["maison"] = {"b": "maison", "x": B.x, "z": B.z, "r": B.rot, "j": 0}      # on ne reste jamais sans maison, sauf sur une île créative
	for list: String in ["betes", "annexes"]:
		for id: Variant in box(w.get(list)).keys():
			if not w[list][id] is Dictionary:
				w[list].erase(id)
	var rooms := box(box(w.get("maison")).get("pieces"))
	for k: Variant in rooms.keys():
		if not rooms[k] is Dictionary:
			rooms.erase(k)
		elif rooms[k].has("poses"):
			if rooms[k].poses is Dictionary:
				things(rooms[k].poses, "i")
			else:
				rooms[k].poses = {}


static func things(l: Dictionary, what: String) -> void:
	## Chaque chose a un nom connu et une place : sinon, elle s'en va.
	for id: Variant in l.keys():
		var o: Variant = l[id]
		if not id is String or not o is Dictionary or not o.get(what) is String or _kind(o.get("x")) != "n" or _kind(o.get("z")) != "n":
			l.erase(id)
		elif what == "b" and not Db.batiments.has(o.b):
			l.erase(id)
		else:
			for k: String in ["r", "s", "v", "h", "j", "c", "l", "y"]:
				# « s » : la taille d'un arbre, mais, pour un objet posé, le nom du meuble qui le porte
				if k != what and o.has(k) and _kind(o[k]) != ("s" if k == "s" and what == "i" else "n"):
					o.erase(k)
			if what in ["i", "b", "t"] and what != "t" and not o.has("r"):
				o["r"] = 0.0
