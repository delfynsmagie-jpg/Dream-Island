class_name AnimauxPanel
extends LivrePanel
## La page des animaux : les compagnons d'un côté, la ferme de l'autre. On y lit leur humeur, on y change qui nous suit.

signal ask_edit(rank: int)
signal ask_newcomer(home: String)
signal ask_dress(rank: int)

var main_: Main
var only := ""                       ## un seul bâtiment, quand on arrive de là


func _init(first := "compagnons", which := "") -> void:
	super("Mes animaux", Vector2(1220, 680))
	side_w = 500.0
	cell = Vector2(138, 138)
	only = which
	tabs = [["compagnons", "Compagnons", "patte"], ["ferme", "La ferme", "poule"]]
	tab = first


static func portrait(r: Dictionary) -> Texture2D:
	var n := "bete_%s" % r.e
	if r.e in ["poule", "mouton"]:
		n += "_%d" % int(r.get("c", 0))
	return load("res://assets/icons/objets/%s.png" % n)


static func _hearts(n: int) -> Array:
	return [Style.icon("coeur"), "%d cœur%s sur 5" % [n, "s" if n > 1 else ""], true, Color("#ff7f97")]


func entries(t: String) -> Array:
	var out := []
	if t == "compagnons":
		var l := Compagnons.all()
		for k in l.size():
			out.append({"id": "c:%d" % k, "tex": Compagnons.picture(l[k]), "cap": l[k].n, "marque": "patte" if int(Compagnons.store().avec) == k else ""})
		if Compagnons.adopted_here() < Compagnons.places():
			out.append({"id": "c:plus", "tex": Style.icon("plus"), "teinte": Color("#b9b2cc"), "cap": "Adopter"})
		return out
	for id: String in Ferme.homes():
		if only != "" and id != only:
			continue
		for k: String in Ferme.folk_of(id):
			var r: Dictionary = Ferme.store()[k]
			var tired: bool = r.e != "abeille" and not Ferme.fed(r, Clock.tour)
			out.append({"id": "b:" + k, "tex": portrait(r), "cap": r.n if r.e != "abeille" else "Ruche", "marque": "epi" if tired else ""})
		if Ferme.species_of(id) != "abeille" and Ferme.room_left_in(id) > 0 and Ferme.open_for(Ferme.species_of(id)) and Jeu.right() >= Protocole.Droit.CONSTRUIRE:
			out.append({"id": "p:" + id, "tex": Style.icon("plus"), "teinte": Color("#b9b2cc"), "cap": "Une place"})
	return out


func _show_sheet() -> void:
	## Deux boutons par rangée : la fiche garde de la place pour l'essentiel.
	super()
	var all := _btns.get_children()
	if all.size() < 2:
		return
	for b: Bouton in all:
		_btns.remove_child(b)
		b.font_size = 21
		b.icon_size = 32.0
		b.custom_minimum_size = b._fit() - Vector2(18, 8)
	while not all.is_empty():
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 8)
		h.add_child(all.pop_front())
		# en grands caractères, deux boutons ne tiennent plus côte à côte : chacun sa rangée
		if not all.is_empty() and h.get_child(0).custom_minimum_size.x + all[0].custom_minimum_size.x + 8.0 <= side_w + 6.0:
			h.add_child(all.pop_front())
		_btns.add_child(h)


func empty_text(t: String) -> String:
	if t == "compagnons":
		return "Personne pour l'instant. Brume garde trois petits rêves dans un panier, à la jardinerie." if Jeu.open("compagnon") else "Les compagnons arrivent au niveau %d, chez Brume." % int(Db.cles.compagnon)
	if not Jeu.open("ferme"):
		return "La ferme commence au niveau %d, avec les poules." % int(Db.cles.ferme)
	return "Pas encore de ferme. Brume vend un petit poulailler à la jardinerie, et l'établi sait en fabriquer."


func sheet(id: String) -> Dictionary:
	var k := id.substr(2)
	match id.left(2):
		"c:":
			return _nest() if k == "plus" else _pet(int(k))
		"b:":
			return _beast(k)
		"p:":
			return _place(k)
	return {}


