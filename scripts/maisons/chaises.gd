class_name ChaisesMusicales
extends JeuMaison
## Les chaises musicales : on tourne tant que la musique joue, et il y a toujours une chaise de moins. Celui qui reste debout sort.
## Le meneur choisit quand la musique s'arrête, et dit qui a eu quelle chaise : le premier arrivé l'emporte.

const C := Vector2(0, -0.9)          ## le milieu de la ronde
const PRES := 0.62                   ## d'assez près pour s'asseoir
const TEMPS := 7.0                   ## au plus, pour trouver une chaise
const VIF := [[0.55, 1.05], [0.32, 0.72], [0.16, 0.42]]      ## le temps que met un habitant à réagir

var chairs: Array = []               ## [nœud, place, qui est dessus]
var in_ := []                        ## ceux qui jouent encore
var order_ := []                     ## ceux qui sont sortis, du premier au dernier
var _stop := 0.0                     ## quand la musique s'arrêtera (le meneur seul le sait)
var _rope: MeshInstance3D
var _mine := -1                      ## la chaise que je viens de prendre
var _hop_t := 0.0


func _prepare(d: Dictionary) -> void:
	full = maxi(8, crew.size())
	limit = 3600.0
	word_y = 176.0
	unit = "manche"
	add_pad("Glisse pour tourner avec les autres")
	pad.add_key("assis", "chaise", Style.CORAIL, 88, Vector2(132, 134), "S'asseoir")
	pad.add_key("saut", "saut", Style.CIEL, 54, Vector2(104, 300), "Sauter")
	pad.hit.connect(_on_key)
	_fill(d, func(k: int) -> Vector2: return _spot(k, maxi(8, crew.size())), Vector2(0, 1))
	rings()
	in_ = keys()
	_rope = ring(Color("#ffd98a"), 1.0)
	place.add_child(_rope)
	_rope.position = Vector3(C.x, 0.05, C.y)
	marks.append(_rope)
	_set_chairs(in_.size() - 1)
	place.joy = 0.6


func _radius(n: int) -> float:
	return clampf(0.52 + n * 0.19, 0.55, 2.4)


func _near(n: int) -> float:
	## Jusqu'où l'on peut s'approcher pendant la musique.
	return _radius(n) + 1.15


func _spot(k: int, n: int) -> Vector2:
	return C + Vector2.from_angle(TAU * k / n + PI * 0.5) * (_near(n - 1) + 0.75)


func start_at() -> Array:
	var p := _spot(seat_of(my_key()), maxi(8, crew.size()))
	return [place.to_world(p), (C - p).orthogonal().normalized()]


func go() -> void:
	super()
	if boss:
		_next()


func _set_chairs(n: int) -> void:
	for c: Array in chairs:
		(c[0] as Node3D).queue_free()
		marks.erase(c[0])
	chairs.clear()
	for k in n:
		var a := TAU * k / maxi(1, n) + PI * 0.5
		var p := C + Vector2.from_angle(a) * (_radius(n) if n > 1 else 0.0)
		var out := Vector2.from_angle(a)
		chairs.append([put("chaise", Vector3(p.x, 0.02, p.y), atan2(out.x, out.y)), p, "", out])
	_rope.scale = Vector3(_near(n), 1, _near(n))


# --- les étapes -------------------------------------------------------------------------------------------------------------------------

func _next() -> void:
	_stop = randf_range(4.5, 9.5)
	order("musique", {"n": in_.size() - 1, "q": in_})


func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"musique":
			in_ = Protocole.list(d.get("q"), 14).filter(func(k: Variant) -> bool: return k is String and k in keys())
			_set_chairs(clampi(Protocole.num(d.get("n"), 1, 13), 1, 13))
			_mine = -1
			_rope.visible = true
			main.player.stand_up()
			for c in pals:
				if c.job.get("sur", -1) >= 0:
					c.job.erase("sur")
					c.rig.play_loop("idle", 0.2)
			say("En musique !", 1.2, Color("#ffe08a"))
			place.joy = 0.7
			Son.music("musique_ville_fete", 0.5)
		"stop":
			_rope.visible = false
			Son.music("", 0.08)
			Son.play("gong", -4.0)
			Settings.vibrate(40)
			say("Assis !", 1.4, Color("#ff9e8a"))
			for c in pals:
				var r: Array = VIF[rank]
				c.job["attend"] = randf_range(r[0], r[1])
				c.job.erase("vers")
		"assis":
			for k in chairs.size():
				_sit_on(k, Protocole.text(Protocole.dict(d.get("s")).get(k), 12))
		"dehors":
			for key: Variant in Protocole.list(d.get("q"), 14):
				if key is String and key in in_:
					_goes(key)
		"fini":
			over()


