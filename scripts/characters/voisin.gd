class_name Voisin
extends Villager
## Habitant installé (ou en visite) : ses journées ne sont pas écrites d'avance, il les invente
## avec ce qui se trouve sur l'île, selon son caractère, l'heure, le temps et la saison.

enum Moment { DEHORS, DEDANS, DODO }

var chief: Habitants
var home := ""                       ## bâtiment tenu, « » tant qu'il vit sous la tente
var tent := Vector2.INF
var away := false                    ## rentré : on ne le voit plus dehors
var hours := [[9.0, 12.0], [14.0, 17.0]]
var bed := 22.5
var up := 6.5
var friend: Voisin                   ## celui avec qui il bavarde
var in_room := false

var _seat := {}
var _speed := SPEED
var _chat_t := 0.0


func setup(who: String, w: WalkMap, p: Player, e: Effects) -> void:
	# chacun ses horaires : à toute heure, une partie des habitants se promène
	var n := absi(hash(who)) % 5
	bed = 21.6 + n * 0.45
	up = 5.8 + n * 0.35
	hours = [[8.6 + n * 0.5, 11.4 + n * 0.5], [13.6 + n * 0.5, 16.2 + n * 0.5]]
	if Residents.is_one(who):            # pas de magasin à tenir : il rentre déjeuner, puis en fin de journée
		hours = [[12.2 + n * 0.3, 13.6 + n * 0.3], [18.4 + n * 0.4, 19.6 + n * 0.5]]
	super(who, w, p, e)


func _slot_for(h: float) -> int:
	if not duty.is_empty() or chief and chief.party():
		return Moment.DEHORS             # une fête sur la place : tout le monde sort
	if (h >= up and h < bed) if up < bed else (h >= up or h < bed):
		if home != "":
			for r in hours:
				if h >= r[0] and h < r[1]:
					return Moment.DEDANS
		return Moment.DEHORS
	return Moment.DODO


func door() -> Vector2:
	## Devant chez lui.
	if home != "" and chief:
		var id := chief.main.batiments.find(home)
		if id != "":
			return chief.main.batiments.threshold(home)
	return tent


func place_for_hour() -> void:
	_stop_effects()
	_slot = _slot_for(Clock.hour)
	_leave_seat()
	if chief == null:
		return
	if _slot != Moment.DEHORS:
		_vanish()
		return
	_appear()
	_spot = chief.activity(self) if duty.is_empty() else duty
	_warp(Vector2(_spot.p[0], _spot.p[1]))
	_begin_activity()


func _vanish() -> void:
	away = true
	visible = false
	inter.enabled = false
	_stop_effects()
	mode = Mode.SLEEPING
	bubble.hide_icon()
	var d := door()
	if d != Vector2.INF:
		_warp(d)


func _appear() -> void:
	away = false
	visible = true
	inter.enabled = true
	rig.position = Vector3.ZERO
	mode = Mode.CHOOSING


func is_sleeping() -> bool:
	return false


func _choose() -> void:
	_leave_seat()
	_slot = _slot_for(Clock.hour)
	if chief == null:
		return
	if _slot != Moment.DEHORS:
		var d := door()
		_spot = {"p": [d.x, d.y], "face": [0, 1], "anim": "idle", "expr": "content", "duree": [0.6, 1.0], "rentre": true}
	else:
		_spot = chief.activity(self) if duty.is_empty() else duty
	_speed = 2.3 if _spot.get("court", false) else SPEED
	var to := Vector2(_spot.p[0], _spot.p[1])
	if pos2().distance_to(to) < 0.45:
		_arrive()
		return
	_path = walk.find_path(pos2(), to)
	_pi = 0
	if _path.is_empty():
		# passage fermé par un objet : on le retrouve chez lui plutôt que coincé
		if _spot.get("rentre", false):
			_vanish()
		else:
			var d := door()
			if d != Vector2.INF and not walk.find_path(d, to).is_empty() and pos2().distance_to(player.pos2()) > 14.0:
				_warp(d)
			_spot = {"p": [pos2().x, pos2().y], "face": [dir.x, dir.y], "anim": "idle", "expr": "pensif", "duree": [3, 6]}
			_begin_activity()
		return
	mode = Mode.WALKING


