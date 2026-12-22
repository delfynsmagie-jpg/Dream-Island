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
const CROWN := 2.0                   ## rayon moyen d'une couronne d'arbre, en mètres

const FLOWER_COLORS := {
	"tulipe": ["#ff6f7d", "#ffc24a", "#fff3f0", "#b98cf2"],
	"cosmos": ["#ff9ccb", "#ffffff", "#f1629c", "#ffd9e8"],
	"jacinthe": ["#8f8cf5", "#6fb6f7", "#f7a5d4", "#fdf6ff"],
	"marguerite": ["#ffffff", "#fff2b0", "#ffd3dc", "#ffffff"],
}

var data: IslandData
var day: DayCycle
var meshes := {}
var grass_nodes: Array[MultiMeshInstance3D] = []
var flower_nodes: Array[MultiMeshInstance3D] = []
var trees: Array[Node3D] = []
var bushes: Array[Node3D] = []
var flower_slots := {}          ## index de fleur -> [MultiMeshInstance3D, index, transform]
var sea_mat: ShaderMaterial
var objet_mat: ShaderMaterial
var leaf_mat: ShaderMaterial
var bush_mat: ShaderMaterial
var leaf_far_mat: ShaderMaterial        ## arbres lointains et ombres : sans trou, plus rapide
var bush_far_mat: ShaderMaterial

var _fresh_mats: Array[ShaderMaterial] = []


func build(d: IslandData, day_cycle: DayCycle) -> void:
	data = d
	day = day_cycle
	_load_meshes()
	_build_ground()
	_build_water()
	_build_trees()
	_build_scatter()
	_build_flowers()


func _load_meshes() -> void:
	for f in ["arbres", "plantes", "fleurs", "objets"]:
		var inst: Node = load("res://assets/models/%s.glb" % f).instantiate()
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			meshes[String(m.name)] = m.mesh
		inst.free()
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = SH_LEAF
	leaf_mat.set_shader_parameter("couronne", CROWN)
	bush_mat = ShaderMaterial.new()
	bush_mat.shader = SH_LEAF
	leaf_far_mat = ShaderMaterial.new()
	leaf_far_mat.shader = SH_LEAF_FAR
	leaf_far_mat.set_shader_parameter("couronne", CROWN)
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


func _build_trees() -> void:
	var holder := Node3D.new()
	holder.name = "Arbres"
	add_child(holder)
	for i in data.layout.arbres.size():
		var t: Dictionary = data.layout.arbres[i]
		var node := Node3D.new()
		node.position = ground_pos(t.x, t.z)
		node.rotation_degrees.y = t.r
		node.scale = Vector3.ONE * float(t.s)
		node.set_meta("type", t.t)
		node.set_meta("index", i)
		_plant(node, t.t)
		holder.add_child(node)
		trees.append(node)


func _plant(node: Node3D, kind: String) -> void:
	## Trois versions d'un végétal : détaillée, lointaine, et une silhouette simple qui projette l'ombre.
	for v in ["Pres", "Loin", "Ombre"]:
		var mi := MeshInstance3D.new()
		mi.name = v
		mi.mesh = meshes[kind + ("" if v == "Pres" else "_loin")]
		if v == "Pres":
			mi.material_override = bush_mat if kind.begins_with("buisson") else leaf_mat
		else:
			mi.material_override = bush_far_mat if kind.begins_with("buisson") else leaf_far_mat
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


