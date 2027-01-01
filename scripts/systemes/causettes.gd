class_name Causettes
extends Systeme
## Les villageois se parlent : une vraie petite conversation, sur ce qui se passe vraiment (le temps, ce que fait le joueur,
## les autres, leurs souvenirs). Elle les rapproche, et finit souvent par un projet qu'ils font ensemble aussitôt.

const NEAR := 13.0                   ## au-delà, on ne lit pas ce qu'ils disent
## ce que les gens de la ville racontent quand on passe : à quoi l'on joue ici, et où. Clé -> phrases
const ANNONCES := {
	"recre": ["Un cache-cache ? C'est au kiosque, sur la place !", "Je connais une cachette incroyable. Viens au kiosque !", "Les Soleils contre les Lunes ! On joue au kiosque.", "Il manque quelqu'un pour les fanions. Tu viens ?"],
	"grands_jeux": ["Chut ! Le soleil dort. On avance.", "Au grand quiz, j'ai couru vers le cœur. C'était la lune.", "Hier, au concours de pêche, j'ai sorti une botte. Une belle.", "Samedi, à dix-huit heures, c'est la parade ! Tu as décoré ton char ?"],
	"labyrinthe": ["Le labyrinthe a encore changé cette nuit. Je suis sorti par la haie.", "Il me faut quelqu'un pour ouvrir une porte à deux !"],
	"marche_joueurs": ["Rue de l'ouest, on vend ses récoltes. Tu as vu les prix ? Ils sont sages.", "J'ai acheté des carottes à quelqu'un qui dormait. Tout est normal."],
	"scene": ["La Scène des Étoiles cherche un batteur !", "Tu joues de la guitare ? Monte sur scène, devant la tour !"],
	"defis": ["À l'arène, les gants sont en mousse. Les cris sont vrais.", "Un baron habite le manoir. Il déteste la lumière !", "Tu as déjà fini le Grand Parcours ? Moi, je suis tombé."],
	"metiers": ["Cumin cherche quelqu'un pour servir, au restaurant.", "Églantine a trop de bouquets à faire. Va la voir !", "Le vélo du courrier attend un facteur, près du quai."],
}
const POIDS := {"joueur": 3.0, "souvenir": 2.2, "temps": 1.8, "inviter": 2.6, "bonjour": 1.4, "autre": 1.6, "blague": 1.0, "dispute": 0.4, "manie": 1.5}

static var _book := {}

var talks: Array = []                ## conversations en cours : [{a, b, dit, i, t, mots, suite, sujet}]
var _said: Array = []                ## scènes déjà entendues : on ne se répète pas
var _met := {}                       ## paires qui se sont déjà saluées : jusqu'à quand
var _t := 0.0
var _room := 4.0
var _ad := 9.0                       ## avant qu'un habitant de la ville ne parle d'un jeu


static func book() -> Dictionary:
	if _book.is_empty():
		_book = Db.read_json("res://data/causettes.json")
	return _book


# --- une phrase reçue d'un autre téléphone ----------------------------------------------------------------------------------

static var _whole := {}              ## phrases sans mot à remplir
static var _shapes: Array = []       ## phrases à trous : [RegEx, lettres des trous]
static var _vocabulary := {}         ## tout ce qui peut remplir un trou, en minuscules


static func known(text: String, players: Array) -> bool:
	## Cette phrase sort-elle vraiment du jeu ? Un jeu trafiqué pourrait sinon faire dire n'importe quoi aux habitants.
	## « players » : les prénoms des joueurs présents, seuls à pouvoir être cités.
	if _whole.is_empty():
		_learn()
	if _whole.has(text):
		return true
	for s: Array in _shapes:
		var m: RegExMatch = (s[0] as RegEx).search(text)
		if m == null:
			continue
		var good := true
		for k in s[1].size():
			var w := m.get_string(k + 1)
			if s[1][k] == "j":
				good = good and players.any(func(n: String) -> bool: return n != "" and n.to_lower() == w.to_lower())
			else:
				good = good and _vocabulary.has(w.to_lower())
		if good:
			return true
	return false


