class_name BoutiquePanel
extends LivrePanel
## Acheter et vendre. Le prix est toujours écrit avant de toucher le bouton.

var shop := ""

var _purse: Label


func _init(s := "boutique") -> void:
	shop = s
	super(Commerce.SHOPS[s].titre, Vector2(1280, 680))
	side_w = 390.0
	tabs = [["acheter", "Acheter", "boutique"], ["vendre", "Vendre", "vendre"]]
	if s in Commerce.DRAPERS:
		tabs = [["acheter", {"h": "Pour homme", "f": "Pour femme"}.get(Jeu.corps(), "Acheter"), "cintre"], ["vendre", "Revendre", "vendre"]]
	elif s == "jardinerie":
		tabs = [["acheter", "Graines et plants", "graine"], ["parcelles", "Parcelles", "champ"], ["animaux", "Animaux", "patte"], ["vendre", "Vendre", "vendre"]]
	elif s == "cargo":
		tabs = [["ressources", "Ressources", "coffre"], ["meubles", "Meubles", "meuble"], ["habits", "Vêtements", "cintre"], ["vivres", "À manger, à planter", "manger"]]
	elif s in ["marche", "octave"]:
		tabs = [["acheter", "Acheter", "boutique"]]


func _build() -> void:
	super()
	_purse = Style.title("", 30, Style.NUIT)
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_purse)
	_count()


func _count() -> void:
	_purse.text = "%d piécettes" % int(Jeu.state.songes)
	_purse.reset_size()


func _layout() -> void:
	super()
	if _purse:
		_purse.reset_size()
		_purse.position = Vector2(card.size.x - _purse.size.x - 100, 26)


func refresh() -> void:
	super()
	if _purse:
		_count()
		_layout()


func entries(t: String) -> Array:
	var out := []
	if t != "vendre":
		for s: Dictionary in Commerce.today(shop):
			if shop == "jardinerie" and {"potager": "parcelles", "ferme": "animaux"}.get(Db.items[s.id].get("cat", ""), "acheter") != t:
				continue
			if shop == "cargo" and hold(s.id) != t:
				continue
			if s.has("niv"):
				out.append({"id": s.id, "tex": Commerce.icon_of(s.id), "verrou": true, "cap": "Niv. %d" % int(s.niv)})
				continue
			out.append({"id": s.id, "tex": Commerce.icon_of(s.id), "verrou": int(s.reste) <= 0, "cap": "%d" % int(s.prix) if int(s.reste) > 0 else ("à toi" if s.get("deja", false) else "vendu"), "marque": "vendre" if s.has("promo") else ""})
		return out
	if shop in Commerce.DRAPERS:
		for id: String in Commerce.wardrobe_for_sale():
			out.append({"id": id, "tex": Commerce.icon_of(id), "cap": "%d" % Commerce.clothes_price(id)})
		return out
	var hot := Commerce.hot(Clock.today(), int(Jeu.home.graine)) if shop == "boutique" else ""
	var ids := []
	for s: Array in Jeu.state.bag:
		if not ids.has(s[0]):
			ids.append(s[0])
	var more: Array = Jeu.pantry.keys().filter(func(id: String) -> bool: return not ids.has(id))
	more.sort_custom(func(a: String, b: String) -> bool: return Db.item_name(a) < Db.item_name(b))
	for id: String in ids + more:
		if Commerce.sellable(id) and _wanted(id) and Commerce.spare(id) > 0:
			var good: bool = Db.items[id].type in Commerce.SHOPS[shop].aime or Db.items[id].type == hot
			out.append({"id": id, "tex": Db.icon(id), "n": Commerce.spare(id), "marque": "plus" if good else ""})
	return out


static func hold(id: String) -> String:
	## Dans quel coin de la cale se range cet article.
	if id.begins_with("tenue:"):
		return "habits"
	var type: String = Db.items[id].type
	return "meubles" if type == "meuble" else ("vivres" if type in ["plat", "fruit", "legume", "produit", "graine", "pousse", "plant"] or id == "engrais" else "ressources")


func _keeper() -> String:
	return Db.habitants[Habitants.keeper(shop)].nom


func _wanted(id: String) -> bool:
	## Le musée ne rachète que ce qu'il expose déjà.
	return shop != "musee" or (Db.items[id].type in ["insecte", "fossile", "poisson"] and Jeu.state.musee.has(id))


func empty_text(t: String) -> String:
	if shop in Commerce.DRAPERS and t == "vendre":
		return "%s reprend à moitié prix les vêtements que tu ne portes pas. Pour l'instant, il n'y en a pas." % _keeper()
	return "La vitrine est vide aujourd'hui." if t != "vendre" else "Rien à vendre. Va donc secouer quelques arbres."