func _build_scatter() -> void:
	var holder := Node3D.new()
	holder.name = "Details"
	add_child(holder)
	for b in data.layout.buissons:
		var node := Node3D.new()
		node.position = ground_pos(b.x, b.z)
		node.rotation_degrees.y = b.r
		node.scale = Vector3.ONE * float(b.s)
		_plant(node, b.t)
		holder.add_child(node)
		bushes.append(node)
	var by := {}
	for r in data.layout.rochers:
		by.get_or_add(r.t, []).append(r)
	for kind in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[kind]
		mm.instance_count = by[kind].size()
		for i in by[kind].size():
			var r: Dictionary = by[kind][i]
			var b := Basis(Vector3.UP, deg_to_rad(r.r)).scaled(Vector3.ONE * float(r.s))
			mm.set_instance_transform(i, Transform3D(b, ground_pos(r.x, r.z) - Vector3(0, 0.08 * r.s, 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = objet_mat
		mmi.layers = 1 | 2
		holder.add_child(mmi)


func _build_flowers() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SH_FLEUR
	var groups := {}
	for i in data.layout.fleurs.size():
		var f: Dictionary = data.layout.fleurs[i]
		var key := "%s|%d|%d" % [f.t, floori(f.x / 27.0), floori(f.z / 27.0)]
		groups.get_or_add(key, []).append(i)
	for key in groups:
		var kind: String = key.split("|")[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = meshes["fleur_" + kind]
		mm.instance_count = groups[key].size()
		var mmi := MultiMeshInstance3D.new()
		for j in groups[key].size():
			var idx: int = groups[key][j]
			var f: Dictionary = data.layout.fleurs[idx]
			var rng := RandomNumberGenerator.new()
			rng.seed = idx * 7919 + 13
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.92, 1.18))
			var tr := Transform3D(b, ground_pos(f.x, f.z))
			mm.set_instance_transform(j, tr)
			mm.set_instance_color(j, Color.WHITE)
			mm.set_instance_custom_data(j, Color(FLOWER_COLORS[kind][int(f.c)]))
			flower_slots[idx] = [mmi, j, tr]
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visibility_range_end = 60.0
		add_child(mmi)
		flower_nodes.append(mmi)


static func tree_in_the_way(t: Node3D, eye: Vector3, who: Vector3) -> bool:
	## Vrai quand cet arbre cache le joueur (même calcul que dans le shader du feuillage).
	var k := t.scale.y
	var c := t.position + Vector3(0, 2.45 * k, 0)
	var to := who + Vector3(0, 0.7, 0) - eye
	var d := c.distance_to(eye + to * clampf((c - eye).dot(to) / maxf(to.length_squared(), 0.001), 0.0, 1.0))
	return d < CROWN * k + 0.3 and Vector2(t.position.x - who.x, t.position.z - who.z).length() > 2.8


func set_detail(leaf: float, flowers: float) -> void:
	## Distances d'affichage selon le niveau graphique.
	for pair in [[trees, leaf + 2.0], [bushes, leaf * 0.7 + 2.0]]:
		for t in pair[0]:
			(t.get_node("Pres") as MeshInstance3D).visibility_range_end = pair[1]
			(t.get_node("Loin") as MeshInstance3D).visibility_range_begin = pair[1]
	for f in flower_nodes:
		f.visibility_range_end = flowers
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if flowers > 40.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func build_grass(density: float) -> void:
	## Herbe décorative par dalles ; la densité dépend du niveau graphique (0 = aucune).
	for g in grass_nodes:
		g.queue_free()
	grass_nodes.clear()
	if density <= 0.0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SH_HERBE
	mat.set_shader_parameter("zones", TEX_ZONES)
	mat.set_shader_parameter("detail", TEX_DETAIL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var half := 46.0
	var cells := ceili(half * 2.0 / CELL)
	for cx in cells:
		for cz in cells:
			var lists := {"herbe": [], "herbe_haute": [], "trefle": []}
			var count := int(440 * density)
			for i in count:
				var x := -half + (cx + rng.randf()) * CELL
				var z := -half + (cz + rng.randf()) * CELL
				if data.zone(x, z) != IslandData.Zone.HERBE:
					continue
				var h := data.height(x, z)
				if h < 0.95 or data.slope(x, z) > 0.55 or _near_building(x, z):
					continue
				var r := rng.randf()
				var kind := "herbe" if r < 0.78 else ("herbe_haute" if r < 0.90 else "trefle")
				var s := rng.randf_range(0.75, 1.25)
				lists[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.15), s)), Vector3(x, h, z)))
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
				mmi.material_override = mat
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.visibility_range_end = 44.0
				add_child(mmi)
				grass_nodes.append(mmi)


func _near_building(x: float, z: float) -> bool:
	var m: Dictionary = data.layout.maison
	if Vector2(x - m.x, z - m.z).length() < 3.1:
		return true
	return false
