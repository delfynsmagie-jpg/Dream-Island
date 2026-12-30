class_name LieuAbysses
extends LieuSpecial
## Les abysses, sous le petit bateau : un jardin de corail, une forêt de varech, une plaine où tout ce qui vit fait sa propre lumière,
## et, trente mètres plus bas, le temple englouti. Le relief vient de data/abysses.json, le même que celui des modèles.
## Ici, il n'y a que le lieu ; l'air que l'on a, ce que l'on ramasse et le retour à la surface sont dans Abysses.

const NAGE := 1.25                   ## on nage à cette hauteur au-dessus du fond
const SURFACE := 8.5
const VUE := 50.0                    ## au-delà, l'eau a tout caché
const TRANCHE := 22.0                ## les plantes sont dessinées par bandes de cette longueur
const COURANT := 1.7                 ## à cette distance d'une cheminée, on respire ses bulles
## [identifiant, nom, à partir de quelle ligne on y est, icône]
const ZONES := [["corail", "Le jardin de corail", 99.0], ["varech", "La forêt de varech", -28.0], ["plaine", "La plaine des lanternes", -58.0], ["temple", "Le temple englouti", -86.0]]
const CORAUX := ["#ff8fa8", "#ffb27a", "#ffd97a", "#c79bff", "#8fd8ff", "#ff9ae0", "#9af0d0"]
const VERTS := ["#ffffff", "#e4f2d0", "#d0ecd8", "#f4eec4"]
const TEINTES := {"corail_cerf": CORAUX, "corail_eventail": CORAUX, "corail_tubes": CORAUX, "corail_cerveau": CORAUX, "varech": VERTS, "varech_2": VERTS, "touffe": VERTS}
const LAMPES := {"lanternes": Color("#6ff0e6"), "lanternes_v": Color("#b99aff")}
const RAYONS := [[-6.0, -1.0], [5.0, -6.0], [-10.0, -11.0], [8.0, -14.0], [0.0, -19.0], [-13.0, -25.0], [6.0, -27.0], [-9.0, -36.0], [2.0, -40.0]]
const BANCS := [[4.0, -8.0, 3.0, 2.6, "#ffd45e"], [-10.0, -16.0, 3.6, 2.2, "#8fe8ff"], [-14.0, -38.0, 4.6, 3.4, "#ff9a6a"], [10.0, -52.0, 3.4, 3.0, "#d9a8ff"], [2.0, -74.0, 4.4, 3.2, "#7ff0e0"]]

static var _data := {}

var sol := AbysseWalk.new()
var plan_ := {}
var vents: Array[Vector3] = []       ## le haut de chaque cheminée : on y reprend de l'air
var clams: Array = []                ## [valve du haut, perle, interaction, décalage, ouverte]
var finds := {}                      ## numéro -> [nœud, interaction, objet]
var porte: Node3D
var coffre: Node3D
var ouverture := 0.0                 ## la porte ronde roule sur le côté, de 0 à 1

var _night := 0.0
var _t := 0.0
var _jellies: Array = []
var _schools: Array = []
var _wander: Array = []
var _lamp: OmniLight3D
var _floor_mats: Array[ShaderMaterial] = []
var _rays: Array[ShaderMaterial] = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Db.read_json("res://data/abysses.json")
	return _data


func _place() -> void:
	outdoors = true
	view = [7.4, 0.36]
	plan_ = data()
	sol.origin = Vector2(ORIGIN.x, ORIGIN.z)
	sol.read(plan_)
	walk = sol
	door = _w(Vector2(plan_.depart[0], plan_.depart[1]))
	_ground()
	_plants()
	_rocks()
	_vents()
	_wreck()
	_whale()
	_temple()
	_oysters()
	_beasts()
	_water()


func frame(cam: CameraRig) -> void:
	super(cam)
	cam.ground = func(x: float, z: float) -> float: return sol.height(x, z)      # la caméra passe au-dessus des rochers


func depth_at(p: Vector2) -> float:
	## Hauteur du fond à cet endroit, mesuré depuis l'entrée du lieu (0 en haut, -30 au temple).
	return sol.height(ORIGIN.x + p.x, ORIGIN.z + p.y)


