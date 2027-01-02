class_name Batiments
extends Node3D
## Bâtiments de l'île, tous coiffés d'un chapeau : la maison du joueur et les lieux publics.
## Affichage, obstacles, portes, lumières, chantiers en cours et petites animations.

const DOOR_FREE := 0.95              ## rayon laissé libre devant une porte
const FAR := 40.0                    ## en ville, une maison plus lointaine que cela se dessine en version simple
## obstacles ajoutés par chaque agrandissement de la maison : x, z, rayon
const WINGS := {2: [[-2.98, -0.25, 1.10]], 3: [[2.98, -0.35, 1.02]], 5: [[2.32, 1.62, 0.36]], 6: [[-1.72, -2.06, 0.90]], 7: [[-2.62, 1.86, 0.58]]}

var world: IslandWorld
var walk: WalkMap
var inter: Interactions
var lights: Lumieres
var nodes := {}                      ## numéro -> {node, mat, at, masse, …}
var mates := Callable()              ## obstacles qui suivent la maison (sa boîte aux lettres)
var tents := {}                      ## tentes des visiteurs : habitant -> {…}
var door := Vector2.ZERO             ## seuil de la maison du joueur
var facing := Vector2(0, 1)          ## vers où regarde sa porte
var hidden := ""                     ## bâtiment en cours de déplacement

var _t := 0.0


func setup(w: IslandWorld, wm: WalkMap, it: Interactions, l: Lumieres) -> void:
	world = w
	walk = wm
	inter = it
	lights = l


static func local2(o: Vector2, yaw: float, x: float, z: float) -> Vector2:
	return o + Vector2(x * cos(yaw) + z * sin(yaw), -x * sin(yaw) + z * cos(yaw))


static func half_of(b: String) -> Vector2:
	if b == "maison":
		# la maison s'élargit avec ses ailes, puis avec sa tourelle
		var n := int(Jeu.monde.maison.niveau)
		return Vector2(2.38 if n < 2 else 3.95, 2.10 if n < 6 else 2.90)
	var t: Array = Db.points[b].taille
	return Vector2(t[0], t[1])


static func threshold_of(b: String) -> Vector2:
	## Endroit où l'on se tient devant la porte, dans le repère du bâtiment.
	var s: Array = Db.points[b].get("seuil", [0.0, half_of(b).y + 0.95])
	return Vector2(s[0], s[1])


static func open_now(b: String) -> bool:
	## Ce lieu est-il ouvert à cette heure ? En ville, certains ferment après minuit (« 26 » : 2 h du matin).
	var h: Array = Db.batiments[b].get("heures", [0, 24])
	var to := float(h[1])
	return Clock.is_between(float(h[0]), to if to <= 24.0 else to - 24.0)


static func at_sea(c: Vector2) -> bool:
	## La maison du port est-elle à sa place, au bord de l'eau ?
	return c.distance_to(Places.at("ponton", Places.HUT_AT)) < 0.4


static func colors(b: String, v: int) -> Array[Color]:
	var list: Array = Db.points[b]["var"]
	var c: Array = list[posmod(v, list.size())]
	return [Color(c[0]), Color(c[1]), Color(c[2])]


static func material(b: String, v: int) -> ShaderMaterial:
	var c := colors(b, v)
	return Modeles.objet({"teinte_a": c[0], "teinte_b": c[1], "teinte_c": c[2], "lueur": Color("#ffcf7a")})


static func on_water(b: String) -> bool:
	## Un ouvrage qui se pose sur la mer : l'aéroport, le quai des marchandises.
	return Db.points.get(b, {}).has("eau")


func level_y(b: String, c: Vector2, yaw: float) -> float:
	## Hauteur du plancher : celle du sol devant la porte, pour qu'on entre de plain-pied.
	if on_water(b):
		return float(Db.points[b].eau)
	if b == "maison":
		return world.data.height(c.x, c.y)
	if b == "grand_port" and not world.data.town():
		return Places.DECK               # il est bâti sur le quai
	if b == "port" and at_sea(c) and not world.data.town():
		return Places.JETTY              # sur ses pilotis, contre le ponton
	var s := threshold_of(b)
	var q := local2(c, yaw, s.x, s.y)
	return lerpf(world.data.height(c.x, c.y), world.data.height(q.x, q.y), 0.75)


# --- charger, poser, retirer ------------------------------------------------------------------------

func clear() -> void:
	for id in nodes.keys():
		take_away(id)
	for who in tents.keys():
		remove_tent(who)


func load_world() -> void:
	clear()
	for id in Jeu.monde.batiments.keys():
		put(id)
		if Souffle.due():
			await Souffle.wait()


static func building(o: Dictionary) -> bool:
	## Vrai pendant le chantier. Avant la 0.8.1, un bâtiment ouvrait le lendemain : ces chantiers-là gardent leur règle.
	if o.has("fin"):
		return Ouvrages.left(o) > 0.0
	return int(o.get("j", 0)) >= Clock.tour and int(o.get("j", 0)) > 0


