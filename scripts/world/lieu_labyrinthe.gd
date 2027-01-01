class_name LieuLabyrinthe
extends LieuDefi
## Le jardin du labyrinthe, derrière l'arche de verdure du parc : une terrasse, Romarin le jardinier, et les haies. Le plan change chaque jour
## (voir Dedale) ; les haies suivent la saison, et le ciel l'heure qu'il est.

const PAS := 2.3                     ## d'une allée à l'autre (voir tools/art/labyrinthe.py)
const SUD := -2.2                    ## où commencent les haies
const EP := 0.27                     ## demi-épaisseur d'une haie
const FEUILLES := {"printemps": Color("#6fae55"), "ete": Color("#549a4a"), "automne": Color("#cf8238"), "hiver": Color("#688f70")}
const FLEURS := {"printemps": Color("#ffb3cd"), "ete": Color("#ff7f9e"), "automne": Color("#ffd166"), "hiver": Color("#e8566a")}
const PORTES := [Color("#f0705e"), Color("#4f8fe0"), Color("#9a6be0")]      ## chaque porte a sa couleur, et ses dalles ou sa clé aussi

var maze: Dedale
var rank := -1
var day_ := ""
var doors: Array[Dictionary] = []    ## une par porte : {n, battants, temoins, dalles : [{n, p, y}], cle, serrure, obstacles, open, k}
var golds: Array[Dictionary] = []    ## les étoiles : {n, c, p}
var bell: Node3D
var ring_ := 0.0                     ## la cloche se balance
var board_: Label3D

var _hedges: Node3D
var _shapes: Array[int] = []
var _chain: int = WalkMap.NONE        ## la corde de l'entrée, quand on ne joue pas
var _rope: Node3D
var _mat: ShaderMaterial
var _sky: MeshInstance3D
var _t := 0.0


# --- le jardin ------------------------------------------------------------------------------------------------------------------------------

static func dark() -> float:
	## À quel point il fait nuit, de 0 à 1.
	var h := Clock.hour
	return maxf(smoothstep(19.5, 21.5, h), 1.0 - smoothstep(5.5, 7.5, h))


func mood() -> Dictionary:
	var n := dark()
	var s := Saison.of()
	var grass := Color("#a9cf86") if s != "hiver" else Color("#cfdcea")
	return {"ciel": Color("#e6f4ff").lerp(Color("#8f9ae0"), n), "sol": grass.lerp(Color("#4b5a92"), n), "bord": Color("#fff0c8").lerp(Color("#b9c4ff"), n),
		"soleil": Color("#fff4dc").lerp(Color("#aebcff"), n), "force": lerpf(1.06, 0.62, n), "fond": Color("#a9dcf7").lerp(Color("#1d2050"), n), "dir": Vector3(-0.42, 0.80, 0.42)}


func heavens() -> Dictionary:
	var n := dark()
	return {"zenith": Color("#5fa8ee").lerp(Color("#131a46"), n), "horizon": Color("#dcf1ff").lerp(Color("#3d3f86"), n), "lueur": Color(1.0, 0.94, 0.78, 0.6).lerp(Color(0.6, 0.62, 1.0, 0.35), n),
		"nuage_clair": Color("#ffffff").lerp(Color("#6b74b8"), n), "nuage_ombre": Color("#cfe2f6").lerp(Color("#343a78"), n)}


