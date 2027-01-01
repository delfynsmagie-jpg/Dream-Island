extends Node
## Place le joueur et la caméra dans la vraie partie, puis photographie (contrôle visuel rapide).
## godot --path . res://tools/dev/regard.tscn -- dossier=/tmp/regard vues='[[x,z,yaw,pitch,dist,heure],…]' qualite=1
## Une vue de huit nombres place la caméra librement : [x, y, z, vers x, y, z, heure, angle].
## Une vue qui commence par un nom se prend dedans : ["boutique", x, z, yaw, pitch].
## plus='[["chez_caramel", x, z, angle, couleur], …]' ajoute des bâtiments, persos='[["caramel", x, z, angle], …]' des habitants.


func _ready() -> void:
	var out := "/tmp/regard"
	var views: Array = []
	var more: Array = []
	var folks: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dossier="):
			out = a.trim_prefix("dossier=")
		elif a.begins_with("vues="):
			views = JSON.parse_string(a.trim_prefix("vues="))
		elif a.begins_with("plus="):
			more = JSON.parse_string(a.trim_prefix("plus="))
		elif a.begins_with("persos="):
			folks = JSON.parse_string(a.trim_prefix("persos="))
		elif a.begins_with("qualite="):
			Settings.values.quality = int(a.trim_prefix("qualite="))
	Settings.values.quality_auto = false
	Settings.values.shadows = not "ombres=0" in OS.get_cmdline_user_args()
	if "neuf=1" in OS.get_cmdline_user_args():
		Jeu.erase()                      # l'île du premier matin
	DirAccess.make_dir_recursive_absolute(out)
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var pic := 0
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
		# avec voile=1 : photographie aussi l'écran de chargement
		if "voile=1" in OS.get_cmdline_user_args() and main.voile._progress > 0.3 + pic * 0.12 and pic < 6:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/voile_%d.png" % [out, pic])
			pic += 1
	main.layer.visible = false
	main.mode = Main.Mode.CINEMATIQUE
	main.player.visible = true
	main.cam.clear_shot(true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("temps="):
			Saison.force_meteo = a.trim_prefix("temps=")
	if "vitrine=1" in OS.get_cmdline_user_args():
		# l'île modèle, pour les images de présentation ; saison=hiver choisit la saison
		Vitrine.prepare()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("saison="):
				Saison.force = a.trim_prefix("saison=")
		await main._enter_play(true)
		main.hud.set_visible_hud(false)
		main.voile.visible = false
	if "ville=1" in OS.get_cmdline_user_args():
		Jeu.state = Jeu.new_state()
		Jeu.state.started = true
		Jeu.state.name = "Mika"
		Jeu.state.look = Avatar.default_look()
		Clock.hour = 10.0
		Citadins.refresh()
		Jeu.visite = Ville.world_of()
		Jeu.visite["meteo"] = "soleil"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("saison="):
				Jeu.visite["saison"] = a.trim_prefix("saison=")
		Clock.town = true
		var t0 := Time.get_ticks_msec()
		await main.city._show(true)
		print("VILLE construite en %d ms, %d appels" % [Time.get_ticks_msec() - t0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		main.hud.set_visible_hud(false)
		main.voile.visible = false
	if "ciel=1" in OS.get_cmdline_user_args():
		# le Monde des Nuages ; eveil=1 : tous les soleils debout
		Jeu.state = Jeu.new_state()
		Jeu.state.started = true
		Jeu.state.name = "Mika"
		Jeu.state.look = Avatar.default_look()
		Jeu.state.nuages.visites = 1
		if "eveil=1" in OS.get_cmdline_user_args():
			for k: String in Nuages.SOLEILS:
				Jeu.state.stats["reveil_" + k] = 1
			Jeu.state.stats["grand_soleil"] = 1
		Clock.hour = 10.0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("h="):
				Clock.hour = float(a.trim_prefix("h="))
		Jeu.visite = main.travel.world_of(Nuages.ID)
		Citadins.refresh()
		var t0 := Time.get_ticks_msec()
		await main.travel.show_island(Nuages.ID)
		print("CIEL construit en %d ms" % (Time.get_ticks_msec() - t0))
		main.hud.set_visible_hud(false)
		main.voile.visible = false
		main.mode = Main.Mode.CINEMATIQUE
	main.meteo.refresh()
	for b: Array in more:
		Jeu.monde.batiments[b[0]] = {"b": b[0], "x": b[1], "z": b[2], "r": b[3], "v": int(b[4]), "j": 0}
		main.batiments.put(b[0])
		main.world.refresh_grass(Vector2(b[1], b[2]), 6.0)
	for p: Array in folks:
		var r := HabitantRig.new()
		main.world.add_child(r)
		r.build(Db.habitants[p[0]])
		r.dress(Saison.of())
		r.position = main.world.ground_pos(p[1], p[2])
		r.rotation_degrees.y = p[3]
		r.set_expression("content")
		r.play_loop("idle", 0.0)
	for i in views.size():
		if views[i] is String:             # « chez_caramel » : l'intérieur, avec son habitant
			Clock.hour = 12.8
			var w := Habitants.keeper(views[i])
			if w != "":
				Jeu.state.habitants[w] = {"etat": "installe", "jour": 1}
				Jeu.set_flag("rencontre_" + w)
				if not main.folk.all.has(w):
					main.folk._spawn(w)
				if w != "aubin":
					main.folk.all[w].home = Db.habitants[w].lieu
			if main.folk.all.has(w) and w != "aubin":
				main.folk.all[w].place_for_hour()
				main.folk.all[w]._vanish()
			main._enter_room_now(views[i])
			for k in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, i])
			main._leave_room_now()
			continue
		var v: Array = views[i]
		if v[0] is String:
			Clock.hour = 12.8
			main._enter_room_now(v[0])
			main.player.teleport(Vector2(Interieur.ORIGIN.x + float(v[1]), Interieur.ORIGIN.z + float(v[2])), Vector2(0, 1))
			main.cam.yaw = v[3]
			main.cam.pitch = v[4]
			main.cam.snap()
			for k in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, i])
			main._leave_room_now()
			continue
		if v.size() >= 8:
			Clock.hour = v[6]
			main.day.apply(v[6])
			main.player.visible = false
			main.player.teleport(Vector2(v[3], v[5]))
			main.cam.set_shot(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), v[7])
			for k in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, i])
			main.cam.clear_shot(true)
			main.player.visible = true
			continue
		Clock.hour = v[5]
		main.day.apply(v[5])
		if Jeu.in_town():
			main.board._look_t = 0.0
			main.player.teleport(Vector2(v[0], v[1]))
			main.board.tick(0.1)             # le grand panneau dit l'heure de la photo
		main.player.teleport(Vector2(v[0], v[1]), Vector2(sin(v[2]), cos(v[2])))
		for a in OS.get_cmdline_user_args():
			if a.begins_with("patience="):
				# on laisse vivre les habitants tant de secondes avant la photo, sans dessiner (à lancer avec --fixed-fps 20)
				get_viewport().disable_3d = true
				main.mode = Main.Mode.JEU
				var left := float(a.trim_prefix("patience="))
				while left > 0.0:
					await get_tree().process_frame
					left -= get_process_delta_time()
				get_viewport().disable_3d = false
		main.cam.yaw = v[2]
		main.cam.pitch = v[3]
		main.cam.dist = v[4]
		main.cam.snap()
		for k in 26:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, i])
		print("VUE %d : %d appels, %d k triangles" % [i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()
