class_name Jauges
extends Control
## Faim et soif, en haut de l'écran : deux petites barres. On les touche pour manger ou savoir où boire.

signal pressed

const W := 158.0
const H := 60.0

var _shown := [100.0, 100.0]
var _t := 0.0
var _pop := [0.0, 0.0]
var _down := false
var _card := Style.box(Color(Style.CREME, 0.94), 30, 0, 8)
var _slot := Style.box(Color(Style.NUIT, 0.13), 7, 0, 0)
var _full := [Style.box(Color.WHITE, 7, 0, 0), Style.box(Color.WHITE, 7, 0, 0)]
var _shine := Style.box(Color(1, 1, 1, 0.32), 4, 0, 0)
var _drawn := []


func _ready() -> void:
	size = Vector2(W, H)
	custom_minimum_size = size
	mouse_filter = MOUSE_FILTER_STOP


func pulse(k: int) -> void:
	_pop[k] = 1.0


func _process(delta: float) -> void:
	_t += delta
	visible = Ventre.on()
	if not visible:
		return
	var want := [Ventre.faim(), Ventre.soif()]
	for k in 2:
		_shown[k] = lerpf(_shown[k], want[k], 1.0 - exp(-delta * 6.0))
		_pop[k] = move_toward(_pop[k], 0.0, delta * 2.2)
	# au repos, rien ne se redessine
	var now := [snappedf(_shown[0], 0.5), snappedf(_shown[1], 0.5), _pop[0] > 0.0 or _pop[1] > 0.0 or minf(_shown[0], _shown[1]) < Ventre.BAS]
	if now[2] or now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	draw_style_box(_card, Rect2(Vector2.ZERO, size))
	for k in 2:
		var v := float(_shown[k]) / 100.0
		var y := 17.0 + k * 26.0
		var low := v < Ventre.BAS / 100.0
		var col: Color = [Color("#f08a4b"), Color("#4fa8e8")][k]
		if low:
			col = Color("#e2574c").lerp(col, 0.25 + 0.25 * sin(_t * 5.0))
		var s: float = 24.0 * (1.0 + _pop[k] * 0.5 + (0.10 * (0.5 + 0.5 * sin(_t * 5.0)) if low else 0.0))
		draw_texture_rect(Style.icon(["manger", "goutte"][k]), Rect2(Vector2(25.0, y) - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
		var bar := Rect2(43.0, y - 6.5, W - 43.0 - 17.0, 13.0)
		draw_style_box(_slot, bar)
		if v > 0.02:
			_full[k].bg_color = col
			draw_style_box(_full[k], Rect2(bar.position, Vector2(maxf(bar.size.x * v, 13.0), bar.size.y)))
			draw_style_box(_shine, Rect2(bar.position + Vector2(4, 2.5), Vector2(maxf(bar.size.x * v - 8.0, 4.0), 3.5)))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down = true
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).grow(16).has_point(e.position):
				Son.play("ui_ouvrir", -6.0)
				pressed.emit()
		accept_event()