func _sit_on(k: int, key: String) -> void:
	## Cette chaise est à lui, pour de bon.
	if k < 0 or k >= chairs.size() or key == "" or chairs[k][2] == key:
		return
	var was: String = chairs[k][2]
	chairs[k][2] = key
	var p: Vector2 = chairs[k][1]
	var out: Vector2 = chairs[k][3]
	if key == my_key():
		_mine = k
		main.player.stop_path()
		main.player.sit_at(Vector3(Interieur.ORIGIN.x + p.x + out.x * 0.04, 0.50, Interieur.ORIGIN.z + p.y + out.y * 0.04), out)
		main.player.avatar.set_expression("rieur", 2.5)
		Son.play("chute", -12.0, 1.3)
		Settings.vibrate(20)
	elif was == my_key() or _mine == k:
		_mine = -1                       # un autre y était avant moi
		main.player.stand_up(place.to_world(p + out * 0.9))
		say("Prise !", 0.8, Color("#ff9e8a"))
	var c := bot(key)
	if c:
		c.stop()
		c.job["sur"] = k
		c.at = place.to_world(p + out * 0.04)
		c.face = out
		c.mood("rieur", 2.5)
		c.rig.play_loop("sit", 0.1)


func _goes(key: String) -> void:
	## Resté debout : il sort de la ronde, et regarde la suite depuis le bord.
	in_.erase(key)
	order_.append(key)
	gone.append(key)
	var c := bot(key)
	if key == my_key():
		main.player.stand_up()
		main.player.avatar.play_action("surprise")
		main.player.avatar.set_expression("triste", 2.5)
		say("Te voilà dehors : %s" % place_big(in_.size() + 1, keys().size()).to_lower(), 2.4, Color("#ffe08a"))
		Son.play("refus", -4.0)
	else:
		say("%s sort !" % name_key(key), 1.6, Color("#ffe08a"))
	if c:
		c.job["dehors"] = true
		c.job["coin"] = _bench(order_.size())
		c.mood("triste", 2.5)


func _bench(k: int) -> Vector2:
	## Où vont ceux qui sont sortis : au bord du tapis, devant.
	return Vector2(-3.6 + (k % 8) * 1.02, 4.5 + 0.7 * (k / 8))


# --- le temps qui passe -----------------------------------------------------------------------------------------------------------------

func may_move() -> bool:
	return not main.player.sitting


func _on_key(id: String) -> void:
	if not running:
		return
	match id:
		"assis":
			_try_sit()
		"saut":
			if not main.player.sitting:
				main.player.jump()


func _try_sit() -> void:
	if step_ != "stop" or my_key() not in in_ or _mine >= 0:
		return
	var k := _free_chair(me_at(), PRES + main.player.speed * 0.06)
	if k < 0:
		return
	_mine = k
	_sit_on(k, my_key())
	act({"a": "assis", "k": k})


func _free_chair(p: Vector2, r: float) -> int:
	var best := -1
	for k in chairs.size():
		if chairs[k][2] == "" and p.distance_to(chairs[k][1]) < r:
			best = k
			r = p.distance_to(chairs[k][1])
	return best


func _did(key: String, d: Dictionary) -> void:
	## Quelqu'un dit s'être assis : le meneur vérifie que la chaise est libre et qu'il est à côté.
	if Protocole.text(d.get("a"), 8) != "assis" or key not in in_ or step_ != "stop":
		return
	var k := Protocole.num(d.get("k"), 0, 20, -1)
	if k < 0 or k >= chairs.size() or not boss:
		return
	var free: bool = chairs[k][2] == "" or chairs[k][2] == key
	if free and (key == my_key() or at_of(key).distance_to(chairs[k][1]) < PRES + 1.1):
		chairs[k][2] = key
		_sit_on(k, key)
	_tell_seats()


func _tell_seats() -> void:
	if not alone():
		var s := {}
		for k in chairs.size():
			if chairs[k][2] != "":
				s[k] = chairs[k][2]
		recess.tell({"e": "places", "s": s})


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if Protocole.text(d.get("e"), 12) == "places" and chief and not boss and step_ == "stop":
		var s := Protocole.dict(d.get("s"))
		for k in chairs.size():
			var key := Protocole.text(s.get(k), 12)
			if key in keys():
				_sit_on(k, key)


func _turn(delta: float) -> void:
	# pendant la musique, personne n'approche des chaises
	if step_ == "musique" and my_key() in in_:
		var p := me_at() - C
		var near := _near(chairs.size())
		if p.length() < near:
			main.player.place(place.to_world(C + p.normalized() * near))
	pad.keys.assis.on = step_ == "stop" and my_key() in in_ and _mine < 0 and _free_chair(me_at(), PRES + 0.25) >= 0
	if step_ == "stop" and _mine < 0 and my_key() in in_ and (robot.is_valid() or pad.held("assis")):
		_try_sit()
	if boss:
		_lead(delta)
		_spread(delta)
	for c in pals:
		if c.job.get("sur", -1) >= 0:
			c.position.y = 0.50 - 0.46 * 0.0
			c.global_position = Vector3(c.at.x, 0.06, c.at.y)
			c.rotation.y = atan2(c.face.x, c.face.y)
			c.words_left = maxf(0.0, c.words_left - delta)
		elif boss:
			_think(c, delta)
		else:
			c.follow(c.job.get("p", c.at), delta)
	_hop_t -= delta
	if step_ == "musique" and _hop_t <= 0.0:
		_hop_t = 0.48
		if randf() < 0.5:
			burst("note" if main.fx.has_method("has") and main.fx.has("note") else "etincelle", Vector3(randf_range(-1, 1), 2.0, -6.2), 2)


