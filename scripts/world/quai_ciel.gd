class_name QuaiCiel
extends LieuSpecial
## Derrière le portail de la gare : un quai suspendu dans le ciel, et le train des nuages, où l'on monte vraiment.
## L'heure est celle de l'île : ciel de dragée le jour, d'or au couchant, plein d'étoiles la nuit.

const RETOUR := Vector3(-6.95, 0, -0.5)
const CHEF := Vector3(1.75, 0, -2.25)
const TABLEAU := Vector3(-4.35, 0, -2.45)
const HORLOGE := Vector3(6.6, 0, -1.7)

var train: TrainNuages
var _hands: Array[MeshInstance3D] = []
var _lines: Array[Label3D] = []
var _drift: Array[Node3D] = []
var _t := 0.0
var _nuage: ShaderMaterial
var _look := 0.0


static func moment() -> String:
	if Clock.is_between(20.0, 6.5):
		return "nuit"
	return "jour" if Clock.is_between(8.5, 17.0) else "soir"


func mood() -> Dictionary:
	match moment():
		"nuit":
			return {"nuit": 1.0, "ciel": Color("#8d86e0"), "sol": Color("#5a4fa3"), "bord": Color("#c9b8ff"), "soleil": Color("#d6d4ff"), "force": 0.62, "fond": Color("#3a327f"),
				"dir": Vector3(-0.40, 0.80, 0.44), "brume": [70.0, 210.0, Color("#6a5fb8"), 0.70]}
		"soir":
			return {"nuit": 0.25, "ciel": Color("#e2bfea"), "sol": Color("#b294cc"), "bord": Color("#ffd0a8"), "soleil": Color("#ffd9ae"), "force": 0.88, "fond": Color("#f6b3b0"),
				"dir": Vector3(-0.52, 0.60, 0.50), "brume": [70.0, 210.0, Color("#f3b8bd"), 0.75]}
	return {"nuit": 0.0, "ciel": Color("#d9d4f7"), "sol": Color("#c3aee0"), "bord": Color("#ffe3c4"), "soleil": Color("#fff2da"), "force": 1.0, "fond": Color("#f6d3e0"),
		"dir": Vector3(-0.38, 0.84, 0.46), "brume": [70.0, 210.0, Color("#f7d6e2"), 0.75]}


func furniture() -> Array:
	return [["canape_nuage", 6.35, 1.0, -78, 0], ["pouf_nuage", 4.85, 2.25, -20, 0], ["pouf_nuage", -3.6, 2.75, 30, 0]]


func _place() -> void:
	view = [8.0, 0.33]
	rx = 8.5
	rz = 4.2
	haut = 8.0
	front = 4.2
	walk.origin = Vector2(ORIGIN.x, ORIGIN.z)
	walk.rx = 8.1
	walk.rz = 3.85
	walk.front = 3.8
	door = _w(Vector2(-5.5, 0.15))
	_nuage = ShaderMaterial.new()
	_nuage.shader = preload("res://shaders/nuage.gdshader")
	_nuage.set_shader_parameter("souffle", 0.02)
	_scenery()
	_piece("quai", Vector3.ZERO)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	walk.add_box(P.x, P.y - 3.45, 9.0, 0.62)          # le bord de la voie : on ne tombe pas, on monte par la petite porte
	train = TrainNuages.new()
	add_child(train)
	train.position = Vector3(0, 0, -3.98)
	train.build(-1.0)
	var i := Interactable.make("train", ORIGIN + Vector3(0, 0.7, -2.9), 2.1, "Monter dans le train", "gare", {}, 2)
	i.stand = P + Vector2(0, -2.35)
	inter.add(i)
	open_gate(Transform3D(Basis(Vector3.UP, deg_to_rad(66)), RETOUR), "gare", "Retourner à la gare")
	_clock()
	_board()
	for q: Array in [[-6.3, -2.35, 200.0], [6.35, -2.5, 20.0], [-5.6, 2.55, 160.0], [5.6, 2.55, 20.0]]:
		var l := _sky_piece("lampion", Vector3(q[0], 0.0, q[1]), deg_to_rad(q[2]))
		walk.add_circle(P.x + q[0], P.y + q[1], 0.2)
		lights.put("quai_l%d" % int(q[0] * 10.0), ORIGIN + Vector3(q[0], 0, q[1]) + l.basis * Vector3(0.62, 1.72, 0), Color("#ffd9a0"), 1.0, 5.0, 0.0)


func _piece(n: String, at: Vector3, yaw := 0.0) -> MeshInstance3D:
	return _dressed("gare_ciel", n, at, yaw)


