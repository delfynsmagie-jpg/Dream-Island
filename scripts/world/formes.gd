class_name Formes
extends RefCounted
## « Modeler l'île », sans se tromper : des formes toutes prêtes que l'on glisse comme un meuble, et le trait du doigt remis au propre.
## Une forme est une suite de couches ; chaque couche est un contour fermé, dans son repère à elle (x à droite, y vers l'avant).

## [identifiant, nom, ce qu'elle fait]
const LISTE := [
	["butte", "Butte", "Une butte ronde, un étage plus haut"],
	["plateau", "Plateau", "Un grand plateau aux coins ronds, un étage plus haut"],
	["terrasse", "Terrasse", "Une longue terrasse, un étage plus haut"],
	["montee", "Butte et rampe", "Un plateau avec sa rampe, pour monter à pied"],
	["cascade", "Cascade", "Un plateau, un bassin en haut, et l'eau qui tombe dans un étang"],
	["rampe", "Rampe", "Glisse-la contre une falaise : elle se tourne toute seule"],
	["etang", "Étang", "Un étang tout rond"],
	["haricot", "Grand étang", "Un étang en forme de haricot"],
	["riviere", "Rivière", "Un bout de rivière tout droit"],
	["meandre", "Rivière en S", "Une rivière qui tourne"],
	["plaine", "À plat", "Remet un rond à la hauteur de la plaine, et rebouche l'eau"],
	["origine", "Comme au début", "Rend au sol sa forme du tout début"],
]
const DOUCES := ["plaine", "origine"]           ## elles réparent : une maison au milieu ne les gêne pas
const MARGE := 1.4                               ## autour d'un contour, ce que le raccord a le droit de toucher, en mètres
const MONTE := 0.45                              ## pente d'une rampe

const HERBE := Color(0.52, 0.86, 0.46, 0.80)
const PAROI := Color(0.70, 0.64, 0.86, 0.80)
const EAU := Color(0.30, 0.72, 0.98, 0.80)
const SABLE := Color(0.98, 0.86, 0.58, 0.84)
const PLAT := Color(0.99, 0.95, 0.70, 0.62)


static func info(id: String) -> Array:
	for l: Array in LISTE:
		if l[0] == id:
			return l
	return LISTE[0]


# --- les contours ------------------------------------------------------------------------------------------------------------------