func on_floor(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, depth_at(Vector2(x, z)) + up, z)


func zone_at(p: Vector2) -> int:
	var k := 0
	for i in ZONES.size():
		if p.y < float(ZONES[i][2]):
			k = i
	return k


func arrival(from: String) -> Array:
	if from == "temple":
		return [_w(Vector2(plan_.temple[0], float(plan_.temple[1]) + 6.2)), Vector2(0, 1)]
	return [door, Vector2(0, -1)]


# --- la lumière, de plus en plus rare ---------------------------------------------------------------------------------------------------

const JOUR := [
	{"y": 2.0, "ciel": Color("#a8e6f4"), "sol": Color("#5fb0c4"), "bord": Color("#eaffff"), "soleil": Color("#e6fbff"), "force": 0.95, "fond": Color("#37a9cb"), "b0": 7.0, "b1": 47.0},
	{"y": -9.0, "ciel": Color("#7cc4e2"), "sol": Color("#3a7f9f"), "bord": Color("#cdf4ff"), "soleil": Color("#c4ecff"), "force": 0.72, "fond": Color("#1c78a6"), "b0": 6.0, "b1": 43.0},
	{"y": -17.0, "ciel": Color("#6590cc"), "sol": Color("#2f4f86"), "bord": Color("#a8d8ff"), "soleil": Color("#a2ccff"), "force": 0.50, "fond": Color("#133f7a"), "b0": 5.0, "b1": 38.0},
	{"y": -29.0, "ciel": Color("#6678c4"), "sol": Color("#33407c"), "bord": Color("#8fd4ff"), "soleil": Color("#8fa8ff"), "force": 0.34, "fond": Color("#0a1440"), "b0": 4.0, "b1": 36.0},
]


func mood() -> Dictionary:
	## Les couleurs de l'endroit où l'on est : bleu clair sous la surface, presque nuit tout en bas.
	var y := 0.0
	if is_instance_valid(viewer) and viewer.is_inside_tree() and viewer.global_position.x > ORIGIN.x - 100.0:
		y = minf(viewer.global_position.y - NAGE, 2.0)
	var a: Dictionary = JOUR[0]
	var b: Dictionary = JOUR[0]
	for k in range(1, JOUR.size()):
		if y <= float(JOUR[k - 1].y):
			a = JOUR[k - 1]
			b = JOUR[k]
	var u := clampf(inverse_lerp(float(a.y), float(b.y), y), 0.0, 1.0) if a != b else 0.0
	var dim := 1.0 - 0.42 * _night * clampf(1.0 + y / 22.0, 0.0, 1.0)      # la nuit se voit surtout près de la surface
	var m := {"nuit": 1.0, "dir": Vector3(-0.22, 0.94, 0.26), "force": lerpf(a.force, b.force, u) * dim}
	for k: String in ["ciel", "sol", "bord", "soleil", "fond"]:
		var c: Color = (a[k] as Color).lerp(b[k], u)
		m[k] = Color(c.r * dim, c.g * dim, c.b * lerpf(1.0, dim, 0.7)) if k in ["ciel", "sol", "fond"] else c
	m["brume"] = [lerpf(a.b0, b.b0, u), lerpf(a.b1, b.b1, u), m.fond, 1.0]
	return m


func apply(night: float, _sky: Color) -> void:
	_night = night
	for f in _floor_mats:
		f.set_shader_parameter("jour", 1.0 - 0.75 * night)
	for r in _rays:
		r.set_shader_parameter("force", 0.20 * (1.0 - 0.7 * night))


# --- le décor ------------------------------------------------------------------------------------------------------------------------------

func _ground() -> void:
	for k in 4:
		var mi := show_mesh("abysses", "fond_%d" % (k + 1), Vector3.ZERO, 0.0, {}, false)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/abysse_sol.gdshader")
		m.set_shader_parameter("vagues", preload("res://assets/textures/eau_vagues.png"))
		mi.material_override = m
		_floor_mats.append(m)


