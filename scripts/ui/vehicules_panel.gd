class_name VehiculesPanel
extends LivrePanel
## La vitrine de Ventôse : un onglet par véhicule, une case par couleur. Dans son garage, rien que les siens, et l'on repart avec.

signal taken(id: String)             ## dans son garage : « Sortir avec »

var home := false
var _purse: Label


func _init(first := "", at_home := false) -> void:
	super("Ton garage" if at_home else "La Tortue pressée", Vector2(1220, 680))
	home = at_home
	side_w = 400.0
	cell = Vector2(150, 150)
	for id: String in Vehicules.wheels() if home else Vehicules.sold() + Vehicules.earned():      # ni poney ni dragon au garage
		tabs.append([id, Db.vehicules[id].nom, Vehicules.ICONS[id]])
	tab = first if first != "" else Vehicules.current()
	if not tabs.any(func(t: Array) -> bool: return t[0] == tab):
		tab = Db.vehicules.keys()[0] if tabs.is_empty() else String(tabs[0][0])


static func picture(id: String, c: int) -> Texture2D:
	return load("res://assets/icons/objets/veh_%s_%d.png" % [id, c])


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
	var mine: bool = Vehicules.store().a.has(t)
	for c in Db.vehicules[t]["var"].size():
		out.append({"id": str(c), "tex": picture(t, c), "marque": "valider" if mine and Vehicules.color_of(t) == c else ""})
	if sel == "" and mine:
		sel = str(Vehicules.color_of(t))
	return out


func sheet(k: String) -> Dictionary:
	var v: Dictionary = Db.vehicules[tab]
	var c := int(k)
	var mine: bool = Vehicules.store().a.has(tab)
	var l := [[Style.icon("chrono"), "Vitesse : %s" % _stars(remap(float(v.v), 5.0, 7.6, 2.0, 5.0)), true, Style.CORAIL], [Style.icon("tourner"), "Souplesse : %s" % _stars(remap(float(v.tour), 2.3, 3.9, 2.0, 5.0)), true, Style.CIEL]]
	var b := []
	var lock := Vehicules.locked(tab)
	if mine and Vehicules.color_of(tab) == c:
		l.append([Style.icon("valider"), "À toi", true, Style.MENTHE])
		if home:
			b.append(["Sortir avec", Style.MENTHE, Vehicules.ICONS[tab], _take_out])
		else:
			b.append(["Rouler avec", Style.LAVANDE, Vehicules.ICONS[tab], func() -> void: _choose_ride()])
	elif mine:
		l.append([Style.icon("songe"), "Repeindre : %d piécettes" % Vehicules.REPAINT, int(Jeu.state.songes) >= Vehicules.REPAINT, Color("#f7b531")])
		b.append(["Choisir cette couleur", Style.PECHE, "palette", func() -> void: _buy(c), true, true])
	elif lock > 0:
		l.append([Style.icon("verrou"), "Disponible au niveau %d" % lock, false])
	else:
		l.append([Style.icon("songe"), "%d piécettes" % int(v.prix), int(Jeu.state.songes) >= int(v.prix), Color("#f7b531")])
		b.append(["Acheter", Style.MENTHE, "songe", func() -> void: _buy(c), true, true])
	return {"tex": picture(tab, c), "nom": v.nom, "desc": v.desc, "lignes": l, "boutons": b}


static func _stars(n: float) -> String:
	return "%d sur 5" % clampi(roundi(n), 1, 5)


func _buy(c: int) -> void:
	var why := Vehicules.buy(tab, c)
	if why != "":
		Son.play("refus", -6.0)
		_note(why)
		return
	Son.play("songes", -3.0)
	Settings.vibrate(15)
	refresh()
	_note("Il est dans ta poche. Dehors, touche son bouton pour rouler." if Vehicules.store().choix == tab and not home else "C'est repeint !")


func _choose_ride() -> void:
	Vehicules.store().choix = tab
	Son.play("ui_valider", -4.0)
	_note("Choisi ! Dehors, touche son bouton pour rouler.")


func _take_out() -> void:
	var id := tab
	Son.play("ui_valider", -4.0)
	closed.connect(func() -> void: taken.emit(id), CONNECT_ONE_SHOT)
	close()


func _note(t: String) -> void:
	var l := Style.label(t, 22, Style.CORAIL, Style.F_FORT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_child(l)
	_text_sc.set_deferred("scroll_vertical", 9999)
