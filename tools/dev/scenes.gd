extends Node
## Photographie des situations du vrai jeu, avec l'interface, pour les regarder avant de publier.
## xvfb-run … godot --path . --fixed-fps 30 --resolution 1200x540 res://tools/dev/scenes.tscn -- scene=insectes [dossier=/tmp/scenes] [neuf=1] [qualite=2] [jour=…]

var main: Main
var opt := {"scene": "insectes", "dossier": "/tmp/scenes", "qualite": "2"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(opt.dossier)
	Settings.values.quality = int(opt.qualite)
	Settings.values.quality_auto = false
	Porte.web_off = true
	Themes.force = opt.get("fete", "aucun")
	Jeu.erase()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	if opt.has("neuf"):
		Jeu.state = Jeu.new_state()
		Jeu.state.started = true
		Jeu.state.name = "Mika"
		for f in ["rencontre_aubin", "tutoriel"]:
			Jeu.set_flag(f)
	else:
		Vitrine.prepare()
	if opt.has("jour"):
		Jeu.state.day = int(opt.jour)
	Jeu.state.look = Avatar.default_look().merged({"skin": 4, "hair": 5, "hair_color": 3, "eye_color": 4}, true)
	if main.panel:
		main.panel.queue_free()
		main.panel = null
	main.mode = Main.Mode.CINEMATIQUE
	RenderingServer.render_loop_enabled = false
	await main._enter_play(true)
	await main._frames(3)
	main._start_controls()
	await main.voile.open(0.1)
	RenderingServer.render_loop_enabled = true
	Saison.force_meteo = opt.get("temps", "soleil")
	for s: String in String(opt.scene).split(","):
		await call(s)
	get_tree().quit()


func at(x: float, z: float, yaw := 0.0, pitch := 0.42, dist := 7.0) -> void:
	var p := Vector2(x, z)
	var q := Vector2(main.walk.nearest_free(p)) if main.walk.blocked(p, 0.25) else p
	main.player.teleport(q, Vector2(sin(yaw), cos(yaw)))
	main.cam.yaw = yaw
	main.cam.pitch = pitch
	main.cam.dist = dist
	main.cam.snap()


func hour(h: float, meteo := "soleil") -> void:
	Clock.hour = h
	Clock.running = false
	Saison.force_meteo = meteo
	main.meteo.load_world()
	main.day.apply(h)
	main.lights.night = main.day.night


func live(seconds: float) -> void:
	## Le temps passe sans rien dessiner : bien plus rapide sans carte graphique.
	RenderingServer.render_loop_enabled = false
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
	RenderingServer.render_loop_enabled = true


func take(n: String) -> void:
	for k in 4:
		main.news.clear()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png("%s/%s.png" % [opt.dossier, n])
	print("image ", n)


func fete() -> void:
	## Le décor de la fête du jour, de jour et de nuit : fete=noel|halloween|paques
	var door := main.batiments.threshold("maison")
	var c := main.deco._center
	print("# fete %s, grande decoration en %s, porte en %s, %d obstacles, %d enfants" % [main.deco.theme, c, door, main.deco._shapes.size(), main.deco._root.get_child_count() if main.deco._root else -1])
	var to := (c - door).normalized() if c != Vector2.INF else Vector2(0, 1)
	var views := [["place", door + to * 1.0, atan2(-to.x, -to.y), 0.34, 9.0], ["maison", door + Vector2(0, 5.5), 0.0, 0.30, 8.0], ["rue", Vector2(-6.0, 6.0), 0.6, 0.36, 10.0], ["rue2", Vector2(8.0, 13.0), 2.4, 0.36, 10.0], ["loin", Vector2(2.0, 2.0), 1.4, 0.24, 12.0]]
	for h: float in [11.0, 21.5]:
		hour(h)
		for v: Array in views:
			at(v[1].x, v[1].y, v[2], v[3], v[4])
			await live(1.2)
			await take("%s_%s" % ["jour" if h < 18.0 else "nuit", v[0]])


func insectes() -> void:
	## Une promenade à toute heure : que voit-on sur les troncs et par terre ?
	Jeu.state.outils = ["filet"]
	var bugs: Insectes = main.systems.filter(func(s: Systeme) -> bool: return s is Insectes)[0]
	var n := 0
	for v: Array in [[10.0, "soleil", 8.0, 14.0, 0.4], [15.0, "soleil", -10.0, 16.0, 2.0], [21.5, "soleil", 24.0, 12.0, 0.9], [11.0, "neige", 8.0, 14.0, 0.4]]:
		hour(v[0], v[1])
		bugs.clear()
		at(v[2], v[3], v[4])
		await live(4.0)
		n += 1
		var there := {}
		for b: Dictionary in bugs.live:
			there[b.id] = int(there.get(b.id, 0)) + 1
		print("INSECTES %s h %s %s : %d %s" % [v[0], v[1], Saison.of(), bugs.live.size(), there])
		await take("insectes_%d_a" % n)
		# le plus proche sur un tronc, puis le plus proche par terre
		for vie: String in ["tronc", "sol"]:
			var l: Array = bugs.live.filter(func(b: Dictionary) -> bool: return b.vie == vie)
			if l.is_empty():
				continue
			l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at2.distance_to(main.player.pos2()) < b.at2.distance_to(main.player.pos2()))
			var b: Dictionary = l[0]
			var from: Vector2 = b.home.stand + (b.home.stand - b.at2).normalized() * 1.2 if b.home.has("stand") else b.at2 + Vector2(0.4, 1.5)
			var d: Vector2 = from - b.at2
			at(from.x, from.y, atan2(d.x, d.y) + 0.75, 0.36, 5.2)
			main.player.face_toward(b.at)
			await live(0.6)
			await take("insectes_%d_%s" % [n, vie])
