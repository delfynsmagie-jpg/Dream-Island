class_name BetePanel
extends CompagnonPanel
## Accueillir une bête à la ferme : sa robe et son nom. Même fenêtre que pour un compagnon, avec moins de choix.

var home := ""                       ## bâtiment où elle va vivre
var species := ""


func _init(id: String) -> void:
	home = id
	species = Ferme.species_of(id)
	super()
	heading = "Une poule de plus" if species == "poule" else "Un mouton de plus"
	var f := Ferme.fiche(species)
	var taken := Ferme.store().values().map(func(r: Dictionary) -> String: return r.get("n", ""))
	var free: Array = f.noms.filter(func(n: String) -> bool: return n not in taken)
	draft = {"e": species, "c": 0, "n": free.pick_random() if not free.is_empty() else f.nom}


func _build() -> void:
	super()
	var cost := Ferme.price(species)
	_ok.set_text("L'accueillir" if cost == 0 else "L'accueillir : %s" % Besoins.coins(cost))


func _icon() -> String:
	return "patte"


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_name_row(Ferme.fiche(species).noms)
	_head("Sa robe")
	var f := _flow()
	var coats: Array = Ferme.fiche(species).robes
	for i in coats.size():
		var c := Case.new(Vector2(128, 128))
		c.tex = AnimauxPanel.portrait({"e": species, "c": i})
		c.set_meta("i", i)
		c.selected = int(draft.c) == i
		c.pressed.connect(func() -> void:
			draft.c = i
			for x in f.get_children():
				x.selected = int(x.get_meta("i", -1)) == i
			_beast.paint(Ferme.colors_of(draft))
			_beast.hop(1))
		f.add_child(c)
	var t := Style.label("Elle pond presque chaque jour, surtout si tu la nourris : %s." % Ferme.fiche(species).repas if species == "poule" else "Sa laine pousse en deux jours s'il est nourri (%s), en quatre sinon." % Ferme.fiche(species).repas, 22, Style.NUIT_DOUX)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(t)


func _colors() -> Array:
	return Ferme.colors_of(draft)


func _size() -> float:
	return 1.0 if species == "poule" else 0.78


func _finish() -> void:
	var why := Ferme.welcome(home, int(draft.c), String(draft.n))
	if why != "":
		Son.play("refus", -6.0)
		_note.text = why
		return
	Son.play("ui_valider", -4.0)
	DisplayServer.virtual_keyboard_hide()
	close()
	adopted.emit()
