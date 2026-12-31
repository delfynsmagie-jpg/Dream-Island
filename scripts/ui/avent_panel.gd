class_name AventPanel
extends Panneau
## Les vingt-quatre portes du calendrier de l'Avent, en grand. On touche une porte ; elle s'ouvre, et l'on voit ce qu'il y avait derrière.

signal asked(k: int)

var _cells: Array[Button] = []
var _word: Label
var _sub: Label
var _pop := {}


func _init() -> void:
	super("Le calendrier de l'Avent", Vector2(1240, 690))


func _build() -> void:
	for k in range(1, 25):
		var b := Button.new()
		b.name = "Porte%d" % k
		b.flat = true
		b.focus_mode = FOCUS_NONE
		b.draw.connect(func() -> void: _paint(b, k))
		b.pressed.connect(func() -> void: _touch(k))
		body.add_child(b)
		_cells.append(b)
	_word = Style.label("", 28, Style.NUIT, Style.F_TITRE)
	_sub = Style.label("", 23, Style.NUIT_DOUX, Style.F_FORT)
	for l: Label in [_word, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = MOUSE_FILTER_IGNORE
		body.add_child(l)
	_say_left()


func _say_left() -> void:
	var n := Avent.left()
	_word.text = "%d portes à ouvrir" % n if n > 1 else ("Une porte à ouvrir" if n == 1 else ("Toutes les portes sont ouvertes !" if Avent.book().l.size() == 24 else "La prochaine s'ouvre demain"))
	_sub.text = "Touche une porte dorée. Celles des jours passés t'attendent, jusqu'au 6 janvier."


func _touch(k: int) -> void:
	if Avent.opened(k):
		_show(k)
	elif k > Avent.doors():
		Son.play("refus", -8.0)
		_word.text = "Le %d décembre" % k
		_sub.text = "Pas encore. Mais ça bouge, derrière."
	else:
		asked.emit(k)


func show_gift(k: int, ok: bool) -> void:
	if ok:
		_pop[k] = 1.0
		_show(k)
	for b in _cells:
		b.queue_redraw()


func _show(k: int) -> void:
	var g: Array = Avent.CADEAUX[k - 1]
	_word.text = "%d piécettes" % int(g[1]) if g[0] == "songes" else ("%s ×%d" % [Db.items[g[0]].nom, int(g[1])] if int(g[1]) > 1 else String(Db.items[g[0]].nom))
	_sub.text = g[2]


func _process(delta: float) -> void:
	super(delta)
	for k: int in _pop.keys():
		_pop[k] = move_toward(_pop[k], 0.0, delta * 1.8)
		_cells[k - 1].queue_redraw()
		if _pop[k] <= 0.0:
			_pop.erase(k)


func _paint(b: Button, k: int) -> void:
	var s := b.size
	var r := Rect2(Vector2.ZERO, s)
	var ready_ := k <= Avent.doors()
	if Avent.opened(k):
		b.draw_style_box(Style.box(Color("#5a3a2c"), 18, 0, 0), r)
		b.draw_style_box(Style.box(Color("#7a5240"), 14, 0, 0), r.grow(-6))
		var g: Array = Avent.CADEAUX[k - 1]
		var d := minf(s.x, s.y) - 22.0 + 26.0 * sin(float(_pop.get(k, 0.0)) * PI)
		b.draw_texture_rect(Style.icon("songe") if g[0] == "songes" else Db.icon(g[0]), Rect2((s - Vector2(d, d)) * 0.5, Vector2(d, d)), false, Besoins.OR if g[0] == "songes" else Color.WHITE)
		return
	var c: Array = Decorations.PAPIERS.noel[(k * 5 + (k - 1) / 6) % Decorations.PAPIERS.noel.size()]
	var col := Color(c[0])
	b.draw_style_box(Style.box(Color("#f6c64b") if ready_ else Color("#d9cfe6"), 20, 0, 7 if ready_ else 0), r)
	b.draw_style_box(Style.box(col if ready_ else col.lerp(Color("#cfc6dc"), 0.62), 15, 0, 0), r.grow(-5 if ready_ else -3))
	var t := str(k)
	var fs := Style.ts(38 if ready_ else 32)
	var w := Style.F_TITRE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ink := Style.NUIT if col.get_luminance() > 0.72 else Color.WHITE
	b.draw_string(Style.F_TITRE, Vector2((s.x - w) * 0.5, s.y * 0.5 + fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ink, 1.0 if ready_ else 0.75))
	b.draw_circle(Vector2(s.x - 17.0, s.y * 0.5), 5.0, Color("#f6c64b") if not ready_ else Color.WHITE, true, -1, true)


func _layout() -> void:
	super()
	if _word == null:
		return
	var s := body.size
	var foot := 104.0
	var c := Vector2((s.x - 7 * 10.0) / 8.0, (s.y - foot - 2 * 10.0) / 3.0)
	for k in 24:
		_cells[k].position = Vector2((k % 8) * (c.x + 10.0), (k / 8) * (c.y + 10.0))
		_cells[k].size = c
	_word.position = Vector2(0, s.y - foot + 14.0)
	_word.size = Vector2(s.x, 38)
	_sub.position = Vector2(0, s.y - foot + 54.0)
	_sub.size = Vector2(s.x, 50)
