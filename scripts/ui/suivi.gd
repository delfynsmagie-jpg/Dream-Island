class_name Suivi
extends PanelContainer
## Rappel toujours à l'écran : l'étape en cours, ce que l'on a et ce qu'il manque. On le touche pour ouvrir la page des quêtes.

signal pressed

const WIDE := 460.0

var enabled := true                  ## faux chez un ami : le rappel informe, mais n'ouvre rien
var _over: Label
var _title: Label
var _note: Label
var _plus: Label
var _chips: HBoxContainer
var _box: VBoxContainer
var _icon: TextureRect
var _seen := ""
var _finger := -1
var _down := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", Style.box(Color(Style.NUIT, 0.74), 24, 0, 0))
	var m := MarginContainer.new()
	for s: Array in [["left", 10], ["right", 16], ["top", 8], ["bottom", 9]]:
		m.add_theme_constant_override("margin_" + s[0], s[1])
	m.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	m.add_child(h)
	var disc := PanelContainer.new()
	disc.add_theme_stylebox_override("panel", Style.box(Style.CORAIL, 23, 7, 0))
	disc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	disc.mouse_filter = MOUSE_FILTER_IGNORE
	_icon = TextureRect.new()
	_icon.texture = Style.icon("quete")
	_icon.custom_minimum_size = Vector2(32, 32)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	disc.add_child(_icon)
	h.add_child(disc)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 5)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(_box)
	_over = _label(16, Color(1, 1, 1, 0.70))
	_title = _label(22, Color.WHITE)
	_note = _label(19, Color("#a8f0d6"))
	_chips = HBoxContainer.new()
	_chips.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(_chips)
	_plus = _label(18, Color(1, 1, 1, 0.82))
	# un texte qui passe à la ligne n'a sa vraie hauteur qu'une fois sa largeur connue : on se resserre à ce moment-là
	minimum_size_changed.connect(reset_size, CONNECT_DEFERRED)


func _label(px: int, col: Color) -> Label:
	var l := Style.label("", px, col, Style.F_FORT)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(l)
	return l


func text() -> String:
	## Tout ce qui est écrit, d'une traite.
	return " ".join(PackedStringArray([_title, _note, _plus].map(func(l: Label) -> String: return l.text))).strip_edges()


func show_goal(g: Dictionary) -> void:
	## g : {t, besoins, note, plus}. Rien n'est refait si rien n'a changé.
	var key := "%s|%s|%s|%s|%s" % [g.get("sur", ""), g.t, g.get("note", ""), g.get("plus", ""), ",".join(PackedStringArray(g.get("besoins", []).map(func(r: Dictionary) -> String: return "%s%d/%d" % [r.id, r.a, r.n])))]
	if key == _seen:
		return
	_seen = key
	_write(_over, g.get("sur", ""))
	_write(_title, g.t if g.t != "" else ("Quêtes" if g.get("plus", "") == "" else ""))
	_write(_note, g.get("note", ""))
	_write(_plus, g.get("plus", ""))
	for c in _chips.get_children():
		_chips.remove_child(c)
		c.queue_free()
	var list: Array = g.get("besoins", [])
	_chips.visible = not list.is_empty()
	if not list.is_empty():
		_chips.add_child(Besoins.chips(list))
	reset_size()


func refit() -> void:
	## La taille du texte vient de changer.
	for l: Label in [_over, _title, _note, _plus]:
		_write(l, l.text)
	reset_size()


func _write(l: Label, t: String) -> void:
	l.text = t
	l.visible = t != ""
	var w := l.get_theme_font("font").get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if w > WIDE else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = WIDE if w > WIDE else 0.0


func _gui_input(e: InputEvent) -> void:
	if not enabled:
		return
	if e is InputEventScreenTouch:
		if e.pressed and _finger < 0:
			_finger = e.index
			_press(true)
		elif not e.pressed and e.index == _finger:
			_finger = -1
			_release(e.position)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			_press(true)
		else:
			_release(e.position)
		accept_event()


func _press(on: bool) -> void:
	_down = on
	self_modulate = Color(1.25, 1.2, 1.35) if on else Color.WHITE


func _release(p: Vector2) -> void:
	var was := _down
	_press(false)
	if was and Rect2(Vector2.ZERO, size).grow(20).has_point(p):
		Son.ui("ui_ouvrir")
		Settings.vibrate(12)
		pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_finger = -1
		_press(false)
