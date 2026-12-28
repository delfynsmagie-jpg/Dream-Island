extends Node
## Le passage caché du Monde des Nuages : hauteurs le long des marches, et accès à pied, de nuit.


func _ready() -> void:
	Settings.values.quality = 0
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
	Jeu.state.nuages.visites = 1
	Clock.fixed = 22.0
	Clock.hour = 22.0
	Jeu.visite = main.travel.world_of(Nuages.ID)
	Citadins.refresh()
	await main.travel.show_island(Nuages.ID)
	main.mode = Main.Mode.JEU
	for k in 30:
		await get_tree().process_frame
	var d: CielDecor = main.clouds.decor
	print("PASSAGE sol ouvert : ", not d.hidden_floor.on.is_empty(), "  ", {"c": d.hidden_floor.c, "hw": d.hidden_floor.hw, "yaw": d.hidden_floor.yaw})
	var p: Dictionary = d.L.ponts.filter(func(x: Dictionary) -> bool: return x.id == "cache")[0]
	print("PASSAGE pont ", p)
	var a := Vector2(p.a[0], p.a[1])
	var b := Vector2(p.b[0], p.b[1])
	for k in range(-6, 47):
		var q := a.lerp(b, k / 40.0)
		print("PASSAGE %5.2f  (%.2f, %.2f) sol %.2f plancher %.2f hauteur %.2f ok %s bloque %s zone %d" % [k / 40.0, q.x, q.y, main.data.height(q.x, q.y), main.walk.floor_at(q.x, q.y), main.walk.height(q.x, q.y), main.walk.ground_ok(q.x, q.y), main.walk.blocked(q, 0.2), main.data.zone(q.x, q.y)])
	var nid: Array = d.L.lieux.nid
	var goal := Vector2(nid[0], nid[1])
	for s: Vector2 in [Vector2(-38, -4), a, a.lerp(b, 0.25), a.lerp(b, 0.5), a.lerp(b, 0.75), b]:
		print("PASSAGE relie ", s, " : ", main.walk.connected(s, goal), " depuis le quai : ", main.walk.connected(Vector2(0, 43), s))
	var from := Vector2(main.walk.nearest_free(Vector2(-38.0, -4.0)))
	main._start_controls()
	main.player.teleport(from, Vector2(0, -1))
	var to := goal + Vector2(0.4, 1.4)
	print("PASSAGE va de ", from, " a ", to, " : ", main.player.go_to(to), " chemin ", main.player.path)
	for k in 60 * 20:
		await get_tree().process_frame
		if k % 30 == 0:
			print("PASSAGE t=%d s en %s, reste %d points, %s, mode %d occupe %s" % [k / 20, main.player.pos2(), main.player.path.size() - main.player._path_i, "%.2f h %.2f sol %.2f planch %.2f stuck %.2f" % [main.player.speed, main.walk.height(main.player.pos2().x, main.player.pos2().y), main.data.height(main.player.pos2().x, main.player.pos2().y), main.walk.floor_at(main.player.pos2().x, main.player.pos2().y), main.player._stuck], main.mode, main._busy])
		if main.player.path.is_empty():
			break
	print("PASSAGE arrive en ", main.player.pos2(), " a %.1f m" % main.player.pos2().distance_to(goal))
	print("PASSAGE retour : ", main.player.go_to(from))
	for k in 60 * 20:
		await get_tree().process_frame
		if main.player.path.is_empty():
			break
	print("PASSAGE revenu a %.1f m du depart" % main.player.pos2().distance_to(from))
	# à la manette, sans viser juste : dix départs différents, tout droit vers l'îlot
	var good := 0
	for n in 10:
		var st := a + Vector2(-1.1 + n * 0.25, 1.6)
		main.player.teleport(Vector2(main.walk.nearest_free(st)), Vector2(0, -1))
		for k in 60 * 12:
			await get_tree().process_frame
			var d2 := (b - main.player.pos2())
			main.hud.stick = Vector2.ZERO
			main.player.stop_path()
			main.player._vel = Vector2.ZERO
			var q := main.walk.slide(main.player.pos2(), d2.normalized() * 3.7 * 0.05, Player.RADIUS)
			main.player.teleport(q, d2)
			if d2.length() < 0.5:
				good += 1
				break
	print("PASSAGE a la manette : %d sur 10" % good)
	get_tree().quit()
