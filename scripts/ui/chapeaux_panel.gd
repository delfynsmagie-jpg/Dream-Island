class_name ChapeauxPanel
extends Panneau
## Coucou chapeau : des têtes sortent des boîtes à chapeaux. On les touche vite, sauf les hérissons, qui sont chatouilleux.

const LONG := 40.0
const COLS := 4
const ROWS := 2

var score := 0
var left := LONG
var over := false

var _zone: Control
var _again: Bouton
var _boxes: Array = []               ## [{q, k, t, up, hit}] : qui, genre, temps restant, hauteur, touché
var _pops: Array = []
var _next := 0.6
var _t := 0.0
var _gain := []
var _faces: Array = []


func _init() -> void:
	super("Coucou chapeau", Vector2(1180, 684))


func _build() -> void:
	for who: String in Db.habitants:
		if who not in ["quasar", "aubin"] and (Citadins.townie(who) or Jeu.flag("rencontre_" + who)):
			_faces.append(CourrierPanel.face(who))
	for k in COLS * ROWS:
		_boxes.append({"tex": null, "k": "", "t": 0.0, "up": 0.0, "hit": false})
	_zone = Control.new()
	_zone.name = "Boites"
	_zone.clip_contents = true
	_zone.draw.connect(_paint)
	_zone.gui_input.connect(_tap)
	body.add_child(_zone)
	_again = Bouton.pill("Encore une fois", Style.MENTHE, "chapeau", 28)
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
		_again.position = Vector2((body.size.x - _again.size.x) * 0.5, body.size.y * 0.74)


func _restart() -> void:
	score = 0
	left = LONG
	over = false
	_next = 0.6
	_gain.clear()
	_pops.clear()
	_again.visible = false
	for b: Dictionary in _boxes:
		b.k = ""
		b.up = 0.0


func _center_of(k: int) -> Vector2:
	var w := _zone.size.x / COLS
	var h := (_zone.size.y - 70.0) / ROWS
	@warning_ignore("integer_division")
	return Vector2((k % COLS + 0.5) * w, 70.0 + (k / COLS + 0.74) * h)


func _unit() -> float:
	return minf(_zone.size.x / COLS * 0.40, (_zone.size.y - 70.0) / ROWS * 0.44)


func _tap(e: InputEvent) -> void:
	if over or not (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and not DisplayServer.is_touchscreen_available()):
		return
	for k in _boxes.size():
		var b: Dictionary = _boxes[k]
		var c := _center_of(k)
		if b.k == "" or b.hit or b.up < 0.25 or absf(e.position.x - c.x) > _unit() * 1.15 or e.position.y > c.y + _unit() * 0.75 or e.position.y < c.y - _unit() * 1.9:
			continue
		b.hit = true
		b.t = minf(b.t, 0.16)
		var n: int = {"tete": 1, "or": 3, "herisson": -2}[b.k]
		score = maxi(0, score + n)
		_pops.append([c - Vector2(0, _unit() * 1.5), ("+%d" % n) if n > 0 else "Aïe !", 0.0, Color("#ffe58a") if n > 0 else Color("#ffb0a0")])
		Son.play("refus" if n < 0 else ("magie" if n > 1 else "ui_clic"), -6.0, 1.0 + 0.02 * mini(score, 20))
		return


func _process(delta: float) -> void:
	super(delta)
	if _zone == null or not _want:
		return
	delta = minf(delta, 0.05)
	_t += delta
	for k in range(_pops.size() - 1, -1, -1):
		_pops[k][2] += delta
		if _pops[k][2] > 0.8:
			_pops.remove_at(k)
	for b: Dictionary in _boxes:
		if b.k == "":
			continue
		b.t -= delta
		b.up = move_toward(b.up, 1.0 if b.t > 0.0 else 0.0, delta * 7.0)
		if b.t <= 0.0 and b.up <= 0.0:
			b.k = ""
	if not over:
		left = maxf(0.0, left - delta)
		_next -= delta
		if _next <= 0.0:
			_pop()
		if left <= 0.0:
			_finish()
	_zone.queue_redraw()


func _pop() -> void:
	## Une tête de plus ; le rythme s'accélère doucement.
	var k01 := 1.0 - left / LONG
	_next = lerpf(0.78, 0.40, k01) * randf_range(0.75, 1.25)
	var free := range(_boxes.size()).filter(func(i: int) -> bool: return _boxes[i].k == "")
	if free.is_empty() or _faces.is_empty():
		return
	var b: Dictionary = _boxes[free[randi() % free.size()]]
	var r := randf()
	b.k = "herisson" if r < 0.20 else ("or" if r > 0.92 else "tete")
	b.tex = CourrierPanel.face("quasar") if b.k == "herisson" else _faces[randi() % _faces.size()]
	b.t = lerpf(1.35, 0.80, k01) * (0.75 if b.k == "or" else 1.0)
	b.up = 0.0
	b.hit = false


