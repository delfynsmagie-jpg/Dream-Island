class_name MuseePanel
extends LivrePanel
## Visite du musée, salle par salle : pièces exposées, places encore vides, dons.

var first := ""                      ## la fiche à montrer en ouvrant

var _count: Label


func _init(kind := "poisson") -> void:
	super("Musée", Vector2(1280, 680))
	side_w = 390.0
	cell = Vector2(108, 108)
	for k: String in Musee.KINDS:
		tabs.append([k, Musee.KINDS[k][0], Musee.KINDS[k][1]])
	tab = kind


func _build() -> void:
	_count = Style.title("", 27, Style.LAVANDE)
	_count.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_count)
	super()
	if first != "":
		choose(first)


func refresh() -> void:
	super()
	var m := Musee.members(tab)
	var r := Musee.rank(tab)
	_count.text = "%d / %d" % [Musee.count(tab), m.size()] + (", trophée de bronze à %d" % Musee.TROPHIES[tab][0] if r == 0 else (", trophée d'argent à %d" % Musee.TROPHIES[tab][1] if r == 1 else (", trophée d'or à %d" % Musee.TROPHIES[tab][2] if r == 2 else ", trophée d'or")))
	_count.reset_size()
	_layout()


func _layout() -> void:
	super()
	if _count:
		_count.position = Vector2(card.size.x - _count.size.x - 100, 28)


func entries(t: String) -> Array:
	var out := []
	for id: String in Musee.members(t):
		var got := Jeu.total(id) > 0 and not Musee.has(id)
		out.append({"id": id, "tex": Db.icon(id), "ombre": not Musee.has(id), "marque": "cadeau" if got else ""})
	return out


func sheet(id: String) -> Dictionary:
	var it: Dictionary = Db.items[id]
	if Musee.has(id):
		return {"tex": Db.icon(id), "nom": it.nom, "sous": "Exposé %s" % Saison.when(int(Musee.shown().get(id, Clock.today()))), "desc": it.desc, "lignes": Fiche.lines(id)}
	var known := Progres.known(id)
	var b := []
	if Jeu.total(id) > 0:
		b.append(["Donner", Style.MENTHE, "cadeau", func() -> void:
			if Musee.give(id):
				Son.play("cadeau", -3.0)
				refresh(), true, true])
	return {"tex": Db.icon(id) if known else Style.icon("recherche"), "teinte": Color.WHITE if known else Style.LAVANDE, "nom": it.nom if known else "Place à prendre", "sous": "Pas encore exposé", "desc": it.desc if known else "Un petit carton blanc attend son nom.", "lignes": Fiche.lines(id), "boutons": b}
