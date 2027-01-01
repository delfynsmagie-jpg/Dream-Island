class_name LieuManoir
extends LieuDefi
## Le manoir des Ombres : le vestibule de Dame Chandelle, puis cinq salles l'une derrière l'autre. Chaque porte s'ouvre quand la salle
## est vide. Le mur du côté de la caméra reste bas, comme dans une maison de poupée : rien ne cache jamais le joueur.

## [nom, largeur, profondeur, décalage, panneaux à gauche de la porte du fond]
const SALLES := [
	["Le vestibule", 12.0, 10.0, 0.0, 2],
	["L'antichambre", 10.0, 10.0, 0.0, 1],
	["La galerie des portraits", 12.0, 10.0, -1.0, 3],
	["La cuisine froide", 12.0, 12.0, 1.0, 1],
	["Le petit salon", 10.0, 10.0, 0.0, 2],
	["La salle du Baron", 14.0, 14.0, 0.0, -1],
]
const DEVANT := 5.4                  ## bord du vestibule, côté caméra
const TEINTES := {"teinte_a": Color("#a83a5e"), "teinte_b": Color("#cfc6e6"), "teinte_c": Color("#e58a3c")}

var salles: Array = SALLES           ## le temple englouti est bâti sur le même modèle, avec ses propres salles (voir LieuTemple)
var fichier := "defis"               ## où sont ses murs, ses portes et ses meubles
var teintes := TEINTES
var lueur := Color("#d6a8ff")        ## celle de ses bougies
var sol := SallesWalk.new()
var portes := []                     ## [battant gauche, battant droit, ouverture 0 à 1, ouverte]
var coffre: Node3D
var tresor: Node3D
var _prize := 0                      ## l'obstacle du grand coffre, une fois qu'il est là
var fontaine: Node3D
var bue := false                     ## la fontaine a servi
var buses: Array = []                ## [endroit, flamme, décalage]
var here := 0                        ## la salle où l'on est

var _murs := []                      ## salle -> [mur du fond haut, muret de devant, tout le reste]
var _t := 0.0


func mood() -> Dictionary:
	return {"ciel": Color("#b3a4e6"), "sol": Color("#6b5596"), "bord": Color("#ffbf8a"), "soleil": Color("#d8ccff"), "force": 0.80, "fond": Color("#1c1438"), "dir": Vector3(-0.34, 0.84, 0.44)}


func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var z := DEVANT
	for s: Array in salles:
		out.append(Rect2(float(s[3]) - float(s[1]) * 0.5, z - float(s[2]), s[1], s[2]))
		z -= float(s[2])
	return out


func door_at(k: int) -> Vector2:
	## La porte au fond de la salle k.
	var r := rects()[k]
	return Vector2(r.position.x + float(salles[k][4]) * 2.0 + 2.0, r.position.y)


func _place() -> void:
	view = [6.3, 0.46]
	walk = sol
	sol.origin = Vector2(ORIGIN.x, ORIGIN.z)
	sol.salles = rects()
	rx = 6.0
	rz = 6.0
	haut = 5.0
	front = 6.0
	door = _w(Vector2(0, 4.0))
	for k in salles.size():
		_room(k)
	for k in salles.size() - 1:
		_door(k)
	_hall()
	_things()
	_outside()
	enter(0)


func _outside() -> void:
	## Ce que l'on devine autour des murs : le vieux jardin du manoir, ses lanternes et ses citrouilles.
	Alentours.round_field(self, "manoir", grounds(), -0.45)


func grounds() -> Vector4:
	## Le contour de toutes les salles, l'une derrière l'autre (voir Alentours.round_field).
	var all := rects()[0]
	for r in rects():
		all = all.merge(r)
	return Vector4(maxf(-all.position.x, all.end.x) + 0.5, -all.position.y + 0.5, all.end.y + 0.4, 1.0)


func _hall() -> void:
	## Le vestibule : qui nous accueille, et par où l'on ressort.
	counter(Vector3(-3.9, 0, 0.9), deg_to_rad(36), {"teinte_a": Color("#5a4590"), "teinte_b": Color("#cfc6e6"), "teinte_c": Color("#e58a3c")}, "chandelle")
	prizes(Vector3(4.2, 0, 0.7), deg_to_rad(-36), {"teinte_a": Color("#5a4590"), "teinte_b": Color("#cfc6e6"), "teinte_c": Color("#e58a3c")})
	way_out(Vector3(0, 0, 4.8))


