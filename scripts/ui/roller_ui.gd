class_name RollerUI
extends Control
## L'écran de la course : place, tour, temps, petit plan, manche, élan et saut.

signal quit

var race: GrandPrix
var pad: Manette
var canon := false                   ## l'élan a été demandé juste au bon moment, au feu vert
var _press := -10.0
var _t := 0.0
var _big := ""
var _big_t := 0.0
var _big_col := Color.WHITE
var _close: Bouton
var _face: Control
var _map := PackedVector2Array()
var _place := 0
var _pop := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	pad = Manette.new()
	pad.tip = "Glisse pour tourner"
	add_child(pad)
	pad.add_key("elan", "eclat", Style.CORAIL, 76, Vector2(112, 118), "Élan")
	pad.add_key("saut", "saut", Style.CIEL, 54, Vector2(262, 92), "Saut")
	pad.hit.connect(_on_hit)
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_close = Bouton.disc("fermer", 72)
	_close.pressed.connect(func() -> void: quit.emit())
	add_child(_close)
	# le plan : le tracé vu d'en haut, à la taille d'une vignette
	var c: Array = PisteEtincelle.data().centre
	for k in range(0, c.size(), 3):
		_map.append(Vector2(c[k][0], c[k][2]) * 2.55)
	_map.append(_map[0])


func big(text: String, col := Color.WHITE, seconds := 1.0) -> void:
	_big = text
	_big_col = col
	_big_t = seconds


func _on_hit(id: String) -> void:
	if not race.running:
		if id == "elan":
			_press = _t
		return
	if id == "elan":
		if race.boost():
			Son.play("elan", -2.0)
	elif race.jump():
		Son.play("saut", -5.0)


func ready_now() -> bool:
	## Vrai si l'on a touché « Élan » juste avant le feu vert.
	canon = _t - _press < 0.45
	return canon


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	_pop = move_toward(_pop, 0.0, delta * 3.0)
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	if race == null or race.me.is_empty():
		return
	var k := Input.get_axis("ui_left", "ui_right")
	race.steer = clampf(pad.stick.x * 1.25 + k, -1.0, 1.0)
	var b: Dictionary = pad.keys.elan
	b.gauge = float(race.me.energy) if race.me.boost <= 0.0 else float(race.me.boost) / GrandPrix.ELAN
	b.on = race.me.energy >= 1.0 or not race.running
	b.cap = "Élan !" if race.me.energy >= 1.0 else "Élan"
	var p := race.place_of(race.me)
	if p != _place:
		_pop = 1.0 if _place != 0 else 0.0
		_place = p
	_face.queue_redraw()


static func clock(s: float) -> String:
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


static func nth(n: int) -> String:
	return "1er" if n == 1 else "%de" % n


func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := false) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.80))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw_face() -> void:
	if race == null or race.me.is_empty():
		return
	var m := Style.safe_margins(self)
	var x := m.x + 96.0
	# la place, en grand
	var s := int(74 * (1.0 + _pop * 0.35))
	_text(Style.F_TITRE, nth(_place), Vector2(x, m.y + 66.0), s, Color("#ffd45e") if _place == 1 else Color.WHITE)
	_text(Style.F_FORT, "sur %d" % race.racers.size(), Vector2(x + 4.0, m.y + 96.0), 24, Color(1, 1, 1, 0.92))
	# tour et temps
	var c := size.x * 0.5
	_face.draw_style_box(Style.box(Color(Style.CREME, 0.94), 26, 0, 6), Rect2(c - 170, m.y + 6, 340, 58))
	_face.draw_string(Style.F_TITRE, Vector2(c - 148, m.y + 45), Langue.t("Tour %d/%d" % [race.lap_of(race.me), GrandPrix.TOURS]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.NUIT)
	_face.draw_string(Style.F_TITRE, Vector2(c + 34, m.y + 45), Langue.t(clock(race.me.end if race.me.end >= 0.0 else race.time)), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.CORAIL)
	# étoiles attrapées
	_face.draw_style_box(Style.box(Color(Style.NUIT, 0.55), 20, 0, 0), Rect2(x, m.y + 108, 96, 40))
	_face.draw_texture_rect(Style.icon("etoile"), Rect2(x + 8, m.y + 112, 32, 32), false, Color("#ffd45e"))
	_face.draw_string(Style.F_TITRE, Vector2(x + 48, m.y + 137), str(race.stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
	# le petit plan
	var o := Vector2(size.x - m.z - 116.0, m.y + 92.0)
	var line := PackedVector2Array()
	for p in _map:
		line.append(o + p)
	_face.draw_polyline(line, Color(0.16, 0.13, 0.32, 0.55), 13.0, true)
	_face.draw_polyline(line, Color(1, 1, 1, 0.92), 6.0, true)
	for r in race.racers:
		if r.moi:
			continue
		var q := PisteEtincelle.at(r.s, r.u)
		_face.draw_circle(o + Vector2(q.x, q.z) * 2.55, 6.0, _tint(r), true, -1, true)
	var mine := PisteEtincelle.at(race.me.s, race.me.u)
	_face.draw_circle(o + Vector2(mine.x, mine.z) * 2.55, 10.0, Color.WHITE, true, -1, true)
	_face.draw_circle(o + Vector2(mine.x, mine.z) * 2.55, 7.0, Style.CORAIL, true, -1, true)
	# qui est devant, qui est derrière
	var l := race.order()
	var i := l.find(race.me)
	var y := size.y - m.w - 262.0
	for k: int in [i - 1, i + 1]:
		if k < 0 or k >= l.size() or race.me.end >= 0.0:
			continue
		var r: Dictionary = l[k]
		var gap := absf(float(r.s) - float(race.me.s))
		var up := k < i
		var yy := m.y + (92.0 if up else 124.0)
		_text(Style.F_FORT, "%s %s, à %d m" % ["Devant :" if up else "Derrière :", r.nom, maxi(1, roundi(gap))], Vector2(c, yy), 23, Color("#ffe9a8") if up else Color(1, 1, 1, 0.9), true)
	if _big_t > 0.0 and _big != "":
		var a := clampf(_big_t * 4.0, 0.0, 1.0)
		var z := 1.0 + 0.22 * clampf(_big_t - 0.75, 0.0, 1.0)
		_text(Style.F_TITRE, _big, Vector2(c, size.y * 0.40), int(96 * z), Color(_big_col, a), true)


func _tint(r: Dictionary) -> Color:
	return [Color("#7fd9b4"), Color("#8cc4f4"), Color("#ffc45e"), Color("#b69cf5"), Color("#ff9ec0"), Color("#ffd9a6")][int(r.k) % 6]
