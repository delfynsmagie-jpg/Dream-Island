class_name Pickups
extends Node3D
## Ce qui se ramasse : coquillages, branches, champignons, fruits, bûches, minerais.
## Le contenu du jour est tiré d'une graine : seules les choses déjà prises sont enregistrées.

signal picked(id: String, count: int)
signal shaken(kind: String, id: String)                 ## arbre secoué, rocher frappé : les amis le voient aussi

const SHORE := [["coquillage_spirale", 29], ["coquillage_eventail", 27], ["etoile_de_mer", 14], ["bois_flotte", 14], ["coquillage_nacre", 6], ["noix_coco", 6], ["bouteille", 4]]
const DROPS := [["branche", 44], ["caillou", 27], ["fibre", 21], ["argile", 8]]
## toujours présents chaque matin : de quoi fabriquer les premiers outils et aider Aubin, quelle que soit la chance
const SURE := ["branche", "caillou", "branche", "caillou", "branche", "caillou", "fibre", "branche", "caillou", "branche", "caillou", "fibre", "branche", "caillou", "fibre", "argile", "argile", "caillou"]
const SURE_SHORE := ["coquillage_spirale", "coquillage_eventail", "coquillage_spirale", "coquillage_eventail", "coquillage_spirale"]
const APPLE_SPOTS := [Vector3(0.95, 2.02, 0.62), Vector3(-0.95, 2.10, 0.52), Vector3(0.18, 1.92, -1.05)]
const COCO_SPOTS := [Vector3(0.95, 2.62, 0.34), Vector3(0.62, 2.60, -0.12)]
const ROCK := [["caillou", 46], ["argile", 22], ["minerai", 26], ["cristal", 6]]
const ROCK_HITS := 4                 ## coups utiles par rocher et par jour
const WOOD_HITS := 3                 ## bûches par arbre et par jour
const REACH := 1.25                  ## ce que l'on a fait tomber vient au joueur s'il reste à côté

var world: IslandWorld
var nature: Nature
var walk: WalkMap
var inter: Interactions
var fx: Effects

var shadows := false
var viewer: Node3D                   ## le joueur, pour savoir quel arbre le cache
var _next_check := 0.0
var _holder: Node3D
var _fruit_nodes := {}
var _nacre: StandardMaterial3D
var _t := 0.0
var _fallen: Array = []              ## [interaction, instant de la chute]
var ground := {}                     ## ce qui attend au sol aujourd'hui : « rivage:12 » -> [objet, x, z, angle]
var _laid := {}                      ## « rivage:12 » -> affichage


func build(w: IslandWorld, n: Nature, wm: WalkMap, it: Interactions, e: Effects) -> void:
	world = w
	nature = n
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


func clear() -> void:
	# ce qui est resté au sol après un coup d'outil n'est pas perdu : il attend dans la réserve
	for f in _fallen:
		if is_instance_valid(f[0].data.node) and f[0].enabled:
			Jeu.state.reserve[f[0].data.id] = Jeu.stored(f[0].data.id) + 1
	_fallen.clear()
	if _holder:
		for c in _holder.get_children():
			if c.has_meta("inter"):
				inter.remove(c.get_meta("inter"))
		_holder.queue_free()
	_holder = Node3D.new()
	_holder.name = "Ramassage"
	add_child(_holder)
	_fruit_nodes.clear()
	_laid.clear()
	ground.clear()


