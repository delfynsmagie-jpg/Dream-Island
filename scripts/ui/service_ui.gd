class_name ServiceUI
extends Control
## L'écran du service : le manche, et le gros bouton de cuisine quand il y a un geste à faire ; ce que chacun veut, dans une bulle au-dessus de
## sa tête ; les commandes en haut, avec le temps et les pourboires ; et une flèche qui montre où aller. Servir ne demande aucun bouton.

signal quit

const CARTE := 74.0                  ## une commande, en haut de l'écran

var game: Service
var pad: Manette
var _face: Control
var _close: Bouton
var _t := 0.0
var _pops: Array = []                ## [texte, endroit du monde, temps, couleur]
var _big := ""
var _big_t := 0.0
var _purse := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	pad = Manette.new()
	pad.tip = "Glisse pour marcher"
	add_child(pad)
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_close = Bouton.cross(func() -> void: quit.emit())
	add_child(_close)
	pad.gui_input.connect(_tapped)
	if game is ServiceMaison:
		pad.add_key("main", "couteau", Style.CORAIL, 92, Vector2(138, 142), "Couper")
		pad.hit.connect(func(_id: String) -> void: (game as ServiceMaison).press())


func bind(g: Service) -> void:
	game = g
	g.served.connect(func(at: Vector3, tip: int) -> void: _pops.append(["+%d" % tip, at, 0.0, Color("#ffe08a")]))
	g.said.connect(func(text: String, at: Vector3, col: Color) -> void: _pops.append([text, at, 0.0, col]))
	g.lost.connect(func(at: Vector3) -> void:
		_pops.append(["Trop long…", at, 0.0, Color("#d9d3ff")])
		Son.play("rate", -10.0))


func drive() -> Vector2:
	## Ce que dit le manche, dans le monde.
	if game == null or not game.running:
		return Vector2.ZERO
	var k := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var s := (pad.stick + k).limit_length(1.0)
	if game is ServiceMaison and (game as ServiceMaison).still():
		if s.length() < 0.45:
			return Vector2.ZERO
		(game as ServiceMaison).let_go()
	if s == Vector2.ZERO:
		return Vector2.ZERO
	var f := game.main.cam.forward2()
	return Vector2(-f.y, f.x) * s.x - f * s.y


func big(text: String, seconds := 1.0) -> void:
	_big = text
	_big_t = seconds


func _tapped(e: InputEvent) -> void:
	## Toucher une commande, en haut : c'est celle-là que l'on veut faire d'abord.
	if not game is ServiceMaison or not (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION):
		return
	for o: Array in orders():
		if (o[1] as Rect2).grow(8.0).has_point(e.position):
			(game as ServiceMaison).wish = o[0].plat
			Son.ui()
			Settings.vibrate(8)


func orders() -> Array:
	## Les commandes, en haut : [client, rectangle].
	var m := Style.safe_margins(self)
	var out := []
	var x := m.x + 226.0
	var room_ := size.x - m.z - 236.0 - x
	var l := game.waiting().filter(func(c: Dictionary) -> bool: return c.pas == Service.Pas.ATTEND)
	var w := minf(CARTE + 10.0, room_ / maxf(l.size(), 1.0))
	for c: Dictionary in l:
		out.append([c, Rect2(x, m.y + 8.0, CARTE, CARTE)])
		x += w
	return out


