class_name DessinPanel
extends Panneau
## L'atelier de dessin : la toile à gauche, les outils au milieu, les couleurs, l'aperçu et le nom à droite.

signal kept(rank: int)

const OUTILS := [["crayon", Toile.Outil.CRAYON], ["pinceau", Toile.Outil.PINCEAU], ["seau", Toile.Outil.SEAU], ["gomme", Toile.Outil.GOMME]]

var rank := -1                       ## dessin du carnet que l'on modifie, -1 pour un nouveau
var toile: Toile

var _first := ""
var _tools: Control
var _btn := {}
var _side: Control
var _pal: Label
var _prev: Bouton
var _next: Bouton
var _colors: GridContainer
var _look: ColorRect
var _name: LineEdit
var _note: Label
var _ok: Bouton
var _name0 := ""
var _saved := false
var _asking := false


func _init(which := -1, start := "") -> void:
	rank = which
	var l := Motifs.all()
	if which >= 0 and which < l.size():
		_first = l[which].d
		_name0 = l[which].n
	else:
		rank = -1
		_first = start if Motifs.valid(start) else Motifs.blank()
		_name0 = Motifs.free_name()
	super("Ton dessin" if rank >= 0 else "Un nouveau dessin", Vector2(1500, 696))


func _build() -> void:
	toile = Toile.new(_first)
	toile.name = "Toile"
	toile.changed.connect(_refresh)
	body.add_child(toile)
	_tools = Control.new()
	_tools.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_tools)
	for o: Array in OUTILS:
		_tool(o[0], func() -> void:
			toile.tool = o[1]
			_refresh())
	_tool("miroir", func() -> void:
		toile.mirror = not toile.mirror
		toile.queue_redraw()
		_refresh())
	_tool("corbeille", func() -> void: toile.empty())
	_tool("annuler", func() -> void: toile.undo())
	_tool("refaire", func() -> void: toile.redo())
	_side = Control.new()
	_side.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_side)
	_prev = Bouton.disc("fleche_g", 60)
	_prev.pressed.connect(_palette_step.bind(-1))
	_side.add_child(_prev)
	_next = Bouton.disc("fleche_d", 60)
	_next.pressed.connect(_palette_step.bind(1))
	_side.add_child(_next)
	_pal = Style.label("", 25, Style.NUIT, Style.F_SOUS)
	_pal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pal.clip_text = true
	_side.add_child(_pal)
	_colors = GridContainer.new()
	_colors.columns = 8
	_colors.add_theme_constant_override("h_separation", 2)
	_colors.add_theme_constant_override("v_separation", 2)
	_side.add_child(_colors)
	_look = Motifs.picture(_first, 0.0, 3.0)
	_look.name = "Apercu"
	_side.add_child(_look)
	_name = LineEdit.new()
	_name.text = _name0
	_name.placeholder_text = "Mon dessin"
	_name.max_length = Motifs.NAME_MAX
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_side.add_child(_name)
	_note = Style.label("", 21, Color("#b8483c"), Style.F_FORT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_side.add_child(_note)
	_ok = Bouton.pill("Garder", Style.CORAIL, "valider", 28)
	_ok.name = "Garder"
	_ok.silent = true
	_ok.pressed.connect(_keep)
	_side.add_child(_ok)
	_fill_colors()
	_refresh()


func close() -> void:
	## Un dessin commencé ne disparaît pas sur un faux mouvement.
	if not _saved and toile and toile.code() != _first and not Motifs.is_empty(toile.code()):
		if _asking:
			return
		_asking = true
		var q := Question.new("Fermer sans garder ?", "Ton dessin n'est pas encore dans le carnet.", "Fermer", "Continuer à dessiner")
		q.answered.connect(func(yes: bool) -> void:
			_asking = false
			if yes:
				_saved = true
				close())
		add_child(q)
		return
	super()


func _tool(ic: String, act: Callable) -> void:
	var b := Bouton.disc(ic, 84)
	b.name = "Outil_" + ic
	b.pressed.connect(act)
	_tools.add_child(b)
	_btn[ic] = b


func _palette_step(d: int) -> void:
	## Palette suivante parmi celles que l'on a ; le dessin change de couleurs sans changer de forme.
	var n: int = Db.motifs.palettes.size()
	var k := toile.palette
	for i in n:
		k = posmod(k + d, n)
		if Motifs.palette_open(k):
			break
	toile.set_palette(k)
	_fill_colors()
	_layout()


func _fill_colors() -> void:
	for c in _colors.get_children():
		_colors.remove_child(c)
		c.queue_free()
	var l := Motifs.colors(toile.palette)
	for k in l.size():
		var c := Case.new(Vector2(70, 70))
		c.swatch = [Color(l[k])] as Array[Color]
		c.set_meta("i", k + 1)
		c.selected = toile.ink == k + 1 and toile.tool != Toile.Outil.GOMME
		c.pressed.connect(func() -> void:
			toile.ink = k + 1
			if toile.tool == Toile.Outil.GOMME:
				toile.tool = Toile.Outil.CRAYON
			_refresh())
		_colors.add_child(c)
	_pal.text = Db.motifs.palettes[toile.palette].nom


func _refresh() -> void:
	for o: Array in OUTILS:
		_paint(o[0], toile.tool == o[1])
	_paint("miroir", toile.mirror)
	(_btn.annuler as Bouton).enabled = toile.can_undo()
	(_btn.refaire as Bouton).enabled = toile.can_redo()
	for c: Case in _colors.get_children():
		c.selected = toile.ink == int(c.get_meta("i")) and toile.tool != Toile.Outil.GOMME
	(_look.material as ShaderMaterial).set_shader_parameter("dessin", Motifs.texture(toile.code()))
	_note.text = ""


func _paint(ic: String, on: bool) -> void:
	var b: Bouton = _btn[ic]
	b.color = Style.LAVANDE if on else Style.CREME
	b.ink = Color.WHITE if on else Style.NUIT
	b.queue_redraw()


func _keep() -> void:
	var why := "Il est encore tout blanc." if Motifs.is_empty(toile.code()) else Motifs.name_error(_name.text)
	if why == "":
		var fresh := rank < 0
		var r := Motifs.keep(rank, _name.text, toile.code())
		if r < 0:
			why = "Ton carnet est plein. Efface un dessin, ou reviens au prochain niveau."
		else:
			Son.play("ui_valider", -4.0)
			if fresh:
				Jeu.stat("dessins")
				Jeu.gain(Jeu.share(0.02, 10))
			rank = r
			_saved = true
			kept.emit(r)
			close()
			return
	Son.play("refus", -8.0)
	_note.text = why


func _layout() -> void:
	super()
	if toile == null:
		return
	var h := body.size.y
	var s := floorf(minf(h, body.size.x * 0.42) / Motifs.N) * Motifs.N
	toile.size = Vector2(s, s)
	toile.position = Vector2(4, (h - s) * 0.5)
	toile.queue_redraw()
	var x := s + 22.0
	var step := minf(96.0, h / 4.0)
	for i in _tools.get_child_count():
		var b: Bouton = _tools.get_child(i)
		b.size = Vector2(84, 84)
		b.position = Vector2(int(i / 4) * 94.0, (i % 4) * step + (h - step * 4.0) * 0.5 + (step - 84.0) * 0.5)
	_tools.position = Vector2(x, 0)
	_tools.size = Vector2(180, h)
	x += 196.0
	var w := body.size.x - x
	_side.position = Vector2(x, 0)
	_side.size = Vector2(w, h)
	_prev.position = Vector2(0, 0)
	_next.position = Vector2(w - 60, 0)
	_pal.position = Vector2(64, 0)
	_pal.size = Vector2(w - 128, 60)
	var side := floorf((w - 14.0) / 8.0)
	for c: Case in _colors.get_children():
		c.custom_minimum_size = Vector2.ONE * minf(side, 78.0)
	_colors.size = Vector2.ZERO
	_colors.position = Vector2((w - minf(side, 78.0) * 8.0 - 14.0) * 0.5, 70)
	var y := 70.0 + minf(side, 78.0) * 2.0 + 18.0
	var p := minf(h - y - 6.0, w * 0.40)
	_look.position = Vector2(0, y + (h - y - p) * 0.5)
	_look.size = Vector2(p, p)
	var nx := p + 20.0
	_name.position = Vector2(nx, y + 6.0)
	_name.size = Vector2(w - nx, 62)
	_ok.size = Vector2(minf(_ok.custom_minimum_size.x + 40.0, w - nx), 78)
	_ok.position = Vector2(nx + (w - nx - _ok.size.x) * 0.5, h - 84)
	_note.position = Vector2(nx, y + 70.0)
	_note.size = Vector2(w - nx, h - 84 - y - 74.0)