func refresh() -> void:
	## (Re)remplit l'île selon le jour et ce qui a déjà été pris.
	clear()
	if Jeu.guest():
		# chez un ami, c'est son téléphone qui sait ce qui reste à ramasser
		for k: String in Jeu.visite.get("sol", {}):
			lay(k, Jeu.visite.sol[k])
		for id in nature.trees:
			hang_fruits(id)
		return
	var st: Dictionary = Jeu.monde.pris
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Jeu.monde.graine) * 1000 + Clock.day * 17 + 5
	var L := world.data.layout
	var loot: Dictionary = Voyages.ILES[world.data.id()].butin if world.data.id() != "" else {}
	var more := 6 if not Jeu.away() and Mairie.has("plage") else 0
	_spread(rng, L.rivage, int(loot.get("rivage_n", 17 + more)), loot.get("rivage", SHORE), "rivage", st, SURE_SHORE if world.data.id() == "" else [])
	_spread(rng, L.trouvailles, int(loot.get("trouvailles_n", 24)), loot.get("trouvailles", DROPS), "trouvailles", st, SURE if world.data.id() == "" else [])
	var mush := []
	for m in L.champignons:
		mush.append([m.x, m.z])
	_spread(rng, mush, int(loot.get("champignons_n", 5)), [["champignon", 1]], "champignons", st)
	for id in nature.trees:
		hang_fruits(id)


