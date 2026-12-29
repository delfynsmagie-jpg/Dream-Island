class_name ReveilPanel
extends LivrePanel
## L'accueil de la pension : la nuit, on sonne la cloche et l'on appelle un marchand. Il descend en pantoufles et sort son carnet de
## commandes. Personne n'est obligé d'attendre le matin pour jouer.

var main: Main


func _init(m: Main) -> void:
	main = m
	super("Pension des Chapeaux", Vector2(1140, 640))
	side_w = 420.0
	cell = Vector2(150, 150)


func entries(_t: String) -> Array:
	return main.stalls.crew().filter(func(w: String) -> bool: return Commerce.SHOPS.has(Db.habitants[w].lieu)).map(func(w: String) -> Dictionary:
		return {"id": w, "tex": CourrierPanel.face(w), "teinte": Color(Db.habitants[w].get("couleur", "#8f7ee6")), "marque": "lit" if main.stalls.home(w) else ""})


func sheet(id: String) -> Dictionary:
	var h: Dictionary = Db.habitants[id]
	var b: String = h.lieu
	var hours := Marchands.hours(b)
	var in_ := main.stalls.home(id)
	var l := [[Style.icon("chrono"), "Boutique ouverte de %d h à %s" % [int(hours[0]), "minuit" if int(hours[1]) == 24 else "%d h" % (int(hours[1]) % 24)], true]]
	if b in Marchands.BOUTIQUES:
		l.append([Style.icon("boutique"), "Au marché le mercredi, le samedi et le dimanche, de 8 h à midi", true])
	return {"tex": CourrierPanel.face(id), "teinte": Color(h.get("couleur", "#8f7ee6")), "nom": h.nom, "sous": Db.batiments[b].nom,
		"desc": "Rentré pour la nuit. Un coup de cloche, et il descend avec son carnet de commandes." if in_ else ("À son étal, devant sa boutique." if main.stalls.at_stall(id) else "Au travail, dans sa boutique."),
		"lignes": l, "boutons": [["Sonner", Style.MENTHE, "cloche", _ring.bind(id), true]] if in_ else []}


func empty_text(_t: String) -> String:
	return "Personne n'a encore pris de chambre ici."


func _ring(id: String) -> void:
	closed.connect(func() -> void: main.stalls.wake(id), CONNECT_ONE_SHOT)
	close()
