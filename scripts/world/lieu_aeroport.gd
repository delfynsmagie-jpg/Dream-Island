class_name LieuAeroport
extends LieuSpecial
## Le hall de l'aéroport : le comptoir du Commandant Altaïr, l'établi de Boulonne, la console de Nuagine, et trois grandes baies sur le ciel.

const FOND := -4.45
const TABLEAU := 2.12

var _board: Array[Label3D] = []
var _clouds: Array[Node3D] = []
var _t := 0.0


func mood() -> Dictionary:
	return {"ciel": Color("#cfe6ff"), "sol": Color("#d8c3b0"), "bord": Color("#fff0cc"), "soleil": Color("#fff2dc"), "force": 0.92, "fond": Color("#bfe0ff"), "dir": Vector3(-0.34, 0.78, 0.52)}


func _place() -> void:
	var w := SallesWalk.new()
	walk = w
	w.origin = Vector2(ORIGIN.x, ORIGIN.z)
	w.salles = [Rect2(-6.5, -4.3, 13.0, 8.4)]
	view = [6.3, 0.30]
	rx = 6.5
	rz = 4.3
	haut = 5.0
	front = 4.1
	door = _w(Vector2(0, 3.1))
	dome({"zenith": Color("#5aa6f0"), "horizon": Color("#d8f0ff"), "lueur": Color(1.0, 0.94, 0.78, 0.6), "nuage_clair": Color("#ffffff"), "nuage_ombre": Color("#c5dcf5"),
		"soleil_dir": Vector3(-0.42, 0.55, -0.60).normalized(), "lune_dir": Vector3(0, -1, 0), "etoiles": 0.0, "couverture": 0.45})
	_piece("salle", Vector3.ZERO)
	Alentours.round_field(self, "aeroport", Vector4(6.55, 4.4, 4.15, 1.0))
	_outside()
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	# Altaïr, au milieu
	_piece("comptoir", Vector3(0, 0, -1.55), 0.0, {"teinte_a": Color("#f0705e"), "teinte_b": Color("#fff6e6"), "teinte_c": Color("#5b9be0")}).scale.y = 0.76
	var step := MeshInstance3D.new()     # une petite marche derrière le comptoir : on voit bien son visage
	step.mesh = LieuParcours.shape(Vector3(0.95, 0.15, 0.42), Color("#a8744a"), 0.03)
	step.material_override = neon()
	step.position = Vector3(0, 0.15, -2.52)
	add_child(step)
	walk.add_box(P.x, P.y - 1.55, 1.70, 0.44, 0.0)
	_host("altair", Vector3(0, 0.30, -2.50), 0.0, Vector3(0, 0, 1.05))
	# Boulonne et son moteur, à gauche
	_piece("etabli", Vector3(-4.75, 0, -2.75), deg_to_rad(24))
	walk.add_box(P.x - 4.75, P.y - 2.75, 1.18, 0.46, deg_to_rad(24))
	_host("boulonne", Vector3(-3.55, 0, -1.75), deg_to_rad(30), Vector3(0.62, 0, 1.12))
	# Nuagine et sa radio, à droite
	_piece("console", Vector3(4.75, 0, -2.75), deg_to_rad(-24))
	walk.add_box(P.x + 4.75, P.y - 2.75, 1.16, 0.44, deg_to_rad(-24))
	_host("nuagine", Vector3(3.55, 0, -1.75), deg_to_rad(-30), Vector3(-0.62, 0, 1.12))
	# le tableau des départs, au-dessus du comptoir
	_piece("tableau", Vector3(0, TABLEAU, FOND + 0.30), 0.0, {"teinte_a": Color("#f0705e"), "teinte_b": Color("#fff6e6"), "teinte_c": Color("#ffc94d")})
	for k in 3:
		for side in 2:
			var l := Label3D.new()
			l.font = Style.F_FORT
			l.font_size = 60
			l.pixel_size = 0.0030
			l.outline_size = 0
			l.shaded = false
			l.modulate = Color("#ffe08a") if side == 0 else Color("#bff5d8")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			l.position = Vector3(-1.48 if side == 0 else 1.48, TABLEAU + 1.07 - 0.38 * k, FOND + 0.30 + 0.085)
			add_child(l)
			_board.append(l)
	refresh_board()
	var i := Interactable.make("departs", ORIGIN + Vector3(1.05, 0.95, -1.35), 1.5, "Jouer dans les airs", "avion", {}, 1)
	i.stand = _w(Vector2(1.55, -0.45))
	inter.add(i)
	# de quoi attendre
	_piece("sieges", Vector3(-4.35, 0, 1.55), deg_to_rad(64))
	walk.add_box(P.x - 4.35, P.y + 1.55, 1.24, 0.34, deg_to_rad(64))
	_piece("sieges", Vector3(4.35, 0, 1.55), deg_to_rad(-64))
	walk.add_box(P.x + 4.35, P.y + 1.55, 1.24, 0.34, deg_to_rad(-64))
	_piece("valises", Vector3(-5.55, 0, 3.15), 0.5)
	walk.add_circle(P.x - 5.55, P.y + 3.15, 0.66)
	for q: Array in [["monstera", 5.75, 3.25, 0], ["monstera", -5.95, -0.55, 40]]:
		if Db.items.has(q[0]):
			var m := MeshInstance3D.new()
			m.mesh = Modeles.item(q[0])
			m.material_override = Modeles.tinted(q[0], 0)
			m.position = Vector3(q[1], 0, q[2])
			m.rotation.y = deg_to_rad(q[3])
			add_child(m)
			walk.add_circle(P.x + float(q[1]), P.y + float(q[2]), 0.32)
	_way_out(Vector3(0, 0, 3.75))