func put(id: String) -> void:
	var o: Dictionary = Jeu.monde.batiments[id]
	var b: String = o.b
	var work := building(o)
	var c := Vector2(o.x, o.z)
	var yaw := deg_to_rad(o.r)
	var y := level_y(b, c, yaw)
	var hf := half_of(b)
	var root := Node3D.new()
	root.name = b.capitalize().replace(" ", "")
	root.position = Vector3(c.x, y, c.y)
	root.rotation.y = yaw
	add_child(root)
	var pts: Dictionary = Db.points[b]
	var r := {"node": root, "b": b, "at": root.position, "yaw": yaw, "shapes": [], "acts": [], "floors": [], "ways": [], "lights": [], "work": work}
	nodes[id] = r
	if on_water(b):
		_gangway(r, b, c, yaw)
	if work and on_water(b):
		# des pieux, les premières planches, et un ponton-grue
		var site := _mesh(root, "ouvrages", "chantier_mer", world.objet_mat)
		site.position.z = hf.y - 2.0
		var way := gangway(b, c, yaw)
		var foot: Vector2 = way.get("bout", c)
		r.acts.append(inter.add(Interactable.make("chantier", world.ground_pos(foot.x, foot.y) + Vector3(0, 0.5, 0), 2.7, "Voir le chantier", "marteau", {"id": id}, 1)))
		return
	if work:
		r["mat"] = Modeles.tinted_building("chantier", 0)
		_mesh(root, "bat_chantier", "chantier", r.mat)
		r.shapes.append(walk.add_box(c.x, c.y, 1.8, 1.4, yaw))
		var i := Interactable.make("chantier", root.position + Vector3(0, 0.5, 0), 2.7, "Voir le chantier", "marteau", {"id": id}, 1)
		r.acts.append(inter.add(i))
		return
	r["mat"] = material(b, int(o.get("v", 0)))
	r["masse"] = solid(b if b != "maison" else house_volume(int(Jeu.monde.maison.niveau)), root.position, yaw, root)
	if b == "maison":
		_house(id, o, r, c, yaw)
	else:
		var m := _mesh(root, "bat_" + b, b, r.mat)
		if Modeles.all("bat_" + b).has(b + "_loin"):
			m.visibility_range_end = FAR
			var far := _mesh(root, "bat_" + b, b + "_loin", r.mat)
			far.visibility_range_begin = FAR - 0.8      # les deux se recouvrent un peu : jamais un instant sans immeuble
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if Modeles.all("bat_" + b).has(b + "_ombre"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mesh(root, "bat_" + b, b + "_ombre", world.objet_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if b == "grotte":
		_mesh(root, "bat_grotte", "grotte_roche", _cliff_rock()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if b == "port" and at_sea(c):
		_mesh(root, "ville_decor", "socle_port", world.objet_mat)
	var sign_ := Enseigne.make(b)
	if sign_:
		root.add_child(sign_)
		r["enseigne"] = sign_
	if b == "kiosque":
		_kiosk(r, c, yaw, y)
	elif not pts.get("ouvert", false):
		if b != "maison" and not pts.get("sansmur", false):
			r.shapes.append(walk.add_box(c.x, c.y, hf.x, hf.y, yaw))
		for k in pts.get("colonnes", []):
			var q := local2(c, yaw, k[0], k[1])
			r.shapes.append(walk.add_circle(q.x, q.y, 0.17))
		for k in pts.get("tables", []):
			var q := local2(c, yaw, k[0], k[1])
			r.shapes.append(walk.add_circle(q.x, q.y, 0.30))
		var s := threshold_of(b)
		var pd: Array = pts.get("porte", [0.0, hf.y + 0.12])
		var d := local2(c, yaw, pd[0], pd[1])
		var i := Interactable.make("porte", Vector3(d.x, y + 0.6, d.y), 1.5, "Entrer", "porte", {"lieu": b, "id": id}, 2)
		if b == "grotte":
			i.icon = "grotte"
			i.label = "Entrer dans la grotte"
		elif b == "cabane":
			i.label = "Grimper"
			i.icon = "monter"
		elif not Db.interieurs.has(b) and b != "maison" and not LieuSpecial.is_one(b):
			# un immeuble de la ville : on sonne, on n'entre pas chez les gens. L'embarcadère et la tour ont leur propre porte.
			var way: Array = {"grand_port": ["paquebot", "Embarquer", "ancre"], "grande_tour": ["tour", "Monter tout en haut", "monter"]}.get(b, ["sonnette", "Sonner", "note"])
			i.kind = way[0]
			i.label = way[1]
			i.icon = way[2]
		i.stand = local2(c, yaw, s.x, s.y)
		r.acts.append(inter.add(i))
		if Maisons.has(b):
			# des habitants logent au-dessus : leur sonnette est à côté de la porte
			var q := local2(c, yaw, pd[0] + 1.25, pd[1] + 0.1)
			var bell := Interactable.make("sonnette", Vector3(q.x, y + 1.0, q.y), 1.0, "Sonner chez les habitants", "note", {"lieu": b, "id": id}, 1)
			bell.stand = local2(c, yaw, s.x + 1.25, s.y)
			r.acts.append(inter.add(bell))
	for k: Array in pts.get("ronds", []):
		var q := local2(c, yaw, k[0], k[1])
		r.shapes.append(walk.add_circle(q.x, q.y, k[2]))
	for k: Array in pts.get("obstacles", []):
		var q := local2(c, yaw, k[0], k[1])
		r.shapes.append(walk.add_box(q.x, q.y, k[2], k[3], yaw))
	if b == "skatepark":
		# les rampes et la bosse sont un vrai sol : on y monte à pied comme sur roulettes (il passe avant la dalle, plus bas)
		var park := Skatepark.park()
		r.floors.append(walk.add_floor(c.x, c.y, 5.40, float(park.larg), yaw, func(x: float, z: float) -> float: return y + float(park.y) + Skatepark.ground_at(park, x, z)))
	for k: Array in pts.get("planchers", []):
		var q := local2(c, yaw, k[0], k[1])
		var fy: float = y + float(k[4])
		r.floors.append(walk.add_floor(q.x, q.y, k[2], k[3], yaw, func(_x: float, _z: float) -> float: return fy))
	for k: Array in pts.get("allees", []):
		var key := "%s:%d" % [id, r.ways.size()]
		walk.add_way(key, PackedVector2Array(k.map(func(q: Array) -> Vector2: return local2(c, yaw, q[0], q[1]))))
		r.ways.append(key)
	# ce que l'on peut y faire : [x, hauteur, z, rayon, genre, mot, pictogramme] (la piscine, le skatepark, la réserve…)
	for k: Array in pts.get("actes", []):
		var q := local2(c, yaw, k[0], k[2])
		r.acts.append(inter.add(Interactable.make(k[4], Vector3(q.x, y + float(k[1]), q.y), float(k[3]), k[5], k[6], {"id": id, "lieu": b}, 2)))
	r["mobiles"] = {}
	for k: Array in pts.get("mobiles", []):
		var piece := _mesh(root, "bat_" + b, k[0], r.mat)
		piece.position = Vector3(k[1], k[2], k[3])
		r.mobiles[k[0]] = piece
	_extras(id, o, r, pts)
	for k in pts.get("lum", []).size():
		var l: Array = pts.lum[k]
		var key := "b%s_%d" % [id, k]
		lights.put(key, root.global_transform * Vector3(l[0], l[1], l[2]), Color("#ffc873"), 1.2, 4.9)
		r.lights.append(key)


static var _rock: ShaderMaterial


static func _cliff_rock() -> ShaderMaterial:
	## La pierre des falaises, pour le rocher de la grotte.
	if _rock == null:
		_rock = ShaderMaterial.new()
		_rock.shader = preload("res://shaders/roche_dehors.gdshader")
		_rock.set_shader_parameter("roche", load("res://assets/textures/roche.png"))
	return _rock


func _mesh(root: Node3D, file: String, n: String, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = Modeles.mesh(file, n)
	mi.material_override = mat
	mi.layers = 1 | 2
	root.add_child(mi)
	return mi


func _house(_id: String, _o: Dictionary, r: Dictionary, c: Vector2, yaw: float) -> void:
	var root: Node3D = r.node
	_mesh(root, "maison", "maison", r.mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh(root, "maison", "maison_ombre", world.objet_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	r.shapes.append(walk.add_box(c.x, c.y, 2.38, 2.10, yaw))
	var level := int(Jeu.monde.maison.niveau)
	for k in range(2, mini(level, 8) + 1):         # la salle de jeux est sous la maison : on ne la voit pas de dehors
		_mesh(root, "maison_plus", "plus%d" % k, r.mat)
		for w: Array in WINGS.get(k, []):
			var at := local2(c, yaw, w[0], w[1])
			r.shapes.append(walk.add_circle(at.x, at.y, w[2]))
	facing = Vector2(sin(yaw), cos(yaw))
	door = local2(c, yaw, 0.0, 3.05)
	var pts: Dictionary = Db.read_json("res://data/maison_points.json")
	var ln: Array = pts.lanterne
	lights.put("maison_etoile", root.global_transform * Vector3(ln[0], ln[1] - 0.1, ln[2]), Color("#ffd27a"), 1.5, 6.5)
	r.lights.append("maison_etoile")
	root.add_child(_smoke(Vector3(pts.fumee[0], pts.fumee[1], pts.fumee[2])))


func _kiosk(r: Dictionary, c: Vector2, yaw: float, y: float) -> void:
	## Pavillon ouvert : poteaux, plancher surélevé et marche.
	for k in 8:
		var a := k * PI / 4.0 + PI / 8.0
		var q := local2(c, yaw, sin(a) * 2.25, cos(a) * 2.25)
		r.shapes.append(walk.add_circle(q.x, q.y, 0.12))
		if k != 7:
			var m := local2(c, yaw, sin(a + PI / 8.0) * 2.10, cos(a + PI / 8.0) * 2.10)
			r.shapes.append(walk.add_box(m.x, m.y, 0.80, 0.05, yaw + a + PI / 8.0))
	r.floors.append(walk.add_floor(c.x, c.y, 1.95, 1.95, yaw, func(_x: float, _z: float) -> float: return y + 0.33))
	r.floors.append(walk.add_floor(c.x, c.y, 1.95, 1.95, yaw + PI / 4.0, func(_x: float, _z: float) -> float: return y + 0.33))
	var s := local2(c, yaw, 0.0, 2.55)
	r.floors.append(walk.add_floor(s.x, s.y, 0.65, 0.32, yaw, func(_x: float, _z: float) -> float: return y + 0.24))
	s = local2(c, yaw, 0.0, 3.0)
	r.floors.append(walk.add_floor(s.x, s.y, 0.75, 0.22, yaw, func(_x: float, _z: float) -> float: return y + 0.10))
	r.acts.append(inter.add(Interactable.make("kiosque", Vector3(c.x, y + 0.6, c.y), 1.7, "Écouter", "note", {}, 1)))


func _extras(id: String, _o: Dictionary, r: Dictionary, pts: Dictionary) -> void:
	var root: Node3D = r.node
	if pts.has("helice"):
		var h := _mesh(root, "bat_loisirs", "helice", world.objet_mat)
		h.position = Vector3(pts.helice[0], pts.helice[1], pts.helice[2])
		r["helice"] = h
	r["aiguilles"] = []
	if pts.has("horloge"):
		_hands(r, Transform3D(Basis.IDENTITY, Vector3(pts.horloge[0], pts.horloge[1], pts.horloge[2])), 1.0)
	for k: Array in pts.get("cadrans", []):          # la grande tour donne l'heure de quatre côtés
		_hands(r, Transform3D(Basis(Vector3.UP, deg_to_rad(k[3])), Vector3(k[0], k[1], k[2])), 1.9)
	if pts.has("fumee") and pts.fumee:
		root.add_child(_smoke(Vector3(pts.fumee[0], pts.fumee[1], pts.fumee[2])))
	if pts.has("voie"):
		var tr := Node3D.new()               # le même que celui du quai, en plus petit
		root.add_child(tr)
		for c: Array in TrainNuages.VOITURES:
			TrainNuages.piece(c[0], tr).position = Vector3(float(c[1]), 0, 0) * 1.0
		tr.scale = Vector3.ONE * 0.72
		tr.visible = false
		r["train"] = tr
		r["voie"] = float(pts.voie)
		r.shapes.append(walk.add_box(local2(Vector2(r.at.x, r.at.z), r.yaw, 0.0, float(pts.voie)).x, local2(Vector2(r.at.x, r.at.z), r.yaw, 0.0, float(pts.voie)).y, 5.2, 0.35, r.yaw))
		var q: Array = pts.quai
		var qc := local2(Vector2(r.at.x, r.at.z), r.yaw, q[0], q[1])
		var qy: float = r.at.y + 0.20
		r.floors.append(walk.add_floor(qc.x, qc.y, q[2], q[3], r.yaw, func(_x: float, _z: float) -> float: return qy))


func _hands(r: Dictionary, at: Transform3D, k: float) -> void:
	## Deux aiguilles sur un cadran : la petite, puis la grande.
	var out := []
	for i in 2:
		var hand := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.24 if i == 0 else 0.36, 0.02) * k
		hand.mesh = bm
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color("#5b4a7a")
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hand.material_override = hm
		var face := Node3D.new()
		face.transform = at
		var pivot := Node3D.new()
		pivot.position.z = 0.03 + i * 0.02
		hand.position.y = (0.10 if i == 0 else 0.15) * k
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(hand)
		face.add_child(pivot)
		r.node.add_child(face)
		out.append(pivot)
	r.aiguilles.append(out)


func _smoke(p: Vector3) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.position = p
	smoke.amount = 9
	smoke.lifetime = 4.5
	smoke.preprocess = 4.0
	smoke.local_coords = false
	smoke.direction = Vector3(0.2, 1, 0.05)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.10, 0.05, 0.03)
	smoke.initial_velocity_min = 0.30
	smoke.initial_velocity_max = 0.45
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = cv
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	smoke.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/textures/p_doux.png")
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	smoke.mesh = q
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke


func take_away(id: String) -> void:
	_drop(nodes.get(id, {}))
	nodes.erase(id)


func _drop(r: Dictionary) -> void:
	if r.is_empty():
		return
	for s in r.shapes:
		walk.remove_shape(s)
	for f in r.floors:
		walk.remove_floor(f)
	for k in r.get("ways", []):
		walk.remove_way(k)
	for i in r.acts:
		inter.remove(i)
	for l in r.lights:
		lights.drop(l)
	r.node.queue_free()


func refresh(id: String) -> void:
	take_away(id)
	put(id)


func renew() -> Array:
	## Les chantiers de la veille ouvrent leurs portes. Renvoie les bâtiments terminés.
	var done := []
	for id in nodes.keys():
		if nodes[id].work and not building(Jeu.monde.batiments[id]):
			refresh(id)
			done.append(id)
	return done


func put_tent(who: String, c: Vector2, r_deg: float, v := 0) -> void:
	## Tente d'un visiteur qui vient de débarquer.
	remove_tent(who)
	var yaw := deg_to_rad(r_deg)
	var root := Node3D.new()
	root.position = world.ground_pos(c.x, c.y)
	root.rotation.y = yaw
	add_child(root)
	var mat := Modeles.tinted_building("tente", v)
	_mesh(root, "bat_tente", "tente", mat)
	var r := {"node": root, "b": "tente", "at": root.position, "yaw": yaw, "mat": mat, "shapes": [walk.add_box(c.x, c.y, 1.15, 1.0, yaw)], "acts": [], "floors": [], "lights": ["t" + who], "work": false, "place": [snappedf(c.x, 0.01), snappedf(c.y, 0.01), r_deg]}
	lights.put("t" + who, root.global_transform * Vector3(0, 0.8, 0.7), Color("#ffd9a0"), 1.0, 3.6)
	tents[who] = r


var cabin := {}                      ## la cabane des visiteurs, au bord de l'eau (voir Visiteurs)


func put_cabin(c: Vector2, r_deg := 0.0, v := 0, half := Vector2.ONE, ahead := 0.0, lit := false) -> void:
	## Pose la cabane des visiteurs ; Vector2.INF la retire.
	_drop(cabin)
	cabin = {}
	if c == Vector2.INF:
		return
	var yaw := deg_to_rad(r_deg)
	var root := Node3D.new()
	root.name = "CabaneVisiteurs"
	root.position = world.ground_pos(c.x, c.y)
	root.rotation.y = yaw
	add_child(root)
	var mat := Modeles.tinted_building("cabane", v)
	_mesh(root, "bat_cabane", "cabane", mat)
	var m := c + Vector2(sin(yaw), cos(yaw)) * ahead
	cabin = {"node": root, "b": "cabane", "at": root.position, "yaw": yaw, "mat": mat, "shapes": [walk.add_box(m.x, m.y, half.x, half.y, yaw)], "acts": [], "floors": [], "lights": ["cabane"], "work": 0.0, "place": [c.x, c.y, r_deg]}
	light_cabin(lit)


func light_cabin(on: bool) -> void:
	if not cabin.is_empty():
		cabin.lit = on
		lights.put("cabane", cabin.node.global_transform * Vector3(0.76, 1.24, 1.50), Color("#ffd9a0"), 1.0 if on else 0.0, 4.2)


func cabin_at() -> Vector2:
	return Vector2(cabin.at.x, cabin.at.z) if not cabin.is_empty() else Vector2.INF


func remove_tent(who: String) -> void:
	_drop(tents.get(who, {}))
	tents.erase(who)


# --- questions utiles aux autres systèmes ---------------------------------------------------------------

func spot(b: String, x: float, z: float) -> Vector2:
	## Un point de ce bâtiment (dans son repère), sur l'île ; INF s'il n'est pas bâti.
	var id := find(b)
	if id == "" or not nodes.has(id) or nodes[id].work:
		return Vector2.INF
	var r: Dictionary = nodes[id]
	return local2(Vector2(r.at.x, r.at.z), r.yaw, x, z)


func ready_node(b: String) -> Dictionary:
	## Tout ce que l'on sait d'un bâtiment terminé et affiché ; vide sinon.
	var id := find(b)
	return nodes[id] if id != "" and nodes.has(id) and not nodes[id].work else {}


func find(b: String) -> String:
	## Numéro du bâtiment de ce type, ou vide. En ville, où les immeubles se ressemblent, on peut donner le numéro lui-même.
	if Jeu.monde.batiments.has(b):
		return b
	for id in Jeu.monde.batiments:
		if Jeu.monde.batiments[id].b == b:
			return id
	return ""


func opened(b: String) -> bool:
	var id := find(b)
	return id != "" and not building(Jeu.monde.batiments[id])


func threshold(b: String) -> Vector2:
	## Devant la porte d'un bâtiment, dans le monde.
	var id := find(b)
	if id == "":
		return Vector2.INF
	var o: Dictionary = Jeu.monde.batiments[id]
	var s := threshold_of(o.b)
	return local2(Vector2(o.x, o.z), deg_to_rad(o.r), s.x, s.y)


func facing_of(b: String) -> Vector2:
	var id := find(b)
	var yaw := deg_to_rad(Jeu.monde.batiments[id].r) if id != "" else 0.0
	return Vector2(sin(yaw), cos(yaw))


func reserved(ignore := "") -> Array:
	## Zones à laisser libres devant les portes : [centre, rayon].
	var out := []
	for id in Jeu.monde.batiments:
		if id != ignore:
			var o: Dictionary = Jeu.monde.batiments[id]
			var s := threshold_of(o.b)
			if on_water(o.b):
				var way := gangway(o.b, Vector2(o.x, o.z), deg_to_rad(o.r))
				if not way.is_empty():
					out.append([way.bout, 1.5])      # le pied de la passerelle
				continue
			out.append([local2(Vector2(o.x, o.z), deg_to_rad(o.r), s.x, s.y), DOOR_FREE])
	return out


var _doors: Array = []               ## les devants de porte, relevés une fois pour toutes pendant que l'on cherche une place


func searching(on: bool, ignore := "") -> void:
	## On va essayer des dizaines de places d'affilée pour le même bâtiment : rien d'autre ne bouge pendant ce temps.
	_doors = reserved(ignore) if on else []


func covers(x: float, z: float, margin := 0.55) -> bool:
	## Vrai si un bâtiment occupe cet endroit (l'herbe n'y pousse pas).
	return not at(Vector2(x, z), margin).is_empty()


static func at(p: Vector2, margin := 0.55) -> Dictionary:
	## La fiche du bâtiment qui occupe cet endroit, vide s'il n'y en a pas.
	for id in Jeu.monde.batiments:
		var o: Dictionary = Jeu.monde.batiments[id]
		if absf(p.x - float(o.x)) < 13.0 and absf(p.y - float(o.z)) < 13.0 and spans(o, p, margin):
			return o
	return {}


static func spans(o: Dictionary, p: Vector2, margin := 0.55) -> bool:
	## Ce bâtiment-là occupe-t-il cet endroit ?
	var hf := half_of(o.b) + Vector2(margin, margin)
	var l := (p - Vector2(o.x, o.z)).rotated(deg_to_rad(o.r))
	return absf(l.x) < hf.x and l.y > -hf.y and l.y < hf.y + 0.55


var passing := {}                    ## ce que l'on va ranger pour faire de la place : la vérification l'ignore (voir Chantier)
var passing_shapes := {}


func check(b: String, x: float, z: float, r: float, ignore := "") -> String:
	## Peut-on construire ici ? « » si oui, sinon la raison en clair.
	var c := Vector2(x, z)
	var yaw := deg_to_rad(r)
	if on_water(b):
		return _check_sea(b, c, yaw, ignore)
	var hf := half_of(b)
	var lo := INF
	var hi := -INF
	for i in 5:
		for j: int in [4, 3, 2, 1, 0]:
			var q := local2(c, yaw, hf.x * (i - 2) * 0.5, hf.y * (j - 2) * 0.5)
			if b == "grotte" and j < 2 and world.data.height(q.x, q.y) > lo - 0.35 and world.data.height(q.x, q.y) > 0.3:
				continue                         # l'entrée s'adosse à la falaise : seul l'avant a besoin d'un sol plat
			var no := world.data.unfit(q.x, q.y)
			if no != "" or walk.floor_at(q.x, q.y) > -100.0:
				return no if no != "" else "Il faut un sol bien sec"
			var y := world.data.height(q.x, q.y)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	if hi - lo > 0.75:
		return "Le sol penche trop. Aplanis-le ou cherche plus loin"
	var s := threshold_of(b)
	var d := local2(c, yaw, s.x, s.y)
	if not world.data.is_ground(d.x, d.y) or absf(world.data.height(d.x, d.y) - level_y(b, c, yaw)) > 0.32:
		return "La porte ne serait pas accessible"
	if b == "port":
		var near := false
		for k in 16:
			var q := c + Vector2.from_angle(k * TAU / 16.0) * 13.0
			if world.data.height(q.x, q.y) < -0.2:      # seuls la mer et l'estuaire descendent sous zéro
				near = true
		if not near:
			return "Le port doit voir la mer de près"
	var ign := {}
	for k in nodes.get(ignore, {}).get("shapes", []):
		ign[k] = true
	if b == "maison" and mates.is_valid():
		for k in mates.call():
			ign[k] = true                    # sa boîte aux lettres suivra : elle ne gêne pas sa propre maison
	ign.merge(passing_shapes)
	if walk.hit(c, hf + Vector2(0.25, 0.25), yaw, ign) != WalkMap.NONE:
		return "Un arbre, un objet ou un bâtiment gêne"
	if walk.hit(d, Vector2(0.55, 0.55), yaw, ign) != WalkMap.NONE:
		return "Quelque chose gêne devant la porte"
	for z_: Array in (reserved(ignore) if _doors.is_empty() else _doors):
		var l: Vector2 = (z_[0] - c).rotated(yaw)
		if absf(l.x) < hf.x + 0.6 and absf(l.y) < hf.y + 0.6:
			return "Laisse le passage libre devant la porte"
	for id: String in Potager.plots():
		var o: Dictionary = Jeu.monde.poses[id]
		if not passing.has(id) and WalkMap.boxes_touch(c, hf + Vector2(0.2, 0.2), yaw, Vector2(o.x, o.z), Poses.half_of(Db.items[o.i]), deg_to_rad(o.r)):
			return "Il y a un potager ici"
	return ""


func suggest(b: String, around: Vector2, r: float, everywhere := false) -> Vector2:
	## Place libre la plus proche pour ce bâtiment ; l'endroit demandé s'il n'y en a pas. « everywhere » : on cherche sur toute l'île.
	## On essaie les positions de la grille du chantier : le fantôme s'y aimante, un quart de mètre peut tout changer.
	var grid := Vector2.ONE * Chantier.GRID_OUT
	if on_water(b):
		var o := suggest_sea(b, around)
		return Vector2(o.x, o.z) if not o.is_empty() else around.snapped(grid)
	var mine := _doors.is_empty()
	if mine:
		searching(true)
	var found := around.snapped(grid)
	for ring in 40 if everywhere else 16:
		var n := 1 if ring == 0 else 6 + ring * (4 if everywhere else 2)
		var hit := false
		for k in n:
			var c := (around + Vector2.from_angle(k * TAU / n) * ring * 2.2).snapped(grid)
			hit = check(b, c.x, c.y, r) == ""
			if hit:
				found = c
				break
		if hit:
			break
	if mine:
		searching(false)
	return found


# --- sur la mer ---------------------------------------------------------------------------------------

func _sea(q: Vector2) -> bool:
	## De l'eau de mer, et pas une rivière.
	return world.data.level(q.x, q.y) <= IslandData.SEC and world.data.height(q.x, q.y) < -0.08


func refloat() -> Array:
	## L'île a grandi : un ouvrage en mer qui se retrouverait au sec suit la côte, à la place libre la plus proche. Le pied des
	## passerelles est remis à jour pour tous. Rend [ouvrage, ancien pied de sa passerelle, a-t-il bougé ?] pour chaque changement.
	var out := []
	for id: String in Jeu.monde.batiments.keys():
		var o: Dictionary = Jeu.monde.batiments[id]
		if not on_water(o.b):
			continue
		var was := Voirie.door_of(o)
		var moved := false
		if not _floats(o.b, Vector2(o.x, o.z), deg_to_rad(o.r)):
			take_away(id)
			walk.build_grid()
			var to := suggest_sea(o.b, Vector2(o.x, o.z))
			if not to.is_empty():
				o.merge(to, true)
				moved = true
			put(id)
			walk.build_grid()
		var way := gangway(o.b, Vector2(o.x, o.z), deg_to_rad(o.r))
		if not way.is_empty() and (not o.has("g") or way.bout.distance_to(Vector2(o.g[0], o.g[1])) > 0.3):
			o["g"] = [snappedf(way.bout.x, 0.1), snappedf(way.bout.y, 0.1)]
			out.append([o.b, was, moved])
		elif moved:
			out.append([o.b, was, true])
	return out


func _floats(b: String, c: Vector2, yaw: float) -> bool:
	## A-t-il toujours la mer sous lui, et la place de son bateau ?
	var zones := [[Vector2.ZERO, half_of(b)]]
	var d: Array = Db.points[b].get("degage", [])
	if d.size() == 4:
		zones.append([Vector2(d[0], d[1]), Vector2(d[2], d[3])])
	for z: Array in zones:
		for i in 9:
			for j in 7:
				if not _sea(local2(c, yaw, z[0].x + z[1].x * (i / 4.0 - 1.0), z[0].y + z[1].y * (j / 3.0 - 1.0))):
					return false
	return true


func coast(p: Vector2, reach := 30.0) -> Array:
	## Le rivage le plus proche de ce point : [endroit, direction du large]. Vide s'il est trop loin.
	var best := reach
	var s := Vector2.INF
	var was := _sea(p)
	for k in 48:
		var d := Vector2.from_angle(k * TAU / 48.0)
		var t := 1.0
		while t < best:
			if _sea(p + d * t) != was:
				if _sea(p + d * (t - 0.5)) != was:
					t -= 0.5
				if t < best:
					best = t
					s = p + d * (t if was else t - 0.5)
				break
			t += 1.0
	if s == Vector2.INF:
		return []
	var n := Vector2.ZERO
	for k in 24:
		var d := Vector2.from_angle(k * TAU / 24.0)
		for m: float in [2.5, 5.0, 8.0]:
			n += d * (1.0 if _sea(s + d * m) else -1.0)
	return [s, n.normalized()] if n.length() > 0.5 else []


func gangway(b: String, c: Vector2, yaw: float) -> Dictionary:
	## La passerelle qui part du bord de l'ouvrage, côté île, jusqu'au premier sol où poser le pied : {l, y, bout}.
	var px := float(Db.points[b].get("passerelle", 0.0))
	var edge := half_of(b).y
	var t := 0.0
	while t < 14.0:
		var q := local2(c, yaw, px, edge + t)
		if world.data.is_ground(q.x, q.y) and world.data.height(q.x, q.y) > 0.30:
			q = local2(c, yaw, px, edge + t + 0.6)
			return {"l": t + 0.6, "y": world.data.height(q.x, q.y) + 0.03, "bout": local2(c, yaw, px, edge + t + 1.3)}
		t += 0.25
	return {}


func _gangway(r: Dictionary, b: String, c: Vector2, yaw: float) -> void:
	var way := gangway(b, c, yaw)
	if way.is_empty():
		return
	var y0 := float(Db.points[b].eau)
	var y1: float = way.y
	var l: float = way.l
	var px := float(Db.points[b].get("passerelle", 0.0))
	var edge := half_of(b).y
	var n := maxi(1, roundi(l))
	for k in n:
		var t := (k + 0.5) / n
		var mi := _mesh(r.node, "ouvrages", "passerelle", world.objet_mat)
		mi.position = Vector3(px, lerpf(y0, y1, t) - y0, edge + l * t)
		mi.rotation.x = atan2(y0 - y1, l)
		mi.scale = Vector3(1, 1, l / n / cos(mi.rotation.x))
		if k % 2 == 0 and k < n - 1:
			_mesh(r.node, "ouvrages", "pilots", world.objet_mat).position = Vector3(px, lerpf(y0, y1, float(k + 1) / n) - y0, edge + l * (k + 1) / n)
	var m := local2(c, yaw, px, edge + l * 0.5)
	r.floors.append(walk.add_floor(m.x, m.y, 0.78, l * 0.5 + 0.05, yaw, func(_x: float, z: float) -> float: return lerpf(y0, y1, clampf(z / l + 0.5, 0.0, 1.0))))


func _check_sea(b: String, c: Vector2, yaw: float, ignore := "") -> String:
	## Peut-on poser cet ouvrage ici ? « » si oui, sinon la raison en clair.
	var own: Dictionary = nodes.get(ignore, {})
	var zones := [[Vector2.ZERO, half_of(b) + Vector2(0.4, 0.4)]]
	var d: Array = Db.points[b].get("degage", [])
	if d.size() == 4:
		zones.append([Vector2(d[0], d[1]), Vector2(d[2], d[3])])      # la place du bateau, ou l'air devant la piste
	for z: Array in zones:
		var n := ceili(z[1].x * 2.0 / 1.7)
		var m := ceili(z[1].y * 2.0 / 1.7)
		for i in n + 1:
			for j in m + 1:
				var q := local2(c, yaw, z[0].x + z[1].x * (2.0 * i / n - 1.0), z[0].y + z[1].y * (2.0 * j / m - 1.0))
				if maxf(absf(q.x), absf(q.y)) > world.data.size * 0.5 - 1.5:
					return "C'est trop loin de l'île"
				if not _sea(q):
					return "Il faut de l'eau tout autour : cherche une côte plus droite"
				if Places.inside_of(Places.SEA, q):
					return "Les bateaux du port ont besoin de cette place"
				for f in walk.floors:
					if f not in own.get("floors", []) and q.distance_to(f.c) < f.r:
						var l: Vector2 = (q - f.c).rotated(f.rot)
						if absf(l.x) <= f.hw + 0.3 and absf(l.y) <= f.hd + 0.3:
							return "Un autre quai occupe déjà la place"
		var o := local2(c, yaw, z[0].x, z[0].y)
		for k: Array in Large.plan().bouees:
			var l := (Vector2(k[0], k[1]) - o).rotated(yaw)
			if absf(l.x) < z[1].x + 2.5 and absf(l.y) < z[1].y + 2.5:
				return "Une bouée à musique flotte ici"
		var ign := {}
		for k in own.get("shapes", []):
			ign[k] = true
		if walk.hit(o, z[1], yaw, ign) != WalkMap.NONE:
			return "Quelque chose gêne ici"
	var way := gangway(b, c, yaw)
	if way.is_empty() or float(way.l) > 12.5:
		return "La plage est trop loin pour la passerelle"
	if float(way.y) > float(Db.points[b].eau) + 0.55:
		return "Le rivage est trop haut ici : cherche une plage"
	if Large.islet_at(way.bout, 3.0) != "":
		return "Il doit toucher ton île, pas un îlot"
	var ign2 := {}
	for k in own.get("shapes", []):
		ign2[k] = true
	if walk.hit(way.bout, Vector2(0.85, 0.75), yaw, ign2) != WalkMap.NONE:
		return "Quelque chose gêne au pied de la passerelle"
	if walk.hit(local2(c, yaw, float(Db.points[b].get("passerelle", 0.0)), half_of(b).y + float(way.l) * 0.5), Vector2(0.80, float(way.l) * 0.5), yaw, ign2) != WalkMap.NONE:
		return "Quelque chose gêne la passerelle : décale un peu"
	if walk.blocked(way.bout, 0.3):
		return "Le rivage est trop raide ici : cherche une plage"
	if not walk.connected(threshold("maison"), way.bout):
		return "On ne pourrait pas y aller à pied"
	return ""


func berth(b: String, p: Vector2, ignore := "") -> Dictionary:
	## Où poser cet ouvrage quand le doigt montre cet endroit : tout contre le rivage, tourné vers l'île. {x, z, r}
	var s := coast(p)
	if s.is_empty():
		return {}
	var n: Vector2 = s[1]
	var yaw := atan2(-n.x, -n.y)
	var px := float(Db.points[b].get("passerelle", 0.0))
	var first := {}
	var l := 2.0
	while l <= 10.0:
		var c: Vector2 = (s[0] as Vector2) + n * (half_of(b).y + l) - Vector2(cos(yaw), -sin(yaw)) * px
		var o := {"x": snappedf(c.x, 0.05), "z": snappedf(c.y, 0.05), "r": snappedf(fposmod(rad_to_deg(yaw), 360.0), 0.1)}
		if first.is_empty():
			first = o
		if _check_sea(b, Vector2(o.x, o.z), deg_to_rad(o.r), ignore) == "":
			return o
		l += 1.0
	return first


const MILIEU := Vector2(0.0, -14.0)  ## le milieu des terres de l'île


func suggest_sea(b: String, around: Vector2) -> Dictionary:
	## La bonne place la plus proche, tout le long de la côte.
	var spots := []
	for k in 90:
		var d := Vector2.from_angle(k * TAU / 90.0) * Vector2(1.45, 1.0)
		var t := 72.0
		while t > 4.0 and _sea(MILIEU + d * t):
			t -= 1.0
		if t > 4.0:
			spots.append(MILIEU + d * t)
	spots.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_to(around) < q.distance_to(around))
	for p: Vector2 in spots:
		var o := berth(b, p)
		if not o.is_empty() and _check_sea(b, Vector2(o.x, o.z), deg_to_rad(o.r)) == "":
			return o
	return {}


# --- les deux ports, le long de la côte ---------------------------------------------------------------------------------------------

const PORTS := {
	## Place de chaque port, dans le repère de son quai : pied du chemin, hauteur du sable à cet endroit (de quoi monter sans sauter), ce qui doit rester sous les planches
	## [centre, demi-taille, plafond], mer libre pour ses bateaux [centre, demi-taille].
	"quai": {"pied": Places.FOOT, "sable": [0.15, 0.60], "sous": [[Vector2.ZERO, Vector2(7.5, 4.3), Places.DECK - 0.05]], "mer": [Vector2(-1.0, 10.2), Vector2(12.6, 4.6)]},
	"ponton": {"pied": Vector2(0, -0.85), "sable": [0.42, 0.80], "sous": [[Vector2(0, 5.2), Vector2(1.0, 5.0), Places.JETTY - 0.02], [Places.HUT_AT, Vector2(2.1, 2.5), Places.JETTY - 0.02]], "mer": [Vector2(0, 10.5), Vector2(4.2, 3.6)]},
}
const PAS_A_PIED := "On ne pourrait pas y aller à pied"
const TROP_LOIN := "La mer s'arrête trop près de ce côté : essaie une autre plage"
const ON_GENE := "Un arbre, un objet ou un bâtiment gêne"
var _berthed := []                   ## dernière recherche de place : [question, réponse]


func _port_sea(id: String, o: Dictionary) -> String:
	## La mer, devant, pour ses bateaux : les quatre coins d'abord, ils disent « non » bien plus vite que tout le reste.
	var sea: Array = PORTS[id].mer
	for step in [Vector2i(1, 1), Vector2i(10, 6)]:
		for i: int in step.x + 1:
			for j: int in step.y + 1:
				var q := Places.from(o, sea[0] + Vector2(sea[1].x * (2.0 * i / step.x - 1.0), sea[1].y * (2.0 * j / step.y - 1.0)))
				if maxf(absf(q.x), absf(q.y)) > world.data.size * 0.5 - 1.5:
					return TROP_LOIN
				if world.data.height(q.x, q.y) > -0.30:
					return "Il faut assez d'eau devant pour %s" % ("le paquebot" if id == "quai" else "les bateaux")
	return ""


func check_port(id: String, o: Dictionary, own := {}) -> String:
	## Le grand quai (ou le ponton) tient-il ici, avec son bâtiment et la place de ses bateaux ? « » si oui, sinon la raison en clair.
	## « own » : ses propres obstacles et planchers, quand il est déjà quelque part. Du contrôle le plus rapide au plus long.
	var port: Dictionary = PORTS[id]
	var turn := deg_to_rad(float(o.r))
	var called := "quai" if id == "quai" else "ponton"
	var foot := Places.from(o, port.pied)
	var h := world.data.height(foot.x, foot.y)
	if h < float(port.sable[0]) or h > float(port.sable[1]) or not world.data.is_ground(foot.x, foot.y):
		return "Il faut une plage : le chemin doit arriver au pied du %s" % called
	if Large.islet_at(foot, 3.0) != "":
		return "Il doit toucher ton île, pas un îlot"
	var far := world.data.reach() - 1.0
	for d: Array in port.sous:
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var q := Places.from(o, d[0] + d[1] * k)
			if absf(q.x) > far or absf(q.y) > far:
				return TROP_LOIN                     # on doit pouvoir marcher dessus
	var sea: Array = port.mer
	var mid := Places.from(o, sea[0])
	for z: Array in Places.SEA:
		if z[0] != id:
			var m := Places.mark(z[0])
			if WalkMap.boxes_touch(mid, sea[1], turn, Places.from(m, z[1]), z[2], deg_to_rad(float(m.r))):
				return "Un autre port a besoin de cette place"
	var mine: Array = own.get("floors", [])
	for f in walk.floors:
		if mid.distance_to(f.c) < f.r + 15.0 and WalkMap.boxes_touch(mid, sea[1], turn, f.c, Vector2(f.hw + 0.3, f.hd + 0.3), f.rot) and f not in mine:
			return "Un autre quai occupe déjà la place"
	for k: Array in Large.plan().bouees:
		var l := (Vector2(k[0], k[1]) - mid).rotated(turn)
		if absf(l.x) < sea[1].x + 1.5 and absf(l.y) < sea[1].y + 1.5:
			return "Une bouée à musique flotte ici"
	var why := _port_sea(id, o)
	if why != "":
		return why
	for d: Array in port.sous:
		for i in 7:
			for j in 7:
				var q := Places.from(o, d[0] + Vector2(d[1].x * (i / 3.0 - 1.0), d[1].y * (j / 3.0 - 1.0)))
				if world.data.height(q.x, q.y) > float(d[2]):
					return "Le rivage est trop haut ici : cherche une plage plus basse"
	var ign := {}
	for k in own.get("shapes", []):
		ign[k] = true
	ign.merge(passing_shapes)
	for z: Array in Places.LAND:
		if z[0] == id and walk.hit(Places.from(o, z[1]), z[2], turn, ign) != WalkMap.NONE:
			return ON_GENE
	if walk.hit(foot, Vector2(0.8, 0.8), turn, ign) != WalkMap.NONE:
		return ON_GENE
	for b: Array in reserved(String(own.get("bati", ""))):
		for z: Array in Places.LAND:
			if z[0] == id:
				var l := ((b[0] as Vector2) - Places.from(o, z[1])).rotated(turn)
				if absf(l.x) < z[2].x + 0.5 and absf(l.y) < z[2].y + 0.5:
					return "Laisse le passage libre devant la porte"
	if threshold("maison") != Vector2.INF and not walk.connected(threshold("maison"), foot):
		return PAS_A_PIED
	return ""


const LE_LONG := [0.0, 2.5, -2.5, 5.0, -5.0, 8.0, -8.0, 11.5, -11.5, 15.0, -15.0]      ## où l'on cherche, le long du rivage, du plus près au plus loin


func berth_port(id: String, p: Vector2, own := {}, wide := false) -> Dictionary:
	## Où poser ce port quand le doigt montre cet endroit : face au large, son pied sur la plage. {x, z, r}
	## « wide » : la bonne place la plus proche, jusqu'à quinze mètres le long du rivage.
	var ask := [id, Vector2i((p * 1.6).round()), walk.version, wide]
	if not _berthed.is_empty() and _berthed[0] == ask:
		return _berthed[1]
	var out := {}
	for k: float in (LE_LONG if wide else [0.0]):
		var got := berth_along(id, p, k, own)
		if not got.is_empty() and (out.is_empty() or got[1]):
			out = got[0]
			if got[1]:
				break
	_berthed = [ask, out]
	return out


func berth_along(id: String, p: Vector2, k: float, own: Dictionary) -> Array:
	## À « k » mètres de là, le long du rivage : [place, tient-elle ?], ou rien.
	var s := coast(p, 46.0)
	if not s.is_empty() and k != 0.0:
		s = coast(s[0] + (s[1] as Vector2).orthogonal() * k, 14.0)
	return _berth_here(id, s[0], s[1], own) if not s.is_empty() else []


func _berth_here(id: String, shore: Vector2, n: Vector2, own: Dictionary) -> Array:
	## Contre ce bout de rivage : [place, tient-elle ?]. À défaut d'une place libre, celle où seul un objet ou une plante gêne.
	var port: Dictionary = PORTS[id]
	var first := {}
	var nearly := {}
	for turn: float in [0.0, 14.0, -14.0, 28.0, -28.0]:
		var r := snappedf(fposmod(rad_to_deg(atan2(n.x, n.y)) + turn, 360.0), 0.1)
		var back := (port.pied as Vector2).rotated(-deg_to_rad(r))
		for d in 30:
			var at_ := shore - n * (d * 0.35 - 0.3)
			var h := world.data.height(at_.x, at_.y)
			if h > float(port.sable[1]):
				break
			if h < float(port.sable[0]):
				continue
			var c := at_ - back
			var o := {"x": snappedf(c.x, 0.05), "z": snappedf(c.y, 0.05), "r": r}
			if first.is_empty():
				first = o
			var why := check_port(id, o, own)
			if why == "":
				return [o, true]
			if why == PAS_A_PIED or why == TROP_LOIN:
				return [nearly if not nearly.is_empty() else o, false]                # aucun chemin n'arrive sur ce bout de plage : inutile d'y chercher encore
			if why == ON_GENE and nearly.is_empty():
				nearly = o
	if not nearly.is_empty():
		return [nearly, false]
	if first.is_empty():
		var r0 := snappedf(fposmod(rad_to_deg(atan2(n.x, n.y)), 360.0), 0.1)
		var c := shore - (port.pied as Vector2).rotated(-deg_to_rad(r0))
		first = {"x": snappedf(c.x, 0.05), "z": snappedf(c.y, 0.05), "r": r0}
	return [first, false]


# --- animation ----------------------------------------------------------------------------------------

const HORS_MILIEU := {"aeroport": Vector2(-4.9, 0.85)}      ## ce qui monte n'est pas au milieu du modèle : son hall et sa tour (tools/art/volumes.py)
static var _volumes := {}


static func volume_of(b: String) -> Array:
	## La forme d'un bâtiment, mesurée sur son modèle par tools/art/volumes.py : une tranche tous les 30 cm, 16 rayons en centimètres.
	if _volumes.is_empty():
		_volumes = Db.read_json("res://data/volumes.json")
	return _volumes.get(b, [])


static func house_volume(level: int) -> String:
	## La maison du joueur s'agrandit : chaque niveau a son volume.
	level = mini(level, 8)
	return "maison_%d" % level if level > 1 and not volume_of("maison_%d" % level).is_empty() else "maison"


static func solid(b: String, at: Vector3, yaw: float, n: Node3D = null) -> Dictionary:
	## De quoi demander « ce point est-il dans ce bâtiment ? » (voir holds). Vide s'il n'a pas de volume connu. « n » : ce que l'on voit de lui,
	## pour qu'il s'en aille quand il gêne la caméra (voir Degage).
	var vol := volume_of(b)
	if vol.is_empty():
		return {}
	var wide := 0.0
	var half := Vector2.ZERO             # ce qu'il couvre au sol, dans son propre sens
	for k in vol.size():
		for i in (vol[k] as Array).size():
			var r := float(vol[k][i]) * 0.01
			wide = maxf(wide, r)
			if k < 5:
				half = half.max((Vector2.from_angle(TAU * i / 16.0) * r).abs())
	var off: Vector2 = HORS_MILIEU.get(b, Vector2.ZERO)
	return {"vol": vol, "at": at + Vector3(off.x, 0, off.y).rotated(Vector3.UP, yaw), "cos": cos(yaw), "sin": sin(yaw), "large": wide, "demi": half, "noeud": n}


static func holds(s: Dictionary, p: Vector3, wide := 0.0, up := 0.0) -> bool:
	## Ce point est-il dans le bâtiment, à moins de « wide » de ses murs, ou à moins de « up » au-dessus de son toit ?
	var o: Vector3 = p - s.at
	var row := int((o.y - up) / 0.30)
	var vol: Array = s.vol
	if row >= vol.size() or o.y < -0.5:
		return false
	var x: float = o.x * s.cos - o.z * s.sin
	var z: float = o.x * s.sin + o.z * s.cos
	var r2 := x * x + z * z
	if r2 > pow(float(s.large) + wide, 2.0):
		return false
	var a := fposmod(atan2(z, x) / TAU * 16.0, 16.0)
	var i := int(a)
	var line: Array = vol[maxi(row, 0)]
	return r2 < pow(lerpf(float(line[i % 16]), float(line[(i + 1) % 16]), a - i) * 0.01 + wide, 2.0)


var others: Array[Dictionary] = []       ## d'autres grandes choses qui peuvent gêner la caméra : le paquebot à quai…
var degage := Degage.new()               ## rien ne gêne la caméra : ce qui la bouche s'en va le temps de passer


func along(from: Vector3, to: Vector3, wide: float) -> Array:
	## Les bâtiments que le regard frôle entre ces deux points.
	var out := []
	var o := Vector2(from.x, from.z)
	var d := Vector2(to.x, to.z) - o
	var l2 := maxf(d.length_squared(), 0.01)
	for r: Dictionary in nodes.values():
		var s: Dictionary = r.get("masse", {})
		if not s.is_empty() and _near_way(s, o, d, l2, wide):
			out.append(s)
	for s: Dictionary in others:
		if _near_way(s, o, d, l2, wide):
			out.append(s)
	return out


func clear_view(focus: Vector3, cam: Camera3D, delta: float, inside_only := false) -> void:
	## La caméra est ici, et regarde là : ce qui la bouche s'en va (voir Degage).
	degage.look(along(focus, cam.global_position, 2.6), focus, cam, delta, inside_only)
	degage.tell(world.sol_mat)


static func _near_way(s: Dictionary, o: Vector2, d: Vector2, l2: float, wide: float) -> bool:
	var c := Vector2(s.at.x, s.at.z) - o
	return (c - d * clampf(c.dot(d) / l2, 0.0, 1.0)).length_squared() < pow(float(s.large) + wide, 2.0)


func _process(delta: float) -> void:
	_t += delta
	for id in nodes:
		var r: Dictionary = nodes[id]
		if r.has("helice"):
			r.helice.rotation.y = _t * 2.2
		for h: Array in r.get("aiguilles", []):
			h[0].rotation.z = -Clock.hour / 12.0 * TAU
			h[1].rotation.z = -fposmod(Clock.hour, 1.0) * TAU
		if r.has("train"):
			_train(r)




func _train(r: Dictionary) -> void:
	## Le train de nuages passe toutes les heures : il arrive, s'arrête, repart.
	var m := fposmod(Clock.hour, 1.0)
	var tr: Node3D = r.train
	tr.visible = m < 0.62
	if not tr.visible:
		return
	# loin du quai, il vole haut : il passe au-dessus des promeneurs et des décors, et se pose devant la gare
	var k := m / 0.62
	var x := 1.0
	if k < 0.35:
		x = lerpf(-70.0, 1.0, 1.0 - pow(1.0 - k / 0.35, 2.0))
	elif k > 0.65:
		x = lerpf(1.0, 72.0, pow((k - 0.65) / 0.35, 2.0))
	var d := absf(x - 1.0)
	var drop := exp(-d * d / 700.0)
	tr.position = Vector3(x, 0.05 + 13.0 * (1.0 - drop) + sin(_t * 1.6) * 0.05, r.voie)
	tr.rotation.z = atan(13.0 * 2.0 * (x - 1.0) / 700.0 * drop)
	tr.scale = Vector3.ONE * 0.72 * clampf((71.0 - d) / 9.0, 0.01, 1.0)
