extends Node
## Place le joueur et la caméra dans la vraie partie, puis photographie (contrôle visuel rapide).
## godot --path . res://tools/dev/regard.tscn -- dossier=/tmp/regard vues='[[x,z,yaw,pitch,dist,heure],…]' qualite=1
## Une vue de huit nombres place la caméra librement : [x, y, z, vers x, y, z, heure, angle].

func _ready() -> void:
	var out := "/tmp/regard"
	var views: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dossier="):
			out = a.trim_prefix("dossier=")
		elif a.begins_with("vues="):
			views = JSON.parse_string(a.trim_prefix("vues="))
		elif a.begins_with("qualite="):
			Settings.values.quality = int(a.trim_prefix("qualite="))
	Settings.values.quality_auto = false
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
	for i in views.size():
		var v: Array = views[i]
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
		main.player.teleport(Vector2(v[0], v[1]), Vector2(sin(v[2]), cos(v[2])))
		main.cam.yaw = v[2]
		main.cam.pitch = v[3]
		main.cam.dist = v[4]
		main.cam.snap()
		for k in 26:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, i])
	get_tree().quit()
