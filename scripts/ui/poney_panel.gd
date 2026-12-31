class_name PoneyPanel
extends CompagnonPanel
## Le nom et la robe d'un poney, ou d'un petit que l'on accueille à l'écurie. Même fenêtre que pour un compagnon.

var key := ""                        ## sa clé dans Annexes ; « » pour un petit qui arrive
var kid := ""                        ## l'espèce de ce petit


func _init(k: String, e := "") -> void:
	key = k
	kid = e
	super()
	var had := Ecurie.row(k) if k != "" else {}
	heading = "Son nom et sa robe" if not had.is_empty() else ("Un poney à toi !" if e == "" else "Un petit %s" % String(Ecurie.PETITS[e].nom).to_lower())
	var taken := Annexes.store().values().map(func(r: Dictionary) -> String: return str(r.get("n", "")))
	var free: Array = (Ecurie.NOMS if e == "" else Ecurie.NOMS_PETITS).filter(func(n: String) -> bool: return n not in taken)
	draft = {"e": "mouton" if e == "agneau" else (e if e != "" else "poney"), "c": int(had.get("c", 0)), "n": had.get("n", free.pick_random() if not free.is_empty() else "Biscuit")}


func _build() -> void:
	super()
	var cost := 0 if kid == "" or Jeu.creative() else int(Ecurie.PETITS[kid].prix)
	_ok.set_text("C'est parfait" if cost == 0 else "L'accueillir : %s" % Besoins.coins(cost))


func _icon() -> String:
	return "patte"


func _coats() -> Array:
	match kid:
		"poussin":
			return []
		"agneau":
			return Ferme.fiche("mouton").robes.map(func(l: Array) -> Array: return l.slice(1))
	return Db.vehicules.poney["var"]


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_name_row(Ecurie.NOMS if kid == "" else Ecurie.NOMS_PETITS)
	var coats := _coats()
	if not coats.is_empty():
		_head("Sa robe")
		var f := _flow()
		for i in coats.size():
			var c := Case.new(Vector2(104, 104))
			var two: Array[Color] = [Color(String(coats[i][0])), Color(String(coats[i][1]))]
			c.swatch = two
			c.set_meta("i", i)
			c.selected = int(draft.c) == i
			c.pressed.connect(func() -> void:
				draft.c = i
				for x in f.get_children():
					x.selected = int(x.get_meta("i", -1)) == i
				_beast.paint(_colors())
				_beast.hop(1))
			f.add_child(c)
	var t := Style.label("Une carotte, un coup de brosse, une caresse : à un cœur, il te laisse monter sur son dos." if kid == "" else String(Ecurie.PETITS[kid].desc) + ".", 21, Style.NUIT_DOUX)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(t)


func _colors() -> Array:
	if kid == "poussin":
		return ["#FFD85C", "#FFE58A", ""]
	var l: Array = _coats()[clampi(int(draft.c), 0, _coats().size() - 1)]
	return [l[0], l[1], l[2] if kid == "" else ""]


func _size() -> float:
	return {"": 1.02, "poulain": 0.98, "agneau": 0.74, "poussin": 2.1}[kid]


func _finish() -> void:
	var why := ""
	if kid != "":
		why = Ecurie.adopt_kid(kid, int(draft.c), String(draft.n))
	elif Ecurie.row(key).is_empty():
		why = Ecurie.take_in(key, int(draft.c), String(draft.n))
	else:
		why = Compagnons.name_error(String(draft.n))
		if why == "":
			Ecurie.row(key).merge({"n": String(draft.n).strip_edges(), "c": int(draft.c)}, true)
	if why != "":
		Son.play("refus", -6.0)
		_note.text = why
		return
	Son.play("ui_valider", -4.0)
	DisplayServer.virtual_keyboard_hide()
	close()
	adopted.emit()
