extends Node
## Charge des terrains modelés avec une ancienne version (fichiers JSON : relief, eau, c) et les photographie.
## godot --path . res://tools/dev/terrains.tscn -- de=/tmp/vieux dossier=/tmp/terrains lesquels=00,01,02 brut=1 fete=noel jeu=1


func _ready() -> void:
	var opt := {"de": "/tmp/vieux", "dossier": "/tmp/terrains", "lesquels": "", "brut": "0", "qualite": "1", "yaw": "0.5", "fete": "aucun", "jeu": "0"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(opt.dossier)
	Themes.force = opt.fete
	Settings.values.quality = int(opt.qualite)
	Settings.values.quality_auto = false
	Jeu.erase()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.look = Avatar.default_look()
	for f in ["rencontre_aubin", "tutoriel"]:
		Jeu.state.flags[f] = true
	Clock.fixed = 10.5
	main.layer.visible = false
	main.mode = Main.Mode.CINEMATIQUE
	main.player.visible = true
	var files := Array(DirAccess.get_files_at(opt.de)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	for f: String in files:
		var id := f.get_basename()
		if opt.lesquels != "" and not id in Array(opt.lesquels.split(",")):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [opt.de, f]))
		Jeu.monde.relief = {}
		Jeu.monde.eau = {}
		for k: String in d.relief:
			Jeu.monde.relief[k] = int(d.relief[k])
		for k: String in d.eau:
			Jeu.monde.eau[k] = int(d.eau[k])
		Jeu.monde.erase("net")
		if opt.brut == "1":
			Jeu.monde["net"] = 99
		var t0 := Time.get_ticks_msec()
		await main.load_island()
		var ms := Time.get_ticks_msec() - t0
		var c := Vector2(d.c[0], d.c[1])
		main.player.teleport(Vector2(main.walk.nearest_free(c)), Vector2(0.4, 1))
		main.cam.clear_shot(true)
		main.day.apply(10.5)
		var views := [[float(opt.yaw), 0.95, 17.0], [float(opt.yaw) + 2.4, 0.55, 12.0]]
		if opt.jeu == "1":      # ce que le joueur voit en marchant
			views = [[0.0, main.cam.pitch, CameraRig.WALK], [1.6, main.cam.pitch, CameraRig.WALK], [3.2, main.cam.pitch, CameraRig.WALK]]
		for v: Array in views:
			main.cam.yaw = v[0]
			main.cam.pitch = v[1]
			main.cam.dist = v[2]
			main.cam.snap()
			for k in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [opt.dossier, id, int(v[0] * 10)], 0.9)
		var bad := Rabot.alone(main.world.data, main.terrain._water0)
		print("TERRAIN %s : ile en %d ms, relief %d, eau %d, pics %d %s" % [id, ms, Jeu.monde.relief.size(), Jeu.monde.eau.size(), bad.size(), bad.slice(0, 6)])
	get_tree().quit()
