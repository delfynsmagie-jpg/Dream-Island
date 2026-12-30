class_name BouquetsPanel
extends Panneau
## Les bouquets de La Verrière : un client montre celui qu'il veut, on le compose fleur par fleur. Aux rangs suivants, il faut le retenir.

signal finished(score: float, lines: Array)

const FLEURS := ["tulipe", "marguerite", "jacinthe", "cosmos", "tulipe_or", "cosmos_ciel"]
const NOMS := {"tulipe": "Tulipe", "marguerite": "Marguerite", "jacinthe": "Jacinthe", "cosmos": "Cosmos", "tulipe_or": "Tulipe d'or", "cosmos_ciel": "Cosmos bleu"}
const PAPIERS := [Color("#ffd9e4"), Color("#d5ecff"), Color("#fff0c9"), Color("#dff5e6"), Color("#e8defc")]
## apprenti, confirmé, maître : bouquets, durée, fleurs au choix, tiges (de, à), secondes pour regarder (0 : toujours)
const RANGS := [[8, 80.0, 4, 3, 4, 0.0], [9, 85.0, 6, 4, 6, 4.0], [10, 90.0, 6, 5, 7, 3.0]]
const REVOIR := 2.0                  ## secondes perdues à redemander

var rank := 0
var want := {}                       ## fleur -> combien
var mine := {}
var done := 0
var faults := 0
var points := 0.0
var t := 0.0
var running := false
var wait := 3.0

static var _kept := {}

var _who := ""
var _face: Texture2D
var _here := 0                       ## fautes sur ce bouquet
var _look := 0.0                     ## secondes où l'on voit encore le modèle
var _paper := 0
var _order: Control
var _mine: Control
var _buckets: HBoxContainer
var _people: Array = []
var _shake := 0.0
var _yes := 0.0
var _said := false
var _clock := 0.0


func _init(r := 0) -> void:
	super("Les bouquets d'Églantine", Vector2(1240, 680))
	rank = r


static func tex(f: String) -> Texture2D:
	## Une image chargée au moment de dessiner disparaît avant d'être peinte si personne ne la garde.
	if not f in ["tulipe_or", "cosmos_ciel"]:
		return Db.icon(f)
	if not _kept.has(f):
		_kept[f] = load("res://assets/icons/metiers/%s.png" % f)
	return _kept[f]


func total() -> int:
	return RANGS[rank][0]


func duration() -> float:
	return RANGS[rank][1]


func kinds() -> Array:
	return FLEURS.slice(0, RANGS[rank][2])


func _build() -> void:
	_people = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w))
	_people.shuffle()
	_order = Control.new()
	_order.name = "Commande"
	_order.mouse_filter = MOUSE_FILTER_STOP
	_order.draw.connect(_draw_order)
	_order.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION:
			look_again())
	body.add_child(_order)
	_mine = Control.new()
	_mine.name = "Bouquet"
	_mine.mouse_filter = MOUSE_FILTER_IGNORE
	_mine.draw.connect(_draw_mine)
	body.add_child(_mine)
	_buckets = HBoxContainer.new()
	_buckets.name = "Seaux"
	_buckets.alignment = BoxContainer.ALIGNMENT_CENTER
	_buckets.add_theme_constant_override("separation", 12)
	body.add_child(_buckets)
	for f: String in kinds():
		var c := Case.new(Vector2(150, 150))
		c.name = f
		c.set_meta("id", f)
		c.extra = _draw_bucket.bind(c, f)
		c.pressed.connect(func() -> void: add(f))
		_buckets.add_child(c)
	_next()


# --- jouer ---------------------------------------------------------------------------------------------------------------------------

func _next() -> void:
	mine = {}
	want = {}
	_here = 0
	_who = _people[done % _people.size()]
	_face = CourrierPanel.face(_who)
	_paper = randi() % PAPIERS.size()
	var n := randi_range(RANGS[rank][3], RANGS[rank][4])
	var l := kinds()
	l.shuffle()
	l = l.slice(0, mini(3 if rank > 0 else 2 + randi() % 2, l.size()))
	for k in n:
		var f: String = l[k % l.size()] if k < l.size() else l[randi() % l.size()]
		want[f] = int(want.get(f, 0)) + 1
	_look = float(RANGS[rank][5])
	_redraw()


func seen() -> bool:
	return float(RANGS[rank][5]) <= 0.0 or _look > 0.0


func look_again() -> void:
	if running and not seen():
		_look = 1.8
		t += REVOIR
		Son.play("tourner", -8.0)


