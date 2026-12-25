class_name Toile
extends Control
## La toile à peindre : seize cases sur seize, sous le doigt. Elle connaît le crayon, le gros pinceau, le seau, la gomme,
## le miroir, et sait revenir en arrière.

signal changed

enum Outil { CRAYON, PINCEAU, SEAU, GOMME }

const BACK := 40                     ## gestes que l'on peut défaire

var cells := PackedByteArray()
var palette := 0
var tool := Outil.CRAYON
var ink := 1                         ## couleur en main, de 1 à 15
var mirror := false

var _undo: Array[PackedByteArray] = []
var _redo: Array[PackedByteArray] = []
var _finger := -1
var _last := Vector2i(-1, -1)


func _init(code := "") -> void:
	mouse_filter = MOUSE_FILTER_STOP
	open(code if Motifs.valid(code) else Motifs.blank())


func open(code: String) -> void:
	palette = Motifs.palette_of(code)
	cells.resize(Motifs.N * Motifs.N)
	for i in cells.size():
		cells[i] = code.substr(i + 1, 1).hex_to_int()
	_undo.clear()
	_redo.clear()
	queue_redraw()


func code() -> String:
	var t := "%x" % palette
	for c in cells:
		t += "%x" % c
	return t


func set_palette(k: int) -> void:
	palette = k
	queue_redraw()
	changed.emit()


# --- gestes ----------------------------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _finger < 0:
			_finger = e.index
			_begin(e.position)
		elif not e.pressed and e.index == _finger:
			_finger = -1
			_end()
		accept_event()
	elif e is InputEventScreenDrag and e.index == _finger:
		_go(e.position)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			_begin(e.position)
		else:
			_end()
		accept_event()
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_go(e.position)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_finger = -1
		_last = Vector2i(-1, -1)


func _at(p: Vector2) -> Vector2i:
	return Vector2i((p / (size.x / Motifs.N)).floor())


func _inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < Motifs.N and c.y < Motifs.N


func _begin(p: Vector2) -> void:
	var c := _at(p)
	if not _inside(c):
		return
	remember()
	if tool == Outil.SEAU:
		fill(c, ink)
		if mirror:
			fill(Vector2i(Motifs.N - 1 - c.x, c.y), ink)
		Son.play("goutte", -8.0)
		_changed()
		return
	_last = c
	_dab(c)
	Son.play("tic", -16.0, 1.3)
	_changed()


func _go(p: Vector2) -> void:
	if _last.x < 0:
		return
	var c := _at(p).clamp(Vector2i.ZERO, Vector2i.ONE * (Motifs.N - 1))
	if c == _last:
		return
	# le doigt va vite : on relie les deux cases, sans trou
	var d := c - _last
	var n := maxi(absi(d.x), absi(d.y))
	for k in range(1, n + 1):
		_dab(Vector2i((Vector2(_last) + Vector2(d) * float(k) / n).round()))
	_last = c
	_changed()


func _end() -> void:
	_last = Vector2i(-1, -1)


func _dab(c: Vector2i) -> void:
	var v := 0 if tool == Outil.GOMME else ink
	var wide := tool == Outil.PINCEAU
	for dy in (2 if wide else 1):
		for dx in (2 if wide else 1):
			var q := c + Vector2i(dx, dy)
			for m: Vector2i in ([q, Vector2i(Motifs.N - 1 - q.x, q.y)] if mirror else [q]):
				if _inside(m):
					cells[m.y * Motifs.N + m.x] = v


func fill(c: Vector2i, v: int) -> void:
	## Remplit toutes les cases de la même couleur qui se touchent.
	var old := cells[c.y * Motifs.N + c.x]
	if old == v:
		return
	var todo: Array[Vector2i] = [c]
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if not _inside(q) or cells[q.y * Motifs.N + q.x] != old:
			continue
		cells[q.y * Motifs.N + q.x] = v
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(q + d)


func empty() -> void:
	remember()
	cells.fill(0)
	_changed()


# --- revenir en arrière ----------------------------------------------------------------------------------------------

func remember() -> void:
	_undo.append(cells.duplicate())
	if _undo.size() > BACK:
		_undo.pop_front()
	_redo.clear()


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func undo() -> void:
	if can_undo():
		_redo.append(cells.duplicate())
		cells = _undo.pop_back()
		_changed()


func redo() -> void:
	if can_redo():
		_undo.append(cells.duplicate())
		cells = _redo.pop_back()
		_changed()


func _changed() -> void:
	queue_redraw()
	changed.emit()


# --- affichage -------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var s := size.x / Motifs.N
	var cols := Motifs.colors(palette).map(func(c: String) -> Color: return Color(c))
	draw_style_box(Style.box(Color("#fffaf0"), 14, 0, 6), Rect2(Vector2.ZERO, size).grow(6))
	for y in Motifs.N:
		for x in Motifs.N:
			var v := cells[y * Motifs.N + x]
			var r := Rect2(Vector2(x, y) * s, Vector2(s, s)).grow(0.4)
			if v > 0:
				draw_rect(r, cols[v - 1])
			else:
				draw_rect(r, Color("#fff8ea") if (x + y) % 2 == 0 else Color("#f3e9da"))
	for k in range(1, Motifs.N):
		var c := Color(Style.NUIT, 0.30 if k == 8 else (0.17 if k % 4 == 0 else 0.08))
		draw_line(Vector2(k * s, 0), Vector2(k * s, size.y), c, 2.0 if k == 8 else 1.0)
		draw_line(Vector2(0, k * s), Vector2(size.x, k * s), c, 2.0 if k == 8 else 1.0)
	if mirror:
		draw_dashed_line(Vector2(size.x * 0.5, 0), Vector2(size.x * 0.5, size.y), Style.CORAIL, 4.0, 12.0)
