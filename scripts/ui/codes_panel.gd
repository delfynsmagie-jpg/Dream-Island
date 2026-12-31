class_name CodesPanel
extends LivrePanel
## Les codes secrets : dix petits papiers cachés, un par endroit. Trouvé, tapé, c'est un cadeau.

const LIEUX := {"ile": ["Ton île", "ile"], "palmes": ["L'île aux Palmes", "arbre"], "givre": ["L'île de Givre", "neige"], "feuilles": ["L'île des Mille Feuilles", "feuille"], "ville": ["Belle-Étoile", "paquebot"], "nuages": ["Le Monde des Nuages", "nuage"],
	"volcan": ["L'île du Volcan", "braise"], "froid": ["L'île du Grand Froid", "neige"], "enigmes": ["L'Îlot aux Énigmes", "recherche"], "abysses": ["Les abysses", "bulles"]}

var tel: Telephone


func _init(t: Telephone) -> void:
	super("Codes secrets  %d / %d" % [Telephone.papers_used(), Db.telephone.papiers.size()], Vector2(1330, 684))
	tel = t
	side_w = 520.0
	cell = Vector2(620, 104)


func entries(_t: String) -> Array:
	return Db.telephone.papiers.map(func(p: Dictionary) -> Dictionary: return {"id": p.ou, "marque": ["", "lettre", "valider"][int(Telephone.store().papiers.get(p.ou, 0))]})


func new_cell(e: Dictionary) -> Case:
	var p := Telephone.paper(e.id)
	var n := int(Telephone.store().papiers.get(e.id, 0))
	var L: Array = LIEUX[e.id]
	return Tuile.new(cell, L[0], ["Un papier se cache quelque part", "Code trouvé : %s" % p.mot, "Cadeau reçu"][n], Style.icon(L[1]), [Style.SABLE.darkened(0.12), Style.CORAIL, Style.MENTHE][n])


func sheet(id: String) -> Dictionary:
	var p := Telephone.paper(id)
	var n := int(Telephone.store().papiers.get(id, 0))
	var l := []
	if n == 2:
		l.append([Style.icon("songe"), Besoins.coins(int(p.songes)), true])
		l.append([Db.icon(p.objet), Besoins.some(p.objet, int(p.n)), true])
	var b := [["Taper un code", Style.MENTHE, "crayon", _type]]
	return {"tex": Style.icon(LIEUX[id][1]), "teinte": Style.LAVANDE, "nom": LIEUX[id][0], "sous": ["Pas encore trouvé", "Code trouvé : %s" % p.mot, "Cadeau reçu"][n], "desc": p.indice, "lignes": l, "boutons": b}


func _type() -> void:
	var p := SaisiePanel.new("Taper un code", "", "ABC-12", 20, "Les majuscules et le tiret ne comptent pas. Un code ne sert qu'une fois.")
	p.check = func(t: String) -> String:
		var r := Telephone.enter_code(t)
		if not r.ok:
			return r.texte
		_won.call_deferred(r)
		return ""
	add_child(p)


func _won(r: Dictionary) -> void:
	Son.play("cadeau", -3.0)
	heading = "Codes secrets  %d / %d" % [Telephone.papers_used(), Db.telephone.papiers.size()]
	sel = r.papier.ou
	card.queue_redraw()
	refresh()
	tel.main.goals.check_all()
	tel.main.nouvelles.refresh()
	add_child(Question.new("Le code est bon !", "Tu reçois %s." % r.texte, "Merci !", ""))
	tel.main.save()
