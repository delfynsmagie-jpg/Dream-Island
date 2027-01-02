class_name ChambreClose
extends JeuMaison
## La Chambre Close du professeur Verrou. La porte se ferme ; quatre mécanismes l'ouvrent, dans l'ordre que l'on veut, et les indices sont
## cachés dans la pièce. Ce que l'on trouve, on est seul à le voir, jusqu'à ce qu'on le dise. Seul, un habitant cherche aussi, et il dit tout.
## Tout est tiré au sort d'après le numéro de la partie : c'est donc la même chambre sur tous les téléphones.

const TEMPS := [480.0, 420.0, 330.0]
const PERD := [0.0, 5.0, 10.0]       ## ce que coûte une erreur, en secondes
const FOUILLE := 1.1
const PRES := 1.25
const MECAS := ["coffre", "leviers", "bougies", "dalles"]
const PIERRES := {"coffre": Color("#b69cf5"), "leviers": Color("#f0705e"), "bougies": Color("#ffd35c"), "dalles": Color("#6fc7f0")}
const SIGNES := {"coffre": "coffre", "leviers": "deplacer", "bougies": "braise", "dalles": "etoile"}
const SORTES := ["hibou", "crane", "potion", "globe"]
const LEVIERS := [["rouge", Color("#f0705e")], ["jaune", Color("#ffd35c")], ["vert", Color("#7cd69a")], ["bleu", Color("#6fc7f0")]]
const VITRAUX := [Color("#f0705e"), Color("#6fc7f0"), Color("#ffd35c"), Color("#b69cf5"), Color("#7cd69a")]

var count := {}                      ## sorte -> combien il y en a sur les étagères
var digits: Array = []               ## les trois sortes à compter, dans l'ordre
var levers: Array = []               ## l'ordre des leviers
var panes: Array = []                ## la couleur de chaque vitrail
var target: Array = []               ## les bougies à allumer
var way: Array[Vector2i] = []        ## les bonnes dalles, du bas vers le haut
var pieces: Array = []               ## les indices : [mécanisme, part, sur combien]
var stash: Array = []               ## cachette -> indice, ou -1

var found := {}                      ## cachette -> qui l'a fouillée
var told: Array = []                 ## les indices que tout le monde connaît
var solved := {}                     ## mécanisme -> vrai
var pulled: Array = []
var burning: Array = [false, false, false, false, false]
var lit := {}                        ## dalle -> vrai : déjà foulée, et bonne
var lost := 0.0                      ## le temps que les erreurs ont coûté
var steps := {}                      ## clé -> où il en est sur le chemin des dalles
var clues := {}                      ## clé -> combien d'indices il a trouvés

var _search := 0.0
var _near_spot := -1
var _cell := Vector2i(-9, -9)
var _ui: Control
var _wheel := [0, 0, 0]
var _n := {}                         ## les pièces de la salle
var _said := 0.0
var _mine := 0.0                     ## je viens d'agir : l'état de celui qui mène attend un peu
var _bots := {}
var _quiet := 0.0                    ## depuis combien de temps rien n'avance
var _spark := 0.0
var _won := false
var _pics := {}


func _prepare(d: Dictionary) -> void:
	full = maxi(2, crew.size())
	limit = 3600.0
	word_y = 205.0
	unit = "indice"
	add_pad("Glisse pour te déplacer")
	pad.add_key("main", "main", Style.CORAIL, 98, Vector2(144, 146), "")
	pad.hit.connect(func(id: String) -> void:
		if id == "dire":
			_tell_mine()
		else:
			_press())
	_fill(d, func(k: int) -> Vector2: return Vector2([0.0, 1.1, -1.1, 2.2][k % 4], 3.0))
	rings()
	for key: String in keys():
		clues[key] = 0
	_cast(int(d.get("gr", 0)))
	_furnish()
	place.joy = 0.0


func start_at() -> Array:
	return [place.to_world(Vector2([0.0, 1.1, -1.1, 2.2][maxi(0, seat_of(my_key())) % 4], 3.0)), Vector2(0, -1)]


func go() -> void:
	super()
	Son.play("grande_porte", -4.0, 1.15)
	say("La porte se ferme !", 2.0, Color("#ffe08a"))
	if boss:
		order("jeu")


# --- le tirage ------------------------------------------------------------------------------------------------------------------------------

static func _mix(l: Array, g: RandomNumberGenerator) -> Array:
	var o := l.duplicate()
	for k in range(o.size() - 1, 0, -1):
		var j := g.randi_range(0, k)
		var x: Variant = o[k]
		o[k] = o[j]
		o[j] = x
	return o