func _tr(q: Array, k := 1.0, sink := 0.05) -> Transform3D:
	var s := float(q[3]) * k
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))).scaled(Vector3.ONE * s), on_floor(q[0], q[1], -sink))


func _crowd(n: String, list: Array, mat: Material, tints: Array, shade: bool) -> void:
	## Beaucoup de fois la même chose, d'un seul dessin par bande de vingt mètres.
	var bands := {}
	for q: Array in list:
		(bands.get_or_add(floori(float(q[1]) / TRANCHE), []) as Array).append(q)
	for b: int in bands:
		var l: Array = bands[b]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not tints.is_empty()
		mm.mesh = Modeles.mesh("abysses", n)
		mm.instance_count = l.size()
		var mid := Vector3.ZERO
		for q: Array in l:
			mid += on_floor(q[0], q[1]) / l.size()
		for i in l.size():
			var t := _tr(l[i])
			t.origin -= mid
			mm.set_instance_transform(i, t)
			if mm.use_colors:
				mm.set_instance_color(i, Color(tints[(i * 5 + b * 3 + n.length()) % tints.size()]))
		var mi := MultiMeshInstance3D.new()
		mi.name = n
		mi.multimesh = mm
		mi.position = mid
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = VUE + 14.0
		add_child(mi)


func _plants() -> void:
	var soft := {}
	for n: String in plan_.plantes:
		var flex: float = {"varech": 0.030, "varech_2": 0.042, "touffe": 0.30, "anemone": 0.12, "lanternes": 0.045, "lanternes_v": 0.045, "corail_eventail": 0.020}.get(n, 0.0)
		if not soft.has(flex):
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/abysse_plante.gdshader")
			m.set_shader_parameter("lueur_jour", 1.0)
			m.set_shader_parameter("souplesse", flex)
			m.set_shader_parameter("teinte_a", Color.WHITE if n != "anemone" else Color("#ff8fb0"))
			m.set_shader_parameter("teinte_b", Color("#8f6fd8"))
			soft[flex] = m
		_crowd(n, plan_.plantes[n], soft[flex], TEINTES.get(n, []), false)
		if LAMPES.has(n):
			for i in plan_.plantes[n].size():
				var q: Array = plan_.plantes[n][i]
				lights.put("%s%d" % [n, i], ORIGIN + on_floor(q[0], q[1], 1.3 * float(q[3])), LAMPES[n], 1.5, 6.5)


func _rocks() -> void:
	var m := neon()
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	for n: String in plan_.roches:
		_crowd(n, plan_.roches[n], m, [], true)
		for q: Array in plan_.roches[n]:
			walk.add_circle(P.x + float(q[0]), P.y + float(q[1]), float({"rocher_1": 0.80, "rocher_2": 1.55, "rocher_3": 0.42, "rocher_noir": 1.05}[n]) * float(q[3]))
	var a: Array = plan_.arche
	show_mesh("abysses", "arche_roche", on_floor(a[0], a[1], -0.3), 0.16)
	for x: float in [-3.6, 3.6]:
		var c := Vector2(x, 0).rotated(-0.16)
		walk.add_circle(P.x + float(a[0]) + c.x, P.y + float(a[1]) + c.y, 1.35)


func _vents() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 5
	for i in plan_.vents.size():
		var q: Array = plan_.vents[i]
		var at := on_floor(q[0], q[1], -0.08)
		show_mesh("abysses", "cheminee", at, i * 1.3)
		walk.add_circle(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.62)
		vents.append(at + Vector3(0, 2.5, 0))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = ball
		mm.instance_count = 34
		for k in 34:
			var a := k * 2.4
			mm.set_instance_transform(k, Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (0.05 + 0.17 * sqrt(k / 34.0))))
			mm.set_instance_custom_data(k, Color(fposmod(k * 0.618, 1.0), fposmod(k * 0.37, 1.0), 0.6 + 0.4 * fposmod(k * 0.77, 1.0), 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = at + Vector3(0, 2.4, 0)
		mi.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 12, 4))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bulles.gdshader")
		mi.material_override = m
		add_child(mi)
		lights.put("vent%d" % i, ORIGIN + at + Vector3(0, 3.1, 0), Color("#ffc890"), 1.3, 6.0)


