class_name SalleMusee
extends LieuSpecial
## Les deux grandes galeries du musée. À gauche, la galerie des poissons : un bassin de vingt mètres pour la mer, deux vasques pour
## l'eau douce. À droite, la serre : un pot par insecte. Tout ce que l'on a donné y vit ; ce qui manque a déjà sa place.

const MER := Vector3(0, 0, -5.3)     ## le milieu du grand bassin
const VASQUES := [Vector3(-5.2, 0, 1.6), Vector3(5.2, 0, 1.6)]
const EAU_DOUCE := ["riviere", "lac", "etang"]
const AU_SOL := ["p_crabe", "p_homard", "p_ecrevisse", "p_sole", "p_pieuvre", "p_raie", "p_axolotl"]
const LONG := [0.0, 0.40, 0.58, 0.80, 1.05, 1.40, 1.95]      ## longueur montrée, selon la taille de son ombre dans l'eau
const GEANTS := {"p_requin_baleine": 5.0, "p_lune_geante": 2.5, "p_regalec_geant": 5.6}
const VOLE := ["i_pieride", "i_citron", "i_paon", "i_machaon", "i_azure", "i_monarque", "i_papillon_lune", "i_givre", "i_abeille", "i_bourdon", "i_libellule", "i_libellule_rouge", "i_luciole", "i_sphinx", "i_phalene"]

var fish := []                       ## ceux qui nagent
var bugs := []                       ## ceux qui sont posés ou qui volent
var _t := 0.0
var _weeds := []
var _names: Array[Label3D] = []
var _hold: Node3D                    ## tout ce qui dépend des dons
var _plates := {}                    ## insecte -> son étiquette


func mood() -> Dictionary:
	if lieu == "musee_mer":
		return {"ciel": Color("#9fc4f0"), "sol": Color("#5a78b8"), "bord": Color("#a8e4ff"), "soleil": Color("#d8efff"), "force": 0.78, "fond": Color("#16264f"), "dir": Vector3(-0.22, 0.90, 0.38)}
	return {"ciel": Color("#d6efff"), "sol": Color("#b7cf9a"), "bord": Color("#fff0c4"), "soleil": Color("#fff3d8"), "force": 0.98, "fond": Color("#bfe6ff"), "dir": Vector3(-0.46, 0.76, 0.46)}


func _place() -> void:
	var w := SallesWalk.new()
	walk = w
	w.origin = Vector2(ORIGIN.x, ORIGIN.z)
	view = [6.2, 0.24] if lieu == "musee_mer" else [6.0, 0.42]
	haut = 6.0
	if lieu == "musee_mer":
		w.salles = [Rect2(-10.6, -3.2, 21.2, 9.6)]
		rx = 10.6
		rz = 6.4
		front = 6.4
		door = _w(Vector2(0, 4.7))
		_sea_room()
	else:
		w.salles = [Rect2(-12.7, -7.6, 25.4, 13.6)]
		rx = 12.6
		rz = 7.6
		front = 6.0
		door = _w(Vector2(0, 4.6))
		_glass_house()
	_floor(w.salles[0])
	var i := Interactable.make("passage", ORIGIN + Vector3(0, 0.6, w.salles[0].end.y - 0.7), 1.35, "Retourner dans le hall", "porte", {"vers": "musee"}, 1)
	i.stand = _w(Vector2(0, w.salles[0].end.y - 1.5))
	inter.add(i)
	_mat(Vector3(0, 0.034, w.salles[0].end.y - 0.6))
	for k in 3:
		var l := Label3D.new()
		l.font = Style.F_FORT
		l.font_size = 58
		l.pixel_size = 0.0042
		l.outline_size = 16
		l.outline_modulate = Color("#23315f")
		l.modulate = Color("#ffffff")
		l.shaded = false
		l.no_depth_test = true
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.visible = false
		add_child(l)
		_names.append(l)
	refresh()