func _finish() -> void:
	over = true
	Jeu.stat("parties")
	var r: Dictionary = Jeu.state.records
	var best := int(r.get("chapeaux", 0))
	_gain = []
	if score > best:
		r["chapeaux"] = score
		_gain.append([Style.icon("coupe"), "Nouveau record !"])
	elif best > 0:
		_gain.append([Style.icon("coupe"), "Ton record : %d" % best])
	_gain.append_array(Loisirs.pay(clampi(score * 4, 20, 160)))
	Son.play("bravo", -3.0)
	_again.visible = true


func _paint() -> void:
	var s := _zone.size
	for k in 20:
		_zone.draw_rect(Rect2(0, s.y * k / 20.0, s.x, s.y / 20.0 + 1.0), Color("#5a4fa8").lerp(Color("#c27ae0"), k / 19.0))
	for k in 30:
		_zone.draw_circle(Vector2(fposmod(k * 151.7, s.x), fposmod(k * 83.1, s.y)), 2.0 + k % 4, Color(1, 1, 1, 0.10 + 0.06 * sin(_t * 1.6 + k)))
	var u := _unit()
	for k in _boxes.size():
		var b: Dictionary = _boxes[k]
		var c := _center_of(k)
		# le fond de la boîte, la tête qui sort, puis le devant de la boîte
		_zone.draw_set_transform(c, 0.0, Vector2(1.0, 0.36))
		_zone.draw_circle(Vector2.ZERO, u * 1.12, Color("#2d2560"))
		_zone.draw_set_transform(Vector2.ZERO)
		if b.k != "":
			var up: float = b.up * b.up * (3.0 - 2.0 * b.up)
			var size := u * 1.72 * (1.0 + 0.06 * sin(_t * 9.0 + k))
			var at := c + Vector2(0, -u * 0.12 - up * u * 1.16)
			var tilt := sin(_t * 30.0) * 0.12 if b.hit else 0.0
			if b.k == "or":
				_zone.draw_circle(at, size * 0.60, Color(1.0, 0.86, 0.36, 0.35 + 0.15 * sin(_t * 8.0)))
			_zone.draw_set_transform(at, tilt, Vector2.ONE)
			_zone.draw_texture_rect(b.tex, Rect2(-Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color.WHITE if not b.hit else Color(1, 1, 1, 0.75))
			_zone.draw_set_transform(Vector2.ZERO)
		var col: Color = [Color("#ff8d78"), Color("#ffd166"), Color("#6fe0a8"), Color("#8fb7ff")][(k + int(k >= COLS)) % 4]
		var box := StyleBoxFlat.new()
		box.bg_color = col
		box.corner_radius_bottom_left = int(u * 0.30)
		box.corner_radius_bottom_right = int(u * 0.30)
		_zone.draw_style_box(box, Rect2(c.x - u * 1.12, c.y, u * 2.24, u * 0.66))
		_zone.draw_rect(Rect2(c.x - u * 1.12, c.y + u * 0.20, u * 2.24, u * 0.14), col.lightened(0.45))
	for p: Array in _pops:
		_zone.draw_string(Style.F_TITRE, p[0] + Vector2(-24, -p[2] * 60.0), Langue.t(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(p[3], 1.0 - p[2] / 0.8))
	_zone.draw_string(Style.F_TITRE, Vector2(24, 50), "%d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.WHITE)
	_zone.draw_string(Style.F_TITRE, Vector2(s.x - 100, 46), Langue.t("%d s" % ceili(left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE if left > 8.0 else Color("#ffb0a0"))
	if over:
		_zone.draw_rect(Rect2(Vector2.ZERO, s), Color(0.13, 0.11, 0.26, 0.55))
		_center("%d point%s" % [score, "s" if score > 1 else ""], s.y * 0.28, 60)
		for k in _gain.size():
			_center(_gain[k][1], s.y * 0.28 + 60.0 + k * 40.0, 28)


func _center(t: String, y: float, fs: int) -> void:
	var w := Style.F_TITRE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_zone.draw_string(Style.F_TITRE, Vector2((_zone.size.x - w) * 0.5, y), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
