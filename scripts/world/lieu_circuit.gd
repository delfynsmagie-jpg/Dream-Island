class_name LieuCircuit
extends LieuSpecial
## Une piste du Circuit Étincelle et sa place : inscriptions, boutique, podium, gradins. Rollers, voitures ou motos : chacune a son
## décor et ses hôtes (voir PisteEtincelle, CircuitAuto et CircuitMoto). Le tracé vient de Circuit.

var track: Circuit
var fans: Array = []                 ## [lot, numéro, position, orientation, phase]
var joy := 0.25                      ## entrain du public
var lamps: Array[MeshInstance3D] = []     ## les cinq feux du départ
var pads: Array[ShaderMaterial] = []
var stars: Array[Node3D] = []
var cones: Array[Node3D] = []
var balloons: Array[Node3D] = []

var _t := 0.0
var _sky: MeshInstance3D


# --- ce qui change d'une piste à l'autre ------------------------------------------------------------------------------------------

func sort() -> String:
	return "roller"


func file() -> String:
	## Le nom du décor (assets/models) et du tracé (data).
	return "piste"


func team() -> Array:
	## [qui inscrit, qui vend]
	return ["pirouette", "rustine"]


func pieces() -> Array:
	return []


func heavens() -> Dictionary:
	return {}


func asphalt() -> Dictionary:
	return {}


func paints() -> Array:
	## Couleurs du comptoir, de la boutique et du portail.
	return [{}, {}, {}]


func lamp_height() -> float:
	return 5.03


func more() -> void:
	## Ce qui n'existe que là : montgolfières, voiliers…
	pass


# --- la place ----------------------------------------------------------------------------------------------------------------------

func hub() -> Vector3:
	## Le milieu de la place.
	return Vector3(track.d.place[0], 0, track.d.place[1])


func desk() -> Vector3:
	return hub() + Vector3(-5.0, 0, -5.3)


func shop() -> Vector3:
	return hub() + Vector3(5.0, 0, -5.4)


func steps() -> Vector3:
	## Le podium.
	return hub() + Vector3(0, 0, -7.2)


func _place() -> void:
	track = Circuit.of(file())
	var h := hub()
	outdoors = true
	rx = 9.2
	rz = 9.2
	haut = 6.0
	front = h.z + 9.2
	walk.origin = Vector2(ORIGIN.x + h.x, ORIGIN.z + h.z)
	walk.rx = 9.0
	walk.rz = 9.0
	walk.front = 9.0
	door = _w(Vector2(h.x, h.z + 4.4))
	for n: String in ["sol", "bordures", "place"] + pieces():
		show_mesh(file(), n, Vector3.ZERO, 0.0, {}, n.begins_with("decor"))
	var far := show_mesh(file(), "horizon", Vector3.ZERO, 0.0, {}, false)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.disable_fog = true
	far.material_override = fm
	var road := show_mesh(file(), "piste", Vector3.ZERO, 0.0, {}, false)
	var tm := ShaderMaterial.new()
	tm.shader = preload("res://shaders/piste.gdshader")
	tm.set_shader_parameter("longueur", track.long)
	tm.set_shader_parameter("demi", track.large)
	for k: String in asphalt():
		tm.set_shader_parameter(k, asphalt()[k])
	road.material_override = tm
	_sky = dome(heavens())
	_gantry()
	_course_things()
	var col := paints()
	show_mesh(file(), "accueil", desk(), 0.42, col[0])
	show_mesh(file(), "echoppe", shop(), -0.42, col[1])
	show_mesh(file(), "podium", steps())
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	walk.add_box(P.x + desk().x, P.y + desk().z, 1.42, 0.46, 0.42)
	walk.add_box(P.x + shop().x, P.y + shop().z, 1.70, 0.95, -0.42)
	walk.add_box(P.x + steps().x, P.y + steps().z, 1.46, 0.50)
	# le portail du retour, sur le côté
	var g := h + Vector3(-8.0, 0, 4.4)
	var gate := MeshInstance3D.new()
	gate.mesh = Modeles.mesh("meubles_aventures", "portail_rollers")
	gate.material_override = neon(col[2])
	gate.position = g
	gate.rotation.y = deg_to_rad(64)
	add_child(gate)
	gate.add_child(veil())
	walk.add_box(P.x + g.x, P.y + g.z, 1.72, 0.30, deg_to_rad(64))
	var i := Interactable.make("sortie", ORIGIN + g + Vector3(0.6, 0.8, -0.3), 1.7, "Rentrer sur l'île", "porte", {"vers": ""}, 1)
	i.stand = P + Vector2(g.x + 1.1, g.z - 0.5)
	inter.add(i)
	# en face, le poteau aux trois flèches : on change de course sans repasser par l'île
	var q := h + Vector3(8.2, 0, -0.9)
	var post := MeshInstance3D.new()
	post.name = "Poteau"
	post.mesh = Modeles.mesh("meubles_aventures", "poteau_circuits")
	post.material_override = neon()
	post.position = q
	post.rotation.y = deg_to_rad(-38)
	add_child(post)
	walk.add_circle(P.x + q.x, P.y + q.z, 0.26)
	var c := Interactable.make("circuits", ORIGIN + q + Vector3(-0.3, 0.9, 0.3), 1.7, "Changer de course", "circuit", {}, 1)
	c.stand = P + Vector2(q.x - 0.95, q.z + 0.75)
	inter.add(c)
	_crowd()
	more()


