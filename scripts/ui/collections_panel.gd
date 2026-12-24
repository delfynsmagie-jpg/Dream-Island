class_name CollectionsPanel
extends LivrePanel
## Tout ce que l'on a déjà rencontré, catégorie par catégorie, avec une fiche par élément.

var _count: Label


func _init(t := "") -> void:
	super("Collections", Vector2(1300, 684))
	side_w = 380.0
	cell = Vector2(104, 104)
	for id: String in Db.collections:
		tabs.append([id, Db.collections[id].nom, Db.collections[id].icone])
	tab = t


func _build() -> void:
	_count = Style.title("", 27, Style.LAVANDE)
	_count.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_count)
	super()


func refresh() -> void:
	super()
	var c := Progres.count_of(tab)
	_count.text = "%d / %d" % [c.x, c.y]
	_count.reset_size()
	_layout()


func _layout() -> void:
	super()
	if _count:
		_count.position = Vector2(card.size.x - _count.size.x - 100, 28)


func entries(t: String) -> Array:
	var out := []
	for id: String in Progres.members(t):
		var ok := Progres.has_member(id)
		out.append({"id": id, "tex": Commerce.icon_of(id), "ombre": not ok})
	return out


func sheet(id: String) -> Dictionary:
	var c := Progres.count_of(tab)
	var ok := Progres.has_member(id)
	var b := []
	if c.x >= c.y and not Jeu.state.succes.has("coll_" + tab):
		var g: Dictionary = Db.collections[tab].gain
		b.append(["Complète ! %s" % Db.item_name(g.objet), Style.SOLEIL.darkened(0.06), "cadeau", func() -> void:
			if Progres.claim(tab):
				Son.play("bravo", -3.0)
				refresh(), true, true])
	if id.begins_with("tenue:"):
		var w := Db.wardrobe_item(id.trim_prefix("tenue:"))
		return {"tex": Commerce.icon_of(id), "nom": w.name if ok else "Pas encore dans ta garde-robe", "sous": w.cat, "desc": Commerce.desc_of(id) if ok else String(w.get("verrou", "")), "boutons": b}
	var it: Dictionary = Db.items[id]
	if ok:
		return {"tex": Db.icon(id), "nom": it.nom, "sous": "Vaut %d piécettes" % int(it.valeur) if int(it.valeur) > 0 else "", "desc": it.desc, "lignes": Fiche.lines(id), "boutons": b}
	# on dit où chercher, pas ce que c'est
	var l := Fiche.lines(id)
	if it.type == "meuble":
		l.append([Style.icon("marteau"), "À fabriquer ou à trouver chez Grisou"])
	elif it.type == "plat":
		l.append([Style.icon("manger"), "Une recette à essayer en cuisine"])
	elif it.has("fleur"):
		l.append([Style.icon("fleur"), "Une fleur à planter ou à croiser"])
	return {"tex": Style.icon("recherche"), "teinte": Style.LAVANDE, "nom": "Encore un mystère", "sous": Db.collections[tab].nom, "desc": "Tu ne l'as pas encore rencontré.", "lignes": l, "boutons": b}