func _wreck() -> void:
	## La Belle-Aurore avait une petite sœur. Elle dort dans la forêt de varech, avec son coffre.
	var e: Array = plan_.epave
	var ship := show_mesh("mer", "epave", on_floor(e[0], e[1], -0.35), 0.55, {"teinte_a": Color("#d9506a"), "teinte_b": Color("#e9d3a6"), "teinte_c": Color("#8a5a44")})
	ship.scale = Vector3.ONE * 1.55
	var P := Vector2(ORIGIN.x + float(e[0]), ORIGIN.z + float(e[1]))
	for x: float in [-4.2, -2.4, -0.6, 1.2, 3.0]:
		var c := Vector2(x, 0).rotated(-0.55)
		walk.add_circle(P.x + c.x, P.y + c.y, 1.75)
	var b := Vector2(0.6, 3.3).rotated(-0.55)
	coffre = show_mesh("temple", "coffre", on_floor(float(e[0]) + b.x, float(e[1]) + b.y, -0.04), 0.35)
	var l := show_mesh("temple", "couvercle", Vector3(0, 0.46, -0.32))
	l.name = "Couvercle"
	l.reparent(coffre, false)
	walk.add_circle(P.x + b.x, P.y + b.y, 0.55)
	inter.add(Interactable.make("abysse_epave", ORIGIN + coffre.position + Vector3(0, 0.9, 0), 1.9, "Ouvrir le coffre", "coffre", {}, 2))
	lights.put("epave", ORIGIN + coffre.position + Vector3(0.6, 1.8, 0.8), Color("#ffd98a"), 1.2, 6.0)


func _whale() -> void:
	## Une très vieille baleine. On passe entre ses côtes.
	var b: Array = plan_.baleine
	var yaw := 0.9
	var at := on_floor(b[0], b[1], -0.1)
	show_mesh("abysses", "cotes", at, yaw)
	var P := Vector2(ORIGIN.x + at.x, ORIGIN.z + at.z)
	var put := func(x: float, z: float, r: float) -> void:
		var c := Vector2(x, z).rotated(-yaw)
		walk.add_circle(P.x + c.x, P.y + c.y, r)
	put.call(-7.6, 0.0, 1.35)
	put.call(-6.4, 0.0, 1.10)
	for i in 9:
		var h := 1.2 + 2.3 * sin((i + 1.2) / 10.4 * PI)
		for s: float in [-1.0, 1.0]:
			put.call(-4.32 + i * 1.12, s * h * 0.92, 0.24)
	lights.put("baleine", ORIGIN + at + Vector3(0, 1.6, 0), Color("#b99aff"), 1.4, 8.0)


func _temple() -> void:
	var t: Array = plan_.temple
	var at := on_floor(t[0], t[1], -0.05)
	show_mesh("abysses", "temple_facade", at)
	porte = show_mesh("abysses", "porte_ronde", at + Vector3(0, 2.78, -1.02))
	var P := Vector2(ORIGIN.x + at.x, ORIGIN.z + at.z)
	for k in 3:
		var h := at.y + 0.34 * (k + 1)
		walk.add_floor(P.x, P.y - 0.4 * k, 6.5 - 0.55 * k, 3.5 - 0.55 * k, 0.0, func(_x: float, _z: float) -> float: return h)
	walk.add_box(P.x, P.y - 1.7, 5.6, 0.62)
	for x: float in [-4.6, -2.75, 2.75, 4.6]:
		walk.add_circle(P.x + x, P.y + 0.9, 0.52)
	walk.add_circle(P.x - 5.9, P.y + 2.9, 0.52)
	walk.add_box(P.x + 4.6, P.y + 3.1, 1.35, 0.45)
	for s: float in [-1.0, 1.0]:
		walk.add_circle(P.x + s * 3.7, P.y + 3.1, 0.60)
	var i := Interactable.make("abysse_temple", ORIGIN + at + Vector3(0, 1.9, 0.7), 2.5, "Entrer dans le temple", "porte", {}, 3)
	i.stand = P + Vector2(0, 0.9)
	inter.add(i)
	lights.put("temple", ORIGIN + at + Vector3(0, 3.0, 1.6), Color("#8ff4ff"), 2.0, 10.0)
	for s: float in [-1.0, 1.0]:
		lights.put("fronton%d" % int(s), ORIGIN + at + Vector3(s * 3.8, 2.4, 4.6), Color("#7fe8ff"), 1.3, 7.0)
	# l'allée : deux gardiens de pierre, et des colonnes que l'on n'a jamais relevées
	for q: Array in [["hippocampe", -4.4, 10.5, 0.5, 0.62], ["hippocampe", 4.4, 10.5, -0.5, 0.62], ["colonne", -7.6, 7.4, 0.3, 0.52], ["colonne_cassee", 7.8, 8.2, 1.0, 0.52], ["colonne_cassee", -5.0, 15.4, 0.4, 0.52], ["colonne", 6.4, 14.2, 0.0, 0.52]]:
		var x := float(t[0]) + float(q[1])
		var z := float(t[1]) + float(q[2])
		show_mesh("abysses", q[0], on_floor(x, z, -0.10), q[3])
		walk.add_circle(ORIGIN.x + x, ORIGIN.z + z, q[4])


