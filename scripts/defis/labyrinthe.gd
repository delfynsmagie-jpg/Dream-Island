class_name Labyrinthe
extends PartieDefi
## Le labyrinthe du jour : trouver la cloche, au cœur des haies. En chemin, des portes : les unes veulent deux personnes, chacune sur sa dalle ;
## les autres, une clé cachée. Seul, un habitant nous accompagne et monte sur la seconde dalle. Le plan change à minuit (voir Dedale).
## À plusieurs, celui qui mène regarde qui est sur quelle dalle, et ouvre les portes pour tout le monde.

const NOMS := ["Le petit jardin", "Le grand jardin", "Le dédale"]
const PAIE := [60, 110, 190]         ## piécettes
const PREMIER := [140, 260, 420]     ## en plus, la première fois de la journée dans ce jardin-là
const ETOILE := 6                    ## chaque étoile d'or ramassée
const PIED := 0.66                   ## à cette distance du milieu d'une dalle, on est dessus
const ATTENTE := 45.0                ## le premier arrivé à la cloche attend les autres, pas plus longtemps
const INDICES := 3

var lab: LieuLabyrinthe
var maze: Dedale
var helper: Copain
var found: Array = []                ## numéros des portes dont on a la clé
var got: Array[int] = []             ## mes étoiles
var seen := {}                       ## allées où quelqu'un de l'équipe est passé : c'est le plan qui se dessine
var arrived := {}                    ## joueur -> secondes
var hints := INDICES

var _marks_: Array[Node3D] = []      ## les flèches d'un indice
var _mark_t := 0.0
var _down := {}                      ## « porte:dalle » -> vrai
var _first := -1.0
var _say_in := 6.0
var _told := {}
var _job := {}                       ## ce que fait l'habitant : {porte, dalle}
var _from := Vector2i(-9, -9)
var _noted := false                  ## celui qui mène sait que j'ai sonné la cloche
var _again := 0.0


func _prepare(d: Dictionary) -> void:
	lab = place as LieuLabyrinthe
	limit = 1500.0
	word_y = 168.0
	lab.show_maze(rank, d.get("jour", Plaisirs.today()))
	lab.open_entry(true)
	maze = lab.maze
	add_pad("Glisse pour marcher")
	pad.add_key("indice", "ampoule", Style.SOLEIL.darkened(0.04), 64, Vector2(118, 120), "Un indice")
	pad.hit.connect(func(_id: String) -> void: _hint())
	if alone():
		_helper()


func start_at() -> Array:
	var k := maxi(0, crew.find(recess.me()))
	return [Vector2(Interieur.ORIGIN.x + [0.0, -0.8, 0.8, 0.0][k % 4], Interieur.ORIGIN.z + LieuLabyrinthe.SUD + 2.3 + (0.9 if k == 3 else 0.0)), Vector2(0, -1)]


static func par(m: Dedale, stars_: int) -> float:
	## Le temps à battre pour trois étoiles, ou deux : aller d'un bon pas, en se trompant un peu.
	var base := m.way.size() * LieuLabyrinthe.PAS / 3.4
	return roundf((base * (2.7 if stars_ == 3 else 4.6) + 14.0 * m.gates.size() + 12.0) / 5.0) * 5.0


static func round_time(s: float) -> String:
	return "%d min %02d" % [int(s) / 60, int(s) % 60] if s >= 60.0 else "%d secondes" % int(s)


static func best(r: int) -> float:
	return float(Defis.mine().labyrinthe.temps.get(str(r), 0.0))


func camera(delta: float) -> Array:
	## De haut : les haies ne cachent jamais celui qui marche derrière.
	var p := main.player.global_position
	_eye = p if _eye == Vector3.INF or _eye.distance_to(p) > 6.0 else _eye.lerp(p, 1.0 - exp(-delta * 7.0))
	var up: float = [8.9, 8.7, 8.3][rank]
	return [_eye + Vector3(0, up, 4.6), _eye + Vector3(0, 0.2, -0.55), 44.0]