func _lead(_delta: float) -> void:
	match step_:
		"musique":
			if step_t >= _stop:
				order("stop")
		"stop":
			var full_ := chairs.all(func(c: Array) -> bool: return c[2] != "")
			if full_ or step_t > TEMPS:
				var s := {}
				for k in chairs.size():
					s[k] = chairs[k][2]
				order("assis", {"s": s})
		"assis":
			if step_t > 0.9:
				var out := in_.filter(func(k: String) -> bool: return not chairs.any(func(c: Array) -> bool: return c[2] == k))
				# celui qui est encore assis marque une manche
				for k: String in in_:
					if k not in out:
						give(k, 1)
				order("dehors", {"q": out})
		"dehors":
			if step_t > 2.0:
				if in_.size() <= 1 or in_.all(func(k: String) -> bool: return k.begins_with("b")) and not crew.any(func(id: int) -> bool: return str(id) in in_):
					_settle_end()
				else:
					_next()


func _settle_end() -> void:
	## Plus aucun vrai joueur en piste, ou un seul assis : on sait qui a gagné.
	if in_.size() > 1:
		var l := in_.duplicate()
		l.shuffle()
		for k in l.size():
			give(l[k], l.size() - k)
	order("fini")


func _think(c: Copain, delta: float) -> void:
	## Un habitant tourne avec la musique, puis court vers la chaise libre la plus proche.
	var key := "b%d" % pals.find(c)
	if c.job.get("dehors", false):
		c.pace = 2.2
		c.go(place.to_world(c.job.coin))
		c.step(delta)
		if c.arrived():
			c.face = (place.to_world(C) - c.at).normalized()
		return
	var p := place.to_room(c.at) - C
	match step_:
		"musique":
			c.pace = 2.3 + 0.2 * (c.job.k % 3)
			var want: float = _near(chairs.size()) + 0.55 + 0.25 * (c.job.k % 2)
			var along := Vector2(-p.y, p.x).normalized() * -1.0
			c.steer(along + p.normalized() * clampf(want - p.length(), -1.0, 1.0) * 1.6, 1.0, delta)
		"stop":
			c.job["attend"] = float(c.job.get("attend", 0.0)) - delta
			if float(c.job.attend) > 0.0:
				c.step(delta)
				return
			c.pace = [3.0, 3.5, 4.0][rank]
			var k := _free_chair(place.to_room(c.at), 99.0)
			if k < 0:
				c.step(delta)
				return
			var d: Vector2 = chairs[k][1] - place.to_room(c.at)
			if d.length() < PRES * 0.72:
				chairs[k][2] = key
				_sit_on(k, key)
				_tell_seats()
			else:
				c.steer(d, 1.0, delta)
		_:
			c.step(delta)


func worth(key: String) -> int:
	## Le dernier sorti est le mieux classé.
	var k := order_.find(key)
	return (100 + int(points.get(key, 0))) if k < 0 else k


func left_by(id: int) -> void:
	var key := str(id)
	in_.erase(key)
	order_.erase(key)
	for c: Array in chairs:
		if c[2] == key:
			c[2] = ""
	super(id)


func camera(delta: float) -> Array:
	var q := me_at().lerp(C, 0.55).clamp(Vector2(-3.4, -2.6), Vector2(3.4, 2.6))
	return glide(Vector3(q.x * 0.7, 7.2, q.y + 8.2), Vector3(q.x * 0.8, 0.3, q.y - 0.2), 44.0, delta)


func tune() -> String:
	return "-" if step_ in ["stop", "assis"] else "ville_fete"


func _praise(k: int, n: int) -> String:
	return "Le dernier assis !" if k == 1 else super(k, n)


func _paint() -> void:
	var left_ := in_.size()
	_say_plate({"musique": "Tourne avec la musique…", "stop": "Une chaise, vite !", "assis": "Assis ?", "dehors": "Une chaise de moins"}.get(step_, "Chaises musicales") + "  ·  %d en piste" % left_, 620.0)
	_names()
	if step_ == "stop" and _mine < 0 and my_key() in in_:
		var k := _free_chair(me_at(), 99.0)
		if k >= 0:
			var p := place.to_world(chairs[k][1])
			_pointer(p, Color("#ffe08a"))
