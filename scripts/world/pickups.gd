class_name Pickups
extends Node3D
## Ce qui se ramasse : coquillages, branches, champignons, fleurs et fruits des arbres.
## Le contenu du jour est tiré d'une graine : seules les choses déjà prises sont enregistrées.

signal picked(id: String, count: int)

const SHORE := [["coquillage_spirale", 30], ["coquillage_eventail", 28], ["etoile_de_mer", 15], ["bois_flotte", 15], ["coquillage_nacre", 6], ["noix_coco", 6]]
const DROPS := [["branche", 62], ["caillou", 38]]
const FRUIT := {"pommier": "pomme", "palmier": "noix_coco"}
const APPLE_SPOTS := [Vector3(0.95, 2.02, 0.62), Vector3(-0.95, 2.10, 0.52), Vector3(0.18, 1.92, -1.05)]
const COCO_SPOTS := [Vector3(0.95, 2.62, 0.34), Vector3(0.62, 2.60, -0.12)]

var world: IslandWorld
var walk: WalkMap
var inter: Interactions
var fx: Effects

var shadows := false
var viewer: Node3D                   ## le joueur, pour savoir quel arbre le cache
var _next_check := 0.0
var _holder: Node3D
var _tree_inter := {}
var _fruit_nodes := {}
var _nacre: StandardMaterial3D
var _bob: Array[Node3D] = []
var _t := 0.0


func build(w: IslandWorld, wm: WalkMap, it: Interactions, e: Effects) -> void:
	world = w
	walk = wm
	inter = it
	fx = e
	_nacre = StandardMaterial3D.new()
	_nacre.vertex_color_use_as_albedo = true
	_nacre.metallic_specular = 0.8
	_nacre.roughness = 0.25
	_nacre.emission_enabled = true
	_nacre.emission = Color("#6a5f8c")
	_nacre.emission_energy_multiplier = 0.4
	for i in world.trees.size():
		var t := world.trees[i]
		var kind: String = t.get_meta("type")
		_tree_inter[i] = inter.add(Interactable.make("arbre", t.position, 1.15, "Secouer", "arbre", {"tree": i, "type": kind}, 0))
	refresh()


func refresh() -> void:
	## (Re)remplit l'île selon le jour et ce qui a déjà été pris.
	if _holder:
		for c in _holder.get_children():
			if c.has_meta("inter"):
				inter.remove(c.get_meta("inter"))
		_holder.queue_free()
	_holder = Node3D.new()
	_holder.name = "Ramassage"
	add_child(_holder)
	_bob.clear()
	_fruit_nodes.clear()
	var st: Dictionary = Jeu.state.world
	var rng := RandomNumberGenerator.new()
	rng.seed = int(st.seed) * 1000 + Clock.day * 17 + 5
	var L := world.data.layout
	_spread(rng, L.rivage, 17, SHORE, "shore", st)
	_spread(rng, L.trouvailles, 13, DROPS, "drops", st)
	var mush := []
	for m in L.champignons:
		mush.append([m.x, m.z])
	_spread(rng, mush, 5, [["champignon", 1]], "mushrooms", st)
	for i in world.flower_slots:
		var s: Array = world.flower_slots[i]
		var taken: bool = _has(st.flowers, i)
		(s[0] as MultiMeshInstance3D).multimesh.set_instance_transform(s[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), s[2].origin) if taken else s[2])
		if not taken:
			var f: Dictionary = L.fleurs[i]
			var it := inter.add(Interactable.make("fleur", s[2].origin, 0.85, "Cueillir", "main", {"id": f.t, "slot": i}, 0))
			var mark := Node.new()
			mark.set_meta("inter", it)
			_holder.add_child(mark)
	for i in world.trees.size():
		_hang_fruits(i, st)


func _has(a: Array, v: int) -> bool:
	for x in a:
		if int(x) == v:
			return true
	return false


