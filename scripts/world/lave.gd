class_name Lave
extends Node3D
## La lave du volcan. En rivière : un ruban épais qui suit son lit, entre deux bourrelets de roche figée qui rougeoient, et la lumière qu'elle
## jette sur ses rives. En lac : une nappe, sur laquelle flotte la Forge. Et ce qui la rend vivante : des bulles qui gonflent et éclatent près
## de nous, des étincelles qui montent. Une seule matière, deux images, rien qui dépende de l'écran : elle coule aussi sur un petit téléphone.

const DEMI := 1.95                   ## demi-largeur de la coulée
const HAUT := 0.58                   ## hauteur de la lave au-dessus du fond de son lit
const COUPE := [-1.0, -0.82, -0.55, -0.20, 0.20, 0.55, 0.82, 1.0]
const BULLES := 7

static var _mats := {}

var line: PackedVector3Array = []    ## le milieu de la coulée, à sa surface
var _bubbles := []                   ## [image, sa matière, âge, durée, taille]
var _rng := RandomNumberGenerator.new()
var _fx: Effects
var _spot := Callable()              ## où peut naître une bulle, près de ce point : rend un Vector3, ou INF


static func matter(k := "coulee") -> ShaderMaterial:
	## La matière de la lave : « coulee » (la rivière), « lac » (une nappe), ou « flanc » (les coulées étroites qui descendent du cratère).
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/lave.gdshader")
		m.set_shader_parameter("croute", preload("res://assets/textures/lave.png"))
		m.set_shader_parameter("relief", preload("res://assets/textures/lave_relief.png"))
		if k == "lac":
			m.set_shader_parameter("nappe", 1.0)
			m.set_shader_parameter("taille", 6.4)
			m.set_shader_parameter("vitesse", 0.11)
		elif k == "flanc":
			m.set_shader_parameter("demi", 0.8)
			m.set_shader_parameter("taille", 3.4)
			m.set_shader_parameter("vitesse", 0.30)
			m.set_shader_parameter("chaleur", 0.10)
		_mats[k] = m
	return _mats[k]


# --- la rivière -----------------------------------------------------------------------------------------------------------------------------

func flow(pts: Array, bridges: Array, ground: Callable, fx: Effects) -> int:
	## Bâtit la coulée le long de ces points [x, z, fond]. « ground » : hauteur du sol. Rend le rang du dernier point, là où elle touche la mer.
	name = "Lave"
	_fx = fx
	_rng.seed = 31
	var last := pts.size() - 1
	for k in pts.size():
		if float(pts[k][2]) + 0.60 < -0.02:
			last = k
			break
	var sides := []                      # [milieu, vers la gauche, longueur parcourue, pente, force]
	var far := 0.0
	for k in last + 1:
		var a: Array = pts[maxi(k - 1, 0)]
		var b: Array = pts[mini(k + 1, pts.size() - 1)]
		var d := Vector2(b[0] - a[0], b[1] - a[1])
		var t := d.normalized()
		var fall := clampf((float(a[2]) - float(b[2])) / maxf(d.length(), 0.01) * 0.9 - 0.15, 0.0, 1.0)
		if k > 0:
			var step := Vector3(pts[k][0] - pts[k - 1][0], pts[k][2] - pts[k - 1][2], pts[k][1] - pts[k - 1][1]).length()
			far += step * lerpf(1.0, 0.45, fall)      # là où elle tombe, le dessin s'étire : il file
		sides.append([Vector3(pts[k][0], float(pts[k][2]) + HAUT, pts[k][1]), Vector2(-t.y, t.x), far, fall, clampf((last - k) / 6.0, 0.0, 1.0)])
		line.append(sides[-1][0])
	_ribbon(sides, bridges, ground)
	_levees(sides, bridges, ground)
	_blocks(sides, bridges, ground)
	_glow(sides, bridges, ground)
	_embers()
	_spot = func(near: Vector3) -> Vector3:
		for go in 8:
			var k := _rng.randi_range(0, line.size() - 1)
			if line[k].distance_to(near) < 15.0 and float(sides[k][3]) < 0.25 and float(sides[k][4]) > 0.9 and bridges.all(func(o: Array) -> bool: return Vector2(line[k].x - o[0], line[k].z - o[1]).length() > 3.4):
				var n: Vector2 = sides[k][1] * _rng.randf_range(-1.1, 1.1)
				return line[k] + Vector3(n.x, 0.03, n.y)
		return Vector3.INF
	return last


