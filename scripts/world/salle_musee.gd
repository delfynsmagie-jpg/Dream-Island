class_name SalleMusee
extends LieuSpecial
## Les deux grandes galeries du musée. À gauche, la galerie des poissons : un bassin de vingt mètres pour la mer, deux vasques pour
## l'eau douce. À droite, la serre : un pot par insecte. Tout ce que l'on a donné y vit ; ce qui manque a déjà sa place.

const MER := Vector3(0, 0, -6.74)    ## le milieu du grand bassin
const VITRE := 3.18                  ## la vitre, devant le milieu du bassin
const FOND := -3.2                   ## et le mur du fond
const EAU := Vector2(0.78, 4.62)     ## du sable à la surface
const VASQUES := [Vector3(-5.2, 0, 1.6), Vector3(5.2, 0, 1.6)]
const EAU_DOUCE := ["riviere", "lac", "etang"]
const AU_SOL := ["p_crabe", "p_homard", "p_ecrevisse", "p_sole", "p_pieuvre", "p_raie", "p_axolotl"]
const LONG := [0.0, 0.40, 0.58, 0.80, 1.05, 1.40, 1.95]      ## longueur montrée, selon la taille de son ombre dans l'eau
const GEANTS := {"p_requin_baleine": 5.0, "p_lune_geante": 2.5, "p_regalec_geant": 5.6}
## ceux qui battent des ailes, ceux qui se gonflent, ceux qui ondulent comme un ruban
const AILES := {"p_raie": 0.30, "p_manta": 0.42}
const SOUFFLE := {"p_meduse": 0.13, "p_pieuvre": 0.05, "p_calmar": 0.05}
const RUBANS := ["p_anguille", "p_ruban", "p_regalec_geant"]
const DEBOUT := ["p_hippocampe", "p_meduse", "p_pieuvre", "p_crabe", "p_homard", "p_ecrevisse", "p_axolotl"]      ## leur corps ne fait pas la vague
## le décor : [modèle, x, z, taille, angle] ; ce qui vient du fond de la mer et du musée
const RECIF := [["rocher_2", -8.9, -1.7, 0.72, 0.4], ["rocher_1", -7.1, -2.2, 0.95, 1.9], ["rocher_3", -9.7, 0.6, 0.70, 0.2], ["rocher_2", 9.2, -1.9, 0.62, 2.6], ["rocher_1", 7.6, -2.4, 0.80, 0.9], ["rocher_3", 9.8, 0.7, 0.62, 4.0],
	["arche_roche", 4.7, -1.9, 0.40, 0.12], ["colonne", 0.9, -2.3, 0.72, 0.2], ["colonne", 2.3, -2.5, 0.72, 1.1], ["colonne_cassee", 1.6, -1.2, 0.72, 0.5], ["hippocampe", -5.3, -2.0, 0.62, 0.5], ["rocher_3", -1.4, -2.6, 0.9, 1.0], ["rocher_3", 3.4, 1.7, 0.34, 2.0], ["rocher_3", -4.4, 1.9, 0.30, 5.0]]
const JARDIN := [["varech", -10.0, -1.2, 0.56, 0.3], ["varech", -6.2, -2.6, 0.60, 2.0], ["varech_2", 3.1, -2.7, 0.66, 1.0], ["varech", 6.9, -2.5, 0.54, 4.0], ["varech_2", 10.0, -0.7, 0.62, 2.2], ["varech_2", -3.7, -2.7, 0.58, 0.8],
	["touffe", -8.0, 1.5, 0.75, 0.0], ["touffe", -5.6, 0.6, 0.62, 1.4], ["touffe", -2.2, 1.9, 0.70, 2.0], ["touffe", 0.3, 0.2, 0.55, 0.6], ["touffe", 2.7, 0.9, 0.72, 4.0], ["touffe", 5.4, 1.6, 0.66, 5.0], ["touffe", 8.2, 0.9, 0.78, 3.0], ["touffe", 6.5, 0.0, 0.5, 1.0],
	["lanternes", -7.6, 0.2, 0.62, 0.3], ["lanternes_v", 7.4, -1.0, 0.62, 1.2], ["lanternes", 0.2, -1.6, 0.50, 2.2]]
