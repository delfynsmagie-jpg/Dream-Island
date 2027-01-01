class_name MiniGolf
extends JeuMaison
## Le Mini-Golf Fou : trois ou neuf trous, tirés chaque jour parmi douze. Tout le monde joue en même temps, chacun avec sa balle ; celles des
## autres ne gênent pas. On tire en arrière, et on lâche. Le moins de coups gagne. Chaque téléphone fait rouler sa propre balle et dit ses coups.

const PLUS := 8                      ## au bout de huit coups, on passe au trou suivant
const TEMPS := 80.0                  ## et au bout de ce temps-là aussi
const TITRE := 1.9
const BILAN := 3.8
const LOIN := 235.0                  ## pixels : le coup le plus fort
const ESSAIS := [7, 14]              ## combien de coups un habitant imagine avant de jouer
const FAUX := [0.085, 0.045]         ## et de combien il se trompe
const SOL := 0.12

var course: Array = []               ## [[trou, coupe], …]
var k := 0                           ## le trou en cours
var hole: GolfTrou
var balls := {}                      ## clé -> {b, n, coups, fini, notes, roule}
var moving := {}                     ## obstacle -> son modèle
var _flag: MeshInstance3D
var _dots: Array[MeshInstance3D] = []
var _centre := Vector2.ZERO
var _set: Array[Node3D] = []         ## le décor du trou en cours
var _word_in := 0.0
var _brain := {}                     ## l'habitant qui réfléchit : {key, left, best, bv, b, v, t}
var _sent := {}


