extends "res://tests/singe.gd"
## Mesure ce que coûte chaque temps qu'il fait, au même endroit : images par seconde, calcul, dessin.
## xvfb-run godot --path . --rendering-driver opengl3 res://tests/fluide.tscn -- [qualite=0] [duree=3] [ville]
## avec « ville » : la grande ville à différentes heures, la fête comprise


func _ready() -> void:
	alone = true
	var secs := 3.0
	var ql := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("duree="):
			secs = float(a.trim_prefix("duree="))
		elif a.begins_with("qualite="):
			ql = int(a.trim_prefix("qualite="))
	_t0 = Time.get_ticks_msec()
	Settings.values.quality = ql
	Settings.values.quality_auto = false
	Settings.values.fps = 0
	Engine.max_fps = 9999 if DisplayServer.get_name() == "headless" else 0      # sans écran, 0 veut dire 144
	Jeu.slot = "_fluide"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	await e_vitrine()
	var t := Time.get_ticks_msec()
	while not playing() and Time.get_ticks_msec() - t < 60000:
		await get_tree().process_frame
	Clock.running = false
	Clock.hour = 14.0
	await pause(2.0)
	Engine.max_fps = 9999 if DisplayServer.get_name() == "headless" else 0
	OS.low_processor_usage_mode = false
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var spots := {"place": Vector2(-10.0, 4.0), "riviere": Vector2(3.0, 6.0)}
	if OS.get_cmdline_user_args().has("ville"):
		spots.clear()
		await _town(vp, secs)
	for s: String in spots:
		main.player.teleport(spots[s], Vector2(0.3, 1))
		main.cam.dist = CameraRig.WALK
		main.cam.snap()
		for w: String in ["soleil", "nuages", "pluie", "orage", "neige", "vent", "brouillard", "soleil"]:
			main.meteo.now = w
			main.meteo._precipitation()
			main.meteo._ease(1.0)
			var worst := 0
			var n := 0
			var cpu := 0.0
			var draw := 0.0
			var last := Time.get_ticks_usec()
			var t1 := last
			while Time.get_ticks_usec() - t1 < secs * 1000000.0:
				await get_tree().process_frame
				main.meteo.now = w
				var now := Time.get_ticks_usec()
				worst = maxi(worst, now - last)
				last = now
				n += 1
				cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
				draw += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			print("[fluide] %-8s %-11s %5.1f i/s   pire image %4d ms   calcul %5.1f ms   dessin %5.1f ms   %d appels   %d objets   %dk triangles" % [s, w, n / ((last - t1) / 1000000.0), worst / 1000, cpu / n, draw / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	if OS.get_cmdline_user_args().has("detail"):
		await _detail()
	print("[fluide] FINI")
	get_tree().quit()


func _cpu() -> float:
	## Temps de calcul déjà utilisé par le jeu, en millisecondes (Linux et Android).
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return Time.get_ticks_usec() / 1000.0
	var l := f.get_line().get_slice(") ", 1).split(" ")
	return (float(l[11]) + float(l[12])) * 10.0


func _frame_cost(secs: float) -> float:
	var n := 0
	var c := _cpu()
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < secs * 1000000.0:
		await get_tree().process_frame
		n += 1
	return (_cpu() - c) / n


func _detail() -> void:
	## Qui coûte quoi : on arrête chaque morceau du jeu à tour de rôle et l'on regarde le temps gagné.
	main.player.teleport(Vector2(-10.0, 4.0), Vector2(0.3, 1))
	await pause(0.5)
	var groups := {}
	var todo: Array = [main]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n.is_processing() or n is AnimationPlayer:
			var k: String = (n.get_script() as Script).resource_path.get_file() if n.get_script() else n.get_class()
			groups.get_or_add(k, []).append(n)
	var base := await _frame_cost(4.0)
	print("[fluide] detail : %.2f ms par image" % base)
	for k: String in groups:
		var l: Array = groups[k].filter(func(n: Node) -> bool: return is_instance_valid(n))
		for n: Node in l:
			if n is AnimationPlayer:
				n.active = false
			else:
				n.set_process(false)
		var c := await _frame_cost(2.5)
		for n in l:
			if not is_instance_valid(n):
				continue
			if n is AnimationPlayer:
				n.active = true
			else:
				n.set_process(true)
		if base - c > 0.08:
			print("[fluide]   %-22s x%-3d %5.2f ms" % [k, l.size(), base - c])


func _town(vp: RID, secs: float) -> void:
	for x: Array in [["place", 14.0, Vector2(0, 17)], ["quai", 11.0, Vector2(4, 40)], ["rue", 17.0, Vector2(-20, 15.4)], ["fete", 21.0, Vector2(0, -6)], ["bouquet", 22.3, Vector2(0, -6)]]:
		await _to_town(x[1])
		main.player.teleport(x[2], Vector2(0, -1))
		main.cam.yaw = 0.0
		main.cam.dist = CameraRig.WALK
		main.cam.snap()
		await pause(20.0 if x[0] in ["fete", "bouquet"] else 4.0)
		var worst := 0
		var n := 0
		var cpu := 0.0
		var draw := 0.0
		var last := Time.get_ticks_usec()
		var t1 := last
		while Time.get_ticks_usec() - t1 < secs * 1000000.0:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
			n += 1
			cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			draw += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		print("[fluide] ville %-8s %4.1f h %6.1f i/s   pire image %4d ms   calcul %5.1f ms   dessin %5.1f ms   %d appels   %d objets   %dk triangles" % [x[0], x[1], n / ((last - t1) / 1000000.0), worst / 1000, cpu / n, draw / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
