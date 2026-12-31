class_name MessagesPanel
extends LivrePanel
## Les messages du téléphone : à gauche, qui a écrit ; à droite, la conversation, et deux ou trois réponses toutes prêtes.

var tel: Telephone

var _shown := ""


func _init(t: Telephone) -> void:
	super("Messages", Vector2(1330, 684))
	tel = t
	side_w = 700.0
	cell = Vector2(460, 108)


func entries(_t: String) -> Array:
	## Le fil qui a bougé en dernier, d'abord.
	var f: Dictionary = Telephone.store().fils
	var l: Array = f.keys().filter(func(w: String) -> bool: return Db.habitants.has(w) and not (f[w] as Array).is_empty())
	l.sort_custom(func(a: String, b: String) -> bool:
		var x: Array = f[a][-1]
		var y: Array = f[b][-1]
		return x[2] * 24.0 + x[3] > y[2] * 24.0 + y[3])
	return l.map(func(w: String) -> Dictionary: return {"id": w})


func empty_text(_t: String) -> String:
	return "Personne n'a encore écrit. Fais connaissance avec les habitants : ils adorent bavarder."


func new_cell(e: Dictionary) -> Case:
	var l: Array = Telephone.store().fils[e.id]
	var last: String = Langue.t(l[-1][1])
	var c := Tuile.new(cell, Db.habitants[e.id].nom, last.left(46) + ("…" if last.length() > 46 else ""), CourrierPanel.face(e.id))
	c.badge = Telephone.unread_of(e.id)
	return c


func sheet(id: String) -> Dictionary:
	Telephone.read(id)
	tel.main.nouvelles.refresh()
	var b := []
	var t := Telephone.text_of(Telephone.store().att.get(id, ""))
	if not t.is_empty():
		for k in t.r.size():
			b.append([t.r[k][0], [Style.MENTHE, Style.CIEL, Style.LAVANDE][k % 3], "", func() -> void: _reply(id, k)])
	else:
		b.append(["Appeler", Style.MENTHE, "telephone", func() -> void:
			close()
			tel.call_one.call_deferred(id)])
	return {"nom": Db.habitants[id].nom, "boutons": b}


func _reply(id: String, k: int) -> void:
	var friends := Jeu.hearts(id)
	Telephone.answer(id, k)
	Son.play("message", -8.0, 1.15)
	Telephone.read(id)
	refresh()
	if Jeu.hearts(id) > friends:
		Son.play("coeur", -6.0)


func _show_sheet() -> void:
	super()
	if sel == "":
		return
	_icon.texture = null
	# la conversation : chacun de son côté
	for m: Array in Telephone.store().fils[sel]:
		_text.add_child(_bubble(m[1], int(m[0]) == 1, m[2], m[3]))
	_to_end.call_deferred()


func choose(id: String) -> void:
	super(id)
	for c: Case in _grid.get_children():
		if c is Tuile and c.has_meta("id"):
			(c as Tuile).badge = Telephone.unread_of(c.get_meta("id"))
			c.queue_redraw()


func refresh() -> void:
	super()
	if sel != "":
		choose(sel)


func _layout() -> void:
	## La conversation prend toute la hauteur : pas de grande image au-dessus.
	super()
	if _side == null:
		return
	_icon.visible = false
	var hb := _btns.get_combined_minimum_size().y if _btns.get_child_count() > 0 else 0.0
	_btns.position = Vector2(0, _side.size.y - hb)
	_btns.size = Vector2(side_w, hb)
	_text_sc.position = Vector2.ZERO
	_text_sc.size = Vector2(side_w, _side.size.y - hb - 12.0)


func _to_end() -> void:
	await get_tree().process_frame
	if is_instance_valid(_text_sc):
		_text_sc.scroll_vertical = 100000


func _bubble(t: String, mine: bool, day: int, hour: float) -> Control:
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Style.box(Style.MENTHE if mine else Color.WHITE, 26, 14, 3))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(v)
	var l := Style.label(t, 23, Color("#143d30") if mine else Style.NUIT)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	var wide := Style.F_TEXTE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(23)).x
	var most := side_w * 0.74
	if wide > most:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = most
	v.add_child(l)
	var when := Style.label(Telephone.when(day, hour), 16, Color(Style.NUIT, 0.55))
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	when.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(when)
	h.add_child(p)
	return h
