class_name ExpoPanel
extends Panneau
## Le Concours des Îles : où l'on en est cette semaine, le podium de la semaine passée, et de quoi s'inscrire ou partir en visite.

const CASE := 70.0

var expo: Expo

var _left: VBoxContainer
var _left_sc: ScrollContainer
var _sc: ScrollContainer
var _list: VBoxContainer
var _head: Label
var _busy_t := 0.0


func _init(e: Expo) -> void:
	super("Le Concours des Îles", Vector2(1240, 690))
	expo = e


func _build() -> void:
	_left_sc = Panneau.scroll()
	_left_sc.name = "Semaine"
	body.add_child(_left_sc)
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 11)
	_left_sc.add_child(_left)
	_head = Style.label("Le podium de la semaine passée", 27, Style.NUIT, Style.F_TITRE)
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_head)
	_sc = Panneau.scroll()
	_sc.name = "Podium"
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_sc.add_child(_list)
	expo.changed.connect(refresh)
	expo.trouble = ""
	expo.ask(["voir"])
	refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	for box: VBoxContainer in [_left, _list]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var d := expo.info
	var line := func(t: String, s: int, col: Color, f: Font = null) -> Label:
		var l := Style.label(t, s, col, f if f else Style.F_FORT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_left.add_child(l)
		return l
	var put := func(n: String, t: String, col: Color, ic: String, act_: Callable, s := 26) -> Bouton:
		var b := Bouton.pill(t, col, ic, s)
		b.name = n
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(act_)
		b.modulate.a = 0.5 if expo.busy else 1.0
		_left.add_child(b)
		return b
	line.call("Du lundi au dimanche. Le lundi, les trois plus belles îles gagnent une coupe.", 21, Style.NUIT_DOUX, Style.F_TEXTE)
	if not d.is_empty():
		var h := int(d.fin) / 3600.0
		line.call("Encore %s" % (Affiche.wait_text(h) if h < 24.0 else ("%d jours" % ceili(h / 24.0) if h > 24.0 else "un jour")), 25, Style.CORAIL, Style.F_TITRE)
		line.call("Une île inscrite" if int(d.inscrits) == 1 else ("%d îles inscrites" % int(d.inscrits) if int(d.inscrits) > 0 else "Aucune île inscrite : sois la première !"), 23, Style.NUIT)
	var why := expo.why_not()
	if why != "":
		line.call(why, 22, Color("#d65a4e"))
	else:
		var me: Array = d.get("moi", [])
		if me.is_empty():
			put.call("Inscrire", "Inscrire mon île", Style.MENTHE, "ile", _enter)
		else:
			Langue.keep([me[1]])
			line.call(String(me[1]), 28, Style.NUIT, Style.F_TITRE)
			line.call("Signalée : elle ne se montre plus cette semaine." if int(me[4]) == 1 else ("Pas encore de visite. Patience, ça vient !" if int(me[2]) == 0 else "%d visite%s, %s cœurs en moyenne" % [int(me[2]), "s" if int(me[2]) > 1 else "", Expo._hearts(me[3])]), 22, Style.NUIT)
			put.call("Inscrire", "Envoyer mon île comme elle est maintenant", Style.CIEL, "ile", _enter, 20)
		var left := int(d.get("a_voir", 0))
		put.call("Visiter", "Visiter une île", Style.CORAIL, "coeur", func() -> void: _go(""))
		if left > 0:
			line.call("%d à découvrir" % left if left > 1 else "Une à découvrir", 20, Style.NUIT_DOUX)
		var paid := maxi(0, Expo.VISITES - (int(Expo.mine().payees) if int(Expo.mine().get("sem_visites", 0)) == int(d.get("semaine", -1)) else 0))
		if paid > 0:
			line.call("%d piécettes par visite, encore %d fois" % [Expo.PAR_VISITE, paid], 20, Style.NUIT_DOUX)
		if not me.is_empty():
			put.call("Quitter", "Retirer mon île", Style.CREME, "fermer", _quit, 18).ink = Style.NUIT
	if expo.trouble != "" and expo.trouble != why:
		line.call(expo.trouble, 21, Color("#d65a4e"))
	elif expo.busy:
		line.call("On demande au monde entier…", 21, Style.NUIT_DOUX)
	# --- le podium
	var top: Array = d.get("podium", [])
	if top.is_empty():
		var l := Style.label("Le premier podium arrive lundi prochain. Il manque peut-être ton île !" if not d.is_empty() else "", 24, Style.NUIT_DOUX, Style.F_FORT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(l)
	for r: Array in top:
		_list.add_child(_row(r))
	var last: Array = d.get("dernier", [])
	if not last.is_empty():
		var l := Style.label("La semaine passée, tu étais %s sur %d." % [RollerUI.nth(int(last[0])), int(last[1])], 22, Color("#2f8a68"), Style.F_FORT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(l)
	_layout()


func _row(r: Array) -> Control:
	var c := Button.new()
	c.name = "Rang%d" % int(r[1])
	c.flat = true
	c.focus_mode = FOCUS_NONE
	c.mouse_filter = MOUSE_FILTER_PASS
	c.custom_minimum_size = Vector2(0, CASE)
	Langue.keep([r[2], r[3]])
	var open_ := int(r[6]) == 1
	c.draw.connect(func() -> void:
		var w := c.size.x
		var y := CASE * 0.5
		c.draw_style_box(Style.box(Color.WHITE, 22, 0, 4), Rect2(Vector2.ZERO, Vector2(w, CASE)))
		var n := int(r[1])
		var medal: Color = [Color("#ffc53d"), Color("#b9c3d3"), Color("#e09a5f")][n - 1] if n <= 3 else Color("#efe7f7")
		c.draw_circle(Vector2(40, y), 26, medal, true, -1, true)
		var tw := Style.F_TITRE.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		c.draw_string(Style.F_TITRE, Vector2(40 - tw * 0.5, y + 10), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color.WHITE if n <= 3 else Style.NUIT)
		var note := Expo._hearts(r[4])
		var nw := Style.F_TITRE.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		var right := w - 18.0 - (112.0 if open_ else 0.0)
		c.draw_texture_rect(Style.icon("coeur"), Rect2(Vector2(right - 34, y - 17), Vector2(34, 34)), false, Style.CORAIL)
		c.draw_string(Style.F_TITRE, Vector2(right - 42 - nw, y + 10), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Style.NUIT)
		if open_:
			c.draw_style_box(Style.box(Style.CIEL, 18, 0, 0), Rect2(Vector2(w - 118, y - 21), Vector2(104, 42)))
			c.draw_string(Style.F_FORT, Vector2(w - 118, y + 7), Langue.t("Visiter"), HORIZONTAL_ALIGNMENT_CENTER, 104, 20, Color.WHITE)
		c.draw_string(Style.F_TITRE, Vector2(80, y - 2), String(r[3]), HORIZONTAL_ALIGNMENT_LEFT, right - nw - 140, 25, Style.NUIT)
		c.draw_string(Style.F_TEXTE, Vector2(80, y + 22), Langue.t("Chez %s") % String(r[2]), HORIZONTAL_ALIGNMENT_LEFT, right - nw - 140, 20, Style.NUIT_DOUX))
	if open_:
		c.pressed.connect(func() -> void: _go(String(r[0])))
	return c


func _enter() -> void:
	## On dit d'abord ce qui part, et ce qui ne part pas.
	if expo.busy:
		return
	if not (expo.info.get("moi", []) as Array).is_empty():
		expo.ask(["inscrire"])
		return
	var q := Question.new("Inscrire ton île ?", "Les autres joueurs la visiteront, sans rien pouvoir y prendre ni y toucher. Ils verront ton prénom de personnage et le nom de l'île. Tes dessins, tes panneaux et l'intérieur de ta maison restent chez toi.", "Inscrire mon île", "Pas maintenant")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			Son.play("ui_valider", -6.0)
			expo.ask(["inscrire"]))
	add_child(q)


func _quit() -> void:
	var q := Question.new("Retirer ton île ?", "Elle s'efface du concours, avec les cœurs qu'elle a reçus. Tu pourras t'inscrire à nouveau.", "Retirer", "La laisser")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			expo.ask(["oublier"]))
	add_child(q)


func _go(who: String) -> void:
	if not expo.busy:
		expo.visit(who)


func _layout() -> void:
	super()
	if _sc == null:
		return
	var s := body.size
	var side := s.x * 0.46
	_left_sc.position = Vector2.ZERO
	_left_sc.size = Vector2(side, s.y)
	_left.custom_minimum_size.x = side - 16.0
	for c in _left.get_children():
		if c is Label:
			c.custom_minimum_size.x = side - 16.0
	_head.position = Vector2(side + 24.0, 0)
	_head.size = Vector2(s.x - side - 24.0, 40)
	_sc.position = Vector2(side + 24.0, 50)
	_sc.size = Vector2(s.x - side - 24.0, s.y - 50.0)
	for c in _list.get_children():
		(c as Control).custom_minimum_size.x = _sc.size.x - 16.0
