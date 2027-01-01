class_name RoomWalk
extends WalkMap
## Déplacements dans une pièce : sol plat, contour arrondi, mobilier en obstacles.

const STEP := 0.22

var origin := Vector2.ZERO
var rx := 2.45
var rz := 2.22
var front := 1.78
var square := false                  ## une grande salle à angles droits : on va jusque dans les coins

var _grid := AStarGrid2D.new()
var _n := 0


func height(_x: float, _z: float) -> float:
	return 0.0


func surface(_x: float, _z: float) -> String:
	return "bois"


func ground_ok(x: float, z: float) -> bool:
	var p := Vector2(x, z) - origin
	if square:
		return p.y <= front and absf(p.x) <= rx and p.y >= -rz
	return p.y <= front and Vector2(p.x / rx, p.y / rz).length() <= 1.0


func push_out(p: Vector2, r: float) -> Vector2:
	p = super(p, r)
	# contour de la pièce : on ramène vers l'intérieur
	var l := p - origin
	if square:
		return origin + Vector2(clampf(l.x, -rx + 0.02, rx - 0.02), clampf(l.y, -rz + 0.02, front))
	var e := Vector2(l.x / rx, l.y / rz)
	if e.length() > 1.0:
		e = e.normalized() * 0.999
		l = Vector2(e.x * rx, e.y * rz)
	l.y = minf(l.y, front)
	return origin + l


func build_grid() -> void:
	_n = ceili(maxf(rx, maxf(rz, front) if square else rz) / STEP) + 1
	_grid.region = Rect2i(-_n, -_n, _n * 2 + 1, _n * 2 + 1)
	_grid.cell_size = Vector2(STEP, STEP)
	_grid.offset = origin
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in range(-_n, _n + 1):
		for j in range(-_n, _n + 1):
			var p := origin + Vector2(i, j) * STEP
			_grid.set_point_solid(Vector2i(i, j), not ground_ok(p.x, p.y) or touches(p, 0.20))


func nearest_free(p: Vector2) -> Vector2i:
	var best := Vector2i(9999, 9999)
	var bd := 1e9
	for i in range(-_n, _n + 1):
		for j in range(-_n, _n + 1):
			var c := Vector2i(i, j)
			if not _grid.is_point_solid(c):
				var d := (origin + Vector2(c) * STEP).distance_squared_to(p)
				if d < bd:
					bd = d
					best = c
	return best


func free_spot(p: Vector2) -> Vector2:
	## L'endroit libre le plus proche, dans le monde.
	var c := nearest_free(p)
	return p if c.x > 9000 else origin + Vector2(c) * STEP


func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return PackedVector2Array()
	var pts := _grid.get_point_path(s, e, true)
	var out := PackedVector2Array()
	var cur := a
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not _clear(cur, pts[j]):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


func connected(a: Vector2, b: Vector2) -> bool:
	## Une salle a son propre quadrillage : sans cela, on croyait toujours qu'aucun chemin n'existait.
	var s := nearest_free(a)
	var e := nearest_free(b)
	return s.x <= 9000 and e.x <= 9000 and not _grid.get_id_path(s, e).is_empty()


func path_length(a: Vector2, b: Vector2) -> float:
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return -1.0
	var pts := _grid.get_point_path(s, e)
	if pts.is_empty():
		return -1.0
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.12)
	for k in range(1, n + 1):
		if blocked(a.lerp(b, float(k) / n), 0.20):
			return false
	return true


func avoid(_p: Vector2, _dir: Vector2) -> void:
	pass