func _piece(n: String, at: Vector3, yaw := 0.0, tints := {}, shade := true, k := 1.0) -> MeshInstance3D:
	var m := show_mesh("musee", n, at, yaw, tints, shade)
	m.scale = Vector3.ONE * k
	return m


func _floor(r: Rect2) -> void:
	var nx := ceili(r.size.x / 2.0) + 1
	var nz := ceili(r.size.y / 2.0) + 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("musee", "dalle")
	mm.instance_count = nx * nz
	for i in nx:
		for j in nz:
			mm.set_instance_transform(i * nz + j, Transform3D(Basis.IDENTITY, Vector3((i - (nx - 1) * 0.5) * 2.0, 0, r.position.y + j * 2.0)))
	var f := MultiMeshInstance3D.new()
	f.multimesh = mm
	f.material_override = neon({"teinte_a": Color("#5f98e8") if lieu == "musee_mer" else Color("#7fc48c"), "teinte_b": Color("#b9c8ec") if lieu == "musee_mer" else Color("#d9cba9")})
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)


func _mat(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.0)
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#6d5a9a")
	m.material_override = sm
	m.position = at
	add_child(m)
	var s := Sprite3D.new()
	s.texture = Style.icon("musee")
	s.pixel_size = 0.0052
	s.modulate = Color("#ffe08a")
	s.shaded = false
	s.axis = Vector3.AXIS_Y
	s.position = at + Vector3(0, 0.006, 0)
	add_child(s)


func _desk(at: Vector3, yaw: float, kind: String) -> void:
	## Le pupitre : la liste de ce qui est exposé, et de ce qui manque.
	_piece("pupitre", at, yaw, {"teinte_a": Color("#6f8fe0") if kind == "poisson" else Color("#5cbf8a")})
	walk.add_circle(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.34)
	var i := Interactable.make("musee", ORIGIN + at + Vector3(0, 0.8, 0.2), 1.5, "Lire la liste", kind, {"quoi": kind}, 2)
	i.stand = _w(Vector2(at.x, at.z + 1.0))
	inter.add(i)


# --- la galerie des poissons ----------------------------------------------------------------------------------------------------------------

func _glass(size: Vector2, at: Vector3, flat := false) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.orientation = PlaneMesh.FACE_Y if flat else PlaneMesh.FACE_Z
	m.mesh = pm
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/vitre.gdshader")
	s.set_shader_parameter("rond", 1.0 if flat else 0.0)
	s.set_shader_parameter("opaque", 0.26 if flat else 0.11)
	s.set_shader_parameter("rayons", 0.42 if flat else 0.20)
	m.material_override = s
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _sea_room() -> void:
	_piece("bassin", MER, 0.0, {"teinte_a": Color("#3f63c8")}, false)
	_piece("murs_mer", Vector3.ZERO, 0.0, {"teinte_a": Color("#4a78d8")}, false)
	_glass(Vector2(21.0, 4.2), MER + Vector3(0, 2.62, 1.78))
	for q: Array in [["corail_a", -6.4, 0.3, 1.5], ["corail_b", -5.7, -0.5, 1.2], ["corail_b", 3.4, 0.4, 1.5], ["corail_a", 7.4, 0.1, 1.7], ["corail_b", 8.1, 0.7, 1.0], ["eponge", -9.4, 0.4, 1.5], ["eponge", 0.6, -0.4, 1.3], ["eponge", 6.6, 0.8, 1.0], ["corail_a", -1.5, 0.7, 0.9]]:
		_piece(q[0], MER + Vector3(q[1], 0.74, q[2]), float(q[1]) * 1.7, {}, false, q[3])
	_piece("epave", MER + Vector3(-1.0, 0.86, -0.7), 0.42, {}, false, 1.25)
	for x: float in [-10.0, -8.0, -4.6, 1.7, 2.6, 5.7, 9.9]:
		var a := _piece("algue", MER + Vector3(x, 0.72, -0.9 + 0.5 * sin(x * 3.0)), x, {}, false, 0.9 + 0.35 * absf(sin(x * 2.0)))
		_weeds.append(a)
	for v: Vector3 in VASQUES:
		_piece("vasque", v, 0.0, {"teinte_a": Color("#4a9ed8")})
		_glass(Vector2(4.05, 4.05), v + Vector3(0, 0.90, 0), true)
		walk.add_circle(ORIGIN.x + v.x, ORIGIN.z + v.z, 2.36)
		for q: Array in [[1.2, 0.9, 1.0], [-1.0, -1.1, 1.2], [1.35, -0.7, 0.8]]:
			_piece("nenuphar", v + Vector3(q[0], 0.905, q[1]), q[0] * 2.0, {}, false, q[2])
	_desk(Vector3(0, 0, -1.2), 0.0, "poisson")
	for k in 6:
		lights.put("mer%d" % k, ORIGIN + Vector3(-8.5 + 3.4 * k, 3.0, -3.0), Color("#8fd4ff"), 1.0, 6.5)


