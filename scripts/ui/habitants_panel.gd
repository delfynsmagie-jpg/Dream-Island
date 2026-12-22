class_name HabitantsPanel
extends LivrePanel
## Qui habite ici : caractère, anniversaire, lieu, amitié et goûts déjà découverts.


func _init() -> void:
	super("Habitants", Vector2(1200, 670))
	side_w = 430.0
	cell = Vector2(130, 138)


func entries(_t: String) -> Array:
	var out := []
	for id: String in ["aubin"] + Habitants.order():
		var known := Jeu.flag("rencontre_" + id)
		out.append({"id": id, "tex": CourrierPanel.face(id), "ombre": not known, "cap": Db.habitants[id].nom if known else "Niveau %d" % Habitants.level_of(id)})
	return out


func sheet(id: String) -> Dictionary:
	var h: Dictionary = Db.habitants[id]
	if not Jeu.flag("rencontre_" + id):
		return {"tex": Style.icon("recherche"), "teinte": Style.LAVANDE, "nom": "Quelqu'un viendra", "desc": "Au niveau %d de l'île, une tente se montera près du ponton." % Habitants.level_of(id) if Jeu.level() < Habitants.level_of(id) else "Une tente vient de se monter près du ponton. Va dire bonjour !"}
	var l := []
	var n := Jeu.hearts(id)
	l.append([Style.icon("coeur"), "%d cœur%s sur %d" % [n, "s" if n > 1 else "", Jeu.hearts_max()], true, Style.CORAIL])
	l.append([Style.icon("gateau"), "%d %s" % [int(h.anniversaire[1]), ProfilPanel.MOIS[int(h.anniversaire[0]) - 1]] if Saison.real() else "%s, jour %d" % [Saison.NOMS[Saison.ORDRE[(int(h.anniv_jeu) - 1) / 7]], (int(h.anniv_jeu) - 1) % 7 + 1]])
	var b: Dictionary = Db.batiments[h.lieu]
	if Habitants.state(id) == "installe":
		l.append([Style.icon(Main.BAT_ICONS.get(h.lieu, "maison")), "%s, %s" % [b.nom, Fiche.hours(b.get("heures", [0, 24])).to_lower()]])
	elif id != "aubin":
		l.append([Style.icon("maison"), "Attend son bâtiment : %s" % b.nom])
	var tastes: Dictionary = Jeu.state.habitants.get(id, {}).get("gouts", {})
	for g: Array in [["adore", "Adore", "coeur", Style.CORAIL], ["aime", "Aime", "joie", Style.MENTHE], ["naime_pas", "N'aime pas", "moins", Style.NUIT_DOUX]]:
		var out := PackedStringArray()
		for it: String in tastes:
			if tastes[it] == g[0] and Db.items.has(it) and out.size() < 5:
				out.append(Db.item_name(it).to_lower())
		if not out.is_empty():
			l.append([Style.icon(g[2]), "%s : %s" % [g[1], ", ".join(out)], true, g[3]])
	if tastes.is_empty():
		l.append([Style.icon("cadeau"), "Offre-lui un cadeau pour découvrir ses goûts"])
	return {"tex": CourrierPanel.face(id), "nom": h.nom, "sous": "%s, %s" % [h.espece, String(h.personnalite).to_lower()], "sous_couleur": Color(h.couleur), "desc": "%s et porte un morceau de ciel : %s." % [String(h.metier).left(1).to_upper() + String(h.metier).substr(1), String(h.ciel).to_lower()], "lignes": l}
