class_name ChoixPanel
extends Panneau
## Quelques possibilités bien présentées : une épreuve, une fête, un titre… On touche une carte, la fenêtre se ferme.

var options := []                    ## [[titre, texte, icône ou image, action, actif, couleur], …]
var note := ""
var stay := false                    ## vrai : la fenêtre reste ouverte après un choix
var leaves := false                  ## vrai : choisir met fin à la conversation en cours (on part, on joue…)

var _help: Label
var _sc: ScrollContainer
var _list: GridContainer
var _tallest := 0.0                  ## hauteur permise


func _init(t := "", help := "", s := Vector2(1060, 640)) -> void:
	super(t, s)
	note = help


func _build() -> void:
	_help = Style.label(note, 22, Style.NUIT_DOUX)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_help)
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_list = GridContainer.new()
	_list.columns = 1 if options.size() < 5 else 2
	_list.add_theme_constant_override("h_separation", 10)
	_list.add_theme_constant_override("v_separation", 10)
	_sc.add_child(_list)
	for o: Array in options:
		var tex: Texture2D = o[2] if o[2] is Texture2D else Style.icon(o[2])
		var t := Tuile.new(Vector2(300, 116), o[0], o[1], tex, o[5] if o.size() > 5 else Style.LAVANDE)
		t.on = o[4] if o.size() > 4 else true
		t.set_meta("id", o[0])
		t.pressed.connect(func() -> void:
			if not t.on:
				Son.play("refus", -8.0)
				return
			if leaves:
				set_meta("part", true)
			if not stay:
				close()
			o[3].call())
		_list.add_child(t)


func _layout() -> void:
	super()
	if _help == null:
		return
	if _tallest == 0.0:
		_tallest = card_size.y
	var hh := 0.0
	if note != "":
		hh = Style.F_TEXTE.get_multiline_string_size(Langue.t(note), HORIZONTAL_ALIGNMENT_LEFT, body.size.x - 24, Style.ts(22)).y + 14.0
	var c := _list.columns
	var w := (body.size.x - 14.0 - 10.0 * (c - 1)) / c
	var tall := 0.0
	var row := 0.0
	for k in _list.get_child_count():
		var t: Tuile = _list.get_child(k)
		t.custom_minimum_size = Vector2(w, maxf(116.0, t.needed(w)))
		row = maxf(row, t.custom_minimum_size.y)
		if k % c == c - 1 or k == _list.get_child_count() - 1:
			tall += row + (10.0 if tall > 0.0 else 0.0)
			row = 0.0
	# la fenêtre se serre autour de ce qu'elle montre : une seule possibilité ne laisse pas un grand vide dessous
	var fit := minf(_tallest, body.position.y + 34.0 + hh + tall)
	if absf(fit - card_size.y) > 1.0:
		card_size.y = fit
		super()
	_help.position = Vector2(12, -4)
	_help.size = Vector2(body.size.x - 24, 0)
	_help.visible = note != ""
	_sc.position = Vector2(0, hh)
	_sc.size = Vector2(body.size.x, body.size.y - hh)
