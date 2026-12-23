class_name CalendrierPanel
extends Panneau
## Une année de l'île sur une page : quatre saisons de sept jours, fêtes, rendez-vous et anniversaires.

var sel := 1

var _grid: Control
var _side: VBoxContainer
var _sc: ScrollContainer
var _from := Vector2.INF


func _init() -> void:
	super("Calendrier", Vector2(1280, 670))
	sel = Saison.year_day()


func _build() -> void:
	_grid = Control.new()
	_grid.draw.connect(_draw_grid)
	_grid.gui_input.connect(_touch)
	_grid.name = "Grille"
	body.add_child(_grid)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 9)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_side)
	_fill()


func _layout() -> void:
	super()
	if _grid == null:
		return
	var w := body.size.x - 372.0
	_grid.position = Vector2.ZERO
	_grid.size = Vector2(w, body.size.y)
	_sc.position = Vector2(w + 24, 0)
	_sc.size = Vector2(348, body.size.y)
	_grid.queue_redraw()


func _cell(y: int) -> Rect2:
	## Case d'un jour de l'année (1 à 28).
	var s := Vector2((_grid.size.x - 104.0) / 7.0, _grid.size.y / 4.0)
	return Rect2(Vector2(104.0 + ((y - 1) % 7) * s.x, ((y - 1) / 7) * s.y), s).grow(-4)


static func events(y: int) -> Array:
	## Ce qui se passe ce jour-là : [[icône, nom, couleur], …]
	var out := []
	var e := Fetes.of(y)
	if not e.is_empty():
		out.append([Style.icon(Evenements.ICONS.get(e.icone, e.icone)), e.nom, Color(e.couleur)])
	elif Evenements.SEMAINE.has((y - 1) % 7 + 1):
		var w: Dictionary = Evenements.SEMAINE[(y - 1) % 7 + 1]
		if Jeu.level() >= int(w.niv):
			out.append([Style.icon(w.icone), w.nom, Color(w.couleur)])
	if not Saison.real():
		for id: String in _known():
			if int(Db.habitants[id].anniv_jeu) == y:
				out.append([CourrierPanel.face(id), "Anniversaire %s" % Style.de(Db.habitants[id].nom), Color.WHITE])
	return out


static func _known() -> Array:
	## Seulement ceux que l'on connaît et qui vivent ici : les autres gardent leur surprise.
	return Habitants.present().filter(func(w: String) -> bool: return w == "aubin" or Jeu.flag("rencontre_" + w))


