class_name CompagnonPanel
extends Panneau
## Adopter un compagnon, ou changer son allure : à gauche il vit, à droite on choisit.

signal adopted

var rank := -1                       ## compagnon que l'on modifie, ou -1 pour en adopter un
var draft := {}                      ## {e, p, v, c, n}
var gift := ""                       ## espèce d'un petit qui vient de naître : on ne choisit pas qui, seulement son nom et ses couleurs

var _view: SubViewportContainer
var _vp: SubViewport
var _beast: Bete
var _frame: Control
var _sc: ScrollContainer
var _list: VBoxContainer
var _name: LineEdit
var _note: Label
var _ok: Bouton
var _turn := 0.35
var _t := 0.0
var _mood := 2.0


func _init(which := -1, born := "") -> void:
	rank = which
	gift = born
	super((("Elle t'a choisi !" if Compagnons.fiche(born).genre == "f" else "Il t'a choisi !") if Compagnons.fiche(born).has("galerie") else "Il veut venir avec toi !" if born == "poulpe" else "Il vient de naître !") if born != "" else "Un compagnon pour toi" if which < 0 else "L'allure %s" % Style.de(String(Compagnons.all()[which].n)), Vector2(1240, 690))
	if which >= 0:
		draft = Compagnons.all()[which].duplicate()
	else:
		var kinds := Compagnons.open_kinds()
		var taken := Compagnons.all().map(func(p: Dictionary) -> String: return p.n)
		var free: Array = Db.betes.noms.filter(func(n: String) -> bool: return n not in taken)
		draft = {"e": born if born != "" else kinds[0] if not kinds.is_empty() else "chiot", "n": free.pick_random() if not free.is_empty() else "Biscuit"}
		_natural()


func _natural() -> void:
	## Les couleurs habituelles de l'espèce.
	var r: Array = Compagnons.fiche(draft.e).robe
	draft.merge({"p": int(r[0]), "v": int(r[1]), "c": int(r[2])}, true)


