class_name Pickups
extends Node3D
## Ce qui se ramasse : coquillages, branches, champignons, fruits, bûches, minerais.
## Le contenu du jour est tiré d'une graine : seules les choses déjà prises sont enregistrées.

signal picked(id: String, count: int)
signal shaken(kind: String, id: String)                 ## arbre secoué, rocher frappé : les amis le voient aussi
signal hung_changed(id: String)                         ## ce que porte cet arbre vient de changer

const SHORE := [["coquillage_spirale", 29], ["coquillage_eventail", 27], ["etoile_de_mer", 14], ["bois_flotte", 14], ["coquillage_nacre", 6], ["noix_coco", 6], ["bouteille", 4]]
const DROPS := [["branche", 36], ["caillou", 30], ["fibre", 20], ["argile", 14]]
## selon l'endroit : au pied des rochers, on trouve des pierres ; au pied des arbres, du bois
const BY_ROCK := [["caillou", 58], ["argile", 26], ["minerai", 16]]
const BY_TREE := [["branche", 62], ["fibre", 26], ["bois", 12]]
const LAID := 72                     ## branches, cailloux et compagnie étalés dans l'herbe chaque matin
## toujours présents chaque matin, pas trop loin de la maison : de quoi fabriquer les premiers outils, quelle que soit la chance
const SURE := ["branche", "caillou", "branche", "caillou", "branche", "caillou", "fibre", "branche", "caillou", "branche", "caillou", "fibre", "branche", "caillou", "fibre", "argile", "argile", "caillou", "branche", "fibre", "caillou", "branche", "fibre", "argile"]
const HOME_REACH := 30.0
const SURE_SHORE := ["coquillage_spirale", "coquillage_eventail", "coquillage_spirale", "coquillage_eventail", "coquillage_spirale"]
## grandeur de ce qui pend aux arbres : on le reconnaît de loin, il reprend sa taille en tombant
const BIG := {"noix_coco": 1.7, "cerise": 2.8, "branche": 2.0, "pomme_de_pin": 2.2, "poussiere_etoile": 2.6}
const NIGHT := [20.5, 5.0]           ## heures où une poussière d'étoile peut tourner autour d'un arbre
const ROCK := [["caillou", 44], ["argile", 20], ["minerai", 24], ["cristal", 6], ["or", 6]]       ## l'or : une fois sur seize
const ROCK_HITS := 5                 ## coups utiles par rocher et par jour
const WOOD_HITS := 4                 ## bûches par arbre et par jour
const FIBRES := 3                    ## fibres par buisson et par jour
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
var _hung := {}                      ## arbre -> [[exemplaire, objet], …] : tout ce que l'on voit dans les arbres
var _fruit: Lots
var _hung_day := -1                  ## jour pour lequel les arbres sont garnis
var _stars := {}                     ## arbre -> l'étoile qui tourne autour cette nuit
var _spots := {}                     ## où accrocher, par sorte d'arbre (voir tools/art/fruits.py)
var _dark := false
var _nacre: StandardMaterial3D
var _star: StandardMaterial3D
var _pierced: ShaderMaterial         ## fruits dans l'arbre : percés comme son feuillage quand ils cachent le joueur
var _t := 0.0
var _fallen: Array = []              ## [interaction, instant de la chute]
var ground := {}                     ## ce qui attend au sol aujourd'hui : « rivage:12 » -> [objet, x, z, angle]
var _kept := {}                      ## ce qui serait au sol si un objet, une maison ou de l'eau n'avait pas pris sa place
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
	_star = StandardMaterial3D.new()
	_star.vertex_color_use_as_albedo = true
	_star.emission_enabled = true
	_star.emission = Color("#ffc94a")
	_star.emission_energy_multiplier = 0.55
	_pierced = Modeles.objet()
	_spots = Db.read_json("res://data/arbres_points.json")
	_fruit = Lots.new()
	_fruit.cell = 24.0
	add_child(_fruit)


func clear() -> void:
	## Changement d'île ou de partie. Ce qui tombait ou traînait encore au sol n'est pas perdu : il attend dans la réserve.
	for id: String in Jeu.state.get("chute", []):
		if Db.items.has(id):
			Jeu.state.reserve[id] = int(Jeu.state.reserve.get(id, 0)) + 1
	Jeu.state["chute"] = []
	_fallen.clear()
	if _holder:
		for c in _holder.get_children():
			if c.has_meta("inter"):
				inter.remove(c.get_meta("inter"))
		_holder.queue_free()
	_holder = Node3D.new()
	_holder.name = "Ramassage"
	add_child(_holder)
	_hung.clear()
	_stars.clear()
	_fruit.clear()
	_laid.clear()
	ground.clear()
	_kept.clear()


