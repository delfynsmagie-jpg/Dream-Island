class_name PotagerPanel
extends LivrePanel
## Le carnet du potager : chaque parcelle et ce qui y pousse, toutes les cultures, et ce que l'on peut en faire.

signal show_place(p: Vector2, name_: String)      ## « Voir sur la carte »

const THIRSTY := Color("#3f8fc4")
const BAD := Color("#cf4f42")
const GOOD := Color("#2f8a68")

var main_: Main
var _t := 0.0


func _init(which := "", t := "parcelles") -> void:
	super("Mon potager", Vector2(1330, 684))
	side_w = 470.0
	tabs = [["parcelles", "Mes parcelles", "champ"], ["cultures", "Cultures", "livre"], ["produits", "À transformer", "marteau"]]
	tab = t
	sel = which


func entries(t: String) -> Array:
	match t:
		"parcelles":
			return Potager.plots().map(func(id: String) -> Dictionary: return {"id": id})
		"cultures":
			var season := Saison.of()
			var ids: Array = Db.cultures.keys()
			ids.sort_custom(func(a: String, b: String) -> bool: return int(Db.cultures[a].niv) < int(Db.cultures[b].niv))
			return ids.map(func(c: String) -> Dictionary:
				var open: bool = Potager.unlocked(c)
				return {"id": c, "tex": Db.icon(c), "verrou": not open, "cap": "" if open else "Niv. %d" % int(Db.cultures[c].niv), "n": Jeu.total("graine_" + c), "marque": "soleil" if season in Db.cultures[c].saisons else ""})
		"produits":
			var out := []
			for id: String in Db.recettes:
				if made_from_crops(id):
					var r: Dictionary = Db.recettes[id]
					out.append({"id": id, "tex": Db.icon(id), "verrou": Jeu.level() < int(r.niv), "cap": "" if Jeu.level() >= int(r.niv) else "Niv. %d" % int(r.niv), "marque": "valider" if Jeu.level() >= int(r.niv) and Jeu.has_all(r.mat) else ""})
			return out
	return []


static func made_from_crops(id: String) -> bool:
	## Une recette de cuisine ou de la table du jardinier, avec au moins un légume ou un produit du potager.
	var r: Dictionary = Db.recettes[id]
	return r.lieu in ["cuisine", "conserve"] and r.mat.keys().any(func(m: String) -> bool: return Db.cultures.has(m) or Db.items.get(m, {}).get("type", "") == "produit")


func empty_text(_t: String) -> String:
	if Jeu.total(Potager.FIRST_PLOT) > 0 or Jeu.state.reserve.keys().any(Potager.is_plot):
		return "Une parcelle attend dans ta réserve. Touche « Construire », puis « Décorer », puis « Potager », et pose-la où tu veux."
	return "Pas encore de parcelle. Brume en vend à la jardinerie, et l'établi en fabrique."


func new_cell(e: Dictionary) -> Case:
	if tab != "parcelles":
		return Case.new(Vector2(124, 124))
	var s := Potager.sum_up(e.id)
	var c := Tuile.new(cell, name_of(e.id), "", Db.icon(Jeu.monde.poses[e.id].i), Color.WHITE)
	var l := line_of(s)
	c.text = l[0]
	c.tone = l[1]
	e["marque"] = l[2]
	return c


static func name_of(id: String) -> String:
	## « Parcelle de terre 2 » : un numéro dès qu'il y en a plusieurs de la même sorte.
	var item: String = Jeu.monde.poses[id].i
	var same := Potager.plots().filter(func(p: String) -> bool: return Jeu.monde.poses[p].i == item)
	return Db.item_name(item) + (" %d" % (same.find(id) + 1) if same.size() > 1 else "")


static func line_of(s: Dictionary) -> Array:
	## Le plus utile d'abord : récolter, arroser, désherber, semer.
	if int(s.mur) > 0:
		return ["%d prêt%s à récolter" % [s.mur, "s" if s.mur > 1 else ""], GOOD, "main"]
	if int(s.soif) > 0:
		return ["%d plant%s %s soif" % [s.soif, "s" if s.soif > 1 else "", "ont" if s.soif > 1 else "a"], THIRSTY, "goutte"]
	if int(s.herbes) > 0:
		return ["Des herbes folles à arracher", BAD, "feuille"]
	if int(s.seme) == 0:
		return ["Vide : il n'y a plus qu'à semer", Style.NUIT_DOUX, ""]
	var free := int(s.n) - int(s.seme)
	return ["Tout pousse bien" + (", %d place%s libre%s" % [free, "s" if free > 1 else "", "s" if free > 1 else ""] if free > 0 else ""), Style.NUIT_DOUX, ""]


func sheet(id: String) -> Dictionary:
	match tab:
		"parcelles":
			return _plot_sheet(id)
		"cultures":
			return _crop_sheet(id)
	return _product_sheet(id)