func _spread(rng: RandomNumberGenerator, slots: Array, n: int, table: Array, key: String, st: Dictionary, sure: Array = []) -> void:
	var order := range(slots.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	for k in mini(n, order.size()):
		var idx: int = order[k]
		var id := draw(rng, table)
		if k < sure.size():
			id = sure[k]
		var yaw := rng.randf() * TAU
		var p: Array = slots[idx]
		# un objet posé ou un bâtiment a pu prendre la place
		if not st[key].has(idx) and not walk.blocked(Vector2(p[0], p[1]), 0.16):
			lay("%s:%d" % [key, idx], [id, float(p[0]), float(p[1]), snappedf(yaw, 0.01)])


func lay(key: String, v: Array) -> void:
	## Pose au sol une trouvaille du jour.
	forget(key)
	ground[key] = v
	_laid[key] = _ground_item(v[0], world.ground_pos(v[1], v[2]), v[3], {"key": key.get_slice(":", 0), "slot": int(key.get_slice(":", 1))})


func forget(key: String) -> void:
	## Retire une trouvaille sans la donner à personne ici : un ami vient de la ramasser.
	ground.erase(key)
	var n: Node3D = _laid.get(key)
	_laid.erase(key)
	if is_instance_valid(n) and not n.is_queued_for_deletion():
		inter.remove(n.get_meta("inter"))
		n.queue_free()


static func draw(rng: RandomNumberGenerator, table: Array) -> String:
	## Tirage dans une table [[objet, poids], …].
	var total := 0
	for t in table:
		total += int(t[1])
	var r := rng.randi_range(0, total - 1)
	for t in table:
		r -= int(t[1])
		if r < 0:
			return t[0]
	return table[0][0]


func mesh_node(id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.item(id)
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
	var mi := mesh_node(id)
	var n := world.data.normal(p.x, p.z)
	mi.position = p
	mi.basis = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw)
	mi.scale = Vector3.ONE * (1.25 if Db.items[id].glb == "objets" else 0.95)
	mi.visibility_range_end = 34.0
	_holder.add_child(mi)
	var data := {"id": id, "node": mi}
	data.merge(d)
	var it := inter.add(Interactable.make("objet", p, 1.0, "Ramasser", "main", data, 1))
	mi.set_meta("inter", it)
	return mi


func hang_fruits(id: String) -> void:
	## Accroche les fruits d'un arbre adulte qui n'a pas encore été secoué aujourd'hui.
	drop_fruit_nodes(id)
	var t: Node3D = nature.trees[id]
	var kind: String = t.get_meta("type")
	if not Nature.FRUIT.has(kind) or not t.get_meta("grown", true) or Jeu.monde.pris.fruits.has(id):
		return
	var palm := kind == "palmier"
	var list := []
	for s in (COCO_SPOTS if palm else APPLE_SPOTS):
		var mi := mesh_node(Nature.FRUIT[kind])
		mi.scale = Vector3.ONE * (1.1 if palm else 1.35)
		mi.visibility_range_end = 32.0
		mi.visibility_range_begin = 3.2      # le feuillage s'efface près de la caméra, ses fruits aussi
		_holder.add_child(mi)
		mi.global_position = t.to_global(s) - Vector3(0, 0.10, 0)
		list.append(mi)
	_fruit_nodes[id] = list


func drop_fruit_nodes(id: String) -> void:
	## Oublie les fruits d'un arbre (arbre retiré ou déplacé).
	for n in _fruit_nodes.get(id, []):
		if is_instance_valid(n):
			n.queue_free()
	_fruit_nodes.erase(id)


# --- actions --------------------------------------------------------------------------------

func take(it: Interactable) -> bool:
	## Range un objet ou une fleur. Rien n'est perdu : le surplus file à la réserve.
	var id: String = it.data.id
	if it.kind == "fleur":
		nature.pick_flower(it.data.slot)
		fx.burst("petale", it.pos + Vector3(0, 0.3, 0), 7)
	else:
		if it.data.has("key"):
			var key := "%s:%d" % [it.data.key, int(it.data.slot)]
			if not Jeu.monde.pris[it.data.key].has(it.data.slot):
				Jeu.monde.pris[it.data.key].append(it.data.slot)
			ground.erase(key)
			_laid.erase(key)
		var n: Node3D = it.data.node
		if is_instance_valid(n):
			n.queue_free()
		fx.burst("etoile", it.pos + Vector3(0, 0.15, 0), 7)
		inter.remove(it)
	Jeu.add_item(id, 1)
	Jeu.gain(1)
	Jeu.stat("picked")
	picked.emit(id, 1)
	return true


func _shiver(t: Node3D, player_pos: Vector3, force := 3.4) -> void:
	var yaw := deg_to_rad(float(Jeu.monde.arbres[t.get_meta("id")].r))
	var away := t.global_position - player_pos
	var axis := Vector3(away.x, 0, away.z).normalized().cross(Vector3.UP)
	var k := t.scale
	var tw := create_tween()
	for i in 6:
		var a := deg_to_rad(force) * (1.0 - i / 6.0) * (1 if i % 2 == 0 else -1)
		tw.tween_property(t, "basis", Basis(Quaternion(axis, a) * Quaternion(Vector3.UP, yaw)).scaled_local(k), 0.085)
	tw.tween_property(t, "basis", Basis(Vector3.UP, yaw).scaled_local(k), 0.08)


func echo(kind: String, id: String, from: Vector3) -> void:
	## Un ami secoue cet arbre, frappe ce rocher ou fouille ce buisson : on le voit et on l'entend d'ici.
	var far := viewer.global_position.distance_to(from) if viewer else 0.0
	var at := from
	var soft := -far * 0.8
	match kind:
		"arbre", "bois":
			if not nature.trees.has(id):
				return
			var t: Node3D = nature.trees[id]
			at = t.global_position + Vector3(0, 2.0 * t.scale.y, 0)
			_shiver(t, from, 3.4 if kind == "arbre" else 2.0)
			fx.burst("petale" if t.get_meta("type") == "cerisier" else "feuille", at, 12 if kind == "arbre" else 5)
			if far < 26.0:
				Son.play("arbre" if kind == "arbre" else "hache", -4.0 + soft)
		"rocher":
			if not Jeu.monde.rochers.has(id):
				return
			at = world.ground_pos(Jeu.monde.rochers[id].x, Jeu.monde.rochers[id].z)
			fx.burst("etincelle", at + Vector3(0, 0.45, 0), 8)
			if far < 26.0:
				Son.play("pioche", -4.0 + soft, randf_range(0.92, 1.08))
		"buisson":
			if not nature.bushes.has(id):
				return
			fx.burst("feuille", nature.bushes[id].global_position + Vector3(0, 0.6, 0), 9)
			if far < 18.0:
				Son.play("arbre", -8.0 + soft, 1.35)


func shake(it: Interactable, player_pos: Vector3) -> String:
	## Secoue un arbre : fait tomber ce qu'il porte. Renvoie une courte phrase s'il ne porte rien.
	var id: String = it.data.tree
	shaken.emit("arbre", id)
	var t: Node3D = nature.trees[id]
	var kind: String = it.data.type
	_shiver(t, player_pos)
	var top := t.global_position + Vector3(0, 2.2 * t.scale.y, 0)
	fx.burst("petale" if kind == "cerisier" else "feuille", top, 16 if t.get_meta("grown", true) else 5)
	Son.play("arbre", -3.0)
	Settings.vibrate(30)
	if not t.get_meta("grown", true):
		return "Il est encore tout petit. %s." % it.label
	var st: Dictionary = Jeu.monde.pris
	if _fruit_nodes.has(id):
		st.fruits[id] = 1
		var list: Array = _fruit_nodes[id]
		_fruit_nodes.erase(id)
		for n in list.size():
			_drop(list[n], Nature.FRUIT[kind], t.global_position, player_pos, n, list.size())
		return ""
	if not st.fruits.has(id):
		st.fruits[id] = 1
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s|%d|%d" % [id, int(Jeu.monde.graine), Clock.day])
		var r := rng.randf()
		var got := ""
		var star := (0.90 if not Jeu.open("poussiere") else 0.82) - (0.06 if Mairie.has("ciel") else 0.0)
		if Clock.is_between(20.5, 5.0) and r > star:
			got = "poussiere_etoile"
		elif kind == "sapin" and r < 0.75:
			got = "branche"
		elif kind == "cerisier" and r < 0.72:
			got = "cerise" if r < 0.22 else "branche"
		if got != "":
			let_fall(got, top, t.global_position, player_pos)
			return ""
	return "Quelques feuilles tombent en dansant."


func let_fall(id: String, from: Vector3, trunk: Vector3, player_pos: Vector3, k := 0, n := 1) -> void:
	## Fait tomber un objet d'un point en hauteur jusqu'au sol, près du joueur.
	var mi := mesh_node(id)
	_holder.add_child(mi)
	mi.global_position = from
	_drop(mi, id, trunk, player_pos, k, n)


func wood_left(id: String) -> int:
	return maxi(0, WOOD_HITS - int(Jeu.monde.pris.bois.get(id, 0)))


func chop(it: Interactable, player_pos: Vector3) -> String:
	## Un coup de hache : une bûche tombe, l'arbre reste debout. Trois par arbre et par jour.
	var id: String = it.data.tree
	shaken.emit("bois", id)
	var t: Node3D = nature.trees[id]
	_shiver(t, player_pos, 2.0)
	fx.burst("feuille", t.global_position + Vector3(0, 1.9 * t.scale.y, 0), 6)
	Son.play("hache", -4.0, randf_range(0.94, 1.06))
	Settings.vibrate(35)
	if wood_left(id) <= 0:
		return "Cet arbre a assez donné pour aujourd'hui."
	Jeu.monde.pris.bois[id] = int(Jeu.monde.pris.bois.get(id, 0)) + 1
	let_fall("bois", t.global_position + Vector3(0, 0.9, 0), t.global_position, player_pos, WOOD_HITS - wood_left(id), WOOD_HITS)
	Jeu.stat("bois")
	Jeu.gain(1)
	return ""


func rock_left(id: String) -> int:
	return maxi(0, ROCK_HITS - int(Jeu.monde.pris.rochers.get(id, 0)))


func mine(it: Interactable, player_pos: Vector3) -> String:
	## Un coup de pioche : le contenu dépend du rocher et du jour, jamais du nombre d'essais.
	var id: String = it.data.id
	shaken.emit("rocher", id)
	fx.burst("etincelle", it.pos + Vector3(0, 0.45, 0), 8)
	Son.play("pioche", -4.0, randf_range(0.92, 1.08))
	Settings.vibrate(40)
	if rock_left(id) <= 0:
		return "Ce rocher se repose jusqu'à demain."
	var n := int(Jeu.monde.pris.rochers.get(id, 0))
	Jeu.monde.pris.rochers[id] = n + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d|%d" % [id, int(Jeu.monde.graine), Clock.day, n])
	let_fall(draw(rng, ROCK if world.data.id() == "" else Voyages.ILES[world.data.id()].butin.rochers), it.pos + Vector3(0, 0.5, 0), it.pos, player_pos, n, ROCK_HITS)
	Jeu.gain(1)
	return ""


func rummage(it: Interactable, player_pos: Vector3) -> String:
	## Fouille un buisson : un peu de fibre chaque jour.
	var id: String = it.data.id
	shaken.emit("buisson", id)
	fx.burst("feuille", it.pos + Vector3(0, 0.6, 0), 9)
	Son.play("arbre", -7.0, 1.35)
	var b: Node3D = nature.bushes[id]
	var k := b.scale
	var tw := create_tween()
	for i in 4:
		tw.tween_property(b, "scale", k * Vector3(1.0 + 0.05 * (1 if i % 2 == 0 else -1), 1.0 - 0.05 * (1 if i % 2 == 0 else -1), 1.0), 0.07)
	tw.tween_property(b, "scale", k, 0.07)
	if Jeu.monde.pris.buissons.has(id):
		return "Il n'y a plus que des feuilles, et un oiseau vexé."
	Jeu.monde.pris.buissons[id] = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d|buisson" % [id, int(Jeu.monde.graine), Clock.day])
	var bonus := ""
	if Jeu.open("potager") and rng.randf() < 0.34:
		# un oiseau étourdi y a laissé des graines
		var s := Db.cultures.keys()
		bonus = "graine_" + String(s[rng.randi_range(0, s.size() - 1)])
	for i in 2:
		let_fall("fibre", it.pos + Vector3(0, 0.6, 0), it.pos, player_pos, i, 3 if bonus != "" else 2)
	if bonus != "":
		let_fall(bonus, it.pos + Vector3(0, 0.6, 0), it.pos, player_pos, 2, 3)
	return ""


func _drop(mi: MeshInstance3D, id: String, trunk: Vector3, player_pos: Vector3, k: int, n: int) -> void:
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
	mi.visibility_range_begin = 0.0
	mi.visible = true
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
			_fallen.append([_ground_item(id, g, _t).get_meta("inter"), _t]))


