class_name Voile
extends CanvasLayer
## Transitions en forme d'étoile et écran de chargement.

const NUIT := Color(0.137, 0.118, 0.255)

var _rect: ColorRect
var _mat: ShaderMaterial
var _root: Control
var _sky: Control
var _stars: Array[Vector4] = []      ## position (0 à 1), taille, phase
var _logo: TextureRect
var _bar: Control
var _text: Label
var _k := 0.0
var _progress := 0.0
var _loading := false
var _seen := 0.0                     ## avancée affichée, qui rattrape la vraie en douceur
var _word: Label                     ## ce qui se passe, sous les étoiles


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
	_sky = Control.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.draw.connect(_draw_sky)
	_sky.modulate.a = 0.0
	_root.add_child(_sky)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 54:
		_stars.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(2.5, 9.0), rng.randf() * TAU))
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
	_word = Style.label("", 25, Color(1.0, 0.95, 0.86, 0.85), Style.F_SOUS)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.visible = false
	_root.add_child(_word)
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
	var h := minf(s.y * 0.58, s.x * 0.8)
	_logo.size = Vector2(h, h)
	_logo.position = Vector2((s.x - h) * 0.5, s.y * 0.68 - h)
	_bar.size = Vector2(340, 50)
	_bar.position = Vector2((s.x - 340) * 0.5, s.y * 0.72)
	_word.size = Vector2(700, 40)
	_word.position = Vector2((s.x - 700) * 0.5, s.y * 0.72 + 62)


func _set_k(k: float) -> void:
	_k = k
	_mat.set_shader_parameter("ouverture", k)
	_rect.visible = k < 0.999


func is_open() -> bool:
	return _k >= 0.999


func aim(p: Vector2) -> void:
	## Centre de l'étoile, en fraction de l'écran.
	_mat.set_shader_parameter("centre", p)


func _put_away() -> void:
	_loading = false
	_progress = 0.0
	_logo.visible = false
	_bar.visible = false
	_word.visible = false


func open(seconds := 0.75) -> void:
	_put_away()
	var t := create_tween()
	t.tween_method(_set_k, _k, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished


func close(seconds := 0.55) -> void:
	var t := create_tween()
	t.tween_method(_set_k, _k, 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t.finished


func is_closed() -> bool:
	return _k <= 0.001


func loading(p: float, what := "") -> void:
	## Avancée du chargement, et ce qui se passe en ce moment.
	if not _loading:
		_seen = p
	_loading = true
	_logo.visible = true
	_bar.visible = true
	_word.visible = true
	_progress = maxf(_progress, p)
	if what != "":
		_word.text = what
	_bar.queue_redraw()


func say(text: String, seconds := 2.6) -> void:
	## Phrase du narrateur sur le voile fermé. Un toucher passe à la suite.
	_put_away()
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
		# les étoiles se remplissent en douceur, même quand le travail avance par bonds
		var d := minf(delta, 0.05)
		_seen = move_toward(_seen, _progress, d * maxf(0.10, (_progress - _seen) * 3.0))
		_logo.pivot_offset = _logo.size * 0.5
		_logo.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.0016) * 0.012)
		_bar.queue_redraw()
	# le ciel du rêve : seulement derrière le chargement et les phrases du narrateur
	var want := 1.0 if _k < 0.001 and (_loading or _text.modulate.a > 0.01) else 0.0
	_sky.modulate.a = move_toward(_sky.modulate.a, want, minf(delta, 0.05) * (1.4 if want > 0.0 else 7.0))
	_sky.visible = _sky.modulate.a > 0.0
	if _sky.visible:
		_sky.queue_redraw()


func _draw_sky() -> void:
	var s := _sky.size
	var t := Time.get_ticks_msec() / 1000.0
	var low := Color(0.44, 0.34, 0.74, 0.62)
	var none := Color(0.44, 0.34, 0.74, 0.0)
	_sky.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.42), Vector2(s.x, s.y * 0.42), s, Vector2(0, s.y)]), PackedColorArray([none, none, low, low]))
	for st in _stars:
		# les étoiles montent doucement, comme l'île
		var p := Vector2(st.x, fposmod(st.y - t * (0.006 + st.z * 0.0016), 1.0))
		var a := 0.30 + 0.70 * absf(sin(t * (0.35 + st.z * 0.05) + st.w))
		a *= smoothstep(0.0, 0.10, p.y) * smoothstep(1.0, 0.90, p.y)
		# elles laissent la phrase bien lisible
		a *= 0.25 + 0.75 * clampf(maxf(absf(p.x - 0.5) / 0.34, absf(p.y - 0.5) / 0.09) - 0.6, 0.0, 1.0)
		_star(_sky, p * s, st.z, Color(1.0, 0.95, 0.80, a), 0.0)


func _draw_bar() -> void:
	for i in 7:
		var on := clampf(_seen * 7.0 - i, 0.0, 1.0)
		var c := Vector2(25 + i * 48.5, 25)
		_star(_bar, c, 17.0, Color(1, 1, 1, 0.13), 4.0)
		if on > 0.0:
			_star(_bar, c, 17.0 * (0.55 + 0.45 * on), Color("#ffd866").lerp(Color("#ff9d86"), i / 7.0), 4.0)


static func _star(on: Control, c: Vector2, r: float, col: Color, edge: float) -> void:
	## Étoile à cinq branches ; `edge` arrondit ses pointes.
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.52))
	on.draw_colored_polygon(pts, col)
	if edge > 0.0:
		pts.append(pts[0])
		on.draw_polyline(pts, col, edge, true)
