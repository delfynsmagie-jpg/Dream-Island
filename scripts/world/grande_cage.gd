class_name GrandeCage
extends LieuSpecial
## La grande cage, sous le vaisseau de minuit : une plateforme dans les étoiles, des barreaux qui brillent, une machine à échanger.

const RAYON := 12.3
const FORCE := 0.55                  ## éclat du rayon, sur ce fond déjà lumineux
const MACHINE := Vector3(0, 0, -11.0)
const ZOUF := Vector3(2.35, 0, -10.2)

var ship: Node3D
var beam: MeshInstance3D             ## le rayon qui nous dépose et nous reprend
var machine: MeshInstance3D

var _t := 0.0
var _planets: Array[Node3D] = []


func mood() -> Dictionary:
	return {"ciel": Color("#9a92e6"), "sol": Color("#4d4190"), "bord": Color("#b9a8ff"), "soleil": Color("#d3d8ff"), "force": 0.74, "fond": Color("#17103c"), "dir": Vector3(-0.35, 0.80, 0.50)}


func _place() -> void:
	view = [8.6, 0.62]
	rx = RAYON
	rz = RAYON
	haut = 10.0
	front = RAYON
	walk.origin = Vector2(ORIGIN.x, ORIGIN.z)
	walk.rx = RAYON
	walk.rz = RAYON
	walk.front = RAYON
	door = _w(Vector2(0, 0.4))
	show_mesh("cage", "sol", Vector3.ZERO, 0.0, {}, false)
	show_mesh("cage", "anneaux", Vector3.ZERO, 0.0, {}, false)
	# les barreaux, sauf du côté d'où l'on regarde
	var spots := []
	for k in 28:
		var a := k * TAU / 28.0
		if sin(a) < 0.36:
			spots.append(a)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("cage", "barreau")
	mm.instance_count = spots.size()
	for k in spots.size():
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, -float(spots[k])), Vector3.ZERO))
	var bars := MultiMeshInstance3D.new()
	bars.multimesh = mm
	bars.material_override = neon()
	bars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bars)
	machine = show_mesh("cage", "machine", MACHINE)
	walk.add_circle(ORIGIN.x + MACHINE.x, ORIGIN.z + MACHINE.z, 1.05)
	ship = Node3D.new()
	add_child(ship)
	ship.position = Vector3(0, 15.6, -3.0)
	var hull := show_mesh("cage", "vaisseau", Vector3.ZERO, 0.0, {}, false)
	hull.reparent(ship, false)
	ship.add_child(glass())
	beam = MeshInstance3D.new()
	beam.mesh = Modeles.mesh("cage", "colonne")
	beam.material_override = light(Color("#8fd8ff"), FORCE)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.scale = Vector3(0.9, 0.62, 0.9)
	beam.position = Vector3(0, 0.02, 0.4)
	beam.visible = false
	add_child(beam)
	dome({"zenith": Color("#120c36"), "horizon": Color("#3a2470"), "lueur": Color(0.95, 0.45, 0.80, 0.55), "nuage_clair": Color("#7d57c4"), "nuage_ombre": Color("#35236e"),
		"soleil_dir": Vector3(-0.62, -0.10, -0.78).normalized(), "lune_dir": Vector3(0, -1, 0), "etoiles": 1.7, "couverture": 0.46})
	for p: Array in [[Vector3(-62, 20, -92), 15.0, "#ff9ec0", "#ffd9a0"], [Vector3(70, 34, -80), 7.5, "#7fd9e8", "#c8f4ff"], [Vector3(34, 9, -120), 5.0, "#ffd166", "#fff1c4"]]:
		_planets.append(_planet(p[0], p[1], Color(p[2]), Color(p[3]), p[1] > 10.0))


static func light(col: Color, force := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/colonne.gdshader")
	m.set_shader_parameter("couleur", col)
	m.set_shader_parameter("force", force)
	return m


static func glass() -> MeshInstance3D:
	## Le dôme de verre de la soucoupe.
	var g := MeshInstance3D.new()
	g.mesh = Modeles.mesh("cage", "bulle")
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.70, 0.93, 1.0, 0.34)
	m.rim_enabled = false
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


func _planet(at: Vector3, r: float, a: Color, b: Color, ringed: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 32
	sm.rings = 18
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	var g := Gradient.new()
	g.set_color(0, a.darkened(0.45))
	g.set_color(1, b)
	g.add_point(0.42, a)
	g.add_point(0.55, a.lerp(b, 0.7))
	g.add_point(0.66, a)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 1)
	t.fill_to = Vector2(0.15, 0)
	m.albedo_texture = t
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation_degrees = Vector3(18, 0, -24)
	n.add_child(mi)
	if ringed:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r * 1.34
		tm.outer_radius = r * 1.78
		tm.rings = 56
		tm.ring_segments = 6
		ring.mesh = tm
		ring.scale = Vector3(1, 0.05, 1)
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.disable_fog = true
		rm.albedo_color = b
		ring.material_override = rm
		ring.rotation_degrees = Vector3(20, 0, -22)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(ring)
	return n


func _people() -> void:
	host("zouf", ZOUF, -0.22)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	var i := Interactable.make("hote", ORIGIN + ZOUF + Vector3(0, 0.6, 0.35), 1.7, "Parler au Capitaine Zouf", "parler", {"who": "zouf"}, 3)
	i.stand = P + Vector2(ZOUF.x - 0.2, ZOUF.z + 1.15)
	inter.add(i)
	var j := Interactable.make("machine", ORIGIN + MACHINE + Vector3(0, 0.8, 0.9), 1.75, "Échanger mes points", "echange", {}, 2)
	j.stand = P + Vector2(MACHINE.x, MACHINE.z + 1.6)
	inter.add(j)


func _process(delta: float) -> void:
	_t += delta
	ship.position.y = 15.6 + sin(_t * 0.7) * 0.35
	ship.rotation.y += delta * 0.18
	machine.scale = Vector3.ONE * (1.0 + 0.012 * sin(_t * 2.6))