const CORAUX := [["corail_cerf", -8.6, 0.0, 1.0, 0.5], ["corail_eventail", -7.3, -0.9, 1.15, 0.3], ["corail_tubes", -9.5, 1.7, 0.80, 2.0], ["corail_cerveau", -6.6, 1.3, 0.90, 1.0], ["anemone", -5.0, 1.4, 0.82, 0.0], ["corail_cerveau", -3.0, 0.7, 0.62, 2.0],
	["corail_eventail", 3.7, -0.6, 1.0, -0.4], ["corail_cerf", 5.9, 0.5, 0.95, 2.0], ["anemone", 4.4, 1.5, 0.78, 1.0], ["corail_tubes", 6.9, 1.6, 0.92, 0.4], ["corail_cerveau", 8.9, 1.8, 0.85, 3.0], ["corail_eventail", 8.3, -0.6, 1.2, 0.2], ["corail_cerf", 9.8, 1.6, 0.72, 1.0],
	["corail_tubes", 0.0, 1.8, 0.55, 0.9], ["anemone", 1.5, 1.5, 0.55, 2.0]]
const VOLE := ["i_pieride", "i_citron", "i_paon", "i_machaon", "i_azure", "i_monarque", "i_papillon_lune", "i_givre", "i_abeille", "i_bourdon", "i_libellule", "i_libellule_rouge", "i_luciole", "i_sphinx", "i_phalene"]

var fish := []                       ## ceux qui nagent
var bugs := []                       ## ceux qui sont posés ou qui volent
var _t := 0.0
var _names: Array[Label3D] = []
var _hold: Node3D                    ## tout ce qui dépend des dons
var _plates := {}                    ## insecte -> son étiquette


func mood() -> Dictionary:
	if lieu == "musee_mer":
		return {"ciel": Color("#9fc4f0"), "sol": Color("#5a78b8"), "bord": Color("#a8e4ff"), "soleil": Color("#d8efff"), "force": 0.78, "fond": Color("#16264f"), "dir": Vector3(-0.22, 0.90, 0.38)}
	return {"ciel": Color("#d6efff"), "sol": Color("#b7cf9a"), "bord": Color("#fff0c4"), "soleil": Color("#fff3d8"), "force": 0.98, "fond": Color("#bfe6ff"), "dir": Vector3(-0.46, 0.76, 0.46)}


func _place() -> void:
	var w := SallesWalk.new()
	walk = w
	w.origin = Vector2(ORIGIN.x, ORIGIN.z)
	view = [6.6, 0.10, 1.05] if lieu == "musee_mer" else [6.0, 0.42]
	haut = 6.0
	if lieu == "musee_mer":
		w.salles = [Rect2(-10.6, -3.2, 21.2, 9.6)]
		rx = 10.6
		rz = 6.4
		front = 6.4
		door = _w(Vector2(0, 4.7))
		_sea_room()
	else:
		w.salles = [Rect2(-12.7, -7.6, 25.4, 13.6)]
		rx = 12.6
		rz = 7.6
		front = 6.0
		door = _w(Vector2(0, 4.6))
		_glass_house()
	_floor(w.salles[0])
	var i := Interactable.make("passage", ORIGIN + Vector3(0, 0.6, w.salles[0].end.y - 0.7), 1.35, "Retourner dans le hall", "porte", {"vers": "musee"}, 1)
	i.stand = _w(Vector2(0, w.salles[0].end.y - 1.5))
	inter.add(i)
	_mat(Vector3(0, 0.034, w.salles[0].end.y - 0.6))
	for k in 3:
		var l := Label3D.new()
		l.font = Style.F_FORT
		l.font_size = 58
		l.pixel_size = 0.0042
		l.outline_size = 16
		l.outline_modulate = Color("#23315f")
		l.modulate = Color("#ffffff")
		l.shaded = false
		l.no_depth_test = true
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.visible = false
		add_child(l)
		_names.append(l)
	refresh()


func _piece(n: String, at: Vector3, yaw := 0.0, tints := {}, shade := true, k := 1.0) -> MeshInstance3D:
	var m := show_mesh("musee", n, at, yaw, tints, shade)
	m.scale = Vector3.ONE * k
	return m


