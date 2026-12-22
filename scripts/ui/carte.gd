class_name CartePanel
extends Panneau
## Carte illustrée de l'île : lieux, joueur et habitant.

const EXT := 104.0

var player_pos := Vector2.ZERO
var player_dir := Vector2(0, 1)
var friend_pos := Vector2.INF
var friend_name := ""
var places := []            ## [[nom, position, icône], …]

var _map: Control
var _tex: Texture2D
var _t := 0.0


func _init() -> void:
	super("", Vector2(1000, 684))


func _build() -> void:
	_tex = load("res://assets/textures/carte.png")
	_map = Control.new()
	_map.clip_contents = false
	_map.draw.connect(_draw_map)
	_map.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_map)
	var side := VBoxContainer.new()
	side.name = "Cote"
	side.add_theme_constant_override("separation", 14)
	side.add_child(Style.title("L'île " + Style.de(Jeu.state.name), 36))
	for p in places:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var t := TextureRect.new()
		t.texture = Style.icon(p[2])
		t.modulate = Style.CORAIL
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(38, 38)
		h.add_child(t)
		h.add_child(Style.label(p[0], 24, Style.NUIT, Style.F_FORT))
		side.add_child(h)
	if friend_name != "":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var t := TextureRect.new()
		t.texture = Style.icon("parler")
		t.modulate = Style.LAVANDE
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(38, 38)
		h.add_child(t)
		h.add_child(Style.label(friend_name, 24, Style.NUIT, Style.F_FORT))
		side.add_child(h)
	body.add_child(side)


func _layout() -> void:
	super()
	if _map:
		var d := body.size.y + 8.0
		_map.size = Vector2(d, d)
		_map.position = Vector2(0, -4)
		body.get_node("Cote").position = Vector2(d + 34, 6)


func _at(p: Vector2) -> Vector2:
	return (p / EXT + Vector2(0.5, 0.5)) * _map.size


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_map.queue_redraw()


func _draw_map() -> void:
	var r := Rect2(Vector2.ZERO, _map.size)
	_map.draw_style_box(Style.box(Color("#7cc6e2"), 34, 0, 0), r.grow(6))
	_map.draw_texture_rect(_tex, r, false)
	_map.draw_style_box(_frame(), r.grow(7))
	for p in places:
		_pin(_at(p[1]), p[2], Style.CORAIL)
	if friend_pos != Vector2.INF:
		_pin(_at(friend_pos), "parler", Style.LAVANDE)
	var c := _at(player_pos)
	var k := 1.0 + 0.10 * sin(_t * 4.0)
	_map.draw_circle(c, 17 * k, Color(1, 1, 1, 0.45), true, -1, true)
	_map.draw_circle(c, 11, Color.WHITE, true, -1, true)
	_map.draw_circle(c, 8, Style.CORAIL, true, -1, true)
	var d := player_dir.normalized()
	var o := Vector2(-d.y, d.x)
	_map.draw_colored_polygon(PackedVector2Array([c + d * 24, c + d * 13 + o * 7, c + d * 13 - o * 7]), Color.WHITE)


func _frame() -> StyleBoxFlat:
	var s := Style.box(Color(0, 0, 0, 0), 36, 0, 0, 9, Style.CREME)
	s.draw_center = false
	return s


func _pin(p: Vector2, ic: String, col: Color) -> void:
	var c := p - Vector2(0, 26)
	_map.draw_colored_polygon(PackedVector2Array([p, c + Vector2(-9, 13), c + Vector2(9, 13)]), col)
	_map.draw_circle(c, 20, col, true, -1, true)
	_map.draw_circle(c, 16.5, Style.CREME, true, -1, true)
	_map.draw_texture_rect(Style.icon(ic), Rect2(c - Vector2(12, 12), Vector2(24, 24)), false, col)
