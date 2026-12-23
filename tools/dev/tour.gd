extends Node
## Fait le tour de l'île et photographie ce que voit un joueur, pour chasser les défauts d'affichage.
## mode=chantier : la caméra de construction ; mode=pieces : toutes les pièces, caméra tournée au hasard ; mode=large : hauteurs et distances extrêmes
## godot --path . res://tools/dev/tour.tscn -- [vitrine=1] [pas=16] [part=0/2] [qualite=2] [jour=3] [temps=pluie] [heure=14] [dossier=/tmp/tour]

func _ready() -> void:
	var o := {"vitrine": "0", "pas": "16", "part": "0/1", "qualite": "2", "jour": "3", "temps": "", "heure": "14", "dossier": "/tmp/tour", "graine": "1", "haut": "0.4", "loin": "8", "points": "", "ombres": "1", "mode": ""}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Settings.values.quality = int(o.qualite)
	Settings.values.quality_auto = false
	Settings.values.shadows = o.ombres == "1"
	Jeu.erase()
	DirAccess.make_dir_recursive_absolute(o.dossier)
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	if o.vitrine == "1":
		Vitrine.prepare()
	else:
		Jeu.state.started = true
		Jeu.state.name = "Mika"
		Jeu.state.look = Avatar.default_look()
	Jeu.state.day = int(o.jour)
	Jeu.state.hour = float(o.heure)
	Saison.force_meteo = o.temps
	main.panel.queue_free()
	main.panel = null
	main.mode = Main.Mode.CINEMATIQUE
	await main._enter_play(true)
	await main._frames(4)
	main.layer.visible = false
	main.hud.set_visible_hud(false)
	main.voile.visible = false
	Clock.hour = float(o.heure)
	main.meteo.refresh()
	main.day.apply(Clock.hour)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(o.graine)
	if o.mode == "pieces":
		await _rooms(main, rng, o)
		return
	var spots: Array[Vector2] = []
	var step := float(o.pas)
	var z := -72.0
	while z <= 72.0:
		var x := -72.0
		while x <= 72.0:
			var p := Vector2(main.walk.nearest_free(Vector2(x + rng.randf_range(-3, 3), z + rng.randf_range(-3, 3))))
			if p.x < 9000.0 and spots.all(func(q: Vector2) -> bool: return q.distance_to(p) > step * 0.55):
				spots.append(p)
			x += step
		z += step
	# points=x:z:angle;… : seulement ces endroits-là
	var turns := {}
	if o.points != "":
		spots.clear()
		for t: String in o.points.split(";"):
			turns[spots.size()] = deg_to_rad(float(t.get_slice(":", 2)))
			spots.append(Vector2(float(t.get_slice(":", 0)), float(t.get_slice(":", 1))))
	if o.mode == "chantier":
		main._start_controls()
		await main._frames(2)
		if not main.chantier.open():
			print("SCRIPT ERROR : le chantier ne s'ouvre pas, mode %d, %s" % [main.mode, main.chantier.allowed()])
		main.layer.visible = false
		await main._frames(2)
	var part: PackedStringArray = o.part.split("/")
	var n := 0
	for i in spots.size():
		var yaw: float = turns.get(i, rng.randf() * TAU)
		if i % int(part[1]) != int(part[0]):
			continue
		main.player.teleport(spots[i], Vector2(sin(yaw + 2.4), cos(yaw + 2.4)))
		main.cam.yaw = yaw
		main.cam.pitch = float(o.haut) + rng.randf_range(-0.12, 0.16)
		main.cam.dist = float(o.loin) + rng.randf_range(-1.5, 3.0)
		if o.mode == "chantier":
			var c := spots[i] + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
			main.chantier.focus.global_position = Vector3(c.x, main.walk.height(c.x, c.y), c.y)
			main.cam.pitch = 0.98
			main.cam.dist = rng.randf_range(5.0, 24.0)
		elif o.mode == "large":
			main.cam.pitch = rng.randf_range(CameraRig.PITCH_MIN, CameraRig.PITCH_MAX)
			main.cam.dist = rng.randf_range(CameraRig.DIST_MIN, CameraRig.DIST_MAX)
		main.cam.snap()
		for k in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg("%s/%03d_%d_%d_%d.jpg" % [o.dossier, i, roundi(spots[i].x), roundi(spots[i].y), roundi(rad_to_deg(yaw))], 0.9)
		n += 1
	print("tour : %d vues sur %d endroits" % [n, spots.size()])
	get_tree().quit()


func _rooms(main: Main, rng: RandomNumberGenerator, o: Dictionary) -> void:
	## Chaque pièce du jeu, le joueur n'importe où dedans, la caméra tournée et levée au hasard.
	var all := ["maison:salon", "maison:cuisine", "maison:chambre", "maison:bain", "maison:bureau", "maison:cave", "maison:grenier"]
	for b: String in Db.batiments:
		if not Db.batiments[b].get("sans_interieur", false) and b != "maison" and b != "kiosque":
			all.append(b)
	var n := 0
	for w: String in all:
		main._enter_room_now(w)
		await main._frames(3)
		main.layer.visible = false
		for k in 3:
			var c := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
			var p := c
			for t in 40:
				p = c + Vector2(rng.randf_range(-1, 1) * main.room.rx, rng.randf_range(-1, 1) * main.room.rz)
				if not main.room.walk.blocked(p, 0.3):
					break
			main.player.teleport(p, Vector2.from_angle(rng.randf() * TAU))
			main.cam.yaw = rng.randf_range(-0.62, 0.62)
			main.cam.pitch = rng.randf_range(0.22, 0.95)
			main.cam.dist = rng.randf_range(4.4, 9.0)
			main.cam.snap()
			await main._frames(8)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.save_jpg("%s/%s_%d.jpg" % [o.dossier, w.replace(":", "_"), k], 0.9)
			n += 1
		main._leave_room_now()
		await main._frames(2)
	print("tour : %d vues de %d pieces" % [n, all.size()])
	get_tree().quit()