func _floor(r: Rect2) -> void:
	var nx := ceili(r.size.x / 2.0) + 1
	var nz := ceili(r.size.y / 2.0) + 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("musee", "dalle")
	mm.instance_count = nx * nz
	for i in nx:
		for j in nz:
			mm.set_instance_transform(i * nz + j, Transform3D(Basis.IDENTITY, Vector3((i - (nx - 1) * 0.5) * 2.0, 0, r.position.y + j * 2.0)))
	var f := MultiMeshInstance3D.new()
	f.multimesh = mm
	f.material_override = neon({"teinte_a": Color("#5f98e8") if lieu == "musee_mer" else Color("#7fc48c"), "teinte_b": Color("#b9c8ec") if lieu == "musee_mer" else Color("#d9cba9")})
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)


func _mat(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.0)
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#6d5a9a")
	m.material_override = sm
	m.position = at
	add_child(m)
	var s := Sprite3D.new()
	s.texture = Style.icon("musee")
	s.pixel_size = 0.0052
	s.modulate = Color("#ffe08a")
	s.shaded = false
	s.axis = Vector3.AXIS_Y
	s.position = at + Vector3(0, 0.006, 0)
	add_child(s)


func _desk(at: Vector3, yaw: float, kind: String) -> void:
	## Le pupitre : la liste de ce qui est exposé, et de ce qui manque.
	_piece("pupitre", at, yaw, {"teinte_a": Color("#6f8fe0") if kind == "poisson" else Color("#5cbf8a")})
	walk.add_circle(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.34)
	var i := Interactable.make("musee", ORIGIN + at + Vector3(0, 0.8, 0.2), 1.5, "Lire la liste", kind, {"quoi": kind}, 2)
	i.stand = _w(Vector2(at.x, at.z + 1.0))
	inter.add(i)


# --- la galerie des poissons ----------------------------------------------------------------------------------------------------------------

func _glass(size: Vector2, at: Vector3, flat := false) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.orientation = PlaneMesh.FACE_Y if flat else PlaneMesh.FACE_Z
	m.mesh = pm
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/vitre.gdshader")
	s.set_shader_parameter("rond", 1.0 if flat else 0.0)
	s.set_shader_parameter("opaque", 0.26 if flat else 0.11)
	s.set_shader_parameter("rayons", 0.42 if flat else 0.20)
	m.material_override = s
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _water(params := {}) -> ShaderMaterial:
	## La matière de tout ce qui se trouve dans le grand bassin.
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/aquarium.gdshader")
	m.set_shader_parameter("vagues", preload("res://assets/textures/eau_vagues.png"))
	m.set_shader_parameter("devant", ORIGIN.z + MER.z + VITRE)
	m.set_shader_parameter("derriere", ORIGIN.z + MER.z + FOND)
	m.set_shader_parameter("plancher", ORIGIN.y + EAU.x)
	m.set_shader_parameter("plafond", ORIGIN.y + EAU.y)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


static func sand(x: float, z: float) -> float:
	## Hauteur du sable, dans le repère du bassin : la même dune que le modèle (tools/art/musee_salles.py).
	var y := 0.70 + 0.10 * sin(x * 0.9 + z * 0.7) + 0.05 * sin(x * 2.3 - z * 1.7) + 0.55 * pow(clampf((3.2 - z) / 6.4, 0.0, 1.0), 2.0) + 0.16 * exp(-(pow(x + 6.5, 2.0) + pow(z + 1.2, 2.0)) / 5.0)
	return lerpf(0.60, y, smoothstep(0.0, 1.0, (3.1 - z) / 0.7))


func _reef(list: Array, mat: ShaderMaterial, file := "abysses") -> void:
	## Pose un décor : un seul dessin par modèle, quel que soit le nombre d'exemplaires.
	var kinds := {}
	for q: Array in list:
		(kinds.get_or_add(q[0], []) as Array).append(q)
	for n: String in kinds:
		var l: Array = kinds[n]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh(file, n)
		mm.instance_count = l.size()
		for k in l.size():
			var q: Array = l[k]
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3.ONE * float(q[3])), MER + Vector3(q[1], sand(q[1], q[2]) - 0.03, q[2])))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _sheet(size: Vector2, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _bubbles(at: Vector3, high: float, big := 0.05) -> void:
	## Un filet de bulles qui monte jusqu'à la surface.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 6
	mm.mesh = ball
	mm.instance_count = 14
	for i in 14:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.37, 1.0), 0.5 + 0.5 * fposmod(i * 0.77, 1.0), 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = at
	mi.custom_aabb = AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, high + 0.5, 1.2))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bulles.gdshader")
	m.set_shader_parameter("haut", high)
	m.set_shader_parameter("grosseur", big * 2.0)
	mi.material_override = m
	add_child(mi)


