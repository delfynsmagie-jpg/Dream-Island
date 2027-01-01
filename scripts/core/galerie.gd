class_name Galerie
extends RefCounted
## La Galerie des Merveilles : ce qu'elle propose, et ce qui est à nous.
##
## Ce que l'on a payé n'est écrit dans aucune partie : c'est rangé à côté (user://galerie.json) et cela sert dans toutes nos îles. Ce
## fichier ne vaut que par le reçu du serveur, qui est signé : changé à la main, il ne donne plus rien. Les vêtements et les effets sont
## dans le dressing partout ; chaque île reçoit une fois son exemplaire des meubles et des compagnons ; un pack de piécettes se verse
## une seule fois, dans une seule partie.
##
## À côté : {secret, recu, signature, verses: {achat: quand}}. Dans la partie : Jeu.state.galerie = {recus: {article: 1}, verses:
## {achat: 1}, partis: {article: compagnon}}.

const PATH := "user://galerie.json"

static var path := PATH              ## les essais ont le leur
static var key := "?"                ## clé publique du serveur (data/serveur.json). Vide : la caisse n'a pas encore ouvert
static var prices := {}              ## article -> prix écrit par Google, dans la monnaie du joueur

static var _data := {}
static var _by := {}
static var _wear := {}               ## vêtement -> article qui le contient
static var _men: Array = []          ## le même catalogue, vu par un homme
static var _by_men := {}
static var _mine := {}
static var _open := false
static var _got := {"articles": {}, "packs": []}      ## ce que dit le reçu, une fois sa signature vérifiée


# --- ce que l'on y trouve --------------------------------------------------------------------------------------------------

static func data() -> Dictionary:
	if _data.is_empty():
		_data = Db.read_json("res://data/galerie.json")
		for a: Dictionary in _data.articles:
			_by[a.id] = a
			for w: String in a.get("tenue", []) + a.get("homme", {}).get("tenue", []):
				_wear[w] = a.id
			var m: Dictionary = a.merged(a.homme, true) if a.has("homme") else a
			_men.append(m)
			_by_men[a.id] = m
	return _data


static func all() -> Array:
	## Tout le catalogue. Deux articles ont une version pour homme : un seul achat donne les deux.
	return data().articles if Jeu.corps() != "h" else _men_ready()


static func _men_ready() -> Array:
	data()
	return _men


static func fiche(id: String) -> Dictionary:
	data()
	return (_by if Jeu.corps() != "h" else _by_men).get(id, {})


static func shelf(rayon: String, rarity := "") -> Array:
	## Les articles d'un rayon, dans l'ordre, tous ou d'une seule rareté.
	return all().filter(func(a: Dictionary) -> bool: return a.rayon == rayon and (rarity == "" or a.rarete == rarity))


static func of_look(item: String) -> String:
	## L'article qui contient ce vêtement.
	data()
	return _wear.get(item, "")


static func euros(cents: int) -> String:
	return "%d,%02d\u00a0€" % [cents / 100, cents % 100]


static func price(id: String) -> String:
	## Le prix de Google quand on le connaît : c'est lui qui sera payé. Sinon, le nôtre.
	return String(prices.get(id, euros(int(fiche(id).get("cents", 0)))))


static func rarity(id: String) -> Array:
	## [nom, couleur]
	return data().raretes.get(fiche(id).get("rarete", ""), ["", "#ffffff"])


# --- ce qui est à nous -----------------------------------------------------------------------------------------------------

static func server_key() -> String:
	if key == "?":
		key = String(Db.read_json("res://data/serveur.json").get("galerie", ""))
	return key


static func mine() -> Dictionary:
	if not _open:
		_open = true
		_mine = {}
		if FileAccess.file_exists(path):
			var d: Variant = _json(FileAccess.get_file_as_string(path))
			if d is Dictionary:
				_mine = d
		if not _mine.get("verses") is Dictionary:
			_mine["verses"] = {}
		_read()
	return _mine


static func _json(t: String) -> Variant:
	## Un texte abîmé n'est pas une erreur : on fait comme s'il n'y avait rien.
	var j := JSON.new()
	return j.data if t != "" and j.parse(t) == OK else null


static func forget() -> void:
	## Relire le fichier au prochain besoin (essais).
	_open = false


