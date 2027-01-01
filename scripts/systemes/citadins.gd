class_name Citadins
extends RefCounted
## Les habitants de Belle-Étoile : qui est en ville, où chacun habite, à quelles heures il vit, et ce qu'il a envie d'y faire.
## Rien n'est écrit d'avance : comme sur l'île, chacun choisit selon son caractère, ses envies, l'heure, le temps et la fête.

const PARTY := [20.0, 1.0]           ## la fête du soir, tous les jours
## occupations ouvertes à tous, en plus de celles que chacun préfère
const ENVIES := {
	"flaner": 2.4, "vitrine": 2.2, "courses": 2.0, "manger": 1.6, "banc": 1.6, "bavarder": 2.4, "blague": 0.8, "fontaine": 1.6, "quai": 1.4, "photo": 1.2, "balade": 1.6,
	"regarder": 1.4, "roue": 1.0, "visite": 0.8, "danse": 0.6, "marche": 2.0,
}
## les habitudes prises sur une île, et ce qu'elles deviennent en ville
const EN_VILLE := {"plage": "quai", "vue": "quai", "peche": "peche", "explorer": "flaner", "feu": "fontaine", "cafe": "manger", "rocher": "flaner", "potager": "fleurs", "insectes": "photo", "cueillir": "manger", "aider": "bavarder", "observer": "photo"}
const SHOPS := ["mille_tiroirs", "paillette", "coiffeur", "casserole", "octave", "verriere", "palais_jeux", "voisins"]
## lieux de passage : la place, l'esplanade, les carrefours, le quai et les jardins
const HUBS := [
	Vector2(0, 15.5), Vector2(-9.5, 9), Vector2(9.5, 9), Vector2(0, 2.0), Vector2(-6, -12), Vector2(6, -12), Vector2(0, -6.5), Vector2(-31.6, 41.6), Vector2(31.6, 41.6), Vector2(-31.6, 16.4), Vector2(31.6, 16.4),
	Vector2(-31.6, -9.6), Vector2(31.6, -9.6), Vector2(-19, 42.5), Vector2(19, 42.5), Vector2(-43, 42.5), Vector2(43, 42.5), Vector2(-40, -26.5), Vector2(22, -30), Vector2(-20, -30), Vector2(-18, 16), Vector2(18, 16),
	Vector2(-18, -9.6), Vector2(18, -9.6), Vector2(0, 30), Vector2(-42, 16), Vector2(42, 16), Vector2(43, -9.6),
]
const WHEEL := Vector2(41, -27.3)
## ceux qui animent la fête : [de, à, place, regard, geste, à répéter, visage]
const SCENE := {
	"ondine": [20.0, 23.0, Vector2(0.0, -19.75), Vector2(0, 1), "talk", "happy", "rieur"],
	"octave": [20.0, 23.0, Vector2(1.8, -21.75), Vector2(0, 1), "clap", "nod", "content"],
	"pistache": [20.5, 24.0, Vector2(-1.6, -21.85), Vector2(0, 1), "dance", "happy", "rieur"],
	"bergamote": [23.0, 1.0, Vector2(1.8, -21.75), Vector2(0, 1), "dance", "clap", "content"],
}

static var _book := {}
static var _homes := {}


# --- qui est là ----------------------------------------------------------------------------------------------------------

static func is_one(who: String) -> bool:
	## Il vit ailleurs que sur l'île : à Belle-Étoile, dans les nuages, ou au bout du monde.
	return townie(who) or Celestes.is_one(who) or Ermites.is_one(who)


static func townie(who: String) -> bool:
	return Db.habitants.has(who) and Db.habitants[who].get("ville", false)


static func keeper(who: String) -> bool:
	var l: String = Db.habitants[who].lieu
	return l in SHOPS or l == "etoffes"


static func on_island(who: String) -> bool:
	## Il a suivi le joueur sur son île (ou il y campe en ce moment).
	return Jeu.state.get("habitants", {}).get(who, {}).get("etat", "") != ""


static func refresh() -> void:
	## Liste de ceux que l'on peut croiser aujourd'hui.
	_book.clear()
	var up := Nuages.here()
	var far := Cimes.here()
	for who: String in Db.habitants:
		if (Celestes.is_one(who) if up else (Ermites.isle(who) == far if far != "" else townie(who))) and not on_island(who):
			_book[who] = {"etat": "installe"}


