class_name Titre
extends Control
## Écran titre : logo, continuer, nouvelle partie, réglages.

signal start_new
signal resume
signal settings
signal tongue                        ## choisir sa langue
signal local
signal showcase

var _logo: TextureRect
var _box: VBoxContainer
var _gear: Bouton
var _globe: Bouton
var _ver: Label
var _new: Bouton                     ## une version plus récente existe
var _talk: Bouton                    ## le Discord du jeu
var _done: Bouton                    ## l'île terminée, pour le créateur seulement
var _taps: Array[int] = []
var _open := 0.0
var _want := true
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/identite/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_logo)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_box)
	if Jeu.has_save:
		var c := Bouton.pill("Solo  ·  %s, jour %d" % [Jeu.state.name, int(Jeu.state.day)], Style.CORAIL, "ile" if ResourceLoader.exists("res://assets/icons/ile.png") else "soleil", 34)
		c.name = "Continuer"
		c.sound = "ui_valider"
		c.pressed.connect(func() -> void: _leave(resume))
		_add(c)
	var n := Bouton.pill("Nouvelle partie", Style.CORAIL if not Jeu.has_save else Style.LAVANDE, "etoile", 34 if not Jeu.has_save else 28)
	n.name = "Nouvelle"
	n.sound = "ui_valider"
	n.pressed.connect(_ask_new)
	var l := Bouton.pill("Multijoueur", Style.MENTHE, "amis", 28)
	l.name = "Local"
	l.sound = "ui_ouvrir"
	l.pressed.connect(func() -> void: local.emit())
	if Jeu.has_save:
		# deux boutons de même rang côte à côte : la colonne ne recouvre jamais le logo
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		h.add_child(n)
		h.add_child(l)
		_box.add_child(h)
	else:
		_add(n)
		_add(l)
	_gear = Bouton.disc("reglages", 88)
	_gear.sound = "ui_ouvrir"
	_gear.pressed.connect(func() -> void: settings.emit())
	add_child(_gear)
	if Langue.ready_ones().size() > 1:
		_globe = Bouton.disc("globe_net", 88)
		_globe.name = "Langue"
		_globe.sound = "ui_ouvrir"
		_globe.pressed.connect(func() -> void: tongue.emit())
		add_child(_globe)
	_ver = Style.label("Version %s" % ProjectSettings.get_setting("application/config/version"), 20, Color(1, 1, 1, 0.85), Style.F_FORT)
	_ver.add_theme_color_override("font_outline_color", Color(0.18, 0.14, 0.36, 0.55))
	_ver.add_theme_constant_override("outline_size", 6)
	_ver.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_ver.mouse_filter = MOUSE_FILTER_STOP
	_ver.gui_input.connect(_on_version)
	add_child(_ver)
	if Settings.get_v("createur"):
		_add_showcase()
	_new = Bouton.pill("Nouvelle version", Style.MENTHE, "telecharger", 25)
	_new.name = "NouvelleVersion"
	_new.sound = "ui_ouvrir"
	_new.visible = false
	_new.pressed.connect(_offer)
	add_child(_new)
	if Communaute.shown():
		_talk = Communaute.button(self, 24)
		add_child(_talk)
	resized.connect(_layout)
	_layout()
	_tell_version()
	var m := MiseAJour.new()
	add_child(m)
	if m.due():
		m.answered.connect(func(_ok: bool) -> void: _tell_version())
		m.ask()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _ver != null:
		_layout.call_deferred()


func _add_showcase() -> void:
	_done = Bouton.pill("Île terminée", Style.LAVANDE, "eclat", 24)
	_done.name = "IleTerminee"
	_done.sound = "ui_valider"
	_done.pressed.connect(func() -> void: _leave(showcase))
	add_child(_done)


func _on_version(e: InputEvent) -> void:
	## Cinq touchers sur le numéro de version : le créateur du jeu donne son code, une seule fois par téléphone.
	if not (e is InputEventMouseButton and e.is_pressed()) or Settings.get_v("createur"):
		return
	var now := Time.get_ticks_msec()
	_taps = _taps.filter(func(t: int) -> bool: return now - t < 4000)
	_taps.append(now)
	if _taps.size() < 5:
		return
	_taps.clear()
	var p := SaisiePanel.new("Code du créateur", "", "Ton code", 12)
	p.check = func(t: String) -> String: return "" if Vitrine.opens(t) else "Ce n'est pas le bon code"
	p.written.connect(func(_t: String) -> void:
		Settings.set_v("createur", true)
		_add_showcase()
		_layout())
	add_child(p)


func _tell_version() -> void:
	var v := MiseAJour.known()
	_new.visible = v != ""
	if v != "":
		_new.set_text("Version %s disponible" % MiseAJour.short(v))
		_layout.call_deferred()


