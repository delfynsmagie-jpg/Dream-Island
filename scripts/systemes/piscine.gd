class_name Piscine
extends Systeme
## La piscine : on s'y baigne, on dévale le grand toboggan, on saute du plongeoir. Pas besoin de combinaison : on en prête une. La mer et les
## rivières ont leurs règles (WalkMap, Plongee) ; ici, tout tient dans un bassin, et c'est cette page qui mène le nageur.

const NAGE := 1.75
const PLONGEURS := ["Ploc.", "Splatch !", "Plouf parfait.", "Ça éclabousse jusqu'aux transats !"]

var state := ""                      ## « », bain, monte, glisse, plongeoir
var d := {}

var _r := {}                         ## le bâtiment affiché
var _water: MeshInstance3D
var _mat: ShaderMaterial
var _duck: Node3D
var _duck_v := Vector2.ZERO
var _acts: Array[Interactable] = []
var _out: Interactable
var _p := Vector2.ZERO               ## place du nageur, dans le repère de la piscine
var _v := Vector2.ZERO
var _dir := Vector2(0, 1)
var _k := 0.0
var _speed := 0.0
var _path := PackedVector3Array()
var _wave := -1.0
var _t := 0.0
var _look := 0.0
var _was := Vector3.ZERO             ## où le bain a mis le joueur à la dernière image


func _setup() -> void:
	d = Db.read_json("res://data/domaines.json").piscine
	for q: Array in d.toboggan:
		_path.append(Vector3(q[0], q[1], q[2]))


func _to_world(p: Vector3) -> Vector3:
	return _r.at + p.rotated(Vector3.UP, _r.yaw)


func clear() -> void:
	if state != "":
		_let_go()
	_forget()


func _forget() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	_water = null
	_duck = null
	_r = {}


func tick(delta: float) -> void:
	_t += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.7
		var r := main.batiments.ready_node("piscine") if not main.inside else _r
		if r.get("node") != _r.get("node") or not is_instance_valid(_water) and not r.is_empty():
			if state != "":
				_let_go()
			_forget()
			if not r.is_empty():
				_fill(r)
	if _r.is_empty() or not is_instance_valid(_water):
		return
	if _wave >= 0.0:
		_wave += delta
		if _wave > 4.0:
			_wave = -1.0
		var o: Vector3 = _mat.get_shader_parameter("onde") if _mat.get_shader_parameter("onde") != null else Vector3.ZERO
		_mat.set_shader_parameter("onde", Vector3(o.x, o.y, _wave))
	_float_duck(delta)


func _fill(r: Dictionary) -> void:
	## L'eau, la bouée canard, et deux transats où s'allonger.
	_r = r
	var b: Array = d.bassin
	var size_ := Vector2(b[1] - b[0], b[3] - b[2])
	_water = MeshInstance3D.new()
	_water.name = "Eau"
	var m := PlaneMesh.new()
	m.size = size_
	_water.mesh = m
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/bassin.gdshader")
	_mat.set_shader_parameter("taille", size_)
	_water.material_override = _mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.position = Vector3((b[0] + b[1]) * 0.5, float(d.eau), (b[2] + b[3]) * 0.5)
	(r.node as Node3D).add_child(_water)
	_duck = Node3D.new()
	var dm := MeshInstance3D.new()
	dm.mesh = Modeles.mesh("domaines", "canard")
	dm.material_override = r.mat
	_duck.add_child(dm)
	_duck.position = Vector3(2.6, float(d.eau) - 0.02, 1.7)
	_duck.rotation.y = -0.7
	(r.node as Node3D).add_child(_duck)
	for z: float in [1.55, 2.75]:
		var at := _to_world(Vector3(-4.02, 0, z))
		var side := Vector3(1, 0, 0).rotated(Vector3.UP, r.yaw)
		_acts.append(main.inter.add(Interactable.make("assise", at + Vector3(0, 0.7, 0), 1.05, "S'allonger", "assis", {"at": Vector2(at.x, at.z), "face": Vector2(side.x, side.z), "y": r.at.y + float(d.y) + 0.30}, 1)))


