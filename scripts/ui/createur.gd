class_name Createur
extends Control
## Création du personnage et dressing : même écran, avec aperçu 3D en direct.

signal done(look: Dictionary)
signal cancelled
signal turned(dx: float)
signal look_edited(look: Dictionary, slot: String)

const TABS := [["corps", "Homme ou femme"], ["visage", "Visage"], ["cheveux", "Cheveux"], ["haut", "Hauts"], ["bas", "Bas"], ["chaussures", "Chaussures"], ["chapeau", "Chapeaux"], ["lunettes", "Accessoires"], ["cintre", "Mes tenues"]]
const PRIX_COUPE := 150
const NAMES := ["Lou", "Noa", "Sasha", "Charlie", "Alix", "Camille", "Eden", "Mika", "Robin", "Sacha", "Andréa", "Maé"]

var look := {}
var creation := true
var salon := false                   ## chez Basile, en ville : la coiffure seulement, avec ses coupes et ses couleurs à lui
var pret := ""                       ## au défilé de Madame Satin : le thème à suivre. Tous les vêtements sont prêtés, et l'on ne change que de tenue
var _came := {}                      ## l'allure en arrivant
var _by_body := {}                   ## la tenue et la coiffure où l'on a laissé l'homme et la femme

var _tab := 0
var _panel: Control
var _tabs: VBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _name: LineEdit
var _name_y := 0.0
var _ok: Bouton
var _dice: Bouton
var _back: Bouton
var _title: Label
var _drag := false
var _open := 0.0
var _want := true
var _rng := RandomNumberGenerator.new()


func _init(l: Dictionary, is_creation := true) -> void:
	look = l.duplicate(true)
	_came = l.duplicate(true)
	_by_body = Jeu.state.get("allures", {}).duplicate(true)
	creation = is_creation


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_title = Style.title("Qui es-tu ?" if creation else ("Les Mèches Folles" if salon else ("Mon dressing" if pret == "" else pret)), 46 if pret == "" else 36, Color.WHITE)
	_title.add_theme_color_override("font_outline_color", Style.NUIT)
	_title.add_theme_constant_override("outline_size", 16)
	add_child(_title)
	_panel = Control.new()
	_panel.draw.connect(func() -> void: _panel.draw_style_box(Style.box(Style.CREME, 46, 0, 22), Rect2(Vector2.ZERO, _panel.size)))
	_panel.mouse_filter = MOUSE_FILTER_STOP
	add_child(_panel)
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	_panel.add_child(_tabs)
	for i in TABS.size():
		if creation and TABS[i][0] == "cintre" or salon and TABS[i][0] != "cheveux" or pret != "" and TABS[i][0] in ["corps", "visage", "cheveux", "cintre"]:
			continue
		var b := Bouton.disc(TABS[i][0], 74, Color("#ece3f4"), Style.NUIT)
		b.pressed.connect(func() -> void: _select(i))
		b.set_meta("tab", i)
		_tabs.add_child(b)
	_scroll = Panneau.scroll()
	_panel.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	if creation:
		_name = LineEdit.new()
		_name.placeholder_text = "Ton prénom"
		_name.max_length = 12
		_name.text = look.get("name", "")
		_name.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
		_name.context_menu_enabled = false
		_name.text_changed.connect(func(_t: String) -> void: _refresh_ok())
		_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
		add_child(_name)
	_dice = Bouton.disc("hasard", 84, Style.LAVANDE, Color.WHITE)
	_dice.pressed.connect(_random)
	add_child(_dice)
	_ok = Bouton.pill("C'est moi !" if creation else ("Adopter" if salon else ("Garder" if pret == "" else "C'est prêt !")), Style.CORAIL, "valider", 32)
	_ok.sound = "ui_valider"
	_ok.pressed.connect(_finish)
	add_child(_ok)
	_back = Bouton.disc("fleche_g" if creation else "fermer", 76)
	_back.sound = "ui_fermer"
	_back.pressed.connect(func() -> void:
		_want = false
		cancelled.emit())
	add_child(_back)
	_back.visible = pret == ""
	resized.connect(_layout)
	_layout()
	_select(2 if salon else (0 if creation else 3))
	_refresh_ok()


