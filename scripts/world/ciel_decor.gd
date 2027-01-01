class_name CielDecor
extends Node3D
## Le décor du Monde des Nuages : moutons blancs autour des îlots, lampions, cotonniers, passerelles, grand arc-en-ciel, îlots qui
## flottent au loin, aurores, baleine du ciel, et les quatre soleils. Le plan vient de tools/art/nuages.py (data/iles/nuages.json).

const FICHIER := "nuages"
const CARRE := 34.0                  ## les lots sont découpés en carrés, pour ne dessiner que ce qui est devant la caméra
const PRES := 30.0                   ## au-delà, un cotonnier plus simple
const NUIT := [20.0, 6.0]            ## heures où les marches cachées se laissent voir

var main: Main
var L := {}
var suns := {}                       ## soleil_1… -> {node, face, rays, up, base}
var heart := {}                      ## le Grand Soleil
var _mass := {}                      ## sa place dans l'air, sa couronne comprise : elle tourne avec lui (voir _masses)
var trees := {}                      ## numéro -> Node3D
var crystals := {}
var whale: Node3D
var baby: Node3D
var steps: Array[MeshInstance3D] = []
var hidden_floor := {}
var cushion: Node3D
var train: TrainNuages
var _far: Node3D
var _t := 0.0
var _mats := {}
var _shapes: Array[int] = []
var _floors: Array[Dictionary] = []
var _dust: CPUParticles3D
var _step_mat: ShaderMaterial
var _shown := -1.0
var _baby_at := Vector3.ZERO
var _baby_moves := false
var _whale_call := []                ## [où, depuis combien de temps, combien de temps]


static func night() -> bool:
	return Clock.is_between(NUIT[0], NUIT[1])


# --- les matières -------------------------------------------------------------------------------------------------------------

