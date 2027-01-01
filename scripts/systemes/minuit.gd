class_name Minuit
extends Accueil
## La lumière de minuit : chaque nuit du jeu, de vingt-deux heures à minuit, un puits de lumière s'ouvre quelque part sur l'île. On y entre,
## un vaisseau nous aspire, et trois minutes d'ombres nous attendent dans une grande cage. Les points s'échangent contre des piécettes.

const LIEU := "cage"
const HEURES := [22.0, 24.0]         ## demandé le 28 décembre : de 22 h à minuit à la vraie heure
const TAUX := 1                      ## une piécette par point
const VUE := Vector3(0, 7.2, 7.4)    ## d'où l'on regarde le combat

var game: Nuee
var ui: NueeUI
var step := ""                       ## « », « monte », « jeu », « fini »
var spot := Vector2.INF              ## endroit de la lumière cette nuit

var _node: Node3D
var _lamp: OmniLight3D
var _ship: Node3D
var _look := 0.0
var _night := -1
var _asked := false
var _eye := Vector3.ZERO
var _t := 0.0


static func mine() -> Dictionary:
	return Jeu.state.minuit


static func hour_now() -> bool:
	return Clock.hour >= HEURES[0] and Clock.hour < HEURES[1]


func shining() -> bool:
	return is_instance_valid(_node)


func available() -> bool:
	## Une seule visite par nuit, chez soi ou chez un ami ; pas en ville, ni sur une île de voyage, ni sur l'île vide.
	return hour_now() and Jeu.flag("tutoriel") and Jeu.quest("pierre") != "rencontre" and not Jeu.in_town() and main.data.id() == "" and int(mine().jour) != Clock.today() and not Jeu.dream()


func clear() -> void:
	_put_out()


func world_ready() -> void:
	_night = -1
	_look = 0.0


func tick(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		if available() and not shining() and not main.inside:
			_light()
		elif shining() and not available() and step == "":
			_put_out()
	if shining() and not main.inside and step == "":
		_t += delta
		_ship.position.y = 25.0 + sin(_t * 0.8) * 0.5
		_ship.rotation.y += delta * 0.3
		_lamp.light_energy = 1.5 + 0.35 * sin(_t * 2.2)
		if main.mode == Main.Mode.JEU and not main._busy and not main.player.sitting and main.player.pos2().distance_to(spot) < 1.25:
			lift_off()


# --- sur l'île -------------------------------------------------------------------------------------------------------------------

func find_spot() -> Vector2:
	## Un endroit dégagé, à pied, tiré au sort avec le numéro du jour : le même pour tous les joueurs de l'île.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("minuit|%d|%d" % [int(Jeu.monde.get("graine", 1)), Clock.today()])
	var from := main.batiments.threshold("mairie")
	if from == Vector2.INF:
		from = Main.START
	var best := Vector2.INF
	for k in 160:
		var p := Vector2(rng.randf_range(-62.0, 62.0), rng.randf_range(-36.0, 34.0))
		if main.walk.blocked(p, 1.5) or main.batiments.covers(p.x, p.y, 2.4) or main.world.data.slope(p.x, p.y) > 0.35 or main.walk.surface(p.x, p.y) == "eau":
			continue
		if main.walk.floor_at(p.x, p.y) > -100.0:
			continue                     # ni sur un pont, ni sur un quai
		if not main.walk.connected(from, p):
			continue
		best = p
		if p.distance_to(from) > 9.0:
			break
	return best


func _light() -> void:
	if main.walk.building:
		return
	spot = find_spot()
	if spot == Vector2.INF:
		return
	_node = Node3D.new()
	_node.name = "LumiereDeMinuit"
	main.world.add_child(_node)
	_node.position = main.world.ground_pos(spot.x, spot.y)
	var beam := MeshInstance3D.new()
	beam.mesh = Modeles.mesh("cage", "colonne")
	beam.material_override = GrandeCage.light(Color("#8fd8ff"), 1.15)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.extra_cull_margin = 40.0
	_node.add_child(beam)
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.6, 3.6)
	ring.mesh = pm
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/cercle.gdshader")
	rm.set_shader_parameter("couleur", Color("#c8f2ff"))
	rm.set_shader_parameter("avance", 1.0)
	ring.material_override = rm
	ring.position.y = 0.07
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.add_child(ring)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("#9fdcff")
	_lamp.omni_range = 9.0
	_lamp.position.y = 1.8
	_node.add_child(_lamp)
	var sp := CPUParticles3D.new()
	sp.amount = 26
	sp.lifetime = 3.2
	sp.preprocess = 3.0
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sp.emission_ring_axis = Vector3.UP
	sp.emission_ring_radius = 1.4
	sp.emission_ring_inner_radius = 0.1
	sp.emission_ring_height = 0.1
	sp.direction = Vector3.UP
	sp.spread = 4.0
	sp.gravity = Vector3.ZERO
	sp.initial_velocity_min = 0.9
	sp.initial_velocity_max = 2.1
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(0.20, 0.20)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = load("res://assets/textures/p_etoile.png")
	m.albedo_color = Color(0.82, 0.95, 1.0, 0.9)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	sp.mesh = q
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.add_child(sp)
	_ship = _saucer()
	_ship.position.y = 25.0
	_node.add_child(_ship)
	if _night != Clock.today():
		_night = Clock.today()
		Son.play("cloche_lune", -4.0)
		if int(mine().parties) < 2:
			main.news.push("La lumière de minuit", Style.icon("eclat"), [[Style.icon("carte"), "Elle brille quelque part sur l'île : regarde la carte"], [Style.icon("chrono"), "Jusqu'à minuit. Entre dedans, si tu l'oses"]], Color("#8fb8ff"), 7.0)
		else:
			main.hud.toast("La lumière de minuit brille sur l'île, jusqu'à minuit", Style.icon("eclat"))


