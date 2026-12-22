class_name WalkMap
extends RefCounted
## Carte des déplacements : relief praticable, obstacles ronds ou rectangulaires, planchers (pont, ponton)
## et recherche de chemin. Sans moteur physique : léger sur mobile et rejouable à l'identique sur un serveur.

const HASH := 4.0
const NONE := 1 << 40

var data: IslandData
var floors: Array[Dictionary] = []       ## surfaces surélevées : {x, z, hw, hd, rot, y: Callable}

var _circles: Array[Vector3] = []        ## x, z, rayon
var _boxes: Array[Dictionary] = []
var _hash := {}
var _astar := AStar2D.new()
var _half := 0
var _width := 1
var _hs := PackedFloat32Array()
var _kind := PackedByteArray()          ## 0 bloqué, 1 simple, 2 à vérifier de près


func setup(d: IslandData) -> void:
	data = d


func add_circle(x: float, z: float, r: float) -> int:
	_circles.append(Vector3(x, z, r))
	_register(x, z, r, _circles.size() - 1)
	return _circles.size() - 1


func add_box(x: float, z: float, hw: float, hd: float, rot := 0.0) -> int:
	_boxes.append({"c": Vector2(x, z), "hw": hw, "hd": hd, "rot": rot})
	_register(x, z, Vector2(hw, hd).length(), -_boxes.size())
	return -_boxes.size()


func remove_shape(id: int) -> void:
	## Retire un obstacle à partir du numéro rendu par add_circle ou add_box.
	if id >= 0:
		_circles[id].z = -1.0
	else:
		_boxes[-id - 1].hw = -1.0


func clear_shapes() -> void:
	## Oublie tous les obstacles et planchers (changement d'île ou de partie).
	_circles.clear()
	_boxes.clear()
	_hash.clear()
	floors.clear()


func _register(x: float, z: float, r: float, id: int) -> void:
	var pad := r + 0.6
	for i in range(floori((x - pad) / HASH), floori((x + pad) / HASH) + 1):
		for j in range(floori((z - pad) / HASH), floori((z + pad) / HASH) + 1):
			_hash.get_or_add(Vector2i(i, j), []).append(id)


func add_floor(x: float, z: float, hw: float, hd: float, rot: float, y: Callable) -> Dictionary:
	var f := {"c": Vector2(x, z), "hw": hw, "hd": hd, "rot": rot, "y": y}
	floors.append(f)
	return f


func remove_floor(f: Dictionary) -> void:
	floors.erase(f)


func floor_at(x: float, z: float) -> float:
	## Hauteur d'un plancher à cet endroit, ou -INF s'il n'y en a pas.
	for f in floors:
		var l: Vector2 = (Vector2(x, z) - f.c).rotated(f.rot)
		if absf(l.x) <= f.hw and absf(l.y) <= f.hd:
			return f.y.call(l.x, l.y)
	return -INF


func height(x: float, z: float) -> float:
	return maxf(data.height(x, z), floor_at(x, z))


func surface(x: float, z: float) -> String:
	if floor_at(x, z) > data.height(x, z):
		return "bois"
	match data.zone(x, z):
		IslandData.Zone.SABLE, IslandData.Zone.BERGE:
			return "sable"
		IslandData.Zone.CHEMIN:
			return "terre"
		IslandData.Zone.EAU:
			return "eau"
		IslandData.Zone.ROCHE:
			return "pierre"
	return "herbe"


static func boxes_touch(ca: Vector2, a: Vector2, ra: float, cb: Vector2, b: Vector2, rb: float) -> bool:
	## Deux rectangles tournés se recouvrent-ils ? (centre, demi-tailles, angle)
	var axes := [Vector2(cos(ra), -sin(ra)), Vector2(sin(ra), cos(ra)), Vector2(cos(rb), -sin(rb)), Vector2(sin(rb), cos(rb))]
	var d := cb - ca
	for n: Vector2 in axes:
		var pa: float = a.x * absf(axes[0].dot(n)) + a.y * absf(axes[1].dot(n))
		var pb: float = b.x * absf(axes[2].dot(n)) + b.y * absf(axes[3].dot(n))
		if absf(d.dot(n)) >= pa + pb:
			return false
	return true


func hit(c: Vector2, half: Vector2, rot: float, ignore := {}) -> int:
	## Premier obstacle que toucherait un rectangle posé ici, ou NONE.
	var r := half.length()
	var seen := {}
	for i in range(floori((c.x - r) / HASH), floori((c.x + r) / HASH) + 1):
		for j in range(floori((c.y - r) / HASH), floori((c.y + r) / HASH) + 1):
			for id in _hash.get(Vector2i(i, j), []):
				if seen.has(id) or ignore.has(id):
					continue
				seen[id] = true
				if id >= 0:
					var k := _circles[id]
					if k.z <= 0.0:
						continue
					var l: Vector2 = (Vector2(k.x, k.y) - c).rotated(rot)
					var q := Vector2(clampf(l.x, -half.x, half.x), clampf(l.y, -half.y, half.y))
					if l.distance_to(q) < k.z:
						return id
				else:
					var b := _boxes[-id - 1]
					if b.hw > 0.0 and boxes_touch(c, half, rot, b.c, Vector2(b.hw, b.hd), b.rot):
						return id
	return NONE


