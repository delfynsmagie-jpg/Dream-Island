class_name HabitantsPanel
extends LivrePanel
## Qui habite ici : caractère, anniversaire, lieu, amitié et goûts déjà découverts.


func _init() -> void:
	super("Habitants", Vector2(1200, 670))
	side_w = 430.0
	cell = Vector2(130, 138)
	if int(Jeu.state.stats.get("villes", 0)) > 0:
		tabs = [["ile", "Sur l'île", "maison"], ["ville", "À Belle-Étoile  %d / %d" % [Guide.townsfolk_met(), Db.habitants.keys().filter(Citadins.townie).size()], "paquebot"]]
	if int(Jeu.state.nuages.visites) > 0:
		if tabs.is_empty():
			tabs = [["ile", "Sur l'île", "maison"]]
		tabs.append(["ciel", "Là-haut  %d / 5" % Db.habitants.keys().filter(func(w: String) -> bool: return Celestes.is_one(w) and Jeu.flag("rencontre_" + w)).size(), "nuage"])
	var hermits := Db.habitants.keys().filter(Ermites.is_one)
	var met := hermits.filter(func(w: String) -> bool: return Jeu.flag("rencontre_" + w)).size()
	if met > 0 or Cimes.here() != "":
		if tabs.is_empty():
			tabs = [["ile", "Sur l'île", "maison"]]
		tabs.append(["loin", "Au bout du monde  %d / %d" % [met, hermits.size()], "braise"])
	if not tabs.is_empty():
		tab = "ville" if Jeu.in_town() else ("ciel" if Nuages.here() else ("loin" if Cimes.here() != "" else "ile"))


func entries(t: String) -> Array:
	var out := []
	if t in ["ville", "ciel", "loin"]:
		for id: String in Db.habitants.keys().filter({"ville": Citadins.townie, "ciel": Celestes.is_one, "loin": Ermites.is_one}[t]):
			var met := Jeu.flag("rencontre_" + id)
			out.append({"id": id, "tex": CourrierPanel.face(id), "ombre": not met, "cap": Db.habitants[id].nom if met else "À rencontrer"})
		return out
	# les villageois de passage n'apparaissent qu'une fois rencontrés
	for id: String in ["aubin"] + Residents.ids().filter(func(w: String) -> bool: return Residents.at_home(w) != "" or Jeu.flag("rencontre_" + w) and not Citadins.is_one(w)) + Habitants.order():
		var known := Jeu.flag("rencontre_" + id)
		out.append({"id": id, "tex": CourrierPanel.face(id), "ombre": not known, "cap": Db.habitants[id].nom if known else ("En visite" if Residents.is_one(id) else "À rencontrer")})
	return out


