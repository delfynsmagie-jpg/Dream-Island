class_name PisteEtincelle
extends LieuSpecial
## La piste de rollers et sa place : inscriptions, boutique, podium, gradins, coucher de soleil. Le tracé vient de data/piste.json,
## fabriqué en même temps que les images (tools/art/aventures_piste.py) : on roule exactement là où l'on voit la piste.

static var plan_ := {}

const ACCUEIL := Vector3(-5.0, 0, -11.3)
const BOUTIQUE := Vector3(5.0, 0, -11.4)
const PODIUM := Vector3(0, 0, -13.2)

var fans: Array = []                 ## [lot, numéro, position, orientation, phase]
var joy := 0.25                      ## entrain du public
var lamps: Array[MeshInstance3D] = []     ## les cinq feux du départ
var pads: Array[ShaderMaterial] = []
var stars: Array[Node3D] = []
var cones: Array[Node3D] = []
var balloons: Array[Node3D] = []

var _t := 0.0
var _sky: MeshInstance3D


static func data() -> Dictionary:
	if plan_.is_empty():
		plan_ = Db.read_json("res://data/piste.json")
	return plan_


func mood() -> Dictionary:
	return {"ciel": Color("#d9b8e8"), "sol": Color("#a88cc0"), "bord": Color("#ffc9a0"), "soleil": Color("#ffd2a6"), "force": 0.86, "fond": Color("#f7a8a0"),
		"dir": Vector3(-0.46, 0.62, -0.42), "brume": [46.0, 128.0, Color("#eda5bd"), 0.80]}


func furniture() -> Array:
	return [["fontaine", 6.9, -3.6, 0, 2], ["banc", -6.7, -4.4, 90, 1], ["banc", -3.2, 1.0, 180, 1], ["banc", 3.2, 1.0, 180, 1],
		["reverbere", -8.2, -8.4, 0, 1], ["reverbere", 8.2, -8.4, 0, 1], ["reverbere", -5.6, 1.4, 0, 1], ["reverbere", 5.6, 1.4, 0, 1]]