func _put_fish() -> void:
	var rng := RandomNumberGenerator.new()
	var sweet := [[], []]
	for id: String in Musee.members("poisson"):
		if not Musee.has(id):
			continue
		var it: Dictionary = Db.items[id]
		var bb := Modeles.item(id).get_aabb()
		var l: float = GEANTS.get(id, LONG[clampi(int(it.get("ombre", 2)), 1, 6)])
		var s := l / maxf(maxf(bb.size.x, bb.size.y), 0.05)
		rng.seed = hash(id)
		if it.eaux.any(func(e: String) -> bool: return e in EAU_DOUCE):
			var side := 0 if sweet[0].size() <= sweet[1].size() else 1
			sweet[side].append(id)
			var small := minf(1.0, 0.85 / l)
			_swimmer(id, bb, s * small, {"v": VASQUES[side], "r": 0.55 + 0.24 * (sweet[side].size() % 6), "w": rng.randf_range(0.16, 0.34) * (1.0 if sweet[side].size() % 2 == 0 else -1.0), "a": rng.randf() * TAU, "y": 0.24 if id in AU_SOL else rng.randf_range(0.42, 0.72), "l": l * small, "id": id})
			continue
		var low := id in AU_SOL
		var big: bool = GEANTS.has(id)
		for k in (6 if id in ["p_sardine", "p_maquereau"] else 1):          # ceux-là vivent en banc
			var ax := rng.randf_range(2.0, 4.6) if not big else 9.6 - l * 0.5
			var cx := rng.randf_range(-9.4 + l * 0.5 + ax, 9.4 - l * 0.5 - ax) if not big else 0.0
			if low:
				ax = 0.8
				cx = rng.randf_range(-8.6, 8.6)
			_swimmer(id, bb, s, {"m": true, "cx": cx, "ax": ax, "w": rng.randf_range(0.10, 0.20) * (0.30 if low else (0.45 if big else 1.0)), "a": rng.randf() * TAU + k * 0.16,
				"y": 0.86 if low else ({"p_requin_baleine": 3.55, "p_lune_geante": 2.35, "p_regalec_geant": 4.15}[id] if big else rng.randf_range(1.35, 3.9)) + (sin(k * 2.4) * 0.16 if k > 0 else 0.0),
				"z": rng.randf_range(0.3, 1.2) if l < 1.0 else (-1.0 if big else rng.randf_range(-0.7, 0.2)), "l": l, "id": id, "sol": low, "k": 1.0})


func _swimmer(id: String, bb: AABB, s: float, f: Dictionary) -> void:
	var n := Node3D.new()
	_hold.add_child(n)
	var mi := Modeles.show(id)
	mi.scale = Vector3.ONE * s
	mi.position = Vector3(-bb.get_center().x * s, (-bb.position.y if id in AU_SOL else -bb.get_center().y) * s, -bb.get_center().z * s)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	f["n"] = n
	fish.append(f)


# --- la serre aux insectes -----------------------------------------------------------------------------------------------------------------------

