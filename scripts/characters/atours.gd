class_name Atours
extends Node3D
## Ce qui accompagne une tenue de la Galerie : le voile de lumière, le cercle au sol, les petites formes, la lueur, et ce que l'on laisse
## derrière soi en marchant. Posé aux pieds de l'avatar ; chaque joueur qui le voit voit aussi ses effets.

## nom -> liste de ce qui s'allume. « l » : lueur sur les alentours. « pas » : ce que l'on sème en marchant.
const EFFETS := {
	# les tenues légendaires
	"galaxie": {"aura": [0.52, 1.15, "#7a4dff", "#4fc3ff", 0.27, false], "cercle": [0.80, "#8a5cff", "#bfe0ff", 0.42, 6.0], "e": [["orbite", 0.70, 0.62, "#ffffff", "#c9a8ff", 12], ["etincelles", 0.62, 0.55, "#bfe6ff", "#ffc9f5", 12]], "l": ["#9a7cff", 1.25, 4.0], "pas": "etoiles"},
	"phenix": {"aura": [0.50, 1.10, "#ff5a1f", "#ffc84e", 0.17, true], "cercle": [0.80, "#ff7a2f", "#ffd070", 0.42, 8.0], "e": [["braises", 0.10, 0.62, "#ffb24a", "#ff5a2f", 18], ["spirale", 0.02, 0.50, "#ffe08a", "#ff8a3a", 14]], "l": ["#ff9a4a", 1.6, 4.6], "pas": "braises"},
	"cristal": {"aura": [0.50, 1.05, "#7fe3ff", "#ffffff", 0.17, false], "cercle": [0.82, "#6fd4ff", "#d8f6ff", 0.40, 6.0], "e": [["neige", 0.05, 0.75, "#ffffff", "#bff0ff", 18], ["cristaux", 0.55, 0.68, "#d8f8ff", "#9fdcff", 9]], "l": ["#a8e8ff", 1.2, 4.0], "pas": "givre"},
	# les pièces épiques
	"papillon": {"e": [["etincelles", 0.62, 0.45, "#ffd8f5", "#bfeaff", 9]], "l": ["#ffc8f0", 0.6, 2.6]},
	"bottes": {"e": [["etincelles", 0.10, 0.28, "#fff0b0", "#ffd45e", 7]], "pas": "etoiles"},
	"bocal": {"e": [["bulles", 1.02, 0.13, "#ffffff", "#d8f5ff", 6]]},
	"petales": {"e": [["petales", 0.05, 0.62, "#ffc0d8", "#fff0f5", 8]]},
	# les objets spéciaux
	"bulles": {"e": [["bulles", 0.10, 0.62, "#e8faff", "#ffd8f5", 11]]},
	"notes": {"e": [["notes", 0.30, 0.58, "#ff8fb0", "#7fc8ff", 8]]},
	"poussiere": {"e": [["etincelles", 0.50, 0.55, "#fff0b0", "#ffffff", 12]], "pas": "etoiles"},
	"fleurs": {"pas": "fleurs"},
	"lucioles": {"e": [["lucioles", 0.62, 0.72, "#fff0a0", "#c8ffb0", 11]], "l": ["#ffeaa0", 0.9, 3.4]},
	"arc": {"ruban": true, "e": [["etincelles", 0.45, 0.50, "#ffffff", "#ffe0f5", 7]]},
	"nuee": {"e": [["papillons", 0.75, 0.78, "#ff9fd0", "#8fd0ff", 8]]},
	# les compagnons légendaires et leur lumière
	"c_meduse": {"petit": true, "l": ["#c8d4ff", 1.0, 3.0], "cercle": [0.34, "#9fd0ff", "#f7d0ff", 0.55, 6.0]},
	"c_faon": {"petit": true, "l": ["#fff0b8", 0.9, 2.8], "cercle": [0.40, "#8fe8ff", "#fff3b8", 0.65, 6.0], "pas": "etoiles"},
	"c_phenix": {"petit": true, "l": ["#ffb468", 1.2, 3.2], "cercle": [0.40, "#ff9a4a", "#ffe08a", 0.70, 8.0], "pas": "braises"},
	"or": {"aura": [0.52, 1.25, "#ffb52a", "#ffe9a8", 0.56, false], "cercle": [0.90, "#ffb93a", "#ffe9a8", 0.62, 8.0], "e": [["spirale", 0.02, 0.56, "#ffe9a0", "#ffffff", 20], ["orbite", 0.95, 0.50, "#fff0b0", "#ffd45e", 6]], "halo": [0.62, 0.95, "#ffcf5a", "#fff6d8"], "l": ["#ffd878", 1.9, 5.0], "pas": "etoiles"},
}
## ce qui pousse sous les pas : [forme, teinte, teinte, durée, taille]
const PAS := {"etoiles": ["etoile", "#ffe08a", "#ffffff", 1.6, 0.085], "braises": ["flamme", "#ff8a3a", "#ffd45e", 1.3, 0.10], "givre": ["flocon", "#d8f8ff", "#9fdcff", 2.2, 0.11], "fleurs": ["fleur", "#ff9ac0", "#ffe08a", 3.4, 0.13]}
const SEMIS := 18
const RUBAN := 26