func _place() -> void:
	var d := data()
	outdoors = true
	rx = 9.2
	rz = 9.2
	haut = 6.0
	front = float(d.place[1]) + 9.2
	walk.origin = Vector2(ORIGIN.x + float(d.place[0]), ORIGIN.z + float(d.place[1]))
	walk.rx = 9.0
	walk.rz = 9.0
	walk.front = 9.0
	door = _w(Vector2(0.0, -1.6))
	for n in ["sol", "bordures", "place", "decor_on", "decor_en", "decor_os", "decor_es"]:
		show_mesh("piste", n, Vector3.ZERO, 0.0, {}, n.begins_with("decor"))
	var far := show_mesh("piste", "horizon", Vector3.ZERO, 0.0, {}, false)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.disable_fog = true
	far.material_override = fm
	var track := show_mesh("piste", "piste", Vector3.ZERO, 0.0, {}, false)
	var tm := ShaderMaterial.new()
	tm.shader = preload("res://shaders/piste.gdshader")
	tm.set_shader_parameter("longueur", float(d.long))
	track.material_override = tm
	_sky = dome({"zenith": Color("#5b5bc0"), "horizon": Color("#ffb39a"), "lueur": Color(1.0, 0.72, 0.42, 1.0), "nuage_clair": Color("#ffd9cf"), "nuage_ombre": Color("#c58fc4"),
		"soleil_dir": Vector3(-0.30, 0.10, -0.95).normalized(), "lune_dir": Vector3(0.4, 0.55, 0.6).normalized(), "etoiles": 0.35, "couverture": 0.62})
	_gantry()
	_course_things()
	var orange := {"teinte_a": Color("#ff8d78"), "teinte_b": Color("#6cc9ad"), "teinte_c": Color("#ffd166")}
	show_mesh("piste", "accueil", ACCUEIL, 0.42, orange)
	show_mesh("piste", "echoppe", BOUTIQUE, -0.42, {"teinte_a": Color("#7fb9f0"), "teinte_b": Color("#f3e2ff"), "teinte_c": Color("#ffd166")})
	show_mesh("piste", "podium", PODIUM)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	walk.add_box(P.x + ACCUEIL.x, P.y + ACCUEIL.z, 1.42, 0.46, 0.42)
	walk.add_box(P.x + BOUTIQUE.x, P.y + BOUTIQUE.z, 1.70, 0.95, -0.42)
	walk.add_box(P.x + PODIUM.x, P.y + PODIUM.z, 1.46, 0.50)
	# le portail du retour, sur le côté
	var gate := MeshInstance3D.new()
	gate.mesh = Modeles.mesh("meubles_aventures", "portail_rollers")
	gate.material_override = neon({"teinte_a": Color("#ff8d78"), "teinte_b": Color("#6cc9ad"), "teinte_c": Color("#ffd166")})
	gate.position = Vector3(-8.0, 0, -1.6)
	gate.rotation.y = deg_to_rad(64)
	add_child(gate)
	gate.add_child(veil())
	walk.add_box(P.x - 8.0, P.y - 1.6, 1.72, 0.30, deg_to_rad(64))
	var i := Interactable.make("sortie", ORIGIN + Vector3(-7.4, 0.8, -1.9), 1.7, "Rentrer sur l'île", "porte", {"vers": ""}, 1)
	i.stand = P + Vector2(-6.9, -2.1)
	inter.add(i)
	_crowd()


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
	var a := at(0.0, 0.0)
	var yaw := heading(0.0)
	var g := show_mesh("piste", "depart", a, yaw)
	for k in 5:
		var l := MeshInstance3D.new()
		l.mesh = Modeles.mesh("piste", "feu")
		l.material_override = neon({"teinte_a": Color("#4a3f7a"), "lueur_force": 0.15})
		l.position = Vector3((k - 2) * 0.42, 4.50, -0.20)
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
	var d := data()
	for e: Array in d.elans:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/elan.gdshader")
		var mi := MeshInstance3D.new()
		mi.mesh = strip(float(e[0]) - 1.6, float(e[0]) + 1.6, float(e[1]) - 0.95, float(e[1]) + 0.95)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		pads.append(m)
	for r: Array in d.rampes:
		show_mesh("piste", "rampe", at(float(r[0]), float(r[1])), heading(float(r[0])))
	for p: Array in d.plots:
		cones.append(show_mesh("piste", "cone", at(float(p[0]), float(p[1])), float(p[1])))
	for s: Array in d.etoiles:
		var n := show_mesh("piste", "etoile_bonus", at(float(s[0]), float(s[1])) + Vector3(0, 0.62, 0), heading(float(s[0])), {}, false)
		stars.append(n)


func _crowd() -> void:
	## Le public : six petits lots, chacun sa couleur, qui sautent chacun à son rythme.
	const COLS := [["#f6c99a", "#ff8fb1"], ["#fff3e4", "#6fc7f0"], ["#b9a6e8", "#ffd166"], ["#f2a7b8", "#7fd9b4"], ["#c9d6ee", "#ff9e7a"], ["#d9b38c", "#8f7ee6"]]
	var all := {}
	for f: Array in data().fans:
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
		mi.custom_aabb = AABB(Vector3(-16, 0, -34), Vector3(32, 7, 12))
		add_child(mi)
		for k in all[key].size():
			var f: Array = all[key][k]
			fans.append([mm, k, Vector3(f[0], f[1], f[2]), randf_range(-0.25, 0.25), float(f[5])])
	_cheer()
	for k in 5:
		var b := show_mesh("piste", "montgolfiere", Vector3([-34.0, 38.0, -58.0, 14.0, 60.0][k], [17.0, 21.0, 27.0, 26.0, 15.0][k], [-50.0, -46.0, -14.0, -72.0, -20.0][k]), k * 1.1, {"teinte_a": Color(["#ff7fa8", "#6fe3f0", "#ffc45e", "#b69cf5", "#7fd9b4"][k]), "teinte_b": Color("#8a5e6e")}, false)
		b.scale = Vector3.ONE * [1.3, 1.1, 1.7, 1.5, 1.2][k]
		b.set_meta("y", b.position.y)
		balloons.append(b)