func panel_left() -> float:
	## Bord gauche du panneau, en fraction de l'écran : le personnage se cadre dans la place restante.
	return _panel.position.x / size.x if size.x > 0.0 and _panel.position.x > 0.0 else 0.5


func _layout() -> void:
	var m := Style.safe_margins(self)
	var pw := clampf(size.x * 0.49, 640.0, 820.0)
	_panel.size = Vector2(pw, size.y - m.y - m.w - 4)
	_panel.position = Vector2(size.x - m.z - pw, m.y)
	var th := (_panel.size.y - 44.0) / maxf(1.0, _tabs.get_child_count())
	var d := minf(74.0, th - 6.0)
	for b: Bouton in _tabs.get_children():
		b.custom_minimum_size = Vector2(d, d)
		b.icon_size = d * 0.54
	_tabs.position = Vector2(20, 22)
	_scroll.position = Vector2(20 + d + 18, 22)
	_scroll.size = Vector2(pw - d - 58, _panel.size.y - 40)
	_back.position = Vector2(m.x, m.y)
	_title.position = Vector2(m.x + 96, m.y + (6 if pret == "" else 12))
	var left_w := size.x - pw - m.z - m.x
	_ok.size = _ok.custom_minimum_size
	var y := size.y - m.w - 84.0
	var total := _ok.size.x + 84 + 18.0
	var x := m.x + (left_w - total) * 0.5
	_dice.position = Vector2(x, y - 2)
	_ok.position = Vector2(x + 102, y + 4)
	if _name:
		_name.size = Vector2(minf(330.0, left_w - 40), 72)
		_name_y = y - 88.0
		_name.position = Vector2(m.x + (left_w - _name.size.x) * 0.5, _name_y)


func _refresh_ok() -> void:
	if creation:
		_ok.enabled = _name.text.strip_edges() != "" and corps() != ""


func corps() -> String:
	return String(look.get("corps", ""))


func _fits(it: Dictionary) -> bool:
	## Un homme ne voit que les vêtements d'homme, une femme que ceux de femme. Dans l'île terminée, on voit tout.
	return Vitrine.here() or Avatar.fits(it, corps())


func _mine(it: Dictionary) -> bool:
	## À moi, ou prêté le temps du défilé.
	return Jeu.owns(it) or pret != "" and not it.has("galerie")


func _cut(i: int) -> bool:
	## Cette coiffure est-elle à montrer ?
	var h: Dictionary = Db.wardrobe.hair[i]
	if not _fits(h) or h.has("galerie") and not Galerie.has_look(h.galerie):
		return false
	return salon or not h.has("salon") or not creation and i == int(_came.get("hair", 0))