func _sea_room() -> void:
	var waves := preload("res://assets/textures/eau_vagues.png")
	_piece("bassin", MER, 0.0, {"teinte_a": Color("#3f63c8")}, false)
	_piece("murs_mer", Vector3.ZERO, 0.0, {"teinte_a": Color("#4a78d8")}, false)
	# l'eau : un fond qui se perd dans le bleu, et le sable où danse la lumière
	var back := _piece("fond_mer", MER, 0.0, {}, false)
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/aquarium_fond.gdshader")
	bm.set_shader_parameter("vagues", waves)
	bm.set_shader_parameter("plancher", ORIGIN.y + EAU.x)
	bm.set_shader_parameter("plafond", ORIGIN.y + EAU.y)
	back.material_override = bm
	_piece("sable_mer", MER, 0.0, {}, false).material_override = _water({"voile": 0.50})
	_glass(Vector2(20.9, 4.05), MER + Vector3(0, 2.72, VITRE))
	# le récif, le jardin d'algues, les coraux
	_reef(RECIF, _water())
	_reef(JARDIN, _water({"souplesse": 0.016}))
	_reef(CORAUX, _water({"souplesse": 0.030, "voile": 0.42}))
	_reef([["corail_a", -6.0, 0.1, 1.2, 0.3], ["corail_b", -9.0, 1.0, 1.1, 1.2], ["corail_b", 5.0, 0.7, 1.2, 0.6], ["corail_a", 7.8, 0.5, 1.3, 2.0], ["eponge", -10.0, 0.0, 1.1, 0.0], ["eponge", 2.2, 0.2, 0.9, 1.0]], _water({"voile": 0.42}), "musee")
	var wreck := _piece("epave", MER + Vector3(-1.9, sand(-1.9, -0.9) + 0.06, -0.9), 0.42, {}, false, 1.25)
	wreck.material_override = _water()
	# une huître géante s'entrouvre sur sa perle
	var at := MER + Vector3(-0.2, sand(-0.2, 1.1) + 0.14, 1.1)
	for q: Array in [["huitre", at, 0.0], ["huitre_haut", at + Vector3(0, 0.02, -0.26), -0.62], ["perle_geante", at + Vector3(0, 0.14, 0.16), 0.0]]:
		var o := show_mesh("abysses", q[0], q[1], 0.0, {}, false)
		o.rotation.x = q[2]
		o.scale = Vector3.ONE * 0.62
		o.material_override = _water({"voile": 0.30})
	_bubbles(at + Vector3(0.1, 0.15, 0.1), EAU.y - 1.0, 0.05)
	_bubbles(MER + Vector3(-1.5, sand(-1.5, -0.9) + 0.4, -0.8), EAU.y - 1.3, 0.07)
	_bubbles(MER + Vector3(7.3, sand(7.3, -1.0) + 0.3, -1.0), EAU.y - 1.2, 0.06)
	_bubbles(MER + Vector3(-8.7, sand(-8.7, -0.4) + 0.3, -0.4), EAU.y - 1.2, 0.05)
	# les rayons du soleil, à travers la surface
	for q: Array in [[-8.0, -0.6, 0.42, 0.10], [-3.6, 0.4, 0.36, -0.16], [1.4, -0.9, 0.44, 0.18], [6.2, 0.2, 0.40, -0.08], [9.2, -1.0, 0.34, 0.14]]:
		var ray := show_mesh("abysses", "rayon", MER + Vector3(q[0], EAU.y, q[1]), float(q[0]), {}, false)
		ray.scale = Vector3(float(q[2]), float(q[2]) * 0.86, float(q[2]))
		ray.rotation.z = q[3]
		var rm := ShaderMaterial.new()
		rm.shader = preload("res://shaders/abysse_rayon.gdshader")
		rm.set_shader_parameter("force", 0.26)
		ray.material_override = rm
	# et la lumière de l'eau qui danse sur le carrelage, devant la vitre
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/reflet_eau.gdshader")
	lm.set_shader_parameter("vagues", waves)
	_sheet(Vector2(20.6, 4.6), Vector3(0, 0.014, MER.z + VITRE + 2.45), lm)
	for v: Vector3 in VASQUES:
		_piece("vasque", v, 0.0, {"teinte_a": Color("#4a9ed8")})
		var wm := ShaderMaterial.new()
		wm.shader = preload("res://shaders/vasque_eau.gdshader")
		wm.set_shader_parameter("vagues", waves)
		_sheet(Vector2(4.06, 4.06), v + Vector3(0, 0.90, 0), wm)
		walk.add_circle(ORIGIN.x + v.x, ORIGIN.z + v.z, 2.36)
		for q: Array in [[1.2, 0.9, 1.0], [-1.0, -1.1, 1.2], [1.35, -0.7, 0.8], [-1.45, 0.5, 0.9], [0.2, 1.55, 0.7]]:
			_lilies.append([_piece("nenuphar", v + Vector3(q[0], 0.905, q[1]), q[0] * 2.0, {}, false, q[2]), v + Vector3(q[0], 0.905, q[1])])
	_desk(Vector3(0, 0, -1.2), 0.0, "poisson")
	for k in 4:
		lights.put("mer%d" % k, ORIGIN + Vector3(-7.8 + 5.2 * k, 2.6, -2.6), Color("#8fd4ff"), 1.0, 6.5)


