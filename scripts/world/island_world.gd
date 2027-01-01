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
const SH_NUAGE_SOL := preload("res://shaders/nuage_sol.gdshader")
const SH_NUAGE_MER := preload("res://shaders/mer_nuages.gdshader")
const TEX_ZONES := preload("res://assets/textures/ile_sols.png")
const TEX_DETAIL := preload("res://assets/textures/sol_details.png")
const TEX_ROCHE := preload("res://assets/textures/roche.png")
const TEX_VAGUES := preload("res://assets/textures/eau_vagues.png")
const TEX_CARTE := preload("res://assets/textures/ile_eau.png")
const CELL := 18.0                   ## côté d'une dalle d'herbe
const FAMILLE := {"cerisier": 1, "sapin": 2, "palmier": 2}    ## saisons : cerisier à part, arbres toujours verts
const CROWN := 2.0                   ## rayon moyen d'une couronne d'arbre, en mètres

var data: IslandData
var _cells := 8                      ## dalles d'herbe de chaque côté, et la moitié du terrain qu'elles couvrent : selon la taille de l'île
var _half := 72.0
var day: DayCycle
var eaux: EauDouce
var meshes := {}
var grass_ok: Callable                  ## faux là où un bâtiment, un chemin ou un champ remplace l'herbe
var sea_mat: ShaderMaterial
var sol_mat: ShaderMaterial
var nuage_mat: ShaderMaterial           ## sol du Monde des Nuages, créé à la première visite
var objet_mat: ShaderMaterial
var leaf_mat: ShaderMaterial
var _leaf_kinds := {}
var bush_mat: ShaderMaterial
var leaf_far_mat: ShaderMaterial        ## arbres lointains et ombres : sans trou, plus rapide
var bush_far_mat: ShaderMaterial

var _water: Array[ShaderMaterial] = []  ## eaux douces de l'île affichée
var _grass := {}                        ## dalle -> lots d'herbe
var _grass_mat: ShaderMaterial
var _density := 0.0


func build(d: IslandData, day_cycle: DayCycle) -> void:
	data = d
	day = day_cycle
	_load_meshes()
	_build_ground()
	if Souffle.due():
		await Souffle.wait()
	await _build_water()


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


func change(d: IslandData) -> void:
	## Remplace le sol et les eaux par ceux d'une autre île ; la mer et les matières restent.
	data = d
	for n in ["Sol", "EauDouce"]:
		var old := get_node_or_null(n)
		if old:
			remove_child(old)
			old.queue_free()
	for m in _water:
		day.water_mats.erase(m)
	_water.clear()
	_build_ground()
	_fresh_water()
	sea_mat.shader = SH_NUAGE_MER if data.id() == Nuages.ID else SH_MER
	if data.id() == Nuages.ID:
		sea_mat.set_shader_parameter("matiere", load("res://assets/textures/nuages_sol.png"))
	sea_mat.set_shader_parameter("carte", _map_of("eau"))
	sea_mat.set_shader_parameter("taille_ile", data.size)
	day.above = data.id() == Nuages.ID
	if _grass_mat:
		_grass_mat.set_shader_parameter("zones", _map_of("sols"))
		_grass_mat.set_shader_parameter("taille_ile", data.size)


func _map_of(what: String) -> Texture2D:
	## Texture de l'île affichée : « sols » (herbe, sable…) ou « eau » (profondeur).
	if data.id() != "":
		return load("res://assets/textures/ile_%s_%s.png" % [data.id(), what])
	return TEX_ZONES if what == "sols" else TEX_CARTE