static func pot(k: int) -> Vector3:
	## Quarante pots, quatre rangs de dix ; l'arbre pousse au milieu.
	return Vector3(-10.8 + 2.4 * (k % 10), 0, -6.0 + 2.45 * (k / 10))


func _glass_house() -> void:
	dome({"zenith": Color("#6db4f4"), "horizon": Color("#dff4ff"), "lueur": Color(1.0, 0.95, 0.80, 0.7), "nuage_clair": Color("#ffffff"), "nuage_ombre": Color("#cfe2f6"),
		"soleil_dir": Vector3(-0.42, 0.5, -0.55).normalized(), "lune_dir": Vector3(0, -1, 0), "etoiles": 0.0, "couverture": 0.42})
	_piece("serre", Vector3.ZERO, 0.0, {}, true)
	var hedge := MultiMesh.new()
	hedge.transform_format = MultiMesh.TRANSFORM_3D
	hedge.mesh = Modeles.mesh("musee", "haie")
	hedge.instance_count = 26
	for k in 14:
		hedge.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.05), Vector3(-13.0 + 2.0 * k, 0, -8.7)))
	for k in 12:
		var s := -1.0 if k < 6 else 1.0
		hedge.set_instance_transform(14 + k, Transform3D(Basis(Vector3.UP, PI * 0.5 * -s), Vector3(s * 13.75, 0, -7.4 + 2.0 * (k % 6))))
	var green := MultiMeshInstance3D.new()
	green.multimesh = hedge
	green.material_override = neon()
	green.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(green)
	_piece("arbre_serre", Vector3(0, 0, -2.35))
	walk.add_circle(ORIGIN.x, ORIGIN.z - 2.35, 0.75)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("musee", "socle_fleur")
	var all := Musee.members("insecte")
	mm.instance_count = all.size()
	for k in all.size():
		var p := pot(k)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3), p))
		walk.add_circle(ORIGIN.x + p.x, ORIGIN.z + p.z, 0.46)
		var l := Label3D.new()
		l.font = Style.F_FORT
		l.font_size = 54
		l.pixel_size = 0.0036
		l.outline_size = 14
		l.outline_modulate = Color("#2f5a46")
		l.shaded = false
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = p + Vector3(0, 0.30, 0.52)
		add_child(l)
		_plates[all[k]] = l
		var i := Interactable.make("insecte_musee", ORIGIN + p + Vector3(0, 0.6, 0.2), 1.25, "Regarder", "insecte", {"id": all[k]}, 2)
		i.stand = _w(Vector2(p.x, p.z + 1.05))
		inter.add(i)
	var pots := MultiMeshInstance3D.new()
	pots.multimesh = mm
	pots.material_override = neon({"teinte_a": Color("#f4e6d2")})
	pots.custom_aabb = AABB(Vector3(-13, -0.1, -8), Vector3(26, 2, 14))
	add_child(pots)
	_desk(Vector3(-3.6, 0, 4.2), 0.25, "insecte")


func _put_bugs() -> void:
	var all := Musee.members("insecte")
	for k in all.size():
		var id: String = all[k]
		var p := pot(k)
		var l: Label3D = _plates[id]
		if not Musee.has(id):
			l.text = "?"
			l.modulate = Color("#e6dcff")
			var q := Label3D.new()
			q.text = "?"
			q.font = Style.F_TITRE
			q.font_size = 120
			q.pixel_size = 0.0045
			q.outline_size = 20
			q.outline_modulate = Color("#6d5fae")
			q.modulate = Color("#d9cdfb")
			q.shaded = false
			q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			q.position = p + Vector3(0, 1.0, 0)
			_hold.add_child(q)
			l.text = "À trouver"
			continue
		l.text = Db.items[id].nom
		l.modulate = Color("#ffffff")
		var bb := Modeles.item(id).get_aabb()
		var s := (1.05 if id in VOLE else 0.86) / maxf(maxf(bb.size.x, bb.size.z), 0.05)
		var n := Node3D.new()
		n.position = p
		_hold.add_child(n)
		var mi := Modeles.show(id)
		mi.scale = Vector3.ONE * s
		mi.position = Vector3(-bb.get_center().x * s, -bb.position.y * s, -bb.get_center().z * s)
		n.add_child(mi)
		bugs.append({"n": n, "m": mi, "s": s, "x": -bb.get_center().x * s, "vole": id in VOLE, "y": 1.08 if id in VOLE else 0.67, "a": float(k) * 1.7, "id": id})