static func _learn() -> void:
	for sc: Dictionary in book().scenes:
		for l: Array in sc.dit:
			_shape(String(l[1]))
	_shape("Salut, {b} !")
	_shape("Coucou, {b} !")
	for l: Array in ANNONCES.values():
		for t: String in l:
			_shape(t)
	for l: Array in [Db.items.keys().map(func(id: String) -> String: return Db.item_name(id)), Db.batiments.values().map(func(b: Dictionary) -> String: return String(b.get("nom", ""))),
			Db.habitants.values().map(func(h: Dictionary) -> String: return String(h.nom)), Db.wardrobe.items.map(func(w: Dictionary) -> String: return String(w.name)), Esprit.NOMS.values(), ["se promène", "une belle tenue"]]:
		for w: String in l:
			_vocabulary[w.to_lower()] = true


static func _shape(t: String) -> void:
	for k: String in ["j", "a", "b", "o"]:       # la même phrase devant une voyelle (Style.fill)
		if t.contains("de {%s}" % k) or t.contains("que {%s}" % k):
			_shape(t.replace("de {%s}" % k, "d'{%s}" % k).replace("que {%s}" % k, "qu'{%s}" % k))
	var holes := []
	var out := "^"
	var at := 0
	while true:
		var k := t.find("{", at)
		out += _plain(t.substr(at, (k if k >= 0 else t.length()) - at))
		if k < 0:
			break
		holes.append(t.substr(k + 1, t.find("}", k) - k - 1))
		out += "(.+?)"
		at = t.find("}", k) + 1
	if holes.is_empty():
		_whole[t.left(1).to_upper() + t.substr(1)] = true
	else:
		_shapes.append([RegEx.create_from_string(out + "$"), holes])


static func _plain(t: String) -> String:
	var out := ""
	for c in t:
		out += "\\" + c if c in ".^$*+?()[]{}|\\" else c
	return out


func clear() -> void:
	talks.clear()
	_met.clear()


func busy(v: Voisin) -> bool:
	return talks.any(func(c: Dictionary) -> bool: return c.a == v or c.b == v)


func begin(a: Voisin, b: Voisin) -> bool:
	if busy(a) or busy(b) or a == b:
		return false
	var facts := _facts(a, b)
	var pool := []
	var sum := 0.0
	var all: Array = book().scenes
	for k in all.size():
		var sc: Dictionary = all[k]
		if sc.get("ou", "") == ("ile" if Jeu.in_town() else "ville") or Nuages.here() and sc.has("ou"):
			continue                     # certaines choses ne se disent que sur l'île, d'autres qu'en ville
		var x: Variant = facts.get(sc.si if sc.sujet != "souvenir" and sc.sujet != "manie" else sc.sujet + ":" + sc.si, null)
		if x == null or _said.has(k) or not _can(sc.suite, a, b):
			continue
		if sc.sujet == "autre" and facts.get("autre") == null:
			continue
		var w: float = POIDS.get(sc.sujet, 1.0) * (0.35 if sc.sujet == "bonjour" and _met.has(Esprit._pair_key(a.id, b.id)) else 1.0)
		sum += w
		pool.append([k, w])
	if pool.is_empty():
		_said.clear()
		return false
	var r := randf() * sum
	var pick: int = pool[-1][0]
	for p: Array in pool:
		r -= p[1]
		if r <= 0.0:
			pick = p[0]
			break
	_said.append(pick)
	if _said.size() > 18:
		_said.pop_front()
	var sc: Dictionary = all[pick]
	var words := {"a": Db.habitants[a.id].nom, "b": Db.habitants[b.id].nom, "j": Jeu.state.name, "x": String(facts.get(sc.si, "")), "o": "", "l": ""}
	if sc.sujet == "autre":
		words.o = facts.autre[0]
		words.x = facts.autre[1]
	talks.append({"a": a, "b": b, "dit": sc.dit, "i": 0, "t": 0.4, "mots": words, "suite": sc.suite, "sujet": sc.sujet})
	_met[Esprit._pair_key(a.id, b.id)] = Clock.tour
	return true


