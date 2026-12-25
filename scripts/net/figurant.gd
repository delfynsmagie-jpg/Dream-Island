class_name Figurant
extends Voisin
## Un habitant vu depuis le téléphone d'un ami : c'est l'île de l'hôte qui décide de ses journées, on ne fait que les montrer.

static var late := 0.30

var _buf: Array = []
var _now := 0.0
var _state := {}
var _talking := false


func pose() -> String:
	return _state.get("pose", "idle")


func push(s: Dictionary, ago := 0.0) -> void:
	if s.is_empty():
		return
	var p: Vector3 = s.p
	if _buf.is_empty() or (_buf[-1][1] as Vector3).distance_to(p) > 5.0:
		_buf.clear()
		if not in_room:
			global_position = p
			rotation.y = s.a
	_buf.append([maxf(_now - ago, float(_buf[-1][0]) + 0.001 if not _buf.is_empty() else 0.0), p, s.a])
	if _buf.size() > 10:
		_buf.pop_front()
	_state = s
	away = int(s.etat) == 1
	if in_room:
		return
	visible = not away
	inter.enabled = not away
	if not _talking:
		if s.outil != rig.tool_id:
			rig.hold_tool(s.outil)
		if s.visage != rig.expression:
			rig.set_expression(s.visage)


func place_for_hour() -> void:
	## Sa place vient de l'hôte : rien à choisir ici.
	if rig and not in_room:
		visible = not _state.is_empty() and not away
		inter.enabled = visible


func say(text: String, secs: float) -> void:
	words = text
	words_left = secs


func react(_what: String) -> void:
	pass


func is_sleeping() -> bool:
	return pose() == "sleep" and not in_room


func _is_seated() -> bool:
	return pose() in ["sit", "flute"] and not in_room


func begin_talk() -> void:
	_talking = true
	mode = Mode.TALKING
	rig.hold_tool("")
	if not _is_seated():
		dir = (player.pos2() - pos2()).normalized()
		rig.play_loop("idle", 0.25)
	if chief:
		chief.main.share.talk(id, true)


func end_talk() -> void:
	_talking = false
	mode = Mode.BUSY
	rig.set_talking(false)
	rig.stop_action()
	if chief:
		chief.main.share.talk(id, false)


func leave_room() -> void:
	in_room = false
	_buf.clear()
	push(_state)


func _process(delta: float) -> void:
	_now += delta
	words_left = maxf(0.0, words_left - delta)
	if in_room:
		super(delta)
		return
	inter.pos = global_position
	inter.label = "Écouter dormir" if is_sleeping() else "Parler"
	if away or _buf.is_empty():
		return
	var far := pos2().distance_to(player.pos2())
	rig.visible = far < 58.0
	rig.anim.active = far < 34.0
	if _talking:
		if not _is_seated():
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 7.0))
		rig.look_toward(player.global_position + Vector3(0, 0.85, 0))
		return
	var before := global_position
	var t := _now - late
	while _buf.size() > 2 and float(_buf[1][0]) <= t:
		_buf.pop_front()
	var a: Array = _buf[0]
	var b: Array = _buf[1] if _buf.size() > 1 else a
	var k := clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.2) if float(b[0]) > float(a[0]) else 0.0
	global_position = (a[1] as Vector3).lerp(b[1], k)
	rotation.y = lerp_angle(a[2], b[2], minf(k, 1.0))
	var v := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.0001)
	var wheel := int(_state.get("roule", 0))
	if wheel > 0 and wheel <= Db.vehicules.size():
		var kind: String = Db.vehicules.keys()[wheel - 1]
		if ride == null:
			ride = Monture.new()
			ride.avatar = rig
			add_child(ride)
		if ride.id != kind:
			ride.ride(kind, int(_state.get("teinte", 0)))
		ride.speed = v
		ride.pushing = v > 0.4
		ride.roll(delta)
	elif rolling():
		step_off()
	if not rig.in_action() and not rolling():
		var n := pose()
		if n in ["walk", "run"]:
			rig.play_loop(n if v > 0.15 or k < 1.0 else "idle", 0.2, 0.74 if n == "walk" else 0.9)
		else:
			rig.play_loop(n, 0.3)
	if far < 3.4 and not is_sleeping():
		rig.look_toward(player.global_position + Vector3(0, 0.85, 0))
	else:
		rig.look_forward()