func _build_ground() -> void:
	var sol: Node3D = load("res://assets/models/ile_sol.glb" if data.id() == "" else "res://assets/models/ile_%s_sol.glb" % data.id()).instantiate()
	sol.name = "Sol"
	if sol_mat == null:
		sol_mat = ShaderMaterial.new()
		sol_mat.shader = SH_SOL
		sol_mat.set_shader_parameter("detail", TEX_DETAIL)
		sol_mat.set_shader_parameter("roche", TEX_ROCHE)
	var mat := sol_mat
	if data.id() == Nuages.ID:
		if nuage_mat == null:
			nuage_mat = ShaderMaterial.new()
			nuage_mat.shader = SH_NUAGE_SOL
			nuage_mat.set_shader_parameter("detail", TEX_DETAIL)
			nuage_mat.set_shader_parameter("matiere", load("res://assets/textures/nuages_sol.png"))
		mat = nuage_mat
	mat.set_shader_parameter("zones", _map_of("sols"))
	_cells = maxi(8, ceili((data.size - 32.0) / CELL))
	_half = _cells * CELL * 0.5
	if mat == sol_mat:
		sol_mat.set_shader_parameter("taille_ile", data.size)
		# la cendre du volcan ; ailleurs, les couleurs du dessin d'origine
		var tones: Dictionary = Cimes.ILES[data.id()].sol if Cimes.is_one(data.id()) else {}
		for k: String in ["herbe_a", "herbe_b", "sable_a", "sable_b", "terre", "roche_a", "roche_b"]:
			sol_mat.set_shader_parameter(k, tones.get(k))
		_tint_grass(tones)
	for m: MeshInstance3D in sol.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		m.layers = 1 | 2
		# seules les dalles qui portent la falaise projettent une ombre : deux fois moins de triangles
		if m.mesh.get_aabb().size.y < 3.0:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sol)


func _tint_grass(tones: Dictionary) -> void:
	## Dans la cendre, l'herbe est rousse.
	if _grass_mat:
		for k: String in ["herbe_a", "herbe_b", "pointe"]:
			_grass_mat.set_shader_parameter(k, tones.get("brin_" + k))


func _build_water() -> void:
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = SH_MER
	sea_mat.set_shader_parameter("carte", TEX_CARTE)
	sea_mat.set_shader_parameter("taille_ile", data.size)
	sea_mat.set_shader_parameter("vagues", TEX_VAGUES)
	var near := MeshInstance3D.new()
	near.name = "Mer"
	var pm := PlaneMesh.new()
	pm.size = Vector2(224, 224)          # toute la mer que l'on voit de près : le cadre de la plus grande île
	pm.subdivide_width = 56
	pm.subdivide_depth = 56
	near.mesh = pm
	near.material_override = sea_mat
	add_child(near)
	# large : quatre bandes autour du carré central, sans subdivision
	for r in [Rect2(-272, -272, 544, 160), Rect2(-272, 112, 544, 160), Rect2(-272, -112, 160, 224), Rect2(112, -112, 160, 224)]:
		var q := MeshInstance3D.new()
		var qm := PlaneMesh.new()
		qm.size = r.size
		q.mesh = qm
		q.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
		q.material_override = sea_mat
		add_child(q)
	if Souffle.due():
		await Souffle.wait()
	await _fresh_water()
	day.water_mats.append(sea_mat)


func _fresh_water() -> void:
	## Rivières, bassins et cascades : calculés à partir du niveau d'eau de chaque point.
	eaux = EauDouce.new()
	eaux.name = "EauDouce"
	add_child(eaux)
	await eaux.setup(data, TEX_VAGUES)
	for m: ShaderMaterial in [eaux.mat, eaux.fall_mat]:
		_water.append(m)
		day.water_mats.append(m)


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
			# les deux versions se recouvrent un peu, sans marge : avec une marge, un arbre découvert juste à cette distance
			# n'apparaissait ni de près ni de loin
			if v == "Loin":
				mi.visibility_range_begin = 23.2
			else:
				mi.visibility_range_end = 24.0
		node.add_child(mi)


static func tree_in_the_way(t: Node3D, eye: Vector3, who: Vector3) -> bool:
	## Vrai quand cet arbre, collé à la caméra, a disparu. Un arbre qui cache le joueur, lui, reste entier.
	return tree_fade(t.position, t.scale.y, eye, who) > 0.5