func splash(p: Vector2, big_ := true) -> void:
	## Un plouf : des gouttes, une onde, et le canard qui s'en va.
	var b: Array = d.bassin
	_wave = 0.0
	_mat.set_shader_parameter("onde", Vector3(p.x - float(b[0]), p.y - float(b[2]), 0.0))
	var w := _to_world(Vector3(p.x, float(d.eau) + 0.05, p.y))
	main.fx.burst("eau", w, 16 if big_ else 6)
	Son.play("plouf", -3.0 if big_ else -10.0, randf_range(0.92, 1.08))
	if is_instance_valid(_duck):
		var away := Vector2(_duck.position.x, _duck.position.z) - p
		_duck_v += away.normalized() * (1.5 if big_ else 0.5) / maxf(1.0, away.length())


func _float_duck(delta: float) -> void:
	if not is_instance_valid(_duck):
		return
	var b: Array = d.bassin
	var p := Vector2(_duck.position.x, _duck.position.z) + _duck_v * delta
	_duck_v += Vector2(sin(_t * 0.31), cos(_t * 0.23)) * 0.05 * delta
	_duck_v *= exp(-delta * 0.55)
	if state == "bain" and p.distance_to(_p) < 0.85:
		_duck_v += (p - _p).normalized() * delta * 3.2
	for a: int in [0, 1]:
		var lo := float(b[a * 2]) + 0.62
		var hi := float(b[a * 2 + 1]) - 0.62
		if p[a] < lo or p[a] > hi:
			p[a] = clampf(p[a], lo, hi)
			_duck_v[a] *= -0.5
	_duck.position = Vector3(p.x, float(d.eau) - 0.02 + sin(_t * 1.7) * 0.015, p.y)
	_duck.rotation.y += _duck_v.length() * delta * 0.8
	_duck.rotation.z = sin(_t * 1.3) * 0.05


# --- ce que l'on y fait ------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"baignade":
			_enter()
		"toboggan":
			_climb()
		"plongeoir":
			_board()
		"sortie_bain":
			_leave()
		_:
			return false
	return true


func _hold() -> bool:
	## Prend la main sur le joueur ; faux s'il est déjà occupé.
	if state != "" or main._busy or _r.is_empty() or main.pair.carried():
		return false
	main.wheels.step_off()
	main.player.stop_path()
	main.player.set_process(false)
	main.player.avatar.stop_action()
	return true


func _dress(on: bool) -> void:
	main.player.avatar.apply_look(Plongee.suit(Jeu.state.look) if on else Jeu.state.look)


func _put_at(p: Vector3, yaw := INF) -> void:
	main.player.global_position = _to_world(p)
	_was = main.player.global_position
	if yaw != INF:
		main.player.rotation.y = yaw + float(_r.yaw)
		main.player.dir = Vector2(sin(main.player.rotation.y), cos(main.player.rotation.y))
	RenderingServer.global_shader_parameter_set("player_pos", main.player.global_position)


func _enter() -> void:
	if not _hold():
		return
	main._busy = true
	_dress(true)
	var from: Vector3 = (main.player.global_position - _r.at).rotated(Vector3.UP, -float(_r.yaw))
	var to := Vector3(-1.6, float(d.eau) - 0.44, 1.85)
	main.player.avatar.play_action("jump", 0.06)
	Son.play("saut", -8.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _put_at(from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.55, 0), PI), 0.0, 1.0, 0.55)
	await tw.finished
	_swim_from(Vector2(to.x, to.z), Vector2(0.4, -1.4))