static func _under(p: Vector3, bridges: Array, gap: float) -> float:
	## Sous les ponts, rien ne dépasse du tablier. Un pont : [x, z, angle, hauteur], long de six mètres, large de deux mètres et demi.
	for o: Array in bridges:
		var d := Vector2(p.x - o[0], p.z - o[1]).rotated(deg_to_rad(float(o[2])))
		if absf(d.x) < 1.55 and absf(d.y) < 3.3:
			return minf(p.y, float(o[3]) - gap)
	return p.y


func _ribbon(sides: Array, bridges: Array, ground: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: Array in sides:
		for c: float in COUPE:
			var p: Vector3 = s[0] + Vector3(s[1].x, 0, s[1].y) * c * DEMI
			p.y += 0.09 * (1.0 - c * c) * float(s[4])      # épaisse : elle bombe au milieu
			if absf(c) > 0.7:
				p.y = minf(p.y, ground.call(p.x, p.z) + 0.07)      # les bords épousent la pente, jamais en l'air
			p.y = _under(p, bridges, 0.34)
			st.set_uv(Vector2(0.5 + 0.5 * c, s[2]))
			st.set_color(Color(1, s[3], 1, s[4]))
			st.add_vertex(p)
	var w := COUPE.size()
	for k in range(1, sides.size()):
		for j in w - 1:
			var q := k * w + j
			for v: int in [q - w, q, q - w + 1, q - w + 1, q, q + 1]:      # la face vers le ciel
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	_show(st.commit(), matter(), "Coulee")


func _levees(sides: Array, bridges: Array, ground: Callable) -> void:
	## Les deux bourrelets : de la lave figée, en gros morceaux. Leur pied rougeoie au contact de la coulée.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hand: float in [-1.0, 1.0]:
		var rows := []
		for k in range(0, sides.size(), 2):
			var s: Array = sides[k]
			if float(s[4]) < 0.15:
				break
			var big := _rng.randf()
			var row := []
			# pied dans la lave, flanc, sommet, dos, pied dans la terre : [écart, hauteur sur la lave, hauteur sur le sol]
			for c: Array in [[1.44, -0.05, -9.0], [1.66, 0.06 + 0.10 * big, 0.03], [1.86 + 0.08 * big, 0.08 + 0.13 * big, 0.06 + 0.09 * big], [2.12 + 0.10 * big, 0.02 + 0.08 * big, 0.03 + 0.06 * big], [2.50 + 0.14 * big, -9.0, -0.09]]:
				var out := float(c[0]) + _rng.randf_range(-0.05, 0.05)
				var p: Vector3 = s[0] + Vector3(s[1].x, 0, s[1].y) * hand * out
				var g: float = ground.call(p.x, p.z)
				p.y = maxf(s[0].y + float(c[1]), g + float(c[2])) if float(c[1]) > -5.0 else g + float(c[2])
				if float(c[0]) > 1.5 and g < s[0].y - 0.55:
					p.y = minf(p.y, g + 0.16 + 0.10 * big)      # le sol se dérobe : le bourrelet descend avec lui
				p.y = _under(p, bridges, 0.12)
				row.append(p)
			rows.append(row)
		for k in range(1, rows.size()):
			for j in 4:
				var a: Vector3 = rows[k - 1][j]
				var b: Vector3 = rows[k - 1][j + 1]
				var c: Vector3 = rows[k][j]
				var d: Vector3 = rows[k][j + 1]
				var hot := [[1.0, 0.16, 0.0, 0.0, 0.0][j], [1.0, 0.16, 0.0, 0.0, 0.0][j + 1]]
				for tri: Array in [[a, c, b], [b, c, d]]:
					var n := Plane(tri[0], tri[1], tri[2]).normal
					if n.y < 0.0:            # chaque morceau montre sa face au ciel
						n = -n
						tri.reverse()
					var tone := Color("#2b242c").lerp(Color("#433842"), _rng.randf() * 0.8 + 0.2 * n.y)
					for v: Vector3 in tri:
						var inner: bool = v == a or v == c
						st.set_normal(n)
						st.set_color(Color(tone.r, tone.g, tone.b, 0.72 if inner and j == 0 else 1.0))
						st.set_uv2(Vector2(0, hot[0] if inner else hot[1]))
						st.add_vertex(v)
	_show(st.commit(), Modeles.objet({"lueur": Color("#ff5a16"), "lueur_jour": 0.92, "lueur_force": 1.0}), "Bourrelets")


func _blocks(sides: Array, bridges: Array, ground: Callable) -> void:
	## Des blocs de basalte tout le long, à moitié pris dans la roche figée : plus une ligne droite, et la lave les éclaire par en bas.
	var all := [[], [], []]
	for hand: float in [-1.0, 1.0]:
		var next := 0.3
		var run := 0.0
		for k in range(1, sides.size()):
			run += (sides[k][0] as Vector3).distance_to(sides[k - 1][0])
			if run < next or float(sides[k][4]) < 0.3:
				continue
			next = run + _rng.randf_range(0.55, 1.25)
			var s: Array = sides[k]
			var big := _rng.randf_range(0.34, 0.74) if _rng.randf() < 0.82 else _rng.randf_range(0.80, 1.05)
			var p: Vector3 = s[0] + Vector3(s[1].x, 0, s[1].y) * hand * (1.86 + big * 0.26 + _rng.randf_range(-0.10, 0.14))
			if bridges.any(func(o: Array) -> bool: return Vector2(p.x - o[0], p.z - o[1]).length() < 3.3):
				continue
			var g: float = ground.call(p.x, p.z)
			p.y = maxf(g, minf(s[0].y, g + 0.25)) - big * _rng.randf_range(0.16, 0.30)
			all[_rng.randi() % 3].append([p, big, float(s[0].y), Vector2(s[1].x, s[1].y) * -hand])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lave_roche.gdshader")
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Modeles.mesh("volcan", "roc_%d" % (k + 1))
		mm.instance_count = all[k].size()
		for i in all[k].size():
			var o: Array = all[k][i]
			var b := Basis.from_euler(Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf() * TAU, _rng.randf_range(-0.35, 0.35))).scaled(Vector3(o[1], float(o[1]) * _rng.randf_range(0.75, 1.1), o[1]))
			mm.set_instance_transform(i, Transform3D(b, o[0]))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(o[2], o[3].x, o[3].y, 0))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Blocs%d" % (k + 1)
		mi.multimesh = mm
		mi.material_override = m
		mi.layers = 1 | 2
		add_child(mi)