func sheet(id: String) -> Dictionary:
	if tab == "vendre":
		return _sell_sheet(id)
	for s: Dictionary in Commerce.today(shop):
		if s.id != id:
			continue
		var l := [[Style.icon("songe"), "%d piécettes" % int(s.prix) + (" au lieu de %d" % int(s.promo) if s.has("promo") else ""), int(Jeu.state.songes) >= int(s.prix), Color("#f7b531")]]
		if not id.contains(":"):
			l.append([Style.icon("coffre"), "Tu en as %d" % Jeu.total(id)] if Jeu.total(id) > 0 else [Style.icon("etoile"), "Il en reste %d" % int(s.reste)])
		var b := []
		if s.has("niv"):
			l[1] = [Style.icon("verrou"), "Se débloque au niveau %d" % int(s.niv), false]
			return {"tex": Commerce.icon_of(id), "nom": Commerce.name_of(id), "sous": PotagerPanel.special(id) if Potager.is_plot(id) else "Bientôt en vitrine", "desc": Commerce.desc_of(id), "lignes": l}
		if s.get("deja", false):
			l.append([Style.icon("valider"), "Il est déjà à toi", true, Style.MENTHE])
			if id.begins_with("tenue:"):
				b.append(["Porter", Style.LAVANDE, "cintre", func() -> void: _wear(id)])
		else:
			b.append(["Acheter", Style.MENTHE, "songe", func() -> void: _buy(id, 1), int(s.reste) > 0, true])
			if int(s.reste) >= 5 and int(Jeu.state.songes) >= int(s.prix) * 5:
				b.append(["Acheter 5 : %d" % (int(s.prix) * 5), Style.CIEL, "plus", func() -> void: _buy(id, 5), true, true])
		return {"tex": Commerce.icon_of(id), "nom": Commerce.name_of(id), "sous": PotagerPanel.special(id) if Potager.is_plot(id) else Commerce.SHOPS[shop].phrase, "desc": Commerce.desc_of(id), "lignes": l, "boutons": b}
	return {}


func _sell_sheet(id: String) -> Dictionary:
	if shop in Commerce.DRAPERS:
		var g := Commerce.clothes_price(id)
		return {"tex": Commerce.icon_of(id), "nom": Commerce.name_of(id), "sous": "Repris à moitié prix", "desc": "%s le recoudra, le rangera, et le remettra peut-être en vitrine." % _keeper(),
			"lignes": [[Style.icon("songe"), "%d piécettes" % g, true, Color("#f7b531")]], "boutons": [["Revendre : %d" % g, Style.CORAIL, "vendre", func() -> void: _sell_clothes(id), true, true]]}
	var n := Commerce.spare(id)
	var one := Commerce.offer(id, shop)
	var l := [[Style.icon("songe"), "%d piécettes l'unité" % one if n > 1 else "%d piécettes" % one, true, Color("#f7b531")]]
	if one > int(Db.items[id].valeur):
		l.append([Style.icon("plus"), "Mieux payé ici aujourd'hui", true, Style.MENTHE])
	if shop == "boutique":
		l.append([Style.icon("recherche"), "Grisou cherche %s" % Commerce.TYPES[Commerce.hot(Clock.today(), int(Jeu.home.graine))], true, Style.CORAIL])
	var b := [["Vendre 1 : %d" % one if n > 1 else "Vendre : %d" % one, Style.CORAIL, "vendre", func() -> void: _sell(id, 1), true, true]]
	if n >= 10:
		b.append(["Vendre 5 : %d" % (one * 5), Style.PECHE, "vendre", func() -> void: _sell(id, 5), true, true])
	if n > 1:
		b.append(["Tout (%d) : %d" % [n, one * n], Style.LAVANDE, "songe", func() -> void: _sell(id, n), true, true])
	return {"tex": Db.icon(id), "nom": Db.item_name(id), "sous": "Tu en as %d" % n, "lignes": l, "boutons": b}


func _buy(id: String, n: int) -> void:
	var why := Commerce.buy(shop, id, n)
	if why != "":
		Son.play("refus", -6.0)
		_text_note(why)
		return
	Son.play("songes", -3.0)
	Settings.vibrate(15)
	refresh()


func _sell(id: String, n: int) -> void:
	if Commerce.sell(shop, id, n) > 0:
		Son.play("songes", -3.0, 1.1)
		Settings.vibrate(15)
	refresh()


func _sell_clothes(id: String) -> void:
	if Commerce.sell_clothes(id) > 0:
		Son.play("songes", -3.0, 1.1)
		Settings.vibrate(15)
	refresh()


func _wear(id: String) -> void:
	var w := Db.wardrobe_item(id.trim_prefix("tenue:"))
	var l: Dictionary = Jeu.state.look.duplicate(true)
	l[w.slot] = [w.id, 0]
	Jeu.set_look(l)
	Jeu.stat("tenues")
	Son.play("ui_valider", -4.0)
	_text_note("C'est enfilé !")


func _text_note(t: String) -> void:
	## Petit message sous la fiche.
	var l := Style.label(t, 23, Style.CORAIL, Style.F_FORT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_child(l)
	_text_sc.set_deferred("scroll_vertical", 9999)
