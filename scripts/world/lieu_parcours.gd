class_name LieuParcours
extends LieuDefi
## Le Grand Parcours : l'accueil, puis une longue suite de blocs de mousse au-dessus d'une fosse pleine de cubes. Trois difficultés.
## Le tracé est une simple liste (voir « plan ») : le jeu, l'image et les essais lisent la même.

const COULS := ["#f0705e", "#ffc94d", "#6ccfa6", "#5aaeea", "#a98bea", "#ff9dbb"]
const DEPART := -4.2                 ## bord du plancher de l'accueil
const FOND := -1.45                  ## la fosse
const BRAS := 3.2                    ## longueur d'un bras de tourniquet
const CORDE := 3.15
const NOMS_NIVEAU := ["La promenade", "La traversée", "Le grand frisson"]

## Chaque étape : [genre, réglages].
const NIVEAUX := [
	[["blocs", {"n": 3, "gap": 0.9, "w": 3.2, "d": 2.6, "dec": 0.6}], ["blocs", {"n": 3, "gap": 0.7, "w": 2.8, "d": 2.0, "dec": 0.0, "dy": 0.28}], ["etape", {}],
		["bacs", {"n": 2, "gap": 0.9, "w": 2.8, "d": 2.2, "amp": 1.3, "v": 0.8}], ["poutre", {"w": 1.7, "d": 6.0, "pend": 1, "amp": 0.80, "v": 1.25}], ["etape", {}],
		["tremplin", {"haut": 1.5}], ["tournis", {"v": 0.85, "n": 1}], ["dalles", {"n": 3, "gap": 0.7, "w": 2.2, "d": 1.8, "dec": 0.5}]],
	[["blocs", {"n": 4, "gap": 1.3, "w": 2.4, "d": 1.9, "dec": 1.0}], ["bacs", {"n": 3, "gap": 1.1, "w": 2.2, "d": 1.8, "amp": 1.7, "v": 1.15}], ["etape", {}],
		["poutre", {"w": 1.15, "d": 9.0, "pend": 2, "amp": 0.88, "v": 1.55}], ["tapis", {"d": 9.0, "v": 1.5, "boules": 2, "bv": 3.4}], ["etape", {}],
		["tremplin", {"haut": 1.9}], ["dalles", {"n": 5, "gap": 0.9, "w": 1.7, "d": 1.5, "dec": 0.9}], ["tournis", {"v": 1.30, "n": 1}], ["etape", {}], ["vent", {"n": 4, "gap": 0.9, "w": 2.3, "d": 2.0, "f": 2.1}]],
	[["dalles", {"n": 5, "gap": 1.3, "w": 1.6, "d": 1.4, "dec": 1.2}], ["poutre", {"w": 0.85, "d": 11.0, "pend": 3, "amp": 0.95, "v": 1.80}], ["etape", {}],
		["bacs", {"n": 4, "gap": 1.4, "w": 1.8, "d": 1.6, "amp": 2.0, "v": 1.5}], ["tournis", {"v": 1.35, "n": 2}], ["etape", {}], ["tapis", {"d": 12.0, "v": 2.0, "boules": 3, "bv": 4.2}],
		["tremplin", {"haut": 2.2}], ["vent", {"n": 5, "gap": 1.3, "w": 1.8, "d": 1.6, "f": 2.6}], ["etape", {}], ["blocs", {"n": 4, "gap": 1.7, "w": 1.3, "d": 1.3, "dec": 1.3, "dy": 0.25}], ["tournis", {"v": 1.75, "n": 1}]],
]

var sol := SolMousse.new()
var niveau := -1
var trace := {}
var t := 0.0
var shown := {}                      ## bloc -> son image

var _course: Node3D
var _objets: Array = []              ## [fiche, image(s)]
var _hauts: Array = []               ## [image, sa place, de combien il s'écarte, à quelle distance derrière nous, où il en est] : voir « clear_view »
var _drapeaux := {}                  ## bloc d'étape -> toile
var _cloche: Node3D
var _sonne := 0.0
var _panneau: Label3D
static var _formes := {}


