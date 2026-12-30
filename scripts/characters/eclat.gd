class_name Eclat
extends Node3D
## Un petit effet de lumière : étincelles, bulles, braises, lucioles, notes, neige… Tout bouge dans la carte graphique : une seule
## chose à dessiner par effet, et rien à calculer. Sert aux habits, aux compagnons et aux meubles de la Galerie des Merveilles.

const FORMES := preload("res://assets/textures/eclats.png")
const BRUIT := preload("res://assets/textures/bruit.png")
const VIF := preload("res://shaders/eclat.gdshader")
const PLEIN := preload("res://shaders/eclat_plein.gdshader")
const AURA := preload("res://shaders/aura.gdshader")
const SOL := preload("res://shaders/anneau_sol.gdshader")
const LUEUR := preload("res://shaders/lueur_ronde.gdshader")
const BOCAL := preload("res://shaders/bocal.gdshader")

## nom -> {f: formes, m: mouvement, h: hauteur / rayon, t: taille / rayon, v: vitesse, n: combien, vif: s'ajoute à la lumière, tourne, halo}
const SORTES := {
	"etincelles": {"f": [2, 2], "m": 3, "h": 1.6, "t": 0.36, "v": 0.45, "n": 12, "vif": true},
	"orbite": {"f": [1, 2], "m": 0, "h": 0.7, "t": 0.26, "v": 0.9, "n": 9, "vif": true},
	"bulles": {"f": [3, 3], "m": 1, "h": 2.6, "t": 0.30, "v": 0.22, "n": 9, "vif": false, "halo": 0.2},
	"braises": {"f": [7, 0], "m": 1, "h": 2.4, "t": 0.24, "v": 0.55, "n": 12, "vif": true},
	"lucioles": {"f": [14, 14], "m": 5, "h": 1.2, "t": 0.42, "v": 0.42, "n": 9, "vif": true, "halo": 1.3},
	"notes": {"f": [5, 15], "m": 1, "h": 1.7, "t": 0.34, "v": 0.26, "n": 7, "vif": false, "halo": 0.3},
	"neige": {"f": [6, 0], "m": 2, "h": 2.0, "t": 0.20, "v": 0.28, "n": 14, "vif": false, "tourne": 0.6, "halo": 0.5},
	"gerbe": {"f": [1, 2], "m": 4, "h": 1.1, "t": 0.17, "v": 0.55, "n": 22, "vif": true, "tourne": 1.0},
	"petales": {"f": [4, 4], "m": 2, "h": 2.2, "t": 0.24, "v": 0.24, "n": 9, "vif": false, "tourne": 1.2, "halo": 0.2},
	"coeurs": {"f": [8, 8], "m": 1, "h": 2.2, "t": 0.26, "v": 0.30, "n": 7, "vif": false, "halo": 0.4},
	"cristaux": {"f": [13, 2], "m": 0, "h": 1.5, "t": 0.30, "v": 0.55, "n": 9, "vif": true},
	"papillons": {"f": [12, 12], "m": 5, "h": 1.5, "t": 0.40, "v": 0.60, "n": 6, "vif": false, "halo": 0.5},
	"plumes": {"f": [9, 9], "m": 2, "h": 2.2, "t": 0.26, "v": 0.22, "n": 6, "vif": false, "tourne": 0.9, "halo": 0.4},
	"spirale": {"f": [2, 0], "m": 6, "h": 3.2, "t": 0.26, "v": 0.45, "n": 18, "vif": true},
}

static var thin := 1.0               ## part des formes gardées : le réglage de qualité l'abaisse
static var _quad: QuadMesh
static var _ball: SphereMesh
static var _veil: ArrayMesh


