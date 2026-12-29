class_name DessinsPanel
extends Panneau
## Le carnet à dessin : tous ses dessins, des modèles tout prêts pour commencer, et ce que l'on peut en faire. Ouverte depuis
## un objet, la même fenêtre sert à choisir ce que l'on met dessus.

signal picked(code: String)

var main_: Main
var pick := ""                       ## « Mettre ici » : on choisit pour un objet ; « » : on feuillette simplement
var start := ""                      ## dessin déjà posé sur l'objet

var _sc: ScrollContainer
var _list: VBoxContainer
var _side: Control
var _big: ColorRect
var _title: Label
var _sub: Label
var _btns: HFlowContainer
var _sel := {}                       ## {genre: "mien"|"modele", i}


func _init(what := "", choose := "", now := "") -> void:
	pick = choose
	start = now
	super(what if what != "" else "Mon carnet à dessin", Vector2(1480, 690))


func _build() -> void:
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	_side = Control.new()
	_side.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_side)
	_big = Motifs.picture(Motifs.code_now(), 0.0)
	_side.add_child(_big)
	_title = Style.label("", 28, Style.NUIT, Style.F_SOUS)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.clip_text = true
	_side.add_child(_title)
	_sub = Style.label("", 20, Style.NUIT_DOUX)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(_sub)
	_btns = HFlowContainer.new()
	_btns.alignment = FlowContainer.ALIGNMENT_CENTER
	_btns.add_theme_constant_override("h_separation", 12)
	_btns.add_theme_constant_override("v_separation", 8)
	_side.add_child(_btns)
	if not Motifs.all().is_empty():
		_sel = {"genre": "mien", "i": clampi(int(Motifs.store().choix), 0, Motifs.all().size() - 1)}
		for k in Motifs.all().size():
			if Motifs.all()[k].d == start:
				_sel.i = k
	else:
		_sel = {"genre": "modele", "i": 0}
	_fill()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var l := Motifs.all()
	_head("Mes dessins : %d sur %d" % [l.size(), Motifs.places()])
	var g := _flow()
	for k in l.size():
		g.add_child(_card(l[k].d, l[k].n, "mien", k))
	if l.size() < Motifs.places():
		var c := Case.new(Vector2(138, 138))
		c.name = "Nouveau"
		c.tex = Style.icon("plus")
		c.tint = Style.CORAIL
		c.cap = "Nouveau"
		c.pressed.connect(_new.bind(""))
		g.add_child(c)
	var more := Motifs.next_place()
	if not more.is_empty():
		_text("Au niveau %d, il aura %d pages." % [int(more[0]), int(more[1])])
	_head("Des modèles pour commencer")
	g = _flow()
	var hidden := 0
	for k in Db.motifs.modeles.size():
		var m: Dictionary = Db.motifs.modeles[k]
		if Motifs.palette_open(Motifs.palette_of(m.d)):
			g.add_child(_card(m.d, m.nom, "modele", k))
		else:
			hidden += 1
	if hidden > 0:
		_text("%d autres modèles arriveront avec de nouvelles palettes de couleurs." % hidden if hidden > 1 else "Un autre modèle arrivera avec une nouvelle palette de couleurs.")
	_show()


func _head(t: String) -> void:
	_list.add_child(Style.label(t, 25, Style.NUIT, Style.F_SOUS))