static func tree_fade(at: Vector3, k: float, eye: Vector3, who: Vector3) -> float:
	## Combien cet arbre s'efface, de 0 à 1 : le même calcul que dans le shader du feuillage.
	var c := at + Vector3(0, 2.45 * k, 0)
	return smoothstep(CROWN * k + 2.32, CROWN * k + 2.18, c.distance_to(eye)) * smoothstep(2.5, 3.1, Vector2(at.x - who.x, at.z - who.z).length())


func build_grass(density: float) -> void:
	## Herbe décorative par dalles ; la densité dépend du niveau graphique (0 = aucune).
	for k in _grass:
		for n in _grass[k]:
			n.queue_free()
	_grass.clear()
	_grass_todo.clear()
	_density = density
	if density <= 0.0 or data.id() == Nuages.ID:
		return                           # là-haut, ce sont des fleurs-étoiles qui poussent (CielDecor)
	if _grass_mat == null:
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = SH_HERBE
		_grass_mat.set_shader_parameter("zones", _map_of("sols"))
		_grass_mat.set_shader_parameter("taille_ile", data.size)
		_grass_mat.set_shader_parameter("detail", TEX_DETAIL)
		_tint_grass(Cimes.ILES[data.id()].sol if Cimes.is_one(data.id()) else {})
	for cx in _cells:
		for cz in _cells:
			_grass_cell(Vector2i(cx, cz))
			if Souffle.due():
				await Souffle.wait()


var _grass_todo: Array[Vector2i] = []


func thin_grass(density: float, near: Vector2) -> void:
	## Change la densité de l'herbe pendant la partie : dalle après dalle, en partant du joueur, sans arrêt sur image.
	if density <= 0.0 or _density <= 0.0 and _grass_mat == null:
		build_grass(density)
		return
	_density = density
	_grass_todo.clear()
	for cx in _cells:
		for cz in _cells:
			_grass_todo.append(Vector2i(cx, cz))
	var at := (near + Vector2(_half, _half)) / CELL - Vector2(0.5, 0.5)
	_grass_todo.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return at.distance_squared_to(a) < at.distance_squared_to(b))


func refresh_grass(center: Vector2, radius: float) -> void:
	## Refait seulement les dalles d'herbe autour d'un endroit modifié, une par image pour rester fluide.
	if _density <= 0.0:
		return
	var a := Vector2i(((center - Vector2(radius, radius)) / CELL + Vector2(_half, _half) / CELL).floor())
	var b := Vector2i(((center + Vector2(radius, radius)) / CELL + Vector2(_half, _half) / CELL).floor())
	for cx in range(maxi(a.x, 0), mini(b.x, _cells - 1) + 1):
		for cz in range(maxi(a.y, 0), mini(b.y, _cells - 1) + 1):
			if not _grass_todo.has(Vector2i(cx, cz)):
				_grass_todo.append(Vector2i(cx, cz))


func _process(_delta: float) -> void:
	if not _grass_todo.is_empty():
		_grass_cell(_grass_todo.pop_front())


func _grass_cell(c: Vector2i) -> void:
	for n in _grass.get(c, []):
		n.queue_free()
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + c.x * 131 + c.y * 9973
	var lists := {"herbe": [], "herbe_haute": [], "trefle": []}
	for i in int(440 * _density):
		var x := -_half + (c.x + rng.randf()) * CELL
		var z := -_half + (c.y + rng.randf()) * CELL
		var r := rng.randf()
		var s := rng.randf_range(0.75, 1.25)
		var turn := rng.randf() * TAU
		var tall := rng.randf_range(0.8, 1.15)
		if data.zone(x, z) != IslandData.Zone.HERBE:
			continue
		var h := data.height(x, z)
		if h < 0.95 or Vector2(data.height(x + 0.5, z) - h, data.height(x, z + 0.5) - h).length() > 0.275 or (grass_ok.is_valid() and not grass_ok.call(x, z)):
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