func _place() -> void:
	outdoors = false
	view = [8.4, 0.52]
	rx = 32.0
	rz = 38.0
	haut = 8.0
	front = 8.4
	var ground := JardinWalk.new()
	walk = ground
	walk.origin = Vector2(ORIGIN.x, ORIGIN.z)
	walk.rx = rx
	walk.rz = rz
	walk.front = front
	door = _w(Vector2(0, 5.6))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/haie.gdshader")
	_mat.set_shader_parameter("feuilles", preload("res://assets/textures/haie.png"))
	_mat.set_shader_parameter("teinte_a", FEUILLES[Saison.of()])
	_mat.set_shader_parameter("teinte_b", FLEURS[Saison.of()])
	_floor(Vector2(130, 130), Vector3(0, -0.08, -20), Color("#9cc878") if Saison.of() != "hiver" else Color("#e6eef8"))
	if Saison.of() != "hiver":           # sous la neige, le jardin dort : plus une fleur
		Alentours.round_field(self, "labyrinthe", Vector4(7.5, 1.0, 8.4, 1.0), -0.05)
	_floor(Vector2(13.0, 9.4), Vector3(0, -0.02, 3.4), Color("#ead9b8"))
	_sky = dome(heavens())
	# la terrasse : l'arche au fond, Romarin à gauche, le tableau du jour à droite
	_green("arche", Vector3(0, 0, SUD + 0.9))
	for s: int in [-1, 1]:
		walk.add_circle(ORIGIN.x + s * 1.42, ORIGIN.z + SUD + 0.9, 0.46)
	var name_ := board(Vector3(0, 2.62, SUD + 0.9 + 0.565), 0.0, "Le labyrinthe du jour", 0.0030)
	name_.outline_size = 0
	name_.modulate = Color("#5c7a45")
	counter(Vector3(-4.3, 0, 2.6), deg_to_rad(38), {"teinte_a": Color("#6fb35c"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#e8566a")}, "romarin")
	_sign(Vector3(4.2, 0, 2.2), deg_to_rad(-32))
	_green("brouette", Vector3(-6.0, 0, 5.4), deg_to_rad(-28))
	walk.add_circle(ORIGIN.x - 6.0, ORIGIN.z + 5.4, 0.55)
	for p: Array in [["buis_lapin", Vector3(-3.2, 0, -0.6)], ["buis_lapin", Vector3(3.2, 0, -0.6)], ["buis_spirale", Vector3(-6.2, 0, 0.4)], ["buis_spirale", Vector3(6.2, 0, 0.4)], ["buis_boules", Vector3(6.3, 0, 5.6)]]:
		var m := Modeles.show(p[0])
		m.position = p[1]
		add_child(m)
		walk.add_circle(ORIGIN.x + p[1].x, ORIGIN.z + p[1].z, 0.42)
	# autour de la terrasse, une haie basse : on ne se perd pas dans la pelouse
	for s: int in [-1, 1]:
		for k in 4:
			_green("haie_a" if k % 2 == 0 else "haie_b", Vector3(s * 7.0, -0.34, SUD + 1.9 + k * PAS), PI * 0.5)
		walk.add_box(ORIGIN.x + s * 7.0, ORIGIN.z + 2.4, EP, 5.4)
	way_out(Vector3(0, 0, 7.5))
	lights.put("terrasse", ORIGIN + Vector3(0, 2.6, 1.6), Color("#ffdf9e"), 1.1, 7.5)
	show_maze(1, Plaisirs.today())
	_shut_entry()


func _floor(s: Vector2, at: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = s
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = col
	sm.roughness = 1.0
	m.material_override = sm
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _green(n: String, at: Vector3, yaw := 0.0, home: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("lieu_labyrinthe", n)
	m.material_override = _mat
	m.position = at
	m.rotation.y = yaw
	(home if home else self as Node3D).add_child(m)
	return m


func _sign(at: Vector3, yaw: float) -> void:
	## Le tableau : le plan du jour change à minuit, et mes meilleurs temps.
	var b := Basis(Vector3.UP, yaw)
	var post := Modeles.show("panneau_fetes")
	post.position = at
	post.rotation.y = yaw
	add_child(post)
	walk.add_box(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.95, 0.24, yaw)
	board_ = board(at + b * Vector3(0, 1.16, 0.20), yaw, "", 0.0030)
	board_.outline_size = 0
	board_.modulate = Color("#4a3f6b")
	refresh_board()
	var i := Interactable.make("panneau_chrono", ORIGIN + at + b * Vector3(0, 0.9, 0.5), 1.9, "Choisir un labyrinthe", "labyrinthe", {}, 2)
	var s := at + b * Vector3(0, 0, 1.25)
	i.stand = Vector2(ORIGIN.x + s.x, ORIGIN.z + s.z)
	inter.add(i)


func refresh_board() -> void:
	board_.text = ""


func frame(cam: CameraRig) -> void:
	cam.enter_room(ORIGIN, Vector2(7.0, 8.0), true)
	cam.enter_hall(view[0], view[1], 0.0)


# --- où est quoi ------------------------------------------------------------------------------------------------------------------------------

func at(c: Vector2i) -> Vector2:
	## Le milieu d'une allée, dans le monde.
	return Vector2(ORIGIN.x + (c.x - (maze.w - 1) * 0.5) * PAS, ORIGIN.z + SUD - (c.y + 0.5) * PAS)


func cell(p: Vector2) -> Vector2i:
	## L'allée où l'on se trouve ; devant l'arche, celle de l'entrée.
	return Vector2i(clampi(roundi((p.x - ORIGIN.x) / PAS + (maze.w - 1) * 0.5), 0, maze.w - 1), clampi(floori((ORIGIN.z + SUD - p.y) / PAS), 0, maze.h - 1))


func in_maze(p: Vector2) -> bool:
	return p.y < ORIGIN.z + SUD


# --- le labyrinthe ----------------------------------------------------------------------------------------------------------------------------

func show_maze(r: int, day: String) -> void:
	## Plante le labyrinthe de ce jour-là, à cette taille.
	if r == rank and day == day_ and not doors.any(func(d: Dictionary) -> bool: return d.open) and golds.size() == maze.stars.size():
		return
	_uproot()
	rank = r
	day_ = day
	maze = Dedale.of_day(day, r)
	_hedges = Node3D.new()
	_hedges.name = "Haies"
	add_child(_hedges)
	var wide := maze.w * PAS
	var deep := maze.h * PAS
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(wide + 0.3, deep + 0.3)
	g.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#ecd9b0") if Saison.of() != "hiver" else Color("#e9e6ea")
	sm.roughness = 1.0
	g.material_override = sm
	g.position = Vector3(0, 0.0, SUD - deep * 0.5)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hedges.add_child(g)
	_plant()
	for k in maze.gates.size():
		_door(k)
	for c in maze.stars:
		_star(c)
	_heart()


func _uproot() -> void:
	if is_instance_valid(_hedges):
		remove_child(_hedges)
		_hedges.queue_free()
	for id in _shapes:
		walk.remove_shape(id)
	_shapes.clear()
	for k in doors.size():
		lights.drop("porte%d" % k)
	lights.drop("coeur")
	doors.clear()
	golds.clear()


func _plant() -> void:
	## Les haies, par carrés de six allées : ce que la caméra ne voit pas ne se dessine pas.
	var lots := {}
	var ends := {}
	for e in maze.walls():
		var p: Vector2
		var yaw := 0.0
		if e.z == 0:
			p = at(Vector2i(maxi(e.x, 0), e.y)) + Vector2(PAS * (0.5 if e.x >= 0 else -0.5), 0)
			yaw = PI * 0.5
			ends[Vector2i(e.x + 1, e.y)] = true
			ends[Vector2i(e.x + 1, e.y + 1)] = true
			_shapes.append(walk.add_box(p.x, p.y, EP, PAS * 0.5))
		else:
			p = at(Vector2i(e.x, maxi(e.y, 0))) + Vector2(0, PAS * (-0.5 if e.y >= 0 else 0.5))
			ends[Vector2i(e.x, e.y + 1)] = true
			ends[Vector2i(e.x + 1, e.y + 1)] = true
			_shapes.append(walk.add_box(p.x, p.y, PAS * 0.5, EP))
		var turn := PI if (e.x * 7 + e.y * 13) % 3 == 0 else 0.0
		lots.get_or_add([floori(maxi(e.x, 0) / 6.0), floori(maxi(e.y, 0) / 6.0), "haie_a" if (e.x + e.y * 3 + e.z) % 2 == 0 else "haie_b"], []).append(Transform3D(Basis(Vector3.UP, yaw + turn), Vector3(p.x - ORIGIN.x, 0, p.y - ORIGIN.z)))
	for q: Vector2i in ends:
		var p := Vector2((q.x - maze.w * 0.5) * PAS, SUD - q.y * PAS)
		_shapes.append(walk.add_circle(ORIGIN.x + p.x, ORIGIN.z + p.y, 0.36))
		lots.get_or_add([floori(q.x / 6.0), floori(q.y / 6.0), "boule"], []).append(Transform3D(Basis(Vector3.UP, (q.x * 1.7 + q.y * 2.9)).scaled(Vector3.ONE * (1.0 + 0.10 * sin(q.x * 3.1 + q.y * 5.7))), Vector3(p.x, 0, p.y)))
	for key: Array in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("lieu_labyrinthe", key[2])
		mm.instance_count = lots[key].size()
		for k in lots[key].size():
			mm.set_instance_transform(k, lots[key][k])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat
		_hedges.add_child(mi)


func _bright(n: String, tints: Dictionary, at_: Vector3, home: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("lieu_labyrinthe", n)
	m.material_override = neon(tints)
	m.position = at_
	home.add_child(m)
	return m


func _door(k: int) -> void:
	## Une porte en travers de l'allée, et ce qui l'ouvre.
	var g: Dictionary = maze.gates[k]
	var col: Color = PORTES[k % PORTES.size()]
	var tint := {"teinte_a": col, "teinte_b": Color.WHITE, "teinte_c": col.lerp(Color("#fff6e2"), 0.25), "lueur_force": 0.10}
	var a := at(g.a)
	var b := at(g.b)
	var mid := (a + b) * 0.5
	var turned := absf(a.x - b.x) > 0.1
	var n := Node3D.new()
	_hedges.add_child(n)
	n.position = Vector3(mid.x - ORIGIN.x, 0, mid.y - ORIGIN.z)
	n.rotation.y = PI * 0.5 if turned else 0.0
	_bright("porte_cadre", tint, Vector3.ZERO, n)
	var d := {"n": n, "open": false, "k": 0.0, "battants": [], "temoins": [], "dalles": [], "cle": null, "serrure": null, "obstacles": [], "couleur": col}
	for s: int in [-1, 1]:
		var leaf := _bright("porte_vantail", tint, Vector3(s * 0.745, 0, 0), n)
		leaf.rotation.y = 0.0 if s < 0 else PI
		d.battants.append(leaf)
		_shapes.append(walk.add_box(mid.x + (0.0 if turned else s * 0.88), mid.y + (s * 0.88 if turned else 0.0), 0.20, 0.20))
	d.obstacles.append(walk.add_box(mid.x, mid.y, 0.10 if turned else 0.90, 0.90 if turned else 0.10))
	_shapes.append(d.obstacles[0])
	if g.genre == "deux":
		for j in 2:
			for side: int in [-1, 1]:       # les témoins se voient des deux côtés
				var lamp := _bright("medaillon", tint, Vector3((-0.26 if j == 0 else 0.26) * side, 1.98, 0.10 * side), n)
				lamp.rotation.y = 0.0 if side > 0 else PI
				d.temoins.append([j, lamp])
			var p := at(g.dalles[j])
			_bright("socle_dalle", {}, Vector3(p.x - ORIGIN.x, 0.004, p.y - ORIGIN.z), _hedges)
			var plate := _bright("dalle", tint, Vector3(p.x - ORIGIN.x, 0.0, p.y - ORIGIN.z), _hedges)
			d.dalles.append({"n": plate, "p": p, "on": false})
	else:
		for side: int in [-1, 1]:
			var lock := _bright("serrure", tint, Vector3(0, 0.80, 0.10 * side), n)
			lock.rotation.y = 0.0 if side > 0 else PI
			d.temoins.append([0, lock])
		var p := at(g.cle)
		d.cle = _bright("cle", {"teinte_a": col}, Vector3(p.x - ORIGIN.x, 0.35, p.y - ORIGIN.z), _hedges)
	doors.append(d)
	lights.put("porte%d" % k, ORIGIN + n.position + Vector3(0, 2.3, 0), col.lerp(Color.WHITE, 0.55), 0.9, 4.2)


func _star(c: Vector2i) -> void:
	var p := at(c)
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("piste", "etoile_bonus")
	m.material_override = neon({"lueur_force": 0.9})
	m.scale = Vector3.ONE * 0.55
	m.position = Vector3(p.x - ORIGIN.x, 0.62, p.y - ORIGIN.z)
	_hedges.add_child(m)
	golds.append({"n": m, "c": c, "p": p})


func _heart() -> void:
	var p := at(maze.goal)
	var l := Vector3(p.x - ORIGIN.x, 0, p.y - ORIGIN.z)
	_bright("cloche_coeur", {"teinte_a": FEUILLES[Saison.of()], "teinte_b": FLEURS[Saison.of()], "teinte_c": Color.WHITE}, l, _hedges)
	bell = _bright("cloche", {}, l + Vector3(0, 1.98, 0), _hedges)
	for s: int in [-1, 1]:
		_shapes.append(walk.add_circle(p.x + s * 0.62, p.y, 0.09))
	lights.put("coeur", ORIGIN + l + Vector3(0, 2.3, 0.4), Color("#ffe2a0"), 1.2, 5.0, 0.2)


func _shut_entry() -> void:
	## Hors d'une partie, une chaîne de fanions ferme l'arche.
	if _chain == WalkMap.NONE:
		_chain = walk.add_box(ORIGIN.x, ORIGIN.z + SUD + 0.9, 1.0, 0.10)
	if _rope == null:
		_rope = Node3D.new()
		add_child(_rope)
		for k in 9:
			var x := -0.96 + 0.24 * k
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.17, 0.20)
			m.mesh = q
			var sm := StandardMaterial3D.new()
			sm.albedo_color = [PORTES[0], Color("#ffd166"), PORTES[1], Color("#7fd9b4")][k % 4]
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.material_override = sm
			m.position = Vector3(x, 0.92 - 0.16 * (1.0 - pow(x, 2)), SUD + 0.9)
			_rope.add_child(m)
	_rope.visible = true


func open_entry(on: bool) -> void:
	if on:
		if _chain != WalkMap.NONE:
			walk.remove_shape(_chain)
		_chain = WalkMap.NONE
		_rope.visible = false
	else:
		_shut_entry()


func open_door(k: int, quick := false) -> void:
	## Les battants s'ouvrent, pour de bon.
	var d := doors[k]
	if d.open:
		return
	d.open = true
	if quick:
		d.k = 1.0
	for id: int in d.obstacles:
		walk.remove_shape(id)
	for t: Array in d.temoins:
		_light(t[1], true)


func press(k: int, j: int, on: bool) -> void:
	## Une dalle s'enfonce sous un pied, et son témoin s'allume sur la porte.
	var q: Dictionary = doors[k].dalles[j]
	if bool(q.on) == on:
		return
	q.on = on
	_light(q.n, on or doors[k].open)
	for t: Array in doors[k].temoins:
		if int(t[0]) == j:
			_light(t[1], on or doors[k].open)


func _light(m: MeshInstance3D, on: bool) -> void:
	(m.material_override as ShaderMaterial).set_shader_parameter("lueur_force", 1.35 if on else 0.10)


func chime() -> void:
	ring_ = 1.0


func apply(_night: float, _sky_: Color) -> void:
	## Dehors, l'heure compte : le ciel du jardin suit celui de l'île.
	if _sky:
		var h := heavens()
		for k: String in h:
			(_sky.material_override as ShaderMaterial).set_shader_parameter(k, h[k])
	lights.night = maxf(0.15, dark())


func _process(delta: float) -> void:
	_t += delta
	if bell:
		ring_ = move_toward(ring_, 0.0, delta * 0.28)
		bell.rotation.z = sin(_t * 7.4) * 0.62 * ring_ * ring_
	for g in golds:
		(g.n as Node3D).rotation.y = _t * 1.9 + float(g.c.x)
		(g.n as Node3D).position.y = 0.62 + 0.07 * sin(_t * 2.3 + float(g.c.y))
	for d in doors:
		if d.open and float(d.k) < 1.0:
			d.k = minf(1.0, float(d.k) + delta * 1.7)
		var e := 1.0 - pow(1.0 - float(d.k), 3.0)
		(d.battants[0] as Node3D).rotation.y = e * deg_to_rad(104)
		(d.battants[1] as Node3D).rotation.y = PI - e * deg_to_rad(104)
		for q: Dictionary in d.dalles:
			(q.n as Node3D).position.y = move_toward((q.n as Node3D).position.y, -0.055 if q.on else 0.0, delta * 0.5)
		if d.cle:
			(d.cle as Node3D).rotation.y = _t * 1.6
			(d.cle as Node3D).position.y = 0.35 + 0.06 * sin(_t * 2.1)
