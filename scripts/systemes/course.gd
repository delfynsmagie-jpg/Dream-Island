class_name Course
extends Systeme
## Course aux étoiles : des anneaux à franchir du belvédère au ponton, contre la montre.
## Trois médailles, un record personnel, et aucune récompense qui dépende d'un achat.

const TIMES := [48.0, 58.0, 75.0]      ## or, argent, bronze
const MEDALS := ["Étoile d'or", "Étoile d'argent", "Étoile de bronze"]
const PRIZES := [150, 90, 50]
const REACH := 1.45
const WAY := [Vector2(-17.6, -28.4), Vector2(-21.4, -24.0), Vector2(-26.4, -17.6), Vector2(-28.0, -10.0), Vector2(-24.6, -3.6), Vector2(-17.6, 0.8), Vector2(-9.4, 2.4), Vector2(-1.6, 1.6), Vector2(8.4, 0.6), Vector2(16.0, 2.4), Vector2(8.4, 0.6), Vector2(-1.6, 1.6), Vector2(-9.0, 5.6), Vector2(-9.8, 13.0), Vector2(-9.4, 21.0), Vector2(-9.0, 28.5), Vector2(-9.0, 37.4)]

var running := false
var time := 0.0
var next := 0

var _rings: Array[Node3D] = []
var _ui: Control
var _label: Label
var _count := 0.0
var _way: Array[Vector2] = []

var friends := false                 ## course entre amis : l'hôte classe les arrivées
var wheels := false                  ## course sur roues


func start() -> void:
	## Amène le joueur au départ puis lance le décompte.
	if running or not Jeu.visite.is_empty():
		return
	friends = false
	wheels = false
	var way: Array[Vector2] = []
	for p: Array in free_way():
		way.append(Vector2(p[0], p[1]))
	await _line_up(way, 0.0)


func start_with(way: Array[Vector2], k: int, n: int, on_wheels: bool) -> void:
	## Course entre amis : chacun sa place sur la ligne de départ.
	if running or way.size() < 3:
		return
	friends = true
	wheels = on_wheels
	await _line_up(way, (k - (n - 1) * 0.5) * 0.95)


func free_way() -> Array:
	## Le parcours, en décalant vers l'endroit libre le plus proche un anneau tombé dans un mur.
	return WAY.map(func(p: Vector2) -> Array:
		var q := p if not main.walk.blocked(p, 0.35) else Vector2(main.walk.nearest_free(p))
		return [snappedf(q.x, 0.01), snappedf(q.y, 0.01)])


func _line_up(way: Array[Vector2], side: float) -> void:
	if main.inside:
		main._leave_room_now()
	main.wheels.step_off()
	main.voile.aim(Vector2(0.5, 0.5))
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	await main.voile.close(0.4)
	_way.assign(way)
	_build()
	var ahead := (_way[1] - _way[0]).normalized()
	var spot := _way[0] - ahead * 1.7 + ahead.orthogonal() * side
	main.player.teleport(spot if not main.walk.blocked(spot, 0.2) else Vector2(main.walk.nearest_free(spot)), ahead)
	if friends and main.games.step != "jeu":
		# la partie s'est arrêtée pendant que l'on se plaçait
		_clear_rings()
		await main.voile.open(0.4)
		main._start_controls()
		return
	if wheels:
		var k := Vehicules.current()
		main.player.mount(k if k != "" else "skateboard", Vehicules.color_of(k) if k != "" else 0)
		main.wheels.refresh_button()
	main.cam.yaw = atan2(-(_way[1] - _way[0]).x, -(_way[1] - _way[0]).y)
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	await main.voile.open(0.4)
	main._start_controls()
	running = true
	next = 0
	time = 0.0
	_count = 3.0
	main.player.locked = true
	main.news.clear()
	_make_ui()


func _build() -> void:
	_clear_rings()
	for k in _way.size():
		var n := Node3D.new()
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.02
		tm.rings = 28
		tm.ring_segments = 8
		ring.mesh = tm
		ring.rotation.x = PI * 0.5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("#ffd45e") if k < _way.size() - 1 else Color("#ff8d78")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(ring)
		n.set_meta("mat", m)
		main.world.add_child(n)
		var p := _way[k]
		var d := (_way[mini(k + 1, _way.size() - 1)] - _way[maxi(k - 1, 0)]).normalized()
		n.position = Vector3(p.x, main.walk.height(p.x, p.y) + 0.95, p.y)
		n.rotation.y = atan2(d.x, d.y)
		_rings.append(n)
	_show()


