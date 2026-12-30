class_name Voisin
extends Villager
## Habitant installé (ou en visite) : ses journées ne sont pas écrites d'avance, il les invente
## avec ce qui se trouve sur l'île, selon son caractère, l'heure, le temps et la saison.

enum Moment { DEHORS, DEDANS, DODO }

const PAUSE := [5.0, 37.0]           ## minutes passées chez lui, sur combien

var chief: Habitants
var home := ""                       ## bâtiment tenu, « » tant qu'il vit sous la tente
var lodge := ""                      ## bâtiment où il est rentré, quand ce n'est pas le sien (voir Marchands)
var tent := Vector2.INF
var away := false                    ## rentré : on ne le voit plus dehors
var hours := []                       ## moments passés chez lui : [de, à]
var bed := 22.5
var up := 6.5
var friend: Voisin                   ## celui avec qui il bavarde
var in_room := false

var mind: Esprit                     ## envies, amitiés, souvenirs
var chez := ""                       ## bâtiment où il se trouve en visite, « » sinon
var ride: Monture                    ## son véhicule, quand il roule
var words := ""                      ## ce qu'il dit, affiché au-dessus de lui
var words_left := 0.0

var _rank := 0                       ## son rang parmi cinq : ils ne rentrent pas tous en même temps
var _next := {}                      ## projet décidé avec un ami : ce sera sa prochaine occupation
var _tour: Array = []                ## étapes d'une balade
var _stay := 0.0                     ## temps qui reste à passer à l'intérieur
var _seat := {}
var _speed := SPEED
var _chat_t := 0.0


func setup(who: String, w: WalkMap, p: Player, e: Effects) -> void:
	# chacun ses horaires, à l'heure réelle : le soir, on trouve encore du monde dehors, et le plus couche-tard veille jusqu'à deux heures
	_rank = absi(hash(who)) % 5
	bed = [22.5, 23.2, 23.8, 0.6, 2.0][_rank]
	up = 5.8 + _rank * 0.5
	mind = Esprit.new(who)
	super(who, w, p, e)
	if Jeu.abroad():
		Citadins.settle(self)


func _slot_for(h: float) -> int:
	var awake := (h >= up and h < bed) if up < bed else (h >= up or h < bed)
	if Habitants.stays_in(id) and not duty.has("marchand"):
		return Moment.DEDANS if awake else Moment.DODO      # il tient un magasin : dehors, on ne croise que les villageois
	if not duty.is_empty() or chief and chief.party():
		return Moment.DEHORS             # une fête sur la place : tout le monde sort
	if awake:
		if home != "":
			for r in hours:
				if h >= r[0] and h < r[1]:
					return Moment.DEDANS
			if hours.is_empty() and fposmod(h * 60.0 + _rank * PAUSE[1] / 5.0, PAUSE[1]) < PAUSE[0]:
				return Moment.DEDANS     # une petite pause chez lui, chacun son tour
		return Moment.DEHORS
	return Moment.DODO


func door() -> Vector2:
	## Devant chez lui.
	var at := lodge if lodge != "" else home
	if at != "" and chief:
		var id := chief.main.batiments.find(at)
		if id != "":
			return chief.main.batiments.threshold(at)
	return tent


func place_for_hour() -> void:
	_stop_effects()
	step_off()
	chez = ""
	_next = {}
	_tour.clear()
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
	if _spot.has("entre"):
		_go_in()
	else:
		_begin_activity()


func force_near(p: Vector2, face: Vector2) -> void:
	## Le voilà, bien visible, à cet endroit : s'il était entré quelque part, il en est ressorti.
	if away and not in_room:
		chez = ""
		_stay = 0.0
		_appear()
	_next = {}
	_tour.clear()
	_leave_seat()
	step_off()
	super(p, face)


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
	step_off()
	_slot = _slot_for(Clock.hour)
	if chief == null:
		return
	if _slot != Moment.DEHORS:
		var d := door()
		_spot = {"p": [d.x, d.y], "face": [0, 1], "anim": "idle", "expr": "content", "duree": [0.6, 1.0], "rentre": true}
		_next = {}
		_tour.clear()
	elif not duty.is_empty():
		_spot = duty
	elif not _next.is_empty():
		_spot = _next
		_next = {}
	elif not _tour.is_empty():
		_spot = _tour.pop_front()
	else:
		_spot = chief.activity(self)
	_speed = 2.3 if _spot.get("court", false) else SPEED
	if _spot.has("genre"):
		mind.now = _spot.genre
	var to := Vector2(_spot.p[0], _spot.p[1])
	if pos2().distance_to(to) < 0.45:
		_arrive()
		return
	_path = walk.find_path(pos2(), to) if not Jeu.in_town() else Citadins.trip(walk, pos2(), to)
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
	_maybe_ride()


func _arrive() -> void:
	if _spot.get("rentre", false):
		_vanish()
		return
	if _spot.has("entre"):
		_go_in()
		return
	if not (rolling() and _spot.get("passe", false)):
		step_off()
	super()
	_chat_t = 0.0


func _begin_activity() -> void:
	if _spot.has("dit"):
		say(_spot.dit, 3.2)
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


func _held() -> bool:
	return chief != null and chief.main.chats.busy(self)      # on finit sa phrase avant de rentrer chez soi