func mood() -> Dictionary:
	return {"ciel": Color("#cfe6ff"), "sol": Color("#b9a6d8"), "bord": Color("#ffe1b8"), "soleil": Color("#fff2dc"), "force": 0.92, "fond": Color("#bfe0ff"), "dir": Vector3(-0.42, 0.80, 0.44)}


# --- le tracé, en chiffres ------------------------------------------------------------------------------------------------------------

static func plan_of(rank: int) -> Dictionary:
	## {blocs, objets, etapes : [bloc, …], fin : bloc, cloche}. Tout est mesuré depuis le milieu de l'accueil.
	var o := {"blocs": [], "objets": [], "etapes": [], "fin": -1, "z": DEPART, "y": 0.0, "k": 0}
	o.blocs.append({"p": Vector3(0, 0, 1.2), "h": Vector3(6.4, 0.5, 5.4), "c": -1, "g": "accueil"})
	o.etapes.append(0)
	for s: Array in NIVEAUX[rank]:
		_section(o, s[0], s[1])
	_bloc(o, 0.9, 7.0, 5.6, {"g": "fin", "c": 1})
	o.fin = o.blocs.size() - 1
	for b: Dictionary in o.blocs:
		b.merge({"d": Vector3.ZERO, "v": Vector3.ZERO, "on": true, "t": -1.0})
	return o


static func _bloc(o: Dictionary, gap: float, w: float, d: float, more := {}) -> Dictionary:
	var b := {"p": Vector3(0, o.y, o.z - gap - d * 0.5), "h": Vector3(w * 0.5, 0.42, d * 0.5), "c": int(o.k) % COULS.size(), "g": "bloc"}
	b.merge(more, true)
	o.k = int(o.k) + 1
	o.z = b.p.z - d * 0.5
	o.blocs.append(b)
	return b


static func _section(o: Dictionary, kind: String, p: Dictionary) -> void:
	match kind:
		"blocs", "dalles", "vent":
			for k in int(p.n):
				o.y = float(o.y) + float(p.get("dy", 0.0))
				var b := _bloc(o, p.gap, p.w, p.d, {"g": "dalle" if kind == "dalles" else "bloc"})
				b.p.x = float(p.get("dec", 0.0)) * (1.0 if k % 2 == 0 else -1.0)
				if kind == "vent":
					o.objets.append({"k": "vent", "p": Vector3(-3.4 if k % 2 == 0 else 3.4, o.y, b.p.z), "f": float(p.f) * (1.0 if k % 2 == 0 else -1.0), "l": float(p.d) * 0.5 + 0.35, "ph": k * 0.9})
		"etape":
			_bloc(o, 0.8, 4.6, 2.6, {"g": "etape", "c": 1})
			o.etapes.append(o.blocs.size() - 1)
		"poutre":
			var b := _bloc(o, 0.8, p.w, p.d, {"g": "poutre"})
			for k in int(p.pend):
				o.objets.append({"k": "pendule", "p": Vector3(0, float(o.y) + CORDE + 0.62, b.p.z + b.h.z - float(p.d) * (k + 1.0) / (int(p.pend) + 1.0)), "a": float(p.amp), "v": float(p.v), "ph": k * 1.9})
		"bacs":
			for k in int(p.n):
				_bloc(o, p.gap, p.w, p.d, {"g": "bac", "va": Vector3(p.amp, 0, 0), "w": float(p.v), "ph": k * PI * 0.62})
		"tremplin":
			var b := _bloc(o, 0.8, 2.6, 2.4, {"g": "tremplin", "rebond": sqrt(2.0 * CourseMousse.POIDS * (float(p.haut) + 1.15))})
			b.c = 4
			o.y = float(o.y) + float(p.haut)
			_bloc(o, 0.5, 4.2, 3.0)
		"tournis":
			var b := _bloc(o, 0.8, 7.0, 7.0, {"rond": true, "h": Vector3(3.5, 0.42, 3.5), "g": "rond"})
			o.objets.append({"k": "bras", "p": b.p, "v": float(p.v), "n": int(p.n), "ph": 0.0})
		"tapis":
			var b := _bloc(o, 0.8, 4.4, p.d, {"g": "tapis", "roule": float(p.v)})
			for k in int(p.boules):
				o.objets.append({"k": "boule", "p": Vector3(0, float(o.y), b.p.z - b.h.z - 0.4), "l": float(p.d) + 1.6, "v": float(p.bv), "ph": float(k) / int(p.boules), "x": [-1.25, 1.25, 0.0][k % 3]})