func _room(k: int) -> void:
	var r := rects()[k]
	var back := Node3D.new()
	var low := Node3D.new()
	var rest := Node3D.new()
	for n: Node3D in [back, low, rest]:
		add_child(n)
	_murs.append([back, low, rest])
	# le sol
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh(fichier, "dalle")
	var nx := int(r.size.x / 2.0)
	var nz := int(r.size.y / 2.0)
	mm.instance_count = nx * nz
	for i in nx:
		for j in nz:
			mm.set_instance_transform(i * nz + j, Transform3D(Basis(Vector3.UP, PI * 0.5 * ((i + j) % 2)), Vector3(r.position.x + 1.0 + i * 2.0, 0, r.position.y + 1.0 + j * 2.0)))
	var f := MultiMeshInstance3D.new()
	f.multimesh = mm
	f.material_override = neon()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rest.add_child(f)
	# le mur du fond, avec sa porte
	var d := int(salles[k][4])
	var z := r.position.y
	var x := r.position.x
	var n := 0
	while x < r.end.x - 0.1:
		if n == d:
			_wall(back, "pan_porte", Vector3(x + 2.0, 0, z))
			x += 4.0
		else:
			_wall(back, ["pan_portrait", "pan", "pan_fenetre"][(n + k) % 3] if k != 2 else "pan_portrait", Vector3(x + 1.0, 0, z))
			x += 2.0
		n += 1
	# les côtés
	for j in nz:
		var zz := r.position.y + 1.0 + j * 2.0
		_wall(rest, ["pan", "pan_fenetre", "pan", "pan_portrait"][(j + k) % 4], Vector3(r.position.x, 0, zz), PI * 0.5)
		_wall(rest, ["pan_fenetre", "pan", "pan_portrait", "pan"][(j + k) % 4], Vector3(r.end.x, 0, zz), -PI * 0.5)
	# devant : un muret
	if k > 0:
		var e := door_at(k - 1).x
		_low(low, r.position.x, e - 1.1, r.end.y)
		_low(low, e + 1.1, r.end.x, r.end.y)


func _low(root: Node3D, a: float, b: float, z: float) -> void:
	if b - a < 0.05:
		return
	var m := _wall(root, "pan_bas", Vector3((a + b) * 0.5, 0, z))
	m.scale.x = (b - a) / 2.0


func _wall(root: Node3D, n: String, at: Vector3, yaw := 0.0, shade := false) -> MeshInstance3D:
	var m := show_mesh(fichier, n, at, yaw, teintes, shade)
	m.reparent(root, false)
	return m


func _door(k: int) -> void:
	var p := door_at(k)
	var l := show_mesh(fichier, "battant", Vector3(p.x - 0.98, 0, p.y))
	var r := show_mesh(fichier, "battant", Vector3(p.x + 0.98, 0, p.y), PI)
	portes.append([l, r, 0.0, false])
	sol.portes.append([p.x, p.y, false])


func _things() -> void:
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	var R := rects()
	var stuff := func(k: int, n: String, x: float, z: float, yaw: float, rad: float) -> Node3D:
		var c := R[k].get_center()
		var at := Vector3(c.x + x, 0, c.y + z)
		var m := _wall(_murs[k][2], n, at, deg_to_rad(yaw), true)
		if rad > 0.0:
			walk.add_circle(P.x + at.x, P.y + at.z, rad)
		return m
	for q: Array in [[1, -4.2, -4.2], [1, 4.2, -4.2], [2, -5.2, 4.0], [2, 5.2, -4.2], [3, -5.2, -5.2], [3, 5.2, 4.8], [4, -4.2, -4.2], [4, 4.2, 4.0], [5, -6.2, -6.0], [5, 6.2, -6.0], [5, -6.2, 5.6], [5, 6.2, 5.6]]:
		stuff.call(q[0], "bougies", q[1], q[2], 0.0, 0.26)
		var c := R[q[0]].get_center()
		lights.put("bougie%d_%.0f_%.0f" % [q[0], q[1], q[2]], ORIGIN + Vector3(c.x + q[1], 1.6, c.y + q[2]), lueur, 1.25, 5.5)
	for q: Array in [[1, -4.2, 1.0, 90], [1, 4.2, 1.0, -90], [2, -5.2, -3.6, 45], [4, 4.2, -4.0, -45], [5, -6.1, 0.0, 90], [5, 6.1, 0.0, -90]]:
		stuff.call(q[0], "armure", q[1], q[2], q[3], 0.42)
	for k in 3:
		lights.put("vestibule%d" % k, ORIGIN + Vector3([-4.0, 4.2, 0.0][k], 2.2, [0.4, 0.4, -3.6][k]), Color("#ffcf9a"), 1.2, 6.0)
	stuff.call(0, "bougies", -5.2, -4.2, 0.0, 0.26)
	stuff.call(0, "bougies", 5.2, -4.2, 0.0, 0.26)
	for z in 4:
		_wall(_murs[0][2], "tapis_long", Vector3(door_at(0).x, 0, 3.4 - z * 2.0))
	# le coffre de la galerie
	coffre = stuff.call(2, "coffre", 4.4, 0.6, -55.0, 0.55)
	_lid(coffre)
	# les flammes froides de la cuisine
	var c3 := R[3].get_center()
	for k in 5:
		var at := Vector3(c3.x + [-3.2, 0.2, 3.4, -1.6, 2.0][k], 0, c3.y + [-1.6, 0.4, -2.0, 2.8, 2.9][k])
		_wall(_murs[3][2], "buse", at)
		var fl := _wall(_murs[3][2], "feu_froid", at)
		buses.append([at, fl, k * 0.74])
	fontaine = stuff.call(4, "fontaine", 0.0, 0.0, 0.0, 0.70)
	lights.put("fontaine", ORIGIN + Vector3(R[4].get_center().x, 1.4, R[4].get_center().y), Color("#ff9ec0"), 1.4, 5.5)
	stuff.call(5, "trone", 0.0, -6.2, 0.0, 0.80)
	for z in 4:
		_wall(_murs[5][2], "tapis_long", Vector3(R[5].get_center().x, 0, R[5].end.y - 1.0 - z * 2.0))
	lights.put("trone", ORIGIN + Vector3(R[5].get_center().x, 2.6, R[5].position.y + 2.0), Color("#ffb469"), 1.6, 8.0)
	tresor = stuff.call(5, "coffre", 0.0, -3.4, 0.0, 0.0)
	tresor.scale = Vector3.ONE * 1.5
	_lid(tresor)
	tresor.visible = false


