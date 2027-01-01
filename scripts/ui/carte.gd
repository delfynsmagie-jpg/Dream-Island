class_name CartePanel
extends Panneau
## Carte illustrée de l'île : lieux, joueur et habitant.

const ILE := Rect2(-98, -79, 196, 132)      ## ce que montrent les deux dessins de l'île (voir tools/art/identite.py)
const LARGE := Rect2(-128, -116, 256, 214)

var box := ILE                       ## terrain montré, en mètres
var changes: Image                   ## falaises, eaux et chemins du joueur, un pixel par point de grille
var dream := ""                      ## île rêvée affichée
var player_pos := Vector2.ZERO
var player_dir := Vector2(0, 1)
var friends := []           ## habitants dehors : [[nom, position, portrait], …]
var places := []            ## [[nom, position, icône], …]

var mark := []                       ## endroit à montrer pour une quête : [nom, position, icône]
var sea := []                        ## ce que montre la carte marine : [[nom, position, icône], …] ; vide tant que l'on n'a pas de bateau en vue
var marine := false                  ## c'est elle que l'on regarde

var _map: Control
var _list: VBoxContainer
var _flip: Bouton
var _tex: Texture2D
var _over: Texture2D
var _side := Vector2(160, 160)       ## ce que couvre l'image des changements, en mètres : un point tous les cinquante centimètres
var _t := 0.0


func _init() -> void:
	super("", Vector2(1330, 690))


func show_dream(id: String) -> void:
	## Carte d'une île rêvée, plus petite et dessinée à part.
	dream = id
	box = Rect2(-36, -36, 72, 72) if not Cimes.is_one(id) else Rect2(-46, -46, 92, 92)
	card_size = Vector2(1000, 684)


func show_town() -> void:
	## Carte de la grande ville.
	dream = "ville"
	box = Rect2(-70, -70, 140, 140)


func show_sky() -> void:
	## Carte du Monde des Nuages.
	dream = "nuages"
	box = Rect2(-60, -57, 120, 120)


func show_sea(on: bool) -> void:
	## La même île, vue de plus haut : le large, ses îlots et ses bouées.
	marine = on
	box = LARGE if on else ILE


func _picture() -> Texture2D:
	return load("res://assets/textures/carte%s.png" % ("_mer" if marine else ("" if dream == "" else "_" + dream)))


func _build() -> void:
	_tex = _picture()
	if changes:
		_over = ImageTexture.create_from_image(changes)
		_side = Vector2(changes.get_size() - Vector2i.ONE) * 0.5
	_map = Control.new()
	_map.clip_contents = false
	_map.draw.connect(_draw_map)
	_map.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_map)
	var side := VBoxContainer.new()
	side.name = "Cote"
	side.add_theme_constant_override("separation", 14)
	var name_ := Style.title(Mairie.island_name(), 34)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(name_)
	var sky := Style.label("%s, %s" % [Saison.label(), String(Saison.METEOS[Saison.weather()]).to_lower()], 22, Style.CORAIL, Style.F_FORT)
	sky.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(sky)
	if not sea.is_empty():
		_flip = Bouton.pill("La mer", Style.CIEL, "ancre", 24)
		_flip.name = "Bascule"
		_flip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_flip.pressed.connect(func() -> void:
			show_sea(not marine)
			_tex = _picture()
			_fill()
			_layout())
		side.add_child(_flip)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_list)
	side.add_child(sc)
	body.add_child(side)
	_fill()


func pins() -> Array:
	return sea if marine else places


func _fill() -> void:
	## La légende de la carte que l'on regarde.
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if _flip:
		_flip.icon = Style.icon("ile" if marine else "ancre")
		_flip.set_text("L'île" if marine else "La mer")
	if not mark.is_empty():
		_list.add_child(_row(Style.icon(mark[2]), mark[0], Style.LAVANDE))
	for p in pins():
		_list.add_child(_row(Style.icon(p[2]), p[0], Style.CORAIL))
	for f in friends:
		_list.add_child(_row(f[2], f[0], Color.WHITE))


static func _row(tex: Texture2D, text: String, tint: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.texture = tex
	t.modulate = tint
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(38, 38)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(t)
	var l := Style.label(text, 23, Style.NUIT, Style.F_FORT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # en grands caractères, un nom long passe à la ligne
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h


func _layout() -> void:
	super()
	if _map:
		var ratio := box.size.x / box.size.y
		var d := minf((body.size.y + 8.0) * ratio, body.size.x - 300.0 * minf(1.12, float(Settings.get_v("text_scale"))))
		_map.size = Vector2(d, d / ratio)
		_map.position = Vector2(0, maxf(-4.0, (body.size.y - d / ratio) * 0.5 - 4.0))
		var side: VBoxContainer = body.get_node("Cote")
		side.position = Vector2(d + 30, 6)
		var room := Vector2(body.size.x - d - 30, body.size.y - 14)
		for c: Control in side.get_children():
			c.custom_minimum_size.x = room.x      # la largeur d'abord : la hauteur des textes en dépend
		side.size = room
		side.set_deferred("size", room)


func _at(p: Vector2) -> Vector2:
	return (p - box.position) / box.size * _map.size


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_map.queue_redraw()


func _draw_map() -> void:
	var r := Rect2(Vector2.ZERO, _map.size)
	_map.draw_style_box(Style.box(Color("#7cc6e2"), 34, 0, 0), r.grow(6))
	_map.draw_texture_rect(_tex, r, false)
	if _over and marine:
		_map.draw_texture_rect(_over, Rect2(_at(-_side * 0.5), _side / box.size * _map.size), false)
	elif _over:
		_map.draw_texture_rect_region(_over, r, Rect2((box.position + _side * 0.5) * 2.0, box.size * 2.0))
	_map.draw_style_box(_frame(), r.grow(7))
	for p in pins():
		_pin(_at(p[1]), p[2], Style.CORAIL)
	for f in friends:
		_face(_at(f[1]), f[2])
	if not mark.is_empty():
		var q := _at(mark[1])
		var w := fposmod(_t * 0.9, 1.0)
		_map.draw_arc(q, 14.0 + 34.0 * w, 0, TAU, 40, Color(Style.LAVANDE, 1.0 - w), 6.0, true)
		_pin(q - Vector2(0, 6.0 * absf(sin(_t * 3.2))), mark[2], Style.LAVANDE)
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


func _face(p: Vector2, tex: Texture2D) -> void:
	## Petit médaillon d'un habitant.
	_map.draw_circle(p, 21, Style.LAVANDE, true, -1, true)
	_map.draw_circle(p, 18, Style.CREME, true, -1, true)
	_map.draw_texture_rect(tex, Rect2(p - Vector2(16, 16), Vector2(32, 32)), false)