# --- l'image ----------------------------------------------------------------------------------------------------------------------------

func _place() -> void:
	view = [6.4, 0.42]
	walk = sol
	sol.origin = Vector2(ORIGIN.x, ORIGIN.z)
	rx = 6.4
	rz = 6.4
	haut = 8.0
	front = 6.4
	door = _w(Vector2(0, 4.7))
	dome({"zenith": Color("#5aa6f0"), "horizon": Color("#d8f0ff"), "lueur": Color(1.0, 0.94, 0.78, 0.6), "nuage_clair": Color("#ffffff"), "nuage_ombre": Color("#c5dcf5"),
		"soleil_dir": Vector3(-0.42, 0.55, -0.60).normalized(), "lune_dir": Vector3(0, -1, 0), "etoiles": 0.0, "couverture": 0.5})
	counter(Vector3(-4.0, 0, 1.4), deg_to_rad(38), {"teinte_a": Color("#f0705e"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#4fa8e0")}, "ressort")
	way_out(Vector3(0, 0, 5.8))
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	# les chronos de chacun, sur un grand panneau
	var b := MeshInstance3D.new()
	b.mesh = shape(Vector3(1.55, 1.05, 0.12), Color("#5b4bb5"), 0.10)
	b.material_override = neon()
	b.position = Vector3(4.3, 1.35, 0.9)
	b.rotation.y = deg_to_rad(-36)
	add_child(b)
	walk.add_box(P.x + 4.3, P.y + 0.9, 1.55, 0.25, deg_to_rad(-36))
	_panneau = board(b.position + b.basis * Vector3(0, 0, 0.14), b.rotation.y, "", 0.0044)
	_panneau.outline_size = 0
	var j := Interactable.make("panneau_chrono", ORIGIN + b.position + b.basis * Vector3(0, -0.6, 0.6), 1.9, "Choisir un parcours", "sauter", {}, 2)
	j.stand = P + Vector2(b.position.x - 0.75, b.position.z + 1.05)
	inter.add(j)
	refresh_board()
	# des modules de mousse empilés de chaque côté de l'accueil
	for q: Array in [[-5.6, 5.2, 0.5, 0, 0], [-5.6, 5.2, 0.42, 1, 1.0], [5.6, 5.0, 0.55, 3, 0], [5.0, 5.9, 0.36, 2, 0], [-5.7, -2.6, 0.55, 4, 0], [5.7, -2.7, 0.55, 5, 0], [5.7, -2.7, 0.42, 1, 1.1]]:
		var m := MeshInstance3D.new()
		m.mesh = shape(Vector3(q[2], q[2], q[2]), Color(COULS[q[3]]), 0.14)
		m.material_override = neon()
		m.position = Vector3(q[0], float(q[2]) + float(q[4]), q[1])
		m.rotation.y = float(q[3]) * 0.7
		add_child(m)
		if float(q[4]) == 0.0:
			walk.add_circle(P.x + float(q[0]), P.y + float(q[1]), float(q[2]) * 1.15)
	_fosse()
	draw_level(0)


func refresh_board() -> void:
	var l := ["Mes meilleurs temps", ""]
	for k in 3:
		l.append("%s : %s" % [NOMS_NIVEAU[k], CourseMousse.clock_text(CourseMousse.best(k)) if CourseMousse.best(k) > 0.0 else "à toi !"])
	_panneau.text = "\n".join(l)


static func shape(h: Vector3, col: Color, r := 0.13) -> ArrayMesh:
	## Un bloc de mousse aux bords ronds, demi-tailles h. Son dessus est plus clair, son dessous plus sombre.
	var key := "%.2f %.2f %.2f %s %.2f" % [h.x, h.y, h.z, col.to_html(false), r]
	if _formes.has(key):
		return _formes[key]
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hu := absf(h.dot(u))
		var hv := absf(h.dot(v))
		var hn := absf(h.dot(n))
		var us := [-hu, -hu + r * 0.45, -hu + r, hu - r, hu - r * 0.45, hu]
		var vs := [-hv, -hv + r * 0.45, -hv + r, hv - r, hv - r * 0.45, hv]
		var pts := []
		for a: float in us:
			for b: float in vs:
				var q: Vector3 = n * hn + u * a + v * b
				var c := Vector3(clampf(q.x, -h.x + r, h.x - r), clampf(q.y, -h.y + r, h.y - r), clampf(q.z, -h.z + r, h.z - r))
				var m := (q - c).normalized()
				pts.append([c + m * r, m])
		for i in 5:
			for j in 5:
				for t_: Array in [[0, 6, 7], [0, 7, 1]]:
					var tri := t_.map(func(k: int) -> Array: return pts[i * 6 + j + k])
					if (tri[1][0] - tri[0][0]).cross(tri[2][0] - tri[0][0]).dot(n) > 0.0:
						tri.reverse()        # Godot tourne dans le sens des aiguilles d'une montre
					for w: Array in tri:
						var up: float = w[1].y
						st.set_normal(w[1])
						st.set_color(Color(col.lightened(0.16 * maxf(up, 0.0)).darkened(0.30 * maxf(-up, 0.0)), 1.0 - 0.10 * maxf(-up, 0.0)))
						st.add_vertex(w[0])
	_formes[key] = st.commit()
	return _formes[key]


func _fosse() -> void:
	## Des cubes de mousse, tout au fond et sur les côtés, presque de la couleur du sol : seuls les blocs où l'on saute se remarquent.
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var many: int = [120, 200, 280][clampi(int(Settings.get_v("quality")), 0, 2)]
	for c in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shape(Vector3(0.36, 0.36, 0.36), Color(COULS[[0, 1, 2, 3][c]]).lerp(Color("#b4a9e4"), 0.74), 0.10)
		mm.instance_count = many / 4
		for k in mm.instance_count:
			var side := lerpf(4.4, 10.5, rng.randf()) * (1.0 if k % 2 == 0 else -1.0)
			var p := Vector3(side, FOND - 0.40 + rng.randf_range(-0.12, 0.10), rng.randf_range(-92.0, -3.6))
			mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.7, rng.randf() * TAU, rng.randf() * 0.7)).scaled(Vector3.ONE * rng.randf_range(1.0, 1.75)), p))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = neon()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-12, FOND - 1.5, -94), Vector3(24, 3, 92))
		add_child(mi)
	var pit := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 420)
	pit.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#9d90d6")
	pit.material_override = m
	pit.position = Vector3(0, FOND - 0.62, -48)
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pit)


