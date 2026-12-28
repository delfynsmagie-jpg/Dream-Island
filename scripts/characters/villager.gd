class_name Villager
extends Node3D
## Un habitant vivant : suit sa routine selon l'heure, se déplace seul, réagit au joueur.

signal greeted
signal reached                      ## arrivé au point demandé par walk_to()

enum Mode { CHOOSING, WALKING, BUSY, TALKING, REACTING, SLEEPING }

const SPEED := 1.15

var id := ""
var fiche := {}
var rig: HabitantRig
var walk: WalkMap
var player: Player
var fx: Effects
var mode := Mode.CHOOSING
var inter: Interactable
var dir := Vector2(0, 1)
var bubble: Bulle                    ## petite icône au-dessus de la tête
var duty := {}                       ## place à tenir pendant une fête ; vide le reste du temps
var partner: Node3D                  ## ami avec qui il parle (multijoueur) ; rien quand c'est le joueur de ce téléphone
var aside := false:                  ## il passait devant la caméra pendant un dialogue : on ne le voit plus, le temps du plan
	set(v):
		if v != aside:
			aside = v
			rig.visible = not v
			bubble.position.y = 1.52 * rig.scale.y - (60.0 if v else 0.0)

var gone := false                    ## rentré derrière son bureau : on ne le voit plus dehors
var desk_door := Callable()          ## où se trouve la porte de son bureau

var _spot := {}
var _timer := 0.0
var _path := PackedVector2Array()
var _pi := 0
var _slot := -1
var _greet_cool := 0.0
var _waited := 0.0                   ## depuis combien de temps il attend que le joueur lui parle
var _wait_cool := 0.0
var _fx_t := 0.0
var _rng := RandomNumberGenerator.new()
var _flute: AudioStreamPlayer3D
var _back := {}


func setup(who: String, w: WalkMap, p: Player, e: Effects) -> void:
	id = who
	fiche = Db.habitants[who]
	walk = w
	player = p
	fx = e
	_rng.randomize()
	rig = HabitantRig.new()
	add_child(rig)
	rig.build(fiche)
	inter = Interactable.make("habitant", Vector3.ZERO, 1.75, "Parler", "parler", {"who": who}, 1)
	bubble = Bulle.new()
	bubble.position = Vector3(0, 1.52 * rig.scale.y, 0)
	add_child(bubble)
	_flute = AudioStreamPlayer3D.new()
	_flute.stream = Son.stream("ocarina")
	_flute.bus = "Effets"
	_flute.unit_size = 5.0
	_flute.max_distance = 26.0
	_flute.position.y = 0.8
	add_child(_flute)
	place_for_hour()


func pos2() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func _slot_for(h: float) -> int:
	for i in fiche.routine.size():
		var r: Dictionary = fiche.routine[i]
		if (h >= r.de and h < r.a) if r.de < r.a else (h >= r.de or h < r.a):
			# à l'heure réelle, l'aventure commence parfois en pleine nuit : Aubin veille près du feu tant qu'elle a besoin de lui
			return i - 1 if r.get("dort", false) and i > 0 and Jeu.quest("pierre") != "finie" else i
	return 0


func place_for_hour() -> void:
	## Installe directement l'habitant à sa place (chargement, réveil du joueur, saut dans le temps).
	_slot = _slot_for(Clock.hour)
	var r: Dictionary = fiche.routine[_slot]
	_stop_effects()
	if kept_in():
		_step_inside()
		return
	_step_outside()
	if not duty.is_empty():
		_spot = duty
		_warp(Vector2(_spot.p[0], _spot.p[1]))
		_begin_activity()
		return
	if r.get("dort", false):
		_lie_down()
		return
	var l := _open_spots(r.spots)
	_spot = l[_rng.randi_range(0, l.size() - 1)]
	_warp(Vector2(_spot.p[0], _spot.p[1]))
	_begin_activity()


func _open_spots(list: Array) -> Array:
	## Ses endroits habituels encore libres : le joueur a pu y poser un meuble ou un bâtiment.
	var l := list.filter(func(s: Dictionary) -> bool: return _seat_there(s) if s.get("assis", false) or s.get("rondin", false) else not walk.blocked(Vector2(s.p[0], s.p[1]), 0.2))
	if not l.is_empty():
		return l
	var s: Dictionary = list[0].duplicate()
	var q := walk.nearest_free(Vector2(s.p[0], s.p[1]))
	if q.x < 9000:
		s["p"] = [float(q.x), float(q.y)]
	return [s]


