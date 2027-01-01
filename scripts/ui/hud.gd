class_name Hud
extends Control
## Interface de jeu : joystick flottant, action, menu, heure, messages. Tout s'efface pendant les dialogues.

signal action_pressed
signal action_touched                ## le doigt se pose sur le grand bouton
signal ride_pressed(id: String)
signal second_pressed(kind: String)
signal open_build
signal jump_pressed
signal call_pressed
signal emote(name: String)
signal emotes_shown
signal duo(kind: String)
signal open_bag
signal open_settings
signal open_map
signal open_book
signal open_quests
signal open_friends
signal open_chat
signal open_phone
signal guide_pressed
signal tapped(pos: Vector2)
signal cam_drag(rel: Vector2)

const EMOTES := [["wave", "salut"], ["dance", "danse"], ["happy", "joie"], ["surprise", "surprise"], ["sit_ground", "assis"], ["think", "pensif"]]
const JOY_R := 92.0

var stick := Vector2.ZERO
var active := true

var _joy_finger := -1
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _cam_touches := {}
var _tap := {}
var _joy: Control
var _act: Bouton
var _act_label: PanelContainer
var _act_row: HBoxContainer          ## le libellé, puis ce que l'action va donner
var _act_text: Label
var _jump: Bouton
var _emo: Bouton
var legend := false                  ## on porte une tenue légendaire : elle a son geste
var _wonder: Bouton
var _emo_panel: Control
var _duo_row: VBoxContainer          ## les gestes à deux, avec celui ou celle qui est tout près
var _duo_name: Label
var _bag: Bouton
var _gear: Bouton
var _build: Bouton
var _more: Array[Bouton] = []        ## actions secondaires, au-dessus de l'action principale
var _acting := false                 ## une action est proposée
var more_of: Interactable            ## ce à quoi ces actions-là se rapportent
var _late := []                      ## [liste, pour quoi] qui attend que le doigt se relève
var _purse: PanelContainer
var gauges: Jauges                   ## faim et soif
var _songes: Label
var _level: Control
var _shown_songes := -1.0
var _map: Bouton
var _book: Bouton                    ## carnet : collections, histoires, calendrier, profil…
var _clock: PanelContainer
var _clock_icon: TextureRect
var _clock_text: Label
var _day_text: Label
var _ride: Bouton
var _call: Bouton                    ## siffler son bateau, resté loin d'ici
var _ride_panel: PanelContainer
var _ride_box: HBoxContainer
var _riding := false
var _toasts: VBoxContainer
var banner: Annonce                  ## bandeau des nouvelles : les petits messages lui laissent la place
var _hint: PanelContainer
var _hint_text: Label
var goal: Suivi                      ## l'étape en cours et ce qu'il manque ; on le touche pour ouvrir les quêtes
var _fps: Label
var _friends: Bouton                 ## joueurs présents, pendant une partie à plusieurs
var _chat: Bouton
var _phone: Bouton                   ## le téléphone : messages, nouveautés, codes…
var _lead: Bouton                    ## « Me guider », à côté du rappel de la quête
var _lead_text: Label
var finger: Doigt                    ## montre un bouton, quand une quête se fait à l'écran
var bare := false                    ## pendant un jeu : voir « set_bare »
var _show := 1.0
var _time := 0.0
var _mouse_look := false
var _sky_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_joy = Control.new()
	_joy.mouse_filter = MOUSE_FILTER_IGNORE
	_joy.draw.connect(_draw_joy)
	add_child(_joy)
	_act = Bouton.disc("main", 136, Style.CORAIL, Color.WHITE)
	_act.pressed.connect(func() -> void: action_pressed.emit())
	_act.touched.connect(func() -> void: action_touched.emit())
	_act.silent = true
	add_child(_act)
	_act_label = PanelContainer.new()
	_act_label.add_theme_stylebox_override("panel", Style.box(Color(Style.NUIT, 0.80), 18, 10, 0))
	_act_label.mouse_filter = MOUSE_FILTER_IGNORE
	_act_text = Style.label("", 24, Color.WHITE, Style.F_SOUS)
	_act_row = HBoxContainer.new()
	_act_row.add_theme_constant_override("separation", 6)
	_act_row.mouse_filter = MOUSE_FILTER_IGNORE
	_act_row.add_child(_act_text)
	_act_label.add_child(_act_row)
	add_child(_act_label)
	_jump = Bouton.disc("saut", 88, Style.CIEL, Color.WHITE)
	_jump.silent = true
	_jump.pressed.connect(func() -> void: jump_pressed.emit())
	add_child(_jump)
	_ride = Bouton.disc("velo", 88, Style.MENTHE, Color.WHITE)
	_ride.silent = true
	_ride.visible = false
	_ride.pressed.connect(_tap_ride)
	add_child(_ride)
	_call = Bouton.disc("sifflet", 88, Style.LAVANDE, Color.WHITE)
	_call.silent = true
	_call.visible = false
	_call.pressed.connect(func() -> void: call_pressed.emit())
	add_child(_call)
	_emo = Bouton.disc("emote", 88, Style.SOLEIL, Color.WHITE)
	_emo.pressed.connect(func() -> void: _toggle_emotes(not _emo_panel.visible))
	add_child(_emo)
	_bag = Bouton.disc("sac_dos", 88)
	_bag.sound = "ui_ouvrir"
	_bag.pressed.connect(func() -> void: open_bag.emit())
	add_child(_bag)
	_map = Bouton.disc("carte", 88)
	_map.sound = "ui_ouvrir"
	_map.pressed.connect(func() -> void: open_map.emit())
	add_child(_map)
	_book = Bouton.disc("carnet", 88)
	_book.sound = "ui_ouvrir"
	_book.pressed.connect(func() -> void: open_book.emit())
	add_child(_book)
	_gear = Bouton.disc("reglages", 88)
	_gear.sound = "ui_ouvrir"
	_gear.pressed.connect(func() -> void: open_settings.emit())
	add_child(_gear)
	_build = Bouton.disc("construire", 88)
	_build.sound = "ui_ouvrir"
	_build.pressed.connect(func() -> void: open_build.emit())
	add_child(_build)
	_friends = Bouton.disc("amis", 76, Style.LAVANDE, Color.WHITE)
	_friends.sound = "ui_ouvrir"
	_friends.pressed.connect(func() -> void: open_friends.emit())
	_friends.visible = false
	add_child(_friends)
	_chat = Bouton.disc("parler", 76, Style.MENTHE, Color.WHITE)
	_chat.sound = "ui_ouvrir"
	_chat.pressed.connect(func() -> void: open_chat.emit())
	_chat.visible = false
	add_child(_chat)
	_phone = Bouton.disc("telephone", 76, Style.CIEL, Color.WHITE)
	_phone.silent = true
	_phone.pressed.connect(func() -> void: open_phone.emit())
	_phone.visible = false
	add_child(_phone)
	_build_emotes()
	_build_clock()
	_build_purse()
	gauges = Jauges.new()
	add_child(gauges)
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 8)
	add_child(_toasts)
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.95), 26, 16, 10))
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_hint_text = Style.label("", 26)
	_hint_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_child(_hint_text)
	_hint.modulate.a = 0.0
	add_child(_hint)
	goal = Suivi.new()
	goal.name = "Suivi"
	goal.pressed.connect(func() -> void: open_quests.emit())
	add_child(goal)
	_lead = Bouton.disc("guide", 68, Style.MENTHE, Color.WHITE)
	_lead.silent = true
	_lead.visible = false
	_lead.pressed.connect(func() -> void: guide_pressed.emit())
	add_child(_lead)
	_lead_text = Style.label("", 18, Color.WHITE, Style.F_FORT)
	_lead_text.add_theme_color_override("font_outline_color", Color(0.12, 0.10, 0.24, 0.85))
	_lead_text.add_theme_constant_override("outline_size", 8)
	_lead_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lead_text.mouse_filter = MOUSE_FILTER_IGNORE
	_lead_text.visible = false
	add_child(_lead_text)
	finger = Doigt.new()
	add_child(finger)
	_fps = Style.label("", 20, Color.WHITE, Style.F_FORT)
	_fps.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_fps.add_theme_constant_override("outline_size", 6)
	_fps.visible = false
	add_child(_fps)
	resized.connect(_layout)
	Settings.changed.connect(func(_k: String) -> void: _layout())
	_layout()
	set_action(null)


