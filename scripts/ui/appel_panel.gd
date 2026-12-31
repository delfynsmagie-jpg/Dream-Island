class_name AppelPanel
extends Panneau
## Un appel : ça sonne, il décroche, on bavarde un peu. Il peut dire où il est, raconter une blague, ou venir nous retrouver.

const SONNE := 2.2

var tel: Telephone
var who := ""

var _face: Control
var _line: Label
var _box: VBoxContainer
var _t := 0.0
var _state := "sonne"
var _said := 0
var _next_joke := -1
var _tex: Texture2D                  ## son visage : gardé ici, sinon il s'efface avant d'être dessiné


func _init(t: Telephone, w: String) -> void:
	super("", Vector2(1080, 600))
	tel = t
	who = w
	_tex = CourrierPanel.face(w)


func _build() -> void:
	_face = Control.new()
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	body.add_child(_face)
	_line = Style.label("Ça sonne…", 28, Color.WHITE, Style.F_SOUS)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_child(_line)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	body.add_child(_box)
	Son.play("sonnerie", -5.0)
	_buttons([])


func _buttons(l: Array) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	for b: Array in l:
		var x := Bouton.pill(b[0], b[1], b[2], 25)
		x.icon_size = 34.0
		x.pressed.connect(b[3])
		_box.add_child(x)
	_layout()


func _choices() -> void:
	var l := []
	l.append(["Où es-tu ?", Style.CIEL, "carte", func() -> void: _say(tel.where_text(who))])
	l.append(["Viens me voir !", Style.MENTHE, "main", _come])
	l.append(["Raconte une blague !", Style.SOLEIL, "joie", _joke])
	l.append(["Comment vas-tu ?", Style.LAVANDE, "coeur", func() -> void:
		_say(Telephone._one(Db.telephone.appels.bonjour))
		if Jeu.state.get("appel_" + who, -1) != Clock.today():
			Jeu.state["appel_" + who] = Clock.today()
			Jeu.add_friendship(who, 2)])
	l.append(["Raccrocher", Style.CORAIL, "fermer", _bye])
	_buttons(l)


func _say(t: String) -> void:
	_line.text = t
	_line.visible_ratio = 0.0
	_said += 1
	Son.babble(Db.habitants[who].voix, clampi(int(t.length() / 3.4), 3, 22))


func _joke() -> void:
	## Une devinette, puis sa réponse.
	if _next_joke < 0:
		_next_joke = randi() % Db.telephone.blagues.size()
		_say(Db.telephone.blagues[_next_joke][0])
		_buttons([["Je donne ma langue au chat", Style.SOLEIL, "joie", _joke], ["Raccrocher", Style.CORAIL, "fermer", _bye]])
		return
	_say(Db.telephone.blagues[_next_joke][1])
	_next_joke = -1
	Jeu.stat("blagues")
	_choices()


func _come() -> void:
	var a: Dictionary = Db.telephone.appels
	match tel.can_come(who):
		"oui":
			_say(Telephone._one(a.viens))
			tel.come(who)
			_buttons([["À tout de suite !", Style.MENTHE, "valider", close]])
		"boutique":
			_say(Telephone._one(a.viens_non))
		_:
			_say(Telephone._one(a.viens_loin))


func _bye() -> void:
	if _state != "parle":
		close()
		return
	_state = "fini"
	_say(Telephone._one(Db.telephone.appels.fin))
	_buttons([])
	get_tree().create_timer(1.6).timeout.connect(close)


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_face.queue_redraw()
	if _line.visible_ratio < 1.0:
		_line.visible_ratio = minf(1.0, _line.visible_ratio + delta * 42.0 / maxf(12.0, _line.text.length()))
	if _state != "sonne" or _t < SONNE:
		return
	if not tel.awake(who):
		_state = "dort"
		_say(Telephone._one(Db.telephone.appels.dort))
		_buttons([["Raccrocher", Style.CORAIL, "fermer", close]])
		return
	_state = "parle"
	Jeu.stat("appels")
	_say(Telephone._one(Db.telephone.appels.allo))
	_choices()


func _layout() -> void:
	super()
	if _box == null:
		return
	body.position = Vector2(46, 46)
	body.size = card.size - Vector2(92, 92)
	var bw := 400.0
	_box.size = Vector2(bw, 0)
	_box.reset_size()
	_box.size.x = bw
	_box.position = Vector2(body.size.x - bw, maxf(0.0, (body.size.y - _box.get_combined_minimum_size().y) * 0.5))
	var w := body.size.x - bw - 36.0
	_face.position = Vector2.ZERO
	_face.size = Vector2(w, body.size.y * 0.58)
	_line.position = Vector2(8, body.size.y * 0.60)
	_line.size = Vector2(w - 16, body.size.y * 0.40)


func _draw_card() -> void:
	var r := Rect2(Vector2.ZERO, card.size)
	card.draw_style_box(Style.box(Color("#2b2747"), 62, 0, 24), r)
	card.draw_style_box(Style.box(Color("#4b4488"), 48, 0, 0), r.grow(-16))


func _draw_face() -> void:
	var c := _face.size * 0.5
	var R := minf(_face.size.x, _face.size.y) * 0.36
	for k in 3:
		var u := fposmod(_t * 0.55 + k / 3.0, 1.0)
		if _state in ["sonne", "parle"]:
			_face.draw_circle(c, R * (1.05 + 0.55 * u), Color(1, 1, 1, 0.16 * (1.0 - u)), true, -1, true)
	_face.draw_circle(c, R * 1.10, Style.CREME, true, -1, true)
	_face.draw_texture_rect(_tex, Rect2(c - Vector2(R, R), Vector2(R, R) * 2.0), false)
	var t: String = Db.habitants[who].nom
	var fs := Style.ts(30)
	_face.draw_string(Style.F_TITRE, Vector2(0, c.y + R * 1.10 + fs * 1.05), t, HORIZONTAL_ALIGNMENT_CENTER, _face.size.x, fs, Color.WHITE)
