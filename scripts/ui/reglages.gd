class_name ReglagesPanel
extends Panneau
## Tous les réglages : graphismes, son, commandes, confort, partie.

signal quit_to_title
signal erase_all

const TABS := ["Graphismes", "Son", "Commandes", "Confort", "Partie"]

var in_game := true

var _tabs: VBoxContainer
var _sc: ScrollContainer
var _list: VBoxContainer
var _tab := 0
var _erase_armed := false


func _init(playing := true) -> void:
	super("Réglages", Vector2(1160, 650))
	in_game = playing


func _build() -> void:
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 10)
	body.add_child(_tabs)
	for i in TABS.size():
		var b := Bouton.pill(TABS[i], Color("#ece3f4"), "", 25)
		b.ink = Style.NUIT
		b.custom_minimum_size = Vector2(230, 72)
		b.pressed.connect(func() -> void: _select(i))
		_tabs.add_child(b)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	_select(0)


func _layout() -> void:
	super()
	if _sc:
		_sc.position = Vector2(262, 0)
		_sc.size = Vector2(body.size.x - 262, body.size.y)


func _select(i: int) -> void:
	_tab = i
	_erase_armed = false
	for k in _tabs.get_child_count():
		var b: Bouton = _tabs.get_child(k)
		b.color = Style.CORAIL if k == i else Color("#ece3f4")
		b.ink = Color.WHITE if k == i else Style.NUIT
		b.queue_redraw()
	_sc.scroll_vertical = 0
	_fill()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	match _tab:
		0:
			_choice("Qualité", "quality", Settings.QUALITY_NAMES, [0, 1, 2, 3], "Si le jeu saccade ou chauffe, descends d'un cran.")
			_choice("Images par seconde", "fps", ["30", "60"], [30, 60])
			_switch("Ombres", "shadows")
			_switch("Effets (pétales, lucioles…)", "effects")
			_switch("Afficher les images par seconde", "show_fps")
		1:
			_slider("Volume général", "vol_master")
			_slider("Musique", "vol_music")
			_slider("Ambiance", "vol_amb")
			_slider("Bruitages et voix", "vol_sfx")
		2:
			_choice("Déplacement", "control", ["Les deux", "Joystick", "Toucher"], [0, 1, 2], "« Toucher » : appuie sur le sol pour y aller.")
			_slider("Vitesse de la caméra", "cam_speed", 0.4, 2.0)
			_switch("Inverser la caméra (haut / bas)", "cam_invert")
			_switch("Mode gaucher", "left_handed")
			_switch("Vibrations", "vibration")
		3:
			_choice("Taille du texte", "text_scale", ["Normale", "Grande", "Très grande"], [1.0, 1.15, 1.3])
			_switch("Réduire les mouvements de caméra", "reduce_motion")
			_switch("Pêche et filet simplifiés", "easy")
			_choice("Horloge", "clock_real", ["Temps du jeu", "Heure réelle"], [false, true], "Temps du jeu : une journée dure 24 minutes. Heure réelle : l'île suit ta montre.")
			_text("Langue : français. D'autres langues viendront plus tard.")
		4:
			_text("Ta partie s'enregistre toute seule sur ce téléphone, toutes les minutes et quand tu quittes.")
			if in_game:
				var b := Bouton.pill("Retour à l'écran titre", Style.LAVANDE, "maison", 26)
				b.pressed.connect(func() -> void: quit_to_title.emit())
				_list.add_child(b)
			if Jeu.has_save:
				var d := Bouton.pill("Effacer la partie", Color("#d86a6a"), "", 26)
				d.pressed.connect(func() -> void:
					if _erase_armed:
						erase_all.emit()
					else:
						_erase_armed = true
						d.set_text("Toucher encore pour tout effacer")
						Son.play("refus", -6.0))
				_list.add_child(d)
			_text("%s, version %s. Ni compte, ni publicité, ni achat. Le multijoueur local relie les téléphones entre eux, sans passer par internet.\nPolices Fredoka et Nunito (licence OFL). Moteur Godot (licence MIT)." % [Style.game_name(), ProjectSettings.get_setting("application/config/version")])


func _text(t: String) -> void:
	var l := Style.label(t, 22, Style.NUIT_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(l)


func _choice(t: String, key: String, names: Array, vals: Array, help := "") -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(Style.label(t, 26, Style.NUIT, Style.F_SOUS))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 8)
	for i in names.size():
		var b := Bouton.pill(names[i], Style.MENTHE, "", 24)
		var on: bool = Settings.get_v(key) == vals[i]
		b.color = Style.MENTHE if on else Color("#e9e2d3")
		b.ink = Color.WHITE if on else Style.NUIT
		b.pressed.connect(func() -> void:
			if key == "quality":
				Settings.set_v("quality_auto", false)
			Settings.set_v(key, vals[i])
			_refill())
		h.add_child(b)
	v.add_child(h)
	_list.add_child(v)
	if help != "":
		_text(help)


func _refill() -> void:
	var y := _sc.scroll_vertical
	_fill()
	await get_tree().process_frame
	_sc.scroll_vertical = y


func _switch(t: String, key: String) -> void:
	var c := Interrupteur.new(t, bool(Settings.get_v(key)))
	c.toggled.connect(func(v: bool) -> void: Settings.set_v(key, v))
	_list.add_child(c)


func _slider(t: String, key: String, a := 0.0, b := 1.0) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(Style.label(t, 26, Style.NUIT, Style.F_SOUS))
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = 0.05
	s.value = float(Settings.get_v(key))
	s.custom_minimum_size = Vector2(420, 60)
	s.scrollable = false
	s.value_changed.connect(func(x: float) -> void: Settings.set_v(key, x))
	v.add_child(s)
	_list.add_child(v)