func _text(t: String) -> void:
	var l := Style.label(t, 20, Style.NUIT_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	_list.add_child(f)
	return f


func _card(code: String, name_: String, genre: String, i: int) -> Case:
	var c := Case.new(Vector2(138, 138))
	c.name = "%s%d" % [genre.capitalize(), i]
	c.cap = name_ if genre == "mien" else ""
	c.selected = _sel == {"genre": genre, "i": i}
	c.set_meta("id", "%s:%d" % [genre, i])
	var p := Motifs.picture(code, 88.0)
	p.position = Vector2(25, 13 if genre == "mien" else 25)
	p.size = Vector2(88, 88)
	c.add_child(p)
	c.pressed.connect(func() -> void:
		_sel = {"genre": genre, "i": i}
		if genre == "mien":
			Motifs.store()["choix"] = i
		_mark()
		_show())
	return c


func _mark() -> void:
	for c: Node in _list.find_children("*", "Case", true, false):
		if c.has_meta("id"):
			(c as Case).selected = c.get_meta("id") == "%s:%d" % [_sel.genre, _sel.i]


func now_code() -> String:
	return Motifs.all()[_sel.i].d if _sel.genre == "mien" else Db.motifs.modeles[_sel.i].d


func _show() -> void:
	var mine: bool = _sel.genre == "mien"
	var code := now_code()
	(_big.material as ShaderMaterial).set_shader_parameter("dessin", Motifs.texture(code))
	_title.text = Motifs.all()[_sel.i].n if mine else Db.motifs.modeles[_sel.i].nom
	_sub.text = "Palette : %s" % Db.motifs.palettes[Motifs.palette_of(code)].nom
	for c in _btns.get_children():
		_btns.remove_child(c)
		c.queue_free()
	if pick != "":
		_button(pick, Style.CORAIL, "valider", func() -> void:
			picked.emit(now_code())
			close())
	if mine:
		_button("Modifier", Style.LAVANDE if pick != "" else Style.CORAIL, "crayon", func() -> void: _edit(DessinPanel.new(_sel.i)))
		if pick == "":
			_button("Porter", Style.MENTHE, "cintre", _wear)
			_button("Copier", Style.CIEL, "copier", _new.bind(code))
			_button("Effacer", Style.CREME, "corbeille", _forget)
	else:
		_button("Partir de ce modèle", Style.LAVANDE if pick != "" else Style.CORAIL, "crayon", _new.bind(code))
	_layout()


func _button(t: String, c: Color, ic: String, act: Callable) -> void:
	var b := Bouton.pill(t, c, ic, 25)
	if c == Style.CREME:
		b.ink = Style.NUIT
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(act)
	_btns.add_child(b)


func _new(from: String) -> void:
	if Motifs.all().size() >= Motifs.places():
		Son.play("refus", -8.0)
		_sub.text = "Ton carnet est plein. Efface un dessin, ou reviens au prochain niveau."
		return
	_edit(DessinPanel.new(-1, from))


func _edit(p: DessinPanel) -> void:
	p.kept.connect(func(r: int) -> void:
		_sel = {"genre": "mien", "i": r}
		_fill())
	add_child(p)


func _forget() -> void:
	var q := Question.new("Effacer « %s » ?" % Motifs.all()[_sel.i].n, "Ce qui est déjà posé ou porté garde son dessin. Dans le carnet, il disparaît pour de bon.", "Effacer", "Le garder")
	q.answered.connect(func(yes: bool) -> void:
		if yes:
			Motifs.forget(_sel.i)
			Son.play("poser", -6.0)
			_sel = {"genre": "mien", "i": clampi(int(_sel.i), 0, Motifs.all().size() - 1)} if not Motifs.all().is_empty() else {"genre": "modele", "i": 0}
			_fill())
	add_child(q)


func _wear() -> void:
	var it := Db.wardrobe_item(Motifs.TEE)
	if not Jeu.owns(it):
		Son.play("refus", -8.0)
		_sub.text = "Il te faut le tee-shirt à dessin. Boréal en a toujours un en vitrine."
		return
	var p := ChoixPanel.new("Où le mettre ?", "Le tee-shirt se choisit ensuite dans ton armoire, avec sa couleur.")
	p.options = [["Au milieu", "Un seul dessin, sur la poitrine.", "cintre", _dress.bind(0), true, Style.CORAIL], ["Partout", "Le dessin se répète sur tout le tissu.", "tapis", _dress.bind(1), true, Style.MENTHE]]
	add_child(p)


func _dress(all_over: int) -> void:
	var l: Dictionary = Jeu.state.look.duplicate(true)
	if l.top.size() != 2 or l.top[0] != Motifs.TEE:
		l.top = [Motifs.TEE, 0]
	l["motif"] = now_code()
	l["motif_p"] = all_over
	Jeu.set_look(l)
	Jeu.stat("tenues")
	Jeu.stat("dessins_portes")
	if main_:
		main_.player.avatar.apply_look(l)
		main_.save()
	Son.play("ui_valider", -4.0)
	_sub.text = "Il te va très bien."


func _layout() -> void:
	super()
	if _side == null:
		return
	var w := body.size.x * 0.33
	_sc.position = Vector2.ZERO
	_sc.size = Vector2(body.size.x - w - 24, body.size.y)
	_side.position = Vector2(body.size.x - w, 0)
	_side.size = Vector2(w, body.size.y)
	# les boutons vont par deux si la place le permet, sinon l'un sous l'autre
	var need := 0.0
	var row := 0.0
	var high := 0.0
	for b: Control in _btns.get_children():
		var m := b.get_combined_minimum_size()
		if row > 0.0 and row + 12.0 + m.x > w:
			need += high + 8.0
			row = 0.0
			high = 0.0
		row += m.x + (12.0 if row > 0.0 else 0.0)
		high = maxf(high, m.y)
	need += high
	var sub := 58.0
	var p := clampf(body.size.y - need - sub - 60.0, 120.0, minf(w, 300.0))
	_big.size = Vector2(p, p)
	_big.position = Vector2((w - p) * 0.5, 0)
	_title.position = Vector2(0, p + 6)
	_title.size = Vector2(w, 40)
	_sub.position = Vector2(0, p + 44)
	_sub.size = Vector2(w, sub)
	_btns.position = Vector2(0, body.size.y - need)
	_btns.size = Vector2(w, need)
