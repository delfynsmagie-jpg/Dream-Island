class_name DialogueBox
extends Control
## Bulle de dialogue : nom, texte qui s'écrit, choix. Toucher l'écran accélère ou passe à la suite.

signal advanced(choice: int)
signal line_started(text: String)
signal line_finished

var _panel: Control
var _name: Label
var _text: Label
var _choices: VBoxContainer
var _arrow: Control
var _hearts: HBoxContainer
var _t := 0.0
var _typing := false
var _wait_choice := false
var _open := 0.0
var _want := false
var _lock := 0.0
var _name_col := Style.LAVANDE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	visible = false
	_panel = Control.new()
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_name = Style.title("", 32, Color.WHITE)
	_panel.add_child(_name)
	_hearts = HBoxContainer.new()
	_hearts.add_theme_constant_override("separation", 1)
	_hearts.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.add_child(_hearts)
	_text = Style.label("", 32)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override("line_spacing", 4)
	_panel.add_child(_text)
	_arrow = Control.new()
	_arrow.mouse_filter = MOUSE_FILTER_IGNORE
	_arrow.draw.connect(func() -> void:
		_arrow.draw_colored_polygon(PackedVector2Array([Vector2(2, 8), Vector2(26, 8), Vector2(14, 23)]), Style.CORAIL)
		_arrow.draw_polyline(PackedVector2Array([Vector2(2, 8), Vector2(26, 8), Vector2(14, 23), Vector2(2, 8)]), Style.CORAIL, 6.0, true))
	_panel.add_child(_arrow)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 12)
	_choices.alignment = BoxContainer.ALIGNMENT_END
	add_child(_choices)
	resized.connect(_layout)


func _layout() -> void:
	var m := Style.safe_margins(self)
	var w := minf(size.x - m.x - m.z - 40.0, 1060.0)
	var h := maxf(196.0, 42.0 + text_height(_text.text, w - 92.0) + 24.0)       # en grands caractères, la bulle s'agrandit
	_panel.size = Vector2(w, h)
	_panel.pivot_offset = Vector2(w * 0.5, h - 16.0)
	_panel.position = Vector2((size.x - w) * 0.5, size.y - h - m.w - 6.0)
	_name.position = Vector2(52, -21)
	_text.position = Vector2(46, 42)
	_text.size = Vector2(w - 92, h - 56)
	_arrow.position = Vector2(w - 70, h - 56)
	_place_choices()
	_panel.queue_redraw()


func _place_choices() -> void:
	## Les réponses s'empilent juste au-dessus de la bulle, sans jamais la couvrir : plus elles sont nombreuses, plus elles se serrent.
	var n := _choices.get_child_count()
	if n == 0:
		return
	var room := _panel.position.y - 34.0
	var wide := 0.0
	var high := 0.0
	for b: Bouton in _choices.get_children():
		wide = maxf(wide, b._fit().x)
		high = maxf(high, b._fit().y)
	var gap := clampf((room - high * n) / maxf(1.0, n - 1.0), 5.0, 12.0)
	high = minf(high, (room - gap * (n - 1)) / n)
	for b: Bouton in _choices.get_children():
		b.custom_minimum_size = Vector2(b._fit().x, high)
	_choices.add_theme_constant_override("separation", int(gap))
	_choices.size = Vector2(wide, high * n + gap * (n - 1))
	_choices.position = Vector2(_panel.position.x + _panel.size.x + 20.0 - wide, _panel.position.y - 24.0 - _choices.size.y)


static func text_height(t: String, w: float) -> float:
	## Hauteur d'une réplique une fois passée à la ligne, avec l'écart entre les lignes.
	var fs := Style.ts(32)
	var h := Style.F_TEXTE.get_multiline_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
	return h + 4.0 * maxf(0.0, roundf(h / Style.F_TEXTE.get_height(fs)) - 1.0)


func open(who: String, col := Style.LAVANDE, hearts := -1) -> void:
	_name.text = who
	_name_col = col
	_want = true
	visible = true
	_layout()
	_set_hearts(hearts)