func _build() -> void:
	_frame = Control.new()
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	_frame.draw.connect(func() -> void:
		_frame.draw_style_box(Style.box(Color("#ffd6e0"), 34, 0, 0), Rect2(Vector2.ZERO, _frame.size))
		_frame.draw_style_box(Style.box(Color("#fff1e2"), 28, 0, 0), Rect2(Vector2(8, 8), _frame.size - Vector2(16, 16)))
		for k in 7:
			var p := Vector2(34.0 + fposmod(k * 137.5, _frame.size.x - 70.0), 26.0 + fposmod(k * 71.3, _frame.size.y * 0.42))
			_frame.draw_texture_rect(Style.icon("patte"), Rect2(p, Vector2.ONE * (16 + k % 3 * 8)), false, Color(1.0, 0.72, 0.78, 0.45)))
	body.add_child(_frame)
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.name = "Portrait"
	_view.gui_input.connect(_spin)
	body.add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	var cam := Camera3D.new()
	cam.fov = 26.0
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.52, 1.72), Vector3(0, 0.215, 0))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e4e6ff")
	env.environment.ambient_light_energy = 0.62
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-38, 34, 0)
	_vp.add_child(sun)
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	_note = Style.label("", 21, Color("#b8483c"), Style.F_FORT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.mouse_filter = MOUSE_FILTER_IGNORE
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_child(_note)
	var cost := Compagnons.price() if rank < 0 and gift == "" else 0
	_ok = Bouton.pill("Garder" if rank >= 0 else ("Bienvenue !" if gift != "" else "L'adopter" if cost == 0 else "L'adopter : %s" % Besoins.coins(cost)), Style.CORAIL, "patte" if rank < 0 else "valider", 28)
	_ok.name = "Ok"
	_ok.silent = true
	_ok.pressed.connect(_finish)
	body.add_child(_ok)
	_fill()
	_show_beast()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_name_row(Db.betes.noms)
	if rank < 0 and gift == "":
		_head("Qui veux-tu ?")
		var f := _flow()
		for k: String in Compagnons.open_kinds():
			var c := Case.new(Vector2(112, 112))
			c.tex = Compagnons.picture({"e": k})
			c.set_meta("i", k)
			c.selected = draft.e == k
			c.pressed.connect(func() -> void:
				draft.e = k
				_natural()
				_fill()
				_show_beast())
			f.add_child(c)
	_swatches(String({"dragonnet": "Ses écailles", "baleineau": "Sa peau", "poulpe": "Sa peau", "axolotl": "Sa peau", "meduse": "Son ombrelle", "phenix": "Ses plumes", "licorne": "Sa robe", "herisson": "Ses piquants"}.get(draft.e, "Son pelage")), Db.betes.pelages, "p")
	_swatches("Son ventre et ses pattes", Db.betes.ventres, "v")
	_swatches("Son collier", Db.betes.colliers, "c")


func _name_row(ideas: Array) -> void:
	_head("Son nom")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_name = LineEdit.new()
	_name.text = draft.n
	_name.placeholder_text = "Biscuit"
	_name.max_length = Compagnons.NAME_MAX
	_name.context_menu_enabled = false
	_name.custom_minimum_size = Vector2(330, 66)
	_name.text_changed.connect(func(t: String) -> void:
		draft.n = t
		_note.text = "")
	_name.text_submitted.connect(func(_t2: String) -> void: _name.release_focus())
	h.add_child(_name)
	var dice := Bouton.disc("hasard", 64, Style.LAVANDE, Color.WHITE)
	dice.name = "Hasard"
	dice.pressed.connect(func() -> void:
		draft.n = ideas.filter(func(n: String) -> bool: return n != draft.n).pick_random()
		_name.text = draft.n
		_note.text = "")
	h.add_child(dice)
	_list.add_child(h)


func _head(t: String) -> void:
	_list.add_child(Style.title(t, 25))


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(f)
	return f


func _swatches(t: String, cols: Array, key: String) -> void:
	_head(t)
	var f := _flow()
	for i in cols.size():
		var c := Case.new(Vector2(66, 66))
		c.set_meta("i", i)
		if String(cols[i][1]) == "":
			c.tex = Style.icon("fermer")
			c.tint = Color("#b9b2cc")
		else:
			var cc: Array[Color] = [Color(String(cols[i][1]))]
			c.swatch = cc
		c.selected = int(draft[key]) == i
		c.pressed.connect(func() -> void:
			draft[key] = i
			for x in f.get_children():
				x.selected = int(x.get_meta("i", -1)) == i
			_beast.paint(_colors())
			_beast.hop(1))
		f.add_child(c)


func _show_beast() -> void:
	if _beast:
		_beast.queue_free()
	_beast = Bete.make(draft.e, _colors(), _size())
	_beast.shine()
	_vp.add_child(_beast)
	_beast.rotation.y = _turn
	_beast.hop(1)


func _colors() -> Array:
	return Compagnons.colors_of(draft)


func _size() -> float:
	return 1.0


func _spin(e: InputEvent) -> void:
	if e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += e.relative.x * 0.012


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _beast == null:
		return
	_beast.rotation.y = _turn + sin(_t * 0.6) * 0.18
	_mood -= delta
	if _mood <= 0.0:
		_mood = randf_range(2.2, 4.2)
		_beast.pose = [Bete.Pose.DEBOUT, Bete.Pose.ASSIS, Bete.Pose.COUCHE, Bete.Pose.DEBOUT].pick_random()
		if _beast.pose == Bete.Pose.DEBOUT and randf() < 0.6:
			_beast.hop(2)


func _layout() -> void:
	super()
	if _frame == null:
		return
	var w := 384.0
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(w, body.size.y)
	_view.position = Vector2(8, 8)
	_view.size = Vector2(w - 16, body.size.y - 16)
	_ok.size = _ok.custom_minimum_size
	_ok.position = Vector2(body.size.x - _ok.size.x, body.size.y - _ok.size.y + 6)
	_note.position = Vector2(w + 24, _ok.position.y)
	_note.size = Vector2(_ok.position.x - w - 40, _ok.size.y)
	_sc.position = Vector2(w + 24, -6)
	_sc.size = Vector2(body.size.x - w - 24, _ok.position.y - 4)
	_frame.queue_redraw()


func _finish() -> void:
	var why := Compagnons.name_error(String(draft.n))
	if why == "" and gift != "":
		why = Compagnons.welcome_gift(gift, int(draft.p), int(draft.v), int(draft.c), draft.n)
	elif why == "" and rank < 0:
		why = Compagnons.adopt(draft.e, int(draft.p), int(draft.v), int(draft.c), draft.n)
	if why != "":
		Son.play("refus", -6.0)
		_note.text = why
		return
	if rank >= 0:
		Compagnons.all()[rank].merge({"p": int(draft.p), "v": int(draft.v), "c": int(draft.c), "n": String(draft.n).strip_edges()}, true)
	Son.play("ui_valider", -4.0)
	DisplayServer.virtual_keyboard_hide()
	close()
	adopted.emit()
