class_name FinalePanel
extends ChoixPanel
## Sous l'arbre de lumière : les invitations, le buffet, et la fête.

var night: Finale
var _t := 0.0


func _init(f: Finale) -> void:
	super("La plus belle nuit", "Sous cet arbre, on peut réunir toute l'île, et même ceux d'en haut. Envoie les invitations, dresse le buffet, et reviens à la tombée de la nuit." if not Finale.lived() else "Cette nuit-là, tout le monde s'en souvient. On peut la revivre quand on veut, dès 20 h.", Vector2(1060, 690))
	night = f
	stay = true
	for k in 3:
		var r := _row(k)
		options.append([r[0], r[1], ["lettre", "gateau", "etoile"][k], func() -> void: _do(k), r[2], [Style.CIEL, Style.CORAIL, Style.SOLEIL][k]])


func _row(k: int) -> Array:
	## [titre, texte, peut-on le toucher ?, fait ?]
	match k:
		0:
			if Finale.invited():
				return ["Les invitations", "Tout le monde a répondu oui. Quasar a répondu oui deux fois.", false, true]
			return ["Envoyer les invitations", "Une lettre pour chacun, même pour ceux d'en haut.", true, false]
		1:
			var n := Finale.dishes().size()
			if n >= Finale.PLATS or Jeu.creative():
				return ["Le buffet", "La table est pleine. Honoré monte la garde.", false, true]
			var l := Finale.spare()
			if l.is_empty():
				return ["Le buffet : %d plat%s sur %d" % [n, "s" if n > 1 else "", Finale.PLATS], "Il faut des plats différents. Tu n'en as pas de nouveau sur toi : cuisine chez toi, ou va au Café.", false, false]
			return ["Le buffet : %d plat%s sur %d" % [n, "s" if n > 1 else "", Finale.PLATS], "Touche pour poser : %s." % Db.item_name(l[0]).to_lower(), true, false]
	if not Finale.ready_():
		return ["Que la fête commence !", "Il manque encore %s." % ("les invitations" if not Finale.invited() else "de quoi manger"), false, false]
	if not Finale.tonight():
		return ["Que la fête commence !" if not Finale.lived() else "Revivre la plus belle nuit", "Rendez-vous ici, à partir de 20 h.", false, false]
	return ["Que la fête commence !" if not Finale.lived() else "Revivre la plus belle nuit", "Tout le monde est prêt.", true, false]


func _build() -> void:
	super()
	_mark()


func _process(delta: float) -> void:
	super(delta)
	# à plusieurs, un ami peut poser un plat pendant que l'on regarde la page
	_t += delta
	if _t > 0.5:
		_t = 0.0
		_mark()


func _mark() -> void:
	if _list == null or _list.get_child_count() < 3:
		return
	for k in 3:
		var t: Tuile = _list.get_child(k)
		var r := _row(k)
		if t.title == r[0] and t.text == r[1] and t.on == r[2]:
			continue
		t.title = r[0]
		t.text = r[1]
		t.on = r[2]
		t.mark = "valider" if r[3] else ""
		t.queue_redraw()


func _do(k: int) -> void:
	match k:
		0:
			night.invite()
		1:
			var id := night.serve()
			if id == "":
				Son.play("refus", -8.0)
				return
			Son.play("poser", -4.0, 1.1)
			Settings.vibrate(20)
		2:
			close()
			night.start()
			return
	_mark()