static var dark := 1.0               ## 0 en plein jour, 1 la nuit et dans les pièces : la lueur se voit surtout dans le noir
static var _shapes := {}

var list: Array = []
var body: Node3D                     ## celui qui porte tout cela
var lit := false                     ## une vraie lumière sur les alentours : pour le joueur de ce téléphone seulement, elle coûte cher
var _bits: Array[Node3D] = []
var _light: OmniLight3D
var _seed_mm: MultiMeshInstance3D
var _seed_mat: ShaderMaterial
var _seed_k := 0
var _seed_until := 0.0
var _last := Vector3.INF
var _side := 1.0
var _band: MeshInstance3D
var _path: Array[Vector3] = []
var _rest_t := 0.0                   ## depuis combien de temps on n'avance plus
var _burst := 0.0
var _shown := 1.0


func wear(names: Array) -> void:
	## Change d'effets. Rien à faire si ce sont les mêmes.
	if names == list:
		return
	list = names.duplicate()
	for n in _bits:
		n.queue_free()
	_bits.clear()
	if _light:
		_light.queue_free()
		_light = null
	if _band:
		_band.queue_free()
		_band = null
	_path.clear()
	var step := ""
	for id: String in list:
		var f: Dictionary = EFFETS.get(id, {})
		for q: Array in f.get("e", []):
			var e := Eclat.make(q[0], float(q[2]), Color(q[3]), Color(q[4]), int(q[5]), hash(id) % 91 + 3)
			e.position.y = float(q[1])
			_put(e)
		if f.has("aura") and not _bits.any(func(n: Node3D) -> bool: return n.name.begins_with("Aura")):
			var q: Array = f.aura
			var veil := Eclat.aura(q[0], q[1], Color(q[2]), Color(q[3]), q[4], q[5])
			veil.set_meta("force", float(q[4]))
			_put(veil)
		if f.has("cercle") and not _bits.any(func(n: Node3D) -> bool: return n.name.begins_with("Cercle")):
			var c: Array = f.cercle
			_put(Eclat.ring(c[0], Color(c[1]), Color(c[2]), c[3], c[4]))
		if f.has("halo"):
			var h := Eclat.make("halo", float(f.halo[1]), Color(f.halo[2]), Color(f.halo[3]))
			h.position.y = float(f.halo[0])
			(h as MeshInstance3D).material_override.set_shader_parameter("force", 0.55)
			_put(h)
		if f.has("l") and _light == null and lit and Eclat.thin > 0.55:
			_light = OmniLight3D.new()
			_light.light_color = Color(f.l[0])
			_light.light_energy = float(f.l[1])
			_light.omni_range = float(f.l[2])
			_light.shadow_enabled = false
			_light.position.y = 0.42 if f.has("petit") else 0.75
			add_child(_light)
		if f.get("ruban", false):
			_make_band()
		step = f.get("pas", step)
	_seeds(step)
	set_process(not list.is_empty())


func _put(n: Node3D) -> void:
	add_child(n)
	_bits.append(n)


func legend() -> bool:
	## Une tenue légendaire, ou l'aura dorée : celles qui ont leur propre geste.
	return list.any(func(id: String) -> bool: return EFFETS.get(id, {}).has("aura"))


func burst() -> void:
	## Le geste des merveilles : tout s'emballe un instant.
	_burst = 1.0


func fade(k: float) -> void:
	## Dans une pièce, sous l'eau ou assis, on garde les effets, mais plus discrets.
	_shown = k


# --- ce que l'on sème ----------------------------------------------------------------------------------------------------------------------

