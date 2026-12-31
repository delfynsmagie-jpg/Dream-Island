class_name NueeUI
extends Control
## L'écran de la grande cage : temps, cœurs, points, vagues ; manche, lance-étoiles, étoile géante et saut.

signal quit

const COEUR := 74.0                  ## largeur d'un cœur de vie, sur un écran de 720 de haut
const HEART := Color("#ff4d74")

var game: Nuee
var pad: Manette

var _face: Control
var _close: Bouton
var _t := 0.0
var _big := ""
var _big_t := 0.0
var _big_col := Color.WHITE
var _pops: Array = []                ## [texte, endroit du monde, temps]
var _shown := 0.0
var _beat := 0.0
var _won := false                    ## le dernier changement est un cœur gagné
var _had := Nuee.COEURS
var _over := 0.0                     ## les cœurs au-dessus de la tête, encore un instant


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	pad = Manette.new()
	pad.tip = "Glisse pour bouger"
	add_child(pad)
	pad.add_key("tir", "etoile", Style.SOLEIL.darkened(0.04), 80, Vector2(118, 124), "Garde appuyé")
	pad.add_key("nova", "eclat", Style.LAVANDE, 56, Vector2(280, 86), "Étoile géante")
	pad.add_key("saut", "saut", Style.CIEL, 50, Vector2(100, 272), "Saut")
	pad.hit.connect(_on_hit)
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	_close = Bouton.cross(func() -> void: quit.emit())
	add_child(_close)


func bind(g: Nuee) -> void:
	game = g
	g.scored.connect(func(n: int, at: Vector3) -> void:
		_pops.append(["+%d" % n, at, 0.0])
		if _pops.size() > 14:
			_pops.pop_front())
	g.wave.connect(func(_k: int, text: String) -> void: big(text, Color("#ffe08a"), 1.7))
	g.hurt.connect(func(n: int) -> void:
		_beat = 1.0
		_over = 1.5
		_won = n > _had
		_had = n)


func big(text: String, col := Color.WHITE, seconds := 1.0) -> void:
	_big = text
	_big_col = col
	_big_t = seconds


func _on_hit(id: String) -> void:
	if game == null:
		return
	if id == "nova":
		if not game.nova() and game.running:
			Son.play("refus", -14.0)
	elif id == "saut" and game.down <= 0.0:
		game.main.player.jump()


func _process(delta: float) -> void:
	_t += delta
	_big_t -= delta
	_beat = move_toward(_beat, 0.0, delta * 2.2)
	_over = maxf(0.0, _over - delta)
	var m := Style.safe_margins(self)
	_close.position = Vector2(m.x + 8.0, m.y + 4.0)
	if game == null:
		return
	game.firing = pad.held("tir") or Input.is_key_pressed(KEY_SPACE)
	pad.keys.nova.gauge = game.charge
	pad.keys.nova.on = game.charge >= 1.0
	pad.keys.saut.on = game.down <= 0.0
	if pad.held("tir"):
		pad.keys.tir.cap = ""
	_shown = lerpf(_shown, game.points, 1.0 - exp(-delta * 9.0))
	for k in range(_pops.size() - 1, -1, -1):
		_pops[k][2] += delta
		if _pops[k][2] > 0.8:
			_pops.remove_at(k)
	_face.queue_redraw()


func _text(f: Font, t: String, at: Vector2, s: int, col: Color, center := false) -> void:
	var w := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x if center else 0.0
	if w > size.x - 120.0:
		s = int(s * (size.x - 120.0) / w)      # trop long pour l'écran : il s'écrit plus petit, il n'est jamais coupé
		w = size.x - 120.0
	_face.draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(7, s / 5), Color(0.10, 0.07, 0.26, 0.85 * col.a))
	_face.draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _hearts(at: Vector2, step: float, alpha: float) -> void:
	## Une rangée de cœurs : pleins, bordés de blanc ; vides, en creux.
	for i in Nuee.COEURS:
		var full := i < game.hearts
		var z := step * 0.94
		if i == game.hearts or i == game.hearts - 1 and _won:
			z *= 1.0 + 0.45 * _beat
		if game.hearts == 1 and i == 0:
			z *= 1.0 + 0.13 * absf(sin(_t * 5.0))
		var o := at + Vector2(i * step, 0.0)
		if full:
			_heart(o, z * 1.16, Color(1, 1, 1, alpha))
			_heart(o, z * 0.92, Color(HEART, alpha))
		else:
			_heart(o, z * 1.02, Color(1, 1, 1, 0.42 * alpha))
			_heart(o, z * 0.80, Color(0.13, 0.09, 0.30, 0.95 * alpha))