func _facts(a: Voisin, b: Voisin) -> Dictionary:
	## Ce qui est vrai en ce moment : condition -> ce dont on parle.
	var f := {"": ""}
	var h := Clock.hour
	if h >= 5.0 and h < 11.0:
		f["matin"] = ""
	elif h >= 18.0 and h < 21.5:
		f["soir"] = ""
	elif h >= 21.5 or h < 5.0:
		f["nuit"] = ""
	var w := Saison.weather()
	f[w] = ""
	f[Saison.of()] = ""
	if not Saison.raining():
		f["sec"] = ""
	var bond := Esprit.bond(a.id, b.id)
	if bond >= 20:
		f["copains"] = ""
	elif bond < 5:
		f["inconnus"] = ""
	if Jeu.state.name != "":
		for t: Array in [["poisson", "poisson"], ["insecte", "insecte"], ["fossile", "fossile"]]:
			for id: String in Jeu.state.collection:
				if int(Jeu.state.collection[id].get("j", 0)) >= Clock.today() - 1 and Db.items.has(id) and Db.items[id].type == t[1]:
					f[t[0]] = Db.item_name(id).to_lower()
		for id: String in Jeu.monde.batiments:
			var o: Dictionary = Jeu.monde.batiments[id]
			if int(o.get("j", 0)) > 0 and int(o.j) >= Clock.tour - 2 and not Batiments.building(o) and o.b != "maison":
				f["bati"] = String(Db.batiments[o.b].nom)
		if int(Jeu.monde.maison.niveau) > 1:
			f["maison"] = ""
		var ks: Array = Jeu.monde.champs.keys().filter(func(k: String) -> bool: return Jeu.monde.champs[k].has("c"))
		if not ks.is_empty():
			f["potager"] = Db.item_name(Jeu.monde.champs[ks[randi() % ks.size()]].c)
		var ps: Array = Jeu.monde.poses.values().filter(func(o: Dictionary) -> bool: return not o.has("fixe") and Db.items[o.i].get("cat", "") in ["deco", "jeux", "lumiere", "nature"])
		if not ps.is_empty():
			f["decor"] = Db.item_name(ps[randi() % ps.size()].i).to_lower()
		if main.player.ride.id != "":
			f["roule"] = ""
		if float(Jeu.state.stats.get("nage", 0)) > 0.0:
			f["nage"] = ""
		var top: Array = Jeu.state.look.get("top", [])
		if top.size() == 2 and top[0] != "pyjama":
			f["tenue"] = String(Db.wardrobe_item(top[0]).get("name", "Une belle tenue"))
		if Jeu.hearts(a.id) >= 3 or Jeu.hearts(b.id) >= 3:
			f["proche"] = ""
		if a.pos2().distance_to(main.player.pos2()) < 4.5 and not main.inside:
			f["ici"] = ""
	if Jeu.in_town():
		_town_facts(f, a)
	var others: Array = main.folk.all.keys().filter(func(o: String) -> bool: return o not in [a.id, b.id, "aubin"] and main.folk.all[o] is Voisin and (main.folk.all[o] as Voisin).mind != null and (main.folk.all[o] as Voisin).mind.now != "")
	if not others.is_empty():
		var o: String = others[randi() % others.size()]
		f["autre"] = [Db.habitants[o].nom, String(Esprit.NOMS.get((main.folk.all[o] as Voisin).mind.now, "se promène"))]
		if Esprit.bond(a.id, o) >= 12:
			f["ami_commun"] = ""
	var m := Esprit.shared_memory(a.id, b.id)
	if m != "":
		f["souvenir:" + m] = ""
	f["manie:" + Esprit.favorite(a.id)] = ""
	return f


func _town_facts(f: Dictionary, a: Voisin) -> void:
	## Ce qui n'est vrai qu'à Belle-Étoile.
	if Citadins.party():
		f["fete"] = ""
	elif Clock.is_between(17.5, Citadins.PARTY[0]):
		f["bientot"] = ""
	var p := a.pos2()
	if p.y > 37.0:
		f["quai"] = ""
	elif p.distance_to(Vector2(0, 9)) < 15.0:
		f["place"] = ""
	if int(Ville.store().get("n", 0)) <= 3:
		f["nouveau"] = ""
	if not Plaisirs.hunt().l.is_empty():
		f["or"] = ""
	if Residents.awaited() != "" and Residents.awaited() != a.id:
		f["invite"] = Db.habitants[Residents.awaited()].nom