func draw_level(k: int) -> void:
	## Pose les blocs de ce niveau.
	if k == niveau:
		return
	niveau = k
	trace = plan_of(k)
	sol.blocs.assign(trace.blocs)
	if _course:
		_course.queue_free()
	_course = Node3D.new()
	_course.name = "Trace"
	add_child(_course)
	shown.clear()
	_objets.clear()
	_hauts.clear()
	_drapeaux.clear()
	for n in sol.blocs.size():
		var b := sol.blocs[n]
		shown[n] = _draw_bloc(b)
		if n in trace.etapes and n > 0:
			_drapeaux[n] = _flag(b)
	for o: Dictionary in trace.objets:
		_objets.append([o, _draw_thing(o)])
	var f: Dictionary = sol.blocs[trace.fin]
	_cloche = _piece("cloche_or", f.p + Vector3(0, 0, -1.1), 0.0, {"teinte_a": Color("#f0705e")})
	_tall(_piece("arche", Vector3(f.p.x, f.p.y, f.p.z + f.h.z - 0.5), 0.0, {"teinte_a": Color("#ffc94d")}), -5.0, 0.7)
	_tall(_piece("arche", Vector3(0, 0, DEPART + 0.45), 0.0, {"teinte_a": Color("#f0705e")}), -5.0, 0.7)
	move(0.0)


