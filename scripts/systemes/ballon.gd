class_name Ballon
extends JeuIle
## La montgolfière. « Une balade » : on monte où l'on veut au-dessus de son île, et l'on redescend en ballon ou en parachute. « Le grand
## saut » : le ballon monte tout droit, on saute, on passe dans les anneaux, et l'on se pose sur la cible.

const PLAFOND := 36.0
const VOILE := 2.6                   ## descente sous le parachute, mètres par seconde
const ANNEAUX := 6
const CADEAU := 1.95                 ## rayon où l'on compte un anneau
## ce que les autres joueurs voient de moi, à la place du véhicule (voir Partage.my_state) : dans la nacelle, ou sous la toile
const NACELLE := 251
const TOILE := 252

var phase := ""                      ## « », nacelle, chute, voile, sol
var free_ := false                   ## une simple balade : pas de score
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var fell := 0.0                      ## mètres de chute libre
var through := 0                     ## anneaux traversés
var target := Vector3.ZERO
var landed := -1.0                   ## à quelle distance de la cible on s'est posé

var _node: MeshInstance3D            ## le ballon
var _home_at := Vector3.ZERO
var _home_yaw := 0.0
var _r := {}
var _sail: MeshInstance3D
var _rings: Array = []               ## [nœud, place, passé ?]
var _mark: Node3D
var _eye := Vector3.INF
var _bob := 0.0
var _burn := 0.0
var _flame: Node3D
var _open_k := 0.0
var _coming := false                 ## le ballon rentre tout seul
var _wet := false


func act(i: Interactable) -> bool:
	if i.kind != "montgolfiere":
		return false
	if _coming:
		main.hud.toast("Le ballon revient, encore un instant", Style.icon("ballon"))
		return true
	if _lent != Vector3.INF:
		main.hud.toast("Un ami est en l'air avec le ballon. Il revient bientôt", Style.icon("ballon"))
		return true
	var c := ChoixPanel.new("La montgolfière", "Le ballon se guide avec le manche, et le brûleur le fait monter. En haut, on peut sauter : le parachute s'ouvre toujours.", Vector2(1060, 520))
	c.options.append(["Une balade", "Au-dessus de ton île, aussi longtemps que tu veux.", "ballon", func() -> void: _begin.call_deferred(true), true, Style.CIEL])
	c.options.append(["Le grand saut", "Six anneaux, une cible. Record : %d points." % int(mine("saut").record), "parachute", func() -> void: main.duel.ask("saut", _begin.bind(false)), true, Style.CORAIL])
	main._open_panel(c)
	return true


func carried() -> int:
	## Comment les autres me voient en ce moment : 0, dans la nacelle, ou sous le parachute.
	return 0 if playing == "" else (NACELLE if phase == "nacelle" else (TOILE if phase == "voile" else 0))


var _lent := Vector3.INF             ## la place du ballon, pendant qu'un ami est dedans


func tick(delta: float) -> void:
	## Un ami est dans la nacelle : on voit le ballon de l'île s'envoler avec lui.
	super(delta)
	if playing != "" or main.inside or not main.share.together() and _lent == Vector3.INF:
		return
	var r := main.batiments.ready_node("montgolfiere")
	if r.is_empty() or not is_instance_valid(r.mobiles.get("ballon")):
		_lent = Vector3.INF
		return
	var b: Node3D = r.mobiles.ballon
	for f: Dictionary in main.share.pals().values():
		var a: Ami = f.get("noeud") if is_instance_valid(f.get("noeud")) else null
		if a != null and a.lieu == "" and int(a.state.get("roule", 0)) == NACELLE:
			if _lent == Vector3.INF:
				_lent = b.global_position
			b.global_position = a.global_position - Vector3(0, 0.09, 0)
			return
	if _lent != Vector3.INF:
		b.global_position = b.global_position.move_toward(_lent, delta * 9.0)
		if b.global_position.distance_to(_lent) < 0.05:
			b.global_position = _lent
			_lent = Vector3.INF


func _begin(ride: bool) -> void:
	free_ = ride
	await play("balade" if ride else "saut")


func _title() -> String:
	return "Le grand saut"


func _cry() -> String:
	return "On monte !"


func _music() -> String:
	return "musique_nuages"


# --- le décor ---------------------------------------------------------------------------------------------------------------------------

