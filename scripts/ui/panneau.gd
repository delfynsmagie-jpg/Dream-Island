class_name Panneau
extends Control
## Base des fenêtres (sac, réglages, carte) : fond assombri, carte claire, titre et bouton fermer.

signal closed

var body: Control
var card: Control
var heading := ""
var card_size := Vector2(1080, 620)

var _open := 0.0
var _want := true
var _x: Bouton
var _glass: Control                  ## vitre posée devant pendant que la fenêtre s'ouvre ou se ferme : un doigt qui tremble ne touche qu'une fois


func _init(title_text := "", s := Vector2(1080, 620)) -> void:
	heading = title_text
	card_size = s


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	card = Control.new()
	card.draw.connect(_draw_card)
	card.mouse_filter = MOUSE_FILTER_STOP
	add_child(card)
	body = Control.new()
	body.mouse_filter = MOUSE_FILTER_PASS
	card.add_child(body)
	_x = Bouton.disc("fermer", 76, Style.CORAIL, Color.WHITE)
	_x.sound = "ui_fermer"
	_x.pressed.connect(close)
	card.add_child(_x)
	resized.connect(_layout)
	_build()
	_layout()
	_glaze()


func _glaze() -> void:
	if _glass != null:
		return
	_glass = Control.new()
	_glass.name = "Vitre"
	_glass.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_glass.mouse_filter = MOUSE_FILTER_STOP
	add_child(_glass)


func _build() -> void:
	pass


func _layout() -> void:
	var m := Style.safe_margins(self)
	var s := Vector2(minf(card_size.x, size.x - m.x - m.z), minf(card_size.y, size.y - 36.0))
	card.size = s
	card.position = ((size - s) * 0.5).round()
	card.pivot_offset = s * 0.5
	body.position = Vector2(34, 92 if heading != "" else 34)
	body.size = s - Vector2(68, body.position.y + 30)
	_x.position = Vector2(s.x - 62, -16)
	card.queue_redraw()


func close() -> void:
	if _want:
		_want = false
		_glaze()
		closed.emit()


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if _want else 0.0, delta * 6.0)
	modulate.a = _open
	var e := 1.0 - pow(1.0 - _open, 3.0)
	card.scale = Vector2.ONE * lerpf(0.92, 1.0, e)
	queue_redraw()
	if _glass != null and _want and _open >= 1.0:
		_glass.queue_free()
		_glass = null
	if not _want and _open <= 0.0:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.11, 0.26, 0.46))


func _draw_card() -> void:
	var r := Rect2(Vector2.ZERO, card.size)
	card.draw_style_box(Style.box(Style.CREME, 48, 0, 22), r)
	if heading != "":
		var fs := Style.ts(38)
		card.draw_string(Style.F_TITRE, Vector2(44, 62), Langue.t(heading), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.NUIT)
		var w := Style.F_TITRE.get_string_size(Langue.t(heading), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		card.draw_style_box(Style.box(Style.PECHE, 4, 0, 0), Rect2(44, 73, w * 0.55, 7))


static func scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 14
	return s
