extends Node
## Dessine le village d'une île neuve : les rues, les places, les magasins alignés le long des rues, une allée devant chaque
## porte, et le mobilier de rue. Respecte les vraies règles de pose et enregistre le tout dans data/village.json.
## À relancer après tools/art/island.py ou si un bâtiment change de taille.
## godot --headless --path . res://tools/dev/batir_village.tscn

const PIERRE := 1
const ETOILE := 4
## rues : [style, largeur, points…] ; « @n:a:b » reprend les points a à b du sentier n de l'île, qui se retrouve pavé
const RUES := [
	["Grand-Rue, vers l'ouest", PIERRE, 3.0, ["@2:0:3", "@5:0:5"]],
	["Grand-Rue, vers le pont", PIERRE, 3.0, ["@0:0:14", [15.4, 2.6], [16.4, 4.9], [18.4, 6.8], [20.8, 6.9], [23.2, 5.9], [25.4, 5.45], "@3:6:16"]],
	["Avenue du Ponton", PIERRE, 3.0, ["@1:0:13"]],
	["Rue du Marché", PIERRE, 2.6, [[-20.6, 13.6], [-1.0, 13.6]]],
	["Rue de la Plage", PIERRE, 2.6, [[-1.2, 23.6], [-20.6, 23.6], [-22.4, 24.0], [-23.5, 25.2], [-23.6, 26.9]]],
	["Rue du Musée", PIERRE, 2.6, [[18.4, 6.8], [18.4, 14.6], [18.9, 16.6], [20.6, 17.8], [23.0, 18.0], [37.0, 18.0], [39.6, 17.4], [41.6, 15.6], [43.0, 13.0], [43.6, 10.6]]],
	["Allée des nuages", ETOILE, 2.0, [[-21.6, -28.6], [-17.6, -29.0], [-13.6, -30.6], [-10.2, -33.0], [-7.0, -35.0], [-3.6, -35.8], [-0.4, -35.0], [2.4, -32.4], [5.0, -28.9], [8.4, -26.2], [11.4, -25.0], [14.0, -24.7]]],
]
## places : [style, forme]
const PLACES := [[ETOILE, "carre", -14.2, 0.7, -0.6, 5.7], [ETOILE, "rond", 44.0, 6.0, 5.7]]
const LAMPES := 8.5                  ## mètres entre deux réverbères

var W := {}
var world: IslandWorld
var walk: WalkMap
var batiments: Batiments
var terrain: Terrain
var garden := Prairie.new()
var D: IslandData
var po: Poses
var na: Nature
var lignes := []                     ## rues : [nom, largeur, points serrés]


class Prairie:
	func covers(_x: float, _z: float) -> bool:
		return false