func _sky_piece(n: String, at: Vector3, yaw := 0.0, s := 1.0) -> MeshInstance3D:
	var mi := _dressed("nuages", n, at, yaw)
	mi.scale = Vector3.ONE * s
	return mi


func _dressed(file: String, n: String, at: Vector3, yaw: float) -> MeshInstance3D:
	## Une pièce du décor : le coton respire, le reste brille un peu, comme au Monde des Nuages.
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = Modeles.mesh(file, n)
	mi.position = at
	mi.rotation.y = yaw
	for k in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(k)
		var what := sm.resource_name if sm else "objet"
		var m: Material = _nuage
		match what:
			"nuage", "coton":
				pass
			"arc":
				m = ShaderMaterial.new()
				(m as ShaderMaterial).shader = preload("res://shaders/arc.gdshader")
			"lumiere":
				m = ShaderMaterial.new()
				(m as ShaderMaterial).shader = preload("res://shaders/chute_lumiere.gdshader")
			_:
				m = Modeles.objet({"lueur_jour": 0.62, "lueur_force": 0.95})
		mi.set_surface_override_material(k, m)
	add_child(mi)
	return mi


static func veil_of_clouds() -> MeshInstance3D:
	## La nappe de lumière du portail, aux couleurs du ciel.
	var v := PisteEtincelle.veil()
	var m: ShaderMaterial = v.material_override
	m.set_shader_parameter("teinte_a", Color("#a9c8ff"))
	m.set_shader_parameter("teinte_b", Color("#ffc4dd"))
	m.set_shader_parameter("teinte_c", Color("#fff2c0"))
	return v


# --- le ciel tout autour ------------------------------------------------------------------------------------------------------

func _scenery() -> void:
	var sky := {"zenith": Color("#8db4f7"), "horizon": Color("#ffdbe6"), "lueur": Color(1.0, 0.90, 0.74, 1.0), "nuage_clair": Color("#fffaf6"), "nuage_ombre": Color("#dcc6f2"), "etoiles": 0.0, "couverture": 0.55}
	match moment():
		"nuit":
			sky = {"zenith": Color("#2c2a72"), "horizon": Color("#7d6ccf"), "lueur": Color(0.80, 0.70, 1.0, 1.0), "nuage_clair": Color("#a99df0"), "nuage_ombre": Color("#5a4fa8"), "etoiles": 1.0, "couverture": 0.42}
		"soir":
			sky = {"zenith": Color("#7c78d8"), "horizon": Color("#ffc0a6"), "lueur": Color(1.0, 0.76, 0.48, 1.0), "nuage_clair": Color("#ffe3d6"), "nuage_ombre": Color("#cf9ccc"), "etoiles": 0.25, "couverture": 0.58}
	sky["soleil_dir"] = Vector3(0.42, 0.20, -0.88).normalized()
	sky["lune_dir"] = Vector3(-0.36, 0.52, -0.78).normalized()
	dome(sky)
	# la mer de nuages, loin en dessous
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(460, 460)
	pm.subdivide_width = 40
	pm.subdivide_depth = 40
	sea.mesh = pm
	sea.position = Vector3(0, -13.0, -60.0)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/mer_nuages.gdshader")
	sm.set_shader_parameter("matiere", load("res://assets/textures/nuages_sol.png"))
	sm.set_shader_parameter("ciel_h", sky.horizon)
	sm.set_shader_parameter("ciel_z", sky.zenith)
	sm.set_shader_parameter("soleil_dir", mood().dir)
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var bow := _sky_piece("arc", Vector3(-6.0, -16.0, -74.0), 0.10, 1.35)
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# des îlots qui flottent, des bancs de nuages qui dérivent
	for p: Array in [["ilot_1", -23.0, -3.4, -30.0, 0.4, 1.5], ["ilot_2", 27.0, 1.2, -44.0, 2.1, 1.9], ["ilot_3", -38.0, 6.0, -58.0, 1.2, 1.8], ["ilot_1", 46.0, 8.5, -66.0, 3.6, 2.0], ["ilot_2", 3.0, 11.0, -88.0, 5.0, 2.4]]:
		_far(p, 0.5)
	for p: Array in [["nuage_3", -13.5, -4.2, -14.5, 0.3, 1.2], ["nuage_1", 15.5, -4.6, -13.5, 1.8, 1.4], ["nuage_3", -30.0, -5.5, -22.0, 2.6, 1.9], ["nuage_3", 33.0, -4.5, -25.0, 4.4, 1.8], ["nuage_loin", -9.0, -7.0, -46.0, 0.9, 1.9],
			["nuage_loin", 24.0, -6.0, -62.0, 2.2, 2.2], ["nuage_loin", -46.0, 1.0, -74.0, 3.3, 2.2], ["nuage_loin", 60.0, 3.0, -58.0, 5.1, 2.0], ["nuage_2", -12.5, -2.6, 3.5, 1.1, 1.2], ["nuage_2", 12.8, -2.8, 4.0, 4.0, 1.25]]:
		_far(p, 0.25)