static func shape(id: String) -> ArrayMesh:
	## Une petite forme en relief : fleur, étoile, flocon ou flamme. UV2.x = 1 : partie teintée.
	if _shapes.has(id):
		return _shapes[id]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color, z: float) -> void:
		var n := (c - a).cross(b - a).normalized()
		for p: Vector3 in [a, b, c]:
			st.set_normal(n if n.y >= 0.0 else -n)
			st.set_color(col)
			st.set_uv2(Vector2(z, 0))
			st.add_vertex(p)
	match id:
		"fleur":
			for k in 6:
				var a := TAU * k / 6.0
				var u := Vector3(cos(a), 0, sin(a))
				var w := Vector3(-u.z, 0, u.x)
				var o := Vector3(0, 0.55, 0)
				tri.call(o, o + u * 0.62 + w * 0.34 + Vector3(0, 0.14, 0), o + u * 1.0 + Vector3(0, 0.04, 0), Color.WHITE, 1.0)
				tri.call(o, o + u * 1.0 + Vector3(0, 0.04, 0), o + u * 0.62 - w * 0.34 + Vector3(0, 0.14, 0), Color.WHITE, 1.0)
				tri.call(o + Vector3(0, 0.22, 0), o + u * 0.26 + w * 0.15 + Vector3(0, 0.10, 0), o + u * 0.26 - w * 0.15 + Vector3(0, 0.10, 0), Color("#ffd24a"), 0.0)
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				var u := Vector3(cos(a), 0, sin(a))
				var w := Vector3(-u.z, 0, u.x)
				tri.call(Vector3.ZERO, u * 0.55 + w * 0.20 + Vector3(0, 0.30, 0), u * 1.05 + Vector3(0, 0.22, 0), Color("#5fae52"), 0.0)
				tri.call(Vector3.ZERO, u * 1.05 + Vector3(0, 0.22, 0), u * 0.55 - w * 0.20 + Vector3(0, 0.30, 0), Color("#6dbd5c"), 0.0)
			tri.call(Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0), Vector3(0, 0.6, 0), Color("#4f9a48"), 0.0)
		"flocon":
			for k in 6:
				var a := TAU * k / 6.0
				var u := Vector3(cos(a), 0, sin(a))
				var w := Vector3(-u.z, 0, u.x)
				var y := Vector3(0, 0.10, 0)
				tri.call(y - w * 0.07, y + w * 0.07, y + u, Color.WHITE, 1.0)
				for s: float in [-1.0, 1.0]:
					tri.call(y + u * 0.50, y + u * 0.62, y + u * 0.78 + w * 0.26 * s, Color.WHITE, 1.0)
		"flamme":
			for k in 5:
				var a := TAU * k / 5.0
				var u := Vector3(cos(a), 0, sin(a))
				var w := Vector3(-u.z, 0, u.x)
				tri.call(u * 0.30 + w * 0.26, u * 0.30 - w * 0.26, u * 0.42 + Vector3(0, 0.95 + 0.25 * (k % 2), 0), Color.WHITE, 1.0)
			tri.call(Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), Vector3(0, 1.5, 0), Color("#ffe9a0"), 0.0)
		_:
			for k in 5:
				var a := TAU * k / 5.0
				var u := Vector3(cos(a), 0, sin(a))
				var o := Vector3(0, 0.34, 0)
				for s: float in [-1.0, 1.0]:
					var b := a + s * PI / 5.0
					tri.call(o, u + Vector3(0, 0.10, 0), Vector3(cos(b), 0, sin(b)) * 0.45 + Vector3(0, 0.10, 0), Color.WHITE, 1.0)
	_shapes[id] = st.commit()
	return _shapes[id]


func _seeds(id: String) -> void:
	if _seed_mm:
		_seed_mm.queue_free()
		_seed_mm = null
	if id == "":
		return
	var d: Array = PAS[id]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true                 # sans couleur d'exemplaire, le moteur « Compatibility » dessine tout en noir
	mm.use_custom_data = true
	mm.mesh = shape(d[0])
	mm.instance_count = SEMIS
	for k in SEMIS:
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(0, -900, 0)))
		mm.set_instance_custom_data(k, Color(0, 0, 0, 0))
	_seed_mm = MultiMeshInstance3D.new()
	_seed_mm.name = "Pas"
	_seed_mm.multimesh = mm
	_seed_mm.top_level = true
	_seed_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seed_mm.custom_aabb = AABB(Vector3(-900, -200, -900), Vector3(1800, 400, 1800))
	_seed_mat = ShaderMaterial.new()
	_seed_mat.shader = preload("res://shaders/trace.gdshader")
	_seed_mat.set_shader_parameter("teinte_a", Color(d[1]))
	_seed_mat.set_shader_parameter("teinte_b", Color(d[2]))
	_seed_mat.set_shader_parameter("duree", float(d[3]))
	_seed_mm.material_override = _seed_mat
	_seed_mm.set_meta("taille", float(d[4]))
	_seed_mm.set_meta("duree", float(d[3]))
	add_child(_seed_mm)
	_seed_mm.global_transform = Transform3D.IDENTITY


