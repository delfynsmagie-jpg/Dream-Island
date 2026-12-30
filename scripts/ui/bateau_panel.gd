class_name BateauPanel
extends LivrePanel
## Le petit bateau chez Nérée : sa couleur et son prix ; puis le carnet de bord, où s'écrit tout ce que l'on découvre en mer.

var _purse: Label


func _init(first := "") -> void:
	super("Le petit bateau", Vector2(1220, 680))
	side_w = 400.0
	cell = Vector2(150, 150)
	tabs = [["coque", "Le bateau", "ancre"], ["carnet", "Carnet de bord", "carnet"]]
	tab = first if first != "" else "coque"


static func picture(c: int) -> Texture2D:
	return load("res://assets/icons/objets/veh_bateau_%d.png" % c)


func _build() -> void:
	super()
	_purse = Style.title("", 30, Style.NUIT)
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_purse)
	refresh()


func _layout() -> void:
	super()
	if _purse:
		_purse.text = "%d piécettes" % int(Jeu.state.songes)
		_purse.reset_size()
		_purse.position = Vector2(card.size.x - _purse.size.x - 100, 26)


func entries(t: String) -> Array:
	var out := []
	if t == "coque":
		for c in Navigation.fiche()["var"].size():
			out.append({"id": str(c), "tex": picture(c), "marque": "valider" if Navigation.owned() and Vehicules.color_of(Navigation.ID) == c else ""})
		if sel == "" and Navigation.owned():
			sel = str(Vehicules.color_of(Navigation.ID))
		return out
	for id: String in Large.plan().ilots:
		var known := _known(id)
		out.append({"id": "ilot:" + id, "tex": Style.icon("ile" if known else "recherche"), "teinte": Style.MENTHE if known else Style.NUIT_DOUX, "marque": "valider" if known else ""})
	for id: String in Navigation.ESPECES:
		out.append({"id": id, "tex": Db.icon(id), "ombre": not Jeu.state.collection.has(id)})
	for id: String in Peche.GEANTS:
		out.append({"id": id, "tex": Db.icon(id), "teinte": Color("#7FB4D6"), "ombre": not Jeu.state.collection.has(id) and not id in Peche.sighted(), "marque": "etoile" if Jeu.state.collection.has(id) else ""})
	return out


static func _known(id: String) -> bool:
	return int(Jeu.state.stats.get("ilot_" + id, 0)) > 0


func sheet(k: String) -> Dictionary:
	if tab == "coque":
		return _hull(int(k))
	if k.begins_with("ilot:"):
		return _islet(k.trim_prefix("ilot:"))
	var it: Dictionary = Db.items[k]
	var got: bool = Jeu.state.collection.has(k)
	return {"tex": Db.icon(k), "teinte": Color.WHITE if got else Color(0.15, 0.17, 0.30, 0.75), "nom": it.nom if got else "Un poisson du large", "desc": it.desc if got else "Tu ne l'as pas encore remonté.", "lignes": Fiche.lines(k)}


func _hull(c: int) -> Dictionary:
	var v := Navigation.fiche()
	var mine := Navigation.owned()
	var l := []
	var b := []
	if mine and Vehicules.color_of(Navigation.ID) == c:
		l.append([Style.icon("valider"), "À toi. Il t'attend au ponton", true, Style.MENTHE])
	elif mine:
		l.append([Style.icon("songe"), "Repeindre : %d piécettes" % Vehicules.REPAINT, int(Jeu.state.songes) >= Vehicules.REPAINT, Color("#f7b531")])
		b.append(["Choisir cette couleur", Style.PECHE, "palette", func() -> void: _buy(c), true, true])
	elif not Navigation.open():
		l.append([Style.icon("verrou"), "Disponible au niveau %d" % Navigation.level(), false])
	else:
		l.append([Style.icon("songe"), "%d piécettes" % int(v.prix), int(Jeu.state.songes) >= int(v.prix), Color("#f7b531")])
		for id: String in v.mat:
			var have := Jeu.total(id)
			l.append([Db.icon(id), "%s sur %d" % [str(have) if have < 9999 else "Assez", int(v.mat[id])] if have < int(v.mat[id]) else Besoins.some(id, int(v.mat[id])), have >= int(v.mat[id]), Color.WHITE])
		b.append(["Acheter", Style.MENTHE, "songe", func() -> void: _buy(c), true, true])
	return {"tex": picture(c), "nom": v.nom, "desc": v.desc, "lignes": l, "boutons": b}


func _islet(id: String) -> Dictionary:
	var p: Dictionary = Large.plan().ilots[id]
	var st: Dictionary = Jeu.state.stats
	if not _known(id):
		return {"tex": Style.icon("recherche"), "teinte": Style.NUIT_DOUX, "nom": "Un îlot inconnu", "desc": "On raconte qu'il y a quelque chose %s de l'île. Prends la mer, et accoste pour écrire son nom ici." % Navigation.toward(id)}
	var l := [[Style.icon("carte"), "Il est %s de l'île" % Navigation.toward(id), true, Style.CORAIL]]
	match id:
		"phare":
			l.append([Style.icon("ampoule"), "La lampe brille toute la nuit" if Navigation.lit() else "Il manque sa lampe : %d verres polis" % Navigation.VERRES, Navigation.lit(), Color("#f7b531")])
		"tortue":
			l.append([Style.icon("coeur"), "Mamie Écaille parle peu. Écoute-la", true, Style.CORAIL])
		"epave":
			l.append([Style.icon("coffre"), "La marée remplit son coffre chaque nuit", true, Color("#f7b531")])
		"macareux":
			l.append([Style.icon("poisson"), "Un poisson contre trois plumes", true, Style.CIEL])
		"palmiers":
			l.append([Style.icon("arbre"), "Des noix de coco et de beaux coquillages", true, Style.MENTHE])
		"enigmes":
			var n := Enigmes.to_do()
			l.append([Style.icon("coffre"), "Le coffre est ouvert. Nouvelles épreuves lundi" if Enigmes.mine().ouvert else ("Le coffre peut s'ouvrir !" if n == 0 else "Épreuves de Maître Rébus : %d sur 3" % (3 - n)), n == 0, Style.LAVANDE])
	if int(st.get("tours_mer", 0)) > 0:
		l.append([Style.icon("ancre"), "Tours de l'île : %d  ·  record : %s" % [int(st.tours_mer), Course.text_time(float(Navigation.store().record))], true, Style.LAVANDE])
	if int(st.get("bouteilles", 0)) > 0:
		l.append([Style.icon("lettre"), "Bouteilles repêchées : %d" % int(st.bouteilles), true, Style.LAVANDE])
	return {"tex": Style.icon("ile"), "teinte": Style.MENTHE, "nom": p.nom, "desc": p.mot, "lignes": l}


func _buy(c: int) -> void:
	var first := not Navigation.owned()
	var why := Navigation.buy(c)
	if why != "":
		Son.play("refus", -6.0)
		_note(why)
		return
	Son.play("songes", -3.0)
	Settings.vibrate(15)
	refresh()
	_note("Il est à toi ! Il t'attend au bout du ponton." if first else "C'est repeint !")


func _note(t: String) -> void:
	var l := Style.label(t, 22, Style.CORAIL, Style.F_FORT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_child(l)
	_text_sc.set_deferred("scroll_vertical", 9999)