func quit_text() -> String:
	return "Le labyrinthe restera le même jusqu'à minuit. Tu pourras y revenir tout de suite."


func go() -> void:
	super()
	say("Trouve la cloche, au cœur du jardin !", 3.0, SOLEIL)


func _exit_tree() -> void:
	for n in _marks_:
		if is_instance_valid(n):
			n.queue_free()
	_marks_.clear()
	if is_instance_valid(helper):
		helper.queue_free()
	if is_instance_valid(lab):
		lab.open_entry(false)
	super()


# --- marcher ----------------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	var p := main.player.pos2()
	_look(p)
	for id: int in crew:
		if id != recess.me():
			_look(spot_of(id))
	_pick(p)
	if boss:
		_doors()
	if is_instance_valid(helper):
		_follow(delta)
	if not arrived.has(recess.me()) and p.distance_to(lab.at(maze.goal)) < 1.05:
		_ring()
	_again -= delta
	if not boss and _again <= 0.0:
		# ce que j'ai dit à l'instant où celui qui menait s'en allait s'est perdu : je le redis au suivant
		_again = 2.0
		for k in lab.doors.size():
			if k not in found:
				_told.erase("cle%d" % k)
		if arrived.has(recess.me()) and not _noted:
			recess.tell({"e": "sonne"})
	if _mark_t > 0.0:
		_mark_t -= delta
		for k in _marks_.size():
			var n := _marks_[k] as Sprite3D
			n.modulate.a = clampf(_mark_t, 0.0, 1.0) * (0.65 + 0.35 * sin(_clock * 6.0 - k * 0.9))
		if _mark_t <= 0.0:
			_wipe()
	if boss and (arrived.size() >= crew.size() or _first >= 0.0 and t > _first + ATTENTE or t >= limit):
		if not alone():
			recess.tell({"e": "fini"})
		over()


func _look(p: Vector2) -> void:
	if p.x < 9000.0 and lab.in_maze(p):
		seen[lab.cell(p)] = true


func _pick(p: Vector2) -> void:
	## Les étoiles d'or sont à chacun ; une clé sert à toute l'équipe.
	for k in lab.golds.size():
		if k not in got and p.distance_to(lab.golds[k].p) < 0.72:
			got.append(k)
			(lab.golds[k].n as Node3D).visible = false
			main.fx.burst("etoile", (lab.golds[k].n as Node3D).global_position, 12)
			Son.play("prendre", -3.0, 1.0 + 0.06 * got.size())
			Settings.vibrate(15)
	for k in lab.doors.size():
		if lab.doors[k].cle and k not in found and p.distance_to(lab.at(maze.gates[k].cle)) < 0.85:
			if boss:
				_key(k, recess.me())
			else:
				_key_mine(k)


func _key_mine(k: int) -> void:
	## Celui qui mène n'est pas loin d'un message : on la voit disparaître tout de suite, il confirme ensuite.
	if _told.has("cle%d" % k):
		return
	_told["cle%d" % k] = true
	recess.tell({"e": "cle", "k": k})


func _key(k: int, who: int) -> void:
	if k in found:
		return
	found.append(k)
	_keyed(k, who)
	if boss and not alone():
		recess.tell({"e": "cles", "k": k, "q": who})


func _keyed(k: int, who: int) -> void:
	var n: Node3D = lab.doors[k].cle
	n.visible = false
	main.fx.burst("etoile", n.global_position, 16)
	Son.play("decouverte", -4.0)
	Settings.vibrate(25)
	say("La clé ! Cherche la porte de la même couleur" if who == recess.me() else "%s a trouvé une clé !" % name_of(who), 2.4, lab.doors[k].couleur)


func _on(j: Vector2) -> bool:
	for id: int in crew:
		if spot_of(id).distance_to(j) < PIED:
			return true
	return is_instance_valid(helper) and helper.at.distance_to(j) < PIED


