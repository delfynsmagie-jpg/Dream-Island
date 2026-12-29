extends Node
## Images de présentation pour le magasin d'applications : vraies vues du jeu, sur l'île modèle, en qualité Ultra.
## xvfb-run … godot --path . --resolution 1920x1080 res://tools/dev/boutique.tscn -- dossier=/tmp/boutique [seules=1,3]


var main: Main
var out := "/tmp/boutique"
var only := []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dossier="):
			out = a.trim_prefix("dossier=")
		elif a.begins_with("seules="):
			only = Array(a.trim_prefix("seules=").split(",")).map(func(t: String) -> int: return int(t))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.values.quality = 3
	Settings.values.quality_auto = false
	Settings.values.shadows = true
	Settings.values.effects = true
	Jeu.erase()
	Clock.shift += (PRINTEMPS - Clock.today()) * 86400.0      # avant de construire l'île : les images ne portent pas le décor de la fête du jour
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	Vitrine.prepare()
	Jeu.state.look = Avatar.default_look().merged({"skin": 4, "hair": 5, "hair_color": 3, "eye_color": 4, "top": ["salopette", 0], "hat": []}, true)
	main.panel.queue_free()
	main.panel = null
	main.mode = Main.Mode.CINEMATIQUE
	await main._enter_play(true)
	await main._frames(3)
	main._start_controls()
	main.news.clear()
	Saison.force_meteo = "soleil"
	for k in range(1, 10):
		if only.is_empty() or k in only:
			await call("v%d" % k)
	get_tree().quit()


const PRINTEMPS := 20913             ## lundi 5 avril 2027
const ETE := 21004
const AUTOMNE := 21095
const HIVER := 21193


func at(day: int, hour: float, meteo := "soleil") -> void:
	Clock.shift += (day - Clock.today()) * 86400.0
	Clock.hour = hour
	Clock.running = false
	Saison.force_meteo = meteo
	main.meteo.load_world()
	main.day.apply(hour)
	main.lights.night = main.day.night
	main.folk.dress()


func hide_ui(on: bool) -> void:
	main.layer.visible = not on


func look(from: Vector3, to: Vector3, fov: float) -> void:
	main.cam.set_shot(from, to, fov)
	main.cam.shot_now()


func ground(x: float, z: float) -> Vector3:
	return main.world.ground_pos(x, z)


func take(n: String, frames := 26) -> void:
	for k in frames:
		main.news.clear()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png("%s/%s.png" % [out, n])
	print("image ", n)


func folk(id: String, x: float, z: float, yaw: float, pose := "", when := 0.5) -> void:
	## Un habitant posé là, sans déranger les vrais.
	var r := HabitantRig.new()
	main.world.add_child(r)
	r.build(Db.habitants[id])
	r.dress(Saison.of())
	r.position = ground(x, z)
	r.rotation_degrees.y = yaw
	r.set_expression("content")
	r.set_meta("figurant", true)
	if pose != "":
		r.hold_pose(pose, when)
	else:
		r.play_loop("idle", 0.0)


func kid(l: Dictionary, x: float, z: float, yaw: float, pose := "", when := 0.5) -> void:
	var a := Avatar.new()
	main.world.add_child(a)
	a.apply_look(Avatar.default_look().merged(l, true))
	a.position = ground(x, z)
	a.rotation_degrees.y = yaw
	a.set_expression("content")
	a.set_meta("figurant", true)
	if pose != "":
		a.hold_pose(pose, when)
	else:
		a.play_loop("idle", 0.0)


func empty_street(on: bool) -> void:
	## Les vrais habitants restent chez eux le temps d'une image composée.
	for v: Villager in main.folk.all.values():
		v.visible = not on
		v.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func clean() -> void:
	empty_street(false)
	for n in main.world.get_children():
		if n.has_meta("figurant"):
			n.queue_free()
	main.player.avatar.stop_action()
	main.cam.clear_shot(true)


func me(x: float, z: float, yaw: float, pose := "", when := 0.5) -> void:
	main.player.teleport(Vector2(x, z), Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw))))
	main.player.avatar.set_expression("content")
	if pose != "":
		main.player.avatar.hold_pose(pose, when)


func v1() -> void:
	## Devant la maison, le matin.
	at(PRINTEMPS, 9.6)
	main.deco.theme = ""
	main.deco.rebuild()
	main.meteo.refresh()
	hide_ui(true)
	empty_street(true)
	me(-11.0, 4.0, 5.0, "wave", 0.55)
	folk("aubin", -12.6, 3.7, 14.0, "happy", 0.5)
	look(Vector3(-10.6, 2.2, 11.4), Vector3(-12.0, 1.95, 1.0), 42.0)
	await take("1_maison")
	clean()


