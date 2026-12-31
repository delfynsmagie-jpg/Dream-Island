class_name ArriveePanel
extends Panneau
## Fin d'une course : le classement, les points, et ce que l'on fait ensuite.

signal again
signal shop

var rows: Array = []                 ## [[place, nom, temps, moi], …]
var gain := {}                       ## {pts, etoiles, double, record, total}


func _init(r := [], g := {}) -> void:
	super("Classement", Vector2(1140, 670))
	rows = r
	gain = g


func _build() -> void:
	var list := VBoxContainer.new()
	list.name = "Liste"
	list.add_theme_constant_override("separation", 7)
	body.add_child(list)
	for r: Array in rows:
		list.add_child(_row(r))
	var sc := Panneau.scroll()           # en très grand texte, la fin se fait glisser
	sc.name = "Gains"
	body.add_child(sc)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.mouse_filter = MOUSE_FILTER_PASS
	sc.add_child(side)
	var big := Style.title("+%d points" % int(gain.pts), 44, Style.CORAIL)
	side.add_child(big)
	for l: Array in gain.lignes:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = MOUSE_FILTER_PASS
		var t := TextureRect.new()
		t.texture = Style.icon(l[0])
		t.modulate = Style.LAVANDE
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(34, 34)
		t.mouse_filter = MOUSE_FILTER_PASS
		h.add_child(t)
		var x := Style.label(l[1], 23, Style.NUIT, Style.F_FORT)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.mouse_filter = MOUSE_FILTER_PASS
		h.add_child(x)
		side.add_child(h)
	var a := Bouton.pill("Rejouer", Style.MENTHE, "tourner", 27)
	a.name = "Rejouer"
	a.pressed.connect(func() -> void:
		again.emit()
		close())
	body.add_child(a)
	var b := Bouton.pill("La boutique", Style.CIEL, "boutique", 27)
	b.name = "Boutique"
	b.pressed.connect(func() -> void:
		shop.emit()
		close())
	body.add_child(b)


func _row(r: Array) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 66)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_style_box(Style.box(Color.WHITE if not r[3] else Color("#fff1cf"), 22, 0, 4), Rect2(Vector2.ZERO, c.size))
		var y := c.size.y * 0.5
		var n := int(r[0])
		var medal: Color = [Color("#ffc53d"), Color("#b9c3d3"), Color("#e09a5f")][n - 1] if n <= 3 else Style.SABLE
		c.draw_circle(Vector2(40, y), 23, medal, true, -1, true)
		var w := Style.F_TITRE.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		c.draw_string(Style.F_TITRE, Vector2(40 - w * 0.5, y + 10), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE if n <= 3 else Style.NUIT)
		c.draw_string(Style.F_TITRE, Vector2(80, y + 9), Langue.t(String(r[1]) + (" (toi)" if r[3] else "")), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 220, 26, Style.NUIT)
		var t := RollerUI.clock(float(r[2]))
		var tw := Style.F_FORT.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		c.draw_string(Style.F_FORT, Vector2(c.size.x - tw - 22, y + 9), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.NUIT_DOUX))
	return c


func _layout() -> void:
	super()
	var list := body.get_node_or_null("Liste") as Control
	if list == null:
		return
	list.size = Vector2(body.size.x * 0.58, 0)
	var a := body.get_node("Rejouer") as Bouton
	var b := body.get_node("Boutique") as Bouton
	a.size = a.custom_minimum_size
	b.size = b.custom_minimum_size
	a.position = Vector2(body.size.x - a.size.x, body.size.y - a.size.y)
	b.position = Vector2(a.position.x - b.size.x - 14.0, a.position.y)
	var side := body.get_node("Gains") as Control
	side.position = Vector2(body.size.x * 0.58 + 26, 0)
	side.size = Vector2(body.size.x * 0.42 - 26, a.position.y - 14.0)