func sheet(id: String) -> Dictionary:
	var h: Dictionary = Db.habitants[id]
	if not Jeu.flag("rencontre_" + id) and Celestes.is_one(id):
		return {"tex": Style.icon("nuage"), "teinte": Style.CIEL, "nom": "Quelqu'un d'en haut", "desc": "Au Monde des Nuages, chacun a son îlot. Passe les ponts, regarde bien : ils sont toujours là, mais ils n'appellent pas."}
	if not Jeu.flag("rencontre_" + id) and Ermites.is_one(id):
		return {"tex": Style.icon("braise" if Ermites.isle(id) == "volcan" else "neige"), "teinte": Style.CORAIL if Ermites.isle(id) == "volcan" else Style.CIEL, "nom": "Quelqu'un, tout là-bas", "desc": "%s a son habitant, un seul, et il ne quitte jamais sa maison. Au port, demande à Nérée de partir en voyage." % Voyages.ILES[Ermites.isle(id)].nom}
	if not Jeu.flag("rencontre_" + id) and Citadins.is_one(id):
		return {"tex": Style.icon("recherche"), "teinte": Style.LAVANDE, "nom": "Quelqu'un de la ville", "desc": "Il y a du monde à Belle-Étoile. Promène-toi, pousse les portes des boutiques, sonne aux immeubles : vous finirez par vous croiser."}
	if not Jeu.flag("rencontre_" + id) and Residents.is_one(id):
		return {"tex": Style.icon("recherche"), "teinte": Style.LAVANDE, "nom": "Le visiteur", "desc": "Il loge à la cabane, au bord de l'eau, à l'est du ponton. Va lui parler : il pourrait rester."}
	if not Jeu.flag("rencontre_" + id):
		var at: Dictionary = Db.batiments[h.lieu]
		return {"tex": Style.icon("recherche"), "teinte": Style.LAVANDE, "nom": "Quelqu'un à rencontrer", "desc": "Ses journées se passent ici : %s, %s. Passe dire bonjour !" % [at.nom, Fiche.hours(at.get("heures", [0, 24])).to_lower()]}
	var l := []
	var n := Jeu.hearts(id)
	l.append([Style.icon("coeur"), "%d cœur%s sur %d" % [n, "s" if n > 1 else "", Jeu.hearts_max()], true, Style.CORAIL])
	l.append([Style.icon("gateau"), "%d %s" % [int(h.anniversaire[1]), Saison.MOIS[int(h.anniversaire[0]) - 1]]])
	var b: Dictionary = Db.batiments[h.lieu]
	if Citadins.is_one(id) and not Citadins.on_island(id):
		if Citadins.keeper(id):
			l.append([Style.icon(b.get("icone", "maison")), "%s, %s" % [b.nom, Fiche.hours(b.get("heures", [0, 24])).to_lower()]])
		elif Residents.awaited() == id:
			l.append([Style.icon("ancre"), "Débarque dans %s sur ton île" % Clock.after()])
		elif Ermites.is_one(id):
			l.append([Style.icon("braise" if Ermites.isle(id) == "volcan" else "neige"), "Vit sur %s" % Style.low(Voyages.ILES[Ermites.isle(id)].nom)])
			l.append([Style.icon("quete"), "Questions : %d série%s sur 3" % [Ermites.done(id), "s" if Ermites.done(id) > 1 else ""]])
		elif Celestes.rare(id):
			l.append([Style.icon("nuage"), "Vit au Monde des Nuages"])
			l.append([Style.icon("etoile"), "Confiance : %d condition%s sur 5" % [Celestes.kept(id), "s" if Celestes.kept(id) > 1 else ""]])
		elif Residents.is_one(id):
			l.append([Style.icon("ancre"), "Rêve d'une île. Tu peux l'inviter à habiter sur la tienne."])
		else:
			l.append([Style.icon("maison"), "Habite Belle-Étoile"])
	elif Residents.is_one(id):
		var st := Residents.at_home(id)
		if st == "":
			l.append([Style.icon("ancre"), "En voyage. Une visite est toujours possible."])
		elif st == "tente" and Residents.invited(id):
			l.append([Style.icon("maison"), "Attend que tu choisisses l'endroit de sa maison"])
		elif st == "tente":
			l.append([Style.icon("tente"), "À la cabane encore %s" % ("aujourd'hui" if Residents.days_left() <= 1 else "%d jours" % Residents.days_left())])
		else:
			l.append([Style.icon("maison"), "%s, villageois %d sur %d" % [b.nom, Residents.settled().find(id) + 1, Residents.MAX]])
	elif Residents.at_home(id) == "installe":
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
	if Habitants.state(id) != "" and id != "aubin" and (not Jeu.away() or Jeu.abroad()):
		var f := Esprit.best_friend(id)
		if f != "":
			l.append([Style.icon("joie"), "%s %s" % [Esprit.bond_word(Esprit.bond(id, f)).capitalize().left(1) + Esprit.bond_word(Esprit.bond(id, f)).substr(1), Db.habitants[f].nom]])
		var ve := Esprit.vehicle(id)
		if Habitants.state(id) == "installe":
			l.append([Style.icon(ve[0]), "Se déplace en %s" % String(Db.vehicules[ve[0]].nom).to_lower()])
	if tastes.is_empty():
		l.append([Style.icon("cadeau"), "Offre-lui un cadeau pour découvrir ses goûts"])
	return {"tex": CourrierPanel.face(id), "nom": h.nom, "sous": "%s, %s" % [h.espece, String(h.personnalite).to_lower()], "sous_couleur": Color(h.couleur), "desc": "%s et porte un morceau de ciel : %s." % [String(h.metier).left(1).to_upper() + String(h.metier).substr(1), String(h.ciel).to_lower()], "lignes": l}
