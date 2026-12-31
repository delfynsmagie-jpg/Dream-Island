class_name LieuStade
extends LieuDefi
## Le Stade de Belle-Étoile : une pelouse entourée de boudins de mousse, des gradins pleins, un écran, et un ballon plus grand que nous.
## Le dimanche, c'est le Colosse qui l'occupe. Sur l'île, le même terrain devient le Pré des champions (voir LieuPre).

const C := Vector3(0, 0, -4.6)       ## le milieu du terrain
const FX := 10.5                     ## demi-longueur : les buts sont aux deux bouts
const FZ := 6.2
const BUT := 1.9                     ## demi-largeur d'un but
const HAUT := 1.95
const TEINTES := {"teinte_a": Color("#f0705e"), "teinte_b": Color("#4f8fe0"), "teinte_c": Color("#ffd166")}

var joy := 0.12                      ## le public : 0 assis, 1 en folie
var fans := []
var screen: Label3D
var small: Label3D
var goals: Array[Node3D] = []
var _t := 0.0


func mood() -> Dictionary:
	return {"ciel": Color("#dfeeff"), "sol": Color("#8fbf86"), "bord": Color("#fff0c8"), "soleil": Color("#fff2da"), "force": 1.02, "fond": Color("#9fd4f5"), "dir": Vector3(-0.36, 0.84, 0.40)}


func tints() -> Dictionary:
	return TEINTES


func _place() -> void:
	outdoors = false
	view = [8.6, 0.44]
	rx = 19.0
	rz = 17.0
	haut = 9.0
	front = 8.6
	walk.origin = Vector2(ORIGIN.x, ORIGIN.z)
	walk.rx = rx
	walk.rz = rz
	walk.front = front
	door = _w(Vector2(0, 6.4))
	_ground()
	for n: String in ["pelouse", "lignes", "bords", "gradins"]:
		show_mesh("lieu_stade", n, C + (Vector3(0, 0.012, 0) if n == "lignes" else Vector3.ZERO), 0.0, tints(), n in ["bords", "gradins"])
	for s: int in [-1, 1]:
		var g := show_mesh("lieu_stade", "but", C + Vector3(FX * s, 0, 0), 0.0 if s > 0 else PI, tints())
		goals.append(g)
	for p: Vector3 in [Vector3(-13.6, 0, -11.2), Vector3(13.6, 0, -11.2), Vector3(-13.9, 0, 4.4), Vector3(13.9, 0, 4.4)]:
		show_mesh("lieu_stade", "mat", p, atan2(-p.x, C.z - p.z), tints())
		walk.add_circle(ORIGIN.x + p.x, ORIGIN.z + p.z, 0.4)
	show_mesh("lieu_stade", "ecran", C + Vector3(0, 5.3, -FZ - 5.0), 0.0, tints())
	screen = board(C + Vector3(0, 6.85, -FZ - 4.80), 0.0, "0 – 0", 0.017)
	small = board(C + Vector3(0, 5.95, -FZ - 4.80), 0.0, "", 0.0062)
	for k in 6:
		show_mesh("lieu_stade", "fanions", C + Vector3(-10.0 + 4.0 * k, 3.72, -FZ - 1.15), 0.0, tints(), false)
	_fence()
	_welcome()
	_crowd()


func _ground() -> void:
	## Ce qu'il y a autour de la pelouse : un sol clair, qui va jusqu'au bord de l'image.
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 56)
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = ground_color()
	sm.roughness = 1.0
	m.material_override = sm
	m.position = Vector3(0, -0.035, -4)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func ground_color() -> Color:
	return Color("#e9d9c4")


func _fence() -> void:
	var o := Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)
	for s: int in [-1, 1]:
		walk.add_box(o.x, o.y + s * (FZ + 0.30), FX + 0.6, 0.20)
		walk.add_box(o.x + s * (FX + 0.36), o.y, 0.22, FZ + 0.5)
	walk.add_box(o.x, o.y - FZ - 3.0, FX + 4.0, 2.2)


func _welcome() -> void:
	counter(Vector3(-6.4, 0, 5.4), deg_to_rad(34), {"teinte_a": Color("#4f8fe0"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#ffd166")}, "crampon")
	prizes(Vector3(6.6, 0, 5.2), deg_to_rad(-36), {"teinte_a": Color("#f0705e"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#4f8fe0")})
	way_out(Vector3(0, 0, 7.6))


func _crowd() -> void:
	const COLS := [["#f6c99a", "#ff8fb1"], ["#fff3e4", "#6fc7f0"], ["#b9a6e8", "#ffd166"], ["#f2a7b8", "#7fd9b4"], ["#c9d6ee", "#ff9e7a"], ["#d9b38c", "#8f7ee6"]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var all := {}
	for row in 3:
		for k in 24:
			if rng.randf() > 0.80:
				continue
			all.get_or_add([rng.randi() % 3, rng.randi() % 6], []).append([Vector3(-FX - 1.45 + k * 1.02, 0.76 + 0.50 * row, -FZ - 1.67 - 1.05 * row), 0.0, rng.randf()])
	for key: Array in all:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("piste", "fan_" + ["ours", "lapin", "chat"][key[0]])
		mm.instance_count = all[key].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = neon({"teinte_a": Color(COLS[key[1]][0]), "teinte_b": Color(COLS[key[1]][1]), "lueur_jour": 0.0})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-13, 0, -11), Vector3(26, 4, 6))
		mi.position = C
		add_child(mi)
		for k in all[key].size():
			fans.append([mm, k] + all[key][k])


func at_field(p: Vector2) -> Vector2:
	## Du terrain vers le monde.
	return p + Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)


func of_field(p: Vector2) -> Vector2:
	return p - Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)


func _process(delta: float) -> void:
	_t += delta
	for f: Array in fans:
		var ph: float = f[4]
		var up := absf(sin(_t * (3.2 + ph * 2.2) + ph * 20.0)) * joy * 0.36
		(f[0] as MultiMesh).set_instance_transform(f[1], Transform3D(Basis.from_euler(Vector3(0, f[3] + sin(_t * 1.3 + ph * 9.0) * 0.16, sin(_t * 2.4 + ph * 12.0) * 0.10 * joy)), (f[2] as Vector3) + Vector3(0, up, 0)))
	joy = move_toward(joy, 0.12, delta * 0.20)
