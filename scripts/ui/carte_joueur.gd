class_name CarteJoueur
extends Control
## La carte d'une personne de la partie : son portrait (ou sa couleur, pour un vrai joueur) et son nom. On la touche pour la choisir.

signal picked

var face: Texture2D
var nom := ""
var tint := Color.WHITE
var _down := false
var _pop := 0.0


static func make(g: JeuChacun, key: String, side := Vector2(160, 142)) -> CarteJoueur:
	var c := CarteJoueur.new()
	c.custom_minimum_size = side
	c.nom = g.name_key(key)
	c.tint = g.tint(key)
	var b := g.bot(key)
	if b:
		var p := "res://assets/icons/portraits/%s.png" % b.who
		if ResourceLoader.exists(p):
			c.face = load(p)
	return c


func _process(delta: float) -> void:
	var k := move_toward(_pop, 1.0 if _down else 0.0, delta * 8.0)
	if k != _pop:
		_pop = k
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down = true
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).grow(12).has_point(e.position):
				Son.play("ui_clic", -6.0)
				picked.emit()
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-4.0 - 3.0 * _pop)
	draw_style_box(Style.box(Color(tint.lightened(0.72), 1.0), 24, 0, 3, 4, tint), r)
	var s := minf(size.x, size.y) * 0.62
	var c := Vector2(size.x * 0.5, 10.0 + s * 0.5)
	if face:
		draw_texture_rect(face, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	else:
		draw_circle(c, s * 0.42, tint, true, -1, true)
		var i := Style.icon("profil")
		draw_texture_rect(i, Rect2(c - Vector2(s, s) * 0.34, Vector2(s, s) * 0.68), false)
	var px := Style.ts(20)
	var w := Style.F_FORT.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(Style.F_FORT, Vector2(maxf(8.0, size.x * 0.5 - w * 0.5), size.y - 14.0), nom, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, px, Style.NUIT)
