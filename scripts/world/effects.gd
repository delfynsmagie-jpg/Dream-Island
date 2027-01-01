class_name Effects
extends Node3D
## Petites choses qui rendent l'île vivante : pétales, lucioles, papillons, mouettes, étincelles, poussière.

const T := "res://assets/textures/"

static var here: Effects             ## celui de la partie : un lieu à part s'en sert sans connaître le reste du jeu

var data: IslandData
var player: Node3D
var amount := 1.0

var _petals: CPUParticles3D
var _fireflies: CPUParticles3D
var _butterflies: Array[Node3D] = []
var _gulls: Array[Node3D] = []
var _bursts := {}
var _t := 0.0
var _look_out := 0.0
var _warm := true
var _mellow := true
var _rng := RandomNumberGenerator.new()


func setup(d: IslandData, p: Node3D, k: float) -> void:
	here = self
	data = d
	player = p
	amount = k
	_rng.seed = 77
	_petals = _ambient("p_petale", int(46 * k), 7.0, Vector3(9, 3.2, 9), Color("#ffc4d8"), 0.085)
	_petals.position.y = 3.4
	_petals.direction = Vector3(0.7, -1, 0.3)
	_petals.gravity = Vector3(0.25, -0.18, 0.1)
	_petals.initial_velocity_min = 0.25
	_petals.initial_velocity_max = 0.7
	_petals.angular_velocity_min = -160
	_petals.angular_velocity_max = 160
	_fireflies = _ambient("p_doux", int(38 * k), 5.0, Vector3(10, 1.1, 10), Color("#ffe98a"), 0.16, true)
	_fireflies.position.y = 0.9
	_fireflies.gravity = Vector3.ZERO
	_fireflies.initial_velocity_min = 0.08
	_fireflies.initial_velocity_max = 0.35
	_fireflies.spread = 180.0
	_fireflies.emitting = false
	for i in int(9 * k):
		_butterflies.append(_make_butterfly(i))
	for i in 4:
		_gulls.append(_make_gull(i))