func _doors() -> void:
	## Qui est sur quelle dalle ? Deux en même temps, et la porte s'ouvre pour de bon.
	for k in lab.doors.size():
		var d := lab.doors[k]
		if d.open:
			continue
		if d.cle:
			var mid := (lab.at(maze.gates[k].a) + lab.at(maze.gates[k].b)) * 0.5
			if k in found and crew.any(func(id: int) -> bool: return spot_of(id).distance_to(mid) < 1.5):
				_open(k)
			continue
		var both := true
		for j in 2:
			var on := _on(d.dalles[j].p)
			both = both and on
			if on != bool(d.dalles[j].on):
				_pressed(k, j, on)
				if not alone():
					recess.tell({"e": "dalle", "k": k, "i": j, "on": on})
		if both:
			_open(k)


func _pressed(k: int, j: int, on: bool) -> void:
	lab.press(k, j, on)
	Son.play("declic" if on else "tic", -5.0, 1.0 if on else 0.8)
	if on and main.player.pos2().distance_to(lab.doors[k].dalles[j].p) < PIED + 0.2:
		Settings.vibrate(20)
		if not _told.has("dalle") and not lab.doors[k].dalles[1 - j].on:
			_told["dalle"] = true
			say("Reste là ! Il faut quelqu'un sur l'autre dalle", 2.6, lab.doors[k].couleur)


func _open(k: int) -> void:
	lab.open_door(k)
	_opened(k)
	if not alone():
		recess.tell({"e": "porte", "k": k})


func _opened(k: int) -> void:
	var n: Node3D = lab.doors[k].n
	main.fx.burst("etoile", n.global_position + Vector3(0, 1.4, 0), 18)
	Son.play("porte", -2.0)
	Son.play("succes", -8.0)
	Settings.vibrate(30)
	say("La porte s'ouvre !", 2.0, lab.doors[k].couleur)
	_wipe()


func _ring() -> void:
	## La cloche du cœur.
	arrived[recess.me()] = t
	_rung(recess.me())
	if boss:
		if _first < 0.0:
			_first = t
		if not alone():
			recess.tell({"e": "cloche", "q": recess.me()})
	else:
		recess.tell({"e": "sonne"})
	if arrived.size() < crew.size():
		say("Tu as trouvé ! On attend les autres", 3.0, SOLEIL)


func _rung(who: int) -> void:
	lab.chime()
	Son.play("cloches", -3.0)
	var p := lab.at(maze.goal)
	for k in 3:
		main.fx.burst(["etoile", "petale", "coeur"][k], Vector3(p.x, 1.9, p.y), 22)
	if who == recess.me():
		Settings.vibrate(60)
		main.player.avatar.play_action("happy")
	else:
		say("%s a trouvé la cloche !" % name_of(who), 2.4, SOLEIL)


# --- un indice ---------------------------------------------------------------------------------------------------------------------------------

func target(from: Vector2i) -> Vector2i:
	## Où il faut aller maintenant : une dalle, une clé, la porte ouverte, ou le cœur.
	for k in lab.doors.size():
		var d := lab.doors[k]
		if d.open:
			continue
		if d.cle:
			return maze.gates[k].a if k in found else maze.gates[k].cle
		var best_ := 0
		var bd := 999
		for j in 2:
			var l := maze.route(from, maze.gates[k].dalles[j], _shut()).size()
			if l > 0 and l < bd and not (d.dalles[j].on and main.player.pos2().distance_to(d.dalles[j].p) > PIED):
				bd = l
				best_ = j
		return maze.gates[k].dalles[best_]
	return maze.goal


func _shut() -> Array:
	return range(lab.doors.size()).filter(func(k: int) -> bool: return not lab.doors[k].open)


