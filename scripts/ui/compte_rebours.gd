class_name CompteRebours
extends Control
## Les dix dernières secondes de l'année, en très grand, au milieu de l'écran. Rien à toucher.

var n := 0:
	set(v):
		if v != n:
			n = v
			_t = 0.0
var word := ""

var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var calm: bool = Settings.get_v("reduce_motion")
	var big := int(200.0 * (1.0 if calm else 1.0 + 0.35 * exp(-_t * 9.0)))
	var a := clampf(1.30 - _t, 0.0, 1.0)
	_line(str(n), size.y * 0.46, big, 26, Color(Color("#ffd45e"), a), a)
	_line(Langue.t(word), size.y * 0.46 + 62.0, Style.ts(32), 12, Color.WHITE, 1.0)


func _line(s: String, y: float, px: int, edge: int, col: Color, a: float) -> void:
	var at := Vector2((size.x - Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) * 0.5, y)
	draw_string_outline(Style.F_TITRE, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, Color(0.16, 0.13, 0.32, 0.85 * a))
	draw_string(Style.F_TITRE, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