func _process(delta: float) -> void:
	_t += delta
	if _t > _next_check:
		_next_check = _t + 0.12
		_hide_fruits()
		_collect()


func _hide_fruits() -> void:
	## Les fruits s'effacent avec leur arbre quand il passe devant le joueur.
	var cam := get_viewport().get_camera_3d()
	if cam == null or viewer == null:
		return
	for id in _fruit_nodes:
		var t: Node3D = nature.trees.get(id)
		if t == null:
			continue
		var show := t.visible and (t.position.distance_squared_to(cam.global_position) > 220.0 or not IslandWorld.tree_in_the_way(t, cam.global_position, viewer.global_position))
		for f in _fruit_nodes[id]:
			if is_instance_valid(f):
				f.visible = show


func new_day() -> void:
	Jeu.monde.pris = Monde.PRIS.duplicate(true)
	nature.new_day()
	refresh()


func _collect() -> void:
	## Bûches, fruits et minerais que l'on vient de faire tomber : un par un, ils rejoignent le sac.
	if viewer == null:
		return
	for k in range(_fallen.size() - 1, -1, -1):
		if not is_instance_valid(_fallen[k][0].data.node):
			_fallen.remove_at(k)
	for f in _fallen:
		var it: Interactable = f[0]
		if _t - float(f[1]) > 0.55 and Vector2(it.pos.x - viewer.global_position.x, it.pos.z - viewer.global_position.z).length() < REACH:
			_fallen.erase(f)
			Son.play("prendre", -7.0, randf_range(0.98, 1.12))
			take(it)
			return