func _ready() -> void:
	Jeu.state = Jeu.new_state()
	Jeu.state.eclats = Jeu.threshold(30)
	Clock.tour = 40
	Jeu.state.world = Monde.nouveau(1, true)
	var before := {}
	for l: String in ["arbres", "buissons", "rochers", "fleurs", "poses"]:
		before[l] = Jeu.monde[l].keys()
	_mount()
	_roads()
	for id: String in po.store.keys():         # l'ancien éclairage laisse la place à celui des rues
		if po.store[id].i in ["lampadaire", "banc"] and Vector2(po.store[id].x, po.store[id].z).y > -12.0:
			po.take_away(id)
			po.store.erase(id)
	for b: String in Village.PLACES:
		if b in Village.A_L_EAU:             # sur l'eau, à une place fixe
			_clear_for(b, Vector2(Village.PLACES[b][0], Village.PLACES[b][1]), Village.PLACES[b][2])
			Jeu.monde.batiments[b] = {"b": b, "x": Village.PLACES[b][0], "z": Village.PLACES[b][1], "r": Village.PLACES[b][2], "v": 0, "j": 0}
			batiments.put(b)
			po.reserved = batiments.reserved() + W.places.keep_clear()
			continue
		_build([b] + Village.PLACES[b])
	for l: Array in [["arbres", "arbre"], ["buissons", "buisson"], ["rochers", "rocher"], ["fleurs", "fleur"]]:
		for id: String in Jeu.monde[l[0]].keys():
			var t: Dictionary = Jeu.monde[l[0]][id]
			if Places.ROOM.any(func(q: Rect2) -> bool: return q.grow(0.3).has_point(Vector2(t.x, t.z))) or l[0] != "fleurs" and Village._in_front(Jeu.monde, Vector2(t.x, t.z)):
				na.take_away(l[1], id)
				Jeu.monde[l[0]].erase(id)
	walk.build_grid()
	_clear_paths()
	walk.build_grid()
	Voirie.refresh(self, Jeu.monde)
	_clear_paths()
	walk.build_grid()
	var kept: Array = po.store.keys()
	_furnish()
	walk.build_grid()
	var out := {"batiments": {}, "partis": {}, "mobilier": [], "chemins": Jeu.monde.chemins}
	for b: String in Village.PLACES:
		if not Jeu.monde.batiments.has(b):
			continue
		var o: Dictionary = Jeu.monde.batiments[b]
		out.batiments[b] = [o.x, o.z, o.r]
		if not walk.connected(batiments.threshold("maison"), batiments.threshold(b)):
			print("INACCESSIBLE ", b)
	for id: String in Voirie.lonely(D, Jeu.monde):
		print("SANS CHEMIN ", id)
	for l: String in before:
		out.partis[l] = before[l].filter(func(id: String) -> bool: return not Jeu.monde[l].has(id))
	for id: String in po.store:
		if id not in kept:
			var o: Dictionary = po.store[id]
			out.mobilier.append([o.i, o.x, o.z, o.r, int(o.get("v", 0))])
	var f := FileAccess.open("res://data/village.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("VILLAGE batiments=%d chemins=%d mobilier=%d partis=%s" % [out.batiments.size(), out.chemins.size(), out.mobilier.size(), out.partis.keys().map(func(l: String) -> String: return "%s %d" % [l, out.partis[l].size()])])
	get_tree().quit()


func _mount() -> void:
	var root := Node3D.new()
	add_child(root)
	var day := DayCycle.new()
	root.add_child(day)
	world = IslandWorld.new()
	root.add_child(world)
	world.build(IslandData.load_default(), day)
	D = world.data
	walk = WalkMap.new()
	walk.setup(D)
	var it := Interactions.new()
	var li := Lumieres.new()
	world.add_child(li)
	terrain = Terrain.new()
	world.add_child(terrain)
	terrain.setup(world, walk, li)
	var pl := Places.new()
	world.add_child(pl)
	pl.build(world, walk, it, li)
	na = Nature.new()
	world.add_child(na)
	na.build(world, walk, it)
	batiments = Batiments.new()
	world.add_child(batiments)
	batiments.setup(world, walk, it, li)
	po = Poses.new()
	world.add_child(po)
	po.setup(walk, it, li)
	terrain.load_world()
	na.load_world()
	batiments.load_world()
	po.load_store(Jeu.monde.poses)
	po.reserved = batiments.reserved() + pl.keep_clear()
	W = {"places": pl}


# --- rues ---------------------------------------------------------------------------------------------------------------------

func _roads() -> void:
	for r: Array in RUES:
		var pts := PackedVector2Array()
		for p: Variant in r[3]:
			if p is String:
				var a := (p as String).trim_prefix("@").split(":")
				for k in range(int(a[1]), int(a[2]) + 1):
					var q: Array = D.layout.chemins[int(a[0])][k]
					pts.append(Vector2(q[0], q[1]))
			else:
				pts.append(Vector2(p[0], p[1]))
		var c := Curve2D.new()
		c.bake_interval = 0.2
		for i in pts.size():
			# virages arrondis : la tangente suit les points voisins
			var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
			c.add_point(pts[i], -t if i > 0 else Vector2.ZERO, t if i < pts.size() - 1 else Vector2.ZERO)
		var line := c.get_baked_points()
		lignes.append([r[0], r[2], line])
		for p in line:
			for q in Voirie._around(D, p, float(r[2]) * 0.5):
				_cell(q, r[1])
	for s: Array in PLACES:
		if s[1] == "rond":
			for q in Voirie._around(D, Vector2(s[2], s[3]), s[4]):
				_cell(q, s[0])
		else:
			for q in Voirie._around(D, Vector2(s[2] + s[4], s[3] + s[5]) * 0.5, 12.0):
				var p := Voirie.pos(D, q)
				# coins coupés
				if p.x >= s[2] and p.x <= s[4] and p.y >= s[3] and p.y <= s[5] and minf(p.x - s[2], s[4] - p.x) + minf(p.y - s[3], s[5] - p.y) > 0.9:
					_cell(q, s[0])
	terrain.repaint_all()


func _cell(q: int, style: int) -> void:
	if D.zones[q] in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN, IslandData.Zone.SABLE] and D.heights[q] >= 0.2 and D.water[q] <= IslandData.SEC:
		@warning_ignore("integer_division")
		terrain.set_cell("%d,%d" % [q % D.n, q / D.n], style)


