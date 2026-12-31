class_name PalmaresPanel
extends Panneau
## Le classement mondial : à gauche les plus avancés, à droite où l'on en est soi-même, et d'où viennent ses points.

const CASE := 66.0

var chief: Palmares
var tab := "solo"
var detail := false                  ## vrai : le détail de ses propres points, à la place de la liste

var _pills := {}
var _sc: ScrollContainer
var _list: VBoxContainer
var _side: VBoxContainer
var _side_sc: ScrollContainer
var _note: Label


func _init(p: Palmares = null) -> void:
	super("Classement mondial", Vector2(1260, 690))
	chief = p
	tab = "ile" if Palmares.kind() == "ile" else "solo"


func _build() -> void:
	for k: String in Palmares.SORTES:
		var b := Bouton.pill(Palmares.SORTES[k][0], Style.LAVANDE, Palmares.SORTES[k][1], 23)
		b.name = "Liste_" + k
		b.pressed.connect(func() -> void:
			tab = k
			detail = false
			_ask()
			refresh())
		body.add_child(b)
		_pills[k] = b
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	_sc.add_child(_list)
	_note = Style.label("", 25, Style.NUIT_DOUX, Style.F_FORT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_note)
	_side_sc = Panneau.scroll()
	_side_sc.name = "Toi"
	body.add_child(_side_sc)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 12)
	_side_sc.add_child(_side)
	chief.changed.connect(refresh)
	_ask()
	refresh()


func _ask() -> void:
	chief.trouble = ""
	if Palmares.joined() and Palmares.kind() == tab:
		chief.tell()                     # la réponse contient la liste, à jour
	else:
		chief.look(tab)


func refresh() -> void:
	if not is_inside_tree():
		return
	for k: String in _pills:
		var b: Bouton = _pills[k]
		b.color = Style.LAVANDE if k == tab else Style.SABLE
		b.ink = Color.WHITE if k == tab else Style.NUIT
		b.queue_redraw()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var d: Dictionary = chief.lists.get(tab, {})
	_note.text = ""
	if detail:
		_details()
	elif d.is_empty():
		_note.text = chief.trouble if chief.trouble != "" else "On demande au monde entier…"
	elif d.tete.is_empty():
		_note.text = "Personne encore. Tu peux être le premier nom de la liste." if tab == "solo" else "Aucune île à plusieurs encore."
	else:
		var mine: String = d.moi[0] if not d.moi.is_empty() else ""
		var last := 0
		for l: Array in d.tete:
			_list.add_child(_row(l, l[0] == mine))
			last = l[1]
		if mine != "" and int(d.moi[1]) > last:
			_list.add_child(_gap())
			for l: Array in d.autour:
				if int(l[1]) > last:
					_list.add_child(_row(l, l[0] == mine))
	_mine(d)
	_layout()


