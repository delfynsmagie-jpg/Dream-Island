class_name Decoupe
extends Node3D
## Un aliment sur la planche à découper : le vrai, en trois dimensions. Chaque coup de couteau en détache une tranche ; à la fin, les morceaux
## sautent dans le saladier.

const LONG := 0.215                  ## la place qu'il prend sur la planche
const HAUT := 0.115

static var _tints := {}

var id := ""
var strokes := 3                     ## coups qu'il faut
var n := 0                           ## coups donnés

var _parts: Array[MeshInstance3D] = []
var _cuts: Array[float] = []         ## où passe chaque coup, le long de la planche


static func hue(d: String) -> Color:
	## La couleur d'un aliment : la moyenne de son modèle, sans ses ombres.
	if _tints.has(d):
		return _tints[d]
	var sum := Vector3.ZERO
	var w := 0.0
	var mesh := Modeles.item(d)
	var t := Modeles.colors(d, 0)
	for s in mesh.get_surface_count() if mesh else 0:
		var a := mesh.surface_get_arrays(s)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var z: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		for i in range(0, c.size(), 3):
			var q := c[i]
			var k := int(z[i].x + 0.5) if i < z.size() else 0
			if k > 0:
				q *= t[clampi(k - 1, 0, 2)]
			var f := 0.15 + q.s               # les parties vives comptent plus que les tiges et les socles
			sum += Vector3(q.r, q.g, q.b) * f
			w += f
	_tints[d] = Color(sum.x / w, sum.y / w, sum.z / w) if w > 0.0 else Color("#e8b070")
	return _tints[d]


static func make(d: String, count: int) -> Decoupe:
	var o := Decoupe.new()
	o.id = d
	o.strokes = count
	o._lay()
	return o


func _lay() -> void:
	## Couché, sa plus grande longueur le long de la planche.
	var mesh := Modeles.item(id)
	var b := mesh.get_aabb()
	var axis := Vector3.RIGHT
	var turn := Basis.IDENTITY
	if b.size.y > maxf(b.size.x, b.size.z) * 1.15:
		axis = Vector3.UP
		turn = Basis(Vector3.BACK, -PI * 0.5)
	elif b.size.z > b.size.x * 1.10:
		axis = Vector3.BACK
		turn = Basis(Vector3.UP, PI * 0.5)
	var box := Transform3D(turn, Vector3.ZERO) * b
	var k := minf(LONG / box.size.x, HAUT / box.size.y)
	var lo := b.position.dot(axis)
	var far := b.size.dot(axis)
	var mid := box.get_center()
	var flesh := hue(id).lerp(Color("#fff4de"), 0.50)
	var t := Modeles.colors(id, 0)
	for i in strokes + 1:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/tranche.gdshader")
		for j in 3:
			m.set_shader_parameter(["teinte_a", "teinte_b", "teinte_c"][j], t[j])
		m.set_shader_parameter("axe", axis)
		m.set_shader_parameter("de", lo + far * i / (strokes + 1) - (1.0 if i == 0 else 0.0))
		m.set_shader_parameter("fin", lo + far * (i + 1) / (strokes + 1) + (1.0 if i == strokes else 0.0))
		m.set_shader_parameter("chair", flesh)
		mi.material_override = m
		mi.transform = Transform3D(turn.scaled(Vector3.ONE * k), Vector3(-mid.x * k, -box.position.y * k, -mid.z * k))
		mi.set_meta("la", mi.position)
		mi.set_meta("mi", (float(i) + 0.5) / (strokes + 1) * LONG - LONG * 0.5)
		add_child(mi)
		_parts.append(mi)
	for i in strokes:
		_cuts.append((float(strokes - i) / (strokes + 1) - 0.5) * box.size.x * k)


func blade() -> float:
	## Où le couteau va tomber, le long de la planche.
	return _cuts[mini(n, strokes - 1)] if not _cuts.is_empty() else 0.0


func cut() -> bool:
	## Un coup de couteau. Vrai quand tout est coupé.
	if n >= strokes:
		return true
	var i := strokes - n                 # on commence par le bout, et la tranche se couche
	n += 1
	for j in range(i, _parts.size()):
		var p := _parts[j]
		var to: Vector3 = p.get_meta("la") + Vector3(0.011 * (j - i + 1) + 0.006, 0, 0)
		p.set_meta("la", to)
		var tw := p.create_tween()
		tw.tween_property(p, "position", to, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n >= strokes


func jump_to(at: Vector3) -> void:
	## Les morceaux sautent là-dedans, l'un après l'autre, puis il n'y a plus rien sur la planche.
	var last := 0.0
	for j in _parts.size():
		var p := _parts[j]
		var from := p.global_position
		var size_ := p.scale
		var wait := j * 0.035
		var spin := randf_range(-2.2, 2.2)
		var turned := p.global_basis.orthonormalized()
		var tw := create_tween()
		tw.tween_interval(wait)
		tw.tween_method(func(k: float) -> void:
			p.global_transform = Transform3D(Basis(Vector3.BACK, spin * k) * turned, from.lerp(at, k) + Vector3(0, sin(k * PI) * 0.15, 0))
			p.scale = size_ * lerpf(1.0, 0.55, k), 0.0, 1.0, 0.24)
		tw.tween_callback(p.hide)
		last = maxf(last, wait + 0.26)
	get_tree().create_timer(last).timeout.connect(queue_free)