func _glow(sides: Array, bridges: Array, ground: Callable) -> void:
	## La lumière orange posée sur les rives.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for hand: float in [-1.0, 1.0]:
		var first := n
		for k in range(0, sides.size(), 2):
			var s: Array = sides[k]
			for c: Array in [[1.5, 0.75], [2.3, 0.62], [3.3, 0.30], [4.6, 0.0]]:
				var p: Vector3 = s[0] + Vector3(s[1].x, 0, s[1].y) * hand * float(c[0])
				p.y = maxf(ground.call(p.x, p.z), s[0].y - 0.4 if float(c[0]) < 1.9 else -9.0) + 0.07
				p.y = _under(p, bridges, 0.2)
				st.set_uv(Vector2(0, s[2]))
				st.set_color(Color(1, 1, 1, float(c[1]) * float(s[4])))
				st.add_vertex(p)
				n += 1
			if n - first > 4:
				for j in 3:
					var q := n - 4 + j
					for v: int in [q - 4, q - 3, q, q - 3, q + 1, q]:
						st.add_index(v)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lave_lueur.gdshader")
	_show(st.commit(), m, "Lueur")


func _show(mesh: Mesh, m: Material, n: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	add_child(mi)
	return mi


# --- le lac ---------------------------------------------------------------------------------------------------------------------------------

func lake(size: Vector2, middle: Vector3, fx: Effects) -> void:
	## Une nappe de lave, à cette hauteur.
	name = "LacDeLave"
	_fx = fx
	_rng.seed = 47
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = 10
	pm.subdivide_depth = 10
	var mi := _show(pm, matter("lac"), "Nappe")
	mi.position = middle
	_spot = func(near: Vector3) -> Vector3:
		var a := _rng.randf_range(0.0, TAU)
		var p := near + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(6.0, 15.0)
		return Vector3(p.x, global_position.y + middle.y + 0.02, p.z)


# --- ce qui vit dessus ----------------------------------------------------------------------------------------------------------------------

func _embers() -> void:
	## Des étincelles montent tout le long de la coulée.
	var q := CPUParticles3D.new()
	q.name = "Etincelles"
	var pts := PackedVector3Array()
	for p: Vector3 in line:
		for s: float in [-0.9, 0.0, 0.9]:
			pts.append(p + Vector3(s, 0.1, s * 0.6))
	q.amount = [26, 46, 70][clampi(int(Settings.get_v("quality")), 0, 2)]
	q.lifetime = 3.4
	q.preprocess = 3.4
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	q.emission_points = pts
	q.direction = Vector3.UP
	q.spread = 24.0
	q.gravity = Vector3(0.14, 0.20, 0.03)
	q.initial_velocity_min = 0.25
	q.initial_velocity_max = 0.95
	q.scale_amount_min = 0.45
	q.scale_amount_max = 1.15
	if _fx:
		q.mesh = _fx._quad(0.10, _fx._sprite_mat("p_doux", true))
		q.color_ramp = _fx._fade()
	q.color = Color("#ff9a3c")
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)