func kept_in() -> bool:
	## Aubin attend dehors le temps de son histoire, au tout début. Ensuite il tient la mairie, et comme tous ceux qui
	## ouvrent une porte au public, il n'en sort plus.
	return duty.is_empty() and Habitants.stays_in(id)


func _step_inside() -> void:
	gone = true
	visible = false
	inter.enabled = false
	mode = Mode.SLEEPING
	bubble.hide_icon()
	if desk_door.is_valid():
		var p: Vector2 = desk_door.call()
		if p != Vector2.INF:
			_warp(p)


func _step_outside() -> void:
	if not gone:
		return
	gone = false
	visible = true
	inter.enabled = true
	mode = Mode.CHOOSING


static func _seat_there(s: Dictionary) -> bool:
	## Le banc ou le rondin est-il toujours là ? Le joueur a pu le déplacer : on ne s'assied pas dans le vide.
	return Jeu.monde.poses.values().any(func(o: Dictionary) -> bool: return Db.items.has(o.i) and Db.items[o.i].has("assise") and Vector2(o.x, o.z).distance_to(Vector2(s.p[0], s.p[1])) < 0.6)


static func around_tent(p: Array) -> Vector2:
	## Les places d'Aubin sont mesurées autour de sa tente : si on l'a déplacée, elles la suivent.
	var at := Vector2(p[0], p[1])
	var was: Array = Monde.CAMP[0]
	for o: Dictionary in Jeu.monde.poses.values():
		if o.i == "tente":
			return Vector2(o.x, o.z) + (at - Vector2(was[1], was[2])).rotated(-deg_to_rad(float(o.r) - float(was[3])))
	return at


static func tent_turn() -> float:
	## De combien la tente a tourné depuis sa première place, en degrés.
	for o: Dictionary in Jeu.monde.poses.values():
		if o.i == "tente":
			return float(o.r) - float(Monde.CAMP[0][3])
	return 0.0


func _warp(p: Vector2) -> void:
	global_position = Vector3(p.x, walk.height(p.x, p.y), p.y)
	rig.position = Vector3.ZERO


func force_near(p: Vector2, face: Vector2) -> void:
	## Place l'habitant devant le joueur (première rencontre).
	_warp(p)
	dir = face
	rotation.y = atan2(dir.x, dir.y)
	_spot = {"p": [p.x, p.y], "face": [face.x, face.y], "anim": "idle", "expr": "content", "duree": [300, 300]}
	_begin_activity()


func walk_to(p: Vector2) -> void:
	## Se rend à un endroit précis (mise en scène), puis prévient avec « reached ».
	_stop_effects()
	var d := (p - pos2()).normalized()
	_spot = {"p": [p.x, p.y], "face": [d.x, d.y], "anim": "idle", "expr": "content", "duree": [300, 300], "signal": true}
	_path = walk.find_path(pos2(), p)
	_pi = 0
	mode = Mode.WALKING


func _choose() -> void:
	_slot = _slot_for(Clock.hour)
	var r: Dictionary = fiche.routine[_slot]
	if not duty.is_empty():
		_spot = duty
	elif kept_in():
		var d: Vector2 = desk_door.call() if desk_door.is_valid() else pos2()
		if d == Vector2.INF:
			d = pos2()
		_spot = {"p": [d.x, d.y], "face": [0, -1], "anim": "idle", "expr": "content", "duree": [1, 1], "bureau": true}
	elif r.get("dort", false):
		var e := around_tent(fiche.tente.entree)
		_spot = {"p": [e.x, e.y], "face": [0, 1], "anim": "idle", "expr": "reveur", "duree": [1, 1], "coucher": true}
	else:
		var list := _open_spots(r.spots)
		if list.size() > 1:
			list = list.filter(func(s): return s != _spot)
		_spot = list[_rng.randi_range(0, list.size() - 1)]
	var to := Vector2(_spot.p[0], _spot.p[1])
	if pos2().distance_to(to) < 0.5:
		_arrive()
		return
	_path = walk.find_path(pos2(), to)
	_pi = 0
	if _path.is_empty():
		_warp(to)
		_arrive()
		return
	mode = Mode.WALKING