func on_screen(at: Vector3, inset := 70.0) -> Array:
	## Un endroit du monde, sur l'écran : [place, angle de la flèche si c'est dehors, sinon INF].
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return [size * 0.5, INF]
	var behind := eye.is_position_behind(at)
	var p := eye.unproject_position(at)
	var mid := size * 0.5
	if behind:
		p = mid - (p - mid).normalized() * size.x
	var m := Style.safe_margins(self)
	var box := Rect2(m.x + inset, m.y + 108.0 + inset * 0.4, size.x - m.x - m.z - inset * 2.0, size.y - m.y - m.w - 108.0 - inset * 1.4)
	if box.has_point(p):
		return [p, INF]
	var d := p - mid
	var k := 1.0
	if absf(d.x) > 0.001:
		k = minf(k, ((box.end.x if d.x > 0.0 else box.position.x) - mid.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((box.end.y if d.y > 0.0 else box.position.y) - mid.y) / d.y)
	return [mid + d * k, d.angle()]


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	for p in _pops:
		p[2] += delta
	_pops = _pops.filter(func(p: Array) -> bool: return p[2] < 1.1)
	if game:
		_purse = lerpf(_purse, game.tips, 1.0 - exp(-delta * 8.0))
		if game is ServiceMaison:
			_my_button()
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	_face.queue_redraw()


func _my_button() -> void:
	var g := game as ServiceMaison
	var b := g.button()
	var k: Dictionary = pad.keys.main
	k.on = not b.is_empty()
	k.r = move_toward(float(k.r), 92.0 if k.on else 0.1, get_process_delta_time() * 700.0)
	if k.on:
		k.cap = b.cap
		k.tex = b.tex
		k.col = b.col
		k.gauge = 1.0 if b.cap != "Mélanger" or g.prep.n <= 0.0 else clampf(g.prep.n, 0.02, 0.99)
		k["assez"] = 0.0
	else:
		k.cap = ""
	# le doigt posé sur le bouton continue le geste suivant : rien à relâcher entre verser et mélanger
	g.hold(pad.held("main"))


func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := true) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.85 * col.a))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


static func mood(left: float) -> Color:
	return Style.MENTHE if left > 0.55 else (Style.SOLEIL if left > 0.25 else Style.CORAIL)


func _bubble(o: Vector2, z: float, tex: Texture2D, part: float, col: Color, tail: bool, back := Color(1, 1, 1, 0.97)) -> void:
	if tail:
		_face.draw_colored_polygon(PackedVector2Array([o + Vector2(-12, z - 6), o + Vector2(12, z - 6), o + Vector2(0, z + 15)]), back)
	_face.draw_circle(o, z + 4.0, back, true, -1, true)
	if part > 0.0:
		_face.draw_arc(o, z - 3.0, -PI * 0.5, -PI * 0.5 + TAU * part, 40, col, 7.0, true)
	var s := z * 1.36
	_face.draw_texture_rect(tex, Rect2(o - Vector2(s, s) * 0.5, Vector2(s, s)), false)


func _draw_face() -> void:
	if game == null:
		return
	var m := Style.safe_margins(self)
	# les bulles des clients ; ceux que l'on ne voit pas sont en haut, dans les commandes
	for c: Dictionary in game.clients:
		if c.pas != Service.Pas.ATTEND and c.pas != Service.Pas.MANGE:
			continue
		var at := on_screen(game.head(c), 10.0)
		if at[1] != INF:
			continue
		var o: Vector2 = at[0] - Vector2(0, 44)
		if c.pas == Service.Pas.MANGE:
			_face.draw_texture_rect(Style.icon("coeur"), Rect2(o - Vector2(22, 10 + 6.0 * sin(_t * 5.0)), Vector2(44, 44)), false, Color("#ff7f97"))
			continue
		var left := clampf(1.0 - float(c.t) / float(c.max), 0.0, 1.0)
		_bubble(o, 42.0 + (3.0 * absf(sin(_t * 9.0)) if left < 0.25 else 0.0), Db.icon(c.plat), left, mood(left), true, Color("#fff2b8") if c.plat in game.tray else Color(1, 1, 1, 0.97))
	if game is ServiceMaison:
		_draw_kitchen(game as ServiceMaison)
	_draw_goal()
	for p: Array in _pops:
		var at := on_screen(p[1], 60.0)
		_text(Style.F_TITRE, p[0], at[0] - Vector2(0, 54.0 + p[2] * 54.0), 34, Color(p[3], 1.0 - clampf((p[2] - 0.7) / 0.4, 0.0, 1.0)))
	_draw_top(m)
	if _big_t > 0.0:
		_text(Style.F_TITRE, _big, Vector2(size.x * 0.5, size.y * 0.42), 84, Color(1, 1, 1, clampf(_big_t * 4.0, 0.0, 1.0)))


