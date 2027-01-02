class_name Eaux
extends RefCounted
## Eaux de l'île : mer, rivière, lac (bassin de la cascade) et étang (source du plateau). Sorte et niveau en tout point.

const NOMS := {"mer": "la mer", "riviere": "la rivière", "lac": "le lac", "etang": "l'étang", "large": "le large", "geant": "les eaux sombres"}

const DOUCE := ["riviere", "lac", "etang"]      ## celles que l'on peut boire
const TOUT_AUTOUR := [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)]
const LARGE := -2.3                  ## profondeur à partir de laquelle ce n'est plus le bord de mer

var data: IslandData
var points := {"mer": [], "riviere": [], "lac": [], "etang": []}      ## endroits assez profonds pour un poisson
var rives := {}                      ## sorte d'eau -> où poser les pieds au bord, tous les deux mètres environ (voir Peche.bank)
var cover := Callable()              ## y a-t-il un plancher, un pont ou un bateau au-dessus de ce point d'eau ?
var afloat := false                  ## on regarde la mer depuis son bateau : loin du bord, c'est le large, et d'autres poissons

var _spring := Vector2(-3.8, -32.2)
var _pools: Array = []               ## îles rêvées : [centre, rayon, sorte]


func _init(d: IslandData) -> void:
	data = d
	for k: String in ["bassin", "etang", "lagon"]:
		if d.id() != "" and d.layout.has(k):
			var b: Array = d.layout[k]
			_pools.append([Vector2(b[0], b[1]), float(b[2]) * (1.5 if k != "lagon" else 1.15), "lac" if k != "etang" else "etang"])
	var lim := 78 if d.id() == "" or d.town() else 56
	for i in range(-lim, lim + 1):
		for j in range(-lim, lim + 1):
			var p := Vector2(i, j)
			var h := d.height(i, j)
			if h > 0.9 and d.level(i, j) <= IslandData.SEC:
				continue
			var k := kind(p)
			if k == "" or depth(p) < (0.45 if k == "mer" else 0.30):
				continue
			# en mer, on reste à portée du rivage
			if k == "mer" and h < -2.1:
				continue
			points[k].append(p)
	for k: String in points:
		rives[k] = _banks(points[k])


func _banks(l: Array) -> PackedVector2Array:
	## Où poser les pieds au bord de ces eaux : au sec, et de l'eau assez profonde à moins d'un grand pas.
	var near_ := {}
	for p: Vector2 in l:
		near_[p] = true
	var out := PackedVector2Array()
	var seen := {}
	for p: Vector2 in l:
		for a: Vector2 in TOUT_AUTOUR:
			if near_.has(p + a):
				continue
			var d := a.normalized()
			var cell := Vector2i(((p + d * 1.5) * 0.5).floor())
			if seen.has(cell) or kind(p + d * 2.25) != "":      # de l'eau encore là-bas : ce côté-là mène au large
				continue
			var s := 2.0
			while s > 0.0 and kind(p + d * s) == "":
				s -= 0.25                    # de la terre, on recule jusqu'à l'eau
			if depth(p + d * maxf(s - 0.6, 0.0)) > 0.18:      # et il y a de quoi puiser à un pas du bord
				seen[cell] = true
				out.append(p + d * (s + 0.4))
	return out


func wet(p: Vector2) -> bool:
	return data.level(p.x, p.y) > IslandData.SEC or data.height(p.x, p.y) < -0.02


func kind(p: Vector2) -> String:
	## Sorte d'eau à cet endroit, ou « » sur la terre ferme.
	var w := data.level(p.x, p.y)
	if w <= IslandData.SEC:
		if data.height(p.x, p.y) >= -0.02:
			return ""
		for q: Array in _pools:
			if p.distance_to(q[0]) < q[1]:
				return q[2]                  # un lagon communique avec la mer
		return "large" if afloat and high_sea(p) else "mer"
	if data.id() != "":
		for q: Array in _pools:
			if p.distance_to(q[0]) < q[1]:
				return q[2]
		return "lac"
	if w > 2.0 and p.distance_to(_spring) < 3.9:
		return "etang"
	if w < 2.0 and p.distance_to(Vector2(data.layout.bassin[0], data.layout.bassin[1])) < 6.4:
		return "lac"
	return "riviere" if data.current(p.x, p.y).length() > 0.09 else "etang"


func high_sea(p: Vector2) -> bool:
	## Loin de tout rivage : là où le fond descend, et au-delà de la carte.
	if data.id() != "":
		return false
	var half := data.size * 0.5 - 1.0
	return absf(p.x) > half or absf(p.y) > half or data.height(p.x, p.y) < LARGE


func level(p: Vector2) -> float:
	## Hauteur de la surface.
	var w := data.level(p.x, p.y)
	return w if w > IslandData.SEC else 0.0


func depth(p: Vector2) -> float:
	return level(p) - data.height(p.x, p.y)


func open_sky(p: Vector2) -> bool:
	## Rien au-dessus de cette eau : une ligne peut y tomber.
	return not cover.is_valid() or not cover.call(p)


func shore(p: Vector2, dir: Vector2, reach := 3.4) -> Vector2:
	## Premier point d'eau à l'air libre devant soi, assez loin du bord pour y poser un bouchon ; INF s'il n'y en a pas.
	for a: float in [0.0, 0.35, -0.35, 0.75, -0.75, 1.2, -1.2]:
		var d := dir.rotated(a)
		var s := 0.5
		while s <= reach:
			var q := p + d * s
			if kind(q) != "" and depth(q) > 0.18 and open_sky(q):
				return q + d * 0.35 if kind(q + d * 0.35) != "" and open_sky(q + d * 0.35) else q
			s += 0.25
	return Vector2.INF
