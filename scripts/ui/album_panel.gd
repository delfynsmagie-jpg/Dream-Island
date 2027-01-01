class_name AlbumPanel
extends Panneau
## L'album : les photos prises dans le jeu. On les regarde en grand, on en copie une hors du jeu, on fait du tri.

signal picked(n: String)             ## la photo choisie, quand on ouvre l'album pour en prendre une

var pick := ""                       ## ce qu'écrit le bouton qui choisit ; vide : on vient seulement regarder

var _sc: ScrollContainer
var _grid: GridContainer
var _note: Label
var _one := ""                       ## photo regardée en grand
var _view: Control
var _tex: Texture2D
var _bar: HBoxContainer
var _sure := false


func _init() -> void:
	super("Album", Vector2(1240, 680))


func _build() -> void:
	_note = Style.label("", 23, Style.NUIT_DOUX)
	_note.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_note)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_sc.add_child(_grid)
	_view = Control.new()
	_view.mouse_filter = MOUSE_FILTER_IGNORE
	_view.visible = false
	_view.draw.connect(func() -> void:
		if _tex:
			var k := minf(_view.size.x / _tex.get_width(), _view.size.y / _tex.get_height())
			var s := _tex.get_size() * k
			var r := Rect2((_view.size - s) * 0.5, s)
			_view.draw_style_box(Style.box(Color.WHITE, 14, 0, 10), r.grow(8))
			_view.draw_texture_rect(_tex, r, false))
	body.add_child(_view)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 14)
	_bar.visible = false
	body.add_child(_bar)
	var back := Bouton.pill("Retour", Style.CREME, "fleche_g", 25)
	back.ink = Style.NUIT
	back.pressed.connect(func() -> void: _show(""))
	_bar.add_child(back)
	if pick != "":
		var take := Bouton.pill(pick, Style.CORAIL, "cadre", 25)
		take.name = "Choisir"
		take.pressed.connect(func() -> void:
			var n := _one
			close()
			picked.emit(n))
		_bar.add_child(take)
		_fill()
		return
	var out := Bouton.pill("Copier dans le téléphone", Style.MENTHE, "copier", 25)
	out.pressed.connect(func() -> void:
		Album.copy_out(_one, func(t: String) -> void:
			if is_inside_tree() and t != "":
				_note.text = t
				_note.visible = true))
	_bar.add_child(out)
	var del := Bouton.pill("Supprimer", Color("#c9645a"), "gomme", 25)
	del.name = "Supprimer"
	del.pressed.connect(func() -> void:
		if not _sure:
			_sure = true
			del.set_text("Toucher encore pour supprimer")
			return
		Album.remove(_one)
		Son.play("ui_fermer", -4.0)
		_show("")
		_fill())
	_bar.add_child(del)
	_fill()


func _fill() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var all := Album.all()
	_note.text = "Aucune photo pour l'instant. Touche « Photo », cadre, puis appuie." if all.is_empty() else "%d photo%s sur %d. Elles restent sur ce téléphone." % [all.size(), "s" if all.size() > 1 else "", Album.PLACE]
	if pick != "" and not all.is_empty():
		_note.text = "Quelle photo ?"
	for n in all:
		var v := Vignette.new()
		v.photo = n
		v.pressed.connect(func() -> void: _show(n))
		_grid.add_child(v)
	_layout()


func _show(n: String) -> void:
	_one = n
	_sure = false
	if pick == "":
		(_bar.get_node("Supprimer") as Bouton).set_text("Supprimer")
	_tex = Album.texture(n, false) if n != "" else null
	_view.visible = n != ""
	_bar.visible = n != ""
	_sc.visible = n == ""
	_note.visible = true
	if n != "":
		_note.text = Album.when(n)
	else:
		_fill()
	_view.queue_redraw()
	_layout()


func _layout() -> void:
	super()
	if _sc == null:
		return
	var s := body.size
	_note.position = Vector2(6, 0)
	_note.size = Vector2(s.x - 12, 30)
	_sc.position = Vector2(0, 44)
	_sc.size = Vector2(s.x, s.y - 44)
	var w := floorf((s.x - 14.0 - 36.0) / 4.0)
	for v: Control in _grid.get_children():
		v.custom_minimum_size = Vector2(w, w * 0.5)
	_view.position = Vector2(8, 44)
	_view.size = Vector2(s.x - 16, s.y - 44 - 92)
	for b: Control in _bar.get_children():
		b.size = b.custom_minimum_size
	_bar.position = Vector2(0, s.y - 76)


class Vignette extends Control:
	## Une petite photo ; elle n'est lue qu'au moment où elle passe à l'écran.
	signal pressed
	var photo := ""
	var _tex: Texture2D
	var _down := Vector2.INF

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_PASS

	func _draw() -> void:
		if _tex == null:
			_tex = Album.texture(photo, true)
		draw_style_box(Style.box(Color.WHITE, 16, 0, 5), Rect2(Vector2.ZERO, size))
		if _tex:
			var r := Rect2(Vector2(8, 8), size - Vector2(16, 16))
			# recadrée au centre pour remplir la case
			var k := maxf(r.size.x / _tex.get_width(), r.size.y / _tex.get_height())
			var part := r.size / k
			draw_texture_rect_region(_tex, r, Rect2((_tex.get_size() - part) * 0.5, part))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed:
				_down = e.position
			elif _down != Vector2.INF and _down.distance_to(e.position) < 18.0:
				_down = Vector2.INF
				Son.ui()
				pressed.emit()