func _stage() -> void:
	limit = 0.0
	marks = [350, 750, 1050]
	pay = [45, 90, 140]
	_r = main.batiments.ready_node("montgolfiere")
	_node = _r.mobiles.ballon
	_home_at = _node.global_position
	_home_yaw = _r.yaw
	pos = _home_at
	vel = Vector3.ZERO
	yaw = _home_yaw
	phase = "nacelle"
	fell = 0.0
	through = 0
	landed = -1.0
	_open_k = 0.0
	_eye = Vector3.INF
	_wet = false
	main.player.sitting = false
	main.player.avatar.play_loop("idle", 0.0)
	_flame = Poses.flame_node()
	_flame.position = Vector3(0, 1.52, 0)
	_flame.scale = Vector3.ONE * 1.5
	_flame.visible = false
	_node.add_child(_flame)
	ui.icon = "etoile" if not free_ else "ballon"
	ui.pad.tip = "Glisse pour te diriger"
	ui.pad.add_key("bruleur", "braise", Style.CORAIL, 78, Vector2(112, 118), "Brûleur")
	ui.pad.add_key("saut", "parachute", Style.CIEL, 60, Vector2(272, 96), "Sauter")
	ui.pad.hit.connect(_hit)
	if not free_:
		ui.pad.keys.erase("bruleur")
		ui.pad.keys.saut.at = Vector2(112, 118)
		ui.pad.keys.saut.r = 82.0
		_lay()
	main.cam.pilot = _camera
	_place()


func _lay() -> void:
	## La cible, sur un sol plat et dégagé, et les six anneaux qui y mènent.
	var o := Vector2(_home_at.x, _home_at.z)
	var best := Vector2.INF
	for k in 90:
		var a := randf() * TAU
		var q := o + Vector2.from_angle(a) * randf_range(13.0, 23.0)
		if main.walk.blocked(q, 1.2) or main.data.slope(q.x, q.y) > 0.18 or main.batiments.covers(q.x, q.y, 2.4) or main.walk.depth(q.x, q.y) > -0.1:
			continue
		best = q
		break
	if best == Vector2.INF:
		best = Vector2(main.walk.nearest_free(o + Vector2(0, 9)))
	target = Vector3(best.x, main.walk.height(best.x, best.y), best.y)
	_mark = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("domaines", "cible")
	m.material_override = Modeles.objet()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.add_child(m)
	_mark.position = target + Vector3(0, 0.10, 0)
	main.world.add_child(_mark)
	var from := _home_at + Vector3(0, 25.0, 0)
	var side := Vector2(target.x - from.x, target.z - from.z).normalized().orthogonal()
	var last := from + Vector3(0, 6, 0)
	for k in ANNEAUX:
		var u := (k + 1.0) / (ANNEAUX + 1.0)
		var sway := side * sin(u * PI * 1.8 + float(k % 2)) * 2.6
		var p := Vector3(lerpf(from.x, target.x, u) + sway.x, lerpf(22.0, 5.0, float(k) / (ANNEAUX - 1)) + maxf(0.0, target.y), lerpf(from.z, target.z, u) + sway.y)
		var n := Node3D.new()
		var g := MeshInstance3D.new()
		g.mesh = Modeles.mesh("domaines", "anneau_ciel")
		g.material_override = Modeles.objet()
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g)
		main.world.add_child(n)
		n.look_at_from_position(p, p + (p - last).normalized() + Vector3(0.001, 0, 0), Vector3.UP if absf((p - last).normalized().y) < 0.95 else Vector3.RIGHT)
		_rings.append([n, p, false])
		last = p


func _strike() -> void:
	for x: Array in _rings:
		if is_instance_valid(x[0]):
			x[0].queue_free()
	_rings.clear()
	if is_instance_valid(_mark):
		_mark.queue_free()
	if is_instance_valid(_sail):
		_sail.queue_free()
	_sail = null
	if is_instance_valid(_flame):
		_flame.queue_free()
	if is_instance_valid(_node):
		_node.global_position = _home_at
		_node.rotation = Vector3.ZERO
	main.player.avatar.stop_action()
	main.player.avatar.play_loop("idle", 0.0)
	main.player.transform.basis = Basis.IDENTITY
	var p := Vector2(pos.x, pos.z)
	if phase in ["nacelle", ""] or main.walk.nearest_free(p).x > 9000:
		p = main.batiments.spot("montgolfiere", 0.0, 3.1)
	elif main.walk.blocked(p, 0.2):
		p = Vector2(main.walk.nearest_free(p))
	phase = ""
	main.player.teleport(p, Vector2(sin(yaw), cos(yaw)))


