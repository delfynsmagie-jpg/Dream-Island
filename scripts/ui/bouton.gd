class_name Bouton
extends Control
## Bouton maison : pastille ou rond avec épaisseur, rebond au toucher, icône et texte.

signal pressed
signal touched                       ## le doigt vient de se poser

var text := ""
var icon: Texture2D
var color := Style.CORAIL
var ink := Color.WHITE
var round_ := false
var font_size := 30
var icon_size := 44.0
var toggled := false
var silent := false
var sound := "ui_clic"
var badge := 0
var enabled := true:
	set(v):
		enabled = v
		modulate.a = 1.0 if v else 0.45

var _down := false
var _k := 0.0
var _finger := -1
var _wide := 0.0                     ## la largeur que demande le texte


static func pill(t: String, col := Style.CORAIL, ic := "", size := 30) -> Bouton:
	var b := Bouton.new()
	b.text = t
	b.color = col
	b.ink = Style.NUIT if col.get_luminance() > 0.72 else Color.WHITE      # du blanc sur du sable ne se lit pas
	b.font_size = size
	if ic != "":
		b.icon = Style.icon(ic)
	b.custom_minimum_size = b._fit()
	return b


static func disc(ic: String, d := 92.0, col := Style.CREME, ink_ := Style.NUIT) -> Bouton:
	var b := Bouton.new()
	b.icon = Style.icon(ic)
	b.round_ = true
	b.color = col
	b.ink = ink_
	b.icon_size = d * 0.52
	b.custom_minimum_size = Vector2(d, d)
	b.size = Vector2(d, d)
	return b


static func cross(on_press: Callable, d := 78.0) -> Bouton:
	## La croix de tous les jeux : rouge, toujours en haut à gauche. Elle arrête la partie, après une question.
	var b := disc("fermer", d, Style.CORAIL, Color.WHITE)
	b.name = "Quitter"
	b.add_to_group("croix")
	b.pressed.connect(on_press)
	return b


static var _last := [0, Vector2.INF, 0, 0]      ## dernier bouton lâché : instant, endroit, lequel, à quelle image

func _fit() -> Vector2:
	var w := Style.F_TITRE.get_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(font_size)).x
	_wide = w + 64.0 + (icon_size + 8.0 if icon else 0.0)
	return Vector2(_wide, maxf(72.0, Style.ts(font_size) * 2.25))


func shown_size() -> int:
	## La taille du texte telle qu'elle s'écrit : un peu plus petite quand le bouton est plus étroit que ses mots (une autre langue, souvent).
	var fs := Style.ts(font_size)
	var room := size.x - 18.0 - (icon_size + 8.0 if icon else 0.0)
	var w := Style.F_TITRE.get_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return fs if w <= room or room <= 0.0 else maxi(int(fs * 0.68), int(floorf(fs * room / w)))


func set_text(t: String) -> void:
	text = t
	custom_minimum_size = _fit()
	queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _gui_input(e: InputEvent) -> void:
	if not enabled:
		return
	if e is InputEventScreenTouch:
		if e.pressed and _finger < 0 and not _echo(e.position):
			_finger = e.index
			_press()
		elif not e.pressed and e.index == _finger:
			_finger = -1
			_last = [Time.get_ticks_msec(), get_global_transform() * e.position, get_instance_id(), Engine.get_process_frames()]
			_release(Rect2(Vector2.ZERO, size).grow(24).has_point(e.position))
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			_press()
		else:
			_release(Rect2(Vector2.ZERO, size).grow(24).has_point(e.position))
		accept_event()


func _echo(p: Vector2) -> bool:
	## Le doigt a tremblé : il vient de toucher un autre bouton, juste ici, et celui-ci a pris sa place. Ce deuxième toucher n'est pas pour lui.
	return _last[2] != get_instance_id() and Time.get_ticks_msec() - int(_last[0]) < 280 and Engine.get_process_frames() - int(_last[3]) < 18 and (get_global_transform() * p).distance_to(_last[1]) < 36.0


func _press() -> void:
	_down = true
	queue_redraw()
	touched.emit()


func _release(inside: bool) -> void:
	if not _down:
		return
	_down = false
	queue_redraw()
	if inside:
		if not silent:
			Son.ui(sound)
			Settings.vibrate(12)
		pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and text != "" and is_inside_tree():
		if _wide > 0.0 and is_equal_approx(custom_minimum_size.x, _wide):      # la largeur venait du texte : elle le suit
			custom_minimum_size = _fit()
		queue_redraw()
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_down = false
		_finger = -1


func _process(delta: float) -> void:
	var t := 1.0 if _down else 0.0
	if absf(_k - t) > 0.001:
		_k = lerpf(_k, t, 1.0 - exp(-delta * (38.0 if _down else 16.0)))
		queue_redraw()


func _draw() -> void:
	var lip := 7.0
	var off := Vector2(0, _k * (lip - 1.5))
	var r := Rect2(Vector2.ZERO, size - Vector2(0, lip))
	var rad := int(minf(r.size.x, r.size.y) * 0.5) if round_ else int(minf(r.size.y * 0.5, 34.0))
	var base := color
	var shade := base.darkened(0.20)
	shade.s = minf(1.0, shade.s * 1.10)
	var sb := Style.box(shade, rad, 0, 9)
	draw_style_box(sb, Rect2(r.position + Vector2(0, lip), r.size))
	var top := Style.box(base.lightened(0.04) if not toggled else base, rad, 0, 0)
	draw_style_box(top, Rect2(r.position + off, r.size))
	# reflet doux sur le haut
	var gl := Style.box(Color(1, 1, 1, 0.20), rad, 0, 0)
	draw_style_box(gl, Rect2(r.position + off + Vector2(r.size.x * 0.06 + 3, 4), Vector2(r.size.x * 0.88 - 6, r.size.y * 0.36)))
	var c := r.get_center() + off
	if text == "":
		if icon:
			draw_texture_rect(icon, Rect2(c - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size), false, ink)
	else:
		var fs := shown_size()
		var f := Style.F_TITRE
		var tw := f.get_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var total := tw + (icon_size + 8.0 if icon else 0.0)
		var x := c.x - total * 0.5
		if icon:
			draw_texture_rect(icon, Rect2(Vector2(x, c.y - icon_size * 0.5), Vector2.ONE * icon_size), false, ink)
			x += icon_size + 8.0
		draw_string(f, Vector2(x, c.y + f.get_ascent(fs) * 0.5 - f.get_descent(fs) * 0.42), Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if badge > 0:
		# en dernier : la pastille reste devant l'icône et devant le texte
		var p := Vector2(r.size.x - 13, 13) + off
		draw_circle(p, 17.5, Color.WHITE, true, -1, true)
		draw_circle(p, 15, Style.CORAIL, true, -1, true)
		var bs := str(badge) if badge < 100 else "99"
		var bw := Style.F_TITRE.get_string_size(Langue.t(bs), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string(Style.F_TITRE, p + Vector2(-bw * 0.5, 7), Langue.t(bs), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