func _oysters() -> void:
	for k in plan_.huitres.size():
		var q: Array = plan_.huitres[k]
		var at := on_floor(q[0], q[1], 0.16)
		var yaw := deg_to_rad(float(q[2]))
		var low := show_mesh("abysses", "huitre", at, yaw, {}, true)
		low.scale = Vector3.ONE * 1.35
		var up := show_mesh("abysses", "huitre_haut", Vector3.ZERO, 0.0, {}, true)
		up.reparent(low, false)
		var pearl := show_mesh("abysses", "perle_geante", Vector3(0, 0.20, 0.60))
		pearl.reparent(low, false)
		pearl.visible = false
		var c := at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.70)
		walk.add_circle(ORIGIN.x + c.x, ORIGIN.z + c.z, 0.62)
		var i := Interactable.make("abysse_huitre", ORIGIN + c + Vector3(0, 0.8, 0), 2.0, "Prendre la perle", "main", {"n": k}, 2)
		i.enabled = false
		inter.add(i)
		clams.append([up, pearl, i, k * 1.7, 0.0])


func _beasts() -> void:
	var ghost := neon({"teinte_a": Color("#c7a8ff")})
	var pink := neon({"teinte_a": Color("#ff9ad0")})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 13:
		var z := rng.randf_range(-96.0, -50.0)
		var x := 7.0 * sin((z + 10.0) / 19.0) + rng.randf_range(-14.0, 14.0)
		var j := show_mesh("abysses", "meduse", Vector3.ZERO, 0.0, {}, false)
		j.material_override = ghost if k % 2 else pink
		var base := on_floor(x, z, rng.randf_range(2.6, 5.6))
		j.position = base
		j.visibility_range_end = VUE
		_jellies.append([j, base, rng.randf() * TAU, rng.randf_range(0.8, 1.7), 0.0])
		if k < 7:
			lights.put("meduse%d" % k, ORIGIN + base, Color("#d0a8ff") if k % 2 else Color("#ff9ad0"), 1.1, 5.5)
	for q: Array in BANCS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("abysses", "petit_poisson")
		mm.instance_count = 26
		for i in 26:
			var a := i * 2.4
			var r := float(q[2]) * (0.72 + 0.28 * sin(i * 1.7))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a + PI * 0.5 + PI).scaled(Vector3.ONE * (1.0 + 0.5 * fposmod(i * 0.37, 1.0))), Vector3(cos(a) * r, sin(i * 2.9) * 0.7, -sin(a) * r)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/abysse_plante.gdshader")
		m.set_shader_parameter("lueur_jour", 1.0)
		m.set_shader_parameter("souplesse", 0.0)
		m.set_shader_parameter("ecart", 0.0)
		m.set_shader_parameter("teinte_a", Color(q[4]))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = on_floor(q[0], q[1], q[3])
		mi.visibility_range_end = VUE
		add_child(mi)
		_schools.append(mi)
	for q: Array in [[4.0, -68.0, 6.5, 2.0], [-6.0, -89.0, 7.0, 2.4], [14.0, -82.0, 5.0, 2.2]]:
		var b := show_mesh("abysses", "baudroie", Vector3.ZERO, 0.0, {}, false)
		b.visibility_range_end = VUE
		b.scale = Vector3.ONE * 1.25
		var key := "baudroie%d" % _wander.size()
		lights.put(key, ORIGIN, Color("#ffe58f"), 1.5, 6.5)
		_wander.append([b, Vector2(q[0], q[1]), float(q[2]), float(q[3]), randf() * TAU, key, 0.0])


