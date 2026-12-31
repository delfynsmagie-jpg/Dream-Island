class_name VolUI
extends Control
## Aux commandes : le manche, les gros boutons, le temps, le compte, et une flèche vers ce que l'on cherche.

signal quit

var vol: Vol
var game: MissionVol
var pad: Manette

var _big := ""
var _big_t := 0.0
var _big_col := Color.WHITE
var _note := ""
var _note_t := 0.0
var _close: Bouton
var _home: Bouton
var _face: Control
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	pad = Manette.new()
	pad.tip = "Glisse pour piloter"
	add_child(pad)
	if vol.kind == "avion":
		pad.add_key("elan", "eclat", Style.CORAIL, 76, Vector2(112, 118), "Élan")
	else:
		pad.add_key("haut", "monter", Style.CIEL, 60, Vector2(100, 252), "Monter")
		pad.add_key("bas", "descendre", Style.LAVANDE, 60, Vector2(100, 104), "Descendre")
		pad.add_key("poser", "valider", Style.MENTHE, 66, Vector2(250, 150), "Se poser")
	pad.hit.connect(_on_hit)
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_home = Bouton.pill("Rentrer", Style.PECHE, "maison", 26)
	_home.name = "Rentrer"
	_home.pressed.connect(func() -> void: quit.emit())
	add_child(_home)
	_close = Bouton.cross(func() -> void: quit.emit())
	_close.visible = false
	add_child(_close)


func bind(g: MissionVol) -> void:
	game = g
	_home.visible = false
	_close.visible = true
	if g.kind == "colis":
		pad.add_key("lacher", "cadeau", Style.MENTHE, 84, Vector2(118, 124), "Lâcher")
		pad.keys.elan.at = Vector2(272, 92)
		pad.keys.elan.r = 54.0


func big(text: String, col := Color.WHITE, seconds := 1.0) -> void:
	_big = text
	_big_col = col
	_big_t = seconds


func say(text: String, seconds := 5.0) -> void:
	_note = text
	_note_t = seconds


func _on_hit(id: String) -> void:
	match id:
		"elan":
			vol.boost()
		"lacher":
			if game and not game.drop() and game.running:
				Son.play("refus", -8.0)
				big("Plus de colis !", Color("#ffb0a0"), 0.8)
		"poser":
			vol.land()


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	_note_t -= delta
	if vol == null:
		return
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	_home.position = Vector2(m.x + 8.0, m.y + 8.0)
	var on := vol.step == "vol" and not vol._asked
	pad.frozen = not on
	_home.modulate.a = 1.0 if on else 0.0
	_home.enabled = on
	if pad.keys.has("elan"):
		var b: Dictionary = pad.keys.elan
		b.gauge = vol.gauge if vol.rush <= 0.0 else vol.rush / Vol.ELAN
		b.on = vol.gauge >= 1.0
		b.cap = "Élan !" if vol.gauge >= 1.0 else "Élan"
	if pad.keys.has("poser"):
		pad.keys.poser.on = not vol._spot.is_empty()
		pad.keys.poser.cap = "Se poser" if not vol._spot.is_empty() else "Trop étroit"
	if pad.keys.has("lacher") and game:
		pad.keys.lacher.on = game.left > 0
		pad.keys.lacher.cap = "Lâcher : %d" % game.left
	_face.queue_redraw()