func _piece(n: String, at: Vector3, a := 0.0, tints := {}) -> MeshInstance3D:
	return show_mesh("aeroport_salle", n, at, a, tints)


func _host(who: String, at: Vector3, a: float, front_: Vector3) -> void:
	host(who, at, a)
	var b := Basis(Vector3.UP, a)
	var far := 1.95 if who == "altair" else 1.25
	var i := Interactable.make("hote", ORIGIN + at + Vector3(0, 0.75, 0), 2.7 if who == "altair" else 1.8, "Parler à %s" % Db.hotes[who].nom, "parler", {"who": who}, 3)
	var s := at + (b * Vector3(0, 0, far) if who == "altair" else b * Vector3(0, 0, far))
	i.stand = _w(Vector2(s.x, s.z))
	inter.add(i)
	if front_ == Vector3.ZERO:
		return


func _outside() -> void:
	## Derrière les baies : la mer, et des nuages qui passent.
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 220)
	sea.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#58b6e6")
	sea.material_override = m
	sea.position = Vector3(0, -2.2, -118)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for k in 7:
		var c := Node3D.new()
		add_child(c)
		for q: Array in [[0.0, 0.0, 1.5], [1.4, -0.2, 1.05], [-1.35, -0.15, 1.1], [0.5, 0.65, 1.0]]:
			var s := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = q[2]
			sm.height = float(q[2]) * 1.5
			sm.radial_segments = 14
			sm.rings = 8
			s.mesh = sm
			var w := StandardMaterial3D.new()
			w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			w.albedo_color = Color("#ffffff").lerp(Color("#dcecff"), 0.3 * (k % 3))
			s.material_override = w
			s.position = Vector3(q[0], q[1], 0)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.add_child(s)
		c.position = Vector3(-21.0 + 7.0 * k, 2.2 + 1.5 * (k % 3), -17.0 - 3.0 * (k % 2))
		c.scale = Vector3.ONE * (0.55 + 0.16 * (k % 3))
		_clouds.append(c)


func _way_out(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 0.9)
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#6d5a9a")
	m.material_override = sm
	m.position = at + Vector3(0, 0.012, 0)
	add_child(m)
	var s := Sprite3D.new()
	s.texture = Style.icon("porte")
	s.pixel_size = 0.0048
	s.modulate = Color("#ffe08a")
	s.shaded = false
	s.axis = Vector3.AXIS_Y
	s.position = at + Vector3(0, 0.020, 0)
	add_child(s)
	var i := Interactable.make("sortie", ORIGIN + at + Vector3(0, 0.6, 0), 1.25, "Sortir", "porte", {"vers": ""}, 1)
	i.stand = _w(Vector2(0, at.z - 0.6))
	inter.add(i)


func refresh_board() -> void:
	for k in 3:
		var g: String = Vol.JEUX[k]
		var best := 0
		for r in 3:
			best = maxi(best, int(Vol.mine().etoiles.get("%s%d" % [g, r], 0)))
		_board[k * 2].text = Vol.NOMS[g]
		_board[k * 2 + 1].text = "à toi !" if best == 0 else "%d étoile%s" % [best, "s" if best > 1 else ""]


func _process(delta: float) -> void:
	_t += delta
	for c in _clouds:
		c.position.x += delta * (0.35 + 0.12 * absf(c.position.y))
		if c.position.x > 26.0:
			c.position.x = -26.0
	if viewer == null:
		return
	for h: HabitantRig in hosts.values():
		var p := viewer.global_position
		if h.global_position.distance_to(p) < 4.6:
			h.look_toward(p + Vector3(0, 0.85, 0))
		else:
			h.look_forward()
