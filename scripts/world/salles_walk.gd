class_name SallesWalk
extends RoomWalk
## Une suite de salles rectangulaires reliées par des portes. Une porte fermée arrête ; ouverte, on passe.

const LARGE := 0.86                  ## demi-largeur du passage

var salles: Array[Rect2] = []        ## mesurées depuis l'origine
var portes: Array = []               ## [x, z, ouverte]


func _init() -> void:
	rx = 1e6
	rz = 1e6
	front = 1e6


func _fits(p: Vector2, r: float) -> bool:
	for s in salles:
		if s.grow(-r).has_point(p):
			return true
	for d: Array in portes:
		if d[2] and absf(p.x - float(d[0])) <= LARGE - r * 0.5 and absf(p.y - float(d[1])) <= 0.75:
			return true
	return false


func ground_ok(x: float, z: float) -> bool:
	return _fits(Vector2(x, z) - origin, 0.05)


func push_out(p: Vector2, r: float) -> Vector2:
	p = super(p, r)
	var q := p - origin
	if _fits(q, r):
		return p
	var best := q
	var bd := 1e9
	for s in salles:
		var g := s.grow(-r - 0.002)
		var c := Vector2(clampf(q.x, g.position.x, g.end.x), clampf(q.y, g.position.y, g.end.y))
		if c.distance_to(q) < bd:
			bd = c.distance_to(q)
			best = c
	for d: Array in portes:
		if d[2]:
			var w := LARGE - r * 0.5 - 0.002
			var c := Vector2(clampf(q.x, float(d[0]) - w, float(d[0]) + w), clampf(q.y, float(d[1]) - 0.75, float(d[1]) + 0.75))
			if c.distance_to(q) < bd:
				bd = c.distance_to(q)
				best = c
	return origin + best


func room_of(p: Vector2) -> int:
	## Numéro de la salle où tombe ce point (mesuré depuis l'origine), -1 : aucune.
	for k in salles.size():
		if salles[k].has_point(p):
			return k
	return -1


func build_grid() -> void:
	pass


func find_path(_a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([b])


func free_spot(p: Vector2) -> Vector2:
	return push_out(p, 0.25)


func nearest_free(p: Vector2) -> Vector2i:
	return Vector2i(((push_out(p, 0.25) - origin) / STEP).round())      # pas de quadrillage ici : la case où tombe l'endroit libre