func _swim_from(p: Vector2, v: Vector2) -> void:
	state = "bain"
	_p = p
	_v = v
	_dir = v.normalized() if v.length() > 0.1 else Vector2(0, -1)
	splash(p)
	Jeu.stat("baignades")
	main._busy = false
	main.player.avatar.play_loop("float", 0.2)
	if _out == null:
		_out = main.inter.add(Interactable.make("sortie_bain", main.player.global_position, 9.0, "Sortir de l'eau", "monter", {}, 9), true)
	main.inter.only = ["sortie_bain"]


func _leave() -> void:
	if state != "bain" or main._busy:
		return
	main._busy = true
	var from := Vector3(_p.x, float(d.eau) - 0.44, _p.y)
	var b: Array = d.bassin
	# le bord le plus proche où l'on tient debout, des quatre côtés
	var to := Vector3(clampf(_p.x, float(b[0]) + 0.5, float(b[1]) - 0.5), float(d.y), float(b[3]) + 0.42)
	var best := INF
	for s: Array in [[Vector2(0, 1), float(b[3])], [Vector2(0, -1), -float(b[2])], [Vector2(1, 0), float(b[1])], [Vector2(-1, 0), -float(b[0])]]:
		var way: Vector2 = s[0]
		var gap: float = float(s[1]) - _p.dot(way)
		for side: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var q := _p + way * (gap + 0.42) + Vector2(way.y, way.x) * side
			var w := _to_world(Vector3(q.x, 0, q.y))
			if gap + absf(side) * 0.8 < best and not main.walk.blocked(Vector2(w.x, w.z), 0.24):
				best = gap + absf(side) * 0.8
				to = Vector3(q.x, float(d.y), q.y)
	splash(_p, false)
	main.player.avatar.play_action("jump", 0.06)
	var yaw := atan2(to.x - from.x, to.z - from.z)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _put_at(from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.45, 0), yaw), 0.0, 1.0, 0.5)
	await tw.finished
	main._busy = false
	_let_go()


func _let_go() -> void:
	## Rend le joueur à lui-même, sec et habillé.
	state = ""
	if _out:
		main.inter.remove(_out)
		_out = null
	main.inter.only = []
	main.cam.pilot = Callable()
	_dress(false)
	var p := main.player.pos2()
	if main.player.is_inside_tree() and not main.inside:
		main.player.set_process(true)
		main.player.teleport(p if not main.walk.blocked(p, 0.15) else Vector2(main.walk.nearest_free(p)), main.player.dir)
	else:
		main.player.set_process(true)
	main.player.avatar.play_loop("idle", 0.2)
	main.refresh_action()


func _process(delta: float) -> void:
	if main == null or _r.is_empty():
		return
	delta = minf(delta, 0.05)
	if state == "bain" and not main._busy and main.player.global_position.distance_to(_was) > 1.2:
		_let_go()                        # on l'a emmené ailleurs (rejoindre un ami, une fête, « Me débloquer ») : le bain est fini
		return
	match state:
		"bain":
			_swim(delta)
		"glisse":
			_slide(delta)


func _swim(delta: float) -> void:
	var s := main.player.stick if main.mode == Main.Mode.JEU and not main._busy else Vector2.ZERO
	var want := s.rotated(float(_r.yaw)) * NAGE
	_v = _v.lerp(want, 1.0 - exp(-delta * (3.4 if want != Vector2.ZERO else 1.6)))
	var q := _p + _v * delta
	var b: Array = d.bassin
	q.x = clampf(q.x, float(b[0]) + 0.32, float(b[1]) - 0.32)
	q.y = clampf(q.y, float(b[2]) + 0.32, float(b[3]) - 0.32)
	_speed = q.distance_to(_p) / maxf(delta, 0.001)
	_p = q
	if _v.length() > 0.15:
		_dir = _dir.slerp(_v.normalized(), 1.0 - exp(-delta * 7.0)) if absf(_dir.angle_to(_v)) < 3.0 else _dir.rotated(0.4)
	main.player.speed = _speed
	_put_at(Vector3(_p.x, float(d.eau) - 0.44, _p.y), atan2(_dir.x, _dir.y))
	if not main.player.avatar.in_action():
		main.player.avatar.play_loop("swim" if _speed > 0.18 else "float", 0.25, clampf(_speed / 1.4, 0.7, 1.4) if _speed > 0.18 else 1.0)
	if _speed > 0.6 and randf() < delta * 2.2:
		main.fx.burst("eau", _to_world(Vector3(_p.x, float(d.eau) + 0.04, _p.y)), 2)
		Son.play("pas_eau_%d" % (1 + randi() % 3), -17.0)
	Jeu.state.stats["nage"] = float(Jeu.state.stats.get("nage", 0.0)) + _speed * delta
	if _out:
		_out.pos = main.player.global_position


