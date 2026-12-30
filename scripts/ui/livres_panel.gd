class_name LivresPanel
extends LivrePanel
## Rayons de la bibliothèque. Certains livres apprennent une recette à qui les lit jusqu'au bout.


func _init() -> void:
	super("Bibliothèque", Vector2(1180, 660))
	side_w = 420.0
	cell = Vector2(124, 124)


static func read() -> Array:
	return Jeu.state.records.get_or_add("livres", [])


func entries(_t: String) -> Array:
	var out := []
	for id: String in Db.livres:
		var b: Dictionary = Db.livres[id]
		out.append({"id": id, "tex": Style.icon("livre"), "teinte": Color(b.couleur), "verrou": Jeu.level() < int(b.niv), "marque": "valider" if read().has(id) else ("marteau" if b.recette != "" else "")})
	return out


func sheet(id: String) -> Dictionary:
	var b: Dictionary = Db.livres[id]
	var ok := Jeu.level() >= int(b.niv)
	var l := []
	if b.recette != "":
		l.append([Db.icon(b.recette), "Recette : %s" % Db.item_name(b.recette), true])
	if read().has(id):
		l.append([Style.icon("valider"), "Déjà lu", true, Style.MENTHE])
	if not ok:
		l.append([Style.icon("verrou"), "Sur l'étagère du haut, niveau %d" % int(b.niv), false])
	return {"tex": Style.icon("livre"), "teinte": Color(b.couleur), "nom": b.titre, "sous": ("D'%s" if Style.de(b.auteur).begins_with("d'") else "De %s") % b.auteur, "desc": "%d page%s" % [b.pages.size(), "s" if b.pages.size() > 1 else ""], "lignes": l, "boutons": [["Lire", Style.CORAIL, "livre", func() -> void: _open_book(id), ok]]}


func _open_book(id: String) -> void:
	var p := PagesPanel.new(id)
	p.closed.connect(func() -> void: refresh())
	add_child(p)