var _lilies := []                    ## les nénuphars, et leur place


func _put_fish() -> void:
	var rng := RandomNumberGenerator.new()
	var sweet := [[], []]
	for id: String in Musee.members("poisson"):
		if not Musee.has(id):
			continue
		var it: Dictionary = Db.items[id]
		var bb := Modeles.item(id).get_aabb()
		var l: float = GEANTS.get(id, LONG[clampi(int(it.get("ombre", 2)), 1, 6)])
		var s := l / maxf(maxf(bb.size.x, bb.size.y), 0.05)
		rng.seed = hash(id)
		if it.eaux.any(func(e: String) -> bool: return e in EAU_DOUCE):
			var side := 0 if sweet[0].size() <= sweet[1].size() else 1
			sweet[side].append(id)
			var small := minf(1.0, 0.85 / l)
			_swimmer(id, bb, s * small, {"v": VASQUES[side], "r": 0.55 + 0.24 * (sweet[side].size() % 6), "w": rng.randf_range(0.16, 0.34) * (1.0 if sweet[side].size() % 2 == 0 else -1.0), "a": rng.randf() * TAU, "y": 0.50 + 0.07 * (sweet[side].size() % 4), "l": l * small, "id": id})
			continue
		if id in AU_SOL:
			# il se promène sur le sable, s'arrête, repart
			var spot := Vector2(rng.randf_range(-8.6, 8.6), rng.randf_range(0.4, 2.2))
			_swimmer(id, bb, s, {"m": true, "sol": true, "cx": spot.x, "cz": spot.y, "ax": 0.95, "az": 0.45, "w": rng.randf_range(0.05, 0.08), "a": rng.randf() * TAU, "l": l, "id": id, "yaw": 0.0})
			continue
		var big: bool = GEANTS.has(id)
		var many: int = {"p_sardine": 16, "p_maquereau": 11, "p_clown": 4, "p_lanterne": 3}.get(id, 1)      # ceux-là vivent en banc
		# un grand ovale : vers la droite près de la vitre, vers la gauche au fond ; chacun à sa hauteur
		var az := rng.randf_range(0.55, 1.25) if not big else 0.75
		var ax := rng.randf_range(2.2, 4.6) if not big else 9.3 - l * 0.5
		var cx := rng.randf_range(-9.2 + l * 0.5 + ax, 9.2 - l * 0.5 - ax) if not big else 0.0
		var cz := rng.randf_range(0.6, 1.4) if l < 1.0 else (rng.randf_range(-0.7, 0.3) if not big else -0.9)
		if id == "p_clown":
			ax = 0.9
			az = 0.40
			cx = -5.0
			cz = 1.4
		var y := rng.randf_range(1.75, 3.7)
		if big:
			y = {"p_requin_baleine": 3.45, "p_lune_geante": 2.45, "p_regalec_geant": 3.95}[id]
		elif id == "p_clown":
			y = 1.45
		elif id in ["p_hippocampe", "p_meduse"]:
			ax = 0.8
			y = 1.7 if id == "p_hippocampe" else 3.0
		var w := rng.randf_range(0.10, 0.17) * (0.42 if big else (0.35 if id in DEBOUT else 1.0)) * 3.4 / maxf(ax, 1.6)
		var a := rng.randf() * TAU
		var turn := 1.0 if rng.randf() < 0.7 else -1.0
		for k in many:
			var off := Vector3(rng.randfn(0.0, 0.34), rng.randfn(0.0, 0.17), rng.randfn(0.0, 0.17)) if k > 0 else Vector3.ZERO
			_swimmer(id, bb, s, {"m": true, "sol": false, "cx": cx, "cz": cz, "ax": ax, "az": az, "w": w * turn, "a": a - k * 0.035 * turn, "y": y, "l": l, "id": id, "off": off, "b": rng.randf() * TAU, "yaw": 0.0})