static func secret() -> String:
	## Le numéro secret de ce téléphone, tiré au hasard la première fois que l'on achète. Le serveur n'en garde que l'empreinte.
	var m := mine()
	if RegEx.create_from_string("^[0-9a-f]{64}$").search(String(m.get("secret", ""))) == null:
		m["secret"] = Crypto.new().generate_random_bytes(32).hex_encode()
		keep()
	return m.secret


static func number() -> String:
	## Numéro de compte : l'empreinte du secret. Le serveur fait le même calcul, et Google ne voit que lui.
	return ("compte|" + secret()).sha256_text()


static func keep() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_mine))
		f.close()


static func genuine(receipt: String, signature: String) -> bool:
	## Ce reçu vient-il bien du serveur du jeu ?
	var pem := server_key()
	if pem == "" or receipt == "" or signature == "":
		return false
	var k := CryptoKey.new()
	if k.load_from_string(pem, true) != OK:
		return false
	var s := Marshalls.base64_to_raw(signature)
	return not s.is_empty() and Crypto.new().verify(HashingContext.HASH_SHA256, receipt.sha256_buffer(), s, k)


static func accept(receipt: String, signature: String) -> bool:
	## Un reçu tout frais. Faux, d'un autre compte ou plus vieux que le nôtre : on garde l'ancien.
	if not genuine(receipt, signature):
		return false
	var d: Variant = _json(receipt)
	if not d is Dictionary or String(d.get("compte", "")) != number():
		return false
	var old: Variant = _json(String(mine().get("recu", "")))
	if old is Dictionary and float(old.get("emis", 0)) > float(d.get("emis", 0)):
		return false
	_mine["recu"] = receipt
	_mine["signature"] = signature
	keep()
	_read()
	return true


static func _read() -> void:
	_got = {"articles": {}, "packs": []}
	var r := String(_mine.get("recu", ""))
	if r == "" or not genuine(r, String(_mine.get("signature", ""))):
		return
	var d: Variant = _json(r)
	if not d is Dictionary or String(d.get("compte", "")) != ("compte|" + String(_mine.get("secret", ""))).sha256_text():
		return
	for a: Array in d.get("articles", []):
		if _got.articles.get(a[0], [0, "", ""])[2] != "paye":      # racheté après un remboursement : c'est le bon achat qui compte
			_got.articles[a[0]] = [int(a[1]), String(a[2]), String(a[3])]
	for p: Array in d.get("pieces", []):
		_got.packs.append([String(p[0]), int(p[1]), String(p[2]), int(p[3]), String(p[4])])


static func paid(id: String) -> bool:
	mine()
	return _got.articles.has(id) and _got.articles[id][2] == "paye"


static func refunded(id: String) -> bool:
	mine()
	return _got.articles.has(id) and _got.articles[id][2] != "paye"


static func has(id: String) -> bool:
	## Est-ce à nous ? Sur l'île terminée du créateur, tout s'essaie.
	return Vitrine.here() or paid(id)


static func has_look(item: String) -> bool:
	return has(of_look(item))


static func history() -> Array:
	## Tous les achats, du plus récent au plus ancien : [quand (ms), article, commande, « paye » | « annule »]
	mine()
	var out := []
	for id: String in _got.articles:
		out.append([_got.articles[id][0], id, _got.articles[id][1], _got.articles[id][2]])
	for p: Array in _got.packs:
		out.append([p[3], p[2], p[4], "paye"])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


static func spent(days := 30) -> int:
	## Ce qui a été dépensé ces derniers jours, en centimes.
	var from := (Time.get_unix_time_from_system() - days * 86400.0) * 1000.0
	var n := 0
	for h: Array in history():
		if float(h[0]) >= from and h[3] == "paye":
			n += int(fiche(h[1]).get("cents", 0))
	return n


# --- ce que cette île doit encore recevoir ---------------------------------------------------------------------------------

static func here() -> Dictionary:
	return Jeu.state.get_or_add("galerie", {"recus": {}, "verses": {}, "partis": {}})


static func waiting() -> Array:
	## Payé, et pas encore arrivé ici : [["pack", achat, piécettes, article], ["objet", article], ["bete", article]]
	if Jeu.away() or Vitrine.here() or Jeu.creative():
		return []
	mine()
	var out := []
	for p: Array in _got.packs:
		if here().verses.has(p[0]):
			_poured(p[0])
		elif not _mine.verses.has(p[0]):
			out.append(["pack", p[0], p[1], p[2]])
	for a: Dictionary in all():
		if paid(a.id) and not here().recus.has(a.id) and (a.has("objet") or a.has("bete")):
			out.append(["objet" if a.has("objet") else "bete", a.id])
	return out


