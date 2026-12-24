extends "res://tools/dev/vie_ville.gd"
## Calcule une fois pour toutes les trajets d'un carrefour à l'autre de Belle-Étoile. À relancer si le plan de la ville change.
## godot --headless --path . res://tools/dev/trajets_ville.tscn


func _ready() -> void:
	await open_town({"de": 10.0})
	var hubs: Array = Citadins.HUBS
	var out := []
	var far := 0.0
	for i in hubs.size():
		for j in range(i + 1, hubs.size()):
			var a := Vector2(main.walk.nearest_free(hubs[i]))
			var b := Vector2(main.walk.nearest_free(hubs[j]))
			var p := main.walk.find_path(a, b)
			if p.is_empty():
				printerr("SANS CHEMIN ", hubs[i], " -> ", hubs[j])
				continue
			var l := [i, j, a.x, a.y]
			var long := a.distance_to(p[0])
			for k in p.size():
				l.append(snappedf(p[k].x, 0.01))
				l.append(snappedf(p[k].y, 0.01))
				if k > 0:
					long += p[k].distance_to(p[k - 1])
			far = maxf(far, long / maxf(a.distance_to(b), 1.0))
			out.append(l)
	var f := FileAccess.open("res://data/iles/ville_trajets.json", FileAccess.WRITE)
	f.store_string("[\n" + ",\n".join(out.map(func(l: Array) -> String: return JSON.stringify(l))) + "\n]\n")
	f.close()
	print("TRAJETS %d écrits, détour au pire x%.2f" % [out.size(), far])
	_hides()
	get_tree().quit()


func _hides() -> void:
	## Cachettes : hors des rues, accessibles à pied, avec un arbre ou un mur tout près, et bien réparties dans la ville.
	var r := RandomNumberGenerator.new()
	r.seed = 2612
	var w := main.walk
	var d := main.world.data
	var good: Array[Vector2] = []
	for t in 26000:
		var p := Vector2(r.randf_range(-64.0, 64.0), r.randf_range(-62.0, 46.0))
		if d.street(p.x, p.y) >= 0 or not d.is_ground(p.x, p.y) or d.height(p.x, p.y) < 0.25 or w.blocked(p, 0.45) or not w.connected(Vector2(0, 20), p):
			continue
		var near := 0
		for k in 12:
			if w.blocked(p + Vector2.from_angle(k * TAU / 12.0) * 1.25, 0.1):
				near += 1
		if near >= 3:
			good.append(p)
	var picked: Array[Vector2] = [good[0]]
	while picked.size() < 44:
		var best := good[0]
		var far := 0.0
		for p in good:
			var m := INF
			for q in picked:
				m = minf(m, p.distance_to(q))
			if m > far:
				far = m
				best = p
		picked.append(best)
	var f := FileAccess.open("res://data/iles/ville_cachettes.json", FileAccess.WRITE)
	f.store_string("[" + ", ".join(picked.map(func(p: Vector2) -> String: return "[%.2f, %.2f]" % [p.x, p.y])) + "]\n")
	f.close()
	print("CACHETTES %d parmi %d" % [picked.size(), good.size()])