func _saucer() -> Node3D:
	var n := Node3D.new()
	var hull := MeshInstance3D.new()
	hull.mesh = Modeles.mesh("cage", "vaisseau")
	hull.material_override = LieuSpecial.neon()
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(hull)
	n.add_child(GrandeCage.glass())
	return n


func _put_out() -> void:
	if is_instance_valid(_node):
		_node.queue_free()
	_node = null
	_lamp = null
	_ship = null
	spot = Vector2.INF


func mark() -> Array:
	## Repère pour la carte : [nom, endroit, icône], ou rien.
	return ["La lumière de minuit", spot, "eclat"] if shining() else []


func lift_off() -> void:
	## On est entré dans la lumière : le vaisseau nous aspire.
	if step != "":
		return
	step = "monte"
	var night := Clock.today()               # minuit peut sonner pendant que l'on monte : c'est bien cette nuit-ci qui compte
	var pl := main.player
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	pl.locked = true
	pl.stop_path()
	main.wheels.step_off()
	main.hud.set_visible_hud(false)
	main.pending = null
	Son.music("", 0.8)
	Son.play("rayon", -2.0)
	var g := _node.position
	var side := main.cam.open_side(g, Vector3(sin(main.cam.yaw), 0, cos(main.cam.yaw)), 6.5, 1.0)
	main.cam.set_shot(g + side * 7.0 + Vector3(0, 1.3, 0), g + Vector3(0, 2.6, 0), 52.0)
	pl.avatar.set_expression("surpris", 6.0)
	pl.avatar.play_loop("float" if pl.avatar.anim.has_animation("float") else "idle", 0.3)
	pl.aloft = true
	var from := pl.global_position
	var to := Vector3(g.x, g.y + 0.6, g.z)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var e := k * k
		pl.global_position = from.lerp(to, minf(k * 2.4, 1.0)) + Vector3(0, e * 17.0, 0)
		pl.rotation.y += 0.05 + 0.20 * k, 0.0, 1.0, 2.7)
	await main._wait(1.7)
	main.voile.aim(Vector2(0.5, 0.3))
	await main.voile.close(0.85)
	if tw.is_valid():
		tw.kill()
	mine().jour = night
	Jeu.stat("nuits")
	main._gate = [spot, Vector2(0, 1)]
	pl.aloft = false
	main.cam.clear_shot(true)
	main._enter_room_now(LIEU)
	_arrive()


# --- dans la cage --------------------------------------------------------------------------------------------------------------------

func _arrive() -> void:
	var here := place() as GrandeCage
	var pl := main.player
	Son.music("musique_combat", 1.0)
	here.beam.visible = true
	pl.locked = true
	pl.aloft = true
	var c := Interieur.ORIGIN + Vector3(0, 0, 0.4)
	pl.global_position = c + Vector3(0, 6.0, 0)
	main.cam.set_shot(c + Vector3(3.6, 2.4, 7.0), c + Vector3(0, 1.6, -1.5), 48.0)
	main.cam.shot_now()
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: pl.global_position = c + Vector3(0, 6.0 * (1.0 - k) * (1.0 - k), 0), 0.0, 1.0, 1.7)
	await main._frames(2)
	await main.voile.open(0.7)
	await tw.finished
	pl.aloft = false
	pl.avatar.play_loop("idle", 0.3)
	Son.play("tic", -8.0, 0.6)
	if place() != here:
		step = ""
		return
	var f := create_tween()
	f.tween_property(here.beam.material_override, "shader_parameter/force", 0.0, 0.6)
	await f.finished
	here.beam.visible = false
	main.cam.clear_shot()
	step = ""
	main._busy = false
	main._start_controls()
	Son.music("musique_combat", 1.0)
	await _welcome()


