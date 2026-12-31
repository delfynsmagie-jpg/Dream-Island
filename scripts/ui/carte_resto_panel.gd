class_name CarteRestoPanel
extends Panneau
## Composer sa carte : on touche un plat pour l'ajouter, on le retouche pour l'enlever. De trois à cinq plats.

signal done

var picked: Array = []

var _sc: ScrollContainer
var _grid: GridContainer
var _note: Label
var _ok: Bouton
var _cells := {}


func _init() -> void:
	super("Ma carte", Vector2(1160, 660))
	picked = Restaurant.card().duplicate()


func _build() -> void:
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_sc.add_child(_grid)
	for id: String in Restaurant.known():
		var c := Case.new(Vector2(126, 126))
		c.tex = Db.icon(id)
		c.selected = id in picked
		c.set_meta("id", id)
		c.pressed.connect(func() -> void: _tap(id))
		_grid.add_child(c)
		_cells[id] = c
	_note = Style.label("", 24, Style.NUIT_DOUX)
	_note.mouse_filter = MOUSE_FILTER_IGNORE
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_note)
	_ok = Bouton.pill("C'est ma carte", Style.MENTHE, "valider", 28)
	_ok.name = "Garder"
	_ok.pressed.connect(_keep)
	body.add_child(_ok)
	_say()


func _layout() -> void:
	super()
	if _ok == null:
		return
	_ok.reset_size()
	_sc.position = Vector2.ZERO
	_sc.size = Vector2(body.size.x, body.size.y - _ok.size.y - 16.0)
	_grid.columns = maxi(1, int((_sc.size.x + 10.0) / 136.0))
	_ok.position = Vector2(body.size.x - _ok.size.x, body.size.y - _ok.size.y)
	_note.position = Vector2(4, body.size.y - _ok.size.y)
	_note.size = Vector2(body.size.x - _ok.size.x - 24.0, _ok.size.y)
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _tap(id: String) -> void:
	if id in picked:
		picked.erase(id)
	elif picked.size() < Restaurant.PLATS_MAX:
		picked.append(id)
	else:
		Son.play("refus", -8.0)
		return
	Son.ui()
	_cells[id].selected = id in picked
	_say()


func _say() -> void:
	_ok.enabled = picked.size() >= Restaurant.PLATS_MIN
	_note.text = ", ".join(picked.map(func(id: String) -> String: return Db.item_name(id))) if picked.size() >= Restaurant.PLATS_MIN else "Encore %d plat%s à choisir" % [Restaurant.PLATS_MIN - picked.size(), "s" if Restaurant.PLATS_MIN - picked.size() > 1 else ""]


func _keep() -> void:
	Restaurant.store()["carte"] = picked.duplicate()
	Jeu.set_flag("carte_resto")
	Son.play("ui_valider", -4.0)
	close()
	done.emit()