func _swimmer(id: String, bb: AABB, s: float, f: Dictionary) -> void:
	var n := Node3D.new()
	_hold.add_child(n)
	var mi := Modeles.show(id)
	mi.scale = Vector3.ONE * s
	mi.position = Vector3(-bb.get_center().x * s, (-bb.position.y if id in AU_SOL else -bb.get_center().y) * s, -bb.get_center().z * s)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# son corps ondule vraiment : plus il est petit, plus il bat vite de la queue
	var c := Modeles.colors(id, 0)
	var band := id in RUBANS
	var m := _water({"teinte_a": c[0], "teinte_b": c[1], "teinte_c": c[2], "longueur": maxf(bb.size.x, 0.02), "milieu": bb.get_center().x, "demi": maxf(bb.size.z * 0.5, 0.02), "graine": float(hash(id) % 628) * 0.01 + float(f.a) * 3.0,
		"allure": clampf(7.5 / maxf(0.45, float(f.l)), 1.3, 11.0) * (0.4 if AILES.has(id) or SOUFFLE.has(id) else 1.0), "ondule": 0.0 if id in DEBOUT or AILES.has(id) else bb.size.x * (0.10 if band else 0.085), "ondes": 7.5 if band else 3.2,
		"ailes": bb.size.z * float(AILES.get(id, 0.0)), "souffle": SOUFFLE.get(id, 0.0), "voile": 0.62 if f.has("m") else 0.0})
	if f.has("v"):
		# dans une vasque, on regarde de haut : l'eau est peu profonde
		m.set_shader_parameter("devant", 9999.0)
		m.set_shader_parameter("derriere", 9998.0)
	for k in mi.mesh.get_surface_count():
		mi.set_surface_override_material(k, m)
	n.add_child(mi)
	f["n"] = n
	fish.append(f)


func _swim(f: Dictionary, t: float) -> Vector3:
	## Où il est à cet instant, dans le bassin.
	var u: float = f.a + t * float(f.w) * TAU + 0.22 * sin(t * 0.31 + float(f.b))
	var o: Vector3 = f.off
	return Vector3(float(f.cx) + sin(u) * float(f.ax) + o.x, float(f.y) + sin(u * 0.5 + float(f.b)) * 0.20 + sin(t * 0.8 + float(f.b)) * 0.05 + o.y, clampf(float(f.cz) + cos(u) * float(f.az) + o.z, FOND + 0.8, VITRE - 0.35))


# --- la serre aux insectes -----------------------------------------------------------------------------------------------------------------------

static func pot(k: int) -> Vector3:
	## Quarante pots, quatre rangs de dix ; l'arbre pousse au milieu.
	return Vector3(-10.8 + 2.4 * (k % 10), 0, -6.0 + 2.45 * (k / 10))