func _tall(n: Node3D, away: float, behind: float) -> void:
	_hauts.append([n, n.position, away, behind, 0.0])


func clear_view(z: float, delta: float) -> void:
	## Rien entre la caméra et nous : ce que l'on vient de dépasser (arche, boule et son nuage, drapeau, souffleur) s'écarte tout de suite,
	## vers le haut ou dans la mousse, et revient si l'on retombe avant.
	for h: Array in _hauts:
		var n: Node3D = h[0]
		var k := move_toward(float(h[4]), 1.0 if (h[1] as Vector3).z > z + float(h[3]) else 0.0, delta * 4.5)
		if k == float(h[4]):
			continue
		h[4] = k
		n.position.y = (h[1] as Vector3).y + float(h[2]) * k * k
		n.visible = k < 1.0


func _piece(n: String, at: Vector3, yaw := 0.0, tints := {}) -> MeshInstance3D:
	var mi := show_mesh("defis", n, at, yaw, tints)
	mi.reparent(_course, false)
	return mi


func _draw_bloc(b: Dictionary) -> Node3D:
	var root := Node3D.new()
	_course.add_child(root)
	root.position = b.p
	var col := Color("#e8dcc4") if int(b.c) < 0 else Color(COULS[b.c])
	var mi := MeshInstance3D.new()
	mi.material_override = neon()
	if b.get("rond", false):
		mi.mesh = _round(b.h.x, b.h.y * 2.0, col)
	else:
		mi.mesh = shape(b.h, col, 0.16 if b.g != "accueil" else 0.10)
		mi.position.y = -b.h.y
	root.add_child(mi)
	match b.g:
		"tremplin":
			var tr := show_mesh("defis", "tremplin", Vector3.ZERO, 0.0, {"teinte_a": Color("#f0705e")})
			tr.reparent(root, false)
			tr.scale = Vector3(1.28, 0.5, 1.22)
			tr.name = "Toile"
		"dalle":
			_stripes(root, b, Color(1, 1, 1, 0.9), 2)
		"tapis":
			_arrows(root, b)
		"bac":
			_stripes(root, b, Color(1, 1, 1, 0.85), 1)
	return root


func _round(r: float, h: float, col: Color) -> ArrayMesh:
	var key := "rond %.2f %.2f %s" % [r, h, col.to_html(false)]
	if _formes.has(key):
		return _formes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.0, 0.0, Vector2(0, 1)], [r * 0.34, 0.0, Vector2(0, 1)], [r * 0.36, 0.0, Vector2(0, 1)], [r - 0.16, 0.0, Vector2(0, 1)], [r - 0.05, -0.05, Vector2(0.7, 0.7)], [r, -0.16, Vector2(1, 0)], [r, -h, Vector2(1, 0)]]
	for i in 48:
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i + 1) / 48.0
		for k in prof.size() - 1:
			var quad := []
			for c: Array in [[prof[k], a0], [prof[k], a1], [prof[k + 1], a1], [prof[k + 1], a0]]:
				quad.append([Vector3(sin(c[1]) * c[0][0], c[0][1], cos(c[1]) * c[0][0]), Vector3(sin(c[1]) * c[0][2].x, c[0][2].y, cos(c[1]) * c[0][2].x)])
			var tint := Color.WHITE if k in [0, 2] and k == 0 else col.lightened(0.16 if prof[k][2].y > 0.9 else 0.0)
			for n: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[n][1])
				st.set_color(Color(tint, 1.0))
				st.add_vertex(quad[n][0])
	_formes[key] = st.commit()
	return _formes[key]