func _water() -> void:
	var top := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(110, 90)
	top.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/abysse_surface.gdshader")
	m.set_shader_parameter("vagues", preload("res://assets/textures/eau_vagues.png"))
	top.material_override = m
	top.position = Vector3(0, SURFACE, -16.0)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(top)
	for q: Array in RAYONS:
		var r := show_mesh("abysses", "rayon", Vector3(q[0], SURFACE, q[1]), float(q[0]), {}, false)
		r.rotation.z = 0.20
		r.rotation.x = -0.14
		var rm := ShaderMaterial.new()
		rm.shader = preload("res://shaders/abysse_rayon.gdshader")
		r.material_override = rm
		_rays.append(rm)
	# la chaîne et l'ancre de son bateau : c'est par là que l'on est descendu
	var line := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.035
	cm.height = 9.4
	cm.radial_segments = 6
	line.mesh = cm
	var rope := StandardMaterial3D.new()
	rope.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rope.albedo_color = Color("#c9bb94")
	line.material_override = rope
	var at := on_floor(1.9, 4.4)
	line.position = at + Vector3(0, 4.6, 0)
	add_child(line)
	walk.add_circle(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.30)
	var i := Interactable.make("abysse_ancre", ORIGIN + at + Vector3(0, 1.2, 0), 2.2, "Remonter au bateau", "haut", {}, 1)
	inter.add(i)
	# les points clairs qui dérivent partout dans l'eau
	var quad := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 240:
		var c := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		for u: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3(u.x, u.y, k * 0.01))
			uv.append(u)
			col.append(c)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = col
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var dust := MeshInstance3D.new()
	dust.mesh = quad
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://shaders/plancton.gdshader")
	dust.material_override = dm
	dust.custom_aabb = AABB(Vector3(-400, -400, -400), Vector3(800, 800, 800))
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("#fff2d0")
	_lamp.omni_range = 9.0
	_lamp.omni_attenuation = 1.1
	_lamp.light_energy = 0.0
	add_child(_lamp)


# --- ce que l'on ramasse -----------------------------------------------------------------------------------------------------------------

func fill(list: Array) -> void:
	## [numéro, objet, x, z] : pose les trouvailles de cette demi-heure.
	for f: Array in finds.values():
		f[0].queue_free()
		inter.remove(f[1])
	finds.clear()
	for q: Array in list:
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.item(q[1])
		mi.material_override = neon()
		mi.position = on_floor(q[2], q[3], 0.06)
		mi.rotation.y = float(q[0]) * 1.3
		mi.scale = Vector3.ONE * 2.9
		mi.visibility_range_end = VUE
		add_child(mi)
		var i := inter.add(Interactable.make("abysse_prise", ORIGIN + mi.position + Vector3(0, 0.9, 0), 1.65, "Ramasser", "main", {"n": q[0], "id": q[1]}, 1))
		finds[q[0]] = [mi, i, q[1]]


func take(n: int, to: Node3D) -> void:
	if not finds.has(n):
		return
	var f: Array = finds[n]
	finds.erase(n)
	inter.remove(f[1])
	var mi: MeshInstance3D = f[0]
	var from := mi.global_position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(to) and is_instance_valid(mi):
			mi.global_position = from.lerp(to.global_position + Vector3(0, 0.35, 0), k) + Vector3(0, sin(k * PI) * 0.7, 0)
			mi.scale = Vector3.ONE * lerpf(2.9, 0.5, k), 0.0, 1.0, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(mi.queue_free)


