class_name CalendrierPanel
extends Panneau
## Le mois en cours, comme sur le calendrier de la cuisine : fêtes, rendez-vous, visiteurs et anniversaires, à leur vraie date.
## On y vient depuis la page des événements (AffichePanel, « Le mois »), et on y retourne par « En ce moment ».

signal list                          ## retour à la liste de ce qui se passe maintenant

const HAUT := 64.0                   ## le nom du mois et ses deux flèches
const RANG := 30.0                   ## les initiales des jours
const LOIN := 12                     ## mois que l'on peut feuilleter

var sel := 0                         ## jour choisi : un numéro de jour, comme ceux de Clock
var month := 0                       ## mois affiché : année × 12 + rang du mois

var _grid: Control
var _side: VBoxContainer
var _sc: ScrollContainer
var _prev: Bouton
var _next: Bouton
var _turn: Bouton


func _init() -> void:
	super("Calendrier", Vector2(1330, 684))      # même taille que les événements : on passe de l'un à l'autre sans que rien ne bouge
	sel = Clock.civil()
	month = month_of(sel)


static func month_of(n: int) -> int:
	var d := Clock.date(n)
	return int(d.year) * 12 + int(d.month) - 1


static func first_of(m: int) -> int:
	## Numéro du premier jour de ce mois.
	return int(Time.get_unix_time_from_datetime_dict({"year": m / 12, "month": m % 12 + 1, "day": 1, "hour": 12, "minute": 0, "second": 0})) / 86400


static func length(m: int) -> int:
	return first_of(m + 1) - first_of(m)


func _build() -> void:
	_grid = Control.new()
	_grid.draw.connect(_draw_grid)
	_grid.gui_input.connect(_touch)
	_grid.name = "Grille"
	body.add_child(_grid)
	_prev = Bouton.disc("fleche_g", 60, Style.SABLE, Style.NUIT)
	_prev.name = "Avant"
	_prev.pressed.connect(func() -> void: turn(-1))
	body.add_child(_prev)
	_next = Bouton.disc("fleche_d", 60, Style.LAVANDE, Color.WHITE)
	_next.name = "Apres"
	_next.pressed.connect(func() -> void: turn(1))
	body.add_child(_next)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 9)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_side)
	_turn = switch_(self, "En ce moment", "chrono", list.emit)
	turn(0)


static func switch_(p: Panneau, t: String, ic: String, what: Callable) -> Bouton:
	## Le bouton en haut à droite, entre la liste des événements et le mois entier.
	var b := Bouton.pill(t, Style.CIEL, ic, 24)
	b.name = "Bascule"
	b.pressed.connect(func() -> void:
		p.close()
		what.call_deferred())
	p.card.add_child(b)
	return b


static func place_switch(p: Panneau, b: Bouton) -> void:
	b.size = b.custom_minimum_size
	b.position = Vector2(p.card.size.x - b.size.x - 84.0, 14.0)


func turn(d: int) -> void:
	## Change de mois. On ne revient pas en arrière : ce qui est passé reviendra.
	var now := month_of(Clock.civil())
	month = clampi(month + d, now, now + LOIN)
	if d != 0:
		sel = Clock.civil() if month == now else first_of(month)
	_prev.enabled = month > now
	_next.enabled = month < now + LOIN
	_grid.queue_redraw()
	_fill()


func _layout() -> void:
	super()
	if _grid == null:
		return
	var w := body.size.x - 372.0
	_grid.position = Vector2.ZERO
	_grid.size = Vector2(w, body.size.y)
	_prev.position = Vector2(0, 0)
	_next.position = Vector2(w - 60.0, 0)
	_sc.position = Vector2(w + 24, 0)
	_sc.size = Vector2(348, body.size.y)
	place_switch(self, _turn)
	_grid.queue_redraw()


func _cell(n: int) -> Rect2:
	## La case d'un jour du mois affiché.
	var a := first_of(month)
	var k := n - a + Clock.weekday(a) - 1
	var rows := ceili((Clock.weekday(a) - 1 + length(month)) / 7.0)
	var s := Vector2(_grid.size.x / 7.0, (_grid.size.y - HAUT - RANG) / rows)
	return Rect2(Vector2((k % 7) * s.x, HAUT + RANG + (k / 7) * s.y), s).grow(-3)


static func events(n: int) -> Array:
	## Ce qui se passe ce jour-là : [[icône, nom, couleur, quand, quoi], …]. Couleur blanche : un visage, à montrer tel quel.
	var out := []
	var t := Themes.on(Clock.date(n))
	if t != "":
		var f: Dictionary = Themes.TOUS[t]
		out.append([Style.icon(f.icone), f.nom, Color(f.couleur), "Toute la journée", "L'île est décorée %s. Tes affaires ne bougent pas." % f.dates])
	var e := Evenements.of(n)
	if not e.is_empty():
		var told := "\n\nDéjà réussie une fois !" if Jeu.state.calendrier.get("reussies", {}).has(e.id) and Fetes.of(n).get("id", "") == e.id else ""
		out.append([Style.icon(Evenements.ICONS.get(e.icone, e.icone)), e.nom, Color(e.couleur), Fiche.hours(Evenements.hours(e)), String(e.desc) + told])
	if Clock.weekday(n) in Residents.ARRIVEES and not Jeu.creative():
		out.append([Style.icon("tente"), "Un visiteur arrive", Color("#f0955a"), "Dans la journée", "Quelqu'un de nouveau débarque à la cabane des visiteurs, au bord de l'eau."])
	for id: String in known().filter(func(w: String) -> bool: return is_birthday(w, n)):
		out.append([CourrierPanel.face(id), "Anniversaire %s" % Style.de(Db.habitants[id].nom), Color.WHITE, "", "Un cadeau compte double ce jour-là."])
	return out


