class_name PlacesPanel
extends LivrePanel
## Les cinq places de l'île : qui habite où, et à qui proposer de reprendre la route.

var sys: Residents


func _init(s: Residents) -> void:
	super("Villageois  %d / %d" % [Residents.count(), Residents.MAX], Vector2(1080, 640))
	sys = s
	side_w = 430.0
	cell = Vector2(130, 138)


func entries(_t: String) -> Array:
	return Residents.settled().map(func(id: String) -> Dictionary: return {"id": id, "tex": CourrierPanel.face(id), "cap": Db.habitants[id].nom})


func empty_text(_t: String) -> String:
	return "Aucun villageois pour l'instant. Un visiteur arrive en bateau chaque mercredi et chaque samedi."


func sheet(id: String) -> Dictionary:
	var h: Dictionary = Db.habitants[id]
	var going: bool = Jeu.state.habitants.get(id, {}).get("part", 0) > 0
	var b := []
	if not going:
		b.append(["Lui dire au revoir", Style.PECHE, "ancre", func() -> void: _sure(id)])
	return {"tex": CourrierPanel.face(id), "nom": h.nom, "sous": "%s, %s" % [h.espece, String(h.personnalite).to_lower()], "sous_couleur": Color(h.couleur),
		"desc": "Fait ses valises : départ dans %s." % Clock.after() if going else "Au prochain tour, sa maison sera rangée et la place sera libre. L'amitié reste, et la visite aussi : on se recroisera.",
		"lignes": [[Style.icon("coeur"), "%d cœur%s" % [Jeu.hearts(id), "s" if Jeu.hearts(id) > 1 else ""], true, Style.CORAIL]], "boutons": b}


func _sure(id: String) -> void:
	var q := Question.new("Dire au revoir à %s ?" % Db.habitants[id].nom, "Son départ sera dans %s." % Clock.after(), "Oui, au revoir", "Non, reste !")
	q.answered.connect(func(yes: bool) -> void:
		if yes:
			if not await sys.main.share.orders.ask("depart", [id]):
				Son.play("refus", -6.0)
			refresh())
	add_child(q)
