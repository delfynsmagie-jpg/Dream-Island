class_name Ermites
extends RefCounted
## Les deux habitants difficiles, au bout du monde : Escarbille, au pied du volcan, et Grésil, au pied de la grande montagne. Ils ne
## viennent vivre sur une île qu'après trois séries de cinq questions : une seule erreur par série. Si l'on se trompe trop, on réessaie
## au prochain tour ; une série réussie le reste.

const PAR_SERIE := 5
const ERREURS := 1                   ## par série

static var _book := {}


static func ids() -> Array:
	return Db.habitants.keys().filter(func(w: String) -> bool: return Db.habitants[w].has("cime"))


static func is_one(who: String) -> bool:
	return Db.habitants.has(who) and Db.habitants[who].has("cime")


static func isle(who: String) -> String:
	return Db.habitants[who].get("cime", "")


static func of(isle_id: String) -> String:
	## Celui qui vit sur cette île-là.
	for w: String in Db.habitants:
		if Db.habitants[w].get("cime", "") == isle_id:
			return w
	return ""


static func nook(who: String) -> Vector2:
	## Devant sa porte.
	var l: Array = Db.read_json("res://data/iles/%s.json" % isle(who)).maison
	var c: Array = Cimes.ILES[isle(who)].seuil
	return Vector2(l[0] + c[0], l[1] + c[1])


static func settle(v: Voisin) -> void:
	## Toujours debout : l'un veille sur son feu, l'autre sur sa montagne.
	v.up = 0.0
	v.bed = 24.5
	v.hours = []


# --- les questions ---------------------------------------------------------------------------------------------------------------

static func store(who: String) -> Dictionary:
	## Où l'on en est : séries réussies, tour du dernier échec.
	return Jeu.state.get_or_add("ermites", {}).get_or_add(who, {"series": 0, "rate": -1})


static func sheet(who: String) -> Dictionary:
	return Db.questions[who]


static func done(who: String) -> int:
	return int(store(who).series)


static func passed(who: String) -> bool:
	return done(who) >= (sheet(who).manches as Array).size()


static func may_try(who: String) -> bool:
	return int(store(who).rate) != Clock.tour


static func course(who: String) -> Dictionary:
	## La série en cours : cinq questions tirées au hasard, l'ordre de leurs réponses, celle où l'on en est et les erreurs. Elle attend
	## dans la partie : fermer la fenêtre ne donne pas d'autres questions.
	var m := store(who)
	var serie := done(who)
	if m.has("cours") and int(m.cours.s) == serie and int(m.cours.n) < PAR_SERIE and int(m.cours.e) <= ERREURS:
		return m.cours
	var free := range((sheet(who).manches[serie][1] as Array).size())
	var l := []
	for k in PAR_SERIE:
		var q: int = free.pop_at(randi() % free.size())
		var order := [0, 1, 2]
		order.shuffle()
		l.append([q, order])
	m["cours"] = {"s": serie, "l": l, "n": 0, "e": 0, "m": []}
	return m.cours


static func question(who: String, c: Dictionary) -> Dictionary:
	## {q, r réponses mêlées, bon rang de la bonne, mot}
	var it: Array = c.l[clampi(int(c.n), 0, PAR_SERIE - 1)]
	var x: Array = sheet(who).manches[int(c.s)][1][int(it[0])]
	var order: Array = it[1]
	return {"q": x[0], "r": order.map(func(k: Variant) -> String: return x[1 + int(k)]), "bon": order.map(func(k: Variant) -> int: return int(k)).find(0), "mot": x[4]}


static func note(_who: String, c: Dictionary, ok: bool) -> void:
	(c.m as Array).append(ok)
	c["n"] = int(c.n) + 1
	if not ok:
		c["e"] = int(c.e) + 1


static func won(who: String) -> void:
	store(who)["series"] = done(who) + 1
	store(who).erase("cours")
	Jeu.stat("series_ermites")


static func lost(who: String) -> void:
	store(who)["rate"] = Clock.tour
	store(who).erase("cours")


# --- ce qu'ils font ------------------------------------------------------------------------------------------------------------------

static func activity(folk: Habitants, v: Voisin) -> Dictionary:
	## Escarbille ne s'éloigne pas de sa forge ; Grésil fait le tour de son igloo et regarde la montagne.
	var rng := v._rng
	var c := nook(v.id)
	var p := folk.free_spot(v, c, 0.3, 4.4)
	if p == Vector2.INF:
		p = folk.free_spot(v, c, 0.0, 7.0)
	if p == Vector2.INF:
		return folk._spot_at(v.pos2(), v.dir, "idle", "content", [4, 8])
	var south := Vector2(rng.randf_range(-0.6, 0.6), 1).normalized()
	var peak: Array = folk.main.data.layout.get("cime", [0, -30])
	var up := (Vector2(peak[0], peak[1]) - p).normalized()
	var acts: Array = [["lookout", "pensif", up, "nod"], ["idle", "content", south, "nod"], ["think", "pensif", south, "nod"], ["idle", "content", south, "wave"]]
	if v.id == "escarbille":
		acts = [["think", "pensif", south, "nod"], ["idle", "content", south, "nod"], ["clap", "content", south, "nod"], ["lookout", "pensif", up, "nod"]]
	var a: Array = acts[rng.randi_range(0, acts.size() - 1)]
	var s := folk._spot_at(p, a[2], a[0], a[1], [12, 28], {"geste": a[3], "rythme": rng.randf_range(4.0, 8.0)})
	s["genre"] = "observer"
	return s