func _hint() -> void:
	if not running or hints <= 0 or _mark_t > 0.5 or arrived.has(recess.me()):
		Son.play("refus", -8.0)
		return
	var from := lab.cell(main.player.pos2())
	var l := maze.route(from, target(from), _shut())
	if l.size() < 2:
		say("Tu y es ! Regarde autour de toi", 2.0, SOLEIL)
		return
	hints -= 1
	pad.keys.indice.on = hints > 0
	_wipe()
	Son.play("magie", -5.0)
	for k in mini(8, l.size() - 1):
		var a := lab.at(l[k])
		var b := lab.at(l[k + 1])
		var s := Sprite3D.new()
		s.texture = Style.icon("fleche_d")
		s.pixel_size = 0.0062
		s.axis = Vector3.AXIS_Y
		s.shaded = false
		s.no_depth_test = false
		s.modulate = Color("#ffb52e")
		lab.add_child(s)
		var m := (a + b) * 0.5
		s.position = Vector3(m.x - Interieur.ORIGIN.x, 0.05, m.y - Interieur.ORIGIN.z)
		s.rotation.y = -atan2(b.y - a.y, b.x - a.x)
		_marks_.append(s)
	_mark_t = 9.0
	say("Suis les flèches" if hints > 0 else "Suis les flèches. C'était le dernier indice", 2.2, SOLEIL)


func _wipe() -> void:
	_mark_t = 0.0
	for n in _marks_:
		if is_instance_valid(n):
			n.queue_free()
	_marks_.clear()


# --- l'habitant qui nous accompagne --------------------------------------------------------------------------------------------------------------

func _helper() -> void:
	var who: Array = recess.players(1)
	if who.is_empty():
		return
	var s: Vector2 = start_at()[0]
	helper = Copain.make(main, who[0], s + Vector2(0.95, 0.5), Vector2(0, -1), lab, lab.walk)
	helper.at = s + Vector2(0.95, 0.5)
	_place_helper()
	helper.pace = 3.6
	pals = []


func _place_helper() -> void:
	# il est posé dans le lieu, qui est lui-même loin de l'île : sa place se compte dans le monde
	helper.global_position = Vector3(helper.at.x, 0.0, helper.at.y)


func _walk_to(c: Vector2i, last := Vector2.INF) -> void:
	## Par les allées, d'un milieu à l'autre.
	var l := maze.route(lab.cell(helper.at), c, _shut())
	if l.is_empty():
		return
	var pts := PackedVector2Array()
	for k in range(1, l.size()):
		pts.append(lab.at(l[k]))
	if last != Vector2.INF:
		pts.append(last)
	helper.path = pts
	helper.goal = pts[-1] if pts.size() > 0 else helper.at
	helper._k = 0


func _follow(delta: float) -> void:
	var p := main.player.pos2()
	var mine := lab.cell(p)
	# je suis sur une dalle : il court sur l'autre
	var job := {}
	for k in lab.doors.size():
		var d := lab.doors[k]
		if d.open or d.cle:
			continue
		for j in 2:
			if p.distance_to(d.dalles[j].p) < PIED + 0.25:
				job = {"k": k, "j": 1 - j}
		break
	if job != _job:
		_job = job
		_from = Vector2i(-9, -9)
		if not job.is_empty():
			helper.say(["J'y vais !", "Je prends l'autre !", "Ne bouge pas, j'arrive !"][randi() % 3], 2.0)
			_walk_to(maze.gates[job.k].dalles[job.j], lab.doors[job.k].dalles[job.j].p)
	if _job.is_empty():
		if not lab.in_maze(p):
			if helper.arrived() and helper.at.distance_to(p) > 1.9:
				helper.path = PackedVector2Array([p + (helper.at - p).normalized() * 1.1])
				helper._k = 0
		elif mine != _from:
			_from = mine
			var l := maze.route(lab.cell(helper.at), mine, _shut())
			if not lab.in_maze(helper.at) or l.size() > 2:
				_walk_to(mine)
				if helper.path.size() > 1:
					helper.path.resize(helper.path.size() - 1)      # il s'arrête une allée avant nous
	helper.pace = 4.6 if helper.at.distance_to(p) > 7.0 or not _job.is_empty() else 3.6
	helper.step(delta)
	_say_in -= delta
	if _say_in <= 0.0 and helper.words_left <= 0.0:
		_say_in = randf_range(9.0, 16.0)
		_chat(p)