static func program(day: int, n: int) -> Array:
	## Les trous du jour : les mêmes pour toute la ville. Le volcan garde la dernière place.
	var r := RandomNumberGenerator.new()
	r.seed = day * 7919 + n
	var l := range(GolfTrou.count() - 1)
	for i in range(l.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x: int = l[i]
		l[i] = l[j]
		l[j] = x
	l = l.slice(0, n - 1) if n > 3 or r.randf() < 0.34 else l.slice(0, n)
	if l.size() < n:
		l.append(GolfTrou.count() - 1)
	return l.map(func(h: int) -> Array: return [h, r.randi_range(0, 2)])


func _prepare(d: Dictionary) -> void:
	full = clampi(maxi(4, crew.size()), 4, 6)
	limit = 3600.0
	word_y = 190.0
	unit = "coup"
	var g: Array = place.info.golf
	_centre = Vector2(g[0], g[1])
	add_pad("")
	pad.sling = true
	pad.let_go.connect(_shoot)
	_fill(d, _bench)
	for key: String in keys():
		balls[key] = {"b": {}, "n": put("golf_trous/balle", Vector3.ZERO, 0.0, {"teinte_a": tint(key)}), "coups": 0, "fini": false, "notes": [], "think": randf_range(1.0, 3.0), "eau": 0.0}
	for i in 9:
		var m := put("golf_trous/balle", Vector3.ZERO, 0.0, {"teinte_a": Color("#fff6dd")}, false)
		m.scale = Vector3.ONE * (0.42 - 0.02 * i)
		m.visible = false
		_dots.append(m)
	course = program(Clock.today(), 9 if rank > 0 else 3)
	place.joy = 0.2


func _bench(i: int) -> Vector2:
	## Où l'on attend : derrière le trou, chacun à sa place.
	return _centre + Vector2((i - 2.5) * 1.25, -3.95)


func start_at() -> Array:
	return [place.to_world(_bench(seat_of(my_key()))), Vector2(0, 1)]


func may_move() -> bool:
	return false


func go() -> void:
	super()
	if boss:
		order("trou", {"k": 0, "l": course})


func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"trou":
			if d.has("l") and not boss:
				var l := []
				for x: Variant in Protocole.list(d.l, 9):
					if x is Array and x.size() == 2:
						l.append([Protocole.num(x[0], 0, GolfTrou.count() - 1), Protocole.num(x[1], 0, 2)])
				if not l.is_empty():
					course = l
			_lay(Protocole.num(d.get("k"), 0, course.size() - 1))
		"bilan":
			_sum_up()
		"fini":
			over()


func _lay(n: int) -> void:
	## Met le trou en place : le gazon, ses obstacles, le drapeau, et une balle pour chacun au départ.
	k = n
	for m in _set:
		m.queue_free()
	_set.clear()
	moving.clear()
	hole = GolfTrou.new(course[k][0], course[k][1])
	var o := Vector3(_centre.x, 0, _centre.y)
	var id: int = course[k][0]
	_set.append(place.prop("golf_trous/plat_%d" % id, o, 0.0, {}, false))
	_set.append(place.prop("golf_trous/trou_%d" % id, o))
	var c := o + Vector3(hole.cup.x, SOL + hole.height(hole.cup) + 0.004, hole.cup.y)
	_set.append(place.prop("golf_trous/coupe", c, 0.0, {}, false))
	_flag = place.prop("golf_trous/drapeau", c)
	_set.append(_flag)
	for i in hole.d.mobiles.size():
		var m: Dictionary = hole.d.mobiles[i]
		var at := o + Vector3((float(m.a[0]) + float(m.b[0])) * 0.5, SOL, (float(m.a[1]) + float(m.b[1])) * 0.5)
		if m.t == "pales":
			at.y = SOL + 1.62
		elif m.t == "pendule":
			at.y = 2.42
		var x := place.prop("golf_trous/" + String(m.t), at)
		moving[i] = x
		_set.append(x)
	for m in _set:
		marks.append(m)
	for key: String in balls:
		var s: Dictionary = balls[key]
		s.b = hole.ball()
		# les balles partent côte à côte, le temps du premier coup
		s.b.p = hole.start() + (Vector2(0, (seat_of(key) - 2.0) * 0.17) if key != my_key() else Vector2.ZERO)
		if not hole.inside(s.b.p):
			s.b.p = hole.start()
		s.coups = 0
		s.fini = false
		s.eau = 0.0
		s.think = randf_range(1.6, 4.0)
		(s.n as Node3D).visible = true
	_brain.clear()
	hole.way(hole.start())
	say(hole.d.nom, 1.9, Color("#ffe08a"))
	Son.play("page", -8.0)
	if k == 0:
		say("Tire en arrière, et lâche", 2.6)


func _sum_up() -> void:
	var s: Dictionary = balls[my_key()]
	var n := int(s.notes[k]) if s.notes.size() > k else PLUS
	say(_verdict(n), 2.4, Color("#ffe08a") if n <= int(hole.d.par) else Color("#c9d2ff"))
	if n <= int(hole.d.par):
		place.joy = 1.0


func _verdict(n: int) -> String:
	var p := n - int(hole.d.par)
	if n == 1:
		return "Trou en un coup !"
	if p < 0:
		return "%d coup%s de moins que prévu !" % [-p, "s" if p < -1 else ""]
	if p == 0:
		return "Pile comme les champions !"
	return "%d coups" % n


# --- mon coup --------------------------------------------------------------------------------------------------------------------------------------

func playing() -> bool:
	return step_ == "trou" and step_t > TITRE and running and not held


func my_turn() -> bool:
	var s: Dictionary = balls[my_key()]
	return playing() and not s.fini and not s.b.is_empty() and s.b.etat == "arret"


func _aim(px: Vector2) -> Vector2:
	## De combien on a tiré -> la vitesse du coup. De loin, le sol est vu de biais : on corrige, pour que la flèche suive le doigt.
	var s := size.y / 720.0
	var v := Vector2(px.x, px.y / 0.80) / maxf(0.5, s)
	var f := clampf((v.length() - 14.0) / LOIN, 0.0, 1.0)
	return v.normalized() * lerpf(0.55, GolfTrou.FORT, pow(f, 1.25)) if f > 0.0 else Vector2.ZERO


func _shoot(px: Vector2) -> void:
	if my_turn():
		strike(_aim(px))


func strike(v: Vector2) -> void:
	if not my_turn() or v.length() < 0.3:
		return
	var s: Dictionary = balls[my_key()]
	var p: Vector2 = s.b.p
	_hit(my_key(), v)
	act({"a": "coup", "p": [snappedf(p.x, 0.001), snappedf(p.y, 0.001)], "v": [snappedf(v.x, 0.001), snappedf(v.y, 0.001)], "n": int(s.coups), "k": k})
	main.player.avatar.play_action("throw" if main.player.avatar.has_anim("throw") else "tir", 0.06, 1.4)
	Settings.vibrate(18)


func _hit(key: String, v: Vector2) -> void:
	var s: Dictionary = balls[key]
	hole.hit(s.b, v)
	s.coups = int(s.coups) + 1
	_sound("golf_coup", key, -3.0, 0.9 + v.length() * 0.03)


func _sound(n: String, key: String, db: float, pitch := 1.0) -> void:
	Son.play(n, db if key == my_key() else db - 14.0, pitch)


func _did(key: String, d: Dictionary) -> void:
	if key == my_key() or not balls.has(key) or hole == null or Protocole.num(d.get("k"), 0, 8, -1) != k:
		return
	_apply(key, d)


func _apply(key: String, d: Dictionary) -> void:
	## Le coup d'un autre : sa balle part d'où elle est chez lui. Un coup de plus à la fois, jamais deux.
	var s: Dictionary = balls[key]
	var p: Array = Protocole.list(d.get("p"), 2)
	if p.size() != 2:
		return
	var at := Vector2(Protocole.real(p[0], -6.0, 6.0), Protocole.real(p[1], -4.0, 4.0))
	match Protocole.text(d.get("a"), 6):
		"coup":
			var v: Array = Protocole.list(d.get("v"), 2)
			if v.size() != 2 or s.fini:
				return
			s.b = hole.ball(at)
			s.coups = clampi(Protocole.num(d.get("n"), 1, PLUS + 2) - 1, int(s.coups), int(s.coups) + 2)
			_hit(key, Vector2(Protocole.real(v[0], -8.0, 8.0), Protocole.real(v[1], -8.0, 8.0)))
		"pose":
			s.b = hole.ball(at)
			s.coups = clampi(Protocole.num(d.get("n"), 0, PLUS + 2), int(s.coups), int(s.coups) + 1)
			if Protocole.yes(d.get("f")) and not s.fini:
				_finish(key, at.distance_to(hole.cup) < 0.2)


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if Protocole.text(d.get("e"), 12) == "habitant" and chief and not boss and hole:
		var key := Protocole.text(d.get("b"), 4)
		if key.begins_with("b") and balls.has(key) and Protocole.num(d.get("k"), 0, 8, -1) == k:
			_apply(key, d)


func hear_points(_v: Variant) -> void:
	pass                                 # chacun compte les coups qu'il voit : le même compte partout


func _finish(key: String, holed: bool) -> void:
	var s: Dictionary = balls[key]
	if s.fini:
		return
	s.fini = true
	while s.notes.size() < k:
		s.notes.append(PLUS)
	s.notes.append(mini(int(s.coups), PLUS))
	points[key] = s.notes.reduce(func(a: int, b: int) -> int: return a + b, 0)
	_fresh[key] = _clock
	if holed:
		(s.n as Node3D).visible = false
		var c := Vector3(_centre.x + hole.cup.x, SOL + 0.1, _centre.y + hole.cup.y)
		burst("confettis", c, 10 if key == my_key() else 4)
		_sound("golf_coupe", key, -1.0)
		var b := body(key)
		if b is Copain:
			(b as Copain).hop(0.5)
			(b as Copain).mood("rieur", 2.0)
	if key != my_key():
		return
	if holed:
		say("Dans le trou !" if int(s.coups) > 1 else "TROU EN UN COUP !", 1.6, Color("#ffe08a"))
		main.player.avatar.play_action("hourra" if int(s.coups) <= int(hole.d.par) else "happy")
		place.joy = 1.0
		Settings.vibrate(40)
	else:
		say("Huit coups : on passe au suivant", 1.8, Color("#c9d2ff"))


# --- chaque image --------------------------------------------------------------------------------------------------------------------------------

func worth(key: String) -> int:
	return -int(points.get(key, 0))      # au golf, le moins gagne


func _turn(delta: float) -> void:
	if hole == null:
		return
	var o := Vector3(_centre.x, 0, _centre.y)
	_move_things()
	for key: String in balls:
		_run(key, delta)
	_place_people(delta)
	_show_aim(o)
	if boss:
		_lead(delta)


func _move_things() -> void:
	for i: int in moving:
		var m: Dictionary = hole.d.mobiles[i]
		var s := hole.mover(m, step_t)
		var n: Node3D = moving[i]
		match m.t:
			"canard":
				n.position = Vector3(_centre.x + s.p.x, SOL - 0.03 + sin(step_t * 3.0) * 0.015, _centre.y + s.p.y)
				n.rotation.y = lerp_angle(n.rotation.y, 0.0 if s.sens > 0.0 else PI, 0.12)
			"pendule":
				n.rotation.x = -asin(clampf((s.p.y - (float(m.a[1]) + float(m.b[1])) * 0.5) / 2.05, -0.95, 0.95))
			"pales":
				n.rotation.x = s.a
			"herse":
				n.position.y = SOL + 0.56 * float(s.a)


func _run(key: String, delta: float) -> void:
	var s: Dictionary = balls[key]
	if s.b.is_empty() or s.fini:
		return
	var own := key == my_key() or key.begins_with("b") and boss
	var was := String(s.b.etat)
	if was in ["roule", "tuyau"]:
		var said := hole.roll(s.b, minf(delta, 0.1), step_t)
		match said:
			"mur":
				_sound("golf_mur", key, -10.0, randf_range(0.95, 1.1))
			"plot":
				_sound("bulle", key, -6.0, 1.3)
			"mobile":
				_sound("couine" if hole.d.mobiles[0].t == "canard" else "golf_mur", key, -6.0)
			"tuyau":
				_sound("glissade", key, -8.0, 1.2)
			"sort":
				_sound("bouchon", key, -6.0)
			"eau":
				_sound("plouf", key, -4.0, 1.2)
				burst("goutte", Vector3(_centre.x + s.b.p.x, SOL, _centre.y + s.b.p.y), 8)
				s.eau = 0.8
				s.coups = int(s.coups) + 1
				if key == my_key():
					say("À l'eau ! Un coup de plus", 1.5, Color("#9eeaff"))
	elif was == "eau" and float(s.eau) > 0.0:
		s.eau = float(s.eau) - delta
		if float(s.eau) <= 0.0:
			s.b = hole.ball(s.b.der)
			_settled(key, own)
	var n: Node3D = s.n
	n.visible = not s.fini and s.b.etat not in ["eau", "tuyau"]
	var p: Vector2 = s.b.p
	n.position = Vector3(_centre.x + p.x, SOL + GolfTrou.BALLE + float(s.b.y), _centre.y + p.y)
	var v: Vector2 = s.b.v
	if v.length() > 0.02:
		n.rotate(Vector3(v.y, 0, -v.x).normalized(), v.length() * delta / GolfTrou.BALLE)
	if was in ["roule", "tuyau"] and s.b.etat in ["arret", "dedans"]:
		_settled(key, own)


func _settled(key: String, own: bool) -> void:
	## La balle ne bouge plus : celui à qui elle est dit où elle est, et si c'est fini pour lui.
	if not own:
		return
	var s: Dictionary = balls[key]
	var holed: bool = s.b.etat == "dedans"
	var end := holed or int(s.coups) >= PLUS
	var d := {"a": "pose", "p": [snappedf(s.b.p.x, 0.001), snappedf(s.b.p.y, 0.001)], "n": int(s.coups), "f": end, "k": k}
	if key == my_key():
		act(d)
	elif not alone():
		recess.tell({"e": "habitant", "b": key}.merged(d))
	if end:
		_finish(key, holed)
	s.think = randf_range(0.7, 2.0)


func _place_people(delta: float) -> void:
	## Chacun suit sa balle, derrière le trou, sans se marcher dessus.
	var l := keys()
	l.sort_custom(func(a: String, b: String) -> bool: return _want(a) < _want(b))
	var x := -9.0
	for key: String in l:
		x = clampf(maxf(x + 0.85, _want(key)), -6.6, 6.6 - 0.85 * (l.size() - 1 - l.find(key)))
		var to := place.to_world(_centre + Vector2(x, -3.95))
		if key == my_key():
			var p := main.player.pos2()
			var step := (to - p).limit_length(delta * 3.4)
			main.player.place(p + step)
			main.player.dir = step.normalized() if step.length() > 0.02 else Vector2(0, 1)
			main.player.speed = step.length() / maxf(delta, 0.001)
		elif key.begins_with("b"):
			var c := bot(key)
			var step := (to - c.at).limit_length(delta * 3.0)
			c.follow(c.at + step, delta)
			if step.length() < 0.01:
				c.face = c.face.slerp(Vector2(0, 1), minf(1.0, delta * 6.0)) if c.face.length() > 0.1 else Vector2(0, 1)


func _want(key: String) -> float:
	var s: Dictionary = balls.get(key, {})
	return s.b.p.x + seat_of(key) * 0.001 if not s.is_empty() and not s.b.is_empty() else float(seat_of(key))


func _show_aim(o: Vector3) -> void:
	## Des points devant la balle : la direction et la force, jusqu'au premier rebond.
	var v := _aim(pad.pull()) if my_turn() else Vector2.ZERO
	var s: Dictionary = balls[my_key()]
	for i in _dots.size():
		var d := 0.20 + i * 0.05 + v.length() * 0.058 * i
		var p: Vector2 = s.b.p + v.normalized() * d if not s.b.is_empty() else Vector2.ZERO
		_dots[i].visible = v.length() > 0.3
		_dots[i].position = o + Vector3(p.x, SOL + 0.06 + hole.height(p), p.y)
	_flag.position.y = lerpf(_flag.position.y, SOL + hole.height(hole.cup) + (0.9 if balls.values().any(func(x: Dictionary) -> bool: return not x.b.is_empty() and not x.fini and x.b.p.distance_to(hole.cup) < 0.8 and x.b.etat == "roule") else 0.0), 0.15)


# --- celui qui mène --------------------------------------------------------------------------------------------------------------------------------

func _lead(delta: float) -> void:
	match step_:
		"trou":
			if step_t > TITRE:
				_think(delta)
			var done := balls.keys().all(func(key: String) -> bool: return balls[key].fini)
			if done and step_t > TITRE + 1.0 or step_t > TEMPS:
				for key: String in balls:
					if not balls[key].fini:
						balls[key].coups = PLUS
						_finish(key, false)
				order("bilan", {"k": k})
		"bilan":
			if step_t > BILAN:
				if k + 1 < course.size():
					order("trou", {"k": k + 1, "l": course})
				else:
					order("fini")
	_keep_told(delta)


func _keep_told(_delta: float) -> void:
	pass


func _think(delta: float) -> void:
	## Un habitant à la fois imagine ses coups, un petit bout par image : le jeu ne ralentit pas.
	if _brain.is_empty():
		for n in pals.size():
			var key := "b%d" % n
			var s: Dictionary = balls[key]
			s.think = float(s.think) - delta
			if not s.fini and s.b.etat == "arret" and float(s.think) <= 0.0:
				_brain = {"key": key, "left": ESSAIS[mini(rank, 1)], "best": Vector2.ZERO, "bv": 1e9, "b": {}, "v": Vector2.ZERO, "t": 0.0}
				break
		return
	var s: Dictionary = balls[_brain.key]
	if s.fini or s.b.etat != "arret":
		_brain.clear()
		return
	var budget := 46
	while budget > 0:
		if _brain.b.is_empty():
			if int(_brain.left) <= 0:
				_bot_plays(_brain.key, _brain.best)
				_brain.clear()
				return
			_brain.left = int(_brain.left) - 1
			var to := (hole.cup - s.b.p as Vector2)
			var straight := randf() < 0.45
			var v := to.normalized().rotated(randf_range(-0.14, 0.14)) * clampf(sqrt(to.length()) * 1.9 * randf_range(0.75, 1.35), 0.9, GolfTrou.FORT) if straight else Vector2.from_angle(randf() * TAU) * randf_range(1.2, GolfTrou.FORT)
			_brain.v = v
			_brain.b = hole.ball(s.b.p)
			_brain.t = 0.0
			hole.hit(_brain.b, v)
		var b: Dictionary = _brain.b
		while budget > 0 and b.etat in ["roule", "tuyau"] and float(_brain.t) < 7.0:
			hole._step(b, 1.0 / 60.0, step_t + float(_brain.t))
			_brain.t = float(_brain.t) + 1.0 / 60.0
			budget -= 1
		if b.etat not in ["roule", "tuyau"] or float(_brain.t) >= 7.0:
			var n := hole.value(b)
			if n < float(_brain.bv):
				_brain.bv = n
				_brain.best = _brain.v
			_brain.b = {}
			budget -= 6


func _bot_plays(key: String, v: Vector2) -> void:
	var s: Dictionary = balls[key]
	var miss: float = FAUX[mini(rank, 1)]
	v = (v.rotated(randf_range(-miss, miss)) * randf_range(1.0 - miss, 1.0 + miss)).limit_length(GolfTrou.FORT)
	if v.length() < 0.4:
		v = (hole.cup - s.b.p as Vector2).normalized() * 1.5
	var p: Vector2 = s.b.p
	_hit(key, v)
	bot(key).rig.play_action("tir", 0.06, 1.1)
	if not alone():
		recess.tell({"e": "habitant", "b": key, "a": "coup", "p": [snappedf(p.x, 0.001), snappedf(p.y, 0.001)], "v": [snappedf(v.x, 0.001), snappedf(v.y, 0.001)], "n": int(s.coups), "k": k})


func left_by(id: int) -> void:
	var s: Dictionary = balls.get(str(id), {})
	if not s.is_empty():
		(s.n as Node3D).visible = false
		balls.erase(str(id))
	super(id)


# --- le regard et l'affichage ----------------------------------------------------------------------------------------------------------------------

func camera(delta: float) -> Array:
	## Tout le trou est visible ; le regard penche un peu vers ma balle.
	var q := Vector2.ZERO
	var s: Dictionary = balls.get(my_key(), {})
	if not s.is_empty() and not s.b.is_empty():
		q = s.b.p * 0.16
	return glide(Vector3(_centre.x + q.x, 7.7, _centre.y + 5.7 + q.y), Vector3(_centre.x + q.x, 0.0, _centre.y - 0.10 + q.y), 46.0, delta, 2.6)


func tune() -> String:
	return "ete"


func reward(rk: int, n: int) -> float:
	return super(rk, n) * (2.4 if rank > 0 else 1.0) * (1.0 if rank == 0 else 14.0 / 20.0 * 1.15)


func _extra(pts: float, l: Array) -> float:
	var s: Dictionary = balls[my_key()]
	var ones: int = s.notes.count(1)
	var good := 0
	for i in mini(s.notes.size(), course.size()):
		good += 1 if int(s.notes[i]) <= int(GolfTrou.book().trous[course[i][0]].par) else 0
	if ones > 0:
		l.append(["golf", "%d trou%s en un seul coup : +%d points" % [ones, "s" if ones > 1 else "", ones * 4]])
	if good > 0:
		l.append(["etoile", "%d trou%s comme les champions : +%d points" % [good, "s" if good > 1 else "", good]])
	return pts + ones * 4.0 + good


func _paint() -> void:
	if hole == null or step_ == "":
		return
	var s: Dictionary = balls[my_key()]
	var c := _plate(620.0)
	_text_in(Style.F_FORT, "Trou %d / %d" % [k + 1, course.size()], Vector2(c.x - 232.0, c.y - 15.0), 21, Style.NUIT_DOUX)
	_text_in(Style.F_TITRE, "%d coup%s" % [int(s.coups), "s" if int(s.coups) > 1 else ""], Vector2(c.x - 232.0, c.y + 15.0), 26, Style.CORAIL)
	_text_in(Style.F_TITRE, hole.d.nom, Vector2(c.x + 30.0, c.y - 12.0), 30, Style.NUIT)
	_text_in(Style.F_FORT, "Les champions le font en %d coups" % int(hole.d.par), Vector2(c.x + 30.0, c.y + 20.0), 20, Style.NUIT_DOUX)
	_text_in(Style.F_TITRE, str(maxi(0, ceili(TEMPS - step_t))) if step_ == "trou" and step_t > TEMPS - 20.0 else "", Vector2(c.x + 262.0, c.y), 30, Style.CORAIL)
	_board("", 6)
	if my_turn():
		var v := _aim(pad.pull())
		if v.length() > 0.3:
			var f := inverse_lerp(0.55, GolfTrou.FORT, v.length())
			var p := main.cam.cam.unproject_position(Interieur.ORIGIN + Vector3(_centre.x + s.b.p.x, SOL, _centre.y + s.b.p.y)) + Vector2(0, 46)
			draw_style_box(Style.box(Color(Style.NUIT, 0.55), 10, 0, 0), Rect2(p - Vector2(56, 9), Vector2(112, 18)))
			draw_style_box(Style.box(Style.MENTHE.lerp(Style.CORAIL, f), 8, 0, 0), Rect2(p - Vector2(53, 6), Vector2(maxf(12.0, 106.0 * f), 12)))
		elif int(s.coups) == 0 and k == 0 and step_t < 9.0:
			var q := main.cam.cam.unproject_position(Interieur.ORIGIN + Vector3(_centre.x + s.b.p.x, SOL, _centre.y + s.b.p.y))
			var w := fposmod(_clock, 1.6) / 1.6
			draw_circle(q + Vector2(-90.0 * smoothstep(0.1, 0.8, w), 0), 24, Color(1, 1, 1, 0.55 * (1.0 - smoothstep(0.8, 1.0, w))), true, -1, true)
	_names(1.62)
