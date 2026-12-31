class_name MairiePanel
extends LivrePanel
## Dossiers de l'île : réputation expliquée point par point, projets à voter, nom de l'île.

var share: Partage

signal lit                           ## feu d'artifice commandé
signal works(b: String)              ## un grand ouvrage à poser sur la mer

const POINTS := {
	"batiments": ["Bâtiments", "maison", 130.0, "Chaque lieu ouvert donne une raison de passer."],
	"habitants": ["Habitants", "tete", 100.0, "Une île vivante, c'est d'abord des voisins."],
	"decor": ["Décoration", "meuble", 180.0, "Le nombre compte, la variété encore plus."],
	"nature": ["Nature", "fleur", 100.0, "Des fleurs, des arbres, et l'air sent bon."],
	"chemins": ["Chemins", "chemin", 70.0, "On visite mieux ce que l'on trouve facilement."],
	"amitie": ["Amitié", "coeur", 100.0, "Les habitants parlent de toi. En bien."],
	"maison": ["Ta maison", "cle", 40.0, "Les travaux du dedans se voient dehors."],
}

var _stars: Control


func _init() -> void:
	super(Mairie.island_name(), Vector2(1240, 676))
	side_w = 420.0
	cell = Vector2(126, 126)
	tabs = [["reputation", "Réputation", "mairie"], ["projets", "Projets", "marteau"]]


func _build() -> void:
	_stars = Control.new()
	_stars.mouse_filter = MOUSE_FILTER_IGNORE
	_stars.draw.connect(_draw_stars)
	card.add_child(_stars)
	super()


func _layout() -> void:
	super()
	if _stars:
		_stars.position = Vector2(card.size.x - 330, 18)
		_stars.size = Vector2(230, 50)


func show_works(b: String) -> void:
	## S'ouvre directement sur les plans d'un ouvrage.
	tab = "projets"
	sel = "mer:" + b


func _draw_stars() -> void:
	var n := int(Progres.reputation().etoiles)
	for k in 5:
		_stars.draw_texture_rect(Style.icon("etoile"), Rect2(Vector2(k * 44, 4), Vector2(42, 42)), false, Color("#f7b531") if k < n else Color(Style.NUIT, 0.15))


func entries(t: String) -> Array:
	var out := []
	if t == "reputation":
		var parts: Dictionary = Progres.reputation().parts
		out.append({"id": "nom", "tex": Style.icon("ile"), "teinte": Style.CORAIL, "cap": "Nom"})
		for k: String in POINTS:
			out.append({"id": k, "tex": Style.icon(POINTS[k][1]), "teinte": Style.LAVANDE.lerp(Style.MENTHE, clampf(float(parts[k]) / POINTS[k][2], 0.0, 1.0)), "cap": "%d %%" % roundi(100.0 * float(parts[k]) / POINTS[k][2])})
	else:
		for p: String in Mairie.PROJETS:
			var ok := Mairie.has(p)
			out.append({"id": p, "tex": Style.icon(_ic(p)), "teinte": Style.MENTHE if ok else Style.LAVANDE, "marque": "valider" if ok else "", "cap": "" if ok else str(int(Mairie.PROJETS[p].prix))})
		out.append({"id": "artifice", "tex": Style.icon("eclat"), "teinte": Style.CORAIL, "cap": str(Mairie.ARTIFICE)})
		for b: String in ChantierUI.OUVRAGES:
			if Db.points.has(b):
				var up := _built(b)
				out.append({"id": "mer:" + b, "tex": Db.icon("bat_" + b), "marque": "valider" if up else "", "verrou": not up and Jeu.level() < int(Db.batiments[b].niv) and not Jeu.loose(), "cap": "" if up else str(int(Db.batiments[b].prix))})
	return out


static func _ic(p: String) -> String:
	var i: String = Mairie.PROJETS[p].icone
	return i if ResourceLoader.exists("res://assets/icons/%s.png" % i) else "arbre"


