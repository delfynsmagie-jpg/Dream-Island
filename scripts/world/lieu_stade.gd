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

var screen: Label3D
var small: Label3D
var goals: Array[Node3D] = []
var _t := 0.0


func mood() -> Dictionary:
	return {"ciel": Color("#dfeeff"), "sol": Color("#8fbf86"), "bord": Color("#fff0c8"), "soleil": Color("#fff2da"), "force": 1.02, "fond": Color("#9fd4f5"), "dir": Vector3(-0.36, 0.84, 0.40)}


func tints() -> Dictionary:
	return TEINTES


func file_of(_part: String) -> String:
	## D'où vient cette pièce du terrain. La patinoire en remplace quelques-unes.
	return "lieu_stade"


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
		show_mesh(file_of(n), n, C + (Vector3(0, 0.012, 0) if n == "lignes" else Vector3.ZERO), 0.0, tints(), n in ["bords", "gradins"])
	for s: int in [-1, 1]:
		var g := show_mesh(file_of("but"), "but", C + Vector3(FX * s, 0, 0), 0.0 if s > 0 else PI, tints())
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
	## Ce qu'il y a autour de la pelouse : une piste rouge, une place pavée, des buvettes, des drapeaux, puis un parc (voir Alentours).
	Alentours.round_field(self, land(), Vector4(FX + 0.8, FZ + 0.75 - C.z, FZ + 0.75 + C.z, 1.0), -0.035)


func land() -> String:
	return "stade"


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
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seats := []
	for row in 3:
		for k in 24:
			if rng.randf() <= 0.80:
				seats.append([-FX - 1.45 + k * 1.02, 0.76 + 0.50 * row, -FZ - 1.67 - 1.05 * row, 0.0])
	crowd(seats, C, 11)


func at_field(p: Vector2) -> Vector2:
	## Du terrain vers le monde.
	return p + Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)


func of_field(p: Vector2) -> Vector2:
	return p - Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)


func _process(delta: float) -> void:
	_t += delta
	cheer(delta)
