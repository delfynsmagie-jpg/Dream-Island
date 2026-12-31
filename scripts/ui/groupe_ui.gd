class_name GroupeUI
extends Control
## L'écran du concert : trois rangées de notes qui arrivent vers soi, et trois grosses touches. Tout le tiers de l'écran répond.

signal quit
signal start                         ## tout le monde est là, on commence

const COL := [Color("#ff8d78"), Color("#ffc94d"), Color("#6fb6f7")]
const LOIN := 2.3                    ## fuite de la piste
const TOUCHES := [[KEY_LEFT, KEY_Q, KEY_A, KEY_D], [KEY_DOWN, KEY_S, KEY_F, KEY_SPACE], [KEY_RIGHT, KEY_J, KEY_K]]

var concert: Concert
var waiting := false:                ## sur scène, on attend ses amis
	set(v):
		waiting = v
		if _go:
			_go.visible = v and lead
			_face.queue_redraw()
var lead := true                     ## c'est moi qui donne le départ
var crew := ""                       ## qui est sur scène
var lit: Array[float] = [0.0, 0.0, 0.0]        ## éclat de chaque touche

var _down: Array[float] = [0.0, 0.0, 0.0]
var _say: Array = []                 ## [texte, touche, temps restant, couleur]
var _bits: Array = []                ## éclats : [place, élan, temps restant, couleur, taille]
var _face: Control
var _close: Bouton
var _go: Bouton
var _big := ""
var _big_t := 0.0
var _pop := 0.0
var _shown := -99


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_close = Bouton.cross(func() -> void: quit.emit())
	add_child(_close)
	_go = Bouton.pill("Commencer", Style.MENTHE, "note", 30)
	_go.name = "Commencer"
	_go.pressed.connect(func() -> void: start.emit())
	_go.visible = waiting and lead
	add_child(_go)


func follow(c: Concert) -> void:
	concert = c
	c.touched.connect(_on_touched)
	c.missed.connect(_on_missed)


func big(text: String, seconds := 0.8) -> void:
	_big = text
	_big_t = seconds


func speed() -> float:
	## Secondes que met une note à venir jusqu'à soi.
	return [2.3, 2.0, 1.7][clampi(concert.hard - 1, 0, 2)] if concert else 2.0


# --- la piste ----------------------------------------------------------------------------------------------------------------

func _base() -> float:
	return size.y - Style.safe_margins(self).w - 116.0


func _f(z: float) -> float:
	return 1.0 / (1.0 + LOIN * maxf(z, -0.12))


func _wide() -> float:
	return clampf(size.x * 0.185, 200.0, 330.0)


func spot(lane: float, z: float) -> Vector2:
	## z : 0 sur les touches, 1 tout au bout de la piste.
	var far := size.y * 0.30
	return Vector2(size.x * 0.5 + (lane - 1.0) * _wide() * _f(z), far + (_base() - far) * _f(z))


# --- les doigts --------------------------------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		_tap(e.position)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_tap(e.position)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	for k in 3:
		if e.physical_keycode in TOUCHES[k]:
			strike(k)
			get_viewport().set_input_as_handled()


func _tap(p: Vector2) -> void:
	if p.y < size.y * 0.24:
		return
	var w := _wide() * 0.5
	strike(0 if p.x < size.x * 0.5 - w else (1 if p.x < size.x * 0.5 + w else 2))


func strike(lane: int) -> void:
	if concert == null or waiting:
		return
	_down[lane] = 1.0
	if concert.press(lane) == 0 and concert.running and concert.t > 0.0:
		Son.play("tic", -17.0, 0.7)


func _on_touched(lane: int, how: int) -> void:
	lit[lane] = 1.0
	_pop = 1.0
	_word("Parfait !" if how == 2 else "Bien", lane, Color("#fff3b8") if how == 2 else Color.WHITE)
	var c := spot(lane, 0.0)
	for k in (9 if how == 2 else 5):
		var a := randf() * TAU
		_bits.append([c, Vector2(cos(a), sin(a) - 0.6) * randf_range(160.0, 420.0), 0.5, COL[lane].lightened(0.35), randf_range(6.0, 13.0)])
	Settings.vibrate(8 if how == 2 else 5)


func _on_missed(lane: int) -> void:
	_word("Oups", lane, Color("#d9d3ff"))


func _word(text: String, lane: int, col: Color) -> void:
	_say = _say.filter(func(w: Array) -> bool: return w[1] != lane)
	_say.append([text, lane, 0.55, col])