func matter(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	var m := ShaderMaterial.new()
	match n:
		"nuage", "coton":
			m.shader = preload("res://shaders/nuage.gdshader")
			m.set_shader_parameter("saison", 1.0)
			if n == "coton":
				m.set_shader_parameter("cote", Color("#ffcfe2"))
				m.set_shader_parameter("bas", Color("#cdb0f5"))
				m.set_shader_parameter("souffle", 0.022)
		"arc":
			m.shader = preload("res://shaders/arc.gdshader")
		"pont_arc":
			m.shader = preload("res://shaders/pont_arc.gdshader")
		"lumiere":
			m.shader = preload("res://shaders/chute_lumiere.gdshader")
		"baleine", "baleine_objet":
			m.shader = preload("res://shaders/baleine.gdshader")
		_:
			m = Modeles.objet({"lueur_jour": 0.62, "lueur_force": 0.95})
	_mats[n] = m
	return m


func dress(mi: MeshInstance3D, arc := "arc") -> void:
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		var n := sm.resource_name if sm else "objet"
		mi.set_surface_override_material(i, matter(arc if n == "arc" else n))


func place(n: String, p: Vector3, yaw := 0.0, s := 1.0, to: Node3D = null, arc := "arc") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = Modeles.mesh(FICHIER, n)
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	mi.layers = 1 | 2
	dress(mi, arc)
	(to if to else self).add_child(mi)
	return mi


# --- construire ------------------------------------------------------------------------------------------------------------------

func build(m: Main) -> void:
	main = m
	L = main.data.layout
	name = "MondeDesNuages"
	set_process(false)                   # le décor arrive en plusieurs images : rien ne bouge avant qu'il soit complet
	_clouds()
	if Souffle.due():
		await Souffle.wait()
	_bridges()
	_lanterns()
	_flowers()
	if Souffle.due():
		await Souffle.wait()
	_grove()
	_rocks()
	if Souffle.due():
		await Souffle.wait()
	_station()
	_suns()
	_heart()
	_masses()
	_lake()
	_horizon()
	_nest()
	_motes()
	set_process(true)


func take_down() -> void:
	main.batiments.others.clear()
	for s in _shapes:
		main.walk.remove_shape(s)
	for f in _floors:
		main.walk.remove_floor(f)
	_shapes.clear()
	_floors.clear()
	for k in ["ciel_coeur", "ciel_s1", "ciel_s2", "ciel_s3", "ciel_nid"]:
		main.lights.drop(k)
	for i in L.get("lampions", []).size():
		main.lights.drop("ciel_l%d" % i)


func ground(x: float, z: float) -> Vector3:
	return main.world.ground_pos(x, z)


func _solid(x: float, z: float, r: float) -> void:
	_shapes.append(main.walk.add_circle(x, z, r))


func _batch(mesh: String, list: Array, shadow := false, seen := 0.0) -> void:
	## Beaucoup de fois le même modèle : un lot par carré. list : [Transform3D, …]
	var cells := {}
	for t: Transform3D in list:
		(cells.get_or_add(Vector2i((Vector2(t.origin.x, t.origin.z) / CARRE).floor()), []) as Array).append(t)
	var src := Modeles.mesh(FICHIER, mesh)
	for c: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src
		mm.instance_count = cells[c].size()
		for i in cells[c].size():
			mm.set_instance_transform(i, cells[c][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var sm := src.surface_get_material(0)
		mi.material_override = matter(sm.resource_name if sm else "objet")
		mi.layers = 1 | 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if seen > 0.0:
			mi.visibility_range_end = seen
			mi.visibility_range_end_margin = 6.0
		add_child(mi)


func _clouds() -> void:
	var kinds := {}
	for b: Array in L.bord + L.large:
		(kinds.get_or_add("nuage_%d" % int(b[5]), []) as Array).append(Transform3D(Basis(Vector3.UP, deg_to_rad(b[3])).scaled(Vector3.ONE * float(b[4])), Vector3(b[0], b[1], b[2])))
	for n: String in kinds:
		_batch(n, kinds[n])


func _bridges() -> void:
	for p: Dictionary in L.ponts:
		var a := Vector2(p.a[0], p.a[1])
		var b := Vector2(p.b[0], p.b[1])
		var c := (a + b) * 0.5
		var l := a.distance_to(b)
		var yaw := -(b - a).angle()
		var ya := float(p.ya)
		var yb := float(p.yb)
		var hump := float(p.h)
		var w := float(p.l)
		var y := func(x: float, _z: float) -> float:
			var t := clampf(x / l + 0.5, 0.0, 1.0)
			return ya + (yb - ya) * t + hump * 4.0 * t * (1.0 - t) + 0.02
		if p.id == "cache":
			_hidden_steps(a, b, y, l, w, yaw, c)
			continue
		place("pont_" + String(p.id), Vector3(a.x, 0, a.y), 0.0, 1.0, null, "pont_arc")
		_floors.append(main.walk.add_floor(c.x, c.y, l * 0.5 + 0.35, w - 0.06, yaw, y))
		for s: float in [-1.0, 1.0]:
			var q: Vector2 = Batiments.local2(c, yaw, 0.0, (w + 0.06) * s)
			_shapes.append(main.walk.add_box(q.x, q.y, l * 0.47, 0.09, yaw))


func _hidden_steps(a: Vector2, b: Vector2, y: Callable, l: float, w: float, yaw: float, c: Vector2) -> void:
	## Des marches de brume : le jour, rien ; la nuit, elles se devinent.
	_step_mat = ShaderMaterial.new()
	_step_mat.shader = preload("res://shaders/marche_brume.gdshader")
	var n := int(l / 1.28)
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		var side := (b - a).normalized().orthogonal() * sin(i * 2.1) * 0.16
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh(FICHIER, "marche")
		mi.material_override = _step_mat
		mi.position = Vector3(p.x + side.x, y.call((t - 0.5) * l, 0.0) - 0.20, p.y + side.y)
		mi.rotation.y = i * 1.9
		# la première et la dernière sont larges : on y monte sans viser
		mi.scale = Vector3.ONE * (1.75 if i in [0, n] else 0.92 + 0.12 * sin(i * 3.7))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		steps.append(mi)
	var way := (b - a).normalized()
	hidden_floor = {"c": c, "hw": l * 0.5 + 0.35, "on": [], "sols": [[c, l * 0.5 + 0.35, w - 0.04, y]], "yaw": yaw}
	for x: Array in [[a + way * 0.45, -0.5 * l + 0.45], [b - way * 0.45, 0.5 * l - 0.45]]:
		var at: float = x[1]
		hidden_floor.sols.append([x[0], 1.45, 1.42, func(dx: float, dz: float) -> float: return y.call(at + dx, dz)])


func open_steps(on: bool) -> void:
	## Le passage caché s'ouvre à la nuit. Il ne se referme jamais sous les pieds de quelqu'un.
	if hidden_floor.is_empty() or on == not hidden_floor.on.is_empty():
		return
	if on:
		for s: Array in hidden_floor.sols:
			var f := main.walk.add_floor(s[0].x, s[0].y, s[1], s[2], hidden_floor.yaw, s[3])
			hidden_floor.on.append(f)
			_floors.append(f)
	else:
		for f: Dictionary in hidden_floor.on:
			main.walk.remove_floor(f)
			_floors.erase(f)
		hidden_floor.on = []
	main.walk.rebuild_area(hidden_floor.c, float(hidden_floor.hw) + 3.0)


func _lanterns() -> void:
	var list := []
	for i in L.lampions.size():
		var p: Array = L.lampions[i]
		var g := ground(p[0], p[1])
		var yaw := deg_to_rad(p[2])
		list.append(Transform3D(Basis(Vector3.UP, yaw), g))
		_solid(p[0], p[1], 0.16)
		main.lights.put("ciel_l%d" % i, g + Basis(Vector3.UP, yaw) * Vector3(0.62, 1.72, 0), Color("#ffd9a0"), 1.15, 5.4, 0.0)
	_batch("lampion", list, true)


func _flowers() -> void:
	var list := []
	for p: Array in L.etoiles:
		list.append(Transform3D(Basis(Vector3.UP, deg_to_rad(p[2])).scaled(Vector3.ONE * float(p[3]) * 1.25), ground(p[0], p[1])))
	_batch("fleur_etoile", list, false, 34.0)


func _grove() -> void:
	## Les cotonniers : un arbre détaillé de près, un plus simple au loin. On les secoue comme les autres.
	for i in L.arbres.size():
		var o: Dictionary = L.arbres[i]
		var n := Node3D.new()
		n.position = ground(o.x, o.z)
		n.rotation.y = deg_to_rad(float(o.r))
		n.scale = Vector3.ONE * float(o.s)
		add_child(n)
		var near := place("cotonnier", Vector3.ZERO, 0.0, 1.0, n)
		near.visibility_range_end = PRES
		var far := place("cotonnier_loin", Vector3.ZERO, 0.0, 1.0, n)
		far.visibility_range_begin = PRES
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trees["c%d" % i] = n
		_solid(o.x, o.z, 0.30 * float(o.s))


func _rocks() -> void:
	for i in L.rochers.size():
		var o: Dictionary = L.rochers[i]
		var mi := place("cristal", ground(o.x, o.z), deg_to_rad(float(o.r)), float(o.s))
		crystals["e%d" % i] = mi
		_solid(o.x, o.z, 0.52 * float(o.s))


func _station() -> void:
	var q: Array = L.lieux.quai
	var y := 1.38
	place("quai", Vector3(q[0], y, float(q[1]) + 2.5))
	_floors.append(main.walk.add_floor(q[0], float(q[1]) + 2.5, 7.0, 1.78, 0.0, func(_x: float, _z: float) -> float: return y + 0.16))
	# le train attend le long du quai, porte ouverte ; sa voie s'en va par le ciel
	train = TrainNuages.new()
	add_child(train)
	train.position = Vector3(q[0], y + 0.16, float(q[1]) + 5.22)
	train.rotation.y = PI
	train.build(-1.0)
	_shapes.append(main.walk.add_box(q[0], float(q[1]) + 4.45, 7.4, 0.12))
	for s: float in [-1.0, 1.0]:
		_shapes.append(main.walk.add_box(float(q[0]) + 7.15 * s, float(q[1]) + 2.6, 0.12, 1.9))
	var a: Array = L.lieux.abri
	place("abri", ground(a[0], a[1]), PI)
	for x: float in [-2.55, 2.55]:
		_solid(float(a[0]) + x, float(a[1]) + 0.9, 0.22)
		_solid(float(a[0]) + x, float(a[1]) - 0.9, 0.22)
	place("portique", ground(0.1, 35.4))
	for x: float in [-1.86, 1.86]:
		_solid(0.1 + x, 35.4, 0.24)


func _suns() -> void:
	for id: String in ["soleil_1", "soleil_2", "soleil_3"]:
		var c: Array = L.lieux[id]
		var g := ground(c[0], c[1])
		var bed := place("coussin", g, 0.4 * suns.size(), 1.05)
		_solid(c[0], c[1], 1.45)
		var n := Node3D.new()
		n.position = g + Vector3(0, 1.30, 0)
		add_child(n)
		var asleep := place("soleil_dort", Vector3.ZERO, 0.0, 1.15, n)
		var awake := place("soleil_rit", Vector3.ZERO, 0.0, 1.15, n)
		var rays := place("rayons", Vector3(0, 0, -0.12), 0.0, 1.25, n)
		awake.visible = false
		rays.visible = false
		suns[id] = {"node": n, "dort": asleep, "rit": awake, "rayons": rays, "base": n.position, "haut": 0.0, "lit": bed, "eveil": false}


func wake(id: String, at_once := false) -> void:
	## Un soleil s'éveille : il ouvre les yeux, bâille un grand coup, et monte prendre sa place dans le ciel.
	var s: Dictionary = suns[id]
	s.eveil = true
	s.dort.visible = false
	s.rit.visible = true
	s.rayons.visible = true
	var top := 6.4 if id != "soleil_3" else 7.2
	if at_once:
		s.haut = top
	else:
		s.rayons.scale = Vector3.ONE * 0.05
		var tw := create_tween()
		tw.tween_property(s.rayons, "scale", Vector3.ONE * 1.45, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s.rit, "scale", Vector3.ONE * 1.35, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s.rit, "scale", Vector3.ONE * 1.15, 0.4)
		tw.parallel().tween_property(s.rayons, "scale", Vector3.ONE * 1.25, 0.4)
		tw.tween_method(func(v: float) -> void: s.haut = v, 0.0, top, 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not heart.is_empty():
		_masses()
	main.lights.put("ciel_s" + id.right(1), s.base + Vector3(0, top, 0), Color("#ffe2a0"), 1.5, 11.0, 0.55)


func _heart() -> void:
	var c: Array = L.lieux.coeur
	var g := ground(c[0], c[1])
	place("vasque", g)
	var foam := place("mousse", g)
	_solid(c[0], c[1], 3.05)
	var n := Node3D.new()
	n.position = g + Vector3(0, 2.35, 0)
	add_child(n)
	place("coeur", Vector3.ZERO, 0.0, 1.0, n)
	var a := place("coeur_dort", Vector3.ZERO, 0.0, 1.0, n)
	var b := place("coeur_rit", Vector3.ZERO, 0.0, 1.0, n)
	var crown := place("couronne", Vector3(0, 0, -0.10), 0.0, 1.0, n)
	var ring := place("orbite", Vector3.ZERO, 0.0, 1.0, n)
	b.visible = false
	crown.visible = false
	heart = {"node": n, "dort": a, "rit": b, "couronne": crown, "orbite": ring, "mousse": foam, "base": n.position, "haut": 0.0, "eveil": false}


func wake_heart(at_once := false) -> void:
	heart.eveil = true
	heart.dort.visible = false
	heart.rit.visible = true
	heart.couronne.visible = true
	if at_once:
		heart.haut = 3.4
		heart.node.scale = Vector3.ONE * 1.5
	else:
		heart.couronne.scale = Vector3.ONE * 0.05
		var tw := create_tween()
		tw.tween_property(heart.couronne, "scale", Vector3.ONE * 1.12, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(heart.couronne, "scale", Vector3.ONE, 0.5)
		tw.parallel().tween_property(heart.node, "scale", Vector3.ONE * 1.5, 4.0).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_method(func(v: float) -> void: heart.haut = v, 0.0, 3.4, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	main.lights.put("ciel_coeur", heart.base + Vector3(0, 3.4, 0), Color("#fff0c0"), 2.6, 19.0, 0.8)
	_masses()


func _masses() -> void:
	## Le Grand Soleil et les petits ne bouchent jamais la vue : ils s'en vont quand la caméra les traverse, comme une maison.
	var out: Array[Dictionary] = []
	var list := [[heart, "coeur", 3.05, 0.9, 1.5 if heart.eveil else 1.0, 3.4 if heart.eveil else 0.0]]
	for id: String in suns:
		if not suns[id].eveil:
			list.append([suns[id], "soleil_dort", 1.45, 0.5, 1.15, 0.0])
	for l: Array in list:
		var g := ground(l[0].base.x, l[0].base.z)
		var ball := Modeles.mesh(FICHIER, l[1]).get_aabb()
		var r := maxf(ball.size.x, ball.size.y) * 0.5 * float(l[4])
		var mid: float = l[0].base.y - g.y + float(l[5]) + ball.get_center().y * float(l[4])
		var vol := []
		# éveillé, le Grand Soleil porte sa couronne de rayons : un grand disque plat, debout autour de lui
		var ring := Modeles.mesh(FICHIER, "couronne").get_aabb().size.x * 0.5 * float(l[4]) if is_same(l[0], heart) and heart.eveil else 0.0
		for k in ceili((mid + maxf(r, ring)) / 0.30):
			var y := (k + 0.5) * 0.30
			var wide: float = l[2] if y < float(l[3]) else (sqrt(r * r - (y - mid) * (y - mid)) if absf(y - mid) < r else 0.0)
			var half := sqrt(ring * ring - (y - mid) * (y - mid)) if absf(y - mid) < ring else 0.0
			var row := []
			for a in 16:
				var way := Vector2.from_angle(a / 16.0 * TAU).abs()
				row.append(maxf(wide, minf(half / maxf(way.x, 0.05), 0.35 / maxf(way.y, 0.05))) * 100.0)
			vol.append(row)
		out.append({"vol": vol, "at": g, "cos": 1.0, "sin": 0.0, "large": maxf(float(l[2]), maxf(r, ring)), "noeud": l[0].node})
	_mass = out[0]
	main.batiments.others.assign(out)


func dawn(v: float) -> void:
	## 0 à 1 : les soleils réveillés réchauffent le sol.
	if main.world.nuage_mat:
		main.world.nuage_mat.set_shader_parameter("eveil", v)


func _lake() -> void:
	var c: Array = L.bassin
	var y := float(L.niveau_bassin) + 0.01
	for p: Array in [[2.9, 3.7, 0.86], [4.2, -2.4, 1.1], [-1.6, -4.3, 0.8]]:
		place("nenuphar", Vector3(float(c[0]) + p[0], y, float(c[1]) + p[1]), p[0], p[2])
	# un gué de nénuphars mène au petit soleil, au milieu
	var from := Vector2(30.6, 11.0)
	var to := Vector2(L.lieux.soleil_2[0], L.lieux.soleil_2[1])
	var way := (to - from).normalized()
	var n := 5
	for k in n:
		var q := from + way * (1.0 + k * 1.52)
		place("nenuphar", Vector3(q.x, y, q.y), k * 1.7, 0.86)
	var mid := from + way * (1.0 + (n - 1) * 0.76)
	_floors.append(main.walk.add_floor(mid.x, mid.y, n * 0.76 + 0.45, 0.72, -way.angle(), func(_x: float, _z: float) -> float: return y + 0.17))


func _horizon() -> void:
	## Ce qui flotte au loin tourne tout doucement autour du monde.
	_far = Node3D.new()
	add_child(_far)
	for b: Array in L.ciel:
		var k := int(b[5])
		var mi := place("nuage_loin" if k == 5 else "ilot_%d" % (k - 10), Vector3(b[0], b[1], b[2]), deg_to_rad(b[3]), float(b[4]), _far if k == 5 or Vector2(b[0], b[2]).length() > 50.0 else null)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k > 10:
			mi.set_meta("vole", b[1])
			if k != 13:
				var f := place("chute", Vector3(0.2, 0.0, 0.6), 0.0, 0.8, mi)
				f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bow := place("arc", Vector3(34, -3.0, -58), -0.12)
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var veil := MeshInstance3D.new()
		veil.mesh = _ribbon(150.0 - k * 26.0, 34.0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/voile_aurore.gdshader")
		m.set_shader_parameter("phase", k * 2.7)
		if k == 1:
			m.set_shader_parameter("bas", Color("#7fd8ff"))
			m.set_shader_parameter("haut", Color("#ff9ad8"))
		veil.material_override = m
		veil.position = Vector3(-14.0 + k * 20.0, 17.0 + k * 7.0, -96.0 - k * 14.0)
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.extra_cull_margin = 12.0
		add_child(veil)
	whale = Node3D.new()
	add_child(whale)
	var w := place("baleine", Vector3.ZERO, 0.0, 1.0, whale)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.extra_cull_margin = 3.0


static func _ribbon(l: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 60
	for i in n:
		for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u := float(i + int(q[0])) / n
			st.set_uv(Vector2(u, q[1]))
			st.add_vertex(Vector3((u - 0.5) * l, float(q[1]) * h, 0))
	return st.commit()


func _nest() -> void:
	var c: Array = L.lieux.nid
	place("nid", ground(c[0], c[1]))
	_solid(c[0], c[1], 0.62)
	main.lights.put("ciel_nid", ground(c[0], c[1]) + Vector3(0, 0.9, 0), Color("#a8d8ff"), 1.2, 4.5, 0.0)
	cushion = place("coussin", ground(L.lieux.coussin[0], L.lieux.coussin[1]), 0.0, 1.25)


func show_baby(on: bool) -> void:
	if baby:
		baby.queue_free()
		baby = null
	if not on:
		return
	var c: Array = L.lieux.nid
	baby = Node3D.new()
	baby.position = ground(c[0], c[1]) + Vector3(0, 0.62, 0)
	_baby_at = baby.position
	_baby_moves = false
	add_child(baby)
	place("baleineau", Vector3.ZERO, 0.0, 1.0, baby)


func move_baby(from: Vector3, to: Vector3, time: float) -> void:
	## Il plonge dans le coton, et ressort un peu plus loin.
	_baby_moves = true
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if baby:
			baby.position = from + Vector3(0, sin(k * PI) * 0.5 - k * k * 1.6, 0)
			baby.scale = Vector3.ONE * (1.0 - k * 0.8), 0.0, 1.0, time * 0.45)
	tw.tween_callback(func() -> void: main.fx.burst("coton", from, 10))
	tw.tween_interval(time * 0.12)
	tw.tween_callback(func() -> void: main.fx.burst("coton", to, 10))
	tw.tween_method(func(k: float) -> void:
		if baby:
			baby.position = to + Vector3(0, (1.0 - k) * -0.8 + sin(k * PI) * 0.4, 0)
			baby.scale = Vector3.ONE * lerpf(0.2, 1.0, k), 0.0, 1.0, time * 0.43)
	tw.tween_callback(func() -> void:
		_baby_at = to
		_baby_moves = false)


func call_whale(p: Vector3, time: float) -> void:
	## La grande baleine quitte sa ronde et passe tout près, le temps d'un regard.
	_whale_call = [p, 0.0, time]


func _motes() -> void:
	## Des poussières d'or qui montent, partout où l'on va.
	_dust = CPUParticles3D.new()
	_dust.amount = 34 if int(Settings.get_v("quality")) > 0 else 14
	_dust.lifetime = 6.0
	_dust.preprocess = 6.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(11, 1.2, 9)
	_dust.direction = Vector3.UP
	_dust.spread = 30.0
	_dust.gravity = Vector3(0.05, 0.03, 0)
	_dust.initial_velocity_min = 0.10
	_dust.initial_velocity_max = 0.34
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.3
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0))
	fade.add_point(Vector2(0.25, 1))
	fade.add_point(Vector2(0.75, 1))
	fade.add_point(Vector2(1, 0))
	_dust.scale_amount_curve = fade
	var tints := Gradient.new()
	tints.colors = PackedColorArray([Color("#fff2b8"), Color("#ffd0e6"), Color("#c8e6ff")])
	tints.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_dust.color_initial_ramp = tints
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.075)
	_dust.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = preload("res://assets/textures/p_doux.png")
	_dust.material_override = m
	_dust.local_coords = false
	add_child(_dust)


# --- à chaque image ----------------------------------------------------------------------------------------------------------------

func whale_at(t: float) -> Vector3:
	## La baleine fait le tour du monde ; la nuit, elle passe bas au-dessus de l'îlot oublié.
	var c: Array = L.lieux.nid
	var p := Vector3(cos(t) * 58.0, 11.0 + sin(t * 3.0) * 2.4, sin(t) * 50.0 - 4.0)
	if night():
		var k := smoothstep(0.55, 0.0, absf(angle_difference(t, atan2(float(c[1]) + 4.0, float(c[0])))))
		p = p.lerp(Vector3(float(c[0]) - 6.0, 7.6, float(c[1]) - 5.0) + (p - Vector3(float(c[0]), p.y, float(c[1]))) * 0.55, k * 0.8)
	return p


func _process(delta: float) -> void:
	if main == null or main.world == null:
		return
	_t += delta
	var who := main.player.global_position
	_dust.global_position = who + Vector3(0, 0.6, -1.5)
	_far.rotation.y = _t * 0.0016
	var eye := main.cam.cam.global_position
	for id: String in suns:
		var s: Dictionary = suns[id]
		var n: Node3D = s.node
		if s.eveil:
			n.position = s.base + Vector3(sin(_t * 0.5) * 0.25, float(s.haut) + sin(_t * 0.9 + s.base.x) * 0.22, 0)
			s.rayons.rotation.z = _t * 0.25
		else:
			var br := 1.0 + sin(_t * 1.5 + s.base.x) * 0.030
			s.dort.scale = Vector3(1.15 / sqrt(br), 1.15 * br, 1.15 / sqrt(br))
		n.rotation.y = lerp_angle(n.rotation.y, clampf(atan2(eye.x - n.position.x, eye.z - n.position.z), -1.1, 1.1), 1.0 - exp(-delta * 1.5))
	var h: Node3D = heart.node
	h.position = heart.base + Vector3(0, float(heart.haut) + sin(_t * 0.8) * (0.16 if heart.eveil else 0.05), 0)
	h.rotation.y = lerp_angle(h.rotation.y, clampf(atan2(eye.x - h.position.x, eye.z - h.position.z), -1.2, 1.2) if heart.eveil else 0.0, 1.0 - exp(-delta * 1.2))
	if not _mass.is_empty():
		_mass.cos = cos(h.rotation.y)
		_mass.sin = sin(h.rotation.y)
	heart.orbite.rotation.y = _t * (0.5 if heart.eveil else 0.10)
	heart.couronne.rotation.z = _t * 0.12
	# la baleine
	var a := _t * TAU / 210.0 + 2.0
	var p := whale_at(a)
	var ahead := whale_at(a + 0.03) - p
	if not _whale_call.is_empty():
		_whale_call[1] += delta
		var u := clampf(float(_whale_call[1]) / float(_whale_call[2]), 0.0, 1.0)
		var o: Vector3 = _whale_call[0]
		p = o + Vector3(lerpf(-26.0, 26.0, u), sin(u * PI) * -1.2, 0)
		ahead = Vector3(1, cos(u * PI) * -0.12, 0.05)
		if u >= 1.0:
			_whale_call = []
	whale.position = p
	whale.rotation.y = atan2(ahead.x, ahead.z)
	whale.rotation.x = clampf(-ahead.y * 0.25, -0.35, 0.35)
	if baby and not _baby_moves:
		baby.position = _baby_at + Vector3(0, sin(_t * 2.1) * 0.07, 0)
		baby.rotation.y = lerp_angle(baby.rotation.y, atan2(who.x - baby.position.x, who.z - baby.position.z), 1.0 - exp(-delta * 3.0))
	# les marches de brume : la nuit, ou tant que l'on est de l'autre côté
	var far_side: bool = Vector2(who.x, who.z).distance_to(Vector2(L.lieux.nid[0], L.lieux.nid[1])) < 9.0 or main.walk.floor_at(who.x, who.z) > -100.0 and Vector2(who.x, who.z).distance_to(hidden_floor.c) < float(hidden_floor.hw) + 1.0
	var want := 1.0 if night() or far_side else 0.0
	open_steps(want > 0.5)
	var v := move_toward(maxf(_shown, 0.0), want, delta * 0.8)
	if v != _shown:
		_shown = v
		for s in steps:
			s.visible = v > 0.01
		_step_mat.set_shader_parameter("force", v)
