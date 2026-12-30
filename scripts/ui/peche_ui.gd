class_name PecheUI
extends Control
## Commandes de la pêche : tout l'écran sert de bouton, la jauge montre la tension de la ligne.

var game: Peche

var _text: PanelContainer
var _label: Label
var _stop: Bouton
var _t := 0.0
var _bang := 0.0
var _gone := false
var _finger := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_text = PanelContainer.new()
	_text.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.95), 26, 16, 10))
	_text.mouse_filter = MOUSE_FILTER_IGNORE
	_label = Style.label("", 27)
	_text.add_child(_label)
	add_child(_text)
	_stop = Bouton.disc("fermer", 80, Style.CREME, Style.NUIT)
	_stop.pressed.connect(func() -> void: game.cancel())
	add_child(_stop)


func say(t: String) -> void:
	if not is_inside_tree():
		return
	_label.text = t
	_text.visible = t != ""


func bite() -> void:
	_bang = 1.0
	say("Touche l'écran, vite !")


func leave() -> void:
	if _gone:
		return
	_gone = true
	mouse_filter = MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)


func _gui_input(e: InputEvent) -> void:
	if _gone:
		return
	if e is InputEventScreenTouch:
		if e.pressed and _finger < 0:
			_finger = e.index
			game.press(true)
		elif not e.pressed and e.index == _finger:
			_finger = -1
			game.press(false)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		game.press(e.pressed)
		accept_event()


func _process(delta: float) -> void:
	_t += delta
	_bang = maxf(0.0, _bang - delta * 0.7)
	var m := Style.safe_margins(self)
	_text.reset_size()
	_text.position = Vector2((size.x - _text.size.x) * 0.5, size.y - _text.size.y - m.w - 16.0)
	_stop.position = Vector2(size.x - m.z - 80.0, m.y)
	_stop.visible = game and game.step in [Peche.Etape.ATTENTE, Peche.Etape.LANCE]
	queue_redraw()


func _draw() -> void:
	if game == null or _gone:
		return
	if game.step == Peche.Etape.TOUCHE:
		# grand point d'exclamation au-dessus du bouchon
		var p := size * Vector2(0.5, 0.30)
		var cam := get_viewport().get_camera_3d()
		if cam and not cam.is_position_behind(game._bob.global_position):
			p = cam.unproject_position(game._bob.global_position) - Vector2(0, 130)
		var r := 58.0 + 7.0 * sin(_t * 20.0)
		draw_circle(p, r + 7, Color.WHITE, true, -1, true)
		draw_circle(p, r, Style.CORAIL, true, -1, true)
		var w := Style.F_TITRE.get_string_size("!", HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x
		draw_string(Style.F_TITRE, p + Vector2(-w * 0.5, 32), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 92, Color.WHITE)
	if game.step != Peche.Etape.REMONTE:
		return
	var w := minf(size.x * 0.46, 660.0)
	var r := Rect2((size.x - w) * 0.5, size.y - Style.safe_margins(self).w - 168.0, w, 40)
	draw_style_box(Style.box(Color(Style.CREME, 0.96), 32, 0, 12), r.grow(12))
	# avancée : le poisson se rapproche du seau
	draw_style_box(Style.box(Color(Style.NUIT, 0.12), 20, 0, 0), r)
	var fw := maxf(40.0, r.size.x * game.progress)
	draw_style_box(Style.box(Style.MENTHE, 20, 0, 0), Rect2(r.position, Vector2(fw, r.size.y)))
	draw_texture_rect(Style.icon("poisson"), Rect2(r.position + Vector2(fw - 36, 4), Vector2(32, 32)), false, Color.WHITE)
	# tension : une ligne qui vire au rouge
	var y := r.position.y - 40.0
	var k := game.tension
	var col := Style.CIEL.lerp(Color("#f4553f"), smoothstep(0.45, 0.95, k))
	var pts := PackedVector2Array()
	for i in 41:
		var f := i / 40.0
		pts.append(Vector2(r.position.x + r.size.x * f, y + sin(f * PI * 6.0 + _t * 22.0) * 7.0 * k * (1.0 if k > 0.75 else 0.35)))
	draw_polyline(pts, Color(1, 1, 1, 0.9), 13.0, true)
	draw_polyline(pts, col, 7.0, true)
	if k > 0.72:
		var t := "Relâche !"
		var tw := Style.F_TITRE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		draw_string_outline(Style.F_TITRE, Vector2((size.x - tw) * 0.5, y - 22), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 12, Color.WHITE)
		draw_string(Style.F_TITRE, Vector2((size.x - tw) * 0.5, y - 22), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("#e4503c"))