func begin_talk() -> void:
	rig.hold_tool("")
	step_off()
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
	step_off()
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
	if chief and chief.between():
		return
	words_left = maxf(0.0, words_left - delta)
	mind.pass_time(delta / 60.0)
	if in_room:
		_stay -= delta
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
	if away and chez != "":
		# chez quelqu'un, ou dans un magasin : il en ressort quand il a fini
		_stay -= delta
		var mate: Voisin = chief.all.get(_spot.get("avec", "")) as Voisin
		if mate and not mate.away and (mate._spot.get("entre", "") == chez or mate._next.get("entre", "") == chez):
			_stay = maxf(_stay, 25.0)    # il attend son ami, qui est encore en chemin
		inter.pos = global_position
		if _stay <= 0.0 or _slot_for(Clock.hour) != Moment.DEHORS or not duty.is_empty():
			_come_out()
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
	if rolling():
		_roll(delta)
	if mode == Mode.BUSY and is_instance_valid(friend):
		_chat(delta)


func _chat(delta: float) -> void:
	## Bavardage entre habitants : une vraie petite conversation, menée par « Causettes ».
	dir = dir.lerp((friend.pos2() - pos2()).normalized(), 1.0 - exp(-delta * 4.0)).normalized()
	_chat_t -= delta
	if friend.mode in [Mode.TALKING, Mode.REACTING] or friend.away:
		friend = null
		return
	if _chat_t > 0.0 or chief.main.chats.busy(self):
		return
	_chat_t = 3.0
	chief.main.chats.begin(self, friend)


func say(text: String, secs: float) -> void:
	## Parle tout haut. De près, on lit ses mots ; de loin, une petite bulle suffit.
	words = text
	words_left = secs
	bubble.hide_icon()
	if global_position.distance_to(player.global_position) > Causettes.NEAR:
		bubble.show_icon(Style.icon("parler"), Style.LAVANDE, minf(secs, 2.4))
	if chief:
		chief.main.share.tell_words(id, text, secs)


func plan(spot: Dictionary) -> void:
	## Un projet avec un ami passe avant tout le reste.
	_next = spot
	_tour.clear()
	_timer = minf(_timer, _rng.randf_range(0.2, 0.9))


func travel(stops: Array, kind: String) -> void:
	## Une promenade en plusieurs étapes, à pied ou en roulant.
	_tour.clear()
	for k in stops.size():
		var p: Vector2 = stops[k]
		var last := k == stops.size() - 1
		_tour.append(chief._spot_at(p, Vector2.from_angle(_rng.randf() * TAU), "lookout" if last else "idle", "content", [8, 14] if last else ([0.1, 0.2] if kind == "balade" else [2.0, 4.0]), {"genre": kind, "roule": kind == "balade", "passe": not last}))
	_next = _tour.pop_front()
	_timer = minf(_timer, _rng.randf_range(0.2, 0.9))


func stop_to_chat(o: Voisin) -> void:
	## Il croise quelqu'un et s'arrête : son projet reprendra juste après.
	if mode == Mode.WALKING:
		_next = _spot
	_leave_seat()
	_spot = {"p": [pos2().x, pos2().y], "face": [o.pos2().x - pos2().x, o.pos2().y - pos2().y], "anim": "idle", "expr": "content", "duree": [3, 4], "genre": "bavarder"}
	_begin_activity()


# --- entrer quelque part, ressortir ----------------------------------------------------------------------------------------

func _go_in() -> void:
	chez = _spot.entre
	_stay = _rng.randf_range(_spot.duree[0], _spot.duree[1])
	step_off()
	_vanish()


func _come_out() -> void:
	var from := chez
	chez = ""
	var id_ := chief.main.batiments.find(from)
	if id_ != "":
		_warp(chief.main.batiments.threshold(from))
	_appear()


# --- son véhicule -------------------------------------------------------------------------------------------------------------

func rolling() -> bool:
	return ride != null and ride.id != ""


func step_off() -> void:
	if rolling():
		ride.get_off()
		_speed = SPEED


func _maybe_ride() -> void:
	## Pour un long trajet, ou une balade, il prend son véhicule. Jamais sous la pluie ni pendant une fête.
	if rolling():
		_speed = _pace()
		return
	var long := 0.0
	for k in range(1, _path.size()):
		long += _path[k].distance_to(_path[k - 1])
	var want: bool = _spot.get("roule", false) or long > 15.0 and _rng.randf() < 0.6
	if not want or long < 4.0 or Saison.raining() or not duty.is_empty() or home == "" or id == "aubin":
		return
	var v := Esprit.vehicle(id)
	if ride == null:
		ride = Monture.new()
		ride.avatar = rig
		add_child(ride)
	rig.hold_tool("")
	rig.stop_action()
	ride.ride(v[0], v[1])
	_speed = _pace()
	fx.burst("poussiere", global_position + Vector3(0, 0.1, 0), 4)


func _pace() -> float:
	return clampf(float(ride.spec.v) * 0.58, 2.4, 3.4)


func _roll(delta: float) -> void:
	var moving := mode == Mode.WALKING and not _halted
	ride.speed = lerpf(ride.speed, _speed if moving else 0.0, 1.0 - exp(-delta * 6.0))
	ride.pushing = moving
	ride.turning = clampf(_was.angle_to(dir) / maxf(delta, 0.001), -4.0, 4.0)
	_was = dir
	_halted = false
	ride.roll(delta)


var _halted := false
var _was := Vector2(0, 1)


func _still() -> void:
	_halted = true
	if not rolling():
		super()


func _walk(delta: float) -> void:
	super(delta)
	if _speed > SPEED and mode == Mode.WALKING and not _halted and _pi < _path.size():
		# deuxième pas dans la même image : il court
		var p := pos2()
		var d := _path[_pi] - p
		var np := p + d.normalized() * minf((_speed - SPEED) * delta, d.length())
		global_position = Vector3(np.x, walk.height(np.x, np.y), np.y)
		if not rig.in_action() and not rolling():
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