func _sow(p: Vector3, dir: Vector3) -> void:
	_side = -_side
	var side := Vector3(dir.z, 0, -dir.x) * 0.10 * _side
	var s := float(_seed_mm.get_meta("taille")) * randf_range(0.8, 1.2)
	_seed_mm.multimesh.set_instance_transform(_seed_k, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * s), p + side + Vector3(0, 0.012, 0)))
	_seed_mm.multimesh.set_instance_custom_data(_seed_k, Color(_now(), randf(), 0, 0))
	_seed_k = (_seed_k + 1) % SEMIS
	_seed_until = Time.get_ticks_msec() * 0.001 + float(_seed_mm.get_meta("duree")) + 0.3


static func _now() -> float:
	return fposmod(Time.get_ticks_msec() * 0.001, 512.0)


# --- le ruban arc-en-ciel -------------------------------------------------------------------------------------------------------------------

func _make_band() -> void:
	_band = MeshInstance3D.new()
	_band.name = "Ruban"
	_band.mesh = ArrayMesh.new()
	_band.top_level = true
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_band.custom_aabb = AABB(Vector3(-900, -200, -900), Vector3(1800, 400, 1800))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/traine_arc.gdshader")
	_band.material_override = m
	add_child(_band)
	_band.global_transform = Transform3D.IDENTITY


func _draw_band(p: Vector3) -> void:
	## Le ruban passe par là où l'on était, et retombe doucement.
	if _path.is_empty() or _path[0].distance_to(p) > 6.0:
		_path.clear()
		_path.append(p)
	elif _path[0].distance_to(p) > 0.13:
		_path.push_front(p)
		_rest_t = 0.0
		if _path.size() > RUBAN:
			_path.pop_back()
	elif _path.size() > 1 and _rest_t > 0.30:
		_rest_t -= 0.045
		_path.pop_back()                 # à l'arrêt, il se replie
	var am := _band.mesh as ArrayMesh
	am.clear_surfaces()
	if _path.size() < 3:
		return
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var pts := [p] + _path
	var n := pts.size()
	for k in n:
		var a: Vector3 = pts[maxi(k - 1, 0)]
		var b: Vector3 = pts[mini(k + 1, n - 1)]
		var d := (a - b)
		var side := Vector3(-d.z, 0, d.x).normalized() * 0.24
		var q := float(k) / float(n - 1)
		var c: Vector3 = pts[k] + Vector3(0, 0.36 - 0.24 * q + 0.03 * sin(q * 12.0 - Time.get_ticks_msec() * 0.004), 0)
		v.append(c - side * (1.0 - 0.45 * q))
		v.append(c + side * (1.0 - 0.45 * q))
		u.append(Vector2(0, q))
		u.append(Vector2(1, q))
		if k < n - 1:
			ix.append_array([k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or body == null:
		return
	_burst = maxf(0.0, _burst - delta * 0.55)
	var big := 1.0 + 0.55 * sin(_burst * PI)
	for n in _bits:
		if n.name.begins_with("Aura"):
			(n as MeshInstance3D).material_override.set_shader_parameter("force", float(n.get_meta("force", 0.6)) * _shown * (1.0 + 1.6 * _burst))
		elif n is MultiMeshInstance3D:
			n.scale = Vector3.ONE * big
	if _light:
		_light.light_energy = lerpf(_light.light_energy, float(_lamp()) * _shown * lerpf(0.22, 1.0, dark) * (1.0 + 1.5 * _burst), 1.0 - exp(-delta * 4.0))
	var p := body.global_position
	if _seed_mm:
		var d := p - _last if _last != Vector3.INF else Vector3.ZERO
		if _last == Vector3.INF or d.length() > 5.0:
			_last = p
		elif Vector2(d.x, d.z).length() > 0.42 and absf(d.y) < 0.5:
			_sow(p, Vector3(d.x, 0, d.z).normalized())
			_last = p
		if Time.get_ticks_msec() * 0.001 < _seed_until:
			_seed_mat.set_shader_parameter("heure", _now())
	if _band:
		_rest_t += delta
		_draw_band(p)


func _lamp() -> float:
	for id: String in list:
		var f: Dictionary = EFFETS.get(id, {})
		if f.has("l"):
			return float(f.l[1])
	return 0.0