func _set_hearts(n: int) -> void:
	for c in _hearts.get_children():
		c.queue_free()
	if n < 0:
		return
	var top := Jeu.hearts_max()
	for i in top:
		var t := TextureRect.new()
		t.texture = Style.icon("coeur" if i < n else "coeur_vide")
		t.modulate = Style.CORAIL if i < n else Color(Style.NUIT, 0.25)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(26, 26)
		_hearts.add_child(t)
	_hearts.position = Vector2(_panel.size.x - top * 27 - 34, 14)


func close() -> void:
	_want = false
	_typing = false
	_clear_choices()


func is_open() -> bool:
	return _want


func say(text: String, choices: Array = []) -> void:
	_clear_choices()
	_text.text = text
	_text.visible_characters = 0
	_layout()
	_t = 0.0
	_typing = true
	_lock = 0.12
	_arrow.visible = false
	_wait_choice = choices.size() > 0
	set_meta("choices", choices)
	line_started.emit(text)


func _clear_choices() -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()


func _show_choices() -> void:
	var list: Array = get_meta("choices", [])
	for i in list.size():
		var b := Bouton.pill(list[i].t, [Style.CORAIL, Style.LAVANDE, Style.MENTHE, Style.PECHE][i % 4], "", 28)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.pressed.connect(func() -> void:
			if _wait_choice:
				_wait_choice = false
				advanced.emit(i))
		b.modulate.a = 0.0
		_choices.add_child(b)
		var tw := b.create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.15)
	_place_choices()


func _finish_line() -> void:
	_typing = false
	_text.visible_characters = -1
	_arrow.visible = not _wait_choice
	if _wait_choice:
		_show_choices()
	line_finished.emit()


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if _want else 0.0, delta * 5.5)
	modulate.a = _open
	var e := 1.0 - pow(1.0 - _open, 3.0)
	_panel.scale = Vector2.ONE * lerpf(0.90, 1.0, e)
	if not _want and _open <= 0.0:
		visible = false
	_lock -= delta
	if _typing:
		_t += delta * 44.0
		var n := int(_t)
		if n >= _text.get_total_character_count():
			_finish_line()
		else:
			_text.visible_characters = n
	elif _arrow.visible:
		_arrow.position.y = _panel.size.y - 54.0 + sin(Time.get_ticks_msec() * 0.006) * 5.0


func _gui_input(e: InputEvent) -> void:
	var hit := false
	if e is InputEventScreenTouch and e.pressed:
		hit = true
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		hit = true
	if not hit:
		return
	accept_event()
	tap()


func tap() -> void:
	if not _want or _lock > 0.0:
		return
	if _typing:
		_finish_line()
		_lock = 0.10
	elif not _wait_choice:
		_lock = 0.15
		Son.ui()
		advanced.emit(-1)


func _draw_panel() -> void:
	var r := Rect2(Vector2.ZERO, _panel.size)
	_panel.draw_style_box(Style.box(Color(1, 0.973, 0.918, 0.97), 46, 0, 16), r)
	# liseré intérieur discret et petites étoiles : la signature du jeu
	_panel.draw_style_box(_outline(), r.grow(-9))
	for p in [Vector2(r.size.x - 40, r.size.y - 26), Vector2(r.size.x - 62, r.size.y - 18)]:
		_star(p, 7.0 if p.x > r.size.x - 50 else 4.5, Color(Style.SOLEIL, 0.75))
	if _name.text == "":
		return
	var fs := Style.ts(32)
	var w := Style.F_TITRE.get_string_size(Langue.t(_name.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 52
	_panel.draw_style_box(Style.box(_name_col, 26, 0, 6), Rect2(26, -26, w, 56))


func _outline() -> StyleBoxFlat:
	var s := Style.box(Color(0, 0, 0, 0), 38, 0, 0, 3, Color(Style.PECHE, 0.42))
	s.draw_center = false
	return s


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.5))
	_panel.draw_colored_polygon(pts, col)