func _draw_kitchen(g: ServiceMaison) -> void:
	## Ce qui est sur le feu, et la recette de ce que l'on prépare.
	for f: Dictionary in g.fires:
		if f.etat == "":
			continue
		var at := on_screen(Interieur.ORIGIN + f.pot + Vector3(0, 0.62, 0), 46.0)
		var o: Vector2 = at[0]
		match f.etat:
			"cuit":
				_bubble(o, 30.0, Db.icon(f.d), float(f.t) / ServiceMaison.CUIT, Style.PECHE, at[1] == INF)
			"pret":
				var left := clampf(1.0 - float(f.t) / ServiceMaison.BRULE, 0.0, 1.0)
				_bubble(o, 36.0 + 3.0 * absf(sin(_t * (5.0 if left > 0.4 else 11.0))), Db.icon(f.d), left, Style.MENTHE if left > 0.55 else (Style.SOLEIL if left > 0.3 else Style.CORAIL), at[1] == INF, Color("#e8fff2") if left > 0.3 else Color("#ffe3dc"))
			"brule":
				_face.draw_circle(o, 32.0, Color("#4a4658"), true, -1, true)
				_face.draw_texture_rect(Style.icon("braise"), Rect2(o - Vector2(20, 20), Vector2(40, 40)), false, Color("#ffb0a0"))
	if g.prep.is_empty() and g.raw == "":
		return
	# la recette, en bas au milieu : chaque geste, et celui où l'on en est
	var d: String = g.raw if g.raw != "" else g.prep.d
	var l := ServiceMaison.steps(d)
	var now: int = l.size() if g.raw != "" else int(g.prep.k)
	var hot := ServiceMaison.fire(d) != ""
	var n := l.size() + int(hot)
	var z := 30.0
	var gap := minf(78.0, (size.x - 860.0) / maxf(n + 1, 1))
	var w := gap * n + 92.0
	var m := Style.safe_margins(self)
	var x := size.x * 0.5 - w * 0.5
	var y := size.y - m.w - 62.0
	_face.draw_style_box(Style.box(Color(Style.CREME, 0.95), 40, 0, 7), Rect2(x - 20, y - 44, w + 40, 88))
	_face.draw_texture_rect(Db.icon(d), Rect2(x - 4, y - 37, 74, 74), false)
	x += 84.0 + gap * 0.5
	for k in n:
		var o := Vector2(x + gap * k, y)
		var done: bool = k < now
		var here: bool = k == now
		var s: Array = l[k] if k < l.size() else ["feu", "", 1]
		if here:
			_face.draw_circle(o, z + 6.0 + 2.5 * sin(_t * 6.0), Color(Style.SOLEIL, 0.9), true, -1, true)
			if s[0] != "feu" and float(g.prep.n) > 0.0:
				_face.draw_arc(o, z + 4.0, -PI * 0.5, -PI * 0.5 + TAU * float(g.prep.n), 32, Style.CORAIL, 6.0, true)
		_face.draw_circle(o, z, Color(1, 1, 1, 1.0 if here or done else 0.75), true, -1, true)
		var col := Color(1, 1, 1, 1.0 if here else 0.55)
		match String(s[0]):
			"couper", "verser":
				_face.draw_texture_rect(Db.icon(s[1]), Rect2(o - Vector2(23, 23), Vector2(46, 46)), false, col)
			"melanger":
				_face.draw_texture_rect(Style.icon("melanger"), Rect2(o - Vector2(20, 20), Vector2(40, 40)), false, Color(Style.NUIT, col.a))
			"feu":
				_face.draw_texture_rect(Style.icon("braise"), Rect2(o - Vector2(20, 20), Vector2(40, 40)), false, Color(Style.CORAIL, col.a))
		if s[0] == "couper" and not done:
			_face.draw_circle(o + Vector2(20, 18), 13.0, Style.CORAIL, true, -1, true)
			_face.draw_texture_rect(Style.icon("couteau"), Rect2(o + Vector2(11, 9), Vector2(18, 18)), false)
		if done:
			_face.draw_circle(o + Vector2(20, 18), 13.0, Style.MENTHE, true, -1, true)
			_face.draw_texture_rect(Style.icon("valider"), Rect2(o + Vector2(11, 9), Vector2(18, 18)), false)


