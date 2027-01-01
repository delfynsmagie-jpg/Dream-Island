class_name RecrePanel
extends Panneau
## Au kiosque de la récré : quel jeu, quelle difficulté, tout seul ou avec les joueurs de la ville.

signal chosen(g: String, r: int, how: String, against: bool)

const TEINTES := {"cherche": Color("#6fcbaa"), "cache": Color("#7db8f2"), "soleil": Color("#f5a623"), "quiz": Color("#e0679a"), "couleurs": Color("#ff8d78"), "fanions": Color("#8f7ce8"), "peche": Color("#4fa8d8"), "parade": Color("#f0705e")}

var recess: Recre
var what := "cherche"
var rank := 0
var against := false

var _sc: ScrollContainer
var _games: VBoxContainer
var _title: Label
var _help: Label
var _hards: Control
var _marks: Control
var _go: Bouton
var _wait: Bouton
var _teams: Bouton
var _float: Bouton
var _led := {}


func _init(r: Recre = null) -> void:
	super("La récré", Vector2(1240, 690))
	recess = r


func _build() -> void:
	var last: Dictionary = Recre.mine()
	what = last.get("jeu", what)
	rank = clampi(int(last.get("dur", 0)), 0, 2)
	_led = recess.offer()
	if not _led.is_empty():
		what = _led.g
		rank = _led.r
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_games = VBoxContainer.new()
	_games.name = "Jeux"
	_games.add_theme_constant_override("separation", 10)
	_sc.add_child(_games)
	for g: String in Recre.JEUX:
		var f: Dictionary = Recre.JEUX[g]
		var t := Tuile.new(Vector2(500, 112), f.nom, f.dit, Style.icon(f.icone), TEINTES[g])
		t.set_meta("id", g)
		t.on = _led.is_empty() or _led.g == g
		t.pressed.connect(func() -> void:
			if not t.on:
				Son.play("refus", -8.0)
				return
			what = g
			_refresh())
		_games.add_child(t)
	_title = Style.title("", 34)
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_title)
	_help = Style.label("", 24, Style.NUIT_DOUX, Style.F_FORT)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_help)
	_hards = Control.new()
	_hards.name = "Niveaux"
	body.add_child(_hards)
	for k in 3:
		var b := Bouton.pill(Recre.DUR[k], Style.SABLE, "", 24)
		b.name = Recre.DUR[k]
		b.pressed.connect(func() -> void:
			if not _led.is_empty():
				Son.play("refus", -8.0)
				return
			rank = k
			_refresh())
		_hards.add_child(b)
	_marks = Control.new()
	_marks.name = "Etoiles"
	_marks.mouse_filter = MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	body.add_child(_marks)
	_go = Bouton.pill("Jouer", Style.MENTHE, "valider", 30)
	_go.name = "Jouer"
	_go.pressed.connect(_choose.bind("seul"))
	body.add_child(_go)
	var friends := recess.main.share.role != "" and recess.main.share.friends.size() > 0
	if friends or not _led.is_empty():
		_wait = Bouton.pill("Jouer à plusieurs" if _led.is_empty() else "Rejoindre %s" % recess._name(_led.id), Style.CIEL, "amis", 26)
		_wait.name = "Plusieurs"
		_wait.pressed.connect(func() -> void: _choose("ouvrir" if _led.is_empty() else "rejoindre"))
		body.add_child(_wait)
		_go.visible = _led.is_empty()
	if friends and _led.is_empty():
		_teams = Bouton.pill("", Style.SABLE, "equipe", 23)
		_teams.name = "Equipes"
		_teams.ink = Style.NUIT
		_teams.pressed.connect(func() -> void:
			against = not against
			_refresh())
		body.add_child(_teams)
	_float = Bouton.pill("Décorer mon char", Style.SOLEIL.darkened(0.04), "parade", 25)
	_float.name = "Char"
	_float.pressed.connect(_decorate)
	body.add_child(_float)
	_refresh()
	_show_choice()