func _far(p: Array, float_: float) -> void:
	var mi := _sky_piece(p[0], Vector3(p[1], p[2], p[3]), p[4], p[5])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("y", p[2])
	mi.set_meta("h", float_)
	_drift.append(mi)


# --- l'horloge et le tableau ----------------------------------------------------------------------------------------------------

func _clock() -> void:
	## Elle est à l'heure, la vraie.
	var c := _piece("horloge", HORLOGE, -0.30)
	walk.add_circle(ORIGIN.x + HORLOGE.x, ORIGIN.z + HORLOGE.z, 0.36)
	for n: String in ["aiguille_h", "aiguille_m"]:
		var h := MeshInstance3D.new()
		h.mesh = Modeles.mesh("gare_ciel", n)
		h.material_override = Modeles.objet({})
		h.position = Vector3(0, 2.52, 0.115 + 0.012 * _hands.size())
		c.add_child(h)
		_hands.append(h)


func _board() -> void:
	var b := _piece("tableau", TABLEAU, 0.16)
	for s: float in [-0.9, 0.9]:
		var q := Vector3(TABLEAU.x, 0, TABLEAU.z) + Basis(Vector3.UP, 0.16) * Vector3(s, 0, 0)
		walk.add_circle(ORIGIN.x + q.x, ORIGIN.z + q.z, 0.2)
	for r: Array in [["Départs", 0.0, 2.27, 30, "#ffe08a", 1], ["Monde des Nuages", -0.98, 1.93, 22, "#ffffff", 0], ["Îles à ressources", -0.98, 1.64, 22, "#dcd6ff", 0], ["", 0.98, 1.93, 20, "#a8f0c8", 2], ["", 0.98, 1.64, 20, "#a8f0c8", 2], ["Bon voyage !", 0.0, 1.33, 20, "#ffc4dd", 1]]:
		var l := Label3D.new()
		l.text = r[0]
		l.font = Style.F_TITRE
		l.font_size = int(r[3]) * 3
		l.pixel_size = 0.0022
		l.outline_size = 0
		l.modulate = Color(r[4])
		l.shaded = false
		l.double_sided = false
		l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][r[5]]
		l.position = Vector3(r[1], r[2], 0.062)
		b.add_child(l)
		_lines.append(l)
	_tell()


func _tell() -> void:
	## Ce que dit le tableau : ce qui part, et ce qui attend encore un peu.
	_lines[3].text = "à quai" if Nuages.reached() else "niveau %d" % int(Db.cles.nuages)
	if not Voyages.reached():
		_lines[4].text = "niveau %d" % int(Db.cles.voyages)
	else:
		_lines[4].text = "à quai" if Voyages.free_train() else "dans %s" % Clock.after()
	for k: int in [3, 4]:
		_lines[k].modulate = Color("#a8f0c8") if _lines[k].text == "à quai" else Color("#ffd28a")


# --- la vie du quai ---------------------------------------------------------------------------------------------------------------

func _people() -> void:
	host("duvet", CHEF, -0.25)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	var i := Interactable.make("chef_quai", ORIGIN + CHEF + Vector3(0, 0.6, 0.2), 1.5, "Parler à Duvet", "parler", {"who": "duvet"}, 1)
	i.stand = P + Vector2(CHEF.x + 0.1, CHEF.z + 1.25)
	inter.add(i)


func arrival(from: String) -> Array:
	## On sort du portail. En descendant du train, on se retrouve devant sa petite porte.
	if from == "train":
		return [_w(Vector2(0, -2.0)), Vector2(0, 1)]
	return [door, Vector2(1, -0.25).normalized()]


func _process(delta: float) -> void:
	_t += delta
	for k in _drift.size():
		var n := _drift[k]
		n.position.y = float(n.get_meta("y")) + sin(_t * 0.32 + k * 1.7) * float(n.get_meta("h"))
	if _hands.size() == 2:
		_hands[0].rotation.z = -Clock.hour / 12.0 * TAU
		_hands[1].rotation.z = -fposmod(Clock.hour, 1.0) * TAU
	_look -= delta
	if _look <= 0.0:
		_look = 2.0
		_tell()