func _nest() -> Dictionary:
	var why := Compagnons.why_not()
	return {"tex": Style.icon("patte"), "teinte": Style.CORAIL, "nom": "Une place de libre", "desc": "D'autres petits rêves attendent chez Brume, à la jardinerie. Va les voir, ils ont hâte.",
		"lignes": [[Style.icon("songe"), "Le premier est offert" if Compagnons.price() == 0 else "Don pour le refuge : %s" % Besoins.coins(Compagnons.price()), why == "", Besoins.OR]]}


func _pet(k: int) -> Dictionary:
	var p: Dictionary = Compagnons.all()[k]
	Compagnons.today(p)
	var f := Compagnons.fiche(p.e)
	var with_me := int(Compagnons.store().avec) == k
	var l := [_hearts(Compagnons.hearts(p)), [Style.icon("manger"), "Il aime %s" % Compagnons._tastes(p.e)]]
	var left := Compagnons.finds_left(p)
	l.append([Style.icon("recherche"), "Encore %d trouvaille%s à flairer" % [left, "s" if left > 1 else ""] if left > 0 else "Son flair se repose encore %s" % Clock.after()])
	if Compagnons.grows(p):
		var st := Compagnons.stage(p)
		l.append([Style.icon("dragon"), ["Encore tout petit : il grandira à %d cœurs" % Compagnons.CROISSANCE[0], "Un jeune dragon : à %d cœurs, il te portera" % Compagnons.CROISSANCE[1], "Un grand dragon : il te porte sur son dos"][st]])
	l.append([Style.icon("calendrier"), "Avec toi depuis aujourd'hui" if Clock.today() <= int(p.j) else "Avec toi depuis %d jour%s" % [Clock.today() - int(p.j), "s" if Clock.today() - int(p.j) > 1 else ""]])
	var b := []
	if with_me:
		b.append(["Reste à la maison", Style.PECHE, "maison", func() -> void: _follow(-1)])
	else:
		b.append(["Viens avec moi", Style.MENTHE, "patte", func() -> void: _follow(k)])
	b.append(["Nom et couleurs", Style.LAVANDE, "palette", func() -> void: ask_edit.emit(k)])
	if Jeu.open("atours"):
		b.append(["L'habiller", Style.CIEL, "chapeau", func() -> void: ask_dress.emit(k)])
	return {"tex": Compagnons.picture(p), "nom": p.n, "sous": "%s, %s" % [f.nom, "il te suit" if with_me else "il est à la maison"], "lignes": l, "boutons": b}


func _follow(k: int) -> void:
	Compagnons.choose(k)
	Son.play("ui_valider", -4.0)
	main_.pets.refresh()
	main_.save()
	refresh()


func _beast(k: String) -> Dictionary:
	if not Ferme.store().has(k):
		return {}
	var r: Dictionary = Ferme.store()[k]
	var f := Ferme.fiche(r.e)
	var id := Ferme.owner(k)
	var where := Db.item_name(Jeu.monde.poses[id].i)
	var l := []
	var b := []
	if r.e == "abeille":
		var at := Vector2(Jeu.monde.poses[id].x, Jeu.monde.poses[id].z)
		var n := Ferme.flowers_near(at)
		l.append([Style.icon("fleur"), "%d fleur%s à portée d'ailes" % [n, "s" if n > 1 else ""], n >= 6])
		l.append([Db.icon("miel"), "%d pot%s prêt%s sur %d" % [int(r.p), "s" if int(r.p) > 1 else "", "s" if int(r.p) > 1 else "", Ferme.POTS * int(r.get("s", 1))]])
		return {"tex": portrait(r), "nom": where, "sous": "Un essaim très occupé", "desc": "Plus il y a de fleurs autour, plus vite le miel arrive. Dix-huit fleurs, et c'est la fête. L'hiver, elles se reposent.", "lignes": l, "boutons": []}
	l.append(_hearts(Ferme.hearts(r)))
	if r.e != "poussin":
		l.append([Style.icon("epi"), ("Bien nourrie" if f.genre == "f" else "Bien nourri") if Ferme.fed(r, Clock.tour) else "A un petit creux", Ferme.fed(r, Clock.tour)])
	if r.e == "poule":
		l.append([Db.icon("oeuf"), "%d œuf%s dans la paille" % [int(r.p), "s" if int(r.p) > 1 else ""]])
	elif r.e == "poussin":
		var d := maxi(0, Ferme.CHICK_DAYS - (Clock.tour - int(r.get("b", Clock.tour))))
		l.append([Style.icon("calendrier"), "Une poule dans %s" % Clock.after(d) if d > 0 else "Bientôt une grande poule"])
	else:
		l.append([Db.icon("laine"), "Laine : %s" % ("prête à tondre" if Ferme.can_shear(r) else "%d %%" % roundi(float(r.p) / Ferme.WOOL * 100.0))])
	if Jeu.right() >= Protocole.Droit.CONSTRUIRE:
		if r.e == "poule" and Ferme.room_left_in(id) > 0:
			var why := Ferme.why_not_hatch(id)
			b.append(["Couver un œuf", Style.SOLEIL.darkened(0.06), "oeuf", func() -> void: _hatch(id), why == "", true])
			if why != "":
				l.append([Style.icon("oeuf"), why, false])
		b.append(["Renommer", Style.LAVANDE, "lettre", func() -> void: _rename(k)])
		if Jeu.visite.is_empty():
			b.append(["Confier à Brume", Style.PECHE, "coeur", func() -> void: _give(k)])
	var kind := "Un poussin" if r.e == "poussin" else ("Une poule" if r.e == "poule" else "Un mouton")
	return {"tex": portrait(r), "nom": r.n, "sous": "%s, %s" % [kind, String(f.robes[int(r.c)][0]).to_lower()] if r.e != "poussin" else kind, "lignes": l, "boutons": b}