func _spread(rng: RandomNumberGenerator, slots: Array, n: int, table: Array, key: String, st: Dictionary) -> void:
	var order := range(slots.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var total := 0
	for t in table:
		total += int(t[1])
	for k in mini(n, order.size()):
		var idx: int = order[k]
		var r := rng.randi_range(0, total - 1)
		var id: String = table[0][0]
		for t in table:
			r -= int(t[1])
			if r < 0:
				id = t[0]
				break
		var yaw := rng.randf() * TAU
		if not _has(st[key], idx):
			var p: Array = slots[idx]
			_ground_item(id, world.ground_pos(p[0], p[1]), yaw, {"key": key, "slot": idx})


func _mesh_node(id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = world.meshes[Db.items[id].mesh]
	for s in mi.mesh.get_surface_count():
		var m: Material = mi.mesh.surface_get_material(s)
		if m and m.resource_name == "nacre":
			mi.set_surface_override_material(s, _nacre)
		else:
			mi.set_surface_override_material(s, world.objet_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func set_detail(with_shadows: bool) -> void:
	## Les petits objets ne projettent une ombre que dans les réglages élevés.
	shadows = with_shadows
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ground_item(id: String, p: Vector3, yaw: float, d := {}) -> Node3D:
	var mi := _mesh_node(id)
	var n := world.data.normal(p.x, p.z)
	mi.position = p
	mi.basis = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw)
	mi.scale = Vector3.ONE * 1.25
	mi.visibility_range_end = 34.0
	_holder.add_child(mi)
	var data := {"id": id, "node": mi}
	data.merge(d)
	var it := inter.add(Interactable.make("objet", p, 1.0, "Ramasser", "main", data, 1))
	mi.set_meta("inter", it)
	return mi


func _hang_fruits(i: int, st: Dictionary) -> void:
	var t := world.trees[i]
	var kind: String = t.get_meta("type")
	if not FRUIT.has(kind) or st.fruits.has(str(i)):
		return
	var list := []
	for s in (APPLE_SPOTS if kind == "pommier" else COCO_SPOTS):
		var mi := _mesh_node(FRUIT[kind])
		mi.scale = Vector3.ONE * (1.35 if kind == "pommier" else 1.1)
		mi.visibility_range_end = 32.0
		mi.visibility_range_begin = 3.2      # le feuillage s'efface près de la caméra, ses fruits aussi
		_holder.add_child(mi)
		mi.global_position = t.to_global(s) - Vector3(0, 0.10, 0)
		list.append(mi)
	_fruit_nodes[i] = list


# --- actions --------------------------------------------------------------------------------

func take(it: Interactable) -> bool:
	## Range un objet ou une fleur dans le sac. Renvoie faux si le sac est plein.
	var id: String = it.data.id
	if not Jeu.can_add(id):
		return false
	var st: Dictionary = Jeu.state.world
	if it.kind == "fleur":
		var i: int = it.data.slot
		st.flowers.append(i)
		var s: Array = world.flower_slots[i]
		(s[0] as MultiMeshInstance3D).multimesh.set_instance_transform(s[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), s[2].origin))
		fx.burst("petale", it.pos + Vector3(0, 0.3, 0), 7)
	else:
		if it.data.has("key"):
			st[it.data.key].append(it.data.slot)
		var n: Node3D = it.data.node
		if is_instance_valid(n):
			n.queue_free()
		fx.burst("etoile", it.pos + Vector3(0, 0.15, 0), 7)
	inter.remove(it)
	Jeu.add_item(id, 1)
	Jeu.state.stats.picked += 1
	picked.emit(id, 1)
	return true


func shake(it: Interactable, player_pos: Vector3) -> String:
	## Secoue un arbre : fait tomber ce qu'il porte. Renvoie une courte phrase s'il ne porte rien.
	var i: int = it.data.tree
	var t := world.trees[i]
	var kind: String = it.data.type
	var tw := create_tween()
	var axis := (t.global_position - player_pos).normalized().cross(Vector3.UP)
	for k in 6:
		var a := deg_to_rad(3.4) * (1.0 - k / 6.0) * (1 if k % 2 == 0 else -1)
		tw.tween_property(t, "quaternion", Quaternion(axis, a) * Quaternion(Vector3.UP, deg_to_rad(world.data.layout.arbres[i].r)), 0.085)
	tw.tween_property(t, "quaternion", Quaternion(Vector3.UP, deg_to_rad(world.data.layout.arbres[i].r)), 0.08)
	var top := t.global_position + Vector3(0, 2.2 * t.scale.y, 0)
	fx.burst("petale" if kind == "cerisier" else "feuille", top, 16)
	Son.play("arbre", -3.0)
	Settings.vibrate(30)
	var st: Dictionary = Jeu.state.world
	if _fruit_nodes.has(i):
		st.fruits[str(i)] = 1
		var list: Array = _fruit_nodes[i]
		_fruit_nodes.erase(i)
		for n in list.size():
			_drop_fruit(list[n], FRUIT[kind], t.global_position, player_pos, n, list.size())
		return ""
	if not st.fruits.has(str(i)):
		st.fruits[str(i)] = 1
		var rng := RandomNumberGenerator.new()
		rng.seed = int(st.seed) * 31 + Clock.day * 101 + i * 7
		var r := rng.randf()
		var id := ""
		if kind == "sapin" and r < 0.45:
			id = "branche"
		elif Clock.is_between(20.5, 5.0) and r > 0.90:
			id = "poussiere_etoile"
		elif kind == "cerisier" and r < 0.18:
			id = "branche"
		if id != "":
			var mi := _mesh_node(id)
			_holder.add_child(mi)
			mi.global_position = top
			_drop_fruit(mi, id, t.global_position, player_pos, 0, 1)
			return ""
	return "Quelques feuilles tombent en dansant."


func _drop_fruit(mi: MeshInstance3D, id: String, trunk: Vector3, player_pos: Vector3, k: int, n: int) -> void:
	var to_p := Vector2(player_pos.x - trunk.x, player_pos.z - trunk.z).normalized()
	var spot := Vector2.INF
	for tries in 14:
		var a := (k - (n - 1) * 0.5) * 0.85 + (tries * 0.45 * (1 if tries % 2 else -1))
		var p := Vector2(trunk.x, trunk.z) + to_p.rotated(a) * (1.05 + 0.12 * (tries % 3))
		if walk.ground_ok(p.x, p.y) and not walk.blocked(p, 0.12):
			spot = p
			break
	if spot == Vector2.INF:
		spot = Vector2(player_pos.x, player_pos.z)
	var g := Vector3(spot.x, walk.height(spot.x, spot.y), spot.y)
	var start := mi.global_position
	mi.visibility_range_end = 0.0
	var tw := create_tween()
	tw.tween_interval(0.20 + k * 0.09)
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(mi):
			mi.global_position = Vector3(lerpf(start.x, g.x, f), lerpf(start.y, g.y, f * f), lerpf(start.z, g.z, f))
			mi.rotation.x = f * 3.0, 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void: Son.play("chute", -5.0, 0.9 + k * 0.1))
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(mi):
			mi.global_position.y = g.y + sin(f * PI) * 0.16, 0.0, 1.0, 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
			_ground_item(id, g, _t))


func _process(delta: float) -> void:
	_t += delta
	if _t > _next_check:
		_next_check = _t + 0.12
		_hide_fruits()


func _hide_fruits() -> void:
	## Les fruits s'effacent avec leur arbre quand il passe devant le joueur.
	var cam := get_viewport().get_camera_3d()
	if cam == null or viewer == null:
		return
	for i in _fruit_nodes:
		var t := world.trees[i]
		var show := t.position.distance_squared_to(cam.global_position) > 220.0 or not IslandWorld.tree_in_the_way(t, cam.global_position, viewer.global_position)
		for f in _fruit_nodes[i]:
			if is_instance_valid(f):
				f.visible = show


func new_day() -> void:
	var st: Dictionary = Jeu.state.world
	st.flowers = []
	st.shore = []
	st.drops = []
	st.mushrooms = []
	st.fruits = {}
	refresh()
