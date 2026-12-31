class_name RegateUI
extends Control
## L'écran de la régate : la place, les portes passées, le temps, et une flèche vers la suivante.

signal quit

var race: Regate
var pad: Manette
var _close: Bouton
var _face: Control
var _big := ""
var _big_t := 0.0
var _big_col := Color.WHITE
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	pad = Manette.new()
	pad.tip = "Glisse pour naviguer"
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


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	_face.queue_redraw()


func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := false) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.80))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw_face() -> void:
	if race == null or race.racers.is_empty():
		return
	var m := Style.safe_margins(self)
	var x := m.x + 96.0
	var c := size.x * 0.5
	var n := race.place_of(race.racers[0])
	_text(Style.F_TITRE, RollerUI.nth(n), Vector2(x, m.y + 66.0), 74, Color("#ffd45e") if n == 1 else Color.WHITE)
	_text(Style.F_FORT, "sur %d" % race.racers.size(), Vector2(x + 4.0, m.y + 96.0), 24, Color(1, 1, 1, 0.92))
	_face.draw_style_box(Style.box(Color(Style.CREME, 0.94), 26, 0, 6), Rect2(c - 180, m.y + 6, 360, 58))
	_face.draw_string(Style.F_TITRE, Vector2(c - 156, m.y + 45), Langue.t("Porte %d/%d" % [mini(int(race.racers[0].k) + 1, race.gates.size()), race.gates.size()]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.NUIT)
	_face.draw_string(Style.F_TITRE, Vector2(c + 50, m.y + 45), Langue.t(RollerUI.clock(race.time)), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.CORAIL)
	# qui est juste devant, ou juste derrière
	var l := race.order()
	var i := l.find(race.racers[0])
	if race.running:
		if i > 0:
			_text(Style.F_FORT, "Devant : %s" % l[i - 1].nom, Vector2(c, m.y + 94), 23, Color("#ffe9a8"), true)
		elif l.size() > 1:
			_text(Style.F_FORT, "Derrière : %s" % l[1].nom, Vector2(c, m.y + 94), 23, Color(1, 1, 1, 0.9), true)
		var g := race.next_gate()
		if g != Vector3.INF:
			_arrow(g)
	if _big_t > 0.0 and _big != "":
		var a := clampf(_big_t * 4.0, 0.0, 1.0)
		_text(Style.F_TITRE, _big, Vector2(c, size.y * 0.40), int(92 * (1.0 + 0.22 * clampf(_big_t - 0.6, 0.0, 1.0))), Color(_big_col, a), true)


func _arrow(p: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var behind := cam.is_position_behind(p)
	var q := cam.unproject_position(p + Vector3(0, 2.6, 0))
	var r := Rect2(Vector2.ZERO, size).grow_individual(-150, -140, -150, -200)
	if not behind and r.has_point(q):
		var y := q.y - 8.0 - 7.0 * sin(_t * 6.0)
		_face.draw_colored_polygon(PackedVector2Array([Vector2(q.x - 24, y - 30), Vector2(q.x + 24, y - 30), Vector2(q.x, y)]), Color("#ffd45e"))
		return
	var o := r.get_center()
	var d := (q - o).normalized()
	if behind:
		d = Vector2(-signf(d.x) if absf(d.x) > 0.02 else 1.0, 0.25).normalized()
	var k := minf(r.size.x * 0.5 / maxf(absf(d.x), 0.001), r.size.y * 0.5 / maxf(absf(d.y), 0.001))
	var at := o + d * k
	var nrm := Vector2(-d.y, d.x)
	_face.draw_circle(at, 42.0, Color(Style.NUIT, 0.60), true, -1, true)
	_face.draw_colored_polygon(PackedVector2Array([at + d * 27, at - d * 14 + nrm * 21, at - d * 5, at - d * 14 - nrm * 21]), Color("#ffd45e"))