# --- le vol ------------------------------------------------------------------------------------------------------------------------------

func _under() -> float:
	## Ce qu'il y a dessous : le sol, un plancher, ou l'eau.
	return maxf(main.walk.height(pos.x, pos.z), main.walk.water_y(pos.x, pos.z) if main.walk.depth(pos.x, pos.z) > 0.05 else -1.0)


func _hit(id: String) -> void:
	if not running:
		return
	if id == "saut":
		match phase:
			"nacelle":
				if pos.y - _under() > 13.0:
					_jump()
				else:
					ui.big("Encore un peu plus haut !", Color("#ffe08a"), 0.9)
					Son.play("refus", -10.0)
			"chute":
				_open()


func _jump() -> void:
	phase = "chute"
	fell = 0.0
	vel = Vector3(sin(yaw) * 2.2, 2.0, cos(yaw) * 2.2)
	ui.pad.keys.saut.cap = "Parachute !"
	ui.pad.keys.saut.col = Style.CORAIL
	ui.pad.keys.erase("bruleur")
	ui.pad.keys.saut.at = Vector2(112, 118)
	ui.pad.keys.saut.r = 82.0
	main.player.avatar.play_loop("float", 0.15, 1.6)
	main.player.avatar.set_expression("surpris", 1.4)
	Son.play("elan", -6.0, 0.8)
	Jeu.stat("sauts_parachute")
	pos += Vector3(sin(yaw), 0.6, cos(yaw)) * 0.9


func _open() -> void:
	phase = "voile"
	_sail = MeshInstance3D.new()
	_sail.mesh = Modeles.mesh("domaines", "parachute")
	_sail.material_override = _r.mat
	main.player.add_child(_sail)
	_sail.scale = Vector3.ONE * 0.1
	main.player.avatar.play_loop("parachute", 0.2)
	main.player.avatar.set_expression("rieur", 30.0)
	ui.pad.keys.erase("saut")
	Son.play("toile", -3.0)
	Settings.vibrate(30)
	if not free_:
		var bonus := mini(150, roundi(fell * 12.0))
		if bonus > 20:
			score += bonus
			ui.pop("Chute libre +%d" % bonus, pos + Vector3(0, 1.6, 0), Color("#a8f0d6"), 36)


func _frame(delta: float) -> void:
	_bob += delta
	var s := ui.stick()
	match phase:
		"nacelle":
			_float(delta, s)
		"chute":
			vel.y = maxf(-15.0, vel.y - 9.8 * delta)
			_steer(delta, s, 3.0, 2.0)
			var was := pos.y
			pos += vel * delta
			fell += maxf(0.0, was - pos.y)
			if pos.y - _under() < 11.5:
				_open()
		"voile":
			_open_k = minf(1.0, _open_k + delta * 2.6)
			vel.y = lerpf(vel.y, -VOILE, 1.0 - exp(-delta * 4.0))
			_steer(delta, s, 5.8, 2.4)
			pos += vel * delta
			if pos.y <= _under() + 0.02:
				_touch()
	if phase in ["chute", "voile"]:
		for x: Array in _rings:
			if not x[2] and (x[1] as Vector3).distance_to(pos + Vector3(0, 0.6, 0)) < CADEAU:
				x[2] = true
				through += 1
				score += 100
				ui.pop("+100", x[1], Color("#ffe08a"), 44)
				Son.play("anneau", -3.0, 1.0 + 0.07 * through)
				main.fx.burst("etoile", x[1], 9)
				var tw := create_tween().set_parallel()
				tw.tween_property(x[0], "scale", Vector3.ONE * 1.5, 0.25)
				tw.chain().tween_property(x[0], "scale", Vector3.ONE * 0.01, 0.2)
	if phase != "sol":
		var h := maxf(0.0, pos.y - _under())
		ui.line = "%d m" % roundi(h)
	_place()