func _new_bubble() -> Array:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.0
	sm.is_hemisphere = true
	sm.radial_segments = 18
	sm.rings = 7
	mi.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lave_bulle.gdshader")
	m.set_shader_parameter("croute", preload("res://assets/textures/lave.png"))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.top_level = true
	add_child(mi)
	return [mi, m, 0.0, 0.0, 0.2]


func _process(delta: float) -> void:
	if _spot.is_null():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var near := cam.global_position - cam.global_basis.z * 6.0
	if _bubbles.is_empty():
		for k in BULLES:
			_bubbles.append(_new_bubble())
			_bubbles[k][2] = -_rng.randf_range(0.0, 2.6)
	for b: Array in _bubbles:
		b[2] += delta
		if b[2] < 0.0:
			continue
		if b[3] <= 0.0:                  # elle naît, si la lave est tout près
			var p: Vector3 = _spot.call(near)
			if p == Vector3.INF:
				b[2] = -_rng.randf_range(0.6, 1.6)
				continue
			b[3] = _rng.randf_range(0.9, 1.9)
			b[2] = 0.0
			b[4] = _rng.randf_range(0.13, 0.30)
			b[0].global_position = p
			b[0].rotation.y = _rng.randf_range(0.0, TAU)
			b[0].visible = true
		var k: float = clampf(b[2] / b[3], 0.0, 1.0)
		var r: float = float(b[4]) * (0.25 + 0.75 * sqrt(k)) * (1.0 + 0.05 * sin(b[2] * 19.0) * k)
		b[0].scale = Vector3(r, r * lerpf(0.5, 1.02, k), r)
		b[1].set_shader_parameter("age", k)
		if k >= 1.0:
			b[0].visible = false
			if _fx and b[0].global_position.distance_to(cam.global_position) < 22.0:
				_fx.burst("lave", b[0].global_position + Vector3(0, r * 0.6, 0), 7)
			b[3] = 0.0
			b[2] = -_rng.randf_range(0.4, 2.4)


func distance_to(p: Vector2) -> float:
	## À combien de mètres coule-t-elle ?
	var best := 999.0
	for k in range(0, line.size(), 3):
		best = minf(best, p.distance_to(Vector2(line[k].x, line[k].z)))
	return best
