class_name SymbolePanel
extends Panneau
## Une image pleine à craquer, et un seul symbole à y trouver. On prend son temps : rien ne presse, sauf la curiosité.

signal found

const W := Vector2(860, 500)
const SIGNES := ["couronne", "cle", "ancre", "lune", "drapeau", "coeur", "flute", "perle", "gomme", "pinceau", "fleur", "poisson", "note", "cristal", "champignon", "gant"]
const ESSAIS := 6                    ## erreurs avant que Maître Rébus ne mélange tout

static var _crowd: Array = []

var won := false
var sign := ""
var at := Vector2.ZERO               ## où il se cache, dans l'image

var _seed := 0
var _items: Array = []               ## [texture, centre, taille, angle, teinte]
var _pic: Control
var _side: VBoxContainer
var _hint: Bouton
var _note: Label
var _wrong := 0
var _t := 0.0
var _spark := 0.0
var _marks: Array = []               ## touches ratées : [endroit, âge]
var _sky := [Color("#8cc4f4"), Color("#fff0d6")]


static func crowd() -> Array:
	if _crowd.is_empty():
		var types := ["fruit", "fleur", "poisson", "insecte", "legume", "plage", "plat", "matiere", "outil"]
		_crowd = Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type in types or Db.items[id].type == "meuble" and Db.items[id].get("petit", false))
		_crowd.sort_custom(func(a: String, b: String) -> bool: return hash(a) < hash(b))
	return _crowd


func _init(s := 1) -> void:
	_seed = s
	super("Le symbole caché", Vector2(1210, 640))