func _float(delta: float, s: Vector2) -> void:
	## Dans la nacelle. En balade, c'est le joueur qui guide ; pour le grand saut, le ballon monte seul.
	var high := pos.y - _under()
	var fire := ui.pad.held("bruleur") or Input.is_action_pressed("ui_accept") or not free_ and pos.y < 30.0
	if fire:
		_burn = 0.35
	_burn -= delta
	if fire and fmod(_bob, 0.9) < delta:
		Son.play("bruleur", -9.0)
	_flame.visible = _burn > 0.0
	var up := (2.5 if free_ else 4.6) if fire and pos.y < PLAFOND else (-0.9 if free_ and pos.distance_to(_home_at) > 0.3 else 0.0)
	# hors de chez lui, il ne descend pas dans les arbres ni sur les toits ; au-dessus de sa place, il peut se poser
	var home := Vector2(pos.x - _home_at.x, pos.z - _home_at.z).length() < 2.2
	if free_ and up < 0.0 and high < 8.5 and not home:
		up = 1.2 if high < 7.5 else 0.0
	vel.y = lerpf(vel.y, up, 1.0 - exp(-delta * 1.8))
	if free_:
		yaw -= s.x * 1.05 * delta
		var f := Vector2(sin(yaw), cos(yaw)) * clampf(-s.y, -0.5, 1.0) * 4.2 if high > 3.0 or pos.y > _home_at.y + 3.0 else Vector2.ZERO
		if home and pos.y < _home_at.y + 5.0 and vel.y < 0.0:
			f = Vector2(_home_at.x - pos.x, _home_at.z - pos.z)      # il se recentre tout seul en se posant
		vel.x = lerpf(vel.x, f.x, 1.0 - exp(-delta * 1.5))
		vel.z = lerpf(vel.z, f.y, 1.0 - exp(-delta * 1.5))
	pos += vel * delta
	var lim := main.data.size * 0.5 + 6.0
	pos.x = clampf(pos.x, -lim, lim)
	pos.z = clampf(pos.z, -lim, lim)
	if pos.y <= _home_at.y:
		pos.y = _home_at.y
		if free_ and vel.y < -0.2 and t > 6.0:
			vel = Vector3.ZERO
			Jeu.stat("balades_ballon")
			_come_home()
			return
		vel.y = maxf(0.0, vel.y)
	if ui.pad.keys.has("saut"):
		ui.pad.keys.saut.on = high > 13.0
	if not free_ and pos.y > 28.0 and phase == "nacelle" and fmod(_bob, 2.4) < delta:
		ui.big("Saute !", Color("#ffe08a"), 1.0)


func _steer(delta: float, s: Vector2, fast: float, quick: float) -> void:
	yaw -= s.x * 1.5 * delta
	var f := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(-f.y, f.x)
	var want := f * (-s.y * 0.75 + 0.42) * fast + side * s.x * fast * 0.62
	vel.x = lerpf(vel.x, want.x, 1.0 - exp(-delta * quick))
	vel.z = lerpf(vel.z, want.y, 1.0 - exp(-delta * quick))


func _touch() -> void:
	## Les deux pieds au sol… ou dans l'eau.
	phase = "sol"
	pos.y = _under()
	_wet = main.walk.depth(pos.x, pos.z) > 0.2
	vel = Vector3.ZERO
	if is_instance_valid(_sail):
		var tw := create_tween().set_parallel()
		tw.tween_property(_sail, "scale", Vector3(1.25, 0.05, 1.25), 0.7)
		tw.tween_property(_sail, "position", Vector3(0, 0.1, -1.6), 0.7)
	if _wet:
		main.fx.burst("eau", pos, 16)
		Son.play("plouf", -3.0)
	else:
		main.fx.burst("poussiere", pos + Vector3(0, 0.05, 0), 9)
		Son.play("chute", -5.0)
		main.player.avatar.play_loop("idle", 0.15)
		main.player.avatar.play_action("happy")
	if free_:
		Jeu.stat("balades_ballon")
		_come_home()
		return
	landed = Vector2(pos.x - target.x, pos.z - target.z).length()
	var pts := 0 if _wet else roundi(500.0 * clampf(1.0 - (landed - 0.5) / 9.0, 0.0, 1.0))
	if pts > 0:
		score += pts
		ui.pop("+%d" % pts, pos + Vector3(0, 1.5, 0), Color("#a8f0d6"), 54)
	finish("En plein dans le mille !" if landed < 0.95 and not _wet else ("Plouf !" if _wet else "Posé !"))


