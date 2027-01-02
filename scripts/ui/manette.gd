class_name Manette
extends Control
## Les commandes d'une course ou d'une partie à part : un manche qui suit le pouce, et de gros boutons qui répondent dès qu'on les
## touche. Plusieurs doigts à la fois.

signal hit(id: String)
signal let_go(pull: Vector2)         ## en mode lance-pierre : le doigt vient de se lever
signal look(rel: Vector2)            ## un doigt glisse à côté des commandes : là où la caméra est au joueur (le skatepark), il la tourne

const R := 96.0

var stick := Vector2.ZERO
var tip := ""                        ## ce qui s'écrit à côté du manche tant que l'on n'y a pas touché
var stick_off := false               ## pas de manche dans cette épreuve : que des boutons
var sling := false                   ## pas de manche non plus : on tire en arrière, n'importe où, et on lâche (voir pull)
var keys := {}                       ## nom -> {tex, col, r, at, on, gauge, finger, pop, cap}
var frozen := false:
	set(v):
		frozen = v
		if v:
			release()

signal empty()                       ## le doigt que l'on suivait encore après la fin vient de se lever

var heir: Hud                        ## le jeu est fini et le doigt encore posé : ce qu'il fait va à l'écran de jeu, jusqu'à ce qu'il se lève

var _finger := -1
var _eyes := -1                      ## le doigt qui regarde (voir look)
var _from := Vector2.ZERO
var _now := Vector2.ZERO
var _used := false
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP


func adopt(i: int, from: Vector2, now: Vector2) -> void:
	## Un doigt déjà posé sur le manche de l'écran de jeu conduit maintenant celui-ci, sans avoir à se relever (voir Hud.lend).
	_finger = i
	_from = from
	_used = true
	_move(i, now)


func add_key(id: String, icon: String, col: Color, r: float, at: Vector2, cap := "") -> void:
	## at : centre du bouton, compté depuis le coin du bas (à droite, ou à gauche pour un gaucher).
	keys[id] = {"tex": Style.icon(icon), "col": col, "r": r, "at": at, "on": true, "gauge": 1.0, "finger": -1, "pop": 0.0, "cap": cap}


func pull() -> Vector2:
	## De combien on a tiré, en pixels, à l'opposé du doigt ; zéro si l'on ne touche pas l'écran.
	return _from - _now if sling and _finger >= 0 else Vector2.ZERO


func held(id: String) -> bool:
	return keys.has(id) and int(keys[id].finger) >= 0


func release() -> void:
	_finger = -1
	_eyes = -1
	stick = Vector2.ZERO
	for k: Dictionary in keys.values():
		k.finger = -1
	queue_redraw()


func center(id: String) -> Vector2:
	var m := Style.safe_margins(self)
	var a: Vector2 = keys[id].at
	return Vector2(m.x + a.x if Settings.get_v("left_handed") else size.x - m.z - a.x, size.y - m.w - a.y)


func _process(delta: float) -> void:
	_t += delta
	if _t > 9.0:
		_used = true                     # l'aide a eu le temps d'être lue
	for k: Dictionary in keys.values():
		k.pop = move_toward(float(k.pop), 1.0 if int(k.finger) >= 0 else 0.0, delta * 9.0)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if is_instance_valid(heir):
		if e is InputEventScreenDrag:
			heir._touch_move(e.index, e.position, e.relative)
		elif e is InputEventScreenTouch and not e.pressed:
			heir._touch_up(e.index, e.position)
			empty.emit()
		accept_event()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index)
		accept_event()
	elif e is InputEventScreenDrag:
		_move(e.index, e.position)
		if e.index == _eyes:
			look.emit(e.relative)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down(0, e.position)
		else:
			_up(0)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_move(0, e.position)
		if _eyes == 0:
			look.emit(e.relative)


func _down(i: int, p: Vector2) -> void:
	if frozen:
		return
	var best := ""
	var bd := 1e9
	for id: String in keys:
		var d := center(id).distance_to(p) - float(keys[id].r)
		if d < 26.0 and d < bd:
			bd = d
			best = id
	if best != "":
		keys[best].finger = i
		if keys[best].on:
			Settings.vibrate(10)
			hit.emit(best)
		return
	var side := p.x / size.x
	if sling:
		if _finger < 0:
			_finger = i
			_from = p
			_now = p
			_used = true
		return
	if not stick_off and _finger < 0 and (side > 0.45 if Settings.get_v("left_handed") else side < 0.55):
		_finger = i
		_from = p
		_now = p
		_used = true
	elif _eyes < 0:
		_eyes = i


