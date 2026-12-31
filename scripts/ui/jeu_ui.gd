class_name JeuUI
extends Control
## L'écran des petits jeux de l'île : la croix, le temps, le score, le manche et les gros boutons, et les points qui s'envolent.

signal quit

var pad: Manette
var score := 0
var icon := "etoile"                 ## devant le score
var left := -1.0                     ## secondes qu'il reste, -1 s'il n'y a pas de chrono
var limit := 60.0
var line := ""                       ## une petite phrase sous le score : l'enchaînement, le cap…
var gauge := -1.0                    ## une barre sous la phrase, -1 : pas de barre
var gauge_col := Style.MENTHE
var paint := Callable()              ## dessin en plus : (toile, police) -> void

var _face: Control
var _close: Bouton
var _shown := 0.0
var _pops: Array = []                ## [texte, endroit du monde, temps, couleur, taille]
var _big := ""
var _big_t := 0.0
var _big_col := Color.WHITE
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	pad = Manette.new()
	add_child(pad)
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_close = Bouton.cross(func() -> void: quit.emit())
	add_child(_close)


func big(text: String, col := Color.WHITE, seconds := 1.0) -> void:
	_big = text
	_big_col = col
	_big_t = seconds


func pop(text: String, at: Vector3, col := Color("#ffe08a"), px := 34) -> void:
	_pops.append([text, at, 0.0, col, px])


func stick() -> Vector2:
	## Le manche, ou les flèches du clavier.
	var k := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	return (pad.stick + k).limit_length(1.0)


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	_shown = lerpf(_shown, score, 1.0 - exp(-delta * 9.0))
	for p: Array in _pops:
		p[2] += delta
	_pops = _pops.filter(func(p: Array) -> bool: return p[2] < 1.15)
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	_face.queue_redraw()


func text(f: Font, t: String, at: Vector2, s: int, col: Color, center := false) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.85 * col.a))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw_face() -> void:
	var m := Style.safe_margins(self)
	var x := m.x + 98.0
	var s := str(roundi(_shown))
	var w := Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	_face.draw_style_box(Style.box(Color(Style.CREME, 0.95), 32, 0, 6), Rect2(x, m.y + 8.0, w + 76.0, 64))
	_face.draw_texture_rect(Style.icon(icon), Rect2(x + 14, m.y + 20, 40, 40), false, Color("#f7b531"))
	_face.draw_string(Style.F_TITRE, Vector2(x + 60, m.y + 52), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.NUIT)
	if line != "":
		text(Style.F_TITRE, line, Vector2(x + 4, m.y + 104), 27, Color("#ffe9a8"))
	if gauge >= 0.0:
		var r := Rect2(x + 4, m.y + (118 if line != "" else 84), 210, 14)
		_face.draw_style_box(Style.box(Color(Style.NUIT, 0.45), 7, 0, 0), r)
		if gauge > 0.02:
			_face.draw_style_box(Style.box(gauge_col, 7, 0, 0), Rect2(r.position, Vector2(maxf(14.0, r.size.x * clampf(gauge, 0.0, 1.0)), r.size.y)))
	if left >= 0.0:
		var o := Vector2(size.x * 0.5, m.y + 54.0)
		var n := ceili(left)
		var hurry := n <= 10
		_face.draw_circle(o, 50, Color(Style.CREME, 0.95), true, -1, true)
		_face.draw_arc(o, 43, 0, TAU, 64, Color(Style.NUIT, 0.12), 8.0, true)
		_face.draw_arc(o, 43, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / limit, 0.0, 1.0), 64, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
		var c := Style.F_TITRE.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		_face.draw_string(Style.F_TITRE, o + Vector2(-c * 0.5, 13), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Style.CORAIL if hurry else Style.NUIT)
	var eye := get_viewport().get_camera_3d()
	if eye:
		for p: Array in _pops:
			if not eye.is_position_behind(p[1]):
				text(Style.F_TITRE, p[0], eye.unproject_position(p[1]) - Vector2(0, 30.0 + p[2] * 70.0), int(p[4]), Color(p[3], 1.0 - clampf((p[2] - 0.75) / 0.4, 0.0, 1.0)), true)
	if paint.is_valid():
		paint.call(_face)
	if _big_t > 0.0 and _big != "":
		var z := 1.0 + 0.22 * clampf(_big_t - 0.75, 0.0, 1.0)
		text(Style.F_TITRE, _big, Vector2(size.x * 0.5, size.y * 0.40), int(88 * z), Color(_big_col, clampf(_big_t * 4.0, 0.0, 1.0)), true)
