class_name PhotoUI
extends Control
## Commandes du mode photo : elles restent sur les bords, l'image occupe tout l'écran.

const TOOLS := [["pose", "danse"], ["humeur", "visage"], ["filtre", "palette"], ["cadre", "scene"]]

var photo: ModePhoto
var filter := 0
var frame := 0
var tab := ""

var _tint: ColorRect
var _deco: Control
var _ui: Control
var _flash: ColorRect
var _shoot: Control
var _album: Bouton
var _quit: Bouton
var _tools: HBoxContainer
var _strip: PanelContainer
var _row: HBoxContainer
var _scroll: ScrollContainer
var _height: Curseur
var _gaze: Bouton
var _left: Bouton
var _right: Bouton
var _touches := {}
var _pinch := 0.0
var _busy := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_tint = ColorRect.new()
	_tint.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_tint.mouse_filter = MOUSE_FILTER_IGNORE
	_tint.visible = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/photo.gdshader")
	_tint.material = m
	add_child(_tint)
	_deco = Control.new()
	_deco.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_deco.mouse_filter = MOUSE_FILTER_IGNORE
	_deco.draw.connect(_draw_frame)
	add_child(_deco)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_ui)
	_quit = _disc("fermer", Style.CORAIL, Color.WHITE, func() -> void: photo.close(), 84.0)
	_quit.sound = "ui_fermer"
	_album = _disc("copier", Style.CREME, Style.NUIT, _open_album, 84.0)
	_shoot = Declencheur.new()
	_shoot.pressed.connect(_snap)
	_ui.add_child(_shoot)
	_tools = HBoxContainer.new()
	_tools.add_theme_constant_override("separation", 12)
	_ui.add_child(_tools)
	for t: Array in TOOLS:
		var b := Bouton.disc(t[1], 80.0, Style.CREME, Style.NUIT)
		b.set_meta("outil", t[0])
		b.pressed.connect(func() -> void: show_tab("" if tab == t[0] else t[0]))
		_tools.add_child(b)
	_gaze = Bouton.disc("lunettes", 80.0, Style.MENTHE, Color.WHITE)
	_gaze.pressed.connect(func() -> void:
		photo.gaze = not photo.gaze
		_gaze.color = Style.MENTHE if photo.gaze else Style.CREME
		_gaze.ink = Color.WHITE if photo.gaze else Style.NUIT
		_gaze.queue_redraw())
	_tools.add_child(_gaze)
	_left = _disc("fleche_g", Style.CREME, Style.NUIT, func() -> void: photo.turn(-1.0), 72.0)
	_right = _disc("fleche_d", Style.CREME, Style.NUIT, func() -> void: photo.turn(1.0), 72.0)
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.94), 30, 10, 8))
	_strip.visible = false
	_ui.add_child(_strip)
	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	_strip.add_child(_scroll)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	_scroll.add_child(_row)
	_height = Curseur.new()
	_height.value = (photo.main.cam.height_off - 0.1) / 2.2
	_height.moved.connect(func(v: float) -> void: photo.main.cam.height_off = 0.1 + v * 2.2)
	_ui.add_child(_height)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_flash)
	resized.connect(_layout)
	_layout()
	_refresh_album()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _disc(ic: String, col: Color, ink: Color, f: Callable, d: float) -> Bouton:
	var b := Bouton.disc(ic, d, col, ink)
	b.pressed.connect(f)
	_ui.add_child(b)
	return b


func bare(on: bool) -> void:
	## Pour la photo : seuls le filtre et le cadre restent.
	_ui.visible = not on
	_flash.visible = not on
	modulate.a = 1.0