func _draw_goal() -> void:
	## La flèche : où aller maintenant.
	if not game.running:
		return
	var g := game.goal()
	if g.is_empty():
		return
	var at := on_screen(g.la, 92.0)
	var hop := absf(sin(_t * 4.2)) * 12.0
	var o: Vector2 = at[0]
	var a := PI * 0.5
	if at[1] != INF:
		a = at[1]
		o -= Vector2.from_angle(a) * hop
	else:
		o -= Vector2(0, 62.0 + hop)
	_face.draw_circle(o, 31.0, Color(0.16, 0.13, 0.32, 0.22), true, -1, true)
	_face.draw_circle(o, 28.0, Style.CORAIL, true, -1, true)
	var tip := o + Vector2.from_angle(a) * 48.0
	var side := Vector2.from_angle(a + PI * 0.5) * 17.0
	_face.draw_colored_polygon(PackedVector2Array([tip, o + Vector2.from_angle(a) * 24.0 + side, o + Vector2.from_angle(a) * 24.0 - side]), Style.CORAIL)
	_face.draw_texture_rect(Style.icon(g.ic), Rect2(o - Vector2(18, 18), Vector2(36, 36)), false)


func _draw_top(m: Vector4) -> void:
	# le temps
	var o2 := Vector2(m.x + 152.0, m.y + 48.0)
	var s := ceili(maxf(0.0, game.duration() - game.t))
	var hurry := s < 15
	_face.draw_circle(o2, 44, Color(Style.CREME, 0.95), true, -1, true)
	_face.draw_arc(o2, 37, 0, TAU, 64, Color(Style.NUIT, 0.12), 7.0, true)
	_face.draw_arc(o2, 37, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - game.t / game.duration(), 0.0, 1.0), 64, Style.CORAIL if hurry else Style.LAVANDE, 7.0, true)
	var tt := str(s)
	var w := Style.F_TITRE.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_face.draw_string(Style.F_TITRE, o2 + Vector2(-w * 0.5, 11), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.CORAIL if hurry else Style.NUIT)
	# les commandes : la plus ancienne d'abord, et où elle en est
	for o: Array in orders():
		var c: Dictionary = o[0]
		var r: Rect2 = o[1]
		var left := clampf(1.0 - float(c.t) / float(c.max), 0.0, 1.0)
		var st := game.state_of(c)
		_face.draw_style_box(Style.box(Color("#fff2b8") if st == "plateau" else Color(Style.CREME, 0.96), 22, 0, 5), r)
		if game is ServiceMaison and (game as ServiceMaison).wish == c.plat and st == "":
			_face.draw_style_box(Style.box(Color(0, 0, 0, 0), 22, 0, 0, 5, Style.LAVANDE), r)
		_face.draw_texture_rect(Db.icon(c.plat), Rect2(r.position + Vector2(13, 5), Vector2(48, 48)), false)
		_face.draw_rect(Rect2(r.position + Vector2(10, 58), Vector2(CARTE - 20, 8)), Color(Style.NUIT, 0.12))
		_face.draw_rect(Rect2(r.position + Vector2(10, 58), Vector2((CARTE - 20) * left, 8)), mood(left))
		if st != "":
			var q := r.position + Vector2(CARTE - 10, 10)
			_face.draw_circle(q, 15.0, {"fait": Style.LAVANDE, "feu": Style.PECHE, "pret": Style.MENTHE, "plateau": Style.SOLEIL}[st], true, -1, true)
			_face.draw_texture_rect(Style.icon({"fait": "couteau", "feu": "braise", "pret": "valider", "plateau": "cloche"}[st]), Rect2(q - Vector2(10, 10), Vector2(20, 20)), false)
	# clients et pourboires
	var x := size.x - m.z - 214.0
	_face.draw_style_box(Style.box(Color(Style.CREME, 0.95), 34, 0, 6), Rect2(x, m.y + 8.0, 206, 70))
	_face.draw_texture_rect(Style.icon("songe"), Rect2(x + 14, m.y + 24, 38, 38), false, Besoins.OR)
	_face.draw_string(Style.F_TITRE, Vector2(x + 58, m.y + 54), str(roundi(_purse)), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Style.NUIT)
	var d := "%d/%d" % [game.done, game.total()]
	_face.draw_string(Style.F_TITRE, Vector2(x + 192 - Style.F_TITRE.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x, m.y + 53), d, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.CORAIL)