func _chat(p: Vector2) -> void:
	for k in lab.doors.size():
		var d := lab.doors[k]
		if d.open:
			continue
		var mid := (lab.at(maze.gates[k].a) + lab.at(maze.gates[k].b)) * 0.5
		if p.distance_to(mid) < 3.0:
			helper.say("Il nous faut une clé de cette couleur." if d.cle else "Deux dalles à trouver : une pour toi, une pour moi.", 3.2)
			return
		break
	helper.say(["Je te suis !", "On est déjà passés par là, non ?", "Ça sent bon la feuille.", "À gauche ? À droite ?", "J'aurais dû semer des cailloux.", "Écoute… la cloche n'est pas loin."][randi() % 6], 2.6)


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	var k := Protocole.num(d.get("k"), 0, maxi(0, lab.doors.size() - 1))
	match Protocole.text(d.get("e"), 12):
		"cle":
			if boss and running and lab.doors[k].cle and spot_of(from).distance_to(lab.at(maze.gates[k].cle)) < 3.0:
				_key(k, from)
		"cles":
			if not boss and lab.doors[k].cle and k not in found:
				found.append(k)
				_keyed(k, Protocole.num(d.get("q"), 0, 1 << 30))
		"dalle":
			if not boss and not lab.doors[k].cle:
				_pressed(k, Protocole.num(d.get("i"), 0, 1), Protocole.yes(d.get("on")))
		"porte":
			if not boss and not lab.doors[k].open:
				lab.open_door(k)
				_opened(k)
		"sonne":
			if boss and running and not arrived.has(from) and spot_of(from).distance_to(lab.at(maze.goal)) < 3.5:
				arrived[from] = t
				if _first < 0.0:
					_first = t
				_rung(from)
			if boss and arrived.has(from):
				recess.tell({"e": "cloche", "q": from})
		"cloche":
			var who := Protocole.num(d.get("q"), 0, 1 << 30)
			if who == recess.me():
				_noted = true
			if not boss and who in crew and who != recess.me() and not arrived.has(who):
				arrived[who] = t
				_rung(who)
		"fini":
			if not boss and running:
				over()


func may_go_on() -> bool:
	return true


func lead() -> void:
	super()
	_first = arrived.values().min() if not arrived.is_empty() else -1.0


func left_by(id: int) -> void:
	super(id)
	arrived.erase(id)
	if crew.size() < 2 and not is_instance_valid(helper) and running:
		_helper()                        # l'ami s'en va : un habitant prend sa place, les portes s'ouvrent toujours
		if helper:
			helper.at = main.player.pos2()
			_place_helper()


# --- la fin ---------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	# les portes s'ouvrent à deux : si l'un sonne la cloche, tout le groupe a réussi. Celui qui n'est pas venu jusqu'à elle a une étoile
	var mine: float = arrived.get(recess.me(), 0.0)
	var won := not arrived.is_empty()
	var s := 0 if not won else 1 if mine <= 0.0 else 3 if mine <= par(maze, 3) else 2 if mine <= par(maze, 2) else 1
	var l := [["etoile", "%d étoile%s d'or sur %d" % [got.size(), "s" if got.size() > 1 else "", lab.golds.size()]]]
	l.append(["ampoule", "Sans un seul indice, bravo !" if hints == INDICES else "%d indice%s demandé%s" % [INDICES - hints, "s" if INDICES - hints > 1 else "", "s" if INDICES - hints > 1 else ""]])
	return {"etoiles": s, "gagne": won, "mot": CourseMousse.clock_text(mine) if mine > 0.0 else ("La cloche a sonné pour vous tous" if won else "La cloche est encore à trouver"), "lignes": l, "temps": mine, "points": 0}


