class_name EtabliPanel
extends LivrePanel
## Livre de recettes : fabriquer à l'établi, cuisiner aux fourneaux, agrandir la maison.

signal made(id: String, n: int)
signal works(level: int)

const TABS := [["outils", "Outils", "marteau"], ["siege", "Sièges et lits", "lit"], ["table", "Tables et rangements", "meuble"], ["deco", "Décor", "pot"], ["mur", "Murs et tapis", "cadre"], ["lumiere", "Lumières", "ampoule"], ["jeux", "Jeux", "jeu"], ["dehors", "Jardin", "cloture"], ["maison", "Maison", "maison"]]
const GROUPS := {"assise": "siege", "lit": "siege", "table": "table", "rangement": "table", "mobilier": "table", "cuisine": "table", "bain": "table", "lumiere": "lumiere", "cloture": "dehors", "nature": "dehors", "jeux": "jeux", "mur": "mur", "tapis": "mur"}

var place := "etabli"
var times := 1

var _busy := 0.0
var _making := ""


func _init(where := "etabli") -> void:
	super({"etabli": "Établi", "cuisine": "Cuisine", "livre": "Livre de recettes"}[where], Vector2(1300, 670))
	place = where
	if where == "cuisine":
		tabs = [["cuisine", "Cuisine", "manger"]]
	else:
		tabs = TABS.filter(func(t: Array) -> bool: return t[0] != "maison" or (Jeu.open("maison2") and where == "etabli" and not Jeu.away()))
		if where == "livre":
			tabs.append(["cuisine", "Cuisine", "manger"])


static func group(id: String) -> String:
	var r: Dictionary = Db.recettes[id]
	if r.lieu == "cuisine":
		return "cuisine"
	var it: Dictionary = Db.items[id]
	if it.type != "meuble":
		return "outils"
	if it.lieu == "dehors" and it.cat not in ["lumiere", "jeux"]:
		return "dehors"
	return GROUPS.get(it.cat, "deco")