func _arrive() -> void:
	if _spot.get("coucher", false):
		_lie_down()
	elif _spot.get("bureau", false):
		_step_inside()
		return
	else:
		_begin_activity()
	if _spot.get("signal", false):
		reached.emit()


func _begin_activity() -> void:
	mode = Mode.BUSY
	_timer = _rng.randf_range(_spot.duree[0], _spot.duree[1])
	dir = Vector2(_spot.face[0], _spot.face[1]).normalized()
	rig.set_expression(_spot.expr)
	rig.play_loop(_spot.anim, 0.3)
	rig.position = Vector3.ZERO
	if _spot.get("assis", false):
		_snap_seat(0.035)
	elif _spot.get("rondin", false):
		_snap_seat(0.105)
		rig.play_loop("flute", 0.3)
	if _spot.anim == "flute" and not _flute.playing:
		_flute.play()


func _snap_seat(lift: float) -> void:
	global_position = Vector3(_spot.p[0], walk.data.height(_spot.p[0], _spot.p[1]) + lift, _spot.p[1])
	rotation.y = atan2(dir.x, dir.y)


func _lie_down() -> void:
	mode = Mode.SLEEPING
	_stop_effects()
	var t: Dictionary = fiche.tente
	var p := around_tent(t.lit)
	global_position = Vector3(p.x, walk.data.height(p.x, p.y) + 0.125, p.y)
	var yaw := deg_to_rad(float(t.face) + tent_turn())
	dir = Vector2(sin(yaw), cos(yaw))
	rotation.y = yaw
	rig.look_forward()
	rig.set_expression("dort")
	rig.play_loop("sleep", 0.2)


func _stop_effects() -> void:
	if _flute and _flute.playing:
		_flute.stop()


# --- réactions et dialogues --------------------------------------------------------------------

func is_sleeping() -> bool:
	return mode == Mode.SLEEPING


func begin_talk() -> void:
	_back = {"mode": mode, "spot": _spot, "timer": _timer}
	_stop_effects()
	if mode == Mode.SLEEPING:
		return
	mode = Mode.TALKING
	var d := _other() - global_position
	if not _is_seated():
		dir = Vector2(d.x, d.z).normalized()
		rig.play_loop("idle", 0.25)
	rig.look_toward(_other() + Vector3(0, 0.85, 0))


func _other() -> Vector3:
	return partner.global_position if is_instance_valid(partner) else player.global_position


func end_talk() -> void:
	partner = null
	rig.set_talking(false)
	if mode == Mode.SLEEPING:
		return
	rig.stop_action()
	_timer = maxf(_back.get("timer", 4.0), 5.0)
	mode = Mode.BUSY
	if _spot.is_empty():
		mode = Mode.CHOOSING
	else:
		var near := pos2().distance_to(Vector2(_spot.p[0], _spot.p[1])) < 0.6
		if near:
			_begin_activity()
			_timer = maxf(_back.get("timer", 4.0), 6.0)
		else:
			mode = Mode.CHOOSING


func _is_seated() -> bool:
	return _spot.get("assis", false) or _spot.get("rondin", false)