func refresh() -> void:
	## (Re)remplit l'île selon le jour et ce qui a déjà été pris. Ce qui vient de tomber d'un arbre reste où il est.
	for k: String in _laid:
		var n: Node3D = _laid[k] if is_instance_valid(_laid[k]) else null
		if is_instance_valid(n):
			inter.remove(n.get_meta("inter"))
			n.queue_free()
	_laid.clear()
	ground.clear()
	_kept.clear()
	if Jeu.guest():
		# chez un ami, c'est son téléphone qui sait ce qui reste à ramasser
		for k: String in Jeu.visite.get("sol", {}):
			lay(k, Jeu.visite.sol[k])
		await hang_all()
		return
	if Jeu.in_town():
		return                           # en ville, les trottoirs sont balayés
	var st: Dictionary = Jeu.monde.pris
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Jeu.monde.graine) * 1000 + Clock.tour * 17 + 5
	var L := world.data.layout
	var loot: Dictionary = _loot()
	var more := 14 if not Jeu.away() and Mairie.has("plage") else 0
	await _spread(rng, L.rivage, int(loot.get("rivage_n", 26 + more)), loot.get("rivage", SHORE), "rivage", st, SURE_SHORE if world.data.id() == "" else [])
	await _spread(rng, L.trouvailles, int(loot.get("trouvailles_n", LAID)), loot.get("trouvailles", DROPS), "trouvailles", st, SURE if world.data.id() == "" else [], loot.is_empty())
	var mush := []
	for m in L.champignons:
		mush.append([m.x, m.z])
	await _spread(rng, mush, int(loot.get("champignons_n", 7)), [["champignon", 1]], "champignons", st)
	await hang_all()


func follow(area: Rect2) -> void:
	## Le sol vient de changer ici : ce qui s'y ramasse se pose à la nouvelle hauteur. Ce qui serait sous l'eau ou dans une falaise attend que
	## sa place se libère. Tout le reste de l'île ne bouge pas : la refaire en entier prenait un dixième de seconde à chaque geste.
	for k: String in ground.keys():
		var v: Array = ground[k]
		if not area.has_point(Vector2(v[1], v[2])):
			continue
		if Jeu.guest() or not walk.blocked(Vector2(v[1], v[2]), 0.16):      # chez un ami, c'est son téléphone qui décide de ce qui reste là
			lay(k, v)
		else:
			_kept[k] = v
			forget(k)
	for k: String in _kept.keys():
		var v: Array = _kept[k]
		if area.has_point(Vector2(v[1], v[2])) and not walk.blocked(Vector2(v[1], v[2]), 0.16):
			_kept.erase(k)
			lay(k, v)
	for f: Array in _fallen:             # ce qui est tombé d'un arbre reste où il est, mais posé sur le sol
		var it: Interactable = f[0]
		if area.has_point(Vector2(it.pos.x, it.pos.z)) and is_instance_valid(it.data.node):
			it.pos.y = walk.height(it.pos.x, it.pos.z)
			(it.data.node as Node3D).position = it.pos


