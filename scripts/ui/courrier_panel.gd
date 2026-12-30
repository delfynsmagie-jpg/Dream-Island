class_name CourrierPanel
extends LivrePanel
## Lire son courrier, prendre les cadeaux, écrire aux habitants.

signal wrote(who: String, text: String, gift: String)


func _init() -> void:
	super("Courrier", Vector2(1260, 670))
	side_w = 520.0
	tabs = [["recu", "Lettres reçues", "lettre"], ["ecrire", "Écrire", "message"]]


func entries(t: String) -> Array:
	var out := []
	if t == "recu":
		for k in Jeu.state.courrier.size():
			var c: Dictionary = Jeu.state.courrier[k]
			out.append({"id": str(k), "tex": face(c.de), "teinte": Color.WHITE if Db.habitants.has(c.de) else Style.LAVANDE, "marque": "cadeau" if c.objet != "" else ("lettre" if not c.lu else ""), "verrou": c.lu and c.objet == "", "cap": Saison.brief(int(c.jour))})
	else:
		for who: String in Habitants.present():
			if Jeu.flag("rencontre_" + who):
				out.append({"id": who, "tex": face(who), "cap": Db.habitants[who].nom})
	return out


static func face(who: String) -> Texture2D:
	var p := "res://assets/icons/portraits/%s.png" % who
	return load(p) if ResourceLoader.exists(p) else Style.icon("lettre")


func empty_text(t: String) -> String:
	return "La boîte est vide. Elle sent encore un peu le papier." if t == "recu" else "Fais d'abord connaissance avec un habitant."


func sheet(id: String) -> Dictionary:
	if tab == "ecrire":
		var h: Dictionary = Db.habitants[id]
		return {"tex": face(id), "nom": h.nom, "sous": "%d cœur%s" % [Jeu.hearts(id), "s" if Jeu.hearts(id) > 1 else ""], "desc": "%s, %s. Une lettre fait toujours plaisir : la réponse arrive dans la demi-heure." % [h.personnalite, h.metier],
			"boutons": [["Écrire", Style.MENTHE, "message", func() -> void: _write(id)]]}
	var c: Dictionary = Jeu.state.courrier[int(id)]
	if not c.lu:
		c.lu = true
	var b := []
	if c.objet != "":
		b.append(["Prendre : %s" % Db.item_name(c.objet), Style.CORAIL, "cadeau", func() -> void:
			var it: String = c.objet
			c.objet = ""
			Son.play("cadeau", -4.0)
			Jeu.add_item(it, int(c.n))
			refresh()])
	elif Jeu.state.courrier.size() > 1:
		b.append(["Ranger au feu", Style.SABLE.darkened(0.05), "fermer", func() -> void:
			Jeu.state.courrier.remove_at(int(id))
			sel = ""
			refresh()])
	return {"tex": face(c.de), "teinte": Color.WHITE if Db.habitants.has(c.de) else Style.LAVANDE, "nom": c.titre, "sous": ("D'%s, %s" if Style.de(Courrier.sender(c.de)).begins_with("d'") else "De %s, %s") % [Courrier.sender(c.de), Saison.when(int(c.jour))], "desc": c.texte, "boutons": b}


func _write(who: String) -> void:
	var p := SaisiePanel.new("Pour %s" % Db.habitants[who].nom, "", "Écris quelques mots…", 180, "Tu pourras glisser un cadeau dans l'enveloppe juste après.")
	p.check = func(t: String) -> String: return "Une enveloppe vide, c'est un peu triste" if t == "" else Filtre.refuse(t)
	p.written.connect(func(t: String) -> void:
		var g := SacPanel.new(true)
		g.heading = "Un cadeau dans l'enveloppe ?"
		var got := [""]
		g.chosen.connect(func(i: String) -> void: got[0] = i)
		g.closed.connect(func() -> void:
			wrote.emit(who, t, got[0])
			refresh())
		add_child(g))
	add_child(p)
