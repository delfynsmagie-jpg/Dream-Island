class_name AvionPanel
extends LivrePanel
## Chez Boulonne : l'avion et l'hélicoptère, leurs couleurs, leur prix, et ce qu'il manque.

var vol: Vol
var _purse: Label


func _init(v: Vol) -> void:
	vol = v
	super("Chez Boulonne", Vector2(1220, 680))
	side_w = 410.0
	cell = Vector2(150, 150)
	tabs = [["avion", "L'avion", "avion"], ["helico", "L'hélicoptère", "helico"]]
	tab = "avion" if not Vol.owns("avion") or Vol.owns("helico") else "helico"


static func picture(k: String, c: int) -> Texture2D:
	var p := "res://assets/icons/objets/veh_%s_%d.png" % [k, c]
	return load(p) if ResourceLoader.exists(p) else Style.icon(k)


func _build() -> void:
	super()
	_purse = Style.title("", 30, Style.NUIT)
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_purse)
	refresh()


func _layout() -> void:
	super()
	if _purse:
		_purse.text = "%d piécettes" % int(Jeu.state.songes)
		_purse.reset_size()
		_purse.position = Vector2(card.size.x - _purse.size.x - 100, 26)


func entries(t: String) -> Array:
	var out := []
	for c in Db.vehicules[t]["var"].size():
		out.append({"id": "%s%d" % [t, c], "tex": picture(t, c), "marque": "valider" if Vol.owns(t) and Vehicules.color_of(t) == c else ""})
	return out


func sheet(id: String) -> Dictionary:
	var c := int(id.right(1))
	var f: Dictionary = Db.vehicules[tab]
	var l := []
	var b := []
	if Vol.owns(tab):
		if Vehicules.color_of(tab) == c:
			l.append([Style.icon("valider"), "À toi. Il t'attend sur la piste" if tab == "avion" else "À toi. Il t'attend sur sa plate-forme", true, Style.MENTHE])
		else:
			l.append([Style.icon("songe"), "Repeindre : %d piécettes" % Vehicules.REPAINT, int(Jeu.state.songes) >= Vehicules.REPAINT, Color("#f7b531")])
			b.append(["Choisir cette couleur", Style.PECHE, "palette", func() -> void: _buy(c), true, true])
	else:
		if Jeu.level() < int(f.niv) and not Jeu.loose():
			l.append([Style.icon("verrou"), "Disponible au niveau %d" % int(f.niv), false])
		l.append([Style.icon("songe"), "%d piécettes" % int(f.prix), int(Jeu.state.songes) >= int(f.prix), Color("#f7b531")])
		l.append_array(LivrePanel.need_lines(f.mat))
		b.append(["Acheter", Style.MENTHE, "songe", func() -> void: _buy(c), Vol.why_not(tab) == "", true])
	return {"tex": picture(tab, c), "nom": f.nom, "desc": f.desc, "lignes": l, "boutons": b}


func _buy(c: int) -> void:
	var first := not Vol.owns(tab)
	var why := Vol.buy(tab, c)
	if why != "":
		Son.play("refus", -6.0)
		_note(why)
		return
	Son.play("songes", -3.0)
	Settings.vibrate(15)
	refresh()
	_note("Il est à toi ! Sors, il t'attend dehors." if first else "C'est repeint !")


func _note(t: String) -> void:
	var l := Style.label(t, 22, Style.CORAIL, Style.F_FORT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_child(l)
	_text_sc.set_deferred("scroll_vertical", 9999)
