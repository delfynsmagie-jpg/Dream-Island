class_name Enseigne
extends Node3D
## L'enseigne d'un bâtiment : une planche peinte avec un dessin et un mot, devant et derrière, pour savoir d'un coup d'œil
## ce que c'est. Les maisons des villageois et celle du joueur n'en ont pas.

const HIGH := 0.62                   ## hauteur de la planche
const LETTER := 0.0044               ## mètres par pixel de police
const FONT := 88
const FAR := 52.0
## bâtiment -> [mot, dessin, hauteur, avancée devant, avancée derrière]
const TOUT := {
	"boutique": ["Boutique", "boutique", 2.60, 2.90, 2.88], "jardinerie": ["Jardinerie", "graine", 2.62, 3.05, 3.24],
	"port": ["Port", "ancre", 2.62, 2.80, 2.74], "atelier": ["Atelier", "marteau", 2.62, 2.84, 2.84],
	"musee": ["Musée", "musee", 3.42, 3.24, 2.92], "cafe": ["Café", "manger", 2.78, 2.86, 2.84],
	"couture": ["Vêtements", "cintre", 2.74, 3.22, 3.40], "mairie": ["Mairie", "mairie", 2.56, 3.44, 2.98],
	"salle_fetes": ["Salle des fêtes", "joie", 2.62, 2.96, 2.90], "loisirs": ["Jeux", "jeu", 2.72, 2.74, 2.68],
	"bibliotheque": ["Bibliothèque", "livre", 2.66, 2.62, 2.60], "gare": ["Gare", "gare", 2.92, 2.74, 2.34],
	"kiosque": ["Kiosque", "note", 2.56, 3.16, 3.14], "garage": ["Vélos et rollers", "velo", 2.70, 2.80, 2.70],
}

static var _wood: StandardMaterial3D
static var _boards := {}


static func word(b: String) -> String:
	return TOUT[b][0] if TOUT.has(b) else ""


static func make(b: String) -> Enseigne:
	if not TOUT.has(b):
		return null
	var e := Enseigne.new()
	e.name = "Enseigne"
	var t: Array = TOUT[b]
	e._side(t, float(t[3]), 0.0)
	e._side(t, float(t[4]), PI)
	return e


func _side(t: Array, out: float, turn: float) -> void:
	var wide := Style.F_TITRE.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x * LETTER
	var pic := 0.44
	var all := wide + pic + 0.12
	var root := Node3D.new()
	root.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -0.16)      # un peu penchée vers le ciel : la caméra regarde d'en haut
	root.position = Vector3(0, float(t[2]), out).rotated(Vector3.UP, turn)
	add_child(root)
	var board := MeshInstance3D.new()
	board.mesh = _board(snappedf(all + 0.42, 0.05))
	board.material_override = _paint()
	board.visibility_range_end = FAR
	root.add_child(board)
	var l := Label3D.new()
	l.text = t[0]
	l.font = Style.F_TITRE
	l.font_size = FONT
	l.outline_size = 0
	l.pixel_size = LETTER
	l.modulate = Color("#4a3a6b")
	l.shaded = false
	l.double_sided = false
	l.position = Vector3(pic * 0.5 + 0.06, 0.0, 0.062)
	l.visibility_range_end = FAR
	root.add_child(l)
	var s := Sprite3D.new()
	s.texture = Style.icon(t[1])
	s.pixel_size = pic / float(s.texture.get_width())
	s.modulate = Color("#e8735c")
	s.shaded = false
	s.double_sided = false
	s.position = Vector3(-all * 0.5 + pic * 0.5, 0.0, 0.062)
	s.visibility_range_end = FAR
	root.add_child(s)


static func _paint() -> StandardMaterial3D:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.vertex_color_use_as_albedo = true
		_wood.vertex_color_is_srgb = true
		_wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # lisible même à l'ombre du toit
	return _wood


static func dim(night: float) -> void:
	## La lumière du moment : pleine le jour, dorée et plus douce la nuit, comme sous une petite lampe.
	_paint().albedo_color = Color.WHITE.lerp(Color("#c9a578"), clampf(night, 0.0, 1.0))


static func _outline(w: float, h: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for c: Array in [[w * 0.5 - r, h * 0.5 - r, 0.0], [-w * 0.5 + r, h * 0.5 - r, PI * 0.5], [-w * 0.5 + r, -h * 0.5 + r, PI], [w * 0.5 - r, -h * 0.5 + r, PI * 1.5]]:
		for k in 6:
			p.append(Vector2(c[0], c[1]) + Vector2.from_angle(c[2] + k * PI * 0.1) * r)
	return p


static func _board(w: float) -> ArrayMesh:
	## Planche aux coins ronds : un cadre de bois, une face claire en léger relief.
	if _boards.has(w):
		return _boards[w]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slab(st, _outline(w, HIGH, 0.20), -0.05, 0.035, Color("#a8744c"))
	_slab(st, _outline(w - 0.13, HIGH - 0.13, 0.145), 0.035, 0.055, Color("#fff4dd"))
	_boards[w] = st.commit()
	return _boards[w]


static func _slab(st: SurfaceTool, o: PackedVector2Array, back: float, front: float, col: Color) -> void:
	var n := o.size()
	st.set_color(col)
	for i in n:
		var a := o[i]
		var b := o[(i + 1) % n]
		st.set_normal(Vector3(0, 0, 1))
		for v: Vector2 in [Vector2.ZERO, b, a]:
			st.add_vertex(Vector3(v.x, v.y, front))
		var m := (b - a).orthogonal().normalized() * -1.0
		if m.dot(a) < 0.0:
			m = -m
		st.set_normal(Vector3(m.x, m.y, 0))
		for v: Vector3 in [Vector3(a.x, a.y, front), Vector3(b.x, b.y, front), Vector3(b.x, b.y, back), Vector3(a.x, a.y, front), Vector3(b.x, b.y, back), Vector3(a.x, a.y, back)]:
			st.add_vertex(v)
