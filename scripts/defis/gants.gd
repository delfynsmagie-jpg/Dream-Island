class_name Gants
extends Node3D
## Une paire de gants de mousse montés sur ressorts : ils flottent devant celui qui les porte, et partent d'un coup.

const REPOS := [Vector3(-0.27, 0.60, 0.30), Vector3(0.27, 0.60, 0.30)]
const ALLONGE := 1.12

var big := 0.0                       ## le Grand Boum gonfle les gants
var tired := false

var _g: Array[Node3D] = []
var _s: Array[MeshInstance3D] = []
var _out := [0.0, 0.0]               ## 0 : au repos ; 1 : tendu
var _t := [9.0, 9.0]
var _strong := false
var _clock := randf() * 9.0
var _aim := 0.0                      ## on arme le coup
static var _coil: ArrayMesh


static func wear(body: Node3D, col: Color) -> Gants:
	var g := Gants.new()
	g.name = "Gants"
	body.add_child(g)
	for k in 2:
		var h := Node3D.new()
		g.add_child(h)
		var m := MeshInstance3D.new()
		m.mesh = Modeles.mesh("defis", "gant")
		m.material_override = LieuSpecial.neon({"teinte_a": col})
		m.rotation_degrees = Vector3(90, 0, 0)       # il pointe devant nous
		m.scale = Vector3(-1.45 if k == 0 else 1.45, 1.45, 1.45)
		h.add_child(m)
		g._g.append(h)
		var s := MeshInstance3D.new()
		s.mesh = _spring()
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = Color("#e9e4f7")
		s.material_override = sm
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(s)
		g._s.append(s)
	return g


static func _spring() -> ArrayMesh:
	## Un ressort d'un mètre, couché vers +z.
	if _coil:
		return _coil
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var ring := 4
	for i in n:
		for j in ring:
			var q := []
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = c[0] * TAU * 6.0 / n
				var mid := Vector3(cos(a) * 0.055, sin(a) * 0.055, float(c[0]) / n)
				var b: float = c[1] * TAU / ring
				q.append(mid + (Vector3(cos(a), sin(a), 0) * cos(b) + Vector3(0, 0, 1) * sin(b) * 0.4) * 0.013)
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	st.generate_normals()
	_coil = st.commit()
	return _coil


func punch(k: int, strong := false) -> void:
	_t[k % 2] = 0.0
	_strong = strong


func arm(on: float) -> void:
	_aim = on


func _process(delta: float) -> void:
	_clock += delta
	for k in 2:
		_t[k] = float(_t[k]) + delta
		var t: float = _t[k]
		var o := 0.0
		if t < 0.09:
			o = t / 0.09
		elif t < 0.30:
			o = 1.0 - (t - 0.09) / 0.21
		_out[k] = o
		var rest: Vector3 = REPOS[k] + Vector3(sin(_clock * 2.1 + k * 2.0) * 0.015, sin(_clock * 3.3 + k * 1.6) * 0.035, -0.20 * _aim * (1.0 if k == 1 else 0.3))
		if tired:
			rest += Vector3(0, -0.36, 0.05)
		var tip := Vector3(REPOS[k].x * 0.25, 0.62, 0.40 + ALLONGE * (1.22 if _strong else 1.0))
		var at := rest.lerp(tip, o)
		_g[k].position = at
		_g[k].scale = Vector3.ONE * (1.0 + 0.35 * o * (1.6 if _strong else 1.0) + 0.9 * big)
		var from := rest * Vector3(1, 1, 0) + Vector3(0, 0, 0.10)
		var d := at - from
		_s[k].visible = o > 0.05
		if _s[k].visible:
			_s[k].position = from
			_s[k].basis = Basis.looking_at(-d.normalized()).scaled_local(Vector3(1, 1, d.length()))
