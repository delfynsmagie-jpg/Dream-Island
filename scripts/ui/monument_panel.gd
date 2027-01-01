class_name MonumentPanel
extends Panneau
## Le grand chantier : où en est le monument, ce qu'il lui manque, ce que l'on apporte, et les noms gravés sur la plaque.

var site: Monument

var _art: Control
var _names: VBoxContainer
var _give: Array[Bouton] = []
var _note: Label


func _init() -> void:
	super("Le grand chantier", Vector2(1160, 640))


func _build() -> void:
	_art = Control.new()
	_art.mouse_filter = MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	body.add_child(_art)
	for k in 2:
		for n: int in [10, 0]:
			var b := Bouton.pill("+ 10" if n == 10 else "Tout", Style.MENTHE if n == 10 else Style.CIEL, "", 25)
			b.name = "%s%d" % ["Dix" if n == 10 else "Tout", k]
			b.pressed.connect(func() -> void: _bring(k, n))
			body.add_child(b)
			_give.append(b)
	_note = Style.label("", 22, Style.NUIT_DOUX, Style.F_FORT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_note)
	_names = VBoxContainer.new()
	_names.name = "Plaque"
	_names.add_theme_constant_override("separation", 3)
	body.add_child(_names)
	site.changed.connect(refresh)
	refresh()


func _bring(k: int, n: int) -> void:
	var can := site.can_give(k)
	var x := mini(can, n) if n > 0 else can
	if x < 1:
		Son.play("refus", -8.0)
		return
	site.give(x if k == 0 else 0, x if k == 1 else 0)
	refresh()


func refresh() -> void:
	if _art == null or not is_inside_tree():
		return
	_art.queue_redraw()
	for k in 2:
		var can := site.can_give(k)
		for j in 2:
			var b := _give[k * 2 + j]
			b.enabled = can > 0 and not site.dealing()
			b.modulate.a = 1.0 if b.enabled else 0.45
	var w := ""
	if site.d.is_empty():
		w = "On va voir où en est le chantier…" if site.busy else site.trouble
	elif site.trouble != "":
		w = site.trouble
	elif not Monument.mine().envois.is_empty():
		w = "Tes matériaux sont en route…"
	elif int(site.left[0]) + int(site.left[1]) < 1:
		w = "Tu as bien travaillé ! Le chantier reprend demain."
	elif site.can_give(0) + site.can_give(1) < 1:
		w = "Il te faut des bûches ou des cailloux : il y en a partout sur ton île"
	else:
		w = "Encore %d bûches et %d cailloux pour toi aujourd'hui" % site.left
	_note.text = w
	for c in _names.get_children():
		_names.remove_child(c)
		c.queue_free()
	if site.d.is_empty():
		return
	var last: Dictionary = site.d.dernier
	var l: Array = site.d.noms
	var title_ := "Ils ont aidé : %d" % int(site.d.aidants) if int(site.d.aidants) > 0 else "Qui posera la première pierre ?"
	_names.add_child(Style.label(title_, 25, Style.NUIT, Style.F_TITRE))
	for x: Array in l.slice(0, 7):
		_line(x, x[0] == "" or x[1] == Jeu.state.name)
	if l.size() < 4 and not last.is_empty() and not last.noms.is_empty():
		var t := Style.label("%s, le monument d'avant :" % Monument.NOMS[last.quel][0], 20, Style.NUIT_DOUX, Style.F_FORT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 300
		_names.add_child(t)
		for x: Array in last.noms.slice(0, 4):
			_line(x, x[1] == Jeu.state.name)
	if not site.online():
		_names.add_child(Style.label("Avec les habitants de la ville", 20, Style.NUIT_DOUX))


func _line(x: Array, me: bool) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.x = 320
	_names.add_child(h)
	var a := Style.label(String(x[1]), 23, Style.CORAIL.darkened(0.1) if me else Style.NUIT, Style.F_FORT)
	a.size_flags_horizontal = SIZE_EXPAND_FILL
	a.clip_text = true
	h.add_child(a)
	h.add_child(Style.label(str(int(x[2])), 23, Style.NUIT_DOUX, Style.F_TITRE))


func _draw_art() -> void:
	var s := _art.size
	if site.d.is_empty():
		return
	var d := site.d
	_art.draw_string(Style.F_TITRE, Vector2(4, 30), Langue.t(Monument.NOMS[d.quel][0]), HORIZONTAL_ALIGNMENT_LEFT, s.x, 34, Style.NUIT)
	var w := (s.x - 30.0) / 4.0
	for k in 4:
		var r := Rect2(k * (w + 10.0), 50.0, w, 74.0)
		var done := k < int(d.etape)
		var now := k == int(d.etape)
		_art.draw_style_box(Style.box(Style.MENTHE if done else (Color.WHITE if now else Style.SABLE), 20, 0, 3 if now else 0, 4 if now else 0, Style.SOLEIL), r)
		_art.draw_string(Style.F_FORT, r.position + Vector2(0, 31), Langue.t(Monument.ETAPE[k]), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color.WHITE if done else (Style.NUIT if now else Style.NUIT_DOUX))
		if done:
			_art.draw_texture_rect(Style.icon("valider"), Rect2(r.get_center() + Vector2(-14, 4), Vector2(28, 28)), false)
		elif now:
			var part := (float(d.la[0]) + float(d.la[1])) / maxf(1.0, float(d.besoin[0]) + float(d.besoin[1]))
			_art.draw_string(Style.F_TITRE, r.position + Vector2(0, 62), "%d %%" % floori(part * 100.0), HORIZONTAL_ALIGNMENT_CENTER, w, 25, Style.CORAIL)
	for k in 2:
		var y := 150.0 + 118.0 * k
		_art.draw_style_box(Style.box(Color.WHITE, 24, 0, 3), Rect2(0, y, s.x, 104))
		_art.draw_texture_rect(Db.icon(Monument.OBJETS[k]), Rect2(14, y + 16, 72, 72), false)
		_art.draw_string(Style.F_TITRE, Vector2(102, y + 38), "%d / %d" % [int(d.la[k]), int(d.besoin[k])], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.NUIT)
		_art.draw_string(Style.F_TEXTE, Vector2(232, y + 37), Langue.t("Tu en as %d" % Jeu.total(Monument.OBJETS[k])), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.NUIT_DOUX)
		var bar := Rect2(102, y + 58, s.x - 102 - 290, 24)
		_art.draw_style_box(Style.box(Style.SABLE, 12, 0, 0), bar)
		var f := clampf(float(d.la[k]) / maxf(1.0, float(d.besoin[k])), 0.0, 1.0)
		if f > 0.0:
			_art.draw_style_box(Style.box([Color("#c98f5e"), Color("#9a93b0")][k], 12, 0, 0), Rect2(bar.position, Vector2(maxf(24.0, bar.size.x * f), bar.size.y)))


func _layout() -> void:
	super()
	if _names == null:
		return
	var s := body.size
	var w := s.x - 370.0
	_art.position = Vector2.ZERO
	_art.size = Vector2(w, 400)
	for k in 2:
		for j in 2:
			var b := _give[k * 2 + j]
			b.size = b.custom_minimum_size
			b.position = Vector2(w - 268.0 + 138.0 * j, 166.0 + 118.0 * k)
	_note.position = Vector2(0, 396)
	_note.size = Vector2(w, 60)
	_names.position = Vector2(w + 36.0, 0)
	_names.size = Vector2(330, s.y)
