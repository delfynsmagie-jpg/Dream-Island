class_name AbysseWalk
extends RoomWalk
## Le fond de la mer : un vrai relief, lu dans data/abysses.json, et des objets qui ont leur vraie forme (data/abysses_solides.json,
## mesurée dans les modèles par tools/art/abysses_solides.py). On passe par-dessus, par-dessous et tout autour ; seul ce que l'on touche arrête.

const LOIN := 16                     ## un raccourci ne vise pas plus loin : le chemin se calcule d'un trait, sans à-coup
const PAS := 0.25                    ## largeur d'une colonne de matière
const REPOS := 1.25                  ## hauteur où l'on nage, au-dessus du fond
const VENTRE := 0.12                 ## le corps du nageur, mesuré depuis sa position : le dessous…
const MILIEU := 0.48
const TETE := 0.86                   ## … et le dessus
const LARGE := 0.34                  ## son rayon, bras compris
const EFFLEURE := 0.26               ## ce qui ne frôle que son ventre ne l'arrête pas : il s'élève un peu, et passe
const JEU := 0.10                    ## l'espace qu'il garde sous lui

static var _formes := {}             ## modèle -> {x0, z0, n, m, c : [colonnes], bas, haut, r}

var x0 := 0
var z0 := 0
var nx := 1
var nz := 1

var alt := INF                       ## la hauteur du nageur, dans le monde ; tant qu'on ne la connaît pas, celle du repos

var _free := PackedByteArray()
var _blocs: Array[Dictionary] = []
var _cases := {}                     ## case de la carte -> les objets qui s'y trouvent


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


# --- la vraie forme des objets --------------------------------------------------------------------------------------------------------------

static func forme(n: String) -> Dictionary:
	if _formes.is_empty():
		var all: Dictionary = Db.read_json("res://data/abysses_solides.json")
		for k: String in all:
			var d: Dictionary = all[k]
			var cols: Array[PackedInt32Array] = []
			var lo := 1 << 20
			var hi := -(1 << 20)
			for c: Array in d.c:
				var t := PackedInt32Array(c)
				cols.append(t)
				if not t.is_empty():
					lo = mini(lo, t[0])
					hi = maxi(hi, t[-1])
			var ex := maxf(absf(float(d.x0)), absf(float(d.x0) + float(d.n))) * PAS
			var ez := maxf(absf(float(d.z0)), absf(float(d.z0) + float(d.m))) * PAS
			_formes[k] = {"x0": int(d.x0), "z0": int(d.z0), "n": int(d.n), "m": int(d.m), "c": cols, "bas": lo * 0.01, "haut": hi * 0.01, "r": Vector2(ex, ez).length()}
	return _formes[n]


func add_solid(n: String, at: Vector3, yaw := 0.0, k := 1.0) -> void:
	## Pose un objet du modèle « n » ; « at » : dans le monde. Il occupe la place exacte de son image.
	var f := forme(n)
	var r: float = float(f.r) * k
	var b := {"n": n, "f": f, "c": Vector2(at.x, at.z), "cos": cos(yaw), "sin": sin(yaw), "k": k, "y": at.y, "bas": at.y + float(f.bas) * k, "haut": at.y + float(f.haut) * k, "r": r}
	_blocs.append(b)
	version += 1
	for i in range(floori((at.x - r - 1.6) / HASH), floori((at.x + r + 1.6) / HASH) + 1):
		for j in range(floori((at.z - r - 1.6) / HASH), floori((at.z + r + 1.6) / HASH) + 1):
			(_cases.get_or_add(Vector2i(i, j), []) as Array).append(b)


func _around(p: Vector2) -> Array:
	return _cases.get(Vector2i(floori(p.x / HASH), floori(p.y / HASH)), [])


