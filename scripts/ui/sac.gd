class_name SacPanel
extends LivrePanel
## Sac, réserve de la maison et outils. En mode cadeau, on choisit ce que l'on offre.

signal chosen(id: String)
signal eaten(id: String)

var gift_mode := false
var ball: BallonOr                   ## le ballon d'or se sort d'ici


func _init(gift := false) -> void:
	super("Choisis un cadeau" if gift else "Mes affaires", Vector2(1240, 660))
	gift_mode = gift
	tabs = [["sac", "Sac", "sac_dos"], ["reserve", "Réserve", "coffre"], ["meubles", "Meubles", "meuble"], ["plantes", "Plantes", "fleur"]]
	if not gift:
		tabs.append(["outils", "Outils", "marteau"])


func entries(t: String) -> Array:
	var out := []
	match t:
		"sac":
			for s: Array in Jeu.state.bag:
				if Db.items.has(s[0]):
					out.append({"id": s[0], "tex": Db.icon(s[0]), "n": int(s[1])})
			while not gift_mode and out.size() < int(Jeu.state.bag_size):
				out.append({})
		"outils":
			for id: String in Jeu.state.outils:
				if Jeu.golden(id):
					continue                 # l'outil doré a pris sa place
				var left := Jeu.tool_left(id)
				out.append({"id": id, "tex": Db.icon(id), "cap": "Cassé" + ("e" if Db.items[id].genre == "f" else "") if left == 0 else ("%d %%" % ceili(left * 100.0 / float(Jeu.DUREE[id])) if left > 0 else ""), "ombre": left == 0})
			for id in ["grand_sac", "sac_infini"]:
				if int(Jeu.state.bag_size) >= int(Db.items[id].sac):
					out.append({"id": id, "tex": Db.icon(id)})
		_:
			var ids: Array = Jeu.pantry.keys().filter(func(id: String) -> bool: return Db.items.has(id) and _group(id) == t)
			ids.sort_custom(func(a: String, b: String) -> bool: return Db.items[a].nom < Db.items[b].nom)
			for id: String in ids:
				out.append({"id": id, "tex": Db.icon(id), "n": Jeu.stored(id)})
	return out


static func _group(id: String) -> String:
	return {"meuble": "meubles", "plant": "plantes", "pousse": "plantes"}.get(Db.items[id].type, "reserve")


func empty_text(t: String) -> String:
	return {
		"sac": "Ton sac est vide. Ramasse des coquillages, des fleurs ou des fruits sur l'île.",
		"reserve": "La réserve garde ce qui ne tient pas dans ton sac. Elle n'a pas de fond : on a vérifié.",
		"meubles": "Pas de meuble rangé. L'établi n'attend que toi.",
		"plantes": "Aucun plant en réserve. Avec une pelle, on peut déplacer les fleurs sauvages.",
		"outils": "Pas encore d'outil. L'établi sait en fabriquer.",
	}.get(t, "")


func sheet(id: String) -> Dictionary:
	var it: Dictionary = Db.items[id]
	var b := []
	if gift_mode:
		if Db.giftable(id):
			b.append(["Offrir", Style.CORAIL, "cadeau", func() -> void:
				chosen.emit(id)
				close()])
	elif tab == "sac":
		if it.get("mangeable", false) or it.type == "plat":
			b.append(["Manger", Style.MENTHE, "manger", func() -> void: _eat(id)])
		if id == "bouteille":
			b.append(["Ouvrir", Style.MENTHE, "message", _open_bottle])
		b.append(["Ranger", Style.CIEL, "coffre", func() -> void:
			Son.play("ranger", -6.0)
			Jeu.store(id, Jeu.count(id))
			refresh()])
	elif tab == "reserve":
		if it.get("mangeable", false) or it.type == "plat":
			b.append(["Manger", Style.MENTHE, "manger", func() -> void: _eat(id)])
		b.append(["Prendre", Style.CIEL, "sac_dos", func() -> void:
			if Jeu.unstore(id, Jeu.stored(id)) > 0:
				Son.play("prendre", -6.0)
			else:
				Son.play("refus", -8.0)
			refresh(), Jeu.can_add(id)])
	elif tab == "outils" and id == BallonOr.ID and ball != null:
		if ball.mine:
			b.append(["Ramasser", Style.CIEL, "sac_dos", func() -> void: close(); ball.pocket()])
		else:
			b.append(["Faire apparaître", Style.MENTHE, "foot", func() -> void: close(); ball.take_out.call_deferred()])
	return {"tex": Db.icon(id), "nom": it.nom, "desc": it.desc, "sous": _under(id, it), "boutons": b}


func _under(id: String, it: Dictionary) -> String:
	if it.type == "outil":
		var left := Jeu.tool_left(id)
		if left == 0:
			return "Cassé%s. L'établi sait en refaire %s" % (["e", "une"] if it.genre == "f" else ["", "un"])
		return "Ne s'use jamais" if left < 0 else "Encore %d fois avant de casser" % left
	if it.type == "amelioration":
		return "%d places" % int(it.sac)
	var t := "Se vend %d piécettes" % int(it.valeur)
	if it.type == "plat" and it.has("effet"):
		t = "%s, %d min" % [Effets.NOMS[it.effet[0]][0], int(it.effet[1])]
	return t if Jeu.open("boutique") or it.type == "plat" else ""


func _eat(id: String) -> void:
	if Jeu.use(id, 1):
		eaten.emit(id)
		refresh()


func _open_bottle() -> void:
	## Un message, et souvent le plan d'un objet que personne d'autre ne connaît.
	if not Jeu.use("bouteille", 1):
		return
	Son.play("bouchon", -4.0)
	Jeu.stat("bouteilles")
	var id := Jeu.learn_from("bouteille")
	var text := "« Si tu lis ceci, c'est que la mer a bien travaillé. »\n\nIl n'y a rien d'autre, à part quelques piécettes, encore humides."
	if id != "":
		text = "%s\n\nRecette apprise : %s" % [Db.secretes[id].mot, Db.item_name(id)]
		Son.play("succes", -5.0)
	else:
		Jeu.earn(60)
	refresh()
	add_child(LecturePanel.new("Message dans la bouteille", text))