func _climb() -> void:
	## L'échelle, la plateforme, on s'assoit… et c'est parti.
	if not _hold():
		return
	main._busy = true
	state = "monte"
	_dress(true)
	var T: Array = d.tour
	var foot := Vector3(T[0], float(d.y), T[1] - 0.56 - 0.52)
	var top := Vector3(T[0], T[2] + 0.10, T[1] - 0.30)
	main.player.avatar.play_loop("walk", 0.15, 0.9)
	main.cam.pilot = _camera
	var from: Vector3 = (main.player.global_position - _r.at).rotated(Vector3.UP, -float(_r.yaw))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _put_at(from.lerp(foot, k), 0.0), 0.0, 1.0, 0.25)
	tw.tween_callback(func() -> void: main.player.avatar.play_loop("water", 0.1, 1.6))
	tw.tween_method(func(k: float) -> void: _put_at(foot.lerp(top, k), 0.0), 0.0, 1.0, 1.15)
	tw.tween_callback(func() -> void: main.player.avatar.play_loop("glisse", 0.2))
	tw.tween_method(func(k: float) -> void: _put_at(top.lerp(_path[0] + Vector3(-0.22, 0.02, 0), k), lerpf(0.0, PI * 0.5, k)), 0.0, 1.0, 0.45)
	for k in 5:
		get_tree().create_timer(0.35 + k * 0.22).timeout.connect(func() -> void: Son.play("pas_bois_%d" % (1 + randi() % 3), -11.0, 1.3))
	await tw.finished
	if state != "monte":
		return
	state = "glisse"
	_k = 0.0
	_speed = 1.2
	Son.play("toboggan", -4.0)


func _slide(delta: float) -> void:
	## La pente fait la vitesse. On suit la gouttière, un peu couché dans le virage.
	var n := _path.size() - 1
	var i := clampi(int(_k), 0, n - 1)
	var a := _path[i]
	var c := _path[i + 1]
	var step := a.distance_to(c)
	var drop := (a.y - c.y) / maxf(step, 0.01)
	_speed = clampf(_speed + (9.0 * drop - 0.55) * delta, 1.0, 6.2)
	_k += _speed * delta / maxf(step, 0.01)
	if _k >= n:
		var end := _path[n]
		var way := (_path[n] - _path[n - 2]).normalized()
		_fly_out(end, Vector2(way.x, way.z))
		return
	i = clampi(int(_k), 0, n - 1)
	var f := _k - i
	var p := _path[i].lerp(_path[i + 1], f)
	var dir := (_path[mini(i + 1, n)] - _path[i]).normalized()
	var next := (_path[mini(i + 2, n)] - _path[mini(i + 1, n - 1)]).normalized()
	dir = dir.slerp(next, f) if dir.dot(next) > -0.9 else dir
	_put_at(p + Vector3(0, 0.02, 0), atan2(dir.x, dir.z))
	var bend := Vector2(dir.x, dir.z).angle_to(Vector2(next.x, next.z))
	main.player.transform.basis = Basis(Vector3.UP, main.player.rotation.y) * Basis(Vector3.RIGHT, -asin(clampf(dir.y, -0.9, 0.9))) * Basis(Vector3.BACK, clampf(bend * 3.0, -0.5, 0.5))
	if randf() < delta * 9.0:
		main.fx.burst("eau", _to_world(p), 1)