func _spread(rng: RandomNumberGenerator, slots: Array, n: int, table: Array, key: String, st: Dictionary, sure: Array = [], leaning := false) -> void:
	var order := range(slots.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	if leaning and not sure.is_empty():
		# les trouvailles assurées se trouvent près de la maison : on ne traverse pas l'île pour trois branches
		var home := Vector2(world.data.layout.maison.x, world.data.layout.maison.z)
		var close := order.filter(func(i: int) -> bool: return home.distance_to(Vector2(slots[i][0], slots[i][1])) < HOME_REACH).slice(0, sure.size())
		order = close + order.filter(func(i: int) -> bool: return i not in close)
	for k in mini(n, order.size()):
		var idx: int = order[k]
		var id := draw(rng, table if not leaning else _table_at(Vector2(slots[idx][0], slots[idx][1])))
		if k < sure.size():
			id = sure[k]
		var yaw := rng.randf() * TAU
		var p: Array = slots[idx]
		# un objet posé ou un bâtiment a pu prendre la place
		if not st[key].has(idx):
			var v := [id, float(p[0]), float(p[1]), snappedf(yaw, 0.01)]
			if walk.blocked(Vector2(p[0], p[1]), 0.16):
				_kept["%s:%d" % [key, idx]] = v
			else:
				lay("%s:%d" % [key, idx], v)
		if Souffle.due():
			await Souffle.wait()


func _table_at(p: Vector2) -> Array:
	## Ce que l'on trouve à cet endroit dépend de ce qui se dresse à côté.
	for k: Array in [["rochers", 1.9, BY_ROCK], ["arbres", 2.0, BY_TREE]]:
		for id: String in Jeu.monde[k[0]]:
			var o: Dictionary = Jeu.monde[k[0]][id]
			if p.distance_squared_to(Vector2(o.x, o.z)) < k[1] * k[1]:
				return k[2]
	return DROPS


func lay(key: String, v: Array) -> void:
	## Pose au sol une trouvaille du jour.
	forget(key)
	ground[key] = v
	_laid[key] = _ground_item(v[0], world.ground_pos(v[1], v[2]), v[3], {"key": key.get_slice(":", 0), "slot": int(key.get_slice(":", 1))})


func forget(key: String) -> void:
	## Retire une trouvaille sans la donner à personne ici : un ami vient de la ramasser.
	ground.erase(key)
	var n: Node3D = _laid.get(key) if is_instance_valid(_laid.get(key)) else null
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
		mi.set_surface_override_material(s, _matter(m.resource_name if m else ""))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _matter(kind: String) -> Material:
	return {"nacre": _nacre, "etoile": _star}.get(kind, world.objet_mat)


func set_detail(with_shadows: bool) -> void:
	## Les petits objets ne projettent une ombre que dans les réglages élevés.
	shadows = with_shadows
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _ground_size(id: String) -> float:
	## Au Monde des Nuages, tout est blanc et lumineux : ce que l'on y ramasse est bien plus gros, pour se voir de loin.
	if Nuages.here():
		return {"plume_aurore": 4.6, "coton_nuage": 4.4, "eclat_soleil": 4.2}.get(id, 3.0)
	return 1.25 if Db.items[id].glb == "objets" else 0.95


func _ground_item(id: String, p: Vector3, yaw: float, d := {}) -> Node3D:
	var mi := mesh_node(id)
	var n := world.data.normal(p.x, p.z)
	mi.position = p
	mi.basis = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw)
	mi.scale = Vector3.ONE * _ground_size(id)
	mi.visibility_range_end = 34.0
	_holder.add_child(mi)
	var data := {"id": id, "node": mi}
	data.merge(d)
	var it := inter.add(Interactable.make("objet", p, 1.0, "Ramasser", "main", data, 1))
	mi.set_meta("inter", it)
	if Nuages.here():
		_shine(mi, p, n, yaw)
	return mi


var _sky: Array = []                 ## Monde des Nuages : [objet, cercle, hauteur]
static var _ring_mat: StandardMaterial3D


static func ring(at: Vector3, up := Vector3.UP) -> MeshInstance3D:
	## Un cercle de lumière posé au sol : là-haut, tout est blanc, et ce qui se ramasse doit se voir de loin.
	if _ring_mat == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.50, 0.66, 0.80, 0.90, 1.0])
		g.colors = PackedColorArray([Color("#ffd45e", 0.40), Color("#ffd45e", 0.16), Color("#ffc53d", 0.95), Color("#8f6fe8", 0.85), Color("#8f6fe8", 0.22), Color("#8f6fe8", 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 128
		t.height = 128
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.albedo_texture = t
		_ring_mat.disable_receive_shadows = true
	var h := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.35, 1.35)
	h.mesh = pm
	h.material_override = _ring_mat
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.visibility_range_end = 34.0
	h.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), at + up * 0.035)
	return h


func _shine(mi: MeshInstance3D, p: Vector3, up: Vector3, yaw: float) -> void:
	## Au Monde des Nuages, ce qui se ramasse brille et tourne doucement, au-dessus de son cercle.
	for s in mi.mesh.get_surface_count():
		if mi.get_surface_override_material(s) == world.objet_mat:
			mi.set_surface_override_material(s, Modeles.objet({"lueur_jour": 0.22, "lueur_force": 0.8}))
	mi.basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * _ground_size(mi.get_meta("inter").data.id))
	var h := ring(p, up)
	_holder.add_child(h)
	_sky.append([mi, h, p.y + 0.16])