func v2() -> void:
	## Le village vu de haut.
	at(PRINTEMPS, 10.5)
	hide_ui(true)
	look(Vector3(-4, 13.5, 33), Vector3(-6, 0.4, 2), 46.0)
	await take("2_village")
	clean()


func v3() -> void:
	## Le mode construction, avec ses boutons.
	at(ETE, 11.0)
	me(-9.5, 15.0, 160.0)
	main.cam.yaw = 0.25
	main.cam.snap()
	hide_ui(false)
	main.chantier.open()
	for k in 50:
		await get_tree().process_frame
	await take("3_construction")
	main.chantier.close()
	for k in 40:
		await get_tree().process_frame
	clean()


func v4() -> void:
	## La Nuit des lanternes.
	var n := AUTOMNE
	while Fetes.of(n).get("id", "") != "lanternes":
		n += 1
	at(n, 20.9)
	hide_ui(true)
	main.events._t = 0.0
	for k in 60:
		await get_tree().process_frame
	var c: Vector2 = main.events.center
	me(c.x + 0.3, c.y + 1.6, 200.0)
	look(ground(c.x + 3.4, c.y + 8.2) + Vector3(0, 2.3, 0), ground(c.x - 0.4, c.y - 0.6) + Vector3(0, 1.3, 0), 44.0)
	await take("4_lanternes")
	clean()


func v5() -> void:
	## Le musée.
	at(PRINTEMPS, 12.8)
	hide_ui(true)
	main._enter_room_now("musee")
	for k in 40:
		await get_tree().process_frame
	await take("5_musee")
	main._leave_room_now()
	clean()


func v6() -> void:
	## À vélo sur la plage.
	at(ETE, 17.6)
	hide_ui(true)
	me(0.5, 2.4, 105.0)
	main.player.mount("velo", 1)
	main.player.avatar.set_expression("rieur")
	look(ground(3.6, 7.4) + Vector3(0, 1.9, 0), ground(0.4, 2.0) + Vector3(0, 1.0, 0), 42.0)
	await take("6_velo")
	main.wheels.step_off()
	clean()


func v7() -> void:
	## L'hiver.
	at(HIVER, 11.0, "neige")
	hide_ui(true)
	empty_street(true)
	main.player.avatar.apply_look(Jeu.state.look.merged({"hat": ["bonnet_nuit", 1], "top": ["cire", 1]}, true))
	me(-9.4, 4.4, 30.0, "clap", 0.4)
	folk("boreal" if Db.habitants.has("boreal") else "aubin", -10.9, 4.0, 40.0)
	look(Vector3(-5.6, 2.3, 10.0), Vector3(-11.0, 1.7, 1.6), 42.0)
	await take("7_hiver")
	main.player.avatar.apply_look(Jeu.state.look)
	clean()


func v9() -> void:
	## Fond de la bannière du magasin : la maison à droite, de la place à gauche pour le logo.
	at(PRINTEMPS, 9.6)
	main.deco.theme = ""
	main.deco.rebuild()
	main.meteo.refresh()
	hide_ui(true)
	main.player.visible = false
	main._title_t = 0.0
	main._title_shot()
	main.cam.shot_now()
	await take("9_fond_banniere")
	main.player.visible = true
	clean()


func v8() -> void:
	## Entre amis.
	at(PRINTEMPS, 15.5)
	hide_ui(true)
	me(-14.9, 30.6, 6.0, "wave", 0.55)
	kid({"skin": 7, "hair": 2, "hair_color": 0, "eye_color": 0, "top": ["sweat", 2], "hat": []}, -16.5, 30.2, 16.0, "happy", 0.5)
	kid({"skin": 1, "hair": 6, "hair_color": 5, "eye_color": 5, "top": ["robe", 1], "hat": []}, -13.3, 30.3, -4.0, "clap", 0.4)
	kid({"skin": 3, "hair": 8, "hair_color": 8, "eye_color": 7, "top": ["pull", 0], "hat": []}, -11.9, 29.8, -14.0, "wave", 0.45)
	look(Vector3(-13.6, 2.0, 37.0), Vector3(-14.1, 1.55, 30.0), 38.0)
	await take("8_amis")
	clean()