static func is_birthday(who: String, n: int) -> bool:
	var d := Clock.date(n)
	var a: Array = Db.habitants[who].anniversaire
	return int(a[0]) == int(d.month) and int(a[1]) == int(d.day)


static func known() -> Array:
	## Seulement ceux que l'on connaît et qui vivent ici : les autres gardent leur surprise.
	return Habitants.present().filter(func(w: String) -> bool: return w == "aubin" or Jeu.flag("rencontre_" + w))


func _draw_grid() -> void:
	var w := _grid.size.x
	var title := "%s %d" % [Saison.cap(Saison.MOIS[month % 12]), month / 12]
	_grid.draw_string(Style.F_TITRE, Vector2(0, 44), Langue.t(title), HORIZONTAL_ALIGNMENT_CENTER, w, 34, Style.NUIT)
	for k in 7:
		_grid.draw_string(Style.F_FORT, Vector2(k * w / 7.0, HAUT + 22.0), Saison.cap(Langue.t(String(Saison.JOURS[k])).left(3)), HORIZONTAL_ALIGNMENT_CENTER, w / 7.0, 19, Style.NUIT_DOUX)
	var now := Clock.civil()
	var a := first_of(month)
	for n in range(a, a + length(month)):
		var r := _cell(n)
		var here := n == now
		var gone := n < now
		var back := Style.SOLEIL.lightened(0.45) if here else (Color(1, 1, 1, 0.45) if gone else Color.WHITE)
		_grid.draw_style_box(Style.box(back, 16, 0, 0, 5 if n == sel else (4 if here else 2), Style.LAVANDE if n == sel else (Style.SOLEIL if here else Color(Style.SABLE, 0.95))), r)
		_grid.draw_string(Style.F_TITRE, r.position + Vector2(11, 27), str(n - a + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Style.NUIT, 0.45 if gone else 1.0))
		if gone:
			continue
		var ev := events(n)
		# un ou deux dessins tiennent à côté du chiffre ; au-delà, on les range sur deux lignes
		var rows := 1 if ev.size() < 3 else 2
		var low := ev.size() if rows == 1 else ceili(ev.size() / 2.0)
		var d := minf((r.size.y - 10.0 - 3.0 * rows) / rows, (r.size.x - 46.0 - 4.0) * 0.5)
		if ev.size() == 1:
			d = minf(46.0, r.size.y - 14.0)
		for k in ev.size():
			var up := k >= low
			var c := Vector2(r.end.x - 7.0 - d * 0.5 - ((ev.size() - low if up else low) - 1 - (k - low if up else k)) * (d + 4.0), r.end.y - 6.0 - d * 0.5 - (d + 3.0 if up else 0.0))
			if ev[k][2] == Color.WHITE:
				_grid.draw_texture_rect(ev[k][0], Rect2(c - Vector2.ONE * d * 0.54, Vector2.ONE * d * 1.08), false)
			else:
				_grid.draw_circle(c, d * 0.5, ev[k][2], true, -1, true)
				_grid.draw_texture_rect(ev[k][0], Rect2(c - Vector2.ONE * d * 0.31, Vector2.ONE * d * 0.62), false, Color.WHITE)


func _touch(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION:
		p = e.position
	if p == Vector2.INF:
		return
	for n in range(first_of(month), first_of(month + 1)):
		if _cell(n).has_point(p):
			sel = n
			Son.ui()
			_grid.queue_redraw()
			_fill()
			return


func _fill() -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	_line("%s %s" % [Saison.cap(Saison.JOURS[Clock.weekday(sel) - 1]), Saison.words(sel)], 30, Style.NUIT, Style.F_TITRE)
	var d := sel - Clock.civil()
	_line("Aujourd'hui" if d == 0 else ("Demain" if d == 1 else ("Dans %d jours" % d if d > 0 else "C'est passé")), 21, Style.CORAIL, Style.F_FORT)
	var l := events(sel)
	for e: Array in l:
		_side.add_child(CartePanel._row(e[0], e[1], e[2]))
		if e[3] != "":
			_line(e[3], 21, Style.NUIT_DOUX, Style.F_FORT)
		_line(e[4], 22, Style.NUIT_DOUX)
	if l.is_empty():
		_line("Rien de prévu. C'est souvent le meilleur programme.", 22, Style.NUIT_DOUX)
	var next_ := _birthdays()
	if not next_.is_empty():
		_line("Prochains anniversaires", 24, Style.NUIT, Style.F_TITRE)
		for x: Array in next_.slice(0, 4):
			_side.add_child(CartePanel._row(CourrierPanel.face(x[1]), "%s : %s" % [Db.habitants[x[1]].nom, Saison.words(x[0])], Color.WHITE))
	_line("Une fête manquée revient bientôt. Rien ne se perd.", 19, Color(Style.NUIT_DOUX, 0.8))


static func _birthdays() -> Array:
	## [[jour, qui], …] : les anniversaires à venir de ceux qu'on connaît, du plus proche au plus lointain.
	var out := []
	var y := int(Clock.date().year)
	for id: String in known():
		var a: Array = Db.habitants[id].anniversaire
		for k in 2:
			var n := first_of((y + k) * 12 + int(a[0]) - 1) + int(a[1]) - 1
			if n >= Clock.civil():
				out.append([n, id])
				break
	out.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	return out


func _line(t: String, s: int, col: Color, f: Font = Style.F_TEXTE) -> void:
	var l := Style.label(t, s, col, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = MOUSE_FILTER_IGNORE
	_side.add_child(l)
