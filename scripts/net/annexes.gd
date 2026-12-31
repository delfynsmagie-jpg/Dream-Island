class_name Annexes
extends RefCounted
## Les petites vies de l'île que tout le monde voit pareil : poneys et petits de l'écurie, animaux de la réserve, mangeoire, portes et lumières
## des boutons. Une seule section dans Jeu.monde, clé par clé, qui voyage comme le reste de l'île (voir Rustine).
##   poney:0…2  {c robe, n nom, a amitié, m dernier repas, r repas de ce tour, b dernier coup de brosse, k dernière caresse}
##   petit:0…1  {e espèce, c robe, n nom, r biberons bus, m dernier biberon}
##   sauvage:<espèce>  {j arrivée, a confiance, k dernière caresse}
##   mangeoire  {q ce qu'elle contient, m tour où on l'a remplie, n repas donnés en tout}

const PONEYS := 3
const PETITS := 2


static func store() -> Dictionary:
	return Jeu.monde.get_or_add("annexes", {})


static func keys_of(prefix: String) -> Array:
	var out := store().keys().filter(func(k: String) -> bool: return k.begins_with(prefix))
	out.sort()
	return out


static func free_key(prefix: String, most: int) -> String:
	for i in most:
		if not store().has(prefix + str(i)):
			return prefix + str(i)
	return ""


static func _name(v: Variant) -> String:
	var n := Protocole.text(v, Compagnons.NAME_MAX)
	return n if n != "" and Filtre.refuse(n) == "" else "Sans nom"


static func clean(k: String, v: Variant) -> Variant:
	## Une ligne reçue d'un autre téléphone, remise au propre, ou rien.
	if not v is Dictionary:
		return null
	var what := k.get_slice(":", 0)
	var which := k.get_slice(":", 1)
	var out := {}
	match what:
		"poney":
			if not which.is_valid_int() or int(which) not in range(PONEYS):
				return null
			out = {"c": Protocole.num(v.get("c"), 0, 15), "n": _name(v.get("n"))}
		"petit":
			if not which.is_valid_int() or int(which) not in range(PETITS) or not v.get("e") in Ecurie.PETITS:
				return null
			out = {"e": String(v.e), "c": Protocole.num(v.get("c"), 0, 15), "n": _name(v.get("n"))}
		"sauvage":
			if not Reserve.ESPECES.has(which):
				return null
		"mangeoire":
			if k != "mangeoire" or not v.get("i") is String or not Db.items.has(v.i):
				return null
			out = {"i": String(v.i)}
		_:
			return null
	for f: String in ["a", "m", "r", "b", "k", "j", "q", "n"]:
		if v.has(f) and not out.has(f):
			out[f] = Protocole.num(v[f], 0, 999999)
	return out


static func fair(old: Variant, new_: Variant, right: int) -> bool:
	## Un invité regarde et caresse ; il ne nourrit, n'accueille et ne renomme qu'avec le droit de construire.
	return new_ is Dictionary and right >= Protocole.Droit.CONSTRUIRE and (old == null or (old as Dictionary).get("e", "") == (new_ as Dictionary).get("e", ""))