func _row(l: Array, me: bool) -> Control:
	var c := Button.new()
	c.name = "Ligne%d" % int(l[1])
	c.flat = true
	c.focus_mode = FOCUS_NONE
	c.mouse_filter = MOUSE_FILTER_PASS
	c.custom_minimum_size = Vector2(0, CASE)
	Langue.keep([l[2]])
	c.draw.connect(func() -> void:
		var w := c.size.x
		var y := CASE * 0.5
		c.draw_style_box(Style.box(Color("#fff1cf") if me else Color.WHITE, 22, 0, 4), Rect2(Vector2.ZERO, Vector2(w, CASE)))
		var n := int(l[1])
		var medal: Color = [Color("#ffc53d"), Color("#b9c3d3"), Color("#e09a5f")][n - 1] if n <= 3 else Color("#efe7f7")
		var t := str(n)
		var s := 27 if n < 100 else (22 if n < 1000 else 17)
		c.draw_circle(Vector2(38, y), 25, medal, true, -1, true)
		var tw := Style.F_TITRE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		c.draw_string(Style.F_TITRE, Vector2(38 - tw * 0.5, y + s * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color.WHITE if n <= 3 else Style.NUIT)
		var right := Style.F_TITRE.get_string_size(_points(int(l[5])), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		c.draw_string(Style.F_TITRE, Vector2(w - right - 20, y - 2), _points(int(l[5])), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Style.CORAIL)
		var pw := Style.F_TEXTE.get_string_size(Langue.t("points"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_string(Style.F_TEXTE, Vector2(w - pw - 20, y + 21), Langue.t("points"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.NUIT_DOUX)
		var bar := Rect2(w - 330, y - 9, 170, 18)
		c.draw_style_box(Style.box(Color("#e9e0f2"), 9, 0, 0), bar)
		c.draw_style_box(Style.box(Style.MENTHE, 9, 0, 0), Rect2(bar.position, Vector2(maxf(18.0, bar.size.x * int(l[4]) / 100.0), 18)))
		var pc := "%d %%" % int(l[4])
		var cw := Style.F_FORT.get_string_size(pc, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string(Style.F_FORT, Vector2(bar.position.x - cw - 10, y + 7), pc, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Style.NUIT)
		c.draw_string(Style.F_TITRE, Vector2(78, y - 2), String(l[2]) + (Langue.t(" (toi)") if me and tab == "solo" else ""), HORIZONTAL_ALIGNMENT_LEFT, bar.position.x - cw - 96, 25, Style.NUIT)
		c.draw_string(Style.F_TEXTE, Vector2(78, y + 21), Langue.t("Niveau %d" % int(l[3])), HORIZONTAL_ALIGNMENT_LEFT, 240, 19, Style.NUIT_DOUX))
	if not me:
		c.pressed.connect(func() -> void: _about(l))
	return c


static func _points(n: int) -> String:
	return Progres._thousands(n)


func _gap() -> Control:
	var l := Style.label("…", 30, Style.NUIT_DOUX, Style.F_TITRE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l


func _about(l: Array) -> void:
	## Un nom qui n'a rien à faire là se signale : à plusieurs signalements, le serveur le cache.
	var q := Question.new("Signaler ce nom ?", "« %s » : si ce nom est méchant ou grossier, dis-le-nous. À plusieurs signalements, il est caché." % l[2], "Signaler", "Non")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			chief.report(l[0])
			Son.play("ui_valider", -6.0))
	add_child(q)


func _mine(d: Dictionary) -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	var here := Palmares.kind() == tab
	var line := func(t: String, s: int, col: Color, f: Font = null) -> Label:
		var l := Style.label(t, s, col, f if f else Style.F_FORT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_side.add_child(l)
		return l
	var put := func(n: String, t: String, col: Color, ic: String, act_: Callable, s := 25) -> Bouton:
		var b := Bouton.pill(t, col, ic, s)
		b.name = n
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(act_)
		_side.add_child(b)
		return b
	if here:
		var c := Avancement.counts()
		Langue.keep([Palmares.name_of(tab)])
		line.call(Palmares.name_of(tab), 30, Style.NUIT, Style.F_TITRE)
		line.call("%s points" % Progres._thousands(Avancement.points(c)), 38, Style.CORAIL, Style.F_TITRE)
		line.call("Niveau %d, et %d %% du jeu" % [Jeu.level(), Avancement.percent(c)], 23, Style.NUIT)
		if not (d.get("moi", []) as Array).is_empty():
			var rank := int(d.moi[1])
			line.call("%s sur %d" % [RollerUI.nth(rank), maxi(int(d.joueurs), rank)], 28, Color("#2f8a68"), Style.F_TITRE)
		put.call("Detail", "Voir la liste" if detail else "D'où viennent mes points ?", Style.CIEL, "profil" if detail else "recherche", func() -> void:
			detail = not detail
			refresh(), 23)
	elif not (d.get("moi", []) as Array).is_empty():
		line.call("%s sur %d" % [RollerUI.nth(int(d.moi[1])), int(d.joueurs)], 34, Style.CORAIL, Style.F_TITRE)
		line.call(("%s points, avec ta partie solo" if tab == "solo" else "%s points, avec ta partie à plusieurs") % Progres._thousands(int(d.moi[5])), 22, Style.NUIT)
	else:
		line.call("Cette liste montre les parties solo. Joue ta partie solo pour y monter." if tab == "solo" else "Cette liste montre les îles à plusieurs. Crée une partie privée, ou rejoins celle d'un ami.", 22, Style.NUIT_DOUX)
	if not Palmares.possible():
		line.call("Le classement passe par internet. Un parent peut l'autoriser dans Réglages, Famille.", 21, Color("#d65a4e"))
	elif not Palmares.joined():
		line.call("Pour y apparaître, touche « Participer ». Les autres verront seulement le nom de ton personnage, le niveau, l'avancement et les points." if tab == "solo" else "Pour y apparaître, touche « Participer ». Les autres verront seulement le nom de l'île, le niveau, l'avancement et les points.", 21, Style.NUIT_DOUX)
		put.call("Participer", "Participer", Style.MENTHE, "valider", func() -> void:
			chief.join(true)
			if not here:
				chief.look(tab)
			refresh(), 28)
	else:
		put.call("Quitter", "Ne plus participer", Style.CREME, "fermer", _leave, 20).ink = Style.NUIT
	if chief.trouble != "" and not d.is_empty():
		line.call(chief.trouble, 20, Color("#d65a4e"))


func _leave() -> void:
	var q := Question.new("Ne plus participer ?", "Ton nom et tes points s'effacent du classement. Tu pourras revenir quand tu veux : tu ne perds rien dans le jeu.", "Effacer ma ligne", "Rester")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			chief.join(false)
			refresh())
	add_child(q)


func _details() -> void:
	## D'où viennent ses points, du plus gros morceau au plus petit.
	var c := Avancement.counts()
	var rows := [["etoile", "Niveau %d" % Jeu.level(), "", Avancement.points({})]]
	for s: Dictionary in Avancement.rules().sortes:
		var n := clampi(int(c[s.id]), 0, int(s.max))
		rows.append([s.icone, s.nom, "%d sur %d" % [n, int(s.max)], n * int(s.pts)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])
	for r: Array in rows:
		var h := PanelContainer.new()
		h.add_theme_stylebox_override("panel", Style.box(Color.WHITE, 20, 12, 3))
		h.mouse_filter = MOUSE_FILTER_IGNORE
		var x := HBoxContainer.new()
		x.add_theme_constant_override("separation", 12)
		h.add_child(x)
		var t := TextureRect.new()
		t.texture = Style.icon(r[0])
		t.modulate = Style.LAVANDE
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(34, 34)
		x.add_child(t)
		var a := Style.label(r[1], 23, Style.NUIT, Style.F_FORT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.add_child(a)
		if r[2] != "":
			x.add_child(Style.label(r[2], 21, Style.NUIT_DOUX))
		x.add_child(Style.label("%s points" % Progres._thousands(int(r[3])), 23, Style.CORAIL, Style.F_FORT))
		_list.add_child(h)


func _layout() -> void:
	super()
	if _sc == null:
		return
	var s := body.size
	var x := 0.0
	for k: String in _pills:
		var b: Bouton = _pills[k]
		b.size = b.custom_minimum_size
		b.position = Vector2(x, 0)
		x += b.size.x + 12.0
	var top := 78.0
	var side := 372.0
	_sc.position = Vector2(0, top)
	_sc.size = Vector2(s.x - side - 26.0, s.y - top)
	for c in _list.get_children():
		(c as Control).custom_minimum_size.x = _sc.size.x - 16.0
	_note.position = Vector2(30, top + 90.0)
	_note.size = Vector2(_sc.size.x - 60.0, 0)
	_side_sc.position = Vector2(s.x - side, 0)
	_side_sc.size = Vector2(side, s.y)
	for c in _side.get_children():
		(c as Control).custom_minimum_size.x = side - 16.0 if c is Label else (c as Control).custom_minimum_size.x
	_side.custom_minimum_size.x = side - 16.0