func add(f: String) -> void:
	if not running or _yes > 0.0:
		return
	if int(mine.get(f, 0)) >= int(want.get(f, 0)):
		faults += 1
		_here += 1
		_shake = 0.4
		Son.play("refus", -9.0)
		Settings.vibrate(25)
		return
	mine[f] = int(mine.get(f, 0)) + 1
	_look = 0.0
	Son.play("cueillir", -6.0, randf_range(0.95, 1.1))
	Settings.vibrate(8)
	if want.keys().all(func(k: String) -> bool: return int(mine.get(k, 0)) == int(want[k])):
		done += 1
		points += maxf(0.35, 1.0 - 0.2 * _here)
		_yes = 0.75
		Son.play("carillon", -6.0, 1.0 + 0.03 * done)
	_redraw()


func score() -> float:
	return clampf(points / total(), 0.0, 1.0)


func _process(delta: float) -> void:
	super(delta)
	_clock += delta
	_shake = maxf(0.0, _shake - delta)
	if wait > 0.0:
		if ceili(wait) != ceili(wait - delta) and wait - delta > 0.0:
			Son.play("tic", -4.0)
		wait -= delta
		if wait <= 0.0:
			running = true
			_look = float(RANGS[rank][5])
			Son.play("sonnette", -6.0)
	if _yes > 0.0:
		_yes -= delta
		if _yes <= 0.0:
			if done >= total():
				_end()
			else:
				_next()
	if running:
		t += delta
		if _look > 0.0:
			_look -= delta
		if t >= duration():
			_end()
	_redraw()


func _end() -> void:
	if _said:
		return
	_said = true
	running = false
	var l := [["fleur", "%d bouquet%s sur %d" % [done, "s" if done > 1 else "", total()]]]
	l.append(["valider", "Aucune fleur en trop"] if faults == 0 else ["moins", "%d fleur%s en trop" % [faults, "s" if faults > 1 else ""]])
	if done >= total() and t < duration():
		l.append(["chrono", "Fini avec %d secondes d'avance" % int(duration() - t)])
	finished.emit(score(), l)


func _redraw() -> void:
	if _order:
		_order.queue_redraw()
		_mine.queue_redraw()


# --- dessin --------------------------------------------------------------------------------------------------------------------------

func _bunch(c: Control, set_: Dictionary, foot: Vector2, h: float, paper: Color, ghost := 0) -> void:
	## Un bouquet en éventail : les mêmes fleurs, dans le même ordre, donnent toujours le même dessin.
	var l := []
	for f: String in FLEURS:
		for k in int(set_.get(f, 0)):
			l.append(f)
	var n := maxi(l.size(), ghost)
	var w := h * 0.62
	c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 0.40, -h * 0.56), foot + Vector2(w * 0.40, -h * 0.56), foot + Vector2(w * 0.13, 0), foot + Vector2(-w * 0.13, 0)]), paper.darkened(0.10))
	for k in l.size():
		var a := deg_to_rad(lerpf(-30.0, 30.0, (k + 0.5) / maxf(1.0, n)))
		var up := h * (0.14 if k % 2 == 0 else 0.24)
		c.draw_set_transform(foot - Vector2(0, h * 0.10), a, Vector2.ONE)
		var z := h * 0.86
		c.draw_texture_rect(tex(l[k]), Rect2(-z * 0.5, -z - up * 0.35, z, z), false)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 0.44, -h * 0.40), foot + Vector2(-w * 0.05, -h * 0.28), foot + Vector2(w * 0.44, -h * 0.40), foot + Vector2(w * 0.14, 0), foot + Vector2(-w * 0.14, 0)]), paper)
	c.draw_line(foot + Vector2(-w * 0.21, -h * 0.13), foot + Vector2(w * 0.21, -h * 0.13), Style.CORAIL, h * 0.040, true)
	c.draw_circle(foot + Vector2(0, -h * 0.13), h * 0.036, Style.CORAIL, true, -1, true)