func _welcome() -> void:
	var m := mine()
	var first := int(m.parties) == 0
	while place() is GrandeCage:
		var pick := await ask("zouf", ["Zip ! Un volontaire ! Capitaine Zouf, collecteur d'ombres. N'aie pas peur : elles éclatent, et ça fait des étoiles.", "Trois minutes dans ma grande cage. Plus tu en fais éclater, plus tu gagnes de points. Et moi, les points, je les échange contre des piécettes."] if first else ["Te revoilà ! Les ombres ont grogné ton nom toute la journée. Record à battre : %d points." % int(m.record)], ["Je suis prêt !", "Comment on joue ?", "Je préfère rentrer"])
		match pick:
			0:
				main.duel.ask("minuit", play)
				return
			1:
				first = false
				await ask("zouf", ["Garde le doigt sur l'étoile : la baguette vise toute seule l'ombre la plus proche. Toi, tu bouges.", "Chaque ombre qui éclate remplit l'étoile géante. Pleine, elle balaie tout autour de toi.", "Un cercle rouge au sol ? Le coup va tomber : écarte-toi, ou saute. Et des éclats à la suite, sans traîner, rapportent plus.", "Si tu n'as plus de cœurs, tu t'assois un petit moment, puis tu repars. Ici, personne ne perd."], ["Compris !"])
			2:
				await _home()
				return
			_:
				return


func act(i: Interactable) -> bool:
	if not place() is GrandeCage:
		return false
	if i.kind == "machine" or i.kind == "hote":
		_trade()
		return true
	return false


func play_together() -> void:
	## Mes amis y vont aussi : si la lumière ne m'a pas encore emporté, elle me prend là où je suis.
	if not place() is GrandeCage:
		if step != "":
			main.duel.quit()
			return
		# la mienne n'est pas encore allumée, ou elle s'est éteinte après ma visite de cette nuit : je pars quand même avec eux, et je reviens ici
		var from := spot if shining() else main.player.pos2()
		step = "monte"
		main.mode = Main.Mode.CINEMATIQUE
		main._busy = true
		main.player.stop_path()
		main.wheels.step_off()
		main.hud.set_visible_hud(false)
		Son.play("rayon", -2.0)
		main.voile.aim(Vector2(0.5, 0.3))
		await main.voile.close(0.6)
		mine().jour = Clock.today()
		Jeu.stat("nuits")
		main._gate = [from, Vector2(0, 1)]
		main._enter_room_now(LIEU)
		await main._frames(2)
		await main.voile.open(0.5)
		step = ""
		main._busy = false
	await play()


func play() -> void:
	var here := place() as GrandeCage
	if here == null:
		return
	step = "jeu"
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.hud.set_visible_hud(false)
	main.player.locked = false
	Clock.running = true
	game = Nuee.new()
	here.add_child(game)
	game.setup(main, here)
	game.hard = clampf(int(mine().parties) / 14.0, 0.0, 1.0)
	game.ended.connect(_on_ended)
	ui = NueeUI.new()
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	ui.bind(game)
	ui.quit.connect(_ask_quit)
	_eye = main.cam.cam.global_position
	main.cam.pilot = _camera
	main.drive = _drive
	for k in 3:
		ui.big(str(3 - k), Color("#ffe08a"), 0.8)
		Son.play("tic", -2.0, 0.9)
		await main._wait(0.8)
		if game == null:
			return
	Son.play("vague_ombres", -2.0)
	game.wave.connect(func(k: int, _x: String) -> void:
		if k > 1:
			Son.play("vague_ombres", -4.0))
	game.go()


func _process(_delta: float) -> void:
	if step == "jeu" and is_instance_valid(game) and game.running:
		main.duel.points(game.points)


func _drive() -> Vector2:
	## Le manche, dans le sens de l'écran : la caméra regarde toujours vers le fond de la cage.
	if game == null or game.down > 0.0:
		return Vector2.ZERO
	var s := ui.pad.stick if is_instance_valid(ui) else Vector2.ZERO
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	return k.limit_length(1.0) if k != Vector2.ZERO else s


func _camera(delta: float) -> Array:
	var p := main.player.global_position
	p.y = 0.0
	var o := Interieur.ORIGIN
	var q := o + (p - o) * 0.86
	_eye = _eye.lerp(q + VUE, 1.0 - exp(-delta * 5.0))
	return [_eye, _eye + Vector3(0, 0.5 - VUE.y, -VUE.z - 0.9), 46.0]