func _place(id: String) -> Dictionary:
	var s := Ferme.species_of(id)
	var why := Ferme.why_not(id)
	var n := Ferme.room_left_in(id)
	var l := [[Style.icon("maison"), "%d place%s libre%s" % [n, "s" if n > 1 else "", "s" if n > 1 else ""]]]
	if Ferme.price(s) > 0:
		l.append([Style.icon("songe"), Besoins.coins(Ferme.price(s)), int(Jeu.state.songes) >= Ferme.price(s), Besoins.OR])
	return {"tex": Style.icon("poule" if s == "poule" else "mouton"), "teinte": Style.CORAIL, "nom": Db.item_name(Jeu.monde.poses[id].i), "sous": "Il reste de la place", "desc": why if why != "" else "Brume choisit ses plus gentilles bêtes, et les amène elle-même en brouette.", "lignes": l,
		"boutons": [["Accueillir une poule" if s == "poule" else "Accueillir un mouton", Style.MENTHE, "poule" if s == "poule" else "mouton", func() -> void: ask_newcomer.emit(id), why == "", true]]}


func _rename(k: String) -> void:
	var r: Dictionary = Ferme.store().get(k, {})
	if r.is_empty():
		return
	var p := SaisiePanel.new("Son nouveau nom", String(r.n), "Cocotte", Compagnons.NAME_MAX, "Douze lettres au plus.")
	p.check = Compagnons.name_error
	p.written.connect(func(t: String) -> void:
		r["n"] = t
		main_.farm.refresh(k)
		main_.share.hurry()
		main_.save()
		refresh())
	get_parent().add_child(p)


func _hatch(id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var k := Ferme.hatch(id, rng)
	if k == "":
		Son.play("refus", -6.0)
		return
	Son.play("piou", -3.0)
	main_.farm.refresh(k)
	main_.share.hurry()
	main_.save()
	sel = "b:" + k
	refresh()


func _give(k: String) -> void:
	var r: Dictionary = Ferme.store().get(k, {})
	if r.is_empty():
		return
	var p := ChoixPanel.new("Confier %s à Brume ?" % r.n, "Une grande prairie l'attend, avec plein d'amis. La place sera libre, mais %s ne reviendra pas." % r.n, Vector2(900, 460))
	p.options = [["Oui, bon voyage", "Brume passe avec sa brouette.", "coeur", func() -> void:
		main_.farm.give_back(k)
		sel = ""
		refresh(), true, Style.CORAIL], ["Non, on reste ensemble", "Une caresse pour l'émotion.", "patte", func() -> void: pass, true, Style.MENTHE]]
	get_parent().add_child(p)
