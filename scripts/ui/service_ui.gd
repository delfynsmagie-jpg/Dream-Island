class_name ServiceUI
extends Control
## L'écran du service : ce que chacun veut, dans une bulle ; les plats en bas ; le plateau, le temps et les pourboires en haut.

signal quit

const PLAT := 128.0

var game: Service
var _face: Control
var _close: Bouton
var _t := 0.0
var _pops: Array = []                ## [texte ou image, endroit du monde, temps, couleur]
var _shake := {}                     ## indice de plat -> secousse
var _big := ""
var _big_t := 0.0
var _purse := 0.0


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


func bind(g: Service) -> void:
	game = g
	g.served.connect(func(at: Vector3, tip: int) -> void: _pops.append(["+%d" % tip, at, 0.0, Color("#ffe08a")]))
	g.refused.connect(func(at: Vector3) -> void: _pops.append(["Pas ça !", at, 0.0, Color("#ffd0dc")]))
	g.lost.connect(func(at: Vector3) -> void:
		_pops.append(["Trop long…", at, 0.0, Color("#d9d3ff")])
		Son.play("rate", -10.0))


func big(text: String, seconds := 1.0) -> void:
	_big = text
	_big_t = seconds


func plates() -> Array:
	## Les plats, en bas, à portée de pouce : [identifiant, rectangle].
	var m := Style.safe_margins(self)
	var l := game.menu()
	var w := PLAT + 16.0
	var x := (size.x - w * l.size()) * 0.5
	var out := []
	for k in l.size():
		out.append([l[k], Rect2(x + w * k + 8.0, size.y - m.w - PLAT - 18.0, PLAT, PLAT)])
	return out


func bubble(c: Dictionary) -> Vector2:
	var eye := get_viewport().get_camera_3d()
	return eye.unproject_position(game.head(c)) - Vector2(0, 46) if eye else Vector2.ZERO


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		tap(e.position)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tap(e.position)


func tap(p: Vector2) -> void:
	if game == null or not game.running:
		return
	for l: Array in plates():
		if (l[1] as Rect2).grow(8.0).has_point(p):
			if game.ask_dish(l[0]):
				Son.ui()
				Settings.vibrate(8)
			else:
				_shake[l[0]] = 0.35
				Son.play("refus", -12.0)
			return
	var m := Style.safe_margins(self)
	for k in game.tray.size():
		if Rect2(_tray_at(m, k), Vector2(84, 84)).has_point(p):
			game.drop(k)
			return
	var best := {}
	var bd := 118.0
	for c: Dictionary in game.clients:
		if c.pas in [Service.Pas.ATTEND, Service.Pas.REGARDE]:
			var d := minf(bubble(c).distance_to(p), (bubble(c) + Vector2(0, 88)).distance_to(p))
			if d < bd:
				bd = d
				best = c
	if not best.is_empty() and game.ask_client(best):
		Son.ui()
		Settings.vibrate(8)


func _tray_at(m: Vector4, k: int) -> Vector2:
	return Vector2(m.x + 104.0 + k * 90.0, m.y + 8.0)


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	for p in _pops:
		p[2] += delta
	_pops = _pops.filter(func(p: Array) -> bool: return p[2] < 1.0)
	for k: String in _shake.keys():
		_shake[k] -= delta
		if _shake[k] <= 0.0:
			_shake.erase(k)
	if game:
		_purse = lerpf(_purse, game.tips, 1.0 - exp(-delta * 8.0))
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	_face.queue_redraw()