func _cheer() -> void:
	for f: Array in fans:
		var ph: float = f[4]
		var hop := absf(sin(_t * (3.2 + ph * 2.2) + ph * 20.0)) * joy * 0.42
		var sq := 1.0 - 0.10 * joy * (1.0 - minf(hop * 6.0, 1.0))
		(f[0] as MultiMesh).set_instance_transform(f[1], Transform3D(Basis.from_euler(Vector3(0, f[3] + sin(_t * 1.3 + ph * 9.0) * 0.18, sin(_t * 2.4 + ph * 12.0) * 0.10 * joy)).scaled(Vector3(2.0 - sq, sq, 2.0 - sq)), f[2] + Vector3(0, hop, 0)))


func _people() -> void:
	var a := host("pirouette", ACCUEIL + Vector3(-0.32, 0.26, -0.72), 0.42)
	a.play_loop("idle", 0.0)
	host("rustine", BOUTIQUE + Vector3(0.10, 0.30, -0.44), -0.42)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	var i := Interactable.make("hote", ORIGIN + ACCUEIL + Vector3(0.40, 0.6, 0.85), 1.75, "Parler à Pirouette", "parler", {"who": "pirouette"}, 3)
	i.stand = P + Vector2(ACCUEIL.x + 0.52, ACCUEIL.z + 1.20)
	inter.add(i)
	var j := Interactable.make("hote", ORIGIN + BOUTIQUE + Vector3(-0.50, 0.6, 1.10), 1.75, "Parler à Rustine", "parler", {"who": "rustine"}, 3)
	j.stand = P + Vector2(BOUTIQUE.x - 0.60, BOUTIQUE.z + 1.45)
	inter.add(j)


func _process(delta: float) -> void:
	_t += delta
	_cheer()
	for k in balloons.size():
		balloons[k].position.y = float(balloons[k].get_meta("y")) + sin(_t * 0.35 + k * 1.9) * 0.7
		balloons[k].rotation.y += delta * 0.04
	for k in stars.size():
		stars[k].rotation.y += delta * 2.4


# --- le tracé ------------------------------------------------------------------------------------------------------------------

static func length() -> float:
	return float(data().long)


static func at(s: float, u: float, lift := 0.0) -> Vector3:
	## Un endroit de la piste : s mètres depuis le départ, u mètres vers la droite du milieu.
	var d := data()
	var c: Array = d.centre
	var n := c.size()
	var k := fposmod(s, float(d.long)) / float(d.pas)
	var i := int(k) % n
	var f := k - floorf(k)
	var a: Array = c[i]
	var b: Array = c[(i + 1) % n]
	var t := _dir(i).lerp(_dir((i + 1) % n), f)
	return Vector3(lerpf(a[0], b[0], f) - t.y * u, lerpf(a[1], b[1], f) + lift, lerpf(a[2], b[2], f) + t.x * u)


static func _dir(i: int) -> Vector2:
	var c: Array = data().centre
	var n := c.size()
	var a: Array = c[posmod(i - 1, n)]
	var b: Array = c[(i + 1) % n]
	return Vector2(float(b[0]) - float(a[0]), float(b[2]) - float(a[2])).normalized()


static func heading(s: float) -> float:
	## Orientation d'un modèle qui regarde vers l'avant de la course.
	var d := data()
	var k := fposmod(s, float(d.long)) / float(d.pas)
	var i := int(k)
	var t := _dir(i).lerp(_dir(i + 1), k - i)
	return atan2(t.x, t.y)


static func bend(s: float) -> float:
	## Courbure : combien le cap tourne par mètre (positif quand la piste tourne vers u négatif).
	return angle_difference(heading(s - 1.5), heading(s + 1.5)) / 3.0


func strip(s0: float, s1: float, u0: float, u1: float, lift := 0.035) -> ArrayMesh:
	## Une bande collée à la piste.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 8
	for k in N + 1:
		var s := lerpf(s0, s1, float(k) / N)
		for j in 3:
			st.set_uv(Vector2(j * 0.5, float(k) / N))
			st.set_normal(Vector3.UP)
			st.add_vertex(at(s, lerpf(u0, u1, j * 0.5), lift))
	for k in N:
		for j in 2:
			var a := k * 3 + j
			for v: int in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				st.add_index(v)
	return st.commit()
