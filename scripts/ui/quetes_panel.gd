class_name QuetesPanel
extends LivrePanel
## La page des quêtes : quoi faire maintenant, ce qu'il manque, où le trouver, les idées du jour, les chapitres, les histoires finies, et tous
## les magasins. Une histoire en cours est dans « À faire » ; finie, elle passe dans « Histoires ».

signal show_place(p: Vector2, name_: String)      ## « Voir sur la carte »

var _t := 0.0


func _init(t := "faire", which := "") -> void:
	super("Quêtes", Vector2(1330, 684))
	side_w = 500.0
	tabs = [["faire", "À faire", "quete"]]
	if not Progres.goals().is_empty():
		tabs.append(["jour", "Idées du jour", "ampoule"])
	tabs.append(["pas", "Chapitres  %d / %d" % [Guide.done_count(), Guide.steps().size()], "drapeau"])
	if not Quetes.finished().is_empty():
		tabs.append(["finies", "Histoires finies", "livre"])
	tabs.append(["lieux", "Magasins", "boutique"])
	tab = t
	sel = which if which != "" else (Quetes.main_one() if t == "faire" else "")


func entries(t: String) -> Array:
	match t:
		"faire":
			return Quetes.todo().map(func(id: String) -> Dictionary: return {"id": id})
		"pas":
			# chaque chapitre, puis ses étapes ; ceux qui sont finis se replient en bas
			var out := []
			var over := []
			for k in Guide.CHAPITRES.size():
				var c: Array = Guide.CHAPITRES[k]
				if Guide.chapter_done(k) == c[4].size():
					over.append({"id": "chapitre:%d" % k})
					continue
				out.append({"id": "chapitre:%d" % k})
				if k == Guide.chapter_of(Guide.next()):
					for p: String in c[4]:
						out.append({"id": "pas:" + p})
			return out + over
		"jour":
			return range(Progres.goals().size()).map(func(k: int) -> Dictionary: return {"id": "idee:%d" % k})
		"finies":
			return Quetes.finished().map(func(id: String) -> Dictionary: return {"id": id})
		"lieux":
			return Quetes.shops().map(func(b: String) -> Dictionary: return {"id": "lieu:" + b})
	return []


func empty_text(_t: String) -> String:
	return "Tout est fait. L'île est à toi, prends le temps d'en profiter."


func new_cell(e: Dictionary) -> Case:
	## Une ligne large : image, titre, et tout de suite ce qu'il manque.
	var q := Quetes.info(e.id)
	var c := Tuile.new(cell, q.nom, "", q.tex, q.teinte if q.teinte != Color.WHITE else Style.LAVANDE)
	var s := state_of(e.id, q)
	c.text = s[0]
	c.tone = s[1]
	e["marque"] = s[2]
	return c


static func state_of(id: String, q: Dictionary) -> Array:
	## [ligne d'état, couleur, petite icône]
	var good := Color("#2f8a68")
	var bad := Color("#cf4f42")
	if q.fait:
		var w := Ouvrages.current().filter(func(x: Dictionary) -> bool: return id == "bat:" + String(x.get("cle", "")))
		return ["En travaux : encore %s" % Ouvrages.text(w[0].reste), Style.CORAIL, "marteau"] if not w.is_empty() else ["C'est fait", good, "valider"]
	if id.begins_with("travaux:"):
		return [q.sous, Style.CORAIL, "marteau"]
	if id.begins_with("chapitre:"):
		return [q.sous, Style.NUIT_DOUX, ""]
	if id.begins_with("idee:"):
		return ["%s  ·  %d / %d" % [q.sous, q.besoins[0].a, q.besoins[0].n], Style.NUIT_DOUX, ""]
	if id.begins_with("lieu:"):
		return ["Ouvert  ·  %s" % q.horaire if q.ouvert else "Fermé  ·  %s" % q.horaire, good if q.ouvert else Style.NUIT_DOUX, ""]
	if id.begins_with("mission:"):
		if Besoins.ready_(q.besoins):
			return ["C'est prêt, retourne le voir" if Db.habitants[Missions.who_of(id.get_slice(":", 1))].get("genre", "m") != "f" else "C'est prêt, retourne la voir", good, "valider"]
		return [", ".join(PackedStringArray(q.besoins.map(func(r: Dictionary) -> String: return "%s %d / %d" % [r.nom, r.a, r.n]))), Style.NUIT_DOUX, ""]
	if q.besoins.is_empty():
		return [q.sous, Style.NUIT_DOUX, ""]
	if id.begins_with("niveau:"):
		return ["%d / %d éclats" % [q.besoins[0].a, q.besoins[0].n], Style.NUIT_DOUX, ""]
	if id.begins_with("defi:"):
		return ["%s  ·  %d / %d" % [q.sous, q.besoins[0].a, q.besoins[0].n], Style.LAVANDE.darkened(0.12), ""]
	if q.besoins.size() == 1 and q.besoins[0].get("compte", false):
		return ["%s : %d / %d" % [q.besoins[0].nom, q.besoins[0].a, q.besoins[0].n], Style.NUIT_DOUX, ""]
	if Besoins.ready_(q.besoins):
		return ["Tu as tout ce qu'il faut !", good, ""]
	return [Besoins.sentence(q.besoins), bad, ""]