func _cast(seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_ * 13 + 5
	for s: String in SORTES:
		count[s] = g.randi_range(2, 6)
	while count.values().reduce(func(a: int, b: int) -> int: return a + b) > 17:
		for s: String in SORTES:
			count[s] = maxi(1, int(count[s]) - 1)
	digits = _mix(SORTES, g).slice(0, 3)
	levers = _mix([0, 1, 2, 3], g)
	panes = _mix([0, 1, 2, 3, 4], g)
	target = [false, false, false, false, false]
	for k: int in _mix([0, 1, 2, 3, 4], g).slice(0, g.randi_range(2, 3)):
		target[k] = true
	var x := g.randi_range(0, 4)
	way = [Vector2i(x, 4)]
	for z in range(4, -1, -1):
		var s := 1 if g.randf() < 0.5 else -1
		for i in g.randi_range(0, 2):
			if x + s < 0 or x + s > 4:
				break
			x += s
			way.append(Vector2i(x, z))
		if z > 0:
			way.append(Vector2i(x, z - 1))
	match rank:
		0:
			pieces = [["coffre", 0, 1], ["leviers", 0, 1], ["bougies", 0, 1], ["dalles", 0, 1]]
		1:
			pieces = [["coffre", 0, 1], ["leviers", 0, 2], ["leviers", 1, 2], ["bougies", 0, 2], ["bougies", 1, 2], ["dalles", 0, 1]]
		_:
			pieces = [["coffre", 0, 1], ["leviers", 0, 2], ["leviers", 1, 2], ["bougies", 0, 2], ["bougies", 1, 2], ["dalles", 0, 2], ["dalles", 1, 2]]
	stash = []
	for k in place.info.cachettes.size():
		stash.append(k if k < pieces.size() else -1)
	stash = _mix(stash, g)
	# les choses à compter, sur les trois étagères
	var all: Array = []
	for s: String in SORTES:
		for k: int in count[s]:
			all.append(s)
	while all.size() < 18:
		all.append("")
	_n["choses"] = _mix(all, g)


func _furnish() -> void:
	var i := place.info
	var things: Array = _n.choses
	_n.choses = []
	for k in things.size():
		if things[k] != "":
			var e: Array = i.etageres[k / 6]
			_n.choses.append(put(things[k], Vector3(e[0] - 1.32 + 0.53 * (k % 6), e[1], e[2]), deg_to_rad(float((k * 37) % 30 - 15))))
	_n["coffre"] = put("coffre", Vector3(i.coffre[0], i.coffre[1], i.coffre[2]))
	_n["couvercle"] = put("couvercle", Vector3(i.coffre[0], i.coffre[1] + 0.56, i.coffre[2] - 0.33))
	_n["leviers"] = []
	for k in 4:
		_n.leviers.append(put("levier", Vector3(i.leviers[k][0], i.leviers[k][1], i.leviers[k][2]), 0.0, {"teinte_a": LEVIERS[k][1]}))
	_n["vitraux"] = []
	_n["flammes"] = []
	for k in 5:
		var c: Color = VITRAUX[panes[k]]
		_n.vitraux.append(put("vitrail", Vector3(i.vitraux[k][0], i.vitraux[k][1], i.vitraux[k][2]), PI * 0.5, {"teinte_a": c.darkened(0.45)}, false))
		put("bougie", Vector3(i.bougies[k][0], i.bougies[k][1], i.bougies[k][2]), PI * 0.5)
		var f := put("flamme", Vector3(i.bougies[k][0], i.bougies[k][1], i.bougies[k][2]), 0.0, {"teinte_a": Color("#ffb347")}, false)
		f.visible = false
		_n.flammes.append(f)
	_n["dalles"] = {}
	_n["etoiles"] = {}
	for x in 5:
		for z in 5:
			var v := Vector2i(x, z)
			var at := cell_at(v)
			_n.dalles[v] = put("dalle", Vector3(at.x, 0, at.y), 0.0, {"teinte_a": _slab(v)}, false)
			if v in way:
				var s := put("rune", Vector3(at.x, 0, at.y), 0.0, {"teinte_b": Color("#ffe08a")}, false)
				s.visible = false
				_n.etoiles[v] = s
	_n["battants"] = []
	for s in [-1, 1]:
		var b := put("battant", Vector3(i.close[0] + 1.08 * s, 0, i.close[1] + 0.08))
		b.scale.x = -s
		_n.battants.append(b)
	_n["pierres"] = {}


static func _slab(v: Vector2i) -> Color:
	return Color("#6e62a8") if (v.x + v.y) % 2 else Color("#857ac2")


func cell_at(v: Vector2i) -> Vector2:
	var d: Array = place.info.dalles
	return Vector2((v.x - 2) * float(d[0]), float(d[2]) + (v.y - 2) * float(d[0]))


func cell_of(p: Vector2) -> Vector2i:
	## La dalle sous ce point, ou (-9, -9) à côté du tapis.
	var d: Array = place.info.dalles
	var v := Vector2i(roundi(p.x / float(d[0])) + 2, roundi((p.y - float(d[2])) / float(d[0])) + 2)
	return v if v.x in range(5) and v.y in range(5) else Vector2i(-9, -9)


# --- ce que l'on sait ---------------------------------------------------------------------------------------------------------------------------

func knows(k: int) -> bool:
	## Cet indice, je l'ai trouvé, ou quelqu'un me l'a dit.
	return k in told or found.keys().any(func(s: int) -> bool: return stash[s] == k and found[s] == my_key())


func untold() -> Array:
	## Mes indices que les autres n'ont pas.
	return found.keys().filter(func(s: int) -> bool: return stash[s] >= 0 and found[s] == my_key() and stash[s] not in told).map(func(s: int) -> int: return stash[s])


func full_clue(m: String) -> bool:
	## On sait tout ce qu'il faut pour ce mécanisme.
	for k in pieces.size():
		if pieces[k][0] == m and not knows(k):
			return false
	return true


func _part(l: Array, k: int, n: int) -> Array:
	## La part k sur n de cette liste : les rangs qu'elle contient.
	var a := ceili(l.size() * k / float(n))
	return range(a, ceili(l.size() * (k + 1) / float(n)))


func _stars_shown() -> void:
	## Les étoiles des dalles que je connais ; résolu, tout le chemin brille.
	for v: Vector2i in _n.etoiles:
		var on: bool = solved.has("dalles") or lit.has(v)
		if not on:
			for k in pieces.size():
				if pieces[k][0] == "dalles" and knows(k) and way.find(v) in _part(way, pieces[k][1], pieces[k][2]):
					on = true
		_n.etoiles[v].visible = on


# --- mes gestes --------------------------------------------------------------------------------------------------------------------------------------

func may_move() -> bool:
	return _search <= 0.0


func spot(k: int) -> Vector2:
	return Vector2(place.info.cachettes[k][0], place.info.cachettes[k][1])


func _target(p: Vector2) -> Array:
	## Ce que l'on peut toucher d'ici : [genre, rang], le plus proche.
	if step_ != "jeu":
		return []
	var i := place.info
	var best := []
	var bd := PRES
	for k in i.cachettes.size():
		if not found.has(k) and p.distance_to(spot(k)) < bd:
			bd = p.distance_to(spot(k))
			best = ["fouille", k]
	if not solved.has("coffre") and p.distance_to(Vector2(i.coffre[3], i.coffre[4])) < bd:
		bd = p.distance_to(Vector2(i.coffre[3], i.coffre[4]))
		best = ["coffre", 0]
	if not solved.has("leviers"):
		for k in 4:
			var q := p.distance_to(Vector2(i.leviers[k][0], i.levier_la[1]))
			if k not in pulled and q < bd:
				bd = q
				best = ["levier", k]
	if not solved.has("bougies"):
		for k in 5:
			var q := p.distance_to(Vector2(i.bougie_la[0], i.bougies[k][2]))
			if q < bd:
				bd = q
				best = ["bougie", k]
	return best


func _press() -> void:
	if not running or held or _search > 0.0:
		return
	var q := _target(me_at())
	if q.is_empty():
		return
	Settings.vibrate(14)
	match q[0]:
		"fouille":
			_search = 0.001
			_near_spot = q[1]
			main.player.stop_path()
			var c: Array = place.info.cachettes[q[1]]
			main.player.dir = (Vector2(c[2], c[4]) - me_at()).normalized()
			main.player.avatar.play_action("pickup", 0.1, 1.0)
			Son.play("toile", -6.0, 1.1)
		"coffre":
			_code_ui()
		"levier":
			act({"a": "levier", "i": q[1]})
		"bougie":
			act({"a": "bougie", "i": q[1]})


func _tell_mine() -> void:
	if running and not untold().is_empty():
		act({"a": "dit"})


func _near(key: String, p: Vector2, r := PRES) -> bool:
	return key == my_key() or key.begins_with("b") or at_of(key).distance_to(p) < r + 1.5


func _did(key: String, d: Dictionary) -> void:
	if step_ != "jeu":
		return
	var i := place.info
	var k := Protocole.num(d.get("i"), 0, 15)
	_mine = 0.8 if key == my_key() else _mine
	match Protocole.text(d.get("a"), 8):
		"fouille":
			if k >= stash.size() or found.has(k) or not _near(key, spot(k)):
				return
			found[k] = key
			_opened(k, key)
		"dit":
			var news: Array = []
			for s: int in found:
				if found[s] == key and stash[s] >= 0 and stash[s] not in told:
					news.append(stash[s])
			if news.is_empty():
				return
			told.append_array(news)
			_stars_shown()
			_quiet = 0.0
			Son.play("voix_3", -6.0)
			if key != my_key():
				say("%s t'a dit un indice" % name_key(key), 1.8, Color("#ffe08a"))
			elif crew.size() > 1:
				say("C'est dit !", 1.2)
		"code":
			var v := Protocole.list(d.get("v"), 3)
			if solved.has("coffre") or v.size() != 3 or not _near(key, Vector2(i.coffre[3], i.coffre[4])):
				return
			if range(3).all(func(x: int) -> bool: return Protocole.num(v[x], 0, 9) == int(count[digits[x]])):
				_solve("coffre", key)
			else:
				_wrong(key, "Ce n'est pas le bon code")
				_shake(_n.coffre)
		"levier":
			if solved.has("leviers") or k > 3 or k in pulled or not _near(key, Vector2(i.leviers[k][0], i.levier_la[1])):
				return
			pulled.append(k)
			_lever(k, true)
			Son.play("levier", -3.0, 0.95 + 0.08 * pulled.size())
			if pulled != levers.slice(0, pulled.size()):
				_levers_up()
				_wrong(key, "Les leviers remontent")
			elif pulled.size() == 4:
				_solve("leviers", key)
		"bougie":
			if solved.has("bougies") or k > 4 or not _near(key, Vector2(i.bougie_la[0], i.bougies[k][2])):
				return
			burning[k] = not burning[k]
			_candle(k)
			Son.play("feu" if burning[k] else "vent", -8.0, 1.3)
			if burning == target:
				_solve("bougies", key)
		"dalle":
			_step_on(key, Vector2i(Protocole.num(d.get("x"), 0, 4), Protocole.num(d.get("z"), 0, 4)))


func _opened(k: int, key: String) -> void:
	## Une cachette vient d'être fouillée.
	var c: Array = place.info.cachettes[k]
	_quiet = 0.0
	if stash[k] < 0:
		burst("poussiere", Vector3(c[2], c[3], c[4]), 6)
		if key == my_key():
			say("Rien ici. De la poussière.", 1.4, Color("#c9d2ff"))
			Son.play("pas_bois_2", -6.0)
		return
	clues[key] = int(clues.get(key, 0)) + 1
	give(key, 1)
	burst("etincelle", Vector3(c[2], c[3] + 0.3, c[4]), 12)
	if key == my_key():
		Son.play("decouverte", -4.0)
		say("Un indice !" if alone() else "Un indice ! Dis-le aux autres", 1.8, Color("#ffe08a"))
		main.player.avatar.set_expression("surpris", 1.6)
	_stars_shown()


func _solve(m: String, key: String) -> void:
	if solved.has(m):
		return
	solved[m] = true
	_quiet = 0.0
	give(key, 2)
	place.joy = 1.0
	Son.play("serrure", -1.0)
	_settle_look(m)
	var n := 4 - solved.size()
	say("%s ! %s" % [{"coffre": "Le coffre s'ouvre", "leviers": "Les engrenages tournent", "bougies": "Les vitraux s'allument", "dalles": "Le chemin est trouvé"}[m], "Plus qu'un" if n == 1 else ("Encore %d" % n if n > 0 else "")] if n > 0 else "La porte s'ouvre !", 2.2, Color("#ffe08a"))
	if is_instance_valid(_ui) and m == "coffre":
		_clear_ui()
	if boss and n == 0:
		order("porte")


func _settle_look(m: String) -> void:
	## Ce qui change dans la pièce quand un mécanisme est résolu.
	var i := place.info
	if not _n.pierres.has(m):
		var k := MECAS.find(m)
		var g := put("gemme", Vector3(i.gemmes[k][0], i.gemmes[k][1], i.gemmes[k][2] + 0.02), 0.0, {"teinte_a": PIERRES[m]}, false)
		_n.pierres[m] = g
		g.scale = Vector3.ONE * 3.0
		create_tween().tween_property(g, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		burst("etincelle", Vector3(i.gemmes[k][0], i.gemmes[k][1], i.gemmes[k][2] + 0.2), 16)
	match m:
		"coffre":
			create_tween().tween_property(_n.couvercle, "rotation:x", -1.25, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			burst("etoile", Vector3(i.coffre[0], i.coffre[1] + 0.8, i.coffre[2] + 0.2), 14)
		"leviers":
			for k in 4:
				_lever(k, true)
		"bougies":
			burning = target.duplicate()
			for k in 5:
				_candle(k)
				if target[k]:
					burst("etincelle", Vector3(i.vitraux[k][0] + 0.2, i.vitraux[k][1] + 0.7, i.vitraux[k][2]), 8)
		"dalles":
			for v: Vector2i in way:
				lit[v] = true
				_paint_slab(v)
	_stars_shown()


func _wrong(key: String, why: String) -> void:
	lost += PERD[rank]
	Son.play("rate", -5.0, 1.1)
	if key == my_key():
		Settings.vibrate(40)
	say(why if PERD[rank] <= 0.0 else "%s : %d secondes de moins" % [why, int(PERD[rank])], 1.7, Color("#ffb0a0"))


func _shake(n: Node3D) -> void:
	var x := n.position.x
	var tw := create_tween()
	for k in 5:
		tw.tween_property(n, "position:x", x + (0.05 if k % 2 else -0.05), 0.05)
	tw.tween_property(n, "position:x", x, 0.05)


func _lever(k: int, down: bool) -> void:
	create_tween().tween_property(_n.leviers[k], "rotation:x", 1.15 if down else 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _levers_up() -> void:
	pulled.clear()
	await main._wait(0.45)
	if is_instance_valid(self) and not solved.has("leviers"):
		for k in 4:
			if k not in pulled:
				_lever(k, false)


func _candle(k: int) -> void:
	_n.flammes[k].visible = burning[k]
	var c: Color = VITRAUX[panes[k]]
	(_n.vitraux[k].material_override as ShaderMaterial).set_shader_parameter("teinte_a", c.lightened(0.12) if burning[k] else c.darkened(0.45))
	place.lights.put("bougie%d" % k, Interieur.ORIGIN + Vector3(-7.0, 1.7, place.info.bougies[k][2]), c, 0.55 if burning[k] else 0.0, 2.6)


# --- les dalles -----------------------------------------------------------------------------------------------------------------------------------------------

func _paint_slab(v: Vector2i) -> void:
	(_n.dalles[v].material_override as ShaderMaterial).set_shader_parameter("teinte_a", Color("#b9f0d0") if lit.has(v) else _slab(v))


func _step_on(key: String, v: Vector2i) -> void:
	if solved.has("dalles") or key != my_key() and at_of(key).distance_to(cell_at(v)) > 2.2:
		return
	var k := way.find(v)
	if k < 0:
		# ce n'est pas la bonne : elle s'enfonce, et l'on repart du bas
		steps.erase(key)
		var s: MeshInstance3D = _n.dalles[v]
		var tw := create_tween()
		tw.tween_property(s, "position:y", -0.34, 0.10)
		tw.tween_interval(0.5)
		tw.tween_property(s, "position:y", 0.0, 0.3)
		burst("coton", Vector3(cell_at(v).x, 0.3, cell_at(v).y), 12)
		if key == my_key():
			lost += PERD[rank]
			Son.play("nuage", -3.0)
			say("Pouf ! On repart du bas", 1.5, Color("#c9d2ff"))
			main.player.stop_path()
			main.player.teleport(place.to_world(Vector2(clampf(cell_at(v).x, -1.8, 1.8), 1.72)), Vector2(0, -1))
			_cell = Vector2i(-9, -9)
		return
	if k == 0:
		steps[key] = 0
	elif int(steps.get(key, -9)) >= k - 1:
		steps[key] = maxi(k, int(steps[key]))
	elif not lit.has(v) and key == my_key():
		say("Pars de la dalle du bas", 1.4)
	if not lit.has(v):
		lit[v] = true
		_quiet = 0.0
		Son.play("borne_bip", -8.0, 0.9 + 0.07 * k)
		burst("etincelle", Vector3(cell_at(v).x, 0.2, cell_at(v).y), 5)
		_paint_slab(v)
		_stars_shown()
	if k == way.size() - 1 and int(steps.get(key, -9)) == k:
		_solve("dalles", key)


# --- le coffre à code ----------------------------------------------------------------------------------------------------------------------------------------

func _clear_ui() -> void:
	if is_instance_valid(_ui):
		_ui.queue_free()
		hold(false)
	_ui = null


func _code_ui() -> void:
	_clear_ui()
	hold(true)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = MOUSE_FILTER_STOP
	_ui.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_clear_ui.call_deferred())
	add_child(_ui)
	var p := PanelContainer.new()
	p.name = "Code"
	p.add_theme_stylebox_override("panel", Style.box(Style.CREME, 34, 22, 14))
	_ui.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	p.add_child(h)
	var known := full_clue("coffre")
	for k in 3:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(v)
		var up := Bouton.disc("fleche_h", 70.0, Style.CIEL, Color.WHITE)
		up.name = "Plus%d" % k
		v.add_child(up)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Style.box(Color.WHITE, 18, 6, 0))
		box.custom_minimum_size = Vector2(96, 92)
		v.add_child(box)
		var l := Style.label(str(_wheel[k]), 62, Style.NUIT, Style.F_TITRE)
		l.name = "Chiffre%d" % k
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		var down := Bouton.disc("fleche_b", 70.0, Style.CIEL, Color.WHITE)
		down.name = "Moins%d" % k
		v.add_child(down)
		for b: Array in [[up, 1], [down, 9]]:
			b[0].size_flags_horizontal = SIZE_SHRINK_CENTER
			b[0].pressed.connect(func() -> void:
				_wheel[k] = (int(_wheel[k]) + int(b[1])) % 10
				l.text = str(_wheel[k])
				Son.play("tic", -6.0, 1.0 + 0.04 * int(_wheel[k])))
		if known:
			var t := TextureRect.new()
			t.texture = picture(digits[k])
			t.custom_minimum_size = Vector2(58, 58)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			v.add_child(t)
			v.move_child(t, 0)
	var ok := Bouton.pill("Ouvrir", Style.MENTHE, "cle", 30)
	ok.name = "Ouvrir"
	ok.size_flags_vertical = SIZE_SHRINK_CENTER
	ok.pressed.connect(func() -> void:
		var w := _wheel.duplicate()
		_clear_ui()
		act({"a": "code", "v": w}))
	h.add_child(ok)
	p.reset_size()
	p.position = Vector2((size.x - p.size.x) * 0.5, size.y - p.size.y - Style.safe_margins(self).w - 12.0)


func picture(s: String) -> Texture2D:
	## Gardée sous la main : rechargée à chaque image, elle resterait blanche.
	if not _pics.has(s):
		_pics[s] = load("res://assets/icons/mystere/%s.png" % s)
	return _pics[s]


# --- chaque image ------------------------------------------------------------------------------------------------------------------------------------------------

func left_time() -> float:
	return TEMPS[rank] - lost - (step_t if step_ == "jeu" else float(_told.get("fini", 0.0)))


func _turn(delta: float) -> void:
	_mine = maxf(0.0, _mine - delta)
	_my_key(delta)
	if step_ == "jeu":
		_told["fini"] = step_t
		_quiet += delta
		_twinkle(delta)
		var v := cell_of(me_at())
		if v != _cell:
			_cell = v
			if v.x >= 0 and not solved.has("dalles"):
				act({"a": "dalle", "x": v.x, "z": v.y})
	if boss:
		for c in pals:
			_help("b%d" % pals.find(c), c, delta)
			c.step(delta)
		_apart(delta)
		if _spread(delta):
			_said -= 0.17
			if _said <= 0.0:
				_said = 0.6
				recess.tell(_state())
		if step_ == "jeu" and left_time() <= 0.0:
			order("porte", {"ok": false})
		elif step_ == "porte" and (step_t > 9.0 or step_t > 1.8 and keys().any(func(k: String) -> bool: return at_of(k).distance_to(Vector2(place.info.close[0], place.info.close[1] + 1.1)) < 1.1)):
			order("fini", {"ok": info.get("ok", true)})
	else:
		for c in pals:
			c.follow(c.job.get("p", c.at), delta)


func _my_key(delta: float) -> void:
	var k: Dictionary = pad.keys.main
	if _search > 0.0:
		_search += delta
		k.gauge = clampf(_search / FOUILLE, 0.02, 0.98)
		k.on = true
		if _search >= FOUILLE:
			_search = 0.0
			k.gauge = 1.0
			act({"a": "fouille", "i": _near_spot})
		return
	var q := _target(me_at())
	k.on = not q.is_empty() and not held
	k.gauge = 1.0
	var a: String = q[0] if not q.is_empty() else ""
	k.cap = {"": "", "fouille": "Fouiller", "coffre": "Le code", "levier": "Tirer", "bougie": ""}[a]
	k.tex = Style.icon({"": "main", "fouille": "recherche", "coffre": "cle", "levier": "deplacer", "bougie": "braise"}[a])
	k.col = Style.CORAIL
	if a == "levier":
		k.col = (LEVIERS[q[1]][1] as Color).darkened(0.08)
	elif a == "bougie":
		k.cap = "Éteindre" if burning[q[1]] else "Allumer"
		k.col = (VITRAUX[panes[q[1]]] as Color).darkened(0.08)
	# « Le dire » n'est là que s'il y a quelque chose à dire à quelqu'un
	var n := untold().size() if crew.size() > 1 and step_ == "jeu" else 0
	if n > 0 and not pad.keys.has("dire"):
		pad.add_key("dire", "parler", Style.SOLEIL, 70, Vector2(330, 120), "Le dire")
	elif n == 0 and pad.keys.has("dire"):
		pad.keys.erase("dire")


func _twinkle(delta: float) -> void:
	## Là où il reste quelque chose à fouiller, ça brille de temps en temps.
	_spark -= delta
	if _spark > 0.0:
		return
	_spark = 0.55
	var l := range(stash.size()).filter(func(k: int) -> bool: return not found.has(k))
	if not l.is_empty():
		var c: Array = place.info.cachettes[l.pick_random()]
		burst("etincelle", Vector3(c[2], c[3] + 0.2, c[4]), 3)


func _state() -> Dictionary:
	return {"e": "chambre", "o": solved.keys(), "l": pulled, "b": burning, "f": found.keys().map(func(k: int) -> Array: return [k, found[k]]), "d": told, "q": lost, "c": lit.keys().map(func(v: Vector2i) -> int: return v.x + v.y * 5)}


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if not chief or boss:
		return
	match Protocole.text(d.get("e"), 12):
		"habitant":
			var key := Protocole.text(d.get("b"), 4)
			if bot(key):
				_did(key, d)
		"chambre":
			_catch_up(d)


func _catch_up(d: Dictionary) -> void:
	## L'état chez celui qui mène : ce qui est trouvé ou résolu l'est pour tout le monde.
	for m: Variant in Protocole.list(d.get("o"), 4):
		if m is String and m in MECAS and not solved.has(m):
			solved[m] = true
			_settle_look(m)
	for x: Variant in Protocole.list(d.get("f"), 16):
		var v := Protocole.list(x, 2)
		if v.size() == 2:
			var k := Protocole.num(v[0], 0, stash.size() - 1)
			var key := Protocole.text(v[1], 12)
			if not found.has(k) and key in keys():
				found[k] = key
	for x: Variant in Protocole.list(d.get("d"), 8):
		var k := Protocole.num(x, 0, pieces.size() - 1)
		if k not in told:
			told.append(k)
	for x: Variant in Protocole.list(d.get("c"), 25):
		var k := Protocole.num(x, 0, 24)
		var v := Vector2i(k % 5, k / 5)
		if v in way and not lit.has(v):
			lit[v] = true
			_paint_slab(v)
	lost = Protocole.real(d.get("q"), 0.0, 900.0)
	_stars_shown()
	if _mine > 0.0:
		return
	var l := Protocole.list(d.get("l"), 4).filter(func(x: Variant) -> bool: return x is int and x >= 0 and x < 4)
	if l != pulled and not solved.has("leviers"):
		pulled = l
		for k in 4:
			_lever(k, k in pulled)
	var b := Protocole.list(d.get("b"), 5)
	if b.size() == 5 and not solved.has("bougies"):
		for k in 5:
			if burning[k] != Protocole.yes(b[k]):
				burning[k] = not burning[k]
				_candle(k)


# --- l'habitant qui cherche avec nous -------------------------------------------------------------------------------------------------------------------------

func _bot_does(key: String, d: Dictionary) -> void:
	if not alone():
		recess.tell({"e": "habitant", "b": key}.merged(d))
	_did(key, d)


func _help(key: String, c: Copain, delta: float) -> void:
	if step_ == "porte":
		if c.arrived() and step_t > 1.0 and not c.job.has("sorti"):
			c.job["sorti"] = true
			c.go(place.to_world(Vector2(0.9, place.info.close[1] + 1.4)))
		return
	if step_ != "jeu":
		return
	c.pace = 2.6
	var j: Dictionary = _bots.get_or_add(key, {"etat": "", "wait": randf_range(2.0, 4.0)})
	j.wait = float(j.wait) - delta
	if float(j.wait) > 0.0 or not c.arrived():
		return
	match j.etat:
		"va":
			# arrivé devant la cachette
			var k: int = j.k
			var v: Array = place.info.cachettes[k]
			if found.has(k) or place.to_room(c.at).distance_to(spot(k)) > 1.2:
				j.etat = ""
				return
			c.face = (Vector2(v[2], v[4]) - place.to_room(c.at)).normalized()
			c.rig.play_action("pickup", 0.1, 1.0)
			j.etat = "cherche"
			j.wait = [1.6, 2.0, 2.4][rank]
		"cherche":
			_bot_does(key, {"a": "fouille", "i": j.k})
			if found.get(j.k, "") == key and stash[j.k] >= 0:
				c.say("J'ai un indice !", 1.6)
				c.hop(0.35)
				j.etat = "dit"
				j.wait = 1.7
			else:
				c.say("Rien ici…", 1.3)
				j.etat = ""
				j.wait = randf_range(0.8, 1.8)
		"dit":
			c.say("Regarde, c'est noté !", 1.8)
			_bot_does(key, {"a": "dit"})
			j.etat = ""
			j.wait = randf_range(2.5, 4.5) + 1.5 * rank
		_:
			var l := range(stash.size()).filter(func(k: int) -> bool: return not found.has(k) and spot(k).distance_to(me_at()) > 1.6)
			if not l.is_empty():
				var at := place.to_room(c.at)
				l.sort_custom(func(a: int, b: int) -> bool: return at.distance_to(spot(a)) < at.distance_to(spot(b)))
				j["k"] = l[mini(randi() % 2, l.size() - 1)]
				j.etat = "va"
				_walk(c, spot(j.k))
			elif _quiet > 32.0:
				# plus rien à fouiller, et rien n'avance : il montre un mécanisme dont on sait tout
				_quiet = 12.0
				for m: String in MECAS:
					if not solved.has(m) and full_clue(m):
						_walk(c, [Vector2(place.info.coffre[3] + 1.0, place.info.coffre[4] + 0.2), Vector2(place.info.levier_la[0] - 1.9, place.info.levier_la[1] + 0.4), Vector2(place.info.bougie_la[0] + 0.6, place.info.bougies[4][2] + 1.3), Vector2(3.3, 1.6)][MECAS.find(m)])
						c.say({"coffre": "Le coffre ! Il faut compter ce qu'il y a sur les étagères", "leviers": "Les leviers ! Suis l'ordre des couleurs", "bougies": "Les bougies ! Regarde les vitraux", "dalles": "Les dalles ! Suis les étoiles, en partant du bas"}[m], 4.5)
						break
				j.wait = 4.0
			else:
				j.wait = 0.8


func _walk(c: Copain, goal: Vector2) -> void:
	## Il contourne le tapis de dalles : lui aussi, il connaît le piège.
	var from := place.to_room(c.at)
	var half: float = place.info.dalles[0] * 2.5 + 0.35
	var box := Rect2(-half, float(place.info.dalles[2]) - half, half * 2.0, half * 2.0)
	var pts := [from, goal]
	if _crosses(box, from, goal):
		var e := box.grow(0.25)
		var corners := [e.position, Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)]
		var best := 1e9
		for a in 4:
			for b: int in [a, (a + 1) % 4, (a + 3) % 4]:
				var way_ := [from, corners[a], corners[b], goal]
				if range(3).any(func(x: int) -> bool: return _crosses(box, way_[x], way_[x + 1])):
					continue
				var l: float = from.distance_to(corners[a]) + corners[a].distance_to(corners[b]) + corners[b].distance_to(goal)
				if l < best:
					best = l
					pts = way_
	var out := PackedVector2Array()
	for k in range(1, pts.size()):
		out.append_array(place.walk.find_path(place.to_world(pts[k - 1]), place.to_world(pts[k])))
	c.go(place.to_world(goal))
	if out.size() > 0:
		c.path = out
		c._k = 0


static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	for k in range(1, 24):
		if r.has_point(a.lerp(b, k / 24.0)):
			return true
	return false


# --- la fin -------------------------------------------------------------------------------------------------------------------------------------------------------

func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"porte":
			_clear_ui()
			_won = Protocole.yes(d.get("ok", true))
			pad.keys.erase("dire")
			for k in 2:
				create_tween().tween_property(_n.battants[k], "rotation:y", 1.75 * (1 if k == 0 else -1), 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
			Son.play("grande_porte", -2.0)
			if _won:
				put("tresor", Vector3(place.info.close[0], 0.02, place.info.close[1] + 0.45))
				burst("etoile", Vector3(place.info.close[0], 1.4, place.info.close[1] + 0.6), 20)
				say("La porte s'ouvre ! Sortez !", 2.4, Color("#ffe08a"))
			else:
				say("Le professeur a retrouvé la clé. Presque !", 3.0, Color("#c9d2ff"))
		"fini":
			_won = Protocole.yes(d.get("ok", true))
			over()


func cheers(_c: Copain, _res: Dictionary) -> bool:
	return _won


func result() -> Dictionary:
	var left := clampf(left_time() / float(TEMPS[rank]), 0.0, 1.0)
	var used := int(clampf(float(_told.get("fini", 0.0)) + lost, 0.0, float(TEMPS[rank])))
	var pts := float(PAIE[rank]) * (0.75 + 0.6 * left) if _won else float(PAIE[rank]) * 0.35 + 2.0 * solved.size()
	var l := []
	if _won:
		l.append(["chrono", "Sortis en %d min %02d" % [used / 60, used % 60]])
	l.append(["cadenas", "Mécanismes résolus : %d sur 4" % solved.size()])
	l.append(["recherche", "Indices trouvés par toi : %d" % int(clues.get(my_key(), 0))])
	if crew.size() > 1:
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": (3 if left > 0.40 else 2) if _won else 1, "part": 1.0, "mot": "Vous êtes sortis !" if _won else "La prochaine fois sera la bonne", "lignes": l, "gagne": _won, "points": roundi(pts)}


func left_by(id: int) -> void:
	# celui qui part laisse ses notes sur la table
	for s: int in found:
		if found[s] == str(id) and stash[s] >= 0 and stash[s] not in told:
			told.append(stash[s])
	super(id)
	steps.erase(str(id))
	_stars_shown()


func lead() -> void:
	super()
	_bots.clear()


func _exit_tree() -> void:
	for k in 5:
		if is_instance_valid(place):
			place.lights.put("bougie%d" % k, Interieur.ORIGIN, Color.WHITE, 0.0, 1.0)
	super()


# --- le regard et l'affichage --------------------------------------------------------------------------------------------------------------------------------------

func camera(delta: float) -> Array:
	var q := me_at()
	var i := place.info
	if step_ in ["porte", "fini"]:
		return glide(Vector3(0, 3.0, 0.9), Vector3(0, 1.5, -6.7), 46.0, delta, 2.2)
	if is_instance_valid(_ui) or not solved.has("coffre") and q.distance_to(Vector2(i.coffre[3], i.coffre[4])) < 1.5:
		# devant les étagères, pour bien compter
		return glide(Vector3(i.coffre[0], 3.0, -1.5), Vector3(i.coffre[0], 2.0, -6.7), 52.0, delta, 3.0) if is_instance_valid(_ui) else glide(Vector3(i.coffre[0], 3.1, -1.3), Vector3(i.coffre[0], 2.35, -6.7), 48.0, delta, 3.0)
	if not solved.has("leviers") and absf(q.x - float(i.levier_la[0])) < 2.2 and q.y < -4.6:
		return glide(Vector3(i.levier_la[0], 3.1, -0.9), Vector3(i.levier_la[0], 1.3, -6.7), 46.0, delta, 3.0)
	if q.x < -5.7 and q.y > -4.6 and q.y < 0.7:
		return glide(Vector3(-4.2, 4.3, 2.5), Vector3(-7.1, 0.9, -2.3), 48.0, delta, 2.6)
	return follow_me(delta, 6.6, 6.4, Vector2(4.6, 3.2), 48.0)


func tune() -> String:
	return "musee"


func _tags() -> void:
	if step_ == "jeu":
		_names(1.55)


func _paint() -> void:
	if step_ != "jeu":
		return
	# le temps, et les quatre pierres de la porte
	var left := left_time()
	var c := _plate(500.0)
	var o := Vector2(c.x - 198.0, c.y)
	draw_arc(o, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / float(TEMPS[rank]), 0.0, 1.0), 48, Style.CORAIL if left < 30.0 else Style.LAVANDE, 8.0, true)
	draw_texture_rect(Style.icon("chrono"), Rect2(o - Vector2(17, 17), Vector2(34, 34)), false, Style.NUIT)
	_text_in(Style.F_TITRE, "%d:%02d" % [int(maxf(0.0, left)) / 60, int(maxf(0.0, left)) % 60], Vector2(c.x - 106.0, c.y), 34, Style.CORAIL if left < 30.0 else Style.NUIT)
	for k in 4:
		var m: String = MECAS[k]
		var p := Vector2(c.x + 4.0 + 68.0 * k, c.y)
		var on := solved.has(m)
		draw_circle(p, 27, PIERRES[m] if on else Color(Style.NUIT, 0.10), true, -1, true)
		draw_arc(p, 27, 0, TAU, 40, (PIERRES[m] as Color).darkened(0.15), 4.0, true)
		draw_texture_rect(Style.icon("valider" if on else SIGNES[m]), Rect2(p - Vector2(17, 17), Vector2(34, 34)), false, Color.WHITE if on else Color(Style.NUIT, 0.55))
	_cards()
	_marks()
	if not is_instance_valid(_ui):
		_text(Style.F_FORT, _advice(), Vector2(size.x * 0.5, size.y - Style.safe_margins(self).w - 26.0), 24, Color("#ffe08a"))


func _marks() -> void:
	## Une loupe au-dessus de ce que l'on peut fouiller, quand on s'en approche.
	for k in stash.size():
		if found.has(k) or spot(k).distance_to(me_at()) > 3.2:
			continue
		var v: Array = place.info.cachettes[k]
		var p := over_head(Interieur.ORIGIN + Vector3(v[2], v[3] + 0.55, v[4]))
		if p.x < -9000.0:
			continue
		p.y += sin(Time.get_ticks_msec() * 0.005) * 4.0
		draw_circle(p, 24, Color(Style.CREME, 0.95), true, -1, true)
		draw_texture_rect(Style.icon("recherche"), Rect2(p - Vector2(16, 16), Vector2(32, 32)), false, Style.CORAIL)


func _cards() -> void:
	## Ce que je sais de chaque mécanisme, à gauche. L'œil : je suis seul à le savoir.
	var m := Style.safe_margins(self)
	var y := m.y + 108.0
	for what: String in MECAS:
		var l := range(pieces.size()).filter(func(k: int) -> bool: return pieces[k][0] == what and knows(k))
		if l.is_empty() or solved.has(what):
			continue
		var r := Rect2(m.x + 12.0, y, 268.0, 66.0)
		draw_style_box(Style.box(Color(Style.CREME, 0.95), 20, 0, 4, 4, PIERRES[what]), r)
		draw_texture_rect(Style.icon(SIGNES[what]), Rect2(r.position + Vector2(11, 15), Vector2(36, 36)), false, (PIERRES[what] as Color).darkened(0.25))
		_clue(what, l, Rect2(r.position + Vector2(56, 0), Vector2(206, 66)))
		if crew.size() > 1 and l.any(func(k: int) -> bool: return k not in told):
			var q := Vector2(r.end.x + 2.0, r.position.y + 6.0)
			draw_circle(q, 17, Style.SOLEIL, true, -1, true)
			draw_texture_rect(Style.icon("oeil"), Rect2(q - Vector2(12, 12), Vector2(24, 24)), false, Style.NUIT)
		y += 74.0


func _clue(what: String, l: Array, r: Rect2) -> void:
	## Le dessin de ce que l'on sait : rien que des images, et des chiffres. Ce qui manque est un point d'interrogation.
	var cy := r.get_center().y
	var known := func(k: int, all: Array) -> bool: return l.any(func(p: int) -> bool: return k in _part(all, pieces[p][1], pieces[p][2]))
	match what:
		"coffre":
			for k in 3:
				draw_texture_rect(picture(digits[k]), Rect2(Vector2(r.position.x + 4.0 + 68.0 * k, cy - 25.0), Vector2(50, 50)), false)
				if k < 2:
					_text_in(Style.F_TITRE, "›", Vector2(r.position.x + 61.0 + 68.0 * k, cy - 3.0), 32, Style.NUIT)
		"leviers":
			for k in 4:
				var p := Vector2(r.position.x + 25.0 + 50.0 * k, cy)
				var on: bool = known.call(k, levers)
				draw_circle(p, 20, LEVIERS[levers[k]][1] if on else Color(Style.NUIT, 0.10), true, -1, true)
				_text_in(Style.F_TITRE, str(k + 1) if on else "?", p, 25, Style.NUIT if on else Color(Style.NUIT, 0.35))
		"bougies":
			for k in 5:
				var p := Vector2(r.position.x + 20.0 + 41.0 * k, cy)
				var on: bool = known.call(k, panes)
				draw_style_box(Style.box(VITRAUX[panes[k]] if on else Color(Style.NUIT, 0.10), 14, 0, 0), Rect2(p - Vector2(17, 26), Vector2(34, 52)))
				if not on:
					_text_in(Style.F_TITRE, "?", p, 24, Color(Style.NUIT, 0.35))
				elif target[k]:
					draw_circle(p + Vector2(0, 6), 14, Color(1, 1, 1, 0.92), true, -1, true)
					draw_texture_rect(Style.icon("braise"), Rect2(p + Vector2(-12, -6), Vector2(24, 24)), false, Color("#ff7a22"))
				else:
					draw_line(p + Vector2(-9, -3), p + Vector2(9, 15), Color(Style.NUIT, 0.55), 5.0, true)
					draw_line(p + Vector2(9, -3), p + Vector2(-9, 15), Color(Style.NUIT, 0.55), 5.0, true)
		"dalles":
			_text_in(Style.F_FORT, "Suis les étoiles" if l.size() == pieces.filter(func(p: Array) -> bool: return p[0] == "dalles").size() else ("Le début du chemin" if int(pieces[l[0]][1]) == 0 else "La fin du chemin"), r.get_center() - Vector2(4, 0), 21, Style.NUIT)


func _advice() -> String:
	## Ce qu'il reste à faire, en quelques mots.
	var q := me_at()
	var i := place.info
	if not untold().is_empty() and crew.size() > 1:
		return "Toi seul connais cet indice : touche « Le dire »"
	if not solved.has("coffre") and q.distance_to(Vector2(i.coffre[3], i.coffre[4])) < 1.9:
		return "Compte ce qu'il y a sur les étagères" if full_clue("coffre") else "Trois chiffres… Il manque l'indice du coffre"
	if not solved.has("leviers") and absf(q.x - float(i.levier_la[0])) < 2.4 and q.y < -4.4:
		return "Tire-les dans l'ordre des numéros" if full_clue("leviers") else "Dans quel ordre ? Il manque un indice"
	if not solved.has("bougies") and q.x < -5.7 and q.y > -4.8 and q.y < 0.9:
		return "Allume celles qui ont une flamme, éteins les autres" if full_clue("bougies") else "Lesquelles allumer ? Il manque un indice"
	if not solved.has("dalles") and absf(q.x) < 2.9 and q.y < 2.0 and q.y > -4.6:
		return "Marche sur les étoiles, du bas jusqu'en haut" if full_clue("dalles") else "Une mauvaise dalle, et pouf ! Il manque un indice"
	var n := pieces.size()
	for k in stash.size():
		if found.has(k) and stash[k] >= 0:
			n -= 1
	if n > 0:
		return "Fouille la pièce : il reste %d indices" % n if n > 1 else "Fouille la pièce : il reste un indice"
	return "Tous les indices sont trouvés : aux mécanismes !"
