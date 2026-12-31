class_name AtiferPanel
extends LivrePanel
## La garde-robe des compagnons : chapeaux et capes, chez Brume ou depuis la page des animaux. Celui que l'on habille se choisit en haut.

var main_: Main
var pet := 0                         ## rang du compagnon que l'on habille


func _init(k := -1) -> void:
	super("Habiller ton compagnon", Vector2(1220, 670))
	side_w = 480.0
	cell = Vector2(138, 138)
	pet = k if k >= 0 else maxi(0, int(Compagnons.store().get("avec", 0)))
	for i in Compagnons.all().size():
		tabs.append(["p%d" % i, String(Compagnons.all()[i].n), "patte"])
	tab = "p%d" % pet


func entries(t: String) -> Array:
	pet = int(t.trim_prefix("p"))
	var p: Dictionary = Compagnons.all()[pet]
	return Atifer.TOUS.map(func(id: String) -> Dictionary:
		var fit := Atifer.fits(Compagnons.kind_of(p), id)
		return {"id": id, "tex": Db.icon("atifer_" + id), "marque": "valider" if id in Compagnons.wears(p) else ("" if Atifer.owns(id) else "songe"), "verrou": not fit})


func sheet(id: String) -> Dictionary:
	var p: Dictionary = Compagnons.all()[pet]
	var on: bool = id in Compagnons.wears(p)
	var fit := Atifer.fits(Compagnons.kind_of(p), id)
	var l := []
	var b := []
	if not fit:
		l.append([Style.icon("dragon" if Compagnons.stage(p) == 2 else "patte"), "Une cape glisserait sur sa selle" if Compagnons.stage(p) == 2 else "Pas facile de porter une cape, avec ce dos-là"])
	elif not Atifer.owns(id):
		l.append([Style.icon("songe"), Besoins.coins(Atifer.price(id)), int(Jeu.state.songes) >= Atifer.price(id), Besoins.OR])
		b.append(["L'acheter", Style.MENTHE, "boutique", func() -> void: _buy(id), int(Jeu.state.songes) >= Atifer.price(id)])
	elif on:
		b.append(["L'enlever", Style.PECHE, "annuler", func() -> void: _wear(id, false)])
	else:
		b.append(["Le lui mettre" if not Atifer.is_cape(id) else "La lui mettre", Style.MENTHE, "valider", func() -> void: _wear(id, true)])
	var q := p.duplicate()
	if fit:
		q["k2" if Atifer.is_cape(id) else "h"] = id
	return {"tex": Portraits.of(q), "nom": Atifer.label(id), "sous": "Pour %s" % p.n, "desc": "Acheté une fois, il va à tous tes compagnons." if not on else "Ça lui va très bien. Il le sait.", "lignes": l, "boutons": b}


func _buy(id: String) -> void:
	var why := Atifer.buy(id)
	if why != "":
		Son.play("refus", -6.0)
		return
	Son.play("songes", -4.0)
	_wear(id, true)


func _wear(id: String, on: bool) -> void:
	var p: Dictionary = Compagnons.all()[pet]
	p["k2" if Atifer.is_cape(id) else "h"] = id if on else ""
	Son.play("ui_valider", -4.0)
	Jeu.set_flag("atours_poses")
	main_.pets.refresh()
	if main_.pets.pet and on and pet == int(Compagnons.store().get("avec", -1)):
		main_.pets.pet.bete.hop(2)
	main_.goals.check_all()
	main_.save()
	refresh()