func _can(suite: String, a: Voisin, b: Voisin) -> bool:
	## Ce projet est-il faisable maintenant ?
	if suite == "":
		return true
	if a._slot_for(Clock.hour) != Voisin.Moment.DEHORS or b._slot_for(Clock.hour) != Voisin.Moment.DEHORS:
		return false                     # l'un des deux doit bientôt rentrer
	if a.in_room or b.in_room or not a.duty.is_empty() or not b.duty.is_empty() or main.folk.party():
		return false
	match suite:
		"chez", "chez1":
			var host := a if suite == "chez" else b
			return host.home != "" and main.batiments.opened(host.home) and Clock.is_between(7.0, 21.5)
		"cafe":
			return main.batiments.opened("cafe") and Clock.is_between(8.0, 19.0) or Jeu.in_town() and "casserole" in Citadins.open_shops()
		"fete":
			return Citadins.party() or Clock.is_between(19.0, 20.0)
		"etoiles":
			return Clock.is_between(19.5, 4.5) and not Saison.raining()
	return not Saison.raining() and Clock.is_between(6.5, 21.0)


func _process(delta: float) -> void:
	if main == null or main.mode == Main.Mode.CHARGEMENT or Jeu.guest() or main.folk.follows():
		return
	for k in range(talks.size() - 1, -1, -1):
		var c: Dictionary = talks[k]
		if not _alive(c):
			talks.remove_at(k)
			continue
		c.t -= delta
		if c.t > 0.0:
			continue
		if int(c.i) >= c.dit.size():
			talks.remove_at(k)
			_finish(c)
			continue
		_line(c)


func _alive(c: Dictionary) -> bool:
	## La conversation s'arrête si l'un des deux est parti, ou si le joueur parle à l'un d'eux.
	for v: Variant in [c.a, c.b]:
		if not is_instance_valid(v) or (v as Voisin).away or v == main.talk_with or (v as Voisin).mode in [Villager.Mode.TALKING, Villager.Mode.WALKING] and not (v as Voisin).in_room:
			return false
	return (c.a as Voisin).global_position.distance_to((c.b as Voisin).global_position) < 5.5


func _line(c: Dictionary) -> void:
	var l: Array = c.dit[c.i]
	c.i += 1
	var who: Voisin = c.a if l[0] == "0" else c.b
	var other: Voisin = c.b if who == c.a else c.a
	var text := Style.fill(String(l[1]), c.mots)
	text = text.left(1).to_upper() + text.substr(1)
	var secs := clampf(1.5 + text.length() * 0.055, 2.0, 5.5)
	c.t = secs + 0.25
	who.say(text, secs)
	who.rig.set_expression(l[2], secs)
	who.rig.play_action({"rieur": "happy", "surpris": "surprise", "pensif": "nod"}.get(l[2], "nod") if randf() < 0.55 else "nod")
	for v: Voisin in [who, other]:
		var o := other if v == who else who
		v.rig.look_toward(o.global_position + Vector3(0, 0.85, 0))
		if not v._is_seated() and not v.in_room:
			v.dir = (o.pos2() - v.pos2()).normalized()
		v._timer = maxf(v._timer, c.t + 1.5)
	if who.global_position.distance_to(main.player.global_position) < 9.0:
		Son.babble(who.fiche.voix, clampi(int(text.length() / 9.0), 2, 7))


func _finish(c: Dictionary) -> void:
	var a: Voisin = c.a
	var b: Voisin = c.b
	Esprit.befriend(a.id, b.id, 1 if c.sujet == "dispute" else 3)
	for x: Array in [[a, b], [b, a]]:
		(x[0] as Voisin).mind.envie["compagnie"] = maxf(0.0, float((x[0] as Voisin).mind.envie.compagnie) - 0.4)
		if c.suite == "":
			Esprit.remember((x[0] as Voisin).id, "dispute" if c.sujet == "dispute" else "causette", (x[1] as Voisin).id)
		(x[0] as Voisin).friend = null
	if c.suite != "" and _can(c.suite, a, b):
		together(c.suite, a, b)
	elif not a.in_room:
		a._timer = minf(a._timer, randf_range(1.0, 3.0))
		b._timer = minf(b._timer, randf_range(1.5, 5.0))