static func make(kind: String, r := 0.5, a := Color("#ffe08a"), b := Color.WHITE, n := 0, seed_ := 7) -> Node3D:
	## r : rayon de l'effet. Rend un nœud à poser où l'on veut ; il vit tout seul.
	match kind:
		"halo":
			return _glow(r, a, b)
		"bocal":
			return _glass(r, a, b)
		"aurore":
			return aura(r * 1.15, r * 1.5, a, b, 0.75)
		"cercle":
			return ring(r, a, b)
	var s: Dictionary = SORTES[kind]
	var many := maxi(3, roundi((n if n > 0 else int(s.n)) * thin))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad()
	mm.instance_count = many
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 977 + hash(kind)
	for k in many:
		mm.set_instance_transform(k, Transform3D.IDENTITY)
		mm.set_instance_custom_data(k, Color((k + 0.35 * rng.randf()) / many, rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.name = kind.capitalize()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = VIF if s.vif else PLEIN
	m.set_shader_parameter("formes", FORMES)
	m.set_shader_parameter("teinte_a", a)
	m.set_shader_parameter("teinte_b", b)
	m.set_shader_parameter("mouvement", int(s.m))
	m.set_shader_parameter("cases", Vector2(s.f[0], s.f[1]))
	m.set_shader_parameter("place", Vector3(r, r * float(s.h), r))
	m.set_shader_parameter("taille", r * float(s.t))
	m.set_shader_parameter("vite", float(s.v))
	m.set_shader_parameter("tourne", float(s.get("tourne", 0.0)))
	m.set_shader_parameter("halo", float(s.get("halo", 0.8)))
	mi.material_override = m
	var h := r * float(s.h)
	mi.custom_aabb = AABB(Vector3(-r * 1.5, -h * 0.8, -r * 1.5), Vector3(r * 3.0, h * 2.2, r * 3.0))
	mi.visibility_range_end = 30.0 + r * 14.0
	return mi


static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	return _quad


static func _glow(r: float, a: Color, b: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = quad()
	mi.scale = Vector3.ONE * r * 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = LUEUR
	m.set_shader_parameter("teinte_a", a)
	m.set_shader_parameter("teinte_b", b)
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3.ONE * -0.5, Vector3.ONE)
	mi.visibility_range_end = 40.0
	return mi


static func _glass(r: float, a: Color, b: Color) -> MeshInstance3D:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 28
		_ball.rings = 14
	var mi := MeshInstance3D.new()
	mi.name = "Verre"
	mi.mesh = _ball
	mi.scale = Vector3.ONE * r
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = BOCAL
	m.set_shader_parameter("teinte_a", a)
	m.set_shader_parameter("teinte_b", b)
	m.render_priority = 2
	mi.material_override = m
	mi.visibility_range_end = 40.0
	return mi


static func veil() -> ArrayMesh:
	## Un tube ouvert, un peu évasé, d'un rayon et d'une hauteur de 1.
	if _veil:
		return _veil
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in 33:
		var a := TAU * k / 32.0
		for j in 2:
			var w := 1.0 - 0.16 * j
			v.append(Vector3(cos(a) * w, j, sin(a) * w))
			n.append(Vector3(cos(a), 0.1, sin(a)))
			u.append(Vector2(k / 32.0, j))
		if k < 32:
			ix.append_array([k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = ix
	_veil = ArrayMesh.new()
	_veil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _veil


static func aura(r: float, h: float, a: Color, b: Color, k := 1.0, fire := false) -> MeshInstance3D:
	## Le voile de lumière qui monte tout autour.
	var mi := MeshInstance3D.new()
	mi.name = "Aura"
	mi.mesh = veil()
	mi.scale = Vector3(r, h, r)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AURA
	m.set_shader_parameter("bruit", BRUIT)
	m.set_shader_parameter("teinte_a", a)
	m.set_shader_parameter("teinte_b", b)
	m.set_shader_parameter("force", k)
	m.set_shader_parameter("flamme", 1.0 if fire else 0.0)
	m.set_shader_parameter("vite", 0.55 if fire else 0.30)
	mi.material_override = m
	mi.visibility_range_end = 40.0
	return mi


static func ring(r: float, a: Color, b: Color, k := 1.0, points := 5.0) -> MeshInstance3D:
	## Le cercle de lumière au sol.
	var mi := MeshInstance3D.new()
	mi.name = "Cercle"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0) * r
	mi.mesh = pm
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SOL
	m.set_shader_parameter("teinte_a", a)
	m.set_shader_parameter("teinte_b", b)
	m.set_shader_parameter("force", k)
	m.set_shader_parameter("branches", points)
	mi.material_override = m
	mi.visibility_range_end = 34.0
	return mi


static func of_item(list: Array) -> Node3D:
	## Les effets d'un meuble, tels qu'ils sont écrits dans sa fiche : [[sorte, x, y, z, rayon, teinte, teinte, combien], …].
	var n := Node3D.new()
	n.name = "Magie"
	for q: Array in list:
		var e := make(q[0], float(q[4]), Color(q[5]), Color(q[6]), int(q[7]) if q.size() > 7 else 0)
		n.add_child(e)
		e.position += Vector3(q[1], q[2], q[3])
	return n