static func book() -> Dictionary:
	return _book


static func set_book(who: Array) -> void:
	## En ville à plusieurs, c'est la liste de celui qui la fait vivre.
	_book.clear()
	for w: Variant in who:
		if w is String and townie(w):
			_book[w] = {"etat": "installe"}


static func home_of(who: String) -> String:
	## Sa boutique, ou son appartement (toujours le même).
	if keeper(who):
		return Db.habitants[who].lieu
	if Celestes.is_one(who) or Ermites.is_one(who):
		return ""
	if _homes.is_empty():
		var flats: Array = Db.read_json("res://data/iles/ville.json").batiments.keys()
		var plan: Dictionary = Db.read_json("res://data/iles/ville.json").batiments
		flats = flats.filter(func(id: String) -> bool: return String(plan[id].b).begins_with("imm_"))
		var k := 0
		for w: String in Db.habitants:
			if townie(w) and not keeper(w):
				_homes[w] = flats[(k * 5 + 2) % flats.size()]
				k += 1
	return _homes.get(who, "")


static func tenant(id: String) -> String:
	## Qui habite cet immeuble ? « » si personne que l'on connaisse.
	home_of("nougat")
	for w: String in _homes:
		if _homes[w] == id and _book.has(w):
			return w
	return ""


# --- à quelle heure ---------------------------------------------------------------------------------------------------------

static func settle(v: Voisin) -> void:
	## Ses horaires : couche-tôt, comme tout le monde ou couche-tard. À toute heure, quelqu'un se promène.
	if Celestes.rare(v.id):
		Celestes.settle(v)
		return
	if Ermites.is_one(v.id):
		Ermites.settle(v)
		return
	var n := absi(hash(v.id)) % 5
	match int(v.fiche.get("nuit", 1)):
		0:
			v.up = 5.4 + n * 0.25
			v.bed = 22.8 + n * 0.2
		2:
			v.up = 10.6 + n * 0.3
			v.bed = 4.2 + n * 0.25
		_:
			v.up = 7.0 + n * 0.3
			v.bed = 1.1 + n * 0.25
	# ils rentrent déjeuner chacun leur tour : ceux qui tiennent une boutique n'en sortent pas (voir Habitants.stays_in),
	# alors les rues ne doivent pas se vider en plus à la même heure
	var free := Db.habitants.keys().filter(func(w: String) -> bool: return townie(w) and not keeper(w))
	var start := 11.6 + maxi(free.find(v.id), 0) * 0.3
	v.hours = [[start, start + 0.8]]


static func party() -> bool:
	return Clock.is_between(PARTY[0], PARTY[1]) and Saison.weather() != "orage"


static func _coming() -> bool:
	return Clock.is_between(18.8, PARTY[0])


# --- ses trajets ------------------------------------------------------------------------------------------------------------

static var _legs := {}               ## trajets d'un carrefour à l'autre, calculés une fois pour toutes (tools/dev/trajets_ville.gd)


static func trip(walk: WalkMap, a: Vector2, b: Vector2) -> PackedVector2Array:
	## Traverser la ville sans calculer un long chemin : jusqu'au carrefour le plus commode, par les rues, puis les derniers pas.
	if a.distance_to(b) < 24.0:
		return walk.find_path(a, b)
	if _legs.is_empty():
		for l: Array in Db.read_json("res://data/iles/ville_trajets.json"):
			var p := PackedVector2Array()
			for k in range(2, l.size(), 2):
				p.append(Vector2(l[k], l[k + 1]))
			_legs[int(l[0]) * 100 + int(l[1])] = p
	var i := 0
	var j := 0
	var bi := INF
	var bj := INF
	for k in HUBS.size():
		var h: Vector2 = HUBS[k]
		var from := a.distance_to(h) + h.distance_to(b) * 0.8
		var to := b.distance_to(h)
		if from < bi:
			bi = from
			i = k
		if to < bj:
			bj = to
			j = k
	if i == j or a.distance_to(HUBS[i]) > 26.0:
		return walk.find_path(a, b)
	var leg: PackedVector2Array = _legs.get(mini(i, j) * 100 + maxi(i, j), PackedVector2Array())
	if leg.is_empty():
		return walk.find_path(a, b)
	leg = leg.duplicate()
	if i > j:
		leg.reverse()
	var out := walk.find_path(a, leg[0])
	var end := walk.find_path(leg[-1], b)
	if out.is_empty() or end.is_empty():
		return walk.find_path(a, b)
	out.append_array(leg.slice(1))
	out.append_array(end)
	return out


