extends Node
## Essai brutal : pendant que les chemins se calculent sur un autre cœur, on demande des trajets, on pose et on retire des
## obstacles sans arrêt. Rien ne doit planter, et la carte finale doit être celle d'un calcul ordinaire.
## godot --headless --path . res://tools/dev/deux_fils.tscn -- [tours]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 12
	Jeu.erase()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	var w := main.walk
	var rng := RandomNumberGenerator.new()
	var asked := 0
	var found := 0
	var wrong := 0
	for k in n:
		var over := [false]
		var go := func() -> void:
			await w.build_aside()
			over[0] = true
		go.call()
		var shapes := []
		while not over[0]:
			for q in 40:
				var p := Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30))
				asked += 1
				found += int(not w.find_path(main.aubin.pos2(), p).is_empty())
				w.blocked(p, 0.2)
				if q % 8 == 0:
					shapes.append(w.add_circle(p.x, p.y, 0.4))
					w.rebuild_area(p, 1.5)
			await get_tree().process_frame
		var kinds := w._kind.duplicate()
		var links := w._astar.get_point_count()
		w.build_grid()
		wrong += int(kinds != w._kind or links != w._astar.get_point_count())
		for s in shapes:
			w.remove_shape(s)
		print("tour %d : %d demandes, %d chemins, %d obstacles posés pendant le calcul, cartes différentes : %d" % [k, asked, found, shapes.size(), wrong])
	print("DEUX_FILS fini, %d carte(s) fausse(s)" % wrong)
	get_tree().quit()
