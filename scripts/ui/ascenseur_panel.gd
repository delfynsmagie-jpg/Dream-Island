class_name AscenseurPanel
extends Panneau
## Les boutons de l'ascenseur des Hauts-de-Forme : chez soi, l'appartement témoin, et chez les joueurs qui sont en ville.

var flats: Immeuble

var _sc: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	super("L'ascenseur", Vector2(1000, 640))


func _build() -> void:
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.name = "Etages"
	_list.add_theme_constant_override("separation", 12)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_sc.add_child(_list)
	refresh()


func refresh() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if Appart.owned():
		var h := int(Appart.store().get("coeurs", 0))
		var v := _row("cle", Style.CORAIL, "Chez toi", "%d meuble%s%s" % [Appart.count(), "s" if Appart.count() > 1 else "", "  ·  %d cœur%s" % [h, "s" if h > 1 else ""] if h > 0 else ""], "Monter", "fleche_h", func() -> void: flats.go_up("moi"), Appart.here and Appart.mine())
		var doors := HBoxContainer.new()
		doors.name = "Portes"
		doors.add_theme_constant_override("separation", 10)
		v.add_child(doors)
		var l := Style.label("Ma porte :", 23, Style.NUIT_DOUX, Style.F_FORT)
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		doors.add_child(l)
		for k in Appart.PORTES.size():
			var on := int(Appart.store().porte) == k
			var b := Bouton.pill(Appart.PORTES[k], Style.LAVANDE if on else Style.SABLE, "", 22)
			b.ink = Color.WHITE if on else Style.NUIT
			b.pressed.connect(func() -> void:
				flats.set_door(k)
				refresh())
			doors.add_child(b)
	else:
		_row("cle", Style.CORAIL, "Un appartement à toi", "%d piécettes, une seule fois. Il reste à toi pour toujours." % Appart.PRIX, "Acheter", "songe", func() -> void:
			if flats.buy():
				refresh(), false)
	_row("oeil", Style.CIEL, "L'appartement témoin", "Meublé par Monsieur Paillasson, pour donner des idées", "Visiter", "fleche_h", func() -> void: flats.go_up(Appart.TEMOIN, {}, "Monsieur Paillasson"), Appart.here and Appart.host == Appart.TEMOIN)
	var n := 0
	for id: int in flats.mates():
		if not flats.doors.has(id):
			continue
		n += 1
		var door: int = flats.doors[id]
		var here: bool = Appart.here and Appart.host == Immeuble.home_key(id)
		var wait: bool = flats.ringing == id
		_row("profil", Style.MENTHE, "Chez %s" % flats.name_of(id), "On attend qu'il réponde…" if wait else ["Sa porte est ouverte", "Il faut sonner", "Sa porte est fermée"][door], "Un cœur" if here else ["Entrer", "Sonner", ""][door], "coeur" if here else ["fleche_h", "cloche", ""][door], func() -> void:
			if here:
				flats.heart(id)
			else:
				flats.ask_in(id), wait or door == 2 and not here)
	if n == 0:
		var l := Style.label("Aucun autre joueur n'a d'appartement ici en ce moment" if not flats.mates().is_empty() else "Quand d'autres joueurs sont en ville, leurs portes sont là", 23, Style.NUIT_DOUX)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(l)


func _row(icon: String, col: Color, title_: String, sub: String, go: String, go_icon: String, press: Callable, off: bool) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color.WHITE, 26, 18, 4))
	_list.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var i := Control.new()
	i.custom_minimum_size = Vector2(70, 70)
	i.draw.connect(func() -> void:
		i.draw_circle(Vector2(35, 35), 34, col, true, -1, true)
		i.draw_texture_rect(Style.icon(icon), Rect2(14, 14, 42, 42), false, Color.WHITE))
	h.add_child(i)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	t.add_theme_constant_override("separation", 0)
	h.add_child(t)
	t.add_child(Style.label(title_, 29, Style.NUIT, Style.F_TITRE))
	var s := Style.label(sub, 21, Style.NUIT_DOUX)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(s)
	if go != "":
		var b := Bouton.pill(go, Style.MENTHE if not off else Style.SABLE, go_icon, 25)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.enabled = not off
		b.modulate.a = 0.5 if off else 1.0
		b.pressed.connect(press)
		h.add_child(b)
	return v


func _layout() -> void:
	super()
	if _sc == null:
		return
	_sc.position = Vector2.ZERO
	_sc.size = body.size
	_list.custom_minimum_size.x = body.size.x - 20.0
