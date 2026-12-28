extends Node
## Joue la dernière fête et la photographie toutes les « pas » secondes.
## godot --path . --fixed-fps 12 res://tools/dev/finale.tscn -- dossier=/tmp/finale pas=3 x=-6 z=14


func _ready() -> void:
	var o := {"dossier": "/tmp/finale", "pas": "3", "x": "-6", "z": "14", "qualite": "2", "fin": "200", "villageois": "3"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Settings.values.quality = int(o.qualite)
	Settings.values.quality_auto = false
	DirAccess.make_dir_recursive_absolute(o.dossier)
	Themes.force = "aucun"
	Jeu.erase()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Mika"
	Jeu.state.look = Avatar.default_look()
	Jeu.state.quests["pierre"] = "finie"
	Jeu.state.eclats = Jeu.threshold(20)
	Jeu.state.flags["tutoriel"] = true
	for w: String in Db.habitants:
		Jeu.state.flags["rencontre_" + w] = true
	for k: String in Nuages.SOLEILS + ["grand_soleil"]:
		Jeu.state.stats[k if k == "grand_soleil" else "reveil_" + k] = 1
	Jeu.state.stats.merge({"invitations": 1, "poissons": 84, "insectes": 61, "recoltes": 210, "gifts": 35, "talks": 340, "danses": 12, "steps": 48210.0, "fabriques": 57}, true)
	for d: String in Db.items.keys().filter(func(i: String) -> bool: return Db.items[i].type == "plat").slice(0, 5):
		Jeu.state.stats["table_" + d] = 1
	Jeu.state.day = 41
	Jeu.state.hour = 21.0
	Jeu.state.pos = [-7.6, -0.4]
	main.panel.queue_free()
	main.panel = null
	main.mode = Main.Mode.CINEMATIQUE
	await main._enter_play(true)
	await main._frames(3)
	main._start_controls()
	var n := 0
	for w: String in Residents.ids():
		if n < int(o.villageois):
			Jeu.state.habitants[w] = {"etat": "installe", "jour": 2}
			n += 1
	var id := main.outside.add({"i": "arbre_lumiere", "x": float(o.x), "z": float(o.z), "r": 0.0, "v": 0})
	await main._frames(5)
	print("ARBRE ", id, " invites ", Finale.guests())
	var t0 := Time.get_ticks_msec()
	main.finale.start(id)
	var t := 0.0
	var next := 2.0
	var pic := 0
	while main.finale.playing and t < float(o.fin):
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next:
			next += float(o.pas)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [o.dossier, pic])
			print("IMAGE %d a %.1f s : %d appels, %d k triangles" % [pic, t, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			pic += 1
	print("FIN a %.1f s de jeu, %d ms ; joue=%s, vehicules=%s" % [t, Time.get_ticks_msec() - t0, main.finale.playing, Vehicules.owned()])
	for k in 60:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [o.dossier, pic])
	get_tree().quit()
