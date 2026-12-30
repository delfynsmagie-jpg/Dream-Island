class_name PluiePanel
extends Panneau
## Pluie d'étoiles : on glisse le panier sous les étoiles et on évite les nuages gris. Quarante-cinq secondes.

const LONG := 45.0

var score := 0
var left := LONG
var over := false

var _zone: Control
var _again: Bouton
var _at := 0.5                        ## panier, de 0 à 1
var _goal := 0.5                      ## où va le doigt
var _falls: Array = []               ## [{p, v, k, r, a}]
var _spawn := 0.4
var _stun := 0.0
var _pops: Array = []                ## petits points qui s'envolent : [position, texte, âge]
var _t := 0.0
var _gain := []


func _init() -> void:
	super("Pluie d'étoiles", Vector2(1180, 684))


func _build() -> void:
	_zone = Control.new()
	_zone.name = "Ciel"
	_zone.clip_contents = true
	_zone.draw.connect(_paint)
	_zone.gui_input.connect(_drag)
	body.add_child(_zone)
	_again = Bouton.pill("Encore une fois", Style.MENTHE, "etoile", 28)
	_again.name = "Encore"
	_again.visible = false
	_again.pressed.connect(_restart)
	body.add_child(_again)


func _layout() -> void:
	super()
	if _zone:
		_zone.position = Vector2.ZERO
		_zone.size = body.size
		_again.size = _again.custom_minimum_size
		_again.position = Vector2((body.size.x - _again.size.x) * 0.5, body.size.y * 0.72)


func _restart() -> void:
	score = 0
	left = LONG
	over = false
	_falls.clear()
	_pops.clear()
	_gain.clear()
	_again.visible = false


func _drag(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT or e is InputEventMouseButton and e.pressed:
		_goal = clampf(e.position.x / _zone.size.x, 0.05, 0.95)


func _process(delta: float) -> void:
	super(delta)
	if _zone == null or not _want:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_at = lerpf(_at, _goal, 1.0 - exp(-delta * (5.0 if _stun > 0.0 else 18.0)))
	_stun -= delta
	for k in range(_pops.size() - 1, -1, -1):
		_pops[k][2] += delta
		if _pops[k][2] > 0.9:
			_pops.remove_at(k)
	if not over and _open >= 1.0:
		_play(delta)
	_zone.queue_redraw()


func _play(delta: float) -> void:
	left -= delta
	var s := _zone.size
	_spawn -= delta
	if _spawn <= 0.0:
		var speed := 1.0 + (LONG - left) / LONG * 0.8
		_spawn = randf_range(0.34, 0.62) / speed
		var r := randf()
		var k := "etoile" if r < 0.66 else ("nuage" if r < 0.86 else ("eclat" if r < 0.96 else "lune"))
		_falls.append({"p": Vector2(randf_range(0.05, 0.95) * s.x, -40.0), "v": randf_range(190.0, 290.0) * speed * s.y / 560.0, "k": k, "r": {"etoile": 27.0, "nuage": 40.0, "eclat": 30.0, "lune": 32.0}[k], "a": randf() * TAU, "w": randf_range(-40.0, 40.0)})
	var c := Vector2(_at * s.x, s.y - 58.0)
	for i in range(_falls.size() - 1, -1, -1):
		var f: Dictionary = _falls[i]
		f.p.y += f.v * delta
		f.p.x = clampf(f.p.x + sin(_t * 1.7 + f.a) * f.w * delta, 20.0, s.x - 20.0)
		if absf(f.p.x - c.x) < 62.0 + f.r * 0.4 and absf(f.p.y - (c.y - 14.0)) < 30.0:
			_catch(f)
			_falls.remove_at(i)
		elif f.p.y > s.y + 40.0:
			_falls.remove_at(i)
	if left <= 0.0:
		_end()


func _catch(f: Dictionary) -> void:
	var n: int = {"etoile": 1, "nuage": -2, "eclat": 3, "lune": 5}[f.k]
	score = maxi(0, score + n)
	_pops.append([f.p, "%+d" % n, 0.0])
	if n < 0:
		_stun = 0.8
		Son.play("refus", -8.0)
		Settings.vibrate(40)
	else:
		Son.play("tic", -4.0, 1.0 + 0.05 * (score % 12))
		Settings.vibrate(10)


func _end() -> void:
	over = true
	left = 0.0
	_falls.clear()
	var r: Dictionary = Jeu.state.records
	var best := int(r.get("pluie", 0))
	Jeu.stat("parties")
	if score > best:
		r["pluie"] = score
		_gain.append([Style.icon("etoile"), "Nouveau record !"])
	else:
		_gain.append([Style.icon("coupe"), "Ton record : %d" % best])
	_gain.append_array(Loisirs.pay(clampi(score * 3, 20, 160)))
	Son.play("bravo", -3.0)
	_again.visible = true


func _paint() -> void:
	var s := _zone.size
	var top := Color("#2f2a5e")
	var low := Color("#7d6fd0")
	for k in 24:
		_zone.draw_rect(Rect2(0, s.y * k / 24.0, s.x, s.y / 24.0 + 1.0), top.lerp(low, k / 23.0))
	for k in 40:
		var p := Vector2(fposmod(k * 137.5, 1.0 * s.x), fposmod(k * 89.3, s.y * 0.8))
		_zone.draw_circle(p, 1.4 + k % 3, Color(1, 1, 1, 0.25 + 0.2 * sin(_t * 2.0 + k)))
	for f in _falls:
		var col: Color = {"etoile": Color("#ffd166"), "nuage": Color("#8f8aa8"), "eclat": Color("#9fe8d0"), "lune": Color("#fff0c4")}[f.k]
		var r: float = f.r
		if f.k == "nuage":
			_zone.draw_texture_rect(Style.icon("nuage"), Rect2(f.p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, col)
		else:
			_zone.draw_set_transform(f.p, sin(_t * 2.0 + f.a) * 0.4, Vector2.ONE)
			_zone.draw_texture_rect(Style.icon(f.k), Rect2(-Vector2.ONE * r, Vector2.ONE * r * 2.0), false, col)
			_zone.draw_set_transform(Vector2.ZERO)
	var c := Vector2(_at * s.x, s.y - 58.0)
	var wob := sin(_t * 40.0) * 5.0 if _stun > 0.0 else 0.0
	_zone.draw_texture_rect(Style.icon("panier"), Rect2(c + Vector2(-64 + wob, -56), Vector2(128, 118)), false, Color("#ffb87a") if _stun <= 0.0 else Color("#c9a6a0"))
	for p in _pops:
		_zone.draw_string(Style.F_TITRE, p[0] + Vector2(-14, -p[2] * 60.0), Langue.t(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 1, 1, 1.0 - p[2]))
	_zone.draw_string(Style.F_TITRE, Vector2(24, 50), "%d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.WHITE)
	var tt := "%d s" % ceili(left)
	_zone.draw_string(Style.F_TITRE, Vector2(s.x - 100, 46), Langue.t(tt), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE if left > 8.0 else Color("#ffb0a0"))
	if over:
		_zone.draw_rect(Rect2(Vector2.ZERO, s), Color(0.13, 0.11, 0.26, 0.45))
		_center("%d étoiles" % score, s.y * 0.30, 60)
		for k in _gain.size():
			_center(_gain[k][1], s.y * 0.30 + 60.0 + k * 40.0, 28)


func _center(t: String, y: float, fs: int) -> void:
	var w := Style.F_TITRE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_zone.draw_string(Style.F_TITRE, Vector2((_zone.size.x - w) * 0.5, y), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