func _show_choice() -> void:
	## La liste défile jusqu'au jeu choisi : celui de la dernière fois, ou celui que l'on nous propose.
	for k in 2:
		await get_tree().process_frame
	for t: Tuile in _games.get_children():
		if t.get_meta("id") == what:
			_sc.ensure_control_visible(t)


func _decorate() -> void:
	## L'atelier s'ouvre par-dessus, puis on revient ici.
	var p := CharPanel.new(recess.main)
	recess.main.layer.add_child(p)
	visible = false
	await p.closed
	visible = true


func _choose(how: String) -> void:
	Recre.mine().merge({"jeu": what, "dur": rank}, true)
	chosen.emit(what, rank, how, against)
	close()


func _refresh() -> void:
	for t: Tuile in _games.get_children():
		t.selected = t.get_meta("id") == what
		t.queue_redraw()
	for k in 3:
		var b: Bouton = _hards.get_child(k)
		b.color = Style.CORAIL if rank == k else Style.SABLE
		b.ink = Color.WHITE if rank == k else Style.NUIT
		b.queue_redraw()
	_title.text = String(Recre.JEUX[what].nom)
	_help.text = String(Recre.JEUX[what].aide)
	if _teams:
		_teams.visible = what in ["couleurs", "fanions"]
		_teams.set_text("Tes amis : contre toi" if against else "Tes amis : dans ton équipe")
	_float.visible = what == "parade"
	_marks.queue_redraw()
	_layout()


func _draw_marks() -> void:
	## Les étoiles déjà gagnées, sous chaque difficulté, et le total du kiosque.
	var w := _marks.size.x / 3.0
	for k in 3:
		var n := Recre.stars(what, k)
		for j in 3:
			_marks.draw_texture_rect(Style.icon("etoile"), Rect2(w * k + w * 0.5 - 45 + j * 30, 0, 28, 28), false, Color("#ffc53d") if j < n else Color(Style.NUIT, 0.16))


func _layout() -> void:
	super()
	if _games == null or _hards == null or _go == null or _marks == null:
		return
	var l := body.size.x * 0.46
	_sc.position = Vector2.ZERO
	_sc.size = Vector2(l, body.size.y)
	for t: Tuile in _games.get_children():
		t.custom_minimum_size = Vector2(l - 14.0, maxf(112.0, t.needed(l - 14.0)))
	var x := l + 30.0
	var w := body.size.x - x
	_title.position = Vector2(x, 0)
	_title.size = Vector2(w, 44)
	_hards.position = Vector2(x, body.size.y - 214)
	# en grand texte, l'explication se resserre un peu plutôt que de passer sous les boutons
	var space := _hards.position.y - 54.0 - (74.0 if _teams and _teams.visible or _float and _float.visible else 10.0)
	var px := 24
	while px > 16 and Style.F_FORT.get_multiline_string_size(Langue.t(_help.text), HORIZONTAL_ALIGNMENT_LEFT, w, Style.ts(px)).y * 1.12 > space:
		px -= 1
	_help.add_theme_font_size_override("font_size", Style.ts(px))
	_help.position = Vector2(x, 54)
	_help.size = Vector2(w, 0)
	var at := 0.0
	for b: Bouton in _hards.get_children():
		b.size = Vector2((w - 20.0) / 3.0, 64)
		b.position = Vector2(at, 0)
		at += b.size.x + 10.0
	_marks.position = Vector2(x, body.size.y - 142)
	_marks.size = Vector2(w, 30)
	_go.size = _go.custom_minimum_size
	_go.position = Vector2(body.size.x - _go.size.x, body.size.y - _go.size.y)
	if _wait:
		_wait.size = _wait.custom_minimum_size
		_wait.position = Vector2(x if _go.visible else body.size.x - _wait.size.x, body.size.y - _wait.size.y)
	if _teams:
		_teams.size = Vector2(minf(w, _teams.custom_minimum_size.x), 58)
		_teams.position = Vector2(x, body.size.y - 284)
	if _float:
		_float.size = Vector2(minf(w, _float.custom_minimum_size.x), 60)
		_float.position = Vector2(x, body.size.y - 286)