func _paint(w: float, d: float, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = col
	if col.a < 1.0:
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _stripes(root: Node3D, b: Dictionary, col: Color, n: int) -> void:
	for k in n:
		var s := _paint(float(b.h.x) * 1.3, 0.13, Color(col, 0.62))
		s.position = Vector3(0, 0.012, (k - (n - 1) * 0.5) * 0.42)
		root.add_child(s)


func _arrows(root: Node3D, b: Dictionary) -> void:
	## Le tapis roulant : des chevrons qui viennent vers nous.
	var hold := Node3D.new()
	hold.name = "Chevrons"
	root.add_child(hold)
	for k in int(b.h.z * 2.0 / 1.2):
		for s: float in [-1.0, 1.0]:
			var c := _paint(1.25, 0.17, Color(1, 1, 1, 0.55))
			c.position = Vector3(s * 0.52, 0.012, -b.h.z + 0.6 + k * 1.2)
			c.rotation.y = s * 0.42
			hold.add_child(c)


func _flag(b: Dictionary) -> Node3D:
	var root := Node3D.new()
	_course.add_child(root)
	root.position = b.p + Vector3(b.h.x - 0.45, 0, 0)
	_piece("fanion_etape", Vector3.ZERO).reparent(root, false)
	var f := _piece("fanion_toile", Vector3(0, 0.35, 0), 0.0, {"teinte_a": Color("#b9b3d6")})
	f.reparent(root, false)
	_tall(root, -3.0, 1.9)
	return f


func raise_flag(k: int) -> void:
	if not _drapeaux.has(k):
		return
	var f: MeshInstance3D = _drapeaux[k]
	f.material_override = neon({"teinte_a": Color("#f0705e")})
	var tw := create_tween()
	tw.tween_property(f, "position:y", 1.32, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func lower_flags() -> void:
	for k: int in _drapeaux:
		_drapeaux[k].material_override = neon({"teinte_a": Color("#b9b3d6")})
		_drapeaux[k].position.y = 0.35


func _draw_thing(o: Dictionary) -> Node3D:
	match o.k:
		"bras":
			var root := Node3D.new()
			_course.add_child(root)
			root.position = o.p
			for k in int(o.n):
				var a := show_mesh("defis", "bras", Vector3.ZERO, k * PI / int(o.n), {"teinte_a": Color("#f0705e")})
				a.reparent(root, false)
			return root
		"pendule":
			# il pend d'un petit nuage de mousse. Dès qu'on l'a dépassé, tout remonte : rien ne passe devant la caméra
			var root := Node3D.new()
			_course.add_child(root)
			root.position = o.p
			for c: Array in [[Vector3(0, 0.26, 0), 0.44], [Vector3(-0.40, 0.18, 0.05), 0.31], [Vector3(0.41, 0.17, -0.04), 0.33]]:
				var puff := MeshInstance3D.new()
				puff.mesh = shape(Vector3(c[1], float(c[1]) * 0.72, c[1]), Color("#ffffff"), 0.34)
				puff.material_override = neon()
				puff.position = c[0]
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(puff)
			var rope := _piece("pendule", Vector3.ZERO, 0.0, {"teinte_a": Color("#f0705e")})
			rope.reparent(root, false)
			_tall(root, 7.0, 0.95)
			return rope
		"boule":
			return _piece("boule_mousse", o.p, 0.0, {"teinte_a": Color("#5aaeea")})
		"vent":
			var f := _piece("souffleur", o.p + Vector3(0, FOND - o.p.y + 0.35, 0), 0.0 if float(o.f) > 0.0 else PI, {"teinte_c": Color("#5aaeea")})
			f.scale = Vector3(1.25, 1.25 + (float(o.p.y) - FOND) * 0.34, 1.25)
			var h := show_mesh("defis", "helice_souffle", Vector3(0.04, 1.18, 0), 0.0, {"teinte_a": Color("#ffc94d")})
			h.reparent(f, false)
			h.name = "Helice"
			for k in 5:                      # les traits du vent
				var s := _paint(0.9, 0.05, Color(1, 1, 1, 0.75))
				s.name = "Trait%d" % k
				s.top_level = false
				_course.add_child(s)
				s.set_meta("vent", k)
				f.set_meta("trait%d" % k, s)
			_tall(f, -6.0, 2.4)
			return f
	return Node3D.new()


# --- ce qui bouge ---------------------------------------------------------------------------------------------------------------------------

static func swing(o: Dictionary, at: float) -> float:
	return float(o.a) * sin(at * float(o.v) + float(o.ph))


static func ball(o: Dictionary, at: float) -> Vector3:
	var k := fposmod(at * float(o.v) / float(o.l) + float(o.ph), 1.0)
	return Vector3(float(o.x), float(o.p.y) + 0.5, float(o.p.z) + k * float(o.l))


static func gust(o: Dictionary, at: float) -> float:
	## Force du souffle en ce moment : il s'arrête une seconde de temps en temps.
	var k := fposmod(at + float(o.ph), 4.4)
	return float(o.f) * clampf(minf(k * 3.0, (3.2 - k) * 3.0), 0.0, 1.0)


func move(delta: float) -> void:
	## Avance tout ce qui bouge. Le même temps donne toujours la même image, chez tout le monde.
	t += delta
	for n in sol.blocs.size():
		var b := sol.blocs[n]
		var node: Node3D = shown[n]
		if b.has("va"):
			var d: Vector3 = b.va * sin(t * float(b.w) + float(b.ph))
			b.v = (d - b.d) / maxf(delta, 0.001) if delta > 0.0 else Vector3.ZERO
			b.d = d
		if b.g == "dalle" and float(b.t) >= 0.0:
			b.t = float(b.t) + delta
			var k := float(b.t)
			b.on = k < 0.75 or k > 3.4
			b.d = Vector3(0, 0, 0)
			node.position = b.p + (Vector3(sin(k * 60.0) * 0.03, 0, 0) if k < 0.75 else Vector3(0, -minf((k - 0.75) * (k - 0.75) * 9.0, 4.0), 0))
			node.scale = Vector3.ONE * (clampf((k - 3.0) / 0.4, 0.05, 1.0) if k > 3.0 else 1.0)
			if k > 3.0:
				node.position = b.p
			if k > 3.4:
				b.t = -1.0
				node.scale = Vector3.ONE
			continue
		node.position = b.p + b.d
		if b.g == "tapis":
			node.get_node("Chevrons").position.z = fposmod(t * float(b.roule), 1.2) - 0.6
	for o: Array in _objets:
		var f: Dictionary = o[0]
		var n: Node3D = o[1]
		match f.k:
			"bras":
				n.rotation.y = t * float(f.v) + float(f.ph)
			"pendule":
				n.rotation.z = swing(f, t)
			"boule":
				n.position = ball(f, t)
				n.rotation.x = n.position.z / 0.5
			"vent":
				var g := gust(f, t)
				n.get_node("Helice").rotation.x += delta * (3.0 + absf(g) * 7.0)
				for k in 5:
					var s: MeshInstance3D = n.get_meta("trait%d" % k)
					var u := fposmod(t * 1.5 + k * 0.21, 1.0)
					s.visible = absf(g) > 0.5
					s.position = Vector3(float(f.p.x) + signf(float(f.f)) * (0.8 + u * 5.6), float(f.p.y) + 0.35 + 0.24 * k, float(f.p.z) - 0.7 + 0.35 * k)
	if _cloche:
		_sonne = maxf(0.0, _sonne - delta)
		_cloche.rotation.z = sin(t * 17.0) * 0.10 * _sonne


func ring() -> void:
	_sonne = 2.2


func _process(delta: float) -> void:
	if not sol.course:
		move(minf(delta, 0.05))
		clear_view(99.0, delta)