# --- ce qu'il fait ---------------------------------------------------------------------------------------------------------

static func activity(folk: Habitants, v: Voisin) -> Dictionary:
	# son étal au marché des joueurs, s'il en tient un aujourd'hui
	var post := Marche.post(v.id)
	if not post.is_empty():
		var how: Array = [["idle", "content", "wave"], ["talk", "rieur", "nod"], ["lookout", "content", "wave"]][v._rng.randi_range(0, 2)]
		return folk._spot_at(post.p, post.face, how[0], how[1], [16, 30], {"geste": how[2], "rythme": 5.0})
	if party() or _coming():
		var s := _at_party(folk, v)
		if not s.is_empty():
			s["genre"] = "danse"
			return s
	var taste := {}
	for k: String in ENVIES:
		taste[k] = float(ENVIES[k])
	for k: String in v.fiche.get("vie", {}):
		var t: String = EN_VILLE.get(k, k)
		taste[t] = maxf(float(taste.get(t, 0.0)), float(v.fiche.vie[k]))
	if Saison.raining():
		taste = {"abri": 2.5, "courses": 4.0, "manger": 4.0, "visite": 2.5, "flaner": 1.0, "vitrine": 1.0, "quai": 0.5}
	if Clock.is_between(21.5, 6.5):
		for k in ["vitrine", "marche", "peindre", "photo", "fleurs", "sport", "lire"]:
			taste.erase(k)
		taste["quai"] = float(taste.get("quai", 0.0)) + 2.0
		taste["banc"] = float(taste.get("banc", 0.0)) + 1.5
	return folk.choose_among(v, taste, make.bind(folk))


static func _at_party(folk: Habitants, v: Voisin) -> Dictionary:
	var rng := v._rng
	if SCENE.has(v.id):
		var x: Array = SCENE[v.id]
		if Clock.is_between(x[0] - 0.6, x[1]):
			return folk._spot_at(x[2], x[3], x[4], x[6], [18, 30], {"geste": x[5], "rythme": 3.4, "scene": true})
	if rng.randf() > (0.90 if party() else 0.80):
		return {}
	var c := Vector2(0, -12)
	if rng.randf() < 0.10:
		var b := folk._make(v, "banc")
		if not b.is_empty():
			return b
	var p := folk.free_spot(v, c + Vector2(0, 0.6), 1.2, 7.6)
	if p == Vector2.INF or p.y < -16.8:
		return {}
	var to := Vector2(rng.randf_range(-0.35, 0.35), -1).normalized()
	if not party():
		return folk._spot_at(p, to, ["idle", "lookout", "talk"][rng.randi_range(0, 2)], "content", [8, 16])
	var k := rng.randf()
	if k < 0.62:
		return folk._spot_at(p, Vector2.from_angle(rng.randf() * TAU) if rng.randf() < 0.5 else to, "dance", "rieur", [14, 28])
	if k < 0.82:
		return folk._spot_at(p, to, "clap", "rieur", [8, 16])
	return folk._spot_at(p, to, "idle", "rieur", [6, 12], {"geste": ["happy", "wave", "jump"][rng.randi_range(0, 2)], "rythme": 2.4})


static func open_shops(but := "") -> Array:
	return SHOPS.filter(func(b: String) -> bool: return b != but and Batiments.open_now(b))