func _process(delta: float) -> void:
	for k in 3:
		_down[k] = move_toward(_down[k], 0.0, delta * 6.0)
		lit[k] = move_toward(lit[k], 0.0, delta * 3.4)
	_pop = move_toward(_pop, 0.0, delta * 5.0)
	_big_t -= delta
	for w in _say:
		w[2] -= delta
	_say = _say.filter(func(w: Array) -> bool: return w[2] > 0.0)
	for b in _bits:
		b[0] += b[1] * delta
		b[1].y += 900.0 * delta
		b[2] -= delta
	_bits = _bits.filter(func(b: Array) -> bool: return b[2] > 0.0)
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	_go.size = _go.custom_minimum_size
	_go.position = Vector2((size.x - _go.size.x) * 0.5, size.y - m.w - _go.size.y - 34.0)
	if concert and concert.running and concert.t < 0.0:
		var left := int(ceilf(-concert.t / concert.beat()))
		if left != _shown:
			_shown = left
			big(str(left), concert.beat() * 0.9)
	elif _shown > 0:
		_shown = 0
		big("Joue !", 0.8)
	_face.queue_redraw()


# --- dessin ------------------------------------------------------------------------------------------------------------------

func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := true) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.80 * col.a))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw_face() -> void:
	var m := Style.safe_margins(self)
	if concert == null:
		return
	if waiting:
		var c := size.x * 0.5
		var y := size.y - m.w - 268.0
		_face.draw_style_box(Style.box(Color(Style.CREME, 0.96), 34, 0, 10), Rect2(c - 430, y, 860, 236))
		_line("Sur scène avec toi", Vector2(c, y + 48), 32, Style.NUIT, Style.F_TITRE)
		_line(crew, Vector2(c, y + 90), 25, Style.NUIT_DOUX, Style.F_FORT)
		if not lead:
			_line("On attend le départ…", Vector2(c, y + 168), 28, Style.CORAIL, Style.F_TITRE)
		return
	_draw_road()
	# le morceau et où l'on en est
	_face.draw_style_box(Style.box(Color(0.17, 0.14, 0.36, 0.60), 34, 0, 0), Rect2(m.x + 88.0, m.y + 2.0, 326.0, 80.0))
	_face.draw_style_box(Style.box(Color(0.17, 0.14, 0.36, 0.60), 34, 0, 0), Rect2(size.x - m.z - 226.0, m.y + 4.0, 220.0, 76.0))
	var x := m.x + 108.0
	_text(Style.F_TITRE, concert.song.nom, Vector2(x, m.y + 42.0), 28, Color.WHITE, false)
	var bar := Rect2(x, m.y + 56.0, 286, 13)
	_face.draw_style_box(Style.box(Color(Style.NUIT, 0.55), 7, 0, 0), bar)
	var k := clampf(concert.t / float(concert.song.long), 0.0, 1.0)
	if k > 0.03:
		_face.draw_style_box(Style.box(Style.PECHE, 7, 0, 0), Rect2(bar.position, Vector2(286 * k, 13)))
	# les étoiles que l'on aura en continuant comme cela
	var s := concert.score()
	for i in 3:
		var at := Vector2(size.x - m.z - 214.0 + i * 70.0, m.y + 14.0)
		var part: float = clampf(s / Concert.VISEES[i], 0.0, 1.0)
		_face.draw_texture_rect(Style.icon("etoile"), Rect2(at, Vector2(56, 56)), false, Color(0.08, 0.06, 0.20, 0.75))
		if part >= 1.0:
			_face.draw_texture_rect(Style.icon("etoile"), Rect2(at + Vector2(4, 4), Vector2(48, 48)), false, Color("#ffd45e"))
		elif part > 0.02:
			_face.draw_texture_rect_region(Style.icon("etoile"), Rect2(at + Vector2(4, 4 + 48 * (1.0 - part)), Vector2(48, 48 * part)), Rect2(Vector2(0, Style.icon("etoile").get_height() * (1.0 - part)), Vector2(Style.icon("etoile").get_width(), Style.icon("etoile").get_height() * part)), Color("#ffd45e", 0.8))
	if concert.combo >= 4:
		var z := int(52 * (1.0 + _pop * 0.22))
		_text(Style.F_TITRE, "%d" % concert.combo, Vector2(size.x - m.z - 118.0, m.y + 138.0), z, Color("#ffe08a") if concert.combo >= 20 else Color.WHITE)
		_text(Style.F_FORT, "à la suite", Vector2(size.x - m.z - 118.0, m.y + 168.0), 22, Color(1, 1, 1, 0.92))
	if _big_t > 0.0:
		_text(Style.F_TITRE, _big, Vector2(size.x * 0.5, size.y * 0.42), 104, Color(1, 1, 1, clampf(_big_t * 5.0, 0.0, 1.0)))