func set_session(players: int) -> void:
	## Partie à plusieurs : deux boutons de plus, sous le menu. 0 quand on joue seul.
	_friends.visible = players > 0
	_friends.badge = players
	_friends.queue_redraw()
	_chat.visible = players > 1


func set_new(n: int) -> void:
	## Pastille rouge sur le carnet, devant l'icône, avec le nombre de choses à y voir.
	if n != _book.badge:
		_book.badge = n
		_book.queue_redraw()


func set_phone(n: int) -> void:
	## Pastille rouge sur le téléphone.
	if n != _phone.badge:
		_phone.badge = n
		_phone.queue_redraw()


func show_phone(on: bool) -> void:
	if on != _phone.visible:
		_phone.visible = on
		_layout()


func point_at(which: String) -> bool:
	## Montre du doigt le bouton qu'il faut toucher. Faux s'il n'est pas à l'écran.
	var b: Control = {"construire": _build, "telephone": _phone, "emote": _emo, "vehicule": _ride, "carnet": _book, "sac": _bag, "carte": _map, "jauges": gauges}.get(which)
	if b == null or not b.is_visible_in_tree():
		return false
	finger.show_on(b)
	return true


func show_guide(can: bool, on: bool, far: float, how := false, to := "") -> void:
	## « Me guider », à côté de la quête suivie ; allumé, il dit combien de pas il reste. Une quête qui se fait n'importe où demande plutôt
	## « Comment ? » : le bouton explique, et montre où toucher. « to » : l'endroit que l'on a choisi au grand panneau.
	var seen := (can or how) and (goal.visible and goal.enabled or to != "" and can)
	_lead.visible = seen
	_lead_text.visible = seen
	if not seen:
		return
	var t := "Comment ?" if not can else ("%d m" % maxi(1, roundi(far)) if on and far > 0.0 else ("Me guider" if not on else ""))
	if to != "" and can:
		t = "%s, %d m" % [Langue.t(to), maxi(1, roundi(far))]
	if _lead_text.text != t:
		_lead_text.text = t
	var col: Color = Style.CIEL if to != "" and can else Style.LAVANDE if not can else (Style.SOLEIL.darkened(0.05) if on else Style.MENTHE)
	if _lead.color != col:
		_lead.color = col
		_lead.queue_redraw()
	_place_lead()