# --- magasins -----------------------------------------------------------------------------------------------------------------

func _build(p: Array) -> void:
	var b: String = p[0]
	for ring in 30:
		for k in (1 if ring == 0 else 16):
			var c := Vector2(p[1], p[2]) + Vector2.from_angle(k * TAU / 16.0) * ring * 0.2
			if Village.on_path(D, b, c, float(p[3])):
				continue
			var gone := _clear_for(b, c, float(p[3]))
			var no := batiments.check(b, c.x, c.y, float(p[3]))
			if ring == 0 and no != "":
				print("   ", b, " : ", no)
			if no == "":
				Jeu.monde.batiments[b] = {"b": b, "x": snappedf(c.x, 0.01), "z": snappedf(c.y, 0.01), "r": fposmod(float(p[3]), 360.0), "v": 0, "j": 0}
				batiments.put(b)
				po.reserved = batiments.reserved() + W.places.keep_clear()
				if ring > 0:
					print("%s décalé de %.1f m, %d éléments retirés" % [b, c.distance_to(Vector2(p[1], p[2])), gone.size()])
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
	for l in [["arbres", "arbre", 1.15], ["buissons", "buisson", 0.55], ["rochers", "rocher", 0.55], ["fleurs", "fleur", 0.1]]:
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


func _clear_paths() -> void:
	## Rien ne pousse ni ne dépasse sur un chemin : même règle que tests/controle.gd.
	for l: Array in [["arbres", "arbre"], ["buissons", "buisson"], ["rochers", "rocher"], ["fleurs", "fleur"]]:
		for id: String in Jeu.monde[l[0]].keys():
			var t: Dictionary = Jeu.monde[l[0]][id]
			var r := maxf(0.12, Nature.radius_of(l[1], t)) * 0.8 + (0.0 if l[1] == "fleur" else 0.15)
			if [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)].any(func(q: Vector2) -> bool: return D.height(t.x, t.z) > 0.1 and D.zone(t.x + q.x, t.z + q.y) == IslandData.Zone.CHEMIN):
				na.take_away(l[1], id)
				Jeu.monde[l[0]].erase(id)


# --- mobilier de rue ------------------------------------------------------------------------------------------------------------

func _put(item: String, p: Vector2, r: float, v := 0, slack := 0.8) -> bool:
	for ring in int(slack / 0.2) + 1:
		for k in (1 if ring == 0 else 10):
			var c := p + Vector2.from_angle(k * TAU / 10.0) * ring * 0.2
			if po.check(item, c.x, c.y, r) != "" or not _off_road(item, c, r):
				continue
			for id: String in Jeu.monde.fleurs.keys():
				if Vector2(Jeu.monde.fleurs[id].x, Jeu.monde.fleurs[id].z).distance_to(c) < 0.6:
					na.take_away("fleur", id)
					Jeu.monde.fleurs.erase(id)
			var id := Monde.poser(Jeu.monde.poses, Jeu.monde, item, c.x, c.y, r, v)
			po.put(id)
			if _squeezes(c):                 # trop près d'un mur : le bâtiment lui-même serait à l'étroit
				po.take_away(id)
				po.store.erase(id)
				continue
			return true
	print("SANS PLACE %s (%.1f, %.1f)" % [item, p.x, p.y])
	return false