func _draw_order() -> void:
	var r := Rect2(Vector2.ZERO, _order.size)
	_order.draw_style_box(Style.box(Color("#e6f0fb"), 28, 0, 4), r)
	_order.draw_texture_rect(_face, Rect2(14, 10, 74, 74), false)
	var f := Style.F_TITRE
	_order.draw_string(f, Vector2(94, 44), Langue.t(String(Db.habitants[_who].nom)), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 104, Style.ts(27), Style.NUIT)
	_order.draw_string(Style.F_FORT, Vector2(94, 72), Langue.t("voudrait ce bouquet"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 104, Style.ts(20), Style.NUIT_DOUX)
	if not running and wait > 0.0:
		var s := str(ceili(wait))
		var w := f.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x
		_order.draw_string(f, Vector2((r.size.x - w) * 0.5, r.size.y * 0.66), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Style.CORAIL)
		return
	if seen():
		_bunch(_order, want, Vector2(r.size.x * 0.5, r.size.y - 26.0), r.size.y - 130.0, PAPIERS[_paper])
		if _look > 0.0:
			_order.draw_style_box(Style.box(Style.PECHE, 6, 0, 0), Rect2(20, r.size.y - 16, (r.size.x - 40) * clampf(_look / maxf(0.1, float(RANGS[rank][5])), 0.0, 1.0), 9))
	else:
		_order.draw_texture_rect(Style.icon("oeil"), Rect2(r.size.x * 0.5 - 52, r.size.y * 0.5 - 40, 104, 104), false, Color(Style.LAVANDE, 0.85))
		var tt := "Revoir (%d secondes)" % int(REVOIR)
		var w := Style.F_FORT.get_string_size(Langue.t(tt), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(22)).x
		_order.draw_string(Style.F_FORT, Vector2((r.size.x - w) * 0.5, r.size.y * 0.5 + 100), Langue.t(tt), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(22), Style.NUIT_DOUX)


func _draw_mine() -> void:
	var r := Rect2(Vector2.ZERO, _mine.size)
	_mine.draw_style_box(Style.box(Color("#efdcc0"), 28, 0, 0), r)
	_mine.draw_style_box(Style.box(Color("#e3c9a3"), 28, 0, 0), Rect2(0, r.size.y - 64, r.size.x, 64))
	var n := 0
	for f: String in want:
		n += int(want[f])
	var o := Vector2(r.size.x * 0.5 + (sin(_clock * 55.0) * 9.0 if _shake > 0.0 else 0.0), r.size.y - 30.0)
	_bunch(_mine, mine, o, (r.size.y - 74.0) * (1.0 + 0.10 * sin(clampf(_yes / 0.75, 0.0, 1.0) * PI)), PAPIERS[_paper], n)
	if _yes > 0.0:
		var s := "Magnifique !" if _here == 0 else "C'est ça !"
		var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		_mine.draw_string_outline(Style.F_TITRE, Vector2((r.size.x - w) * 0.5, 58), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, 10, Color.WHITE)
		_mine.draw_string(Style.F_TITRE, Vector2((r.size.x - w) * 0.5, 58), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Style.CORAIL)
	# le temps, et combien de bouquets
	var c := Vector2(r.size.x - 62, 62)
	var left := maxf(0.0, duration() - t)
	var hurry := left < 15.0
	_mine.draw_circle(c, 48, Color(1, 1, 1, 0.94), true, -1, true)
	_mine.draw_arc(c, 41, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / duration(), 0.0, 1.0), 56, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var ts := str(ceili(left))
	var tw := Style.F_TITRE.get_string_size(Langue.t(ts), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	_mine.draw_string(Style.F_TITRE, c + Vector2(-tw * 0.5, 11), Langue.t(ts), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Style.CORAIL if hurry else Style.NUIT)
	for k in total():
		_mine.draw_circle(Vector2(28 + 26 * (k % 5), 30 + 26 * (k / 5)), 9, Style.CORAIL if k < done else Color(Style.NUIT, 0.16), true, -1, true)


func _draw_bucket(c: Case, f: String) -> void:
	var s := c.size
	c.draw_circle(Vector2(s.x * 0.5, 58), 50.0, Color("#e6f0fb"), true, -1.0, true)
	c.draw_texture_rect(tex(f), Rect2(s.x * 0.5 - 52, 6, 104, 104), false)
	var px := Style.ts(19)
	var w := Style.F_FORT.get_string_size(Langue.t(NOMS[f]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(Style.F_FORT, Vector2((s.x - w) * 0.5, s.y - 18), Langue.t(NOMS[f]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Style.NUIT)


func _layout() -> void:
	super()
	if _buckets == null or _mine == null:
		return
	var b := 156.0
	var top := body.size.y - b - 16.0
	_order.position = Vector2.ZERO
	_order.size = Vector2(minf(400.0, body.size.x * 0.36), top)
	_mine.position = Vector2(_order.size.x + 18.0, 0)
	_mine.size = Vector2(body.size.x - _order.size.x - 18.0, top)
	_buckets.position = Vector2(0, body.size.y - b)
	_buckets.size = Vector2(body.size.x, b)
	var w := minf(150.0, (body.size.x - 12.0 * (_buckets.get_child_count() - 1)) / _buckets.get_child_count())
	for c: Case in _buckets.get_children():
		c.custom_minimum_size = Vector2(w, 150)
	_redraw()