func _place_lead() -> void:
	_lead.position = Vector2(goal.position.x + goal.size.x + 14.0, goal.position.y + 2.0)
	_lead_text.reset_size()
	_lead_text.position = Vector2(_lead.position.x + _lead.size.x * 0.5 - _lead_text.size.x * 0.5, _lead.position.y + _lead.size.y + 2.0).max(Vector2(goal.position.x + goal.size.x + 6.0, 0.0))


func _build_emotes() -> void:
	_emo_panel = PanelContainer.new()
	_emo_panel.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.96), 34, 14, 12))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for e in EMOTES:
		var b := Bouton.disc(e[1], 82, Style.SOLEIL.lerp(Style.PECHE, 0.4), Color.WHITE)
		b.pressed.connect(func() -> void:
			_toggle_emotes(false)
			emote.emit(e[0]))
		g.add_child(b)
	_wonder = Bouton.disc("eclat", 82, Color("#efa02e"), Color.WHITE)      # le geste des tenues légendaires : il ne se montre qu'avec l'une d'elles
	_wonder.name = "Merveille"
	_wonder.pressed.connect(func() -> void:
		_toggle_emotes(false)
		emote.emit("merveille"))
	g.add_child(_wonder)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(g)
	# à deux : cette rangée n'apparaît que si quelqu'un est tout près
	_duo_row = VBoxContainer.new()
	_duo_row.add_theme_constant_override("separation", 6)
	_duo_name = Style.label("", 20, Style.NUIT_DOUX, Style.F_FORT)
	_duo_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_duo_row.add_child(_duo_name)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	for k: String in Duos.TOUS:
		var d := Bouton.disc(Duos.TOUS[k][1], 82, Style.ROSE, Color.WHITE)
		d.name = "Duo_" + k
		d.pressed.connect(func() -> void:
			_toggle_emotes(false)
			duo.emit(k))
		h.add_child(d)
	_duo_row.add_child(h)
	v.add_child(_duo_row)
	_emo_panel.add_child(v)
	_emo_panel.visible = false
	add_child(_emo_panel)
	_ride_panel = PanelContainer.new()
	_ride_panel.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.96), 34, 14, 12))
	_ride_box = HBoxContainer.new()
	_ride_box.add_theme_constant_override("separation", 12)
	_ride_panel.add_child(_ride_box)
	_ride_panel.visible = false
	add_child(_ride_panel)
	_emo_panel.visibility_changed.connect(_tuck)
	_ride_panel.visibility_changed.connect(_tuck)


func show_duos(who: Dictionary) -> void:
	## « À deux, avec Léa » : la rangée du bas, si quelqu'un est là.
	_duo_row.visible = not who.is_empty()
	if not who.is_empty():
		_duo_name.text = "À deux, avec %s" % who.nom


func set_ride(id: String, riding: bool) -> void:
	## Bouton du véhicule : absent tant que l'on n'en possède pas, corail quand on roule.
	_ride.visible = id != ""
	if id == "":
		_ride_panel.visible = false
		return
	_ride.icon = Style.icon(id)
	_ride.color = Style.CORAIL if riding else Style.MENTHE
	_riding = riding
	_ride.queue_redraw()
	_layout()


func _tap_ride() -> void:
	## Un seul véhicule : on monte tout de suite. Plusieurs : petit choix, comme pour les gestes.
	var mine := Vehicules.owned()
	if _riding or mine.size() < 2:
		ride_pressed.emit("")
		return
	for c in _ride_box.get_children():
		_ride_box.remove_child(c)
		c.queue_free()
	for id: String in mine:
		var b := Bouton.disc(id, 82, Style.LAVANDE if id == Vehicules.current() else Style.MENTHE, Color.WHITE)
		b.silent = true
		b.pressed.connect(func() -> void:
			_ride_panel.visible = false
			ride_pressed.emit(id))
		_ride_box.add_child(b)
	_ride_panel.visible = not _ride_panel.visible
	_emo_panel.visible = false
	_layout()


