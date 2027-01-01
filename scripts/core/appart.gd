class_name Appart
extends RefCounted
## L'appartement des Hauts-de-Forme. Il est au joueur, pas à son île : il le garde partout, et l'on ne le visite qu'en ville.
## Une visite est une copie remise au propre : on y regarde, on s'y assoit, et l'on n'y change rien.

const LIEU := "appart"
const PRIX := 6000
const PLACES := 120                  ## autant de meubles que dans une pièce de la maison
const CADEAUX := [[0, "paillasson_dore"], [10, "palmier_palace"], [22, "lustre_pied"]]      ## autant de meubles posés, et le concierge offre ceci
const PORTES := ["Ouverte", "On sonne", "Fermée"]
const TEMOIN := "temoin"

static var here := false             ## est-on dans un appartement, en ce moment ?
static var host := ""                ## chez qui l'on est : « moi », « temoin », ou le numéro d'un joueur
static var name_ := ""               ## et son nom
static var copy := {}                ## sa fiche, pendant une visite


static func store() -> Dictionary:
	return Jeu.state.get("appart", {})


static func owned() -> bool:
	return not store().is_empty()


static func buy() -> bool:
	if owned() or not Jeu.spend(PRIX):
		return false
	Jeu.state["appart"] = {"n": 1000, "marque": "a", "papier": 9, "sol": 8, "porte": 0, "cadeaux": 0, "coeurs": 0, "poses": {}, "amis": {}}
	Jeu.stat("apparts")
	Jeu.gain(40)
	return true


static func mine() -> bool:
	## Est-on chez soi, en ce moment ?
	return host == "moi"


static func sheet() -> Dictionary:
	## Les papiers, le sol et les meubles de l'appartement que l'on a sous les yeux.
	return store() if mine() else copy


static func show_flat() -> Dictionary:
	## L'appartement témoin : meublé par le concierge, pour donner envie.
	var d := {}
	var l: Array = Vitrine.PIECES.salon.m
	for k in l.size():
		var r := {"i": l[k][0], "x": l[k][1], "z": l[k][2], "r": l[k][3], "v": int(l[k][4]) if l[k].size() > 4 else 0}
		if l[k].size() > 5:
			r["h"] = l[k][5]
		d["t%d" % k] = r
	return {"papier": Vitrine.PIECES.salon.papier, "sol": Vitrine.PIECES.salon.sol, "poses": d}


static func plan() -> Dictionary:
	return {"taille": "M" if host == TEMOIN else "L", "libre": mine(), "retour": "hauts_forme", "mot": "Reprendre l'ascenseur", "fenetres": [[180.0, 0], [118.0, 0], [242.0, 0]] if host != TEMOIN else [[180.0, 0]],
		"portes": [], "teintes": ["#8e2f4a", "#c79a6b", "#ffd45e"], "rideaux": "#c4566f"}


static func count() -> int:
	return store().get("poses", {}).size()


static func gift() -> String:
	## Le cadeau que le concierge nous doit, ou « ».
	if not owned():
		return ""
	var k := int(store().get("cadeaux", 0))
	return CADEAUX[k][1] if k < CADEAUX.size() and count() >= int(CADEAUX[k][0]) else ""


static func take_gift() -> String:
	var id := gift()
	if id != "":
		store()["cadeaux"] = int(store().get("cadeaux", 0)) + 1
		Jeu.add_item(id, 1, true)
	return id


# --- une fiche qui voyage ------------------------------------------------------------------------------------------------------------------------

static func _names() -> Array:
	## Les meubles, dans le même ordre sur tous les téléphones qui ont la même version.
	var l := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == "meuble")
	l.sort()
	return l


static func pack(s: Dictionary) -> PackedByteArray:
	## Quinze octets par meuble : deux kilos au plus pour un appartement plein.
	var names := _names()
	var ids: Array = s.poses.keys().slice(0, PLACES)
	var b := PackedByteArray()
	b.resize(3 + ids.size() * 15)
	b[0] = clampi(int(s.papier), 0, 255)
	b[1] = clampi(int(s.sol), 0, 255)
	b[2] = ids.size()
	for k in ids.size():
		var o: Dictionary = s.poses[ids[k]]
		var at := 3 + k * 15
		b.encode_u16(at, maxi(0, names.find(o.i) + 1))
		b.encode_s16(at + 2, clampi(roundi(float(o.x) * 100.0), -3000, 3000))
		b.encode_s16(at + 4, clampi(roundi(float(o.z) * 100.0), -3000, 3000))
		b.encode_u16(at + 6, roundi(fposmod(float(o.r), 360.0) * 10.0))
		b[at + 8] = clampi(int(o.get("v", 0)), 0, 255)
		b.encode_s16(at + 9, clampi(roundi(float(o.get("h", 0.0)) * 100.0), 0, 1000))
		b[at + 11] = 1 if o.get("off", false) else 0
		b[at + 12] = ids.find(o.get("s", "")) + 1 if o.get("s", "") in ids else 0
		b.encode_u16(at + 13, 0)
	return b


static func unpack(v: Variant) -> Dictionary:
	## La fiche reçue, remise au propre. Vide si elle ne ressemble à rien.
	if not v is PackedByteArray:
		return {}
	var b: PackedByteArray = v
	if b.size() < 3 or b[2] > PLACES or b.size() != 3 + b[2] * 15:
		return {}
	var names := _names()
	var d := {}
	for k in b[2]:
		var at := 3 + k * 15
		var i := b.decode_u16(at) - 1
		if i < 0 or i >= names.size():
			continue
		var it: Dictionary = Db.items[names[i]]
		if it.lieu == "dehors":
			continue
		var o := {"i": names[i], "x": clampf(b.decode_s16(at + 2) * 0.01, -6.0, 6.0), "z": clampf(b.decode_s16(at + 4) * 0.01, -6.0, 6.0), "r": b.decode_u16(at + 6) * 0.1, "v": b[at + 8], "h": clampf(b.decode_s16(at + 9) * 0.01, 0.0, 3.0)}
		if b[at + 11] == 1:
			o["off"] = true
		if b[at + 12] > 0 and b[at + 12] <= b[2] and b[at + 12] != k + 1:
			o["s"] = "v%d" % (b[at + 12] - 1)
		d["v%d" % k] = o
	for id: String in d:
		if d[id].has("s") and not d.has(d[id].s):
			d[id].erase("s")
	return {"papier": clampi(b[0], 0, Db.papiers.papiers.size() - 1), "sol": clampi(b[1], 0, Db.papiers.sols.size() - 1), "poses": d}


static func clean(s: Variant) -> Dictionary:
	## Un appartement relu dans une sauvegarde : tout ce que le jeu ne connaît plus part à la réserve.
	if not s is Dictionary or s.is_empty():
		return {}
	var o: Dictionary = s
	for k: String in ["n", "papier", "sol", "porte", "cadeaux", "coeurs"]:
		o[k] = Reparer.num(o.get(k), {"n": 1000}.get(k, 0))
	o["marque"] = "a"
	o["porte"] = clampi(o.porte, 0, 2)
	if not o.get("poses") is Dictionary:
		o["poses"] = {}
	for id: Variant in (o.poses as Dictionary).keys():
		var p: Variant = o.poses[id]
		if not p is Dictionary or not p.get("i") is String or not Db.items.has(p.i) or not [p.get("x"), p.get("z"), p.get("r", 0)].all(func(v: Variant) -> bool: return v is int or v is float):
			o.poses.erase(id)
	if not o.get("amis") is Dictionary:
		o["amis"] = {}
	return o