func _squeezes(c: Vector2) -> bool:
	for b: String in Jeu.monde.batiments:
		var o: Dictionary = Jeu.monde.batiments[b]
		if b != "maison" and Vector2(o.x, o.z).distance_to(c) < 6.5 and batiments.check(b, o.x, o.z, o.r, b).contains("gêne"):
			return true
	return false


func _off_road(item: String, c: Vector2, r: float) -> bool:
	## Le mobilier borde la rue ; sur une place pavée, il a le droit d'être sur les dalles.
	var h := Poses.half_of(Db.items[item])
	for q: Vector2 in [Vector2.ZERO, h, -h, Vector2(h.x, -h.y), Vector2(-h.x, h.y)]:
		var p := c + q.rotated(-deg_to_rad(r))
		if D.zone(p.x, p.y) == IslandData.Zone.CHEMIN and terrain.style_at(p) != ETOILE:
			return false
	return true


func _furnish() -> void:
	# la place du village
	_put("fontaine", Vector2(-5.0, 3.9), 0.0)
	for q: Array in [["banc", -7.6, 5.3, 180.0], ["banc", -2.4, 5.3, 180.0], ["jardiniere", -12.6, 5.35, 0.0], ["jardiniere", -3.9, 5.45, 0.0], ["horloge_place", -1.0, 2.0, 0.0], ["reverbere", -13.7, 5.2, 0.0], ["reverbere", -0.9, 5.2, 0.0], ["reverbere", -7.2, -0.8, 0.0]]:
		_put(q[0], Vector2(q[1], q[2]), q[3])
	# la place du kiosque
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var p := Vector2(44.0, 6.0) + Vector2.from_angle(a) * 5.0
		_put("reverbere" if k % 2 == 0 else "banc", p, rad_to_deg(atan2(44.0 - p.x, 6.0 - p.y)))
	# deux jardinières encadrent chaque porte, un peu en retrait
	for b: String in Village.PLACES:
		if b in ["kiosque", "gare", "port", "grand_port", "musee"] or not Jeu.monde.batiments.has(b):
			continue
		var o: Dictionary = Jeu.monde.batiments[b]
		for s: float in [-1.0, 1.0]:
			var q := Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), s * (Batiments.half_of(b).x - 0.55), Batiments.half_of(b).y + 0.52)
			_put("jardiniere", q, float(o.r), 0, 0.2)
	# des réverbères de part et d'autre, en quinconce
	for l: Array in lignes:
		if l[0] == "Allée des nuages":
			continue
		var pts: PackedVector2Array = l[2]
		var run := LAMPES * 0.55
		var side := 1.0
		for i in range(1, pts.size()):
			run += pts[i].distance_to(pts[i - 1])
			if run < LAMPES:
				continue
			var u := (pts[i] - pts[i - 1]).normalized()
			var p := pts[i] + u.orthogonal() * side * (float(l[1]) * 0.5 + 0.62)
			if po.store.values().any(func(o: Dictionary) -> bool: return o.i in ["lampadaire", "reverbere"] and Vector2(o.x, o.z).distance_to(p) < 5.0) or D.zone(p.x, p.y) == IslandData.Zone.CHEMIN:
				continue
			if _put("reverbere", p, rad_to_deg(atan2(-u.orthogonal().x * side, -u.orthogonal().y * side)), 0, 0.6):
				run = 0.0
				side = -side
	# où s'asseoir : au bout des rues, face à la rivière, et devant le musée
	for q: Array in [["banc", -0.4, 12.0, 90.0], ["banc", -20.9, 11.7, 0.0], ["banc", 31.0, 16.0, 0.0], ["banc", -21.0, 21.7, 0.0], ["panneau", 16.0, 8.4, 0.0], ["buis_boules", 22.4, 15.9, 0.0], ["buis_boules", 28.9, 15.9, 0.0]]:
		_put(q[0], Vector2(q[1], q[2]), q[3])
