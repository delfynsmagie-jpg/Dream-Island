class_name LieuArene
extends LieuDefi
## L'arène Boum : un grand rond de toile entre des cordes, des gradins pleins, un comptoir et une étagère de prix.

const C := Vector3(0, 0, -1.6)       ## le milieu du rond
const R := 5.35                      ## jusqu'où l'on combat
const TEINTES := {"teinte_a": Color("#e0574e"), "teinte_b": Color("#f8ead2"), "teinte_c": Color("#4f8fe0")}

var joy := 0.15                      ## le public : 0 assis, 1 en folie
var fans := []

var _t := 0.0
var _gong: MeshInstance3D
var _ding := 0.0


func mood() -> Dictionary:
	return {"ciel": Color("#f4e3d4"), "sol": Color("#c79f86"), "bord": Color("#ffe0b0"), "soleil": Color("#fff0d6"), "force": 0.90, "fond": Color("#5a4590"), "dir": Vector3(-0.30, 0.86, 0.42)}


func _place() -> void:
	view = [7.0, 0.46]
	rx = 10.0
	rz = 10.0
	haut = 6.0
	front = 7.0
	walk.origin = Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)
	walk.rx = 10.0
	walk.rz = 10.0
	walk.front = 8.5
	door = _w(Vector2(0, 5.0))
	for n in ["ring_sol", "cordes", "gradins", "mur_arene"]:
		show_mesh("defis", n, C, 0.0, TEINTES, n != "ring_sol")
	var P := walk.origin
	for k in 60:                         # les cordes, ouvertes devant
		var a := TAU * k / 60.0
		if absf(wrapf(a, -PI, PI)) > deg_to_rad(33.0):
			walk.add_circle(P.x + sin(a) * 6.24, P.y + cos(a) * 6.24, 0.24)
	for k in 27:                         # les gradins
		var a := deg_to_rad(97.0 + k * 6.35)
		walk.add_circle(P.x + sin(a) * 8.8, P.y + cos(a) * 8.8, 1.42)
	counter(Vector3(-5.5, 0, 4.2), deg_to_rad(42), {"teinte_a": Color("#e0574e"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#4f8fe0")}, "edredon")
	prizes(Vector3(5.7, 0, 4.0), deg_to_rad(-44), {"teinte_a": Color("#4f8fe0"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#ffd166")})
	way_out(Vector3(0, 0, 6.1))
	_gong = show_mesh("defis", "gong", C + Vector3(0, 0, -6.86), 0.0)
	walk.add_box(P.x, P.y - 6.86, 0.82, 0.20)
	_crowd()
	for k in 4:
		lights.put("spot%d" % k, ORIGIN + C + Vector3([-4.0, 4.0, -2.4, 2.4][k], 3.9, [-3.0, -3.0, 2.0, 2.0][k]), Color("#ffe6b8"), 1.0, 7.5)


func _crowd() -> void:
	const COLS := [["#f6c99a", "#ff8fb1"], ["#fff3e4", "#6fc7f0"], ["#b9a6e8", "#ffd166"], ["#f2a7b8", "#7fd9b4"], ["#c9d6ee", "#ff9e7a"], ["#d9b38c", "#8f7ee6"]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var all := {}
	for row in 2:
		var n: int = [19, 23][row]
		for k in n:
			if rng.randf() > 0.90:
				continue
			var a := deg_to_rad(102.0 + 156.0 * (k + 0.5) / n + rng.randf_range(-0.8, 0.8))
			var r: float = [7.95, 9.25][row]
			all.get_or_add([rng.randi() % 3, rng.randi() % 6], []).append([Vector3(sin(a) * r, [0.50, 1.00][row], cos(a) * r), a + PI, rng.randf()])
	for key: Array in all:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("piste", "fan_" + ["ours", "lapin", "chat"][key[0]])
		mm.instance_count = all[key].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = neon({"teinte_a": Color(COLS[key[1]][0]), "teinte_b": Color(COLS[key[1]][1]), "lueur_jour": 0.0})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-11, 0, -11), Vector3(22, 4, 22))
		mi.position = C
		add_child(mi)
		for k in all[key].size():
			fans.append([mm, k] + all[key][k])


func ding() -> void:
	_ding = 1.6
	Son.play("gong", -4.0)


func _process(delta: float) -> void:
	_t += delta
	_ding = maxf(0.0, _ding - delta)
	_gong.rotation.x = sin(_t * 21.0) * 0.05 * _ding
	for f: Array in fans:
		var ph: float = f[4]
		var hop := absf(sin(_t * (3.2 + ph * 2.2) + ph * 20.0)) * joy * 0.40
		(f[0] as MultiMesh).set_instance_transform(f[1], Transform3D(Basis.from_euler(Vector3(0, f[3] + sin(_t * 1.3 + ph * 9.0) * 0.16, sin(_t * 2.4 + ph * 12.0) * 0.10 * joy)), (f[2] as Vector3) + Vector3(0, hop, 0)))
	joy = move_toward(joy, 0.15, delta * 0.22)