func react(what: String) -> void:
	## Répond aux gestes du joueur s'il est assez proche.
	if mode in [Mode.SLEEPING, Mode.TALKING] or pos2().distance_to(player.pos2()) > 5.0:
		return
	_stop_effects()
	var seated := _is_seated()
	mode = Mode.REACTING
	rig.look_toward(player.global_position + Vector3(0, 0.85, 0))
	if not seated:
		dir = (player.pos2() - pos2()).normalized()
	match what:
		"wave":
			rig.set_expression("content", 3.0)
			rig.play_action("wave")
			_timer = 2.2
		"dance":
			rig.set_expression("rieur", 7.0)
			if not seated:
				rig.play_loop("dance", 0.25)
			_timer = 7.0
			fx.burst("note", global_position + Vector3(0, 1.4, 0), 5)
		"happy":
			rig.set_expression("rieur", 3.0)
			if not seated:
				rig.play_action("happy")
			_timer = 2.4
		"surprise":
			rig.set_expression("surpris", 2.0)
			if not seated:
				rig.play_action("surprise")
			_timer = 2.0
		_:
			rig.set_expression("pensif", 2.5)
			_timer = 2.5
	Son.babble(fiche.voix, 3)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	inter.pos = global_position
	inter.label = "Écouter dormir" if mode == Mode.SLEEPING else "Parler"
	_greet_cool -= delta
	var dp := pos2().distance_to(player.pos2())
	match mode:
		Mode.CHOOSING:
			_choose()
		Mode.WALKING:
			_walk(delta)
		Mode.BUSY:
			_timer -= delta
			_activity_effects(delta)
			if _slot_for(Clock.hour) != _slot and not _held() or _timer <= 0.0:
				_stop_effects()
				mode = Mode.CHOOSING
		Mode.REACTING:
			_timer -= delta
			if _timer <= 0.0:
				if _spot.is_empty() or pos2().distance_to(Vector2(_spot.p[0], _spot.p[1])) > 0.6:
					mode = Mode.CHOOSING
				else:
					_begin_activity()
		Mode.SLEEPING:
			if gone:
				if not kept_in():
					_step_outside()
				return
			_fx_t += delta
			if _slot_for(Clock.hour) != _slot and _slot >= 0:
				_slot = _slot_for(Clock.hour)
				if not fiche.routine[_slot].get("dort", false):
					_warp(around_tent(fiche.tente.entree))
					rig.set_expression("neutre")
					rig.play_loop("idle", 0.2)
					mode = Mode.CHOOSING
			return
	# regarde le joueur quand il est proche ; le salue une fois de temps en temps
	if mode in [Mode.BUSY, Mode.WALKING]:
		if dp < 3.4:
			rig.look_toward(player.global_position + Vector3(0, 0.85, 0))
			if dp < 3.0 and _greet_cool <= 0.0 and mode == Mode.BUSY and not _is_seated():
				_greet_cool = 70.0
				rig.set_expression("content", 3.0)
				rig.play_action("wave")
				greeted.emit()
		else:
			rig.look_forward()
	elif mode == Mode.TALKING:
		rig.look_toward(_other() + Vector3(0, 0.85, 0))
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 7.0))


func _held() -> bool:
	## Quelque chose le retient encore un instant, même s'il est l'heure de partir.
	return false


func _walk(delta: float) -> void:
	if _pi >= _path.size():
		_arrive()
		return
	var p := pos2()
	var d := _path[_pi] - p
	if d.length() < 0.16:
		_pi += 1
		return
	# le joueur vient lui parler : il s'arrête un instant et se tourne vers lui
	var tp := player.pos2() - p
	var l := tp.length()
	_wait_cool -= delta
	if l < 1.75 and l > 0.05 and _wait_cool <= 0.0 and player.speed < 0.8 and player.dir.dot(tp) < -0.4 * l:
		_waited += delta
		if _waited < 2.8:
			dir = dir.lerp(tp / l, 1.0 - exp(-delta * 6.0)).normalized()
			_still()
			return
		_wait_cool = 8.0                 # finalement non : il reprend sa route
	_waited = 0.0
	# laisse passer le joueur s'il est juste devant
	if l < 0.62 and d.normalized().dot(tp.normalized()) > 0.5:
		_still()
		return
	dir = dir.lerp(d.normalized(), 1.0 - exp(-delta * 8.0)).normalized()
	var np := p + d.normalized() * minf(SPEED * delta, d.length())
	global_position = Vector3(np.x, lerpf(global_position.y, walk.height(np.x, np.y), 1.0 - exp(-delta * 14.0)), np.y)
	if not rig.in_action() and not rolling():
		rig.play_loop("walk", 0.2, 0.74)


func rolling() -> bool:
	return false


func _still() -> void:
	rig.play_loop("idle", 0.2)


func _activity_effects(delta: float) -> void:
	_fx_t += delta
	if _spot.get("anim", "") == "flute" and _fx_t > 1.1:
		_fx_t = 0.0
		fx.burst("note", global_position + Vector3(0.1, 1.15, 0), 1)
	elif _spot.get("anim", "") == "water" and _fx_t > 0.28:
		_fx_t = 0.0
		var f := Vector3(dir.x, 0, dir.y)
		fx.burst("eau", global_position + f * 0.45 + Vector3(0, 0.55, 0), 4)
