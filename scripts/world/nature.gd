class_name Nature
extends Node3D
## Arbres, buissons, rochers et fleurs de l'île, décrits par la partie : on peut en ajouter, en déplacer, en retirer.

const MODELE := {"poirier": "pommier", "oranger": "pommier", "pecher": "pommier", "citronnier": "pommier"}
const FRUIT := {"pommier": "pomme", "palmier": "noix_coco", "poirier": "poire", "oranger": "orange", "pecher": "peche", "citronnier": "citron"}
const NOM := {"pommier": "pommier", "cerisier": "cerisier", "sapin": "sapin", "palmier": "palmier", "poirier": "poirier", "oranger": "oranger", "pecher": "pêcher", "citronnier": "citronnier"}
const BUD := Color("#8fc06a")         ## couleur des boutons hors saison
const LISTES := {"arbre": "arbres", "buisson": "buissons", "rocher": "rochers", "fleur": "fleurs"}

var world: IslandWorld
var walk: WalkMap
var inter: Interactions
var trees := {}                      ## numéro -> Node3D
var bushes := {}
var rocks: Lots
var flowers: Lots

var _rock := {}
var _flower := {}
var _shape := {}
var _inter := {}
var _leaf := 24.0
var _flower_mat: ShaderMaterial


func build(w: IslandWorld, wm: WalkMap, it: Interactions) -> void:
	world = w
	walk = wm
	inter = it
	rocks = Lots.new()
	rocks.cell = 40.0
	add_child(rocks)
	flowers = Lots.new()
	flowers.cell = 27.0
	add_child(flowers)
	_flower_mat = ShaderMaterial.new()
	_flower_mat.shader = IslandWorld.SH_FLEUR


func clear() -> void:
	for id in _inter:
		inter.remove(_inter[id])
	_inter.clear()
	_shape.clear()
	for l in [trees, bushes]:
		for id in l:
			l[id].queue_free()
		l.clear()
	rocks.clear()
	flowers.clear()
	_rock.clear()
	_flower.clear()


func load_world() -> void:
	## (Re)construit toute la végétation d'après l'île affichée. Les obstacles viennent d'être vidés par l'appelant.
	clear()
	for kind in LISTES:
		for id in Jeu.monde[LISTES[kind]]:
			put(kind, id)


# --- un élément à la fois -----------------------------------------------------------------------

func rec(kind: String, id: String) -> Dictionary:
	return Jeu.monde[LISTES[kind]].get(id, {})


static func radius_of(kind: String, o: Dictionary) -> float:
	## Encombrement au sol d'un élément.
	match kind:
		"arbre":
			return (0.30 if o.t != "palmier" else 0.26) * float(o.s)
		"buisson", "rocher":
			return 0.50 * float(o.s)
	return 0.0


func put(kind: String, id: String) -> void:
	## Fait apparaître un élément déjà inscrit dans la partie.
	var o := rec(kind, id)
	if o.is_empty():
		return
	var p := world.ground_pos(o.x, o.z)
	match kind:
		"arbre":
			_put_tree(id, o, p)
		"buisson":
			var node := Node3D.new()
			node.position = p
			node.rotation_degrees.y = o.r
			node.scale = Vector3.ONE * float(o.s)
			world._plant(node, o.t)
			add_child(node)
			bushes[id] = node
			_apply_detail(node, _leaf * 0.7)
			_inter[id] = inter.add(Interactable.make("buisson", p, 1.1, "Fouiller", "main", {"id": id}, 0))
		"rocher":
			var b := Basis(Vector3.UP, deg_to_rad(o.r)).scaled(Vector3.ONE * float(o.s))
			_rock[id] = rocks.add(world.meshes[o.t], world.objet_mat, Transform3D(b, p - Vector3(0, 0.08 * o.s, 0)), Color.WHITE, 90.0)
			if p.y > -0.12:
				_inter[id] = inter.add(Interactable.make("rocher", p, 0.75 + 0.5 * float(o.s), "Frapper", "pioche", {"id": id}, 0))
				_inter[id].enabled = Jeu.has_tool("pioche")
		"fleur":
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(id)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.92, 1.18))
			var e := flowers.add(world.meshes["fleur_" + o.t], _flower_mat, Transform3D(b, p), Color(Db.fleurs[o.t].couleurs[int(o.c)][1]), 60.0)
			_flower[id] = e
			_inter[id] = inter.add(Interactable.make("fleur", p, 0.85, "Cueillir", "main", {"id": o.t, "slot": id}, 0))
			_refresh_flower(id)
	var r := radius_of(kind, o)
	if r > 0.0 and (kind != "rocher" or world.data.height(o.x, o.z) > -0.5):
		_shape[id] = walk.add_circle(o.x, o.z, r)