func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := true) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.85 * col.a))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw_face() -> void:
	if game == null:
		return
	var m := Style.safe_margins(self)
	# les bulles des clients
	for c: Dictionary in game.clients:
		if c.pas != Service.Pas.ATTEND and c.pas != Service.Pas.MANGE:
			continue
		var o := bubble(c)
		if c.pas == Service.Pas.MANGE:
			_face.draw_texture_rect(Style.icon("coeur"), Rect2(o - Vector2(22, 10 + 6.0 * sin(_t * 5.0)), Vector2(44, 44)), false, Color("#ff7f97"))
			continue
		var left := clampf(1.0 - float(c.t) / float(c.max), 0.0, 1.0)
		var col := Style.MENTHE if left > 0.55 else (Style.SOLEIL if left > 0.25 else Style.CORAIL)
		var z := 46.0 + (3.0 * absf(sin(_t * 9.0)) if left < 0.25 else 0.0)
		var asked := game.jobs.any(func(j: Array) -> bool: return j[0] == "client" and is_same(j[1], c))
		_face.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, z - 6), o + Vector2(13, z - 6), o + Vector2(0, z + 17)]), Color(1, 1, 1, 0.97))
		_face.draw_circle(o, z + 5.0, Style.LAVANDE if asked else Color(1, 1, 1, 0.97), true, -1, true)
		_face.draw_circle(o, z, Color(1, 1, 1, 0.99), true, -1, true)
		_face.draw_arc(o, z - 4.0, -PI * 0.5, -PI * 0.5 + TAU * left, 40, col, 7.0, true)
		_face.draw_texture_rect(Db.icon(c.plat), Rect2(o - Vector2(33, 33), Vector2(66, 66)), false)
	for p: Array in _pops:
		var eye := get_viewport().get_camera_3d()
		if eye:
			_text(Style.F_TITRE, p[0], eye.unproject_position(p[1]) - Vector2(0, 60.0 + p[2] * 60.0), 34, Color(p[3], 1.0 - clampf((p[2] - 0.6) / 0.4, 0.0, 1.0)))
	# les plats
	for l: Array in plates():
		var r: Rect2 = l[1]
		if _shake.has(l[0]):
			r.position.x += sin(_t * 60.0) * 7.0
		_face.draw_style_box(Style.box(Color(Style.CREME, 0.97), 30, 0, 8), r)
		_face.draw_texture_rect(Db.icon(l[0]), r.grow(-14.0), false)
		var n := game.jobs.filter(func(j: Array) -> bool: return j[0] == "plat" and j[1] == l[0]).size()
		if n > 0:
			_face.draw_circle(r.position + Vector2(r.size.x - 12, 14), 19, Style.LAVANDE, true, -1, true)
			_text(Style.F_TITRE, str(n), r.position + Vector2(r.size.x - 12, 23), 24, Color.WHITE)
	# le plateau
	for k in game.room_on_tray():
		var at := _tray_at(m, k)
		_face.draw_style_box(Style.box(Color(Style.CREME, 0.95 if k < game.tray.size() else 0.45), 24, 0, 4), Rect2(at, Vector2(84, 84)))
		if k < game.tray.size():
			_face.draw_texture_rect(Db.icon(game.tray[k]), Rect2(at + Vector2(8, 8), Vector2(68, 68)), false)
	# le temps
	var o2 := Vector2(size.x * 0.5, m.y + 54.0)
	var s := ceili(maxf(0.0, game.duration() - game.t))
	var hurry := s < 15
	_face.draw_circle(o2, 50, Color(Style.CREME, 0.95), true, -1, true)
	_face.draw_arc(o2, 43, 0, TAU, 64, Color(Style.NUIT, 0.12), 8.0, true)
	_face.draw_arc(o2, 43, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - game.t / game.duration(), 0.0, 1.0), 64, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var tt := str(s)
	var w := Style.F_TITRE.get_string_size(Langue.t(tt), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	_face.draw_string(Style.F_TITRE, o2 + Vector2(-w * 0.5, 13), Langue.t(tt), HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.CORAIL if hurry else Style.NUIT)
	# clients et pourboires
	var x := size.x - m.z - 214.0
	_face.draw_style_box(Style.box(Color(Style.CREME, 0.95), 34, 0, 6), Rect2(x, m.y + 8.0, 206, 70))
	_face.draw_texture_rect(Style.icon("songe"), Rect2(x + 14, m.y + 24, 38, 38), false, Besoins.OR)
	_face.draw_string(Style.F_TITRE, Vector2(x + 58, m.y + 54), str(roundi(_purse)), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Style.NUIT)
	var d := "%d/%d" % [game.done, game.total()]
	_face.draw_string(Style.F_TITRE, Vector2(x + 192 - Style.F_TITRE.get_string_size(Langue.t(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x, m.y + 53), Langue.t(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.CORAIL)
	if _big_t > 0.0:
		_text(Style.F_TITRE, _big, Vector2(size.x * 0.5, size.y * 0.42), 84, Color(1, 1, 1, clampf(_big_t * 4.0, 0.0, 1.0)))