func _build() -> void:
	_pic = Control.new()
	_pic.name = "Image"
	_pic.custom_minimum_size = W
	_pic.clip_contents = true
	_pic.draw.connect(_draw_picture)
	_pic.gui_input.connect(_touch)
	body.add_child(_pic)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 14)
	body.add_child(_side)
	_note = Style.label("", 23, Style.NUIT_DOUX, Style.F_FORT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = Bouton.pill("Un indice", Style.PECHE, "eclat", 26)
	_hint.name = "Indice"
	_hint.pressed.connect(func() -> void:
		_spark = 2.4
		_t = 0.0
		Son.play("magie", -8.0))
	_mix()


func _mix() -> void:
	## Compose l'image : le fond, la foule, quelques faux amis, et le vrai.
	var r := RandomNumberGenerator.new()
	r.seed = _seed
	_items.clear()
	_wrong = 0
	_t = 0.0
	_sky = [[Color("#8cc4f4"), Color("#fff0d6")], [Color("#5b6fc8"), Color("#f7b6da")], [Color("#6cc9ad"), Color("#fff6c8")], [Color("#f59a7a"), Color("#ffe9b0")]][r.randi() % 4]
	var signs := SIGNES.duplicate()
	for k in range(signs.size() - 1, 0, -1):
		var j := r.randi_range(0, k)
		var x: String = signs[k]
		signs[k] = signs[j]
		signs[j] = x
	sign = signs[0]
	at = Vector2(r.randf_range(70, W.x - 70), r.randf_range(64, W.y - 60))
	var many := crowd()
	var spots: Array[Vector2] = []
	for i in 15:
		for j in 9:
			spots.append(Vector2((i + 0.5) * W.x / 15.0 + r.randf_range(-16, 16), (j + 0.5) * W.y / 9.0 + r.randf_range(-14, 14)))
	for k in range(spots.size() - 1, 0, -1):
		var j := r.randi_range(0, k)
		var x := spots[k]
		spots[k] = spots[j]
		spots[j] = x
	var tints := [Color("#fff6e2"), Color("#ffe08a"), Color("#bfe6ff"), Color("#ffd0dc"), Color("#d8f5d0")]
	var hidden := false
	var decoys := 0
	for k in spots.size():
		var p := spots[k]
		if k == spots.size() / 2:
			_items.append([Style.icon(sign), at, 46.0, r.randf_range(-0.7, 0.7), tints[r.randi() % tints.size()]])
			hidden = true
		if hidden and p.distance_to(at) < 47.0:
			continue                     # il reste visible : bien caché ne veut pas dire introuvable
		if k % 12 == 5 and decoys < 11:
			decoys += 1
			if p.distance_to(at) > 60.0:
				_items.append([Style.icon(signs[1 + decoys % (signs.size() - 1)]), p, 46.0, r.randf_range(-0.7, 0.7), tints[r.randi() % tints.size()]])
			continue
		_items.append([Db.icon(many[r.randi() % many.size()]), p, r.randf_range(62, 104), r.randf_range(-0.9, 0.9), Color.WHITE])
	_say("Il est là, quelque part. Touche-le quand tu le vois.")
	_fill()


func _fill() -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		if c not in [_note, _hint]:
			c.queue_free()
	var l := Style.label("Trouve ce symbole", 26, Style.NUIT, Style.F_FORT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(l)
	var box := Control.new()
	box.custom_minimum_size = Vector2(150, 150)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.draw.connect(func() -> void:
		box.draw_style_box(Style.box(Style.LAVANDE, 30, 0, 6), Rect2(Vector2.ZERO, box.size))
		box.draw_texture_rect(Style.icon(sign), Rect2(Vector2(25, 25), Vector2(100, 100)), false, Color.WHITE))
	_side.add_child(box)
	_side.add_child(_note)
	_side.add_child(_hint)


func _layout() -> void:
	super()
	if _pic == null:
		return
	var k := minf(1.0, minf((body.size.x - 280.0) / W.x, body.size.y / W.y))
	_pic.position = Vector2(0, maxf(0.0, (body.size.y - W.y * k) * 0.5))
	_pic.size = W
	_pic.scale = Vector2.ONE * k
	_side.position = Vector2(W.x * k + 26.0, 4.0)
	_side.size = Vector2(body.size.x - W.x * k - 26.0, body.size.y - 8.0)
	_side.custom_minimum_size.x = _side.size.x


func _say(t: String) -> void:
	_note.text = t


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_spark = maxf(0.0, _spark - delta)
	_hint.visible = not won and _t > 20.0
	for m: Array in _marks.duplicate():
		m[1] += delta
		if m[1] > 0.7:
			_marks.erase(m)
	_pic.queue_redraw()


func _draw_picture() -> void:
	var n := 12
	for k in n:
		_pic.draw_rect(Rect2(0, W.y * k / n, W.x, W.y / n + 1), (_sky[0] as Color).lerp(_sky[1], float(k) / (n - 1)))
	for h: Array in [[0.62, 0.32, Color(1, 1, 1, 0.22)], [0.78, 0.55, Color(0.2, 0.5, 0.4, 0.20)]]:
		var pts := PackedVector2Array([Vector2(0, W.y)])
		for x in 25:
			pts.append(Vector2(W.x * x / 24.0, W.y * (float(h[0]) - 0.10 * sin(x * float(h[1]) + _seed % 7))))
		pts.append(W)
		_pic.draw_colored_polygon(pts, h[2])
	for i: Array in _items:
		if i[0] == null:
			continue
		var s: float = i[2]
		_pic.draw_set_transform(i[1], i[3], Vector2.ONE)
		_pic.draw_texture_rect(i[0], Rect2(-Vector2(s, s) * 0.5, Vector2(s, s)), false, i[4])
	_pic.draw_set_transform(Vector2.ZERO)
	if won:
		var a := fposmod(_t * 1.4, 1.0)
		_pic.draw_arc(at, 40.0 + 10.0 * sin(_t * 6.0), 0, TAU, 40, Color("#fff6e2"), 8.0, true)
		_pic.draw_arc(at, 40.0 + 60.0 * a, 0, TAU, 40, Color(1, 0.9, 0.5, 1.0 - a), 5.0, true)
	elif _spark > 0.0:
		# l'indice : un grand rond de lumière, dans le bon coin
		var c := at + Vector2(sin(float(_seed % 97)) * 60.0, cos(float(_seed % 89)) * 50.0)
		_pic.draw_circle(c, 128.0, Color(1, 1, 0.8, 0.26 * minf(1.0, _spark)), true, -1, true)
		_pic.draw_arc(c, 128.0, 0, TAU, 60, Color(1, 1, 0.85, 0.9 * minf(1.0, _spark)), 6.0, true)
	for m: Array in _marks:
		var c := Color("#e8566a", 1.0 - float(m[1]) / 0.7)
		_pic.draw_line(m[0] + Vector2(-18, -18), m[0] + Vector2(18, 18), c, 8.0, true)
		_pic.draw_line(m[0] + Vector2(18, -18), m[0] + Vector2(-18, 18), c, 8.0, true)
	_pic.draw_rect(Rect2(Vector2.ZERO, W), Style.NUIT, false, 6.0)


func _touch(e: InputEvent) -> void:
	if won or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = e.position
	if p.distance_to(at) <= 40.0:
		won = true
		_t = 0.0
		Son.play("bravo", -3.0)
		Settings.vibrate(20)
		_say("Trouvé !")
		_hint.visible = false
		found.emit()
		await get_tree().create_timer(1.7).timeout
		if is_inside_tree():
			close()
		return
	_wrong += 1
	_marks.append([p, 0.0])
	Son.play("rate", -9.0)
	if _wrong >= ESSAIS:
		_seed = hash("%d|encore" % _seed)
		_mix()
		_say("Trop d'essais : Maître Rébus a tout mélangé ! Regarde bien avant de toucher.")
		_layout()
	else:
		_say(["Pas là…", "Presque ! Ou pas du tout.", "Ce n'est pas lui.", "Hmm, non."][_wrong % 4])
