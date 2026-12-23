extends Node
## Fait le tour de l'île et photographie ce que voit un joueur, pour chasser les défauts d'affichage.
## mode=chantier : la caméra de construction ; mode=pieces : toutes les pièces, caméra tournée au hasard ; mode=large : hauteurs et distances extrêmes
## godot --path . res://tools/dev/tour.tscn -- [vitrine=1] [pas=16] [part=0/2] [qualite=2] [jour=3] [temps=pluie] [heure=14] [dossier=/tmp/tour]

func _ready() -> void:
	var o := {"vitrine": "0", "pas": "16", "part": "0/1", "qualite": "2", "jour": "3", "temps": "", "heure": "14", "dossier": "/tmp/tour", "graine": "1", "haut": "0.4", "loin": "8", "points": "", "ombres": "1", "mode": "", "ile": "", "sorte": ""}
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
	if o.ile != "":
		Jeu.visite = main.travel.world_of(o.ile)
		await main.travel.show_island(o.ile)
		await main._frames(6)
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
	if o.mode == "plans":
		await _shots(main, rng, o)
		return
	if o.mode == "arbres":
		await _trees(main, rng, o)
		return
	if o.mode == "trous":
		await _holes(main, rng, o)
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


func _save(o: Dictionary, n: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg("%s/%s.jpg" % [o.dossier, n], 0.9)


func _trees(main: Main, rng: RandomNumberGenerator, o: Dictionary) -> void:
	## Chaque sorte d'arbre, vue des quatre côtés comme pendant une promenade, puis de plus loin.
	var by := {}
	for id: String in main.nature.trees:
		var t: Node3D = main.nature.trees[id]
		by.get_or_add(t.get_meta("type"), []).append(id)
	var n := 0
	for kind: String in by:
		if o.sorte != "" and kind not in o.sorte.split(","):
			continue
		var list: Array = by[kind]
		for w in mini(int(o.pas), list.size()):
			var t: Node3D = main.nature.trees[list[rng.randi() % list.size()]]
			for more in 60:
				if not main.pickups.cargo(t.get_meta("id")).is_empty() and (float(o.heure) < 20.0 or "poussiere_etoile" in main.pickups.cargo(t.get_meta("id"))):
					break
				t = main.nature.trees[list[rng.randi() % list.size()]]
			var c := Vector2(t.position.x, t.position.z)
			for v in 4:
				var yaw := v * PI * 0.5 + 0.4
				# le joueur est à côté de l'arbre, vu de trois quarts : l'arbre ne s'efface pas
				var at := c + Vector2.from_angle(-yaw) * 2.9
				main.player.teleport(at, (c - at).normalized())
				main.cam.yaw = yaw
				main.cam.pitch = float(o.haut)
				main.cam.dist = float(o.loin)
				main.cam.snap()
				await main._frames(14)
				await _save(o, "%s_%d_%d" % [kind, w, v])
				n += 1
	print("tour : %d vues d'arbres" % n)
	get_tree().quit()


func _holes(main: Main, rng: RandomNumberGenerator, o: Dictionary) -> void:
	## Terre grattée et trous, sur l'herbe et sur le sable, de loin puis de près. saisons= : une série par saison.
	for m: Dictionary in [main.digs._marks, main.digs._holes]:
		for k: int in m.keys():
			main.digs._forget(m, k)
	var spots := {IslandData.Zone.HERBE: [], IslandData.Zone.SABLE: []}
	for t in 4000:
		var p := Vector2(rng.randf_range(-60, 60), rng.randf_range(-42, 42))
		var z := main.world.data.zone(p.x, p.y)
		if spots.has(z) and spots[z].size() < int(o.pas) and main.world.data.height(p.x, p.y) > 0.4 and not main.walk.blocked(p, 1.6) and main.world.data.slope(p.x, p.y) < 0.4:
			spots[z].append(p)
	var n := 0
	for z: int in spots:
		for p: Vector2 in spots[z]:
			main.digs.set_crack(100 + n, [p.x - 0.8, p.y])
			main.digs.set_crack(200 + n, [p.x + 0.8, p.y, 1])
			main.world.refresh_grass(p, 1.5)
			main.player.teleport(p + Vector2(0, 1.1), Vector2(0, -1))
			for v in 2:
				main.cam.yaw = 0.35
				main.cam.pitch = 0.62 if v == 0 else 0.95
				main.cam.dist = 7.0 if v == 0 else 3.4
				main.cam.snap()
				await main._frames(14)
				await _save(o, "%s_%02d_%d" % ["herbe" if z == IslandData.Zone.HERBE else "sable", n, v])
			n += 1
	print("tour : %d endroits" % n)
	get_tree().quit()


func _shots(main: Main, rng: RandomNumberGenerator, o: Dictionary) -> void:
	## Les plans que le jeu impose : montrer une trouvaille, regarder à la longue-vue, lever les yeux, bavarder.
	main._start_controls()
	await main._frames(4)
	var free := func() -> Vector2:
		while true:
			var p := Vector2(rng.randf_range(-60, 60), rng.randf_range(-42, 42))
			if not main.walk.blocked(p, 0.3):
				return p
		return Vector2.ZERO
	var ids: Array = Db.items.keys().filter(func(x: String) -> bool: return Db.items[x].type in ["poisson", "insecte", "fossile", "coquillage"])
	for k in int(o.pas):
		main.player.teleport(free.call(), Vector2.from_angle(rng.randf() * TAU))
		main.cam.yaw = rng.randf() * TAU
		main.cam.pitch = rng.randf_range(0.2, 0.9)
		main.cam.snap()
		await main._frames(2)
		main.celebrate(ids[rng.randi() % ids.size()], "", false)
		main.cam.shot_now()
		await main._frames(10)
		await _save(o, "a_trouvaille_%02d" % k)
		while not main.cam._shot.is_empty():
			await get_tree().process_frame
		main.player.locked = false
	var n := 0
	for c: Array in main.inter._cells.values():
		for i: Interactable in c:
			if i.kind != "telescope" or n >= 8:
				continue
			for h in [11.0, 22.0]:
				Clock.hour = h
				main.day.apply(h)
				main.mode = Main.Mode.JEU
				main.player.teleport(i.stand if i.stand != Vector2.INF else Vector2(i.pos.x, i.pos.z + 1.0), Vector2(0, 1))
				main._telescope(i)
				main.cam.shot_now()
				await main._frames(8)
				await _save(o, "b_longuevue_%02d_%d" % [n, int(h)])
				main.box.close()
				main.cam.clear_shot(true)
				await main._frames(3)
			n += 1
	Clock.hour = 22.0
	main.day.apply(22.0)
	for k in 8:
		main.mode = Main.Mode.JEU
		main.player.teleport(free.call(), Vector2.from_angle(rng.randf() * TAU))
		await main._frames(2)
		main.town._look_up()
		main.cam.shot_now()
		await main._frames(8)
		await _save(o, "c_ciel_%02d" % k)
		main.box.close()
		main.cam.clear_shot(true)
		await main._frames(3)
	for h in [9.0, 13.0, 18.0] if o.points == "" else []:
		Clock.hour = h
		main.day.apply(h)
		main.folk.place_all()
		await main._frames(4)
		for who: String in main.folk.all:
			var v: Villager = main.folk.all[who]
			if not v.visible or v.get("in_room") == true or v.get("away") == true or v.is_sleeping() or main.walk.blocked(v.pos2(), 0.05) and not v._is_seated():
				continue
			main.mode = Main.Mode.JEU
			var at := v.inter.stand if v.inter.stand != Vector2.INF else v.pos2() + Vector2.from_angle(rng.randf() * TAU) * 1.2
			at = Vector2(main.walk.nearest_free(at))
			if at.distance_to(v.pos2()) > 2.2:
				continue
			main.player.teleport(at, (v.pos2() - at).normalized())
			main.cam.yaw = rng.randf() * TAU
			main.cam.snap()
			main.talk_with = v
			main._talk_shot()
			main.cam.shot_now()
			await main._frames(8)
			await _save(o, "d_bavardage_%02d_%s" % [int(h), who])
			main.talk_with = null
			main.cam.clear_shot(true)
	print("tour : plans termines")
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
