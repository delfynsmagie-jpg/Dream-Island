class_name MeteoPanel
extends Panneau
## La météo du téléphone : ce qui tombe, ou pas, aujourd'hui et les trois jours suivants.

## les moments de la journée : [nom, tranche qui les représente]
const MOMENTS := [["Matin", 2], ["Après-midi", 5], ["Soir", 8]]


func _init() -> void:
	super("Météo", Vector2(1180, 640))


func _build() -> void:
	var box := HBoxContainer.new()
	box.name = "Jours"
	box.add_theme_constant_override("separation", 14)
	body.add_child(box)
	for d in 4:
		var n := Clock.today() + d
		var p := PanelContainer.new()
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", Style.box(Color.WHITE, 34, 16, 3))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 6)
		p.add_child(v)
		var t := Style.title("Aujourd'hui" if d == 0 else ("Demain" if d == 1 else Saison.cap(Saison.ahead(n))), 27)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
		for m: Array in MOMENTS:
			if d == 0 and Saison.slot() > int(m[1]) + 1:
				continue                     # déjà passé
			v.add_child(_line(m[0], Saison.weather(n, maxi(int(m[1]), Saison.slot()) if d == 0 else int(m[1])), int(m[1]) == 8))
		if d == 0 and Saison.slot() > 9:
			v.add_child(_line("Cette nuit", Saison.weather(), true))
		box.add_child(p)


func _line(when: String, w: String, night: bool) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := TextureRect.new()
	t.texture = Style.icon({"nuages": "nuage", "soleil": "lune" if night else "soleil"}.get(w, w))
	t.modulate = Style.LAVANDE if night and w == "soleil" else Saison.color(w)
	t.custom_minimum_size = Vector2(46, 46)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(t)
	var l := Style.label("%s\n%s" % [when, "Ciel clair" if night and w == "soleil" else Saison.METEOS[w]], 21)
	h.add_child(l)
	return h


func _layout() -> void:
	super()
	var b := body.get_node_or_null("Jours") as Control
	if b:
		b.size = body.size
