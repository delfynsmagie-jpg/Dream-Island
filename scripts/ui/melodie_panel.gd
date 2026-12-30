class_name MelodiePanel
extends Panneau
## La mélodie d'Octave : quatre cloches jouent un air qui s'allonge à chaque tour. On écoute, on retient, on rejoue.
## Chaque cloche a sa couleur, son dessin et sa note : on peut jouer à l'oreille comme à l'œil.

const NOTES := [1.0, 1.2599, 1.4983, 2.0]
const COLS := [Color("#ff7f8e"), Color("#ffc94d"), Color("#5fd3a2"), Color("#7f9bff")]
const SIGNES := ["coeur", "soleil", "feuille", "lune"]

enum Etape { ECOUTE, JOUE, BRAVO, FIN }

var song: Array = []
var score := 0                       ## notes de la plus longue mélodie rejouée
var step := Etape.ECOUTE

var _zone: Control
var _again: Bouton
var _i := 0
var _wait := 0.9
var _lit := -1
var _glow := 0.0
var _joker := true                   ## une erreur pardonnée par partie
var _say := "Écoute bien…"
var _t := 0.0
var _gain := []


func _init() -> void:
	super("La mélodie d'Octave", Vector2(1100, 684))


func _build() -> void:
	_zone = Control.new()
	_zone.name = "Cloches"
	_zone.draw.connect(_paint)
	_zone.gui_input.connect(_tap)
	body.add_child(_zone)
	_again = Bouton.pill("Encore une fois", Style.MENTHE, "note", 28)
	_again.name = "Encore"
	_again.visible = false
	_again.pressed.connect(_restart)
	body.add_child(_again)
	_restart()


func _layout() -> void:
	super()
	if _zone:
		_zone.position = Vector2.ZERO
		_zone.size = body.size
		_again.size = _again.custom_minimum_size
		_again.position = Vector2((body.size.x - _again.size.x) * 0.5, body.size.y * 0.76)


func _restart() -> void:
	song = [randi() % 4, randi() % 4]
	score = 0
	_joker = true
	_gain = []
	_again.visible = false
	_longer()


func _longer() -> void:
	## Une note de plus, jamais trois fois la même de suite.
	var n := randi() % 4
	while song.size() >= 2 and song[-1] == n and song[-2] == n:
		n = randi() % 4
	song.append(n)
	_listen("Écoute bien…")


func _listen(t: String) -> void:
	step = Etape.ECOUTE
	_say = t
	_i = 0
	_wait = 0.9


func _ring(k: int) -> void:
	_lit = k
	_glow = 1.0
	Son.play("carillon", -3.0, NOTES[k])


func _rect(k: int) -> Rect2:
	var s := _zone.size
	var gap := 18.0
	var top := 66.0
	var w := (s.x - gap) * 0.5
	var h := (s.y - top - gap) * 0.5
	@warning_ignore("integer_division")
	return Rect2((k % 2) * (w + gap), top + (k / 2) * (h + gap), w, h)


func _tap(e: InputEvent) -> void:
	if step != Etape.JOUE or not (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and not DisplayServer.is_touchscreen_available()):
		return
	for k in 4:
		if _rect(k).has_point(e.position):
			play(k)
			return


func play(k: int) -> void:
	## Le joueur touche une cloche.
	if step != Etape.JOUE:
		return
	if k != song[_i]:
		_glow = 1.0
		_lit = song[_i]
		Son.play("refus", -5.0)
		if _joker:
			_joker = false
			_listen("Presque ! On la réécoute une fois.")
			_wait = 1.5
		else:
			_finish()
		return
	_ring(k)
	_i += 1
	if _i >= song.size():
		score = song.size()
		step = Etape.BRAVO
		_say = ["Bravo !", "Parfait !", "Quelle oreille !", "Octave applaudit !"][randi() % 4]
		_wait = 0.9


func _process(delta: float) -> void:
	super(delta)
	if _zone == null or not _want:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_glow = maxf(0.0, _glow - delta * 2.8)
	_wait -= delta
	if _wait <= 0.0:
		match step:
			Etape.ECOUTE:
				if _i < song.size():
					_ring(song[_i])
					_i += 1
					_wait = maxf(0.30, 0.62 - 0.018 * song.size())
				else:
					step = Etape.JOUE
					_say = "À toi !"
					_i = 0
			Etape.BRAVO:
				_longer()
	_zone.queue_redraw()


func _finish() -> void:
	step = Etape.FIN
	Jeu.stat("parties")
	var r: Dictionary = Jeu.state.records
	var best := int(r.get("melodie", 0))
	_gain = []
	if score > best:
		r["melodie"] = score
		_gain.append([Style.icon("coupe"), "Nouveau record !"])
	elif best > 0:
		_gain.append([Style.icon("coupe"), "Ton record : %d notes" % best])
	_gain.append_array(Loisirs.pay(clampi(score * 14, 20, 160)))
	Son.play("bravo", -3.0)
	_again.visible = true


func _paint() -> void:
	for k in 4:
		var r := _rect(k)
		var on := _glow if _lit == k else 0.0
		var b := StyleBoxFlat.new()
		b.bg_color = (COLS[k] as Color).darkened(0.16 * (1.0 - on)).lightened(0.42 * on)
		b.set_corner_radius_all(34)
		b.set_border_width_all(int(8.0 * on))
		b.border_color = Color(1, 1, 1, on)
		_zone.draw_style_box(b, r.grow(6.0 * on))
		var u := minf(r.size.x, r.size.y) * (0.46 + 0.06 * on)
		_zone.draw_texture_rect(Style.icon(SIGNES[k]), Rect2(r.get_center() - Vector2.ONE * u * 0.5, Vector2.ONE * u), false, Color(1, 1, 1, 0.70 + 0.30 * on))
	_zone.draw_string(Style.F_TITRE, Vector2(6, 44), Langue.t(_say), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Style.NUIT)
	var txt := "%d note%s" % [song.size(), "s" if song.size() > 1 else ""]
	var w := Style.F_TITRE.get_string_size(Langue.t(txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_zone.draw_string(Style.F_TITRE, Vector2(_zone.size.x - w - 8, 42), Langue.t(txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.NUIT_DOUX)
	if step == Etape.JOUE:
		for k in song.size():
			_zone.draw_circle(Vector2(_zone.size.x * 0.5 + (k - (song.size() - 1) * 0.5) * 20.0, 34), 6.0, Style.CORAIL if k < _i else Color(Style.NUIT_DOUX, 0.35))
	if step == Etape.FIN:
		_zone.draw_rect(Rect2(Vector2.ZERO, _zone.size), Color(0.13, 0.11, 0.26, 0.62))
		_center("%d notes retenues" % score if score > 0 else "On recommence ?", _zone.size.y * 0.30, 54)
		for k in _gain.size():
			_center(_gain[k][1], _zone.size.y * 0.30 + 58.0 + k * 40.0, 28)


func _center(t: String, y: float, fs: int) -> void:
	var w := Style.F_TITRE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_zone.draw_string(Style.F_TITRE, Vector2((_zone.size.x - w) * 0.5, y), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
