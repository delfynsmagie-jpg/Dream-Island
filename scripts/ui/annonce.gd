class_name Annonce
extends Control
## Bandeau de bonne nouvelle (niveau, succès, lettre…) : il glisse du haut, puis s'efface. On peut le toucher pour passer.

const LIGNES := 4                    ## au plus, par carte

## vrai pendant la construction : les nouvelles attendent leur tour au lieu de couvrir les outils
var hold := false:
	set(v):
		hold = v
		if hold and _card and not _card.has_meta("part"):
			if Time.get_ticks_msec() - _since < 1000.0 * float(_data[4]) * 0.6:
				_queue.push_front(_data)     # à peine lue : elle reviendra après
			_leave()
		if not hold and _card == null and is_inside_tree():
			_next()
var hud: Hud                         ## ce qui est déjà affiché en haut de l'écran
var _queue: Array = []
var _card: PanelContainer
var _at := Vector2.ZERO              ## place de la carte une fois arrivée
var _data := []
var _since := 0
var _tw: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()


func busy() -> bool:
	return _card != null


func place() -> Rect2:
	return Rect2(_at, _card.size) if _card else Rect2()


func push(title: String, tex: Texture2D, lines: Array = [], tint := Color.WHITE, seconds := 0.0) -> void:
	## lines : [[image, texte], …]. Beaucoup de lignes : plusieurs cartes à la suite, pour ne jamais cacher la moitié de l'écran et ses boutons.
	var many := maxi(1, ceili(lines.size() / float(LIGNES)))
	var each := ceili(lines.size() / float(many))
	for k in many:
		var part := lines.slice(k * each, (k + 1) * each)
		_queue.append([title, tex, part, tint, seconds if seconds > 0.0 else 2.6 + 0.9 * part.size(), "" if many == 1 else "%d/%d" % [k + 1, many]])
	if _card == null:
		_next()


func _next() -> void:
	if _queue.is_empty() or hold:
		return
	var d: Array = _queue.pop_front()
	_data = d
	_since = Time.get_ticks_msec()
	var widest := size.x - 300.0             # tablette et grands caractères : une longue phrase passe à la ligne
	if hud:
		# la nouvelle se range à droite de la quête et de « Me guider » : ses longues phrases passent à la ligne pour y tenir
		var room := hud.beside_goal()
		if room.y - room.x > 470.0:
			widest = minf(widest, room.y - room.x - 215.0)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Style.box(Style.CREME, 36, 18, 16, 5, Style.SOLEIL))
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 18)
	if d[1]:
		var t := TextureRect.new()
		t.texture = d[1]
		var own := Style.tint_of(d[1])     # un vrai objet garde ses couleurs ; seuls les pictogrammes se teintent
		t.modulate = d[3] if d[3] != Color.WHITE and own != Color.WHITE else own
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(84, 84)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(t)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	var ti := Style.title(d[0], 31)
	ti.mouse_filter = MOUSE_FILTER_IGNORE
	if ti.get_minimum_size().x > widest + 39.0:
		ti.custom_minimum_size.x = widest + 39.0
		ti.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if d[5] == "":
		v.add_child(ti)
	else:
		# la même nouvelle en plusieurs cartes : on dit laquelle
		var top := HBoxContainer.new()
		top.mouse_filter = MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 14)
		top.add_child(ti)
		var page := Style.label(d[5], 22, Style.LAVANDE.darkened(0.12), Style.F_FORT)
		page.mouse_filter = MOUSE_FILTER_IGNORE
		page.size_flags_vertical = SIZE_SHRINK_CENTER
		top.add_child(page)
		v.add_child(top)
	for l: Array in d[2]:
		var r := HBoxContainer.new()
		r.mouse_filter = MOUSE_FILTER_IGNORE
		r.add_theme_constant_override("separation", 9)
		if l[0]:
			var t := TextureRect.new()
			t.texture = l[0]
			t.modulate = Style.tint_of(l[0])
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(30, 30)
			t.mouse_filter = MOUSE_FILTER_IGNORE
			r.add_child(t)
		var x := Style.label(l[1], 22, Style.NUIT_DOUX, Style.F_FORT)
		x.mouse_filter = MOUSE_FILTER_IGNORE
		if x.get_minimum_size().x > widest:
			x.custom_minimum_size.x = widest
			x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.add_child(x)
		v.add_child(r)
	h.add_child(v)
	_card.add_child(h)
	_card.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
			_leave())
	add_child(_card)
	_card.reset_size()
	_card.minimum_size_changed.connect(_card.reset_size)
	_at = _spot()
	_card.position = Vector2(_at.x, -_card.size.y - 20.0)
	# tant qu'elle glisse, elle ne prend pas le doigt : le bouton qu'elle survole répond toujours
	var card := _card
	card.mouse_filter = MOUSE_FILTER_IGNORE
	_tw = _card.create_tween()
	_tw.tween_property(_card, "position:y", _at.y, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void:
		card.mouse_filter = MOUSE_FILTER_STOP
		card.set_meta("la", true))
	_tw.tween_interval(d[4])
	_tw.tween_callback(_leave)


func _spot() -> Vector2:
	## Au milieu, en haut. Le rappel de quête et « Me guider » restent visibles : la nouvelle passe à leur droite, ou juste dessous.
	var at := Vector2((size.x - _card.size.x) * 0.5, Style.safe_margins(self).y + 92.0)
	if hud == null:
		return at
	var free := hud.beside_goal()
	if at.x >= free.x and at.x + _card.size.x <= free.y:
		return at
	if free.x + _card.size.x <= free.y:
		return Vector2(clampf(at.x, free.x, free.y - _card.size.x), at.y + 12.0)
	return Vector2(at.x, maxf(at.y, hud.below_goal()))


func _process(_delta: float) -> void:
	## La quête vient de changer, son rappel a grandi : la nouvelle se pousse.
	if _card == null or _card.has_meta("part") or not _card.has_meta("la") or Engine.get_process_frames() % 10 != 0:
		return
	var to := _spot()
	if to.distance_to(_at) > 3.0:
		_at = to
		_card.create_tween().tween_property(_card, "position", _at, 0.22).set_trans(Tween.TRANS_SINE)


func _leave() -> void:
	var c := _card
	if c == null or c.has_meta("part"):
		return
	c.set_meta("part", true)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	if _tw:
		_tw.kill()
	var t := c.create_tween()
	t.tween_property(c, "position:y", -c.size.y - 30.0, 0.28)
	t.tween_callback(func() -> void:
		c.queue_free()
		_card = null
		_next())


func clear() -> void:
	_queue.clear()
	if _card:
		_leave()