func _on_ended() -> void:
	step = "fini"
	var m := mine()
	m.parties = int(m.parties) + 1
	m.pts = int(m.pts) + game.points
	m.ombres = int(m.ombres) + game.kills
	var better := game.points > int(m.record)
	m.record = maxi(int(m.record), game.points)
	Jeu.stat("ombres", game.kills)
	Jeu.stat("cages")
	Jeu.gain(Jeu.share(0.018, 3))
	ui.pad.frozen = true
	ui.pad.visible = false
	ui.big("Terminé !", Color("#a8ffd0"), 2.2)
	var kills := game.kills
	var pts := game.points
	var serie := game.best
	await main._wait(2.3)
	var others := await main.duel.settle(pts)
	_clear()
	if not place() is GrandeCage:
		return
	main._busy = false
	place().frame(main.cam)
	main._start_controls()
	main.save()
	main.news.push("%d ombres en étoiles" % kills, Style.icon("etoile"), [[Style.icon("songe"), "%d points à échanger%s" % [pts, ", nouveau record !" if better else ""]], [Style.icon("eclat"), "Ta plus belle série : %d" % serie], [Style.icon("echange"), "La machine et le Capitaine Zouf t'attendent"]] + others.map(func(o: Array) -> Array: return [Style.icon(o[0]), o[1]]), Color("#8fb8ff"), 7.0)


func _clear() -> void:
	main.cam.pilot = Callable()
	main.drive = Callable()
	main.player.avatar.visible = true
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(game):
		game.leave()
	game = null
	step = ""


func room_left() -> void:
	if game != null or is_instance_valid(ui):
		_clear()


func _ask_quit() -> void:
	if _asked or game == null or not game.running:
		return
	_asked = true
	game.set_process(false)
	ui.pad.frozen = true
	var q := Question.new("Rentrer maintenant ?", "Tu gardes les points déjà gagnés : %d." % game.points, "Rentrer", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if game == null:
		return
	if said.ok:
		game.time = Nuee.DUREE
		game.set_process(true)
		return
	game.set_process(true)
	ui.pad.frozen = false


func _trade() -> void:
	## Les points contre des piécettes, puis le rayon nous ramène au village.
	var n := int(mine().pts)
	if n <= 0:
		if await ask("zouf", ["Ta poche à points est vide. On redescend ?"], ["Oui, à la maison", "Je regarde encore un peu"]) == 0:
			await _home()
		return
	var gain := n * TAUX
	if await ask("zouf", ["%d points… Bel éclat ! La machine en fait %d piécettes. Et zou, je te dépose chez toi." % [n, gain]], ["Échanger et rentrer", "Pas encore"], "rieur") != 0:
		return
	mine().pts = 0
	Jeu.earn(gain)
	Jeu.stat("piecettes_minuit", gain)
	Son.play("songes", -1.0)
	main.fx.burst("etoile", Interieur.ORIGIN + GrandeCage.MACHINE + Vector3(0, 2.3, 0), 24)
	main.hud.toast("+%d piécettes" % gain, Style.icon("songe"))
	main.save()
	await main._wait(1.1)
	await _home()


func _home() -> void:
	## Le rayon, puis l'île, exactement là où brillait la lumière.
	var here := place() as GrandeCage
	if here == null or step == "monte":
		return
	step = "monte"
	var pl := main.player
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	pl.locked = true
	pl.stop_path()
	main.hud.set_visible_hud(false)
	here.beam.position = pl.global_position - Interieur.ORIGIN + Vector3(0, 0.02, 0)
	here.beam.material_override.set_shader_parameter("force", GrandeCage.FORCE)
	here.beam.visible = true
	Son.play("rayon", -4.0, 1.15)
	pl.aloft = true
	var from := pl.global_position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		pl.global_position = from + Vector3(0, k * k * 8.0, 0)
		pl.rotation.y += 0.08 + 0.2 * k, 0.0, 1.0, 1.5)
	await main._wait(0.8)
	main.voile.aim(Vector2(0.5, 0.4))
	await main.voile.close(0.7)
	if tw.is_valid():
		tw.kill()
	pl.aloft = false
	main._leave_room_now()
	_put_out()
	var at := main.way_back()
	pl.teleport(at, Vector2(0.2, 1).normalized())
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	step = ""
	Son.music("", 0.4)
	await main._frames(2)
	await main.voile.open(0.7)
	main.fx.burst("etoile", pl.global_position + Vector3(0, 1.0, 0), 14)
	main._after_door()
	main._start_controls()
