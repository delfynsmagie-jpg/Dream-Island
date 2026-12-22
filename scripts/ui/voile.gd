class_name Voile
extends CanvasLayer
## Transitions en forme d'étoile et écran de chargement.

const NUIT := Color(0.137, 0.118, 0.255)

var _rect: ColorRect
var _mat: ShaderMaterial
var _root: Control
var _logo: TextureRect
var _bar: Control
var _text: Label
var _k := 0.0
var _progress := 0.0
var _shown := 0.0
var _loading := false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/iris.gdshader")
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_rect)
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/identite/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.visible = false
	_root.add_child(_logo)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_bar.visible = false
	_root.add_child(_bar)
	_text = Style.label("", 34, Color("#fff3dc"), Style.F_SOUS)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = 200
	_text.offset_right = -200
	_text.modulate.a = 0.0
	_root.add_child(_text)
	_root.resized.connect(_layout)
	_layout()
	_set_k(0.0)


func _layout() -> void:
	var s := _root.size
	_mat.set_shader_parameter("aspect", s.x / maxf(1.0, s.y))
	var h := s.y * 0.42
	_logo.size = Vector2(h * 2.13, h)
	_logo.position = Vector2((s.x - _logo.size.x) * 0.5, s.y * 0.20)
	_bar.size = Vector2(340, 50)
	_bar.position = Vector2((s.x - 340) * 0.5, s.y * 0.74)


func _set_k(k: float) -> void:
	_k = k
	_mat.set_shader_parameter("ouverture", k)
	_rect.visible = k < 0.999


func is_open() -> bool:
	return _k >= 0.999


func aim(p: Vector2) -> void:
	## Centre de l'étoile, en fraction de l'écran.
	_mat.set_shader_parameter("centre", p)


func open(seconds := 0.75) -> void:
	_loading = false
	_logo.visible = false
	_bar.visible = false
	var t := create_tween()
	t.tween_method(_set_k, _k, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished


func close(seconds := 0.55) -> void:
	var t := create_tween()
	t.tween_method(_set_k, _k, 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t.finished


func loading(p: float) -> void:
	_loading = true
	_logo.visible = true
	_bar.visible = true
	_progress = p
	_bar.queue_redraw()


func say(text: String, seconds := 2.6) -> void:
	## Phrase du narrateur sur le voile fermé. Un toucher passe à la suite.
	_text.text = text
	var t := create_tween()
	t.tween_property(_text, "modulate:a", 1.0, 0.6)
	await t.finished
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	_skip = false
	while Time.get_ticks_msec() < end and not _skip:
		await get_tree().process_frame
	t = create_tween()
	t.tween_property(_text, "modulate:a", 0.0, 0.45)
	await t.finished


var _skip := false


func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed():
		_skip = true


func _process(delta: float) -> void:
	if _loading:
		_shown = move_toward(_shown, _progress, delta * 1.6)
		_bar.queue_redraw()


func _draw_bar() -> void:
	for i in 7:
		var on := clampf(_progress * 7.0 - i, 0.0, 1.0)
		var c := Vector2(25 + i * 48.5, 25)
		_star(c, 17.0, Color(1, 1, 1, 0.13))
		if on > 0.0:
			_star(c, 17.0 * (0.55 + 0.45 * on), Color("#ffd866").lerp(Color("#ff9d86"), i / 7.0))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.52))
	_bar.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	_bar.draw_polyline(pts, col, 4.0, true)
