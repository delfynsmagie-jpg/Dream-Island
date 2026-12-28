class_name RepasPanel
extends LivrePanel
## « À table ! » : tout ce qui se mange et se boit dans le sac et la réserve, avec ce que cela apporte. On touche, on mange.

signal eaten(id: String)


func _init() -> void:
	super("À table !", Vector2(1160, 640))
	side_w = 390.0


func entries(_t: String) -> Array:
	var l := []
	for id: String in Db.items:
		if Ventre.is_food(id) and Jeu.total(id) > 0:
			l.append(id)
	# d'abord ce qui remplit le mieux la jauge la plus vide
	var thirsty := Ventre.soif() < Ventre.faim()
	l.sort_custom(func(a: String, b: String) -> bool:
		var ga := Ventre.gives(a)
		var gb := Ventre.gives(b)
		return ga[1] > gb[1] if thirsty else ga[0] > gb[0])
	return l.map(func(id: String) -> Dictionary: return {"id": id, "tex": Db.icon(id), "n": Jeu.total(id)})


func empty_text(_t: String) -> String:
	return "Rien à manger pour l'instant.\n\nSecoue un arbre fruitier, cueille au potager ou passe au Café de l'Ours.\n\nPour boire : la fontaine, le puits, la rivière, ou n'importe quel étang."


func sheet(id: String) -> Dictionary:
	var it: Dictionary = Db.items[id]
	var g := Ventre.gives(id)
	var lines := []
	if g[0] > 0:
		lines.append([Style.icon("manger"), "Faim : +%d" % g[0], true, Color("#f08a4b")])
	if g[1] > 0:
		lines.append([Style.icon("goutte"), "Soif : +%d" % g[1], true, Color("#4fa8e8")])
	elif g[1] < 0:
		lines.append([Style.icon("goutte"), "C'est salé : ça donne soif", false, Color("#4fa8e8")])
	if it.has("effet"):
		lines.append([Style.icon("etoile"), "%s, %d min" % [Effets.NOMS[it.effet[0]][0], int(it.effet[1])], true, Style.LAVANDE])
	var drink: bool = g[1] > g[0]
	return {"tex": Db.icon(id), "nom": it.nom, "desc": it.desc, "sous": "Il t'en reste %d" % Jeu.total(id), "lignes": lines,
		"boutons": [["Boire" if drink else "Manger", Style.MENTHE, "goutte" if drink else "manger", func() -> void:
			if Jeu.use(id, 1):
				eaten.emit(id)
				refresh()]]}
