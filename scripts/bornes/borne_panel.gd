class_name BornePanel
extends Panneau
## L'écran d'une borne d'arcade : un vieux tube, de gros points de couleur, trois vies, un record à battre. Chaque jeu ne dit que ses règles.

const VIES := 3
const JEUX := {
	"casse": ["Casse-nuages", "Une raquette, une balle, et un ciel à dégager.", "nuage"],
	"train": ["Le petit train", "Embarque tout le monde, et rentre en gare sans te mordre la queue.", "train"],
	"mouton": ["Saute-mouton", "Une barrière, puis une autre. Compter les moutons n'a jamais été aussi sportif.", "mouton"],
}
const FOND := Color("#1b1840")
const ENCRE := Color("#0e0c26")

var game := ""                       ## casse, train ou mouton : la clé du record
var step := "pret"                   ## pret, jeu, pause (une vie perdue) ou fin
var lives := VIES
var score := 0
var t := 0.0
var u := 1.0                         ## combien de points d'écran vaut une case du jeu
var size_ := Vector2(32, 16)         ## l'écran du jeu, en cases

var duel: Duel                       ## à plusieurs : on se dit les scores
var _others: Array = []              ## et ce que cela donne, à la fin

var _zone: Control
var _again: Bouton
var _wait := 0.0
var _shake := 0.0
var _pops: Array = []                ## [endroit, texte, âge, couleur]
var _bits: Array = []                ## éclats : [endroit, vitesse, âge, couleur]
var _new := false
var _gain := []

static var _sprites := {}


static func create(id: String) -> BornePanel:
	match id:
		"train":
			return TrainPanel.new()
		"mouton":
			return MoutonPanel.new()
	return CassePanel.new()


func _init(id: String) -> void:
	game = id
	super(String(JEUX[id][0]), Vector2(1200, 690))


func best() -> int:
	return int(Jeu.state.records.get("borne_" + game, 0))


func _build() -> void:
	_zone = Control.new()
	_zone.name = "Ecran"
	_zone.clip_contents = true
	_zone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_zone.draw.connect(_paint)
	_zone.gui_input.connect(_touch)
	body.add_child(_zone)
	_again = Bouton.pill("Encore une fois", Style.MENTHE, "refaire", 28)
	_again.name = "Encore"
	_again.visible = false
	_again.pressed.connect(restart)
	body.add_child(_again)
	Son.play("borne_jeu", -8.0)
	begin()


func _layout() -> void:
	super()
	if _zone == null:
		return
	# un écran plus large que haut, au milieu : les bords restent noirs
	u = floorf(minf(body.size.x / size_.x, body.size.y / size_.y) * 4.0) / 4.0
	_zone.size = size_ * u
	_zone.position = (body.size - _zone.size) * 0.5
	_again.reset_size()
	_again.position = Vector2((body.size.x - _again.size.x) * 0.5, _zone.position.y + _zone.size.y - _again.size.y - 22.0)


func restart() -> void:
	lives = VIES
	score = 0
	step = "pret"
	_again.visible = false
	_pops.clear()
	_bits.clear()
	_new = false
	_gain = []
	_others = []
	if duel != null and not duel.racing():
		if duel.replay():                    # « Encore », à plusieurs : la page se ferme, et l'on se retrouve
			close()
			return
		duel = null
	begin()


func _process(delta: float) -> void:
	super(delta)
	if _zone == null:
		return
	delta = minf(delta, 0.05)
	t += delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	for l: Array in [_pops, _bits]:
		for i in range(l.size() - 1, -1, -1):
			l[i][2] += delta
			if l[i][2] > 0.8:
				l.remove_at(i)
	for b: Array in _bits:
		b[0] += b[1] * delta
		b[1].y += 14.0 * delta
	if step == "pause":
		_wait -= delta
		if _wait <= 0.0:
			step = "jeu"
			respawn()
	elif step == "jeu":
		# des petits pas : sur un téléphone lent, la balle ne traverse rien
		var n := maxi(1, ceili(delta / 0.018))
		for k in n:
			if step == "jeu":
				play(delta / n)
	if duel != null and duel.racing() and step != "fin":
		duel.points(score)
	_zone.queue_redraw()


func add(n: int, at := Vector2.INF, col := Color("#ffe27a")) -> void:
	score += n
	if at != Vector2.INF:
		_pops.append([at, "+%d" % n, 0.0, col])


func burst(at: Vector2, col: Color, n := 8) -> void:
	for k in n:
		_bits.append([at, Vector2.from_angle(randf() * TAU) * randf_range(2.0, 6.0) + Vector2(0, -3), randf() * 0.3, col])


func lose() -> void:
	## Une vie de moins. À la dernière, on compte.
	lives -= 1
	_shake = 1.0
	Son.play("borne_rate", -5.0)
	Settings.vibrate(60)
	if lives > 0:
		step = "pause"
		_wait = 0.9
		return
	step = "fin"
	Jeu.stat("bornes")
	Jeu.stat("borne_" + game)
	_new = score > best()
	if _new:
		Jeu.state.records["borne_" + game] = score
		Son.play("bravo", -4.0)
	_gain = Loisirs.pay(clampi(prize(), 0, 220))
	if duel != null and duel.racing():
		_others = await duel.settle(score)
		if not is_inside_tree():
			return
	_again.visible = true
	_layout()