func _arrive() -> void:
	if _spot.get("rentre", false):
		_vanish()
		return
	super()
	_chat_t = 0.0


func _begin_activity() -> void:
	## S'asseoir demande un vrai siège, libre et toujours là. Sinon il reste debout : personne ne s'assied dans le vide.
	if _spot.has("siege") and _seat.is_empty():
		var a: Interactable = _spot.siege
		if a.enabled and a.data.get("pris", null) == null and not _gone(a) and is_instance_valid(chief):
			_seat = {"inter": a}
			a.data["pris"] = self
			a.enabled = false
		else:
			_spot = {"p": [pos2().x, pos2().y], "face": [dir.x, dir.y], "anim": "idle", "expr": "content", "duree": [2, 5]}
	super()
	if not _seat.is_empty():
		var at: Vector2 = _seat.inter.data.at
		global_position = Vector3(at.x, float(_seat.inter.data.y), at.y)
		dir = _seat.inter.data.face
		rotation.y = atan2(dir.x, dir.y)
		rig.play_loop("sit", 0.3)
	if _spot.has("outil"):
		rig.hold_tool(_spot.outil)


static func _gone(a: Interactable) -> bool:
	return a.data.get("parti", false) or a.data.get("en_main", false)


func _stand() -> void:
	## Son siège vient de disparaître : il se retrouve debout, les pieds sur l'herbe.
	var at := pos2()
	_leave_seat()
	var q := walk.nearest_free(at)
	_warp(Vector2(q) if q.x < 9000 and walk.blocked(at, 0.2) else at)
	rig.play_loop("idle", 0.2)
	if mode != Mode.TALKING:
		mode = Mode.CHOOSING


func _leave_seat() -> void:
	rig.hold_tool("")
	friend = null
	if _seat.is_empty():
		return
	var a: Interactable = _seat.inter
	a.data.erase("pris")
	a.enabled = true
	_seat = {}


func _is_seated() -> bool:
	return not _seat.is_empty()


func begin_talk() -> void:
	rig.hold_tool("")
	super()


func end_talk() -> void:
	if in_room:
		rig.set_talking(false)
		rig.stop_action()
		rig.play_loop("idle", 0.3)
		mode = Mode.BUSY
		return
	super()
	if _spot.has("outil") and mode == Mode.BUSY:
		rig.hold_tool(_spot.outil)


func enter_room(at: Vector3, yaw: float) -> void:
	## Le voilà derrière son comptoir : le joueur entre chez lui.
	_stop_effects()
	_leave_seat()
	in_room = true
	away = false
	visible = true
	rig.visible = true                   # il était peut-être loin de la caméra juste avant
	rig.anim.active = true
	inter.enabled = true
	mode = Mode.BUSY
	_spot = {"p": [at.x, at.z], "face": [sin(yaw), cos(yaw)], "anim": "idle", "expr": "content", "duree": [9999, 9999]}
	global_position = at
	dir = Vector2(sin(yaw), cos(yaw))
	rotation.y = yaw
	rig.set_expression("content")
	rig.play_loop("idle", 0.0)


func leave_room() -> void:
	in_room = false
	place_for_hour()


