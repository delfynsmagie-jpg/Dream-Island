class_name AbysseWalk
extends RoomWalk
## Le fond de la mer : un vrai relief, lu dans data/abysses.json. On nage au-dessus, sans traverser ni les rochers ni les murailles.

const LOIN := 16                     ## un raccourci ne vise pas plus loin : le chemin se calcule d'un trait, sans à-coup

var x0 := 0
var z0 := 0
var nx := 1
var nz := 1

var _free := PackedByteArray()


func _init() -> void:
	rx = 1e6
	rz = 1e6
	front = 1e6


func read(d: Dictionary) -> void:
	x0 = int(d.x0)
	z0 = int(d.z0)
	nx = int(d.nx)
	nz = int(d.nz)
	_hs.resize(nx * nz)
	_free.resize(nx * nz)
	var h: Array = d.h
	var ok: String = d.ok
	for k in nx * nz:
		_hs[k] = float(h[k]) * 0.01
		_free[k] = 1 if ok[k] == "1" else 0


func height(x: float, z: float) -> float:
	var p := Vector2(x - origin.x - x0, z - origin.y - z0)
	var i := clampi(floori(p.x), 0, nx - 2)
	var j := clampi(floori(p.y), 0, nz - 2)
	var u := clampf(p.x - i, 0.0, 1.0)
	var v := clampf(p.y - j, 0.0, 1.0)
	var k := i * nz + j
	return maxf(lerpf(lerpf(_hs[k], _hs[k + nz], u), lerpf(_hs[k + 1], _hs[k + nz + 1], u), v), _steps(x, z))


func _steps(x: float, z: float) -> float:
	## Les marches du temple : la plus haute de celles où l'on se trouve.
	var y := -INF
	for f: Dictionary in floors:
		var l := Vector2(x, z) - (f.c as Vector2)
		if absf(l.x) <= f.hw and absf(l.y) <= f.hd:
			y = maxf(y, f.y.call(l.x, l.y))
	return y


func ground_ok(x: float, z: float) -> bool:
	## Assez loin des murailles : on lit les quatre coins de la case, le bord est donc lisse.
	var p := Vector2(x - origin.x - x0, z - origin.y - z0)
	var i := floori(p.x)
	var j := floori(p.y)
	if i < 0 or j < 0 or i >= nx - 1 or j >= nz - 1:
		return false
	var u := p.x - i
	var v := p.y - j
	var k := i * nz + j
	return lerpf(lerpf(_free[k], _free[k + nz], u), lerpf(_free[k + 1], _free[k + nz + 1], u), v) >= 0.5


func surface(_x: float, _z: float) -> String:
	return "eau"


func _step_ok(_a: Vector2, _b: Vector2) -> bool:
	return true                          # on nage : une marche ne nous arrête pas, seules les murailles le font


func same_level(_a: Vector2, _p: Vector2) -> bool:
	return true


func build_grid() -> void:
	_grid.region = Rect2i(x0, z0, nx, nz)
	_grid.cell_size = Vector2.ONE
	_grid.offset = origin
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in nx:
		for j in nz:
			var p := origin + Vector2(x0 + i, z0 + j)
			_grid.set_point_solid(Vector2i(x0 + i, z0 + j), _free[i * nz + j] == 0 or touches(p, 0.35))


func nearest_free(p: Vector2) -> Vector2i:
	var c := Vector2i((p - origin).round())
	var best := Vector2i(9999, 9999)
	var bd := 1e9
	for r in 12:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) != r or not _grid.region.has_point(q) or _grid.is_point_solid(q):
					continue
				var d := (origin + Vector2(q)).distance_to(p)
				if d < bd:
					bd = d
					best = q
		if bd < float(r):
			break
	return best


func free_spot(p: Vector2) -> Vector2:
	if not blocked(p, 0.25):
		return p
	var c := nearest_free(p)
	return p if c.x > 9000 else origin + Vector2(c)


func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var s := nearest_free(a)
	var e := nearest_free(b)
	var out := PackedVector2Array()
	if s.x > 9000 or e.x > 9000:
		return out
	var pts := _grid.get_point_path(s, e, true)
	var cur := a
	var i := 0
	while i < pts.size():
		var j := mini(i + LOIN, pts.size() - 1)
		while j > i and not _clear(cur, pts[j]):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.4)
	for k in range(1, n + 1):
		if blocked(a.lerp(b, float(k) / n), 0.24):
			return false
	return true