func together(what: String, a: Voisin, b: Voisin) -> void:
	## Un projet à deux : chacun reçoit sa part, et ils partent en même temps.
	var folk := main.folk
	var kind := "chez" if what == "chez1" else what
	var secs := [38, 60]
	match what:
		"chez", "chez1", "cafe":
			var lieu: String = ("casserole" if Jeu.in_town() else "cafe") if what == "cafe" else (a.home if what == "chez" else b.home)
			var d := main.batiments.threshold(lieu)
			for v: Voisin in [a, b]:
				var p := folk.free_spot(v, d, 0.0, 0.8)
				v.plan(folk._spot_at(p if p != Vector2.INF else d, Vector2(0, -1), "idle", "content", secs, {"entre": lieu, "genre": kind, "avec": b.id if v == a else a.id}))
		"danse", "fete":
			var c := folk.free_spot(a, a.pos2() if what == "danse" else Vector2(0, -11), 0.4, 3.0 if what == "danse" else 5.5)
			if c == Vector2.INF:
				return
			var q := folk.free_spot(b, c, 1.1, 1.6)
			if q == Vector2.INF:
				return
			a.plan(folk._spot_at(c, (q - c).normalized(), "dance", "rieur", [16, 24], {"genre": "danse"}))
			b.plan(folk._spot_at(q, (c - q).normalized(), "dance", "rieur", [16, 24], {"genre": "danse"}))
		"peche":
			var s := folk._shore(a)
			if s.is_empty():
				return
			a.plan(folk._spot_at(s[0], s[1], "fish", "content", [30, 46], {"outil": "canne", "genre": "peche"}))
			for side: float in [1.1, -1.1, 1.6, -1.6]:
				var q: Vector2 = s[0] + (s[1] as Vector2).orthogonal() * side
				if main.walk.ground_ok(q.x, q.y) and not main.walk.blocked(q, 0.2):
					b.plan(folk._spot_at(q, s[1], "fish", "content", [30, 46], {"outil": "canne", "genre": "peche"}))
					break
		"pique_nique", "etoiles":
			var c := folk.free_spot(a, a.pos2(), 1.0, 7.0)
			if c == Vector2.INF:
				return
			var q := folk.free_spot(b, c, 0.9, 1.4)
			if q == Vector2.INF:
				return
			if what == "etoiles":
				for x: Array in [[a, c], [b, q]]:
					x[0].plan(folk._spot_at(x[1], Vector2(0.4, -1).normalized(), "lookout", "reveur", [22, 36], {"genre": what}))
			else:
				a.plan(folk._spot_at(c, (q - c).normalized(), "sit_ground", "content", [26, 40], {"geste": "eat", "rythme": 4.0, "genre": what}))
				b.plan(folk._spot_at(q, (c - q).normalized(), "sit_ground", "rieur", [26, 40], {"geste": "eat", "rythme": 4.6, "genre": what}))
		"balade", "promenade":
			var route := folk.tour(a, 3 if what == "balade" else 2)
			if route.size() < 2:
				return
			for x: Array in [[a, 0.0], [b, 0.9]]:
				var v: Voisin = x[0]
				var own := []
				for p: Vector2 in route:
					var q := folk.free_spot(v, p, x[1], x[1] + 0.8)
					own.append(q if q != Vector2.INF else p)
				v.travel(own, kind)
	for x: Array in [[a, b], [b, a]]:
		var v: Voisin = x[0]
		v.mind.did({"chez": "visite", "promenade": "promenade", "pique_nique": "pique_nique", "etoiles": "etoiles"}.get(kind, kind))
		Esprit.remember(v.id, kind, (x[1] as Voisin).id)
	Esprit.befriend(a.id, b.id, 4)


func tick(delta: float) -> void:
	if Jeu.guest() or Jeu.dream() and not Jeu.abroad() or main.folk.follows():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 1.2
		if not main.inside:
			_greet()
	if Jeu.in_town() and not main.inside:
		_ad -= delta
		if _ad <= 0.0:
			_ad = randf_range(26.0, 44.0) if _tell_games() else 3.0
	if main.inside:
		_room -= delta
		if _room <= 0.0:
			_room = randf_range(5.0, 9.0)
			_chat_inside()


