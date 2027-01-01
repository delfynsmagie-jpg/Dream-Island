class_name MarchePanel
extends LivrePanel
## Le marché des joueurs : acheter aux autres étals, voir le sien, y poser ce que l'on a récolté. Le prix se choisit parmi cinq, et le
## total est toujours écrit avant de toucher le bouton.

const HUMEURS := ["Petit prix", "Prix doux", "Bon prix", "Un peu cher", "Cher"]

var market: Marche
var from := ""                       ## l'étal devant lequel on se tient : ses marchandises viennent d'abord

var _purse: Label
var _n := 1
var _prix := 2                       ## lequel des cinq prix
var _for := ""                       ## l'objet dont on règle le prix
var _was := ""                       ## ce qui est affiché : on ne redessine que si quelque chose a changé, un doigt peut être posé dessus


func _init(m: Marche, stall := "", first := "acheter") -> void:
	super("Le marché des joueurs", Vector2(1280, 690))
	market = m
	from = stall
	side_w = 400.0
	tabs = [["acheter", "Acheter", "panier"], ["etal", "Mon étal", "etal"], ["vendre", "Vendre", "vendre"]]
	tab = first


func _build() -> void:
	super()
	_purse = Style.title("", 30, Style.NUIT)
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_purse)
	market.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	var now := str([tab, sel, entries(tab), market.trouble, market.dealing(), market.left, int(Jeu.state.songes), _n, _prix, _purse != null])
	if now == _was:
		return
	super()
	_was = str([tab, sel, entries(tab), market.trouble, market.dealing(), market.left, int(Jeu.state.songes), _n, _prix, _purse != null])
	if _purse:
		_purse.text = "%d piécettes" % int(Jeu.state.songes)
		_layout()


func _layout() -> void:
	super()
	if tab == "vendre" and _icon and sel != "":
		# les deux réglages et le total tiennent sans faire défiler
		var cut := _icon.size.y - 84.0
		_icon.size = Vector2(84, 84)
		_icon.position.x = side_w * 0.5 - 42.0
		_text_sc.position.y -= cut
		_text_sc.size.y += cut
	if _purse:
		_purse.reset_size()
		_purse.position = Vector2(card.size.x - _purse.size.x - 100, 26)


func entries(t: String) -> Array:
	var out := []
	match t:
		"acheter":
			for s: Dictionary in _order():
				for l: Array in s.lots:
					out.append({"id": "%s/%d" % [s.id, int(l[0])], "tex": Db.icon(l[1]), "n": int(l[2]), "cap": "%d" % int(l[3]), "marque": "" if s.has("habitant") else "profil"})
		"etal":
			var l := market.my_lots()
			for k in l.size():
				out.append({"id": "%s/%d/%d" % [l[k][4], int(l[k][0]), k], "tex": Db.icon(l[k][1]), "n": int(l[k][2]), "cap": "%d" % int(l[k][3]), "verrou": l[k][4] == "envoi"})
			for k in Marche.LOTS - l.size():
				out.append({"id": "libre%d" % k, "tex": Style.icon("plus"), "teinte": Style.MENTHE, "cap": "Libre"})
		"vendre":
			for x: Array in market.sellable():
				out.append({"id": x[0], "tex": Db.icon(x[0]), "n": int(x[1])})
	return out


func _order() -> Array:
	var l := market.others()
	for k in l.size():
		if l[k].id == from:
			l.push_front(l.pop_at(k))
			break
	return l


func empty_text(t: String) -> String:
	return "Rien à vendre pour l'instant. Ici, on vend ses récoltes, ses fruits, ses champignons, ce que donne la ferme, et de bons petits plats." if t == "vendre" else "Les étals sont vides. Reviens un peu plus tard !"


func sheet(id: String) -> Dictionary:
	match tab:
		"acheter":
			return _buy_sheet(id)
		"etal":
			return _mine_sheet(id)
	return _sell_sheet(id)


func _find(id: String) -> Array:
	## [étal, lot] d'une case de l'onglet « Acheter ».
	for s: Dictionary in market.others():
		for l: Array in s.lots:
			if "%s/%d" % [s.id, int(l[0])] == id:
				return [s, l]
	return []


static func mood(id: String, prix: int) -> String:
	var k := 0
	var all := Marche.prices(id)
	while k < 4 and prix > int(all[k]):
		k += 1
	return HUMEURS[k]