func _draw_grid() -> void:
	var now := Saison.year_day()
	var cols := {"printemps": "#f7a8c0", "ete": "#ffd166", "automne": "#f0955a", "hiver": "#8cc4f4"}
	for k in 4:
		var id: String = Saison.ORDRE[k]
		var r := Rect2(Vector2(0, k * _grid.size.y / 4.0), Vector2(96, _grid.size.y / 4.0)).grow(-4)
		_grid.draw_style_box(Style.box(Color(cols[id]), 22, 0, 0), r)
		_grid.draw_texture_rect(Style.icon({"printemps": "fleur", "ete": "soleil", "automne": "feuille", "hiver": "neige"}[id]), Rect2(r.get_center() - Vector2(24, 34), Vector2(48, 48)), false, Color.WHITE)
		var n: String = Saison.NOMS[id]
		var w := Style.F_FORT.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_grid.draw_string(Style.F_FORT, Vector2(r.get_center().x - w * 0.5, r.end.y - 14), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.NUIT)
	for y in range(1, 29):
		var r := _cell(y)
		var today := y == now
		_grid.draw_style_box(Style.box(Style.SOLEIL.lightened(0.45) if today else Color.WHITE, 18, 0, 0, 5 if y == sel else (4 if today else 2), Style.LAVANDE if y == sel else (Style.SOLEIL if today else Color(Style.SABLE, 0.95))), r)
		_grid.draw_string(Style.F_TITRE, r.position + Vector2(11, 27), str((y - 1) % 7 + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.NUIT)
		var ev := events(y)
		var d := minf(r.size.y - 44.0, 52.0) if ev.size() < 2 else minf(r.size.y - 52.0, 40.0)
		for k in ev.size():
			var c := Vector2(r.get_center().x + (k - (ev.size() - 1) * 0.5) * (d + 6.0), r.end.y - d * 0.5 - 12.0)
			if ev[k][2] == Color.WHITE:
				_grid.draw_texture_rect(ev[k][0], Rect2(c - Vector2.ONE * d * 0.56, Vector2.ONE * d * 1.12), false)
			else:
				_grid.draw_circle(c, d * 0.5, ev[k][2], true, -1, true)
				_grid.draw_texture_rect(ev[k][0], Rect2(c - Vector2.ONE * d * 0.31, Vector2.ONE * d * 0.62), false, Color.WHITE)


func _touch(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION:
		p = e.position
	if p == Vector2.INF:
		return
	for y in range(1, 29):
		if _cell(y).has_point(p):
			sel = y
			Son.ui()
			_grid.queue_redraw()
			_fill()
			return


func _fill() -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	var season: String = Saison.ORDRE[(sel - 1) / 7]
	_line("%s, jour %d" % [Saison.NOMS[season], (sel - 1) % 7 + 1], 30, Style.NUIT, Style.F_TITRE)
	var now := Saison.year_day()
	var d := posmod(sel - now, 28)
	_line("Aujourd'hui" if d == 0 else ("Demain" if d == 1 else "Dans %d jours" % d), 21, Style.CORAIL, Style.F_FORT)
	var e := Fetes.of(sel)
	var any := false
	if e.is_empty() and Evenements.SEMAINE.has((sel - 1) % 7 + 1) and Jeu.level() >= int(Evenements.SEMAINE[(sel - 1) % 7 + 1].niv):
		e = Evenements.SEMAINE[(sel - 1) % 7 + 1]
	if not e.is_empty():
		any = true
		_side.add_child(CartePanel._row(Style.icon(Evenements.ICONS.get(e.icone, e.icone)), e.nom, Color(e.couleur)))
		_line(Fiche.hours(Evenements.hours(e)), 21, Style.NUIT_DOUX, Style.F_FORT)
		_line(e.desc, 22, Style.NUIT_DOUX)
		if Jeu.state.calendrier.get("reussies", {}).has(e.get("id", "")) and e.has("jour"):
			_line("Déjà réussie une fois !", 21, Color("#3f9a7c"), Style.F_FORT)
	for id: String in _known():
		var h: Dictionary = Db.habitants[id]
		if not Saison.real() and int(h.anniv_jeu) == sel:
			any = true
			_side.add_child(CartePanel._row(CourrierPanel.face(id), "Anniversaire %s" % Style.de(h.nom), Color.WHITE))
			_line("Un cadeau compte double ce jour-là.", 21, Style.NUIT_DOUX)
	if not any:
		_line("Rien de prévu. C'est souvent le meilleur programme.", 22, Style.NUIT_DOUX)
	if Saison.real():
		_line("Anniversaires", 24, Style.NUIT, Style.F_TITRE)
		var l := _known()
		l.sort_custom(func(a: String, b: String) -> bool: return int(Db.habitants[a].anniversaire[0]) * 40 + int(Db.habitants[a].anniversaire[1]) < int(Db.habitants[b].anniversaire[0]) * 40 + int(Db.habitants[b].anniversaire[1]))
		for id: String in l:
			_side.add_child(CartePanel._row(CourrierPanel.face(id), "%s : %d %s" % [Db.habitants[id].nom, int(Db.habitants[id].anniversaire[1]), ProfilPanel.MOIS[int(Db.habitants[id].anniversaire[0]) - 1]], Color.WHITE))
	_line("Une fête manquée revient l'année suivante. Rien ne se perd.", 19, Color(Style.NUIT_DOUX, 0.8))


func _line(t: String, s: int, col: Color, f: Font = Style.F_TEXTE) -> void:
	var l := Style.label(t, s, col, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = MOUSE_FILTER_IGNORE
	_side.add_child(l)