static func veil() -> MeshInstance3D:
	## La nappe de lumière tendue dans un portail.
	var v := MeshInstance3D.new()
	v.mesh = Modeles.mesh("meubles_aventures", "portail_voile")
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/portail.gdshader")
	v.material_override = m
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return v


func _gantry() -> void:
	var g := show_mesh(file(), "depart", track.at(0.0, 0.0), track.heading(0.0))
	for k in 5:
		var l := MeshInstance3D.new()
		l.mesh = Modeles.mesh(file(), "feu")
		l.material_override = neon({"teinte_a": Color("#4a3f7a"), "lueur_force": 0.15})
		l.position = Vector3((k - 2) * 0.42, lamp_height(), -0.20)
		l.rotation.y = PI
		g.add_child(l)
		lamps.append(l)


func light_up(n: int, col: Color) -> void:
	## Feux du départ : les n premiers s'allument.
	for k in lamps.size():
		var m: ShaderMaterial = lamps[k].material_override
		m.set_shader_parameter("teinte_a", col if k < n else Color("#4a3f7a"))
		m.set_shader_parameter("lueur_force", 1.5 if k < n else 0.15)


func _course_things() -> void:
	for e: Array in track.list("elans"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/elan.gdshader")
		var mi := MeshInstance3D.new()
		var w := 0.95 if track.large < 4.0 else 1.25
		mi.mesh = track.strip(float(e[0]) - 1.6, float(e[0]) + 1.6, float(e[1]) - w, float(e[1]) + w)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		pads.append(m)
	for e: Array in track.list("huiles"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/flaque.gdshader")
		var mi := MeshInstance3D.new()
		mi.mesh = track.strip(float(e[0]) - 1.3, float(e[0]) + 1.3, float(e[1]) - 1.2, float(e[1]) + 1.2, 0.030)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for r: Array in track.list("rampes"):
		var n := show_mesh(file(), "rampe", track.at(float(r[0]), float(r[1])), track.heading(float(r[0])))
		n.rotation.x = -atan(track.slope(float(r[0])))
	for p: Array in track.list("plots"):
		cones.append(show_mesh(file(), "cone", track.at(float(p[0]), float(p[1])), float(p[1])))
	for s: Array in track.list("etoiles"):
		stars.append(show_mesh(file(), "etoile_bonus", track.at(float(s[0]), float(s[1])) + Vector3(0, 0.62, 0), track.heading(float(s[0])), {}, false))


func _crowd() -> void:
	## Le public : quelques lots, chacun sa couleur, qui sautent chacun à son rythme.
	const COLS := [["#f6c99a", "#ff8fb1"], ["#fff3e4", "#6fc7f0"], ["#b9a6e8", "#ffd166"], ["#f2a7b8", "#7fd9b4"], ["#c9d6ee", "#ff9e7a"], ["#d9b38c", "#8f7ee6"]]
	var all := {}
	for f: Array in track.list("fans"):
		all.get_or_add([int(f[3]), int(f[4])], []).append(f)
	for key: Array in all:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("piste", "fan_" + ["ours", "lapin", "chat"][key[0]])
		mm.instance_count = all[key].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = neon({"teinte_a": Color(COLS[key[1]][0]), "teinte_b": Color(COLS[key[1]][1]), "lueur_jour": 0.0})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box := AABB(Vector3(all[key][0][0], all[key][0][1], all[key][0][2]), Vector3.ZERO)
		for k in all[key].size():
			var f: Array = all[key][k]
			var p := Vector3(f[0], f[1], f[2])
			box = box.expand(p)
			fans.append([mm, k, p, (float(f[6]) if f.size() > 6 else 0.0) + randf_range(-0.25, 0.25), float(f[5])])
		mi.custom_aabb = box.grow(1.4)
		add_child(mi)
	_cheer()


func _cheer() -> void:
	for f: Array in fans:
		var ph: float = f[4]
		var hop := absf(sin(_t * (3.2 + ph * 2.2) + ph * 20.0)) * joy * 0.42
		var sq := 1.0 - 0.10 * joy * (1.0 - minf(hop * 6.0, 1.0))
		(f[0] as MultiMesh).set_instance_transform(f[1], Transform3D(Basis.from_euler(Vector3(0, f[3] + sin(_t * 1.3 + ph * 9.0) * 0.18, sin(_t * 2.4 + ph * 12.0) * 0.10 * joy)).scaled(Vector3(2.0 - sq, sq, 2.0 - sq)), f[2] + Vector3(0, hop, 0)))


func balloon(at: Vector3, k: float, turn: float, col: Color) -> void:
	var b := show_mesh(file(), "montgolfiere", at, turn, {"teinte_a": col, "teinte_b": Color("#8a5e6e")}, false)
	b.scale = Vector3.ONE * k
	b.set_meta("y", b.position.y)
	balloons.append(b)


func _people() -> void:
	var who := team()
	var a := host(who[0], desk() + Vector3(-0.32, 0.26, -0.72), 0.42)
	a.play_loop("idle", 0.0)
	host(who[1], shop() + Vector3(0.10, 0.30, -0.44), -0.42)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	var i := Interactable.make("hote", ORIGIN + desk() + Vector3(0.40, 0.6, 0.85), 1.75, "Parler à %s" % Db.hotes[who[0]].nom, "parler", {"who": who[0]}, 3)
	i.stand = P + Vector2(desk().x + 0.52, desk().z + 1.20)
	inter.add(i)
	var j := Interactable.make("hote", ORIGIN + shop() + Vector3(-0.50, 0.6, 1.10), 1.75, "Parler à %s" % Db.hotes[who[1]].nom, "parler", {"who": who[1]}, 3)
	j.stand = P + Vector2(shop().x - 0.60, shop().z + 1.45)
	inter.add(j)


func _process(delta: float) -> void:
	_t += delta
	_cheer()
	for k in balloons.size():
		balloons[k].position.y = float(balloons[k].get_meta("y")) + sin(_t * 0.35 + k * 1.9) * 0.7
		balloons[k].rotation.y += delta * 0.04
	for k in stars.size():
		stars[k].rotation.y += delta * 2.4