func show_tab(t: String) -> void:
	tab = t
	for b in _tools.get_children():
		if b.has_meta("outil"):
			b.color = Style.LAVANDE if b.get_meta("outil") == t else Style.CREME
			b.ink = Color.WHITE if b.get_meta("outil") == t else Style.NUIT
			b.queue_redraw()
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_strip.visible = t != ""
	var names := []
	var now := 0
	match t:
		"pose":
			names = ModePhoto.POSES.map(func(p: Array) -> String: return p[1])
			now = photo.pose
		"humeur":
			names = ModePhoto.MOODS.map(func(p: Array) -> String: return p[1])
			now = maxi(0, ModePhoto.MOODS.map(func(p: Array) -> String: return p[0]).find(photo.main.player.avatar.expression))
		"filtre":
			names = ModePhoto.FILTERS
			now = filter
		"cadre":
			names = ModePhoto.FRAMES
			now = frame
	if t == "pose" and (photo.main.wheels.riding() or photo.main.player.sitting):
		var l := Style.label("Descends de ton véhicule pour changer de pose" if photo.main.wheels.riding() else "Lève-toi pour changer de pose", 24, Style.NUIT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(l)
		names = []
	for k in names.size():
		var b := Bouton.pill(names[k], Style.LAVANDE if k == now else Style.SABLE, "", 24)
		b.ink = Color.WHITE if k == now else Style.NUIT
		b.custom_minimum_size = Vector2(b._fit().x - 22.0, 66)
		b.set_meta("choix", k)
		b.pressed.connect(func() -> void: _choose(t, k))
		_row.add_child(b)
	_layout()


func _choose(t: String, k: int) -> void:
	match t:
		"pose":
			photo.set_pose(k)
		"humeur":
			photo.main.player.avatar.set_expression(ModePhoto.MOODS[k][0], 9999.0)
		"filtre":
			filter = k
			_tint.visible = k > 0
			(_tint.material as ShaderMaterial).set_shader_parameter("mode", k)
		"cadre":
			frame = k
			_deco.queue_redraw()
	for b in _row.get_children():
		if b.has_meta("choix"):
			b.color = Style.LAVANDE if b.get_meta("choix") == k else Style.SABLE
			b.ink = Color.WHITE if b.get_meta("choix") == k else Style.NUIT
			b.queue_redraw()


func _draw_frame() -> void:
	paint_frame(_deco, frame, Mairie.island_name() if not Jeu.guest() else String(Jeu.visite.get("nom", "")), Saison.label())


static func paint_frame(on: Control, frame_: int, title: String, line: String) -> void:
	## Le cadre d'une photo, par-dessus l'image. Il sert aussi au studio de Belle-Étoile.
	var s := on.size
	match frame_:
		1:
			# carte postale : un bord blanc, le nom de l'île et la date
			var m := s.y * 0.045
			var foot := s.y * 0.15
			for r: Rect2 in [Rect2(0, 0, s.x, m), Rect2(0, 0, m, s.y), Rect2(s.x - m, 0, m, s.y), Rect2(0, s.y - foot, s.x, foot)]:
				on.draw_rect(r, Color("#fffaf0"))
			var fs := int(s.y * 0.062)
			on.draw_string(Style.F_TITRE, Vector2(m * 1.8, s.y - foot * 0.36), Langue.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.NUIT)
			var w := Style.F_FORT.get_string_size(Langue.t(line), HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.7)).x
			on.draw_string(Style.F_FORT, Vector2(s.x - w - m * 1.8, s.y - foot * 0.38), Langue.t(line), HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.7), Style.NUIT_DOUX)
		2:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for k in 26:
				# des étoiles en couronne autour de l'image
				var t := k / 26.0 * TAU
				var p := s * 0.5 + Vector2(cos(t) * s.x * 0.485, sin(t) * s.y * 0.46) + Vector2(rng.randf_range(-22, 22), rng.randf_range(-16, 16))
				var r := s.y * rng.randf_range(0.018, 0.042)
				var pts := PackedVector2Array()
				for i in 10:
					pts.append(p + Vector2.from_angle(i * PI / 5.0 - PI * 0.5 + rng.randf() * 0.02) * (r if i % 2 == 0 else r * 0.48))
				on.draw_colored_polygon(pts, [Color("#ffd86b"), Color("#fff3cf"), Color("#ffb3d1")][k % 3])
		3:
			for y: float in [0.0, s.y * 0.88]:
				on.draw_rect(Rect2(0, y, s.x, s.y * 0.12), Color("#0d0b16"))


func _snap() -> void:
	if _busy:
		return
	if Album.full():
		Son.play("refus", -6.0)
		photo.main.hud.toast("Ton album est plein : fais un peu de place", Style.icon("copier"))
		return
	_busy = true
	photo._call_friends(true)
	var n := await photo.shoot()
	if not is_inside_tree():
		return
	_flash.color.a = 0.9
	create_tween().tween_property(_flash, "color:a", 0.0, 0.45)
	if n == "":
		photo.main.hud.toast("La photo n'a pas pu être gardée", Style.icon("camera"))
	else:
		_fly(Album.texture(n, true))
	_refresh_album()
	_busy = false