func _sprite_mat(tex: String, add := false, billboard := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load(T + tex + ".png")
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _quad(size: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	return q


func _fade() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	return g


func _ambient(tex: String, n: int, life: float, ext: Vector3, col: Color, size: float, add := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(n, 1)
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.mesh = _quad(size, _sprite_mat(tex, add))
	p.color = col
	p.color_ramp = _fade()
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.25
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static var _colors: Gradient


static func _party() -> Gradient:
	## Six couleurs franches, sans mélange entre elles.
	if _colors == null:
		_colors = Gradient.new()
		_colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var l := ["#f4c430", "#8f5bd6", "#3fbf8a", "#f2622e", "#3fa3e8", "#f06aa8"]
		_colors.offsets = PackedFloat32Array(range(l.size()).map(func(k: int) -> float: return k / float(l.size())))
		_colors.colors = PackedColorArray(l.map(func(c: String) -> Color: return Color(c)))
	return _colors


func burst(kind: String, at: Vector3, count := 12) -> void:
	## Gerbe unique : etoile, feuille, petale, coeur, poussiere, eau, bulle, etincelle, terre, neige, lave, note, coton, confettis.
	var cfg: Array = {
		"etoile": ["p_etoile", Color("#ffe58a"), 0.20, 1.9, Vector3(0, -1.6, 0), 0.75, true],
		"feuille": ["p_feuille", Color("#8fd06a"), 0.15, 1.2, Vector3(0, -2.2, 0), 1.5, false],
		"petale": ["p_petale", Color("#ffb3cd"), 0.14, 1.3, Vector3(0, -1.4, 0), 2.0, false],
		"coeur": ["p_coeur", Color("#ff7f97"), 0.22, 0.9, Vector3(0, 0.9, 0), 1.2, false],
		"poussiere": ["p_doux", Color(0.93, 0.88, 0.78, 0.55), 0.34, 0.5, Vector3(0, 0.4, 0), 0.55, false],
		"eau": ["p_doux", Color(1, 1, 1, 0.85), 0.13, 1.5, Vector3(0, -5.5, 0), 0.5, false],
		"bulle": ["p_doux", Color(0.88, 0.97, 1.0, 0.95), 0.15, 0.35, Vector3(0, 0.55, 0), 0.8, false],
		"etincelle": ["p_etoile", Color("#ffd98a"), 0.11, 2.4, Vector3(0, -5.0, 0), 0.45, true],
		"terre": ["p_doux", Color(0.55, 0.40, 0.30, 0.9), 0.15, 1.7, Vector3(0, -5.5, 0), 0.55, false],
		"neige": ["p_doux", Color(1, 1, 1, 0.95), 0.12, 0.9, Vector3(0, -1.2, 0), 0.9, false],
		"lave": ["p_doux", Color("#ff7a22"), 0.15, 1.5, Vector3(0, -5.2, 0), 0.62, true],
		"note": ["p_note", Color("#fff3c4"), 0.24, 0.5, Vector3(0, 0.45, 0), 1.9, false],
		"coton": ["p_doux", Color(1.0, 0.93, 0.97, 0.85), 0.30, 0.8, Vector3(0, -0.35, 0), 1.3, false],
		"confettis": ["p_petale", Color.WHITE, 0.13, 3.0, Vector3(0, -2.6, 0), 2.1, false],
	}.get(kind, [])
	if cfg.is_empty():
		return
	var pool: Array = _bursts.get_or_add(kind, [])
	var p: CPUParticles3D = null
	for q in pool:
		if not q.emitting:
			p = q
			break
	if p == null:
		if pool.size() >= 5:
			p = pool[0]
		else:
			p = CPUParticles3D.new()
			p.one_shot = true
			p.emitting = false
			p.explosiveness = 0.92
			p.local_coords = false
			p.mesh = _quad(cfg[2], _sprite_mat(cfg[0], cfg[6]))
			p.color = cfg[1]
			if kind == "confettis":
				p.color_initial_ramp = _party()
			p.color_ramp = _fade()
			p.lifetime = cfg[5]
			p.gravity = cfg[4]
			p.direction = Vector3.UP
			p.spread = 75.0
			p.initial_velocity_min = cfg[3] * 0.45
			p.initial_velocity_max = cfg[3]
			p.angular_velocity_min = -220
			p.angular_velocity_max = 220
			p.angle_min = -40
			p.angle_max = 40
			p.scale_amount_min = 0.55
			p.scale_amount_max = 1.2
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.12
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			pool.append(p)
	p.amount = maxi(1, int(count * clampf(amount, 0.5, 1.2)))
	p.emission_sphere_radius = 0.9 if kind in ["feuille", "petale"] else 0.12
	p.global_position = at
	p.restart()


func trail(color: Color, size := 0.34, life := 0.55, count := 12) -> CPUParticles3D:
	## Une traînée derrière une roue : fumée ou poussière. On l'allume et on l'éteint avec « emitting » ; à l'appelant de la poser.
	var p := CPUParticles3D.new()
	p.emitting = false
	p.local_coords = false
	p.mesh = _quad(size, _sprite_mat("p_doux", false))
	p.color = color
	p.color_ramp = _fade()
	p.amount = maxi(4, int(count * clampf(amount, 0.5, 1.2)))
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, 0.5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.25
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.10
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _make_butterfly(i: int) -> Node3D:
	var n := Node3D.new()
	var cols := [Color("#ffd25c"), Color("#ff9fb8"), Color("#9fd4ff"), Color("#ffffff"), Color("#c7a8ff")]
	for s in [-1, 1]:
		var w := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.13, 0.15)
		q.center_offset = Vector3(0.065, 0, 0)
		q.orientation = PlaneMesh.FACE_Y
		var m := _sprite_mat("p_petale", false, false)
		m.albedo_color = cols[i % cols.size()]
		m.vertex_color_use_as_albedo = false
		q.material = m
		w.mesh = q
		w.scale.x = s
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(w)
	var beds := [Vector2(-8.6, -2.4), Vector2(-16.6, 1.6), Vector2(1.6, 4.2), Vector2(12.6, 4.2), Vector2(-25, 14), Vector2(10.2, 13.2), Vector2(-6, 15.5), Vector2(22.8, -1.2), Vector2(-10, -29)]
	n.set_meta("home", beds[i % beds.size()])
	n.set_meta("seed", _rng.randf() * 100.0)
	add_child(n)
	return n


func _make_gull(i: int) -> Node3D:
	var n := Node3D.new()
	for s in [-1, 1]:
		var w := MeshInstance3D.new()
		var im := ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("#fdfdff")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
		for v in [Vector3(0, 0, 0.16), Vector3(0, 0, -0.16), Vector3(0.48, 0.05, -0.02), Vector3(0.48, 0.05, 0.10), Vector3(0, 0, 0.16), Vector3(0.48, 0.05, -0.02), Vector3(0.48, 0.05, 0.10), Vector3(0.48, 0.05, -0.02), Vector3(0.98, -0.02, -0.16)]:
			im.surface_add_vertex(v)
		im.surface_end()
		w.mesh = im
		w.scale.x = s
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(w)
	n.set_meta("r", 34.0 + i * 7.0)
	n.set_meta("h", 9.0 + i * 1.7)
	n.set_meta("a", i * 1.9)
	add_child(n)
	return n


func _process(delta: float) -> void:
	if player == null or data == null:
		return
	_t += delta
	var pp := player.global_position
	_petals.global_position = pp + Vector3(0, 3.4, 0)
	_fireflies.global_position = pp + Vector3(0, 0.95, 0)
	var h := Clock.hour
	_look_out -= delta
	if _look_out <= 0.0:
		# papillons et lucioles restent à l'abri sous la pluie, et dorment tout l'hiver
		_look_out = 1.0
		var mild := not Saison.weather() in ["pluie", "orage", "neige"]
		_warm = mild and Saison.of() != "hiver"
		_mellow = mild and Saison.of() in ["printemps", "ete"]
	var glow := _mellow and (h > 20.6 or h < 5.2)
	if _fireflies.emitting != glow:
		_fireflies.emitting = glow
	for i in _butterflies.size():
		var b := _butterflies[i]
		b.visible = _warm and h > 6.8 and h < 19.4
		if not b.visible:
			continue
		var s: float = b.get_meta("seed")
		var home: Vector2 = b.get_meta("home")
		var t := _t * 0.32 + s
		var p := home + Vector2(sin(t) * 1.7 + sin(t * 2.7) * 0.5, cos(t * 1.3) * 1.6)
		var y := data.height(p.x, p.y) + 0.62 + sin(t * 3.1) * 0.22
		var np := Vector3(p.x, y, p.y)
		var d := np - b.global_position
		if d.length() > 0.001:
			b.rotation.y = lerp_angle(b.rotation.y, atan2(d.x, d.z), 0.1)
		b.global_position = np
		var f := sin(_t * 17.0 + s) * 0.9 + 0.25
		b.get_child(0).rotation.z = -f
		b.get_child(1).rotation.z = f
	var eye := get_viewport().get_camera_3d()
	for i in _gulls.size():
		var g := _gulls[i]
		# tout près de l'objectif (en mode construction, on regarde de haut), une aile barrait l'image : elle s'efface en s'approchant
		var near := smoothstep(6.5, 10.0, eye.global_position.distance_to(g.global_position)) if eye else 1.0
		g.visible = h > 5.8 and h < 20.4 and near > 0.02
		var a: float = g.get_meta("a") + _t * (0.075 - i * 0.008)
		var r: float = g.get_meta("r")
		g.position = Vector3(cos(a) * r, g.get_meta("h") + sin(_t * 0.4 + i) * 1.2, sin(a) * r)
		g.basis = Basis.from_euler(Vector3(0, -a + PI, 0.28)).scaled_local(Vector3.ONE * maxf(near, 0.02))
		var glide := smoothstep(-0.2, 0.6, sin(_t * 0.5 + i * 2.0))
		var fl := sin(_t * 6.5 + i) * 0.45 * glide + 0.10
		g.get_child(0).rotation.z = -fl
		g.get_child(1).rotation.z = fl


func near_cherry(on: bool) -> void:
	if _petals.emitting != on:
		_petals.emitting = on
