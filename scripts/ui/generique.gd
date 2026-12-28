class_name GeneriqueUI
extends Control
## Ce qui s'écrit sur l'image pendant une scène : deux bandes sombres, les répliques, un titre, et le générique qui défile.

const VITESSE := 62.0                ## pixels par seconde

var skipped := false
var length := 0.0                    ## durée du générique, en secondes

var _bars := 0.0
var _dim := 0.0                      ## l'image s'assombrit un peu derrière le générique
var _name: Label
var _line: Label
var _title: Label
var _sub: Label
var _roll: Control
var _y := 0.0
var _tall := 0.0
var _skip: Bouton
var _t := 0.0
var _fade: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_name = _text(26, Color("#ffe08a"), Style.F_SOUS)
	_line = _text(31, Color("#fffaf0"), Style.F_SOUS)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title = _text(84, Color("#fff6dc"), Style.F_TITRE)
	_sub = _text(34, Color("#ffe9b8"), Style.F_SOUS)
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_skip = Bouton.pill("Passer", Color(0.16, 0.14, 0.30, 0.72), "", 24)
	_skip.modulate.a = 0.0
	_skip.pressed.connect(func() -> void:
		skipped = true
		_skip.enabled = false)
	add_child(_skip)
	resized.connect(_layout)
	_layout()


func _text(px: int, col: Color, font: Font) -> Label:
	var l := Style.label("", px, col, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.10, 0.08, 0.22, 0.85))
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _layout() -> void:
	var s := size
	var m := Style.safe_margins(self)
	_name.position = Vector2(0, s.y - 134.0)
	_name.size = Vector2(s.x, 36)
	_line.position = Vector2(s.x * 0.14, s.y - 98.0)
	_line.size = Vector2(s.x * 0.72, 88)
	_title.position = Vector2(0, s.y * 0.34)
	_title.size = Vector2(s.x, 110)
	_sub.position = Vector2(0, s.y * 0.34 + 116.0)
	_sub.size = Vector2(s.x, 46)
	_skip.size = _skip.custom_minimum_size
	_skip.position = Vector2(s.x - _skip.size.x - 26.0 - m.z, 20.0 + m.y)
	queue_redraw()


func _draw() -> void:
	if _dim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.18, 0.40 * _dim))
	draw_rect(Rect2(0, 0, size.x, size.y * 0.10 * _bars), Color(0.06, 0.05, 0.14, 0.92))
	draw_rect(Rect2(0, size.y - 142.0 * _bars, size.x, 143.0), Color(0.06, 0.05, 0.14, 0.92))


func _process(delta: float) -> void:
	_t += delta
	var b := move_toward(_bars, 1.0 if _roll == null else 0.0, delta * 1.6)
	var d := move_toward(_dim, 0.0 if _roll == null else 1.0, delta * 0.6)
	if b != _bars or d != _dim:
		_bars = b
		_dim = d
		queue_redraw()
	_skip.modulate.a = move_toward(_skip.modulate.a, 0.9 if _t > 2.0 and not skipped else 0.0, delta * 2.0)
	if _roll != null:
		_y -= VITESSE * Style.ts(100) / 100.0 * delta
		_roll.position.y = _y


func say(who: String, text: String, col := Color("#ffe08a")) -> void:
	_name.text = who
	_name.add_theme_color_override("font_color", col.lightened(0.35))
	_line.text = text
	for l: Label in [_name, _line]:
		l.modulate.a = 0.0
		create_tween().tween_property(l, "modulate:a", 1.0, 0.25)


func title(big: String, small: String, secs: float) -> void:
	## Un titre au milieu de l'image, qui s'efface tout seul.
	_title.text = big
	_sub.text = small
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * 0.94
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_title, "modulate:a", 1.0, 0.7)
	_fade.parallel().tween_property(_title, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade.parallel().tween_property(_sub, "modulate:a", 1.0, 0.9).set_delay(0.5)
	_fade.tween_interval(maxf(0.1, secs - 2.4))
	_fade.tween_property(_title, "modulate:a", 0.0, 0.8)
	_fade.parallel().tween_property(_sub, "modulate:a", 0.0, 0.8)


func roll(lines: Array) -> void:
	## Le générique monte sur l'image. lines : [[genre, texte], …]
	say("", "")
	_roll = Control.new()
	_roll.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_roll)
	move_child(_roll, 0)
	var y := 0.0
	for l: Array in lines:
		match String(l[0]):
			"vide":
				y += 52.0
				continue
			"logo":
				var r := TextureRect.new()
				r.texture = load("res://assets/identite/logo.png")
				r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				r.mouse_filter = MOUSE_FILTER_IGNORE
				r.size = Vector2(620, 290)
				r.position = Vector2((size.x - 620.0) * 0.5, y)
				_roll.add_child(r)
				y += 300.0
				continue
		var px: int = {"titre": 58, "texte": 33, "petit": 26}[l[0]]
		var t := _text(px, {"titre": Color("#ffe9b0"), "texte": Color("#fffaf0"), "petit": Color("#ffc8dc")}[l[0]], Style.F_TITRE if l[0] == "titre" else Style.F_SOUS)
		remove_child(t)
		_roll.add_child(t)
		t.text = l[1]
		t.position = Vector2(0, y)
		var h := Style.ts(px) * 1.45
		t.size = Vector2(size.x, h)
		y += h
	_tall = y
	_y = size.y + 10.0
	_roll.position.y = _y
	length = (_tall + size.y * 0.62) / (VITESSE * Style.ts(100) / 100.0)
