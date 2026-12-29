class_name SolMousse
extends RoomWalk
## Le sol du Grand Parcours. À l'accueil, un plancher ordinaire. Pendant la course, des blocs dont certains bougent : on peut marcher
## dans le vide (et tomber dans la mousse), mais un bloc trop haut arrête comme un mur.

const MARCHE := 0.32                 ## on monte cela sans sauter

var hall := Rect2(-6.1, -3.9, 12.2, 10.2)
var blocs: Array[Dictionary] = []    ## voir LieuParcours.plan ; « d » : son décalage en ce moment, « on » : il est là
var course := false
var y := 0.0                         ## hauteur des pieds pendant la course


func _init() -> void:
	rx = 1e6
	rz = 1e6
	front = 1e6


func surface(_x: float, _z: float) -> String:
	return "herbe"                       # un bruit de pas tout doux


func ground_ok(x: float, z: float) -> bool:
	return course or hall.has_point(Vector2(x, z) - origin)


func push_out(p: Vector2, r: float) -> Vector2:
	p = super(p, r)
	if course:
		return p
	var l := p - origin
	return origin + Vector2(clampf(l.x, hall.position.x + 0.02, hall.end.x - 0.02), clampf(l.y, hall.position.y + 0.02, hall.end.y - 0.02))


func build_grid() -> void:
	pass


func find_path(_a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([b])


func free_spot(p: Vector2) -> Vector2:
	return push_out(p, 0.25)


func slide(from: Vector2, motion: Vector2, r: float) -> Vector2:
	if not course:
		return super(from, motion, r)
	var p := from
	for m: Vector2 in [Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if not wall(p + m - origin, r):
			p += m
	return p


static func gap(p: Vector2, b: Dictionary) -> float:
	## Distance entre un point et le bord d'un bloc ; 0 si l'on est au-dessus.
	var q := p - Vector2(b.p.x + b.d.x, b.p.z + b.d.z)
	if b.get("rond", false):
		return maxf(0.0, q.length() - float(b.h.x))
	return Vector2(maxf(0.0, absf(q.x) - float(b.h.x)), maxf(0.0, absf(q.y) - float(b.h.z))).length()


func wall(p: Vector2, r: float) -> bool:
	for b in blocs:
		var top: float = b.p.y + b.d.y
		if b.on and top > y + MARCHE and top - float(b.h.y) * 2.0 < y + 1.1 and gap(p, b) < r:
			return true
	return false


func under(p: Vector2, high: float, r := 0.15) -> int:
	## Le bloc le plus haut sous les pieds, sans dépasser « high ». -1 : le vide.
	var best := -1
	var by := -1e9
	for k in blocs.size():
		var b := blocs[k]
		var top: float = b.p.y + b.d.y
		if b.on and top <= high and top > by and gap(p, b) <= r:
			by = top
			best = k
	return best


func top(k: int) -> float:
	return blocs[k].p.y + blocs[k].d.y
