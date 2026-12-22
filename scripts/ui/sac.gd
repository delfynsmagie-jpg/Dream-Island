class_name SacPanel
extends Panneau
## Contenu du sac. En mode cadeau, toucher un objet l'offre à l'habitant.

signal chosen(id: String)
signal eaten(id: String)

var gift_mode := false

var _grid: GridContainer
var _info: Control
var _icon: TextureRect
var _nm: Label
var _desc: Label
var _val: Label
var _btn: Bouton
var _sel := ""


func _init(gift := false) -> void:
	super("Choisis un cadeau" if gift else "Mon sac", Vector2(1120, 640))
	gift_mode = gift


func _build() -> void:
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	body.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(_grid)
	_info = Control.new()
	body.add_child(_info)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info.add_child(_icon)
	_nm = Style.title("", 30)
	_nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(_nm)
	_desc = Style.label("", 23, Style.NUIT_DOUX)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_child(_desc)
	_val = Style.label("", 21, Style.CORAIL, Style.F_FORT)
	_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_child(_val)
	_btn = Bouton.pill("Offrir" if gift_mode else "Manger", Style.CORAIL if gift_mode else Style.MENTHE, "cadeau" if gift_mode else "manger", 28)
	_btn.pressed.connect(_use)
	_info.add_child(_btn)
	refresh()


func _layout() -> void:
	super()
	if _grid == null:
		return
	var sc: ScrollContainer = body.get_node("Defilement")
	var iw := 300.0
	sc.size = Vector2(body.size.x - iw - 28, body.size.y)
	_info.position = Vector2(body.size.x - iw, 0)
	_info.size = Vector2(iw, body.size.y)
	_icon.position = Vector2(iw * 0.5 - 74, 0)
	_icon.size = Vector2(148, 148)
	_nm.position = Vector2(0, 150)
	_nm.size = Vector2(iw, 44)
	_desc.position = Vector2(0, 200)
	_desc.size = Vector2(iw, 150)
	_val.position = Vector2(0, body.size.y - 118)
	_val.size = Vector2(iw, 30)
	_btn.size = _btn.custom_minimum_size
	_btn.position = Vector2((iw - _btn.size.x) * 0.5, body.size.y - 80)


func refresh() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var bag: Array = Jeu.state.bag
	if _sel != "" and Jeu.count(_sel) == 0:
		_sel = ""
	if _sel == "" and bag.size() > 0:
		_sel = bag[0][0]
	for i in Jeu.BAG_SIZE:
		var c := Case.new(Vector2(112, 112))
		if i < bag.size():
			var id: String = bag[i][0]
			c.tex = load("res://assets/icons/objets/%s.png" % id)
			c.count = int(bag[i][1])
			c.selected = id == _sel
			c.pressed.connect(func() -> void:
				_sel = id
				_select())
			c.set_meta("id", id)
		else:
			c.empty = true
		_grid.add_child(c)
	_select()


func _select() -> void:
	for c in _grid.get_children():
		if c.has_meta("id"):
			c.selected = c.get_meta("id") == _sel
	if _sel == "":
		_icon.texture = null
		_nm.text = "Rien à offrir…" if gift_mode else "Le sac est vide"
		_desc.text = "Ramasse des coquillages, des fleurs ou des fruits sur l'île."
		_val.text = ""
		_btn.visible = false
		return
	var it: Dictionary = Db.items[_sel]
	_icon.texture = load("res://assets/icons/objets/%s.png" % _sel)
	_nm.text = it.nom
	_desc.text = it.desc
	_val.text = "Valeur : %d songes" % int(it.valeur)
	_btn.visible = gift_mode or bool(it.get("mangeable", false))


func _use() -> void:
	if _sel == "":
		return
	if gift_mode:
		chosen.emit(_sel)
		close()
	else:
		if Jeu.remove_item(_sel, 1):
			eaten.emit(_sel)
			refresh()