func prize() -> int:
	@warning_ignore("integer_division")
	return 10 + score / 12


func _start() -> void:
	if step == "pret":
		step = "jeu"
		Son.play("borne_ok", -6.0)


func _touch(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		if step == "pret":
			_start()
			_zone.accept_event()
			return
	if step in ["jeu", "pause"]:
		touch(e)
	_zone.accept_event()


# --- ce que chaque jeu raconte ----------------------------------------------------------------------------------------------------

func begin() -> void:
	pass


func respawn() -> void:
	pass


func play(_delta: float) -> void:
	pass


func touch(_e: InputEvent) -> void:
	pass


func paint() -> void:
	pass


func help() -> String:
	return ""


# --- dessin -----------------------------------------------------------------------------------------------------------------------

static func sprite(id: String, rows: Array, pal: Dictionary) -> ImageTexture:
	## Un dessin en gros points : une lettre par couleur.
	if not _sprites.has(id):
		var im := Image.create(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in String(rows[y]).length():
				if pal.has(rows[y][x]):
					im.set_pixel(x, y, Color(pal[rows[y][x]]))
		_sprites[id] = ImageTexture.create_from_image(im)
	return _sprites[id]


func box(at: Vector2, s: Vector2, c: Color) -> void:
	_zone.draw_rect(Rect2(((at - s * 0.5) * u).round(), (s * u).round()), c)


func pic(tex: Texture2D, at: Vector2, h: float, flip := false, turn := 0.0) -> void:
	## Une image de hauteur « h » cases, centrée.
	var s := Vector2(h * tex.get_width() / tex.get_height(), h) * u
	_zone.draw_set_transform(at * u, turn, Vector2(-1.0 if flip else 1.0, 1.0))
	_zone.draw_texture_rect(tex, Rect2(-s * 0.5, s), false)
	_zone.draw_set_transform(_off())


func word(text_: String, at: Vector2, px: int, col := Color.WHITE, center := true) -> void:
	var f := Style.F_TITRE
	var w := f.get_string_size(text_, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_zone.draw_string(f, at * u + Vector2(-w * 0.5 if center else 0.0, px * 0.35), text_, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _off() -> Vector2:
	return Vector2(sin(t * 61.0), cos(t * 47.0)) * _shake * 5.0


func _paint() -> void:
	var s := _zone.size
	_zone.draw_rect(Rect2(Vector2.ZERO, s), FOND)
	_zone.draw_set_transform(_off())
	paint()
	for b: Array in _bits:
		box(b[0], Vector2.ONE * 0.30 * (1.0 - b[2]), b[3])
	for p: Array in _pops:
		word(p[1], p[0] - Vector2(0, p[2] * 1.6), 24, Color(p[3], 1.0 - p[2]))
	_zone.draw_set_transform(Vector2.ZERO)
	# le bandeau du haut : les points, le record, les vies
	_zone.draw_rect(Rect2(0, 0, s.x, 40), Color(ENCRE, 0.72))
	word(str(score), Vector2(0.6, 20.0 / u), 28, Color("#ffe27a"), false)
	word(Langue.t("Record %d") % maxi(best(), score), Vector2(size_.x * 0.5, 20.0 / u), 22, Color("#9fb4ff"))
	for k in VIES:
		_zone.draw_texture_rect(Style.icon("coeur"), Rect2(Vector2(s.x - 40.0 - 34.0 * k, 5), Vector2(30, 30)), false, Color("#ff7f97") if k < lives else Color(1, 1, 1, 0.18))
	if step == "pret":
		_card(Langue.t(String(JEUX[game][0])), Langue.t(help()), Langue.t("Touche l'écran"))
	elif step == "fin":
		_card(Langue.t("Nouveau record !") if _new else Langue.t("Partie terminée"), Langue.t("%d points") % score, "   ".join(_gain.map(func(g: Array) -> String: return Langue.t(g[1]))))
		for k in mini(_others.size(), 3):    # à plusieurs : qui a gagné, et les points de chacun
			word(Langue.t(_others[k][1]), Vector2(size_.x * 0.5, s.y * (0.685 + 0.062 * k) / u), 22, Color("#ffe27a") if k == 0 else Color.WHITE)
	# les lignes du tube
	for y in range(0, int(s.y), 4):
		_zone.draw_rect(Rect2(0, y, s.x, 1), Color(0, 0, 0, 0.13))
	_zone.draw_rect(Rect2(Vector2.ZERO, s), Color("#6f8fe6"), false, 4.0)


func _card(a: String, b: String, c: String) -> void:
	var s := _zone.size
	_zone.draw_rect(Rect2(Vector2.ZERO, s), Color(ENCRE, 0.62))
	var m := Vector2(size_.x * 0.5, 0)
	word(a, m + Vector2(0, s.y * 0.34 / u), 54, Color("#ffe27a"))
	var f := Style.F_TITRE
	var px := 26
	while f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > s.x - 60.0 and px > 15:
		px -= 1
	word(b, m + Vector2(0, s.y * 0.48 / u), px)
	if c != "" and (step == "fin" or fmod(t, 1.0) < 0.66):
		word(c, m + Vector2(0, s.y * 0.60 / u), 26, Color("#8fe0c0"))