func _come_home() -> void:
	## Fin de la balade : pas de score, juste un bon souvenir.
	running = false
	ui.pad.frozen = true
	Jeu.gain(Jeu.share(0.004, 3))
	await main._wait(1.1)
	if playing == "balade":
		await _home()
		main.hud.toast("Quelle vue !", Style.icon("ballon"), Style.CIEL)


func _ask_quit() -> void:
	if free_ and running and phase == "nacelle":
		running = false                  # en balade, la croix ramène simplement au sol
		_home()
		return
	super()


func _lines() -> Array:
	var l := [["eclat", "%d anneau%s sur %d" % [through, "x" if through > 1 else "", ANNEAUX]]]
	if _wet:
		l.append(["goutte", "Tombé à l'eau : la cible était au sec"])
	elif landed >= 0.0:
		l.append(["drapeau", "Posé à %s m de la cible" % String.num(landed, 1).replace(".", ",")])
	if through == ANNEAUX:
		Jeu.stat("sauts_parfaits")
	return l


# --- ce que l'on voit --------------------------------------------------------------------------------------------------------------------------

func _place() -> void:
	var pl := main.player
	if phase in ["nacelle", ""]:
		var sway := Vector3(sin(_bob * 0.8) * 0.02, sin(_bob * 1.1) * 0.05 if pos.y > _home_at.y + 0.2 else 0.0, 0)
		_node.global_position = pos + sway
		_node.global_rotation = Vector3(sin(_bob * 0.7) * 0.014 - vel.z * 0.006, _home_yaw, cos(_bob * 0.6) * 0.014 + vel.x * 0.006)
		pl.global_position = pos + sway + Vector3(0, 0.09, 0)
		pl.rotation = Vector3(0, yaw, 0)
	else:
		# le ballon, plus léger, continue de monter tout seul
		if is_instance_valid(_node):
			_node.global_position += Vector3(0.25, 0.9, 0.1) * get_process_delta_time()
		pl.global_position = pos
		var lean := Basis(Vector3.RIGHT, 1.15) if phase == "chute" else Basis(Vector3.BACK, sin(_bob * 1.6) * 0.07) * Basis(Vector3.RIGHT, sin(_bob * 1.2) * 0.05)
		pl.transform.basis = pl.transform.basis.orthonormalized().slerp(Basis(Vector3.UP, yaw) * (lean if phase != "sol" else Basis.IDENTITY), 0.18).orthonormalized()
		if is_instance_valid(_sail) and phase == "voile":
			_sail.scale = Vector3.ONE * lerpf(0.1, 1.0, smoothstep(0.0, 1.0, _open_k))
	pl.dir = Vector2(sin(yaw), cos(yaw))
	RenderingServer.global_shader_parameter_set("player_pos", pl.global_position)


func _idle(delta: float) -> void:
	_bob += delta
	_place()


func _camera(delta: float) -> Array:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var want := Vector3.ZERO
	var look := Vector3.ZERO
	var fov := 54.0
	match phase:
		"chute":
			want = pos - f * 5.2 + Vector3(0, 4.6, 0)
			look = pos + f * 1.5 - Vector3(0, 2.5, 0)
			fov = 62.0
		"voile", "sol":
			want = pos - f * 7.4 + Vector3(0, 5.2, 0)
			look = pos + f * 2.6 - Vector3(0, 1.4, 0)
			fov = 57.0
		_:
			var up := clampf((pos.y - _home_at.y) / 12.0, 0.0, 1.0)
			want = pos - f * lerpf(8.6, 9.6, up) + Vector3(0, lerpf(3.4, 5.6, up), 0)
			look = pos + f * 2.0 + Vector3(0, lerpf(2.3, 0.4, up), 0)
	if _eye == Vector3.INF:
		_eye = want
	_eye = _eye.lerp(want, 1.0 - exp(-delta * (7.0 if phase == "chute" else 4.5)))
	_eye.y = maxf(_eye.y, main.data.height(clampf(_eye.x, -79, 79), clampf(_eye.z, -79, 79)) + 1.3)
	return [_eye, look, fov]