func _put_tree(id: String, o: Dictionary, p: Vector3) -> void:
	var node := Node3D.new()
	node.position = p
	node.rotation_degrees.y = o.r
	node.set_meta("type", o.t)
	node.set_meta("id", id)
	world._plant(node, MODELE.get(o.t, o.t))
	add_child(node)
	trees[id] = node
	_apply_detail(node, _leaf)
	_inter[id] = inter.add(Interactable.make("arbre", p, 1.15, "Secouer", "arbre", {"tree": id, "type": o.t}, 0))
	grow(id)


func grow(id: String) -> void:
	## Taille et action d'un arbre selon son âge.
	var o := rec("arbre", id)
	var k := Monde.taille_arbre(o, Clock.day)
	trees[id].scale = Vector3.ONE * float(o.s) * k
	trees[id].set_meta("grown", k >= 1.0)
	_inter[id].label = "Secouer" if k >= 1.0 else "Encore %d jour%s" % [3 - Monde.age(o, Clock.day), "s" if 3 - Monde.age(o, Clock.day) > 1 else ""]
	_inter[id].data["jeune"] = k < 1.0


func take_away(kind: String, id: String) -> void:
	## Retire l'affichage, l'obstacle et l'action d'un élément (la partie est modifiée par l'appelant).
	if _shape.has(id):
		walk.remove_shape(_shape[id])
		_shape.erase(id)
	if _inter.has(id):
		inter.remove(_inter[id])
		_inter.erase(id)
	match kind:
		"arbre":
			if trees.has(id):
				trees[id].queue_free()
				trees.erase(id)
		"buisson":
			if bushes.has(id):
				bushes[id].queue_free()
				bushes.erase(id)
		"rocher":
			rocks.remove(_rock.get(id))
			_rock.erase(id)
		"fleur":
			flowers.remove(_flower.get(id))
			_flower.erase(id)


func hide_one(kind: String, id: String, on: bool) -> void:
	## Masque un élément pendant qu'on le déplace.
	match kind:
		"arbre":
			trees[id].visible = not on
		"buisson":
			bushes[id].visible = not on
		"rocher":
			rocks.show_one(_rock[id], not on)
		"fleur":
			flowers.show_one(_flower[id], not on and not Jeu.monde.pris.fleurs.has(id))


func _refresh_flower(id: String) -> void:
	## Cueillie : elle repousse demain. Hors de sa saison : elle attend en bouton, toute verte.
	var taken: bool = Jeu.monde.pris.fleurs.has(id)
	var o := rec("fleur", id)
	var bloom: bool = Saison.of() in Db.fleurs[o.t].saisons
	flowers.show_one(_flower[id], not taken)
	flowers.set_custom(_flower[id], Color(Db.fleurs[o.t].couleurs[int(o.c)][1]) if bloom else BUD)
	_inter[id].enabled = not taken and bloom


func pick_flower(id: String) -> void:
	Jeu.monde.pris.fleurs[id] = 1
	_refresh_flower(id)


func new_day() -> void:
	## Fleurs repoussées, jeunes arbres un peu plus grands.
	for id in _flower:
		_refresh_flower(id)
	for id in trees:
		if not trees[id].get_meta("grown", true):
			grow(id)


func refresh_tools() -> void:
	for id in _rock:
		if _inter.has(id):
			_inter[id].enabled = Jeu.has_tool("pioche")


func nearest(kind: String, p: Vector2, reach: float) -> String:
	## Élément le plus proche d'un point (mode construction).
	var best := ""
	var bd := reach
	var list: Dictionary = Jeu.monde[LISTES[kind]]
	for id in list:
		var d := Vector2(list[id].x, list[id].z).distance_to(p) - radius_of(kind, list[id]) * 0.5
		if d < bd:
			bd = d
			best = id
	return best


# --- affichage ------------------------------------------------------------------------------------

func _apply_detail(node: Node3D, reach: float) -> void:
	(node.get_node("Pres") as MeshInstance3D).visibility_range_end = reach
	(node.get_node("Loin") as MeshInstance3D).visibility_range_begin = reach


func set_detail(leaf: float, reach_flowers: float) -> void:
	## Distances d'affichage selon le niveau graphique.
	_leaf = leaf + 2.0
	for id in trees:
		_apply_detail(trees[id], _leaf)
	for id in bushes:
		_apply_detail(bushes[id], _leaf * 0.7)
	flowers.set_reach(reach_flowers / 60.0, reach_flowers > 40.0)


func cherry_near(p: Vector2) -> bool:
	for id in trees:
		var t: Node3D = trees[id]
		if t.get_meta("type") == "cerisier" and Vector2(t.position.x, t.position.z).distance_to(p) < 9.0:
			return true
	return false
