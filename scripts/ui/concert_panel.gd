class_name ConcertPanel
extends Panneau
## Après le morceau : les étoiles, ce que l'on a gagné, et l'envie de recommencer.

signal again

var g := {}

var _top: Control
var _rows: VBoxContainer
var _buttons: HBoxContainer
var _t := 0.0


func _init(r: Dictionary = {}) -> void:
	super(r.get("nom", ""), Vector2(860, 640))
	g = r


func _build() -> void:
	_top = Control.new()
	_top.custom_minimum_size = Vector2(0, 190)
	_top.mouse_filter = MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	body.add_child(_top)
	_rows = VBoxContainer.new()
	_rows.name = "Lignes"
	_rows.add_theme_constant_override("separation", 6)
	body.add_child(_rows)
	for l: Array in g.lignes:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var i := TextureRect.new()
		i.texture = Style.icon(l[0])
		i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i.custom_minimum_size = Vector2(34, 34)
		i.modulate = Style.CORAIL
		h.add_child(i)
		var t := Style.label(l[1], 24, Style.NUIT, Style.F_FORT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(t)
		_rows.add_child(h)
	_buttons = HBoxContainer.new()
	_buttons.name = "Choix"
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_buttons.add_theme_constant_override("separation", 16)
	var off := Bouton.pill(g.get("non", "Descendre"), Style.SABLE, "", 27)
	off.ink = Style.NUIT
	off.pressed.connect(close)
	_buttons.add_child(off)
	var on := Bouton.pill("Rejouer" if not g.has("non") else "Encore", Style.MENTHE, "note" if not g.has("non") else "refaire", 27)
	on.pressed.connect(func() -> void:
		again.emit()
		close())
	_buttons.add_child(on)
	body.add_child(_buttons)
	for k in int(g.etoiles):
		get_tree().create_timer(0.35 + 0.35 * k).timeout.connect(func() -> void: Son.play("prendre", -4.0, 1.0 + 0.16 * k))


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _top and _t < 3.0:
		_top.queue_redraw()


func _draw_top() -> void:
	var c := _top.size.x * 0.5
	for k in 3:
		var at := Vector2(c + (k - 1) * 128.0, 66.0 + (12.0 if k != 1 else 0.0))
		_top.draw_texture_rect(Style.icon("etoile"), Rect2(at - Vector2(52, 52), Vector2(104, 104)), false, Color(Style.NUIT, 0.13))
		var p := clampf((_t - 0.35 - 0.35 * k) / 0.3, 0.0, 1.0)
		if k < int(g.etoiles) and p > 0.0:
			var z := 104.0 * (1.0 + 0.45 * sin(p * PI))
			_top.draw_texture_rect(Style.icon("etoile"), Rect2(at - Vector2(z, z) * 0.5, Vector2(z, z)), false, Color("#ffc53d"))
	var f := Style.F_TITRE
	var s := Style.ts(34)
	var coins := "+%d" % int(g.piecettes)
	var pct := (String(g.gros) if g.has("gros") else "%d %% %s" % [roundi(float(g.part) * 100.0), g.get("mot", "juste")]) + (", ton record" if g.record else "")
	var w := f.get_string_size(Langue.t(pct), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var w2 := f.get_string_size(Langue.t(coins), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var some: bool = int(g.piecettes) > 0 or g.get("points", false)      # au studio, on ne gagne que des souvenirs
	var x := c - (w + w2 + 84.0 if some else w) * 0.5
	_top.draw_string(f, Vector2(x, 172), Langue.t(pct), HORIZONTAL_ALIGNMENT_LEFT, -1, s, Style.NUIT)
	if not some:
		return
	_top.draw_texture_rect(Style.icon("etoile" if g.get("points", false) else "songe"), Rect2(x + w + 34, 139, 42, 42), false, Style.LAVANDE if g.get("points", false) else Besoins.OR)
	_top.draw_string(f, Vector2(x + w + 84, 172), Langue.t(coins), HORIZONTAL_ALIGNMENT_LEFT, -1, s, Style.CORAIL)


func _layout() -> void:
	super()
	if _buttons == null:
		return
	_top.position = Vector2.ZERO
	_top.size = Vector2(body.size.x, 190)
	# beaucoup à dire, en grand texte : les lignes se resserrent, aucune ne se perd derrière les boutons
	var px := 24
	while px > 15:
		var h := 0.0
		for l: Array in g.lignes:
			h += maxf(30.0, Style.F_FORT.get_multiline_string_size(Langue.t(l[1]), HORIZONTAL_ALIGNMENT_LEFT, body.size.x - 98.0, Style.ts(px)).y * 1.1) + 6.0
		if h <= body.size.y - 290.0:
			break
		px -= 1
	for r: HBoxContainer in _rows.get_children():
		(r.get_child(0) as Control).custom_minimum_size = Vector2.ONE * (34.0 if px > 22 else 28.0)
		(r.get_child(1) as Label).add_theme_font_size_override("font_size", Style.ts(px))
	_rows.position = Vector2(24, 200)
	_rows.size = Vector2(body.size.x - 48, 0)
	_buttons.size = Vector2(body.size.x, 74)
	_buttons.position = Vector2(0, body.size.y - 74)