func _glass_house() -> void:
	dome({"zenith": Color("#6db4f4"), "horizon": Color("#dff4ff"), "lueur": Color(1.0, 0.95, 0.80, 0.7), "nuage_clair": Color("#ffffff"), "nuage_ombre": Color("#cfe2f6"),
		"soleil_dir": Vector3(-0.42, 0.5, -0.55).normalized(), "lune_dir": Vector3(0, -1, 0), "etoiles": 0.0, "couverture": 0.42})
	_piece("serre", Vector3.ZERO, 0.0, {}, true)
	var hedge := MultiMesh.new()
	hedge.transform_format = MultiMesh.TRANSFORM_3D
	hedge.mesh = Modeles.mesh("musee", "haie")
	hedge.instance_count = 26
	for k in 14:
		hedge.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.05), Vector3(-13.0 + 2.0 * k, 0, -8.7)))
	for k in 12:
		var s := -1.0 if k < 6 else 1.0
		hedge.set_instance_transform(14 + k, Transform3D(Basis(Vector3.UP, PI * 0.5 * -s), Vector3(s * 13.75, 0, -7.4 + 2.0 * (k % 6))))
	var green := MultiMeshInstance3D.new()
	green.multimesh = hedge
	green.material_override = neon()
	green.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(green)
	_piece("arbre_serre", Vector3(0, 0, -2.35))
	walk.add_circle(ORIGIN.x, ORIGIN.z - 2.35, 0.75)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("musee", "socle_fleur")
	var all := Musee.members("insecte")
	mm.instance_count = all.size()
	for k in all.size():
		var p := pot(k)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3), p))
		walk.add_circle(ORIGIN.x + p.x, ORIGIN.z + p.z, 0.46)
		var l := Label3D.new()
		l.font = Style.F_FORT
		l.font_size = 54
		l.pixel_size = 0.0036
		l.outline_size = 14
		l.outline_modulate = Color("#2f5a46")
		l.shaded = false
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = p + Vector3(0, 0.30, 0.52)
		add_child(l)
		_plates[all[k]] = l
		var i := Interactable.make("insecte_musee", ORIGIN + p + Vector3(0, 0.6, 0.2), 1.25, "Regarder", "insecte", {"id": all[k]}, 2)
		i.stand = _w(Vector2(p.x, p.z + 1.05))
		inter.add(i)
	var pots := MultiMeshInstance3D.new()
	pots.multimesh = mm
	pots.material_override = neon({"teinte_a": Color("#f4e6d2")})
	pots.custom_aabb = AABB(Vector3(-13, -0.1, -8), Vector3(26, 2, 14))
	add_child(pots)
	_desk(Vector3(-3.6, 0, 4.2), 0.25, "insecte")


func _put_bugs() -> void:
	var all := Musee.members("insecte")
	for k in all.size():
		var id: String = all[k]
		var p := pot(k)
		var l: Label3D = _plates[id]
		if not Musee.has(id):
			l.text = "?"
			l.modulate = Color("#e6dcff")
			var q := Label3D.new()
			q.text = "?"
			q.font = Style.F_TITRE
			q.font_size = 120
			q.pixel_size = 0.0045
			q.outline_size = 20
			q.outline_modulate = Color("#6d5fae")
			q.modulate = Color("#d9cdfb")
			q.shaded = false
			q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			q.position = p + Vector3(0, 1.0, 0)
			_hold.add_child(q)
			l.text = "À trouver"
			continue
		l.text = Db.items[id].nom
		l.modulate = Color("#ffffff")
		var bb := Modeles.item(id).get_aabb()
		var s := (1.05 if id in VOLE else 0.86) / maxf(maxf(bb.size.x, bb.size.z), 0.05)
		var n := Node3D.new()
		n.position = p
		_hold.add_child(n)
		var mi := Modeles.show(id)
		mi.scale = Vector3.ONE * s
		mi.position = Vector3(-bb.get_center().x * s, -bb.position.y * s, -bb.get_center().z * s)
		n.add_child(mi)
		bugs.append({"n": n, "m": mi, "s": s, "x": -bb.get_center().x * s, "vole": id in VOLE, "y": 1.08 if id in VOLE else 0.67, "a": float(k) * 1.7, "id": id})


# --- la vie --------------------------------------------------------------------------------------------------------------------------------------------

func refresh() -> void:
	## Tout ce que le musée possède en ce moment.
	if _hold:
		_hold.queue_free()
	_hold = Node3D.new()
	add_child(_hold)
	fish.clear()
	bugs.clear()
	if lieu == "musee_mer":
		_put_fish()
	else:
		_put_bugs()
	_live(0.0)