func _bodies() -> void:
	## Le premier choix : un homme ou une femme. Tout le reste suit, le dressing comme les boutiques.
	_head("Ton personnage est…")
	var f := _flow()
	f.add_theme_constant_override("h_separation", 22)
	for c: String in Avatar.CORPS:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		var card := Case.new(Vector2(284, 284))
		card.name = "Corps_" + c
		card.tex = load("res://assets/icons/tenue/corps_%s.png" % c)
		card.selected = corps() == c
		card.set_meta("i", c)
		card.pressed.connect(_become.bind(c))
		v.add_child(card)
		var t := Style.title({"h": "Homme", "f": "Femme"}[c], 34)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		f.add_child(v)
	var l := Style.label("Au dressing et dans les boutiques, tu verras les vêtements faits pour ton personnage. Tu pourras changer ici quand tu veux." if creation
		else "Le dressing, le coiffeur et les boutiques suivent ce choix. Chacun garde sa tenue et ses vêtements : change quand tu veux.", 21, Style.NUIT_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(l)


func _become(c: String) -> void:
	var was := corps()
	if was == c:
		return
	if creation:
		# une allure toute prête, que l'on change ensuite ; ce que l'on avait déjà choisi reste
		var before := Avatar.first_look(was) if was != "" else Avatar.default_look()
		var l := Avatar.first_look(c)
		for k: String in ["skin", "eyes", "eye_color", "brows", "mouth", "cheeks", "hair", "hair_color"]:
			if int(look[k]) != int(before[k]):
				l[k] = look[k]
		look.merge(l, true)
	else:
		change(look, c, _by_body)
	_refresh_ok()
	_fill()
	Son.play("ui_valider", -6.0)
	look_edited.emit(look, "all")
	if creation and was == "":
		await get_tree().create_timer(0.9).timeout
		if is_inside_tree() and _want and _tab == 0:
			_select(1)


const A_SOI := ["hair", "barbe", "eyes", "brows", "mouth", "cheeks"]      ## ce que l'homme et la femme ont chacun à eux, avec leur tenue


static func change(l: Dictionary, c: String, kept: Dictionary) -> void:
	## D'homme à femme, ou l'inverse : chacun retrouve la coiffure et la tenue où on l'avait laissé.
	var was := String(l.get("corps", ""))
	if was != "":
		var o := {}
		for k: String in A_SOI + Avatar.SLOTS:
			if l.has(k):
				o[k] = l[k].duplicate() if l[k] is Array else l[k]
		kept[was] = o
	l["corps"] = c
	var back: Dictionary = kept.get(c, {})
	for k: String in back:
		l[k] = back[k].duplicate() if back[k] is Array else back[k]
	if back.is_empty():
		var first: Dictionary = Db.wardrobe.depart.get(c, {})
		for k: String in ["hair", "brows", "eyes", "mouth", "cheeks"]:
			if first.has(k):
				l[k] = int(first[k])
		l["barbe"] = 0
	dress_for(l, c)


static func dress_for(l: Dictionary, c: String) -> void:
	## Ce qui n'est pas pour lui, ou pas pour elle, laisse la place à un vêtement tout simple. Rien n'est perdu.
	if Vitrine.here():
		return                           # dans l'île terminée, chacun porte ce qu'il veut
	var h: Dictionary = Db.wardrobe.hair[clampi(int(l.get("hair", 0)), 0, Db.wardrobe.hair.size() - 1)]
	if not Avatar.fits(h, c) and Db.wardrobe.depart.has(c):
		l["hair"] = int(Db.wardrobe.depart[c].hair)
	for slot: String in Avatar.SLOTS:
		var v: Array = l.get(slot, [])
		if v.size() == 2 and not Avatar.fits(Db.wardrobe_item(v[0]), c):
			l[slot] = {"top": ["tee", 1], "bottom": ["jean", 0], "shoes": ["baskets", 0]}.get(slot, [])


func _select(i: int) -> void:
	_tab = i
	for b: Bouton in _tabs.get_children():
		var on: bool = b.get_meta("tab") == i
		b.color = Style.CORAIL if on else Color("#ece3f4")
		b.ink = Color.WHITE if on else Style.NUIT
		b.toggled = on
		b.queue_redraw()
	_scroll.scroll_vertical = 0
	_fill()
	look_edited.emit(look, "page_" + TABS[i][0])      # le personnage se montre comme il faut pour cette page


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var w: Dictionary = Db.wardrobe
	match TABS[_tab][0]:
		"corps":
			_bodies()
		"visage":
			_swatches("Peau", w.skins, "skin")
			_images("Yeux", "eyes", w.eyes, "eyes")
			_swatches("Couleur des yeux", w.eye_colors, "eye_color")
			_images("Sourcils", "brows", w.brows, "brows")
			_images("Bouche", "mouth", w.mouths, "mouth")
			_images("Joues", "cheeks", w.cheeks, "cheeks")
			if corps() == "h":
				look.get_or_add("barbe", 0)
				_images("Barbe", "barbe", w.beards, "barbe")
			if not creation:
				_paints()
		"cheveux":
			var fixed := int(w.hair_colors_maison)
			if salon:
				_list.add_child(Style.label("Une coupe : %d piécettes. Tu ne paies que si tu l'adoptes." % PRIX_COUPE, 22, Style.NUIT_DOUX))
			_swatches("Couleur", w.hair_colors, "hair_color", func(i: int) -> bool: return salon or i < fixed or i == int(_came.get("hair_color", 0)))
			_images("Coiffure", "hair", w.hair, "hair", _cut, 142.0)
		"haut":
			_items("Hauts", "top", false)
		"bas":
			_items("Bas", "bottom", false)
		"chaussures":
			_items("Chaussures", "shoes", false)
		"chapeau":
			_items("Chapeaux", "hat", true)
		"lunettes":
			_items("Lunettes", "glasses", true)
			_items("Oreilles et bijoux", "jewel", true)
			_items("Autour du cou", "neck", true)
			_items("Dans le dos", "bag", true)
			if Db.wardrobe_slot("effet").any(func(x: Dictionary) -> bool: return Jeu.owns(x)):
				_items("Autour de toi", "effet", true)
		"cintre":
			_saved()


func _paints() -> void:
	## Les peintures de visage que l'on connaît.
	var l := Fards.TOUS.keys().filter(func(id: String) -> bool: return Fards.known(id))
	if l.is_empty():
		return
	_head("Peinture de visage")
	var f := _flow()
	for id: String in [""] + l:
		var c := Case.new(Vector2(112, 112))
		c.tex = Style.icon("fermer") if id == "" else Fards.icon(id)
		c.tint = Color("#b9b2cc") if id == "" else Color.WHITE
		c.set_meta("i", (l.find(id) if id != "" else -2))
		c.selected = String(look.get("fard", "")) == id
		c.pressed.connect(func() -> void:
			look["fard"] = id
			_mark(f, int(c.get_meta("i")))
			look_edited.emit(look, "cheeks"))
		f.add_child(c)


func _head(t: String) -> void:
	_list.add_child(Style.title(t, 28))


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(f)
	return f


func _swatches(t: String, cols: Array, key: String, shown := Callable()) -> void:
	_head(t)
	var f := _flow()
	for i in cols.size():
		if shown.is_valid() and not shown.call(i):
			continue
		var c := Case.new(Vector2(72, 72))
		c.set_meta("i", i)
		var cc: Array[Color] = [Color(cols[i])]
		c.swatch = cc
		c.selected = int(look[key]) == i
		c.pressed.connect(func() -> void:
			look[key] = i
			_mark(f, i)
			look_edited.emit(look, key))
		f.add_child(c)


func _images(t: String, key: String, arr: Array, prefix: String, shown := Callable(), wide := 112.0) -> void:
	_head(t)
	var f := _flow()
	for i in arr.size():
		if shown.is_valid() and not shown.call(i):
			continue
		var c := Case.new(Vector2(wide, wide))
		c.set_meta("i", i)
		c.tex = load("res://assets/icons/tenue/%s_%s.png" % [prefix, arr[i].id])
		c.selected = int(look[key]) == i
		c.pressed.connect(func() -> void:
			look[key] = i
			_mark(f, i)
			look_edited.emit(look, key))
		f.add_child(c)


func _mark(f: HFlowContainer, i: int) -> void:
	for c in f.get_children():
		c.selected = int(c.get_meta("i", -1)) == i


func _items(t: String, slot: String, optional: bool) -> void:
	_head(t)
	var f := _flow()
	var cur: Array = look.get(slot, [])
	if optional:
		var none := Case.new(Vector2(112, 112))
		none.tex = Style.icon("fermer")
		none.tint = Color("#b9b2cc")
		none.selected = cur.is_empty()
		none.pressed.connect(func() -> void:
			look[slot] = []
			_fill_keep()
			look_edited.emit(look, slot))
		f.add_child(none)
	var elsewhere := Db.wardrobe_slot(slot).filter(func(x: Dictionary) -> bool: return not _fits(x) and x.has("verrou") and Jeu.owns(x)).size() if pret == "" else 0
	for it in Db.wardrobe_slot(slot).filter(_fits):
		var own: bool = _mine(it) and not (creation and it.has("verrou"))
		if not own and (creation or it.has("prix") or it.has("galerie")):
			continue                      # la collection de Boréal se découvre dans sa boutique
		var worn: bool = cur.size() == 2 and cur[0] == it.id
		var c := Case.new(Vector2(112, 112))
		c.tex = load("res://assets/icons/tenue/%s.png" % it.id)
		c.locked = not own
		c.cap = "" if own else "?"
		c.selected = worn
		c.pressed.connect(func() -> void:
			look[slot] = [it.id, 0]
			if it.id == Motifs.TEE and Motifs.clean(look.get("motif")) == "":
				look["motif"] = Motifs.code_now()      # le dessin choisi dans le carnet, en attendant mieux
			if it.has("pair"):
				_match_pair(it, 0)
			_fill_keep()
			look_edited.emit(look, slot))
		f.add_child(c)
	if cur.size() == 2:
		var it := Db.wardrobe_item(cur[0])
		var l := Style.label("%s  ·  %s" % [it.name, it.cat], 22, Style.NUIT_DOUX, Style.F_FORT)
		_list.add_child(l)
		var g := _flow()
		for i in it.colors.size():
			var c := Case.new(Vector2(72, 72))
			var cc: Array[Color] = [Color(it.colors[i].a), Color(it.colors[i].get("pc", it.colors[i].b))]
			c.swatch = cc
			c.selected = int(cur[1]) == i
			c.pressed.connect(func() -> void:
				look[slot] = [it.id, i]
				if it.has("pair"):
					_match_pair(it, i)
				_mark(g, i)
				look_edited.emit(look, slot))
			g.add_child(c)
	if not creation and elsewhere > 0:
		_list.add_child(Style.label(("Et %d vêtement%s de femme, gardé%s pour quand tu changeras." if corps() == "h" else "Et %d vêtement%s d'homme, gardé%s pour quand tu changeras.") % [elsewhere, "s" if elsewhere > 1 else "", "s" if elsewhere > 1 else ""], 19, Style.NUIT_DOUX))
	var locked := Db.wardrobe_slot(slot).filter(func(x): return not Jeu.owns(x) and not x.has("galerie") and _fits(x))
	var sold := locked.filter(func(x): return x.has("prix")).size()
	var hints := locked.filter(func(x): return not x.has("prix")).map(func(x): return "%s (%s)" % [x.name, x.verrou])
	if sold > 0:
		hints.append("%d modèle%s chez Boréal, à la maison de couture" % [sold, "s" if sold > 1 else ""])
	if not creation and pret == "" and not hints.is_empty():
		var l := Style.label("À découvrir : " + ", ".join(hints), 19, Style.NUIT_DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(l)


func _match_pair(it: Dictionary, i: int) -> void:
	## La salopette choisit d'elle-même le pantalon de la même couleur.
	var b := Db.wardrobe_item(it.pair)
	for k in b.colors.size():
		if b.colors[k].a == it.colors[i].a:
			look.bottom = [b.id, k]


func _fill_keep() -> void:
	var y := _scroll.scroll_vertical
	_fill()
	await get_tree().process_frame
	_scroll.scroll_vertical = y


func _saved() -> void:
	_head("Mes tenues")
	var l := Style.label("Touche une tenue pour la porter. Le bouton du dessous l'enregistre.", 21, Style.NUIT_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)
	var f := _flow()
	f.add_theme_constant_override("h_separation", 16)
	f.add_theme_constant_override("v_separation", 14)
	for i in Jeu.state.saved_looks.size():
		var s = Jeu.state.saved_looks[i]
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		var c := Case.new(Vector2(150, 150))
		c.cap = "Tenue %d" % (i + 1)
		if s is Dictionary and s.get("top", []).size() == 2:
			c.tex = load("res://assets/icons/tenue/%s.png" % s.top[0])
			c.pressed.connect(func() -> void:
				for k in Avatar.SLOTS:
					look[k] = s.get(k, []).duplicate()
				dress_for(look, corps())
				look_edited.emit(look, "all"))
		else:
			c.empty = true
		v.add_child(c)
		var b := Bouton.pill("Garder", Style.MENTHE, "", 22)
		b.custom_minimum_size = Vector2(150, 58)
		b.sound = "ui_valider"
		b.pressed.connect(func() -> void:
			var o := {}
			for k in Avatar.SLOTS:
				o[k] = look.get(k, []).duplicate()
			Jeu.state.saved_looks[i] = o
			_fill_keep())
		v.add_child(b)
		f.add_child(v)


func _random() -> void:
	var w: Dictionary = Db.wardrobe
	if salon:
		var mine: Array = range(w.hair.size()).filter(_cut)
		look.hair = mine[_rng.randi_range(0, mine.size() - 1)]
		look.hair_color = _rng.randi_range(0, w.hair_colors.size() - 1)
		_fill_keep()
		look_edited.emit(look, "all")
		return
	if creation and corps() == "":
		look.merge(Avatar.first_look(Avatar.CORPS[_rng.randi_range(0, 1)]), true)
	if creation:
		for k in [["skin", w.skins], ["eyes", w.eyes], ["eye_color", w.eye_colors], ["brows", w.brows], ["mouth", w.mouths], ["cheeks", w.cheeks], ["hair", w.hair.filter(func(h: Dictionary) -> bool: return not h.has("salon"))], ["hair_color", w.hair_colors.slice(0, int(w.hair_colors_maison))]]:
			look[k[0]] = _rng.randi_range(0, k[1].size() - 1)
		var cuts: Array = range(w.hair.size()).filter(_cut)
		look.hair = cuts[_rng.randi_range(0, cuts.size() - 1)]
		look["barbe"] = _rng.randi_range(1, w.beards.size() - 1) if corps() == "h" and _rng.randf() < 0.35 else 0
		if _name.text.strip_edges() == "":
			_name.text = NAMES[_rng.randi_range(0, NAMES.size() - 1)]
			_refresh_ok()
	for slot in Avatar.SLOTS:
		var optional: bool = slot in ["hat", "glasses", "jewel", "neck", "bag", "effet"]
		if optional and _rng.randf() < (0.35 if slot == "hat" else 0.72):
			look[slot] = []
			continue
		var list := Db.wardrobe_slot(slot).filter(func(x): return _mine(x) and not (creation and x.has("verrou")) and _fits(x))
		if list.is_empty():      # aucun effet à soi : la case reste vide
			look[slot] = []
			continue
		var it: Dictionary = list[_rng.randi_range(0, list.size() - 1)]
		var col := _rng.randi_range(0, it.colors.size() - 1)
		look[slot] = [it.id, col]
		if it.has("pair"):
			_match_pair(it, col)
	_fill_keep()
	look_edited.emit(look, "all")


func _finish() -> void:
	if creation:
		var n := _name.text.strip_edges()
		if n == "":
			return
		look.name = n
	if pret == "":
		Jeu.state["allures"] = _by_body
	_want = false
	done.emit(look)


func _process(delta: float) -> void:
	if _name:
		# le clavier d'Android couvre le bas de l'écran : le prénom remonte au-dessus
		var y := _name_y
		var kb := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and not Navigateur.on() else 0
		if _name.has_focus() and kb > 0:
			y = minf(y, size.y - kb * size.y / maxf(1.0, DisplayServer.window_get_size().y) - _name.size.y - 14.0)
		_name.position.y = lerpf(_name.position.y, maxf(8.0, y), 1.0 - exp(-delta * 14.0))
	_open = move_toward(_open, 1.0 if _want else 0.0, delta * 4.5)
	modulate.a = _open
	if not _want and _open <= 0.0:
		queue_free()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		turned.emit(e.relative.x)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turned.emit(e.relative.x)
	elif e is InputEventScreenTouch and e.pressed and _name and _name.has_focus():
		_name.release_focus()