func _buy_sheet(id: String) -> Dictionary:
	var f := _find(id)
	if f.is_empty():
		return {}
	var s: Dictionary = f[0]
	var l: Array = f[1]
	var one := int(l[3])
	var n := int(l[2])
	var gold := int(Jeu.state.songes)
	if not s.has("habitant"):
		Langue.keep([s.nom])
	var lines := [[Style.icon("songe"), "%d piécettes l'unité" % one if n > 1 else "%d piécettes" % one, gold >= one, Besoins.OR], [Style.icon("balance"), mood(l[1], one), true, Style.LAVANDE]]
	if Jeu.total(l[1]) > 0:
		lines.append([Style.icon("coffre"), "Tu en as %d" % Jeu.total(l[1])])
	if market.trouble != "":
		lines.append([null, market.trouble, false])
	var b := [["Acheter 1 : %d" % one if n > 1 else "Acheter : %d" % one, Style.MENTHE, "songe", func() -> void: _buy(s, l, 1), not market.dealing() and gold >= one, true]]
	if n > 1:
		b.append(["Acheter les %d : %d" % [n, one * n], Style.CIEL, "panier", func() -> void: _buy(s, l, n), not market.dealing() and gold >= one * n, true])
	if not s.has("habitant"):
		b.append(["Ce nom ne va pas", Style.SABLE, "drapeau", func() -> void: _report(s)])
	return {"tex": Db.icon(l[1]), "nom": Db.item_name(l[1]), "sous": "L'étal de %s" % s.nom, "lignes": lines, "boutons": b}


func _mine_sheet(id: String) -> Dictionary:
	var m := Marche.mine()
	if id.begins_with("libre"):
		var lines := []
		if int(m.vendus) > 0:
			lines = [[Style.icon("etal"), "%d vendu%s depuis le début" % [int(m.vendus), "s" if int(m.vendus) > 1 else ""]], [Style.icon("songe"), "%d piécettes gagnées" % int(m.gagne), true, Besoins.OR]]
		if market.trouble != "":
			lines.append([null, market.trouble, false])
		return {"tex": Style.icon("etal"), "teinte": Style.CORAIL, "nom": "Une place libre", "desc": ("Pose ici ce que tu as récolté. Les autres joueurs l'achètent, même quand tu n'es pas là : les piécettes viennent toutes seules."
			if Marche.online() else "Pose ici ce que tu as récolté. Sans internet, ce sont les habitants qui achètent, au bout d'une demi-journée."), "lignes": lines,
			"boutons": [["Vendre quelque chose", Style.MENTHE, "vendre", func() -> void: show_tab("vendre")]]}
	var k := int(id.get_slice("/", 2))
	var all := market.my_lots()
	if k >= all.size():
		return {}
	var l: Array = all[k]
	var n := int(l[2])
	var sum := n * int(l[3])
	var lines := [[Style.icon("songe"), "%d piécettes en tout" % sum if n > 1 else "%d piécettes" % sum, true, Besoins.OR], [Style.icon("balance"), mood(l[1], int(l[3])), true, Style.LAVANDE]]
	if l[4] == "envoi":
		lines.append([Style.icon("chrono"), "En chemin vers le marché…"])
	else:
		lines.append([Style.icon("chrono"), _wait(l)])
	return {"tex": Db.icon(l[1]), "nom": Db.item_name(l[1]), "sous": "%d sur ton étal" % n, "lignes": lines, "boutons": [] if l[4] == "envoi" else [["Reprendre", Style.PECHE, "sac", func() -> void: market.take_back(l), not market.dealing()]]}


func _wait(l: Array) -> String:
	## Ce qui va se passer pour ce lot si personne ne vient.
	if Marche.wanted(l[1], int(l[3])):
		var h := (Marche.DEMI - float(l[5])) / 3600.0
		return "Sinon, un habitant l'achète dans %s" % Affiche.wait_text(h) if h > 0.02 else "Un habitant arrive pour l'acheter"
	var d := ceili((Marche.GARDE - float(l[5])) / 86400.0)
	return "Il revient dans ton sac dans %d jours" % d if d > 1 else "Il revient bientôt dans ton sac"


