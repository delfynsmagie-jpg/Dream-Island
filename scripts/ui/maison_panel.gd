class_name MaisonPanel
extends LivrePanel
## Les plans de la maison, à la mairie : chaque agrandissement, ce qu'il demande, et le temps des travaux.

signal works(level: int)

const ICONES := ["maison", "maison", "maison", "manger", "lit", "goutte", "livre", "descendre", "monter", "jeu"]


func _init() -> void:
	super("Agrandir ma maison", Vector2(1240, 676))
	side_w = 470.0
	tabs = [["maison", "Maison", "maison"]]
	sel = "travaux%d" % mini(int(Jeu.monde.maison.niveau) + 1, Plans.TRAVAUX.size() - 1)


func entries(_t: String) -> Array:
	var out := []
	var now := int(Jeu.monde.maison.niveau)
	var busy := int(Jeu.monde.maison.get("travaux", {}).get("l", 0))
	for l in range(2, Plans.TRAVAUX.size()):
		out.append({"id": "travaux%d" % l, "tex": Style.icon(ICONES[l] if l < ICONES.size() else "maison"), "teinte": Style.MENTHE if l <= now else (Style.LAVANDE if l == now + 1 else Style.NUIT_DOUX), "verrou": l > now + 1,
			"cap": "Fait" if l <= now else ("Travaux" if l == busy else ("" if l == now + 1 else "Ensuite"))})
	return out


func sheet(id: String) -> Dictionary:
	var l := int(id.trim_prefix("travaux"))
	var t: Dictionary = Plans.TRAVAUX[l]
	var now := int(Jeu.monde.maison.niveau)
	if l <= now:
		return {"tex": Style.icon("valider"), "teinte": Style.MENTHE, "nom": t.nom, "desc": "Ces travaux sont terminés. Pousse la porte pour en profiter !"}
	if Jeu.monde.maison.has("travaux"):
		var o: Dictionary = Jeu.monde.maison.travaux
		var mine := int(o.l) == l
		return {"tex": Style.icon("marteau"), "teinte": Style.CORAIL, "nom": t.nom, "sous": "Encore %s" % Ouvrages.text(Ouvrages.left(o)) if mine else "D'autres travaux sont en cours",
			"desc": "Les ouvriers y sont. " + Ouvrages.DORMIR if mine else "Un chantier à la fois : celui-ci pourra commencer juste après."}
	var need := Besoins.rows(t)
	var lines := Besoins.lines(need)
	lines.append([Style.icon("chrono"), "Durée des travaux : %s" % Ouvrages.text(Ouvrages.seconds_for(t))])
	var ok := l == now + 1 and Besoins.ready_(need)
	return {"tex": Style.icon("maison"), "teinte": Style.LAVANDE, "nom": t.nom, "sous": "Travaux précédents d'abord" if l > now + 1 else "", "desc": "La maison grandit aussi vue de dehors. Tes meubles restent bien à leur place.", "lignes": lines,
		"boutons": [["Commander les travaux", Style.MENTHE if ok else Color("#c9c3d8"), "marteau", func() -> void: _order(l), true, true]]}


func _order(l: int) -> void:
	var t: Dictionary = Plans.TRAVAUX[l]
	if l != int(Jeu.monde.maison.niveau) + 1 or Jeu.monde.maison.has("travaux") or not Besoins.ready_(Besoins.rows(t)) or not Jeu.has_all(t.mat) or not Jeu.spend(int(t.prix)):
		Son.play("refus", -6.0)
		return
	Jeu.use_all(t.mat)
	works.emit(l)
	close()
