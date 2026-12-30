class_name LivrePanel
extends Panneau
## Fenêtre à onglets : une grille à gauche, la fiche de l'élément choisi à droite.
## Sac, établi, boutiques, collections et missions n'ont qu'à dire quoi montrer.

var tabs := []                       ## [[clé, nom, icône], …]
var tab := ""
var sel := ""
var cell := Vector2(112, 112)
var side_w := 340.0

var _tab_sc: ScrollContainer
var _tab_row: HBoxContainer
var _sc: ScrollContainer
var _grid: GridContainer
var _side: Control
var _icon: TextureRect
var _text_sc: ScrollContainer
var _text: VBoxContainer
var _btns: VBoxContainer
var _empty: Label


func entries(_t: String) -> Array:
	## Éléments de l'onglet : [{id, tex, n, verrou, cap, teinte}, …]
	return []


func new_cell(_e: Dictionary) -> Case:
	## Case d'un élément ; une page peut préférer des lignes plus larges.
	return Case.new(cell)


func sheet(_id: String) -> Dictionary:
	## Fiche de l'élément choisi : {tex, teinte, nom, sous, desc, lignes [[image, texte, ok]], boutons [[texte, couleur, icône, action, actif]]}
	return {}


func empty_text(_t: String) -> String:
	return "Rien pour l'instant."


func _build() -> void:
	_tab_sc = ScrollContainer.new()
	_tab_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tab_sc.scroll_deadzone = 14
	body.add_child(_tab_sc)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 8)
	_tab_sc.add_child(_tab_row)
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_sc.add_child(_grid)
	_empty = Style.label("", 26, Style.NUIT_DOUX)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_empty)
	_side = Control.new()
	_side.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(_side)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	_side.add_child(_icon)
	_text_sc = Panneau.scroll()
	_side.add_child(_text_sc)
	_text = VBoxContainer.new()
	_text.add_theme_constant_override("separation", 8)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_sc.add_child(_text)
	_btns = VBoxContainer.new()
	_btns.add_theme_constant_override("separation", 10)
	_btns.alignment = BoxContainer.ALIGNMENT_END
	_side.add_child(_btns)
	if tab == "" and not tabs.is_empty():
		tab = tabs[0][0]
	_show_tabs()
	refresh()


func _show_tabs() -> void:
	for c in _tab_row.get_children():
		_tab_row.remove_child(c)
		c.queue_free()
	for d in tabs:
		var b: Bouton
		if d[0] == tab:
			b = Bouton.pill(d[1], Style.LAVANDE, d[2], 23)
			b.icon_size = 34.0
			b.custom_minimum_size = Vector2(b._fit().x - 10, 64)
		else:
			b = Bouton.disc(d[2], 64.0, Style.SABLE, Style.NUIT_DOUX)
			b.pressed.connect(func() -> void: show_tab(d[0]))
		b.set_meta("tab", d[0])
		_tab_row.add_child(b)


func show_tab(t: String) -> void:
	tab = t
	sel = ""
	_sc.scroll_vertical = 0
	_show_tabs()
	refresh()


func refresh() -> void:
	## Relit les données : grille puis fiche, sans perdre la position ni la sélection.
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var list := entries(tab)
	var found := false
	for e: Dictionary in list:
		if e.get("id", "") == sel and sel != "":
			found = true
	if not found:
		sel = ""
		for e: Dictionary in list:
			if e.get("id", "") != "":
				sel = e.id
				break
	for e: Dictionary in list:
		var c := new_cell(e)
		if e.get("id", "") == "":
			c.empty = true
		else:
			var id: String = e.id
			if e.has("tex"):
				c.tex = e.tex             # une ligne large a déjà choisi son image
			c.count = int(e.get("n", 0))
			c.dim = e.get("verrou", false)
			c.shadow = e.get("ombre", false)
			c.cap = e.get("cap", "")
			c.tint = e.get("teinte", Color.WHITE)
			c.mark = e.get("marque", "")
			if e.has("pastille"):
				c.swatch.assign(e.pastille)
			c.selected = id == sel
			c.set_meta("id", id)
			c.pressed.connect(func() -> void: choose(id))
		_grid.add_child(c)
	_empty.text = empty_text(tab) if list.is_empty() else ""
	_show_sheet()
	_layout()


