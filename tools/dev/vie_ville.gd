extends Node
## Regarde vivre la grande ville en accéléré : qui est où, à quelle heure, combien coûtent les chemins, et si quelqu'un se coince.
## godot --headless --path . res://tools/dev/vie_ville.tscn -- minutes=24 vitesse=8

var main: Main


func _ready() -> void:
	var opt := {"minutes": 24.0, "vitesse": 8.0, "de": 6.0}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = float(a.get_slice("=", 1))
	await open_town(opt)
	await watch(opt)
	get_tree().quit()


func open_town(opt: Dictionary) -> void:
	Jeu.slot = "_essai"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode == Main.Mode.CHARGEMENT:
		await get_tree().process_frame
	for i in 6:
		await get_tree().process_frame
	for c in main.layer.get_children():
		if c is Titre:
			c.queue_free()
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Mika"
	Jeu.state.look = Avatar.default_look()
	Clock.fixed = opt.de
	Citadins.refresh()
	Jeu.visite = Ville.world_of()
	Jeu.visite["meteo"] = "soleil"
	Clock.enter_town()
	await main.city._show(true)
	main.voile.visible = false
	main.mode = Main.Mode.JEU
	main.player.teleport(Vector2(0, 20))


func watch(opt: Dictionary) -> void:
	var hours: float = opt.minutes
	var speed: float = opt.vitesse
	Engine.time_scale = speed
	Engine.max_fps = 0
	var what := {}
	var stuck := {}
	var last := {}
	var paths := []
	var t := 0.0
	var next := 0.0
	var worst := 0.0
	var frames := 0
	var began := Time.get_ticks_msec()
	while t < hours:
		await get_tree().process_frame
		var d := get_process_delta_time() / 60.0
		t += d
		frames += 1
		Clock.fixed = fposmod(opt.de + t, 24.0)
		if t >= next:
			next += 1.0
			var out := 0
			var inn := 0
			var party := 0
			for w: String in main.folk.all:
				var v := main.folk.all[w] as Voisin
				if v == null:
					continue
				if v.away:
					inn += 1
				else:
					out += 1
					if v.pos2().distance_to(Vector2(0, -12)) < 10.0:
						party += 1
					what[v.mind.now] = int(what.get(v.mind.now, 0)) + 1
					if main.walk.blocked(v.pos2(), 0.12) and not v._is_seated():
						stuck[w] = stuck.get(w, []) + ["%.1f h en %s (%s)" % [Clock.hour, v.pos2().snapped(Vector2(0.1, 0.1)), v.mind.now]]
					last[w] = v.pos2()
			print("%05.2f h : %2d dehors, %2d dedans, %2d à la fête" % [Clock.hour, out, inn, party])
	var secs := (Time.get_ticks_msec() - began) / 1000.0
	print("OCCUPATIONS ", what)
	print("COINCES ", stuck)
	print("IMAGES %d en %.0f s : %.1f ms par image (vitesse x%d)" % [frames, secs, secs * 1000.0 / frames, speed])
	# coût d'un chemin d'un bout à l'autre
	var hubs: Array = Citadins.HUBS
	var sum := 0.0
	var n := 0
	var none := 0
	for i in hubs.size():
		for j in range(i + 1, hubs.size(), 3):
			var t0 := Time.get_ticks_usec()
			var p := Citadins.trip(main.walk, Vector2(main.walk.nearest_free(hubs[i] + Vector2(3, 2))), Vector2(main.walk.nearest_free(hubs[j] + Vector2(-2, 3))))
			var dt := (Time.get_ticks_usec() - t0) / 1000.0
			sum += dt
			worst = maxf(worst, dt)
			n += 1
			if p.is_empty():
				none += 1
				print("sans chemin : ", hubs[i], " -> ", hubs[j])
	print("CHEMINS %d, moyenne %.1f ms, pire %.1f ms, impossibles %d" % [n, sum / n, worst, none])