# --- la vie --------------------------------------------------------------------------------------------------------------------------------------------

func refresh() -> void:
	## Tout ce que le musée possède en ce moment.
	if _hold:
		_hold.queue_free()
	_hold = Node3D.new()
	add_child(_hold)
	fish.clear()
	bugs.clear()
	if lieu == "musee_mer":
		_put_fish()
	else:
		_put_bugs()
	_live(0.0)


func _process(delta: float) -> void:
	_live(delta)


func _live(delta: float) -> void:
	_t += delta
	for k in _weeds.size():
		_weeds[k].rotation.z = sin(_t * 0.8 + k * 1.3) * 0.07
	for f: Dictionary in fish:
		var n: Node3D = f.n
		if f.has("m"):
			var u: float = f.a + _t * float(f.w) * TAU * 0.5
			var way := -1.0 if sin(u) > 0.0 else 1.0
			f.k = lerpf(f.k, way, 1.0 - exp(-delta * 2.6)) if delta > 0.0 else way
			n.position = MER + Vector3(float(f.cx) + cos(u) * float(f.ax), float(f.y) + (0.0 if f.sol else sin(_t * 0.7 + float(f.a)) * 0.07), f.z)
			n.rotation.y = (1.0 - float(f.k)) * 0.5 * PI + (0.0 if f.sol else sin(_t * 5.0 / maxf(0.6, float(f.l)) + float(f.a)) * 0.07)
		else:
			var u: float = f.a + _t * float(f.w)
			var v: Vector3 = f.v
			n.position = v + Vector3(cos(u) * float(f.r), f.y, -sin(u) * float(f.r))
			n.rotation.y = u + (PI * 0.5 if float(f.w) > 0.0 else -PI * 0.5) + sin(_t * 6.0 + float(f.a)) * 0.10
	for b: Dictionary in bugs:
		var n: Node3D = b.n
		n.rotation.y = sin(_t * 0.45 + float(b.a)) * 0.7
		if b.vole:
			n.position.y = float(b.y) + sin(_t * 1.7 + float(b.a)) * 0.07
			var flap := 0.62 + 0.38 * absf(sin(_t * 7.0 + float(b.a)))
			(b.m as MeshInstance3D).scale.x = float(b.s) * flap
			(b.m as MeshInstance3D).position.x = float(b.x) * flap
		else:
			n.position.y = float(b.y)


func tell_names(p: Vector2) -> void:
	## Écrit le nom des poissons les plus proches du visiteur ; dans la serre, celui des pots d'à côté.
	if lieu != "musee_mer":
		for id: String in _plates:
			var l: Label3D = _plates[id]
			l.visible = Vector2(l.position.x, l.position.z).distance_to(p) < 4.4
		return
	var l := []
	for f: Dictionary in fish:
		var q: Vector3 = (f.n as Node3D).position
		var d := absf(q.x - p.x) + maxf(0.0, p.y - 0.5) * 0.4 if f.has("m") else Vector2(q.x, q.z).distance_to(p)
		if d < (3.0 if f.has("m") else 3.3) and not l.any(func(o: Array) -> bool: return o[1].id == f.id):
			l.append([d + (0.0 if f.has("m") else 0.4), f])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in _names.size():
		_names[k].visible = k < l.size()
		if k < l.size():
			var f: Dictionary = l[k][1]
			_names[k].text = Db.items[f.id].nom
			_names[k].position = (f.n as Node3D).position + Vector3(0, 0.26 + float(f.l) * (0.24 if f.has("m") else 0.16), 0.3)