func _toggle_emotes(on: bool) -> void:
	if on:
		_ride_panel.visible = false
		_wonder.visible = legend
		emotes_shown.emit()
		_emo_panel.reset_size()
	_emo_panel.visible = on
	_layout()


func _build_clock() -> void:
	_clock = PanelContainer.new()
	_clock.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.94), 30, 10, 8))
	_clock.mouse_filter = MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	_clock_icon = TextureRect.new()
	_clock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock_icon.custom_minimum_size = Vector2(44, 44)
	_clock_icon.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(_clock_icon)
	_clock_text = Style.title("8:00", 30)
	h.add_child(_clock_text)
	_day_text = Style.label("Jour 1", 21, Style.NUIT_DOUX, Style.F_FORT)
	_day_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_day_text)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(4, 0)
	h.add_child(pad)
	_clock.add_child(h)
	add_child(_clock)


func _build_purse() -> void:
	## Niveau de l'île (étoile entourée de sa progression) et songes.
	_purse = PanelContainer.new()
	_purse.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.94), 30, 10, 8))
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	_level = Control.new()
	_level.custom_minimum_size = Vector2(44, 44)
	_level.mouse_filter = MOUSE_FILTER_IGNORE
	_level.draw.connect(_draw_level)
	h.add_child(_level)
	var t := TextureRect.new()
	t.texture = Style.icon("songe")
	t.modulate = Color("#f7b531")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(38, 38)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(t)
	_songes = Style.title("0", 28)
	h.add_child(_songes)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(4, 0)
	h.add_child(pad)
	_purse.add_child(h)
	add_child(_purse)
	Jeu.eclats_changed.connect(func(_a: int, _b: int) -> void: _level.queue_redraw())


func _draw_level() -> void:
	var l := Jeu.level()
	var a := Jeu.threshold(l)
	var b := Jeu.threshold(l + 1)
	var k := clampf(float(int(Jeu.state.eclats) - a) / maxf(b - a, 1.0), 0.0, 1.0)
	var c := _level.size * 0.5
	_level.draw_arc(c, 20.0, 0, TAU, 48, Color(Style.NUIT, 0.13), 5.0, true)
	if k > 0.01:
		_level.draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + TAU * k, 48, Style.LAVANDE, 5.0, true)
	var s := str(l)
	var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_level.draw_string(Style.F_TITRE, c + Vector2(-w * 0.5, 8.5), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.NUIT)


func show_jump(on: bool) -> void:
	_jump.visible = on


func show_call(on: bool) -> void:
	## Le bateau attend ailleurs : on peut le siffler.
	if _call.visible != on:
		_call.visible = on
		_layout()


func show_leap(on: bool) -> void:
	## Le bouton de saut change de couleur quand la rivière d'en face est à portée.
	var c := Style.CORAIL if on else Style.CIEL
	if _jump.color != c:
		_jump.color = c
		_jump.queue_redraw()


func _layout() -> void:
	if not is_inside_tree():
		return
	var m := Style.safe_margins(self)
	var w := size.x
	var h := size.y
	var left: bool = Settings.get_v("left_handed")
	var ax := (m.x + 14.0) if left else (w - m.z - 136.0 - 14.0)
	var ay := h - m.w - 150.0
	_act.position = Vector2(ax, ay)
	_jump.position = Vector2(ax + (148.0 if left else -100.0), ay + 60.0)
	_emo.position = Vector2(ax + (100.0 if left else -52.0), ay - 48.0)
	_ride.position = Vector2(ax + (230.0 if left else -190.0), ay + 78.0)
	_call.position = Vector2(ax + (230.0 if left else -190.0) + ((92.0 if left else -92.0) if _ride.visible else 0.0), ay + (84.0 if _ride.visible else 78.0))
	_ride_panel.reset_size()
	# le choix des véhicules s'ouvre à côté des autres boutons, jamais dessus
	var rx := maxf(_ride.position.x, _emo.position.x + 100.0) if left else minf(_ride.position.x + 88.0, _emo.position.x - 12.0) - _ride_panel.size.x
	_ride_panel.position = Vector2(clampf(rx, m.x, w - m.z - _ride_panel.size.x), _ride.position.y - _ride_panel.size.y - 16.0)
	_emo_panel.reset_size()
	_emo_panel.position = Vector2(clampf(_emo.position.x - _emo_panel.size.x * 0.5 + 44.0, m.x, w - m.z - _emo_panel.size.x), _emo.position.y - _emo_panel.size.y - 16.0)
	_gear.position = Vector2(w - m.z - 88.0, m.y)
	_book.position = _gear.position - Vector2(100, 0)
	_map.position = _book.position - Vector2(100, 0)
	_bag.position = _map.position - Vector2(100, 0)
	_build.position = _bag.position - Vector2(100, 0)
	_phone.position = _gear.position + Vector2(12, 98)
	_friends.position = _phone.position - Vector2(90 if _phone.visible else 0, 0)
	_chat.position = _friends.position - Vector2(90, 0)
	_place_purse()
	_clock.position = Vector2(m.x, m.y)
	goal.refit()
	goal.position = Vector2(m.x, m.y + 78)
	_place_lead()
	_toasts.position = Vector2(m.x, _under_goal())
	_toasts.size = Vector2(420, 300)
	_fps.position = Vector2(m.x + 4, h - m.w - 26)
	_fps.visible = Settings.get_v("show_fps")
	_place_label()