func ground_ok(x: float, z: float) -> bool:
	return floor_at(x, z) > -100.0 or data.is_ground(x, z)


func push_out(p: Vector2, r: float) -> Vector2:
	## Repousse un disque hors des obstacles proches.
	for it in 2:
		var cell := Vector2i(floori(p.x / HASH), floori(p.y / HASH))
		for id in _hash.get(cell, []):
			if id >= 0:
				var c := _circles[id]
				if c.z <= 0.0:
					continue
				var d := p - Vector2(c.x, c.y)
				var m := c.z + r
				var l := d.length()
				if l < m:
					p = Vector2(c.x, c.y) + (d / l if l > 0.001 else Vector2.RIGHT) * m
			else:
				var b := _boxes[-id - 1]
				if b.hw < 0.0:
					continue
				var l: Vector2 = (p - b.c).rotated(b.rot)
				var q := Vector2(clampf(l.x, -b.hw, b.hw), clampf(l.y, -b.hd, b.hd))
				var d: Vector2 = l - q
				var dl: float = d.length()
				if dl >= r:
					continue
				if dl > 0.0005:
					l = q + d / dl * r
				else:
					# déjà à l'intérieur : sortie par le côté le plus proche
					var ex: float = b.hw - absf(l.x)
					var ez: float = b.hd - absf(l.y)
					if ex < ez:
						l.x = (1.0 if l.x >= 0.0 else -1.0) * (b.hw + r)
					else:
						l.y = (1.0 if l.y >= 0.0 else -1.0) * (b.hd + r)
				p = b.c + l.rotated(-b.rot)
	return p


func blocked(p: Vector2, r: float) -> bool:
	return push_out(p, r).distance_to(p) > 0.02 or not ground_ok(p.x, p.y)


func slide(from: Vector2, motion: Vector2, r: float) -> Vector2:
	## Avance en glissant le long des obstacles, de l'eau et des falaises.
	var to := push_out(from + motion, r)
	if ground_ok(to.x, to.y) and _step_ok(from, to):
		return to
	# essaie de glisser : on tourne progressivement la direction de chaque côté
	for a in [0.45, -0.45, 0.9, -0.9, 1.3, -1.3]:
		var t := push_out(from + motion.rotated(a) * cos(a), r)
		if ground_ok(t.x, t.y) and _step_ok(from, t):
			return t
	return from


func _step_ok(a: Vector2, b: Vector2) -> bool:
	return absf(height(b.x, b.y) - height(a.x, a.y)) < maxf(0.30, a.distance_to(b) * 1.35)


# --- recherche de chemin ----------------------------------------------------------------------

func _id(i: int, j: int) -> int:
	return (i + _half) * _width + j + _half


func build_grid() -> void:
	## Graphe des déplacements, une case par mètre. Chaque liaison est vérifiée : on ne traverse ni
	## rambarde, ni clôture, ni marche trop haute, même quand l'obstacle est plus fin qu'une case.
	_half = 75 if data.id() == "" else 50
	_width = _half * 2 + 1
	_astar.clear()
	_astar.reserve_space(_width * _width)
	_hs = PackedFloat32Array()
	_hs.resize(_width * _width)
	_kind = PackedByteArray()
	_kind.resize(_width * _width)
	for i in range(-_half, _half + 1):
		for j in range(-_half, _half + 1):
			_make_node(i, j)
	for i in range(-_half, _half + 1):
		for j in range(-_half, _half + 1):
			_link_node(i, j)


func rebuild_area(center: Vector2, radius: float) -> void:
	## Recalcule les cases autour d'un endroit qui vient de changer (objet posé, retiré, sol modifié).
	if _width <= 1:
		return
	var a := Vector2i((center - Vector2(radius, radius)).floor()) - Vector2i.ONE
	var b := Vector2i((center + Vector2(radius, radius)).ceil()) + Vector2i.ONE
	a = a.clamp(Vector2i(-_half, -_half), Vector2i(_half, _half))
	b = b.clamp(Vector2i(-_half, -_half), Vector2i(_half, _half))
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			var id := _id(i, j)
			if _astar.has_point(id):
				_astar.remove_point(id)
			_kind[id] = 0
			_make_node(i, j)
	for i in range(maxi(a.x - 1, -_half), mini(b.x + 1, _half) + 1):
		for j in range(maxi(a.y - 1, -_half), mini(b.y + 1, _half) + 1):
			_link_node(i, j)


