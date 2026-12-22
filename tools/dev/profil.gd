extends Node
## Mesure ce que coûte chaque famille d'objets (appels de dessin et triangles) dans quelques vues types.
## godot --path . --rendering-driver opengl3 res://tools/dev/profil.tscn -- qualite=1

var main: Main


func _ready() -> void:
	var q := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("qualite="):
			q = int(a.trim_prefix("qualite="))
	Settings.values.quality = q
	Settings.values.quality_auto = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	main.layer.visible = false
	main.mode = Main.Mode.CINEMATIQUE
	main.player.visible = true
	main.cam.clear_shot(true)
	print("QUALITE ", q)
	for v in [["prairie", Vector2(-13, 9), 0.9, 10.0], ["maison", Vector2(-9, 2), 0.6, 10.0], ["riviere", Vector2(5, 4), 0.2, 10.0], ["camp nuit", Vector2(20, 6), 0.4, 21.5]]:
		main.player.teleport(v[1])
		main.cam.yaw = v[2]
		main.cam.pitch = 0.42
		main.cam.dist = 7.6
		main.day.apply(v[3])
		main.cam.snap()
		var base := await _measure()
		print("VUE %s : %d appels, %d k triangles" % [v[0], base.x, base.y / 1000])
		var fam := {"sol": [main.world.get_node("Sol")], "eau": [main.world.get_node("Mer"), main.world.get_node("EauDouce")], "nature": [main.nature], "objets poses": [main.outside], "batiments": [main.batiments], "herbe": _grass(), "lieux": [main.places], "ramassage": [main.pickups], "aubin": [main.aubin], "joueur": [main.player], "effets": [main.fx]}
		for f in fam:
			var was := []
			for n in fam[f]:
				was.append(n.visible)
				n.visible = false
			var m := await _measure()
			for i in fam[f].size():
				fam[f][i].visible = was[i]
			print("   %-22s %4d appels %5.0f k" % [f, base.x - m.x, (base.y - m.y) / 1000.0])
		main.day.sun.shadow_enabled = false
		var ns := await _measure()
		main.day.sun.shadow_enabled = true
		print("   %-22s %4d appels %5.0f k" % ["(ombres)", base.x - ns.x, (base.y - ns.y) / 1000.0])
	get_tree().quit()


func _measure() -> Vector2i:
	for i in 3:
		await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _grass() -> Array:
	var l := []
	for k in main.world._grass:
		l.append_array(main.world._grass[k])
	return l