func entries(t: String) -> Array:
	if t == "maison":
		return _house()
	var out := []
	var lv := Jeu.level()
	for id: String in Db.recettes:
		if group(id) != t:
			continue
		var it: Dictionary = Db.items[id]
		if it.type == "outil" and Jeu.has_tool(id) or it.type == "amelioration" and int(Jeu.state.bag_size) >= int(it.sac):
			continue
		var known := Jeu.knows(id)
		var secret: bool = Db.secretes.has(id) and not known
		var next: bool = int(Db.recettes[id].niv) <= lv + 2 and it.get("style", "") == "" and not it.has("saison")
		if secret and place != "livre":
			continue                     # à l'établi, on ne montre que ce que l'on peut bientôt faire
		if known or next or secret:
			out.append({"id": id, "tex": Db.icon(id), "verrou": not known and not secret, "ombre": secret, "cap": "" if known else ("Secrète" if secret else "Niv. %d" % int(Db.recettes[id].niv)), "marque": "valider" if known and Jeu.has_all(Db.recettes[id].mat) else "", "k": 0 if known else (2 if secret else 1)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.k != b.k:
			return a.k < b.k
		var na := int(Db.recettes[a.id].niv)
		var nb := int(Db.recettes[b.id].niv)
		return Db.items[a.id].nom < Db.items[b.id].nom if na == nb else na < nb)
	return out


func empty_text(_t: String) -> String:
	return "Rien à fabriquer ici pour l'instant. De nouvelles recettes arrivent avec les niveaux et les habitants."


func choose(id: String) -> void:
	times = 1
	super(id)


static func hint(id: String) -> String:
	## Où se découvre une recette secrète, sans tout révéler.
	var s: String = Db.secretes[id].s
	var k := s.get_slice(":", 1)
	match s.get_slice(":", 0):
		"bouteille":
			return "Une bouteille à la mer en garde le plan."
		"ami":
			return "%s la confie à ses vrais amis." % Db.habitants[k].nom if Jeu.flag("rencontre_" + k) else "Quelqu'un que tu ne connais pas encore la garde."
		"fete":
			return "On l'apprend pendant une fête : %s." % Db.evenements[k].nom
		"musee":
			return "Quasar l'offre quand le musée compte %s pièces." % k
		"ile":
			return "Gravée sur une pierre, loin d'ici : %s." % Voyages.ILES[k].nom
	return ""


func sheet(id: String) -> Dictionary:
	if id.begins_with("travaux"):
		return _works_sheet(int(id.trim_prefix("travaux")))
	if Db.secretes.has(id) and not Jeu.knows(id):
		return {"tex": Style.icon("recherche"), "teinte": Style.LAVANDE, "nom": "Recette secrète", "sous": Fiche.RARETE[Db.rarity_of(id)], "desc": hint(id)}
	var it: Dictionary = Db.items[id]
	var r: Dictionary = Db.recettes[id]
	var known := Jeu.knows(id)
	var need := {}
	for m: String in r.mat:
		need[m] = int(r.mat[m]) * times
	var b := []
	if known and place != "livre":
		var ok := Jeu.has_all(need)
		if it.type not in ["outil", "amelioration"]:
			b.append(["Quantité : %d" % (times * int(r.get("n", 1))), Style.SABLE.darkened(0.06), "plus", _more])
		b.append(["Cuisiner" if r.lieu == "cuisine" else "Fabriquer", Style.MENTHE if ok else Color("#c9c3d8"), "manger" if r.lieu == "cuisine" else "marteau", func() -> void: _make(id), true, true])
	var under := ""
	if not known:
		under = "Se débloque au niveau %d" % int(r.niv)
	elif it.type == "meuble":
		var have := Jeu.stored(id)
		under = "Style %s" % Db.styles[it.style].nom.to_lower() if it.get("style", "") != "" else ("Tu en as %d en réserve" % have if have > 0 else "")
	elif it.type == "plat":
		under = "%s, %d min" % [Effets.NOMS[it.effet[0]][0], int(it.effet[1])] if it.has("effet") else "Se vend %d songes" % int(it.valeur)
	var lines := LivrePanel.need_lines(need)
	if Db.rarity_of(id) > 0:
		lines.append([Style.icon("etoile"), "Recette %s" % String(Fiche.RARETE[Db.rarity_of(id)]).to_lower(), true, [Style.NUIT_DOUX, Style.CIEL, Style.LAVANDE, Color("#f2b33d")][Db.rarity_of(id)]])
	return {"tex": Db.icon(id), "teinte": Color.WHITE if known else Color(1, 1, 1, 0.4), "nom": it.nom, "sous": under, "desc": it.desc, "lignes": lines, "boutons": b}


func _more() -> void:
	## 1, 2, 5, 10 puis retour à 1, sans dépasser ce que l'on peut fabriquer.
	var steps := [1, 2, 5, 10]
	var at := steps.find(times)
	times = 1
	if at >= 0 and at < 3:
		var want: int = steps[at + 1]
		var need := {}
		for m: String in Db.recettes[sel].mat:
			need[m] = int(Db.recettes[sel].mat[m]) * want
		if Jeu.has_all(need):
			times = want
	_show_sheet()
	_layout()


func _make(id: String) -> void:
	if _busy > 0.0:
		return
	var r: Dictionary = Db.recettes[id]
	var need := {}
	for m: String in r.mat:
		need[m] = int(r.mat[m]) * times
	if not Jeu.use_all(need):
		Son.play("refus", -6.0)
		return
	_making = id
	_busy = 0.75
	Son.play("marteau" if r.lieu != "cuisine" else "bulle", -4.0)
	get_tree().create_timer(0.36).timeout.connect(func() -> void:
		if is_inside_tree():
			Son.play("marteau" if r.lieu != "cuisine" else "bulle", -3.0, 1.12))


func _process(delta: float) -> void:
	super(delta)
	if _busy <= 0.0:
		return
	_busy -= delta
	_icon.pivot_offset = _icon.size * 0.5
	_icon.rotation = sin(_busy * 30.0) * 0.10
	_icon.scale = Vector2.ONE * (1.0 + 0.10 * absf(sin(_busy * 13.0)))
	if _busy > 0.0:
		return
	_icon.rotation = 0.0
	_icon.scale = Vector2.ONE
	var id := _making
	var n: int = times * int(Db.recettes[id].get("n", 1))
	Jeu.add_item(id, n, true)
	Jeu.stat("fabriques", n)
	Jeu.gain(mini(12, (2 + int(Db.recettes[id].niv) / 3)) * mini(times, 3))
	Son.play("quete", -8.0, 1.2)
	Settings.vibrate(25)
	times = 1
	made.emit(id, n)
	refresh()


func close() -> void:
	# une fabrication commencée se termine toujours : rien n'est perdu
	if _busy > 0.0:
		_busy = 0.001
		_process(0.01)
	super()


# --- travaux de la maison -----------------------------------------------------------------------------

func _house() -> Array:
	var out := []
	var now := int(Jeu.monde.maison.niveau)
	for l in range(2, Plans.TRAVAUX.size()):
		var t: Dictionary = Plans.TRAVAUX[l]
		var ic: String = ["maison", "maison", "maison", "manger", "lit", "goutte", "livre", "descendre", "monter"][l]
		out.append({"id": "travaux%d" % l, "tex": Style.icon(ic), "teinte": Style.MENTHE if l <= now else (Style.LAVANDE if l == now + 1 else Style.NUIT_DOUX), "verrou": l > now + 1, "cap": "Fait" if l <= now else ("" if l == now + 1 else "Ensuite")})
	return out


func _works_sheet(l: int) -> Dictionary:
	var t: Dictionary = Plans.TRAVAUX[l]
	var now := int(Jeu.monde.maison.niveau)
	if l <= now:
		return {"tex": Style.icon("valider"), "teinte": Style.MENTHE, "nom": t.nom, "desc": "Ces travaux sont terminés. Pousse la porte pour en profiter !"}
	var lines := LivrePanel.need_lines(t.mat)
	lines.push_front([Style.icon("songe"), "%d / %d songes" % [int(Jeu.state.songes), int(t.prix)], int(Jeu.state.songes) >= int(t.prix), Style.SOLEIL])
	var ready_ := l == now + 1 and Jeu.level() >= int(t.niv)
	var ok := ready_ and Jeu.has_all(t.mat) and int(Jeu.state.songes) >= int(t.prix)
	var under := "Travaux précédents d'abord" if l > now + 1 else ("" if ready_ else "Au niveau %d" % int(t.niv))
	return {"tex": Style.icon("maison"), "teinte": Style.LAVANDE, "nom": t.nom, "sous": under, "desc": "La maison grandit aussi vue de dehors. Tes meubles restent bien à leur place.", "lignes": lines,
		"boutons": [["Commander les travaux", Style.MENTHE if ok else Color("#c9c3d8"), "marteau", func() -> void: _order(l, ok), true, true]]}


func _order(l: int, ok: bool) -> void:
	var t: Dictionary = Plans.TRAVAUX[l]
	if not ok or not Jeu.has_all(t.mat) or not Jeu.spend(int(t.prix)):
		Son.play("refus", -6.0)
		return
	Jeu.use_all(t.mat)
	works.emit(l)
	close()