func sheet(id: String) -> Dictionary:
	if tab == "reputation":
		if id == "nom":
			return {"tex": Style.icon("ile"), "teinte": Style.CORAIL, "nom": Mairie.island_name(), "desc": "Le nom apparaît sur la carte, sur ton profil et chez tes amis.", "boutons": [["Changer le nom", Style.LAVANDE, "message", _rename]]}
		var r := Progres.reputation()
		var d: Array = POINTS[id]
		return {"tex": Style.icon(d[1]), "teinte": Style.LAVANDE, "nom": d[0], "sous": "%d points sur %d" % [int(r.parts[id]), int(d[2])], "desc": d[3], "lignes": [[Style.icon("message"), "Conseil d'Aubin : %s" % r.conseil]]}
	if id.begins_with("mer:"):
		return _sea_sheet(id.substr(4))
	if id == "artifice":
		var on: bool = int(Jeu.state.calendrier.get("artifice", -1)) == Clock.today()
		return {"tex": Style.icon("eclat"), "teinte": Style.CORAIL, "nom": "Feu d'artifice ce soir", "desc": "De 21 h à 23 h, au-dessus de la mer. Apporte une couverture.", "lignes": [[Style.icon("songe"), "%d piécettes" % Mairie.ARTIFICE, int(Jeu.state.songes) >= Mairie.ARTIFICE, Color("#f7b531")]],
			"boutons": [["C'est prévu !" if on else "Allumer le ciel", Style.CORAIL, "eclat", func() -> void:
				if Jeu.spend(Mairie.ARTIFICE):
					Son.play("songes", -3.0)
					lit.emit()
				else:
					Son.play("refus", -6.0)
				refresh(), not on, true]]}
	var p: Dictionary = Mairie.PROJETS[id]
	var done := Mairie.has(id)
	var l := [[Style.icon("etoile"), p.effet]]
	if not done:
		l.append([Style.icon("songe"), "%d piécettes" % int(p.prix), int(Jeu.state.songes) >= int(p.prix), Color("#f7b531")])
	else:
		l.append([Style.icon("valider"), "Voté %s" % Saison.when(int(Jeu.home.projets[id])), true, Style.MENTHE])
	return {"tex": Style.icon(_ic(id)), "teinte": Style.MENTHE if done else Style.LAVANDE, "nom": p.nom, "desc": p.desc, "lignes": l,
		"boutons": [] if done else [["Voter le projet", Style.MENTHE, "valider", func() -> void:
			if await Mairie.launch(id, share):
				Son.play("quete", -3.0)
			else:
				Son.play("refus", -6.0)
			refresh(), true, true]]}


static func _built(b: String) -> bool:
	return Jeu.monde.batiments.values().any(func(o: Dictionary) -> bool: return o.b == b)


func _sea_sheet(b: String) -> Dictionary:
	## Son garage, l'aéroport, le quai des marchandises : on les bâtit une fois, à l'endroit que l'on veut.
	var sea: bool = b in ChantierUI.EN_MER
	var d: Dictionary = Db.batiments[b]
	var up := _built(b)
	var ready_ := Jeu.level() >= int(d.niv) or Jeu.loose()
	var l := []
	if up:
		l.append([Style.icon("valider"), "Déjà bâti. Pour le changer de côte : Bâtir, puis touche-le" if sea else "Déjà bâti. Pour le déplacer : Bâtir, puis touche-le", true, Style.MENTHE])
	else:
		l.append([Style.icon("etoile" if ready_ else "verrou"), "Niveau %d" % int(d.niv), ready_])
		l.append([Style.icon("songe"), "%d piécettes" % int(d.prix), int(Jeu.state.songes) >= int(d.prix), Color("#f7b531")])
		l.append_array(LivrePanel.need_lines(d.mat))
		l.append([Style.icon("chrono"), "Travaux : %s" % Ouvrages.text(Ouvrages.seconds_for(d)), true])
	var can: bool = Jeu.own() and ready_ and (Jeu.loose() or int(Jeu.state.songes) >= int(d.prix) and Jeu.has_all(d.mat))
	return {"tex": Db.icon("bat_" + b), "nom": d.nom, "sous": "Sur la mer, contre le rivage" if sea else "Où tu veux, sur ton île", "desc": d.desc, "lignes": l,
		"boutons": [] if up or not Jeu.own() else [["Choisir la place", Style.MENTHE, "marteau", func() -> void:
			closed.connect(func() -> void: works.emit(b), CONNECT_ONE_SHOT)
			close(), can, true]]}


func _rename() -> void:
	var p := SaisiePanel.new("Nom de l'île", String(Jeu.home.get("nom", "")), "Les Trois Vagues", 22, "Laisse vide pour garder « L'île %s »." % Style.de(String(Jeu.home.get("maire", Jeu.state.name))))
	p.check = Filtre.refuse
	p.written.connect(func(t: String) -> void:
		if not await share.orders.ask("nom", [t]):
			return
		Jeu.home["nom"] = t
		heading = Mairie.island_name()
		card.queue_redraw()
		refresh())
	add_child(p)
