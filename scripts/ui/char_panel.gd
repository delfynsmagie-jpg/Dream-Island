class_name CharPanel
extends Panneau
## L'atelier de la parade : on choisit son char, sa couleur, ce qui le décore, son klaxon et ses confettis. Tout est prêté, rien ne se paie.

const LIGNES := [["Char", "voiture"], ["Couleur", "palette"], ["Devant", "fleur"], ["Dessus", "ballon"], ["Côtés", "drapeau"], ["Klaxon", "sifflet"], ["Confettis", "joie"]]

var main_: Main
var deco: Array = []

var _view: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _char: Char
var _rows: Array[Control] = []
var _names: Array[Label] = []
var _ok: Bouton
var _any: Bouton
var _sc: ScrollContainer
var _list: VBoxContainer
var _turn := 0.55
var _held := 0.0
var _t := 0.0


func _init(m: Main = null) -> void:
	super("Mon char", Vector2(1240, 690))
	main_ = m
	deco = Char.mine()


func _build() -> void:
	_view = SubViewportContainer.new()
	_view.name = "Apercu"
	_view.stretch = true
	_view.gui_input.connect(_spin)
	body.add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	_cam.position = Vector3(0, 2.5, 8.4)
	_cam.look_at_from_position(_cam.position, Vector3(0, 1.10, 0))
	var round_ := ShaderMaterial.new()
	round_.shader = preload("res://shaders/coins_ronds.gdshader")
	_view.material = round_
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a9dbf5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#eee8ff")
	env.environment.ambient_light_energy = 0.9
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.7
	sun.rotation_degrees = Vector3(-42, 36, 0)
	_vp.add_child(sun)
	_char = Char.new()
	_vp.add_child(_char)
	_char.paint(deco)
	if main_:
		var v := Avatar.new()
		_vp.add_child(v)
		v.apply_look(main_.player.avatar.look.duplicate(true))
		_vp.remove_child(v)
		_char.seat(v)
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_sc.add_child(_list)
	for k in LIGNES.size():
		_row(k)
	_any = Bouton.pill("Au hasard", Style.SABLE, "hasard", 25)
	_any.name = "Hasard"
	_any.ink = Style.NUIT
	_any.pressed.connect(func() -> void:
		var g := RandomNumberGenerator.new()
		g.randomize()
		deco = Char.draw(g)
		_show())
	body.add_child(_any)
	_ok = Bouton.pill("C'est parfait", Style.MENTHE, "valider", 28)
	_ok.name = "Garder"
	_ok.pressed.connect(func() -> void:
		Char.keep(deco)
		close())
	body.add_child(_ok)
	_show()


func _row(k: int) -> void:
	var r := Control.new()
	r.name = LIGNES[k][0]
	r.custom_minimum_size = Vector2(400, 66)
	r.draw.connect(func() -> void:
		r.draw_style_box(Style.box(Color.WHITE, 24, 0, 0, 3, Color(Style.SABLE, 0.95)), Rect2(Vector2.ZERO, r.size))
		r.draw_texture_rect(Style.icon(LIGNES[k][1]), Rect2(16, r.size.y * 0.5 - 17, 34, 34), false, Style.LAVANDE)
		if k == 1:
			for j in 3:
				r.draw_circle(Vector2(256.0 + j * 26.0, r.size.y * 0.5), 12.0, Color(Style.NUIT, 0.22), true, -1.0, true)
				r.draw_circle(Vector2(256.0 + j * 26.0, r.size.y * 0.5), 10.5, Char.COULEURS[deco[1]][1 + j], true, -1.0, true))
	_list.add_child(r)
	_rows.append(r)
	var t := Style.label(LIGNES[k][0], 23, Style.NUIT_DOUX, Style.F_FORT)
	t.name = "Titre"
	t.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(t)
	var n := Style.label("", 24, Style.NUIT, Style.F_TITRE)
	n.name = "Nom"
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.clip_text = true
	r.add_child(n)
	_names.append(n)
	for s: int in [-1, 1]:
		var b := Bouton.disc("fleche_g" if s < 0 else "fleche_d", 54, Style.LAVANDE)
		b.name = "Avant" if s < 0 else "Apres"
		b.pressed.connect(_change.bind(k, s))
		r.add_child(b)


func _change(k: int, s: int) -> void:
	deco[k] = posmod(int(deco[k]) + s, int(Char.sizes()[k]))
	if k == 5:
		Son.play(Char.KLAXONS[deco[5]][0], -4.0)
	else:
		Son.ui()
	_show()


func _show() -> void:
	_char.paint(deco)
	var words := [Char.FORMES[deco[0]].nom, Char.COULEURS[deco[1]][0], Char.DEVANT[deco[2]][1], Char.DESSUS[deco[3]][1], Char.COTES[deco[4]][1], Char.KLAXONS[deco[5]][1], Char.CONFETTIS[deco[6]][1]]
	for k in _names.size():
		_names[k].text = words[k]
		_rows[k].queue_redraw()
	_layout()


func _spin(e: InputEvent) -> void:
	if e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += e.relative.x * 0.011
		_held = 3.0
		_view.accept_event()


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_held = maxf(0.0, _held - delta)
	if _held <= 0.0:
		_turn += delta * 0.45
	if _char:
		_char.rotation.y = _turn
		_char.roll(delta)


func _layout() -> void:
	super()
	if _ok == null or _view == null:
		return
	var w := body.size.x * 0.52
	_view.position = Vector2.ZERO
	_view.size = Vector2(w, body.size.y)
	(_view.material as ShaderMaterial).set_shader_parameter("taille", _view.size)
	var x := w + 26.0
	var r := body.size.x - x
	_sc.position = Vector2(x, 0)
	_sc.size = Vector2(r, body.size.y - 92.0)
	for k in _rows.size():
		var q := _rows[k]
		q.custom_minimum_size = Vector2(r - 14.0, maxf(66.0, Style.ts(23) + 34.0))
		var h := q.custom_minimum_size.y
		var t: Label = q.get_node("Titre")
		t.position = Vector2(62, 0)
		t.size = Vector2(130, h)
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var b: Bouton = q.get_node("Apres")
		var a: Bouton = q.get_node("Avant")
		for o: Bouton in [a, b]:
			o.size = Vector2(54, 54)
		b.position = Vector2(r - 14.0 - 62.0, h * 0.5 - 27.0)
		a.position = Vector2(178, h * 0.5 - 27.0)
		var n: Label = q.get_node("Nom")
		var free := 82.0 if k == 1 else 0.0      # la couleur se montre aussi en trois pastilles
		n.position = Vector2(236.0 + free, 0)
		n.size = Vector2(b.position.x - 240.0 - free, h)
		# un nom long s'écrit un peu plus petit, il n'est jamais coupé
		var px := Style.ts(24)
		while px > 14 and Style.F_TITRE.get_string_size(Langue.t(n.text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > n.size.x:
			px -= 1
		n.add_theme_font_size_override("font_size", px)
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_any.size = _any.custom_minimum_size
	_any.position = Vector2(x, body.size.y - _any.size.y)
	_ok.size = _ok.custom_minimum_size
	_ok.position = Vector2(body.size.x - _ok.size.x, body.size.y - _ok.size.y)