func _fly_out(from: Vector3, way: Vector2) -> void:
	state = "monte"
	var to := Vector3(clampf(from.x + way.x * 1.35, -1.8, 3.1), float(d.eau) - 0.44, clampf(from.z + way.y * 1.35, -0.9, 2.0))
	var yaw := atan2(way.x, way.y)
	main.player.transform.basis = Basis(Vector3.UP, yaw + float(_r.yaw))
	main.player.avatar.set_expression("rieur", 2.5)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _put_at(from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.42, 0), yaw), 0.0, 1.0, 0.42)
	await tw.finished
	Jeu.stat("glissades")
	main.cam.pilot = Callable()
	Settings.vibrate(30)
	_swim_from(Vector2(to.x, to.z), way * 2.2)


func _board() -> void:
	## Deux pas sur la planche, un grand saut, un tour sur soi-même, et l'eau.
	if not _hold():
		return
	main._busy = true
	state = "plongeoir"
	_dress(true)
	var P: Array = d.plongeoir
	var a := Vector3(P[0], float(P[3]) + 0.0, P[1])
	var b := Vector3(float(P[2]) + 0.12, float(P[3]), P[1])
	var to := Vector3(clampf(float(P[2]) - 1.55, 0.2, 2.0), float(d.eau) - 0.5, P[1])
	var from: Vector3 = (main.player.global_position - _r.at).rotated(Vector3.UP, -float(_r.yaw))
	main.cam.pilot = _camera
	main.player.avatar.play_loop("walk", 0.15)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _put_at(from.lerp(a, k) + Vector3(0, sin(k * PI) * 0.35, 0), -PI * 0.5), 0.0, 1.0, 0.45)
	tw.tween_method(func(k: float) -> void: _put_at(a.lerp(b, k), -PI * 0.5), 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		main.player.avatar.play_action("jump", 0.05)
		Son.play("rebond", -5.0))
	tw.tween_method(func(k: float) -> void: _put_at(b + Vector3(0, sin(k * PI) * 0.30, 0), -PI * 0.5), 0.0, 1.0, 0.32)
	tw.tween_callback(func() -> void: main.player.avatar.play_loop("parachute", 0.12))
	tw.tween_method(func(k: float) -> void:
		_put_at(Vector3(lerpf(b.x, to.x, k), lerpf(b.y, to.y, k * k) + sin(k * PI) * 1.25, b.z), -PI * 0.5)
		var turn := Basis(Vector3.UP, main.player.rotation.y) * Basis(Vector3.RIGHT, smoothstep(0.08, 0.92, k) * TAU)
		main.player.global_transform = Transform3D(turn, main.player.global_position + Vector3(0, 0.55, 0) - turn * Vector3(0, 0.55, 0)), 0.0, 1.0, 0.92)
	await tw.finished
	if state != "plongeoir":
		return
	main.player.transform.basis = Basis(Vector3.UP, -PI * 0.5 + float(_r.yaw))
	main.cam.pilot = Callable()
	Jeu.stat("plongeons_piscine")
	Settings.vibrate(30)
	main.hud.toast(PLONGEURS[randi() % PLONGEURS.size()], Style.icon("piscine"), Style.CIEL)
	_swim_from(Vector2(to.x, to.z), Vector2(-1.6, 0))


func _camera(_delta: float) -> Array:
	## Pendant le toboggan et le plongeon : on voit tout le bassin, et l'on suit le joueur des yeux.
	var p: Vector3 = (main.player.global_position - _r.at).rotated(Vector3.UP, -float(_r.yaw))
	var eye := Vector3(1.9 + p.x * 0.25, 4.6, 8.6)
	var at := Vector3(p.x * 0.62 + 0.25, clampf(p.y * 0.62 + 0.35, 0.5, 2.2), p.z * 0.45 - 0.2)
	return [_to_world(eye), _to_world(at), 46.0]