# --- affichage --------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	if is_instance_valid(helper) and helper.words_left > 0.0:
		_bubble(over_head(helper.global_position + Vector3(0, 1.62, 0)), helper.words, clampf(helper.words_left * 4.0, 0.0, 1.0))
	var c := _plate(430.0)
	draw_texture_rect(Style.icon("chrono"), Rect2(c.x - 190, c.y - 21, 42, 42), false, Style.LAVANDE)
	draw_string(Style.F_TITRE, Vector2(c.x - 138, c.y + 12), "%d:%02d" % [int(t) / 60, int(t) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.NUIT)
	_count(Vector2(c.x - 18, c.y), "etoile", "%d/%d" % [got.size(), lab.golds.size()], Color("#ffc53d"))
	# ce qui reste à ouvrir
	var x := c.x + 128.0
	for k in lab.doors.size():
		var d := lab.doors[k]
		var col: Color = d.couleur
		draw_circle(Vector2(x + k * 34.0, c.y), 15.0, col if d.open else Color(col, 0.25), true, -1.0, true)
		if d.open:
			draw_texture_rect(Style.icon("valider"), Rect2(x + k * 34.0 - 10, c.y - 10, 20, 20), false, Color.WHITE)
		elif d.cle:
			draw_texture_rect(Style.icon("cle"), Rect2(x + k * 34.0 - 11, c.y - 11, 22, 22), false, col if k not in found else Color.WHITE)
	_map()


func _map() -> void:
	## Le plan se dessine à mesure que l'on avance : là où l'on est passé, et ce que l'on y a vu.
	var m := Style.safe_margins(self)
	var box := Vector2(262.0, 190.0)
	var s := minf(box.x / maze.w, box.y / maze.h)
	var full := Vector2(maze.w, maze.h) * s
	var o := Vector2(size.x - m.z - full.x - 30.0, m.y + 108.0)
	draw_style_box(Style.box(Color(Style.CREME, 0.90), 20, 0, 4), Rect2(o - Vector2(12, 12), full + Vector2(24, 24)))
	var spot := func(c: Vector2i) -> Vector2: return o + Vector2((c.x + 0.5) * s, full.y - (c.y + 0.5) * s)
	for c: Vector2i in seen:
		draw_rect(Rect2((spot.call(c) as Vector2) - Vector2(s, s) * 0.5, Vector2(s, s)), Color("#f3dfae"))
	var ink := Color("#5c8f4a")
	for c: Vector2i in seen:
		var q: Vector2 = spot.call(c)
		var h := s * 0.5
		for d in Dedale.COTES:
			if maze.inside(c + d) and maze.linked(c, c + d):
				continue
			if c == maze.start and d == Vector2i(0, -1):
				continue
			var a := Vector2(d.x, -d.y) * h
			var n := Vector2(a.y, a.x).abs()
			draw_line(q + a - n, q + a + n, ink, 3.0, true)
	for k in lab.doors.size():
		var g: Dictionary = maze.gates[k]
		var col: Color = lab.doors[k].couleur
		if (seen.has(g.a) or seen.has(g.b)) and not lab.doors[k].open:
			var a: Vector2 = spot.call(g.a)
			var b: Vector2 = spot.call(g.b)
			var n := (b - a).orthogonal().normalized() * s * 0.42
			draw_line((a + b) * 0.5 - n, (a + b) * 0.5 + n, col, 5.0, true)
		for c: Vector2i in g.dalles:
			if seen.has(c) and not lab.doors[k].open:
				draw_circle(spot.call(c), s * 0.26, col, true, -1.0, true)
	if seen.has(maze.goal):
		draw_circle(spot.call(maze.goal), s * 0.32, Color("#ffb52e"), true, -1.0, true)
	for id: int in crew:
		var p := spot_of(id)
		if p.x > 9000.0:
			continue
		var at_: Vector2 = o + Vector2(clampf((p.x - Interieur.ORIGIN.x) / LieuLabyrinthe.PAS + maze.w * 0.5, 0.0, maze.w) * s, full.y - clampf((Interieur.ORIGIN.z + LieuLabyrinthe.SUD - p.y) / LieuLabyrinthe.PAS, -0.3, maze.h) * s)
		draw_circle(at_, 8.5, Color.WHITE, true, -1.0, true)
		draw_circle(at_, 6.5, Style.CORAIL if id == recess.me() else Style.CIEL, true, -1.0, true)
