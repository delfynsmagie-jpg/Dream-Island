class_name GrotteWalk
extends RoomWalk
## Déplacements dans la grotte : la même roche que celle que l'on voit, sous forme de carte de distances, et un sol qui ondule.

var nx := 0
var nz := 0
var step := 0.25
var corner := Vector2.ZERO           ## premier point de la carte, dans le monde

var _walls: PackedByteArray          ## distance à la roche ou à l'eau : (octet - 60) / 40 mètres
var _ground: PackedByteArray         ## hauteur du sol, en millimètres sur deux octets
var _path := AStarGrid2D.new()


func load_room(n: String, f: Dictionary, pas: float) -> void:
	nx = int(f.nx)
	nz = int(f.nz)
	step = pas
	corner = origin + Vector2(f.x0, f.z0)
	_walls = FileAccess.get_file_as_bytes("res://data/grotte/%s_murs.bin" % n)
	_ground = FileAccess.get_file_as_bytes("res://data/grotte/%s_sol.bin" % n)
	# le contour rond des pièces ordinaires ne compte pas ici
	rx = 1000.0
	rz = 1000.0
	front = 1000.0


func _uv(x: float, z: float) -> Vector2:
	return Vector2(clampf((x - corner.x) / step, 0.0, nx - 1.001), clampf((z - corner.y) / step, 0.0, nz - 1.001))


func away(p: Vector2) -> float:
	## Distance jusqu'à la roche, négative dedans.
	var u := _uv(p.x, p.y)
	var i := int(u.x)
	var j := int(u.y)
	var k := j * nx + i
	var a := lerpf(_walls[k], _walls[k + 1], u.x - i)
	var b := lerpf(_walls[k + nx], _walls[k + nx + 1], u.x - i)
	return (lerpf(a, b, u.y - j) - 60.0) / 40.0


func height(x: float, z: float) -> float:
	var u := _uv(x, z)
	var i := int(u.x)
	var j := int(u.y)
	var k := (j * nx + i) * 2
	var a := lerpf(_ground.decode_s16(k), _ground.decode_s16(k + 2), u.x - i)
	var b := lerpf(_ground.decode_s16(k + nx * 2), _ground.decode_s16(k + nx * 2 + 2), u.x - i)
	return lerpf(a, b, u.y - j) * 0.001


func surface(_x: float, _z: float) -> String:
	return "pierre"


func ground_ok(x: float, z: float) -> bool:
	return away(Vector2(x, z)) > 0.02


func touches(p: Vector2, r: float) -> bool:
	return away(p) < r - 0.02 or super(p, r)


func push_out(p: Vector2, r: float) -> Vector2:
	p = super(p, r)
	for k in 3:
		var d := away(p)
		if d >= r:
			break
		var g := Vector2(away(p + Vector2(0.12, 0)) - away(p - Vector2(0.12, 0)), away(p + Vector2(0, 0.12)) - away(p - Vector2(0, 0.12)))
		if g.length() < 0.001:
			break
		p += g.normalized() * (r - d)
	return p


func build_grid() -> void:
	## Même maille que la carte : on marche partout où la roche est à plus de vingt centimètres.
	_path.region = Rect2i(0, 0, nx, nz)
	_path.cell_size = Vector2(step, step)
	_path.offset = corner
	_path.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_path.update()
	for j in nz:
		for i in nx:
			_path.set_point_solid(Vector2i(i, j), touches(corner + Vector2(i, j) * step, 0.24))


func nearest_free(p: Vector2) -> Vector2i:
	var c := Vector2i(((p - corner) / step).round())
	for r in maxi(nx, nz):
		var best := Vector2i(9999, 9999)
		var bd := 1e9
		for i in range(c.x - r, c.x + r + 1):
			for j in range(c.y - r, c.y + r + 1):
				if maxi(absi(i - c.x), absi(j - c.y)) != r or i < 0 or j < 0 or i >= nx or j >= nz or _path.is_point_solid(Vector2i(i, j)):
					continue
				var d := (corner + Vector2(i, j) * step).distance_squared_to(p)
				if d < bd:
					bd = d
					best = Vector2i(i, j)
		if best.x < 9000:
			return best
	return Vector2i(9999, 9999)


func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return PackedVector2Array()
	var pts := _path.get_point_path(s, e, true)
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


func place_of(p: Vector2) -> Vector2:
	## Endroit libre le plus proche, en mètres.
	if not blocked(p, 0.24):
		return p
	var c := nearest_free(p)
	return corner + Vector2(c) * step if c.x < 9000 else p