static func round_(rx: float, ry: float, c := Vector2.ZERO, n := 44) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func box(hx: float, hy: float, r: float, c := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in 4:
		var o: Vector2 = [Vector2(hx - r, hy - r), Vector2(r - hx, hy - r), Vector2(r - hx, r - hy), Vector2(hx - r, r - hy)][q]
		for k in 9:
			out.append(c + o + Vector2.from_angle(PI * 0.5 * (q + k / 8.0)) * r)
	return out


static func ribbon(path: PackedVector2Array, r: float) -> PackedVector2Array:
	## Un ruban de largeur égale le long d'un trait.
	var best := PackedVector2Array()
	for p: PackedVector2Array in Geometry2D.offset_polyline(path, r, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		if not Geometry2D.is_polygon_clockwise(p) and p.size() > best.size():
			best = p
	return best


static func layers(id: String, t: int, run := 0.0) -> Array:
	## Couches d'une forme : { g: genre, p: contour, … }. t : 0 petit, 1 moyen, 2 grand. run : longueur d'une rampe.
	match id:
		"butte":
			var r: float = [2.8, 4.0, 5.6][t]
			return [{"g": "haut", "p": round_(r, r)}]
		"plateau":
			var h: Vector2 = [Vector2(3.8, 3.0), Vector2(5.2, 4.0), Vector2(7.2, 5.4)][t]
			return [{"g": "haut", "p": box(h.x, h.y, [1.5, 1.9, 2.4][t])}]
		"terrasse":
			var h: Vector2 = [Vector2(5.0, 2.0), Vector2(7.6, 2.4), Vector2(10.6, 2.8)][t]
			return [{"g": "haut", "p": box(h.x, h.y, 1.5)}]
		"montee":
			var h: Vector2 = [Vector2(3.4, 2.6), Vector2(4.8, 3.4), Vector2(6.6, 4.4)][t]
			var l := maxf(run, 4.2)
			return [{"g": "haut", "p": box(h.x, h.y, 1.5)}, {"g": "rampe", "a": Vector2(0, h.y + l - 0.5), "b": Vector2(0, h.y - 0.5), "r": [1.1, 1.3, 1.7][t]}]
		"cascade":
			var h: Vector2 = [Vector2(3.6, 3.0), Vector2(5.0, 3.8), Vector2(6.8, 4.8)][t]
			var w: float = [0.9, 1.15, 1.5][t]
			var pond := round_([1.5, 2.3, 3.4][t], [1.1, 1.6, 2.3][t], Vector2(0, -0.35))
			var way := ribbon(PackedVector2Array([Vector2(0, -0.3), Vector2(0, h.y + 0.4)]), w)
			var up: Array = Geometry2D.merge_polygons(pond, way)
			return [{"g": "haut", "p": box(h.x, h.y, 1.7)}, {"g": "eau", "p": up[0], "at": Vector2(0, -0.3), "haute": true},
				{"g": "eau", "p": round_([2.1, 2.9, 3.9][t], [1.5, 1.9, 2.4][t], Vector2(0, h.y + [1.35, 1.75, 2.2][t])), "at": Vector2(0, h.y + [1.6, 2.0, 2.5][t])}]
		"rampe":
			var l := maxf(run, 4.2)
			return [{"g": "rampe", "a": Vector2(0, l - 0.5), "b": Vector2(0, -0.5), "r": [1.0, 1.3, 1.8][t]}]
		"etang":
			var r: float = [2.0, 3.0, 4.4][t]
			return [{"g": "eau", "p": round_(r, r), "at": Vector2.ZERO}]
		"haricot":
			var k: float = [0.85, 1.2, 1.7][t]
			var arc := PackedVector2Array()
			for i in 13:
				arc.append((Vector2.from_angle(lerpf(-2.5, -0.64, i / 12.0)) * 2.6 + Vector2(0, 2.3)) * k)
			return [{"g": "eau", "p": ribbon(arc, 1.75 * k), "at": arc[6]}]
		"riviere":
			var l: float = [4.0, 6.5, 9.5][t]
			return [{"g": "eau", "p": ribbon(PackedVector2Array([Vector2(-l, 0), Vector2(l, 0)]), 1.25), "at": Vector2.ZERO}]
		"meandre":
			var l: float = [5.0, 7.5, 10.5][t]
			var s := PackedVector2Array()
			for i in 25:
				var u := i / 12.0 - 1.0
				s.append(Vector2(u * l, sin(u * PI) * [1.6, 2.1, 2.6][t]))
			return [{"g": "eau", "p": ribbon(s, 1.25), "at": Vector2.ZERO}]
		"plaine", "origine":
			var r: float = [2.6, 4.2, 6.4][t]
			return [{"g": id, "p": round_(r, r)}]
	return []


static func to_world(p: Vector2, c: Vector2, yaw: float) -> Vector2:
	return c + Vector2(p.x * cos(yaw) + p.y * sin(yaw), -p.x * sin(yaw) + p.y * cos(yaw))


static func placed(id: String, t: int, c: Vector2, yaw: float, run := 0.0) -> Array:
	## Les mêmes couches, posées sur l'île.
	var out := layers(id, t, run)
	for l: Dictionary in out:
		if l.has("p"):
			var q := PackedVector2Array()
			for v: Vector2 in l.p:
				q.append(to_world(v, c, yaw))
			l["p"] = q
		for k: String in ["at", "a", "b"]:
			if l.has(k):
				l[k] = to_world(l[k], c, yaw)
	return out


# --- le trait du doigt --------------------------------------------------------------------------------------------------------------

static func closes(path: PackedVector2Array) -> bool:
	## Le doigt est-il revenu près de son point de départ ? Alors c'est un contour : l'intérieur se remplit.
	if path.size() < 6:
		return false
	var l := 0.0
	var far := 0.0
	for k in range(1, path.size()):
		l += path[k].distance_to(path[k - 1])
		far = maxf(far, path[k].distance_to(path[0]))
	return l > 6.0 and far > 2.0 and path[0].distance_to(path[-1]) < clampf(l * 0.20, 1.2, 3.2)


static func clean(path: PackedVector2Array) -> Dictionary:
	## Remet un trait au propre : presque droit, il devient droit ; presque rond, il devient rond ; sinon ses tremblements s'en vont.
	## Rend { p: le trait, rond: vrai si c'est un contour à remplir }.
	if path.size() < 2:
		return {"p": path, "rond": false}
	var loop := closes(path)
	var p := _even(path, 0.45)
	if not loop:
		var a := p[0]
		var b := p[-1]
		var l := a.distance_to(b)
		var off := 0.0
		for q in p:
			off = maxf(off, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
		if l > 1.5 and off < maxf(0.45, l * 0.075):
			var ang := (b - a).angle()
			var snap := snappedf(ang, PI * 0.25)
			if absf(angle_difference(ang, snap)) < 0.15:
				b = a + Vector2.from_angle(snap) * l
			return {"p": PackedVector2Array([a, b]), "rond": false}
		for turn in 4:
			var s := p.duplicate()
			for k in range(1, p.size() - 1):
				s[k] = (p[k - 1] + p[k] * 2.0 + p[k + 1]) * 0.25
			p = s
		return {"p": p, "rond": false}
	var c := Vector2.ZERO
	for q in p:
		c += q / p.size()
	var mean := 0.0
	for q in p:
		mean += q.distance_to(c) / p.size()
	var wob := 0.0
	for q in p:
		wob = maxf(wob, absf(q.distance_to(c) - mean))
	if wob < mean * 0.24:
		return {"p": round_(mean, mean, c, 36), "rond": true}
	for turn in 6:
		var s := p.duplicate()
		for k in p.size():
			s[k] = (p[k - 1] + p[k] * 2.0 + p[(k + 1) % p.size()]) * 0.25
		p = s
	return {"p": p, "rond": true}


static func _even(path: PackedVector2Array, step: float) -> PackedVector2Array:
	## Le même trait, avec un point tous les « step » mètres.
	var out := PackedVector2Array([path[0]])
	var left := step
	for k in range(1, path.size()):
		var a := path[k - 1]
		var l := a.distance_to(path[k])
		var at := 0.0
		while l - at >= left:
			at += left
			out.append(a.lerp(path[k], at / l))
			left = step
		left -= l - at
	if out[-1].distance_to(path[-1]) > 0.05:
		out.append(path[-1])
	return out


static func stroke(path: PackedVector2Array, r: float, loop: bool) -> PackedVector2Array:
	## Contour de ce que couvre un trait, pour le montrer pendant que le doigt dessine.
	if path.size() < 2 or path[0].distance_to(path[-1]) < 0.05 and not loop:
		return round_(r, r, path[0] if path.size() > 0 else Vector2.ZERO, 28)
	if loop:
		var ring := path.duplicate()
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		var best := PackedVector2Array()
		for p: PackedVector2Array in Geometry2D.offset_polygon(ring, r, Geometry2D.JOIN_ROUND):
			if p.size() > best.size() and not Geometry2D.is_polygon_clockwise(p):
				best = p
		if best.size() > 2:
			return best
	return ribbon(path, r)


# --- le fantôme ------------------------------------------------------------------------------------------------------------------------

static func ghost(parts: Array) -> ArrayMesh:
	## Une forme transparente : { p: contour, y: hauteur du dessus (nombre, ou fonction du point), bas: pied des parois, c: couleur, m: couleur des parois }.
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for q: Dictionary in parts:
		var p: PackedVector2Array = q.p
		var tri := Geometry2D.triangulate_polygon(p)
		if tri.is_empty():
			continue
		var top := func(e: Vector2) -> float: return q.y.call(e) if q.y is Callable else float(q.y)
		var at := v.size()
		for e in p:
			v.append(Vector3(e.x, top.call(e), e.y))
			n.append(Vector3.UP)
			c.append(q.c)
		for k in tri:
			idx.append(at + k)
		if not q.has("bas"):
			continue
		for k in p.size():
			var a := p[k]
			var b := p[(k + 1) % p.size()]
			var side := (b - a).orthogonal().normalized()
			var lit := 0.80 + 0.20 * clampf(side.y, -1.0, 1.0)
			var col := Color(q.m.r * lit, q.m.g * lit, q.m.b * lit, q.m.a)
			var o := v.size()
			for e: Array in [[a, true], [b, true], [b, false], [a, false]]:
				v.append(Vector3(e[0].x, top.call(e[0]) if e[1] else float(q.bas), e[0].y))
				n.append(Vector3(side.x, 0, side.y))
				c.append(col)
			for k_ in [0, 1, 2, 0, 2, 3]:
				idx.append(o + k_)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	if not idx.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func strip(a: Vector2, b: Vector2, r: float) -> PackedVector2Array:
	## Le rectangle d'une rampe, du bas vers le haut.
	var s := (b - a).orthogonal().normalized() * r
	return PackedVector2Array([a - s, a + s, b + s, b - s])