func _process(delta: float) -> void:
	if in_room:
		inter.pos = global_position
		inter.label = "Parler"
		var near := Vector2(global_position.x - player.global_position.x, global_position.z - player.global_position.z).length() < 4.0
		if near:
			rig.look_toward(player.global_position + Vector3(0, 0.85, 0))
		else:
			rig.look_forward()
		if mode == Mode.TALKING:
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 7.0))
		return
	if away:
		inter.pos = global_position
		if _slot_for(Clock.hour) == Moment.DEHORS and door() != Vector2.INF:
			_warp(door())
			_appear()
			_slot = Moment.DEHORS
		return
	if not _seat.is_empty() and _gone(_seat.inter):
		_stand()
	# loin de la caméra, il continue sa journée sans être animé
	var far := pos2().distance_to(player.pos2())
	rig.visible = far < 58.0 and not aside
	rig.anim.active = far < 34.0
	super(delta)
	if mode == Mode.BUSY and is_instance_valid(friend):
		_chat(delta)


func _chat(delta: float) -> void:
	## Bavardage entre habitants : on se fait face, chacun son tour, avec une bulle.
	dir = dir.lerp((friend.pos2() - pos2()).normalized(), 1.0 - exp(-delta * 4.0)).normalized()
	_chat_t -= delta
	if _chat_t > 0.0:
		return
	_chat_t = _rng.randf_range(2.4, 4.2)
	if friend.mode in [Mode.TALKING, Mode.REACTING] or friend.away:
		friend = null
		return
	var speaker: Voisin = self if _rng.randf() < 0.5 else friend
	var ic: Array = [["note", Style.LAVANDE], ["fleur", Style.CORAIL], ["poisson", Style.CIEL], ["soleil", Color("#f7b531")], ["coeur", Color("#f2788f")], ["manger", Style.PECHE], ["etoile", Color("#f7b531")], ["maison", Style.MENTHE], ["insecte", Color("#6fb36b")], ["pluie", Style.CIEL], ["livre", Style.LAVANDE], ["surprise", Style.CORAIL]]
	var c: Array = ic[_rng.randi_range(0, ic.size() - 1)]
	speaker.bubble.show_icon(Style.icon(c[0]), c[1], 2.2)
	speaker.rig.play_action("nod" if _rng.randf() < 0.6 else "clap")
	speaker.rig.set_expression(["content", "rieur", "surpris"][_rng.randi_range(0, 2)], 2.0)
	if pos2().distance_to(player.pos2()) < 9.0:
		Son.babble(speaker.fiche.voix, 3)


func _walk(delta: float) -> void:
	super(delta)
	if _speed > SPEED and mode == Mode.WALKING and _pi < _path.size():
		# deuxième pas dans la même image : il court
		var p := pos2()
		var d := _path[_pi] - p
		var np := p + d.normalized() * minf((_speed - SPEED) * delta, d.length())
		global_position = Vector3(np.x, walk.height(np.x, np.y), np.y)
		if not rig.in_action():
			rig.play_loop("run", 0.2, 0.9)


func _activity_effects(delta: float) -> void:
	super(delta)
	var a: String = _spot.get("anim", "")
	var f := Vector3(dir.x, 0, dir.y)
	if a == "dance" and _fx_t > 1.4:
		_fx_t = 0.0
		fx.burst("note", global_position + Vector3(0, 1.3, 0), 1)
	elif _spot.get("dodo", false) and _fx_t > 2.6:
		_fx_t = 0.0
		bubble.show_icon(Style.icon("lune"), Style.LAVANDE, 1.6)
	elif _spot.has("geste") and _fx_t > float(_spot.get("rythme", 2.2)):
		_fx_t = 0.0
		rig.play_action(_spot.geste)
		if _spot.has("eclat"):
			fx.burst(_spot.eclat, global_position + f * 0.55 + Vector3(0, 0.3, 0), 5)


func greet_back(gesture: String) -> void:
	## Derrière son comptoir, il répond sans quitter sa place.
	rig.set_expression("rieur" if gesture in ["dance", "happy"] else "content", 3.0)
	rig.play_action({"wave": "wave", "dance": "happy", "happy": "happy", "surprise": "surprise"}.get(gesture, "nod"))
	Son.babble(fiche.voix, 3)
