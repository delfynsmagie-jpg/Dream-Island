class_name Interrupteur
extends Control
## Interrupteur avec libellé : toute la ligne est tactile.

signal toggled(on: bool)

var label := ""
var on := false

var _k := 0.0
var _from := Vector2.INF


func _init(t: String, v: bool) -> void:
	label = t
	on = v
	_k = 1.0 if v else 0.0
	custom_minimum_size = Vector2(420, 62)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS


func _gui_input(e: InputEvent) -> void:
	var p := Vector2.INF
	var down := false
	if e is InputEventScreenTouch:
		p = e.position
		down = e.pressed
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		p = e.position
		down = e.pressed
	if p == Vector2.INF:
		return
	if down:
		_from = get_global_transform() * p
	elif _from != Vector2.INF:
		if _from.distance_to(get_global_transform() * p) < 18.0:
			on = not on
			Son.ui()
			Settings.vibrate(10)
			toggled.emit(on)
		_from = Vector2.INF


func _process(delta: float) -> void:
	var t := 1.0 if on else 0.0
	if absf(_k - t) > 0.001:
		_k = lerpf(_k, t, 1.0 - exp(-delta * 18.0))
		queue_redraw()


func _draw() -> void:
	var fs := Style.ts(26)
	draw_string(Style.F_SOUS, Vector2(2, size.y * 0.5 + fs * 0.34), Langue.t(label), HORIZONTAL_ALIGNMENT_LEFT, size.x - 120, fs, Style.NUIT)
	var r := Rect2(size.x - 104, size.y * 0.5 - 23, 86, 46)
	draw_style_box(Style.box(Color("#d9d1c2").lerp(Style.MENTHE, _k), 23, 0, 0), r)
	draw_circle(r.position + Vector2(23 + 40 * _k, 24), 19, Color(0.2, 0.15, 0.35, 0.18), true, -1, true)
	draw_circle(r.position + Vector2(23 + 40 * _k, 22), 18, Color.WHITE, true, -1, true)
