class_name HistoiresPanel
extends LivrePanel
## Histoires en cours, idées du jour et de la semaine, succès.


func _init(t := "histoires") -> void:
	super("Mes histoires", Vector2(1260, 670))
	side_w = 430.0
	tabs = [["histoires", "Histoires", "quete"], ["objectifs", "Idées du jour", "valider"], ["succes", "Succès", "medaille"]]
	tab = t


func entries(t: String) -> Array:
	var out := []
	match t:
		"histoires":
			for id: String in Missions.active():
				out.append({"id": id, "tex": CourrierPanel.face(Missions.who_of(id)), "marque": "valider" if Missions.ready_(id) else ""})
			for id: String in Missions.done():
				out.append({"id": id, "tex": CourrierPanel.face(Missions.who_of(id)), "verrou": true})
		"objectifs":
			var list := Progres.goals()
			for k in list.size():
				var g: Dictionary = list[k]
				var ok: bool = g.get("fait", false)
				out.append({"id": str(k), "tex": Style.icon(Progres.icon_of(g)), "teinte": Style.MENTHE if ok else (Style.LAVANDE if g.get("semaine", false) else Style.CORAIL), "cap": "Fait" if ok else "%d / %d" % [Progres.progress(g), int(g.n)]})
		"succes":
			var ids := Db.succes.keys()
			# les succès gagnés d'abord, puis les plus proches
			ids.sort_custom(func(a: String, b: String) -> bool: return _rank(a) > _rank(b))
			for id: String in ids:
				var ok: bool = Jeu.state.succes.has(id)
				out.append({"id": id, "tex": Style.icon(Db.succes[id].icone), "teinte": Color("#f2b33d") if ok else Color("#b9b3cc"), "marque": "valider" if ok else ""})
	return out


static func _rank(id: String) -> float:
	if Jeu.state.succes.has(id):
		return 10.0
	return float(Progres.value(Db.succes[id].mesure)) / float(Db.succes[id].n)


func empty_text(t: String) -> String:
	return "Aucune histoire en cours. Une bulle au-dessus d'un habitant, et l'aventure commence." if t == "histoires" else "Rien pour l'instant."


func sheet(id: String) -> Dictionary:
	match tab:
		"histoires":
			var who := Missions.who_of(id)
			var over := Missions.done().has(id)
			var l := []
			if not over:
				for p: Array in Missions.progress(id):
					l.append([p[0], "%s  %d / %d" % [p[1], int(p[2]), int(p[3])], int(p[2]) >= int(p[3])])
			var g := Missions.gain_of(id)
			var gain := []
			if int(g.get("songes", 0)) > 0:
				gain.append("%d piécettes" % int(g.songes))
			if g.has("objet"):
				gain.append(Db.item_name(g.objet))
			if not over and not gain.is_empty():
				l.append([Style.icon("cadeau"), " et ".join(PackedStringArray(gain))])
			return {"tex": CourrierPanel.face(who), "nom": Missions.title(id), "sous": Db.habitants[who].nom, "desc": "C'est fini, et bien fini. Un beau souvenir." if over else ("Tout est prêt : retourne voir %s." % Db.habitants[who].nom if Missions.ready_(id) else "Rien ne presse. %s attendra le temps qu'il faut." % Db.habitants[who].nom), "lignes": l}
		"objectifs":
			var g: Dictionary = Progres.goals()[int(id)]
			var week: bool = g.get("semaine", false)
			var ok: bool = g.get("fait", false)
			return {"tex": Style.icon(Progres.icon_of(g)), "teinte": Style.MENTHE if ok else Style.CORAIL, "nom": Progres.text_of(g), "sous": "Cette semaine" if week else "Aujourd'hui", "desc": "C'est fait ! Bravo." if ok else "Une simple idée, si le cœur t'en dit. Demain, il y en aura d'autres.",
				"lignes": [[Style.icon("chrono"), "%d / %d" % [int(g.n) if ok else Progres.progress(g), int(g.n)]], [Style.icon("songe"), "%d piécettes" % (350 if week else 70)]]}
		"succes":
			var s: Dictionary = Db.succes[id]
			var ok: bool = Jeu.state.succes.has(id)
			var l := [[Style.icon("valider"), "Gagné %s" % Saison.when(int(Jeu.state.succes[id]))] if ok else [Style.icon("chrono"), "%d / %d" % [mini(Progres.value(s.mesure), int(s.n)), int(s.n)]], [Style.icon("songe"), "%d piécettes" % int(s.songes)]]
			if s.titre != "":
				l.append([Style.icon("profil"), "Titre : %s" % s.titre])
			return {"tex": Style.icon(s.icone), "teinte": Color("#f2b33d") if ok else Color("#b9b3cc"), "nom": s.nom, "desc": s.desc, "lignes": l}
	return {}