func _process(delta: float) -> void:
	_live(delta)


func _live(delta: float) -> void:
	_t += delta
	for k in _lilies.size():
		var q: Array = _lilies[k]
		(q[0] as Node3D).position = (q[1] as Vector3) + Vector3(sin(_t * 0.35 + k) * 0.05, sin(_t * 1.1 + k * 2.1) * 0.006, cos(_t * 0.28 + k * 1.7) * 0.05)
	for f: Dictionary in fish:
		var n: Node3D = f.n
		if f.has("m") and f.sol:
			# il marche un peu, s'arrête, puis repart
			var c := _t * float(f.w) + float(f.a)
			var u := floorf(c * 4.0) * 0.25 + smoothstep(0.35, 1.0, fposmod(c * 4.0, 1.0)) * 0.25
			var was := n.position
			var x := float(f.cx) + sin(u * TAU) * float(f.ax)
			var z := float(f.cz) + cos(u * TAU) * float(f.az)
			n.position = MER + Vector3(x, sand(x, z) + 0.01, z)
			var d := n.position - was
			if Vector2(d.x, d.z).length() > 0.0004:
				f.yaw = lerp_angle(f.yaw, atan2(-d.z, d.x) + (PI * 0.5 if f.id == "p_crabe" else 0.0), 1.0 - exp(-delta * 4.0))      # le crabe marche de côté
			n.rotation.y = f.yaw
		elif f.has("m"):
			var p := _swim(f, _t)
			var q := _swim(f, _t + 0.08)
			var d := q - p
			n.position = MER + p
			if f.id in ["p_hippocampe", "p_meduse"]:
				n.rotation.y = sin(_t * 0.25 + float(f.b)) * 0.7
				n.rotation.z = sin(_t * 0.6 + float(f.b)) * 0.06
			else:
				var yaw := atan2(-d.z, d.x)
				f.yaw = yaw if delta <= 0.0 else lerp_angle(f.yaw, yaw, 1.0 - exp(-delta * 5.0))
				n.rotation.y = f.yaw
				n.rotation.z = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.35, 0.35)
		else:
			var u: float = f.a + _t * float(f.w)
			var v: Vector3 = f.v
			n.position = v + Vector3(cos(u) * float(f.r), f.y, -sin(u) * float(f.r))
			n.rotation.y = u + (PI * 0.5 if float(f.w) > 0.0 else -PI * 0.5) + sin(_t * 2.0 + float(f.a)) * 0.08
	for b: Dictionary in bugs:
		var n: Node3D = b.n
		n.rotation.y = sin(_t * 0.45 + float(b.a)) * 0.7
		if b.vole:
			n.position.y = float(b.y) + sin(_t * 1.7 + float(b.a)) * 0.07
			var flap := 0.62 + 0.38 * absf(sin(_t * 7.0 + float(b.a)))
			(b.m as MeshInstance3D).scale.x = float(b.s) * flap
			(b.m as MeshInstance3D).position.x = float(b.x) * flap
		else:
			n.position.y = float(b.y)


func tell_names(p: Vector2) -> void:
	## Écrit le nom des poissons les plus proches du visiteur ; dans la serre, celui des pots d'à côté.
	if lieu != "musee_mer":
		for id: String in _plates:
			var l: Label3D = _plates[id]
			l.visible = Vector2(l.position.x, l.position.z).distance_to(p) < 4.4
		return
	var l := []
	for f: Dictionary in fish:
		var q: Vector3 = (f.n as Node3D).position
		var d := absf(q.x - p.x) + maxf(0.0, p.y - 0.5) * 0.4 if f.has("m") else Vector2(q.x, q.z).distance_to(p)
		if d < (3.0 if f.has("m") else 3.3) and not l.any(func(o: Array) -> bool: return o[1].id == f.id):
			l.append([d + (0.0 if f.has("m") else 0.4), f])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in _names.size():
		_names[k].visible = k < l.size()
		if k < l.size():
			var f: Dictionary = l[k][1]
			_names[k].text = Db.items[f.id].nom
			_names[k].position = (f.n as Node3D).position + Vector3(0, 0.26 + float(f.l) * (0.24 if f.has("m") else 0.16), 0.3)
