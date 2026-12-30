class_name PlanGrottePanel
extends Panneau
## Le plan de la grotte : les salles visitées, celles que l'on devine, et ce qu'il y reste à cueillir aujourd'hui.

## place de chaque salle sur le plan (en parts de la fenêtre) et passages entre elles
const AT := {"seuil": Vector2(0.60, 0.92), "galerie": Vector2(0.20, 0.74), "lac": Vector2(0.30, 0.30), "cristaux": Vector2(0.76, 0.46), "nid": Vector2(0.95, 0.06), "secret_flair": Vector2(0.96, 0.88), "secret_echo": Vector2(0.03, 0.42), "secret_cascade": Vector2(0.55, 0.03)}
const LINKS := [["seuil", "galerie"], ["galerie", "lac"], ["lac", "cristaux"], ["cristaux", "seuil"], ["cristaux", "nid"], ["seuil", "secret_flair"], ["galerie", "secret_echo"], ["lac", "secret_cascade"]]

var here := ""                       ## salle où l'on se trouve

var _map: Control
var _side: VBoxContainer


func _init(salle := "") -> void:
	here = salle
	super("Le plan de la grotte", Vector2(1240, 680))


func _build() -> void:
	_map = Control.new()
	_map.name = "Plan"
	_map.mouse_filter = MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	body.add_child(_map)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 14)
	body.add_child(_side)
	var seen: Array = Cavernes.mine().salles
	var halls := Grotte.NAMES.filter(func(k: String) -> bool: return not k.begins_with("secret"))
	_line(Style.icon("grotte"), "%d salle%s sur %d" % [halls.filter(func(k: String) -> bool: return k in seen).size(), "s" if seen.size() > 1 else "", halls.size()])
	_line(Style.icon("cle"), "%d secret%s sur %d" % [Cavernes.secrets_found(), "s" if Cavernes.secrets_found() > 1 else "", Cavernes.SECRETS.size()])
	var gems := 0
	var glow := 0
	for k: String in seen:
		var f := Grotte.info(k)
		for i in f.cristaux.size():
			gems += Cavernes.HITS - mini(Cavernes.HITS, Cavernes.taken("%s:c%d" % [k, i]))
		for i in f.champis.size():
			glow += 1 - mini(1, Cavernes.taken("%s:m%d" % [k, i]))
	_line(Style.icon("cristal"), "Encore %d coup%s de pioche à donner" % [gems, "s" if gems > 1 else ""] if gems > 0 else "Plus de cristaux. Ils repoussent dans %s" % Clock.after())
	_line(Db.icon("champilune"), "%d champilune%s à cueillir" % [glow, "s" if glow > 1 else ""] if glow > 0 else "Plus de champilunes pour l'instant")
	var next := Cavernes.hint()
	if next != "":
		_line(Style.icon("quete"), next)


func _line(ic: Texture2D, t: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var r := TextureRect.new()
	r.texture = ic
	r.custom_minimum_size = Vector2(40, 40)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.modulate = Style.LAVANDE if ic.resource_path.get_base_dir().ends_with("icons") else Color.WHITE
	h.add_child(r)
	var l := Style.label(t, 23, Style.NUIT, Style.F_FORT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	_side.add_child(h)


func _layout() -> void:
	super()
	if _map == null:
		return
	var w := body.size.x * 0.64
	_map.position = Vector2.ZERO
	_map.size = Vector2(w, body.size.y)
	_side.position = Vector2(w + 26, 10)
	_side.size = Vector2(body.size.x - w - 26, body.size.y - 10)
	_map.queue_redraw()


func _draw_map() -> void:
	_map.draw_style_box(Style.box(Color("#2a2147"), 34, 0, 0), Rect2(Vector2.ZERO, _map.size))
	var seen: Array = Cavernes.mine().salles
	var inner := Rect2(Vector2(74, 48), _map.size - Vector2(148, 112))
	var at := func(k: String) -> Vector2: return inner.position + (AT[k] as Vector2) * inner.size
	for l: Array in LINKS:
		var known: bool = l[0] in seen or l[1] in seen
		var secret: bool = String(l[1]).begins_with("secret")
		if secret and l[1] not in seen or not known:
			continue
		var both: bool = l[0] in seen and l[1] in seen
		var open := Cavernes.way_open(l[0], l[1])
		var a: Vector2 = at.call(l[0])
		var b: Vector2 = at.call(l[1])
		var n := int(a.distance_to(b) / 17.0)
		for i in range(1, n):
			_map.draw_circle(a.lerp(b, float(i) / n), 4.6 if both and open else 3.2, Color("#cdbdf2") if open else Color("#7a6aa6"))
	var f := Style.F_FORT
	for k: String in Grotte.NAMES:
		var secret := k.begins_with("secret")
		var known: bool = k in seen
		var near: bool = LINKS.any(func(l: Array) -> bool: return l[1] == k and l[0] in seen or l[0] == k and l[1] in seen)
		if not known and (secret or not near and k != "seuil"):
			continue
		var p: Vector2 = at.call(k)
		var r := 30.0 if secret else 44.0
		var c := Color(Grotte.info(k).couleurs[0]) if known else Color("#4a3f72")
		if k == here:
			_map.draw_circle(p, r + 9.0, Color("#ffe08a"))
		_map.draw_circle(p, r, c.darkened(0.12))
		_map.draw_circle(p - Vector2(0, 3), r - 5.0, c.lightened(0.10))
		var ic := Style.icon({"seuil": "porte", "galerie": "note", "lac": "goutte", "cristaux": "cristal", "nid": "oeuf"}.get(k, "cle") if known else "recherche")
		var s := r * 1.05
		_map.draw_texture_rect(ic, Rect2(p - Vector2(s, s + 6.0) * 0.5, Vector2(s, s)), false, Color.WHITE if known else Color("#a99bd0"))
		var t: String = Grotte.info(k).nom if known else "?"
		var fs := Style.ts(19)
		var wide := f.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var q := Vector2(clampf(p.x - wide * 0.5, 14.0, _map.size.x - wide - 14.0), p.y + r + 25.0)
		_map.draw_string_outline(f, q, Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color("#2a2147"))      # les pointillés passent derrière les noms
		_map.draw_string(f, q, Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f3ecff") if known else Color("#a99bd0"))