func _place_label() -> void:
	_act_label.reset_size()
	var c := _act.position + _act.size * 0.5
	_act_label.position = Vector2(clampf(c.x - _act_label.size.x * 0.5, 8.0, size.x - _act_label.size.x - 8.0), _act.position.y - _act_label.size.y - 6.0)
	# un long libellé passe au-dessus du bouton des gestes
	if Rect2(_act_label.position, _act_label.size).intersects(Rect2(_emo.position, _emo.size).grow(4)):
		_act_label.position.y = _emo.position.y - _act_label.size.y - 8.0
	var y := _act_label.position.y if _acting else _act.position.y
	for b in _more:
		b.size = b.custom_minimum_size
		y -= b.size.y + 8.0
		b.position = Vector2(clampf(c.x - b.size.x * 0.5, 8.0, size.x - Style.safe_margins(self).z - b.size.x), y)


func _place_purse() -> void:
	_purse.reset_size()
	_purse.position = Vector2(_clock.position.x + _clock.size.x + 12.0, _clock.position.y)
	gauges.position = Vector2(_purse.position.x + _purse.size.x + 12.0, _clock.position.y)


func free_band() -> Vector2:
	## La place libre en haut de l'écran, entre les jauges et les boutons ronds : de quel x à quel x.
	var a := (gauges.position.x + gauges.size.x) if gauges.visible else (_purse.position.x + _purse.size.x)
	var b := size.x
	for n: Control in [_build, _bag, _map, _book, _gear]:
		if n.visible:
			b = minf(b, n.position.x)
	return Vector2(a, b)


func _touching() -> bool:
	return _more.any(func(b: Bouton) -> bool: return b._down)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _act_label != null:
		_resay.call_deferred()


func _resay() -> void:
	## Une autre langue : ce qui est déjà à l'écran reprend la taille de son nouveau texte.
	for b in _more:
		b.custom_minimum_size = Vector2(b._fit().x - 14.0, 64)
	_act_text.update_minimum_size()      # une étiquette change de texte sans prévenir le cadre qui l'entoure
	_place_label()


func _tuck() -> void:
	## La carte des gestes, ou celle des véhicules, s'ouvre par-dessus ce coin de l'écran : ce qu'elle couvrirait s'efface tant qu'elle est là.
	var open := _emo_panel != null and _emo_panel.visible or _ride_panel != null and _ride_panel.visible
	_act_label.visible = _acting and not open
	for b in _more:
		b.visible = not open


func _set_more(list: Array, of: Interactable = null) -> void:
	## Un bouton que l'on est en train de toucher ne disparaît pas sous le doigt : la nouvelle liste attend qu'il se relève.
	## Et un bouton toujours proposé reste le même, au lieu d'être refait à chaque fois que l'on bouge.
	if _touching():
		_late = [list, of]
		return
	_late = []
	more_of = of
	var old := {}
	for b in _more:
		old[b.get_meta("quoi")] = b
	_more.clear()
	for d: Array in list.slice(0, 3):
		var b: Bouton = old.get(d)
		if b != null:
			old.erase(d)
		else:
			b = Bouton.pill(d[1], Style.CIEL, d[2], 23)
			b.icon_size = 34.0
			b.custom_minimum_size = Vector2(b._fit().x - 14.0, 64)
			b.silent = true
			b.set_meta("quoi", d)
			b.pressed.connect(func() -> void: second_pressed.emit(d[0]))
			add_child(b)
			move_child(b, _act.get_index())
		_more.append(b)
	for b: Bouton in old.values():
		remove_child(b)
		b.queue_free()
	_tuck()


func say_empty() -> void:
	## Cet arbre n'a plus rien aujourd'hui : on le dit avant de le secouer.
	_act_text.text += " (plus rien)"
	_place_label()