func _move(i: int, p: Vector2) -> void:
	if i != _finger:
		return
	_now = p
	if sling:
		return
	var d := p - _from
	if d.length() > R * 1.3:
		_from = p - d.normalized() * R * 1.3
		d = p - _from
	stick = (d / R).limit_length(1.0)
	if stick.length() < 0.10:
		stick = Vector2.ZERO


func _up(i: int) -> void:
	if i == _finger:
		var p := pull()
		_finger = -1
		stick = Vector2.ZERO
		if sling and p.length() > 8.0:
			let_go.emit(p)
	if i == _eyes:
		_eyes = -1
	for k: Dictionary in keys.values():
		if int(k.finger) == i:
			k.finger = -1


func _draw() -> void:
	var m := Style.safe_margins(self)
	if stick_off:
		pass
	elif sling:
		if _finger >= 0:
			draw_circle(_from, 15, Color(1, 1, 1, 0.5), true, -1, true)
			draw_line(_from, _now, Color(1, 1, 1, 0.35), 5.0, true)
			draw_circle(_now, 34, Color(1, 1, 1, 0.30), true, -1, true)
			draw_arc(_now, 34, 0, TAU, 48, Color(1, 1, 1, 0.7), 4.0, true)
	elif _finger < 0:
		var c := Vector2(m.x + 150.0 if not Settings.get_v("left_handed") else size.x - m.z - 150.0, size.y - m.w - 140.0)
		draw_circle(c, R * 0.95, Color(1, 1, 1, 0.13), true, -1, true)
		draw_arc(c, R * 0.95, 0, TAU, 64, Color(1, 1, 1, 0.38), 4.0, true)
		var o := Vector2(sin(_t * 2.2) * 26.0, 0) if not _used else Vector2.ZERO
		draw_circle(c + o, 38, Color(1, 1, 1, 0.36), true, -1, true)
		if not _used and tip != "":
			_words(tip, c + Vector2(0, -R - 26.0), 25)
	else:
		draw_circle(_from, R, Color(1, 1, 1, 0.18), true, -1, true)
		draw_arc(_from, R, 0, TAU, 64, Color(1, 1, 1, 0.55), 5.0, true)
		var k := _from + (_now - _from).limit_length(R)
		draw_circle(k + Vector2(0, 4), 44, Color(0.16, 0.13, 0.32, 0.25), true, -1, true)
		draw_circle(k, 44, Style.CREME, true, -1, true)
		draw_circle(k, 31, Style.PECHE, true, -1, true)
	for id: String in keys:
		var b: Dictionary = keys[id]
		var c := center(id)
		var r := float(b.r) * (1.0 - 0.07 * float(b.pop))
		var full := float(b.gauge) >= 0.999
		var live: bool = b.on and float(b.gauge) >= float(b.get("assez", 0.999))
		var col: Color = b.col if live else (b.col as Color).lerp(Color("#8a84a6"), 0.62)
		if live and id != "tir":
			var w := 0.5 + 0.5 * sin(_t * 5.0)
			draw_circle(c, r + 5.0 + 5.0 * w, Color(b.col, 0.20 + 0.14 * w), true, -1, true)
		draw_circle(c + Vector2(0, 7.0 * (1.0 - float(b.pop))), r, col.darkened(0.24), true, -1, true)
		draw_circle(c, r, col, true, -1, true)
		draw_circle(c + Vector2(0, -r * 0.28), r * 0.62, Color(1, 1, 1, 0.13), true, -1, true)
		if not full:
			draw_arc(c, r - 6.0, -PI * 0.5, -PI * 0.5 + TAU * float(b.gauge), 56, Color(1, 1, 1, 0.95), 9.0, true)
		var s := r * 1.04
		draw_texture_rect(b.tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 1.0 if live else 0.62))
		if b.cap != "":
			_words(b.cap, c + Vector2(0, r + 20.0), 21)


func _words(t: String, c: Vector2, s: int) -> void:
	var f := Style.F_FORT
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var m := Style.safe_margins(self)
	c.x = clampf(c.x, m.x + 14.0 + w * 0.5, maxf(m.x + 14.0 + w * 0.5, size.x - m.z - 14.0 - w * 0.5))      # jamais coupé au bord de l'écran
	draw_string_outline(f, c + Vector2(-w * 0.5, s * 0.35), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, 9, Color(0.16, 0.13, 0.32, 0.72))
	draw_string(f, c + Vector2(-w * 0.5, s * 0.35), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color.WHITE)