func _fly(tex: Texture2D) -> void:
	## La photo toute fraîche file dans l'album.
	if tex == null:
		return
	var p := Control.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.size = Vector2(420, 420.0 * tex.get_height() / tex.get_width()) + Vector2(24, 24)
	p.pivot_offset = p.size * 0.5
	p.position = (size - p.size) * 0.5
	p.draw.connect(func() -> void:
		p.draw_style_box(Style.box(Color.WHITE, 14, 0, 12), Rect2(Vector2.ZERO, p.size))
		p.draw_texture_rect(tex, Rect2(Vector2(12, 12), p.size - Vector2(24, 24)), false))
	add_child(p)
	var goal := _album.position + _album.size * 0.5 - p.size * 0.5
	var t := create_tween()
	p.rotation = -0.05
	t.tween_property(p, "scale", Vector2.ONE, 0.18).from(Vector2.ONE * 1.25)
	t.tween_interval(0.55)
	t.tween_property(p, "position", goal, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(p, "scale", Vector2.ONE * 0.08, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)


func _refresh_album() -> void:
	_album.badge = 0
	_album.enabled = not Album.all().is_empty()


func _open_album() -> void:
	if Album.all().is_empty():
		return
	var p := AlbumPanel.new()
	p.closed.connect(_refresh_album)
	photo.main.layer.add_child(p)


func _layout() -> void:
	if _strip == null or not is_inside_tree():
		return
	var s := size
	var m := Style.safe_margins(self)
	_quit.position = Vector2(m.x, m.y)
	_album.position = Vector2(s.x - 84 - m.z, m.y)
	_shoot.position = Vector2(s.x - m.z - 8 - _shoot.size.x, (s.y - _shoot.size.y) * 0.5)
	_tools.reset_size()
	_tools.position = Vector2(m.x, s.y - 80 - m.w)
	_left.position = Vector2(_shoot.position.x - 6, _shoot.position.y + _shoot.size.y + 22)
	_right.position = _left.position + Vector2(84, 0)
	_height.size = Vector2(60, minf(300.0, s.y * 0.42))
	_height.position = Vector2(m.x + 10, (s.y - _height.size.y) * 0.5 - 8)
	if _strip.visible:
		var w := minf(_row.get_combined_minimum_size().x, s.x - 260.0 - m.x - m.z)
		_scroll.custom_minimum_size = Vector2(w, 66)
		_strip.reset_size()
		_strip.position = Vector2(m.x, _tools.position.y - _strip.size.y - 14)


# --- gestes : tourner, zoomer ---------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
		_pinch = 0.0
	elif e is InputEventScreenDrag and _touches.has(e.index):
		_touches[e.index] = e.position
		var c := photo.main.cam
		if _touches.size() == 1:
			var k := 0.0046 * float(Settings.get_v("cam_speed"))
			c.rotate_by(e.relative.x * k, e.relative.y * k)
		elif _touches.size() == 2:
			var p: Array = _touches.values()
			var d: float = (p[0] as Vector2).distance_to(p[1])
			if _pinch > 0.0 and d > 1.0:
				c.zoom_by(_pinch / d)
			_pinch = d
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		photo.main.cam.zoom_by(0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.09)
	accept_event()


class Declencheur extends Control:
	## Le gros bouton rond qui prend la photo.
	signal pressed
	var _down := false

	func _init() -> void:
		custom_minimum_size = Vector2(144, 144)
		size = custom_minimum_size

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c + Vector2(0, 6), 70, Color(Style.NUIT, 0.25), true, -1, true)
		draw_circle(c, 70, Color.WHITE, true, -1, true)
		draw_circle(c, 60, Style.CORAIL.darkened(0.08) if _down else Style.CORAIL, true, -1, true)
		draw_arc(c, 52, 0, TAU, 48, Color(1, 1, 1, 0.55), 4.0, true)
		var ic := Style.icon("camera")
		draw_texture_rect(ic, Rect2(c - Vector2(28, 28), Vector2(56, 56)), false)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed:
				_down = true
			elif _down:
				_down = false
				if Rect2(Vector2.ZERO, size).grow(20).has_point(e.position):
					pressed.emit()
			queue_redraw()
		accept_event()


class Curseur extends Control:
	## Hauteur de l'objectif, du ras du sol au-dessus de la tête.
	signal moved(v: float)
	var value := 0.3

	func _draw() -> void:
		var x := size.x * 0.5
		draw_style_box(Style.box(Color(Style.NUIT, 0.45), 12, 0, 0), Rect2(x - 6, 0, 12, size.y))
		var y := lerpf(size.y - 24.0, 24.0, value)
		draw_circle(Vector2(x, y + 3), 25, Color(Style.NUIT, 0.25), true, -1, true)
		draw_circle(Vector2(x, y), 25, Style.CREME, true, -1, true)
		draw_texture_rect(Style.icon("camera"), Rect2(x - 14, y - 14, 28, 28), false, Style.NUIT)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventScreenDrag:
			value = clampf(inverse_lerp(size.y - 24.0, 24.0, e.position.y), 0.0, 1.0)
			moved.emit(value)
			queue_redraw()
		accept_event()
