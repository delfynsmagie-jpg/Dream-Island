class_name AffichePanel
extends LivrePanel
## Le panneau des événements, en grand : une ligne par rendez-vous, avec l'heure et le temps qu'il reste. « Le mois » montre le calendrier.

signal show_place(p: Vector2, name_: String, icon: String)
signal month                         ## « Le mois » : les mêmes rendez-vous, et les anniversaires, sur le calendrier

var main_: Main

var _all := {}
var _t := 0.0
var _turn: Bouton


func _init(m: Main, which := "") -> void:
	super("Les jeux de Belle-Étoile" if Jeu.in_town() else "Événements", Vector2(1330, 684))
	main_ = m
	side_w = 500.0
	sel = which
	_read()
	if sel == "" and not _all.is_empty():
		sel = _all.keys()[0]


func _build() -> void:
	_turn = CalendrierPanel.switch_(self, "Le mois", "calendrier", month.emit)
	super()


func _read() -> void:
	_all.clear()
	for e: Dictionary in (main_.board.here() if Jeu.in_town() else main_.board.list()):
		_all[e.id] = e


func entries(_t2: String) -> Array:
	return _all.keys().map(func(id: String) -> Dictionary: return {"id": id})


func new_cell(e: Dictionary) -> Case:
	var x: Dictionary = _all[e.id]
	var c := Tuile.new(cell, x.nom, "%s\n%s" % [x.heures, x.s[0]], x.tex, x.couleur)
	c.tone = Color("#2f8a68") if x.s[1] else Style.NUIT_DOUX
	return c


func sheet(id: String) -> Dictionary:
	if not _all.has(id):
		return {}
	var x: Dictionary = _all[id]
	var l := [[Style.icon("chrono"), x.s[0], true, Style.MENTHE if x.s[1] else Style.CORAIL]]
	l.append_array(x.lignes)
	var b := []
	var o := main_.recess.offer() if Jeu.in_town() and id in ["cherche", "couleurs", "fanions", "soleil", "quiz", "peche", "parade"] and Recre.open_to_me() else {}
	if not o.is_empty() and ("cherche" if o.g == "cache" else String(o.g)) == id:
		l.push_front([Style.icon("amis"), "%s attend des joueurs" % main_.recess._name(o.id), true, Style.MENTHE])
		b.append(["Rejoindre", Style.MENTHE, "amis", func() -> void:
			close()
			main_.recess.join_soon(), true])
	if id == "avent" and Avent.open_() and main_.avent.here():
		b.append(["Ouvrir les portes", Style.MENTHE, "calendrier", func() -> void:
			close()
			main_.avent.open_panel.call_deferred(), true])
	if x.get("apercu", "") != "" and (Jeu.own() or Jeu.in_town()) and not Jeu.dream() or x.get("apercu", "") != "" and Jeu.in_town():
		b.append(["Voir en avance, 2 minutes", Style.LAVANDE, "oeil", func() -> void:
			close()
			main_.deco.preview(x.apercu), not main_.inside and main_.share.role == ""])
	if x.lieu != Vector2.INF and (Jeu.own() or Jeu.in_town()) and not main_.inside:
		b.append(["Voir sur la carte", Style.CIEL, "carte", func() -> void:
			close()
			show_place.emit.call_deferred(x.lieu, x.nom, x.repere), true])
	return {"tex": x.tex, "teinte": x.couleur, "nom": x.nom, "sous": x.heures, "desc": x.desc, "lignes": l, "boutons": b}


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _t < 2.0 or _grid == null:
		return
	_t = 0.0
	var was := _all.keys()
	_read()
	if _all.keys() != was:
		refresh()
		return
	for c: Case in _grid.get_children():
		if c is Tuile and c.has_meta("id"):
			var x: Dictionary = _all[c.get_meta("id")]
			(c as Tuile).text = "%s\n%s" % [x.heures, x.s[0]]
			c.queue_redraw()


func _layout() -> void:
	if body and _grid:
		cell = Vector2(maxf(320.0, body.size.x - side_w - 24.0 - 14.0), maxf(104.0, Style.ts(26) * 1.2 + Style.ts(20) * 2.9 + 22.0))
		for c: Case in _grid.get_children():
			c.custom_minimum_size = cell
	super()
	if _turn:
		CalendrierPanel.place_switch(self, _turn)