func pearls(list: Array) -> void:
	## Les huîtres qui ont encore leur perle.
	for k in clams.size():
		(clams[k][1] as Node3D).visible = k in list


func open_chest(now := false) -> void:
	var l: Node3D = coffre.get_node("Couvercle")
	if now:
		l.rotation.x = -1.9
		return
	var tw := create_tween()
	tw.tween_property(l, "rotation:x", -1.9, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shy(p: Vector3, wide: float) -> float:
	## De 0 à 1 : cette bête passe-t-elle entre le regard et le nageur ? Elle s'écarte alors poliment vers le haut.
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return 0.0
	var a := eye.global_position - ORIGIN
	var b := viewer.global_position - ORIGIN + Vector3(0, 0.6, 0)
	var way := b - a
	var k := clampf((p - a).dot(way) / maxf(way.length_squared(), 0.01), -0.25, 1.05)
	return 1.0 - smoothstep(wide, wide + 1.8, p.distance_to(a + way * k))


func bubbles(p: Vector3) -> bool:
	## Respire-t-on ici les bulles d'une cheminée ? « p » : dans le monde.
	var q := p - ORIGIN
	return vents.any(func(v: Vector3) -> bool: return Vector2(v.x - q.x, v.z - q.z).length() < COURANT and q.y > v.y - 3.2 and q.y < v.y + 5.0)


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(viewer):
		return
	var at := viewer.global_position - ORIGIN
	_lamp.position = at + Vector3(0, 1.6, 0.4)
	_lamp.light_energy = lerpf(_lamp.light_energy, 1.5 * smoothstep(-6.0, -17.0, at.y), 1.0 - exp(-delta * 2.0))
	for j: Array in _jellies:
		var n: Node3D = j[0]
		var p := _t * float(j[3]) + float(j[2])
		var beat := pow(maxf(0.0, sin(p * 1.6)), 2.0)
		var to := (j[1] as Vector3) + Vector3(sin(p * 0.21) * 1.6, sin(p * 0.33) * 0.8 + beat * 0.16, cos(p * 0.17) * 1.6)
		j[4] = lerpf(j[4], _shy(to, 1.3), 1.0 - exp(-delta * 2.2))
		n.position = to + Vector3(0, 3.6 * float(j[4]), 0)
		n.scale = Vector3(1.0 + 0.16 * beat, 1.0 - 0.14 * beat, 1.0 + 0.16 * beat) * 1.15
	for k in _schools.size():
		var s: Node3D = _schools[k]
		s.rotation.y = _t * (0.34 + 0.05 * k) * (1.0 if k % 2 else -1.0)
		s.position.y += sin(_t * 0.6 + k) * 0.10 * delta
	for w: Array in _wander:
		var a := _t * 0.16 + float(w[4])
		var c: Vector2 = w[1] + Vector2(cos(a), sin(a)) * float(w[2])
		var to := on_floor(c.x, c.y, float(w[3]) + 0.3 * sin(_t * 0.9 + a))
		var b: Node3D = w[0]
		w[6] = lerpf(w[6], _shy(to, 1.9), 1.0 - exp(-delta * 1.8))
		to.y += 4.2 * float(w[6])
		b.position = to if b.position == Vector3.ZERO else Vector3(to.x, lerpf(b.position.y, to.y, 1.0 - exp(-delta * 2.4)), to.z)
		b.rotation.y = -a
		lights.move(w[5], ORIGIN + b.position + b.basis * Vector3(0, 0.55, 0.95))
	for c: Array in clams:
		var p := fposmod(_t + float(c[3]), 8.0)      # cinq secondes ouverte, trois fermée
		var goal := smoothstep(0.0, 0.8, p) * (1.0 - smoothstep(5.0, 5.35, p))
		c[4] = goal
		(c[0] as Node3D).rotation.x = -goal * 0.95
		(c[2] as Interactable).enabled = (c[1] as Node3D).visible and goal > 0.55
	porte.position.x = float(plan_.temple[0]) + 3.0 * ouverture
	porte.rotation.z = -ouverture * 3.0 / 1.6