func set_action(i: Interactable, gives: Array[String] = []) -> void:
	## gives : objets que l'action fera tomber, montrés à côté du libellé.
	var on := i != null
	_act.icon = Style.icon(i.icon if on else "main")
	_act.color = {"parler": Style.LAVANDE, "arbre": Style.MENTHE, "porte": Style.PECHE.darkened(0.05), "etoile": Style.SOLEIL.darkened(0.04)}.get(i.icon, Style.CORAIL) if on else Color("#d9d2e6")
	_act.enabled = on
	_act.queue_redraw()
	_acting = on
	_set_more(i.extra if on else [], i)
	while _act_row.get_child_count() > 1:
		var old := _act_row.get_child(1)
		_act_row.remove_child(old)
		old.queue_free()
	if on:
		_act_text.text = i.label
		var told := {}
		for id: String in gives:
			if told.has(id):
				continue
			told[id] = true
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", Style.box(Color(1, 1, 1, 0.92), 14, 3, 0))
			chip.mouse_filter = MOUSE_FILTER_IGNORE
			var pic := TextureRect.new()
			pic.texture = Db.icon(id)
			pic.custom_minimum_size = Vector2(38, 38)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = MOUSE_FILTER_IGNORE
			chip.add_child(pic)
			_act_row.add_child(chip)
			if gives.count(id) > 1:
				_act_row.add_child(Style.label("×%d" % gives.count(id), 22, Color.WHITE, Style.F_SOUS))
		_place_label()


func set_visible_hud(on: bool) -> void:
	active = on
	if not on:
		release_all()
		_toggle_emotes(false)


func set_bare(on: bool) -> void:
	## Pendant un jeu, on garde de quoi bouger, les gestes, les amis et les réglages. L'heure, la bourse, le sac et la carte reviennent après.
	if bare == on:
		return
	bare = on
	for n: Control in [_clock, _purse, gauges, goal, _bag, _map, _book, _ride, _call, _phone, _lead, _lead_text]:
		n.scale = Vector2.ZERO if on else Vector2.ONE


var _pad: Manette                    ## le manche est prêté : le doigt qui s'était posé ici conduit la manette d'un jeu


func lend(pad: Manette) -> void:
	## Un jeu commence en pleine course (le skatepark) : le doigt posé sur le manche conduit aussitôt sa manette.
	if _joy_finger < 0:
		return
	pad.adopt(_joy_finger, _joy_origin, _joy_pos)
	_pad = pad


func take_back(pad: Manette) -> bool:
	## … et à la sortie, le doigt reprend le manche. Vrai si ce doigt s'était posé sur la manette du jeu : elle doit vivre jusqu'à ce qu'il se lève.
	var mine := _pad == pad
	_pad = null
	if pad._finger < 0:
		return false
	_joy_finger = pad._finger
	_joy_origin = pad._from
	_joy_pos = pad._now
	_touch_move(_joy_finger, _joy_pos, Vector2.ZERO)
	if not mine:
		pad.heir = self
	return not mine


func release_all() -> void:
	_joy_finger = -1
	stick = Vector2.ZERO
	_cam_touches.clear()
	_tap.clear()
	_mouse_look = false
	_joy.queue_redraw()


var quiet := false:                  ## une partie est en cours : les petits mots attendent la fin
	set(v):
		if quiet == v:
			return
		quiet = v
		if quiet:
			for c in _toasts.get_children():
				c.queue_free()
			clear_hint()
			return
		var l := _later.duplicate()
		_later.clear()
		for t: Array in l:
			toast(t[0], t[1], t[2])
var _later := []                     ## petits mots à dire après la partie


func toast(text: String, ic: Texture2D = null, col := Style.NUIT) -> void:
	if quiet:
		if not _later.any(func(t: Array) -> bool: return t[0] == text):
			_later.append([text, ic, col])
		if _later.size() > 3:
			_later.pop_front()
		return
	if _toasts.get_children().any(func(c: Node) -> bool: return c.get_meta("mot", "") == text):
		return                           # déjà à l'écran, mot pour mot
	var p := PanelContainer.new()
	p.set_meta("mot", text)
	p.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.95), 24, 10, 8))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if ic:
		var t := TextureRect.new()
		t.texture = ic
		t.modulate = Style.tint_of(ic)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(48, 48)
		h.add_child(t)
	var l := Style.label(text, 24, col, Style.F_FORT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if Style.F_FORT.get_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(24)).x > 600.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 600.0
	h.add_child(l)
	var sp := Control.new()
	sp.custom_minimum_size.x = 6
	h.add_child(sp)
	p.add_child(h)
	for n: Control in p.find_children("*", "Control", true, false):
		n.mouse_filter = MOUSE_FILTER_IGNORE      # un message ne bloque jamais le bouton qui est dessous
	_toasts.add_child(p)
	while _toasts.get_child_count() > 4:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.16)
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