func _line(t: String, at: Vector2, s: int, col: Color, f: Font) -> void:
	var px := Style.ts(s)
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	while w > 800.0 and px > 14:
		px -= 1
		w = f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw_road() -> void:
	var edge := 0.56
	# la piste, plus transparente au loin : on voit le groupe derrière
	var far := 1.0
	var steps := 8
	for i in steps:
		var a := lerpf(-0.12, far, float(i) / steps)
		var b := lerpf(-0.12, far, float(i + 1) / steps)
		var ca := Color(0.17, 0.14, 0.36, 0.74 * (1.0 - maxf(a, 0.0)) + 0.06)
		var cb := Color(0.17, 0.14, 0.36, 0.74 * (1.0 - maxf(b, 0.0)) + 0.06)
		_face.draw_polygon(PackedVector2Array([spot(-edge, a), spot(2.0 + edge, a), spot(2.0 + edge, b), spot(-edge, b)]), PackedColorArray([ca, ca, cb, cb]))
	for l in 3:
		if _down[l] > 0.0 or lit[l] > 0.0:
			var c: Color = COL[l]
			var a := maxf(_down[l] * 0.22, lit[l] * 0.42)
			_face.draw_polygon(PackedVector2Array([spot(l - 0.5, -0.12), spot(l + 0.5, -0.12), spot(l + 0.5, 0.75), spot(l - 0.5, 0.75)]), PackedColorArray([Color(c, a), Color(c, a), Color(c, 0.0), Color(c, 0.0)]))
	for l in [-0.5, 0.5, 1.5, 2.5]:
		_face.draw_polyline_colors(PackedVector2Array([spot(l, -0.12), spot(l, 0.4), spot(l, 1.0)]), PackedColorArray([Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)]), 3.0, true)
	# les temps : une barre par battement
	var sp := speed()
	var bt := concert.beat()
	var b0 := ceilf(concert.t / bt)
	for i in int(sp / bt) + 1:
		var z := ((b0 + i) * bt - concert.t) / sp
		if z < 1.0:
			_face.draw_line(spot(-edge, z), spot(2.0 + edge, z), Color(1, 1, 1, (0.20 if int(b0 + i) % 4 == 0 else 0.09) * (1.0 - z)), 2.0 + 2.0 * _f(z), true)
	# les touches
	for l in 3:
		var c := spot(l, 0.0)
		var r := _wide() * 0.34 * (1.0 - 0.08 * _down[l])
		_face.draw_circle(c, r + 9.0, Color(1, 1, 1, 0.90), true, -1, true)
		_face.draw_circle(c, r, COL[l].darkened(0.10 if _down[l] < 0.5 else 0.0).lerp(Color.WHITE, lit[l] * 0.55), true, -1, true)
		_shape(l, c, r * 0.46, Color(1, 1, 1, 0.85))
	# les notes, de la plus lointaine à la plus proche
	for i in range(concert.notes.size() - 1, -1, -1):
		var n: Array = concert.notes[i]
		if int(n[2]) > 0:
			continue
		var z := (float(n[0]) - concert.t) / sp
		if z > 1.0 or z < -0.12:
			continue
		var c := spot(n[1], z)
		var r := _wide() * 0.235 * _f(z)
		var a := clampf((1.0 - z) * 5.0, 0.0, 1.0) * (0.35 if int(n[2]) < 0 else 1.0)
		_face.draw_circle(c + Vector2(0, r * 0.20), r * 1.12, Color(0.1, 0.08, 0.24, 0.35 * a), true, -1, true)
		_face.draw_circle(c, r * 1.12, Color(1, 1, 1, a), true, -1, true)
		_face.draw_circle(c, r * 0.94, Color(COL[int(n[1])], a), true, -1, true)
		_shape(int(n[1]), c, r * 0.46, Color(1, 1, 1, a))
	for b: Array in _bits:
		_face.draw_circle(b[0], b[4] * clampf(b[2] * 3.0, 0.0, 1.0), Color(b[3], clampf(b[2] * 3.0, 0.0, 1.0)), true, -1, true)
	for w: Array in _say:
		var up := (0.55 - float(w[2])) * 60.0
		_text(Style.F_TITRE, w[0], spot(w[1], 0.0) - Vector2(0, _wide() * 0.42 + 14.0 + up), 34, Color(w[3], clampf(float(w[2]) * 5.0, 0.0, 1.0)))


func _shape(l: int, c: Vector2, r: float, col: Color) -> void:
	## Une forme par rangée : on les reconnaît sans regarder la couleur.
	match l:
		0:
			_face.draw_circle(c, r * 0.85, col, true, -1, true)
		1:
			var p := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + k * PI / 5.0
				p.append(c + Vector2(cos(a), sin(a)) * r * (1.18 if k % 2 == 0 else 0.56))
			_face.draw_colored_polygon(p, col)
		2:
			_face.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.1), c + Vector2(r * 1.1, 0), c + Vector2(0, r * 1.1), c + Vector2(-r * 1.1, 0)]), col)