func _make_node(i: int, j: int) -> void:
	var p := Vector2(i, j)
	if not ground_ok(p.x, p.y) or blocked(p, 0.24):
		return
	var id := _id(i, j)
	var fl := floor_at(p.x, p.y)
	var h := maxf(data.height(p.x, p.y), fl)
	var zone := data.zone(p.x, p.y)
	_hs[id] = h
	var w := 1.25
	if h < 0.02:
		w = 3.0
	elif zone == IslandData.Zone.CHEMIN or fl > -100.0:
		w = 1.0
	_astar.add_point(id, p, w)
	var fine: bool = fl > -100.0 or zone in [IslandData.Zone.EAU, IslandData.Zone.BERGE, IslandData.Zone.ROCHE] or _box_near(p)
	_kind[id] = 2 if fine else 1


func _link_node(i: int, j: int) -> void:
	var a := _id(i, j)
	if _kind[a] == 0:
		return
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
		var x: int = i + d.x
		var z: int = j + d.y
		if absi(x) > _half or absi(z) > _half:
			continue
		var b := _id(x, z)
		if _kind[b] == 0 or absf(_hs[a] - _hs[b]) > 1.25 or _astar.are_points_connected(a, b):
			continue
		if d.x != 0 and d.y != 0 and (_kind[_id(x, j)] == 0 or _kind[_id(i, z)] == 0):
			continue               # ne coupe pas les coins
		if (_kind[a] == 2 or _kind[b] == 2) and not _edge_ok(Vector2(i, j), Vector2(x, z), _hs[a]):
			continue
		_astar.connect_points(a, b)


func connected(a: Vector2, b: Vector2) -> bool:
	## Vrai si l'on peut aller à pied d'un endroit à l'autre.
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return false
	return not _astar.get_id_path(_id(s.x, s.y), _id(e.x, e.y)).is_empty()


func _box_near(p: Vector2) -> bool:
	for id in _hash.get(Vector2i(floori(p.x / HASH), floori(p.y / HASH)), []):
		if id < 0:
			return true
	return false


func _edge_ok(a: Vector2, b: Vector2, h: float) -> bool:
	var step := a.distance_to(b) * 0.2
	for k in [0.2, 0.4, 0.6, 0.8, 1.0]:
		var p := a.lerp(b, k)
		if blocked(p, 0.23):
			return false
		var n := height(p.x, p.y)
		if absf(n - h) > maxf(0.27, step * 1.3):
			return false
		h = n
	return true


func nearest_free(p: Vector2) -> Vector2i:
	## Case libre la plus proche ; de préférence une case que l'on peut rejoindre tout droit.
	var c := Vector2i(p.round())
	var best := Vector2i(9999, 9999)
	var bd := 1e9
	var free := not blocked(p, 0.2)        # au milieu d'un arbre ou d'un banc, on prend simplement la plus proche
	for r in 7:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				var q := c + Vector2i(i, j)
				if maxi(absi(q.x), absi(q.y)) > _half or not _astar.has_point(_id(q.x, q.y)):
					continue
				var d := Vector2(q).distance_to(p)
				if free and d < 2.2 and not _edge_ok(p, Vector2(q), height(p.x, p.y)):
					d += 3.0
				if d < bd:
					bd = d
					best = q
		if bd < float(r):
			break
	return best


func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return PackedVector2Array()
	var pts := _astar.get_point_path(_id(s.x, s.y), _id(e.x, e.y), true)
	if pts.is_empty():
		return pts
	# simplifie : on saute les points visibles en ligne droite
	var out := PackedVector2Array()
	var cur := a
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not _clear(cur, pts[j]):
			j -= 1 if j - i < 12 else 4
		j = maxi(j, i)
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	if not blocked(b, 0.22) and out.size() > 0 and out[-1].distance_to(b) < 1.6 and _edge_ok(out[-1], b, height(out[-1].x, out[-1].y)):
		out[-1] = b
	return out


func avoid(p: Vector2, dir: Vector2) -> void:
	## Le joueur est resté coincé ici : on écarte la case visée pour les prochains trajets.
	var q := Vector2i((p + dir.normalized() * 0.7).round())
	if maxi(absi(q.x), absi(q.y)) <= _half and _astar.has_point(_id(q.x, q.y)):
		_astar.set_point_disabled(_id(q.x, q.y), true)


func _clear(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var n := maxi(1, ceili(d / 0.36))
	var prev := height(a.x, a.y)
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		if blocked(p, 0.26):
			return false
		var h := height(p.x, p.y)
		if absf(h - prev) > 0.34 or h < -0.05:
			return false
		prev = h
	return true
