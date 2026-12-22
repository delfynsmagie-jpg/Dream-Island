class_name IslandWorld
extends Node3D
## Construit l'île à partir de ses données : sol, eau, arbres, fleurs, herbe et décors.

const SH_SOL := preload("res://shaders/sol.gdshader")
const SH_LEAF := preload("res://shaders/feuillage.gdshader")
const SH_LEAF_FAR := preload("res://shaders/feuillage_loin.gdshader")
const SH_HERBE := preload("res://shaders/herbe.gdshader")
const SH_FLEUR := preload("res://shaders/fleur.gdshader")
const SH_OBJET := preload("res://shaders/objet.gdshader")
const SH_MER := preload("res://shaders/mer.gdshader")
const SH_DOUCE := preload("res://shaders/eau_douce.gdshader")
const SH_CASCADE := preload("res://shaders/cascade.gdshader")
const TEX_ZONES := preload("res://assets/textures/ile_sols.png")
const TEX_DETAIL := preload("res://assets/textures/sol_details.png")
const TEX_VAGUES := preload("res://assets/textures/eau_vagues.png")
const TEX_CARTE := preload("res://assets/textures/ile_eau.png")
const CELL := 18.0
const FAMILLE := {"cerisier": 1, "sapin": 2, "palmier": 2}    ## saisons : cerisier à part, arbres toujours verts
const CROWN := 2.0                   ## rayon moyen d'une couronne d'arbre, en mètres
const GRASS_HALF := 46.0
const GRASS_CELLS := 6

var data: IslandData
var day: DayCycle
var meshes := {}
var grass_ok: Callable                  ## faux là où un bâtiment, un chemin ou un champ remplace l'herbe
var sea_mat: ShaderMaterial
var sol_mat: ShaderMaterial
var objet_mat: ShaderMaterial
var leaf_mat: ShaderMaterial
var _leaf_kinds := {}
var bush_mat: ShaderMaterial
var leaf_far_mat: ShaderMaterial        ## arbres lointains et ombres : sans trou, plus rapide
var bush_far_mat: ShaderMaterial

var _fresh_mats: Array[ShaderMaterial] = []
var _grass := {}                        ## dalle -> lots d'herbe
var _grass_mat: ShaderMaterial
var _density := 0.0


func build(d: IslandData, day_cycle: DayCycle) -> void:
	data = d
	day = day_cycle
	_load_meshes()
	_build_ground()
	_build_water()


func _load_meshes() -> void:
	for f in ["arbres", "plantes", "fleurs"]:
		meshes.merge(Modeles.all(f))
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = SH_LEAF
	leaf_mat.set_shader_parameter("couronne", CROWN)
	bush_mat = ShaderMaterial.new()
	bush_mat.shader = SH_LEAF
	leaf_far_mat = ShaderMaterial.new()
	leaf_far_mat.shader = SH_LEAF_FAR
	leaf_far_mat.set_shader_parameter("couronne", CROWN)
	for k in [1, 2]:
		_leaf_kinds[k] = [leaf_mat.duplicate(), leaf_far_mat.duplicate()]
		for m: ShaderMaterial in _leaf_kinds[k]:
			m.set_shader_parameter("espece", float(k))
	bush_far_mat = ShaderMaterial.new()
	bush_far_mat.shader = SH_LEAF_FAR
	objet_mat = ShaderMaterial.new()
	objet_mat.shader = SH_OBJET


func _build_ground() -> void:
	var sol: Node3D = load("res://assets/models/ile_sol.glb").instantiate()
	sol.name = "Sol"
	var mat := ShaderMaterial.new()
	mat.shader = SH_SOL
	mat.set_shader_parameter("zones", TEX_ZONES)
	mat.set_shader_parameter("detail", TEX_DETAIL)
	sol_mat = mat
	for m: MeshInstance3D in sol.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		m.layers = 1 | 2
		# seules les dalles qui portent la falaise projettent une ombre : deux fois moins de triangles
		if m.mesh.get_aabb().size.y < 3.0:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sol)


func _build_water() -> void:
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = SH_MER
	sea_mat.set_shader_parameter("carte", TEX_CARTE)
	sea_mat.set_shader_parameter("vagues", TEX_VAGUES)
	var near := MeshInstance3D.new()
	near.name = "Mer"
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	pm.subdivide_width = 40
	pm.subdivide_depth = 40
	near.mesh = pm
	near.material_override = sea_mat
	add_child(near)
	# large : quatre bandes autour du carré central, sans subdivision
	for r in [Rect2(-240, -240, 480, 160), Rect2(-240, 80, 480, 160), Rect2(-240, -80, 160, 160), Rect2(80, -80, 160, 160)]:
		var q := MeshInstance3D.new()
		var qm := PlaneMesh.new()
		qm.size = r.size
		q.mesh = qm
		q.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
		q.material_override = sea_mat
		add_child(q)
	var eau: Node3D = load("res://assets/models/ile_eau.glb").instantiate()
	eau.name = "EauDouce"
	var foot: Array = data.layout.cascade.pied
	for m: MeshInstance3D in eau.find_children("*", "MeshInstance3D", true, false):
		var mat := ShaderMaterial.new()
		if String(m.name) == "cascade":
			mat.shader = SH_CASCADE
		else:
			mat.shader = SH_DOUCE
			mat.set_shader_parameter("courant", 0.0 if String(m.name) in ["bassin", "source"] else 0.62)
			if String(m.name) in ["bassin", "riviere"]:
				mat.set_shader_parameter("chute", Vector3(foot[0], foot[1], foot[2]))
			_fresh_mats.append(mat)
		mat.set_shader_parameter("vagues", TEX_VAGUES)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		day.water_mats.append(mat)
	add_child(eau)
	day.water_mats.append(sea_mat)