static func make(v: Voisin, kind: String, folk: Habitants) -> Dictionary:
	## Une occupation de citadin, ou {} si ce n'est pas possible maintenant.
	kind = EN_VILLE.get(kind, kind)
	var rng := v._rng
	var main := folk.main
	match kind:
		"vitrine":
			var b: String = SHOPS[rng.randi_range(0, SHOPS.size() - 1)]
			var id := main.batiments.find(b)
			if id == "":
				return {}
			var o: Dictionary = Jeu.monde.batiments[id]
			var hf := Batiments.half_of(b)
			var p := folk.free_spot(v, Vector2(o.x + (hf.x * 0.62) * (1.0 if rng.randf() < 0.5 else -1.0), o.z + hf.y + 1.0), 0.0, 0.7)
			return folk._spot_at(p, Vector2(0, -1), "lookout" if rng.randf() < 0.6 else "think", "content", [7, 14], {"geste": "nod", "rythme": 4.0}) if p != Vector2.INF else {}
		"marche":
			# il fait le tour des étals, rue de l'ouest
			var s: Array = Marche.PLACES[rng.randi_range(0, Marche.PLACES.size() - 1)]
			var p := folk.free_spot(v, s[0] + Vector2(s[1] * 1.45, rng.randf_range(-0.5, 0.5)), 0.0, 0.35)
			return folk._spot_at(p, Vector2(-s[1], 0), "lookout" if rng.randf() < 0.6 else "think", "content", [8, 16], {"geste": "nod", "rythme": 4.0}) if p != Vector2.INF else {}
		"courses":
			var l := open_shops(v.home).filter(func(b: String) -> bool: return b not in ["casserole"])
			if l.is_empty():
				return {}
			var b: String = l[rng.randi_range(0, l.size() - 1)]
			if Commerce.SHOPS.has(b):
				var goods := Commerce.stock(b, Clock.today(), 12, Saison.of(), int(Jeu.home.graine)).filter(func(g: Dictionary) -> bool: return Db.items.has(g.id))
				if not goods.is_empty():
					Esprit.remember(v.id, "courses", "", Db.item_name(goods[rng.randi_range(0, goods.size() - 1)].id).to_lower())
			return folk._door_spot(v, b, [25, 45])
		"manger":
			if "casserole" in open_shops(v.home) and rng.randf() < 0.6:
				return folk._door_spot(v, "casserole", [30, 50])
			var carts := []
			for id: String in main.outside.store:
				if main.outside.store[id].i in ["chariot_glaces", "etal"]:
					carts.append(Vector2(main.outside.store[id].x, main.outside.store[id].z))
			if carts.is_empty():
				return {}
			var c: Vector2 = carts[rng.randi_range(0, carts.size() - 1)]
			var p := folk.free_spot(v, c, 1.3, 2.6)
			return folk._spot_at(p, (c - p).normalized().rotated(rng.randf_range(-0.9, 0.9)), "idle", "content", [10, 20], {"geste": "eat", "rythme": 3.6}) if p != Vector2.INF else {}
		"fontaine":
			var c := Vector2(0, 9)
			var p := folk.free_spot(v, c, 3.6, 5.4)
			if p == Vector2.INF:
				return {}
			var a: Array = [["idle", "content"], ["lookout", "reveur"], ["think", "pensif"], ["clap", "rieur"]][rng.randi_range(0, 3)]
			return folk._spot_at(p, (c - p).normalized(), a[0], a[1], [10, 22])
		"quai", "peche":
			var x := rng.randf_range(5.0, 43.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			var p := folk.free_spot(v, Vector2(x, 45.0), 0.0, 0.8)
			if p == Vector2.INF:
				return {}
			if kind == "peche":
				return folk._spot_at(p, Vector2(0, 1), "fish", "content", [24, 46], {"outil": "canne"})
			return folk._spot_at(p, Vector2(rng.randf_range(-0.4, 0.4), 1).normalized(), "lookout" if rng.randf() < 0.6 else "idle", "reveur" if rng.randf() < 0.4 else "content", [12, 26])
		"photo":
			var t: Vector2 = [Vector2(0, -32), Vector2(0, 9), Vector2(0, 50), Vector2(41, -32)][rng.randi_range(0, 3)]
			var from: Vector2 = {-32.0: Vector2(t.x, -24.5 if t.x > 1.0 else -9.0), 9.0: Vector2(0, 9), 50.0: Vector2(rng.randf_range(-12.0, 12.0), 42.5)}[t.y]
			var p := folk.free_spot(v, from, 3.8 if t.y == 9.0 else 0.4, 6.0 if t.y == 9.0 else 3.6)
			return folk._spot_at(p, (t - p).normalized(), "lookout", "rieur", [8, 15], {"geste": "show", "rythme": 3.0}) if p != Vector2.INF else {}
		"roue":
			var p := folk.free_spot(v, WHEEL, 0.3, 3.2)
			return folk._spot_at(p, Vector2(0, -1), "lookout" if rng.randf() < 0.7 else "idle", "rieur", [12, 24]) if p != Vector2.INF else {}
	return folk._make(v, kind)