func _float_sky(delta: float) -> void:
	for k in range(_sky.size() - 1, -1, -1):
		var mi: Variant = _sky[k][0]
		if not is_instance_valid(mi) or not (mi as Node).is_inside_tree() or not (mi as Node).get_meta("inter").enabled:
			if is_instance_valid(_sky[k][1]):
				_sky[k][1].queue_free()
			_sky.remove_at(k)
			continue
		var n := mi as MeshInstance3D
		n.rotate_y(delta * 0.9)
		n.position.y = float(_sky[k][2]) + 0.06 * sin(_t * 2.1 + n.position.x)


# --- ce que portent les arbres --------------------------------------------------------------

func cargo(id: String) -> Array[String]:
	## Ce que porte un arbre en ce moment : exactement ce qui tombera si on le secoue, ni plus ni moins.
	var out: Array[String] = []
	var t: Node3D = nature.trees.get(id)
	if t == null or not t.get_meta("grown", true) or Jeu.monde.pris.fruits.has(id):
		return out
	var kind: String = t.get_meta("type")
	if Nature.FRUIT.has(kind):
		for k in _spots_of(kind).fruits.size():
			out.append(Nature.FRUIT[kind])
		if _luck(id) < 0.45:
			out.append("branche")
		return out
	var r := _luck(id)
	for k in 2:
		out.append("pomme_de_pin" if kind == "sapin" else "cerise")
	if r < (0.95 if kind == "sapin" else 0.8):
		out.append("branche")
	if _dark and r > star_line():
		out.append("poussiere_etoile")
	return out


func _luck(id: String) -> float:
	## Tirage du jour d'un arbre : le même pour tous ceux qui sont sur l'île.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d" % [id, int(Jeu.monde.graine), Clock.tour])
	return rng.randf()


static func star_line() -> float:
	## Au-dessus de ce tirage, une poussière d'étoile vient la nuit. Chez un ami, c'est son île qui décide.
	if Jeu.guest():
		return float(Jeu.visite.get("etoiles", 0.96))
	return (0.96 if not Jeu.open("poussiere") else 0.93) - (0.03 if Mairie.has("ciel") else 0.0)


func _spots_of(kind: String) -> Dictionary:
	return _spots[Nature.MODELE.get(kind, kind)]


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _place_of(t: Node3D, item: String, n: int) -> Transform3D:
	## Où et comment pend un objet : les fruits au bord du feuillage, là où la caméra les voit ; la branche morte dépasse.
	var P := _spots_of(t.get_meta("type"))
	var s: float = BIG.get(item, 1.9)
	if item == "branche":
		var d := (t.basis.orthonormalized() * _v3(P.branche[1])).normalized()
		var side := d.cross(Vector3.UP).normalized()
		return Transform3D(Basis(d, side.cross(d), side).scaled_local(Vector3.ONE * s), t.to_global(_v3(P.branche[0])) + d * 0.2 * s)
	if item == "poussiere_etoile":
		# elle fait lentement le tour du feuillage, comme une luciole : on la voit de tous les côtés
		var a := _t * 0.45 + t.position.x
		return Transform3D(Basis(Vector3.UP, _t * 1.6).scaled(Vector3.ONE * s), t.global_position + Vector3(sin(a) * float(P.ronde[0]), float(P.ronde[1]) + sin(_t * 1.3 + a) * 0.10, cos(a) * float(P.ronde[0])) * t.scale.y)
	var spot := _v3(P.fruits[n % P.fruits.size()])
	var at := t.to_global(spot)
	# la queue rentre dans le feuillage, le fruit reste dehors
	var out := t.basis.orthonormalized() * Vector3(spot.x, 0.0, spot.z).normalized()
	var up := (Vector3.UP - out * float({"cerise": 1.1, "noix_coco": 0.2}.get(item, 0.4))).normalized()
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, float(hash(str(t.get_meta("id")) + str(n)) % 63) * 0.1)
	if item == "pomme_de_pin":
		return Transform3D((b * Basis(Vector3.RIGHT, PI)).scaled(Vector3.ONE * s), at + up * 0.08 * s)
	return Transform3D(b.scaled(Vector3.ONE * s), at - up * (0.04 if item == "cerise" else 0.09) * s)