func choose(id: String) -> void:
	sel = id
	for c: Case in _grid.get_children():
		if c.has_meta("id"):
			c.selected = c.get_meta("id") == id
	_text_sc.scroll_vertical = 0
	_show_sheet()
	_layout()                            # une fiche peut avoir plus de boutons que la précédente


func _show_sheet() -> void:
	for box: VBoxContainer in [_text, _btns]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var s: Dictionary = sheet(sel) if sel != "" else {}
	_icon.texture = s.get("tex")
	_icon.modulate = s.get("teinte", Color.WHITE)
	if s.is_empty():
		return
	_line(Style.title(s.get("nom", ""), 30))
	if s.get("sous", "") != "":
		_line(Style.label(s.sous, 21, s.get("sous_couleur", Style.CORAIL), Style.F_FORT))
	if s.get("desc", "") != "":
		_line(Style.label(s.desc, 23, Style.NUIT_DOUX))
	for l: Array in s.get("lignes", []):
		_text.add_child(_need(l))
	for b: Array in s.get("boutons", []):
		var p := Bouton.pill(b[0], b[1], b[2], 26)
		while p.custom_minimum_size.x > side_w and p.font_size > 18:
			p.font_size -= 1
			p.icon_size -= 1.5
			p.custom_minimum_size = p._fit()
		p.enabled = b[4] if b.size() > 4 else true
		p.silent = b.size() > 5
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.pressed.connect(b[3])
		_btns.add_child(p)


func _wrap(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = MOUSE_FILTER_IGNORE


func _line(l: Label) -> void:
	_wrap(l)
	_text.add_child(l)


func _need(l: Array) -> Control:
	## Ligne « image, texte » : matériau, récompense, horaire… Un cinquième élément s'écrit dessous, en petit : ce qu'il manque.
	if l.size() > 4 and String(l[4]) != "":
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(_need(l.slice(0, 4)))
		var under := Style.label(l[4], 19, Color("#b8483c"), Style.F_TEXTE)
		_wrap(under)
		v.add_child(under)
		return v
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	if l[0]:
		var t := TextureRect.new()
		t.texture = l[0]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(42, 42)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.modulate = l[3] if l.size() > 3 else Style.tint_of(l[0])
		h.add_child(t)
	var ok: bool = l[2] if l.size() > 2 else true
	var tx := Style.label(l[1], 22, Style.NUIT if ok else Color("#d65a4e"), Style.F_FORT)
	tx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tx.mouse_filter = MOUSE_FILTER_IGNORE
	# une ligne trop longue passe à la suite au lieu d'élargir la fiche
	var room_ := side_w - (62.0 if l[0] else 10.0)
	if tx.get_theme_font("font").get_string_size(Langue.t(l[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, tx.get_theme_font_size("font_size")).x > room_:
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size.x = room_
	h.add_child(tx)
	return h


func _layout() -> void:
	super()
	if _grid == null:
		return
	var top := 72.0 if tabs.size() > 1 else 0.0
	_tab_sc.visible = tabs.size() > 1
	_tab_sc.position = Vector2(0, -8)
	_tab_sc.size = Vector2(body.size.x, 72)
	var gw := body.size.x - side_w - 24.0
	_sc.position = Vector2(0, top)
	_sc.size = Vector2(gw, body.size.y - top)
	_grid.columns = maxi(1, int((gw - 12.0 + 8.0) / (cell.x + 8.0)))
	_empty.position = Vector2(30, top + 60)
	_empty.size = Vector2(body.size.x - 60, 160)      # rien à détailler à droite : le message se place au milieu
	_side.position = Vector2(body.size.x - side_w, top)
	_side.size = Vector2(side_w, body.size.y - top)
	var ih := clampf(_side.size.y * 0.27, 96.0, 140.0)
	_icon.position = Vector2(side_w * 0.5 - ih * 0.5, 0)
	_icon.size = Vector2(ih, ih)
	_btns.reset_size()
	var bh := _btns.get_combined_minimum_size().y
	_btns.size = Vector2(side_w, bh)
	_btns.position = Vector2(0, _side.size.y - bh)
	_text_sc.position = Vector2(0, ih + 6)
	_text_sc.size = Vector2(side_w, _side.size.y - ih - bh - 14)


static func need_lines(mat: Dictionary) -> Array:
	## Matériaux demandés, ce que l'on possède, ce qu'il manque et où le trouver.
	return Besoins.lines(Besoins.rows({"mat": mat}))