func _plot_sheet(id: String) -> Dictionary:
	var o: Dictionary = Jeu.monde.poses[id]
	var s := Potager.sum_up(id)
	var l := []
	# les plants qui en sont au même point tiennent sur une ligne
	var groups := {}
	for k: String in Potager.keys_of(id, o.i):
		var r := Potager.rec(k)
		if r.get("c", "") == "":
			continue
		var key := "%s|%d|%s|%s" % [r.c, roundi(Potager.part(k) * 100.0), Potager.thirsty(k), r.has("h")]
		groups.get_or_add(key, []).append(k)
	for key: String in groups:
		var k: String = groups[key][0]
		var r := Potager.rec(k)
		var n: int = groups[key].size()
		var nom: String = Db.cultures[r.c].nom + (" ×%d" % n if n > 1 else "")
		if Potager.ripe(r):
			l.append([Db.icon(r.c), "%s : à récolter !" % nom, true, Color.WHITE])
			continue
		var d := Potager.days_left(r, Saison.of(), Potager.plot_of(k))
		var note := PackedStringArray()
		if Potager.thirsty(k):
			note.append("a soif, il attend l'arrosoir" if n == 1 else "ont soif, ils attendent l'arrosoir")
		if r.has("h"):
			note.append("herbes folles : deux fois plus lent")
		if not Potager.in_season(r, Saison.of(), Potager.plot_of(k)):
			note.append("hors saison : deux fois plus lent")
		l.append([Db.icon(r.c), "%s : %d %%, encore %d jour%s" % [nom, roundi(Potager.part(k) * 100.0), d, "s" if d > 1 else ""], true, Color.WHITE, ", ".join(note)])
	var free := int(s.n) - int(s.seme)
	if free > 0:
		l.append([Style.icon("graine"), "%d place%s libre%s" % [free, "s" if free > 1 else "", "s" if free > 1 else ""], true, Style.MENTHE])
	var b := []
	if not Jeu.away():
		b.append(["Voir sur la carte", Style.CIEL, "carte", func() -> void:
			close()
			show_place.emit.call_deferred(Vector2(o.x, o.z), name_of(id)), true])
	return {"tex": Db.icon(o.i), "nom": name_of(id), "sous": special(o.i), "desc": "" if int(s.seme) > 0 else Db.items[o.i].desc, "lignes": l, "boutons": b}


static func special(item: String) -> String:
	## Ce que cette parcelle a de particulier.
	var p := Potager.plot_info(item)
	var n := Potager.size_of(item)
	var t := "%d plant%s" % [n, "s" if n > 1 else ""]
	if p.has("abri"):
		t += ", toutes saisons"
	if p.has("arrose"):
		t += ", s'arrose seule"
	if p.has("riche"):
		t += ", un légume de plus par plant"
	if p.has("eau"):
		t += ", garde l'eau plus longtemps"
	return t


func _crop_sheet(c: String) -> Dictionary:
	var cu: Dictionary = Db.cultures[c]
	var g := "graine_" + c
	var l := [
		[Style.icon("chrono"), "%d jour%s en saison" % [int(cu.jours), "s" if int(cu.jours) > 1 else ""] + (", puis tous les %d jours" % int(cu.repousse) if cu.has("repousse") else ""), true, Style.LAVANDE],
		[Style.icon("goutte"), "Un arrosage par jour" if int(cu.soif) == 1 else "Un arrosage pour %d jours" % int(cu.soif), true, Style.CIEL],
		[Style.icon("soleil"), ", ".join(cu.saisons.map(func(s: String) -> String: return Saison.NOMS[s])), true, Color("#f7b531")],
		[Style.icon("main"), "%d à %d par plant" % [int(cu.n[0]), int(cu.n[1])], true, Style.MENTHE],
	]
	if Potager.unlocked(c):
		l.append([Db.icon(g), "%d graine%s, %d piécettes chez Brume" % [Jeu.total(g), "s" if Jeu.total(g) > 1 else "", Db.price(g)], true, Color.WHITE])
	else:
		l.append([Style.icon("verrou"), "Ses graines arrivent au niveau %d" % int(cu.niv), false])
	return {"tex": Db.icon(c), "nom": cu.nom, "sous": "Se vend %d piécettes" % int(Db.items[c].valeur), "desc": cu.conseil, "lignes": l}


func _product_sheet(id: String) -> Dictionary:
	var r: Dictionary = Db.recettes[id]
	var l := LivrePanel.need_lines(r.mat)
	if Jeu.level() < int(r.niv):
		l.append([Style.icon("verrou"), "Au niveau %d" % int(r.niv), false])
	return {"tex": Db.icon(id), "nom": Db.item_name(id), "sous": "À la table du jardinier" if r.lieu == "conserve" else "En cuisine", "desc": Db.items[id].desc, "lignes": l + [[Style.icon("songe"), "Se vend %d piécettes" % int(Db.items[id].valeur), true, Color("#f7b531")]]}


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _t > 6.0 and tab == "parcelles" and not is_queued_for_deletion():
		_t = 0.0
		var y := _text_sc.scroll_vertical
		refresh()
		_text_sc.set_deferred("scroll_vertical", y)


func _layout() -> void:
	if body and _grid:
		cell = Vector2(maxf(320.0, body.size.x - side_w - 38.0), maxf(92.0, Style.ts(26) * 1.2 + Style.ts(20) * 1.6 + 24.0)) if tab == "parcelles" else Vector2(124, 124)
		for c: Case in _grid.get_children():
			c.custom_minimum_size = cell
	super()