func hang(id: String) -> void:
	## Accroche aux branches ce que porte un arbre, visible de tous les côtés.
	unhang(id)
	var t: Node3D = nature.trees[id]
	var list := []
	var n := 0
	for item in cargo(id):
		var mesh := Modeles.item(item)
		var m := mesh.surface_get_material(0)
		list.append([_fruit.add(mesh, _star if m and m.resource_name == "etoile" else _pierced, _place_of(t, item, n), Color.WHITE, 40.0, false), item])
		if item == "poussiere_etoile":
			_stars[id] = list[-1][0]
		n += 1 if item not in ["branche", "poussiere_etoile"] else 0
	if not list.is_empty():
		_hung[id] = list
	hung_changed.emit(id)


func hang_all() -> void:
	_dark = Clock.is_between(NIGHT[0], NIGHT[1])
	_hung_day = Clock.tour
	for id: String in nature.trees.keys():
		hang(id)
		if Souffle.due():
			await Souffle.wait()


func unhang(id: String) -> void:
	## Oublie ce qui pend à un arbre (secoué, retiré ou déplacé).
	if not _hung.has(id):
		return
	for h: Array in _hung[id]:
		_fruit.remove(h[0])
	_hung.erase(id)
	_stars.erase(id)
	hung_changed.emit(id)


func _nightfall() -> void:
	## À la nuit tombée, des étoiles viennent tourner autour de quelques arbres ; elles repartent avec le jour.
	if Clock.tour != _hung_day:
		hang_all()                       # le tirage change chaque jour : ce que l'on voit suit toujours
		return
	var dark := Clock.is_between(NIGHT[0], NIGHT[1])
	if dark == _dark:
		return
	_dark = dark
	for id: String in nature.trees:
		if not Nature.FRUIT.has(nature.trees[id].get_meta("type")) and _luck(id) > star_line():
			hang(id)


# --- actions --------------------------------------------------------------------------------

func take(it: Interactable) -> bool:
	## Range un objet ou une fleur. Rien n'est perdu : le surplus file à la réserve.
	var id: String = it.data.id
	if it.kind == "fleur":
		nature.pick_flower(it.data.slot)
		fx.burst("petale", it.pos + Vector3(0, 0.3, 0), 7)
	else:
		if it.data.has("chute"):
			Jeu.state.get("chute", []).erase(id)
		if it.data.has("key"):
			var key := "%s:%d" % [it.data.key, int(it.data.slot)]
			if not Jeu.monde.pris[it.data.key].has(it.data.slot):
				Jeu.monde.pris[it.data.key].append(it.data.slot)
			ground.erase(key)
			_laid.erase(key)
		var n: Node3D = it.data.node if is_instance_valid(it.data.node) else null
		if is_instance_valid(n):
			n.queue_free()
		fx.burst("etoile", it.pos + Vector3(0, 0.15, 0), 7)
		inter.remove(it)
	Jeu.add_item(id, 1)
	Jeu.gain(1)
	Jeu.stat("picked")
	if id == "plume_aurore":
		Jeu.stat("plumes_ciel")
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
	var load := cargo(id)
	if load.is_empty():
		return "Il n'a plus rien à donner. Il se regarnit dans %s." % Clock.after()
	Jeu.monde.pris.fruits[id] = 1
	var from: Array = _hung.get(id, []).map(func(h: Array) -> Transform3D: return h[0].tr)
	unhang(id)
	for n in load.size():
		let_fall(load[n], from[n].origin if n < from.size() else top, t.global_position, player_pos, n, load.size(), from[n].basis if n < from.size() else Basis())
	return ""


func let_fall(id: String, from: Vector3, trunk: Vector3, player_pos: Vector3, k := 0, n := 1, turned := Basis()) -> void:
	## Fait tomber un objet d'un point en hauteur jusqu'au sol, près du joueur.
	var mi := mesh_node(id)
	_holder.add_child(mi)
	mi.global_transform = Transform3D(turned, from)
	_drop(mi, id, trunk, player_pos, k, n)


func wood_left(id: String) -> int:
	return maxi(0, WOOD_HITS - int(Jeu.monde.pris.bois.get(id, 0)))