func _heart(o: Vector2, z: float, col: Color) -> void:
	_face.draw_texture_rect(Style.icon("coeur"), Rect2(o - Vector2(z, z) * 0.5, Vector2(z, z)), false, col)


func _draw_face() -> void:
	if game == null:
		return
	var m := Style.safe_margins(self)
	var c := size.x * 0.5
	# le temps : un anneau qui se vide
	var o := Vector2(c, m.y + 54.0)
	var k := game.left() / Nuee.DUREE
	var hurry := game.running and game.left() < 15.0
	_face.draw_circle(o, 50, Color(Style.CREME, 0.95), true, -1, true)
	_face.draw_arc(o, 43, 0, TAU, 64, Color(Style.NUIT, 0.12), 8.0, true)
	_face.draw_arc(o, 43, -PI * 0.5, -PI * 0.5 + TAU * k, 64, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var s := ceili(game.left())
	var t := "%d:%02d" % [s / 60, s % 60]
	var w := Style.F_TITRE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_face.draw_string(Style.F_TITRE, o + Vector2(-w * 0.5, 11), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.CORAIL if hurry else Style.NUIT)
	# les cœurs : gros, sur un fond sombre, et encore plus voyants quand il n'en reste qu'un
	_face.draw_style_box(Style.box(Color(0.10, 0.07, 0.26, 0.66), 46, 0, 0), Rect2(m.x + 92.0, m.y - 4.0, Nuee.COEURS * COEUR + 28.0, 94.0))
	_hearts(Vector2(m.x + 106.0 + COEUR * 0.5, m.y + 43.0), COEUR, 1.0)
	# touché, ou soigné : on les voit aussi un instant au-dessus de sa tête, sans quitter le combat des yeux
	var cam := get_viewport().get_camera_3d()
	if _over > 0.0 and cam and game.down <= 0.0:
		var head := game.main.player.global_position + Vector3(0, 1.75, 0)
		if not cam.is_position_behind(head):
			_hearts(cam.unproject_position(head) - Vector2((Nuee.COEURS - 1) * 23.0, 0.0), 46.0, clampf(_over * 3.0, 0.0, 1.0))
	# les points
	var r := size.x - m.z - 26.0
	var pts := str(roundi(_shown))
	var pw := Style.F_TITRE.get_string_size(Langue.t(pts), HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	_text(Style.F_TITRE, pts, Vector2(r - pw, m.y + 56.0), 54, Color("#ffe08a"))
	var kl := "%d ombre%s" % [game.kills, "s" if game.kills > 1 else ""]
	_text(Style.F_FORT, kl, Vector2(r - Style.F_FORT.get_string_size(Langue.t(kl), HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x, m.y + 88.0), 23, Color(1, 1, 1, 0.92))
	if game.combo >= 3:
		var ct := "Série de %d : x%.1f" % [game.combo, game.mult()]
		_text(Style.F_TITRE, ct, Vector2(r - Style.F_TITRE.get_string_size(Langue.t(ct), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x, m.y + 122.0), 27, Color("#a8ffd0"))
	# le Roi a sa barre
	for f in game.foes:
		if f.kind == "roi" and not f.dead:
			var bar := Rect2(c - 210, m.y + 120, 420, 20)
			_face.draw_style_box(Style.box(Color(0.10, 0.07, 0.26, 0.75), 10, 0, 0), bar.grow(4))
			_face.draw_style_box(Style.box(Color("#ff7f97"), 9, 0, 0), Rect2(bar.position, Vector2(maxf(18.0, bar.size.x * float(f.pv) / float(f.max)), bar.size.y)))
			_text(Style.F_FORT, "Le Roi des Ombres", Vector2(c, m.y + 162), 23, Color.WHITE, true)
	var eye := get_viewport().get_camera_3d()
	for p: Array in _pops:
		if eye and not eye.is_position_behind(p[1]):
			var a := 1.0 - clampf((p[2] - 0.45) / 0.35, 0.0, 1.0)
			_text(Style.F_TITRE, p[0], eye.unproject_position(p[1]) - Vector2(0, 26.0 + p[2] * 54.0), 34, Color(1.0, 0.90, 0.55, a), true)
	if game.down > 0.0:
		_text(Style.F_TITRE, "Un petit étourdissement…", Vector2(c, size.y * 0.36), 46, Color("#ffd0dc"), true)
	elif _big_t > 0.0 and _big != "":
		_text(Style.F_TITRE, _big, Vector2(c, size.y * 0.36), int(66 * (1.0 + 0.15 * clampf(_big_t - 1.4, 0.0, 1.0))), Color(_big_col, clampf(_big_t * 3.0, 0.0, 1.0)), true)