func _tell_games() -> bool:
	## Un habitant, tout près, fait signe au joueur et lui parle d'un des jeux de la ville.
	if main.mode != Main.Mode.JEU or main.recess.step != "" or main.band.step != "" or main.jobs.step != "":
		return false
	var open_ := ANNONCES.keys().filter(func(k: String) -> bool: return Jeu.open(k) or Jeu.loose())
	if open_.is_empty():
		return false
	var me := main.player.pos2()
	for v: Villager in main.folk.all.values():
		if not v is Voisin or not v.visible or (v as Voisin).away or not v.duty.is_empty() or Citadins.keeper(v.id) or busy(v) or (v as Voisin).rolling() or (v as Voisin).words_left > 0.0 or main.talk_with == v:
			continue
		var d := v.pos2().distance_to(me)
		if d < 2.2 or d > 8.5:
			continue
		var l: Array = ANNONCES[["recre", "grands_jeux"].pick_random() if open_.has("recre") and randf() < 0.6 else open_.pick_random()]
		if not (v as Voisin)._is_seated():
			v.rig.play_action("wave")
		(v as Voisin).say(l.pick_random(), 4.6)
		return true
	return false


func _greet() -> void:
	## Deux habitants qui se croisent se saluent ; s'ils ont le temps, ils s'arrêtent bavarder.
	var l: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and v.visible and not (v as Voisin).away and v.duty.is_empty() and v.mode in [Villager.Mode.WALKING, Villager.Mode.BUSY] and v.pos2().distance_to(main.player.pos2()) < 30.0)
	for i in l.size():
		for j in range(i + 1, l.size()):
			var a: Voisin = l[i]
			var b: Voisin = l[j]
			var key := "s" + Esprit._pair_key(a.id, b.id)
			if a.pos2().distance_to(b.pos2()) > 2.3 or float(_met.get(key, 0.0)) > Time.get_ticks_msec() or busy(a) or busy(b):
				continue
			_met[key] = Time.get_ticks_msec() + 90000.0
			if a.rolling() or b.rolling():
				a.say("Salut, %s !" % Db.habitants[b.id].nom, 2.0)
				continue
			if randf() < 0.55 and not a._is_seated() and not b._is_seated() and not a._spot.has("entre") and not b._spot.has("entre"):
				a.stop_to_chat(b)
				b.stop_to_chat(a)
				begin(a, b)
			else:
				a.rig.play_action("wave")
				a.say("Coucou, %s !" % Db.habitants[b.id].nom, 2.0)
			return


func _chat_inside() -> void:
	var l: Array = main.folk.guests.duplicate()
	if main.folk.inside_who and main.folk.inside_who is Voisin:
		l.append(main.folk.inside_who)
	l = l.filter(func(v: Variant) -> bool: return is_instance_valid(v) and v != main.talk_with and not busy(v))
	if l.size() < 2 or main.mode != Main.Mode.JEU:
		return
	l.shuffle()
	if l[0].global_position.distance_to(l[1].global_position) < 5.0:
		begin(l[0], l[1])


# --- avec le joueur --------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	if Jeu.away() and not Jeu.abroad() or who == "aubin" or Esprit.memories(who).is_empty():
		return []
	return [{"t": "Raconte-moi ta journée", "vers": "action:journee"}]


func dialogue(n: String) -> bool:
	if n != "journee":
		return false
	var who := main.dlg.who
	var l := Esprit.memories(who)
	var today := l.filter(func(m: Array) -> bool: return int(m[0]) >= Clock.today() - 1)
	if today.is_empty():
		today = l
	var lines := []
	var seen := {}
	for k in range(today.size() - 1, -1, -1):
		var m: Array = today[k]
		var g: String = m[1] if m[2] != "" or m[1] in ["courses", "aide", "regarde"] else m[1] + "_seul"
		if seen.has(g) or not book().journal.has(g) or lines.size() >= 3:
			continue
		seen[g] = true
		lines.append("%s|%s|nod" % [String(book().journal[g]).format({"o": Db.habitants[m[2]].nom if Db.habitants.has(m[2]) else "", "x": m[3]}), "gene" if g == "dispute" else "content"])
	if lines.is_empty():
		lines = ["Une journée toute simple. Ce sont les meilleures.|reveur|nod"]
	var f := Esprit.best_friend(who)
	if f != "":
		lines.append("Et puis il y a %s. On s'entend de mieux en mieux.|content|happy" % Db.habitants[f].nom)
	main.dlg._open(Db._chain("j", lines, {}, 0, false, {}))
	return true