func ground_pos(x: float, z: float) -> Vector3:
	return Vector3(x, data.height(x, z), z)


func _plant(node: Node3D, kind: String) -> void:
	## Trois versions d'un végétal : détaillée, lointaine, et une silhouette simple qui projette l'ombre.
	for v in ["Pres", "Loin", "Ombre"]:
		var mi := MeshInstance3D.new()
		mi.name = v
		mi.mesh = meshes[kind + ("" if v == "Pres" else "_loin")]
		var near: int = 0 if v == "Pres" else 1
		if kind.begins_with("buisson"):
			mi.material_override = [bush_mat, bush_far_mat][near]
		else:
			mi.material_override = _leaf_kinds.get(FAMILLE.get(kind, 0), [leaf_mat, leaf_far_mat])[near]
		mi.layers = 1 | 2
		if v == "Ombre":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mi.visibility_range_end = 60.0
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if v == "Loin":
				mi.visibility_range_begin = 24.0
				mi.visibility_range_begin_margin = 1.5
			else:
				mi.visibility_range_end = 24.0
				mi.visibility_range_end_margin = 1.5
		node.add_child(mi)


static func tree_in_the_way(t: Node3D, eye: Vector3, who: Vector3) -> bool:
	## Vrai quand cet arbre cache le joueur (même calcul que dans le shader du feuillage).
	var k := t.scale.y
	var c := t.position + Vector3(0, 2.45 * k, 0)
	var to := who + Vector3(0, 0.7, 0) - eye
	var d := c.distance_to(eye + to * clampf((c - eye).dot(to) / maxf(to.length_squared(), 0.001), 0.0, 1.0))
	return d < CROWN * k + 0.3 and Vector2(t.position.x - who.x, t.position.z - who.z).length() > 2.8


func build_grass(density: float) -> void:
	## Herbe décorative par dalles ; la densité dépend du niveau graphique (0 = aucune).
	for k in _grass:
		for n in _grass[k]:
			n.queue_free()
	_grass.clear()
	_density = density
	if density <= 0.0:
		return
	if _grass_mat == null:
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = SH_HERBE
		_grass_mat.set_shader_parameter("zones", TEX_ZONES)
		_grass_mat.set_shader_parameter("detail", TEX_DETAIL)
	for cx in GRASS_CELLS:
		for cz in GRASS_CELLS:
			_grass_cell(Vector2i(cx, cz))


func refresh_grass(center: Vector2, radius: float) -> void:
	## Refait seulement les dalles d'herbe autour d'un endroit modifié.
	if _density <= 0.0:
		return
	var a := Vector2i(((center - Vector2(radius, radius)) / CELL + Vector2(GRASS_HALF, GRASS_HALF) / CELL).floor())
	var b := Vector2i(((center + Vector2(radius, radius)) / CELL + Vector2(GRASS_HALF, GRASS_HALF) / CELL).floor())
	for cx in range(maxi(a.x, 0), mini(b.x, GRASS_CELLS - 1) + 1):
		for cz in range(maxi(a.y, 0), mini(b.y, GRASS_CELLS - 1) + 1):
			_grass_cell(Vector2i(cx, cz))


func _grass_cell(c: Vector2i) -> void:
	for n in _grass.get(c, []):
		n.queue_free()
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + c.x * 131 + c.y * 9973
	var lists := {"herbe": [], "herbe_haute": [], "trefle": []}
	for i in int(440 * _density):
		var x := -GRASS_HALF + (c.x + rng.randf()) * CELL
		var z := -GRASS_HALF + (c.y + rng.randf()) * CELL
		var r := rng.randf()
		var s := rng.randf_range(0.75, 1.25)
		var turn := rng.randf() * TAU
		var tall := rng.randf_range(0.8, 1.15)
		if data.zone(x, z) != IslandData.Zone.HERBE:
			continue
		var h := data.height(x, z)
		if h < 0.95 or data.slope(x, z) > 0.55 or (grass_ok.is_valid() and not grass_ok.call(x, z)):
			continue
		var kind := "herbe" if r < 0.78 else ("herbe_haute" if r < 0.90 else "trefle")
		lists[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s, s * tall, s)), Vector3(x, h, z)))
	for kind in lists:
		if lists[kind].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[kind]
		mm.instance_count = lists[kind].size()
		for i in lists[kind].size():
			mm.set_instance_transform(i, lists[kind][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _grass_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 44.0
		add_child(mmi)
		out.append(mmi)
	_grass[c] = out