func chop(it: Interactable, player_pos: Vector3) -> String:
	## Un coup de hache : une bûche tombe, l'arbre reste debout. Quatre par arbre et par jour.
	var id: String = it.data.tree
	shaken.emit("bois", id)
	var t: Node3D = nature.trees[id]
	_shiver(t, player_pos, 2.0)
	fx.burst("feuille", t.global_position + Vector3(0, 1.9 * t.scale.y, 0), 6)
	Son.play("hache", -4.0, randf_range(0.94, 1.06))
	Settings.vibrate(35)
	if wood_left(id) <= 0:
		return "Cet arbre a assez donné. Il repousse dans %s." % Clock.after()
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
		return "Ce rocher se repose encore %s." % Clock.after()
	var n := int(Jeu.monde.pris.rochers.get(id, 0))
	Jeu.monde.pris.rochers[id] = n + 1
	Jeu.stat("roches")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d|%d" % [id, int(Jeu.monde.graine), Clock.tour, n])
	var got := draw(rng, _loot().get("rochers", ROCK))
	let_fall(got, it.pos + Vector3(0, 0.5, 0), it.pos, player_pos, n, ROCK_HITS)
	if got == "or":
		Son.play("songes", -3.0, 1.25)
		fx.burst("etoile", it.pos + Vector3(0, 0.6, 0), 14)
		Jeu.stat("pepites")
	Jeu.gain(1)
	return ""


func _loot() -> Dictionary:
	## Ce que ce lieu-ci donne de particulier. Rien sur son île, ni en ville : les rochers du parc donnent la même chose que chez soi.
	var id: String = world.data.id()
	return {} if id in ["", "ville"] else Voyages.sheet(id).butin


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
	rng.seed = hash("%s|%d|%d|buisson" % [id, int(Jeu.monde.graine), Clock.tour])
	var bonus := ""
	if Jeu.open("potager") and rng.randf() < 0.34:
		# un oiseau étourdi y a laissé des graines
		var s := Potager.seeds_open(Jeu.level() + 1)      # parfois une graine que Brume ne vend pas encore
		bonus = "graine_" + String(s[rng.randi_range(0, s.size() - 1)])
	for i in FIBRES:
		let_fall("fibre", it.pos + Vector3(0, 0.6, 0), it.pos, player_pos, i, FIBRES + (1 if bonus != "" else 0))
	if bonus != "":
		let_fall(bonus, it.pos + Vector3(0, 0.6, 0), it.pos, player_pos, FIBRES, FIBRES + 1)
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
	var big := mi.scale.x
	var small := _ground_size(id)
	var turn := mi.quaternion
	# noté dans la partie dès maintenant : si l'on quitte pendant la chute, l'objet nous attend dans la réserve
	Jeu.state.get_or_add("chute", []).append(id)
	var tw := mi.create_tween()
	tw.tween_interval(0.20 + k * 0.09)
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(mi):
			mi.global_position = Vector3(lerpf(start.x, g.x, f), lerpf(start.y, g.y, f * f), lerpf(start.z, g.z, f))
			mi.basis = Basis(turn.slerp(Quaternion(Vector3.UP, _t), f)).scaled(Vector3.ONE * lerpf(big, small, f)), 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void: Son.play("chute", -5.0, 0.9 + k * 0.1))
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(mi):
			mi.global_position.y = g.y + sin(f * PI) * 0.16, 0.0, 1.0, 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
			_fallen.append([_ground_item(id, g, _t, {"chute": true}).get_meta("inter"), _t]))


func _process(delta: float) -> void:
	_t += delta
	if not _sky.is_empty():
		_float_sky(delta)
	for id: String in _stars:
		_fruit.set_transform_of(_stars[id], _place_of(nature.trees[id], "poussiere_etoile", 0))
	if _t > _next_check:
		_next_check = _t + 0.12
		_nightfall()
		hide_hung()
		_collect()


func hide_hung() -> void:
	## Ce qui pend s'efface avec son arbre, quand il colle à la caméra ou qu'on le déplace.
	var cam := get_viewport().get_camera_3d()
	if cam == null or viewer == null:
		return
	for id: String in _hung:
		var t: Node3D = nature.trees.get(id)
		if t == null:
			continue
		var show := t.visible and (t.position.distance_squared_to(cam.global_position) > 90.0 or not IslandWorld.tree_in_the_way(t, cam.global_position, viewer.global_position))
		for h: Array in _hung[id]:
			_fruit.show_one(h[0], show)


func renew() -> void:
	Jeu.monde.pris = Monde.PRIS.duplicate(true)
	nature.renew()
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
