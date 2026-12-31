class_name ClassementPanel
extends Panneau
## Le classement entre deux épreuves : la place, l'animal, avec qui il est venu, ses points. Notre ligne est en doré.

var _rows: Array = []                ## [[nom, avec qui, points, c'est nous ?], …], du premier au dernier
var _next := ""
var _list: VBoxContainer
var _go: Bouton
var _t := 0.0


func _init(title := "", rows: Array = [], next := "Continuer") -> void:
	super(title, Vector2(860, 610))
	_rows = rows
	_next = next


func _build() -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_list)
	for i in _rows.size():
		_list.add_child(_row(i, _rows[i]))
	_go = Bouton.pill(_next, Style.MENTHE, "fleche_d", 28)
	_go.pressed.connect(close)
	body.add_child(_go)


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	for c: Control in _list.get_children():
		c.queue_redraw()


func _row(rank: int, r: Array) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 76)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var x := (1.0 - smoothstep(0.0, 1.0, clampf(_t * 3.0 - (3 - rank) * 0.35, 0.0, 1.0))) * 60.0
		c.draw_style_box(Style.box(Color("#fff1cf") if r[3] else Color.WHITE, 24, 0, 4), Rect2(Vector2(x, 0), Vector2(c.size.x - x, c.size.y)))
		var y := c.size.y * 0.5
		c.draw_circle(Vector2(44 + x, y), 25, [Color("#ffc53d"), Color("#b9c3d3"), Color("#e09a5f"), Style.SABLE][mini(3, rank)], true, -1, true)
		var n := str(rank + 1)
		var w := Style.F_TITRE.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		c.draw_string(Style.F_TITRE, Vector2(44 + x - w * 0.5, y + 11), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE if rank < 3 else Style.NUIT_DOUX)
		c.draw_string(Style.F_TITRE, Vector2(88 + x, y + 1), str(r[0]), HORIZONTAL_ALIGNMENT_LEFT, c.size.x * 0.6, 29, Style.NUIT)
		c.draw_string(Style.F_FORT, Vector2(88 + x, y + 27), Langue.t(str(r[1])), HORIZONTAL_ALIGNMENT_LEFT, c.size.x * 0.6, 20, Style.NUIT_DOUX)
		var p := Langue.t("%d points" % int(r[2]))
		var tw := Style.F_FORT.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		c.draw_string(Style.F_FORT, Vector2(c.size.x - tw - 26, y + 9), p, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Style.NUIT_DOUX))
	return c


func _layout() -> void:
	super()
	if _list == null:
		return
	_list.size = Vector2(body.size.x, 0)
	_go.size = _go.custom_minimum_size
	_go.position = Vector2((body.size.x - _go.size.x) * 0.5, body.size.y - _go.size.y - 4)
