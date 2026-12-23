class_name TrocPanel
extends Panneau
## Échange entre amis : chacun pose ses objets, voit ceux de l'autre, et rien ne bouge avant les deux « prêt ».

var share: Partage
var trocs: Trocs

var _a: Label
var _b: Label
var _mine: GridContainer
var _theirs: GridContainer
var _bag: GridContainer
var _sc: ScrollContainer
var _ok: Bouton
var _note: Label


func _init(s: Partage = null) -> void:
	super("Échange", Vector2(1240, 680))
	share = s
	trocs = s._trades if s else null


func _build() -> void:
	_a = Style.label("Tu donnes", 24, Style.NUIT, Style.F_FORT)
	_b = Style.label("%s donne" % trocs._name(trocs.with), 24, Style.NUIT, Style.F_FORT)
	_note = Style.label("Touche un objet de ton sac pour l'ajouter, touche-le encore pour en mettre plus.", 21, Style.NUIT_DOUX)
	for l: Label in [_a, _b, _note]:
		l.mouse_filter = MOUSE_FILTER_IGNORE
		body.add_child(l)
	_mine = _table()
	_theirs = _table()
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_bag = GridContainer.new()
	_bag.add_theme_constant_override("h_separation", 8)
	_bag.add_theme_constant_override("v_separation", 8)
	_sc.add_child(_bag)
	_ok = Bouton.pill("Prêt", Style.MENTHE, "valider", 30)
	_ok.name = "Pret"
	_ok.pressed.connect(func() -> void: trocs.set_ready(not trocs.ready_me))
	body.add_child(_ok)
	trocs.moved.connect(_refresh)
	closed.connect(func() -> void:
		if trocs.with != 0:
			trocs.leave())
	_refresh()


func _table() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	body.add_child(g)
	return g


func _refresh() -> void:
	if trocs.with == 0:
		close()
		return
	_fill(_mine, trocs.mine, true)
	_fill(_theirs, trocs.theirs, false)
	for c in _bag.get_children():
		_bag.remove_child(c)
		c.queue_free()
	var stock := {}
	for s: Array in Jeu.state.bag:
		if Trocs.can_give(s[0]):
			stock[s[0]] = Jeu.total(s[0])
	for id: String in Jeu.state.reserve:
		if Trocs.can_give(id):
			stock[id] = Jeu.total(id)
	for id: String in stock:
		var left: int = int(stock[id]) - _in(trocs.mine, id)
		if left <= 0:
			continue
		var c := Case.new(Vector2(100, 100))
		c.tex = Db.icon(id)
		c.count = left
		c.set_meta("id", id)
		c.pressed.connect(func() -> void: _add(id, 1))
		_bag.add_child(c)
	_ok.color = Style.CORAIL if trocs.ready_me else Style.MENTHE
	_ok.set_text("Attendre" if trocs.ready_me else "Prêt")
	_ok.enabled = not (trocs.mine.is_empty() and trocs.theirs.is_empty())
	_b.text = "%s donne%s" % [trocs._name(trocs.with), " : c'est prêt !" if trocs.ready_them else ""]
	_b.add_theme_color_override("font_color", Style.MENTHE.darkened(0.25) if trocs.ready_them else Style.NUIT)
	_layout()


func _fill(g: GridContainer, list: Array, own: bool) -> void:
	for c in g.get_children():
		g.remove_child(c)
		c.queue_free()
	for k in Trocs.SLOTS:
		var c := Case.new(Vector2(104, 104))
		if k < list.size():
			var id: String = list[k][0]
			c.tex = Db.icon(id)
			c.count = int(list[k][1])
			c.set_meta("id", id)
			if own:
				c.pressed.connect(func() -> void: _add(id, -int(list[k][1])))
			else:
				c.pressed.connect(func() -> void: _note.text = "%s : %s" % [Db.item_name(id), Db.items[id].desc])
		else:
			c.empty = true
		g.add_child(c)


static func _in(list: Array, id: String) -> int:
	for x: Array in list:
		if x[0] == id:
			return int(x[1])
	return 0


func _add(id: String, n: int) -> void:
	var l: Array = trocs.mine.duplicate(true)
	for x: Array in l:
		if x[0] == id:
			x[1] = clampi(int(x[1]) + n, 0, mini(99, Jeu.total(id)))
			trocs.offer(l.filter(func(y: Array) -> bool: return int(y[1]) > 0))
			return
	if l.size() >= Trocs.SLOTS or n <= 0:
		Son.play("refus", -8.0)
		return
	l.append([id, n])
	trocs.offer(l)


func _layout() -> void:
	super()
	if _ok == null:
		return
	var w := 3 * 112.0
	_a.position = Vector2(4, 0)
	_mine.position = Vector2(0, 34)
	_theirs.position = Vector2(body.size.x - w, 34)
	_b.position = Vector2(body.size.x - w + 4, 0)
	_b.size.x = w
	_ok.size = _ok.custom_minimum_size
	_ok.position = Vector2((body.size.x - _ok.size.x) * 0.5, 100)
	_note.position = Vector2(4, 268)
	_note.size = Vector2(body.size.x - 8, 30)
	_sc.position = Vector2(0, 306)
	_sc.size = Vector2(body.size.x, body.size.y - 306)
	_bag.columns = maxi(1, int((body.size.x - 12.0) / 108.0))