func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := false) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.16, 0.13, 0.32, 0.80))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw_face() -> void:
	if vol == null or vol.step == "":
		return
	var m := Style.safe_margins(self)
	var c := size.x * 0.5
	if game:
		var left := maxf(0.0, game.time - game.t) if game.kind != "anneaux" else game.t
		_face.draw_style_box(Style.box(Color(Style.CREME, 0.94), 26, 0, 6), Rect2(c - 190, m.y + 6, 380, 60))
		_face.draw_texture_rect(Style.icon(Vol.ICONES[game.kind]), Rect2(c - 172, m.y + 17, 38, 38), false, Style.LAVANDE)
		_face.draw_string(Style.F_TITRE, Vector2(c - 126, m.y + 46), Langue.t(game.score_text()), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.NUIT)
		var hot := game.kind != "anneaux" and left < 10.0 or game.kind == "anneaux" and left > game.time
		_face.draw_texture_rect(Style.icon("chrono"), Rect2(c + 24, m.y + 19, 34, 34), false, Style.CORAIL if hot else Style.NUIT_DOUX)
		_face.draw_string(Style.F_TITRE, Vector2(c + 66, m.y + 46), Langue.t(RollerUI.clock(left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.CORAIL if hot else Style.NUIT)
		if game.kind == "anneaux" and game.running:
			_text(Style.F_FORT, "À battre : %s" % RollerUI.clock(game.time), Vector2(c, m.y + 96), 23, Color("#ffe9a8"), true)
		elif game.kind == "ballons" and game.running:
			_text(Style.F_FORT, "Trois étoiles : %d points" % game.total, Vector2(c, m.y + 96), 23, Color("#ffe9a8"), true)
		if game.running and game.target != Vector3.INF:
			_arrow(game.target)
	if _note_t > 0.0 and _note != "":
		var a := clampf(_note_t * 2.0, 0.0, 1.0)
		var w := minf(Style.F_FORT.get_string_size(Langue.t(_note), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 44.0, size.x - 80.0)
		var lines := 2 if w >= size.x - 81.0 else 1
		_face.draw_style_box(Style.box(Color(Style.NUIT, 0.72 * a), 22, 0, 0), Rect2(c - w * 0.5, m.y + (108 if game else 84), w, 26 + 32 * lines))
		_face.draw_multiline_string(Style.F_FORT, Vector2(c - w * 0.5 + 22, m.y + (108 if game else 84) + 37), Langue.t(_note), HORIZONTAL_ALIGNMENT_CENTER, w - 44, 25, lines, Color(1, 1, 1, a))
	if _big_t > 0.0 and _big != "":
		var a := clampf(_big_t * 4.0, 0.0, 1.0)
		_text(Style.F_TITRE, _big, Vector2(c, size.y * 0.36), int(86 * (1.0 + 0.22 * clampf(_big_t - 0.6, 0.0, 1.0))), Color(_big_col, a), true)


func _arrow(p: Vector3) -> void:
	## Une flèche au bord de l'écran quand ce que l'on cherche est hors de vue ; un petit repère au-dessus, sinon.
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var behind := cam.is_position_behind(p)
	var q := cam.unproject_position(p) * get_viewport_rect().size / Vector2(get_viewport().get_visible_rect().size)
	var r := Rect2(Vector2.ZERO, size).grow_individual(-150, -150, -150, -190)
	if not behind and r.has_point(q):
		var y := q.y - 46.0 - 6.0 * sin(_t * 6.0)
		_face.draw_colored_polygon(PackedVector2Array([Vector2(q.x - 17, y - 20), Vector2(q.x + 17, y - 20), Vector2(q.x, y)]), Color("#ffd45e"))
		return
	var o := r.get_center()
	var d := (q - o).normalized() * (-1.0 if behind else 1.0)
	if behind:
		d = Vector2(signf(d.x) if absf(d.x) > 0.02 else 1.0, 0.25).normalized()
	var k := minf(r.size.x * 0.5 / maxf(absf(d.x), 0.001), r.size.y * 0.5 / maxf(absf(d.y), 0.001))
	var at := o + d * k
	var s := 1.0 + 0.10 * sin(_t * 7.0)
	var n := Vector2(-d.y, d.x)
	_face.draw_circle(at, 40.0 * s, Color(Style.NUIT, 0.60), true, -1, true)
	_face.draw_colored_polygon(PackedVector2Array([at + d * 26 * s, at - d * 14 * s + n * 20 * s, at - d * 5 * s, at - d * 14 * s - n * 20 * s]), Color("#ffd45e"))