func _show() -> void:
	## Seuls le prochain anneau et le suivant sont visibles.
	for k in _rings.size():
		_rings[k].visible = k == next or k == next + 1
		(_rings[k].get_meta("mat") as StandardMaterial3D).albedo_color.a = 1.0 if k == next else 0.35


func _clear_rings() -> void:
	for r in _rings:
		r.queue_free()
	_rings.clear()


func clear() -> void:
	stop("")


func _make_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.layer.add_child(_ui)
	_label = Style.title("3", 64, Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Style.NUIT)
	_label.add_theme_constant_override("outline_size", 18)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_label)
	var b := Bouton.pill("Abandonner", Style.SABLE, "fermer", 22)
	b.ink = Style.NUIT
	b.name = "Stop"
	b.pressed.connect(func() -> void:
		if friends:
			main.games.gave_up()
		stop("Une autre fois !"))
	_ui.add_child(b)


func stop(text: String) -> void:
	if running and wheels:
		main.wheels.step_off()
	running = false
	_clear_rings()
	if _ui:
		_ui.queue_free()
		_ui = null
	if text != "":
		main.hud.toast(text, Style.icon("chrono"))
	if main.mode == Main.Mode.JEU:
		main.player.locked = false


static func text_time(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]


static func medal(t: float) -> int:
	## 0 or, 1 argent, 2 bronze, -1 rien.
	for k in 3:
		if t <= TIMES[k]:
			return k
	return -1


func tick(delta: float) -> void:
	if not running:
		return
	if main.inside:
		if friends:
			main.games.gave_up()
		stop("La course s'arrête à la porte")
		return
	var s := _ui.size
	if _count > 0.0:
		var before := ceili(_count)
		_count -= delta
		if ceili(_count) != before:
			Son.play("tic" if _count > 0.0 else "gong", -3.0)
		_label.text = str(ceili(_count)) if _count > 0.0 else "Partez !"
		if _count <= 0.0:
			main.player.locked = false
	else:
		# seul, le chronomètre ralentit avec le jeu si le téléphone peine ; entre amis, c'est l'heure vraie qui départage
		time += delta if friends else minf(delta, 0.05)
		_label.text = "%s   %d/%d" % [text_time(time), next, _rings.size()]
	_label.reset_size()
	_label.position = Vector2((s.x - _label.size.x) * 0.5, 84)
	var stop_b: Bouton = _ui.get_node("Stop")
	stop_b.size = stop_b.custom_minimum_size
	stop_b.position = Vector2((s.x - stop_b.size.x) * 0.5, s.y - stop_b.size.y - 20)
	for r in _rings:
		r.scale = Vector3.ONE * (1.0 + 0.05 * sin(time * 6.0))
	if main.player.pos2().distance_to(_way[next]) < REACH:
		main.fx.burst("etoile", _rings[next].position, 12)
		Son.play("tic", -2.0, 1.0 + next * 0.05)
		Settings.vibrate(20)
		next += 1
		if friends:
			main.games.ring(next)
		if next >= _way.size():
			_finish()
			return
		_show()
	if time > 180.0 and not friends:
		stop("Pause ! L'île est faite pour flâner aussi.")


func _finish() -> void:
	var t := time
	if friends:
		stop("")
		main.player.avatar.play_action("happy")
		main.player.avatar.set_expression("rieur", 3.0)
		main.games.arrived(t)
		return
	var k := medal(t)
	stop("")
	var rec: Dictionary = Jeu.state.records
	var best := float(rec.get("course", 0.0))
	var new_best := best <= 0.0 or t < best
	if new_best:
		rec["course"] = snappedf(t, 0.1)
	Jeu.stat("parties")
	var l := []
	if k >= 0:
		l.append([Style.icon("coupe"), MEDALS[k]])
	if new_best:
		l.append([Style.icon("etoile"), "Nouveau record personnel"])
	else:
		l.append([Style.icon("chrono"), "Ton record : %s" % text_time(best)])
	l.append_array(Loisirs.pay(PRIZES[k] if k >= 0 else 20))
	Son.play("bravo", -2.0)
	main.player.avatar.play_action("happy")
	main.player.avatar.set_expression("rieur", 3.0)
	main.news.push("Arrivée en %s" % text_time(t), Style.icon("chrono"), l, Style.SOLEIL)
	if t <= TIMES[2]:
		main.events.won_race()