static func _poured(buy: String) -> void:
	if not _mine.verses.has(buy):
		_mine.verses[buy] = int(Time.get_unix_time_from_system())
		keep()


static func receive(w: Array, save: Callable) -> bool:
	## Range un pack ou un meuble. « save » enregistre la partie : le pack n'est rayé du compte qu'une fois la partie à l'abri.
	match w[0]:
		"pack":
			if here().verses.has(w[1]) or mine().verses.has(w[1]):
				return false
			here().verses[w[1]] = 1
			Jeu.earn(int(w[2]))
			if save.call():
				_poured(w[1])
			return true
		"objet":
			if here().recus.has(w[1]) or not has(w[1]):
				return false
			here().recus[w[1]] = 1
			Jeu.add_item(fiche(w[1]).objet)
			save.call()
			return true
	return false


static func around(item: String) -> int:
	## Combien d'exemplaires sur notre île : sac, réserve, dehors et dans la maison.
	return copies(Jeu.state, item)


static func copies(d: Dictionary, item: String) -> int:
	var n := int(d.reserve.get(item, 0))
	for s: Array in d.bag:
		if s[0] == item:
			n += int(s[1])
	for p: Dictionary in _boxes(d):
		for o: Variant in p.values():
			if o is Dictionary and o.get("i", "") == item:
				n += 1
	return n


static func _boxes(d: Dictionary) -> Array:
	var out := [d.world.get("poses", {})]
	for k: String in d.world.get("maison", {}).get("pieces", {}):
		out.append(d.world.maison.pieces[k].get("poses", {}))
	return out


static func again(id: String) -> bool:
	## Remettre dans la réserve un meuble que l'on a perdu : seulement s'il n'est plus nulle part.
	var a := fiche(id)
	if not a.has("objet") or not has(id) or Jeu.away() or around(a.objet) > 0:
		return false
	here().recus[id] = 1
	Jeu.add_item(a.objet)
	return true


static func tidy(d: Dictionary) -> Array:
	## À chaque reprise : ce qui a été remboursé repart d'où il vient. Un compagnon garde son nom et son amitié, au cas où. Renvoie
	## les articles repartis.
	mine()
	var out := []
	var g: Dictionary = d.get("galerie", {})
	for id: String in g.get("recus", {}).keys():
		if not refunded(id):
			continue
		var a := fiche(id)
		out.append(id)
		g.recus.erase(id)
		if a.has("objet"):
			d.reserve.erase(a.objet)
			d.bag = d.bag.filter(func(s: Array) -> bool: return s[0] != a.objet)
			for p: Dictionary in _boxes(d):
				for k: Variant in p.keys():
					if p[k] is Dictionary and p[k].get("i", "") == a.objet:
						p.erase(k)
		elif a.has("bete"):
			var box: Dictionary = d.get("compagnons", {"liste": [], "avec": -1})
			for k in range(box.liste.size() - 1, -1, -1):
				if box.liste[k].e == a.bete:
					g.get_or_add("partis", {})[id] = box.liste[k]
					box.liste.remove_at(k)
					box.avec = -1 if int(box.avec) == k else int(box.avec) - (1 if int(box.avec) > k else 0)
	undress(d.get("look", {}))
	for l: Variant in d.get("saved_looks", []) + d.get("allures", {}).values():
		if l is Dictionary:
			undress(l)
	return out


static func undress(look: Dictionary) -> void:
	## Enlève d'une tenue ce qui n'est pas (ou plus) à nous.
	for slot: String in Avatar.SLOTS:
		var w: Variant = look.get(slot)
		if w is Array and w.size() == 2 and w[0] is String and Db.wardrobe_item(w[0]).has("galerie") and not has_look(w[0]):
			look[slot] = {"top": ["tee", 0], "bottom": ["jogging", 0], "shoes": ["baskets", 0]}.get(slot, [])
	var cuts: Array = Db.wardrobe.hair
	var h: Dictionary = cuts[clampi(int(look.get("hair", 0)), 0, cuts.size() - 1)]
	if h.has("galerie") and not has_look(h.galerie):
		look["hair"] = int(Db.wardrobe.depart.get(String(look.get("corps", "f")), {"hair": 0}).hair)