func sheet(id: String) -> Dictionary:
	var q := Quetes.info(id)
	var kind := id.get_slice(":", 0)
	var key := id.get_slice(":", 1)
	var l := []
	if kind == "travaux":
		l.append([Style.icon("chrono"), "Encore %s" % Ouvrages.text(q.reste), true, Style.CORAIL])
	elif kind == "idee" and not q.fait:
		l.append([Style.icon("chrono"), "%d / %d" % [q.besoins[0].a, q.besoins[0].n]])      # une simple envie : jamais en rouge
	elif not q.fait and not q.besoins.is_empty():
		l.append_array(Besoins.lines(q.besoins))
	if kind == "lieu":
		l.append([Style.icon("chrono"), q.horaire, true, Style.LAVANDE])
		if q.has("qui"):
			l.append([CourrierPanel.face(q.qui), Db.habitants[q.qui].nom if Jeu.flag("rencontre_" + String(q.qui)) else "Quelqu'un à rencontrer"])
	if not q.fait:
		l.append_array(q.gain)
	var b := []
	if Jeu.own() and not q.fait:
		if kind == "travaux":
			var price := int(q.prix)
			b.append(["Finir maintenant : %d piécettes" % price, Style.SOLEIL.darkened(0.08), "songe", func() -> void: _rush(key, price), true, true])
		var at: Vector2 = Quetes.place(id, main_) if main_ else Vector2.INF
		if at != Vector2.INF:
			b.append(["Voir sur la carte", Style.CIEL, "carte", func() -> void:
				close()
				show_place.emit.call_deferred(at, q.nom), true])
		if kind not in ["travaux", "parler", "pierre", "rencontre", "lieu", "chapitre", "idee"]:
			var on: bool = Quetes.followed() == id
			b.append(["Ne plus suivre" if on else "Suivre à l'écran", Style.SABLE.darkened(0.05) if on else Style.LAVANDE, "oeil", func() -> void:
				Quetes.follow("" if on else id)
				if not on:
					Settings.set_v("guide", true)
				refresh()])
			if on or id == Quetes.main_one():
				var seen: bool = Settings.get_v("guide")
				if not on:
					b.append(["Ne plus afficher à l'écran" if seen else "Afficher à l'écran", Style.SABLE.darkened(0.05), "oeil", func() -> void:
						Settings.set_v("guide", not seen)
						refresh()])
					b.remove_at(b.size() - 2)      # elle est déjà à l'écran : « suivre » n'y changerait rien
	return {"tex": q.tex, "teinte": q.teinte, "nom": q.nom, "sous": q.sous, "desc": q.desc, "lignes": l, "boutons": b}


var main_: Main


func _rush(key: String, price: int) -> void:
	## On montre le prix et ce que l'on gagne, puis on demande : attendre reste gratuit.
	if int(Jeu.state.songes) < price:
		Son.play("refus", -6.0)
		var no := Question.new("Pas assez de piécettes", "Il te manque %s. Sans payer, les travaux finiront tout seuls." % Besoins.coins(price - int(Jeu.state.songes)), "D'accord", "Fermer")
		add_child(no)
		return
	var w := Ouvrages.current().filter(func(x: Dictionary) -> bool: return x.id == key)
	if w.is_empty():
		refresh()
		return
	var q := Question.new("Finir maintenant ?", "%s sera prêt tout de suite, contre %s. Si tu attends, c'est gratuit : encore %s." % [w[0].nom, Besoins.coins(price), Ouvrages.text(w[0].reste)] if not _fem(w[0]) else "%s sera prête tout de suite, contre %s. Si tu attends, c'est gratuit : encore %s." % [w[0].nom, Besoins.coins(price), Ouvrages.text(w[0].reste)], "Payer %d" % price, "Attendre")
	q.answered.connect(func(ok: bool) -> void:
		if not ok:
			return
		if await Ouvrages.rush(key, main_.share if main_ else null):
			Son.play("songes", -3.0)
			close()
		else:
			Son.play("refus", -6.0)
			refresh())
	add_child(q)


static func _fem(w: Dictionary) -> bool:
	if w.genre == "maison":
		return String(w.nom).begins_with("Une")
	return w.genre == "batiment" and (Db.batiments[w.cle].get("article", "") == "la" or Db.batiments[w.cle].get("voisin", false))


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	# le compte à rebours avance sous les yeux du joueur
	var works := Ouvrages.current()
	if works.is_empty() and not sel.begins_with("travaux:"):
		return
	if sel.begins_with("travaux:") and not works.any(func(w: Dictionary) -> bool: return "travaux:" + String(w.id) == sel):
		refresh()
		return
	for c: Case in _grid.get_children():
		if c is Tuile and c.has_meta("id"):
			var id: String = c.get_meta("id")
			if id.begins_with("travaux:") or id.begins_with("bat:"):
				var s := state_of(id, Quetes.info(id))
				if (c as Tuile).text != s[0]:
					(c as Tuile).text = s[0]
					c.queue_redraw()
	if sel.begins_with("travaux:"):
		var q := Quetes.info(sel)
		var first := _text.find_child("Attente", true, false) as Label
		if first:
			first.text = "Encore %s" % Ouvrages.text(q.reste)
		for p in _btns.get_children():
			if p is Bouton and (p as Bouton).text.begins_with("Finir maintenant"):
				var t := "Finir maintenant : %d piécettes" % int(q.prix)
				if (p as Bouton).text != t:
					_show_sheet()
					_layout()
					break


func _show_sheet() -> void:
	super()
	if sel.begins_with("travaux:"):
		for l: Label in _text.find_children("*", "Label", true, false):
			if l.text.begins_with("Encore ") and l.get_parent() is HBoxContainer:
				l.name = "Attente"


func _layout() -> void:
	if body and _grid:
		cell = Vector2(maxf(320.0, body.size.x - side_w - 24.0 - 14.0), maxf(88.0, Style.ts(26) * 1.2 + Style.ts(20) * 2.7 + 20.0))
		for c: Case in _grid.get_children():
			c.custom_minimum_size = cell
	super()