func _push(p: Vector2, r: float, y: float) -> Vector2:
	## Écarte un corps, à cette hauteur, de la matière qui le toucherait. Vector2.INF : il n'y avait rien à écarter.
	var lo := y + VENTRE + EFFLEURE
	var hi := y + TETE
	var best := 0.0
	var way := Vector2.ZERO
	for b: Dictionary in _around(p):
		if lo >= float(b.haut) or hi <= float(b.bas) or p.distance_squared_to(b.c) > (float(b.r) + r) * (float(b.r) + r):
			continue
		var f: Dictionary = b.f
		var k: float = b.k
		var d: Vector2 = p - (b.c as Vector2)
		var l := Vector2(d.x * float(b.cos) - d.y * float(b.sin), d.x * float(b.sin) + d.y * float(b.cos)) / k
		var q := r / k
		var cols: Array[PackedInt32Array] = f.c
		var x0_: int = f.x0
		var z0_: int = f.z0
		var m: int = f.m
		var a0 := (lo - float(b.y)) / k * 100.0
		var a1 := (hi - float(b.y)) / k * 100.0
		for i in range(maxi(floori((l.x - q) / PAS) - x0_, 0), mini(floori((l.x + q) / PAS) - x0_, int(f.n) - 1) + 1):
			for j in range(maxi(floori((l.y - q) / PAS) - z0_, 0), mini(floori((l.y + q) / PAS) - z0_, m - 1) + 1):
				var c := cols[i * m + j]
				var full := false
				for t in range(0, c.size(), 2):
					if c[t] < a1 and c[t + 1] > a0:
						full = true
						break
				if not full:
					continue
				var u0 := (i + x0_) * PAS
				var v0 := (j + z0_) * PAS
				var e := l - Vector2(clampf(l.x, u0, u0 + PAS), clampf(l.y, v0, v0 + PAS))
				var g := e.length()
				var deep := q - g
				if g < 0.0005:
					e = l - Vector2(u0 + PAS * 0.5, v0 + PAS * 0.5)      # le milieu du corps est déjà dedans
					g = maxf(e.length(), 0.001)
					deep = q
				if deep * k > best:
					best = deep * k
					var w := e / g
					way = Vector2(w.x * float(b.cos) + w.y * float(b.sin), -w.x * float(b.sin) + w.y * float(b.cos))
	return p + way * best if best > 0.004 else Vector2.INF


func _rest(p: Vector2) -> float:
	return height(p.x, p.y) + REPOS


func push_out(p: Vector2, r: float) -> Vector2:
	p = super(p, r)
	var y := alt if alt < INF else _rest(p)
	for it in 6:
		var q := _push(p, maxf(r, LARGE), y)
		if q == Vector2.INF:
			break
		p = q
	return p


func touches(p: Vector2, r: float) -> bool:
	## Où peut-on se poser, par où passent les chemins : à la hauteur où l'on nage au repos.
	return super(p, r) or _push(p, r - 0.02, _rest(p)) != Vector2.INF


func room_at(p: Vector2, y: float) -> Vector2:
	## Ce qu'il y a juste sous un corps, et juste au-dessus : (le haut de l'objet du dessous, le bas de celui du dessus), dans le monde.
	var low := -INF
	var top := INF
	var mid := y + MILIEU
	for b: Dictionary in _around(p):
		if p.distance_squared_to(b.c) > (float(b.r) + LARGE) * (float(b.r) + LARGE):
			continue
		var f: Dictionary = b.f
		var k: float = b.k
		var d: Vector2 = p - (b.c as Vector2)
		var l := Vector2(d.x * float(b.cos) - d.y * float(b.sin), d.x * float(b.sin) + d.y * float(b.cos)) / k
		var q := (LARGE - 0.02) / k
		var m: int = f.m
		var cols: Array[PackedInt32Array] = f.c
		var x0_: int = f.x0
		var z0_: int = f.z0
		for i in range(maxi(floori((l.x - q) / PAS) - x0_, 0), mini(floori((l.x + q) / PAS) - x0_, int(f.n) - 1) + 1):
			for j in range(maxi(floori((l.y - q) / PAS) - z0_, 0), mini(floori((l.y + q) / PAS) - z0_, m - 1) + 1):
				var u0 := (i + x0_) * PAS
				var v0 := (j + z0_) * PAS
				if l.distance_squared_to(Vector2(clampf(l.x, u0, u0 + PAS), clampf(l.y, v0, v0 + PAS))) > q * q:
					continue
				var c := cols[i * m + j]
				for t in range(0, c.size(), 2):
					var h0: float = float(b.y) + c[t] * 0.01 * k
					var h1: float = float(b.y) + c[t + 1] * 0.01 * k
					if h1 <= mid:
						low = maxf(low, h1)
					elif h0 >= mid:
						top = minf(top, h0)
	return Vector2(low, top)


func hold_at(p: Vector2, was: float, lift: float) -> Vector3:
	## À quelle hauteur se tient-on ici, si l'on voulait s'élever de « lift » au-dessus du repos ? Un rocher sous le ventre nous porte, une
	## voûte nous arrête. Rend (la hauteur, l'élévation gardée, ce qui nous a retenu : -1 dessous, 1 dessus, 0 rien).
	var base := _rest(p)
	var y := base + lift
	var free := room_at(p, was)
	var under := free.x + JEU
	var over := free.y - TETE - 0.06
	var held := 0.0
	if y < under:
		y = under
		held = -1.0
	if y > over:
		y = maxf(over, minf(under, was))
		held = 1.0
	return Vector3(y, maxf(0.0, y - base), held)


func crest(p: Vector2, near := 1.4) -> float:
	## Le haut de ce qui se dresse tout près : on peut toujours s'élever jusque-là, et passer par-dessus.
	var y := -INF
	for b: Dictionary in _around(p):
		if p.distance_to(b.c) < float(b.r) + near:
			y = maxf(y, float(b.haut))
	return y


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