var _hint_tw: Tween


func hint(text: String, seconds := 5.0) -> void:
	_hint_text.text = _short_lines(text)
	_hint.reset_size()
	_hint.position = Vector2((size.x - _hint.size.x) * 0.5, size.y - _hint.size.y - Style.safe_margins(self).w - 14.0)
	if _hint_tw:
		_hint_tw.kill()
	_hint_tw = create_tween()
	_hint_tw.tween_property(_hint, "modulate:a", 1.0, 0.25)
	_hint_tw.tween_interval(seconds)
	_hint_tw.tween_property(_hint, "modulate:a", 0.0, 0.5)


func _short_lines(text: String) -> String:
	## Un long conseil passe sur deux lignes plutôt que de recouvrir le bouton pour sauter.
	var say := Langue.t(text)
	var room := (absf(_jump.position.x + _jump.size.x * 0.5 - size.x * 0.5) - _jump.size.x * 0.5 - 14.0) * 2.0 - 32.0
	var f := _hint_text.get_theme_font("font")
	var px := _hint_text.get_theme_font_size("font_size")
	if "\n" in say or f.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room:
		return text
	var best := -1
	var gap := INF
	var at := say.find(" ")
	while at > 0:
		# pas de ligne qui commence par « : », « ? » ou « ! », ni qui finisse par « « »
		if at + 1 < say.length() and say[at + 1] not in [":", "?", "!", "»", "·"] and say[at - 1] != "«":
			var d := absf(f.get_string_size(say.left(at), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x - f.get_string_size(say.substr(at + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
			if d < gap:
				gap = d
				best = at
		at = say.find(" ", at + 1)
	return text if best < 0 else say.left(best) + "\n" + say.substr(best + 1)


func clear_hint() -> void:
	if _hint.modulate.a > 0.0:
		if _hint_tw:
			_hint_tw.kill()
		_hint_tw = create_tween()
		_hint_tw.tween_property(_hint, "modulate:a", 0.0, 0.3)


func set_goal(g: Dictionary, can_open := true) -> void:
	goal.enabled = can_open
	goal.visible = can_open or g.t != ""
	goal.show_goal(g)
	_place_lead.call_deferred()


func covered() -> Array[Rect2]:
	## Ce qui occupe le haut de l'écran : les bulles de texte passent à côté ou dessous.
	var out: Array[Rect2] = []
	for c: Control in [goal, _friends, _chat, _phone, _lead, _lead_text]:
		if c.visible:
			out.append(Rect2(c.position, c.size).grow(6.0))
	if banner and banner.busy():
		out.append(banner.place().grow(6.0))
	return out


func beside_goal() -> Vector2:
	## Largeur libre, en haut, entre le rappel et les boutons : [gauche, droite].
	var a := goal.position.x + goal.size.x + 14.0 if goal.visible else 0.0
	if _lead.visible:
		a = maxf(_lead.position.x + _lead.size.x, _lead_text.position.x + _lead_text.size.x) + 12.0
	var b := size.x
	for n: Control in [_friends, _chat, _phone]:
		if n.visible:
			b = minf(b, n.position.x - 12.0)
	return Vector2(a, b)


func below_goal() -> float:
	## Sous le rappel et sous « Me guider » : la place d'une nouvelle trop large pour passer à côté.
	return maxf(_under_goal(), _lead_text.position.y + _lead_text.size.y + 8.0 if _lead_text.visible else 0.0)


func _under_goal() -> float:
	## Les petits messages se rangent sous le rappel, quelle que soit sa hauteur.
	return goal.position.y + goal.size.y + 10.0 if goal.visible else Style.safe_margins(self).y + 84.0


func _process(delta: float) -> void:
	_time += delta
	if not _late.is_empty() and not _touching():
		_set_more(_late[0], _late[1])
		_place_label()
	_show = move_toward(_show, 1.0 if active else 0.0, delta * 5.0)
	modulate.a = _show
	visible = _show > 0.01
	if _toasts.get_child_count() > 0:
		var top := maxf(_under_goal(), banner.place().end.y + 10.0 if banner and banner.busy() else 0.0)
		_toasts.position.y = move_toward(_toasts.position.y, top, delta * 900.0)
	_clock_text.text = Clock.label()
	_sky_t -= delta
	if _sky_t <= 0.0:
		_sky_t = 0.5
		_day_text.text = Saison.label()
		_clock_icon.texture = Saison.icon()
		_clock_icon.modulate = Saison.color()
	# les songes défilent jusqu'à la nouvelle valeur
	var want := float(Jeu.state.get("songes", 0))
	if _shown_songes != want:
		_shown_songes = want if _shown_songes < 0.0 or absf(want - _shown_songes) < 1.0 else lerpf(_shown_songes, want, 1.0 - exp(-delta * 9.0))
		_songes.text = str(roundi(_shown_songes))
		_level.queue_redraw()
	_build.visible = (Jeu.open("construire") and not Jeu.dream() and Jeu.right() >= Protocole.Droit.CONSTRUIRE or Jeu.malle != null or Appart.here and Appart.mine() and Jeu.open("construire")) and not bare
	if absf(_purse.position.x - (_clock.position.x + _clock.size.x + 12.0)) > 1.0 or absf(gauges.position.x - (_purse.position.x + _purse.size.x + 12.0)) > 1.0:
		_place_purse()
	if _fps.visible:
		_fps.text = "%d images par seconde, qualité %s" % [Engine.get_frames_per_second(), Settings.QUALITY_NAMES[int(Settings.get_v("quality"))]]


# --- toucher ----------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if is_instance_valid(_pad):
		if e is InputEventScreenDrag:
			_pad._move(e.index, e.position)
		elif e is InputEventScreenTouch and not e.pressed:
			_pad._up(e.index)
			_pad = null
		accept_event()
		return
	if not active:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_touch_down(e.index, e.position)
		else:
			_touch_up(e.index, e.position)
		accept_event()
	elif e is InputEventScreenDrag:
		_touch_move(e.index, e.position, e.relative)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		# souris (essais sur ordinateur)
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_touch_down(0, e.position)
			else:
				_touch_up(0, e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_look = e.pressed
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		if _mouse_look:
			cam_drag.emit(e.relative)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_touch_move(0, e.position, e.relative)


func _joy_side(p: Vector2) -> bool:
	var x := p.x / size.x
	return x > 0.58 if Settings.get_v("left_handed") else x < 0.42


func _touch_down(i: int, p: Vector2) -> void:
	if _emo_panel.visible:
		_toggle_emotes(false)
	_tap[i] = [p, _time, 0.0]
	var mode: int = Settings.get_v("control")
	if mode != 2 and _joy_finger < 0 and _joy_side(p) and p.y > size.y * 0.24:
		_joy_finger = i
		_joy_origin = p
		_joy_pos = p
		_joy.queue_redraw()
	else:
		_cam_touches[i] = p


func _touch_move(i: int, p: Vector2, rel: Vector2) -> void:
	if _tap.has(i):
		_tap[i][2] += rel.length()
	if i == _joy_finger:
		_joy_pos = p
		var d := p - _joy_origin
		if d.length() > JOY_R * 1.35:
			_joy_origin = p - d.normalized() * JOY_R * 1.35
			d = p - _joy_origin
		stick = (d / JOY_R).limit_length(1.0)
		if stick.length() < 0.14:
			stick = Vector2.ZERO
		_joy.queue_redraw()
	elif _cam_touches.has(i):
		_cam_touches[i] = p
		# un seul doigt tourne la caméra, le premier posé ; écarter deux doigts ne fait rien : la distance ne change jamais
		if _cam_touches.keys()[0] == i and _tap.has(i) and _tap[i][2] > 10.0:
			cam_drag.emit(rel)


func _touch_up(i: int, p: Vector2) -> void:
	if _tap.has(i):
		var t: Array = _tap[i]
		if t[2] < 18.0 and _time - t[1] < 0.32:
			tapped.emit(get_global_transform() * p)
		_tap.erase(i)
	if i == _joy_finger:
		_joy_finger = -1
		stick = Vector2.ZERO
		_joy.queue_redraw()
	_cam_touches.erase(i)


func _draw_joy() -> void:
	if _joy_finger < 0:
		if int(Settings.get_v("control")) == 2:
			return
		var m := Style.safe_margins(self)
		var x := m.x + 128.0 if not Settings.get_v("left_handed") else size.x - m.z - 128.0
		var c := Vector2(x, size.y - m.w - 128.0)
		_joy.draw_circle(c, JOY_R * 0.92, Color(1, 1, 1, 0.12), true, -1, true)
		_joy.draw_arc(c, JOY_R * 0.92, 0, TAU, 64, Color(1, 1, 1, 0.30), 4.0, true)
		_joy.draw_circle(c, 36, Color(1, 1, 1, 0.30), true, -1, true)
		return
	_joy.draw_circle(_joy_origin, JOY_R, Color(1, 1, 1, 0.20), true, -1, true)
	_joy.draw_arc(_joy_origin, JOY_R, 0, TAU, 64, Color(1, 1, 1, 0.55), 5.0, true)
	var k := _joy_origin + (_joy_pos - _joy_origin).limit_length(JOY_R)
	_joy.draw_circle(k + Vector2(0, 4), 42, Color(0.16, 0.13, 0.32, 0.25), true, -1, true)
	_joy.draw_circle(k, 42, Style.CREME, true, -1, true)
	_joy.draw_circle(k, 30, Style.PECHE, true, -1, true)
