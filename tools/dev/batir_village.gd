extends Node
## Place les magasins sur l'île neuve en respectant les vraies règles de pose, relie chaque porte au chemin le plus proche,
## et enregistre le tout dans data/village.json. À relancer après tools/art/island.py ou si un bâtiment change de taille.
## godot --headless --path . res://tools/dev/batir_village.tscn

const CROSS := [Vector2(-9.0, 2.6), Vector2(17.4, 3.2), Vector2(-9.4, 14.0), Vector2(-9.2, 24.0), Vector2(-17.6, -28.6), Vector2(-27.0, -10.0), Vector2(44.0, 6.0), Vector2(-44.0, 8.0), Vector2(30.0, 5.3), Vector2(-28.0, 5.0)]

var W := {}
var wm: WalkMap
var D: IslandData
var po: Poses
var ba: Batiments
var na: Nature
var te: Terrain


func _ready() -> void:
	Jeu.state = Jeu.new_state()
	Jeu.state.eclats = Jeu.threshold(30)
	Clock.day = 40
	Jeu.state.world = Monde.nouveau(1, true)
	var before := {}
	for l: String in ["arbres", "buissons", "rochers", "fleurs", "poses"]:
		before[l] = Jeu.monde[l].keys()
	_mount()
	for b: String in Village.PLACES:
		_build([b] + Village.PLACES[b] + [0])
	wm.build_grid()
	_roads()
	_clear_paths()
	wm.build_grid()
	var out := {"batiments": {}, "partis": {}, "chemins": Jeu.monde.chemins}
	for b: String in Village.PLACES:
		if not Jeu.monde.batiments.has(b):
			continue
		var o: Dictionary = Jeu.monde.batiments[b]
		out.batiments[b] = [o.x, o.z, o.r]
		if not wm.connected(ba.threshold("maison"), ba.threshold(b)):
			print("INACCESSIBLE ", b)
	for l: String in before:
		out.partis[l] = before[l].filter(func(id: String) -> bool: return not Jeu.monde[l].has(id))
	var f := FileAccess.open("res://data/village.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("VILLAGE batiments=%d chemins=%d partis=%s" % [out.batiments.size(), out.chemins.size(), out.partis.keys().map(func(l: String) -> String: return "%s %d" % [l, out.partis[l].size()])])
	get_tree().quit()


func _mount() -> void:
	var root := Node3D.new()
	add_child(root)
	var day := DayCycle.new()
	root.add_child(day)
	var w := IslandWorld.new()
	root.add_child(w)
	w.build(IslandData.load_default(), day)
	D = w.data
	wm = WalkMap.new()
	wm.setup(w.data)
	var it := Interactions.new()
	var li := Lumieres.new()
	w.add_child(li)
	te = Terrain.new()
	w.add_child(te)
	te.setup(w, wm, li)
	var pl := Places.new()
	w.add_child(pl)
	pl.build(w, wm, it, li)
	na = Nature.new()
	w.add_child(na)
	na.build(w, wm, it)
	ba = Batiments.new()
	w.add_child(ba)
	ba.setup(w, wm, it, li)
	po = Poses.new()
	w.add_child(po)
	po.setup(wm, it, li)
	te.load_world()
	na.load_world()
	ba.load_world()
	po.load_store(Jeu.monde.poses)
	po.reserved = ba.reserved() + pl.keep_clear()
	W = {"places": pl}


func _reserve() -> void:
	po.reserved = ba.reserved() + W.places.keep_clear()


func _build(p: Array) -> void:
	var b: String = p[0]
	for ring in 30:
		for k in (1 if ring == 0 else 16):
			for turn in [0.0, 22.5, -22.5]:
				var c := Vector2(p[1], p[2]) + Vector2.from_angle(k * TAU / 16.0) * ring * 0.4
				if Village.on_path(D, b, c, float(p[3]) + turn):
					continue
				var gone := _clear_for(b, c, float(p[3]) + turn)
				if gone.size() <= 9 and ba.check(b, c.x, c.y, float(p[3]) + turn) == "":
					Jeu.monde.batiments[b] = {"b": b, "x": snappedf(c.x, 0.01), "z": snappedf(c.y, 0.01), "r": fposmod(float(p[3]) + turn, 360.0), "v": 0, "j": 0}
					ba.put(b)
					_reserve()
					print("%s posé à %.1f m, %d éléments retirés" % [b, c.distance_to(Vector2(p[1], p[2])), gone.size()])
					return
				_undo(gone)
	print("ECHEC ", b)


func _clear_for(b: String, c: Vector2, r: float) -> Array:
	## Retire la végétation et le mobilier sous le bâtiment et devant sa porte.
	var gone := []
	var hf := Batiments.half_of(b) + Vector2(0.55, 0.55)
	var yaw := deg_to_rad(r)
	var s := Batiments.threshold_of(b)
	var d := Batiments.local2(c, yaw, s.x, s.y)
	for l in [["arbres", "arbre", 0.8], ["buissons", "buisson", 0.55], ["rochers", "rocher", 0.55], ["fleurs", "fleur", 0.1]]:
		for id in Jeu.monde[l[0]].keys():
			var o: Dictionary = Jeu.monde[l[0]][id]
			var q := (Vector2(o.x, o.z) - c).rotated(yaw)
			if absf(q.x) < hf.x + l[2] and absf(q.y) < hf.y + l[2] or Vector2(o.x, o.z).distance_to(d) < 1.3 + l[2]:
				gone.append([l[0], l[1], id, o])
				na.take_away(l[1], id)
				Jeu.monde[l[0]].erase(id)
	for id in po.store.keys():
		var o: Dictionary = po.store[id]
		var q := (Vector2(o.x, o.z) - c).rotated(yaw)
		if absf(q.x) < hf.x + 0.5 and absf(q.y) < hf.y + 0.5 or Vector2(o.x, o.z).distance_to(d) < 1.5:
			gone.append(["poses", "", id, o])
			po.take_away(id)
			po.store.erase(id)
	return gone


func _undo(gone: Array) -> void:
	for g in gone:
		if g[0] == "poses":
			po.store[g[2]] = g[3]
			po.put(g[2])
		else:
			Jeu.monde[g[0]][g[2]] = g[3]
			na.put(g[1], g[2])


# --- chemins --------------------------------------------------------------------------------------------

func _roads() -> void:
	## De chaque porte au chemin le plus proche.
	for b: String in Village.PLACES:
		if not Jeu.monde.batiments.has(b):
			continue
		var at := ba.threshold(b)
		var best := PackedVector2Array()
		var bl := 1e9
		for g: Vector2 in CROSS:
			var path := wm.find_path(at, g)
			if path.is_empty():
				continue
			var l := at.distance_to(path[0])
			for i in path.size() - 1:
				l += path[i].distance_to(path[i + 1])
			if l < bl:
				bl = l
				best = path
		_paint(at, best, 1 if b in ["mairie", "boutique", "cafe", "musee"] else (4 if b == "gare" else 0))


func _paint(from: Vector2, path: PackedVector2Array, style: int) -> void:
	var cur := from
	te.paint(cur, style, 1.05)
	for q in path:
		var n := maxi(1, ceili(cur.distance_to(q) / 0.35))
		for k in range(1, n + 1):
			var p := cur.lerp(q, float(k) / n)
			if D.zone(p.x, p.y) == IslandData.Zone.CHEMIN and int(te.style_at(p)) < 0:
				return
			_sweep(p, 0.95)
			te.paint(p, style, 0.85)
		cur = q


func _clear_paths() -> void:
	## Rien ne pousse ni ne dépasse sur un chemin : même règle que tests/controle.gd.
	for l: Array in [["arbres", "arbre"], ["buissons", "buisson"], ["rochers", "rocher"], ["fleurs", "fleur"]]:
		for id: String in Jeu.monde[l[0]].keys():
			var t: Dictionary = Jeu.monde[l[0]][id]
			var r := maxf(0.12, Nature.radius_of(l[1], t)) * 0.8
			if [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)].any(func(q: Vector2) -> bool: return D.height(t.x, t.z) > 0.1 and D.zone(t.x + q.x, t.z + q.y) == IslandData.Zone.CHEMIN):
				na.take_away(l[1], id)
				Jeu.monde[l[0]].erase(id)


func _sweep(p: Vector2, r: float) -> void:
	## Dégage les fleurs et l'herbe haute sur le tracé.
	for id in Jeu.monde.fleurs.keys():
		if Vector2(Jeu.monde.fleurs[id].x, Jeu.monde.fleurs[id].z).distance_to(p) < r:
			na.take_away("fleur", id)
			Jeu.monde.fleurs.erase(id)
