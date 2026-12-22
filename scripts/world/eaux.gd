class_name Eaux
extends RefCounted
## Eaux de l'île : mer, rivière, lac (bassin de la cascade) et étang (source du plateau). Sorte et niveau en tout point.

const NOMS := {"mer": "la mer", "riviere": "la rivière", "lac": "le lac", "etang": "l'étang"}
const LAC := 0.785
const HAUT := 4.885

var data: IslandData
var points := {"mer": [], "riviere": [], "lac": [], "etang": []}      ## endroits assez profonds pour un poisson

var _river: Array[Vector3] = []      ## fil de la rivière : x, niveau, z
var _upper: Array[Vector3] = []
var _spring := Vector2(-3.8, -32.2)


func _init(d: IslandData) -> void:
	data = d
	_river = _spine("riviere")
	_upper = _spine("ruisseau_haut")
	var m := Modeles.mesh("ile_eau", "source")
	if m:
		var c := m.get_aabb().get_center()
		_spring = Vector2(c.x, c.z)
	for i in range(-56, 57):
		for j in range(-56, 57):
			var p := Vector2(i, j)
			var k := kind(p)
			if k == "" or depth(p) < (0.45 if k == "mer" else 0.30):
				continue
			# en mer, on reste à portée du rivage
			if k == "mer" and (p.length() > 54.0 or data.height(p.x * 0.80, p.y * 0.80) < -0.35):
				continue
			points[k].append(p)


static func _spine(n: String) -> Array[Vector3]:
	## Points du milieu d'un ruban d'eau (là où UV.x vaut zéro).
	var out: Array[Vector3] = []
	var m := Modeles.mesh("ile_eau", n)
	if m == null:
		return out
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in v.size():
		if absf(uv[i].x) < 0.02:
			out.append(v[i])
	return out


static func _near(line: Array[Vector3], p: Vector2) -> Array:
	## [distance, niveau] au point le plus proche du fil de l'eau.
	var bd := 1e9
	var y := 0.0
	for q in line:
		var d := Vector2(q.x, q.z).distance_squared_to(p)
		if d < bd:
			bd = d
			y = q.y
	return [sqrt(bd), y]


func wet(p: Vector2) -> bool:
	return data.zone(p.x, p.y) == IslandData.Zone.EAU or data.height(p.x, p.y) < -0.02


func kind(p: Vector2) -> String:
	## Sorte d'eau à cet endroit, ou « » sur la terre ferme.
	if not wet(p):
		return ""
	var L: Dictionary = data.layout
	if data.height(p.x, p.y) > 2.0:
		return "etang" if p.distance_to(_spring) < 3.9 else "riviere"
	if p.distance_to(Vector2(L.bassin[0], L.bassin[1])) < 6.4 and data.height(p.x, p.y) > -0.3:
		return "lac"
	if _near(_river, p)[0] < 3.6 or (absf(p.x) < 7.0 and p.y > 8.0 and p.length() < 33.5):
		return "riviere"
	return "mer"


func level(p: Vector2) -> float:
	## Hauteur de la surface.
	match kind(p):
		"lac":
			return LAC
		"etang":
			return HAUT
		"riviere":
			if data.height(p.x, p.y) > 2.0:
				return HAUT
			var n := _near(_river, p)
			return float(n[1]) if n[0] < 4.5 else 0.0
	return 0.0


func depth(p: Vector2) -> float:
	return level(p) - data.height(p.x, p.y)


func shore(p: Vector2, dir: Vector2, reach := 3.4) -> Vector2:
	## Premier point d'eau devant soi, assez loin du bord pour y poser un bouchon ; INF s'il n'y en a pas.
	for a: float in [0.0, 0.35, -0.35, 0.75, -0.75, 1.2, -1.2]:
		var d := dir.rotated(a)
		var s := 0.5
		while s <= reach:
			var q := p + d * s
			if kind(q) != "" and depth(q) > 0.18:
				return q + d * 0.35 if kind(q + d * 0.35) != "" else q
			s += 0.25
	return Vector2.INF