func _sell_sheet(id: String) -> Dictionary:
	if id != _for:
		_for = id
		_n = clampi(Jeu.total(id), 1, 5)
		_prix = 2
	_n = clampi(_n, 1, mini(Marche.PIECES, Jeu.total(id)))
	var one: int = Marche.prices(id)[_prix]
	var full := market.my_lots().size() >= Marche.LOTS
	var lines := [[Style.icon("songe"), "%d piécettes en tout" % (one * _n), true, Besoins.OR]]
	if full:
		lines.append([Style.icon("etal"), String(Marche.REFUS.plein), false])
	elif Marche.online() and int(market.left.poses) <= 0:
		lines.append([Style.icon("chrono"), String(Marche.REFUS.assez), false])
	elif Marche.wanted(id, one):
		lines.append([Style.icon("amis"), "Les habitants l'achètent aussi", true, Style.MENTHE])
	else:
		lines.append([Style.icon("profil"), "Trop cher pour les habitants", true, Style.CORAIL])
	return {"tex": Db.icon(id), "nom": Db.item_name(id), "lignes": lines,
		"boutons": [["Poser sur mon étal", Style.MENTHE, "etal", func() -> void: _sell(id), not full and (not Marche.online() or int(market.left.poses) > 0), true]]}


func _show_sheet() -> void:
	super()
	if tab != "vendre" or sel == "":
		return
	# combien, et à quel prix : deux réglages entre le nom et le total
	var l := Marche.prices(sel)
	var box := VBoxContainer.new()
	box.name = "Reglages"
	box.add_theme_constant_override("separation", 6)
	box.add_child(_dial("Combien", "%d" % _n, "sur %d" % mini(Marche.PIECES, Jeu.total(sel)), func(s: int) -> void: _n += s, _n > 1, _n < mini(Marche.PIECES, Jeu.total(sel))))
	box.add_child(_dial("Prix", "%d" % l[_prix], HUMEURS[_prix], func(s: int) -> void: _prix += s, _prix > 0, _prix < 4))
	_text.add_child(box)
	_text.move_child(box, 1)


func _dial(what: String, big: String, small: String, turn: Callable, less: bool, more: bool) -> Control:
	var r := Control.new()
	r.name = what
	r.custom_minimum_size = Vector2(side_w - 16.0, 74)
	r.mouse_filter = MOUSE_FILTER_PASS
	r.draw.connect(func() -> void:
		var w := r.size.x
		r.draw_style_box(Style.box(Color.WHITE, 26, 0, 0, 3, Color(Style.SABLE, 0.95)), Rect2(Vector2.ZERO, r.size))
		r.draw_string(Style.F_FORT, Vector2(0, 21), Langue.t(what), HORIZONTAL_ALIGNMENT_CENTER, w, 17, Style.NUIT_DOUX)
		r.draw_string(Style.F_TITRE, Vector2(0, 48), big, HORIZONTAL_ALIGNMENT_CENTER, w, 30, Style.NUIT)
		r.draw_string(Style.F_FORT, Vector2(0, 68), Langue.t(small), HORIZONTAL_ALIGNMENT_CENTER, w, 17, Style.CORAIL))
	for s: int in [-1, 1]:
		var b := Bouton.disc("moins" if s < 0 else "plus", 62, Style.LAVANDE)
		b.name = "Moins" if s < 0 else "Plus"
		b.enabled = less if s < 0 else more
		b.size = Vector2(62, 62)
		b.position = Vector2(8 if s < 0 else side_w - 16.0 - 70.0, 7)
		b.pressed.connect(func() -> void:
			turn.call(s)
			choose(sel))
		r.add_child(b)
	return r


func _sell(id: String) -> void:
	if market.sell(id, _n, Marche.prices(id)[_prix]):
		Settings.vibrate(15)
		show_tab("etal")
	else:
		Son.play("refus", -6.0)


func _buy(s: Dictionary, l: Array, n: int) -> void:
	var why := market.buy(s, l, n)
	if why != "":
		Son.play("refus", -6.0)
		market.trouble = why
	else:
		market.trouble = ""
		Settings.vibrate(15)
	refresh()


func _report(s: Dictionary) -> void:
	## Un nom qui n'a rien à faire là se signale : à plusieurs signalements, le serveur le cache.
	var q := Question.new("Signaler ce nom ?", "« %s » : si ce nom est méchant ou grossier, dis-le-nous. À plusieurs signalements, il est caché." % s.nom, "Signaler", "Non")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			market.ask(["signaler", s.id]))
	add_child(q)
