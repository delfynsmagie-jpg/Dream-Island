class_name Fanfare
extends Control
## Un très grand moment, en haut de l'écran : un titre et une phrase, sur un ruban. Rien à toucher.

static var alive := 0                ## combien à l'écran : les petites nouvelles attendent leur tour

var _title := ""
var _line := ""
var _t := 0.0
var _out := false


func _init(title := "", line := "") -> void:
	_title = title
	_line = line


func _enter_tree() -> void:
	alive += 1


func _exit_tree() -> void:
	alive -= 1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func leave() -> void:
	_out = true
	_t = minf(_t, 0.35)


func _process(delta: float) -> void:
	_t += -delta if _out else delta
	if _out and _t <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := smoothstep(0.0, 0.35, _t)
	var big := Style.ts(66)
	var small := Style.ts(28)
	var c := Vector2(size.x * 0.5, 150.0 - 60.0 * (1.0 - a))
	var room := size.x - 160.0
	var w1 := Style.F_TITRE.get_string_size(Langue.t(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	if w1 > room:
		big = int(big * room / w1)
		w1 = room
	var w2 := Style.F_FORT.get_string_size(Langue.t(_line), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	if w2 > room - 60.0:
		small = int(small * (room - 60.0) / w2)
		w2 = room - 60.0
	draw_string_outline(Style.F_TITRE, c - Vector2(w1 * 0.5, 0), Langue.t(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, big, 16, Color(0.16, 0.13, 0.32, 0.85 * a))
	draw_string(Style.F_TITRE, c - Vector2(w1 * 0.5, 0), Langue.t(_title), HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(Color("#ffd45e"), a))
	var b := Rect2(c.x - w2 * 0.5 - 30.0, c.y + 22.0, w2 + 60.0, small + 26.0)
	draw_style_box(Style.box(Color(Style.CREME, 0.96 * a), 26, 0, 6), b)
	draw_string(Style.F_FORT, Vector2(c.x - w2 * 0.5, b.position.y + b.size.y * 0.5 + small * 0.34), Langue.t(_line), HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(Style.NUIT, a))