func _lid(box: Node3D) -> void:
	var l := show_mesh(fichier, "couvercle", Vector3(0, 0.46, -0.32))
	l.name = "Couvercle"
	l.reparent(box, false)
	box.set_meta("ouvert", false)


func open_box(box: Node3D) -> void:
	if box.get_meta("ouvert"):
		return
	box.set_meta("ouvert", true)
	var l: Node3D = box.get_node("Couvercle")
	var tw := create_tween()
	tw.tween_property(l, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_prize(who: Node3D) -> void:
	## Le grand coffre apparaît. On ne passe pas au travers : qui se tenait là recule d'un pas.
	tresor.visible = true
	if _prize == 0:
		_prize = sol.add_box(ORIGIN.x + tresor.position.x, ORIGIN.z + tresor.position.z + 0.05, 0.76, 0.56)
	var q := sol.push_out(Vector2(who.global_position.x, who.global_position.z), Player.RADIUS)
	who.global_position.x = q.x
	who.global_position.z = q.y


func reset() -> void:
	## Tout se referme : le manoir est prêt pour une nouvelle visite.
	for k in portes.size():
		shut(k)
		portes[k][2] = 0.0
	for b: Node3D in [coffre, tresor]:
		b.set_meta("ouvert", false)
		(b.get_node("Couvercle") as Node3D).rotation.x = 0.0
	tresor.visible = false
	if _prize != 0:
		sol.remove_shape(_prize)
		_prize = 0
	bue = false
	fontaine.material_override = neon(teintes)
	enter(0)


func open(k: int) -> void:
	if portes[k][3]:
		return
	portes[k][3] = true
	sol.portes[k][2] = true
	if k + 1 < _murs.size():
		(_murs[k + 1][2] as Node3D).visible = true
	Son.play("porte", -2.0, 0.8)


func shut(k: int) -> void:
	portes[k][3] = false
	sol.portes[k][2] = false


func enter(k: int) -> void:
	## On passe dans la salle k : le mur derrière nous s'abaisse, les salles trop loin ne se dessinent pas.
	here = k
	for n in _murs.size():
		(_murs[n][0] as Node3D).visible = n == k or n == k + 1 and n < portes.size() and portes[k][3]
		(_murs[n][1] as Node3D).visible = n == k
		(_murs[n][2] as Node3D).visible = absi(n - k) <= 1 and (n <= k or portes[k][3])
	for n in portes.size():
		(portes[n][0] as Node3D).visible = n == k or n == k + 1 and portes[k][3]
		(portes[n][1] as Node3D).visible = (portes[n][0] as Node3D).visible


static func flame(k: float, at: float) -> float:
	## Hauteur d'une flamme froide, de 0 à 1 : elle siffle un peu, puis jaillit.
	var u := fposmod(at + k, 3.6)
	if u < 1.9:
		return 0.0
	return 0.12 if u < 2.5 else clampf((3.6 - u) * 5.0, 0.0, 1.0) * clampf((u - 2.5) * 7.0, 0.12, 1.0)


func _process(delta: float) -> void:
	_t += delta
	for d: Array in portes:
		d[2] = move_toward(float(d[2]), 1.0 if d[3] else 0.0, delta * 2.2)
		var a := smoothstep(0.0, 1.0, float(d[2])) * deg_to_rad(98.0)
		(d[0] as Node3D).rotation.y = a
		(d[1] as Node3D).rotation.y = PI - a
	for b: Array in buses:
		var h := flame(b[2], _t)
		(b[1] as Node3D).scale = Vector3(0.6 + 0.4 * h, maxf(0.02, h) * (1.0 + 0.07 * sin(_t * 31.0)), 0.6 + 0.4 * h)
		(b[1] as Node3D).visible = h > 0.0
	fontaine.position.y = 0.0


func time() -> float:
	return _t