func tell_news() -> void:
	## Une fois le voile levé et le logo en place, on dit ce qui a changé.
	await get_tree().create_timer(1.6).timeout
	if _want and is_inside_tree():
		add_child(NeufPanel.new())


func advise() -> void:
	## Une seule fois : si ce téléphone mérite mieux, ou peine, que la qualité « Normal », on le propose. Rien n'est changé sans un oui.
	Settings.set_v("conseil_vu", true)
	var best := Appareil.best()
	if best == int(Settings.get_v("quality")):
		return
	await get_tree().create_timer(1.6).timeout
	if not _want or not is_inside_tree():
		return
	var name_: String = Settings.QUALITY_NAMES[best]
	var q := Question.new("Ton téléphone est costaud !" if best == 2 else "Pour un jeu bien fluide", "La qualité « %s » lui irait bien. %s Tu peux changer quand tu veux dans les réglages." % [name_, "L'image est plus belle." if best == 2 else "Le jeu sera plus fluide et ménagera ta batterie."], "Passer en %s" % name_, "Rester en %s" % Settings.QUALITY_NAMES[int(Settings.get_v("quality"))])
	q.answered.connect(func(yes: bool) -> void:
		if yes:
			Settings.set_v("quality", best))
	add_child(q)


func _offer() -> void:
	## Rien ne se supprime : la nouvelle version prend la place de l'ancienne, la partie reste.
	var p := Question.new("Une nouvelle version est prête", "Elle s'installe par-dessus celle-ci, sans rien supprimer : ta partie reste en place. Le fichier arrive par ton navigateur ; touche-le ensuite pour l'installer.", "Télécharger", "Plus tard")
	p.answered.connect(func(ok: bool) -> void:
		if ok:
			ReglagesPanel.with_code(self, MiseAJour.open_download))
	add_child(p)


func _add(b: Bouton) -> void:
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(b)


func _layout() -> void:
	var m := Style.safe_margins(self)
	# le logo est rond : il se place au milieu de la colonne des boutons, qui est plus large que lui
	var bh := _box.get_combined_minimum_size().y
	var col := maxf(_box.get_combined_minimum_size().x, size.x * 0.40)
	var cx := m.x + 24.0 + col * 0.5
	var d := minf(minf(size.y * 0.62, col), size.y - m.y * 0.5 - m.w - bh - 44.0)
	_logo.size = Vector2(d, d)
	_logo.position = Vector2(cx - d * 0.5, maxf(size.y * 0.028, m.y * 0.5))
	_logo.pivot_offset = _logo.size * 0.5
	var top := _logo.position.y + _logo.size.y
	_box.size = Vector2(col, bh)
	_box.position = Vector2(cx - col * 0.5, minf(top + maxf(0.0, (size.y - m.w - 24.0 - top - bh) * 0.5), size.y - m.w - 24.0 - bh))
	_gear.position = Vector2(size.x - m.z - 88, m.y)
	if _globe:
		_globe.position = _gear.position + Vector2(0, 104)
	_ver.size = Vector2(230, 70)         # plus haut que le texte : cinq touchers de suite tombent juste
	_ver.position = Vector2(m.x, size.y - m.w + 4 - _ver.size.y)
	if _done:
		_done.size = _done.custom_minimum_size
		_done.position = Vector2(size.x - m.z - _done.size.x, size.y - m.w - _done.size.y)
	if _talk:
		_talk.size = _talk.custom_minimum_size
		_talk.position = Vector2(size.x - m.z - _talk.size.x, size.y - m.w - _talk.size.y - (_done.size.y + 12.0 if _done else 0.0))
	_new.size = _new.custom_minimum_size
	_new.position = Vector2(_gear.position.x - 18.0 - _new.size.x, m.y + (88.0 - _new.size.y) * 0.5)


func _ask_new() -> void:
	if not Jeu.has_save:
		_leave(start_new)
		return
	var p := Question.new("Commencer un nouveau rêve ?", "La partie solo de %s sera remplacée quand tu auras créé ton personnage. Tes parties à plusieurs, elles, ne bougent pas." % Jeu.state.name, "Nouveau rêve", "Annuler")
	p.answered.connect(func(ok: bool) -> void:
		if ok:
			_leave(start_new))
	add_child(p)


func _leave(sig: Signal) -> void:
	if not _want:
		return
	_want = false
	mouse_filter = MOUSE_FILTER_IGNORE
	sig.emit()


func _process(delta: float) -> void:
	_t += delta
	_open = move_toward(_open, 1.0 if _want else 0.0, delta * (1.4 if _want else 3.0))
	modulate.a = _open
	var e := 1.0 - pow(1.0 - _open, 3.0)
	_logo.scale = Vector2.ONE * (lerpf(0.86, 1.0, e) + sin(_t * 1.1) * 0.006)
	_logo.rotation = sin(_t * 0.7) * 0.006
	if not _want and _open <= 0.0:
		queue_free()
