class_name Circuit
extends RefCounted
## Le tracé d'une piste de course : son milieu, mètre après mètre, sa largeur, et tout ce qui est posé dessus. Les nombres sont fabriqués
## en même temps que les images (tools/art/aventures_piste.py et circuits.py) : on roule exactement là où l'on voit la piste.

static var _all := {}

var id := ""
var d := {}
var long := 1.0
var large := 3.0
var pas := 1.0

var _c := PackedVector3Array()
var _t := PackedVector2Array()


static func of(name_: String) -> Circuit:
	if not _all.has(name_):
		_all[name_] = Circuit.new(name_)
	return _all[name_]


func _init(name_ := "piste") -> void:
	id = name_
	d = Db.read_json("res://data/%s.json" % name_)
	long = float(d.long)
	large = float(d.large)
	pas = float(d.pas)
	for p: Array in d.centre:
		_c.append(Vector3(p[0], p[1], p[2]))
	var n := _c.size()
	for i in n:
		var a := _c[posmod(i - 1, n)]
		var b := _c[(i + 1) % n]
		_t.append(Vector2(b.x - a.x, b.z - a.z).normalized())


func list(what: String) -> Array:
	return d.get(what, [])


func at(s: float, u: float, lift := 0.0) -> Vector3:
	## Un endroit de la piste : s mètres depuis le départ, u mètres vers la droite du milieu.
	var n := _c.size()
	var k := fposmod(s, long) / pas
	var i := int(k) % n
	var j := (i + 1) % n
	var f := k - floorf(k)
	var t := _t[i].lerp(_t[j], f)
	var p := _c[i].lerp(_c[j], f)
	return Vector3(p.x - t.y * u, p.y + lift, p.z + t.x * u)


func heading(s: float) -> float:
	## Orientation d'un modèle qui regarde vers l'avant de la course.
	var n := _c.size()
	var k := fposmod(s, long) / pas
	var i := int(k)
	var t := _t[i % n].lerp(_t[(i + 1) % n], k - i)
	return atan2(t.x, t.y)


func bend(s: float) -> float:
	## Courbure : combien le cap tourne par mètre (positif quand la piste tourne vers u négatif).
	return angle_difference(heading(s - 1.5), heading(s + 1.5)) / 3.0


func slope(s: float) -> float:
	## Pente, en mètres montés par mètre parcouru.
	return (at(s + 0.8, 0.0).y - at(s - 0.8, 0.0).y) / 1.6


func ahead(s: float, target: float) -> float:
	## Distance qui reste jusqu'à un endroit de la boucle ; négative si l'on vient de le passer.
	return wrapf(target - s, -long * 0.5, long * 0.5)


func strip(s0: float, s1: float, u0: float, u1: float, lift := 0.035) -> ArrayMesh:
	## Une bande collée à la piste.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 8
	for k in N + 1:
		var s := lerpf(s0, s1, float(k) / N)
		for j in 3:
			st.set_uv(Vector2(j * 0.5, float(k) / N))
			st.set_normal(Vector3.UP)
			st.add_vertex(at(s, lerpf(u0, u1, j * 0.5), lift))
	for k in N:
		for j in 2:
			var a := k * 3 + j
			for v: int in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				st.add_index(v)
	return st.commit()
