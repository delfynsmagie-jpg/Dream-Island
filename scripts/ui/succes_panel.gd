class_name SuccesPanel
extends LivrePanel
## Les succès : ceux que l'on a gagnés, puis les plus proches. Les histoires et les idées du jour sont avec les quêtes (QuetesPanel).


func _init() -> void:
	super("Succès  %d / %d" % [Db.succes.keys().filter(func(id: String) -> bool: return Jeu.state.succes.has(id)).size(), Db.succes.size()], Vector2(1260, 670))
	side_w = 430.0


func entries(_t: String) -> Array:
	var ids := Db.succes.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _rank(a) > _rank(b))
	return ids.map(func(id: String) -> Dictionary:
		var ok: bool = Jeu.state.succes.has(id)
		return {"id": id, "tex": Style.icon(Db.succes[id].icone), "teinte": Color("#f2b33d") if ok else Color("#b9b3cc"), "marque": "valider" if ok else ""})


static func _rank(id: String) -> float:
	if Jeu.state.succes.has(id):
		return 10.0
	return float(Progres.value(Db.succes[id].mesure)) / float(Db.succes[id].n)


func sheet(id: String) -> Dictionary:
	var s: Dictionary = Db.succes[id]
	var ok: bool = Jeu.state.succes.has(id)
	var l := [[Style.icon("valider"), "Gagné %s" % Saison.when(int(Jeu.state.succes[id]))] if ok else [Style.icon("chrono"), "%d / %d" % [mini(Progres.value(s.mesure), int(s.n)), int(s.n)]], [Style.icon("songe"), "%d piécettes" % int(s.songes)]]
	if s.titre != "":
		l.append([Style.icon("profil"), "Titre : %s" % s.titre])
	return {"tex": Style.icon(s.icone), "teinte": Color("#f2b33d") if ok else Color("#b9b3cc"), "nom": s.nom, "desc": s.desc, "lignes": l}
